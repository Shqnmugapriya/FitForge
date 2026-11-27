import LocalAuthentication
import SwiftUI
import XCTest
@testable import FitForge

@MainActor
final class AuthSecurityTests: XCTestCase {
    private let testIterations = 10_000

    func testWeakPINRejection() {
        XCTAssertFalse(ValidationUtilities.validatePIN("000000").isValid)
        XCTAssertFalse(ValidationUtilities.validatePIN("111111").isValid)
        XCTAssertFalse(ValidationUtilities.validatePIN("123456").isValid)
        XCTAssertFalse(ValidationUtilities.validatePIN("654321").isValid)
        XCTAssertFalse(ValidationUtilities.validatePIN("12345").isValid)
        XCTAssertTrue(ValidationUtilities.validatePIN("258049").isValid)
    }

    func testFirstTimePINSetupAndVerification() async {
        let keychain = InMemoryKeychainService()
        let biometrics = MockBiometricService()
        biometrics.mockAvailability = .unavailable(reason: "Test")
        let haptics = MockHapticService()

        let authVM = AuthViewModel(
            keychainService: keychain,
            cryptoService: CryptoService(),
            biometricService: biometrics,
            hapticService: haptics,
            pbkdf2Iterations: testIterations
        )
        authVM.completeSplashAndRoute()
        XCTAssertEqual(authVM.authFlowState, .setup)

        let setupVM = SecuritySetupViewModel(hapticService: haptics)
        setupVM.selectMethod(.pin)

        for ch in "258049" {
            setupVM.handlePINDigit(String(ch))
        }
        XCTAssertEqual(setupVM.step, .confirmCredential)

        for ch in "258049" {
            setupVM.handlePINDigit(String(ch))
        }
        await setupVM.advanceAfterPINConfirmation(biometricAvailable: false, authViewModel: authVM)

        XCTAssertEqual(authVM.authFlowState, .unlocked)
        XCTAssertNotNil(keychain.storedConfig)
        XCTAssertEqual(keychain.storedConfig?.authMethod, .pin)
        XCTAssertNotEqual(keychain.storedConfig?.verifierHashBase64, "258049")

        authVM.lockApp()
        XCTAssertEqual(authVM.authFlowState, .locked)

        let wrongResult = await authVM.verifyCredential("999999")
        XCTAssertFalse(wrongResult)
        XCTAssertEqual(authVM.authFlowState, .locked)

        let rightResult = await authVM.verifyCredential("258049")
        XCTAssertTrue(rightResult)
        XCTAssertEqual(authVM.authFlowState, .unlocked)
    }

    func testPINConfirmationMismatchResetsConfirmation() {
        let setupVM = SecuritySetupViewModel(hapticService: MockHapticService())
        setupVM.selectMethod(.pin)

        for ch in "258049" { setupVM.handlePINDigit(String(ch)) }
        XCTAssertEqual(setupVM.step, .confirmCredential)

        for ch in "258048" { setupVM.handlePINDigit(String(ch)) }
        XCTAssertEqual(setupVM.confirmPIN, "")
        XCTAssertNotNil(setupVM.errorMessage)
        XCTAssertEqual(setupVM.step, .confirmCredential)
    }

    func testPatternCreationValidationAndIntermediateNodes() async {
        XCTAssertEqual(PatternGridHelper.intermediateNode(from: 0, to: 2), 1)
        XCTAssertEqual(PatternGridHelper.intermediateNode(from: 0, to: 8), 4)
        XCTAssertEqual(PatternGridHelper.intermediateNode(from: 2, to: 6), 4)
        XCTAssertNil(PatternGridHelper.intermediateNode(from: 0, to: 1))

        XCTAssertFalse(ValidationUtilities.validatePattern([0, 1, 2]).isValid)
        XCTAssertFalse(ValidationUtilities.validatePattern([0, 1, 2, 1]).isValid)
        XCTAssertTrue(ValidationUtilities.validatePattern([0, 1, 2, 5, 8]).isValid)

        let keychain = InMemoryKeychainService()
        let authVM = AuthViewModel(
            keychainService: keychain,
            cryptoService: CryptoService(),
            biometricService: MockBiometricService(),
            hapticService: MockHapticService(),
            pbkdf2Iterations: testIterations
        )
        let setupVM = SecuritySetupViewModel(hapticService: MockHapticService())
        setupVM.selectMethod(.pattern)

        setupVM.handlePatternCompleted([0, 1, 2]) // Too short
        XCTAssertEqual(setupVM.step, .createCredential)
        XCTAssertNotNil(setupVM.errorMessage)

        setupVM.handlePatternCompleted([0, 1, 2, 5, 8])
        XCTAssertEqual(setupVM.step, .confirmCredential)

        setupVM.handlePatternCompleted([0, 1, 2, 5, 8])
        await setupVM.advanceAfterPatternConfirmation(biometricAvailable: false, authViewModel: authVM)

        XCTAssertEqual(authVM.authFlowState, .unlocked)
        XCTAssertEqual(keychain.storedConfig?.authMethod, .pattern)

        authVM.lockApp()
        let verified = await authVM.verifyCredential(ValidationUtilities.canonicalPatternString([0, 1, 2, 5, 8]))
        XCTAssertTrue(verified)
        XCTAssertEqual(authVM.authFlowState, .unlocked)
    }

