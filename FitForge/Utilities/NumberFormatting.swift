import Foundation

/// Preferred weight display unit stored as a non-sensitive user preference.
enum WeightDisplayUnit: String, CaseIterable, Identifiable {
    case kilograms = "kg"
    case pounds = "lbs"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .kilograms: return "Kilograms (kg)"
        case .pounds: return "Pounds (lbs)"
        }
    }

    var shortLabel: String { rawValue }

    /// Converts stored kilograms into the display unit.
    func converted(fromKilograms kg: Double) -> Double {
        switch self {
        case .kilograms: return kg
        case .pounds: return kg * 2.20462262185
        }
    }
}

/// Consistent formatting for workout weights, volumes, durations, and lockouts.
enum NumberFormatting {
    static func formatWeight(_ kg: Double, unit: WeightDisplayUnit = .kilograms) -> String {
        let value = unit.converted(fromKilograms: kg)
        if value.truncatingRemainder(dividingBy: 1) == 0 {
            return "\(Int(value)) \(unit.shortLabel)"
        }
        return String(format: "%.1f %@", value, unit.shortLabel)
    }

    static func formatVolume(_ volumeKg: Double, unit: WeightDisplayUnit = .kilograms) -> String {
        let converted = unit.converted(fromKilograms: volumeKg)
        if converted >= 1_000 {
            return String(format: "%.1fk %@", converted / 1_000.0, unit.shortLabel)
        }
        if converted.truncatingRemainder(dividingBy: 1) == 0 {
            return "\(Int(converted)) \(unit.shortLabel)"
        }
        return String(format: "%.1f %@", converted, unit.shortLabel)
    }

    static func formatDuration(seconds: Int) -> String {
        let safeSeconds = max(0, seconds)
        let hours = safeSeconds / 3600
        let minutes = (safeSeconds % 3600) / 60
        let secs = safeSeconds % 60

        if hours > 0 {
            return minutes > 0 ? "\(hours)h \(minutes)m" : "\(hours)h"
        }
        if minutes > 0 {
            return secs > 0 ? "\(minutes)m \(secs)s" : "\(minutes)m"
        }
        return "\(secs)s"
    }

    static func formatCountdown(seconds: Int) -> String {
        let safe = max(0, seconds)
        let mins = safe / 60
        let secs = safe % 60
        return String(format: "%02d:%02d", mins, secs)
    }
}
