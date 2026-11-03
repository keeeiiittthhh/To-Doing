import AppKit
import ServiceManagement
import SwiftUI
import ToDoingCore

@main
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private static let shared = AppDelegate()

    static func main() {
        let app = NSApplication.shared
        app.delegate = shared
        app.setActivationPolicy(.accessory) // no Dock icon
        app.run()
    }

    private let store = TaskStore()
    private let variants = VariantStore()
    private var panel: FloatingPanel!
    private var statusItem: NSStatusItem!
    private var keyMonitor: Any?

    func applicationDidFinishLaunching(_ notification: Notification) {
        panel = FloatingPanel(variants: variants) { panel in
            PanelView(panel: panel)
                .environmentObject(store)
                .environmentObject(variants)
        }
        applyAppearance()
        panel.orderFrontRegardless()
        setUpStatusItem()
        watchForVariantKeys()
        LoginItem.enableOnFirstLaunch()
    }

    func applicationWillTerminate(_ notification: Notification) {
        store.saveNow()
    }

    // MARK: Menu-bar item

    private func setUpStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.image = NSImage(systemSymbolName: "checklist", accessibilityDescription: "To-do(ing)")
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        menu.addItem(item(panel.isVisible ? "Hide panel" : "Show panel", #selector(togglePanel)))
        menu.addItem(.separator())

        let designs = NSMenu()
        for option in variants.all {
            let entry = item(option.name, #selector(setVariant(_:)))
            entry.representedObject = option.name
            entry.state = variants.current.name == option.name ? .on : .off
            designs.addItem(entry)
        }
        let designItem = NSMenuItem(title: "Design", action: nil, keyEquivalent: "")
        designItem.submenu = designs
        menu.addItem(designItem)

        let appearances = NSMenu()
        for option in PanelAppearance.allCases {
            let entry = item(option.title, #selector(setAppearance(_:)))
            entry.representedObject = option.rawValue
            entry.state = PanelAppearance.saved == option ? .on : .off
            appearances.addItem(entry)
        }
        let appearanceItem = NSMenuItem(title: "Appearance", action: nil, keyEquivalent: "")
        appearanceItem.submenu = appearances
        menu.addItem(appearanceItem)

        menu.addItem(.separator())
        let login = item("Open at login", #selector(toggleLoginItem))
        login.state = LoginItem.isEnabled ? .on : .off
        menu.addItem(login)
        menu.addItem(.separator())
        menu.addItem(item("Quit To-do(ing)", #selector(quit), key: "q"))
    }

    private func item(_ title: String, _ action: Selector, key: String = "") -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
        return item
    }

    @objc private func togglePanel() {
        panel.isVisible ? panel.orderOut(nil) : panel.orderFrontRegardless()
    }

    /// Set on the window rather than the app, so the panel can be light while the menu it came from stays
    /// in step with the rest of the Mac.
    private func applyAppearance() {
        panel.appearance = PanelAppearance.saved.nsAppearance
    }

    @objc private func setAppearance(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String else { return }
        UserDefaults.standard.set(raw, forKey: SettingsKey.appearance)
        applyAppearance()
    }

    // MARK: Designs

    @objc private func setVariant(_ sender: NSMenuItem) {
        guard let name = sender.representedObject as? String else { return }
        switchTo(name)
    }

    private func switchTo(_ name: String) {
        variants.select(name)
        panel.variantDidChange()
    }

    /// Option-bracket steps through the designs, for comparing two of them without going via the menu
    /// each time. A local monitor only sees the keys while the app is key — which the panel becomes on
    /// the first click, since it takes first mouse. A global hotkey would need Accessibility access.
    private func watchForVariantKeys() {
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            // Read what's wanted off the event here: NSEvent isn't Sendable, so it can't cross onto the
            // main actor below, and a single character can.
            guard event.modifierFlags.contains(.option),
                  let key = event.charactersIgnoringModifiers,
                  key == "[" || key == "]" else { return event }
            MainActor.assumeIsolated { self?.cycle(by: key == "]" ? 1 : -1) }
            return nil
        }
    }

    private func cycle(by step: Int) {
        variants.cycle(by: step)
        panel.variantDidChange()
    }

    @objc private func toggleLoginItem() {
        LoginItem.set(!LoginItem.isEnabled)
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}

/// Opens the app automatically when you log in (System Settings › General › Login Items).
enum LoginItem {
    static var isEnabled: Bool { SMAppService.mainApp.status == .enabled }

    static func set(_ enabled: Bool) {
        do {
            if enabled { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
        } catch {
            NSLog("ToDoing: couldn't update login item: \(error)")
        }
    }

    static func enableOnFirstLaunch() {
        // Only a real .app bundle can be a login item; skip when run via `swift run`.
        guard Bundle.main.bundleIdentifier != nil else { return }
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: SettingsKey.registeredLoginItem) else { return }
        set(true)
        defaults.set(true, forKey: SettingsKey.registeredLoginItem)
    }
}
