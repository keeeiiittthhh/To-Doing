import Foundation

/// UserDefaults keys shared by the panel (via @AppStorage) and the menu-bar menu.
enum SettingsKey {
    static let tint = "tintOpacity"          // 0...1, fill in the system background color, laid over the glass
    static let clearGlass = "clearGlass"     // true = clear Liquid Glass, false = regular (frostier)
    static let collapsed = "panelCollapsed"
    static let corner = "panelCorner"           // Corner raw value; defaults to top right
    static let registeredLoginItem = "didRegisterLoginItem"
}
