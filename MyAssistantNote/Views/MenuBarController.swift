import AppKit

/// 메뉴바 아이콘: 새 메모 / 전체 보이기·숨기기 / 카테고리 필터 / 휴지통 / 설정 / 종료
final class MenuBarController: NSObject, NSMenuDelegate {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private unowned let app: AppDelegate

    init(app: AppDelegate) {
        self.app = app
        super.init()
        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "note.text", accessibilityDescription: "나만의 비서노트")
            button.toolTip = "나만의 비서노트"
        }
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
    }

    /// 메뉴를 열 때마다 최신 상태로 다시 만든다
    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let store = app.store

        add(menu, "새 메모", #selector(AppDelegate.newNote), key: "n", target: app)
        add(menu, store.settings.allHidden ? "전체 보이기" : "전체 숨기기", #selector(AppDelegate.toggleAllHidden), target: app)

        menu.addItem(.separator())
        let header = NSMenuItem(title: "카테고리 보이기", action: nil, keyEquivalent: "")
        header.isEnabled = false
        menu.addItem(header)
        for cat in store.categories {
            let item = NSMenuItem(title: cat.name, action: #selector(toggleCategory(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = cat.id
            item.state = cat.isVisible ? .on : .off
            item.image = swatch(cat.defaultColor)
            menu.addItem(item)
        }

        menu.addItem(.separator())
        add(menu, "캘린더 지금 동기화", #selector(AppDelegate.syncNow), target: app)
        let trashCount = store.trashedNotes.count
        add(menu, trashCount > 0 ? "휴지통 (\(trashCount))" : "휴지통", #selector(AppDelegate.showTrash), target: app)
        add(menu, "설정…", #selector(AppDelegate.showSettings), key: ",", target: app)
        menu.addItem(.separator())
        add(menu, "종료", #selector(NSApplication.terminate(_:)), key: "q", target: NSApp)
    }

    @objc private func toggleCategory(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? UUID,
              let idx = app.store.categories.firstIndex(where: { $0.id == id }) else { return }
        app.store.categories[idx].isVisible.toggle()
    }

    private func add(_ menu: NSMenu, _ title: String, _ action: Selector, key: String = "", target: AnyObject) {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = target
        menu.addItem(item)
    }

    private func swatch(_ color: NoteColor) -> NSImage {
        let size = NSSize(width: 12, height: 12)
        return NSImage(size: size, flipped: false) { rect in
            let c = NSColor(srgbRed: CGFloat((color.hex >> 16) & 0xFF) / 255,
                            green: CGFloat((color.hex >> 8) & 0xFF) / 255,
                            blue: CGFloat(color.hex & 0xFF) / 255, alpha: 1)
            c.setFill()
            let path = NSBezierPath(ovalIn: rect.insetBy(dx: 0.5, dy: 0.5))
            path.fill()
            NSColor.black.withAlphaComponent(0.25).setStroke()
            path.stroke()
            return true
        }
    }
}
