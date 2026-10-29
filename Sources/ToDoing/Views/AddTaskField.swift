import SwiftUI
import ToDoingCore

/// Text field plus group picker. Enter adds the task to the chosen group.
struct AddTaskField: View {
    @EnvironmentObject private var store: TaskStore
    @State private var text = ""
    @State private var groupID: UUID?

    private var targetGroup: UUID? {
        if let groupID, store.groups.contains(where: { $0.id == groupID }) { return groupID }
        return store.groups.first?.id
    }

    var body: some View {
        HStack(spacing: 6) {
            TextField("Add a task", text: $text)
                .glassField()
                .onSubmit {
                    guard let target = targetGroup, store.addTask(text, to: target) else { return }
                    text = ""
                }

            if store.groups.count > 1 {
                Menu {
                    ForEach(store.groups) { group in
                        Button(group.name) { groupID = group.id }
                    }
                } label: {
                    Text(store.groups.first { $0.id == targetGroup }?.name ?? "")
                        .font(.system(size: 12))
                        .lineLimit(1)
                }
                .menuStyle(.button)
                .buttonStyle(.plain)
                .fixedSize()
                .padding(.horizontal, 8)
                .frame(height: 28)
                .background(Color.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .help("Group for new tasks")
            }
        }
    }
}
