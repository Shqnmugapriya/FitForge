import SwiftUI

/// Animated 6-dot indicator with subtle horizontal shake feedback on incorrect PIN entry.
struct PinDotsView: View {
    let enteredCount: Int
    let totalCount: Int
    var isError: Bool = false
    var shakeTrigger: Int = 0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 16) {
            ForEach(0..<totalCount, id: \.self) { index in
                let isFilled = index < enteredCount
                Circle()
                    .fill(dotFill(isFilled: isFilled))
                    .frame(width: 16, height: 16)
                    .overlay(
                        Circle()
                            .strokeBorder(dotBorder(isFilled: isFilled), lineWidth: 1.5)
                    )
                    .scaleEffect(isFilled && !reduceMotion ? 1.12 : 1.0)
                    .animation(Theme.standardAnimation(reduceMotion: reduceMotion), value: enteredCount)
            }
        }
        .modifier(ShakeEffect(shakes: reduceMotion ? 0 : shakeTrigger * 2))
        .animation(.default, value: shakeTrigger)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("PIN progress")
        .accessibilityValue("\(enteredCount) of \(totalCount) digits entered")
    }

    private func dotFill(isFilled: Bool) -> Color {
        if isError { return Theme.errorStatus }
        return isFilled ? Theme.metallicGold : Color.clear
    }

    private func dotBorder(isFilled: Bool) -> Color {
        if isError { return Theme.errorStatus }
        return isFilled ? Theme.metallicGold : Theme.titaniumSilver.opacity(0.45)
    }
}

private struct ShakeEffect: GeometryEffect {
    var shakes: Int
    var animatableData: CGFloat {
        get { CGFloat(shakes) }
        set { shakes = Int(newValue) }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        let translation = 10 * sin(animatableData * .pi * 2)
        return ProjectionTransform(CGAffineTransform(translationX: translation, y: 0))
    }
}
