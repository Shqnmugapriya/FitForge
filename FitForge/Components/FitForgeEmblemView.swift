import SwiftUI

/// Custom Denim Latte fitness emblem featuring Denim Blue and Latte Brown accents.
struct FitForgeEmblemView: View {
    var size: CGFloat = 88

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Theme.elevatedBackground, Theme.cardBackground],
                        center: .center,
                        startRadius: size * 0.08,
                        endRadius: size * 0.55
                    )
                )
                .frame(width: size, height: size)

            Circle()
                .strokeBorder(Theme.denimBlue, lineWidth: max(2, size * 0.032))
                .frame(width: size, height: size)

            Circle()
                .strokeBorder(Theme.latteBrown.opacity(0.65), lineWidth: 1.2)
                .frame(width: size * 0.84, height: size * 0.84)

            Image(systemName: "dumbbell.fill")
                .font(.system(size: size * 0.36, weight: .bold))
                .foregroundStyle(Theme.interactiveText)
                .rotationEffect(.degrees(-25))
        }
        .shadow(color: Color.black.opacity(0.22), radius: 8, x: 0, y: 4)
        .accessibilityHidden(true)
    }
}
