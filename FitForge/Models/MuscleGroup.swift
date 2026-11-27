import SwiftUI

/// Supported workout muscle groups and muted Denim Latte-compatible chart/icon colors.
enum MuscleGroup: String, CaseIterable, Codable, Identifiable {
    case chest = "Chest"
    case back = "Back"
    case legs = "Legs"
    case shoulders = "Shoulders"
    case arms = "Arms"
    case core = "Core"
    case cardio = "Cardio"
    case fullBody = "Full Body"

    var id: String { rawValue }

    var displayName: String { rawValue }

    var symbolName: String {
        switch self {
        case .chest: return "dumbbell.fill"
        case .back: return "figure.strengthtraining.traditional"
        case .legs: return "figure.walk"
        case .shoulders: return "figure.arms.open"
        case .arms: return "figure.strengthtraining.functional"
        case .core: return "figure.core.training"
        case .cardio: return "heart.circle.fill"
        case .fullBody: return "flame.fill"
        }
    }

    /// Muted athletic colors led by Denim Blue and Latte Brown, distinguishable in both Dark and Light mode.
    var accentColor: Color {
        switch self {
        case .chest: return Theme.denimBlue
        case .back: return Theme.latteBrown
        case .legs: return Theme.adaptiveColor(light: "3E6B5C", dark: "639986")
        case .shoulders: return Theme.adaptiveColor(light: "456B8A", dark: "9AB9D4")
        case .arms: return Theme.adaptiveColor(light: "7C5B46", dark: "B58E74")
        case .core: return Theme.adaptiveColor(light: "5C677D", dark: "8E9AAF")
        case .cardio: return Theme.adaptiveColor(light: "A35757", dark: "C97B7B")
        case .fullBody: return Theme.adaptiveColor(light: "493326", dark: "D7C0AF")
        }
    }
}
