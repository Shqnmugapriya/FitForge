import SwiftUI

/// Professional empty state card used for zero-data and zero-search-result scenarios.
struct EmptyStateView: View {
    let systemImage: String
    let title: String
    let message: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil
    var secondaryActionTitle: String? = nil
    var secondaryAction: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: Theme.Spacing.md) {
            ZStack {
                Circle()
                    .fill(Theme.metallicGold.opacity(0.12))
                    .frame(width: 58, height: 58)
                Circle()
                    .strokeBorder(Theme.goldBorderColor, lineWidth: 1)
                    .frame(width: 58, height: 58)
                Image(systemName: systemImage)
                    .font(.title3.weight(.semibold))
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
                    .frame(maxWidth: 250)
                    .padding(.top, 2)
            }

            if let secondaryActionTitle, let secondaryAction {
                Button(secondaryActionTitle, action: secondaryAction)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.metallicGold)
                    .padding(.top, 2)
            }
        }
        .padding(Theme.Spacing.xl)
        .frame(maxWidth: .infinity)
        .royalCard()
        .accessibilityElement(children: .contain)
    }
}
