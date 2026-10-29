import AppKit
import SwiftUI

/// A borderless, see-through panel pinned to the top-right corner of the main screen,
/// visible on every Space and above full-screen apps.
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
        isMovable = false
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

    @objc func pin() {
        guard let screen = NSScreen.screens.first else { return }
        let visible = screen.visibleFrame
        setFrameOrigin(NSPoint(x: visible.maxX - frame.width - margin, y: visible.maxY - frame.height - margin))
        invalidateShadow()
    }
}
