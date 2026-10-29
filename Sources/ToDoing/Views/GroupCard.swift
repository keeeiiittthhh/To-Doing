import SwiftUI
import ToDoingCore

/// One group as a glass card: its name, its checklist, and a line to add a task.
struct GroupCard: View {
    @EnvironmentObject private var store: TaskStore
    @AppStorage(SettingsKey.tint) private var tint = 0.15
    @AppStorage(SettingsKey.clearGlass) private var clearGlass = true

    let group: TaskGroup
    /// Set for cards tucked behind the front card, so they're exactly as tall as it.
    var forcedHeight: CGFloat?
    /// Tucked behind the front card: only the glass shows, so its text doesn't ghost through.
    var isBehind = false
    var onHeightChange: ((CGFloat) -> Void)?

    @State private var renaming = false
    @State private var draftName = ""
    @State private var confirmingDelete = false
    @State private var newTask = ""
    @FocusState private var nameFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            header
            ForEach(group.tasks) { TaskRow(task: $0, groupID: group.id) }
            addField
        }
        .opacity(isBehind ? 0 : 1)
        .padding(12)
        .frame(width: FloatingPanel.contentWidth, alignment: .topLeading)
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { onHeightChange?($0) }
        .frame(height: forcedHeight, alignment: .top)
        .clipped()
        .glassPanel(clear: clearGlass, tint: tint, cornerRadius: 18)
    }

    private var header: some View {
        HStack(spacing: 6) {
            if renaming {
                TextField("Group name", text: $draftName)
                    .textFieldStyle(.plain)
                    .font(.system(size: 14, weight: .semibold))
                    .focused($nameFocused)
                    .onSubmit { store.renameGroup(group.id, to: draftName); renaming = false }
                    .onExitCommand { renaming = false }
            } else {
                Text(group.name)
                    .font(.system(size: 14, weight: .semibold))
                    .lineLimit(1)
                    .onTapGesture(count: 2) {
                        draftName = group.name
                        renaming = true
                        nameFocused = true
                    }
                    .help("Double-click to rename")
            }

            Spacer()
            Text("\(group.tasks.count - group.remainingCount)/\(group.tasks.count)")
                .font(.system(size: 11, weight: .medium).monospacedDigit())
                .padding(.horizontal, 7)
                .padding(.vertical, 2)
                .background(Color.primary.opacity(0.08), in: Capsule())
                .foregroundStyle(.secondary)
                .contentTransition(.numericText())

            if confirmingDelete {
                Button("Delete?") { withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { store.deleteGroup(group.id) } }
                    .buttonStyle(.plain)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color.red)
            } else {
                IconButton(systemName: "trash", help: "Delete group") {
                    confirmingDelete = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 3) { confirmingDelete = false }
                }
                .foregroundStyle(.secondary)
            }
        }
        .padding(.bottom, 4)
    }

    private var addField: some View {
        HStack(spacing: 8) {
            Image(systemName: "plus")
                .font(.system(size: 11, weight: .semibold))
                .frame(width: 16)
                .foregroundStyle(.secondary)
            TextField("Add a task", text: $newTask)
                .textFieldStyle(.plain)
                .font(.system(size: 13))
                .onSubmit {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                        if store.addTask(newTask, to: group.id) { newTask = "" }
                    }
                }
        }
        .padding(.horizontal, 4)
        .padding(.top, 4)
    }
}
