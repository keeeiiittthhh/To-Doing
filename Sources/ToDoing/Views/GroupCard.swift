import SwiftUI
import ToDoingCore

/// One card of glass: its name, its checklist, and a line to add a task.
///
/// A card is either a group of its own, or the Pinned card at the front of the stack, which gathers the
/// pinned tasks from every group.
struct GroupCard: View {
    enum Source: Equatable, Identifiable {
        case pinned([TaskRef])
        case group(TaskGroup)

        var id: String {
            switch self {
            case .pinned: "pinned"
            case .group(let group): group.id.uuidString
            }
        }
    }

    @EnvironmentObject private var store: TaskStore
    @AppStorage(SettingsKey.tint) private var tint = 0.15
    @AppStorage(SettingsKey.clearGlass) private var clearGlass = true

    let source: Source
    /// Set for cards tucked behind the front card, so they're exactly as tall as it.
    var forcedHeight: CGFloat?
    /// Tucked behind the front card: only the glass shows, so its text doesn't ghost through.
    var isBehind = false
    var onHeightChange: ((CGFloat) -> Void)?

    @State private var renaming = false
    @State private var draftName = ""
    @State private var confirmingDelete = false
    @State private var hovering = false
    @State private var newTask = ""
    @FocusState private var nameFocused: Bool
    @FocusState private var addFocused: Bool

    private let nudge = Animation.spring(response: 0.3, dampingFraction: 0.7)

    /// The group this card is, or nil for the Pinned card.
    private var group: TaskGroup? {
        if case .group(let group) = source { return group }
        return nil
    }

    private var rows: [TaskRef] {
        switch source {
        case .pinned(let pinned): pinned
        case .group(let group): group.tasks.map { TaskRef(groupID: group.id, task: $0) }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            header
            ForEach(rows) { TaskRow(task: $0.task, groupID: $0.groupID) }
            if group == nil, rows.isEmpty { emptyPinned }
            addField
        }
        .opacity(isBehind ? 0 : 1)
        .padding(12)
        .frame(width: FloatingPanel.contentWidth, alignment: .topLeading)
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { onHeightChange?($0) }
        .frame(height: forcedHeight, alignment: .top)
        .clipped()
        .glassPanel(clear: clearGlass, tint: tint, cornerRadius: 18)
        // Drawn outside the glass so the card's own clipping doesn't cut it off.
        .overlay(alignment: .topTrailing) {
            if let group, !isBehind { closeBadge(group) }
        }
        .onHover { hovering = $0 }
        // An empty add field doesn't count: one stray click would otherwise hold the pile open.
        .reportsEditing(renaming || (addFocused && !newTask.isEmpty))
    }

    private var header: some View {
        HStack(spacing: 6) {
            if let group {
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
            } else {
                Image(systemName: "pin.fill")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.secondary)
                Text("Pinned")
                    .font(.system(size: 14, weight: .semibold))
            }
            Spacer(minLength: 0)
        }
        // Room for the close badge in the corner.
        .padding(.trailing, 6)
        .padding(.bottom, 4)
    }

    /// A small x that floats in the card's corner while you're over the card. Deleting a group takes its
    /// tasks with it, so the first click arms it and the second one goes through.
    private func closeBadge(_ group: TaskGroup) -> some View {
        Button {
            if confirmingDelete {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { store.deleteGroup(group.id) }
            } else {
                confirmingDelete = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 3) { confirmingDelete = false }
            }
        } label: {
            Image(systemName: "xmark")
                .font(.system(size: 8, weight: .bold))
                .foregroundStyle(confirmingDelete ? AnyShapeStyle(Color.white) : AnyShapeStyle(.secondary))
                .frame(width: 17, height: 17)
                .background(confirmingDelete ? Color.red : Color.primary.opacity(0.14), in: Circle())
                .overlay(Circle().strokeBorder(Color.primary.opacity(confirmingDelete ? 0 : 0.18), lineWidth: 0.5))
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .help(confirmingDelete ? "Click again to delete “\(group.name)”" : "Delete group")
        .accessibilityLabel("Delete group")
        .offset(x: 7, y: -7)
        .opacity(hovering || confirmingDelete ? 1 : 0)
        .scaleEffect(hovering || confirmingDelete ? 1 : 0.6)
        .animation(nudge, value: hovering)
        .animation(nudge, value: confirmingDelete)
    }

    private var emptyPinned: some View {
        Text("Nothing pinned yet — pin a task to keep it here.")
            .font(.system(size: 11))
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 4)
            .padding(.vertical, 2)
    }

    private var addField: some View {
        HStack(spacing: 8) {
            Image(systemName: "plus")
                .font(.system(size: 11, weight: .semibold))
                .frame(width: 16)
                .foregroundStyle(.secondary)
            TextField(group == nil ? "Add a pinned task" : "Add a task", text: $newTask)
                .textFieldStyle(.plain)
                .font(.system(size: 13))
                .focused($addFocused)
                .onSubmit {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { addTask() }
                }
        }
        .padding(.horizontal, 4)
        .padding(.top, 4)
    }

    /// The Pinned card isn't a group of its own, so what you type there lands pinned in the first group.
    private func addTask() {
        guard let target = group?.id ?? store.groups.first?.id else { return }
        if store.addTask(newTask, to: target, pinned: group == nil) { newTask = "" }
    }
}
