import SwiftUI

/// Authenticated security management screen for changing PIN/Pattern, switching methods,
/// toggling biometrics, and locking the app manually.
struct SecuritySettingsView: View {
    @ObservedObject var authViewModel: AuthViewModel
    @StateObject private var viewModel = SecuritySettingsViewModel()

    private var currentMethod: AuthMethod {
        authViewModel.securityConfig?.authMethod ?? .pin
    }

    private var alternateMethod: AuthMethod {
        currentMethod == .pin ? .pattern : .pin
    }

    var body: some View {
        Form {
            if let statusBanner = viewModel.statusBanner {
                Section {
                    Label(statusBanner, systemImage: "checkmark.shield.fill")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(Theme.completedStatus)
                }
                .listRowBackground(Theme.completedStatus.opacity(0.12))
            }

            Section {
                HStack {
                    Label("Active Lock Method", systemImage: currentMethod.symbolName)
                        .foregroundStyle(Theme.primaryText)
                    Spacer()
                    Text(currentMethod.title)
                        .foregroundStyle(Theme.metallicGold)
                        .fontWeight(.semibold)
                }
                .listRowBackground(Theme.cardBackground)

                Button {
                    viewModel.beginCredentialChange(targetMethod: currentMethod)
                } label: {
                    Label("Change \(currentMethod.title)", systemImage: "key.fill")
                        .foregroundStyle(Theme.primaryText)
                }
                .listRowBackground(Theme.cardBackground)

                Button {
                    viewModel.beginCredentialChange(targetMethod: alternateMethod)
                } label: {
                    Label("Switch to \(alternateMethod.title)", systemImage: alternateMethod.symbolName)
                        .foregroundStyle(Theme.metallicGold)
                }
                .listRowBackground(Theme.cardBackground)
            } header: {
                Text("Credential Lock")
                    .foregroundStyle(Theme.metallicGold)
            } footer: {
                Text("Current authentication is required before changing your PIN, Pattern, or lock method.")
                    .foregroundStyle(Theme.secondaryText)
            }

            Section {
                if authViewModel.biometricAvailability.isAvailable {
                    Toggle(isOn: Binding(
                        get: { authViewModel.securityConfig?.biometricEnabled ?? false },
                        set: { newValue in
                            viewModel.toggleBiometrics(enabled: newValue, authViewModel: authViewModel)
                        }
                    )) {
                        Label(
                            "Unlock with \(authViewModel.biometricAvailability.displayName)",
                            systemImage: authViewModel.biometricAvailability.symbolName
                        )
                        .foregroundStyle(Theme.primaryText)
                    }
                    .tint(Theme.metallicGold)
                    .listRowBackground(Theme.cardBackground)
                } else {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Label("Biometric Unlock", systemImage: "lock.slash")
                                .foregroundStyle(Theme.secondaryText)
                            Spacer()
                            Text("Unavailable")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Theme.secondaryText)
                        }

                        if case .unavailable(let reason) = authViewModel.biometricAvailability {
                            Text(reason)
                                .font(.caption)
                                .foregroundStyle(Theme.secondaryText)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        Button {
                            authViewModel.refreshBiometricAvailability()
                        } label: {
                            Label("Re-check Availability", systemImage: "arrow.clockwise")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Theme.metallicGold)
                        }
                        .buttonStyle(.plain)
                        .padding(.top, 2)
                    }
                    .padding(.vertical, 2)
                    .listRowBackground(Theme.cardBackground)
                }
            } header: {
                Text("Biometrics")
                    .foregroundStyle(Theme.metallicGold)
            }

            Section {
                Button {
                    authViewModel.lockApp()
                } label: {
                    Label("Lock FitForge Now", systemImage: "lock.fill")
                        .foregroundStyle(Theme.errorStatus)
                        .fontWeight(.semibold)
                }
                .listRowBackground(Theme.cardBackground)
            }

            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Security Architecture Notice")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.metallicGold)
                    Text("FitForge stores salted PBKDF2-HMAC-SHA256 credential verifiers in the iOS Keychain and never stores raw PINs or patterns. Custom app-level authentication protects this app UI, but does not replace the iPhone system passcode or full-disk Data Protection.")
                        .font(.caption)
                        .foregroundStyle(Theme.secondaryText)
                }
                .padding(.vertical, 4)
                .listRowBackground(Theme.cardBackground)
            } header: {
                Text("Security Documentation")
                    .foregroundStyle(Theme.metallicGold)
            }
        }
        .scrollContentBackground(.hidden)
        .royalScreenBackground()
        .navigationTitle("Security Settings")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            authViewModel.refreshBiometricAvailability()
        }
        .sheet(item: $viewModel.activeSheet) { sheet in
            switch sheet {
            case .changeCredential(let targetMethod):
                credentialChangeSheet(targetMethod: targetMethod)
            }
        }
    }

    private func credentialChangeSheet(targetMethod: AuthMethod) -> some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 22) {
                    Text(sheetHeadline(targetMethod: targetMethod))
                        .font(.title3.weight(.bold))
                        .foregroundStyle(Theme.primaryText)
                        .multilineTextAlignment(.center)

                    Text(sheetSubheadline(targetMethod: targetMethod))
                        .font(.subheadline)
                        .foregroundStyle(Theme.secondaryText)
                        .multilineTextAlignment(.center)

                    if authViewModel.lockoutStatus.isLockedOut {
                        Text("Locked out for \(NumberFormatting.formatCountdown(seconds: authViewModel.lockoutStatus.remainingSeconds))")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Theme.errorStatus)
                    } else if let error = viewModel.errorMessage {
                        Text(error)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(Theme.errorStatus)
                            .multilineTextAlignment(.center)
                    }

                    let activeMethodForStage: AuthMethod = (viewModel.stage == .verifyCurrent)
                        ? currentMethod
                        : targetMethod

                    if activeMethodForStage == .pin {
                        let pinCount: Int = {
                            switch viewModel.stage {
                            case .verifyCurrent: return viewModel.currentPIN.count
                            case .enterNew: return viewModel.newPIN.count
                            case .confirmNew: return viewModel.confirmPIN.count
                            }
                        }()

                        PinDotsView(
                            enteredCount: pinCount,
                            totalCount: AppConstants.pinLength,
                            isError: viewModel.errorMessage != nil,
                            shakeTrigger: viewModel.shakeTrigger
                        )

                        NumericKeypadView(
                            onDigitTap: { digit in
                                Task {
                                    await viewModel.handlePINDigit(
                                        digit,
                                        authViewModel: authViewModel,
                                        targetMethod: targetMethod
                                    )
                                }
                            },
                            onBackspace: {
                                viewModel.handlePINBackspace()
                            },
                            isDisabled: viewModel.isProcessing || authViewModel.lockoutStatus.isLockedOut
                        )
                    } else {
                        let patternBinding: Binding<[Int]> = {
                            switch viewModel.stage {
                            case .verifyCurrent: return $viewModel.currentPattern
                            case .enterNew: return $viewModel.newPattern
                            case .confirmNew: return $viewModel.confirmPattern
                            }
                        }()

                        PatternLockGridView(
                            selectedNodes: patternBinding,
                            isError: viewModel.errorMessage != nil,
                            isDisabled: viewModel.isProcessing || authViewModel.lockoutStatus.isLockedOut
                        ) { nodes in
                            Task {
                                await viewModel.handlePatternCompleted(
                                    nodes,
                                    authViewModel: authViewModel,
                                    targetMethod: targetMethod
                                )
                            }
                        }
                    }
                }
                .padding(20)
            }
            .royalScreenBackground()
            .navigationTitle("Update Lock")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        viewModel.activeSheet = nil
                        viewModel.resetFlow()
                    }
                    .foregroundStyle(Theme.titaniumSilver)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func sheetHeadline(targetMethod: AuthMethod) -> String {
        switch viewModel.stage {
        case .verifyCurrent:
            return "Verify Current \(currentMethod.title)"
        case .enterNew:
            return "Create New \(targetMethod.title)"
        case .confirmNew:
            return "Confirm New \(targetMethod.title)"
        }
    }

    private func sheetSubheadline(targetMethod: AuthMethod) -> String {
        switch viewModel.stage {
        case .verifyCurrent:
            return "Confirm your current credential before making security changes."
        case .enterNew:
            return targetMethod == .pin
                ? "Enter a strong 6-digit PIN."
                : "Connect at least 4 dots (6+ recommended)."
        case .confirmNew:
            return targetMethod == .pin
                ? "Re-enter your new 6-digit PIN."
                : "Draw your new pattern again to confirm."
        }
    }
}
