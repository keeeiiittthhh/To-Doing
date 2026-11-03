import SwiftUI

/// Every design decision the panel makes, as one value you can swap under it.
///
/// These were literals sitting wherever they were used — scrim opacities in the glass, spacing in the
/// pile, spring constants in the window. Judging a change to any of them meant editing a number and
/// comparing the result against your memory of the last one, which is exactly what memory is worst at.
/// Gathered here, a design has a name, and you can cut between two of them and watch the difference.
///
/// `standard` holds what the app shipped with; `Variants.swift` holds the ones worth trying against it.
struct PanelVariant: Equatable {
    var name: String
    var glass: Glass
    var metrics: Metrics
    var motion: Motion

    /// What the glass is made of. Light and dark are separate values rather than one with a sign, because
    /// they aren't mirror images: dark text over a brightened backdrop has less room before the wallpaper
    /// shows through the letters than light text over a darkened one.
    struct Glass: Equatable {
        var clear: Bool
        var tint: Double
        /// The bar and the new-group field stand alone, while the front card is thickened by the cards
        /// stacked behind it. This much more fill evens them up.
        var aloneTintBoost: Double

        var scrimClearLight: Double
        var scrimClearDark: Double
        var scrimRegularLight: Double
        var scrimRegularDark: Double
        var scrimContrastLight: Double
        var scrimContrastDark: Double

        var edgeOpacity: Double
        var edgeContrastOpacity: Double
        var edgeWidth: CGFloat

        /// The halo the desktop puts behind its icon labels, for text over a bright or busy patch.
        var haloOpacity: Double
        var haloRadius: CGFloat
        var haloY: CGFloat

        var shadowLight: Double
        var shadowDark: Double
        var shadowRadius: CGFloat
        var shadowY: CGFloat

        /// The wash under a task row while the cursor is on it.
        var rowHoverOpacity: Double
        /// The delete badge in a card's corner, before it's armed.
        var badgeFillOpacity: Double
        var badgeEdgeOpacity: Double
    }

    /// Sizes and spacing.
    struct Metrics: Equatable {
        var contentWidth: CGFloat
        /// Transparent room around the cards for their shadows and spring overshoot.
        var inset: CGFloat
        var stackSpacing: CGFloat

        var cardRadius: CGFloat
        var barRadius: CGFloat
        var fieldRadius: CGFloat
        var rowRadius: CGFloat

        var cardPadding: CGFloat
        var barHeight: CGFloat
        var barPaddingLeading: CGFloat
        var barPaddingTrailing: CGFloat
        var fieldHeight: CGFloat
        var fieldPaddingHorizontal: CGFloat
        var rowPaddingVertical: CGFloat
        var rowPaddingHorizontal: CGFloat

        /// How far each card behind the front one peeks out.
        var peek: CGFloat
        /// The gap between two cards once the pile is open.
        var cardGap: CGFloat
        /// The grip's glyph and the gap it opens between itself and the title.
        var gripSpan: CGFloat
        /// How much smaller each card behind the front one is drawn.
        var depthScaleStep: CGFloat
        /// How much darker, for the same reason.
        var depthBrightnessStep: Double
        /// The gap between the title and the count beside it.
        var titleGap: CGFloat
    }

    /// How it moves, and how long it waits.
    struct Motion: Equatable {
        var unveil: Animation
        var cardNudge: Animation
        var rowNudge: Animation
        var heightSettle: Animation
        var deleteGroup: Animation
        var gripFade: Animation

        /// Long enough that crossing the gap between two cards doesn't snap the pile shut.
        var collapseDelay: TimeInterval
        /// Any stay shorter than this was someone on their way somewhere else, not a look at the panel.
        var brushDwell: TimeInterval
        /// Two brushes closer together than this are deliberate; further apart, the mouse was just passing.
        var shooWindow: TimeInterval
        /// How long a primed delete badge stays armed.
        var deleteConfirmTimeout: TimeInterval

        /// The cards deal out one after another, and gather back front-first, by these steps.
        var openStagger: Double
        var gatherStagger: Double

        /// Tight, for tracking the mouse.
        var followStiffness: CGFloat
        var followDamping: CGFloat
        /// Bouncy, for landing in a corner.
        var snapStiffness: CGFloat
        var snapDamping: CGFloat
    }
}

extension PanelVariant {
    /// What the app shipped with. `VariantTests` pins every one of these, so changing one here is a
    /// deliberate act rather than a slip during some other edit.
    static let standard = PanelVariant(
        name: "Standard",
        glass: Glass(
            clear: true,
            tint: 0.15,
            aloneTintBoost: 0.15,
            scrimClearLight: 0.62,
            scrimClearDark: 0.45,
            scrimRegularLight: 0.22,
            scrimRegularDark: 0.14,
            scrimContrastLight: 0.75,
            scrimContrastDark: 0.55,
            edgeOpacity: 0.22,
            edgeContrastOpacity: 0.5,
            edgeWidth: 1,
            haloOpacity: 0.4,
            haloRadius: 1.5,
            haloY: 0.5,
            shadowLight: 0.22,
            shadowDark: 0.45,
            shadowRadius: 9,
            shadowY: 3,
            rowHoverOpacity: 0.08,
            badgeFillOpacity: 0.14,
            badgeEdgeOpacity: 0.18
        ),
        metrics: Metrics(
            contentWidth: 300,
            inset: 18,
            stackSpacing: 10,
            cardRadius: 18,
            barRadius: 20,
            fieldRadius: 14,
            rowRadius: 6,
            cardPadding: 12,
            barHeight: 40,
            barPaddingLeading: 11,
            barPaddingTrailing: 14,
            fieldHeight: 32,
            fieldPaddingHorizontal: 12,
            rowPaddingVertical: 3,
            rowPaddingHorizontal: 4,
            peek: 9,
            cardGap: 10,
            gripSpan: 22,
            depthScaleStep: 0.05,
            depthBrightnessStep: 0.03,
            titleGap: 8
        ),
        motion: Motion(
            unveil: .spring(response: 0.5, dampingFraction: 0.64),
            cardNudge: .spring(response: 0.3, dampingFraction: 0.7),
            rowNudge: .spring(response: 0.35, dampingFraction: 0.7),
            heightSettle: .spring(response: 0.3, dampingFraction: 0.85),
            deleteGroup: .spring(response: 0.4, dampingFraction: 0.7),
            gripFade: .easeOut(duration: 0.15),
            collapseDelay: 0.25,
            brushDwell: 0.4,
            shooWindow: 1.5,
            deleteConfirmTimeout: 3,
            openStagger: 0.05,
            gatherStagger: 0.025,
            followStiffness: 700,
            followDamping: 2 * sqrt(700) * 0.72,
            snapStiffness: 240,
            snapDamping: 2 * sqrt(240) * 0.48
        )
    )
}

// MARK: Reaching the views

private struct VariantKey: EnvironmentKey {
    static let defaultValue = PanelVariant.standard
}

extension EnvironmentValues {
    /// Read by every view that used to carry its own numbers. Injected once at the root, so a design
    /// reaches the glass and the rows without being threaded through four initialisers.
    var variant: PanelVariant {
        get { self[VariantKey.self] }
        set { self[VariantKey.self] = newValue }
    }
}
