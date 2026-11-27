import SwiftData
import SwiftUI

/// Compact workout detail screen with balanced metrics, non-redundant actions, and hidden tab bar.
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
            VStack(spacing: Theme.Spacing.md) {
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
            .padding(.bottom, Theme.Spacing.xl)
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
                .foregroundStyle(Theme.interactiveText)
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
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            HStack(alignment: .top, spacing: Theme.Spacing.md) {
                ZStack {
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(Theme.latteSurface)
                        .frame(width: 44, height: 44)
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .strokeBorder(Theme.latteBorder.opacity(0.65), lineWidth: 0.8)
                        .frame(width: 44, height: 44)
                    Image(systemName: workout.muscleGroup.symbolName)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(Theme.lattePrimaryText)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(workout.exerciseName)
                        .font(.headline.weight(.bold))
                        .foregroundStyle(Theme.primaryText)
                        .fixedSize(horizontal: false, vertical: true)

                    HStack(spacing: Theme.Spacing.sm) {
                        Text(workout.muscleGroup.displayName)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Theme.interactiveText)

                        StatusBadgeView(status: workout.status)
                    }
                }
                Spacer(minLength: 0)
            }

            Divider()
                .overlay(Theme.borderColor)

            HStack {
                Label(DateUtilities.formattedDate(workout.workoutDate), systemImage: "calendar")
                    .font(.caption)
                    .foregroundStyle(Theme.secondaryText)
                Spacer()
                Label(
                    workout.workoutDate.formatted(date: .omitted, time: .shortened),
                    systemImage: "clock"
                )
                .font(.caption)
                .foregroundStyle(Theme.secondaryText)
            }
        }
        .padding(Theme.Spacing.md)
        .royalCard(cornerRadius: Theme.cornerRadiusMedium, highlighted: true)
    }

    private var restDaySummaryCard: some View {
        HStack(spacing: Theme.Spacing.md) {
            Image(systemName: "moon.zzz.fill")
                .font(.title3)
                .foregroundStyle(Theme.restDayStatus)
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
        .padding(Theme.Spacing.md)
        .royalCard(cornerRadius: Theme.cornerRadiusMedium)
    }

    private var metricsSection: some View {
        VStack(spacing: Theme.Spacing.sm) {
            LazyVGrid(
                columns: [GridItem(.flexible(), spacing: Theme.Spacing.sm), GridItem(.flexible(), spacing: Theme.Spacing.sm)],
                spacing: Theme.Spacing.sm
            ) {
                StatCardView(
                    title: "Sets",
                    value: "\(workout.sets)",
                    systemImage: "square.stack.3d.up.fill",
                    accentColor: Theme.interactiveText,
                    isCompact: true
                )

                StatCardView(
                    title: "Repetitions",
                    value: "\(workout.repetitions)",
                    systemImage: "repeat",
                    accentColor: Theme.restDayStatus,
                    isCompact: true
                )

                StatCardView(
                    title: "Weight",
                    value: workout.weightKg > 0
                        ? NumberFormatting.formatWeight(workout.weightKg, unit: weightUnit)
                        : "Bodyweight",
                    systemImage: "scalemass.fill",
                    accentColor: Theme.restDayStatus,
                    isCompact: true
                )

                StatCardView(
                    title: "Duration",
                    value: workout.durationSeconds > 0
                        ? NumberFormatting.formatDuration(seconds: workout.durationSeconds)
                        : "—",
                    systemImage: "timer",
                    accentColor: Theme.interactiveText,
                    isCompact: true
                )
            }

            fullWidthVolumeCard
        }
    }

    private var fullWidthVolumeCard: some View {
        let isPlanned = workout.status == .planned
        let volumeAccent = isPlanned ? Theme.plannedStatus : Theme.completedStatus
        let titleLabel = isPlanned ? "Planned Training Volume" : "Training Volume"

        return HStack(spacing: Theme.Spacing.md) {
            ZStack {
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(volumeAccent.opacity(0.16))
                    .frame(width: 34, height: 34)
                Image(systemName: "chart.bar.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(volumeAccent)
            }

            VStack(alignment: .leading, spacing: 1) {
                Text(titleLabel)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Theme.secondaryText)
                Text(
                    workout.trainingVolume > 0
                        ? NumberFormatting.formatVolume(workout.trainingVolume, unit: weightUnit)
                        : "—"
                )
                .font(.headline.weight(.bold))
                .foregroundStyle(Theme.primaryText)
            }

            Spacer()

            if workout.trainingVolume > 0 {
                Text("\(workout.sets)×\(workout.repetitions) × \(NumberFormatting.formatWeight(workout.weightKg, unit: weightUnit))")
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(Theme.secondaryText)
            }
        }
        .padding(Theme.Spacing.md)
        .royalCard(cornerRadius: Theme.cornerRadiusMedium, highlighted: workout.trainingVolume > 0)
        .accessibilityElement(children: .combine)
    }

    private var notesCard: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
            Label("Personal Notes", systemImage: "note.text")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.interactiveText)

            Text(workout.notes.isEmpty ? "No notes added for this session." : workout.notes)
                .font(.subheadline)
                .foregroundStyle(workout.notes.isEmpty ? Theme.secondaryText : Theme.primaryText)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(Theme.Spacing.md)
        .royalCard(cornerRadius: Theme.cornerRadiusMedium)
    }

    private var actionsSection: some View {
        VStack(spacing: Theme.Spacing.md) {
            if workout.status == .planned {
                PrimaryButton(title: "Mark as Completed", systemImage: "checkmark.circle.fill") {
                    viewModel.markAsCompleted()
                }
            }

            HStack {
                Label("Status", systemImage: workout.status.symbolName)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Theme.primaryText)

                Spacer()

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
                .pickerStyle(.menu)
                .tint(Theme.interactiveText)
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.vertical, Theme.Spacing.sm)
            .royalCard(cornerRadius: Theme.cornerRadiusMedium)

            Divider()
                .overlay(Theme.borderColor)
                .padding(.top, Theme.Spacing.xs)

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
