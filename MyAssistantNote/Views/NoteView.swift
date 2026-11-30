import SwiftUI

/// 메모 창에서 앱 쪽에 부탁하는 일들 (삭제 확인 창 등)
final class NoteActions {
    var requestDelete: (UUID) -> Void = { _ in }
}

/// 포스트잇 1장의 화면
struct NoteView: View {
    let noteID: UUID
    @ObservedObject var store: NoteStore
    let actions: NoteActions

    @State private var showColors = false
    @State private var showDate = false

    var body: some View {
        if let note = store.note(noteID) {
            content(note)
        } else {
            Color.clear
        }
    }

    private func content(_ note: Note) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            topBar(note)

            if note.hasSchedule {
                Text(ScheduleFormat.line(for: note))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Color.noteText.opacity(0.75))
                    .lineLimit(2)
                    .padding(.horizontal, 10)
            }

            TextField("제목", text: binding(\.title))
                .textFieldStyle(.plain)
                .font(NoteFonts.font(note.fontStyle, size: 15, bold: true))
                .padding(.horizontal, 10)

            TextEditor(text: binding(\.body))
                .scrollContentBackground(.hidden)
                .font(NoteFonts.font(note.fontStyle, size: 13))
                .padding(.horizontal, 5)
                .padding(.bottom, 6)
        }
        .foregroundStyle(Color.noteText)
        .tint(Color.noteText)
        .background(store.color(for: note).color)
        .ignoresSafeArea()
    }

    // MARK: 상단 바: 카테고리 · 🎨 · Aa · 📅 · 📌 · ×

    private func topBar(_ note: Note) -> some View {
        HStack(spacing: 6) {
            categoryMenu(note)

            barButton("paintpalette", help: "메모 색 고르기") { showColors.toggle() }
                .popover(isPresented: $showColors, arrowEdge: .bottom) {
                    ColorChooser(noteID: noteID, store: store)
                }

            barButton("textformat",
                      help: note.fontStyle == .handwriting ? "깔끔한 글꼴로 보기" : "손글씨로 보기") {
                store.update(noteID, touch: false) { $0.fontStyle = $0.fontStyle.toggled }
            }

            barButton(note.hasSchedule ? "calendar.badge.clock" : "calendar",
                      help: "날짜·시간 지정 (캘린더에 등록)") { showDate.toggle() }
                .popover(isPresented: $showDate, arrowEdge: .bottom) {
                    ScheduleEditor(noteID: noteID, store: store)
                }

            barButton(note.alwaysOnTop ? "pin.fill" : "pin",
                      help: note.alwaysOnTop ? "바탕화면에 붙이기" : "항상 위에 띄우기") {
                store.update(noteID, touch: false) { $0.alwaysOnTop.toggle() }
            }

            Spacer(minLength: 0)

            barButton("xmark", help: "메모 삭제") { actions.requestDelete(noteID) }
        }
        .padding(.horizontal, 8)
        .padding(.top, 6)
        .frame(height: 28)
    }

    private func categoryMenu(_ note: Note) -> some View {
        Menu {
            ForEach(store.categories) { cat in
                Button {
                    store.update(noteID, touch: false) { $0.categoryID = cat.id }
                } label: {
                    if cat.id == note.categoryID {
                        Label(cat.name, systemImage: "checkmark")
                    } else {
                        Text(cat.name)
                    }
                }
            }
        } label: {
            Text(store.category(note.categoryID)?.name ?? "카테고리")
                .font(.system(size: 11, weight: .semibold))
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.visible)
        .fixedSize()
        .help("카테고리 선택")
    }

    private func barButton(_ symbol: String, help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 11, weight: .semibold))
                .frame(width: 18, height: 18)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(Color.noteText.opacity(0.7))
        .help(help)
    }

    private func binding(_ key: WritableKeyPath<Note, String>) -> Binding<String> {
        Binding(
            get: { store.note(noteID)?[keyPath: key] ?? "" },
            set: { value in
                // 감시 장치: 내용이 한 번에 통째로 비워지면 원인 추적용 기록을 남긴다 (메모 내용은 기록하지 않음)
                if value.isEmpty, let old = store.note(noteID)?[keyPath: key], old.count > 1 {
                    NSLog("[비서노트 감시] 메모 내용이 한 번에 비워짐 (이전 %d자)\n%@", old.count,
                          Thread.callStackSymbols.prefix(40).joined(separator: "\n"))
                }
                store.update(noteID, contentEdit: true) { $0[keyPath: key] = value }
            }
        )
    }
}

