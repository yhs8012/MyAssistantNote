import SwiftUI

/// 7색 고정 팔레트 (파스텔 포스트잇 톤)
enum NoteColor: String, Codable, CaseIterable, Identifiable {
    case lemon, peach, rose, lavender, sky, mint, gray

    var id: String { rawValue }

    var hex: UInt32 {
        switch self {
        case .lemon:    return 0xFFF3A3
        case .peach:    return 0xFFD6B0
        case .rose:     return 0xFFC6D3
        case .lavender: return 0xE2D4FF
        case .sky:      return 0xC9E6FF
        case .mint:     return 0xC8F2DC
        case .gray:     return 0xE6E6E6
        }
    }

    var koreanName: String {
        switch self {
        case .lemon: return "레몬"
        case .peach: return "피치"
        case .rose: return "로즈"
        case .lavender: return "라벤더"
        case .sky: return "스카이"
        case .mint: return "민트"
        case .gray: return "그레이"
        }
    }

    var color: Color { Color(hex: hex) }
}

struct Category: Codable, Identifiable, Equatable {
    let id: UUID
    var name: String
    var defaultColor: NoteColor
    var isVisible: Bool

    /// 처음 실행할 때 만드는 기본 카테고리 7개
    static func defaults() -> [Category] {
        [
            ("할 일", NoteColor.lemon),
            ("업무", .peach),
            ("일정", .rose),
            ("아이디어", .lavender),
            ("프로젝트", .sky),
            ("개인", .mint),
            ("기타", .gray),
        ].map { Category(id: UUID(), name: $0.0, defaultColor: $0.1, isVisible: true) }
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: 1)
    }

    /// 모든 배경에서 잘 읽히는 짙은 회색 글자색
    static let noteText = Color(hex: 0x333333)
}
