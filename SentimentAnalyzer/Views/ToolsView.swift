//
//  ToolsView.swift
//  SentimentAnalyzer
//
//  Created by Никита Сторчай on 03.12.2025.
//

import SwiftUI

import SwiftUI

struct ToolsView: View {
    @State private var importedText: String = ""
    @State private var showImporter = false
    @State private var showShareSheet = false
    @State private var generatedImage: UIImage? = nil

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

                VStack{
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
                                    action: { pasteFromClipboard() }
                                )

                                ToolCard(
                                    title: "Write Manually",
                                    subtitle: "Open editor to input custom text",
                                    systemImage: "square.and.pencil",
                                    action: { importedText = ""; }
                                )
                            }
                            .padding(.horizontal)

                            sectionHeader("Export")

                            VStack(spacing: 18) {
                                ToolCard(
                                    title: "Export to PDF",
                                    subtitle: "Generate a shareable PDF report",
                                    systemImage: "doc.richtext",
                                    action: { generatePDF() }
                                )

                                ToolCard(
                                    title: "Export as Image",
                                    subtitle: "Create PNG preview for sharing",
                                    systemImage: "photo",
                                    action: { generateImage() }
                                )

                                ToolCard(
                                    title: "Share",
                                    subtitle: "Share imported or generated content",
                                    systemImage: "square.and.arrow.up",
                                    action: { showShareSheet = true }
                                )
                            }
                            .padding(.horizontal)

                            Spacer(minLength: 40)
                        }
                        .padding(.top, 18)
                    }
                }
                .padding(.bottom, 18)
                .navigationTitle("Tools")
                .navigationBarTitleDisplayMode(.large)
            }
            .fileImporter(
                isPresented: $showImporter,
                allowedContentTypes: [.plainText]
            ) { result in
                handleFileImport(result)
            }
            .sheet(isPresented: $showShareSheet) {
                if let img = generatedImage {
                    ShareSheet(activityItems: [img])
                }
            }
        }
    }

    func pasteFromClipboard() {
        if let text = UIPasteboard.general.string {
            importedText = text
        }
    }

    func generatePDF() {
        print("Generating PDF…")
    }

    func generateImage() {
        print("Generating image…")
    }

    func handleFileImport(_ result: Result<URL, Error>) {
        switch result {
        case .success(let url):
            if let text = try? String(contentsOf: url) {
                importedText = text
            }
        case .failure(let error):
            print("Import failed:", error)
        }
    }
}

@ViewBuilder
func sectionHeader(_ title: String) -> some View {
    HStack {
        Text(title)
            .font(.title3.weight(.semibold))
            .foregroundColor(.primary.opacity(0.9))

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
        Button {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                action()
            }
        } label: {
            HStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [.orange, .red],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 48, height: 48)
                        .shadow(color: .black.opacity(0.15), radius: 8, x: 0, y: 3)

                    Image(systemName: systemImage)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(.white)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.headline)
                        .foregroundColor(.primary)

                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundColor(.primary.opacity(0.75))
                        .lineLimit(2)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.primary.opacity(0.6))
            }
            .padding(16)
            .background(
                .ultraThinMaterial,
                in: RoundedRectangle(cornerRadius: 22, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(Color.white.opacity(0.1), lineWidth: 1)
            )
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
