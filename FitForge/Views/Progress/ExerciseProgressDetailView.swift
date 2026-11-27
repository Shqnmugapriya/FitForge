import Charts
import SwiftData
import SwiftUI

/// Individual exercise analytics detail screen supporting strength and cardio progression.
struct ExerciseProgressDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Workout.workoutDate, order: .reverse) private var workouts: [Workout]

    let exerciseKey: ExerciseKey
    let range: AnalyticsTimeRange
    @ObservedObject var settingsViewModel: SettingsViewModel

    @State private var selectedMetric: ExerciseChartMetric
    @State private var selectedPointLabel: String?

    init(
        exerciseKey: ExerciseKey,
        range: AnalyticsTimeRange,
        settingsViewModel: SettingsViewModel
    ) {
        self.exerciseKey = exerciseKey
        self.range = range
        self.settingsViewModel = settingsViewModel
        _selectedMetric = State(initialValue: exerciseKey.muscleGroup == .cardio ? .duration : .weight)
    }

    private var summary: ExercisePerformanceSummary? {
        let completed = workouts.filter { $0.status == .completed }
        let inRange = ProgressViewModel.filterCompletedWorkouts(
            completed,
            range: range,
            referenceDate: Date()
        )
        return ExerciseAnalyticsEngine
            .buildExerciseSummaries(from: inRange)
            .first { $0.key == exerciseKey }
    }

    private var availableMetrics: [ExerciseChartMetric] {
        exerciseKey.muscleGroup == .cardio
            ? [.duration]
            : ExerciseChartMetric.allCases
    }

    var body: some View {
        ScrollView {
            if let summary {
                VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                    headerCard(summary)
                    performanceSummaryGrid(summary)
                    performanceChartCard(summary)
                    improvementCard(summary)
                    exerciseHistorySection(summary)
                }
                .padding(.horizontal, Theme.screenPadding)
                .padding(.top, Theme.Spacing.sm)
                .padding(.bottom, Theme.Spacing.xl)
            } else {
                EmptyStateView(
                    systemImage: exerciseKey.muscleGroup.symbolName,
                    title: "No Completed Sessions",
                    message: "No completed workouts remain for this exercise in \(range.rawValue)."
                )
                .padding(Theme.screenPadding)
            }
        }
        .royalScreenBackground()
        .navigationTitle("Exercise Analytics")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
    }

    private func headerCard(_ summary: ExercisePerformanceSummary) -> some View {
        HStack(spacing: Theme.Spacing.md) {
            ZStack {
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(Theme.latteSurface)
                    .frame(width: 46, height: 46)
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .strokeBorder(Theme.latteBorder.opacity(0.65), lineWidth: 0.8)
                    .frame(width: 46, height: 46)
                Image(systemName: summary.muscleGroup.symbolName)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Theme.lattePrimaryText)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(summary.displayName)
                    .font(.headline.weight(.bold))
                    .foregroundStyle(Theme.primaryText)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: Theme.Spacing.sm) {
                    Text(summary.muscleGroup.displayName)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.interactiveText)
                    Text("•")
                        .font(.caption)
                        .foregroundStyle(Theme.secondaryText)
                    Text(range.rawValue)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(Theme.secondaryText)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(Theme.Spacing.md)
        .royalCard(cornerRadius: Theme.cornerRadiusMedium, highlighted: true)
    }

    @ViewBuilder
    private func performanceSummaryGrid(_ summary: ExercisePerformanceSummary) -> some View {
        let columns = [GridItem(.flexible(), spacing: Theme.Spacing.sm), GridItem(.flexible(), spacing: Theme.Spacing.sm)]

        if summary.isCardio {
            LazyVGrid(columns: columns, spacing: Theme.Spacing.sm) {
                StatCardView(
                    title: "Times Performed",
                    value: "\(summary.timesPerformed)",
                    systemImage: "checkmark.circle.fill",
                    accentColor: Theme.completedStatus,
                    isCompact: true
                )

                StatCardView(
                    title: "Total Duration",
                    value: NumberFormatting.formatDuration(seconds: summary.totalDurationSeconds),
                    systemImage: "clock.fill",
                    accentColor: Theme.interactiveText,
                    isCompact: true
                )

                StatCardView(
                    title: "Avg Duration",
                    value: NumberFormatting.formatDuration(seconds: summary.averageDurationSeconds),
                    systemImage: "gauge.medium",
                    accentColor: Theme.restDayStatus,
                    isCompact: true
                )

                StatCardView(
                    title: "Longest Session",
                    value: NumberFormatting.formatDuration(seconds: summary.longestDurationSeconds),
                    systemImage: "trophy.fill",
                    accentColor: Theme.interactiveText,
                    isCompact: true
                )
            }
        } else {
            LazyVGrid(columns: columns, spacing: Theme.Spacing.sm) {
                StatCardView(
                    title: "Times Performed",
                    value: "\(summary.timesPerformed)",
                    systemImage: "checkmark.circle.fill",
                    accentColor: Theme.completedStatus,
                    isCompact: true
                )

                StatCardView(
                    title: "Heaviest Weight",
                    value: summary.heaviestWeightKg > 0
                        ? NumberFormatting.formatWeight(summary.heaviestWeightKg, unit: settingsViewModel.weightUnit)
                        : "Bodyweight",
                    systemImage: "scalemass.fill",
                    accentColor: Theme.restDayStatus,
                    isCompact: true
                )

                StatCardView(
                    title: "Total Sets",
                    value: "\(summary.totalSets)",
                    systemImage: "square.stack.3d.up.fill",
                    accentColor: Theme.interactiveText,
                    isCompact: true
                )

                StatCardView(
                    title: "Total Reps",
                    value: "\(summary.totalRepetitions)",
                    systemImage: "repeat",
                    accentColor: Theme.interactiveText,
                    isCompact: true
                )

                StatCardView(
                    title: "Total Volume",
                    value: summary.totalVolumeKg > 0
                        ? NumberFormatting.formatVolume(summary.totalVolumeKg, unit: settingsViewModel.weightUnit)
                        : "—",
                    systemImage: "chart.bar.fill",
                    accentColor: Theme.restDayStatus,
                    isCompact: true
                )

                StatCardView(
                    title: "Total Duration",
                    value: summary.totalDurationSeconds > 0
                        ? NumberFormatting.formatDuration(seconds: summary.totalDurationSeconds)
                        : "—",
                    systemImage: "timer",
                    accentColor: Theme.interactiveText,
                    isCompact: true
                )
            }
        }
    }

    private func performanceChartCard(_ summary: ExercisePerformanceSummary) -> some View {
        let points = summary.historyPoints
        let activeMetric = availableMetrics.contains(selectedMetric) ? selectedMetric : (availableMetrics.first ?? .duration)
        let selectedPoint = selectedPointLabel.flatMap { lbl in points.first { $0.label == lbl } }

        return VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(chartHeading(for: activeMetric))
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Theme.primaryText)
                    if activeMetric == .weight {
                        Text("Highest recorded weight per session date")
                            .font(.caption2)
                            .foregroundStyle(Theme.secondaryText)
                    }
                }
                Spacer()
                if let selectedPoint {
                    Text("\(selectedPoint.label): \(formattedMetricValue(selectedPoint, metric: activeMetric))")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(Theme.interactiveText)
                }
            }

            if availableMetrics.count > 1 {
                Picker("Metric", selection: $selectedMetric) {
                    ForEach(availableMetrics) { metric in
                        Text(metric.rawValue).tag(metric)
                    }
                }
                .pickerStyle(.segmented)
                .onChange(of: selectedMetric) { _, _ in
                    selectedPointLabel = nil
                }
            }

            if points.isEmpty {
                Text("No historical data recorded for this period.")
                    .font(.caption)
                    .foregroundStyle(Theme.secondaryText)
                    .frame(maxWidth: .infinity, minHeight: 130)
            } else {
                Chart(points) { point in
                    let yVal = point.value(for: activeMetric, unit: settingsViewModel.weightUnit)
                    if points.count > 1 {
                        LineMark(
                            x: .value("Date", point.label),
                            y: .value(activeMetric.rawValue, yVal)
                        )
                        .foregroundStyle(Theme.denimBlue)
                        .lineStyle(StrokeStyle(lineWidth: 2.2, lineCap: .round))
                    }

                    PointMark(
                        x: .value("Date", point.label),
                        y: .value(activeMetric.rawValue, yVal)
                    )
                    .symbolSize(points.count == 1 ? 90 : 48)
                    .foregroundStyle(point.label == selectedPointLabel ? Theme.latteBrown : Theme.denimBlue)
                }
                .chartXSelection(value: $selectedPointLabel)
                .chartYAxis {
                    AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { _ in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                            .foregroundStyle(Theme.borderColor)
                        AxisValueLabel()
                            .foregroundStyle(Theme.secondaryText)
                    }
                }
                .chartXAxis {
                    AxisMarks { _ in
                        AxisValueLabel()
                            .foregroundStyle(Theme.secondaryText)
                    }
                }
                .frame(height: 160)
            }
        }
        .padding(Theme.Spacing.md)
        .royalCard(cornerRadius: Theme.cornerRadiusMedium)
    }

    private func improvementCard(_ summary: ExercisePerformanceSummary) -> some View {
        let activeMetric = availableMetrics.contains(selectedMetric) ? selectedMetric : (availableMetrics.first ?? .duration)
        let improvement = ExerciseAnalyticsEngine.improvementSummary(
            from: summary.historyPoints,
            metric: activeMetric,
            unit: settingsViewModel.weightUnit
        )

        return VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
            Label("Comparison & Trend (\(activeMetric.rawValue))", systemImage: "chart.line.uptrend.xyaxis")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.interactiveText)

            if let improvement, improvement.hasComparableTrend {
                let firstStr = formattedRawValue(improvement.firstValue, metric: activeMetric)
                let latestStr = formattedRawValue(improvement.latestValue, metric: activeMetric)
                let diffStr = formattedSignedDelta(improvement.absoluteChange, metric: activeMetric)
                let pctStr = improvement.percentageChange.map { String(format: " (%+.1f%%)", $0) } ?? ""

                HStack {
                    Text("\(firstStr) → \(latestStr)")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Theme.primaryText)

                    Spacer()

                    Text("\(diffStr)\(pctStr)")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Theme.interactiveText)
                }

                Text("\(DateUtilities.shortFormattedDate(improvement.firstDate)) to \(DateUtilities.shortFormattedDate(improvement.latestDate))")
                    .font(.caption2)
                    .foregroundStyle(Theme.secondaryText)
            } else {
                Text("Additional completed sessions on separate dates are needed to show a progression trend.")
                    .font(.caption)
                    .foregroundStyle(Theme.secondaryText)
            }
        }
        .padding(Theme.Spacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .royalCard(cornerRadius: Theme.cornerRadiusMedium)
    }

    private func exerciseHistorySection(_ summary: ExercisePerformanceSummary) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("Exercise History")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(Theme.primaryText)

            VStack(spacing: Theme.Spacing.sm) {
                ForEach(summary.workouts) { workout in
                    NavigationLink {
                        WorkoutDetailView(
                            workout: workout,
                            repository: WorkoutRepository(modelContext: modelContext),
                            weightUnit: settingsViewModel.weightUnit
                        )
                    } label: {
                        historyRow(workout)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func historyRow(_ workout: Workout) -> some View {
        HStack(spacing: Theme.Spacing.md) {
            VStack(alignment: .leading, spacing: 3) {
                Text(DateUtilities.formattedDate(workout.workoutDate))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.primaryText)

                HStack(spacing: 6) {
                    if workout.sets > 0 && workout.repetitions > 0 {
                        Text("\(workout.sets) × \(workout.repetitions)")
                            .font(.caption)
                            .foregroundStyle(Theme.interactiveText)
                    }
                    if workout.weightKg > 0 {
                        Text("• \(NumberFormatting.formatWeight(workout.weightKg, unit: settingsViewModel.weightUnit))")
                            .font(.caption)
                            .foregroundStyle(Theme.primaryText)
                    }
                    if workout.durationSeconds > 0 {
                        Text("• \(NumberFormatting.formatDuration(seconds: workout.durationSeconds))")
                            .font(.caption)
                            .foregroundStyle(Theme.secondaryText)
                    }
                }
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.secondaryText.opacity(0.75))
        }
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.vertical, 10)
        .royalCard(cornerRadius: Theme.cornerRadiusMedium)
    }

    private func chartHeading(for metric: ExerciseChartMetric) -> String {
        switch metric {
        case .weight: return "Weight Progression (\(settingsViewModel.weightUnit.shortLabel))"
        case .volume: return "Volume Progression (\(settingsViewModel.weightUnit.shortLabel))"
        case .repetitions: return "Total Repetitions"
        case .duration: return "Session Duration (min)"
        }
    }

    private func formattedMetricValue(_ point: ExerciseHistoryPoint, metric: ExerciseChartMetric) -> String {
        formattedRawValue(point.value(for: metric, unit: settingsViewModel.weightUnit), metric: metric)
    }

    private func formattedRawValue(_ value: Double, metric: ExerciseChartMetric) -> String {
        switch metric {
        case .weight:
            return String(format: value.truncatingRemainder(dividingBy: 1) == 0 ? "%.0f %@" : "%.1f %@", value, settingsViewModel.weightUnit.shortLabel)
        case .volume:
            if value >= 1_000 {
                return String(format: "%.1fk %@", value / 1_000.0, settingsViewModel.weightUnit.shortLabel)
            }
            return String(format: "%.0f %@", value, settingsViewModel.weightUnit.shortLabel)
        case .repetitions:
            return "\(Int(value.rounded())) reps"
        case .duration:
            return "\(Int(value.rounded())) min"
        }
    }

    private func formattedSignedDelta(_ delta: Double, metric: ExerciseChartMetric) -> String {
        let sign = delta > 0 ? "+" : ""
        switch metric {
        case .weight, .volume:
            let formatted = delta.truncatingRemainder(dividingBy: 1) == 0
                ? String(format: "%.0f", delta)
                : String(format: "%.1f", delta)
            return "\(sign)\(formatted) \(settingsViewModel.weightUnit.shortLabel)"
        case .repetitions:
            return "\(sign)\(Int(delta.rounded())) reps"
        case .duration:
            return "\(sign)\(Int(delta.rounded())) min"
        }
    }
}
