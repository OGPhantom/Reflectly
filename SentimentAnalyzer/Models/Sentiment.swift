//
//  Sentiment.swift
//  SentimentAnalyzer
//
//  Created by Никита Сторчай on 28.11.2025.
//
import Charts
import SwiftUI

enum Sentiment: String {
    case positive = "Positive"
    case negative = "Negative"
    case moderate = "Neutral"
    case mixed = "Mixed"

    init(_ score: Double) {
        if score > 0.2 {
            self = .positive
        } else if score < -0.2 {
            self = .negative
        } else {
            self = .moderate
        }
    }

    var icon: String {
        switch self {
        case .positive:
            return "arrow.up.right"
        case .negative:
            return "arrow.down.right"
        case .moderate:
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
        case .moderate:
            return .gray
        case .mixed:
            return .orange
        }
    }
}
