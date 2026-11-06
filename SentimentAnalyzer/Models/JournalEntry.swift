//
//  JournalEntry.swift
//  SentimentAnalyzer
//

import Foundation
import SwiftData

/// One Mood Journal entry. There is at most one entry per calendar day.
@Model
final class JournalEntry {
    /// The day the entry belongs to as `yyyymmdd` (e.g. 20251207), taken from the local
    /// calendar when it was written, so the entry keeps its day if the time zone changes.
    @Attribute(.unique) var dayKey: Int
    var text: String
    var score: Double

    init(dayKey: Int, text: String, score: Double) {
        self.dayKey = dayKey
        self.text = text
        self.score = score
    }

    var analysis: SentimentAnalysis { SentimentAnalysis(score: score) }

    /// The `dayKey` of the calendar day containing `date`.
    static func dayKey(for date: Date, calendar: Calendar = .current) -> Int {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return (parts.year ?? 0) * 10_000 + (parts.month ?? 0) * 100 + (parts.day ?? 0)
    }
}
