import AppKit
import SwiftUI

/// 포스트잇 1장 = 이 창 1개.
/// 기본은 바탕화면 레벨(다른 앱 창 뒤, 바탕화면 아이콘 위), 필요하면 '항상 위'.
final class NotePanel: NSPanel {
    let noteID: UUID

    /// 바탕화면 아이콘 바로 위 레벨
    static let desktopLevel = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + 1)

    init(noteID: UUID, frame: CGRect) {
        self.noteID = noteID
        super.init(contentRect: frame,
                   styleMask: [.titled, .resizable, .fullSizeContentView],
                   backing: .buffered,
                   defer: false)
        titleVisibility = .hidden
        titlebarAppearsTransparent = true
        for button in [NSWindow.ButtonType.closeButton, .miniaturizeButton, .zoomButton] {
            standardWindowButton(button)?.isHidden = true
        }
        isMovableByWindowBackground = true
        hidesOnDeactivate = false          // 다른 앱을 써도 사라지지 않게
        isReleasedWhenClosed = false
        hasShadow = true
        minSize = NSSize(width: 190, height: 120)
        // 모든 데스크탑(Space)에 표시 + Mission Control에서 사라지지 않게 + ⌘` 순환에서 제외
        collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]
        // 다크 모드에서도 파스텔 배경 + 짙은 회색 글자 유지
        appearance = NSAppearance(named: .aqua)
        applyLevel(alwaysOnTop: false)
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }

    func applyLevel(alwaysOnTop: Bool) {
        let target: NSWindow.Level = alwaysOnTop ? .floating : Self.desktopLevel
        if level != target { level = target }
    }
}

/// 비활성 상태에서도 첫 클릭으로 바로 편집되도록
final class FirstClickHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
