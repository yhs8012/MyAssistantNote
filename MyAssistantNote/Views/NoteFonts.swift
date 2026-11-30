import SwiftUI
import AppKit
import CoreText

/// 손글씨(나눔손글씨 펜) ↔ 시스템 글꼴
enum NoteFonts {
    static let handwritingNames = ["NanumPen-Regular", "NanumPen", "Nanum Pen"]
    static let handwritingExtraSize: CGFloat = 4

    /// Info.plist의 ATSApplicationFontsPath로 자동 등록되지만, 혹시 안 됐을 때를 대비해 직접 등록
    static func registerBundledFonts() {
        guard availableHandwritingName == nil,
              let url = Bundle.main.url(forResource: "NanumPenScript-Regular", withExtension: "ttf", subdirectory: "Fonts")
                ?? Bundle.main.url(forResource: "NanumPenScript-Regular", withExtension: "ttf")
        else { return }
        var error: Unmanaged<CFError>?
        if !CTFontManagerRegisterFontsForURL(url as CFURL, .process, &error) {
            NSLog("손글씨 글꼴 등록 실패: \(String(describing: error?.takeRetainedValue()))")
        }
    }

    static var availableHandwritingName: String? {
        handwritingNames.first { NSFont(name: $0, size: 12) != nil }
    }

    /// 손글씨 글꼴을 못 불러오면 시스템 글꼴로 대신 표시
    static func font(_ style: NoteFontStyle, size: CGFloat, bold: Bool = false) -> Font {
        if style == .handwriting, let name = availableHandwritingName {
            return .custom(name, size: size + handwritingExtraSize)
        }
        return .system(size: size, weight: bold ? .semibold : .regular)
    }
}
