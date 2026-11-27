import SwiftUI

/// Custom Royal Titanium fitness emblem featuring metallic gold accents and a precision dumbbell silhouette.
struct FitForgeEmblemView: View {
    var size: CGFloat = 88

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Theme.cardElevatedBackground, Theme.primaryBackground],
                        center: .center,
                        startRadius: size * 0.08,
                        endRadius: size * 0.55
                    )
                )
                .frame(width: size, height: size)

            Circle()
                .strokeBorder(Theme.goldGradient, lineWidth: max(2, size * 0.032))
                .frame(width: size, height: size)

            Circle()
                .strokeBorder(Theme.titaniumSilver.opacity(0.28), lineWidth: 1)
                .frame(width: size * 0.84, height: size * 0.84)

            Image(systemName: "dumbbell.fill")
                .font(.system(size: size * 0.36, weight: .bold))
                .foregroundStyle(Theme.goldGradient)
                .rotationEffect(.degrees(-25))
        }
        .shadow(color: .black.opacity(0.45), radius: 12, x: 0, y: 6)
        .accessibilityHidden(true)
    }
}
