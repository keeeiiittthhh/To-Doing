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

    static var saved: Corner {
        Corner(rawValue: UserDefaults.standard.string(forKey: SettingsKey.corner) ?? "") ?? .topRight
    }
}

/// A borderless, see-through panel pinned to a corner of the screen, visible on every Space and above
/// full-screen apps. Drag it by its header: it sticks for a moment, follows on a spring, and bounces into the nearest corner.
final class FloatingPanel: NSPanel {
    private let margin: CGFloat = 12

    /// The live design. The window's own size comes out of it, so it isn't only the views that care.
    let variants: VariantStore
    private var metrics: PanelVariant.Metrics { variants.current.metrics }

    private var contentHeight: CGFloat = 60
    private var pendingShrink: DispatchWorkItem?
    private let spring = WindowSpring()

    // Drag state
    private var dragStartMouse = NSPoint.zero
    private var dragStartOrigin = NSPoint.zero
    private var unstuck = false
    private var isDragging = false
    private var mouseSamples: [(time: TimeInterval, point: NSPoint)] = []

    init<Content: View>(variants: VariantStore, content: (FloatingPanel) -> Content) {
        self.variants = variants
        let metrics = variants.current.metrics
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: metrics.contentWidth + 2 * metrics.inset, height: 100),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false // the cards draw their own
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        hidesOnDeactivate = false
        isReleasedWhenClosed = false

        let host = PanelHostingView(rootView: content(self))
        host.sizingOptions = [] // the panel sizes itself from setContentHeight
        contentView = PanelContentView(host: host, fromBottom: !corner.isTop)
        spring.window = self
        spring.motion = variants.current.motion

        NotificationCenter.default.addObserver(self, selector: #selector(pin), name: NSApplication.didChangeScreenParametersNotification, object: nil)
        pin()
    }

    // Lets the text fields take typing without activating the app or stealing focus from other windows' menus.
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    private var corner: Corner {
        get { Corner.saved }
        set {
            UserDefaults.standard.set(newValue.rawValue, forKey: SettingsKey.corner)
            contentHost?.fromBottom = !newValue.isTop
        }
    }

    private var contentHost: PanelContentView? { contentView as? PanelContentView }

    private var windowSize: NSSize {
        NSSize(width: metrics.contentWidth + 2 * metrics.inset, height: contentHeight + 2 * metrics.inset)
    }

    // MARK: Sizing

