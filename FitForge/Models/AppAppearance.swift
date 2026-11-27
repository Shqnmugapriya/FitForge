import SwiftUI

/// User-selectable color appearance modes for the Denim Latte adaptive theme.
enum AppAppearance: String, CaseIterable, Codable, Identifiable {
    case dark = "Dark"
    case light = "Light"
    case system = "System Default"

    var id: String { rawValue }

    var symbolName: String {
        switch self {
        case .dark: return "moon.fill"
        case .light: return "sun.max.fill"
        case .system: return "iphone"
        }
    }

    var title: String {
        switch self {
        case .dark:   return "Dark"
        case .light:  return "Light"
        case .system: return "System Default"
        }
    }

    var preferredColorScheme: ColorScheme? {
        switch self {
        case .dark:   return .dark
        case .light:  return .light
        case .system: return nil
        }
    }
}
