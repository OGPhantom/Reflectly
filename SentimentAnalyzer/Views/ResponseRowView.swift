//
//  ResponseRowView.swift
//  SentimentAnalyzer
//
//  Created by Никита Сторчай on 29.11.2025.
//

import SwiftUI

/// One response in the list: sentiment badge and the text. The parent draws the card.
struct ResponseRowView: View {
    let response: Response

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            SentimentBadge(sentiment: response.sentiment)

            Text(response.text)
                .font(.body)
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, Theme.padding)
        .padding(.vertical, 12)
        .frame(minHeight: 44)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(response.sentiment.rawValue): \(response.text)")
    }
}

#Preview {
    ResponseRowView(
        response: Response(
            id: UUID().uuidString,
            text: Response.sampleResponses[0],
            score: 1.0
        )
    )
    .card(padding: 0)
    .padding()
    .screenBackground()
}
