//
//  HighlightedText.swift
//  SentimentAnalyzer
//

import SwiftUI

extension MoodLexicon {
    /// `text` with bright words tinted amber and heavy words tinted blue, using the
    /// same negation rule as `scan`. Words also get a bold weight, so the
    /// highlight does not rely on colour alone.
    static func highlighted(_ text: String) -> AttributedString {
        var result = AttributedString(text)
        let normalized = text.replacingOccurrences(of: "\u{2019}", with: "'")
        var previous = ""

        // Replacing ’ with ' keeps the character count, so offsets map one to one.
        normalized.enumerateSubstrings(in: normalized.startIndex..., options: .byWords) { substring, wordRange, _, _ in
            guard let substring else { return }
            let word = substring.lowercased()
            let negated = negations.contains(previous) || previous.hasSuffix("n't")
            previous = word

            let isBrightWord = bright.contains(word)
            guard isBrightWord || heavy.contains(word) else { return }
            let offset = normalized.distance(from: normalized.startIndex, to: wordRange.lowerBound)
            let length = normalized.distance(from: wordRange.lowerBound, to: wordRange.upperBound)
            let lower = result.characters.index(result.startIndex, offsetBy: offset)
            let upper = result.characters.index(lower, offsetBy: length)
            let range = lower..<upper

            let isBright = negated ? !isBrightWord : isBrightWord
            let tint = isBright ? DiaryTheme.warm : DiaryTheme.low
            result[range].backgroundColor = tint.opacity(isBright ? 0.32 : 0.22)
            result[range].inlinePresentationIntent = .stronglyEmphasized
        }
        return result
    }
}
