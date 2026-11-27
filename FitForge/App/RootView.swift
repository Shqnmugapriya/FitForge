import SwiftUI

/// Top-level router enforcing Splash -> Setup/Lock -> MainTabView, adaptive color scheme, and privacy overlay.
struct RootView: View {
    @ObservedObject var authViewModel: AuthViewModel
    @ObservedObject var settingsViewModel: SettingsViewModel
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            Group {
                switch authViewModel.authFlowState {
                case .splash:
                    SplashView {
                        authViewModel.completeSplashAndRoute()
                    }
                case .setup:
                    SecuritySetupView(authViewModel: authViewModel)
                case .locked:
                    AppLockView(authViewModel: authViewModel)
                case .unlocked:
                    MainTabView(
                        authViewModel: authViewModel,
                        settingsViewModel: settingsViewModel
                    )
                case .storageError(let message):
                    securityStorageErrorView(message: message)
                }
            }

            if authViewModel.showPrivacyOverlay {
                PrivacyOverlayView()
                    .transition(.opacity)
                    .zIndex(100)
            }
        }
        .preferredColorScheme(settingsViewModel.appearance.preferredColorScheme)
        .onChange(of: scenePhase) { _, newPhase in
            authViewModel.handleScenePhaseChange(newPhase)
        }
    }

    private func securityStorageErrorView(message: String) -> some View {
        VStack(spacing: 20) {
            Spacer()

            EmptyStateView(
                systemImage: "exclamationmark.lock.fill",
                title: "Security Storage Unavailable",
                message: "FitForge could not safely access your Keychain security configuration (\(message)). Your workout logbook remains locked to protect your privacy.",
                actionTitle: "Retry Access",
                action: {
                    authViewModel.reloadSecurityStateFromKeychain()
                }
            )
            .padding(Theme.screenPadding)

            Spacer()
        }
        .royalScreenBackground()
    }
}
