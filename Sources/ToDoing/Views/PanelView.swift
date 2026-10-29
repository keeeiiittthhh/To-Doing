import SwiftUI
import ToDoingCore

struct PanelView: View {
    @EnvironmentObject private var store: TaskStore
    @AppStorage(SettingsKey.tint) private var tint = 0.15
    @AppStorage(SettingsKey.clearGlass) private var clearGlass = true
    @AppStorage(SettingsKey.collapsed) private var collapsed = false

    @State private var addingGroup = false
    @State private var newGroupName = ""
    @State private var listHeight: CGFloat = 0
    @FocusState private var groupFieldFocused: Bool

    private let maxListHeight: CGFloat = 480

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            header
            if !collapsed {
                if addingGroup { newGroupField }
                AddTaskField()
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(store.groups) { GroupSection(group: $0) }
                    }
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { listHeight = $0 }
                }
                .scrollIndicators(.never)
                .frame(height: min(listHeight, maxListHeight))
            }
        }
        .padding(14)
        .frame(width: 300, alignment: .topLeading)
        .glassPanel(clear: clearGlass, tint: tint)
        .padding(1)
    }

    private var header: some View {
        HStack(spacing: 6) {
            Text("To-do\(Text("(ing)").italic())").font(.system(size: 15, weight: .semibold))
            if collapsed {
                let left = store.groups.reduce(0) { $0 + $1.remainingCount }
                Text("\(left) left").font(.system(size: 12)).opacity(0.7)
            }
            Spacer()
            if !collapsed {
                IconButton(systemName: "folder.badge.plus", help: "New group") {
                    addingGroup.toggle()
                    groupFieldFocused = addingGroup
                }
            }
            IconButton(systemName: collapsed ? "chevron.down" : "minus", help: collapsed ? "Expand" : "Collapse") {
                collapsed.toggle()
            }
        }
        // Drag the header (anywhere but the buttons) to move the panel to another corner.
        .panelDragHandle()
    }

    private var newGroupField: some View {
        TextField("Group name", text: $newGroupName)
            .glassField()
            .focused($groupFieldFocused)
            .onSubmit {
                if store.addGroup(newGroupName) != nil {
                    newGroupName = ""
                    addingGroup = false
                }
            }
            .onExitCommand { addingGroup = false; newGroupName = "" }
    }
}

struct IconButton: View {
    let systemName: String
    let help: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 13, weight: .medium))
                .frame(width: 24, height: 22)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(help)
        .accessibilityLabel(help)
    }
}

extension View {
    /// Translucent rounded text-field look that sits on the glass.
    func glassField() -> some View {
        self
            .textFieldStyle(.plain)
            .font(.system(size: 13))
            .padding(.horizontal, 9)
            .frame(height: 28)
            .background(Color.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Color.primary.opacity(0.15), lineWidth: 0.5))
    }
}
