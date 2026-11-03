import AppKit
import SwiftUI

/// What a piece of glass is for. The variant decides how big its corners are and how much fill it
/// carries, so a call site says what it's making rather than restating the numbers.
enum GlassRole {
    /// One of the stacked cards.
    case card
    /// The header bar.
    case bar
    /// The new-group field.
    case field

    /// The bar and the field stand on their own, while the front card is thickened by the cards stacked
    /// behind it, so those two take a little more fill to even up.
    var standsAlone: Bool { self != .card }
}

/// Liquid Glass on macOS 26+, falling back to a classic blur on older systems.
///
/// A control inside a window borrows its contrast from the window behind it. This panel has no window behind
/// it — only whatever the desktop happens to be — so it has to bring its own:
/// - A scrim darkens the backdrop under a dark appearance and brightens it under a light one, giving the
///   system's text colours something to sit on. Clear glass leans on it hardest; regular glass adapts its
///   own luminosity and needs only a little.
/// - A hairline edge and a drop shadow say where the card stops, so it reads as something lying on the
///   desktop rather than a patch of it.
/// - Reduce Transparency swaps clear for regular (frosted) glass; Increase Contrast deepens the scrim and
///   strengthens the edge.
///
/// Every number here comes from the live `PanelVariant`.
struct GlassBackground: ViewModifier {
    var role: GlassRole

    @Environment(\.variant) private var variant
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.colorScheme) private var scheme

    private var glass: PanelVariant.Glass { variant.glass }
    private var useClear: Bool { glass.clear && !reduceTransparency }
    private var highContrast: Bool { contrast == .increased }
    private var isDark: Bool { scheme == .dark }

    /// Whichever end of the greyscale the text isn't using.
    private var scrim: Color { isDark ? .black : .white }

    private var cornerRadius: CGFloat {
        switch role {
        case .card: variant.metrics.cardRadius
        case .bar: variant.metrics.barRadius
        case .field: variant.metrics.fieldRadius
        }
    }

    private var tint: Double {
        role.standsAlone ? min(1, glass.tint + glass.aloneTintBoost) : glass.tint
    }

    /// A light panel needs more scrim than a dark one: dark text over a brightened backdrop has less room
    /// before the wallpaper starts showing through the letters than light text over a darkened one.
    private var scrimOpacity: Double {
        guard useClear else { return isDark ? glass.scrimRegularDark : glass.scrimRegularLight }
        if highContrast { return isDark ? glass.scrimContrastDark : glass.scrimContrastLight }
        return isDark ? glass.scrimClearDark : glass.scrimClearLight
    }

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        let legible = content
            // The halo the desktop puts behind its icon labels, for text over a bright or busy patch.
            .shadow(
                color: (isDark ? Color.black : Color.white).opacity(glass.haloOpacity),
                radius: glass.haloRadius,
                y: glass.haloY
            )
            .background(Color(nsColor: .windowBackgroundColor).opacity(tint), in: shape)
            .background(scrim.opacity(scrimOpacity), in: shape)

        Group {
            if #available(macOS 26.0, *) {
                legible.glassEffect(useClear ? .clear : .regular, in: shape)
            } else {
                legible.background(VisualEffectBlur().clipShape(shape))
            }
        }
        // Outside the glass, so they describe the card's boundary rather than sitting under it.
        .overlay(
            shape.strokeBorder(
                Color.primary.opacity(highContrast ? glass.edgeContrastOpacity : glass.edgeOpacity),
                lineWidth: glass.edgeWidth
            )
        )
        .compositingGroup()
        .shadow(
            color: .black.opacity(isDark ? glass.shadowDark : glass.shadowLight),
            radius: glass.shadowRadius,
            y: glass.shadowY
        )
    }
}

/// A field that floats on its own between the header and the cards, so it carries its own glass: a tint
/// over bare desktop leaves nothing to read the text against, and nothing to set the text's colour.
struct GlassField: ViewModifier {
    @Environment(\.variant) private var variant

    func body(content: Content) -> some View {
        content
            .textFieldStyle(.plain)
            .font(.system(size: 13))
            .padding(.horizontal, variant.metrics.fieldPaddingHorizontal)
            .frame(height: variant.metrics.fieldHeight)
            .modifier(GlassBackground(role: .field))
    }
}

private struct VisualEffectBlur: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .hudWindow
        view.blendingMode = .behindWindow
        view.state = .active
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {}
}

extension View {
    func glassPanel(_ role: GlassRole) -> some View { modifier(GlassBackground(role: role)) }
    func glassField() -> some View { modifier(GlassField()) }
}
