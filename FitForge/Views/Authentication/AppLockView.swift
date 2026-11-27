import SwiftUI

/// Returning-user lock screen that initiates biometrics when enabled and falls back to PIN or Pattern Lock.
struct AppLockView: View {
    @ObservedObject var authViewModel: AuthViewModel

    private var activeMethod: AuthMethod {
        authViewModel.securityConfig?.authMethod ?? .pin
    }

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(spacing: Theme.Spacing.xl) {
                    Spacer(minLength: Theme.Spacing.md)

                    VStack(spacing: Theme.Spacing.sm) {
                        FitForgeEmblemView(size: 72)

                        HStack(spacing: 0) {
                            Text("FIT")
                                .font(.title2.weight(.heavy))
                                .foregroundStyle(Theme.primaryText)
                            Text("FORGE")
                                .font(.title2.weight(.heavy))
                                .foregroundStyle(Theme.metallicGold)
                        }
                        .tracking(2)

                        Text("Unlock FitForge")
                            .font(.headline.weight(.semibold))
                            .foregroundStyle(Theme.primaryText)
                            .padding(.top, 2)
                    }

                    switch activeMethod {
                    case .pin:
                        PinLockView(authViewModel: authViewModel)
                    case .pattern:
                        PatternLockView(authViewModel: authViewModel)
                    }

                    Spacer(minLength: Theme.Spacing.sm)

                    Label("Protected locally on this iPhone", systemImage: "lock.shield")
                        .font(.caption2)
                        .foregroundStyle(Theme.secondaryText)
                        .padding(.bottom, Theme.Spacing.sm)
                }
                .padding(.horizontal, Theme.Spacing.xl)
                .frame(maxWidth: .infinity, minHeight: proxy.size.height)
            }
        }
        .royalScreenBackground()
        .task {
            await authViewModel.attemptBiometricUnlock(isAutomatic: true)
        }
    }
}
