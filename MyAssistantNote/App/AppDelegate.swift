import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    let store = NoteStore()
    let calendar = CalendarService()
    let actions = NoteActions()
    lazy var sync = CalendarSyncEngine(store: store, calendar: calendar)
    lazy var windows = WindowManager(store: store, actions: actions)
    private var menuBar: MenuBarController?
    private var settingsWindow: NSWindow?
    private var trashWindow: NSWindow?

    // MARK: - 시작 / 종료

    func applicationDidFinishLaunching(_ notification: Notification) {
        NoteFonts.registerBundledFonts()
        buildMainMenu()

        actions.requestDelete = { [weak self] id in self?.confirmDelete(id) }
        store.onNoteContentEdited = { [weak self] id in self?.sync.notePushRequested(id) }
        sync.onSyncFinished = { [weak self] in self?.windows.arrangeCalendarNotes() }

        menuBar = MenuBarController(app: self)

        windows.reconcile()
        if store.activeNotes.isEmpty { newNote() }   // 처음 실행하면 빈 메모 1장

        sync.start()
    }

    func applicationWillTerminate(_ notification: Notification) {
        sync.flushPendingPushes()
        store.saveNow()   // 종료할 때 강제 저장
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    /// Dock 아이콘을 클릭하면 새 메모
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if store.settings.allHidden {
            store.settings.allHidden = false
        } else {
            newNote()
        }
        return false
    }

    // MARK: - 동작

    @objc func newNote() {
        if store.settings.allHidden { store.settings.allHidden = false }
        var categoryID = store.defaultManualCategoryID
        // 숨긴 카테고리로 만들면 바로 안 보이므로 보이는 카테고리를 고른다
        if store.category(categoryID)?.isVisible == false,
           let visible = store.categories.first(where: { $0.isVisible }) {
            categoryID = visible.id
        }
        let note = Note(categoryID: categoryID,
                        fontStyle: store.settings.defaultFontStyle,
                        frame: windows.frameForNewNote())
        store.add(note)
        windows.reconcile()
        windows.focus(note.id)
    }

    @objc func toggleAllHidden() {
        store.settings.allHidden.toggle()
    }

    @objc func syncNow() { sync.syncNow() }

    @objc func showSettings() {
        if settingsWindow == nil {
            let view = SettingsView(store: store, calendar: calendar) { [weak self] in self?.sync.syncNow() }
            settingsWindow = makeWindow(title: "나만의 비서노트 설정", view: view)
        }
        present(settingsWindow)
    }

    @objc func showTrash() {
        if trashWindow == nil {
            trashWindow = makeWindow(title: "최근 삭제한 메모", view: TrashView(store: store))
        }
        present(trashWindow)
    }

    private func makeWindow<V: View>(title: String, view: V) -> NSWindow {
        let window = NSWindow(contentViewController: NSHostingController(rootView: view))
        window.title = title
        window.styleMask = [.titled, .closable, .miniaturizable]
        window.isReleasedWhenClosed = false
        window.center()
        return window
    }

    private func present(_ window: NSWindow?) {
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    // MARK: - 삭제 확인

    private func confirmDelete(_ id: UUID) {
        guard let note = store.note(id) else { return }
        let linked = sync.hasLinkedEvent(note)

        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = note.title.isEmpty ? "이 메모를 삭제할까요?" : "‘\(note.title)’ 메모를 삭제할까요?"

        if linked {
            alert.informativeText = "캘린더에 연결된 일정이 있습니다. 메모는 휴지통에 7일 동안 보관되지만, 캘린더 일정은 지우면 되살릴 수 없습니다."
            // Enter(기본 버튼)는 되돌릴 수 있는 '메모만 삭제'. 일정까지 지우려면 직접 눌러야 한다.
            alert.addButton(withTitle: "메모만 삭제")                       // 1000
            let both = alert.addButton(withTitle: "메모와 캘린더 일정 모두 삭제") // 1001
            both.hasDestructiveAction = true
            alert.addButton(withTitle: "취소")                             // 1002 (Esc)
        } else {
            alert.informativeText = "휴지통에 7일 동안 보관되며, 메뉴바 › 휴지통에서 되살릴 수 있습니다."
            alert.addButton(withTitle: "삭제")
            alert.addButton(withTitle: "취소")
        }

        NSApp.activate(ignoringOtherApps: true)
        let response = alert.runModal()
        switch (linked, response) {
        case (true, .alertSecondButtonReturn):
            sync.deleteLinkedEvent(of: note)
            store.moveToTrash(id)
        case (true, .alertFirstButtonReturn), (false, .alertFirstButtonReturn):
            store.moveToTrash(id)
        default:
            break
        }
    }

    // MARK: - 앱 메뉴 (⌘N, ⌘C/⌘V 같은 단축키가 동작하려면 필요)

    private func buildMainMenu() {
        let main = NSMenu()

        let appItem = NSMenuItem()
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "나만의 비서노트에 관하여", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "설정…", action: #selector(showSettings), keyEquivalent: ",")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "나만의 비서노트 가리기", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        appMenu.addItem(withTitle: "나만의 비서노트 종료", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu
        main.addItem(appItem)

        let fileItem = NSMenuItem()
        let fileMenu = NSMenu(title: "파일")
        fileMenu.addItem(withTitle: "새 메모", action: #selector(newNote), keyEquivalent: "n")
        fileMenu.addItem(withTitle: "휴지통 보기", action: #selector(showTrash), keyEquivalent: "")
        fileMenu.addItem(.separator())
        fileMenu.addItem(withTitle: "캘린더 지금 동기화", action: #selector(syncNow), keyEquivalent: "r")
        fileItem.submenu = fileMenu
        main.addItem(fileItem)

        let editItem = NSMenuItem()
        let editMenu = NSMenu(title: "편집")
        editMenu.addItem(withTitle: "실행 취소", action: Selector(("undo:")), keyEquivalent: "z")
        let redo = editMenu.addItem(withTitle: "실행 복귀", action: Selector(("redo:")), keyEquivalent: "z")
        redo.keyEquivalentModifierMask = [.command, .shift]
        editMenu.addItem(.separator())
        editMenu.addItem(withTitle: "오려두기", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: "복사하기", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: "붙여넣기", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: "전체 선택", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editItem.submenu = editMenu
        main.addItem(editItem)

        let windowItem = NSMenuItem()
        let windowMenu = NSMenu(title: "윈도우")
        windowMenu.addItem(withTitle: "닫기", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        windowItem.submenu = windowMenu
        main.addItem(windowItem)

        NSApp.mainMenu = main
    }
}
