import SwiftUI
import ToDoingCore

struct TaskRow: View {
    @EnvironmentObject private var store: TaskStore
    let task: TaskItem
    let groupID: UUID

    @State private var hovering = false
    @State private var editing = false
    @State private var draft = ""
    @FocusState private var fieldFocused: Bool

    var body: some View {
        HStack(spacing: 8) {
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

            IconButton(systemName: "xmark", help: "Delete task") {
                store.deleteTask(task.id, in: groupID)
            }
            .foregroundStyle(.secondary)
            .opacity(hovering ? 1 : 0)
        }
        .padding(.vertical, 3)
        .padding(.horizontal, 4)
        .background(Color.primary.opacity(hovering ? 0.08 : 0), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
        .onHover { hovering = $0 }
    }
}
