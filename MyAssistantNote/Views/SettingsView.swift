import SwiftUI
import ServiceManagement

struct SettingsView: View {
    @ObservedObject var store: NoteStore
    @ObservedObject var calendar: CalendarService
    var onCalendarSettingsChanged: () -> Void

    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    @State private var loginError: String?

    var body: some View {
        Form {
            Section("새 메모") {
                Picker("기본 글꼴", selection: $store.settings.defaultFontStyle) {
                    Text("✍️ 손글씨").tag(NoteFontStyle.handwriting)
                    Text("🔤 시스템").tag(NoteFontStyle.system)
                }
            }

            Section("카테고리") {
                ForEach($store.categories) { $cat in
                    HStack {
                        Circle().fill(cat.defaultColor.color).frame(width: 14, height: 14)
                        TextField("이름", text: $cat.name)
                            .textFieldStyle(.roundedBorder)
                        Picker("", selection: $cat.defaultColor) {
                            ForEach(NoteColor.allCases) { c in Text(c.koreanName).tag(c) }
                        }
                        .labelsHidden()
                        .frame(width: 100)
                    }
                }
                Picker("캘린더 자동 메모 카테고리", selection: Binding(
                    get: { store.calendarCategoryID },
                    set: { store.settings.calendarCategoryID = $0 })) {
                    ForEach(store.categories) { Text($0.name).tag($0.id) }
                }
            }

            Section("캘린더 연동") {
                LabeledContent("권한 상태", value: calendar.statusText)
                if !calendar.hasAccess {
                    Button("권한 다시 요청") {
                        if calendar.status == .notDetermined {
                            calendar.requestAccess { _ in onCalendarSettingsChanged() }
                        } else {
                            calendar.openPrivacySettings()
                        }
                    }
                    Text("거부한 적이 있으면 시스템 설정 › 개인정보 보호 및 보안 › 캘린더에서 '나만의 비서노트'를 켜 주세요. 캘린더 기능만 꺼지고 메모는 그대로 쓸 수 있습니다.")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Toggle("캘린더 일정을 메모로 자동 생성", isOn: $store.settings.calendarAutoCreate)
                Picker("자동 생성 기간", selection: $store.settings.autoCreateRange) {
                    ForEach(AutoCreateRange.allCases) { Text($0.label).tag($0) }
                }
                .disabled(!store.settings.calendarAutoCreate)
                Toggle("지난 일정 메모는 다음 날 자동으로 휴지통에", isOn: $store.settings.autoTrashPastEvents)
            }

            Section("실행") {
                Toggle("로그인할 때 자동 실행", isOn: Binding(
                    get: { launchAtLogin },
                    set: { setLaunchAtLogin($0) }))
                if let loginError {
                    Text(loginError).font(.caption).foregroundStyle(.red)
                }
            }

            Section {
                Text("메모 저장 위치: ~/Library/Application Support/MyAssistantNote/notes.json")
                    .font(.caption).foregroundStyle(.secondary)
                    .textSelection(.enabled)
            }
        }
        .formStyle(.grouped)
        .frame(width: 480, height: 640)
        .onChange(of: store.settings.calendarAutoCreate) { onCalendarSettingsChanged() }
        .onChange(of: store.settings.autoCreateRange) { onCalendarSettingsChanged() }
        .onChange(of: store.settings.autoTrashPastEvents) { onCalendarSettingsChanged() }
        .onAppear { calendar.refreshStatus() }
    }

    private func setLaunchAtLogin(_ on: Bool) {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            loginError = nil
        } catch {
            loginError = "설정하지 못했어요: \(error.localizedDescription) (앱을 /Applications에 설치한 뒤 다시 시도해 주세요)"
        }
        launchAtLogin = SMAppService.mainApp.status == .enabled
    }
}

/// 최근 삭제한 메모 (7일 보관)
struct TrashView: View {
    @ObservedObject var store: NoteStore

    private static let dateFormat: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ko_KR")
        f.dateFormat = "M월 d일 a h:mm"
        return f
    }()

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if store.trashedNotes.isEmpty {
                Text("휴지통이 비어 있어요.")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(store.trashedNotes) { note in
                        HStack(spacing: 10) {
                            RoundedRectangle(cornerRadius: 3)
                                .fill(store.color(for: note).color)
                                .frame(width: 16, height: 16)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(note.title.isEmpty ? "(제목 없음)" : note.title).lineLimit(1)
                                Text("삭제: \(note.deletedAt.map { Self.dateFormat.string(from: $0) } ?? "")")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button("되살리기") { store.restore(note.id) }
                            Button("영구 삭제", role: .destructive) { store.deletePermanently(note.id) }
                        }
                    }
                }
            }
            Divider()
            HStack {
                Text("삭제한 메모는 7일 뒤 자동으로 사라집니다.").font(.caption).foregroundStyle(.secondary)
                Spacer()
                Button("휴지통 비우기") { store.emptyTrash() }
                    .disabled(store.trashedNotes.isEmpty)
            }
            .padding(10)
        }
        .frame(width: 460, height: 380)
    }
}
