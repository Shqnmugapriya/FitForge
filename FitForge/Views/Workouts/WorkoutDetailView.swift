import SwiftData
import SwiftUI

/// Full workout inspection screen supporting editing, status transitions, and confirmed deletion.
struct WorkoutDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @StateObject private var viewModel: WorkoutDetailViewModel
    let weightUnit: WeightDisplayUnit

    init(
        workout: Workout,
        repository: WorkoutRepositoryProtocol,
        weightUnit: WeightDisplayUnit = .kilograms
    ) {
        _viewModel = StateObject(
            wrappedValue: WorkoutDetailViewModel(workout: workout, repository: repository)
        )
        self.weightUnit = weightUnit
    }

    private var workout: Workout { viewModel.workout }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                headerCard

                if let error = viewModel.errorMessage {
                    Text(error)
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(Theme.errorStatus)
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: Theme.cornerRadiusSmall)
                                .fill(Theme.errorStatus.opacity(0.14))
                        )
                }

                if workout.status != .restDay {
                    metricsGrid
                }

                notesCard

                actionsSection
            }
            .padding(Theme.screenPadding)
        }
        .royalScreenBackground()
        .navigationTitle("Workout Details")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Edit") {
                    viewModel.showingEditSheet = true
                }
                .foregroundStyle(Theme.metallicGold)
            }
        }
        .sheet(isPresented: $viewModel.showingEditSheet) {
            WorkoutFormView(
                viewModel: WorkoutFormViewModel(
                    existingWorkout: workout,
                    repository: WorkoutRepository(modelContext: modelContext)
                )
            )
        }
        .confirmationDialog(
            "Delete Workout?",
            isPresented: $viewModel.showingDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button("Delete Workout", role: .destructive) {
                if viewModel.deleteWorkout() {
                    dismiss()
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This permanently removes \"\(workout.exerciseName)\" from your logbook.")
        }
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(workout.muscleGroup.accentColor.opacity(0.18))
                        .frame(width: 56, height: 56)
                    Image(systemName: workout.muscleGroup.symbolName)
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(workout.muscleGroup.accentColor)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text(workout.exerciseName)
                        .font(.title3.weight(.bold))
                        .foregroundStyle(Theme.primaryText)

                    HStack(spacing: 8) {
                        Text(workout.muscleGroup.displayName)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.metallicGold)

                        StatusBadgeView(status: workout.status)
                    }
                }
            }

            Divider()
                .overlay(Theme.titaniumBorderColor)

            HStack {
                Label(DateUtilities.formattedDate(workout.workoutDate), systemImage: "calendar")
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
                Spacer()
                Text(workout.workoutDate.formatted(date: .omitted, time: .shortened))
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
            }
        }
        .padding(Theme.cardPadding)
        .royalCard(highlighted: true)
    }

    private var metricsGrid: some View {
        LazyVGrid(
            columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)],
            spacing: 12
        ) {
            StatCardView(
                title: "Sets",
                value: "\(workout.sets)",
                systemImage: "square.stack.3d.up.fill",
                accentColor: Theme.metallicGold
            )

            StatCardView(
                title: "Repetitions",
                value: "\(workout.repetitions)",
                systemImage: "repeat",
                accentColor: Theme.titaniumSilver
            )

            StatCardView(
                title: "Weight",
                value: workout.weightKg > 0
                    ? NumberFormatting.formatWeight(workout.weightKg, unit: weightUnit)
                    : "Bodyweight",
                systemImage: "scalemass.fill",
                accentColor: Theme.metallicGold
            )

            StatCardView(
                title: "Duration",
                value: workout.durationSeconds > 0
                    ? NumberFormatting.formatDuration(seconds: workout.durationSeconds)
                    : "—",
                systemImage: "timer",
                accentColor: Theme.titaniumSilver
            )

            StatCardView(
                title: "Training Volume",
                value: workout.trainingVolume > 0
                    ? NumberFormatting.formatVolume(workout.trainingVolume, unit: weightUnit)
                    : "—",
                subtitle: workout.trainingVolume > 0 ? "Sets × Reps × Weight" : nil,
                systemImage: "chart.bar.fill",
                accentColor: Theme.completedStatus,
                highlighted: workout.trainingVolume > 0
            )
        }
    }

    private var notesCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Personal Notes", systemImage: "note.text")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.metallicGold)

            Text(workout.notes.isEmpty ? "No personal notes recorded for this session." : workout.notes)
                .font(.body)
                .foregroundStyle(workout.notes.isEmpty ? Theme.secondaryText : Theme.primaryText)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(Theme.cardPadding)
        .royalCard()
    }

    private var actionsSection: some View {
        VStack(spacing: 12) {
            if workout.status == .planned {
                PrimaryButton(title: "Mark as Completed", systemImage: "checkmark.circle.fill") {
                    viewModel.markAsCompleted()
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Update Status")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.secondaryText)

                Picker("Status", selection: Binding(
                    get: { workout.status },
                    set: { newStatus in
                        viewModel.updateStatus(newStatus)
                    }
                )) {
                    ForEach(WorkoutStatus.allCases) { status in
                        Text(status.displayName).tag(status)
                    }
                }
                .pickerStyle(.segmented)
            }
            .padding(Theme.cardPadding)
            .royalCard()

            SecondaryTitaniumButton(
                title: "Edit Workout",
                systemImage: "pencil"
            ) {
                viewModel.showingEditSheet = true
            }

            SecondaryTitaniumButton(
                title: "Delete Workout",
                systemImage: "trash.fill",
                isDestructive: true
            ) {
                viewModel.showingDeleteConfirmation = true
            }
        }
    }
}
