//
//  OverallSentimentSectionView.swift
//  SentimentAnalyzer
//
//  Created by Никита Сторчай on 30.11.2025.
//

import SwiftUI

/// Card with the leading sentiment; tap it to show the share of each sentiment.
struct OverallSentimentSectionView: View {
    let responses: [Response]
    @State private var showPills = false

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.padding) {
            if let overall {
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                        showPills.toggle()
                    }
                } label: {
                    header(for: overall)
                }
                .buttonStyle(.plain)
                .accessibilityHint(showPills ? "Hides the breakdown" : "Shows the breakdown")

                if showPills {
                    pills
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Overall sentiment")
                        .font(.headline)
                    Text("No responses yet")
                        .font(.body)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .card()
    }

    private func header(for overall: Sentiment) -> some View {
        HStack(spacing: 12) {
            SentimentBadge(sentiment: overall, size: 44)

            VStack(alignment: .leading, spacing: 2) {
                Text("Overall sentiment")
                    .font(.headline)
                    .foregroundStyle(.primary)
                Text("Leaning \(overall.rawValue)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(overall.sentimentColor)
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 0) {
                Text("\(responses.count)")
                    .font(.system(.title2, design: .rounded).weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(.primary)
                Text(responses.count == 1 ? "response" : "responses")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Image(systemName: "chevron.down")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.tertiary)
                .rotationEffect(.degrees(showPills ? 180 : 0))
                .accessibilityHidden(true)
        }
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private var pills: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) { pillItems }
            VStack(spacing: 8) { pillItems }
        }
    }

    private var pillItems: some View {
        ForEach([Sentiment.positive, .neutral, .negative], id: \.self) { sentiment in
            SentimentPill(sentiment: sentiment, percentage: getPercentage(sentiment))
        }
    }
}

/// Share of one sentiment in the breakdown.
private struct SentimentPill: View {
    let sentiment: Sentiment
    let percentage: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: sentiment.icon)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(sentiment.sentimentColor)
                    .accessibilityHidden(true)
                Text(sentiment.rawValue)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Text("\(percentage)%")
                .font(.system(.title3, design: .rounded).weight(.bold))
                .monospacedDigit()
                .foregroundStyle(.primary)
        }
        .fixedSize()
        .padding(.vertical, 10)
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            sentiment.sentimentColor.opacity(0.12),
            in: RoundedRectangle(cornerRadius: Theme.smallCornerRadius, style: .continuous)
        )
        .accessibilityElement(children: .combine)
    }
}

private extension OverallSentimentSectionView {
    var overall: Sentiment? {
        guard !responses.isEmpty else { return nil }

        let map = sentimentMap

        guard let maxValue = map.values.max() else { return nil }

        let leaders = map.filter { $0.value == maxValue }.map { $0.key }

        if leaders.count > 1 {
            return .mixed
        }

        return leaders.first
    }

    var sentimentMap: [Sentiment: Int] {
        Dictionary(grouping: responses, by: \.sentiment)
            .mapValues(\.count)
    }

    func getPercentage(_ sentiment: Sentiment) -> Int {
        guard !responses.isEmpty else { return 0 }
        let count = sentimentMap[sentiment, default: 0]
        return Int(round((Double(count) / Double(responses.count)) * 100))
    }
}

#Preview {
    OverallSentimentSectionView(
        responses: [
            Response(id: UUID().uuidString, text: Response.sampleResponses[0], score: 1.0),
            Response(id: UUID().uuidString, text: Response.sampleResponses[1], score: -1.0),
            Response(id: UUID().uuidString, text: Response.sampleResponses[2], score: 0.0),
            Response(id: UUID().uuidString, text: Response.sampleResponses[3], score: 0.7),
            Response(id: UUID().uuidString, text: Response.sampleResponses[4], score: -0.4)
        ]
    )
    .padding()
    .screenBackground()
}
