import SwiftUI

/// Supported workout muscle groups and training categories.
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

    var accentColor: Color {
        switch self {
        case .chest: return Theme.metallicGold
        case .back: return Color(hex: "60A5FA")
        case .legs: return Color(hex: "34D399")
        case .shoulders: return Color(hex: "FBBF24")
        case .arms: return Color(hex: "F472B6")
        case .core: return Color(hex: "A78BFA")
        case .cardio: return Color(hex: "FB7185")
        case .fullBody: return Theme.titaniumSilver
        }
    }
}
