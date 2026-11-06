//
//  DiaryTheme.swift
//  SentimentAnalyzer
//
//  The look of the diary: warm paper, dark ink, a serif for what people write,
//  and three mood colours (amber, sand, blue) used for moods only.
//

import SwiftUI
import UIKit

enum DiaryTheme {
    // MARK: Colours (light / dark)

    /// Page background: warm paper.
    static let paper = dynamic(light: 0xF6F1EA, dark: 0x1A1714)
    /// Slightly lifted surface for cards and fields.
    static let card = dynamic(light: 0xFFFDF9, dark: 0x25211D)
    /// Main text.
    static let ink = dynamic(light: 0x1F1B16, dark: 0xF3EDE4)
    /// Secondary text; 4.5:1 or better on `paper` in both modes.
    static let inkSecondary = dynamic(light: 0x6B6156, dark: 0xB3A898)
    /// Hairlines and empty day outlines.
    static let line = dynamic(light: 0x1F1B16, dark: 0xF3EDE4, alpha: 0.10)

    /// Mood colours. Amber and blue differ in lightness too, not only hue.
    static let warm = dynamic(light: 0xE9A23B, dark: 0xF0B254)
    static let even = dynamic(light: 0xCFC5B8, dark: 0x6E665D)
    static let low = dynamic(light: 0x4F6BD8, dark: 0x7088E6)

    // MARK: Type

    /// Serif (New York) for titles and for the user's own words.
    static func serif(_ style: Font.TextStyle, weight: Font.Weight = .regular) -> Font {
        .system(style, design: .serif).weight(weight)
    }

    /// Small spaced capitals above a title, e.g. "FRIDAY, 6 NOVEMBER".
    static let overline = Font.footnote.weight(.semibold)

    // MARK: Shape

    static let cornerRadius: CGFloat = 22
    static let padding: CGFloat = 20

    private static func dynamic(light: UInt32, dark: UInt32, alpha: CGFloat = 1) -> Color {
        Color(UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(
                red: CGFloat((hex >> 16) & 0xFF) / 255,
                green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255,
                alpha: alpha
            )
        })
    }
}

extension View {
    /// Card on the paper background.
    func diaryCard(padding: CGFloat = DiaryTheme.padding) -> some View {
        self
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(DiaryTheme.card, in: RoundedRectangle(cornerRadius: DiaryTheme.cornerRadius, style: .continuous))
    }
}
