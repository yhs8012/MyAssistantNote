import AppKit
import SwiftUI
import Combine

/// 메모 데이터와 화면의 창들을 맞춰 준다 (만들기·숨기기·위치 저장·자동 배치).
final class WindowManager: NSObject, NSWindowDelegate {
    private let store: NoteStore
    private let actions: NoteActions
    private var panels: [UUID: NotePanel] = [:]
    private var programmaticMove = Set<UUID>()
    private var cancellables = Set<AnyCancellable>()

    init(store: NoteStore, actions: NoteActions) {
        self.store = store
        self.actions = actions
        super.init()
        // 메모·카테고리·설정이 바뀌면 다음 틱에 창 상태를 맞춘다
        store.objectWillChange
            .debounce(for: .milliseconds(30), scheduler: RunLoop.main)
            .sink { [weak self] _ in self?.reconcile() }
            .store(in: &cancellables)
    }

    // MARK: - 창 맞추기

    func reconcile() {
        let hiddenCategories = Set(store.categories.filter { !$0.isVisible }.map(\.id))
        var shouldShow = Set<UUID>()

        for note in store.activeNotes where !store.settings.allHidden && !hiddenCategories.contains(note.categoryID) {
            shouldShow.insert(note.id)
            let panel = panels[note.id] ?? makePanel(for: note)
            panel.applyLevel(alwaysOnTop: note.alwaysOnTop)
            if !panel.isVisible { panel.orderFront(nil) }
        }

        for (id, panel) in panels where !shouldShow.contains(id) {
            panel.orderOut(nil)
            if store.note(id)?.isTrashed ?? true {   // 지운 메모는 창도 정리
                panel.delegate = nil
                panel.close()
                panels[id] = nil
            }
        }
    }

    private func makePanel(for note: Note) -> NotePanel {
        let panel = NotePanel(noteID: note.id, frame: onScreen(note.frame))
        let view = NoteView(noteID: note.id, store: store, actions: actions)
        panel.contentView = FirstClickHostingView(rootView: view)
        panel.delegate = self
        panels[note.id] = panel
        return panel
    }

    func focus(_ id: UUID) {
        guard let panel = panels[id] else { return }
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
    }

    // MARK: - 새 메모 위치

    /// 화면 가운데 근처에, 겹치지 않게 조금씩 비켜서
    func frameForNewNote() -> CGRect {
        let visible = NSScreen.main?.visibleFrame ?? CGRect(x: 0, y: 0, width: 1440, height: 900)
        let size = CGSize(width: 260, height: 220)
        let offset = CGFloat(store.activeNotes.filter { $0.source == .manual }.count % 8) * 28
        return CGRect(x: visible.midX - size.width / 2 + offset - 100,
                      y: visible.midY - size.height / 2 - offset + 100,
                      width: size.width, height: size.height)
    }

    /// 저장된 위치가 지금 연결된 화면 밖이면 메인 화면 안으로 옮긴다 (모니터를 뺀 경우 등)
    private func onScreen(_ frame: CGRect) -> CGRect {
        if NSScreen.screens.contains(where: { $0.visibleFrame.intersects(frame) }) { return frame }
        let visible = NSScreen.main?.visibleFrame ?? .zero
        return CGRect(x: visible.midX - frame.width / 2, y: visible.midY - frame.height / 2,
                      width: frame.width, height: frame.height)
    }

    // MARK: - 캘린더 메모 자동 배치 (화면 오른쪽, 시간순 세로 정렬)

    func arrangeCalendarNotes() {
        guard let visible = NSScreen.main?.visibleFrame else { return }
        let items = store.activeNotes
            .filter { $0.source == .calendar && !$0.userMovedFrame }
            .sorted { ($0.startDate ?? .distantFuture) < ($1.startDate ?? .distantFuture) }

        let w: CGFloat = 240, h: CGFloat = 170, gap: CGFloat = 12, margin: CGFloat = 20
        let perColumn = max(1, Int((visible.height - margin) / (h + gap)))

        for (i, note) in items.enumerated() {
            let col = CGFloat(i / perColumn), row = CGFloat(i % perColumn)
            let frame = CGRect(x: visible.maxX - margin - w - col * (w + gap),
                               y: visible.maxY - margin - h - row * (h + gap),
                               width: w, height: h)
            if note.frame != frame {
                store.update(note.id, touch: false) { $0.frame = frame }
            }
            if let panel = panels[note.id], panel.frame != frame {
                programmaticMove.insert(note.id)
                panel.setFrame(frame, display: true)
                programmaticMove.remove(note.id)
            }
        }
    }

    // MARK: - NSWindowDelegate (위치·크기 기억)

    func windowDidMove(_ notification: Notification) { frameChanged(notification) }
    func windowDidResize(_ notification: Notification) { frameChanged(notification) }

    private func frameChanged(_ notification: Notification) {
        guard let panel = notification.object as? NotePanel else { return }
        let id = panel.noteID
        let userMoved = !programmaticMove.contains(id)
        store.update(id, touch: false) { n in
            n.frame = panel.frame
            if userMoved { n.userMovedFrame = true }
        }
    }

    /// 메모 바깥을 클릭하면 바로 저장
    func windowDidResignKey(_ notification: Notification) {
        store.saveNow()
    }
}
