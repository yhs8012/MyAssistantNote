import Foundation
import Combine

/// 메모·카테고리·설정을 들고 있고, notes.json으로 저장/불러오기를 맡는다.
final class NoteStore: ObservableObject {
    @Published private(set) var notes: [Note] = []
    @Published var categories: [Category] = [] { didSet { scheduleSave() } }
    @Published var settings: AppSettings = AppSettings() { didSet { scheduleSave() } }

    /// 사용자가 메모 내용(제목·본문·일정)을 바꿨을 때 → 캘린더 반영용
    var onNoteContentEdited: ((UUID) -> Void)?

    private var saveWorkItem: DispatchWorkItem?
    private let saveDelay: TimeInterval = 0.5   // 디바운스 0.5초
    private var isLoading = false

    static let trashRetention: TimeInterval = 7 * 24 * 60 * 60

    let fileURL: URL = {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("MyAssistantNote", isDirectory: true)
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        return base.appendingPathComponent("notes.json")
    }()

    init() { load() }

    // MARK: - 조회

    var activeNotes: [Note] { notes.filter { !$0.isTrashed } }
    var trashedNotes: [Note] {
        notes.filter { $0.isTrashed }.sorted { ($0.deletedAt ?? .distantPast) > ($1.deletedAt ?? .distantPast) }
    }

    func note(_ id: UUID) -> Note? { notes.first { $0.id == id } }

    func category(_ id: UUID) -> Category? { categories.first { $0.id == id } }

    var calendarCategoryID: UUID {
        if let id = settings.calendarCategoryID, category(id) != nil { return id }
        return categories.first { $0.defaultColor == .rose }?.id ?? categories[0].id
    }

    var defaultManualCategoryID: UUID { categories.first?.id ?? calendarCategoryID }

    /// 메모에 실제로 칠할 색: 메모별 색 → 없으면 카테고리 기본 색
    func color(for note: Note) -> NoteColor {
        note.customColor ?? category(note.categoryID)?.defaultColor ?? .lemon
    }

    // MARK: - 변경

    func add(_ note: Note) {
        notes.append(note)
        scheduleSave()
    }

    /// - Parameters:
    ///   - touch: true면 updatedAt을 지금으로 (충돌 비교에 쓰임). 창 위치만 바뀔 땐 false.
    ///   - contentEdit: true면 캘린더에 반영하라고 알린다.
    func update(_ id: UUID, touch: Bool = true, contentEdit: Bool = false, _ change: (inout Note) -> Void) {
        guard let idx = notes.firstIndex(where: { $0.id == id }) else { return }
        var n = notes[idx]
        change(&n)
        if n == notes[idx] { return }
        if touch { n.updatedAt = Date() }
        notes[idx] = n
        scheduleSave()
        if contentEdit { onNoteContentEdited?(id) }
    }

    func moveToTrash(_ id: UUID) {
        update(id, touch: false) { $0.deletedAt = Date() }
    }

    func restore(_ id: UUID) {
        update(id, touch: false) { $0.deletedAt = nil }
    }

    func deletePermanently(_ id: UUID) {
        notes.removeAll { $0.id == id }
        scheduleSave()
    }

    func emptyTrash() {
        notes.removeAll { $0.isTrashed }
        scheduleSave()
    }

    /// 휴지통에서 7일이 지난 메모를 영구 삭제
    func purgeOldTrash() {
        let limit = Date().addingTimeInterval(-Self.trashRetention)
        let before = notes.count
        notes.removeAll { ($0.deletedAt ?? .distantFuture) < limit }
        if notes.count != before { scheduleSave() }
    }

    // MARK: - 저장 / 불러오기

    private func load() {
        isLoading = true
        defer { isLoading = false }

        guard let data = try? Data(contentsOf: fileURL) else {
            categories = Category.defaults()
            settings = AppSettings()
            settings.calendarCategoryID = categories.first { $0.defaultColor == .rose }?.id
            saveNow()
            return
        }
        do {
            let file = try Self.decoder.decode(StoreFile.self, from: data)
            notes = file.notes
            categories = file.categories.isEmpty ? Category.defaults() : file.categories
            settings = file.settings
        } catch {
            // 파일이 깨졌으면 지우지 않고 따로 보관한 뒤 새로 시작 (데이터 유실 방지)
            let stamp = Int(Date().timeIntervalSince1970)
            let backup = fileURL.deletingLastPathComponent().appendingPathComponent("notes.broken-\(stamp).json")
            try? FileManager.default.copyItem(at: fileURL, to: backup)
            NSLog("notes.json 읽기 실패, 백업: \(backup.path) — \(error)")
            categories = Category.defaults()
            settings = AppSettings()
        }
    }

    func scheduleSave() {
        guard !isLoading else { return }
        saveWorkItem?.cancel()
        let item = DispatchWorkItem { [weak self] in self?.saveNow() }
        saveWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + saveDelay, execute: item)
    }

    /// 임시 파일에 먼저 쓰고, 성공했을 때만 기존 파일과 교체한다.
    func saveNow() {
        saveWorkItem?.cancel()
        saveWorkItem = nil
        let file = StoreFile(notes: notes, categories: categories, settings: settings)
        do {
            let data = try Self.encoder.encode(file)
            let tmp = fileURL.deletingLastPathComponent()
                .appendingPathComponent("notes.\(UUID().uuidString).tmp")
            try data.write(to: tmp)
            if FileManager.default.fileExists(atPath: fileURL.path) {
                _ = try FileManager.default.replaceItemAt(fileURL, withItemAt: tmp)
            } else {
                try FileManager.default.moveItem(at: tmp, to: fileURL)
            }
        } catch {
            NSLog("저장 실패 (기존 파일은 그대로 둠): \(error)")
        }
    }

    private static let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        e.dateEncodingStrategy = .iso8601
        return e
    }()

    private static let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }()
}
