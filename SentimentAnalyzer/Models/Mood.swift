//
//  Mood.swift
//  SentimentAnalyzer
//

import SwiftUI

/// The three moods the diary shows. Warm is amber, Low is blue: they differ in
/// lightness as well as hue, so they stay apart for colour-blind readers.
enum Mood: String, CaseIterable, Identifiable {
    case warm, even, low

    var id: String { rawValue }

    init(score: Double) {
        if score > 0.2 {
            self = .warm
        } else if score < -0.2 {
            self = .low
        } else {
            self = .even
        }
    }

    /// Short name used in titles: "Warm day".
    var title: String {
        switch self {
        case .warm: "Warm"
        case .even: "Even"
        case .low: "Low"
        }
    }

    var color: Color {
        switch self {
        case .warm: DiaryTheme.warm
        case .even: DiaryTheme.even
        case .low: DiaryTheme.low
        }
    }

    /// SF Symbol for places where colour alone is not enough.
    var symbol: String {
        switch self {
        case .warm: "sun.max.fill"
        case .even: "cloud.fill"
        case .low: "cloud.rain.fill"
        }
    }
}
