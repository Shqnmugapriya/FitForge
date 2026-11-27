import Foundation

/// ViewModel coordinating workout detail actions: status changes, completion, editing, and confirmed deletion.
@MainActor
final class WorkoutDetailViewModel: ObservableObject {
    @Published var showingEditSheet: Bool = false
    @Published var showingDeleteConfirmation: Bool = false
    @Published var errorMessage: String?

    let workout: Workout
    private let repository: WorkoutRepositoryProtocol
    private let hapticService: HapticServicing

    init(
        workout: Workout,
        repository: WorkoutRepositoryProtocol,
        hapticService: HapticServicing? = nil
    ) {
        self.workout = workout
        self.repository = repository
        self.hapticService = hapticService ?? HapticService.shared
    }

    func markAsCompleted() {
        updateStatus(.completed)
    }

    func updateStatus(_ status: WorkoutStatus) {
        errorMessage = nil
        do {
            try repository.updateStatus(for: workout, to: status)
            hapticService.notification(.success)
        } catch {
            errorMessage = error.localizedDescription
            hapticService.notification(.error)
        }
    }

    func deleteWorkout() -> Bool {
        errorMessage = nil
        do {
            try repository.deleteWorkout(workout)
            hapticService.notification(.success)
            return true
        } catch {
            errorMessage = error.localizedDescription
            hapticService.notification(.error)
            return false
        }
    }
}
