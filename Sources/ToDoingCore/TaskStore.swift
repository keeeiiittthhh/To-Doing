import Foundation

public struct TaskItem: Codable, Identifiable, Equatable {
    public var id: UUID
    public var title: String
    public var isDone: Bool
    public var createdAt: Date

    public init(title: String) {
        self.id = UUID()
        self.title = title
        self.isDone = false
        self.createdAt = Date()
    }
}

public struct TaskGroup: Codable, Identifiable, Equatable {
    public var id: UUID
    public var name: String
    public var isCollapsed: Bool
    public var tasks: [TaskItem]

    public init(name: String) {
        self.id = UUID()
        self.name = name
        self.isCollapsed = false
        self.tasks = []
    }

    public var remainingCount: Int { tasks.filter { !$0.isDone }.count }
}

/// Holds all groups and tasks, and keeps them saved as JSON on disk.
@MainActor
public final class TaskStore: ObservableObject {
    @Published public private(set) var groups: [TaskGroup] {
        didSet { scheduleSave() }
    }

    private let fileURL: URL
    private var pendingSave: DispatchWorkItem?

    public nonisolated static var defaultURL: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("ToDoing", isDirectory: true).appendingPathComponent("data.json")
    }

    public init(fileURL: URL = TaskStore.defaultURL) {
        self.fileURL = fileURL
        let loaded = (try? Data(contentsOf: fileURL)).flatMap { try? JSONDecoder().decode([TaskGroup].self, from: $0) }
        self.groups = (loaded?.isEmpty == false) ? loaded! : [TaskGroup(name: "General")]
    }

    // MARK: Tasks

    @discardableResult
    public func addTask(_ title: String, to groupID: UUID) -> Bool {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let g = index(of: groupID) else { return false }
        groups[g].tasks.append(TaskItem(title: trimmed))
        return true
    }

    public func toggleTask(_ taskID: UUID, in groupID: UUID) {
        guard let (g, t) = index(of: taskID, in: groupID) else { return }
        groups[g].tasks[t].isDone.toggle()
    }

    public func renameTask(_ taskID: UUID, in groupID: UUID, to title: String) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let (g, t) = index(of: taskID, in: groupID) else { return }
        groups[g].tasks[t].title = trimmed
    }

    public func deleteTask(_ taskID: UUID, in groupID: UUID) {
        guard let (g, t) = index(of: taskID, in: groupID) else { return }
        groups[g].tasks.remove(at: t)
    }

    // MARK: Groups

    @discardableResult
    public func addGroup(_ name: String) -> UUID? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let group = TaskGroup(name: trimmed)
        groups.append(group)
        return group.id
    }

    public func renameGroup(_ groupID: UUID, to name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let g = index(of: groupID) else { return }
        groups[g].name = trimmed
    }

    /// Deletes a group and its tasks. There is always at least one group left.
    public func deleteGroup(_ groupID: UUID) {
        guard let g = index(of: groupID) else { return }
        groups.remove(at: g)
        if groups.isEmpty { groups = [TaskGroup(name: "General")] }
    }

    public func toggleCollapsed(_ groupID: UUID) {
        guard let g = index(of: groupID) else { return }
        groups[g].isCollapsed.toggle()
    }

    // MARK: Persistence

    public func saveNow() {
        pendingSave?.cancel()
        pendingSave = nil
        do {
            try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            try encoder.encode(groups).write(to: fileURL, options: .atomic)
        } catch {
            NSLog("ToDoing: failed to save tasks: \(error)")
        }
    }

    private func scheduleSave() {
        pendingSave?.cancel()
        let work = DispatchWorkItem { [weak self] in
            MainActor.assumeIsolated { self?.saveNow() }
        }
        pendingSave = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3, execute: work)
    }

    // MARK: Helpers

    private func index(of groupID: UUID) -> Int? {
        groups.firstIndex { $0.id == groupID }
    }

    private func index(of taskID: UUID, in groupID: UUID) -> (Int, Int)? {
        guard let g = index(of: groupID),
              let t = groups[g].tasks.firstIndex(where: { $0.id == taskID }) else { return nil }
        return (g, t)
    }
}
