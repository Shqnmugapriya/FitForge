import Foundation

/// Pure grouping and calculation engine for exercise-wise performance analytics.
enum ExerciseAnalyticsEngine {
    /// Trims, collapses repeated internal whitespace, and lowercases an exercise name for grouping.
    static func normalizeExerciseName(_ rawName: String) -> String {
        rawName
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
            .lowercased()
    }

    /// Cleans whitespace for display without mutating stored SwiftData records.
    static func cleanDisplayName(_ rawName: String) -> String {
        rawName
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
    }

    /// Groups completed workouts by normalized exercise name + muscle group.
    /// Excludes Planned and Rest Day records.
    static func buildExerciseSummaries(
        from workouts: [Workout],
        calendar: Calendar = .current
    ) -> [ExercisePerformanceSummary] {
        let completed = workouts.filter { $0.status == .completed }
        guard !completed.isEmpty else { return [] }

        var buckets: [ExerciseKey: [Workout]] = [:]
        for workout in completed {
            let normalized = normalizeExerciseName(workout.exerciseName)
            guard !normalized.isEmpty else { continue }
            let key = ExerciseKey(normalizedName: normalized, muscleGroup: workout.muscleGroup)
            buckets[key, default: []].append(workout)
        }

        return buckets.map { key, groupWorkouts in
            let sortedDescending = groupWorkouts.sorted { lhs, rhs in
                if lhs.workoutDate == rhs.workoutDate {
                    return lhs.createdAt > rhs.createdAt
                }
                return lhs.workoutDate > rhs.workoutDate
            }

            let displayName = preferredDisplayName(from: sortedDescending)
            let timesPerformed = sortedDescending.count
            let heaviestWeight = sortedDescending.map { max(0, $0.weightKg) }.max() ?? 0
            let totalSets = sortedDescending.reduce(0) { $0 + max(0, $1.sets) }
            let totalReps = sortedDescending.reduce(0) { $0 + (max(0, $1.sets) * max(0, $1.repetitions)) }
            let totalVolume = sortedDescending.reduce(0.0) { $0 + $1.trainingVolume }
            let totalDuration = sortedDescending.reduce(0) { $0 + max(0, $1.durationSeconds) }
            let longestDuration = sortedDescending.map { max(0, $0.durationSeconds) }.max() ?? 0
            let avgDuration = timesPerformed > 0 ? totalDuration / timesPerformed : 0
            let lastDate = sortedDescending.first?.workoutDate ?? Date()

            let historyPoints = buildHistoryPoints(from: sortedDescending, calendar: calendar)

            return ExercisePerformanceSummary(
                id: "\(key.muscleGroup.rawValue)|\(key.normalizedName)",
                key: key,
                displayName: displayName,
                muscleGroup: key.muscleGroup,
                isCardio: key.muscleGroup == .cardio,
                timesPerformed: timesPerformed,
                heaviestWeightKg: heaviestWeight,
                totalSets: totalSets,
                totalRepetitions: totalReps,
                totalVolumeKg: totalVolume,
                totalDurationSeconds: totalDuration,
                averageDurationSeconds: avgDuration,
                longestDurationSeconds: longestDuration,
                lastPerformedDate: lastDate,
                workouts: sortedDescending,
                historyPoints: historyPoints
            )
        }
        .sorted { lhs, rhs in
            if lhs.timesPerformed != rhs.timesPerformed {
                return lhs.timesPerformed > rhs.timesPerformed
            }
            if lhs.totalVolumeKg != rhs.totalVolumeKg {
                return lhs.totalVolumeKg > rhs.totalVolumeKg
            }
            if lhs.lastPerformedDate != rhs.lastPerformedDate {
                return lhs.lastPerformedDate > rhs.lastPerformedDate
            }
            return lhs.displayName.localizedCaseInsensitiveCompare(rhs.displayName) == .orderedAscending
        }
    }

    static func improvementSummary(
        from historyPoints: [ExerciseHistoryPoint],
        metric: ExerciseChartMetric,
        unit: WeightDisplayUnit
    ) -> ExerciseImprovementSummary? {
        guard let first = historyPoints.first,
              let latest = historyPoints.last else {
            return nil
        }

        let firstValue = first.value(for: metric, unit: unit)
        let latestValue = latest.value(for: metric, unit: unit)
        let absolute = latestValue - firstValue

        let percentage: Double?
        if historyPoints.count >= 2 && firstValue > 0 {
            percentage = (absolute / firstValue) * 100.0
        } else {
            percentage = nil
        }

        return ExerciseImprovementSummary(
            firstDate: first.date,
            latestDate: latest.date,
            firstValue: firstValue,
            latestValue: latestValue,
            absoluteChange: absolute,
            percentageChange: percentage,
            metric: metric,
            observationCount: historyPoints.count
        )
    }

