import SwiftUI
import ToDoingCore

/// A glass header bar plus a stack of glass cards: the Pinned card at the front, then one card per group.
/// At rest the front card shows its checklist and the next two peek out behind it; hover the panel and the
/// cards spring out into a list one after another, gathering back when you leave.
struct PanelView: View {
    let panel: FloatingPanel

    @EnvironmentObject private var store: TaskStore
    @EnvironmentObject private var variants: VariantStore
    @AppStorage(SettingsKey.corner) private var cornerRaw = Corner.topRight.rawValue

    @State private var hovering = false
    @State private var collapseWork: DispatchWorkItem?
    /// When the cursor arrived, so leaving can tell a look from a brush past.
    @State private var enteredAt: Date?
    /// When the last brush past ended, so a second one right after it reads as a shoo.
    @State private var lastBrush: Date?
    @State private var addingGroup = false
    /// Shows the grip, so the bar owns up to being the handle as you reach it.
    @State private var overHeader = false
    @State private var newGroupName = ""
    /// Some field in a card is being typed in.
    @State private var editingInCard = false
    /// What each card measures, keyed by its id, so the pile can place them itself.
    @State private var cardHeights: [String: CGFloat] = [:]
    @FocusState private var groupFieldFocused: Bool

    /// The live design — everything that used to be a number in this file.
    private var design: PanelVariant { variants.current }
    private var metrics: PanelVariant.Metrics { design.metrics }
    private var motion: PanelVariant.Motion { design.motion }
    private var unveil: Animation { motion.unveil }

    /// In a bottom corner the header sits at the bottom and the cards unveil upward.
    private var fromBottom: Bool { !(Corner(rawValue: cornerRaw) ?? .topRight).isTop }

    /// Gathered up unless you're over the panel — or typing somewhere in it, which would otherwise carry on
    /// into a card that has gone invisible behind the front one.
    private var stacked: Bool { !hovering && !addingGroup && !editingInCard }

