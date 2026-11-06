//
//  MoodReading.swift
//  SentimentAnalyzer
//

import Foundation

/// What the diary reads from one text: an overall score and the words behind it.
struct MoodReading: Equatable {
    /// Overall score in -1...1.
    let score: Double
    /// Words that lift the mood, in the order they appear, lowercased.
    let brightWords: [String]
    /// Words that weigh it down, in the order they appear, lowercased.
    let heavyWords: [String]

    static let empty = MoodReading(score: 0, brightWords: [], heavyWords: [])

    var mood: Mood { Mood(score: score) }

    /// "+0.6", "−0.3", "0.0".
    var scoreText: String {
        let rounded = (score * 10).rounded() / 10
        if rounded == 0 { return "0.0" }
        let magnitude = String(format: "%.1f", abs(rounded))
        return rounded > 0 ? "+\(magnitude)" : "\u{2212}\(magnitude)"
    }
}