    func testPersistentEscalatingLockoutSurvivesRelaunch() async {
        let keychain = InMemoryKeychainService()
        let authVM = AuthViewModel(
            keychainService: keychain,
            cryptoService: CryptoService(),
            biometricService: MockBiometricService(),
            hapticService: MockHapticService(),
            pbkdf2Iterations: testIterations
        )

        try? await authVM.saveNewCredential(method: .pin, rawCredential: "482910", enableBiometrics: false)
        authVM.lockApp()

        for attempt in 1...4 {
            let ok = await authVM.verifyCredential("000000")
            XCTAssertFalse(ok)
            XCTAssertFalse(authVM.lockoutStatus.isLockedOut, "Should not lock out at attempt \(attempt)")
        }

        // 5th failed attempt -> 30s lockout
        let fifth = await authVM.verifyCredential("000000")
        XCTAssertFalse(fifth)
        XCTAssertTrue(authVM.lockoutStatus.isLockedOut)
        XCTAssertGreaterThanOrEqual(authVM.lockoutStatus.remainingSeconds, 25)
        XCTAssertLessThanOrEqual(authVM.lockoutStatus.remainingSeconds, 30)

        // Simulate app relaunch with a new AuthViewModel reading the same Keychain
        let relaunchedVM = AuthViewModel(
            keychainService: keychain,
            cryptoService: CryptoService(),
            biometricService: MockBiometricService(),
            hapticService: MockHapticService(),
            pbkdf2Iterations: testIterations
        )
        relaunchedVM.completeSplashAndRoute()
        XCTAssertEqual(relaunchedVM.authFlowState, .locked)
        XCTAssertTrue(relaunchedVM.lockoutStatus.isLockedOut)

        // Verify escalating durations directly
        XCTAssertEqual(AuthViewModel.lockoutDuration(forFailedAttempts: 5), 30)
        XCTAssertEqual(AuthViewModel.lockoutDuration(forFailedAttempts: 6), 60)
        XCTAssertEqual(AuthViewModel.lockoutDuration(forFailedAttempts: 7), 300)
    }

    func testBiometricCancellationAndNoLockDuringBiometricPrompt() async {
        let keychain = InMemoryKeychainService()
        let biometrics = MockBiometricService()
        biometrics.mockAvailability = .faceID
        biometrics.mockResult = .cancelled

        let authVM = AuthViewModel(
            keychainService: keychain,
            cryptoService: CryptoService(),
            biometricService: biometrics,
            hapticService: MockHapticService(),
            pbkdf2Iterations: testIterations
        )
        try? await authVM.saveNewCredential(method: .pin, rawCredential: "739150", enableBiometrics: true)
        authVM.lockApp()

        await authVM.attemptBiometricUnlock(isAutomatic: true)
        XCTAssertEqual(authVM.authFlowState, .locked)
        XCTAssertEqual(keychain.storedConfig?.failedAttempts, 0)

        // Duplicate automatic call within same lock session is ignored
        await authVM.attemptBiometricUnlock(isAutomatic: true)
        XCTAssertEqual(biometrics.authenticateCallCount, 1)
    }

    func testStaleBiometricResultDoesNotUnlockNewlyLockedSession() async {
        let keychain = InMemoryKeychainService()
        let biometrics = MockBiometricService()
        biometrics.mockAvailability = .faceID
        biometrics.mockResult = .success
        biometrics.delayNanoseconds = 80_000_000

        let authVM = AuthViewModel(
            keychainService: keychain,
            cryptoService: CryptoService(),
            biometricService: biometrics,
            hapticService: MockHapticService(),
            pbkdf2Iterations: testIterations
        )
        try? await authVM.saveNewCredential(method: .pin, rawCredential: "739150", enableBiometrics: true)
        authVM.lockApp()

        let task = Task {
            await authVM.attemptBiometricUnlock(isAutomatic: false)
        }
        try? await Task.sleep(nanoseconds: 20_000_000)
        // Re-lock session while biometric evaluation is in flight
        authVM.lockApp()
        await task.value

        XCTAssertEqual(authVM.authFlowState, .locked)
    }

