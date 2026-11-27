import SwiftData
import SwiftUI
import UIKit

@main
struct FitForgeApp: App {
    @StateObject private var authViewModel: AuthViewModel
    @StateObject private var settingsViewModel: SettingsViewModel
    private let modelContainer: ModelContainer?
    private let containerErrorMessage: String?

    init() {
        Self.configureDenimLatteAppearance()

        let isUITesting = ProcessInfo.processInfo.environment["FITFORGE_UI_TEST"] == "1"
        let keychainAccount = isUITesting
            ? "fitforge.uitest.security.\(ProcessInfo.processInfo.environment["FITFORGE_UI_TEST_ID"] ?? "default")"
            : AppConstants.securityConfigKeychainAccount

        let keychainService = KeychainService(
            service: AppConstants.keychainService,
            account: keychainAccount
        )

        #if DEBUG
        if isUITesting, ProcessInfo.processInfo.environment["FITFORGE_UI_TEST_RESET"] == "1" {
            try? keychainService.deleteSecurityConfig()
            UserDefaults.standard.removeObject(forKey: AppConstants.appearanceKey)
            UserDefaults.standard.removeObject(forKey: AppConstants.weeklyWorkoutGoalKey)
            UserDefaults.standard.removeObject(forKey: AppConstants.weightUnitKey)
        }
        #endif

        let iterations = isUITesting ? 10_000 : AppConstants.pbkdf2TargetIterations
        _authViewModel = StateObject(
            wrappedValue: AuthViewModel(
                keychainService: keychainService,
                pbkdf2Iterations: iterations
            )
        )
        _settingsViewModel = StateObject(wrappedValue: SettingsViewModel())

        do {
            self.modelContainer = try WorkoutRepository.makeModelContainer(inMemory: isUITesting)
            self.containerErrorMessage = nil
        } catch {
            self.modelContainer = nil
            self.containerErrorMessage = error.localizedDescription
        }
    }

    var body: some Scene {
        WindowGroup {
            if let modelContainer {
                RootView(
                    authViewModel: authViewModel,
                    settingsViewModel: settingsViewModel
                )
                .modelContainer(modelContainer)
            } else {
                databaseErrorView(message: containerErrorMessage ?? "Unknown SwiftData initialization error.")
                    .preferredColorScheme(settingsViewModel.appearance.preferredColorScheme)
            }
        }
    }

    private func databaseErrorView(message: String) -> some View {
        VStack {
            Spacer()
            EmptyStateView(
                systemImage: "externaldrive.badge.exclamationmark",
                title: "Local Database Unavailable",
                message: "FitForge could not initialize its local SwiftData store: \(message)"
            )
            .padding(Theme.screenPadding)
            Spacer()
        }
        .royalScreenBackground()
    }

    private static func configureDenimLatteAppearance() {
        let primaryText = Theme.adaptiveUIColor(light: "344657", dark: "F5F5F5")
        let navBackground = Theme.adaptiveUIColor(light: "F8F6F3", dark: "121416")
        let tint = Theme.adaptiveUIColor(light: "456B8A", dark: "9AB9D4")

        let standardNav = UINavigationBarAppearance()
        standardNav.configureWithDefaultBackground()
        standardNav.backgroundColor = navBackground.withAlphaComponent(0.94)
        standardNav.titleTextAttributes = [.foregroundColor: primaryText]
        standardNav.largeTitleTextAttributes = [.foregroundColor: primaryText]

        let scrollEdgeNav = UINavigationBarAppearance()
        scrollEdgeNav.configureWithTransparentBackground()
        scrollEdgeNav.titleTextAttributes = [.foregroundColor: primaryText]
        scrollEdgeNav.largeTitleTextAttributes = [.foregroundColor: primaryText]

        UINavigationBar.appearance().standardAppearance = standardNav
        UINavigationBar.appearance().compactAppearance = standardNav
        UINavigationBar.appearance().scrollEdgeAppearance = scrollEdgeNav
        UINavigationBar.appearance().tintColor = tint
    }
}
