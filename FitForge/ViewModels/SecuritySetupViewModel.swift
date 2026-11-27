import Foundation
import SwiftUI

/// Drives the first-time Security Setup wizard (Method -> Create -> Confirm -> Biometric Opt-in).
@MainActor
final class SecuritySetupViewModel: ObservableObject {
    enum Step: Equatable {
        case chooseMethod
        case createCredential
        case confirmCredential
        case biometricOptIn
    }

    @Published var step: Step = .chooseMethod
    @Published var selectedMethod: AuthMethod = .pin
    @Published var firstPIN: String = ""
    @Published var confirmPIN: String = ""
    @Published var firstPattern: [Int] = []
    @Published var confirmPattern: [Int] = []
    @Published var errorMessage: String?
    @Published var shakeTrigger: Int = 0
    @Published var isSaving: Bool = false

    private let hapticService: HapticServicing

    init(hapticService: HapticServicing? = nil) {
        self.hapticService = hapticService ?? HapticService.shared
    }

    func selectMethod(_ method: AuthMethod) {
        selectedMethod = method
        resetCredentials()
        step = .createCredential
        hapticService.selection()
    }

    func handlePINDigit(_ digit: String) {
        guard !isSaving else { return }
        errorMessage = nil

        switch step {
        case .createCredential:
            guard firstPIN.count < AppConstants.pinLength else { return }
            firstPIN.append(digit)
            hapticService.impact(.light)
            if firstPIN.count == AppConstants.pinLength {
                validateFirstPIN()
            }
        case .confirmCredential:
            guard confirmPIN.count < AppConstants.pinLength else { return }
            confirmPIN.append(digit)
            hapticService.impact(.light)
            if confirmPIN.count == AppConstants.pinLength {
                validateConfirmPIN()
            }
        default:
            break
        }
    }

    func handlePINBackspace() {
        guard !isSaving else { return }
        errorMessage = nil
        switch step {
        case .createCredential:
            if !firstPIN.isEmpty {
                firstPIN.removeLast()
                hapticService.impact(.soft)
            }
        case .confirmCredential:
            if !confirmPIN.isEmpty {
                confirmPIN.removeLast()
                hapticService.impact(.soft)
            }
        default:
            break
        }
    }

    func handlePatternCompleted(_ nodes: [Int]) {
        guard !isSaving else { return }
        errorMessage = nil

        switch step {
        case .createCredential:
            let validation = ValidationUtilities.validatePattern(nodes)
            guard validation.isValid else {
                errorMessage = validation.errorMessage
                firstPattern = []
                shakeTrigger += 1
                hapticService.notification(.error)
                return
            }
            firstPattern = nodes
            confirmPattern = []
            step = .confirmCredential
            hapticService.notification(.success)

        case .confirmCredential:
            if nodes == firstPattern {
                confirmPattern = nodes
                hapticService.notification(.success)
            } else {
                confirmPattern = []
                errorMessage = "Patterns do not match. Draw the same pattern again."
                shakeTrigger += 1
                hapticService.notification(.error)
            }
        default:
            break
        }
    }

    func advanceAfterPatternConfirmation(biometricAvailable: Bool, authViewModel: AuthViewModel) async {
        guard !confirmPattern.isEmpty, confirmPattern == firstPattern else { return }
        if biometricAvailable {
            step = .biometricOptIn
        } else {
            await finalizeSetup(enableBiometrics: false, authViewModel: authViewModel)
        }
    }

    func advanceAfterPINConfirmation(biometricAvailable: Bool, authViewModel: AuthViewModel) async {
        guard confirmPIN == firstPIN, confirmPIN.count == AppConstants.pinLength else { return }
        if biometricAvailable {
            step = .biometricOptIn
        } else {
            await finalizeSetup(enableBiometrics: false, authViewModel: authViewModel)
        }
    }

    func finalizeSetup(enableBiometrics: Bool, authViewModel: AuthViewModel) async {
        guard !isSaving else { return }
        isSaving = true
        errorMessage = nil

        let rawCredential: String
        switch selectedMethod {
        case .pin:
            rawCredential = firstPIN
        case .pattern:
            rawCredential = ValidationUtilities.canonicalPatternString(firstPattern)
        }

        do {
            try await authViewModel.saveNewCredential(
                method: selectedMethod,
                rawCredential: rawCredential,
                enableBiometrics: enableBiometrics
            )
        } catch {
            errorMessage = error.localizedDescription
            hapticService.notification(.error)
        }
        isSaving = false
    }

    func goBack() {
        errorMessage = nil
        switch step {
        case .chooseMethod:
            break
        case .createCredential:
            resetCredentials()
            step = .chooseMethod
        case .confirmCredential:
            confirmPIN = ""
            confirmPattern = []
            step = .createCredential
        case .biometricOptIn:
            confirmPIN = ""
            confirmPattern = []
            step = .createCredential
        }
    }

    var patternStrengthDescription: String? {
        guard selectedMethod == .pattern, step == .createCredential, !firstPattern.isEmpty else {
            return nil
        }
        if firstPattern.count >= AppConstants.patternRecommendedNodes {
            return "Strong pattern (\(firstPattern.count) dots)"
        }
        return "Valid (\(firstPattern.count) dots) — 6+ dots recommended"
    }

    private func validateFirstPIN() {
        let result = ValidationUtilities.validatePIN(firstPIN)
        if result.isValid {
            confirmPIN = ""
            step = .confirmCredential
            hapticService.notification(.success)
        } else {
            errorMessage = result.errorMessage
            firstPIN = ""
            shakeTrigger += 1
            hapticService.notification(.error)
        }
    }

    private func validateConfirmPIN() {
        if confirmPIN == firstPIN {
            hapticService.notification(.success)
        } else {
            errorMessage = "PINs do not match. Re-enter to confirm."
            confirmPIN = ""
            shakeTrigger += 1
            hapticService.notification(.error)
        }
    }

    private func resetCredentials() {
        firstPIN = ""
        confirmPIN = ""
        firstPattern = []
        confirmPattern = []
        errorMessage = nil
    }
}
