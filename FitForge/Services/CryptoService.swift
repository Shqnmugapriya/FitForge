import CommonCrypto
import Foundation
import Security

enum CryptoError: LocalizedError, Equatable {
    case randomGenerationFailed(OSStatus)
    case emptyCredential
    case invalidParameters
    case keyDerivationFailed(Int32)

    var errorDescription: String? {
        switch self {
        case .randomGenerationFailed:
            return "Unable to generate a secure cryptographic salt."
        case .emptyCredential:
            return "Credential cannot be empty."
        case .invalidParameters:
            return "Invalid cryptographic derivation parameters."
        case .keyDerivationFailed:
            return "Failed to derive credential verifier."
        }
    }
}

protocol CryptoServicing: Sendable {
    func generateSalt(byteCount: Int) throws -> Data
    func deriveKey(credential: String, salt: Data, iterations: Int, keyByteCount: Int) async throws -> Data
    func constantTimeEqual(_ lhs: Data, _ rhs: Data) -> Bool
    func benchmarkIterations(_ iterations: Int) async -> TimeInterval
}

/// Cryptographic utilities backed by CommonCrypto PBKDF2-HMAC-SHA256 and SecRandomCopyBytes.
struct CryptoService: CryptoServicing {
    func generateSalt(byteCount: Int = AppConstants.pbkdf2SaltByteCount) throws -> Data {
        guard byteCount > 0 else { throw CryptoError.invalidParameters }
        var bytes = [UInt8](repeating: 0, count: byteCount)
        let status = SecRandomCopyBytes(kSecRandomDefault, byteCount, &bytes)
        guard status == errSecSuccess else {
            throw CryptoError.randomGenerationFailed(status)
        }
        return Data(bytes)
    }

    func deriveKey(
        credential: String,
        salt: Data,
        iterations: Int = AppConstants.pbkdf2TargetIterations,
        keyByteCount: Int = AppConstants.pbkdf2DerivedKeyByteCount
    ) async throws -> Data {
        guard !credential.isEmpty else { throw CryptoError.emptyCredential }
        guard !salt.isEmpty, iterations > 0, keyByteCount > 0 else {
            throw CryptoError.invalidParameters
        }

        return try await Task.detached(priority: .userInitiated) {
            let passwordData = Data(credential.utf8)
            var derivedBytes = [UInt8](repeating: 0, count: keyByteCount)

            let result = passwordData.withUnsafeBytes { passwordRawBuffer -> Int32 in
                guard let passwordBase = passwordRawBuffer.bindMemory(to: Int8.self).baseAddress else {
                    return Int32(kCCParamError)
                }
                return salt.withUnsafeBytes { saltRawBuffer -> Int32 in
                    guard let saltBase = saltRawBuffer.bindMemory(to: UInt8.self).baseAddress else {
                        return Int32(kCCParamError)
                    }
                    return CCKeyDerivationPBKDF(
                        CCPBKDFAlgorithm(kCCPBKDF2),
                        passwordBase,
                        passwordData.count,
                        saltBase,
                        salt.count,
                        CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256),
                        UInt32(iterations),
                        &derivedBytes,
                        keyByteCount
                    )
                }
            }

            guard result == kCCSuccess else {
                throw CryptoError.keyDerivationFailed(result)
            }
            return Data(derivedBytes)
        }.value
    }

    /// Constant-time comparison preventing timing side-channel leaks.
    func constantTimeEqual(_ lhs: Data, _ rhs: Data) -> Bool {
        let maxCount = max(lhs.count, rhs.count)
        var diff: UInt8 = lhs.count == rhs.count ? 0 : 1
        let lhsBytes = [UInt8](lhs)
        let rhsBytes = [UInt8](rhs)

        for idx in 0..<maxCount {
            let a = idx < lhsBytes.count ? lhsBytes[idx] : 0
            let b = idx < rhsBytes.count ? rhsBytes[idx] : 0
            diff |= (a ^ b)
        }
        return diff == 0
    }

    /// Benchmarks PBKDF2-HMAC-SHA256 derivation duration for the requested iteration count.
    func benchmarkIterations(_ iterations: Int = AppConstants.pbkdf2TargetIterations) async -> TimeInterval {
        let start = CFAbsoluteTimeGetCurrent()
        let sampleSalt = Data(repeating: 0x5A, count: AppConstants.pbkdf2SaltByteCount)
        _ = try? await deriveKey(
            credential: "benchmark",
            salt: sampleSalt,
            iterations: iterations,
            keyByteCount: AppConstants.pbkdf2DerivedKeyByteCount
        )
        return CFAbsoluteTimeGetCurrent() - start
    }
}
