//
//  Scorer.swift
//  SentimentAnalyzer
//
//  Created by Никита Сторчай on 29.11.2025.
//

import Foundation
import NaturalLanguage

/// Reads the mood of a text on the device.
///
/// The score blends two signals: Apple's `NLTagger` sentence sentiment, averaged over
/// the sentences, and the balance of bright and heavy words from `MoodLexicon`.
/// The tagger alone leans negative on everyday sentences ("Planning to review PRs after
/// lunch" scores −0.6), so it is damped when the text has no mood words and outweighed
/// by their balance when it has some.
struct Scorer {
    func read(_ text: String) -> MoodReading {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return .empty }

        let model = taggerScore(trimmed)
        let words = MoodLexicon.scan(trimmed)
        let hits = words.bright.count + words.heavy.count

        let score: Double
        if hits == 0 {
            score = 0.3 * model
        } else {
            let balance = Double(words.bright.count - words.heavy.count) / Double(hits)
            score = 0.35 * model + 0.65 * balance
        }
        return MoodReading(
            score: max(-1, min(1, score)),
            brightWords: words.bright,
            heavyWords: words.heavy
        )
    }

    func score(_ text: String) -> Double {
        read(text).score
    }

    /// Mean `NLTagger` sentence score in -1...1.
    private func taggerScore(_ text: String) -> Double {
        let tagger = NLTagger(tagSchemes: [.sentimentScore])
        tagger.string = text
        var scores: [Double] = []
        tagger.enumerateTags(
            in: text.startIndex..<text.endIndex,
            unit: .sentence,
            scheme: .sentimentScore,
            options: [.omitWhitespace]
        ) { tag, _ in
            scores.append(tag.flatMap { Double($0.rawValue) } ?? 0)
            return true
        }
        return scores.isEmpty ? 0 : scores.reduce(0, +) / Double(scores.count)
    }
}
