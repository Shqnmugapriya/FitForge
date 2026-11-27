import Foundation

/// Top-level authentication routing state for the application lifecycle.
enum AuthFlowState: Equatable {
    case splash
    case setup
    case locked
    case unlocked
    case storageError(String)
}

/// Escalating lockout state persisted across app launches.
struct SecurityLockoutStatus: Equatable {
    let isLockedOut: Bool
    let remainingSeconds: Int
    let failedAttempts: Int

    static let none = SecurityLockoutStatus(isLockedOut: false, remainingSeconds: 0, failedAttempts: 0)
}
