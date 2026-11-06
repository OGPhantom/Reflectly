//
//  InsightsSummary.swift
//  SentimentAnalyzer
//
//  What the Insights tab says about a period, computed from plain values so it
//  can be tested without SwiftData or a view.
//

import Foundation

enum InsightsPeriod: String, CaseIterable, Identifiable {
    case week, month

    var id: String { rawValue }

    /// Number of calendar days in the period, today included.
    var dayCount: Int {
        switch self {
        case .week: 7
        case .month: 30
        }
    }

    var title: String {
        switch self {
        case .week: "Week"
        case .month: "Month"
        }
    }

    var overline: String {
        switch self {
        case .week: "THIS WEEK"
        case .month: "THIS MONTH"
        }
    }

    var noun: String {
        switch self {
        case .week: "week"
        case .month: "month"
        }
    }
}

/// The parts of a `JournalEntry` that Insights reads.
struct InsightsEntry: Equatable {
    let dayKey: Int
    let text: String
    let score: Double
}

struct InsightsSummary {
    struct Day: Identifiable, Equatable {
        let dayKey: Int
        /// Noon of the day.
        let date: Date
        let score: Double

        var id: Int { dayKey }
        var mood: Mood { Mood(score: score) }
    }

    struct WordCount: Identifiable, Equatable {
        let word: String
        let count: Int

        var id: String { word }
    }

    static let maxWords = 5
    /// The app is English-only, so day names stay English in the user's region format.
    static let headlineLocale = Locale(languageCode: .english, languageRegion: Locale.current.region)

    let period: InsightsPeriod
    /// Noon of every day in the period, oldest first.
    let days: [Date]
    /// Entries written in the period, oldest first.
    let entries: [Day]
    let liftWords: [WordCount]
    let weighWords: [WordCount]
    let headline: String

    var isEmpty: Bool { entries.isEmpty }
    var writtenDays: Int { entries.count }
    var totalDays: Int { days.count }

    func count(of mood: Mood) -> Int {
        entries.filter { $0.mood == mood }.count
    }

    init(
        entries input: [InsightsEntry],
        period: InsightsPeriod,
        today: Date = .now,
        calendar: Calendar = .current,
        locale: Locale = InsightsSummary.headlineLocale
    ) {
        let todayStart = calendar.startOfDay(for: today)
        let days: [Date] = (0..<period.dayCount).reversed().compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: -offset, to: todayStart) else { return nil }
            return JournalEntry.date(forDayKey: JournalEntry.dayKey(for: day, calendar: calendar), calendar: calendar)
        }
        let keys = Set(days.map { JournalEntry.dayKey(for: $0, calendar: calendar) })
        let inPeriod = input
            .filter { keys.contains($0.dayKey) }
            .sorted { $0.dayKey < $1.dayKey }

        var lift: [String: Int] = [:]
        var weigh: [String: Int] = [:]
        for entry in inPeriod {
            let words = MoodLexicon.scan(entry.text)
            // A word on the opposite side was negated ("not happy"); show it that way.
            for word in words.bright {
                lift[MoodLexicon.heavy.contains(word) ? "not \(word)" : word, default: 0] += 1
            }
            for word in words.heavy {
                weigh[MoodLexicon.bright.contains(word) ? "not \(word)" : word, default: 0] += 1
            }
        }

        self.period = period
        self.days = days
        self.entries = inPeriod.map {
            Day(dayKey: $0.dayKey, date: JournalEntry.date(forDayKey: $0.dayKey, calendar: calendar), score: $0.score)
        }
        self.liftWords = Self.top(lift)
        self.weighWords = Self.top(weigh)
        self.headline = Headline(
            entries: self.entries,
            days: days,
            period: period,
            today: todayStart,
            calendar: calendar,
            locale: locale
        ).text
    }

    /// Most frequent first; ties alphabetically so the order is stable.
    private static func top(_ counts: [String: Int]) -> [WordCount] {
        counts
            .map { WordCount(word: $0.key, count: $0.value) }
            .sorted { $0.count != $1.count ? $0.count > $1.count : $0.word < $1.word }
            .prefix(maxWords)
            .map { $0 }
    }
}

extension InsightsSummary {
    init(journal: [JournalEntry], period: InsightsPeriod, today: Date = .now, calendar: Calendar = .current) {
        self.init(
            entries: journal.map { InsightsEntry(dayKey: $0.dayKey, text: $0.text, score: $0.score) },
            period: period,
            today: today,
            calendar: calendar
        )
    }
}

/// The serif line at the top of Insights. A small fixed rule set; it only says
/// what the entries show, and says nothing when there are too few of them.
private struct Headline {
    static let minimumEntries = 3
    /// Mean score change between the halves of the period that counts as a trend.
    static let trendThreshold = 0.4
    /// Share of entries one mood needs to be called "mostly".
    static let dominantShare = 0.6

    let entries: [InsightsSummary.Day]
    let days: [Date]
    let period: InsightsPeriod
    let today: Date
    let calendar: Calendar
    let locale: Locale

