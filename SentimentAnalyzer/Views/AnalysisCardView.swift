//
//  AnalysisCardView.swift
//  SentimentAnalyzer
//

import SwiftUI

/// Card with the sentiment of one text: badge, label, score and a short explanation.
struct AnalysisCardView: View {
    let analysis: SentimentAnalysis

    /// Signed score such as "+0.8" or "−1.0".
    private var scoreText: String {
        analysis.score.formatted(.number.precision(.fractionLength(1)).sign(strategy: .always(includingZero: false)))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                SentimentBadge(sentiment: analysis.sentiment, size: 44)
                Text(analysis.label)
                    .font(.headline)
                    .foregroundStyle(analysis.sentiment.sentimentColor)
                Spacer(minLength: 8)
                Text(scoreText)
                    .font(.system(.title, design: .rounded).weight(.bold))
                    .monospacedDigit()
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
            .accessibilityElement()
            .accessibilityLabel("Score")
            .accessibilityValue(scoreText)

            Text(analysis.explanation)
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
        }
        .card()
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    AnalysisCardView(analysis: SentimentAnalysis(score: 0.6))
        .padding()
        .screenBackground()
}
