import Combine
import Foundation
import SwiftUI

/// Coordinates application-wide authentication state, Keychain config, PBKDF2 verification,
/// biometric prompts, escalating persistent lockouts, and scene-phase background privacy.
@MainActor
final class AuthViewModel: ObservableObject {
    @Published private(set) var authFlowState: AuthFlowState = .splash
    @Published private(set) var securityConfig: SecurityConfig?
    @Published private(set) var lockoutStatus: SecurityLockoutStatus = .none
    @Published private(set) var biometricAvailability: BiometricAvailability = .unavailable(reason: "Checking")
    @Published private(set) var isBiometricPromptInProgress: Bool = false
    @Published private(set) var isVerifyingCredential: Bool = false
    @Published private(set) var showPrivacyOverlay: Bool = false
    @Published var authErrorMessage: String?

    private let keychainService: KeychainServicing
    private let cryptoService: CryptoServicing
    private let biometricService: BiometricServicing
    private let hapticService: HapticServicing
    private let pbkdf2Iterations: Int

    /// Monotonically incremented whenever the app locks or resets, invalidating stale async auth completions.
    private var sessionGeneration: UInt64 = 0
    private var lockoutTimer: Timer?
    private var hasCompletedInitialSplash = false
    private var lastBiometricAutoAttemptGeneration: UInt64?

    init(
        keychainService: KeychainServicing = KeychainService(),
        cryptoService: CryptoServicing = CryptoService(),
        biometricService: BiometricServicing = BiometricService(),
        hapticService: HapticServicing? = nil,
        pbkdf2Iterations: Int = AppConstants.pbkdf2TargetIterations
    ) {
        self.keychainService = keychainService
        self.cryptoService = cryptoService
        self.biometricService = biometricService
        self.hapticService = hapticService ?? HapticService.shared
        self.pbkdf2Iterations = pbkdf2Iterations
        self.biometricAvailability = biometricService.availability()
    }

    deinit {
        lockoutTimer?.invalidate()
    }

    // MARK: - Lifecycle & Routing

    /// Completes the animated splash transition and routes based on Keychain state.
    func completeSplashAndRoute() {
        guard !hasCompletedInitialSplash else { return }
        hasCompletedInitialSplash = true
        reloadSecurityStateFromKeychain()
    }

    /// Refreshes current hardware/enrollment biometric availability from LocalAuthentication.
    func refreshBiometricAvailability() {
        biometricAvailability = biometricService.availability()
    }

    /// Reads stored security configuration from Keychain without exposing workout data on error.
    func reloadSecurityStateFromKeychain() {
        biometricAvailability = biometricService.availability()
        authErrorMessage = nil

        do {
            if let config = try keychainService.loadSecurityConfig() {
                securityConfig = config
                refreshLockoutStatus(from: config)
                authFlowState = .locked
            } else {
                securityConfig = nil
                lockoutStatus = .none
                authFlowState = .setup
            }
        } catch {
            // Fail securely: never treat Keychain errors as a fresh installation.
            securityConfig = nil
            lockoutStatus = .none
            authFlowState = .storageError(error.localizedDescription)
        }
    }

    /// Handles SwiftUI ScenePhase changes for app-switcher privacy and automatic background locking.
    func handleScenePhaseChange(_ phase: ScenePhase) {
        switch phase {
        case .active:
            showPrivacyOverlay = false
            biometricAvailability = biometricService.availability()
            if let config = securityConfig {
                refreshLockoutStatus(from: config)
            }
        case .inactive:
            // Do not cover or lock the app while a native Face ID / Touch ID system sheet is active.
            if !isBiometricPromptInProgress, authFlowState == .unlocked {
                showPrivacyOverlay = true
            }
        case .background:
            if !isBiometricPromptInProgress {
                showPrivacyOverlay = true
                if authFlowState == .unlocked {
                    lockApp()
                }
            }
        @unknown default:
            break
        }
    }

    /// Locks the application immediately and invalidates any in-flight async auth work.
    func lockApp() {
        guard securityConfig != nil else { return }
        sessionGeneration &+= 1
        authErrorMessage = nil
        isVerifyingCredential = false
        authFlowState = .locked
        if let config = securityConfig {
            refreshLockoutStatus(from: config)
        }
    }

    // MARK: - Credential Creation & Updates

