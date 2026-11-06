//
//  ReportExporter.swift
//  SentimentAnalyzer
//

import SwiftUI

/// Renders a sentiment report to a PDF or PNG file in the temporary directory.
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

        var errorDescription: String? { "The report could not be rendered." }
    }

    static func export(text: String, analysis: SentimentAnalysis, format: Format) throws -> URL {
        let report = ReportView(text: text, analysis: analysis, date: .now)
            .frame(width: 612)
            .environment(\.colorScheme, .light)

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("Sentiment Report.\(format.fileExtension)")
        try? FileManager.default.removeItem(at: url)

        let renderer = ImageRenderer(content: report)
        renderer.proposedSize = ProposedViewSize(width: 612, height: nil)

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

/// Printable layout of one analysed text.
private struct ReportView: View {
    /// Longer texts are cut so the report stays a readable page instead of a giant one.
    static let maxTextLength = 3000

    let text: String
    let analysis: SentimentAnalysis
    let date: Date

    private var isTruncated: Bool { text.count > Self.maxTextLength }

    private var shownText: String {
        guard isTruncated else { return text }
        let prefix = text.prefix(Self.maxTextLength)
        return String(prefix).trimmingCharacters(in: .whitespacesAndNewlines) + "…"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Sentiment Report")
                    .font(.largeTitle.weight(.bold))
                Text(date.formatted(date: .long, time: .shortened))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            AnalysisCardView(analysis: analysis)

            VStack(alignment: .leading, spacing: 8) {
                Text("Analyzed text")
                    .font(.headline)
                Text(shownText)
                    .font(.body)
                    .fixedSize(horizontal: false, vertical: true)
                if isTruncated {
                    Text("(truncated)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }

            Divider()

            Text("Sentiment Analyzer")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding(40)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.background)
    }
}
