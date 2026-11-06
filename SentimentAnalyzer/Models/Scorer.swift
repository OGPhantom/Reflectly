//
//  Scorer.swift
//  SentimentAnalyzer
//
//  Created by Никита Сторчай on 29.11.2025.
//

import Foundation
import NaturalLanguage

struct Scorer {
    let tagger = NLTagger(tagSchemes: [.sentimentScore])

    func score(_ text: String) -> Double {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !trimmed.isEmpty else { return 0 }

        tagger.string = trimmed
        let range = trimmed.startIndex..<trimmed.endIndex

        var scores: [Double] = []

        tagger.enumerateTags(
            in: range,
            unit: .sentence,
            scheme: .sentimentScore,
            options: [.omitWhitespace, .omitPunctuation]
        ) { tag, _ in
            if let raw = tag?.rawValue, let value = Double(raw) {
                scores.append(value)
            } else {
                scores.append(0)
            }
            return true
        }

        var baseScore = scores.isEmpty ? 0 : scores.reduce(0, +) / Double(scores.count)

        // Word-level matching, so "ok" does not match "book" and "sad" does not match "crusade".
        let words = Self.words(in: trimmed)

        let positiveLex: Set = ["good", "great", "amazing", "awesome", "fantastic", "love", "loved", "loves", "excellent", "happy", "perfect"]
        let negativeLex: Set = ["bad", "terrible", "awful", "hate", "hated", "hates", "horrible", "worst", "sad", "poor"]

        let mildNeutralBoostWords: Set = ["ok", "fine", "alright", "okay"]

        let hasIntensifier = !words.isDisjoint(with: ["very", "really", "super"])

        let hasNegation = words.contains { word in
            ["not", "never", "no", "cannot"].contains(word) || word.hasSuffix("n't")
        }

        func containsAny(_ list: Set<String>) -> Bool {
            !words.isDisjoint(with: list)
        }

        if containsAny(mildNeutralBoostWords) && !hasNegation {
            baseScore += 0.05
        }

        if trimmed.count <= 20 {
            if containsAny(positiveLex) {
                return hasIntensifier ? 1.0 : 0.8
            }
            if containsAny(negativeLex) {
                return hasIntensifier ? -1.0 : -0.8
            }
        }

        if hasNegation {
            if containsAny(positiveLex) {
                baseScore -= 0.4
            } else if containsAny(negativeLex) {
                baseScore += 0.4
            }
        }

        if containsAny(positiveLex) {
            baseScore += hasIntensifier ? 0.6 : 0.3
        }

        if containsAny(negativeLex) {
            baseScore -= hasIntensifier ? 0.6 : 0.3
        }

        return max(-1, min(1, baseScore))
    }

    /// Lowercased words of `text`; apostrophes stay inside words so "don't" is one word.
    static func words(in text: String) -> Set<String> {
        let normalized = text.lowercased().replacingOccurrences(of: "\u{2019}", with: "'")
        let parts = normalized.split { !($0.isLetter || $0 == "'") }
        return Set(parts.map { $0.trimmingCharacters(in: CharacterSet(charactersIn: "'")) }.filter { !$0.isEmpty })
    }
}
