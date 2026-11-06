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

        let positiveLex = ["good", "great", "amazing", "awesome", "fantastic", "love", "excellent", "happy", "perfect"]
        let negativeLex = ["bad", "terrible", "awful", "hate", "horrible", "worst", "sad", "poor"]

        let mildNeutralBoostWords = ["ok", "fine", "alright", "okay"]

        let hasIntensifier = trimmed.contains("very ") || trimmed.contains("really ") || trimmed.contains("super ")

        let hasNegation = trimmed.contains("not ") || trimmed.contains("n't ")

        func containsAny(_ list: [String]) -> Bool {
            list.contains { trimmed.contains($0) }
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
}


