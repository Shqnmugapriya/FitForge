import Foundation
import SwiftData

/// SwiftData persistent model representing a single workout or recovery entry.
@Model
final class Workout {
    @Attribute(.unique) var id: UUID
    var exerciseName: String
    var muscleGroupRaw: String
    var sets: Int
    var repetitions: Int
    var weightKg: Double
    var durationSeconds: Int
    var workoutDate: Date
    var statusRaw: String
    var notes: String
    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        exerciseName: String,
        muscleGroup: MuscleGroup,
        sets: Int,
        repetitions: Int,
        weightKg: Double,
        durationSeconds: Int,
        workoutDate: Date = Date(),
        status: WorkoutStatus = .completed,
        notes: String = "",
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.exerciseName = exerciseName
        self.muscleGroupRaw = muscleGroup.rawValue
        self.sets = max(0, sets)
        self.repetitions = max(0, repetitions)
        self.weightKg = weightKg.isFinite ? max(0, weightKg) : 0
        self.durationSeconds = max(0, durationSeconds)
        self.workoutDate = workoutDate
        self.statusRaw = status.rawValue
        self.notes = notes
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var muscleGroup: MuscleGroup {
        get { MuscleGroup(rawValue: muscleGroupRaw) ?? .fullBody }
        set { muscleGroupRaw = newValue.rawValue }
    }

    var status: WorkoutStatus {
        get { WorkoutStatus(rawValue: statusRaw) ?? .planned }
        set { statusRaw = newValue.rawValue }
    }

    /// Total training volume in kilograms (`sets × repetitions × weightKg`).
    /// Returns 0 for Rest Day entries or bodyweight/cardio sessions with zero external load.
    var trainingVolume: Double {
        guard status != .restDay else { return 0 }
        let safeSets = max(0, sets)
        let safeReps = max(0, repetitions)
        let safeWeight = weightKg.isFinite ? max(0, weightKg) : 0
        return Double(safeSets * safeReps) * safeWeight
    }

    var isCompleted: Bool {
        status == .completed
    }
}
