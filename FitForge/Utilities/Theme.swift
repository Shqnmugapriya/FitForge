import SwiftUI
import UIKit

/// Centralized Denim Latte adaptive design system supporting Dark Mode, Light Mode, and System Default.
enum Theme {
    // MARK: - Shared Brand Colors

    static let denimBlue = Color(hex: "6386A5")
    static let latteBrown = Color(hex: "C6A58D")
    static let deepDenim = Color(hex: "456B8A")
    static let lightDenim = Color(hex: "9AB9D4")
    static let lightBeige = Color(hex: "E9DBD0")
    static let deepCoffee = Color(hex: "493326")

    // MARK: - Adaptive Surface & Text Colors

    static let primaryBackground = adaptiveColor(light: "F8F6F3", dark: "121416")
    static let cardBackground = adaptiveColor(light: "FFFFFF", dark: "22262B")
    static let elevatedBackground = adaptiveColor(light: "F0EBE5", dark: "2C3238")
    static let cardElevatedBackground = elevatedBackground
    static let borderColor = adaptiveColor(light: "E2DCD6", dark: "363C42")

    static let primaryText = adaptiveColor(light: "344657", dark: "F5F5F5")
    static let secondaryText = adaptiveColor(light: "64748B", dark: "A4ABB3")

    static let primaryAccent = denimBlue
    static let secondaryAccent = latteBrown
    static let interactiveText = adaptiveColor(light: "456B8A", dark: "9AB9D4")

    // MARK: - Accessible Tinted Surface Tokens

    /// Deep Denim button background ensuring > 5.4:1 contrast with white foreground text.
    static let primaryButtonBackground = deepDenim
    static let primaryButtonForeground = Color.white

    /// Hero card (Weekly Goal) Denim surface & high-contrast foregrounds.
    static let heroSurfaceTop = adaptiveColor(light: "456B8A", dark: "2B4459")
    static let heroSurfaceBottom = adaptiveColor(light: "557A99", dark: "213445")
    static let heroPrimaryText = Color.white
    static let heroSecondaryText = lightBeige
    static let heroBorder = adaptiveColor(light: "6386A5", dark: "456B8A")

    /// Latte-accented compact summary surface with WCAG-compliant coffee/cream foregrounds.
    static let latteSurface = adaptiveColor(light: "E9DBD0", dark: "2C2520")
    static let latteBorder = adaptiveColor(light: "C6A58D", dark: "6E584A")
    static let lattePrimaryText = adaptiveColor(light: "493326", dark: "F5F5F5")
    static let latteSecondaryText = adaptiveColor(light: "6A4D3B", dark: "D7C0AF")

    // MARK: - Semantic Status Colors

    static let completedStatus = adaptiveColor(light: "15803D", dark: "34D399")
    static let plannedStatus = adaptiveColor(light: "456B8A", dark: "9AB9D4")
    static let restDayStatus = adaptiveColor(light: "6E503D", dark: "C6A58D")
    static let errorStatus = adaptiveColor(light: "C81E1E", dark: "FF6961")
    static let warningStatus = adaptiveColor(light: "B45309", dark: "FBBF24")

    // MARK: - Gradients & Borders

    static var denimGradient: LinearGradient {
        LinearGradient(
            colors: [deepDenim, Color(hex: "395A75")],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static var heroDenimGradient: LinearGradient {
        LinearGradient(
            colors: [heroSurfaceTop, heroSurfaceBottom],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static var denimSelectorGradient: LinearGradient {
        LinearGradient(
            colors: [deepDenim, denimBlue],
            startPoint: .leading,
            endPoint: .trailing
        )
    }

    static var latteAccentBorder: Color {
        latteBrown.opacity(0.6)
    }

    static var denimBorderColor: Color {
        denimBlue.opacity(0.5)
    }

    // MARK: - Spacing & Layout Metrics (4pt Grid)

    enum Spacing {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
        static let xl: CGFloat = 20
        static let xxl: CGFloat = 24
    }

    static let cornerRadiusLarge: CGFloat = 18
    static let cornerRadiusMedium: CGFloat = 14
    static let cornerRadiusSmall: CGFloat = 10
    static let screenPadding: CGFloat = Spacing.lg
    static let cardPadding: CGFloat = Spacing.lg
    static let sectionSpacing: CGFloat = Spacing.lg

    // MARK: - Motion

    static func standardAnimation(reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : .spring(response: 0.34, dampingFraction: 0.84)
    }

    static func gentleAnimation(reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : .easeInOut(duration: 0.22)
    }

    // MARK: - Dynamic UIColor Factory

    static func adaptiveColor(light: String, dark: String) -> Color {
        Color(uiColor: adaptiveUIColor(light: light, dark: dark))
    }

    static func adaptiveUIColor(light: String, dark: String) -> UIColor {
        let lightColor = UIColor(Color(hex: light))
        let darkColor = UIColor(Color(hex: dark))
        return UIColor { traits in
            traits.userInterfaceStyle == .dark ? darkColor : lightColor
        }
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
            (a, r, g, b) = (255, 18, 20, 22)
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

struct AdaptiveCardModifier: ViewModifier {
    var cornerRadius: CGFloat = Theme.cornerRadiusLarge
    var highlighted: Bool = false

    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Theme.cardBackground)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        highlighted ? Theme.denimBorderColor : Theme.borderColor,
                        lineWidth: highlighted ? 1.2 : 0.9
                    )
            )
            .shadow(
                color: Color.black.opacity(colorScheme == .dark ? 0.22 : 0.06),
                radius: colorScheme == .dark ? 8 : 6,
                x: 0,
                y: colorScheme == .dark ? 4 : 2
            )
    }
}

struct AdaptiveScreenBackgroundModifier: ViewModifier {
    func body(content: Content) -> some View {
        ZStack {
            Theme.primaryBackground
                .ignoresSafeArea()
            content
        }
    }
}

extension View {
    /// Applies the Denim Latte adaptive card container.
    func royalCard(cornerRadius: CGFloat = Theme.cornerRadiusLarge, highlighted: Bool = false) -> some View {
        modifier(AdaptiveCardModifier(cornerRadius: cornerRadius, highlighted: highlighted))
    }

    /// Places the adaptive Denim Latte background cleanly behind the content without altering scroll safe areas.
    func royalScreenBackground() -> some View {
        modifier(AdaptiveScreenBackgroundModifier())
    }
}
