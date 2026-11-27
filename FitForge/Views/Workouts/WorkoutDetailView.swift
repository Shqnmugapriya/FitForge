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
            VStack(spacing: Theme.Spacing.lg) {
                headerCard

                if let error = viewModel.errorMessage {
                    Text(error)
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(Theme.errorStatus)
                        .padding(Theme.Spacing.md)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: Theme.cornerRadiusSmall)
                                .fill(Theme.errorStatus.opacity(0.14))
                        )
                }

                if workout.status == .restDay {
                    restDaySummaryCard
                } else {
                    metricsSection
                }

                notesCard

                actionsSection
            }
            .padding(.horizontal, Theme.screenPadding)
            .padding(.top, Theme.Spacing.sm)
            .padding(.bottom, Theme.Spacing.xxl)
        }
        .royalScreenBackground()
        .navigationTitle("Workout Details")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Edit") {
                    viewModel.showingEditSheet = true
                }
                .fontWeight(.semibold)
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
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            HStack(alignment: .top, spacing: Theme.Spacing.md) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(workout.muscleGroup.accentColor.opacity(0.18))
                        .frame(width: 48, height: 48)
                    Image(systemName: workout.muscleGroup.symbolName)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(workout.muscleGroup.accentColor)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text(workout.exerciseName)
                        .font(.title3.weight(.bold))
                        .foregroundStyle(Theme.primaryText)
                        .fixedSize(horizontal: false, vertical: true)

                    HStack(spacing: Theme.Spacing.sm) {
                        Text(workout.muscleGroup.displayName)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.metallicGold)

                        StatusBadgeView(status: workout.status)
                    }
                }
                Spacer(minLength: 0)
            }

            Divider()
                .overlay(Theme.titaniumBorderColor)

            HStack {
                Label(DateUtilities.formattedDate(workout.workoutDate), systemImage: "calendar")
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
                Spacer()
                Label(
                    workout.workoutDate.formatted(date: .omitted, time: .shortened),
                    systemImage: "clock"
                )
                .font(.footnote)
                .foregroundStyle(Theme.secondaryText)
            }
        }
        .padding(Theme.cardPadding)
        .royalCard(highlighted: true)
    }

    private var restDaySummaryCard: some View {
        HStack(spacing: Theme.Spacing.md) {
            Image(systemName: "moon.zzz.fill")
                .font(.title3)
                .foregroundStyle(Theme.titaniumSilver)
            VStack(alignment: .leading, spacing: 2) {
                Text("Recovery & Rest Session")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.primaryText)
                Text("Excluded from completed workout totals and training volume.")
                    .font(.caption)
                    .foregroundStyle(Theme.secondaryText)
            }
            Spacer(minLength: 0)
        }
        .padding(Theme.cardPadding)
        .royalCard(cornerRadius: Theme.cornerRadiusMedium)
    }

    private var metricsSection: some View {
        VStack(spacing: Theme.Spacing.md) {
            LazyVGrid(
                columns: [GridItem(.flexible(), spacing: Theme.Spacing.md), GridItem(.flexible(), spacing: Theme.Spacing.md)],
                spacing: Theme.Spacing.md
            ) {
                StatCardView(
                    title: "Sets",
                    value: "\(workout.sets)",
                    systemImage: "square.stack.3d.up.fill",
                    accentColor: Theme.metallicGold,
                    isCompact: true
                )

                StatCardView(
                    title: "Repetitions",
                    value: "\(workout.repetitions)",
                    systemImage: "repeat",
                    accentColor: Theme.titaniumSilver,
                    isCompact: true
                )

                StatCardView(
                    title: "Weight",
                    value: workout.weightKg > 0
                        ? NumberFormatting.formatWeight(workout.weightKg, unit: weightUnit)
                        : "Bodyweight",
                    systemImage: "scalemass.fill",
                    accentColor: Theme.metallicGold,
                    isCompact: true
                )

                StatCardView(
                    title: "Duration",
                    value: workout.durationSeconds > 0
                        ? NumberFormatting.formatDuration(seconds: workout.durationSeconds)
                        : "—",
                    systemImage: "timer",
                    accentColor: Theme.titaniumSilver,
                    isCompact: true
                )
            }

            fullWidthVolumeCard
        }
    }

    private var fullWidthVolumeCard: some View {
        let isPlanned = workout.status == .planned
        let volumeAccent = isPlanned ? Theme.plannedStatus : Theme.completedStatus
        let titleLabel = isPlanned ? "Planned Training Volume" : "Completed Training Volume"

        return HStack(spacing: Theme.Spacing.md) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(volumeAccent.opacity(0.16))
                    .frame(width: 40, height: 40)
                Image(systemName: "chart.bar.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(volumeAccent)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(titleLabel)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Theme.secondaryText)
                Text(
                    workout.trainingVolume > 0
                        ? NumberFormatting.formatVolume(workout.trainingVolume, unit: weightUnit)
                        : "—"
                )
                .font(.title3.weight(.bold))
                .foregroundStyle(Theme.primaryText)
            }

            Spacer()

            if workout.trainingVolume > 0 {
                Text("\(workout.sets) × \(workout.repetitions) × \(NumberFormatting.formatWeight(workout.weightKg, unit: weightUnit))")
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(Theme.secondaryText)
                    .multilineTextAlignment(.trailing)
            }
        }
        .padding(Theme.cardPadding)
        .royalCard(cornerRadius: Theme.cornerRadiusMedium, highlighted: workout.trainingVolume > 0)
        .accessibilityElement(children: .combine)
    }

    private var notesCard: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Label("Personal Notes", systemImage: "note.text")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.metallicGold)

            Text(workout.notes.isEmpty ? "No notes added for this session." : workout.notes)
                .font(.subheadline)
                .foregroundStyle(workout.notes.isEmpty ? Theme.secondaryText : Theme.primaryText)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(Theme.cardPadding)
        .royalCard(cornerRadius: Theme.cornerRadiusMedium)
    }

    private var actionsSection: some View {
        VStack(spacing: Theme.Spacing.md) {
            if workout.status == .planned {
                PrimaryButton(title: "Mark as Completed", systemImage: "checkmark.circle.fill") {
                    viewModel.markAsCompleted()
                }
            }

            VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                Text("Workout Status")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.secondaryText)

                Picker("Workout Status", selection: Binding(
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
            .royalCard(cornerRadius: Theme.cornerRadiusMedium)

            Divider()
                .overlay(Theme.titaniumBorderColor)
                .padding(.vertical, Theme.Spacing.xs)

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