    private static func preferredDisplayName(from workoutsDescending: [Workout]) -> String {
        var counts: [String: Int] = [:]
        for workout in workoutsDescending {
            let cleaned = cleanDisplayName(workout.exerciseName)
            counts[cleaned, default: 0] += 1
        }
        // Prefer most frequent variant, breaking ties with the most recent workout's casing.
        for workout in workoutsDescending {
            let candidate = cleanDisplayName(workout.exerciseName)
            let maxCount = counts.values.max() ?? 0
            if counts[candidate] == maxCount {
                return candidate
            }
        }
        return cleanDisplayName(workoutsDescending.first?.exerciseName ?? "")
    }

    /// Aggregates completed exercise sessions chronologically by calendar day (max recorded weight per date).
    private static func buildHistoryPoints(
        from workouts: [Workout],
        calendar: Calendar
    ) -> [ExerciseHistoryPoint] {
        var byDay: [Date: [Workout]] = [:]
        for workout in workouts {
            let dayStart = calendar.startOfDay(for: workout.workoutDate)
            byDay[dayStart, default: []].append(workout)
        }

        return byDay.keys.sorted().map { dayStart in
            let dayWorkouts = byDay[dayStart] ?? []
            let maxWeight = dayWorkouts.map { max(0, $0.weightKg) }.max() ?? 0
            let totalVolume = dayWorkouts.reduce(0.0) { $0 + $1.trainingVolume }
            let totalReps = dayWorkouts.reduce(0) { $0 + (max(0, $1.sets) * max(0, $1.repetitions)) }
            let totalDuration = dayWorkouts.reduce(0) { $0 + max(0, $1.durationSeconds) }
            let label = dayStart.formatted(.dateTime.month(.abbreviated).day())

            return ExerciseHistoryPoint(
                date: dayStart,
                label: label,
                maxWeightKg: maxWeight,
                totalVolumeKg: totalVolume,
                totalRepetitions: totalReps,
                totalDurationSeconds: totalDuration
            )
        }
    }
}

/// ViewModel managing search, muscle group filter, and sorting on the Exercise Breakdown screen.
@MainActor
final class ExerciseAnalyticsViewModel: ObservableObject {
    @Published var searchText: String = ""
    @Published var selectedMuscleGroup: MuscleGroup? = nil
    @Published var sortOption: ExerciseSortOption = .mostPerformed

    var hasActiveFilters: Bool {
        !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
        selectedMuscleGroup != nil ||
        sortOption != .mostPerformed
    }

    func filteredExercises(from summaries: [ExercisePerformanceSummary]) -> [ExercisePerformanceSummary] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        let filtered = summaries.filter { item in
            if !query.isEmpty {
                let matchesName = item.displayName.lowercased().contains(query)
                let matchesGroup = item.muscleGroup.displayName.lowercased().contains(query)
                guard matchesName || matchesGroup else { return false }
            }
            if let selectedMuscleGroup, item.muscleGroup != selectedMuscleGroup {
                return false
            }
            return true
        }

        return filtered.sorted { lhs, rhs in
            switch sortOption {
            case .mostPerformed:
                if lhs.timesPerformed != rhs.timesPerformed {
                    return lhs.timesPerformed > rhs.timesPerformed
                }
                return lhs.totalVolumeKg > rhs.totalVolumeKg
            case .highestVolume:
                if lhs.totalVolumeKg != rhs.totalVolumeKg {
                    return lhs.totalVolumeKg > rhs.totalVolumeKg
                }
                return lhs.timesPerformed > rhs.timesPerformed
            case .alphabetical:
                let cmp = lhs.displayName.localizedCaseInsensitiveCompare(rhs.displayName)
                if cmp != .orderedSame {
                    return cmp == .orderedAscending
                }
                return lhs.muscleGroup.rawValue < rhs.muscleGroup.rawValue
            case .mostRecent:
                if lhs.lastPerformedDate != rhs.lastPerformedDate {
                    return lhs.lastPerformedDate > rhs.lastPerformedDate
                }
                return lhs.timesPerformed > rhs.timesPerformed
            }
        }
    }

    func clearFilters() {
        searchText = ""
        selectedMuscleGroup = nil
        sortOption = .mostPerformed
    }
}
