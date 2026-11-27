import SwiftUI

/// Dedicated 3×3 Pattern unlock view with interactive drag grid, lockout feedback, and biometric shortcut.
struct PatternLockView: View {
    @ObservedObject var authViewModel: AuthViewModel

    @State private var selectedNodes: [Int] = []

    private var isLockedOut: Bool {
        authViewModel.lockoutStatus.isLockedOut
    }

    private var canShowBiometricButton: Bool {
        (authViewModel.securityConfig?.biometricEnabled ?? false) && authViewModel.biometricAvailability.isAvailable
    }

    var body: some View {
        VStack(spacing: Theme.Spacing.lg) {
            if isLockedOut {
                HStack(spacing: Theme.Spacing.sm) {
                    Image(systemName: "lock.trianglebadge.exclamationmark.fill")
                        .foregroundStyle(Theme.errorStatus)
                    Text("Locked out for \(NumberFormatting.formatCountdown(seconds: authViewModel.lockoutStatus.remainingSeconds))")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.errorStatus)
                }
                .padding(Theme.Spacing.md)
                .frame(maxWidth: .infinity)
                .background(
                    RoundedRectangle(cornerRadius: Theme.cornerRadiusSmall, style: .continuous)
                        .fill(Theme.errorStatus.opacity(0.14))
                )
            } else if let error = authViewModel.authErrorMessage {
                Text(error)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Theme.errorStatus)
                    .multilineTextAlignment(.center)
            } else if authViewModel.isVerifyingCredential {
                HStack(spacing: Theme.Spacing.sm) {
                    ProgressView()
                        .tint(Theme.interactiveText)
                    Text("Verifying pattern...")
                        .font(.caption)
                        .foregroundStyle(Theme.secondaryText)
                }
            } else {
                Text("Draw your unlock pattern")
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondaryText)
            }

            PatternLockGridView(
                selectedNodes: $selectedNodes,
                isError: authViewModel.authErrorMessage != nil,
                isDisabled: isLockedOut || authViewModel.isVerifyingCredential,
                onNodeAdded: {
                    HapticService.shared.selection()
                },
                onPatternCompleted: { nodes in
                    handlePatternCompleted(nodes)
                }
            )

            if canShowBiometricButton && !isLockedOut {
                SecondaryTitaniumButton(
                    title: "Unlock with \(authViewModel.biometricAvailability.displayName)",
                    systemImage: authViewModel.biometricAvailability.symbolName
                ) {
                    Task {
                        await authViewModel.attemptBiometricUnlock(isAutomatic: false)
                    }
                }
                .frame(maxWidth: 264)
            }
        }
    }

    private func handlePatternCompleted(_ nodes: [Int]) {
        guard !isLockedOut, !authViewModel.isVerifyingCredential else {
            selectedNodes = []
            return
        }

        guard nodes.count >= AppConstants.patternMinimumNodes else {
            selectedNodes = []
            authViewModel.authErrorMessage = "Connect at least \(AppConstants.patternMinimumNodes) dots."
            HapticService.shared.notification(.warning)
            return
        }

        let canonical = ValidationUtilities.canonicalPatternString(nodes)
        Task {
            let unlocked = await authViewModel.verifyCredential(canonical, unlockOnSuccess: true)
            if !unlocked {
                selectedNodes = []
            }
        }
    }
}
