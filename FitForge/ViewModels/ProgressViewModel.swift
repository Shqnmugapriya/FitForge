import Foundation

/// Computes chart-ready analytics, streaks, and exercise breakdowns from actual SwiftData Workout records.
@MainActor
final class ProgressViewModel: ObservableObject {
    @Published var selectedRange: AnalyticsTimeRange = .week
    @Published var selectedInsightMetric: TrainingInsightMetric = .activity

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

        let currentWeekDays = DateUtilities.weekDays(containing: referenceDate, calendar: calendar)
        let weeklyActiveDays = currentWeekDays.filter { day in
            allCompleted.contains { calendar.isDate($0.workoutDate, inSameDayAs: day) }
        }.count

        let rangeCompleted = Self.filterCompletedWorkouts(
            allCompleted,
            range: selectedRange,
            referenceDate: referenceDate,
            calendar: calendar
        )

        let totalVolume = rangeCompleted.reduce(0.0) { $0 + $1.trainingVolume }
        let totalDuration = rangeCompleted.reduce(0) { $0 + max(0, $1.durationSeconds) }
        let distribution = DashboardViewModel.buildMuscleGroupSummaries(from: rangeCompleted)
        let exercises = ExerciseAnalyticsEngine.buildExerciseSummaries(
            from: rangeCompleted,
            calendar: calendar
        )

        let points: [DailyActivityPoint]
        switch selectedRange {
        case .week:
            points = buildDailyPoints(
                for: currentWeekDays,
                completedWorkouts: rangeCompleted,
                referenceDate: referenceDate
            )
        case .month:
            points = buildMonthlyWeeklyBuckets(
                completedWorkouts: rangeCompleted,
                referenceDate: referenceDate
            )
        case .allTime:
            points = buildAllTimeMonthlyBuckets(completedWorkouts: rangeCompleted)
        }

        let rangeLabel = Self.dateRangeLabel(
            for: selectedRange,
            completedWorkouts: rangeCompleted,
            referenceDate: referenceDate,
            calendar: calendar
        )

        return ProgressAnalytics(
            range: selectedRange,
            dateRangeLabel: rangeLabel,
            completedCount: rangeCompleted.count,
            totalVolumeKg: totalVolume,
            totalDurationSeconds: totalDuration,
            currentStreak: streaks.current,
            longestStreak: streaks.longest,
            weeklyActiveDays: weeklyActiveDays,
            weeklyGoalTarget: max(1, weeklyGoalTarget),
            frequencyPoints: points,
            muscleDistribution: distribution,
            exerciseSummaries: exercises
        )
    }

    static func filterCompletedWorkouts(
        _ completed: [Workout],
        range: AnalyticsTimeRange,
        referenceDate: Date,
        calendar: Calendar = .current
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

    static func dateRangeLabel(
        for range: AnalyticsTimeRange,
        completedWorkouts: [Workout],
        referenceDate: Date,
        calendar: Calendar = .current
    ) -> String {
        switch range {
        case .week:
            let start = DateUtilities.startOfWeek(for: referenceDate, calendar: calendar)
            let todayStart = calendar.startOfDay(for: referenceDate)
            let startText = start.formatted(.dateTime.month(.abbreviated).day())
            let endText = todayStart.formatted(.dateTime.month(.abbreviated).day())
            return startText == endText ? startText : "\(startText) – \(endText)"
        case .month:
            return referenceDate.formatted(.dateTime.month(.wide).year())
        case .allTime:
            guard let first = completedWorkouts.map(\.workoutDate).min(),
                  let last = completedWorkouts.map(\.workoutDate).max() else {
                return "All Recorded Sessions"
            }
            let firstText = first.formatted(.dateTime.month(.abbreviated).year())
            let lastText = last.formatted(.dateTime.month(.abbreviated).year())
            return firstText == lastText ? firstText : "\(firstText) – \(lastText)"
        }
    }

    private func buildDailyPoints(
        for days: [Date],
        completedWorkouts: [Workout],
        referenceDate: Date
    ) -> [DailyActivityPoint] {
        let todayStart = calendar.startOfDay(for: referenceDate)
        return days.map { day in
            let dayStart = calendar.startOfDay(for: day)
            let isFuture = dayStart > todayStart
            let matches = isFuture ? [] : completedWorkouts.filter {
                calendar.isDate($0.workoutDate, inSameDayAs: dayStart)
            }
            return DailyActivityPoint(
                date: dayStart,
                label: DateUtilities.shortWeekdayLabel(dayStart),
                completedCount: matches.count,
                totalVolumeKg: matches.reduce(0.0) { $0 + $1.trainingVolume },
                totalDurationMinutes: matches.reduce(0) { $0 + max(0, $1.durationSeconds) } / 60,
                isFuture: isFuture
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

        let todayEnd = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: referenceDate)) ?? referenceDate
        var points: [DailyActivityPoint] = []
        var cursor = monthInterval.start
        var weekNumber = 1

        while cursor < monthInterval.end {
            let next = min(
                monthInterval.end,
                calendar.date(byAdding: .day, value: 7, to: cursor) ?? monthInterval.end
            )
            let isFuture = cursor >= todayEnd
            let matches = isFuture ? [] : completedWorkouts.filter {
                $0.workoutDate >= cursor && $0.workoutDate < next
            }
            points.append(
                DailyActivityPoint(
                    date: cursor,
                    label: "W\(weekNumber)",
                    completedCount: matches.count,
                    totalVolumeKg: matches.reduce(0.0) { $0 + $1.trainingVolume },
                    totalDurationMinutes: matches.reduce(0) { $0 + max(0, $1.durationSeconds) } / 60,
                    isFuture: isFuture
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
                totalDurationMinutes: matches.reduce(0) { $0 + max(0, $1.durationSeconds) } / 60,
                isFuture: false
            )
        }
    }
}
