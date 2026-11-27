import SwiftUI

/// Compact native-style Denim Latte Settings screen.
struct SettingsView: View {
    @ObservedObject var settingsViewModel: SettingsViewModel
    @ObservedObject var authViewModel: AuthViewModel

    @State private var showAboutSheet = false
    @State private var showPrivacySheet = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: Theme.Spacing.md) {
                        Image(systemName: "paintpalette.fill")
                            .foregroundStyle(Theme.interactiveText)
                            .frame(width: 24)

                        Text("Theme")
                            .foregroundStyle(Theme.primaryText)

                        Spacer()

                        Text(AppConstants.designThemeName)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(Theme.secondaryText)

                        HStack(spacing: 5) {
                            Circle()
                                .fill(Theme.denimBlue)
                                .frame(width: 14, height: 14)
                                .overlay(Circle().strokeBorder(Theme.borderColor, lineWidth: 0.6))
                            Circle()
                                .fill(Theme.latteBrown)
                                .frame(width: 14, height: 14)
                                .overlay(Circle().strokeBorder(Theme.borderColor, lineWidth: 0.6))
                        }
                        .accessibilityHidden(true)
                    }
                    .listRowBackground(Theme.cardBackground)

                    ForEach(AppAppearance.allCases) { mode in
                        appearanceRow(mode)
                    }
                } header: {
                    Text("Appearance")
                        .foregroundStyle(Theme.interactiveText)
                }

                Section {
                    NavigationLink {
                        SecuritySettingsView(authViewModel: authViewModel)
                    } label: {
                        HStack(spacing: Theme.Spacing.md) {
                            Image(systemName: "lock.shield.fill")
                                .foregroundStyle(Theme.interactiveText)
                                .frame(width: 24)
                            Text("Security & App Lock")
                                .foregroundStyle(Theme.primaryText)
                            Spacer()
                            Text(authViewModel.securityConfig?.authMethod.title ?? "Configured")
                                .font(.caption)
                                .foregroundStyle(Theme.secondaryText)
                        }
                    }
                    .listRowBackground(Theme.cardBackground)

                    Button {
                        authViewModel.lockApp()
                    } label: {
                        HStack(spacing: Theme.Spacing.md) {
                            Image(systemName: "lock.fill")
                                .foregroundStyle(Theme.interactiveText)
                                .frame(width: 24)
                            Text("Lock App Now")
                                .fontWeight(.medium)
                                .foregroundStyle(Theme.interactiveText)
                        }
                    }
                    .listRowBackground(Theme.cardBackground)
                } header: {
                    Text("Security")
                        .foregroundStyle(Theme.interactiveText)
                }

                Section {
                    HStack(spacing: Theme.Spacing.md) {
                        Image(systemName: "target")
                            .foregroundStyle(Theme.interactiveText)
                            .frame(width: 24)

                        Text("Weekly Workout Goal")
                            .foregroundStyle(Theme.primaryText)

                        Spacer()

                        Text("\(settingsViewModel.weeklyWorkoutGoal)d")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.interactiveText)

                        Stepper(
                            "Weekly Workout Goal",
                            value: $settingsViewModel.weeklyWorkoutGoal,
                            in: AppConstants.minWeeklyWorkoutGoal...AppConstants.maxWeeklyWorkoutGoal
                        )
                        .labelsHidden()
                    }
                    .listRowBackground(Theme.cardBackground)

                    Picker(selection: $settingsViewModel.weightUnit) {
                        ForEach(WeightDisplayUnit.allCases) { unit in
                            Text(unit.title).tag(unit)
                        }
                    } label: {
                        HStack(spacing: Theme.Spacing.md) {
                            Image(systemName: "scalemass.fill")
                                .foregroundStyle(Theme.restDayStatus)
                                .frame(width: 24)
                            Text("Weight Unit")
                                .foregroundStyle(Theme.primaryText)
                        }
                    }
                    .tint(Theme.interactiveText)
                    .listRowBackground(Theme.cardBackground)
                } header: {
                    Text("Fitness Preferences")
                        .foregroundStyle(Theme.interactiveText)
                }

                Section {
                    Button {
                        showPrivacySheet = true
                    } label: {
                        HStack(spacing: Theme.Spacing.md) {
                            Image(systemName: "hand.raised.fill")
                                .foregroundStyle(Theme.restDayStatus)
                                .frame(width: 24)
                            Text("Privacy & Offline Storage")
                                .foregroundStyle(Theme.primaryText)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Theme.secondaryText)
                        }
                    }
                    .listRowBackground(Theme.cardBackground)

                    Button {
                        showAboutSheet = true
                    } label: {
                        HStack(spacing: Theme.Spacing.md) {
                            Image(systemName: "info.circle.fill")
                                .foregroundStyle(Theme.interactiveText)
                                .frame(width: 24)
                            Text("About FitForge")
                                .foregroundStyle(Theme.primaryText)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Theme.secondaryText)
                        }
                    }
                    .listRowBackground(Theme.cardBackground)

                    HStack(spacing: Theme.Spacing.md) {
                        FitForgeEmblemView(size: 24)
                        Text("Application Version")
                            .foregroundStyle(Theme.primaryText)
                        Spacer()
                        Text(AppConstants.appVersion)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(Theme.interactiveText)
                    }
                    .listRowBackground(Theme.cardBackground)
                } header: {
                    Text("Application Information")
                        .foregroundStyle(Theme.interactiveText)
                }
            }
            .scrollContentBackground(.hidden)
            .contentMargins(.bottom, Theme.Spacing.lg, for: .scrollContent)
            .royalScreenBackground()
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showAboutSheet) {
                aboutSheet
            }
            .sheet(isPresented: $showPrivacySheet) {
                privacySheet
            }
        }
    }

    @ViewBuilder
    private func appearanceRow(_ mode: AppAppearance) -> some View {
        let isSelected = settingsViewModel.appearance == mode
        Button {
            settingsViewModel.appearance = mode
        } label: {
            HStack(spacing: Theme.Spacing.md) {
                Image(systemName: mode.symbolName)
                    .foregroundStyle(isSelected ? Theme.interactiveText : Theme.secondaryText)
                    .frame(width: 24)
                Text(mode.title)
                    .foregroundStyle(Theme.primaryText)
                    .fontWeight(isSelected ? .semibold : .regular)
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Theme.interactiveText)
                }
            }
        }
        .accessibilityIdentifier("appearance_\(mode.rawValue)")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .listRowBackground(Theme.cardBackground)
    }

    private var aboutSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Theme.Spacing.lg) {
                    FitForgeEmblemView(size: 74)

                    VStack(spacing: Theme.Spacing.xs) {
                        Text(AppConstants.appName)
                            .font(.title2.weight(.bold))
                            .foregroundStyle(Theme.primaryText)
                        Text(AppConstants.primaryTagline)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.interactiveText)
                        Text(AppConstants.secondaryTagline)
                            .font(.caption)
                            .foregroundStyle(Theme.secondaryText)
                    }

                    VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                        infoRow("College Project", "#\(AppConstants.collegeProjectNumber)")
                        infoRow("Project Title", AppConstants.projectTitle)
                        infoRow("Architecture", "MVVM + SwiftData")
                        infoRow("Design Theme", AppConstants.designThemeName)
                        infoRow("Version", AppConstants.appVersion)
                    }
                    .padding(Theme.cardPadding)
                    .royalCard()
                }
                .padding(Theme.Spacing.xl)
            }
            .royalScreenBackground()
            .navigationTitle("About FitForge")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { showAboutSheet = false }
                        .foregroundStyle(Theme.interactiveText)
                }
            }
        }
        .preferredColorScheme(settingsViewModel.appearance.preferredColorScheme)
    }

    private var privacySheet: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                    Label("100% Offline & Private", systemImage: "externaldrive.fill.badge.checkmark")
                        .font(.headline)
                        .foregroundStyle(Theme.interactiveText)

                    Text("FitForge stores your workout history locally on your iPhone using Apple's SwiftData framework. No personal workout logs are uploaded to external servers, cloud accounts, or third-party analytics.")
                        .font(.body)
                        .foregroundStyle(Theme.primaryText)

                    Text("Authentication Credentials")
                        .font(.headline)
                        .foregroundStyle(Theme.interactiveText)
                        .padding(.top, Theme.Spacing.xs)

                    Text("Your PIN or Pattern is never stored in plain text. FitForge derives a cryptographic verifier using PBKDF2-HMAC-SHA256 with a unique random salt and stores only the verifier and lockout metadata in the iOS Keychain.")
                        .font(.body)
                        .foregroundStyle(Theme.primaryText)
                }
                .padding(Theme.Spacing.xl)
            }
            .royalScreenBackground()
            .navigationTitle("Privacy Information")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { showPrivacySheet = false }
                        .foregroundStyle(Theme.interactiveText)
                }
            }
        }
        .preferredColorScheme(settingsViewModel.appearance.preferredColorScheme)
    }

    private func infoRow(_ label: String, _ value: String) -> some View {
        HStack(alignment: .top) {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(Theme.secondaryText)
            Spacer()
            Text(value)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Theme.primaryText)
                .multilineTextAlignment(.trailing)
        }
    }
}
