import SwiftUI

/// Authenticated security management screen for changing PIN/Pattern, switching methods,
/// toggling biometrics, and locking the app manually.
struct SecuritySettingsView: View {
    @ObservedObject var authViewModel: AuthViewModel
    @StateObject private var viewModel = SecuritySettingsViewModel()
    @AppStorage(AppConstants.appearanceKey) private var appearanceRawValue = AppAppearance.dark.rawValue
    @State private var showSecurityInfoSheet = false

    private var activeColorScheme: ColorScheme? {
        (AppAppearance(rawValue: appearanceRawValue) ?? .dark).preferredColorScheme
    }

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
                        .foregroundStyle(Theme.interactiveText)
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
                        .foregroundStyle(Theme.interactiveText)
                }
                .listRowBackground(Theme.cardBackground)
            } header: {
                Text("Credential Lock")
                    .foregroundStyle(Theme.interactiveText)
            } footer: {
                Text("Current credential verification is required before changing your PIN, Pattern, or lock method.")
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
                    .tint(Theme.denimBlue)
                    .listRowBackground(Theme.cardBackground)
                } else {
                    VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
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
                                .foregroundStyle(Theme.interactiveText)
                        }
                        .buttonStyle(.plain)
                        .padding(.top, 2)
                    }
                    .padding(.vertical, 2)
                    .listRowBackground(Theme.cardBackground)
                }
            } header: {
                Text("Biometrics")
                    .foregroundStyle(Theme.interactiveText)
            }

            Section {
                Button {
                    authViewModel.lockApp()
                } label: {
                    Label("Lock FitForge Now", systemImage: "lock.fill")
                        .foregroundStyle(Theme.interactiveText)
                        .fontWeight(.semibold)
                }
                .listRowBackground(Theme.cardBackground)
            }

            Section {
                HStack(alignment: .top, spacing: Theme.Spacing.md) {
                    Image(systemName: "checkmark.shield.fill")
                        .foregroundStyle(Theme.interactiveText)
                        .padding(.top, 2)

                    VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                        Text("Protected Locally on This iPhone")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.primaryText)

                        Text("Your PIN or Pattern is protected in the iOS Keychain using salted PBKDF2 verification.")
                            .font(.caption)
                            .foregroundStyle(Theme.secondaryText)

                        Button("Learn More") {
                            showSecurityInfoSheet = true
                        }
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.interactiveText)
                        .padding(.top, 2)
                    }
                }
                .padding(.vertical, 4)
                .listRowBackground(Theme.cardBackground)
            } header: {
                Text("Security Information")
                    .foregroundStyle(Theme.interactiveText)
            }
        }
        .scrollContentBackground(.hidden)
        .royalScreenBackground()
        .navigationTitle("Security Settings")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .onAppear {
            authViewModel.refreshBiometricAvailability()
        }
        .sheet(isPresented: $showSecurityInfoSheet) {
            securityInfoSheet
        }
        .sheet(item: $viewModel.activeSheet) { sheet in
            switch sheet {
            case .changeCredential(let targetMethod):
                credentialChangeSheet(targetMethod: targetMethod)
            }
        }
    }

    private var securityInfoSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                    Label("How FitForge Protects Your Logbook", systemImage: "lock.shield.fill")
                        .font(.headline)
                        .foregroundStyle(Theme.interactiveText)

                    Text("FitForge never stores raw PINs or pattern sequences. When you create or update a lock credential, FitForge generates a unique cryptographic salt and computes a PBKDF2-HMAC-SHA256 verifier (600,000 iterations), storing only the verifier and lockout metadata in the iOS Keychain.")
                        .font(.body)
                        .foregroundStyle(Theme.primaryText)

                    Text("App-Level Lock Limitations")
                        .font(.headline)
                        .foregroundStyle(Theme.interactiveText)
                        .padding(.top, Theme.Spacing.xs)

                    Text("Custom app-level PIN and Pattern locks protect access to FitForge inside the application UI, but do not provide the same system-level hardware protection as your iPhone device passcode or iOS Data Protection. Always keep a strong iPhone passcode enabled.")
                        .font(.body)
                        .foregroundStyle(Theme.primaryText)
                }
                .padding(Theme.Spacing.xl)
            }
            .royalScreenBackground()
            .navigationTitle("Security Architecture")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { showSecurityInfoSheet = false }
                        .foregroundStyle(Theme.interactiveText)
                }
            }
        }
        .preferredColorScheme(activeColorScheme)
    }

    private func credentialChangeSheet(targetMethod: AuthMethod) -> some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Theme.Spacing.xl) {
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
                .padding(Theme.Spacing.xl)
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
                    .foregroundStyle(Theme.secondaryText)
                }
            }
        }
        .preferredColorScheme(activeColorScheme)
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
