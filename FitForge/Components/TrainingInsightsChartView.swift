import Charts
import SwiftUI

/// Single reusable Training Insights chart container supporting Activity, Volume, and Duration metrics.
struct TrainingInsightsChartView: View {
    let analytics: ProgressAnalytics
    @Binding var selectedMetric: TrainingInsightMetric
    let weightUnit: WeightDisplayUnit

    @State private var selectedLabel: String?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var points: [DailyActivityPoint] {
        analytics.chartPoints
    }

    private var selectedPoint: DailyActivityPoint? {
        guard let selectedLabel else { return nil }
        return points.first { $0.label == selectedLabel }
    }

    private var metricTotalText: String {
        switch selectedMetric {
        case .activity:
            return "\(analytics.completedCount) \(analytics.completedCount == 1 ? "workout" : "workouts")"
        case .volume:
            return NumberFormatting.formatVolume(analytics.totalVolumeKg, unit: weightUnit)
        case .duration:
            return NumberFormatting.formatDuration(seconds: analytics.totalDurationSeconds)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Training Insights")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Theme.primaryText)
                    Text(analytics.dateRangeLabel)
                        .font(.caption)
                        .foregroundStyle(Theme.secondaryText)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text(metricTotalText)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Theme.metallicGold)
                    if let point = selectedPoint {
                        Text("\(point.label): \(formattedPointValue(point))")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(Theme.titaniumSilver)
                    }
                }
            }

            Picker("Insight Metric", selection: $selectedMetric) {
                ForEach(TrainingInsightMetric.allCases) { metric in
                    Text(metric.rawValue).tag(metric)
                }
            }
            .pickerStyle(.segmented)
            .onChange(of: selectedMetric) { _, _ in
                selectedLabel = nil
            }

            if points.isEmpty {
                Text("No elapsed observations in this period yet.")
                    .font(.caption)
                    .foregroundStyle(Theme.secondaryText)
                    .frame(maxWidth: .infinity, minHeight: 140, alignment: .center)
            } else {
                chartContent
                    .frame(height: 168)
                    .animation(Theme.gentleAnimation(reduceMotion: reduceMotion), value: selectedMetric)
            }
        }
        .padding(Theme.Spacing.md)
        .royalCard(cornerRadius: Theme.cornerRadiusMedium)
    }

    @ViewBuilder
    private var chartContent: some View {
        switch selectedMetric {
        case .activity:
            Chart(points) { point in
                BarMark(
                    x: .value("Period", point.label),
                    y: .value("Workouts", point.completedCount)
                )
                .foregroundStyle(
                    point.label == selectedLabel
                        ? AnyShapeStyle(Theme.metallicGold)
                        : AnyShapeStyle(Theme.goldGradient)
                )
                .cornerRadius(5)
            }
            .chartXSelection(value: $selectedLabel)
            .chartYAxis {
                AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { value in
                    if let intVal = value.as(Int.self) {
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                            .foregroundStyle(Theme.titaniumBorderColor)
                        AxisValueLabel("\(intVal)")
                            .foregroundStyle(Theme.secondaryText)
                    }
                }
            }
            .chartXAxis {
                AxisMarks { _ in
                    AxisValueLabel()
                        .foregroundStyle(Theme.secondaryText)
                }
            }

        case .volume:
            Chart(points) { point in
                let converted = weightUnit.converted(fromKilograms: point.totalVolumeKg)
                AreaMark(
                    x: .value("Period", point.label),
                    y: .value("Volume (\(weightUnit.shortLabel))", converted)
                )
                .foregroundStyle(
                    LinearGradient(
                        colors: [Theme.metallicGold.opacity(0.28), Theme.metallicGold.opacity(0.02)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

                LineMark(
                    x: .value("Period", point.label),
                    y: .value("Volume (\(weightUnit.shortLabel))", converted)
                )
                .foregroundStyle(Theme.metallicGold)
                .lineStyle(StrokeStyle(lineWidth: 2.2, lineCap: .round))

                PointMark(
                    x: .value("Period", point.label),
                    y: .value("Volume (\(weightUnit.shortLabel))", converted)
                )
                .foregroundStyle(point.label == selectedLabel ? Theme.primaryText : Theme.metallicGold)
            }
            .chartXSelection(value: $selectedLabel)
            .chartYAxis {
                AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { _ in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                        .foregroundStyle(Theme.titaniumBorderColor)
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

        case .duration:
            Chart(points) { point in
                BarMark(
                    x: .value("Period", point.label),
                    y: .value("Minutes", point.totalDurationMinutes)
                )
                .foregroundStyle(
                    point.label == selectedLabel
                        ? Theme.metallicGold
                        : Theme.titaniumSilver.opacity(0.85)
                )
                .cornerRadius(5)
            }
            .chartXSelection(value: $selectedLabel)
            .chartYAxis {
                AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { value in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                        .foregroundStyle(Theme.titaniumBorderColor)
                    if let mins = value.as(Int.self) {
                        AxisValueLabel("\(mins)m")
                            .foregroundStyle(Theme.secondaryText)
                    }
                }
            }
            .chartXAxis {
                AxisMarks { _ in
                    AxisValueLabel()
                        .foregroundStyle(Theme.secondaryText)
                }
            }
        }
    }

    private func formattedPointValue(_ point: DailyActivityPoint) -> String {
        switch selectedMetric {
        case .activity:
            return "\(point.completedCount) \(point.completedCount == 1 ? "workout" : "workouts")"
        case .volume:
            return NumberFormatting.formatVolume(point.totalVolumeKg, unit: weightUnit)
        case .duration:
            return NumberFormatting.formatDuration(seconds: point.totalDurationMinutes * 60)
        }
    }
}
