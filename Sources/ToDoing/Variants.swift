import SwiftUI

/// The designs worth putting next to each other. Add to this list; nothing else needs touching.
///
/// Each one is `standard` with a few things changed, so a variant reads as the argument it's making
/// rather than as forty numbers you have to diff by eye.
extension PanelVariant {
    static let all: [PanelVariant] = [
        .standard,

        // Frosted glass carries its own luminosity, so it needs far less scrim — the question is whether
        // the panel reads better as a solid object than as a tinted hole in the desktop.
        .standard.named("Frosted") {
            $0.glass.clear = false
            $0.glass.edgeOpacity = 0.3
            $0.glass.shadowLight = 0.3
            $0.glass.shadowDark = 0.55
        },

        // Everything pulled in. Tests whether the panel feels like a tool rather than a poster.
        .standard.named("Tight") {
            $0.metrics.contentWidth = 260
            $0.metrics.cardRadius = 12
            $0.metrics.barRadius = 14
            $0.metrics.fieldRadius = 10
            $0.metrics.cardPadding = 9
            $0.metrics.barHeight = 34
            $0.metrics.stackSpacing = 7
            $0.metrics.cardGap = 7
            $0.metrics.peek = 7
        },

        // No overshoot anywhere, and it gathers the moment you leave. Tests whether the spring is
        // charm or friction.
        .standard.named("Brisk") {
            $0.motion.unveil = .spring(response: 0.28, dampingFraction: 0.9)
            $0.motion.cardNudge = .spring(response: 0.2, dampingFraction: 0.9)
            $0.motion.rowNudge = .spring(response: 0.2, dampingFraction: 0.9)
            $0.motion.collapseDelay = 0.1
            $0.motion.openStagger = 0.02
            $0.motion.gatherStagger = 0.01
            $0.motion.snapDamping = 2 * sqrt(240) * 0.85
        },

        // The edge and the shadow doing the work instead of the fill, for a busy wallpaper.
        .standard.named("Outlined") {
            $0.glass.tint = 0.05
            $0.glass.scrimClearLight = 0.5
            $0.glass.scrimClearDark = 0.35
            $0.glass.edgeOpacity = 0.45
            $0.glass.edgeWidth = 1.5
            $0.glass.shadowRadius = 14
            $0.glass.shadowLight = 0.3
            $0.glass.shadowDark = 0.6
        }
    ]

    /// `standard` with a name and a few edits — the shape every variant above is written in.
    func named(_ name: String, _ change: (inout PanelVariant) -> Void) -> PanelVariant {
        var copy = self
        copy.name = name
        change(&copy)
        return copy
    }
}

/// Holds the live design and remembers which one you picked.
@MainActor
final class VariantStore: ObservableObject {
    @Published private(set) var current: PanelVariant
    let all: [PanelVariant]

    init() {
        var list = PanelVariant.all
        let yours = Self.carriedOverFromSettings()
        if let yours { list.insert(yours, at: 1) }
        all = list

        let saved = UserDefaults.standard.string(forKey: SettingsKey.variant)
        current = list.first { $0.name == saved } ?? yours ?? .standard
    }

    /// Switches without animating. The point of cutting between two designs is seeing the second one,
    /// not watching the journey — and a half-second spring between them is long enough to lose the
    /// comparison you were trying to make.
    func select(_ name: String) {
        guard let match = all.first(where: { $0.name == name }), match != current else { return }
        var instant = Transaction()
        instant.disablesAnimations = true
        withTransaction(instant) { current = match }
        UserDefaults.standard.set(name, forKey: SettingsKey.variant)
    }

    func cycle(by step: Int) {
        guard let here = all.firstIndex(where: { $0.name == current.name }) else { return }
        select(all[(here + step + all.count) % all.count].name)
    }

    /// The tint and glass you'd already chosen from the menu, kept as a variant of your own.
    ///
    /// Those two settings were the app's one ad-hoc way of varying a design, and variants replace it —
    /// so rather than drop a choice you'd made, it becomes the design you start on.
    private static func carriedOverFromSettings() -> PanelVariant? {
        let defaults = UserDefaults.standard
        var yours = PanelVariant.standard
        yours.name = "Yours"
        if let tint = defaults.object(forKey: SettingsKey.tint) as? Double { yours.glass.tint = tint }
        if let clear = defaults.object(forKey: SettingsKey.clearGlass) as? Bool { yours.glass.clear = clear }
        return yours.glass == PanelVariant.standard.glass ? nil : yours
    }
}