    /// Called by the SwiftUI content with its height. Grows right away so springy content is never clipped,
    /// and shrinks only after the closing animation has settled.
    func setContentHeight(_ height: CGFloat) {
        pendingShrink?.cancel()
        if height >= contentHeight {
            contentHeight = height
            pin()
        } else {
            let shrink = DispatchWorkItem { [weak self] in
                self?.contentHeight = height
                self?.pin()
            }
            pendingShrink = shrink
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8, execute: shrink)
        }
    }

    /// Puts the panel in its corner. Top corners keep the top edge fixed as it grows; bottom corners the bottom edge.
    @objc func pin() {
        contentHost?.fromBottom = !corner.isTop
        // Mid-drag the hand decides where the panel goes: aiming the spring at the corner here would pull
        // it back there whenever the cards change height under the cursor.
        if isDragging {
            return setFrame(NSRect(origin: frame.origin, size: windowSize), display: true)
        }
        let target = origin(for: corner, on: screen ?? NSScreen.screens.first)
        if spring.isRunning {
            setFrame(NSRect(origin: frame.origin, size: windowSize), display: true)
            spring.target = target
        } else {
            setFrame(NSRect(origin: target, size: windowSize), display: true)
        }
    }

    private func origin(for corner: Corner, on screen: NSScreen?) -> NSPoint {
        guard let visible = screen?.visibleFrame else { return frame.origin }
        let size = windowSize
        let offset = margin - metrics.inset
        return NSPoint(
            x: corner.isLeft ? visible.minX + offset : visible.maxX - size.width - offset,
            y: corner.isTop ? visible.maxY - size.height - offset : visible.minY + offset
        )
    }

    /// A different design is live. The window is sized from the variant and the spring is tuned by it,
    /// so neither follows from the views re-rendering — both have to be told.
    func variantDidChange() {
        spring.motion = variants.current.motion
        pin()
    }

    // MARK: Getting out of the way

    /// Throws the panel into the opposite corner, for when it's sitting over whatever you were reaching for.
    ///
    /// The opposite corner rather than the next one round, because your cursor is on the panel when you shoo
    /// it: the far corner is the one furthest from what you're doing. It also makes the move its own undo —
    /// shoo it again and it comes back.
    func shoo() {
        let destination = Corner(isTop: !corner.isTop, isLeft: !corner.isLeft)
        corner = destination
        spring.use(.snap)
        spring.velocity = .zero
        spring.animate(to: origin(for: destination, on: screen ?? NSScreen.screens.first))
    }

    // MARK: Dragging

    func beginDrag(from mouse: NSPoint) {
        dragStartMouse = mouse
        dragStartOrigin = frame.origin
        unstuck = false
        isDragging = true
        mouseSamples = []
        spring.use(.follow)
    }

    func dragMoved() {
        let mouse = NSEvent.mouseLocation
        let dx = mouse.x - dragStartMouse.x, dy = mouse.y - dragStartMouse.y
        // Sticky: the panel only gives a little until you've pulled it far enough, then it breaks free.
        if !unstuck, hypot(dx, dy) > 28 { unstuck = true }
        let pull: CGFloat = unstuck ? 1 : 0.3
        spring.animate(to: NSPoint(x: dragStartOrigin.x + dx * pull, y: dragStartOrigin.y + dy * pull))

        let now = ProcessInfo.processInfo.systemUptime
        mouseSamples.append((now, mouse))
        mouseSamples.removeAll { now - $0.time > 0.1 }
    }

    /// Picks the corner the panel is heading for (so a flick throws it there) and bounces it in.
    func endDrag() {
        isDragging = false
        var velocity = CGVector.zero
        if let first = mouseSamples.first, let last = mouseSamples.last, last.time - first.time > 0.01 {
            let dt = last.time - first.time
            velocity = CGVector(dx: (last.point.x - first.point.x) / dt, dy: (last.point.y - first.point.y) / dt)
            let speed = hypot(velocity.dx, velocity.dy), maxSpeed: CGFloat = 2400
            if speed > maxSpeed { velocity = CGVector(dx: velocity.dx / speed * maxSpeed, dy: velocity.dy / speed * maxSpeed) }
        }
        if !unstuck { velocity = .zero }

        let projected = NSPoint(x: frame.midX + velocity.dx * 0.12, y: frame.midY + velocity.dy * 0.12)
        let target = NSScreen.screens.first { $0.frame.contains(projected) }
            ?? NSScreen.screens.first { $0.frame.contains(NSPoint(x: frame.midX, y: frame.midY)) }
            ?? screen ?? NSScreen.screens.first
        guard let target else { return }
        let visible = target.visibleFrame
        corner = Corner(isTop: projected.y > visible.midY, isLeft: projected.x < visible.midX)

        spring.use(.snap)
        spring.velocity = CGVector(dx: velocity.dx * 0.6, dy: velocity.dy * 0.6)
        spring.animate(to: origin(for: corner, on: target))
    }
}

/// Hosts the content and takes the first click.
///
/// The panel is a palette: it floats over whatever you're working in, and clicking it deliberately doesn't
/// activate the app. AppKit still withholds the first click from a view in a window that isn't key, spending
/// it on making the window key instead — which left the bar needing a click before it would drag, and every
/// checkbox needing one before it would tick. Nothing here wants that click, so the view asks for it.
private final class PanelHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

/// Holds the panel's SwiftUI content in a frame tall enough for anything it can grow into, hung from the
/// window's top edge — or stood on its bottom edge, in a bottom corner.
///
/// The content is laid out in that frame rather than in the window's, because a hosting view centres content
/// that doesn't fit: the window grows only once SwiftUI has measured the taller content, so for the frame or
/// two in between, everything would be shoved up by half the overflow — and whatever is mid-animation then
/// springs from there instead of from where it sits. Anchoring the content's own edge to the matching edge of
/// the window instead means a resize never moves it.
final class PanelContentView: NSView {
    /// Taller than the panel can usefully get on any screen; the window shows as much of it as it needs.
    private static let span: CGFloat = 2000

