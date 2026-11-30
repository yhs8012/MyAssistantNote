import Foundation
import CoreGraphics

/// 메모 1장. 화면에서는 포스트잇 창 1개가 된다.
struct Note: Codable, Identifiable, Equatable {
    let id: UUID
    var title: String
    var body: String
    var categoryID: UUID
    var customColor: NoteColor?      // nil이면 카테고리 기본 색 사용
    var fontStyle: NoteFontStyle     // .handwriting / .system
    var frame: CGRect                // 창 위치·크기
    var alwaysOnTop: Bool
    var startDate: Date?             // 일정 시작
    var endDate: Date?               // 일정 종료
    var isAllDay: Bool
    var location: String?
    var calendarEventID: String?     // EventKit eventIdentifier
    var calendarExternalID: String?  // calendarItemExternalIdentifier (eventIdentifier가 바뀌어도 다시 찾기 위한 보조 ID)
    var eventOccurrenceDate: Date?   // 반복 일정 회차 구분
    var source: NoteSource           // .manual(직접 작성) / .calendar(자동 생성)
    var userMovedFrame: Bool         // 자동 배치 대신 사용자가 옮긴 위치 유지
    var createdAt: Date
    var updatedAt: Date
    var deletedAt: Date?             // 휴지통 (7일 후 영구 삭제)

    init(id: UUID = UUID(),
         title: String = "",
         body: String = "",
         categoryID: UUID,
         customColor: NoteColor? = nil,
         fontStyle: NoteFontStyle,
         frame: CGRect,
         alwaysOnTop: Bool = false,
         startDate: Date? = nil,
         endDate: Date? = nil,
         isAllDay: Bool = false,
         location: String? = nil,
         calendarEventID: String? = nil,
         calendarExternalID: String? = nil,
         eventOccurrenceDate: Date? = nil,
         source: NoteSource = .manual,
         userMovedFrame: Bool = false) {
        self.id = id
        self.title = title
        self.body = body
        self.categoryID = categoryID
        self.customColor = customColor
        self.fontStyle = fontStyle
        self.frame = frame
        self.alwaysOnTop = alwaysOnTop
        self.startDate = startDate
        self.endDate = endDate
        self.isAllDay = isAllDay
        self.location = location
        self.calendarEventID = calendarEventID
        self.calendarExternalID = calendarExternalID
        self.eventOccurrenceDate = eventOccurrenceDate
        self.source = source
        self.userMovedFrame = userMovedFrame
        self.createdAt = Date()
        self.updatedAt = Date()
        self.deletedAt = nil
    }

    var isTrashed: Bool { deletedAt != nil }
    var hasSchedule: Bool { startDate != nil }
}

enum NoteSource: String, Codable { case manual, calendar }

enum NoteFontStyle: String, Codable {
    case handwriting, system

    var toggled: NoteFontStyle { self == .handwriting ? .system : .handwriting }
}
