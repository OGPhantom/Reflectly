//
//  AnalysisCardView.swift
//  SentimentAnalyzer
//

import SwiftUI

/// Card with the sentiment of one text: badge, label, score and a short explanation.
struct AnalysisCardView: View {
    let analysis: SentimentAnalysis

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// Signed score such as "+0.8" or "−1.0".
    private var scoreText: String {
        analysis.score.formatted(.number.precision(.fractionLength(1)).sign(strategy: .always(includingZero: false)))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Stacked at accessibility sizes so the label and score keep their full width.
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 8) {
                    SentimentBadge(sentiment: analysis.sentiment, size: 44)
                    labelText
                    scoreLabel
                }
            } else {
                HStack(spacing: 12) {
                    SentimentBadge(sentiment: analysis.sentiment, size: 44)
                    labelText
                    Spacer(minLength: 8)
                    scoreLabel
                }
            }

            // A drawn bar rather than ProgressView, which ImageRenderer cannot draw in exported reports.
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(.systemFill))
                    Capsule()
                        .fill(analysis.sentiment.sentimentColor)
                        .frame(width: max(8, proxy.size.width * analysis.normalizedScore))
                }
            }
            .frame(height: 8)
            // The score text already says this; the bar would make VoiceOver read it twice.
            .accessibilityHidden(true)

            Text(analysis.explanation)
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
        }
        .card()
        .accessibilityElement(children: .combine)
    }

    private var labelText: some View {
        Text(analysis.label)
            .font(.headline)
            .foregroundStyle(analysis.sentiment.sentimentColor)
    }

    private var scoreLabel: some View {
        Text(scoreText)
            .font(.system(.title, design: .rounded).weight(.bold))
            .monospacedDigit()
    }
}

#Preview {
    AnalysisCardView(analysis: SentimentAnalysis(score: 0.6))
        .padding()
        .screenBackground()
}
