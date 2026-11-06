//
//  AnalysisCardView.swift
//  SentimentAnalyzer
//

import SwiftUI

/// Dark card with the sentiment label, a score bar and a short explanation.
struct AnalysisCardView: View {
    let analysis: SentimentAnalysis

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Text("Sentiment Analysis")
                    .font(.system(size: 17, weight: .semibold))
                Spacer()
                Text(analysis.label)
                    .font(.system(size: 13, weight: .semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(analysis.sentiment.sentimentColor.opacity(0.35)))
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Overall score: \(Int((analysis.normalizedScore * 100).rounded()))%")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white.opacity(0.8))

                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 10)
                            .fill(Color.white.opacity(0.12))
                        RoundedRectangle(cornerRadius: 10)
                            .fill(analysis.sentiment.sentimentColor)
                            .frame(width: proxy.size.width * analysis.normalizedScore)
                    }
                }
                .frame(height: 10)
            }

            Text(analysis.explanation)
                .font(.system(size: 14))
                .foregroundStyle(.white.opacity(0.85))
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(.white)
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color.black.opacity(0.55))
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(Color.white.opacity(0.08), lineWidth: 1)
                )
        )
    }
}

#Preview {
    AnalysisCardView(analysis: SentimentAnalysis(score: 0.6))
        .padding()
}
