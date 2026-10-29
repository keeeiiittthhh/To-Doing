import AppKit
import SwiftUI

/// The screen corner the panel is pinned to.
enum Corner: String {
    case topLeft, topRight, bottomLeft, bottomRight

    init(isTop: Bool, isLeft: Bool) {
        switch (isTop, isLeft) {
        case (true, true): self = .topLeft
        case (true, false): self = .topRight
        case (false, true): self = .bottomLeft
        case (false, false): self = .bottomRight
        }
    }

    var isTop: Bool { self == .topLeft || self == .topRight }
    var isLeft: Bool { self == .topLeft || self == .bottomLeft }
}

/// A borderless, see-through panel pinned to a corner of the screen,
/// visible on every Space and above full-screen apps. Drag it by its header to move it to another corner.
final class FloatingPanel: NSPanel {
    private let margin: CGFloat = 12

    init<Content: View>(rootView: Content) {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 300, height: 200),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        hidesOnDeactivate = false
        isMovableByWindowBackground = false
        isReleasedWhenClosed = false

        let host = NSHostingController(rootView: rootView)
        host.sizingOptions = [.preferredContentSize]
        contentViewController = host

        let center = NotificationCenter.default
        center.addObserver(self, selector: #selector(pin), name: NSApplication.didChangeScreenParametersNotification, object: nil)
        center.addObserver(self, selector: #selector(pin), name: NSWindow.didResizeNotification, object: self)
        pin()
    }

    // Lets the text fields take typing without activating the app or stealing focus from other windows' menus.
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    private var corner: Corner {
        get { Corner(rawValue: UserDefaults.standard.string(forKey: SettingsKey.corner) ?? "") ?? .topRight }
        set { UserDefaults.standard.set(newValue.rawValue, forKey: SettingsKey.corner) }
    }

    /// Puts the panel back in its corner. Top corners keep the top edge fixed as the panel grows; bottom corners keep the bottom edge fixed.
    @objc func pin() {
        setFrameOrigin(origin(for: corner, on: screen ?? NSScreen.screens.first))
        invalidateShadow()
    }

    /// Called when a drag ends: picks the corner nearest to where the panel was dropped, on whichever screen it's over, and glides there.
    func snapToNearestCorner() {
        let center = NSPoint(x: frame.midX, y: frame.midY)
        guard let target = NSScreen.screens.first(where: { $0.frame.contains(center) }) ?? screen ?? NSScreen.screens.first else { return }
        let visible = target.visibleFrame
        corner = Corner(isTop: center.y > visible.midY, isLeft: center.x < visible.midX)
        let destination = origin(for: corner, on: target)
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.22
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            animator().setFrameOrigin(destination)
        }
    }

    private func origin(for corner: Corner, on screen: NSScreen?) -> NSPoint {
        guard let visible = screen?.visibleFrame else { return frame.origin }
        return NSPoint(
            x: corner.isLeft ? visible.minX + margin : visible.maxX - frame.width - margin,
            y: corner.isTop ? visible.maxY - frame.height - margin : visible.minY + margin
        )
    }
}

/// Makes a view a drag handle for the panel: dragging moves the panel, and letting go snaps it to the nearest corner.
struct PanelDragHandle: ViewModifier {
    @State private var start: (mouse: NSPoint, origin: NSPoint)?

    func body(content: Content) -> some View {
        content
            .contentShape(Rectangle())
            .onHover { inside in inside ? NSCursor.openHand.push() : NSCursor.pop() }
            .gesture(
                DragGesture(minimumDistance: 3)
                    .onChanged { _ in
                        guard let panel = NSApp.windows.first(where: { $0 is FloatingPanel }) else { return }
                        // Screen coordinates, since the view itself moves with the window during the drag.
                        let mouse = NSEvent.mouseLocation
                        if start == nil { start = (mouse, panel.frame.origin) }
                        guard let start else { return }
                        panel.setFrameOrigin(NSPoint(x: start.origin.x + mouse.x - start.mouse.x, y: start.origin.y + mouse.y - start.mouse.y))
                    }
                    .onEnded { _ in
                        start = nil
                        (NSApp.windows.first(where: { $0 is FloatingPanel }) as? FloatingPanel)?.snapToNearestCorner()
                    }
            )
    }
}

extension View {
    func panelDragHandle() -> some View { modifier(PanelDragHandle()) }
}
