import AppKit

/// 앱 시작점. 창은 SwiftUI Scene 대신 AppKit NSPanel로 직접 관리한다.
@main
enum MyAssistantNoteApp {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.regular)   // Dock에 아이콘 표시
        withExtendedLifetime(delegate) {
            app.run()
        }
    }
}
