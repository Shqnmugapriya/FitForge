import Foundation

/// Computes chart-ready analytics and streaks from actual SwiftData Workout records.
@MainActor
final class ProgressViewModel: ObservableObject {
    @Published var selectedRange: AnalyticsTimeRange = .week

    private let calendar: Calendar

    init(calendar: Calendar = .current) {
        self.calendar = calendar
    }

    func computeAnalytics(
        from workouts: [Workout],
        weeklyGoalTarget: Int,
        referenceDate: Date = Date()
    ) -> ProgressAnalytics {
        let allCompleted = workouts.filter { $0.status == .completed }

        let streaks = DateUtilities.calculateStreaks(
            completedDates: allCompleted.map(\.workoutDate),
            referenceDate: referenceDate,
            calendar: calendar
        )

        // Weekly active days always reflect the current calendar week for the weekly goal ring.
        let currentWeekDays = DateUtilities.weekDays(containing: referenceDate, calendar: calendar)
        let weeklyActiveDays = currentWeekDays.filter { day in
            allCompleted.contains { calendar.isDate($0.workoutDate, inSameDayAs: day) }
        }.count

        let rangeCompleted = filterCompletedWorkouts(
            allCompleted,
            range: selectedRange,
            referenceDate: referenceDate
        )

        let totalVolume = rangeCompleted.reduce(0.0) { $0 + $1.trainingVolume }
        let totalDuration = rangeCompleted.reduce(0) { $0 + max(0, $1.durationSeconds) }
        let distribution = DashboardViewModel.buildMuscleGroupSummaries(from: rangeCompleted)

        let points: [DailyActivityPoint]
        switch selectedRange {
        case .week:
            points = buildDailyPoints(for: currentWeekDays, completedWorkouts: rangeCompleted)
        case .month:
            points = buildMonthlyWeeklyBuckets(completedWorkouts: rangeCompleted, referenceDate: referenceDate)
        case .allTime:
            points = buildAllTimeMonthlyBuckets(completedWorkouts: rangeCompleted)
        }

        return ProgressAnalytics(
            range: selectedRange,
            completedCount: rangeCompleted.count,
            totalVolumeKg: totalVolume,
            totalDurationSeconds: totalDuration,
            currentStreak: streaks.current,
            longestStreak: streaks.longest,
            weeklyActiveDays: weeklyActiveDays,
            weeklyGoalTarget: max(1, weeklyGoalTarget),
            frequencyPoints: points,
            muscleDistribution: distribution
        )
    }

    private func filterCompletedWorkouts(
        _ completed: [Workout],
        range: AnalyticsTimeRange,
        referenceDate: Date
    ) -> [Workout] {
        switch range {
        case .week:
            let weekStart = DateUtilities.startOfWeek(for: referenceDate, calendar: calendar)
            guard let weekEnd = calendar.date(byAdding: .day, value: 7, to: weekStart) else {
                return completed
            }
            return completed.filter { $0.workoutDate >= weekStart && $0.workoutDate < weekEnd }

        case .month:
            guard let monthInterval = calendar.dateInterval(of: .month, for: referenceDate) else {
                return completed
            }
            return completed.filter {
                $0.workoutDate >= monthInterval.start && $0.workoutDate < monthInterval.end
            }

        case .allTime:
            return completed
        }
    }

    private func buildDailyPoints(for days: [Date], completedWorkouts: [Workout]) -> [DailyActivityPoint] {
        days.map { day in
            let matches = completedWorkouts.filter { calendar.isDate($0.workoutDate, inSameDayAs: day) }
            return DailyActivityPoint(
                date: day,
                label: DateUtilities.shortWeekdayLabel(day),
                completedCount: matches.count,
                totalVolumeKg: matches.reduce(0.0) { $0 + $1.trainingVolume },
                totalDurationMinutes: matches.reduce(0) { $0 + max(0, $1.durationSeconds) } / 60
            )
        }
    }

    private func buildMonthlyWeeklyBuckets(
        completedWorkouts: [Workout],
        referenceDate: Date
    ) -> [DailyActivityPoint] {
        guard !completedWorkouts.isEmpty,
              let monthInterval = calendar.dateInterval(of: .month, for: referenceDate) else {
            return []
        }

        var points: [DailyActivityPoint] = []
        var cursor = monthInterval.start
        var weekNumber = 1

        while cursor < monthInterval.end {
            let next = min(
                monthInterval.end,
                calendar.date(byAdding: .day, value: 7, to: cursor) ?? monthInterval.end
            )
            let matches = completedWorkouts.filter { $0.workoutDate >= cursor && $0.workoutDate < next }
            points.append(
                DailyActivityPoint(
                    date: cursor,
                    label: "W\(weekNumber)",
                    completedCount: matches.count,
                    totalVolumeKg: matches.reduce(0.0) { $0 + $1.trainingVolume },
                    totalDurationMinutes: matches.reduce(0) { $0 + max(0, $1.durationSeconds) } / 60
                )
            )
            cursor = next
            weekNumber += 1
        }
        return points
    }

    private func buildAllTimeMonthlyBuckets(completedWorkouts: [Workout]) -> [DailyActivityPoint] {
        guard !completedWorkouts.isEmpty else { return [] }

        var grouped: [Date: [Workout]] = [:]
        for workout in completedWorkouts {
            let components = calendar.dateComponents([.year, .month], from: workout.workoutDate)
            let monthStart = calendar.date(from: components) ?? calendar.startOfDay(for: workout.workoutDate)
            grouped[monthStart, default: []].append(workout)
        }

        return grouped.keys.sorted().map { monthStart in
            let matches = grouped[monthStart] ?? []
            let label = monthStart.formatted(.dateTime.month(.abbreviated).year(.twoDigits))
            return DailyActivityPoint(
                date: monthStart,
                label: label,
                completedCount: matches.count,
                totalVolumeKg: matches.reduce(0.0) { $0 + $1.trainingVolume },
                totalDurationMinutes: matches.reduce(0) { $0 + max(0, $1.durationSeconds) } / 60
            )
        }
    }
}
