//
//  ReadingCard.swift
//  SentimentAnalyzer
//
//  The live reading of today's entry: mood orb, mood name, words and score.
//

import SwiftUI

struct ReadingCard: View {
    let reading: MoodReading

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 12))

        layout {
            Circle()
                .fill(reading.mood.color)
                .frame(width: 40, height: 40)
                .shadow(color: reading.mood.color.opacity(0.5), radius: 8)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text("\(reading.mood.title) day")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(DiaryTheme.ink)
                Text(wordsLine)
                    .font(.footnote)
                    .foregroundStyle(DiaryTheme.inkSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Text(reading.scoreText)
                .font(DiaryTheme.serif(.title2, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(DiaryTheme.ink)
                .contentTransition(reduceMotion ? .opacity : .numericText(value: reading.score))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        // Slightly see-through so the aura shows under it, as in the mockup.
        .background(DiaryTheme.card.opacity(0.75), in: RoundedRectangle(cornerRadius: DiaryTheme.cornerRadius, style: .continuous))
        .animation(reduceMotion ? nil : .snappy, value: reading)
        .accessibilityElement(children: .combine)
    }

    /// "2 bright words · 1 heavy", "1 heavy word", "No mood words".
    private var wordsLine: LocalizedStringKey {
        let bright = reading.brightWords.count
        let heavy = reading.heavyWords.count
        switch (bright, heavy) {
        case (0, 0): return "No mood words"
        case (_, 0): return "^[\(bright) bright word](inflect: true)"
        case (0, _): return "^[\(heavy) heavy word](inflect: true)"
        default: return "^[\(bright) bright word](inflect: true) · \(heavy) heavy"
        }
    }
}

#Preview {
    VStack(spacing: 16) {
        ReadingCard(reading: MoodReading(score: 0.6, brightWords: ["great", "happy"], heavyWords: ["stressful"]))
        ReadingCard(reading: MoodReading(score: -0.4, brightWords: [], heavyWords: ["tired"]))
        ReadingCard(reading: .empty)
    }
    .padding(24)
    .background(DiaryTheme.paper)
}
