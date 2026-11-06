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
        return points.min {
            abs($0.date.timeIntervalSince(rawSelection)) < abs($1.date.timeIntervalSince(rawSelection))
        }
    }

    /// The entry the readout describes: the selected one, else the latest.
    private var shown: InsightsSummary.Day? { selected ?? points.last }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let shown {
                Readout(day: shown, title: title(for: shown))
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

            ForEach(points) { point in
                LineMark(x: .value("Day", point.date), y: .value("Score", point.score))
                    .interpolationMethod(.catmullRom)
                    .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                    .foregroundStyle(DiaryTheme.ink)
                    .accessibilityHidden(true)
            }

            ForEach(points) { day in
                PointMark(x: .value("Day", day.date), y: .value("Score", day.score))
                    .symbol {
                        MoodDot(
                            mood: day.mood,
                            isHighlighted: day.dayKey == shown?.dayKey
                        )
                    }
                    .accessibilityLabel(Text(title(for: day)))
                    .accessibilityValue(Text("\(day.mood.title), \(Readout.scoreText(day.score))"))
            }
        }
        .chartXScale(domain: xDomain, range: .plotDimension(padding: 8))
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
        .accessibilityChartDescriptor(MoodWaveDescriptor(summary: summary, points: points))
    }

    /// What the wave plots: every entry for a week; for a month one point per
    /// 7-day block ending today, at the block's average, so the line and its dots agree.
    private var points: [InsightsSummary.Day] {
        guard summary.period == .month else { return summary.entries }
        return weekBlocks.compactMap { block in
            let entries = summary.entries.filter { block.days.contains($0.date) }
            guard !entries.isEmpty, let middle = block.days.dropFirst(block.days.count / 2).first else { return nil }
            let average = entries.map(\.score).reduce(0, +) / Double(entries.count)
            return InsightsSummary.Day(dayKey: JournalEntry.dayKey(for: middle), date: middle, score: average)
        }
    }

    /// The month's days cut into 7-day blocks counted back from today, oldest first;
    /// a leftover of fewer than 4 days joins the block after it.
    private var weekBlocks: [(start: Date, days: [Date])] {
        let days = summary.days
        var blocks: [[Date]] = stride(from: days.count, to: 0, by: -7).map { end in
            Array(days[max(0, end - 7)..<end])
        }.reversed()
        if blocks.count > 1, let first = blocks.first, first.count < 4 {
            blocks.removeFirst()
            blocks[0] = first + blocks[0]
        }
        return blocks.map { ($0.first ?? .now, $0) }
    }

    private func title(for point: InsightsSummary.Day) -> String {
        guard summary.period == .month,
              let block = weekBlocks.first(where: { $0.days.contains(point.date) }) else {
            return Readout.dayName(point.date)
        }
        let start = block.start.formatted(.dateTime.day().month(.abbreviated))
        let end = (block.days.last ?? block.start).formatted(.dateTime.day().month(.abbreviated))
        return "\(start) – \(end)"
    }

    private var xDomain: ClosedRange<Date> {
        guard let first = summary.days.first, let last = summary.days.last else { return Date.now...Date.now }
        // Half a day of room on each side, so the first and last labels are not dropped.
        return first.addingTimeInterval(-43_200)...last.addingTimeInterval(43_200)
    }

    /// Every day for a week; for a month every 7th (14th at accessibility sizes) day back from today.
    private var axisDates: [Date] {
        switch summary.period {
        case .week:
            return summary.days
        case .month:
            let step = dynamicTypeSize.isAccessibilitySize ? 2 : 1
            return weekBlocks.enumerated().filter { $0.offset % step == 0 }.compactMap {
                $0.element.days.dropFirst($0.element.days.count / 2).first
            }
        }
    }

    private func axisLabel(for date: Date) -> String {
        switch summary.period {
        case .week: date.formatted(.dateTime.weekday(.narrow))
        case .month:
            (weekBlocks.first { $0.days.contains(date) }?.start ?? date).formatted(.dateTime.day().month(.abbreviated))
        }
    }
}

// MARK: - Pieces

/// One entry on the wave. A ring in the card colour keeps it apart from the line;
/// the highlighted entry gets an ink ring instead.
private struct MoodDot: View {
    let mood: Mood
    let isHighlighted: Bool

    var body: some View {
        let size: CGFloat = isHighlighted ? 16 : 13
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
    let title: String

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
        Text(title)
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
    let points: [InsightsSummary.Day]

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
            dataPoints: points.map {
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
