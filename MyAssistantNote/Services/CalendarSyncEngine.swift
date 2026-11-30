import Foundation
import EventKit

/// 메모 ↔ 캘린더 양방향 동기화.
/// - 캘린더 → 메모: 기간 안의 일정마다 메모 1장 (중복 방지: eventIdentifier + 회차 시작 시간)
/// - 메모 → 캘린더: 날짜가 있는 메모를 기본 캘린더에 등록·수정
/// - 충돌: 마지막으로 수정한 쪽이 이긴다 (note.updatedAt vs event.lastModifiedDate)
final class CalendarSyncEngine {
    private let store: NoteStore
    private let calendar: CalendarService

    /// 동기화가 끝난 뒤 호출 (새 메모 창 띄우기·자동 배치용)
    var onSyncFinished: (() -> Void)?

    private var timer: Timer?
    private var changeWorkItem: DispatchWorkItem?
    private var pushWorkItems: [UUID: DispatchWorkItem] = [:]
    private var observers: [NSObjectProtocol] = []

    init(store: NoteStore, calendar: CalendarService) {
        self.store = store
        self.calendar = calendar
    }

    // MARK: - 시작

    func start() {
        let nc = NotificationCenter.default
        // 캘린더 앱에서 바꾸면 곧바로 반영 (알림이 연달아 오므로 1초 모아서 처리)
        observers.append(nc.addObserver(forName: .EKEventStoreChanged, object: calendar.eventStore, queue: .main) { [weak self] _ in
            self?.scheduleSync(after: 1)
        })
        // 날짜가 바뀌면(자정) 지난 일정 정리 + 새 날짜 일정 불러오기
        observers.append(nc.addObserver(forName: .NSCalendarDayChanged, object: nil, queue: .main) { [weak self] _ in
            self?.syncNow()
        })
        // 15분마다 한 번
        timer = Timer.scheduledTimer(withTimeInterval: 15 * 60, repeats: true) { [weak self] _ in
            self?.syncNow()
        }

        if calendar.status == .notDetermined {
            calendar.requestAccess { [weak self] _ in self?.syncNow() }
        } else {
            syncNow()
        }
    }

