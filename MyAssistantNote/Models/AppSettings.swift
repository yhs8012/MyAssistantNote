import Foundation

/// 캘린더 → 메모 자동 생성 기간
enum AutoCreateRange: String, Codable, CaseIterable, Identifiable {
    case today, todayTomorrow, week

    var id: String { rawValue }
    var days: Int {
        switch self {
        case .today: return 1
        case .todayTomorrow: return 2
        case .week: return 7
        }
    }
    var label: String {
        switch self {
        case .today: return "오늘만"
        case .todayTomorrow: return "오늘 + 내일"
        case .week: return "7일"
        }
    }
}

struct AppSettings: Codable, Equatable {
    var defaultFontStyle: NoteFontStyle = .handwriting
    var calendarAutoCreate: Bool = true
    var autoCreateRange: AutoCreateRange = .todayTomorrow
    var autoTrashPastEvents: Bool = true
    var calendarCategoryID: UUID?     // 자동 생성 메모에 쓰는 '일정' 카테고리
    var allHidden: Bool = false       // 메뉴바 '전체 숨기기'
}

/// notes.json 파일 하나에 들어가는 전체 내용
struct StoreFile: Codable {
    var notes: [Note]
    var categories: [Category]
    var settings: AppSettings
}
