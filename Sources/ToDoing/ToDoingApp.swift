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
    private var panel: FloatingPanel!
    private var statusItem: NSStatusItem!

    func applicationDidFinishLaunching(_ notification: Notification) {
        panel = FloatingPanel { panel in PanelView(panel: panel).environmentObject(store) }
        applyAppearance()
        panel.orderFrontRegardless()
        setUpStatusItem()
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
        let defaults = UserDefaults.standard

        menu.addItem(item(panel.isVisible ? "Hide panel" : "Show panel", #selector(togglePanel)))
        menu.addItem(.separator())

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

        let glass = item("Clear glass", #selector(toggleClearGlass))
        glass.state = defaults.object(forKey: SettingsKey.clearGlass) as? Bool ?? true ? .on : .off
        menu.addItem(glass)

        let tintMenu = NSMenu()
        let current = defaults.object(forKey: SettingsKey.tint) as? Double ?? 0.15
        for value in [0.0, 0.15, 0.3, 0.5, 0.7] {
            let entry = item(value == 0 ? "None" : "\(Int(value * 100))%", #selector(setTint(_:)))
            entry.representedObject = value
            entry.state = abs(current - value) < 0.01 ? .on : .off
            tintMenu.addItem(entry)
        }
        let tintItem = NSMenuItem(title: "Background fill", action: nil, keyEquivalent: "")
        tintItem.submenu = tintMenu
        menu.addItem(tintItem)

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

    @objc private func toggleClearGlass() {
        let defaults = UserDefaults.standard
        let isClear = defaults.object(forKey: SettingsKey.clearGlass) as? Bool ?? true
        defaults.set(!isClear, forKey: SettingsKey.clearGlass)
    }

    @objc private func setTint(_ sender: NSMenuItem) {
        UserDefaults.standard.set(sender.representedObject as? Double ?? 0.15, forKey: SettingsKey.tint)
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
