import AppKit
import SwiftUI

/// Liquid Glass on macOS 26+, falling back to a classic blur on older systems.
///
/// Follows the HIG's legibility rules the way the Apps view does:
/// - Clear glass sits on a 35% dark dimming layer and always draws light text, since the panel can float
///   over any window or wallpaper and we can't know how bright it is.
/// - Regular glass adapts its own luminosity, so text keeps the system's light/dark appearance.
/// - Reduce Transparency swaps clear for regular (frosted) glass; Increase Contrast deepens the dimming
///   and adds a visible edge.
struct GlassBackground: ViewModifier {
    var clear: Bool
    var tint: Double
    var cornerRadius: CGFloat = 18

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.colorScheme) private var systemScheme

    private var useClear: Bool { clear && !reduceTransparency }
    private var highContrast: Bool { contrast == .increased }

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        let dimming = useClear ? (highContrast ? 0.5 : 0.35) : 0
        let legible = content
            // Same soft shadow the Apps view puts under its labels, so light text holds up over bright spots.
            .shadow(color: .black.opacity(useClear ? 0.3 : 0), radius: 1.5, y: 0.5)
            .background(Color(nsColor: .windowBackgroundColor).opacity(tint), in: shape)
            .background(Color.black.opacity(dimming), in: shape)
            .overlay(shape.strokeBorder(Color.primary.opacity(highContrast ? 0.45 : 0), lineWidth: 1))

        Group {
            if #available(macOS 26.0, *) {
                legible.glassEffect(useClear ? .clear : .regular, in: shape)
            } else {
                legible
                    .background(VisualEffectBlur().clipShape(shape))
                    .overlay(shape.strokeBorder(Color.primary.opacity(0.25), lineWidth: 0.5))
            }
        }
        .environment(\.colorScheme, useClear ? .dark : systemScheme)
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
