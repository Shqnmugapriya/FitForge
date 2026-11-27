import Foundation
import LocalAuthentication

enum BiometricEvaluationResult: Equatable {
    case success
    case cancelled
    case fallbackRequested
    case failed(String)
    case unavailable(String)
}

protocol BiometricServicing {
    func availability() -> BiometricAvailability
    func authenticate(reason: String) async -> BiometricEvaluationResult
}

/// Native Face ID / Touch ID service powered by LocalAuthentication.
final class BiometricService: BiometricServicing {
    func availability() -> BiometricAvailability {
        let context = LAContext()
        var error: NSError?
        let canEvaluate = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)

        guard canEvaluate else {
            let biometryName: String = {
                switch context.biometryType {
                case .faceID: return "Face ID"
                case .touchID: return "Touch ID"
                default: return "Biometrics"
                }
            }()
            return .unavailable(
                reason: Self.userFriendlyUnavailableReason(from: error, biometryName: biometryName)
            )
        }

        switch context.biometryType {
        case .faceID:
            return .faceID
        case .touchID:
            return .touchID
        case .opticID:
            return .unavailable(reason: "Unsupported biometry type.")
        case .none:
            return .unavailable(reason: "Biometric hardware is not enrolled.")
        @unknown default:
            return .unavailable(reason: "Biometric authentication is unavailable.")
        }
    }

    func authenticate(reason: String) async -> BiometricEvaluationResult {
        let context = LAContext()
        context.localizedFallbackTitle = "Use App Lock"

        var authError: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &authError) else {
            let message = authError?.localizedDescription ?? "Biometrics are unavailable."
            return .unavailable(message)
        }

        return await withCheckedContinuation { continuation in
            context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: reason) { success, error in
                if success {
                    continuation.resume(returning: .success)
                    return
                }

                guard let laError = error as? LAError else {
                    continuation.resume(returning: .failed("Biometric verification did not succeed."))
                    return
                }

                switch laError.code {
                case .userCancel, .appCancel, .systemCancel:
                    continuation.resume(returning: .cancelled)
                case .userFallback:
                    continuation.resume(returning: .fallbackRequested)
                case .biometryLockout:
                    continuation.resume(returning: .failed("Biometrics temporarily locked. Use your PIN or Pattern."))
                case .biometryNotAvailable, .biometryNotEnrolled, .passcodeNotSet:
                    continuation.resume(returning: .unavailable(laError.localizedDescription))
                default:
                    continuation.resume(returning: .failed("Biometric match failed. Try again or use your PIN/Pattern."))
                }
            }
        }
    }

    static func userFriendlyUnavailableReason(from error: NSError?, biometryName: String) -> String {
        guard let error, error.domain == LAError.errorDomain,
              let code = LAError.Code(rawValue: error.code) else {
            return error?.localizedDescription ?? "\(biometryName) is unavailable on this device."
        }

        switch code {
        case .biometryNotEnrolled:
            return "\(biometryName) is not enrolled on this device. Enroll in iOS Settings (or Device → Face ID in Device Hub on Simulator)."
        case .biometryNotAvailable:
            return "\(biometryName) hardware is not available on this device."
        case .biometryLockout:
            return "\(biometryName) is temporarily locked due to too many failed attempts. Unlock your device passcode to re-enable."
        case .passcodeNotSet:
            return "Set a device passcode in iOS Settings to enable \(biometryName)."
        default:
            return error.localizedDescription
        }
    }
}
