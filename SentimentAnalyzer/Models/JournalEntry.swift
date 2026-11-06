//
//  JournalEntry.swift
//  SentimentAnalyzer
//

import Foundation
import SwiftData

/// One Mood Journal entry. There is at most one entry per calendar day.
@Model
final class JournalEntry {
    /// Start of the day the entry belongs to.
    var day: Date
    var text: String
    var score: Double

    init(day: Date, text: String, score: Double) {
        self.day = day
        self.text = text
        self.score = score
    }

    var analysis: SentimentAnalysis { SentimentAnalysis(score: score) }
}