    private let host: NSView

    var fromBottom: Bool {
        didSet {
            guard fromBottom != oldValue else { return }
            needsLayout = true
        }
    }

    init(host: NSView, fromBottom: Bool) {
        self.host = host
        self.fromBottom = fromBottom
        super.init(frame: .zero)
        autoresizesSubviews = false // the host keeps its own size; see above
        addSubview(host)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("not loaded from a nib") }

    /// Plain, unflipped coordinates — y = 0 is the bottom edge — so that moving the panel between a top and a
    /// bottom corner only moves the host, and never restates which way the view is flipped: AppKit settles
    /// that with the backing layer when the view is first drawn, and answering differently later leaves the
    /// content rendered and hit-tested upside down.
    override func layout() {
        super.layout()
        host.frame = NSRect(
            x: 0,
            y: fromBottom ? 0 : bounds.height - Self.span,
            width: bounds.width,
            height: Self.span
        )
    }

    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        needsLayout = true
    }
}

/// Moves a window toward a target point with a damped spring, so motion overshoots and settles.
@MainActor
final class WindowSpring {
    enum Feel {
        case follow // tight, for tracking the mouse
        case snap   // bouncy, for landing in a corner
    }

    weak var window: NSWindow?
    var motion = PanelVariant.standard.motion
    var target = NSPoint.zero
    var velocity = CGVector.zero
    private var stiffness: CGFloat = 260
    private var damping: CGFloat = 16
    private var position = NSPoint.zero
    private var timer: Timer?

    var isRunning: Bool { timer != nil }

    func use(_ feel: Feel) {
        switch feel {
        case .follow: stiffness = motion.followStiffness; damping = motion.followDamping
        case .snap: stiffness = motion.snapStiffness; damping = motion.snapDamping
        }
    }

    func animate(to point: NSPoint) {
        target = point
        guard timer == nil, let window else { return }
        position = window.frame.origin
        let timer = Timer(timeInterval: 1.0 / 120, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.step(1.0 / 120) }
        }
        RunLoop.main.add(timer, forMode: .common) // keeps running while the mouse is held down
        self.timer = timer
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        velocity = .zero
    }

    private func step(_ dt: CGFloat) {
        guard let window else { return stop() }
        let substeps = 4, h = dt / CGFloat(substeps)
        for _ in 0..<substeps {
            velocity.dx += (stiffness * (target.x - position.x) - damping * velocity.dx) * h
            velocity.dy += (stiffness * (target.y - position.y) - damping * velocity.dy) * h
            position.x += velocity.dx * h
            position.y += velocity.dy * h
        }
        if hypot(target.x - position.x, target.y - position.y) < 0.3, hypot(velocity.dx, velocity.dy) < 4 {
            window.setFrameOrigin(target)
            stop()
        } else {
            window.setFrameOrigin(position)
        }
    }
}

/// Makes a view the panel's handle: drag to move it with a sticky spring, tap to run `onTap`.
struct PanelDragHandle: ViewModifier {
    let panel: FloatingPanel
    var onTap: () -> Void = {}
    @State private var pressStart: NSPoint?
    @State private var dragging = false

    func body(content: Content) -> some View {
        content
            .contentShape(Rectangle())
            .onHover { inside in inside ? NSCursor.openHand.push() : NSCursor.pop() }
            // One gesture for both, so a tap and a drag never compete: moving more than a few points makes it a drag.
            .gesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .global)
                    .onChanged { _ in
                        let mouse = NSEvent.mouseLocation
                        if pressStart == nil { pressStart = mouse }
                        if !dragging, let start = pressStart, hypot(mouse.x - start.x, mouse.y - start.y) > 3 {
                            dragging = true
                            panel.beginDrag(from: start)
                        }
                        if dragging { panel.dragMoved() }
                    }
                    .onEnded { _ in
                        if dragging { panel.endDrag() } else { onTap() }
                        dragging = false
                        pressStart = nil
                    }
            )
    }
}

extension View {
    func panelDragHandle(_ panel: FloatingPanel, onTap: @escaping () -> Void = {}) -> some View {
        modifier(PanelDragHandle(panel: panel, onTap: onTap))
    }
}
