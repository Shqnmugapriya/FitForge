import SwiftUI

/// Reusable Royal Titanium statistics card for Dashboard, Workout Details, and Analytics.
struct StatCardView: View {
    let title: String
    let value: String
    var subtitle: String? = nil
    let systemImage: String
    var accentColor: Color = Theme.metallicGold
    var highlighted: Bool = false
    var isCompact: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: isCompact ? Theme.Spacing.sm : Theme.Spacing.md) {
            HStack(spacing: Theme.Spacing.sm) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(accentColor.opacity(0.15))
                        .frame(width: isCompact ? 28 : 34, height: isCompact ? 28 : 34)
                    Image(systemName: systemImage)
                        .font((isCompact ? Font.caption : Font.subheadline).weight(.semibold))
                        .foregroundStyle(accentColor)
                }

                if isCompact {
                    Text(title)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(Theme.secondaryText)
                        .lineLimit(2)
                        .minimumScaleFactor(0.85)
                }

                Spacer(minLength: 0)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(value)
                    .font((isCompact ? Font.headline : Font.title3).weight(.bold))
                    .foregroundStyle(Theme.primaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)

                if !isCompact {
                    Text(title)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(Theme.secondaryText)
                        .lineLimit(2)
                }

                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.caption2)
                        .foregroundStyle(accentColor.opacity(0.9))
                        .lineLimit(1)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(isCompact ? Theme.Spacing.md : 14)
        .royalCard(cornerRadius: Theme.cornerRadiusMedium, highlighted: highlighted)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title): \(value)\(subtitle.map { ", \($0)" } ?? "")")
    }
}
