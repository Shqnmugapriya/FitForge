import SwiftUI

/// Dedicated 6-digit PIN unlock screen with animated dots, numeric keypad, and biometric shortcut.
struct PinLockView: View {
    @ObservedObject var authViewModel: AuthViewModel

    @State private var enteredPIN: String = ""
    @State private var shakeTrigger: Int = 0

    private var isLockedOut: Bool {
        authViewModel.lockoutStatus.isLockedOut
    }

    private var canShowBiometricButton: Bool {
        (authViewModel.securityConfig?.biometricEnabled ?? false) && authViewModel.biometricAvailability.isAvailable
    }

    var body: some View {
        VStack(spacing: 22) {
            PinDotsView(
                enteredCount: enteredPIN.count,
                totalCount: AppConstants.pinLength,
                isError: authViewModel.authErrorMessage != nil,
                shakeTrigger: shakeTrigger
            )

            if isLockedOut {
                lockoutBanner
            } else if let error = authViewModel.authErrorMessage {
                Text(error)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Theme.errorStatus)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            } else if authViewModel.isVerifyingCredential {
                HStack(spacing: 8) {
                    ProgressView()
                        .tint(Theme.metallicGold)
                    Text("Verifying PIN...")
                        .font(.caption)
                        .foregroundStyle(Theme.secondaryText)
                }
            } else {
                Text("Enter your 6-digit FitForge PIN")
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondaryText)
            }

            NumericKeypadView(
                onDigitTap: handleDigit,
                onBackspace: handleBackspace,
                biometricAvailability: canShowBiometricButton ? authViewModel.biometricAvailability : nil,
                onBiometricTap: canShowBiometricButton ? {
                    Task {
                        await authViewModel.attemptBiometricUnlock(isAutomatic: false)
                    }
                } : nil,
                isDisabled: isLockedOut || authViewModel.isVerifyingCredential
            )
        }
    }

    private var lockoutBanner: some View {
        HStack(spacing: 8) {
            Image(systemName: "lock.trianglebadge.exclamationmark.fill")
                .foregroundStyle(Theme.errorStatus)
            Text("Too many failed attempts. Unlock available in \(NumberFormatting.formatCountdown(seconds: authViewModel.lockoutStatus.remainingSeconds)).")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.errorStatus)
        }
        .padding(12)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: Theme.cornerRadiusSmall, style: .continuous)
                .fill(Theme.errorStatus.opacity(0.14))
        )
    }

    private func handleDigit(_ digit: String) {
        guard !isLockedOut,
              !authViewModel.isVerifyingCredential,
              enteredPIN.count < AppConstants.pinLength else { return }

        enteredPIN.append(digit)
        HapticService.shared.impact(.light)

        if enteredPIN.count == AppConstants.pinLength {
            let candidate = enteredPIN
            Task {
                let unlocked = await authViewModel.verifyCredential(candidate, unlockOnSuccess: true)
                if !unlocked {
                    enteredPIN = ""
                    shakeTrigger += 1
                }
            }
        }
    }

    private func handleBackspace() {
        guard !enteredPIN.isEmpty, !authViewModel.isVerifyingCredential else { return }
        enteredPIN.removeLast()
        HapticService.shared.impact(.soft)
    }
}