    func scheduleSync(after delay: TimeInterval) {
        changeWorkItem?.cancel()
        let item = DispatchWorkItem { [weak self] in self?.syncNow() }
        changeWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: item)
    }

    // MARK: - 캘린더 → 메모

    func syncNow() {
        store.purgeOldTrash()
        calendar.refreshStatus()
        guard calendar.hasAccess else {
            trashPastEventNotes()
            onSyncFinished?()
            return
        }

        let cal = Calendar.current
        let rangeStart = cal.startOfDay(for: Date())
        let rangeEnd = cal.date(byAdding: .day, value: store.settings.autoCreateRange.days, to: rangeStart)!
        let events = calendar.events(from: rangeStart, to: rangeEnd)

        var seenNoteIDs = Set<UUID>()
        let fetchedIDs = Set(events.compactMap(\.eventIdentifier))

        for event in events {
            guard let eventID = event.eventIdentifier else { continue }
            let occurrence = CalendarService.originalOccurrence(of: event)

            if let note = matchingNote(for: event, eventID: eventID, occurrence: occurrence,
                                       fetchedIDs: fetchedIDs, excluding: seenNoteIDs) {
                seenNoteIDs.insert(note.id)
                // ID가 바뀌었거나 보조 ID가 아직 없으면 연결 정보를 최신으로 맞춘다
                let externalID = event.calendarItemExternalIdentifier
                if note.calendarEventID != eventID
                    || (note.calendarExternalID == nil && externalID != nil)
                    || abs((note.eventOccurrenceDate ?? .distantPast).timeIntervalSince(occurrence)) >= 1 {
                    store.update(note.id, touch: false) {
                        $0.calendarEventID = eventID
                        $0.calendarExternalID = externalID
                        $0.eventOccurrenceDate = occurrence
                    }
                }
                if note.isTrashed { continue }           // 지운 메모는 되살리지 않음
                let eventModified = event.lastModifiedDate ?? .distantPast
                if eventModified > note.updatedAt.addingTimeInterval(1) {
                    apply(event, to: note.id, modified: eventModified)
                }
            } else if store.settings.calendarAutoCreate {
                // 방금 만든 메모도 '확인한 메모'에 넣어야 아래 삭제 검사에서 휴지통으로 가지 않는다
                seenNoteIDs.insert(createNote(from: event, occurrence: occurrence))
            }
        }

        // 캘린더에서 지워진 일정 → 메모를 휴지통으로
        for note in store.activeNotes {
            guard let eventID = note.calendarEventID, !seenNoteIDs.contains(note.id) else { continue }
            guard let base = calendar.eventStore.event(withIdentifier: eventID) else {
                store.moveToTrash(note.id)
                continue
            }
            if base.hasRecurrenceRules || base.isDetached {
                // 반복 일정의 한 회차가 기간 안인데 목록에 없으면 그 회차만 삭제된 것
                if let occ = note.eventOccurrenceDate, occ >= rangeStart, occ < rangeEnd, note.source == .calendar {
                    store.moveToTrash(note.id)
                }
            } else {
                // 기간 밖으로 옮겨진 일정: 내용만 맞춰 준다
                let modified = base.lastModifiedDate ?? .distantPast
                if modified > note.updatedAt.addingTimeInterval(1) {
                    apply(base, to: note.id, modified: modified)
                }
            }
        }

        trashPastEventNotes()
        onSyncFinished?()
    }

    /// 반복 일정의 '이름표': 따로 수정된 회차는 ID 끝에 "/RID=…"가 붙으므로 그 앞부분만 쓴다.
    static func seriesKey(_ id: String) -> String {
        id.components(separatedBy: "/RID=")[0]
    }

    /// 이 일정에 해당하는 메모를 찾는다.
    /// - fetchedIDs: 이번에 불러온 일정들의 ID (연결된 일정이 사라진 메모를 알아보는 데 씀)
    /// - excluding: 이번 동기화에서 이미 다른 일정과 짝지어진 메모
    private func matchingNote(for event: EKEvent, eventID: String, occurrence: Date,
                              fetchedIDs: Set<String>, excluding: Set<UUID>) -> Note? {
        // 따로 수정된 회차는 hasRecurrenceRules가 false로 나오므로 isDetached도 함께 본다
        let recurring = event.hasRecurrenceRules || event.isDetached
        func sameTime(_ a: Date?, _ b: Date?) -> Bool {
            guard let a, let b else { return false }
            return abs(a.timeIntervalSince(b)) < 1
        }
        let candidates = store.notes.filter { $0.calendarEventID != nil && !excluding.contains($0.id) }

        // 1차: eventIdentifier가 같음 (+ 반복 일정이면 원래 회차도 같음)
        if let note = candidates.first(where: { note in
            guard note.calendarEventID == eventID else { return false }
            // 반복 일정만 회차로 구분. 단일 일정은 시간이 바뀌어도 같은 메모.
            guard recurring else { return true }
            guard note.eventOccurrenceDate != nil else { return note.source == .manual }
            return sameTime(note.eventOccurrenceDate, occurrence)
        }) {
            return note
        }

        guard recurring else {
            // 단일 일정: ID가 바뀌었으면 보조 ID로 다시 찾는다
            guard let externalID = event.calendarItemExternalIdentifier else { return nil }
            return candidates.first { $0.calendarExternalID == externalID }
        }

        // 2차: 따로 수정된 회차 — 같은 반복 일정(이름표 동일) + 같은 원래 회차
        let key = Self.seriesKey(eventID)
        if let note = candidates.first(where: {
            $0.calendarEventID.map(Self.seriesKey) == key && sameTime($0.eventOccurrenceDate, occurrence)
        }) {
            return note
        }

        // 3차: 반복 일정이 둘로 쪼개져 ID가 완전히 바뀐 경우 —
        //      연결된 일정이 사라진 메모 중 원래 회차와 시작 시간이 모두 같은 것
        return candidates.first { note in
            guard note.source == .calendar, let id = note.calendarEventID, !fetchedIDs.contains(id) else { return false }
            return sameTime(note.eventOccurrenceDate, occurrence) && sameTime(note.startDate, event.startDate)
        }
    }

    @discardableResult
    private func createNote(from event: EKEvent, occurrence: Date) -> UUID {
        var note = Note(
            title: event.title ?? "",
            body: event.notes ?? "",
            categoryID: store.calendarCategoryID,
            fontStyle: store.settings.defaultFontStyle,
            frame: CGRect(x: 0, y: 0, width: 240, height: 170),
            startDate: event.startDate,
            endDate: event.endDate,
            isAllDay: event.isAllDay,
            location: (event.location?.isEmpty ?? true) ? nil : event.location,
            calendarEventID: event.eventIdentifier,
            calendarExternalID: event.calendarItemExternalIdentifier,
            eventOccurrenceDate: occurrence,
            source: .calendar
        )
        note.updatedAt = event.lastModifiedDate ?? Date()
        store.add(note)
        return note.id
    }

    private func apply(_ event: EKEvent, to noteID: UUID, modified: Date) {
        store.update(noteID, touch: false) { n in
            n.title = event.title ?? ""
            n.body = event.notes ?? ""
            n.startDate = event.startDate
            n.endDate = event.endDate
            n.isAllDay = event.isAllDay
            n.location = (event.location?.isEmpty ?? true) ? nil : event.location
            n.eventOccurrenceDate = CalendarService.originalOccurrence(of: event)
            n.updatedAt = modified
        }
    }

    /// 끝난 날이 어제 이전인 '자동 생성 일정 메모'를 휴지통으로 (설정에서 끌 수 있음)
    private func trashPastEventNotes() {
        guard store.settings.autoTrashPastEvents else { return }
        let today = Calendar.current.startOfDay(for: Date())
        for note in store.activeNotes where note.source == .calendar {
            guard let end = note.endDate ?? note.startDate else { continue }
            // 종일 일정은 endDate가 다음 날 0시로 올 때가 있어 1초 빼서 비교
            if end.addingTimeInterval(-1) < today {
                store.moveToTrash(note.id)
            }
        }
    }

    // MARK: - 메모 → 캘린더

    /// 메모를 고칠 때마다 부르면 1.5초 모아서 캘린더에 반영한다.
    func notePushRequested(_ id: UUID) {
        pushWorkItems[id]?.cancel()
        let item = DispatchWorkItem { [weak self] in
            self?.pushWorkItems[id] = nil
            self?.push(id)
        }
        pushWorkItems[id] = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5, execute: item)
    }

    func flushPendingPushes() {
        for (id, item) in pushWorkItems {
            item.cancel()
            push(id)
        }
        pushWorkItems.removeAll()
    }

    private func push(_ id: UUID) {
        guard calendar.hasAccess, let note = store.note(id), !note.isTrashed else { return }

        let existing = note.calendarEventID.flatMap { calendar.event(id: $0, occurrence: note.eventOccurrenceDate) }

        guard note.startDate != nil else {
            // 직접 만든 메모에서 날짜를 지우면 연결된 일정도 지운다
            if note.source == .manual, let existing {
                calendar.delete(existing)
                store.update(id, touch: false) {
                    $0.calendarEventID = nil
                    $0.eventOccurrenceDate = nil
                }
            }
            return
        }

        if let saved = calendar.save(note: note, into: existing) {
            store.update(id, touch: false) { n in
                n.calendarEventID = saved.eventIdentifier
                n.calendarExternalID = saved.calendarItemExternalIdentifier
                n.eventOccurrenceDate = CalendarService.originalOccurrence(of: saved)
                if let m = saved.lastModifiedDate, m > n.updatedAt { n.updatedAt = m }
            }
        }
    }

    /// 메모를 삭제할 때 연결된 일정도 지운다.
    func deleteLinkedEvent(of note: Note) {
        guard calendar.hasAccess, let eid = note.calendarEventID,
              let event = calendar.event(id: eid, occurrence: note.eventOccurrenceDate) else { return }
        calendar.delete(event)
    }

    func hasLinkedEvent(_ note: Note) -> Bool {
        guard calendar.hasAccess, let eid = note.calendarEventID else { return false }
        return calendar.eventExists(id: eid)
    }
}
