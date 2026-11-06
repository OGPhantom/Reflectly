//
//  ToolsView.swift
//  SentimentAnalyzer
//
//  Created by Никита Сторчай on 07.12.2025.
//

import SwiftUI
import UniformTypeIdentifiers

struct ToolsView: View {
    @State private var text = ""
    @State private var analysis: SentimentAnalysis?
    @State private var showImporter = false
    @State private var shareItem: ShareItem?
    @State private var errorMessage: String?

    @FocusState private var isEditorFocused: Bool

    private var trimmedText: String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Theme.sectionSpacing) {
                    section("Import") {
                        VStack(spacing: 0) {
                            ToolRow(title: "Import .txt File", systemImage: "doc.text") {
                                showImporter = true
                            }
                            RowDivider()
                            ToolRow(title: "Paste from Clipboard", systemImage: "doc.on.clipboard", action: pasteFromClipboard)
                            RowDivider()
                            ToolRow(title: "Write Manually", systemImage: "square.and.pencil") {
                                isEditorFocused = true
                            }
                        }
                        .card(padding: 0)
                        .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
                    }

                    section("Text") {
                        editorCard
                    }

                    if let analysis {
                        AnalysisCardView(analysis: analysis)

                        section("Export") {
                            VStack(spacing: 0) {
                                ToolRow(title: "Export to PDF", systemImage: "doc.richtext") {
                                    export(as: .pdf)
                                }
                                RowDivider()
                                ToolRow(title: "Export as Image", systemImage: "photo") {
                                    export(as: .png)
                                }
                            }
                            .card(padding: 0)
                            .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
                        }
                    }
                }
                .padding(.horizontal, Theme.padding)
                .padding(.top, 8)
                .padding(.bottom, Theme.sectionSpacing)
            }
            .scrollDismissesKeyboard(.interactively)
            .screenBackground()
            .navigationTitle("Tools")
            .navigationBarTitleDisplayMode(.large)
            .fileImporter(isPresented: $showImporter, allowedContentTypes: [.plainText], onCompletion: handleFileImport)
            .sheet(item: $shareItem) { item in
                // Cleared when the sheet finishes, so the same export can open it again.
                ShareSheet(activityItems: [item.url]) { shareItem = nil }
                    .presentationDetents([.medium, .large])
            }
            .alert("Something went wrong", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
            .onChange(of: text) {
                // A result always describes the text currently in the editor.
                if analysis != nil { analysis = nil }
            }
        }
    }

    /// Section title above its content.
    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(title)
            content()
        }
    }

    private var editorCard: some View {
        VStack(spacing: 12) {
            ZStack(alignment: .topLeading) {
                TextEditor(text: $text)
                    .font(.body)
                    .scrollContentBackground(.hidden)
                    .padding(8)
                    .focused($isEditorFocused)
                    .accessibilityLabel("Text to analyze")

                if text.isEmpty {
                    // Aligned with the editor's own text inset.
                    Text("Import, paste or type a text to analyze…")
                        .font(.body)
                        .foregroundStyle(.tertiary)
                        .padding(.horizontal, 13)
                        .padding(.vertical, 16)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
            .frame(height: 180)
            .background(Theme.fieldBackground, in: RoundedRectangle(cornerRadius: 14, style: .continuous))

            Button(action: analyze) {
                Label("Analyze Text", systemImage: "waveform.and.magnifyingglass")
            }
            .buttonStyle(.primary)
            .disabled(trimmedText.isEmpty)
        }
        .card()
    }

    // MARK: - Actions

    private func analyze() {
        let result = SentimentAnalysis(text: trimmedText)
        isEditorFocused = false
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
            analysis = result
        }
    }

    private func pasteFromClipboard() {
        // `hasStrings` does not trigger the paste permission prompt; reading `string` does.
        guard UIPasteboard.general.hasStrings else {
            errorMessage = "The clipboard has no text."
            return
        }
        // Nil when the person declines the paste prompt: nothing to report then.
        guard let pasted = UIPasteboard.general.string, !pasted.isEmpty else { return }
        text = pasted
    }

    /// Larger files make the editor and the report unusable.
    private static let maxImportBytes = 1_000_000

    private func handleFileImport(_ result: Result<URL, Error>) {
        do {
            let url = try result.get()
            let accessing = url.startAccessingSecurityScopedResource()
            defer { if accessing { url.stopAccessingSecurityScopedResource() } }

            if let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize, size > Self.maxImportBytes {
                errorMessage = "The file is larger than 1 MB. Choose a smaller text file."
                return
            }
            text = try Self.readText(at: url)
        } catch {
            errorMessage = "Couldn't read the file: \(error.localizedDescription)"
        }
    }

    /// Reads a text file in its detected encoding, falling back to Windows-1251, then Latin-1.
    private static func readText(at url: URL) throws -> String {
        var detected = String.Encoding.utf8
        if let text = try? String(contentsOf: url, usedEncoding: &detected) {
            return text
        }
        if let text = try? String(contentsOf: url, encoding: .windowsCP1251) {
            return text
        }
        return try String(contentsOf: url, encoding: .isoLatin1)
    }

    private func export(as format: ReportExporter.Format) {
        guard let analysis else { return }
        do {
            let url = try ReportExporter.export(text: trimmedText, analysis: analysis, format: format)
            shareItem = ShareItem(url: url)
        } catch {
            errorMessage = "Couldn't create the report: \(error.localizedDescription)"
        }
    }
}

private struct ShareItem: Identifiable {
    let id = UUID()
    let url: URL
}

/// Settings-style row: tinted icon, title, chevron.
private struct ToolRow: View {
    let title: String
    let systemImage: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: systemImage)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.accent)
                    .frame(width: 30, height: 30)
                    .background(Theme.accent.opacity(0.15), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .accessibilityHidden(true)

                Text(title)
                    .font(.body)
                    .foregroundStyle(.primary)

                Spacer(minLength: 8)

                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, Theme.padding)
            .padding(.vertical, 8)
            .frame(minHeight: 52)
            .contentShape(Rectangle())
        }
        .buttonStyle(RowButtonStyle())
    }
}

/// Highlights a row while pressed, like a list cell.
private struct RowButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(configuration.isPressed ? Color(.systemFill) : Color.clear)
    }
}

/// Divider inset to start after the row icon.
private struct RowDivider: View {
    var body: some View {
        Divider()
            .padding(.leading, Theme.padding + 30 + 12)
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let activityItems: [Any]
    /// Called when the share sheet finishes, whether or not anything was shared.
    var onComplete: () -> Void = {}

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
        controller.completionWithItemsHandler = { _, _, _, _ in onComplete() }
        return controller
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

#Preview {
    ToolsView()
}
