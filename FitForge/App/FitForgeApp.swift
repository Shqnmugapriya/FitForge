import SwiftData
import SwiftUI
import UIKit

@main
struct FitForgeApp: App {
    @StateObject private var authViewModel: AuthViewModel
    private let modelContainer: ModelContainer?
    private let containerErrorMessage: String?

    init() {
        Self.configureRoyalTitaniumAppearance()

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
        }
        #endif

        let iterations = isUITesting ? 10_000 : AppConstants.pbkdf2TargetIterations
        _authViewModel = StateObject(
            wrappedValue: AuthViewModel(
                keychainService: keychainService,
                pbkdf2Iterations: iterations
            )
        )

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
                RootView(authViewModel: authViewModel)
                    .modelContainer(modelContainer)
            } else {
                databaseErrorView(message: containerErrorMessage ?? "Unknown SwiftData initialization error.")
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
        .preferredColorScheme(.dark)
    }

    private static func configureRoyalTitaniumAppearance() {
        let navAppearance = UINavigationBarAppearance()
        navAppearance.configureWithOpaqueBackground()
        navAppearance.backgroundColor = UIColor(Theme.primaryBackground)
        navAppearance.titleTextAttributes = [.foregroundColor: UIColor(Theme.primaryText)]
        navAppearance.largeTitleTextAttributes = [.foregroundColor: UIColor(Theme.primaryText)]
        UINavigationBar.appearance().standardAppearance = navAppearance
        UINavigationBar.appearance().scrollEdgeAppearance = navAppearance

        let tabAppearance = UITabBarAppearance()
        tabAppearance.configureWithOpaqueBackground()
        tabAppearance.backgroundColor = UIColor(Theme.elevatedBackground)
        UITabBar.appearance().standardAppearance = tabAppearance
        UITabBar.appearance().scrollEdgeAppearance = tabAppearance
    }
}