    /// Persists a newly configured PIN or Pattern credential using PBKDF2-HMAC-SHA256.
    func saveNewCredential(
        method: AuthMethod,
        rawCredential: String,
        enableBiometrics: Bool
    ) async throws {
        let salt = try cryptoService.generateSalt(byteCount: AppConstants.pbkdf2SaltByteCount)
        let derived = try await cryptoService.deriveKey(
            credential: rawCredential,
            salt: salt,
            iterations: pbkdf2Iterations,
            keyByteCount: AppConstants.pbkdf2DerivedKeyByteCount
        )

        let now = Date()
        let config = SecurityConfig(
            authMethod: method,
            saltBase64: salt.base64EncodedString(),
            verifierHashBase64: derived.base64EncodedString(),
            iterations: pbkdf2Iterations,
            biometricEnabled: enableBiometrics && biometricService.availability().isAvailable,
            failedAttempts: 0,
            lockoutUntil: nil,
            createdAt: securityConfig?.createdAt ?? now,
            updatedAt: now
        )

        try keychainService.saveSecurityConfig(config)
        securityConfig = config
        lockoutStatus = .none
        authErrorMessage = nil
        sessionGeneration &+= 1
        authFlowState = .unlocked
        hapticService.notification(.success)
    }

    /// Updates biometric preference in Keychain for an already-authenticated user.
    func setBiometricEnabled(_ enabled: Bool) throws {
        guard var config = securityConfig, authFlowState == .unlocked else {
            throw KeychainError.unexpectedStatus(errSecAuthFailed)
        }
        config.biometricEnabled = enabled && biometricService.availability().isAvailable
        config.updatedAt = Date()
        try keychainService.saveSecurityConfig(config)
        securityConfig = config
    }

    // MARK: - Verification & Unlocking

    /// Verifies a PIN or Pattern credential against the Keychain-stored PBKDF2 verifier.
    /// Returns `true` when verified.
    @discardableResult
    func verifyCredential(_ rawCredential: String, unlockOnSuccess: Bool = true) async -> Bool {
        guard var config = securityConfig else {
            authErrorMessage = "No security configuration found."
            return false
        }

        let now = Date()
        if config.isCurrentlyLockedOut(at: now) {
            refreshLockoutStatus(from: config, now: now)
            hapticService.notification(.warning)
            return false
        }

        guard let salt = Data(base64Encoded: config.saltBase64),
              let expectedHash = Data(base64Encoded: config.verifierHashBase64) else {
            authFlowState = .storageError("Stored security verifier is corrupted.")
            return false
        }

        let generationAtStart = sessionGeneration
        isVerifyingCredential = true
        authErrorMessage = nil

        defer {
            if generationAtStart == sessionGeneration {
                isVerifyingCredential = false
            }
        }

        do {
            let derived = try await cryptoService.deriveKey(
                credential: rawCredential,
                salt: salt,
                iterations: config.iterations,
                keyByteCount: expectedHash.count
            )

            // Guard against stale async completion after a lock transition.
            guard generationAtStart == sessionGeneration else {
                return false
            }

            if cryptoService.constantTimeEqual(derived, expectedHash) {
                config.failedAttempts = 0
                config.lockoutUntil = nil
                config.updatedAt = Date()
                try keychainService.saveSecurityConfig(config)
                securityConfig = config
                lockoutStatus = .none
                authErrorMessage = nil
                if unlockOnSuccess {
                    authFlowState = .unlocked
                }
                hapticService.notification(.success)
                return true
            } else {
                try recordFailedAttempt(on: &config)
                hapticService.notification(.error)
                return false
            }
        } catch {
            if generationAtStart == sessionGeneration {
                authErrorMessage = error.localizedDescription
                hapticService.notification(.error)
            }
            return false
        }
    }

