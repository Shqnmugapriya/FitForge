import SwiftUI

/// Circular ring displaying weekly workout goal completion.
struct GoalProgressView: View {
    let completedDays: Int
    let goalDays: Int
    var size: CGFloat = 84
    var lineWidth: CGFloat = 8
    var trackColor: Color = Theme.borderColor
    var ringGradientColors: [Color] = [Theme.deepDenim, Theme.denimBlue]
    var primaryTextColor: Color = Theme.primaryText
    var secondaryTextColor: Color = Theme.secondaryText

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var progress: Double {
        guard goalDays > 0 else { return 0 }
        return min(1.0, Double(completedDays) / Double(goalDays))
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(trackColor, lineWidth: lineWidth)

            Circle()
                .trim(from: 0, to: progress)
                .stroke(
                    LinearGradient(
                        colors: ringGradientColors,
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(Theme.standardAnimation(reduceMotion: reduceMotion), value: progress)

            VStack(spacing: 1) {
                Text("\(completedDays)/\(goalDays)")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(primaryTextColor)
                Text("Days")
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(secondaryTextColor)
            }
        }
        .frame(width: size, height: size)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Weekly workout goal")
        .accessibilityValue("\(completedDays) of \(goalDays) days completed")
    }
}
