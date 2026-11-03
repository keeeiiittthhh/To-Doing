import SwiftUI
import ToDoingCore

struct TaskRow: View {
    @EnvironmentObject private var store: TaskStore
    @Environment(\.variant) private var design
    let task: TaskItem
    let groupID: UUID

    @State private var hovering = false
    @State private var editing = false
    @State private var draft = ""
    @FocusState private var fieldFocused: Bool

    private var nudge: Animation { design.motion.rowNudge }

    var body: some View {
        HStack(spacing: 6) {
            Button { store.toggleTask(task.id, in: groupID) } label: {
                Image(systemName: task.isDone ? "checkmark.square.fill" : "square")
                    .font(.system(size: 14))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(task.isDone ? "Mark not done" : "Mark done")

            if editing {
                TextField("Task", text: $draft)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13))
                    .focused($fieldFocused)
                    .onSubmit { store.renameTask(task.id, in: groupID, to: draft); editing = false }
                    .onExitCommand { editing = false }
            } else {
                Text(task.title)
                    .font(.system(size: 13))
                    .strikethrough(task.isDone)
                    .foregroundStyle(task.isDone ? .secondary : .primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                    .onTapGesture(count: 2) {
                        draft = task.title
                        editing = true
                        fieldFocused = true
                    }
            }

            pinButton

            IconButton(systemName: "xmark", help: "Delete task", size: 9, box: CGSize(width: 16, height: 16)) {
                withAnimation(nudge) { store.deleteTask(task.id, in: groupID) }
            }
            .foregroundStyle(.secondary)
            .opacity(hovering ? 1 : 0)
        }
        .padding(.vertical, design.metrics.rowPaddingVertical)
        .padding(.horizontal, design.metrics.rowPaddingHorizontal)
        .background(
            Color.primary.opacity(hovering ? design.glass.rowHoverOpacity : 0),
            in: RoundedRectangle(cornerRadius: design.metrics.rowRadius, style: .continuous)
        )
        .onHover { hovering = $0 }
        .reportsEditing(editing)
    }

    /// A pinned task keeps a quiet filled pin at rest, so you can see what's pinned; hovering offers the
    /// opposite action — pin an ordinary task, unpin a pinned one.
    private var pinButton: some View {
        IconButton(
            systemName: hovering ? (task.isPinned ? "pin.slash" : "pin") : "pin.fill",
            help: task.isPinned ? "Unpin task" : "Pin task",
            size: 10,
            box: CGSize(width: 18, height: 16)
        ) {
            withAnimation(nudge) { store.togglePinned(task.id, in: groupID) }
        }
        .foregroundStyle(task.isPinned ? AnyShapeStyle(.primary) : AnyShapeStyle(.secondary))
        .opacity(hovering || task.isPinned ? 1 : 0)
    }
}