    /// Triggers Face ID / Touch ID if enabled and available, preventing duplicate or stale prompts.
    func attemptBiometricUnlock(isAutomatic: Bool = false) async {
        guard let config = securityConfig,
              authFlowState == .locked,
              config.biometricEnabled,
              !lockoutStatus.isLockedOut,
              !isBiometricPromptInProgress else {
            return
        }

        if isAutomatic, lastBiometricAutoAttemptGeneration == sessionGeneration {
            return
        }
        if isAutomatic {
            lastBiometricAutoAttemptGeneration = sessionGeneration
        }

        let availability = biometricService.availability()
        biometricAvailability = availability
        guard availability.isAvailable else { return }

        let generationAtStart = sessionGeneration
        isBiometricPromptInProgress = true
        authErrorMessage = nil

        let result = await biometricService.authenticate(
            reason: "Unlock FitForge to access your private workout routines and logbook."
        )

        isBiometricPromptInProgress = false

        // Reject stale completion if the session locked or changed while prompt was open.
        guard generationAtStart == sessionGeneration, authFlowState == .locked else {
            return
        }

        switch result {
        case .success:
            var updated = config
            if updated.failedAttempts != 0 || updated.lockoutUntil != nil {
                updated.failedAttempts = 0
                updated.lockoutUntil = nil
                updated.updatedAt = Date()
                try? keychainService.saveSecurityConfig(updated)
                securityConfig = updated
            }
            lockoutStatus = .none
            authErrorMessage = nil
            authFlowState = .unlocked
            hapticService.notification(.success)
        case .cancelled, .fallbackRequested:
            // Graceful fallback to PIN or Pattern without penalizing failed attempts.
            authErrorMessage = nil
        case .failed(let message):
            authErrorMessage = message
            hapticService.notification(.warning)
        case .unavailable(let reason):
            authErrorMessage = reason
        }
    }

    // MARK: - Escalating Lockout Helpers

    private func recordFailedAttempt(on config: inout SecurityConfig) throws {
        let now = Date()
        config.failedAttempts += 1
        config.updatedAt = now

        let lockoutDuration = Self.lockoutDuration(forFailedAttempts: config.failedAttempts)
        if lockoutDuration > 0 {
            config.lockoutUntil = now.addingTimeInterval(lockoutDuration)
        }

        try keychainService.saveSecurityConfig(config)
        securityConfig = config
        refreshLockoutStatus(from: config, now: now)

        if lockoutStatus.isLockedOut {
            authErrorMessage = "Too many incorrect attempts. Try again in \(NumberFormatting.formatCountdown(seconds: lockoutStatus.remainingSeconds))."
        } else {
            let remainingBeforeLockout = max(0, AppConstants.firstLockoutThreshold - config.failedAttempts)
            if remainingBeforeLockout > 0 && remainingBeforeLockout <= 2 {
                authErrorMessage = "Incorrect credential. \(remainingBeforeLockout) attempt\(remainingBeforeLockout == 1 ? "" : "s") before temporary lockout."
            } else {
                authErrorMessage = "Incorrect \(config.authMethod == .pin ? "PIN" : "pattern"). Please try again."
            }
        }
    }

    static func lockoutDuration(forFailedAttempts attempts: Int) -> TimeInterval {
        if attempts < AppConstants.firstLockoutThreshold {
            return 0
        } else if attempts == AppConstants.firstLockoutThreshold {
            return AppConstants.firstLockoutSeconds
        } else if attempts == AppConstants.secondLockoutThreshold {
            return AppConstants.secondLockoutSeconds
        } else {
            return AppConstants.maximumLockoutSeconds
        }
    }

    private func refreshLockoutStatus(from config: SecurityConfig, now: Date = Date()) {
        lockoutTimer?.invalidate()
        lockoutTimer = nil

        let remaining = config.remainingLockoutSeconds(at: now)
        if remaining > 0 {
            lockoutStatus = SecurityLockoutStatus(
                isLockedOut: true,
                remainingSeconds: remaining,
                failedAttempts: config.failedAttempts
            )
            startLockoutCountdown(until: config.lockoutUntil)
        } else {
            lockoutStatus = SecurityLockoutStatus(
                isLockedOut: false,
                remainingSeconds: 0,
                failedAttempts: config.failedAttempts
            )
        }
    }

    private func startLockoutCountdown(until lockoutUntil: Date?) {
        guard let lockoutUntil else { return }
        lockoutTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                let remaining = Int(ceil(lockoutUntil.timeIntervalSinceNow))
                if remaining > 0 {
                    self.lockoutStatus = SecurityLockoutStatus(
                        isLockedOut: true,
                        remainingSeconds: remaining,
                        failedAttempts: self.securityConfig?.failedAttempts ?? self.lockoutStatus.failedAttempts
                    )
                } else {
                    self.lockoutTimer?.invalidate()
                    self.lockoutTimer = nil
                    self.lockoutStatus = SecurityLockoutStatus(
                        isLockedOut: false,
                        remainingSeconds: 0,
                        failedAttempts: self.securityConfig?.failedAttempts ?? 0
                    )
                    self.authErrorMessage = nil
                }
            }
        }
    }
}
