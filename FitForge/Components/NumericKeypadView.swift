import SwiftUI

/// Circular metallic-style numeric keypad for 6-digit PIN entry.
struct NumericKeypadView: View {
    let onDigitTap: (String) -> Void
    let onBackspace: () -> Void
    var biometricAvailability: BiometricAvailability? = nil
    var onBiometricTap: (() -> Void)? = nil
    var isDisabled: Bool = false

    private let rows: [[String]] = [
        ["1", "2", "3"],
        ["4", "5", "6"],
        ["7", "8", "9"]
    ]

    var body: some View {
        VStack(spacing: 14) {
            ForEach(rows, id: \.self) { row in
                HStack(spacing: 22) {
                    ForEach(row, id: \.self) { digit in
                        digitButton(digit)
                    }
                }
            }

            HStack(spacing: 22) {
                biometricOrSpacerButton
                digitButton("0")
                backspaceButton
            }
        }
        .disabled(isDisabled)
        .opacity(isDisabled ? 0.5 : 1.0)
    }

    private func digitButton(_ digit: String) -> some View {
        Button {
            onDigitTap(digit)
        } label: {
            Text(digit)
                .font(.title2.weight(.semibold))
                .foregroundStyle(Theme.primaryText)
                .frame(width: 72, height: 72)
                .background(
                    Circle()
                        .fill(Theme.titaniumSurfaceGradient)
                )
                .overlay(
                    Circle()
                        .strokeBorder(Theme.titaniumBorderColor, lineWidth: 1)
                )
        }
        .buttonStyle(KeypadScaleButtonStyle())
        .accessibilityLabel("Digit \(digit)")
    }

    @ViewBuilder
    private var biometricOrSpacerButton: some View {
        if let biometricAvailability,
           biometricAvailability.isAvailable,
           let onBiometricTap {
            Button(action: onBiometricTap) {
                Image(systemName: biometricAvailability.symbolName)
                    .font(.title2.weight(.medium))
                    .foregroundStyle(Theme.metallicGold)
                    .frame(width: 72, height: 72)
                    .background(
                        Circle()
                            .fill(Theme.cardBackground.opacity(0.6))
                    )
                    .overlay(
                        Circle()
                            .strokeBorder(Theme.goldBorderColor, lineWidth: 1)
                    )
            }
            .buttonStyle(KeypadScaleButtonStyle())
            .accessibilityLabel("Unlock with \(biometricAvailability.displayName)")
        } else {
            Color.clear
                .frame(width: 72, height: 72)
                .accessibilityHidden(true)
        }
    }

    private var backspaceButton: some View {
        Button(action: onBackspace) {
            Image(systemName: "delete.left.fill")
                .font(.title3.weight(.medium))
                .foregroundStyle(Theme.titaniumSilver)
                .frame(width: 72, height: 72)
                .background(
                    Circle()
                        .fill(Theme.cardBackground.opacity(0.6))
                )
                .overlay(
                    Circle()
                        .strokeBorder(Theme.titaniumBorderColor, lineWidth: 1)
                )
        }
        .buttonStyle(KeypadScaleButtonStyle())
        .accessibilityLabel("Delete last digit")
    }
}

private struct KeypadScaleButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.93 : 1.0)
            .brightness(configuration.isPressed ? 0.08 : 0)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: configuration.isPressed)
    }
}
