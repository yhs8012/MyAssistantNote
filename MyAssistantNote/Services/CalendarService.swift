import Foundation
import EventKit
import AppKit

/// Apple 캘린더(EventKit) 읽기·쓰기와 권한을 담당한다.
/// 시스템 설정에 Google 계정을 추가해 두면 Google 캘린더도 여기에 함께 보인다.
final class CalendarService: ObservableObject {
    let eventStore = EKEventStore()

    @Published private(set) var status: EKAuthorizationStatus = EKEventStore.authorizationStatus(for: .event)

    var hasAccess: Bool { status == .fullAccess }

    var statusText: String {
        switch status {
        case .fullAccess: return "허용됨"
        case .notDetermined: return "아직 묻지 않음"
        case .denied: return "거부됨"
        case .restricted: return "제한됨"
        case .writeOnly: return "쓰기만 허용됨 (전체 접근 필요)"
        default: return "알 수 없음"
        }
    }

    func refreshStatus() {
        status = EKEventStore.authorizationStatus(for: .event)
    }

    /// 권한 요청. 거부해도 앱은 정상 동작하고 캘린더 기능만 꺼진다.
    func requestAccess(completion: @escaping (Bool) -> Void) {
        eventStore.requestFullAccessToEvents { [weak self] granted, error in
            DispatchQueue.main.async {
                if let error { NSLog("캘린더 권한 요청 오류: \(error)") }
                self?.refreshStatus()
                completion(granted)
            }
        }
    }

    /// 이미 거부한 경우 macOS는 다시 묻지 않으므로 시스템 설정을 연다.
    func openPrivacySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars") {
            NSWorkspace.shared.open(url)
        }
    }

    // MARK: - 읽기

    /// 모든 캘린더에서 [start, end) 기간의 일정 (반복 일정은 회차별로 나온다)
    func events(from start: Date, to end: Date) -> [EKEvent] {
        guard hasAccess else { return [] }
        let predicate = eventStore.predicateForEvents(withStart: start, end: end, calendars: nil)
        return eventStore.events(matching: predicate).sorted { $0.startDate < $1.startDate }
    }

    /// 반복 일정 회차의 '원래' 시각.
    /// 따로 수정(시간 이동 등)된 회차는 EventKit이 옮긴 시각을 돌려주므로,
    /// eventIdentifier 끝의 "/RID=<2001년 1월 1일부터의 초>"에서 원래 시각을 읽는다.
    static func originalOccurrence(of event: EKEvent) -> Date {
        if let id = event.eventIdentifier, let r = id.range(of: "/RID=") {
            let digits = id[r.upperBound...].prefix { $0.isNumber }
            if let seconds = Double(digits) { return Date(timeIntervalSinceReferenceDate: seconds) }
        }
        return event.occurrenceDate ?? event.startDate
    }

    /// 특정 이벤트(반복이면 특정 회차)를 찾는다. occurrence는 '원래 회차 시각'.
    func event(id: String, occurrence: Date?) -> EKEvent? {
        guard hasAccess, let base = eventStore.event(withIdentifier: id) else { return nil }
        guard let occurrence, base.hasRecurrenceRules else { return base }
        let cal = Calendar.current
        // 회차가 다른 날로 옮겨졌을 수도 있어 앞뒤로 넉넉히 찾는다
        let start = cal.date(byAdding: .day, value: -3, to: cal.startOfDay(for: occurrence))!
        let end = cal.date(byAdding: .day, value: 5, to: start)!
        return events(from: start, to: end).first {
            $0.eventIdentifier == id &&
            abs(Self.originalOccurrence(of: $0).timeIntervalSince(occurrence)) < 1
        } ?? base
    }

    func eventExists(id: String) -> Bool {
        eventStore.event(withIdentifier: id) != nil
    }

    // MARK: - 쓰기

    /// 메모 내용을 이벤트에 써 넣는다. 새 이벤트면 기본 캘린더에 만든다.
    /// - Returns: 저장된 이벤트 (실패하면 nil)
    @discardableResult
    func save(note: Note, into existing: EKEvent?) -> EKEvent? {
        guard hasAccess, let start = note.startDate else { return nil }
        let event: EKEvent
        if let existing {
            event = existing
        } else {
            guard let cal = eventStore.defaultCalendarForNewEvents else {
                NSLog("기본 캘린더가 없습니다")
                return nil
            }
            event = EKEvent(eventStore: eventStore)
            event.calendar = cal
        }

        event.title = note.title.isEmpty ? "(제목 없음)" : note.title
        event.notes = note.body.isEmpty ? nil : note.body
        event.location = note.location
        event.isAllDay = note.isAllDay
        if note.isAllDay {
            let day = Calendar.current.startOfDay(for: start)
            event.startDate = day
            let endDay = note.endDate.map { Calendar.current.startOfDay(for: $0) } ?? day
            event.endDate = max(endDay, day)
        } else {
            event.startDate = start
            // 종료 시간이 없으면 1시간짜리
            let end = note.endDate ?? start.addingTimeInterval(3600)
            event.endDate = end > start ? end : start.addingTimeInterval(3600)
        }

        do {
            // 반복 일정은 이 회차만 수정
            try eventStore.save(event, span: .thisEvent, commit: true)
            return event
        } catch {
            NSLog("캘린더 저장 실패: \(error)")
            return nil
        }
    }

    func delete(_ event: EKEvent) {
        do {
            try eventStore.remove(event, span: .thisEvent, commit: true)
        } catch {
            NSLog("캘린더 삭제 실패: \(error)")
        }
    }
}