    var text: String {
        if entries.isEmpty { return "Nothing written this \(period.noun)" }
        guard entries.count >= Self.minimumEntries else { return "Not enough entries yet" }
        return stretch ?? trend ?? dominant ?? mixed
    }

    /// The latest entries, on consecutive days up to today or yesterday, share a warm or low mood.
    private var stretch: String? {
        guard let last = entries.last, last.mood != .even, offset(of: last.date) <= 1 else { return nil }
        var start = last
        for day in entries.reversed().dropFirst() {
            guard day.mood == last.mood, offset(of: day.date) == offset(of: start.date) + 1 else { break }
            start = day
        }
        let length = offset(of: start.date) - offset(of: last.date) + 1
        // A run through every entry is not a stretch; `dominant` names it.
        guard length >= Self.minimumEntries, length < entries.count else { return nil }
        let since = name(of: start.date, preposition: false)
        return last.mood == .low ? "A low stretch since \(since)" : "A warm run since \(since)"
    }

    /// The second half of the period reads clearly brighter or heavier than the first.
    private var trend: String? {
        let half = days.count / 2
        let first = entries.filter { index(of: $0.date) < half }.map(\.score)
        let second = entries.filter { index(of: $0.date) >= half }.map(\.score)
        guard first.count >= 2, second.count >= 2 else { return nil }
        let change = mean(second) - mean(first)
        if change >= Self.trendThreshold { return "Brighter as the \(period.noun) went on" }
        if change <= -Self.trendThreshold { return "Heavier as the \(period.noun) went on" }
        return nil
    }

    private var dominant: String? {
        let counts = Dictionary(grouping: entries, by: \.mood).mapValues(\.count)
        guard let top = counts.max(by: { $0.value < $1.value }),
              counts.values.filter({ $0 == top.value }).count == 1,
              Double(top.value) / Double(entries.count) >= Self.dominantShare
        else { return nil }

        let lows = entries.filter { $0.mood == .low }
        let warms = entries.filter { $0.mood == .warm }

        if top.value == entries.count {
            let every = entries.count == days.count ? "every day this \(period.noun)" : "every day you wrote"
            switch top.key {
            case .warm: return "Warm \(every)"
            case .even: return "Even and steady"
            case .low: return "Low \(every)"
            }
        }

        switch top.key {
        case .warm:
            return "Mostly warm" + lowSuffix(lows)
        case .even:
            return "Mostly even" + (lows.isEmpty ? warmSuffix(warms) : lowSuffix(lows))
        case .low:
            return "Mostly low" + warmSuffix(warms)
        }
    }

    private var mixed: String {
        let counts = Dictionary(grouping: entries, by: \.mood).mapValues(\.count)
        let present = Mood.allCases.filter { counts[$0, default: 0] > 0 }
        let largest = counts.values.max() ?? 0
        if present.count == 3, Double(largest) / Double(entries.count) < 0.45 {
            return "Warm, even and low in turns"
        }
        let topTwo = present
            .sorted { counts[$0, default: 0] > counts[$1, default: 0] }
            .prefix(2)
        let ordered = Mood.allCases.filter { topTwo.contains($0) }
        guard ordered.count == 2 else { return "A mixed \(period.noun)" }
        return "A mix of \(ordered[0].title.lowercased()) and \(ordered[1].title.lowercased()) days"
    }

    private func lowSuffix(_ lows: [InsightsSummary.Day]) -> String {
        switch lows.count {
        case 0: ""
        case 1: ", with a dip \(name(of: lows[0].date, preposition: true))"
        default: ", with \(spelled(lows.count)) low days"
        }
    }

    private func warmSuffix(_ warms: [InsightsSummary.Day]) -> String {
        switch warms.count {
        case 0: ""
        case 1: ", with a bright spot \(name(of: warms[0].date, preposition: true))"
        default: ", with \(spelled(warms.count)) warm days"
        }
    }

    // MARK: Days

    /// Days before today: 0 for today.
    private func offset(of date: Date) -> Int {
        calendar.dateComponents([.day], from: today, to: calendar.startOfDay(for: date)).day.map { -$0 } ?? 0
    }

    private func index(of date: Date) -> Int {
        days.count - 1 - offset(of: date)
    }

    /// "today", "yesterday", "on Tuesday", or "on 14 October" when a weekday would be ambiguous.
    private func name(of date: Date, preposition: Bool) -> String {
        let days = offset(of: date)
        if days == 0 { return "today" }
        if days == 1 { return "yesterday" }
        var style = days <= 5
            ? Date.FormatStyle().weekday(.wide)
            : Date.FormatStyle().day().month(.wide)
        style.calendar = calendar
        style.timeZone = calendar.timeZone
        style.locale = locale
        let name = date.formatted(style)
        return preposition ? "on \(name)" : name
    }

    private func spelled(_ number: Int) -> String {
        let words = [2: "two", 3: "three", 4: "four", 5: "five", 6: "six", 7: "seven", 8: "eight", 9: "nine"]
        return words[number] ?? "\(number)"
    }

    private func mean(_ values: [Double]) -> Double {
        values.reduce(0, +) / Double(values.count)
    }
}
