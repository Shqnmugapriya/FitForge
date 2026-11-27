import Foundation

/// Metric displayed inside the Dynamic Training Insights chart container.
enum TrainingInsightMetric: String, CaseIterable, Identifiable {
    case activity = "Activity"
    case volume = "Volume"
    case duration = "Duration"

    var id: String { rawValue }
}

/// Sorting options on the All Exercises Analytics screen.
enum ExerciseSortOption: String, CaseIterable, Identifiable {
    case mostPerformed = "Most Performed"
    case highestVolume = "Highest Volume"
    case alphabetical = "Alphabetical"
    case mostRecent = "Most Recently Performed"

    var id: String { rawValue }
}

/// Chart metric selector on the Individual Exercise Performance screen.
enum ExerciseChartMetric: String, CaseIterable, Identifiable {
    case weight = "Weight"
    case volume = "Volume"
    case repetitions = "Repetitions"
    case duration = "Duration"

    var id: String { rawValue }
}

/// Normalized identity key grouping case/whitespace variants within the same muscle group.
struct ExerciseKey: Hashable {
    let normalizedName: String
    let muscleGroup: MuscleGroup
}

/// Chronological daily observation for an individual exercise.
struct ExerciseHistoryPoint: Identifiable, Equatable {
    let date: Date
    let label: String
    let maxWeightKg: Double
    let totalVolumeKg: Double
    let totalRepetitions: Int
    let totalDurationSeconds: Int

    var id: Date { date }

    func value(for metric: ExerciseChartMetric, unit: WeightDisplayUnit) -> Double {
        switch metric {
        case .weight:
            return unit.converted(fromKilograms: maxWeightKg)
        case .volume:
            return unit.converted(fromKilograms: totalVolumeKg)
        case .repetitions:
            return Double(totalRepetitions)
        case .duration:
            return Double(totalDurationSeconds) / 60.0
        }
    }
}

/// First-vs-latest comparison for a selected exercise metric.
struct ExerciseImprovementSummary: Equatable {
    let firstDate: Date
    let latestDate: Date
    let firstValue: Double
    let latestValue: Double
    let absoluteChange: Double
    let percentageChange: Double?
    let metric: ExerciseChartMetric
    let observationCount: Int

    var hasComparableTrend: Bool {
        observationCount >= 2
    }
}

/// Aggregated completed-workout performance summary for a single grouped exercise.
struct ExercisePerformanceSummary: Identifiable, Equatable {
    let id: String
    let key: ExerciseKey
    let displayName: String
    let muscleGroup: MuscleGroup
    let isCardio: Bool
    let timesPerformed: Int
    let heaviestWeightKg: Double
    let totalSets: Int
    let totalRepetitions: Int
    let totalVolumeKg: Double
    let totalDurationSeconds: Int
    let averageDurationSeconds: Int
    let longestDurationSeconds: Int
    let lastPerformedDate: Date
    let workouts: [Workout]
    let historyPoints: [ExerciseHistoryPoint]
}
