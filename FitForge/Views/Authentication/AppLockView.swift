import SwiftUI

/// Returning-user lock screen that initiates biometrics when enabled and falls back to PIN or Pattern Lock.
struct AppLockView: View {
    @ObservedObject var authViewModel: AuthViewModel

    private var activeMethod: AuthMethod {
        authViewModel.securityConfig?.authMethod ?? .pin
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                VStack(spacing: 10) {
                    FitForgeEmblemView(size: 74)

                    HStack(spacing: 0) {
                        Text("FIT")
                            .font(.title2.weight(.heavy))
                            .foregroundStyle(Theme.primaryText)
                        Text("FORGE")
                            .font(.title2.weight(.heavy))
                            .foregroundStyle(Theme.metallicGold)
                    }
                    .tracking(2)

                    Text("Logbook Locked")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(Theme.secondaryText)
                }
                .padding(.top, 18)

                switch activeMethod {
                case .pin:
                    PinLockView(authViewModel: authViewModel)
                case .pattern:
                    PatternLockView(authViewModel: authViewModel)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 28)
            .frame(maxWidth: .infinity)
        }
        .royalScreenBackground()
        .task {
            await authViewModel.attemptBiometricUnlock(isAutomatic: true)
        }
    }
}
