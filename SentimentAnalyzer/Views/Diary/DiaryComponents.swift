//
//  DiaryComponents.swift
//  SentimentAnalyzer
//
//  Small pieces shared by the Diary tab, the entry page and the exported report.
//

import SwiftUI
import UIKit

// MARK: - Mood fill

extension Mood {
    /// Opacity of a mood fill: stronger for a clearer mood (|score| 0…0.8 → 0.55…1).
    static func fillOpacity(for score: Double) -> Double {
        0.55 + 0.45 * min(1, abs(score) / 0.8)
    }
}

/// Picks dark or light text for a mood fill composited over the paper, by contrast.
enum MoodInk {
    private static let dark = Color(red: 0x1F / 255, green: 0x1B / 255, blue: 0x16 / 255)
    private static let light = Color.white

    static func color(for mood: Mood, opacity: Double, in environment: EnvironmentValues) -> Color {
        let fill = mood.color.resolve(in: environment)
        let paper = DiaryTheme.paper.resolve(in: environment)
        let a = Float(opacity)
        // Color.Resolved components are linear sRGB, so blending and luminance are direct.
        let r = a * fill.red + (1 - a) * paper.red
        let g = a * fill.green + (1 - a) * paper.green
        let b = a * fill.blue + (1 - a) * paper.blue
        let luminance = Double(0.2126 * r + 0.7152 * g + 0.0722 * b)
        let darkContrast = (luminance + 0.05) / 0.062
        let lightContrast = 1.05 / (luminance + 0.05)
        return darkContrast >= lightContrast ? dark : light
    }
}

// MARK: - Dates

enum DiaryDates {
    /// "TODAY", "YESTERDAY" or "THURSDAY 5" (upper-cased by the caller).
    static func dayName(for dayKey: Int, calendar: Calendar = .current, now: Date = .now) -> String {
        let todayKey = JournalEntry.dayKey(for: now, calendar: calendar)
        if dayKey == todayKey { return String(localized: "Today") }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now),
           JournalEntry.dayKey(for: yesterday, calendar: calendar) == dayKey {
            return String(localized: "Yesterday")
        }
        let date = JournalEntry.date(forDayKey: dayKey, calendar: calendar)
        let weekday = date.formatted(.dateTime.weekday(.wide))
        return "\(weekday) \(dayKey % 100)"
    }

    /// "5 November", or "5 November 2025" outside the current year.
    static func title(for dayKey: Int, calendar: Calendar = .current, now: Date = .now) -> String {
        let date = JournalEntry.date(forDayKey: dayKey, calendar: calendar)
        let sameYear = calendar.component(.year, from: now) == dayKey / 10_000
        return sameYear
            ? date.formatted(.dateTime.day().month(.wide))
            : date.formatted(.dateTime.day().month(.wide).year())
    }

    /// "Thursday", for the overline above a title.
    static func weekday(for dayKey: Int, calendar: Calendar = .current) -> String {
        JournalEntry.date(forDayKey: dayKey, calendar: calendar).formatted(.dateTime.weekday(.wide))
    }
}

// MARK: - Mood summary

extension MoodReading {
    /// "2 bright words · 1 heavy", "No mood words".
    var wordSummary: LocalizedStringKey {
        switch (brightWords.count, heavyWords.count) {
        case (0, 0): "No mood words"
        case (let bright, 0): "^[\(bright) bright word](inflect: true)"
        case (0, let heavy): "^[\(heavy) heavy word](inflect: true)"
        case (let bright, let heavy): "^[\(bright) bright word](inflect: true) · \(heavy) heavy"
        }
    }

    /// Distinct words with how often each appears, in first-seen order.
    static func counted(_ words: [String]) -> [(word: String, count: Int)] {
        var order: [String] = []
        var counts: [String: Int] = [:]
        for word in words {
            if counts[word] == nil { order.append(word) }
            counts[word, default: 0] += 1
        }
        return order.map { ($0, counts[$0] ?? 1) }
    }
}

// MARK: - Mood row

/// Orb, "Warm day", word summary and the score, as on the Today screen.
struct DiaryMoodRow: View {
    let reading: MoodReading

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(reading.mood.color)
                .frame(width: 40, height: 40)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text("\(reading.mood.title) day")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(DiaryTheme.ink)
                Text(reading.wordSummary)
                    .font(.footnote)
                    .foregroundStyle(DiaryTheme.inkSecondary)
            }

            Spacer(minLength: 8)

            Text(reading.scoreText)
                .font(DiaryTheme.serif(.title, weight: .semibold))
                .foregroundStyle(DiaryTheme.ink)
                .monospacedDigit()
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Word chips

struct DiaryWordChips: View {
    let title: LocalizedStringKey
    let words: [String]
    let tint: Color
    let tintOpacity: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(DiaryTheme.ink)
                .accessibilityAddTraits(.isHeader)
            DiaryFlowLayout(spacing: 8) {
                ForEach(MoodReading.counted(words), id: \.word) { item in
                    Text(item.count > 1 ? "\(item.word) ×\(item.count)" : item.word)
                        .font(.subheadline)
                        .foregroundStyle(DiaryTheme.ink)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .background(tint.opacity(tintOpacity), in: Capsule())
                        .accessibilityLabel(item.count > 1 ? "\(item.word), \(item.count) times" : item.word)
                }
            }
        }
    }
}

/// Lays children out in rows, wrapping to the next row when one is full.
struct DiaryFlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(width: proposal.width ?? .infinity, subviews: subviews)
        let width = rows.map(\.width).max() ?? 0
        let height = rows.map(\.height).reduce(0, +) + spacing * CGFloat(max(0, rows.count - 1))
        return CGSize(width: proposal.width ?? width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in arrange(width: bounds.width, subviews: subviews) {
            var x = bounds.minX
            for index in row.indices {
                let size = subviews[index].sizeThatFits(ProposedViewSize(width: bounds.width, height: nil))
                subviews[index].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += row.height + spacing
        }
    }

    private struct Row {
        var indices: [Int] = []
        var width: CGFloat = 0
        var height: CGFloat = 0
    }

    private func arrange(width: CGFloat, subviews: Subviews) -> [Row] {
        var rows: [Row] = []
        var current = Row()
        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(ProposedViewSize(width: width, height: nil))
            let needed = current.indices.isEmpty ? size.width : current.width + spacing + size.width
            if needed > width, !current.indices.isEmpty {
                rows.append(current)
                current = Row()
            }
            current.width = current.indices.isEmpty ? size.width : current.width + spacing + size.width
            current.height = max(current.height, size.height)
            current.indices.append(index)
        }
        if !current.indices.isEmpty { rows.append(current) }
        return rows
    }
}

// MARK: - Share sheet

/// A file waiting to be shared; a fresh id lets the same export open again.
struct DiarySharedFile: Identifiable {
    let id = UUID()
    let url: URL
}

struct DiaryActivityView: UIViewControllerRepresentable {
    let url: URL
    let onComplete: () -> Void

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        controller.completionWithItemsHandler = { _, _, _, _ in onComplete() }
        return controller
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
