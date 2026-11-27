import Foundation
import UIKit
@testable import FitForge

final class InMemoryKeychainService: KeychainServicing {
    var storedConfig: SecurityConfig?
    var loadError: Error?
    var saveError: Error?

    func loadSecurityConfig() throws -> SecurityConfig? {
        if let loadError {
            throw loadError
        }
        return storedConfig
    }

    func saveSecurityConfig(_ config: SecurityConfig) throws {
        if let saveError {
            throw saveError
        }
        storedConfig = config
    }

    func deleteSecurityConfig() throws {
        storedConfig = nil
    }
}

final class MockBiometricService: BiometricServicing {
    var mockAvailability: BiometricAvailability = .faceID
    var mockResult: BiometricEvaluationResult = .success
    var delayNanoseconds: UInt64 = 0
    private(set) var authenticateCallCount: Int = 0
    var onPromptStarted: (() -> Void)?

    func availability() -> BiometricAvailability {
        mockAvailability
    }

    func authenticate(reason: String) async -> BiometricEvaluationResult {
        authenticateCallCount += 1
        onPromptStarted?()
        if delayNanoseconds > 0 {
            try? await Task.sleep(nanoseconds: delayNanoseconds)
        }
        return mockResult
    }
}

@MainActor
final class MockHapticService: HapticServicing {
    func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {}
    func notification(_ type: UINotificationFeedbackGenerator.FeedbackType) {}
    func selection() {}
}
