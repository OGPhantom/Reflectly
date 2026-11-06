//
//  MoodLexicon.swift
//  SentimentAnalyzer
//

import Foundation

/// A small hand-made list of English mood words.
///
/// Apple's `NLTagger` scores sentences but not single words (it rates "happy" as
/// negative on its own), so the words the diary highlights come from this list.
enum MoodLexicon {
    static let bright: Set<String> = [
        "amazing", "awesome", "beautiful", "best", "better", "blessed", "bright", "calm", "celebrate",
        "celebrated", "cheerful", "comfortable", "confident", "cozy", "delicious", "delighted", "easy",
        "energized", "enjoy", "enjoyed", "excellent", "excited", "fantastic", "finished", "fun", "glad",
        "good", "grateful", "great", "happy", "healthy", "helpful", "hope", "hopeful", "inspired", "joy",
        "kind", "laugh", "laughed", "lovely", "love", "loved", "loves", "lucky", "nice", "peaceful",
        "perfect", "playful", "positive", "productive", "promoted", "proud", "relaxed", "relieved", "rested", "smile",
        "smiled", "success", "sunny", "supportive", "sweet", "thankful", "warm", "win", "won", "wonderful",
    ]

    static let heavy: Set<String> = [
        "afraid", "alone", "angry", "annoyed", "anxious", "argued", "argument", "awful", "bad", "bored",
        "broke", "broken", "bug", "bugs", "burned", "burnout", "cried", "cry", "crash", "crashed", "crashes", "deadline", "depressed",
        "disappointed", "drained", "exhausted", "failed", "fear", "frustrated", "guilty", "hate", "hated",
        "headache", "hurt", "ill", "lonely", "lost", "mad", "miss", "missed", "nervous", "overwhelmed",
        "pain", "panic", "poor", "rejected", "sad", "scared", "sick", "sleepless", "stress", "stressed",
        "stressful", "terrible", "tired", "upset", "worried", "worry", "worse", "worst",
    ]

    static let negations: Set<String> = ["not", "never", "no", "cannot", "without"]

    /// Bright and heavy words of `text` in order. A word right after a negation
    /// ("not happy") counts on the other side.
    static func scan(_ text: String) -> (bright: [String], heavy: [String]) {
        let words = tokens(in: text)
        var bright: [String] = []
        var heavy: [String] = []
        for (index, word) in words.enumerated() {
            let previous = index > 0 ? words[index - 1] : ""
            let negated = negations.contains(previous) || previous.hasSuffix("n't")
            if self.bright.contains(word) {
                negated ? heavy.append(word) : bright.append(word)
            } else if self.heavy.contains(word) {
                negated ? bright.append(word) : heavy.append(word)
            }
        }
        return (bright, heavy)
    }

    /// Lowercased words; apostrophes stay inside words so "don't" is one word.
    static func tokens(in text: String) -> [String] {
        let normalized = text.lowercased().replacingOccurrences(of: "\u{2019}", with: "'")
        return normalized
            .split { !($0.isLetter || $0 == "'") }
            .map { $0.trimmingCharacters(in: CharacterSet(charactersIn: "'")) }
            .filter { !$0.isEmpty }
    }
}
