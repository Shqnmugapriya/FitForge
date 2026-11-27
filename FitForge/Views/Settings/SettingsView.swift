import SwiftUI

/// Royal Titanium Settings screen for security, fitness goals, measurement preferences, and project info.
struct SettingsView: View {
    @ObservedObject var settingsViewModel: SettingsViewModel
    @ObservedObject var authViewModel: AuthViewModel

    @State private var showAboutSheet = false
    @State private var showPrivacySheet = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    NavigationLink {
                        SecuritySettingsView(authViewModel: authViewModel)
                    } label: {
                        HStack(spacing: Theme.Spacing.md) {
                            Image(systemName: "lock.shield.fill")
                                .font(.title3)
                                .foregroundStyle(Theme.metallicGold)
                                .frame(width: 28)

                            VStack(alignment: .leading, spacing: 2) {
                                Text("Security & App Lock")
                                    .foregroundStyle(Theme.primaryText)
                                Text(authViewModel.securityConfig?.authMethod.title ?? "Configured")
                                    .font(.caption)
                                    .foregroundStyle(Theme.secondaryText)
                            }
                        }
                    }
                    .listRowBackground(Theme.cardBackground)

                    Button {
                        authViewModel.lockApp()
                    } label: {
                        HStack(spacing: Theme.Spacing.md) {
                            Image(systemName: "lock.fill")
                                .foregroundStyle(Theme.metallicGold)
                                .frame(width: 28)
                            Text("Lock App Now")
                                .fontWeight(.medium)
                                .foregroundStyle(Theme.metallicGold)
                        }
                    }
                    .listRowBackground(Theme.cardBackground)
                } header: {
                    Text("Security")
                        .foregroundStyle(Theme.metallicGold)
                }

                Section {
                    HStack(spacing: Theme.Spacing.md) {
                        Image(systemName: "target")
                            .foregroundStyle(Theme.metallicGold)
                            .frame(width: 28)

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Weekly Workout Goal")
                                .foregroundStyle(Theme.primaryText)
                            Text("\(settingsViewModel.weeklyWorkoutGoal) \(settingsViewModel.weeklyWorkoutGoal == 1 ? "day" : "days") per week")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Theme.metallicGold)
                        }

                        Spacer()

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
                                .foregroundStyle(Theme.titaniumSilver)
                                .frame(width: 28)
                            Text("Weight Display")
                                .foregroundStyle(Theme.primaryText)
                        }
                    }
                    .tint(Theme.metallicGold)
                    .listRowBackground(Theme.cardBackground)
                } header: {
                    Text("Fitness Preferences")
                        .foregroundStyle(Theme.metallicGold)
                } footer: {
                    Text("Workout weights are stored in kilograms and displayed in your chosen unit across all screens.")
                        .foregroundStyle(Theme.secondaryText)
                }

                Section {
                    HStack(spacing: Theme.Spacing.md) {
                        FitForgeEmblemView(size: 28)
                        Text(AppConstants.appName)
                            .fontWeight(.semibold)
                            .foregroundStyle(Theme.primaryText)
                        Spacer()
                        Text("v\(AppConstants.appVersion)")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(Theme.metallicGold)
                    }
                    .listRowBackground(Theme.cardBackground)

                    Button {
                        showAboutSheet = true
                    } label: {
                        HStack(spacing: Theme.Spacing.md) {
                            Image(systemName: "info.circle.fill")
                                .foregroundStyle(Theme.titaniumSilver)
                                .frame(width: 28)
                            Text("About FitForge & Project Info")
                                .foregroundStyle(Theme.primaryText)
                        }
                    }
                    .listRowBackground(Theme.cardBackground)

                    Button {
                        showPrivacySheet = true
                    } label: {
                        HStack(spacing: Theme.Spacing.md) {
                            Image(systemName: "hand.raised.fill")
                                .foregroundStyle(Theme.titaniumSilver)
                                .frame(width: 28)
                            Text("Privacy & Offline Storage")
                                .foregroundStyle(Theme.primaryText)
                        }
                    }
                    .listRowBackground(Theme.cardBackground)
                } header: {
                    Text("Application Information")
                        .foregroundStyle(Theme.metallicGold)
                }
            }
            .scrollContentBackground(.hidden)
            .safeAreaPadding(.bottom, Theme.Spacing.sm)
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

    private var aboutSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Theme.Spacing.lg) {
                    FitForgeEmblemView(size: 78)

                    VStack(spacing: Theme.Spacing.xs) {
                        Text(AppConstants.appName)
                            .font(.title2.weight(.bold))
                            .foregroundStyle(Theme.primaryText)
                        Text(AppConstants.primaryTagline)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.metallicGold)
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
                        .foregroundStyle(Theme.metallicGold)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private var privacySheet: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                    Label("100% Offline & Private", systemImage: "externaldrive.fill.badge.checkmark")
                        .font(.headline)
                        .foregroundStyle(Theme.metallicGold)

                    Text("FitForge stores your workout history locally on your iPhone using Apple's SwiftData framework. No personal workout logs are uploaded to external servers, cloud accounts, or third-party analytics.")
                        .font(.body)
                        .foregroundStyle(Theme.primaryText)

                    Text("Authentication Credentials")
                        .font(.headline)
                        .foregroundStyle(Theme.metallicGold)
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
                        .foregroundStyle(Theme.metallicGold)
                }
            }
        }
        .preferredColorScheme(.dark)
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
