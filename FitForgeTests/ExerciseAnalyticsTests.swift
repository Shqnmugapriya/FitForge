import SwiftData
import XCTest
@testable import FitForge

@MainActor
final class ExerciseAnalyticsTests: XCTestCase {
    func testNormalizedGroupingExcludesPlannedAndRestDay() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.firstWeekday = 1
        let now = calendar.date(from: DateComponents(year: 2026, month: 11, day: 27, hour: 12))!
        let yesterday = calendar.date(byAdding: .day, value: -1, to: now)!

        let workouts = [
            Workout(
                exerciseName: "  Bench Press ",
                muscleGroup: .chest,
                sets: 3,
                repetitions: 10,
                weightKg: 70,
                durationSeconds: 1200,
                workoutDate: yesterday,
                status: .completed
            ),
            Workout(
                exerciseName: "bench   press",
                muscleGroup: .chest,
                sets: 4,
                repetitions: 8,
                weightKg: 80,
                durationSeconds: 1500,
                workoutDate: now,
                status: .completed
            ),
            Workout(
                exerciseName: "Incline Bench Press",
                muscleGroup: .chest,
                sets: 3,
                repetitions: 10,
                weightKg: 60,
                durationSeconds: 1000,
                workoutDate: now,
                status: .completed
            ),
            // Same name but different muscle group must stay separate
            Workout(
                exerciseName: "Bench Press",
                muscleGroup: .fullBody,
                sets: 3,
                repetitions: 8,
                weightKg: 50,
                durationSeconds: 900,
                workoutDate: now,
                status: .completed
            ),
            // Planned & Rest Day must be excluded
            Workout(
                exerciseName: "BENCH PRESS",
                muscleGroup: .chest,
                sets: 5,
                repetitions: 5,
                weightKg: 100,
                durationSeconds: 1800,
                workoutDate: now,
                status: .planned
            ),
            Workout(
                exerciseName: "Rest",
                muscleGroup: .fullBody,
                sets: 0,
                repetitions: 0,
                weightKg: 0,
                durationSeconds: 0,
                workoutDate: now,
                status: .restDay
            )
        ]

        let summaries = ExerciseAnalyticsEngine.buildExerciseSummaries(from: workouts, calendar: calendar)
        XCTAssertEqual(summaries.count, 3)

        let chestBench = try! XCTUnwrap(summaries.first {
            $0.key == ExerciseKey(normalizedName: "bench press", muscleGroup: .chest)
        })
        XCTAssertEqual(chestBench.timesPerformed, 2)
        XCTAssertEqual(chestBench.heaviestWeightKg, 80, accuracy: 0.001)
        XCTAssertEqual(chestBench.totalSets, 7)
        // Total reps = (3*10) + (4*8) = 62
        XCTAssertEqual(chestBench.totalRepetitions, 62)
        // Total volume = (3*10*70=2100) + (4*8*80=2560) = 4660
        XCTAssertEqual(chestBench.totalVolumeKg, 4660, accuracy: 0.001)
        XCTAssertEqual(chestBench.totalDurationSeconds, 2700)

