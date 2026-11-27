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
                        HStack(spacing: 12) {
                            Image(systemName: "lock.shield.fill")
                                .foregroundStyle(Theme.metallicGold)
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
                        Label("Lock App Now", systemImage: "lock.fill")
                            .foregroundStyle(Theme.metallicGold)
                    }
                    .listRowBackground(Theme.cardBackground)
                } header: {
                    Text("Security")
                        .foregroundStyle(Theme.metallicGold)
                }

                Section {
                    Stepper(
                        value: $settingsViewModel.weeklyWorkoutGoal,
                        in: AppConstants.minWeeklyWorkoutGoal...AppConstants.maxWeeklyWorkoutGoal
                    ) {
                        HStack {
                            Label("Weekly Workout Goal", systemImage: "target")
                                .foregroundStyle(Theme.primaryText)
                            Spacer()
                            Text("\(settingsViewModel.weeklyWorkoutGoal) days")
                                .foregroundStyle(Theme.metallicGold)
                                .fontWeight(.semibold)
                        }
                    }
                    .tint(Theme.metallicGold)
                    .listRowBackground(Theme.cardBackground)

                    Picker("Weight Display", selection: $settingsViewModel.weightUnit) {
                        ForEach(WeightDisplayUnit.allCases) { unit in
                            Text(unit.title).tag(unit)
                        }
                    }
                    .tint(Theme.metallicGold)
                    .listRowBackground(Theme.cardBackground)
                } header: {
                    Text("Fitness Preferences")
                        .foregroundStyle(Theme.metallicGold)
                } footer: {
                    Text("Workouts are stored in kilograms and formatted according to your display preference.")
                        .foregroundStyle(Theme.secondaryText)
                }

                Section {
                    HStack {
                        Text("Application")
                            .foregroundStyle(Theme.primaryText)
                        Spacer()
                        Text(AppConstants.appName)
                            .foregroundStyle(Theme.metallicGold)
                            .fontWeight(.semibold)
                    }
                    .listRowBackground(Theme.cardBackground)

                    HStack {
                        Text("Version")
                            .foregroundStyle(Theme.primaryText)
                        Spacer()
                        Text(AppConstants.appVersion)
                            .foregroundStyle(Theme.secondaryText)
                    }
                    .listRowBackground(Theme.cardBackground)

                    Button {
                        showAboutSheet = true
                    } label: {
                        Label("About FitForge & Project Info", systemImage: "info.circle.fill")
                            .foregroundStyle(Theme.primaryText)
                    }
                    .listRowBackground(Theme.cardBackground)

                    Button {
                        showPrivacySheet = true
                    } label: {
                        Label("Privacy & Offline Storage", systemImage: "hand.raised.fill")
                            .foregroundStyle(Theme.primaryText)
                    }
                    .listRowBackground(Theme.cardBackground)
                } header: {
                    Text("Application Information")
                        .foregroundStyle(Theme.metallicGold)
                }
            }
            .scrollContentBackground(.hidden)
            .royalScreenBackground()
            .navigationTitle("Settings")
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
                VStack(spacing: 18) {
                    FitForgeEmblemView(size: 80)

                    VStack(spacing: 4) {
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

                    VStack(alignment: .leading, spacing: 10) {
                        infoRow("College Project", "#\(AppConstants.collegeProjectNumber)")
                        infoRow("Project Title", AppConstants.projectTitle)
                        infoRow("Architecture", "MVVM + SwiftData")
                        infoRow("Design Theme", AppConstants.designThemeName)
                        infoRow("Version", AppConstants.appVersion)
                    }
                    .padding(Theme.cardPadding)
                    .royalCard()
                }
                .padding(20)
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
                VStack(alignment: .leading, spacing: 14) {
                    Label("100% Offline & Private", systemImage: "externaldrive.fill.badge.checkmark")
                        .font(.headline)
                        .foregroundStyle(Theme.metallicGold)

                    Text("FitForge stores your workout history locally on your iPhone using Apple's SwiftData framework. No personal workout logs are uploaded to external servers, cloud accounts, or third-party analytics.")
                        .font(.body)
                        .foregroundStyle(Theme.primaryText)

                    Text("Authentication Credentials")
                        .font(.headline)
                        .foregroundStyle(Theme.metallicGold)
                        .padding(.top, 6)

                    Text("Your PIN or Pattern is never stored in plain text. FitForge derives a cryptographic verifier using PBKDF2-HMAC-SHA256 with a unique random salt and stores only the verifier and lockout metadata in the iOS Keychain.")
                        .font(.body)
                        .foregroundStyle(Theme.primaryText)
                }
                .padding(20)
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
