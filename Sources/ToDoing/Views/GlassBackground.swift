import AppKit
import SwiftUI

/// Liquid Glass on macOS 26+, falling back to a classic blur on older systems.
struct GlassBackground: ViewModifier {
    var clear: Bool
    var tint: Double
    var cornerRadius: CGFloat = 18

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        if #available(macOS 26.0, *) {
            content
                .background(Color(nsColor: .windowBackgroundColor).opacity(tint), in: shape)
                .glassEffect(clear ? .clear : .regular, in: shape)
        } else {
            content
                .background(Color(nsColor: .windowBackgroundColor).opacity(tint), in: shape)
                .background(VisualEffectBlur().clipShape(shape))
                .overlay(shape.strokeBorder(Color.primary.opacity(0.25), lineWidth: 0.5))
        }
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
