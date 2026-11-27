import Foundation

/// Application-wide constants for FitForge.
enum AppConstants {
    static let appName = "FitForge"
    static let appVersion = "1.0"
    static let collegeProjectNumber = 12
    static let projectTitle = "Workout Routine & Gym Logbook – Mobile App"
    static let designThemeName = "Denim Latte"
    static let primaryTagline = "Forge Your Strength."
    static let secondaryTagline = "Track. Train. Transform."

    // MARK: - Splash Timing

    static let splashDurationNanoseconds: UInt64 = 2_000_000_000

    // MARK: - Security & Cryptography

    static let keychainService = "com.fitforge.app.security"
    static let securityConfigKeychainAccount = "fitforge.security.config.v1"

    static let pinLength = 6
    static let patternMinimumNodes = 4
    static let patternRecommendedNodes = 6
    static let patternGridSize = 3

    static let pbkdf2TargetIterations = 600_000
    static let pbkdf2SaltByteCount = 32
    static let pbkdf2DerivedKeyByteCount = 32

    static let weakPINs: Set<String> = [
        "000000", "111111", "222222", "333333", "444444",
        "555555", "666666", "777777", "888888", "999999",
        "123456", "654321", "123123", "112233", "012345",
        "543210", "121212", "101010", "000001", "987654"
    ]

    // MARK: - Lockout Escalation

    static let firstLockoutThreshold = 5
    static let firstLockoutSeconds: TimeInterval = 30
    static let secondLockoutThreshold = 6
    static let secondLockoutSeconds: TimeInterval = 60
    static let maximumLockoutSeconds: TimeInterval = 300

    // MARK: - UserDefaults Keys (Non-Sensitive Only)

    static let weeklyWorkoutGoalKey = "fitforge.preferences.weeklyWorkoutGoal"
    static let weightUnitKey = "fitforge.preferences.weightUnit"
    static let appearanceKey = "fitforge.preferences.appearance"
    static let defaultWeeklyWorkoutGoal = 4
    static let minWeeklyWorkoutGoal = 1
    static let maxWeeklyWorkoutGoal = 7

    // MARK: - Workout Validation Bounds

    static let maxExerciseNameLength = 80
    static let maxNotesLength = 500
    static let maxSets = 100
    static let maxRepetitions = 1000
    static let maxWeightKg = 1000.0
    static let maxDurationSeconds = 43_200 // 12 hours
}