        // Verify original Workout records are not mutated
        XCTAssertEqual(workouts[0].exerciseName, "  Bench Press ")
        XCTAssertEqual(workouts[1].exerciseName, "bench   press")
    }

    func testCardioDurationZeroWeightAndImprovementSafety() {
        let calendar = Calendar(identifier: .gregorian)
        let day1 = calendar.date(from: DateComponents(year: 2026, month: 11, day: 20, hour: 9))!
        let day2 = calendar.date(from: DateComponents(year: 2026, month: 11, day: 27, hour: 9))!

        let cardio1 = Workout(
            exerciseName: "Interval Run",
            muscleGroup: .cardio,
            sets: 0,
            repetitions: 0,
            weightKg: 0,
            durationSeconds: 1200, // 20 min
            workoutDate: day1,
            status: .completed
        )
        let cardio2 = Workout(
            exerciseName: "Interval Run",
            muscleGroup: .cardio,
            sets: 0,
            repetitions: 0,
            weightKg: 0,
            durationSeconds: 1800, // 30 min
            workoutDate: day2,
            status: .completed
        )
        let bodyweight = Workout(
            exerciseName: "Push-Ups",
            muscleGroup: .chest,
            sets: 4,
            repetitions: 15,
            weightKg: 0,
            durationSeconds: 600,
            workoutDate: day2,
            status: .completed
        )

        let summaries = ExerciseAnalyticsEngine.buildExerciseSummaries(
            from: [cardio1, cardio2, bodyweight],
            calendar: calendar
        )

        let run = try! XCTUnwrap(summaries.first { $0.displayName == "Interval Run" })
        XCTAssertTrue(run.isCardio)
        XCTAssertEqual(run.timesPerformed, 2)
        XCTAssertEqual(run.totalDurationSeconds, 3000)
        XCTAssertEqual(run.averageDurationSeconds, 1500)
        XCTAssertEqual(run.longestDurationSeconds, 1800)

        let durationImprovement = try! XCTUnwrap(
            ExerciseAnalyticsEngine.improvementSummary(
                from: run.historyPoints,
                metric: .duration,
                unit: .kilograms
            )
        )
        XCTAssertTrue(durationImprovement.hasComparableTrend)
        XCTAssertEqual(durationImprovement.firstValue, 20, accuracy: 0.001)
        XCTAssertEqual(durationImprovement.latestValue, 30, accuracy: 0.001)
        XCTAssertEqual(durationImprovement.absoluteChange, 10, accuracy: 0.001)
        XCTAssertEqual(durationImprovement.percentageChange ?? 0, 50.0, accuracy: 0.001)

        // Single-record bodyweight exercise: zero weight & no comparable trend
        let pushups = try! XCTUnwrap(summaries.first { $0.displayName == "Push-Ups" })
        XCTAssertEqual(pushups.heaviestWeightKg, 0)
        XCTAssertEqual(pushups.totalVolumeKg, 0)
        let singleTrend = ExerciseAnalyticsEngine.improvementSummary(
            from: pushups.historyPoints,
            metric: .weight,
            unit: .pounds
        )
        XCTAssertEqual(singleTrend?.hasComparableTrend, false)

        // Division-by-zero protection when firstValue == 0 across two sessions
        let zeroPoints = [
            ExerciseHistoryPoint(date: day1, label: "Nov 20", maxWeightKg: 0, totalVolumeKg: 0, totalRepetitions: 20, totalDurationSeconds: 0),
            ExerciseHistoryPoint(date: day2, label: "Nov 27", maxWeightKg: 20, totalVolumeKg: 400, totalRepetitions: 20, totalDurationSeconds: 0)
        ]
        let zeroStartTrend = ExerciseAnalyticsEngine.improvementSummary(
            from: zeroPoints,
            metric: .weight,
            unit: .pounds
        )
        XCTAssertNil(zeroStartTrend?.percentageChange)
        XCTAssertEqual(zeroStartTrend?.absoluteChange ?? 0, WeightDisplayUnit.pounds.converted(fromKilograms: 20), accuracy: 0.01)
    }

    func testRangesFutureDayExclusionMusclePercentagesAndRepositoryUpdates() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.firstWeekday = 1 // Sunday
        let wednesday = calendar.date(from: DateComponents(year: 2026, month: 11, day: 25, hour: 12))!
        let prevMonth = calendar.date(from: DateComponents(year: 2026, month: 10, day: 15, hour: 12))!

        let container = try WorkoutRepository.makeModelContainer(inMemory: true)
        let repo = WorkoutRepository(modelContext: ModelContext(container))

        let w1 = try repo.createWorkout(
            exerciseName: "Squat",
            muscleGroup: .legs,
            sets: 3,
            repetitions: 8,
            weightKg: 100,
            durationSeconds: 1800,
            workoutDate: wednesday,
            status: .completed,
            notes: ""
        )
        try repo.createWorkout(
            exerciseName: "Row",
            muscleGroup: .back,
            sets: 3,
            repetitions: 10,
            weightKg: 60,
            durationSeconds: 1200,
            workoutDate: wednesday,
            status: .completed,
            notes: ""
        )
        try repo.createWorkout(
            exerciseName: "Overhead Press",
            muscleGroup: .shoulders,
            sets: 3,
            repetitions: 8,
            weightKg: 45,
            durationSeconds: 900,
            workoutDate: prevMonth,
            status: .completed,
            notes: ""
        )

        let progressVM = ProgressViewModel(calendar: calendar)
        progressVM.selectedRange = .week
        let weekAnalytics = progressVM.computeAnalytics(
            from: try repo.fetchAllWorkouts(),
            weeklyGoalTarget: 4,
            referenceDate: wednesday
        )
        // Week has Sun..Sat, reference is Wednesday -> Thu/Fri/Sat must be marked isFuture and excluded from chartPoints
        XCTAssertEqual(weekAnalytics.frequencyPoints.count, 7)
        XCTAssertEqual(weekAnalytics.chartPoints.count, 4) // Sun, Mon, Tue, Wed
        XCTAssertEqual(weekAnalytics.completedCount, 2)
        XCTAssertEqual(weekAnalytics.muscleDistribution.count, 2)
        XCTAssertEqual(weekAnalytics.muscleDistribution[0].percentage(of: weekAnalytics.completedCount), 50.0, accuracy: 0.01)

        // All Time includes October Overhead Press
        progressVM.selectedRange = .allTime
        let allTime = progressVM.computeAnalytics(
            from: try repo.fetchAllWorkouts(),
            weeklyGoalTarget: 4,
            referenceDate: wednesday
        )
        XCTAssertEqual(allTime.completedCount, 3)
        XCTAssertEqual(allTime.exerciseSummaries.count, 3)

        // Modifying a workout updates analytics immediately upon recomputation
        try repo.updateWorkout(
            w1,
            exerciseName: "Squat",
            muscleGroup: .legs,
            sets: 4,
            repetitions: 8,
            weightKg: 120,
            durationSeconds: 2000,
            workoutDate: wednesday,
            status: .completed,
            notes: ""
        )
        let updatedAllTime = progressVM.computeAnalytics(
            from: try repo.fetchAllWorkouts(),
            weeklyGoalTarget: 4,
            referenceDate: wednesday
        )
        let squat = try! XCTUnwrap(updatedAllTime.exerciseSummaries.first { $0.displayName == "Squat" })
        XCTAssertEqual(squat.heaviestWeightKg, 120, accuracy: 0.001)
        XCTAssertEqual(squat.totalVolumeKg, 3840, accuracy: 0.001)

        // Search, sort, and filter in ExerciseAnalyticsViewModel
        let exVM = ExerciseAnalyticsViewModel()
        exVM.sortOption = .alphabetical
        let alpha = exVM.filteredExercises(from: updatedAllTime.exerciseSummaries)
        XCTAssertEqual(alpha.map(\.displayName), ["Overhead Press", "Row", "Squat"])

        exVM.selectedMuscleGroup = .legs
        XCTAssertEqual(exVM.filteredExercises(from: updatedAllTime.exerciseSummaries).map(\.displayName), ["Squat"])
    }
}
