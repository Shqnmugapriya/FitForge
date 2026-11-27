import SwiftUI

/// Centralized Royal Titanium design system for FitForge.
enum Theme {
    // MARK: - Core Color Palette

    static let primaryBackground = Color(hex: "141414")
    static let elevatedBackground = Color(hex: "1C1C1E")
    static let cardBackground = Color(hex: "252525")
    static let cardElevatedBackground = Color(hex: "2E2E30")

    static let metallicGold = Color(hex: "EBCB91")
    static let deepGold = Color(hex: "AA844B")
    static let titaniumSilver = Color(hex: "D1D5DB")

    static let primaryText = Color(hex: "F5F5F5")
    static let secondaryText = Color(hex: "A5A5A5")

    // MARK: - Status Colors

    static let completedStatus = Color(hex: "30D158")
    static let plannedStatus = metallicGold
    static let restDayStatus = titaniumSilver
    static let errorStatus = Color(hex: "FF453A")
    static let warningStatus = Color(hex: "FFD60A")

    // MARK: - Gradients & Borders

    static var goldGradient: LinearGradient {
        LinearGradient(
            colors: [metallicGold, deepGold],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static var subtleGoldHorizontalGradient: LinearGradient {
        LinearGradient(
            colors: [metallicGold.opacity(0.95), deepGold.opacity(0.95)],
            startPoint: .leading,
            endPoint: .trailing
        )
    }

    static var titaniumSurfaceGradient: LinearGradient {
        LinearGradient(
            colors: [
                Color(hex: "2C2C2E"),
                cardBackground
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static var titaniumBorderColor: Color {
        titaniumSilver.opacity(0.16)
    }

    static var goldBorderColor: Color {
        metallicGold.opacity(0.45)
    }

    // MARK: - Layout Metrics

    static let cornerRadiusLarge: CGFloat = 20
    static let cornerRadiusMedium: CGFloat = 14
    static let cornerRadiusSmall: CGFloat = 10
    static let screenPadding: CGFloat = 16
    static let cardPadding: CGFloat = 16
    static let sectionSpacing: CGFloat = 20

    // MARK: - Motion

    static func standardAnimation(reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : .spring(response: 0.36, dampingFraction: 0.82)
    }

    static func gentleAnimation(reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : .easeInOut(duration: 0.25)
    }
}

// MARK: - Color Hex Initializer

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch cleaned.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 20, 20, 20)
        }

        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - View Modifiers

struct RoyalCardModifier: ViewModifier {
    var cornerRadius: CGFloat = Theme.cornerRadiusLarge
    var highlighted: Bool = false

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Theme.titaniumSurfaceGradient)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        highlighted ? Theme.goldBorderColor : Theme.titaniumBorderColor,
                        lineWidth: highlighted ? 1.2 : 0.8
                    )
            )
            .shadow(color: .black.opacity(0.32), radius: 10, x: 0, y: 6)
    }
}

extension View {
    /// Applies the Royal Titanium rounded metallic card container.
    func royalCard(cornerRadius: CGFloat = Theme.cornerRadiusLarge, highlighted: Bool = false) -> some View {
        modifier(RoyalCardModifier(cornerRadius: cornerRadius, highlighted: highlighted))
    }

    /// Applies the primary dark Royal Titanium canvas background.
    func royalScreenBackground() -> some View {
        background(Theme.primaryBackground.ignoresSafeArea())
    }
}
