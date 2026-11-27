import SwiftUI

/// First-time onboarding screen to configure 6-digit PIN or 3×3 Pattern Lock and optional biometrics.
struct SecuritySetupView: View {
    @ObservedObject var authViewModel: AuthViewModel
    @StateObject private var viewModel = SecuritySetupViewModel()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    headerSection

                    switch viewModel.step {
                    case .chooseMethod:
                        chooseMethodSection
                    case .createCredential:
                        credentialEntrySection(isConfirmation: false)
                    case .confirmCredential:
                        credentialEntrySection(isConfirmation: true)
                    case .biometricOptIn:
                        biometricOptInSection
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 24)
            }
            .royalScreenBackground()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if viewModel.step != .chooseMethod {
                        Button {
                            viewModel.goBack()
                        } label: {
                            Label("Back", systemImage: "chevron.left")
                                .foregroundStyle(Theme.interactiveText)
                        }
                    }
                }
            }
        }
    }

    private var headerSection: some View {
        VStack(spacing: 12) {
            FitForgeEmblemView(size: 72)

            Text(stepTitle)
                .font(.title2.weight(.bold))
                .foregroundStyle(Theme.primaryText)
                .multilineTextAlignment(.center)

            Text(stepSubtitle)
                .font(.subheadline)
                .foregroundStyle(Theme.secondaryText)
                .multilineTextAlignment(.center)
        }
    }

    private var stepTitle: String {
        switch viewModel.step {
        case .chooseMethod:
            return "Secure Your Logbook"
        case .createCredential:
            return viewModel.selectedMethod == .pin ? "Create 6-Digit PIN" : "Draw Your Pattern"
        case .confirmCredential:
            return viewModel.selectedMethod == .pin ? "Confirm Your PIN" : "Confirm Your Pattern"
        case .biometricOptIn:
            return "Enable \(authViewModel.biometricAvailability.displayName)?"
        }
    }

    private var stepSubtitle: String {
        switch viewModel.step {
        case .chooseMethod:
            return "FitForge keeps your workout history offline and locked locally on this iPhone."
        case .createCredential:
            return viewModel.selectedMethod == .pin
                ? "Enter 6 digits. Avoid simple patterns like 123456 or 000000."
                : "Connect at least 4 dots. Six or more dots are recommended."
        case .confirmCredential:
            return viewModel.selectedMethod == .pin
                ? "Re-enter the same 6-digit PIN to confirm."
                : "Draw the exact same pattern again to confirm."
        case .biometricOptIn:
            return "Use \(authViewModel.biometricAvailability.displayName) for fast unlocking, with your \(viewModel.selectedMethod.title) as backup."
        }
    }

    private var chooseMethodSection: some View {
        VStack(spacing: 14) {
            ForEach(AuthMethod.allCases) { method in
                Button {
                    viewModel.selectMethod(method)
                } label: {
                    HStack(spacing: 16) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(Theme.denimBlue.opacity(0.16))
                                .frame(width: 50, height: 50)
                            Image(systemName: method.symbolName)
                                .font(.title2)
                                .foregroundStyle(Theme.interactiveText)
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text(method.title)
                                .font(.headline)
                                .foregroundStyle(Theme.primaryText)
                            Text(method.subtitle)
                                .font(.caption)
                                .foregroundStyle(Theme.secondaryText)
                                .multilineTextAlignment(.leading)
                        }

                        Spacer()

                        Image(systemName: "chevron.right")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.interactiveText)
                    }
                    .padding(16)
                    .royalCard(highlighted: true)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Set up \(method.title)")
            }

            disclaimerCard
        }
    }

    @ViewBuilder
    private func credentialEntrySection(isConfirmation: Bool) -> some View {
        VStack(spacing: 20) {
            if let errorMessage = viewModel.errorMessage {
                errorBanner(errorMessage)
            }

            if viewModel.selectedMethod == .pin {
                let entered = isConfirmation ? viewModel.confirmPIN : viewModel.firstPIN
                PinDotsView(
                    enteredCount: entered.count,
                    totalCount: AppConstants.pinLength,
                    isError: viewModel.errorMessage != nil,
                    shakeTrigger: viewModel.shakeTrigger
                )
                .padding(.vertical, 8)

                NumericKeypadView(
                    onDigitTap: { digit in
                        viewModel.handlePINDigit(digit)
                    },
                    onBackspace: {
                        viewModel.handlePINBackspace()
                    },
                    isDisabled: viewModel.isSaving
                )

                if isConfirmation && viewModel.confirmPIN == viewModel.firstPIN && viewModel.confirmPIN.count == AppConstants.pinLength {
                    PrimaryButton(
                        title: authViewModel.biometricAvailability.isAvailable ? "Continue" : "Save PIN & Unlock",
                        systemImage: "checkmark.shield.fill",
                        isLoading: viewModel.isSaving
                    ) {
                        Task {
                            await viewModel.advanceAfterPINConfirmation(
                                biometricAvailable: authViewModel.biometricAvailability.isAvailable,
                                authViewModel: authViewModel
                            )
                        }
                    }
                }
            } else {
                let binding = isConfirmation ? $viewModel.confirmPattern : $viewModel.firstPattern

                PatternLockGridView(
                    selectedNodes: binding,
                    isError: viewModel.errorMessage != nil,
                    isDisabled: viewModel.isSaving
                ) { nodes in
                    viewModel.handlePatternCompleted(nodes)
                }

                if let strength = viewModel.patternStrengthDescription {
                    Text(strength)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(Theme.interactiveText)
                }

                if isConfirmation && !viewModel.confirmPattern.isEmpty && viewModel.confirmPattern == viewModel.firstPattern {
                    PrimaryButton(
                        title: authViewModel.biometricAvailability.isAvailable ? "Continue" : "Save Pattern & Unlock",
                        systemImage: "checkmark.shield.fill",
                        isLoading: viewModel.isSaving
                    ) {
                        Task {
                            await viewModel.advanceAfterPatternConfirmation(
                                biometricAvailable: authViewModel.biometricAvailability.isAvailable,
                                authViewModel: authViewModel
                            )
                        }
                    }
                }
            }
        }
    }

    private var biometricOptInSection: some View {
        VStack(spacing: 16) {
            VStack(spacing: 12) {
                Image(systemName: authViewModel.biometricAvailability.symbolName)
                    .font(.system(size: 46))
                    .foregroundStyle(Theme.interactiveText)

                Text("Fast & Private Unlock")
                    .font(.headline)
                    .foregroundStyle(Theme.primaryText)

                Text("You can change this anytime in Settings.")
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
            }
            .padding(24)
            .frame(maxWidth: .infinity)
            .royalCard(highlighted: true)

            if let errorMessage = viewModel.errorMessage {
                errorBanner(errorMessage)
            }

            PrimaryButton(
                title: "Enable \(authViewModel.biometricAvailability.displayName)",
                systemImage: authViewModel.biometricAvailability.symbolName,
                isLoading: viewModel.isSaving
            ) {
                Task {
                    await viewModel.finalizeSetup(enableBiometrics: true, authViewModel: authViewModel)
                }
            }

            SecondaryTitaniumButton(
                title: "Skip for Now",
                isDisabled: viewModel.isSaving
            ) {
                Task {
                    await viewModel.finalizeSetup(enableBiometrics: false, authViewModel: authViewModel)
                }
            }
        }
    }

    private var disclaimerCard: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "info.circle.fill")
                .foregroundStyle(Theme.interactiveText)
            Text("App-level lock protects FitForge inside the app using PBKDF2-HMAC-SHA256 & Keychain verifiers. Keep your iPhone device passcode enabled for full OS-level encryption.")
                .font(.caption)
                .foregroundStyle(Theme.secondaryText)
        }
        .padding(14)
        .royalCard(cornerRadius: Theme.cornerRadiusMedium)
    }

    private func errorBanner(_ message: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(Theme.errorStatus)
            Text(message)
                .font(.caption.weight(.medium))
                .foregroundStyle(Theme.errorStatus)
                .multilineTextAlignment(.leading)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: Theme.cornerRadiusSmall, style: .continuous)
                .fill(Theme.errorStatus.opacity(0.12))
        )
    }
}
