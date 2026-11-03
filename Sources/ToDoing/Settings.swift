import AppKit

/// UserDefaults keys shared by the panel (via @AppStorage) and the menu-bar menu.
enum SettingsKey {
    // Both of these now live on PanelVariant. They are read once at launch, to carry a choice made
    // before variants existed into a variant of your own; nothing writes them any more.
    static let tint = "tintOpacity"          // 0...1, fill in the system background color, laid over the glass
    static let clearGlass = "clearGlass"     // true = clear Liquid Glass, false = regular (frostier)
    static let corner = "panelCorner"           // Corner raw value; defaults to top right
    static let variant = "panelVariant"         // PanelVariant name; defaults to Standard
    static let appearance = "panelAppearance"   // PanelAppearance raw value; defaults to following the system
    static let registeredLoginItem = "didRegisterLoginItem"
}

/// Whether the panel takes the system's light or dark setting, or stays in one of them.
///
/// Pinning is worth offering because the panel lives on the desktop rather than in a window: which one reads
/// better depends on the wallpaper behind it, not on how the rest of the Mac is set.
enum PanelAppearance: String, CaseIterable {
    case automatic, light, dark

    static var saved: PanelAppearance {
        PanelAppearance(rawValue: UserDefaults.standard.string(forKey: SettingsKey.appearance) ?? "") ?? .automatic
    }

    var title: String {
        switch self {
        case .automatic: "Automatic"
        case .light: "Light"
        case .dark: "Dark"
        }
    }

    /// Nil leaves the window following the system, which is what `automatic` means.
    var nsAppearance: NSAppearance? {
        switch self {
        case .automatic: nil
        case .light: NSAppearance(named: .aqua)
        case .dark: NSAppearance(named: .darkAqua)
        }
    }
}