    var body: some View {
        VStack(spacing: metrics.stackSpacing) {
            if fromBottom {
                // Takes up any height the stack is given beyond what it needs, so the header and the front
                // card stay put instead of being centred in the slack while the cards are on the move.
                Spacer(minLength: 0)
                cards
                if addingGroup { newGroupField }
                header
            } else {
                header
                if addingGroup { newGroupField }
                cards
                Spacer(minLength: 0)
            }
        }
        .frame(width: metrics.contentWidth)
        .fixedSize(horizontal: false, vertical: true)
        .onHover { setHovering($0) }
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { panel.setContentHeight($0) }
        .padding(metrics.inset)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: fromBottom ? .bottom : .top)
        // Measured against the old design, so they'd place the cards wrongly for a frame after a switch.
        .onChange(of: design) { cardHeights.removeAll() }
        .environment(\.variant, design)
    }

    /// Opens right away, but waits a moment before gathering back, so crossing the gap between two cards
    /// — or slipping off an edge — doesn't snap it shut. Brush straight past it twice and it takes the hint
    /// and moves to the far corner.
    ///
    /// Deliberately not inside `withAnimation`: the panel's height, and so the window's, snaps to its new
    /// size at once while each card springs into place on its own. Animating the height instead lets the
    /// spring's overshoot shove the header and the front card around, and the window is transparent, so
    /// there's nothing to see in the growing.
    private func setHovering(_ inside: Bool) {
        collapseWork?.cancel()
        collapseWork = nil

        if inside {
            enteredAt = Date()
            return hovering = true
        }

        let now = Date()
        let brushed = enteredAt.map { now.timeIntervalSince($0) < motion.brushDwell } ?? false
        enteredAt = nil

        // Brushed past twice in a row: you're reaching for something the panel is sitting on. Gather it up
        // at once rather than on the usual delay, so it leaves tidy.
        if brushed, let last = lastBrush, now.timeIntervalSince(last) < motion.shooWindow {
            lastBrush = nil
            hovering = false
            return panel.shoo()
        }
        // A proper look forgets the brush before it, so the two halves of a shoo have to be consecutive.
        lastBrush = brushed ? now : nil

        let work = DispatchWorkItem { hovering = false }
        collapseWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + motion.collapseDelay, execute: work)
    }

    // MARK: Header

    private var header: some View {
        HStack(spacing: 0) {
            grip
            Text("To-do\(Text("(ing)").italic())").font(.system(size: 15, weight: .semibold))
            Text("\(store.groups.reduce(0) { $0 + $1.remainingCount }) left")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .contentTransition(.numericText())
                .padding(.leading, metrics.titleGap)
            Spacer()
            IconButton(systemName: "plus", help: "New group") {
                withAnimation(unveil) { addingGroup.toggle() }
                groupFieldFocused = addingGroup
            }
        }
        // On the stack, so the title sliding over animates along with the grip arriving.
        .animation(motion.gripFade, value: overHeader)
        .padding(.leading, metrics.barPaddingLeading)
        .padding(.trailing, metrics.barPaddingTrailing)
        .frame(height: metrics.barHeight)
        .glassPanel(.bar)
        .panelDragHandle(panel)
        .help("Drag to move the panel to another corner")
        .onHover { overHeader = $0 }
    }

    /// The bar is the panel's handle, which nothing else would say. It takes no room at rest, so the title
    /// starts where it belongs; as the cursor arrives the grip opens a gap for itself and the title steps
    /// aside, which is the part you actually notice — a glyph fading in on the spot is easy to miss, a line
    /// of text moving out of its way is not.
    private var grip: some View {
        Image(systemName: "line.3.horizontal")
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(.secondary)
            .opacity(overHeader ? 0.85 : 0)
            // Anchored at the leading edge, so the glyph holds still and the title is the thing that moves.
            .frame(width: overHeader ? metrics.gripSpan : 0, alignment: .leading)
            .accessibilityHidden(true)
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

    /// Pinned first: it's what the panel shows at rest.
    private var sources: [GroupCard.Source] {
        [.pinned(store.pinnedTasks)] + store.groups.map { .group($0) }
    }

    /// The cards all sit in one pile and move only by their own offset, which is worked out here from the
    /// heights they report. Left to a stack layout, their places are decided again mid-animation every time
    /// the layout is proposed a height that doesn't match what it holds — and a stack centres what it can't
    /// fit, so they gather in the middle before springing apart.
    private var cards: some View {
        let all = sources

        return ZStack(alignment: fromBottom ? .bottom : .top) {
            ForEach(Array(all.enumerated()), id: \.element.id) { index, source in
                card(source, index: index)
            }
        }
        .frame(height: pileHeight(of: all), alignment: fromBottom ? .bottom : .top)
        .onPreferenceChange(EditingKey.self) { editingInCard = $0 }
    }

    private func card(_ source: GroupCard.Source, index: Int) -> some View {
        let depth = CGFloat(min(index, 2))
        let direction: CGFloat = fromBottom ? -1 : 1
        let isBehind = stacked && index > 0
        // Gathered up, a card behind the front one shows `peek` of its edge; opened out, it clears
        // everything in front of it.
        let slide = stacked ? depth * metrics.peek : openOffset(index)

        return GroupCard(
            source: source,
            // Cards behind the front one match its height so only their edges peek out.
            forcedHeight: isBehind ? cardHeights[sources.first?.id ?? ""] : nil,
            isBehind: isBehind,
            onHeightChange: { height in
                withAnimation(motion.heightSettle) { cardHeights[source.id] = height }
            }
        )
        .scaleEffect(stacked ? 1 - depth * metrics.depthScaleStep : 1, anchor: fromBottom ? .top : .bottom)
        .offset(y: direction * slide)
        .opacity(stacked && index > 2 ? 0 : 1)
        .brightness(isBehind ? -metrics.depthBrightnessStep * depth : 0)
        .zIndex(Double(-index))
        .allowsHitTesting(!isBehind)
        // Staggered so the cards deal out one after another, and gather back front-first.
        .animation(
            unveil.delay(stacked
                ? Double(min(index, 4)) * motion.gatherStagger
                : Double(index) * motion.openStagger),
            value: stacked
        )
    }

    /// How far the card at `index` slides when the pile opens: past every card in front of it.
    private func openOffset(_ index: Int) -> CGFloat {
        sources.prefix(index).reduce(0) { $0 + (cardHeights[$1.id] ?? 0) + metrics.cardGap }
    }

    /// The pile's height — the front card plus the peeking edges when gathered, the lot when open — which
    /// is also the height the window takes. Nil until every card has reported, so the first frame sizes
    /// itself the ordinary way rather than to nothing.
    private func pileHeight(of all: [GroupCard.Source]) -> CGFloat? {
        let heights = all.compactMap { cardHeights[$0.id] }
        guard heights.count == all.count, let front = heights.first else { return nil }
        guard !stacked else { return front + metrics.peek * CGFloat(min(all.count - 1, 2)) }
        return heights.reduce(0, +) + metrics.cardGap * CGFloat(all.count - 1)
    }
}

/// Raised by any field in the cards while it has focus, so the pile stays open under it.
struct EditingKey: PreferenceKey {
    static let defaultValue = false
    static func reduce(value: inout Bool, nextValue: () -> Bool) { value = value || nextValue() }
}

extension View {
    func reportsEditing(_ editing: Bool) -> some View { preference(key: EditingKey.self, value: editing) }
}

struct IconButton: View {
    let systemName: String
    let help: String
    var size: CGFloat = 13
    var box = CGSize(width: 24, height: 22)
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: size, weight: .medium))
                .frame(width: box.width, height: box.height)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(help)
        .accessibilityLabel(help)
    }
}