    func testBackgroundAutoLockAndPrivacyOverlay() async {
        let keychain = InMemoryKeychainService()
        let authVM = AuthViewModel(
            keychainService: keychain,
            cryptoService: CryptoService(),
            biometricService: MockBiometricService(),
            hapticService: MockHapticService(),
            pbkdf2Iterations: testIterations
        )
        try? await authVM.saveNewCredential(method: .pin, rawCredential: "739150", enableBiometrics: false)
        XCTAssertEqual(authVM.authFlowState, .unlocked)

        authVM.handleScenePhaseChange(.inactive)
        XCTAssertTrue(authVM.showPrivacyOverlay)

        authVM.handleScenePhaseChange(.background)
        XCTAssertEqual(authVM.authFlowState, .locked)

        authVM.handleScenePhaseChange(.active)
        XCTAssertFalse(authVM.showPrivacyOverlay)
        XCTAssertEqual(authVM.authFlowState, .locked)
    }

    func testKeychainErrorFailsClosedWithoutEnteringSetup() {
        let keychain = InMemoryKeychainService()
        keychain.loadError = KeychainError.unexpectedStatus(errSecInteractionNotAllowed)

        let authVM = AuthViewModel(
            keychainService: keychain,
            cryptoService: CryptoService(),
            biometricService: MockBiometricService(),
            hapticService: MockHapticService(),
            pbkdf2Iterations: testIterations
        )
        authVM.completeSplashAndRoute()

        if case .storageError = authVM.authFlowState {
            // Expected fail-closed behavior
        } else {
            XCTFail("Expected storageError state on Keychain failure, got \(authVM.authFlowState)")
        }
    }

    func testSecurityMethodChangeRequiresCurrentVerification() async {
        let keychain = InMemoryKeychainService()
        let authVM = AuthViewModel(
            keychainService: keychain,
            cryptoService: CryptoService(),
            biometricService: MockBiometricService(),
            hapticService: MockHapticService(),
            pbkdf2Iterations: testIterations
        )
        try? await authVM.saveNewCredential(method: .pin, rawCredential: "357951", enableBiometrics: false)

        let settingsVM = SecuritySettingsViewModel(hapticService: MockHapticService())
        settingsVM.beginCredentialChange(targetMethod: .pattern)

        // Wrong current PIN
        for ch in "000000" {
            await settingsVM.handlePINDigit(String(ch), authViewModel: authVM, targetMethod: .pattern)
        }
        XCTAssertEqual(settingsVM.stage, .verifyCurrent)

        // Correct current PIN
        for ch in "357951" {
            await settingsVM.handlePINDigit(String(ch), authViewModel: authVM, targetMethod: .pattern)
        }
        XCTAssertEqual(settingsVM.stage, .enterNew)

        // Enter & confirm new pattern
        await settingsVM.handlePatternCompleted([0, 4, 8, 7, 6], authViewModel: authVM, targetMethod: .pattern)
        XCTAssertEqual(settingsVM.stage, .confirmNew)
        await settingsVM.handlePatternCompleted([0, 4, 8, 7, 6], authViewModel: authVM, targetMethod: .pattern)

        XCTAssertEqual(keychain.storedConfig?.authMethod, .pattern)
    }

    func testConstantTimeEqualityAndPBKDF2Benchmark() async throws {
        let crypto = CryptoService()
        let salt = try crypto.generateSalt(byteCount: 32)
        let d1 = try await crypto.deriveKey(credential: "829401", salt: salt, iterations: 10_000, keyByteCount: 32)
        let d2 = try await crypto.deriveKey(credential: "829401", salt: salt, iterations: 10_000, keyByteCount: 32)
        let d3 = try await crypto.deriveKey(credential: "829402", salt: salt, iterations: 10_000, keyByteCount: 32)

        XCTAssertTrue(crypto.constantTimeEqual(d1, d2))
        XCTAssertFalse(crypto.constantTimeEqual(d1, d3))

        let elapsed = await crypto.benchmarkIterations(AppConstants.pbkdf2TargetIterations)
        XCTAssertGreaterThan(elapsed, 0)
    }

    func testBiometricUnavailableUserFriendlyReasons() {
        let notEnrolled = NSError(domain: LAError.errorDomain, code: LAError.biometryNotEnrolled.rawValue)
        let notEnrolledMsg = BiometricService.userFriendlyUnavailableReason(from: notEnrolled, biometryName: "Face ID")
        XCTAssertTrue(notEnrolledMsg.contains("not enrolled"))
        XCTAssertTrue(notEnrolledMsg.contains("Face ID"))

        let passcodeNotSet = NSError(domain: LAError.errorDomain, code: LAError.passcodeNotSet.rawValue)
        let passcodeMsg = BiometricService.userFriendlyUnavailableReason(from: passcodeNotSet, biometryName: "Face ID")
        XCTAssertTrue(passcodeMsg.contains("passcode"))

        let notAvailable = NSError(domain: LAError.errorDomain, code: LAError.biometryNotAvailable.rawValue)
        let notAvailableMsg = BiometricService.userFriendlyUnavailableReason(from: notAvailable, biometryName: "Touch ID")
        XCTAssertTrue(notAvailableMsg.contains("hardware is not available"))
    }
}
