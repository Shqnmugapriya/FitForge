import Foundation

/// Supported local application-lock credential methods.
enum AuthMethod: String, Codable, CaseIterable, Identifiable {
    case pin
    case pattern

    var id: String { rawValue }

    var title: String {
        switch self {
        case .pin: return "6-Digit PIN"
        case .pattern: return "3×3 Pattern Lock"
        }
    }

    var subtitle: String {
        switch self {
        case .pin: return "Quick numeric passcode with metallic keypad"
        case .pattern: return "Connect 4 or more dots on a 3×3 grid"
        }
    }

    var symbolName: String {
        switch self {
        case .pin: return "ellipsis.rectangle.fill"
        case .pattern: return "circle.grid.3x3.fill"
        }
    }
}

/// Device biometric capability reported by LocalAuthentication.
enum BiometricAvailability: Equatable {
    case faceID
    case touchID
    case unavailable(reason: String)

    var isAvailable: Bool {
        switch self {
        case .faceID, .touchID: return true
        case .unavailable: return false
        }
    }

    var displayName: String {
        switch self {
        case .faceID: return "Face ID"
        case .touchID: return "Touch ID"
        case .unavailable: return "Biometrics Unavailable"
        }
    }

    var symbolName: String {
        switch self {
        case .faceID: return "faceid"
        case .touchID: return "touchid"
        case .unavailable: return "lock.slash"
        }
    }
}
