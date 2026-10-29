import SwiftUI
import ToDoingCore

/// A glass header bar plus a stack of group cards. Stacked, the front card shows its checklist and the next
/// two peek out behind it; unstacked, the cards spring out into a list one after another.
struct PanelView: View {
    let panel: FloatingPanel

    @EnvironmentObject private var store: TaskStore
    @AppStorage(SettingsKey.tint) private var tint = 0.15
    @AppStorage(SettingsKey.clearGlass) private var clearGlass = true
    @AppStorage(SettingsKey.collapsed) private var stacked = true
    @AppStorage(SettingsKey.corner) private var cornerRaw = Corner.topRight.rawValue

    @State private var addingGroup = false
    @State private var newGroupName = ""
    @State private var frontCardHeight: CGFloat = 0
    @FocusState private var groupFieldFocused: Bool

    /// How far each card behind the front one peeks out.
    private let peek: CGFloat = 9
    private let unveil = Animation.spring(response: 0.5, dampingFraction: 0.64)

    /// In a bottom corner the header sits at the bottom and the cards unveil upward.
    private var fromBottom: Bool { !(Corner(rawValue: cornerRaw) ?? .topRight).isTop }

    var body: some View {
        VStack(spacing: 10) {
            if fromBottom {
                cards
                if addingGroup { newGroupField }
                header
            } else {
                header
                if addingGroup { newGroupField }
                cards
            }
        }
        .frame(width: FloatingPanel.contentWidth)
        .fixedSize(horizontal: false, vertical: true)
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { panel.setContentHeight($0) }
        .padding(FloatingPanel.inset)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: fromBottom ? .bottom : .top)
    }

    // MARK: Header

    private var header: some View {
        HStack(spacing: 8) {
            Text("To-do\(Text("(ing)").italic())").font(.system(size: 15, weight: .semibold))
            Text("\(store.groups.reduce(0) { $0 + $1.remainingCount }) left")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .contentTransition(.numericText())
            Spacer()
            IconButton(systemName: "folder.badge.plus", help: "New group") {
                withAnimation(unveil) { addingGroup.toggle() }
                groupFieldFocused = addingGroup
            }
            IconButton(systemName: "chevron.down", help: stacked ? "Unstack cards" : "Stack cards", action: toggleStack)
                // Points the way the cards will move.
                .rotationEffect(.degrees(stacked != fromBottom ? 0 : 180))
                .animation(unveil, value: stacked)
        }
        .padding(.horizontal, 14)
        .frame(height: 40)
        .glassPanel(clear: clearGlass, tint: tint, cornerRadius: 20)
        .panelDragHandle(panel, onTap: toggleStack)
    }

    private func toggleStack() {
        withAnimation(unveil) { stacked.toggle() }
    }

    private var newGroupField: some View {
        TextField("Group name", text: $newGroupName)
            .glassField()
            .focused($groupFieldFocused)
            .onSubmit {
                if store.addGroup(newGroupName) != nil {
                    newGroupName = ""
                    withAnimation(unveil) { addingGroup = false }
                }
            }
            .onExitCommand { withAnimation(unveil) { addingGroup = false }; newGroupName = "" }
            .transition(.scale(scale: 0.9, anchor: fromBottom ? .bottom : .top).combined(with: .opacity))
    }

    // MARK: Cards

    private var cards: some View {
        let layout = stacked
            ? AnyLayout(ZStackLayout(alignment: fromBottom ? .bottom : .top))
            : AnyLayout(VStackLayout(spacing: 10))
        let indexed = Array(store.groups.enumerated())
        // The first group always sits next to the header.
        let ordered = fromBottom ? Array(indexed.reversed()) : indexed

        return layout {
            ForEach(ordered, id: \.element.id) { index, group in
                card(group, index: index)
            }
        }
        // Room for the peeking cards, which are drawn outside the front card's frame.
        .padding(fromBottom ? .top : .bottom, stacked ? peek * CGFloat(min(store.groups.count - 1, 2)) : 0)
    }

    private func card(_ group: TaskGroup, index: Int) -> some View {
        let depth = CGFloat(min(index, 2))
        let direction: CGFloat = fromBottom ? -1 : 1
        let isBehind = stacked && index > 0

        return GroupCard(
            group: group,
            // Cards behind the front one match its height so only their edges peek out.
            forcedHeight: isBehind ? frontCardHeight : nil,
            isBehind: isBehind,
            onHeightChange: index == 0 ? { frontCardHeight = $0 } : nil
        )
        .scaleEffect(stacked ? 1 - depth * 0.05 : 1, anchor: fromBottom ? .top : .bottom)
        .offset(y: stacked ? direction * depth * peek : 0)
        .opacity(stacked && index > 2 ? 0 : 1)
        .brightness(isBehind ? -0.03 * depth : 0)
        .zIndex(Double(-index))
        .allowsHitTesting(!isBehind)
        // Staggered so the cards deal out one after another, and gather back front-first.
        .animation(unveil.delay(stacked ? Double(min(index, 4)) * 0.025 : Double(index) * 0.05), value: stacked)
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
