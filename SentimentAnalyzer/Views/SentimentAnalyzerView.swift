//
//  SentimentAnalyzerView.swift
//  SentimentAnalyzer
//
//  Created by Никита Сторчай on 03.12.2025.
//

import SwiftUI

struct SentimentAnalyzerView: View {
    @State private var responseText = ""
    @State private var responses = [Response]()
    @State private var scorer = Scorer()
    @FocusState private var isFocused: Bool
    @State private var didLoadSamples = false

    private var trimmedText: String {
        responseText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Theme.sectionSpacing) {
                    ResponsePieChartView(responses: responses)

                    OverallSentimentSectionView(responses: responses)

                    if !responses.isEmpty {
                        VStack(spacing: 12) {
                            SectionTitle("Responses")
                            responseList
                        }
                    }
                }
                .padding(.horizontal, Theme.padding)
                .padding(.vertical, 12)
            }
            .scrollDismissesKeyboard(.interactively)
            .screenBackground()
            .safeAreaInset(edge: .bottom) {
                inputBar
            }
            .navigationTitle("Sentiment Analyzer")
            .navigationBarTitleDisplayMode(.large)
        }
        .task {
            if !didLoadSamples {
                loadSampleResponses()
                didLoadSamples = true
            }
        }
    }

    /// All responses in one card, separated by inset dividers.
    private var responseList: some View {
        VStack(spacing: 0) {
            ForEach(responses) { response in
                VStack(spacing: 0) {
                    if response.id != responses.first?.id {
                        // Inset to the text: padding + badge + spacing.
                        Divider()
                            .padding(.leading, Theme.padding + 36 + 12)
                    }
                    ResponseRowView(response: response)
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .card(padding: 0)
        .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
    }

    private var inputBar: some View {
        HStack(alignment: .bottom, spacing: 10) {
            TextField("Write your thoughts…", text: $responseText, axis: .vertical)
                .lineLimit(1...5)
                .focused($isFocused)
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
                .frame(minHeight: 44)
                .background(Theme.fieldBackground, in: RoundedRectangle(cornerRadius: 14, style: .continuous))

            Button {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { submit() }
            } label: {
                Image(systemName: "arrow.up")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(Theme.accent.opacity(trimmedText.isEmpty ? 0.4 : 1), in: Circle())
            }
            .buttonStyle(.plain)
            .disabled(trimmedText.isEmpty)
            .accessibilityLabel("Send")
        }
        .padding(.horizontal, Theme.padding)
        .padding(.vertical, 8)
        .background(.bar)
    }

    private func submit() {
        let text = trimmedText
        guard !text.isEmpty else { return }
        let score = scorer.score(text)
        let response = Response(id: UUID().uuidString, text: text, score: score)
        responses.insert(response, at: 0)
        responseText = ""
        isFocused = false
    }

    private func loadSampleResponses() {
        for text in Response.sampleResponses {
            let score = scorer.score(text)
            responses.append(Response(id: UUID().uuidString, text: text, score: score))
        }
    }
}

#Preview {
    SentimentAnalyzerView()
}
