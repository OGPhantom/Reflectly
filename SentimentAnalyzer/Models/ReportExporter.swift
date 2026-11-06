//
//  ReportExporter.swift
//  SentimentAnalyzer
//

import SwiftUI

/// Renders one diary entry as a printable page (PDF or PNG) in the temporary directory.
@MainActor
enum ReportExporter {
    enum Format {
        case pdf, png

        var fileExtension: String {
            switch self {
            case .pdf: "pdf"
            case .png: "png"
            }
        }
    }

    enum ExportError: LocalizedError {
        case renderingFailed

        var errorDescription: String? { String(localized: "The page could not be rendered.") }
    }

    /// Page width in points (US Letter).
    static let pageWidth: CGFloat = 612

    static func export(text: String, reading: MoodReading, date: Date, format: Format) throws -> URL {
        let page = DiaryPageView(text: text, reading: reading, date: date)
            .frame(width: pageWidth)
            .environment(\.colorScheme, .light)
            .dynamicTypeSize(.large)

        let day = date.formatted(Date.ISO8601FormatStyle(timeZone: .current).year().month().day())
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("Diary \(day).\(format.fileExtension)")
        try? FileManager.default.removeItem(at: url)

        let renderer = ImageRenderer(content: page)
        renderer.proposedSize = ProposedViewSize(width: pageWidth, height: nil)

        switch format {
        case .png:
            renderer.scale = 2
            guard let data = renderer.uiImage?.pngData() else { throw ExportError.renderingFailed }
            try data.write(to: url)

        case .pdf:
            var rendered = false
            renderer.render { size, draw in
                var box = CGRect(origin: .zero, size: size)
                guard let context = CGContext(url as CFURL, mediaBox: &box, nil) else { return }
                context.beginPDFPage(nil)
                draw(context)
                context.endPDFPage()
                context.closePDF()
                rendered = true
            }
            guard rendered else { throw ExportError.renderingFailed }
        }
        return url
    }
}

/// Printable layout of one entry, in the diary's look.
private struct DiaryPageView: View {
    /// Longer texts are cut so the export stays one readable page.
    static let maxTextLength = 3000

    let text: String
    let reading: MoodReading
    let date: Date

    private var isTruncated: Bool { text.count > Self.maxTextLength }

    private var shownText: String {
        guard isTruncated else { return text }
        return String(text.prefix(Self.maxTextLength)).trimmingCharacters(in: .whitespacesAndNewlines) + "…"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 28) {
            VStack(alignment: .leading, spacing: 6) {
                Text(date.formatted(.dateTime.weekday(.wide)))
                    .font(DiaryTheme.overline)
                    .tracking(0.4)
                    .textCase(.uppercase)
                    .foregroundStyle(DiaryTheme.inkSecondary)
                Text(date.formatted(.dateTime.day().month(.wide).year()))
                    .font(DiaryTheme.serif(.largeTitle, weight: .semibold))
                    .foregroundStyle(DiaryTheme.ink)
            }

            DiaryMoodRow(reading: reading)
                .diaryCard(padding: 16)

            VStack(alignment: .leading, spacing: 8) {
                Text(MoodLexicon.highlighted(shownText))
                    .font(DiaryTheme.serif(.title3))
                    .foregroundStyle(DiaryTheme.ink)
                    .lineSpacing(5)
                    .fixedSize(horizontal: false, vertical: true)
                if isTruncated {
                    Text("Shortened for the page")
                        .font(.footnote)
                        .foregroundStyle(DiaryTheme.inkSecondary)
                }
            }

            if !reading.brightWords.isEmpty {
                DiaryWordChips(title: "Bright words", words: reading.brightWords, tint: DiaryTheme.warm, tintOpacity: 0.28)
            }
            if !reading.heavyWords.isEmpty {
                DiaryWordChips(title: "Heavy words", words: reading.heavyWords, tint: DiaryTheme.low, tintOpacity: 0.18)
            }

            Rectangle()
                .fill(DiaryTheme.line)
                .frame(height: 1)

            Text("Mood Diary")
                .font(DiaryTheme.serif(.footnote))
                .italic()
                .foregroundStyle(DiaryTheme.inkSecondary)
        }
        .padding(48)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(DiaryTheme.paper)
    }
}
