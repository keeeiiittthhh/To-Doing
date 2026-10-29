import SwiftUI
import ToDoingCore

struct GroupSection: View {
    @EnvironmentObject private var store: TaskStore
    let group: TaskGroup

    @State private var renaming = false
    @State private var draftName = ""
    @State private var confirmingDelete = false
    @FocusState private var nameFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            header
            if !group.isCollapsed {
                if group.tasks.isEmpty {
                    Text("No tasks yet")
                        .font(.system(size: 12))
                        .opacity(0.55)
                        .padding(.vertical, 4)
                        .padding(.leading, 4)
                }
                ForEach(group.tasks) { TaskRow(task: $0, groupID: group.id) }
            }
        }
    }

    private var header: some View {
        HStack(spacing: 6) {
            Button { store.toggleCollapsed(group.id) } label: {
                Image(systemName: group.isCollapsed ? "chevron.right" : "chevron.down")
                    .font(.system(size: 10, weight: .bold))
                    .frame(width: 14)
            }
            .buttonStyle(.plain)

            if renaming {
                TextField("Group name", text: $draftName)
                    .textFieldStyle(.plain)
                    .font(.system(size: 11, weight: .semibold))
                    .focused($nameFocused)
                    .onSubmit { store.renameGroup(group.id, to: draftName); renaming = false }
                    .onExitCommand { renaming = false }
            } else {
                Text(group.name.uppercased())
                    .font(.system(size: 11, weight: .semibold))
                    .tracking(0.6)
                    .opacity(0.8)
                    .onTapGesture(count: 2) {
                        draftName = group.name
                        renaming = true
                        nameFocused = true
                    }
                    .help("Double-click to rename")
            }

            Spacer()
            Text("\(group.remainingCount)/\(group.tasks.count)")
                .font(.system(size: 11).monospacedDigit())
                .opacity(0.7)

            if confirmingDelete {
                Button("Delete?") { store.deleteGroup(group.id) }
                    .buttonStyle(.plain)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color.red)
            } else {
                IconButton(systemName: "trash", help: "Delete group") {
                    confirmingDelete = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 3) { confirmingDelete = false }
                }
                .opacity(0.7)
            }
        }
    }
}
