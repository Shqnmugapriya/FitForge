import SwiftUI

/// Professional empty state card used for zero-data and zero-search-result scenarios.
struct EmptyStateView: View {
    let systemImage: String
    let title: String
    let message: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(Theme.metallicGold.opacity(0.12))
                    .frame(width: 68, height: 68)
                Circle()
                    .strokeBorder(Theme.goldBorderColor, lineWidth: 1)
                    .frame(width: 68, height: 68)
                Image(systemName: systemImage)
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(Theme.metallicGold)
            }

            VStack(spacing: 6) {
                Text(title)
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(Theme.primaryText)
                    .multilineTextAlignment(.center)

                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondaryText)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let actionTitle, let action {
                PrimaryButton(title: actionTitle, systemImage: "plus.circle.fill", action: action)
                    .frame(maxWidth: 240)
                    .padding(.top, 4)
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .royalCard()
        .accessibilityElement(children: .contain)
    }
}
