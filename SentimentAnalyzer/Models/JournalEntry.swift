//
//  JournalEntry.swift
//  SentimentAnalyzer
//

import Foundation
import SwiftData

/// One diary entry. There is at most one entry per calendar day.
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

    var mood: Mood { Mood(score: score) }

    /// Re-reads the text; used for words, which are not stored.
    var reading: MoodReading { Scorer().read(text) }

    /// Noon of the entry's day in `calendar`, for display and grouping.
    func date(calendar: Calendar = .current) -> Date {
        Self.date(forDayKey: dayKey, calendar: calendar)
    }

    /// The `dayKey` of the calendar day containing `date`.
    static func dayKey(for date: Date, calendar: Calendar = .current) -> Int {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return (parts.year ?? 0) * 10_000 + (parts.month ?? 0) * 100 + (parts.day ?? 0)
    }

    static func date(forDayKey key: Int, calendar: Calendar = .current) -> Date {
        let components = DateComponents(year: key / 10_000, month: key / 100 % 100, day: key % 100, hour: 12)
        return calendar.date(from: components) ?? .now
    }
}
