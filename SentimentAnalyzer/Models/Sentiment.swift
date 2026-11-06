//
//  Sentiment.swift
//  SentimentAnalyzer
//
//  Created by Никита Сторчай on 28.11.2025.
//
import SwiftUI

enum Sentiment: String {
    case positive = "Positive"
    case negative = "Negative"
    case neutral = "Neutral"
    case mixed = "Mixed"

    init(_ score: Double) {
        if score > 0.2 {
            self = .positive
        } else if score < -0.2 {
            self = .negative
        } else {
            self = .neutral
        }
    }

    var icon: String {
        switch self {
        case .positive:
            return "arrow.up.right"
        case .negative:
            return "arrow.down.right"
        case .neutral:
            return "minus"
        case .mixed:
            return "arrow.left.and.right"
        }
    }

    var sentimentColor: Color {
        switch self {
        case .positive:
            return .green
        case .negative:
            return .red
        case .neutral:
            return .gray
        case .mixed:
            // Only shown on a tie, so it shares the neutral gray rather than adding a colour no legend explains.
            return .gray
        }
    }
}
