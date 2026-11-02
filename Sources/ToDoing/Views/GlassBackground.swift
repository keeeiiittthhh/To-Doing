import AppKit
import SwiftUI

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
struct GlassBackground: ViewModifier {
    var clear: Bool
    var tint: Double
    var cornerRadius: CGFloat = 18

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.colorScheme) private var scheme

    private var useClear: Bool { clear && !reduceTransparency }
    private var highContrast: Bool { contrast == .increased }
    private var isDark: Bool { scheme == .dark }

    /// Whichever end of the greyscale the text isn't using.
    private var scrim: Color { isDark ? .black : .white }

    /// A light panel needs more scrim than a dark one: dark text over a brightened backdrop has less room
    /// before the wallpaper starts showing through the letters than light text over a darkened one.
    private var scrimOpacity: Double {
        guard useClear else { return isDark ? 0.14 : 0.22 }
        if highContrast { return isDark ? 0.55 : 0.75 }
        return isDark ? 0.45 : 0.62
    }

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        let legible = content
            // The halo the desktop puts behind its icon labels, for text over a bright or busy patch.
            .shadow(color: (isDark ? Color.black : Color.white).opacity(0.4), radius: 1.5, y: 0.5)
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
        .overlay(shape.strokeBorder(Color.primary.opacity(highContrast ? 0.5 : 0.22), lineWidth: 1))
        .compositingGroup()
        .shadow(color: .black.opacity(isDark ? 0.45 : 0.22), radius: 9, y: 3)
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
    func glassPanel(clear: Bool, tint: Double, cornerRadius: CGFloat = 18) -> some View {
        modifier(GlassBackground(clear: clear, tint: tint, cornerRadius: cornerRadius))
    }
}