// MARK: - 🎨 7색 고르기

struct ColorChooser: View {
    let noteID: UUID
    @ObservedObject var store: NoteStore

    var body: some View {
        let note = store.note(noteID)
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                ForEach(NoteColor.allCases) { c in
                    Button {
                        store.update(noteID, touch: false) { $0.customColor = c }
                    } label: {
                        Circle()
                            .fill(c.color)
                            .frame(width: 22, height: 22)
                            .overlay(Circle().stroke(Color.black.opacity(note.map { store.color(for: $0) } == c ? 0.6 : 0.15),
                                                     lineWidth: note.map { store.color(for: $0) } == c ? 2 : 1))
                    }
                    .buttonStyle(.plain)
                    .help(c.koreanName)
                }
            }
            Button("카테고리 색으로 되돌리기") {
                store.update(noteID, touch: false) { $0.customColor = nil }
            }
            .disabled(note?.customColor == nil)
        }
        .padding(12)
    }
}

// MARK: - 📅 날짜·시간

struct ScheduleEditor: View {
    let noteID: UUID
    @ObservedObject var store: NoteStore

    var body: some View {
        let note = store.note(noteID)
        let hasDate = note?.startDate != nil

        Form {
            Toggle("날짜 지정", isOn: Binding(
                get: { hasDate },
                set: { on in
                    edit { n in
                        if on {
                            let next = Calendar.current.nextDate(after: Date(), matching: DateComponents(minute: 0),
                                                                 matchingPolicy: .nextTime) ?? Date()
                            n.startDate = next
                            n.endDate = next.addingTimeInterval(3600)
                        } else {
                            n.startDate = nil
                            n.endDate = nil
                            n.isAllDay = false
                        }
                    }
                }))

            if let note, let start = note.startDate {
                Toggle("종일", isOn: Binding(get: { note.isAllDay }, set: { v in edit { $0.isAllDay = v } }))

                DatePicker("시작", selection: Binding(
                    get: { start },
                    set: { v in
                        edit { n in
                            // 시작을 옮기면 종료도 같은 길이만큼 따라간다
                            let length = (n.endDate ?? start.addingTimeInterval(3600)).timeIntervalSince(start)
                            n.startDate = v
                            n.endDate = v.addingTimeInterval(max(length, note.isAllDay ? 0 : 900))
                        }
                    }),
                    displayedComponents: note.isAllDay ? [.date] : [.date, .hourAndMinute])

                DatePicker("종료", selection: Binding(
                    get: { note.endDate ?? start.addingTimeInterval(3600) },
                    set: { v in edit { $0.endDate = max(v, start) } }),
                    in: start...,
                    displayedComponents: note.isAllDay ? [.date] : [.date, .hourAndMinute])

                TextField("장소", text: Binding(
                    get: { note.location ?? "" },
                    set: { v in edit { $0.location = v.isEmpty ? nil : v } }))
            }

            Text(hasDate ? "기본 캘린더에 등록됩니다." : "날짜를 지정하면 캘린더에 일정이 만들어집니다.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .formStyle(.grouped)
        .frame(width: 300)
        .environment(\.locale, Locale(identifier: "ko_KR"))
    }

    private func edit(_ change: (inout Note) -> Void) {
        store.update(noteID, contentEdit: true, change)
    }
}

// MARK: - 시간·장소 한 줄 표시

enum ScheduleFormat {
    private static let day: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ko_KR")
        f.dateFormat = "M월 d일 (E)"
        return f
    }()
    private static let time: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ko_KR")
        f.dateFormat = "a h:mm"
        return f
    }()

    static func line(for note: Note) -> String {
        guard let start = note.startDate else { return "" }
        let cal = Calendar.current
        let dayText: String
        if cal.isDateInToday(start) { dayText = "오늘" }
        else if cal.isDateInTomorrow(start) { dayText = "내일" }
        else { dayText = day.string(from: start) }

        var text = dayText
        if note.isAllDay {
            text += " · 종일"
        } else {
            text += " \(time.string(from: start))"
            if let end = note.endDate { text += "–\(time.string(from: end))" }
        }
        if let loc = note.location, !loc.isEmpty { text += " · 📍\(loc)" }
        return text
    }
}
