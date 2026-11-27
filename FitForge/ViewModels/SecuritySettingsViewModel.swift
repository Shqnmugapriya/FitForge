import Foundation

/// Drives Security Settings: re-authenticating before changing PIN, Pattern, method, or biometrics.
@MainActor
final class SecuritySettingsViewModel: ObservableObject {
    enum ActiveSheet: Identifiable, Equatable {
        case changeCredential(targetMethod: AuthMethod)

        var id: String {
            switch self {
            case .changeCredential(let method):
                return "change-\(method.rawValue)"
            }
        }
    }

    enum ChangeStage: Equatable {
        case verifyCurrent
        case enterNew
        case confirmNew
    }

    @Published var activeSheet: ActiveSheet?
    @Published var stage: ChangeStage = .verifyCurrent
    @Published var currentPIN: String = ""
    @Published var currentPattern: [Int] = []
    @Published var newPIN: String = ""
    @Published var confirmPIN: String = ""
    @Published var newPattern: [Int] = []
    @Published var confirmPattern: [Int] = []
    @Published var errorMessage: String?
    @Published var statusBanner: String?
    @Published var shakeTrigger: Int = 0
    @Published var isProcessing: Bool = false

    private let hapticService: HapticServicing

    init(hapticService: HapticServicing? = nil) {
        self.hapticService = hapticService ?? HapticService.shared
    }

    func beginCredentialChange(targetMethod: AuthMethod) {
        resetFlow()
        activeSheet = .changeCredential(targetMethod: targetMethod)
    }

    func toggleBiometrics(enabled: Bool, authViewModel: AuthViewModel) {
        do {
            try authViewModel.setBiometricEnabled(enabled)
            statusBanner = enabled
                ? "\(authViewModel.biometricAvailability.displayName) enabled."
                : "Biometric unlock disabled."
            hapticService.notification(.success)
        } catch {
            errorMessage = error.localizedDescription
            hapticService.notification(.error)
        }
    }

    func handlePINDigit(_ digit: String, authViewModel: AuthViewModel, targetMethod: AuthMethod) async {
        guard !isProcessing else { return }
        errorMessage = nil

        switch stage {
        case .verifyCurrent:
            guard currentPIN.count < AppConstants.pinLength else { return }
            currentPIN.append(digit)
            hapticService.impact(.light)
            if currentPIN.count == AppConstants.pinLength {
                await verifyCurrentCredential(currentPIN, authViewModel: authViewModel)
            }
        case .enterNew:
            guard newPIN.count < AppConstants.pinLength else { return }
            newPIN.append(digit)
            hapticService.impact(.light)
            if newPIN.count == AppConstants.pinLength {
                let validation = ValidationUtilities.validatePIN(newPIN)
                if validation.isValid {
                    confirmPIN = ""
                    stage = .confirmNew
                    hapticService.notification(.success)
                } else {
                    newPIN = ""
                    errorMessage = validation.errorMessage
                    shakeTrigger += 1
                    hapticService.notification(.error)
                }
            }
        case .confirmNew:
            guard confirmPIN.count < AppConstants.pinLength else { return }
            confirmPIN.append(digit)
            hapticService.impact(.light)
            if confirmPIN.count == AppConstants.pinLength {
                if confirmPIN == newPIN {
                    await saveUpdatedCredential(
                        method: targetMethod,
                        rawCredential: newPIN,
                        authViewModel: authViewModel
                    )
                } else {
                    confirmPIN = ""
                    errorMessage = "PINs do not match. Try again."
                    shakeTrigger += 1
                    hapticService.notification(.error)
                }
            }
        }
    }

    func handlePINBackspace() {
        guard !isProcessing else { return }
        errorMessage = nil
        switch stage {
        case .verifyCurrent:
            if !currentPIN.isEmpty { currentPIN.removeLast() }
        case .enterNew:
            if !newPIN.isEmpty { newPIN.removeLast() }
        case .confirmNew:
            if !confirmPIN.isEmpty { confirmPIN.removeLast() }
        }
    }

    func handlePatternCompleted(_ nodes: [Int], authViewModel: AuthViewModel, targetMethod: AuthMethod) async {
        guard !isProcessing else { return }
        errorMessage = nil

        switch stage {
        case .verifyCurrent:
            let raw = ValidationUtilities.canonicalPatternString(nodes)
            await verifyCurrentCredential(raw, authViewModel: authViewModel)
        case .enterNew:
            let validation = ValidationUtilities.validatePattern(nodes)
            if validation.isValid {
                newPattern = nodes
                confirmPattern = []
                stage = .confirmNew
                hapticService.notification(.success)
            } else {
                newPattern = []
                errorMessage = validation.errorMessage
                shakeTrigger += 1
                hapticService.notification(.error)
            }
        case .confirmNew:
            if nodes == newPattern {
                let raw = ValidationUtilities.canonicalPatternString(newPattern)
                await saveUpdatedCredential(
                    method: targetMethod,
                    rawCredential: raw,
                    authViewModel: authViewModel
                )
            } else {
                confirmPattern = []
                errorMessage = "Patterns do not match. Draw your new pattern again."
                shakeTrigger += 1
                hapticService.notification(.error)
            }
        }
    }

    private func verifyCurrentCredential(_ raw: String, authViewModel: AuthViewModel) async {
        isProcessing = true
        let ok = await authViewModel.verifyCredential(raw, unlockOnSuccess: false)
        isProcessing = false

        if ok {
            stage = .enterNew
            errorMessage = nil
        } else {
            currentPIN = ""
            currentPattern = []
            errorMessage = authViewModel.authErrorMessage ?? "Current credential could not be verified."
            shakeTrigger += 1
        }
    }

    private func saveUpdatedCredential(
        method: AuthMethod,
        rawCredential: String,
        authViewModel: AuthViewModel
    ) async {
        isProcessing = true
        let keepBiometrics = authViewModel.securityConfig?.biometricEnabled ?? false
        do {
            try await authViewModel.saveNewCredential(
                method: method,
                rawCredential: rawCredential,
                enableBiometrics: keepBiometrics
            )
            statusBanner = "\(method.title) updated successfully."
            activeSheet = nil
            resetFlow()
        } catch {
            errorMessage = error.localizedDescription
            hapticService.notification(.error)
        }
        isProcessing = false
    }

    func resetFlow() {
        stage = .verifyCurrent
        currentPIN = ""
        currentPattern = []
        newPIN = ""
        confirmPIN = ""
        newPattern = []
        confirmPattern = []
        errorMessage = nil
        isProcessing = false
    }
}
