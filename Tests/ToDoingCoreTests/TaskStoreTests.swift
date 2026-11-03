import XCTest
@testable import ToDoingCore

@MainActor
final class TaskStoreTests: XCTestCase {
    private var url: URL!

    override func setUp() {
        url = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathComponent("data.json")
    }

    func testStartsWithOneGroup() {
        let store = TaskStore(fileURL: url)
        XCTAssertEqual(store.groups.map(\.name), ["General"])
    }

    func testAddToggleRenameDeleteTask() {
        let store = TaskStore(fileURL: url)
        let g = store.groups[0].id
        XCTAssertFalse(store.addTask("   ", to: g))
        XCTAssertTrue(store.addTask(" Buy milk ", to: g))
        let t = store.groups[0].tasks[0].id
        XCTAssertEqual(store.groups[0].tasks[0].title, "Buy milk")

        store.toggleTask(t, in: g)
        XCTAssertTrue(store.groups[0].tasks[0].isDone)
        XCTAssertEqual(store.groups[0].remainingCount, 0)

        store.renameTask(t, in: g, to: "Buy oat milk")
        XCTAssertEqual(store.groups[0].tasks[0].title, "Buy oat milk")

        store.deleteTask(t, in: g)
        XCTAssertTrue(store.groups[0].tasks.isEmpty)
    }

    func testGroups() {
        let store = TaskStore(fileURL: url)
        XCTAssertNil(store.addGroup(""))
        let work = store.addGroup("Work")!
        store.addTask("Ship it", to: work)
        store.renameGroup(work, to: "Job")
        XCTAssertEqual(store.groups[1].name, "Job")
        store.toggleCollapsed(work)
        XCTAssertTrue(store.groups[1].isCollapsed)

        store.deleteGroup(work)
        XCTAssertEqual(store.groups.count, 1)
        store.deleteGroup(store.groups[0].id)
        XCTAssertEqual(store.groups.count, 1, "always keeps one group")
    }

    func testPinning() {
        let store = TaskStore(fileURL: url)
        let general = store.groups[0].id
        let work = store.addGroup("Work")!
        store.addTask("Buy milk", to: general)
        store.addTask("Ship it", to: work, pinned: true)
        let milk = store.groups[0].tasks[0].id

        XCTAssertEqual(store.pinnedTasks.map(\.task.title), ["Ship it"])

        store.togglePinned(milk, in: general)
        XCTAssertEqual(store.pinnedTasks.map(\.task.title), ["Buy milk", "Ship it"], "in group order")
        XCTAssertEqual(store.pinnedTasks[0].groupID, general, "a pinned task remembers its group")

        store.togglePinned(milk, in: general)
        XCTAssertEqual(store.pinnedTasks.map(\.task.title), ["Ship it"])
    }

    func testReadsTasksSavedBeforePinning() throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let legacy = """
        [{"id":"\(UUID().uuidString)","name":"General","isCollapsed":false,
          "tasks":[{"id":"\(UUID().uuidString)","title":"Buy milk","isDone":false,"createdAt":0}]}]
        """
        try Data(legacy.utf8).write(to: url)

        let store = TaskStore(fileURL: url)
        XCTAssertEqual(store.groups[0].tasks.map(\.title), ["Buy milk"])
        XCTAssertFalse(store.groups[0].tasks[0].isPinned)
        XCTAssertTrue(store.pinnedTasks.isEmpty)
    }

    func testSetsAsideAnUnreadableFile() throws {
        let folder = url.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data("not json".utf8).write(to: url)

        let store = TaskStore(fileURL: url)
        XCTAssertEqual(store.groups.map(\.name), ["General"])
        store.saveNow()

        let backups = try FileManager.default.contentsOfDirectory(atPath: folder.path).filter { $0.contains("unreadable") }
        XCTAssertEqual(backups.count, 1)
        XCTAssertEqual(try String(contentsOf: folder.appendingPathComponent(backups[0]), encoding: .utf8), "not json")
    }

    func testPersistsAcrossLaunches() {
        let store = TaskStore(fileURL: url)
        let work = store.addGroup("Work")!
        store.addTask("Review deck", to: work)
        store.toggleTask(store.groups[1].tasks[0].id, in: work)
        store.saveNow()

        let reloaded = TaskStore(fileURL: url)
        XCTAssertEqual(reloaded.groups, store.groups)
    }
}
