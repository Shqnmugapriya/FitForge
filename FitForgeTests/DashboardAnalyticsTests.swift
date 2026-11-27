import SwiftData
import XCTest
@testable import FitForge

@MainActor
final class DashboardAnalyticsTests: XCTestCase {
    func testEmptyDatabaseStatisticsAndAnalytics() {
        let dashboardVM = DashboardViewModel()
        let stats = dashboardVM.computeStatistics(from: [], weeklyGoalTarget: 4)

        XCTAssertEqual(stats.totalCompletedWorkouts, 0)
        XCTAssertEqual(stats.weeklyActiveDays, 0)
        XCTAssertNil(stats.favoriteMuscleGroup)
        XCTAssertEqual(stats.currentStreak, 0)
        XCTAssertEqual(stats.totalTrainingVolumeKg, 0)

        let progressVM = ProgressViewModel()
        let analytics = progressVM.computeAnalytics(from: [], weeklyGoalTarget: 4)
        XCTAssertEqual(analytics.completedCount, 0)
        XCTAssertEqual(analytics.longestStreak, 0)
        XCTAssertTrue(analytics.muscleDistribution.isEmpty)
    }

    func testStatisticsExcludePlannedAndRestDayAndComputeStreaks() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.firstWeekday = 2 // Monday
        let reference = calendar.date(from: DateComponents(year: 2026, month: 11, day: 25, hour: 12))! // Wednesday
        let dayMinus1 = calendar.date(byAdding: .day, value: -1, to: reference)! // Tuesday
        let dayMinus2 = calendar.date(byAdding: .day, value: -2, to: reference)! // Monday

        let workouts = [
            Workout(
                exerciseName: "Bench Press",
                muscleGroup: .chest,
                sets: 4,
                repetitions: 10,
                weightKg: 80,
                durationSeconds: 1800,
                workoutDate: reference,
                status: .completed
            ),
            Workout(
                exerciseName: "Incline Press",
                muscleGroup: .chest,
                sets: 3,
                repetitions: 10,
                weightKg: 60,
                durationSeconds: 1200,
                workoutDate: reference, // same day as Bench Press
                status: .completed
            ),
            Workout(
                exerciseName: "Pull-Ups",
                muscleGroup: .back,
                sets: 4,
                repetitions: 8,
                weightKg: 20,
                durationSeconds: 1500,
                workoutDate: dayMinus1,
                status: .completed
            ),
            Workout(
                exerciseName: "Squats",
                muscleGroup: .legs,
                sets: 3,
                repetitions: 8,
                weightKg: 100,
                durationSeconds: 1800,
                workoutDate: dayMinus2,
                status: .completed
            ),
            // Must be excluded from completed totals & streaks
            Workout(
                exerciseName: "Future Arms",
                muscleGroup: .arms,
                sets: 5,
                repetitions: 12,
                weightKg: 40,
                durationSeconds: 2400,
                workoutDate: calendar.date(byAdding: .day, value: 1, to: reference)!,
                status: .planned
            ),
            Workout(
                exerciseName: "Sunday Rest",
                muscleGroup: .fullBody,
                sets: 0,
                repetitions: 0,
                weightKg: 0,
                durationSeconds: 0,
                workoutDate: calendar.date(byAdding: .day, value: -3, to: reference)!,
                status: .restDay
            )
        ]

        let dashboardVM = DashboardViewModel(calendar: calendar)
        let stats = dashboardVM.computeStatistics(from: workouts, weeklyGoalTarget: 4, referenceDate: reference)

        XCTAssertEqual(stats.totalCompletedWorkouts, 4)
        XCTAssertEqual(stats.weeklyActiveDays, 3) // 2 completed on Wednesday count as 1 active day + Tue + Mon
        XCTAssertEqual(stats.favoriteMuscleGroup, .chest)
        XCTAssertEqual(stats.currentStreak, 3)
        XCTAssertEqual(stats.totalSetsCompleted, 14)
        XCTAssertEqual(stats.totalDurationSeconds, 6300)
        // Volume: (4*10*80=3200) + (3*10*60=1800) + (4*8*20=640) + (3*8*100=2400) = 8040
        XCTAssertEqual(stats.totalTrainingVolumeKg, 8040, accuracy: 0.001)
        XCTAssertEqual(stats.weeklyGoalProgress, 0.75, accuracy: 0.001)

        // Progress analytics
        let progressVM = ProgressViewModel(calendar: calendar)
        progressVM.selectedRange = .week
        let weekAnalytics = progressVM.computeAnalytics(from: workouts, weeklyGoalTarget: 4, referenceDate: reference)
        XCTAssertEqual(weekAnalytics.completedCount, 4)
        XCTAssertEqual(weekAnalytics.longestStreak, 3)
        XCTAssertEqual(weekAnalytics.muscleDistribution.first?.muscleGroup, .chest)

        progressVM.selectedRange = .month
        let monthAnalytics = progressVM.computeAnalytics(from: workouts, weeklyGoalTarget: 4, referenceDate: reference)
        XCTAssertEqual(monthAnalytics.completedCount, 4)

        progressVM.selectedRange = .allTime
        let allTimeAnalytics = progressVM.computeAnalytics(from: workouts, weeklyGoalTarget: 4, referenceDate: reference)
        XCTAssertEqual(allTimeAnalytics.completedCount, 4)

        // V1.2 Dashboard Today's Planned Workouts & WorkoutListViewModel Date Grouping
        let plannedToday = Workout(
            exerciseName: "Evening Mobility",
            muscleGroup: .core,
            sets: 3,
            repetitions: 12,
            weightKg: 0,
            durationSeconds: 900,
            workoutDate: reference,
            status: .planned
        )
        let todaysPlanned = dashboardVM.todaysPlannedWorkouts(
            from: workouts + [plannedToday],
            referenceDate: reference
        )
        XCTAssertEqual(todaysPlanned.map(\.exerciseName), ["Evening Mobility"])

        let listVM = WorkoutListViewModel()
        let sections = listVM.groupedWorkouts(from: workouts + [plannedToday], calendar: calendar)
        XCTAssertFalse(sections.isEmpty)
        XCTAssertEqual(sections.map(\.workouts.count).reduce(0, +), workouts.count + 1)
    }
}
