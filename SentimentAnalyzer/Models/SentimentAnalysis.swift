//
//  SentimentAnalysis.swift
//  SentimentAnalyzer
//

import Foundation

/// The result of scoring one piece of text, shared by the Journal and Tools screens.
struct SentimentAnalysis: Equatable {
    /// Raw score from the scorer, in -1...1.
    let score: Double

    init(score: Double) {
        self.score = max(-1, min(1, score))
    }

    init(text: String, scorer: Scorer = Scorer()) {
        self.init(score: scorer.score(text))
    }

    var sentiment: Sentiment { Sentiment(score) }

    /// Score mapped to 0...1 for progress bars and percentages.
    var normalizedScore: Double { (score + 1) / 2 }

    var label: String {
        switch sentiment {
        case .positive: "Mostly Positive"
        case .negative: "Mostly Negative"
        case .moderate, .mixed: "Mixed / Neutral"
        }
    }

    var explanation: String {
        switch sentiment {
        case .positive: "The text indicates a generally positive emotional tone."
        case .negative: "The text contains signs of tension or negative emotions."
        case .moderate, .mixed: "The text shows mixed or neutral emotional signals."
        }
    }
}
