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
            ZStack {
                LinearGradient(
                    colors: [
                        Color(.systemBlue).opacity(0.45),
                        Color(.systemTeal).opacity(0.35),
                        Color(.systemPurple).opacity(0.40)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 28) {
                        sectionHeader("Import Text")

                        VStack(spacing: 18) {
                            ToolCard(
                                title: "Import .txt File",
                                subtitle: "Analyze sentiment of external text files",
                                systemImage: "doc.text",
                                action: { showImporter = true }
                            )

                            ToolCard(
                                title: "Paste from Clipboard",
                                subtitle: "Quickly analyze text you have copied",
                                systemImage: "doc.on.clipboard",
                                action: pasteFromClipboard
                            )

                            ToolCard(
                                title: "Write Manually",
                                subtitle: "Type or edit the text below",
                                systemImage: "square.and.pencil",
                                action: { isEditorFocused = true }
                            )
                        }
                        .padding(.horizontal)

                        sectionHeader("Text")
                        editorSection
                            .padding(.horizontal)

                        if let analysis {
                            AnalysisCardView(analysis: analysis)
                                .padding(.horizontal)

                            sectionHeader("Export")

                            VStack(spacing: 18) {
                                ToolCard(
                                    title: "Export to PDF",
                                    subtitle: "Generate a shareable PDF report",
                                    systemImage: "doc.richtext",
                                    action: { export(as: .pdf) }
                                )

                                ToolCard(
                                    title: "Export as Image",
                                    subtitle: "Create a PNG preview for sharing",
                                    systemImage: "photo",
                                    action: { export(as: .png) }
                                )
                            }
                            .padding(.horizontal)
                        }

                        Spacer(minLength: 40)
                    }
                    .padding(.top, 18)
                }
                .scrollDismissesKeyboard(.interactively)
                .navigationTitle("Tools")
                .navigationBarTitleDisplayMode(.large)
            }
            .fileImporter(isPresented: $showImporter, allowedContentTypes: [.plainText], onCompletion: handleFileImport)
            .sheet(item: $shareItem) { item in
                ShareSheet(activityItems: [item.url])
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

    private var editorSection: some View {
        VStack(spacing: 12) {
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 20)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(Color.white.opacity(0.08), lineWidth: 1)
                    )

                TextEditor(text: $text)
                    .scrollContentBackground(.hidden)
                    .padding(12)
                    .font(.system(size: 16))
                    .focused($isEditorFocused)

                if trimmedText.isEmpty {
                    Text("Import, paste or type a text to analyze…")
                        .font(.system(size: 16))
                        .foregroundStyle(.primary.opacity(0.4))
                        .padding(.horizontal, 18)
                        .padding(.vertical, 20)
                        .allowsHitTesting(false)
                }
            }
            .frame(height: 200)

            Button(action: analyze) {
                HStack {
                    Image(systemName: "waveform.and.magnifyingglass")
                        .font(.system(size: 17, weight: .semibold))
                    Text("Analyze Text")
                        .font(.system(size: 16, weight: .semibold))
                    Spacer()
                }
                .foregroundStyle(.white)
                .padding(.vertical, 12)
                .padding(.horizontal, 16)
                .background(
                    LinearGradient(colors: [.orange, .red], startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: RoundedRectangle(cornerRadius: 18)
                )
            }
            .disabled(trimmedText.isEmpty)
            .opacity(trimmedText.isEmpty ? 0.5 : 1)
        }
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
        guard let pasted = UIPasteboard.general.string, !pasted.isEmpty else {
            errorMessage = "The clipboard has no text."
            return
        }
        text = pasted
    }

    private func handleFileImport(_ result: Result<URL, Error>) {
        do {
            let url = try result.get()
            let accessing = url.startAccessingSecurityScopedResource()
            defer { if accessing { url.stopAccessingSecurityScopedResource() } }
            text = try String(contentsOf: url, encoding: .utf8)
        } catch {
            errorMessage = "Couldn't read the file: \(error.localizedDescription)"
        }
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
    let url: URL
    var id: URL { url }
}

@ViewBuilder
func sectionHeader(_ title: String) -> some View {
    HStack {
        Text(title)
            .font(.title3.weight(.semibold))
            .foregroundStyle(.primary.opacity(0.9))
        Spacer()
    }
    .padding(.horizontal)
    .padding(.top, 6)
}

struct ToolCard: View {
    let title: String
    let subtitle: String
    let systemImage: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(LinearGradient(colors: [.orange, .red], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 48, height: 48)
                        .shadow(color: .black.opacity(0.15), radius: 8, x: 0, y: 3)

                    Image(systemName: systemImage)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(.white)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.headline)
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.primary.opacity(0.75))
                        .lineLimit(2)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.primary.opacity(0.6))
            }
            .padding(16)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(Color.white.opacity(0.1), lineWidth: 1)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let activityItems: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

#Preview {
    ToolsView()
}
