import SwiftUI

/// Lifecycle status of a workout or recovery log entry.
enum WorkoutStatus: String, CaseIterable, Codable, Identifiable {
    case completed = "Completed"
    case planned = "Planned"
    case restDay = "Rest Day"

    var id: String { rawValue }

    var displayName: String { rawValue }

    var symbolName: String {
        switch self {
        case .completed: return "checkmark.circle.fill"
        case .planned: return "calendar.badge.clock"
        case .restDay: return "moon.zzz.fill"
        }
    }

    var color: Color {
        switch self {
        case .completed: return Theme.completedStatus
        case .planned: return Theme.plannedStatus
        case .restDay: return Theme.restDayStatus
        }
    }
}
