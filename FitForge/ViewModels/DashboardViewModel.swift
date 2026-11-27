import Foundation

/// Computes live Royal Titanium Dashboard statistics exclusively from real SwiftData Workout records.
@MainActor
final class DashboardViewModel: ObservableObject {
    private let calendar: Calendar

    init(calendar: Calendar = .current) {
        self.calendar = calendar
    }

    func computeStatistics(
        from workouts: [Workout],
        weeklyGoalTarget: Int,
        referenceDate: Date = Date()
    ) -> DashboardStatistics {
        let completedWorkouts = workouts.filter { $0.status == .completed }

        let totalCompleted = completedWorkouts.count
        let totalDuration = completedWorkouts.reduce(0) { $0 + max(0, $1.durationSeconds) }
        let totalSets = completedWorkouts.reduce(0) { $0 + max(0, $1.sets) }
        let totalVolume = completedWorkouts.reduce(0.0) { $0 + $1.trainingVolume }

        let weekDates = DateUtilities.weekDays(containing: referenceDate, calendar: calendar)
        var weeklyActiveDayCount = 0
        var weeklyPoints: [DailyActivityPoint] = []

        for dayStart in weekDates {
            let dayCompleted = completedWorkouts.filter {
                calendar.isDate($0.workoutDate, inSameDayAs: dayStart)
            }
            if !dayCompleted.isEmpty {
                weeklyActiveDayCount += 1
            }
            let dayVolume = dayCompleted.reduce(0.0) { $0 + $1.trainingVolume }
            let dayDurationMins = dayCompleted.reduce(0) { $0 + max(0, $1.durationSeconds) } / 60

            weeklyPoints.append(
                DailyActivityPoint(
                    date: dayStart,
                    label: DateUtilities.shortWeekdayLabel(dayStart),
                    completedCount: dayCompleted.count,
                    totalVolumeKg: dayVolume,
                    totalDurationMinutes: dayDurationMins
                )
            )
        }

        let summaries = Self.buildMuscleGroupSummaries(from: completedWorkouts)
        let favoriteGroup = summaries.first?.muscleGroup

        let streaks = DateUtilities.calculateStreaks(
            completedDates: completedWorkouts.map(\.workoutDate),
            referenceDate: referenceDate,
            calendar: calendar
        )

        return DashboardStatistics(
            totalCompletedWorkouts: totalCompleted,
            weeklyActiveDays: weeklyActiveDayCount,
            weeklyGoalTarget: max(1, weeklyGoalTarget),
            favoriteMuscleGroup: favoriteGroup,
            currentStreak: streaks.current,
            totalDurationSeconds: totalDuration,
            totalSetsCompleted: totalSets,
            totalTrainingVolumeKg: totalVolume,
            weeklyActivityPoints: weeklyPoints,
            muscleGroupSummaries: summaries
        )
    }

    func recentWorkouts(from workouts: [Workout], limit: Int = 5) -> [Workout] {
        let sorted = workouts.sorted { lhs, rhs in
            if lhs.workoutDate == rhs.workoutDate {
                return lhs.createdAt > rhs.createdAt
            }
            return lhs.workoutDate > rhs.workoutDate
        }
        return Array(sorted.prefix(limit))
    }

    func todaysPlannedWorkouts(
        from workouts: [Workout],
        referenceDate: Date = Date()
    ) -> [Workout] {
        workouts
            .filter { $0.status == .planned && calendar.isDate($0.workoutDate, inSameDayAs: referenceDate) }
            .sorted { lhs, rhs in
                if lhs.workoutDate == rhs.workoutDate {
                    return lhs.createdAt < rhs.createdAt
                }
                return lhs.workoutDate < rhs.workoutDate
            }
    }

    static func buildMuscleGroupSummaries(from completedWorkouts: [Workout]) -> [MuscleGroupSummary] {
        var counts: [MuscleGroup: Int] = [:]
        var volumes: [MuscleGroup: Double] = [:]

        for workout in completedWorkouts {
            let group = workout.muscleGroup
            counts[group, default: 0] += 1
            volumes[group, default: 0] += workout.trainingVolume
        }

        return counts.map { group, count in
            MuscleGroupSummary(
                muscleGroup: group,
                completedCount: count,
                totalVolumeKg: volumes[group, default: 0]
            )
        }
        .sorted { lhs, rhs in
            if lhs.completedCount != rhs.completedCount {
                return lhs.completedCount > rhs.completedCount
            }
            if lhs.totalVolumeKg != rhs.totalVolumeKg {
                return lhs.totalVolumeKg > rhs.totalVolumeKg
            }
            return lhs.muscleGroup.rawValue < rhs.muscleGroup.rawValue
        }
    }
}
