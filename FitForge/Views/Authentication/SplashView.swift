import SwiftUI

/// Animated ~2-second Royal Titanium splash screen displayed at launch before authentication routing.
struct SplashView: View {
    let onFinished: () -> Void

    @State private var logoScale: CGFloat = 0.86
    @State private var contentOpacity: Double = 0
    @State private var ringRotation: Double = 0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Theme.primaryBackground
                .ignoresSafeArea()

            VStack(spacing: 28) {
                Spacer()

                ZStack {
                    Circle()
                        .strokeBorder(
                            AngularGradient(
                                colors: [
                                    Theme.metallicGold.opacity(0.05),
                                    Theme.metallicGold.opacity(0.65),
                                    Theme.deepGold.opacity(0.25),
                                    Theme.metallicGold.opacity(0.05)
                                ],
                                center: .center
                            ),
                            lineWidth: 2
                        )
                        .frame(width: 146, height: 146)
                        .rotationEffect(.degrees(ringRotation))

                    Circle()
                        .strokeBorder(Theme.titaniumSilver.opacity(0.18), lineWidth: 1)
                        .frame(width: 122, height: 122)

                    FitForgeEmblemView(size: 98)
                }
                .scaleEffect(reduceMotion ? 1.0 : logoScale)

                VStack(spacing: 10) {
                    HStack(spacing: 0) {
                        Text("FIT")
                            .font(.system(size: 34, weight: .heavy, design: .rounded))
                            .foregroundStyle(Theme.primaryText)
                        Text("FORGE")
                            .font(.system(size: 34, weight: .heavy, design: .rounded))
                            .foregroundStyle(Theme.goldGradient)
                    }
                    .tracking(3)

                    Text(AppConstants.primaryTagline)
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(Theme.metallicGold)

                    Text(AppConstants.secondaryTagline)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Theme.titaniumSilver)
                        .tracking(1.2)
                }
                .opacity(contentOpacity)

                Spacer()

                VStack(spacing: 4) {
                    Text(AppConstants.designThemeName.uppercased())
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(Theme.deepGold)
                        .tracking(2.2)

                    Text("Version \(AppConstants.appVersion)")
                        .font(.caption)
                        .foregroundStyle(Theme.secondaryText)
                }
                .opacity(contentOpacity)
                .padding(.bottom, 24)
            }
            .padding(.horizontal, 24)
        }
        .task {
            if reduceMotion {
                logoScale = 1.0
                contentOpacity = 1.0
            } else {
                withAnimation(.easeOut(duration: 0.65)) {
                    logoScale = 1.0
                    contentOpacity = 1.0
                }
                withAnimation(.linear(duration: 2.0)) {
                    ringRotation = 180
                }
            }

            try? await Task.sleep(nanoseconds: AppConstants.splashDurationNanoseconds)
            onFinished()
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("FitForge. \(AppConstants.primaryTagline) \(AppConstants.secondaryTagline) Version \(AppConstants.appVersion)")
    }
}
