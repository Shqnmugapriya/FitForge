import Foundation

/// Keychain-stored security configuration and PBKDF2 credential verifier.
/// Never stores raw PINs or raw pattern sequences.
struct SecurityConfig: Codable, Equatable {
    var authMethod: AuthMethod
    var saltBase64: String
    var verifierHashBase64: String
    var iterations: Int
    var biometricEnabled: Bool
    var failedAttempts: Int
    var lockoutUntil: Date?
    var createdAt: Date
    var updatedAt: Date

    init(
        authMethod: AuthMethod,
        saltBase64: String,
        verifierHashBase64: String,
        iterations: Int,
        biometricEnabled: Bool = false,
        failedAttempts: Int = 0,
        lockoutUntil: Date? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.authMethod = authMethod
        self.saltBase64 = saltBase64
        self.verifierHashBase64 = verifierHashBase64
        self.iterations = iterations
        self.biometricEnabled = biometricEnabled
        self.failedAttempts = failedAttempts
        self.lockoutUntil = lockoutUntil
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    func isCurrentlyLockedOut(at now: Date = Date()) -> Bool {
        guard let lockoutUntil else { return false }
        return lockoutUntil > now
    }

    func remainingLockoutSeconds(at now: Date = Date()) -> Int {
        guard let lockoutUntil, lockoutUntil > now else { return 0 }
        return Int(ceil(lockoutUntil.timeIntervalSince(now)))
    }
}
