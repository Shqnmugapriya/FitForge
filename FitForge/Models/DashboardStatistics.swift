import Foundation

/// Aggregated statistics displayed on the Dashboard screen.
struct DashboardStatistics: Equatable {
    let totalCompletedWorkouts: Int
    let weeklyActiveDays: Int
    let weeklyGoalTarget: Int
    let favoriteMuscleGroup: MuscleGroup?
    let currentStreak: Int
    let totalDurationSeconds: Int
    let totalSetsCompleted: Int
    let totalTrainingVolumeKg: Double
    let weeklyActivityPoints: [DailyActivityPoint]
    let muscleGroupSummaries: [MuscleGroupSummary]

    var weeklyGoalProgress: Double {
        guard weeklyGoalTarget > 0 else { return 0 }
        return min(1.0, Double(weeklyActiveDays) / Double(weeklyGoalTarget))
    }

    static let empty = DashboardStatistics(
        totalCompletedWorkouts: 0,
        weeklyActiveDays: 0,
        weeklyGoalTarget: AppConstants.defaultWeeklyWorkoutGoal,
        favoriteMuscleGroup: nil,
        currentStreak: 0,
        totalDurationSeconds: 0,
        totalSetsCompleted: 0,
        totalTrainingVolumeKg: 0,
        weeklyActivityPoints: [],
        muscleGroupSummaries: []
    )
}

/// Daily activity count used for Dashboard and Progress charts.
struct DailyActivityPoint: Identifiable, Equatable {
    let date: Date
    let label: String
    let completedCount: Int
    let totalVolumeKg: Double
    let totalDurationMinutes: Int

    var id: Date { date }
    var isActive: Bool { completedCount > 0 }
}

/// Frequency and volume summary for a single muscle group.
struct MuscleGroupSummary: Identifiable, Equatable {
    let muscleGroup: MuscleGroup
    let completedCount: Int
    let totalVolumeKg: Double

    var id: MuscleGroup { muscleGroup }
}

/// Time range filter for Progress & Analytics.
enum AnalyticsTimeRange: String, CaseIterable, Identifiable {
    case week = "Week"
    case month = "Month"
    case allTime = "All Time"

    var id: String { rawValue }
}

/// Comprehensive analytics dataset for the Progress screen.
struct ProgressAnalytics: Equatable {
    let range: AnalyticsTimeRange
    let completedCount: Int
    let totalVolumeKg: Double
    let totalDurationSeconds: Int
    let currentStreak: Int
    let longestStreak: Int
    let weeklyActiveDays: Int
    let weeklyGoalTarget: Int
    let frequencyPoints: [DailyActivityPoint]
    let muscleDistribution: [MuscleGroupSummary]

    var weeklyGoalProgress: Double {
        guard weeklyGoalTarget > 0 else { return 0 }
        return min(1.0, Double(weeklyActiveDays) / Double(weeklyGoalTarget))
    }

    static func empty(range: AnalyticsTimeRange, weeklyGoalTarget: Int) -> ProgressAnalytics {
        ProgressAnalytics(
            range: range,
            completedCount: 0,
            totalVolumeKg: 0,
            totalDurationSeconds: 0,
            currentStreak: 0,
            longestStreak: 0,
            weeklyActiveDays: 0,
            weeklyGoalTarget: weeklyGoalTarget,
            frequencyPoints: [],
            muscleDistribution: []
        )
    }
}
