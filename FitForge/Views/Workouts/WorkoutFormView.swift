import SwiftUI

/// Reusable Add / Edit Workout sheet backed by WorkoutFormViewModel and SwiftData.
struct WorkoutFormView: View {
    @StateObject private var viewModel: WorkoutFormViewModel
    @Environment(\.dismiss) private var dismiss

    init(viewModel: WorkoutFormViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        NavigationStack {
            Form {
                if let errorMessage = viewModel.errorMessage {
                    Section {
                        HStack(spacing: 10) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(Theme.errorStatus)
                            Text(errorMessage)
                                .font(.footnote.weight(.medium))
                                .foregroundStyle(Theme.errorStatus)
                        }
                    }
                    .listRowBackground(Theme.errorStatus.opacity(0.12))
                }

                Section {
                    Picker("Status", selection: $viewModel.status) {
                        ForEach(WorkoutStatus.allCases) { status in
                            Label(status.displayName, systemImage: status.symbolName)
                                .tag(status)
                        }
                    }
                    .pickerStyle(.segmented)
                    .listRowBackground(Theme.cardBackground)

                    if !viewModel.isRestDay {
                        TextField("Exercise Name (e.g. Bench Press)", text: $viewModel.exerciseName)
                            .textInputAutocapitalization(.words)
                            .foregroundStyle(Theme.primaryText)
                            .listRowBackground(Theme.cardBackground)

                        Picker("Muscle Group", selection: $viewModel.muscleGroup) {
                            ForEach(MuscleGroup.allCases) { group in
                                Label(group.displayName, systemImage: group.symbolName)
                                    .tag(group)
                            }
                        }
                        .listRowBackground(Theme.cardBackground)
                    } else {
                        TextField("Recovery Title (optional)", text: $viewModel.exerciseName)
                            .textInputAutocapitalization(.words)
                            .foregroundStyle(Theme.primaryText)
                            .listRowBackground(Theme.cardBackground)
                    }

                    DatePicker("Workout Date", selection: $viewModel.workoutDate, displayedComponents: [.date, .hourAndMinute])
                        .tint(Theme.metallicGold)
                        .listRowBackground(Theme.cardBackground)
                } header: {
                    Text("Session Overview")
                        .foregroundStyle(Theme.metallicGold)
                }

                if !viewModel.isRestDay {
                    Section {
                        metricRow(
                            title: "Sets",
                            placeholder: "e.g. 4",
                            text: $viewModel.setsText,
                            keyboard: .numberPad
                        )

                        metricRow(
                            title: "Repetitions",
                            placeholder: "e.g. 10",
                            text: $viewModel.repetitionsText,
                            keyboard: .numberPad
                        )

                        metricRow(
                            title: "Weight (kg)",
                            placeholder: "e.g. 60.0",
                            text: $viewModel.weightKgText,
                            keyboard: .decimalPad
                        )

                        metricRow(
                            title: "Duration (minutes)",
                            placeholder: "e.g. 45",
                            text: $viewModel.durationMinutesText,
                            keyboard: .numberPad
                        )
                    } header: {
                        Text(viewModel.isCardio ? "Cardio & Duration Metrics" : "Training Metrics")
                            .foregroundStyle(Theme.metallicGold)
                    } footer: {
                        Text(
                            viewModel.isCardio
                                ? "Duration is recommended for cardio workouts; sets & reps are optional for intervals."
                                : "Enter sets & repetitions for strength exercises, or duration in minutes."
                        )
                        .foregroundStyle(Theme.secondaryText)
                    }
                } else {
                    Section {
                        HStack(spacing: 12) {
                            Image(systemName: "moon.zzz.fill")
                                .foregroundStyle(Theme.titaniumSilver)
                            Text("Rest Day entries log recovery without requiring sets, reps, or weight.")
                                .font(.footnote)
                                .foregroundStyle(Theme.secondaryText)
                        }
                    }
                    .listRowBackground(Theme.cardBackground)
                }

                Section {
                    TextField("Personal notes, cues, or how you felt...", text: $viewModel.notes, axis: .vertical)
                        .lineLimit(3...6)
                        .foregroundStyle(Theme.primaryText)
                        .listRowBackground(Theme.cardBackground)
                } header: {
                    Text("Personal Notes")
                        .foregroundStyle(Theme.metallicGold)
                }
            }
            .scrollContentBackground(.hidden)
            .royalScreenBackground()
            .navigationTitle(viewModel.isEditing ? "Edit Workout" : "Add Workout")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .foregroundStyle(Theme.titaniumSilver)
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(viewModel.isEditing ? "Update" : "Save") {
                        if viewModel.save() {
                            dismiss()
                        }
                    }
                    .fontWeight(.bold)
                    .foregroundStyle(Theme.metallicGold)
                    .disabled(viewModel.isSaving)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func metricRow(
        title: String,
        placeholder: String,
        text: Binding<String>,
        keyboard: UIKeyboardType
    ) -> some View {
        HStack {
            Text(title)
                .foregroundStyle(Theme.primaryText)
            Spacer()
            TextField(placeholder, text: text)
                .keyboardType(keyboard)
                .multilineTextAlignment(.trailing)
                .foregroundStyle(Theme.metallicGold)
                .frame(maxWidth: 140)
        }
        .listRowBackground(Theme.cardBackground)
    }
}
