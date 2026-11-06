//
//  Theme.swift
//  SentimentAnalyzer
//
//  The app's small design system. Every screen uses these tokens instead of
//  its own colours, fonts and shapes.
//
//  - Background: the system grouped background; content sits on cards.
//  - One accent colour (indigo) for buttons, selection and the tab bar.
//  - Sentiment colours (green / gray / red) are only used for data.
//  - System text styles so Dynamic Type works; numbers use the rounded design.
//

import SwiftUI

enum Theme {
    static let accent = Color.indigo

    static let background = Color(.systemGroupedBackground)
    static let cardBackground = Color(.secondarySystemGroupedBackground)
    static let fieldBackground = Color(.tertiarySystemGroupedBackground)

    static let cornerRadius: CGFloat = 20
    static let smallCornerRadius: CGFloat = 12
    static let padding: CGFloat = 16
    static let sectionSpacing: CGFloat = 24
}

extension View {
    /// Content block on the grouped background.
    func card(padding: CGFloat = Theme.padding) -> some View {
        self
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.cardBackground, in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
    }

    /// Screen background used by every tab.
    func screenBackground() -> some View {
        self.background(Theme.background.ignoresSafeArea())
    }
}

/// Section title above a card, in the style of iOS Settings.
struct SectionTitle: View {
    let title: String

    init(_ title: String) {
        self.title = title
    }

    var body: some View {
        Text(title)
            .font(.title3.weight(.semibold))
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}

/// The one prominent action on a screen: full width, accent filled.
struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(
                Theme.accent.opacity(isEnabled ? 1 : 0.4),
                in: RoundedRectangle(cornerRadius: 14, style: .continuous)
            )
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

extension ButtonStyle where Self == PrimaryButtonStyle {
    static var primary: PrimaryButtonStyle { PrimaryButtonStyle() }
}

/// Round badge with the sentiment's symbol, used in rows and cards.
struct SentimentBadge: View {
    let sentiment: Sentiment
    var size: CGFloat = 36

    var body: some View {
        Image(systemName: sentiment.icon)
            .font(.system(size: size * 0.42, weight: .bold))
            .foregroundStyle(sentiment.sentimentColor)
            .frame(width: size, height: size)
            .background(sentiment.sentimentColor.opacity(0.15), in: Circle())
            .accessibilityHidden(true)
    }
}
