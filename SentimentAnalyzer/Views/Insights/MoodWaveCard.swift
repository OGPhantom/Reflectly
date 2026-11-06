//
//  MoodWaveCard.swift
//  SentimentAnalyzer
//
//  The period's mood as a wave: an ink line through the days that have an
//  entry, a dot per entry in its mood colour, and the zero line dashed.
//

import Charts
import SwiftUI

struct MoodWaveCard: View {
    let summary: InsightsSummary

    @State private var rawSelection: Date?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// The entry nearest to the finger, if any.
    private var selected: InsightsSummary.Day? {
        guard let rawSelection else { return nil }
        return summary.entries.min {
            abs($0.date.timeIntervalSince(rawSelection)) < abs($1.date.timeIntervalSince(rawSelection))
        }
    }

    /// The entry the readout describes: the selected one, else the latest.
    private var shown: InsightsSummary.Day? { selected ?? summary.entries.last }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let shown {
                Readout(day: shown)
            }
            chart
                .frame(height: 170)
        }
        .diaryCard(padding: 16)
    }

    // MARK: Chart

    private var chart: some View {
        Chart {
            RuleMark(y: .value("Score", 0))
                .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                .foregroundStyle(DiaryTheme.inkSecondary.opacity(0.35))
                .accessibilityHidden(true)

            if let selected {
                RuleMark(x: .value("Day", selected.date))
                    .lineStyle(StrokeStyle(lineWidth: 1))
                    .foregroundStyle(DiaryTheme.inkSecondary.opacity(0.3))
                    .accessibilityHidden(true)
            }

            ForEach(trend, id: \.date) { point in
                LineMark(x: .value("Day", point.date), y: .value("Score", point.score))
                    .interpolationMethod(.catmullRom)
                    .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                    .foregroundStyle(DiaryTheme.ink)
                    .accessibilityHidden(true)
            }

            ForEach(summary.entries) { day in
                PointMark(x: .value("Day", day.date), y: .value("Score", day.score))
                    .symbol {
                        MoodDot(
                            mood: day.mood,
                            isHighlighted: day.dayKey == shown?.dayKey,
                            isCompact: summary.period == .month
                        )
                    }
                    .accessibilityLabel(Text(Readout.dayName(day.date)))
                    .accessibilityValue(Text("\(day.mood.title), \(Readout.scoreText(day.score))"))
            }
        }
        .chartXScale(domain: xDomain, range: .plotDimension(padding: 14))
        .chartYScale(domain: -1...1, range: .plotDimension(padding: 12))
        .chartYAxis(.hidden)
        .chartXAxis {
            AxisMarks(values: axisDates) { value in
                AxisValueLabel {
                    if let date = value.as(Date.self) {
                        Text(axisLabel(for: date))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(DiaryTheme.inkSecondary)
                    }
                }
            }
        }
        .chartXSelection(value: $rawSelection)
        .sensoryFeedback(.selection, trigger: selected?.dayKey)
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .accessibilityChartDescriptor(MoodWaveDescriptor(summary: summary))
    }

    /// The line: each entry for a week; for a month a 7-entry moving average, so
    /// the line shows the trend while the dots still show every day.
    private var trend: [(date: Date, score: Double)] {
        let entries = summary.entries
        guard summary.period == .month else { return entries.map { ($0.date, $0.score) } }
        return entries.indices.map { index in
            let window = entries[max(0, index - 3)...min(entries.count - 1, index + 3)]
            return (entries[index].date, window.map(\.score).reduce(0, +) / Double(window.count))
        }
    }

    private var xDomain: ClosedRange<Date> {
        guard let first = summary.days.first, let last = summary.days.last else { return Date.now...Date.now }
        return first...last
    }

    /// Every day for a week; for a month every 7th (14th at accessibility sizes) day back from today.
    private var axisDates: [Date] {
        switch summary.period {
        case .week:
            return summary.days
        case .month:
            let step = dynamicTypeSize.isAccessibilitySize ? 14 : 7
            return stride(from: summary.days.count - 1, through: 0, by: -step).map { summary.days[$0] }.reversed()
        }
    }

    private func axisLabel(for date: Date) -> String {
        switch summary.period {
        case .week: date.formatted(.dateTime.weekday(.narrow))
        case .month: date.formatted(.dateTime.day().month(.abbreviated))
        }
    }
}

// MARK: - Pieces

/// One entry on the wave. A ring in the card colour keeps it apart from the line;
/// the highlighted entry gets an ink ring instead.
private struct MoodDot: View {
    let mood: Mood
    let isHighlighted: Bool
    var isCompact = false

    var body: some View {
        let size: CGFloat = isHighlighted ? 16 : (isCompact ? 8 : 13)
        ZStack {
            Circle()
                .fill(isHighlighted ? DiaryTheme.ink : DiaryTheme.card)
                .frame(width: size + 5, height: size + 5)
            Circle()
                .fill(mood.color)
                .frame(width: size, height: size)
        }
    }
}

/// The day the wave is pointing at: date on the left, mood and score on the right.
private struct Readout: View {
    let day: InsightsSummary.Day

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline) {
                dayLabel
                Spacer(minLength: 12)
                moodLabel
            }
            VStack(alignment: .leading, spacing: 4) {
                dayLabel
                moodLabel
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var dayLabel: some View {
        Text(Self.dayName(day.date))
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(DiaryTheme.ink)
    }

    private var moodLabel: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Circle()
                .fill(day.mood.color)
                .frame(width: 10, height: 10)
                .accessibilityHidden(true)
            Text(day.mood.title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(DiaryTheme.ink)
            Text(verbatim: Self.scoreText(day.score))
                .font(DiaryTheme.serif(.title3, weight: .semibold))
                .foregroundStyle(DiaryTheme.ink)
                .monospacedDigit()
        }
    }

    static func dayName(_ date: Date, calendar: Calendar = .current) -> String {
        if calendar.isDateInToday(date) { return String(localized: "Today") }
        if calendar.isDateInYesterday(date) { return String(localized: "Yesterday") }
        return date.formatted(.dateTime.weekday(.wide).day().month(.wide))
    }

    static func scoreText(_ score: Double) -> String {
        MoodReading(score: score, brightWords: [], heavyWords: []).scoreText
    }
}

// MARK: - Accessibility

/// Lets VoiceOver users explore the wave as an audio graph.
private struct MoodWaveDescriptor: AXChartDescriptorRepresentable {
    let summary: InsightsSummary

    func makeChartDescriptor() -> AXChartDescriptor {
        let start = summary.days.first?.timeIntervalSince1970 ?? 0
        let end = summary.days.last?.timeIntervalSince1970 ?? 0
        let xAxis = AXNumericDataAxisDescriptor(
            title: "Day",
            range: start...max(end, start + 1),
            gridlinePositions: []
        ) { value in
            Readout.dayName(Date(timeIntervalSince1970: value))
        }
        let yAxis = AXNumericDataAxisDescriptor(
            title: "Mood score",
            range: -1...1,
            gridlinePositions: [0]
        ) { value in
            "\(Mood(score: value).title), \(Readout.scoreText(value))"
        }
        let series = AXDataSeriesDescriptor(
            name: "Mood",
            isContinuous: true,
            dataPoints: summary.entries.map {
                AXDataPoint(x: $0.date.timeIntervalSince1970, y: $0.score, label: $0.mood.title)
            }
        )
        return AXChartDescriptor(
            title: "Mood this \(summary.period.noun)",
            summary: summary.headline,
            xAxis: xAxis,
            yAxis: yAxis,
            additionalAxes: [],
            series: [series]
        )
    }
}
