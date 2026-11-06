//
//  ResponsePieChartView.swift
//  SentimentAnalyzer
//
//  Created by Никита Сторчай on 30.11.2025.
//
import Charts
import SwiftUI

/// Donut of the responses by sentiment. Tap a segment to see its share.
struct ResponsePieChartView: View {
    let responses: [Response]

    /// Raw angle value picked by the chart; mapped to a segment below.
    @State private var rawSelection: Int?

    private var sentimentCounts: [(sentiment: Sentiment, count: Int)] {
        let map = Dictionary(grouping: responses, by: \.sentiment)
            .mapValues(\.count)

        return [
            (.positive, map[.positive, default: 0]),
            (.moderate, map[.moderate, default: 0]),
            (.negative, map[.negative, default: 0])
        ]
    }

    /// Largest segment; on a tie the first one in chart order.
    private var dominantSentiment: Sentiment? {
        guard !responses.isEmpty else { return nil }
        return sentimentCounts.max(by: { $0.count < $1.count })?.sentiment
    }

    private var selectedSentiment: Sentiment? {
        guard let rawSelection else { return nil }
        var runningTotal = 0
        for item in sentimentCounts {
            runningTotal += item.count
            if rawSelection < runningTotal {
                return item.sentiment
            }
        }
        return nil
    }

    /// The segment the centre label describes.
    private var highlightedSentiment: Sentiment? {
        selectedSentiment ?? dominantSentiment
    }

    private func percentage(for sentiment: Sentiment) -> Int {
        let total = responses.count
        guard total > 0 else { return 0 }

        let count = sentimentCounts.first(where: { $0.sentiment == sentiment })?.count ?? 0
        return Int((Double(count) / Double(total) * 100).rounded())
    }

    var body: some View {
        VStack(spacing: Theme.padding) {
            Chart(sentimentCounts, id: \.sentiment) { item in
                SectorMark(
                    angle: .value("Count", item.count),
                    innerRadius: .ratio(0.7),
                    angularInset: 2
                )
                .cornerRadius(4)
                .foregroundStyle(item.sentiment.sentimentColor)
                .opacity(selectedSentiment == nil || selectedSentiment == item.sentiment ? 1 : 0.35)
                .accessibilityLabel(item.sentiment.rawValue)
                .accessibilityValue("\(item.count) responses, \(percentage(for: item.sentiment)) percent")
            }
            .chartLegend(.hidden)
            .chartAngleSelection(value: $rawSelection)
            .chartBackground { proxy in
                GeometryReader { geometry in
                    if let anchor = proxy.plotFrame, let sentiment = highlightedSentiment {
                        let frame = geometry[anchor]
                        centerLabel(for: sentiment)
                            .frame(width: frame.width * 0.55)
                            .position(x: frame.midX, y: frame.midY)
                    }
                }
            }
            .frame(height: 220)
            .animation(.easeInOut(duration: 0.2), value: selectedSentiment)

            legend
        }
        .card()
    }

    private func centerLabel(for sentiment: Sentiment) -> some View {
        VStack(spacing: 2) {
            Text("\(percentage(for: sentiment))%")
                .font(.system(.largeTitle, design: .rounded).weight(.bold))
                .monospacedDigit()
                .foregroundStyle(.primary)
                .contentTransition(.numericText())

            Text(sentiment.rawValue)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.5)
        .accessibilityElement(children: .combine)
    }

    private var legend: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 20) { legendItems }
            VStack(alignment: .leading, spacing: 8) { legendItems }
        }
        .frame(maxWidth: .infinity)
    }

    private var legendItems: some View {
        ForEach(sentimentCounts, id: \.sentiment) { item in
            HStack(spacing: 6) {
                Circle()
                    .fill(item.sentiment.sentimentColor)
                    .frame(width: 8, height: 8)
                Text(item.sentiment.rawValue)
                    .foregroundStyle(.secondary)
                Text("\(item.count)")
                    .fontWeight(.semibold)
                    .monospacedDigit()
            }
            .font(.footnote)
            .fixedSize()
            .accessibilityElement(children: .combine)
        }
    }
}

#Preview {
    ResponsePieChartView(
        responses: [
            Response(id: UUID().uuidString, text: Response.sampleResponses[0], score: 1.0),
            Response(id: UUID().uuidString, text: Response.sampleResponses[1], score: -1.0),
            Response(id: UUID().uuidString, text: Response.sampleResponses[2], score: -1.0),
            Response(id: UUID().uuidString, text: Response.sampleResponses[3], score: 0.0)
        ]
    )
    .padding()
    .screenBackground()
}
