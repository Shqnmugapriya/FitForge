import SwiftUI

/// Circular metallic gold ring displaying weekly workout goal completion.
struct GoalProgressView: View {
    let completedDays: Int
    let goalDays: Int
    var size: CGFloat = 84
    var lineWidth: CGFloat = 8

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var progress: Double {
        guard goalDays > 0 else { return 0 }
        return min(1.0, Double(completedDays) / Double(goalDays))
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(Theme.titaniumSilver.opacity(0.14), lineWidth: lineWidth)

            Circle()
                .trim(from: 0, to: progress)
                .stroke(
                    Theme.goldGradient,
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(Theme.standardAnimation(reduceMotion: reduceMotion), value: progress)

            VStack(spacing: 1) {
                Text("\(completedDays)/\(goalDays)")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Theme.primaryText)
                Text("Days")
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(Theme.secondaryText)
            }
        }
        .frame(width: size, height: size)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Weekly workout goal")
        .accessibilityValue("\(completedDays) of \(goalDays) days completed")
    }
}
