//
//  InsightsView.swift
//  SentimentAnalyzer
//
//  The Insights tab: a sentence about the week or month, the mood wave,
//  how the days split between moods, and the words behind them.
//

import SwiftData
import SwiftUI

struct InsightsView: View {
    @Query(sort: \JournalEntry.dayKey) private var journal: [JournalEntry]
    @SceneStorage("insights.period") private var period: InsightsPeriod = .week
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let summary = InsightsSummary(journal: journal, period: period)
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                PeriodSwitch(period: $period)

                VStack(alignment: .leading, spacing: 6) {
                    Text(period.overline)
                        .font(DiaryTheme.overline)
                        .tracking(0.4)
                        .foregroundStyle(DiaryTheme.inkSecondary)
                    Text(summary.headline)
                        .font(DiaryTheme.serif(.largeTitle, weight: .semibold))
                        .foregroundStyle(DiaryTheme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                }
                .accessibilityElement(children: .combine)

                if summary.isEmpty {
                    EmptyWave()
                } else {
                    MoodWaveCard(summary: summary)
                        .id(reduceMotion ? period.rawValue : "wave")
                    MoodMix(summary: summary)
                    WordChips(title: "Words that lift you", words: summary.liftWords, tint: DiaryTheme.warm.opacity(0.28))
                    WordChips(title: "Words that weigh on you", words: summary.weighWords, tint: DiaryTheme.low.opacity(0.18))
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 12)
            .padding(.bottom, 32)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(DiaryTheme.paper.ignoresSafeArea())
    }
}

// MARK: - Period switch

/// Two pills; the chosen one is filled with ink.
private struct PeriodSwitch: View {
    @Binding var period: InsightsPeriod
    @Namespace private var namespace
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 4) {
            ForEach(InsightsPeriod.allCases) { option in
                let isSelected = option == period
                Button {
                    // Reduce Motion: the pill fades across instead of sliding.
                    withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : .snappy) {
                        period = option
                    }
                } label: {
                    Text(option.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(isSelected ? DiaryTheme.paper : DiaryTheme.ink)
                        .padding(.horizontal, 20)
                        .frame(minHeight: 44)
                        .background {
                            if isSelected {
                                Capsule()
                                    .fill(DiaryTheme.ink)
                                    .matchedGeometryEffect(id: reduceMotion ? option.rawValue : "pill", in: namespace)
                            }
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(4)
        .background(DiaryTheme.line, in: Capsule())
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Period")
    }
}

// MARK: - Empty

/// Stands where the wave will be, outlined like an empty day in the diary.
private struct EmptyWave: View {
    var body: some View {
        Label("Write in Today and your wave starts here", systemImage: "pencil.line")
            .font(.body.weight(.medium))
            .foregroundStyle(DiaryTheme.ink)
            .multilineTextAlignment(.center)
            .padding(24)
            .frame(maxWidth: .infinity, minHeight: 200)
            .overlay {
                RoundedRectangle(cornerRadius: DiaryTheme.cornerRadius, style: .continuous)
                    .strokeBorder(DiaryTheme.line, style: StrokeStyle(lineWidth: 1.5, dash: [5, 5]))
            }
    }
}

// MARK: - Mood mix

private struct MoodMix: View {
    let summary: InsightsSummary
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 10))
            : AnyLayout(HStackLayout(spacing: 10))

        VStack(alignment: .leading, spacing: 12) {
            Text("\(summary.writtenDays) of \(summary.totalDays) days written")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(DiaryTheme.ink)
                .accessibilityAddTraits(.isHeader)
            layout {
                ForEach(Mood.allCases) { mood in
                    MoodTile(mood: mood, count: summary.count(of: mood))
                }
            }
        }
    }
}

private struct MoodTile: View {
    let mood: Mood
    let count: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Circle()
                    .fill(mood.color)
                    .frame(width: 12, height: 12)
                Text(mood.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(DiaryTheme.ink)
            }
            Text(verbatim: "\(count)")
                .font(DiaryTheme.serif(.title, weight: .semibold))
                .foregroundStyle(DiaryTheme.ink)
                .monospacedDigit()
        }
        .diaryCard(padding: 14)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(mood.title): ^[\(count) day](inflect: true)"))
    }
}

// MARK: - Words

/// Most frequent mood words of the period as tinted chips; hidden when there are none.
private struct WordChips: View {
    let title: LocalizedStringKey
    let words: [InsightsSummary.WordCount]
    let tint: Color

    var body: some View {
        if !words.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(DiaryTheme.ink)
                    .accessibilityAddTraits(.isHeader)
                FlowLayout(spacing: 8, lineSpacing: 8) {
                    ForEach(words) { word in
                        Text(verbatim: word.count > 1 ? "\(word.word) \u{00D7}\(word.count)" : word.word)
                            .font(.subheadline)
                            .foregroundStyle(DiaryTheme.ink)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 9)
                            .background(tint, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .accessibilityLabel(Text("\(word.word), ^[\(word.count) time](inflect: true)"))
                    }
                }
            }
        }
    }
}

// MARK: - Previews

#Preview("Week with entries") {
    let container = try! ModelContainer(
        for: JournalEntry.self,
        configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )
    let texts = [
        "Had a great walk with friends by the river, I feel really happy tonight.",
        "Deadline moved again, tired and stressed about the release.",
        "Quiet day. Read a few chapters and went to bed early.",
        "Finished the release and the team was so supportive. Proud of us.",
        "Long call with my sister, we laughed a lot. Grateful for her.",
        "Slept badly, headache all day and I was not happy about it.",
    ]
    let scorer = Scorer()
    let today = Calendar.current.startOfDay(for: .now)
    for (offset, text) in texts.enumerated() where offset != 4 {
        let day = Calendar.current.date(byAdding: .day, value: -offset, to: today)!
        container.mainContext.insert(
            JournalEntry(dayKey: JournalEntry.dayKey(for: day), text: text, score: scorer.score(text))
        )
    }
    return InsightsView()
        .modelContainer(container)
}

#Preview("Empty") {
    InsightsView()
        .modelContainer(for: JournalEntry.self, inMemory: true)
}
