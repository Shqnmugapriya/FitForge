import SwiftUI

/// Compact 3-section Add / Edit Workout sheet preserving validation, dirty-state checks, and keyboard handling.
struct WorkoutFormView: View {
    private enum Field: Hashable {
        case exerciseName
        case sets
        case repetitions
        case weight
        case duration
        case notes
    }

    @StateObject private var viewModel: WorkoutFormViewModel
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focusedField: Field?
    @State private var showDiscardConfirmation = false

    init(viewModel: WorkoutFormViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        NavigationStack {
            Form {
                if let errorMessage = viewModel.errorMessage {
                    Section {
                        HStack(spacing: Theme.Spacing.sm) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(Theme.errorStatus)
                            Text(errorMessage)
                                .font(.footnote.weight(.medium))
                                .foregroundStyle(Theme.errorStatus)
                        }
                    }
                    .listRowBackground(Theme.errorStatus.opacity(0.12))
                }

                // Section 1: Workout Information
                Section {
                    VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                        Text(viewModel.isRestDay ? "Recovery Title (Optional)" : "Exercise Name")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Theme.secondaryText)

                        TextField(
                            viewModel.isRestDay ? "e.g. Active Recovery & Stretching" : "e.g. Bench Press",
                            text: $viewModel.exerciseName
                        )
                        .focused($focusedField, equals: .exerciseName)
                        .textInputAutocapitalization(.words)
                        .submitLabel(.done)
                        .foregroundStyle(Theme.primaryText)
                    }
                    .padding(.vertical, 2)
                    .listRowBackground(Theme.cardBackground)

                    if !viewModel.isRestDay {
                        Picker("Muscle Group", selection: $viewModel.muscleGroup) {
                            ForEach(MuscleGroup.allCases) { group in
                                Label(group.displayName, systemImage: group.symbolName)
                                    .tag(group)
                            }
                        }
                        .tint(Theme.metallicGold)
                        .listRowBackground(Theme.cardBackground)
                    }

                    DatePicker(
                        "Date & Time",
                        selection: $viewModel.workoutDate,
                        displayedComponents: [.date, .hourAndMinute]
                    )
                    .tint(Theme.metallicGold)
                    .listRowBackground(Theme.cardBackground)

                    VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                        Text("Status")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Theme.secondaryText)

                        Picker("Status", selection: $viewModel.status) {
                            ForEach(WorkoutStatus.allCases) { status in
                                Text(status.displayName).tag(status)
                            }
                        }
                        .pickerStyle(.segmented)
                    }
                    .padding(.vertical, 2)
                    .listRowBackground(Theme.cardBackground)
                } header: {
                    Text("Workout Information")
                        .foregroundStyle(Theme.metallicGold)
                } footer: {
                    if viewModel.isRestDay {
                        Text("Rest Day entries log recovery without requiring sets, repetitions, or weight.")
                            .foregroundStyle(Theme.secondaryText)
                    }
                }

                // Section 2: Training Metrics
                if !viewModel.isRestDay {
                    Section {
                        metricRow(
                            title: "Sets",
                            unitLabel: "sets",
                            placeholder: "e.g. 4",
                            text: $viewModel.setsText,
                            keyboard: .numberPad,
                            field: .sets
                        )

                        metricRow(
                            title: "Repetitions",
                            unitLabel: "reps",
                            placeholder: "e.g. 10",
                            text: $viewModel.repetitionsText,
                            keyboard: .numberPad,
                            field: .repetitions
                        )

                        metricRow(
                            title: "Weight",
                            unitLabel: "kg",
                            placeholder: "e.g. 60.0",
                            text: $viewModel.weightKgText,
                            keyboard: .decimalPad,
                            field: .weight
                        )

                        metricRow(
                            title: "Duration",
                            unitLabel: "min",
                            placeholder: "e.g. 45",
                            text: $viewModel.durationMinutesText,
                            keyboard: .numberPad,
                            field: .duration
                        )
                    } header: {
                        Text(viewModel.isCardio ? "Cardio & Duration Metrics" : "Training Metrics")
                            .foregroundStyle(Theme.metallicGold)
                    } footer: {
                        Text(
                            viewModel.isCardio
                                ? "Duration is recommended for cardio; sets & reps are optional for intervals."
                                : "Enter sets & repetitions for strength training, or duration in minutes."
                        )
                        .foregroundStyle(Theme.secondaryText)
                    }
                }

                // Section 3: Notes
                Section {
                    TextField(
                        "Optional personal notes, cues, or recovery feedback...",
                        text: $viewModel.notes,
                        axis: .vertical
                    )
                    .focused($focusedField, equals: .notes)
                    .lineLimit(2...5)
                    .foregroundStyle(Theme.primaryText)
                    .listRowBackground(Theme.cardBackground)
                } header: {
                    Text("Notes")
                        .foregroundStyle(Theme.metallicGold)
                }
            }
            .scrollContentBackground(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .royalScreenBackground()
            .navigationTitle(viewModel.isEditing ? "Edit Workout" : "Add Workout")
            .navigationBarTitleDisplayMode(.inline)
            .interactiveDismissDisabled(viewModel.hasUnsavedChanges)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        focusedField = nil
                        if viewModel.hasUnsavedChanges {
                            showDiscardConfirmation = true
                        } else {
                            dismiss()
                        }
                    }
                    .foregroundStyle(Theme.titaniumSilver)
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(viewModel.isEditing ? "Update" : "Save") {
                        focusedField = nil
                        if viewModel.save() {
                            dismiss()
                        }
                    }
                    .fontWeight(.bold)
                    .foregroundStyle(Theme.metallicGold)
                    .disabled(viewModel.isSaving)
                }

                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        focusedField = nil
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(Theme.metallicGold)
                }
            }
            .confirmationDialog(
                "Discard Unsaved Changes?",
                isPresented: $showDiscardConfirmation,
                titleVisibility: .visible
            ) {
                Button("Discard Changes", role: .destructive) {
                    dismiss()
                }
                Button("Keep Editing", role: .cancel) {}
            }
        }
        .preferredColorScheme(.dark)
    }

    private func metricRow(
        title: String,
        unitLabel: String,
        placeholder: String,
        text: Binding<String>,
        keyboard: UIKeyboardType,
        field: Field
    ) -> some View {
        HStack(spacing: Theme.Spacing.sm) {
            Text(title)
                .foregroundStyle(Theme.primaryText)
            Spacer()
            TextField(placeholder, text: text)
                .focused($focusedField, equals: field)
                .keyboardType(keyboard)
                .multilineTextAlignment(.trailing)
                .monospacedDigit()
                .foregroundStyle(Theme.metallicGold)
                .frame(maxWidth: 110)
            Text(unitLabel)
                .font(.caption.weight(.medium))
                .foregroundStyle(Theme.secondaryText)
                .frame(width: 28, alignment: .leading)
        }
        .listRowBackground(Theme.cardBackground)
    }
}
