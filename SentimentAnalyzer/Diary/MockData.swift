//
//  MockData.swift
//  SentimentAnalyzer
//
//  Demo diary for screenshots and the simulator. Debug builds only: launch with
//  `-SeedMockData YES` to replace the store with about six weeks of entries, and add
//  `-SeedMockSkipToday YES` to leave today empty. `-ResetStore YES` starts empty.
//

#if DEBUG
import Foundation
import SwiftData

enum MockData {
    static var isRequested: Bool {
        UserDefaults.standard.bool(forKey: "SeedMockData")
    }

    static var isResetRequested: Bool {
        UserDefaults.standard.bool(forKey: "ResetStore")
    }

    /// Deletes every entry, for screenshots of a first launch.
    @MainActor
    static func reset(_ context: ModelContext) {
        try? context.delete(model: JournalEntry.self)
        try? context.save()
    }

    /// Entries for the last days, newest first; `nil` leaves a day empty.
    private static let texts: [String?] = [
        "Had a great walk with friends by the river. Work was stressful in the morning, but I feel really happy tonight.",
        "Deadline moved again, I'm tired of rewriting the same screen. At least the coffee was good.",
        "Quiet day. Read a few chapters and went to bed early.",
        "Finished the release and the team was so supportive. Celebrated with pizza, proud of us.",
        nil,
        "Slept badly, headache all day and I missed the gym. Feeling a bit lonely this week.",
        "Long call with my sister, we laughed a lot. Grateful for her.",
        "Rainy and slow. Cleaned the apartment, cooked soup, nothing special.",
        "The client loved the demo! Relieved after weeks of stress.",
        "Argued with a friend about something silly and I still feel upset about it.",
        nil,
        "Sunny morning run, felt energized and productive all day.",
        "Too many meetings, exhausted and nothing got done.",
        "Tried a new recipe, it was delicious. Calm evening with a movie.",
        "Worried about money this month, need to plan better.",
        "Visited the museum, beautiful exhibition, felt inspired.",
        nil,
        "Normal workday, fixed a few small issues and answered emails.",
        "Got good news about the apartment, so excited!",
        "Feeling sick, stayed in bed most of the day.",
        "Coffee with an old colleague, nice to catch up and share plans.",
        "Overwhelmed by the to-do list, anxious before tomorrow's review.",
        "The review went well, my lead was kind and helpful.",
        nil,
        "Walked in the park, peaceful and relaxed.",
        "Bug in production at night, frustrated and drained.",
        "Lazy Sunday, a little bored but rested.",
        "Won the board game night with friends, so much fun.",
        "Missed the train and was late for the meeting, terrible start.",
        "Planned the next sprint, okay day overall.",
        "Birthday dinner with family, lovely and warm.",
        nil,
        "Long flight, tired but glad to be home.",
        "First snow outside, cozy evening with tea.",
        "Disappointed that the trip was cancelled.",
        "Learned something new about SwiftUI animations, felt proud.",
        "Busy but good day, everything went to plan.",
        "Stressed about the presentation, could not focus.",
        "Presentation went great, people asked lots of questions.",
        "Quiet evening, wrote some notes and went to sleep.",
    ]

    /// Replaces every entry with the demo diary ending today.
    @MainActor
    static func seed(into context: ModelContext, calendar: Calendar = .current) {
        try? context.delete(model: JournalEntry.self)
        let scorer = Scorer()
        let today = calendar.startOfDay(for: .now)
        for (offset, text) in texts.enumerated() {
            guard let text, let day = calendar.date(byAdding: .day, value: -offset, to: today) else { continue }
            if offset == 0 && UserDefaults.standard.bool(forKey: "SeedMockSkipToday") { continue }
            let key = JournalEntry.dayKey(for: day, calendar: calendar)
            context.insert(JournalEntry(dayKey: key, text: text, score: scorer.score(text)))
        }
        try? context.save()
    }
}
#endif
