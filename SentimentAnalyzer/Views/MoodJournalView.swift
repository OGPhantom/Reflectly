//
//  MoodJournalView.swift
//  SentimentAnalyzer
//
//  Created by Никита Сторчай on 07.12.2025.
//

import SwiftData
import SwiftUI

struct MoodJournalView: View {
    private let backgroundGradient = LinearGradient(
        colors: [
            Color(.systemBlue).opacity(0.45),
            Color(.systemTeal).opacity(0.35),
            Color(.systemPurple).opacity(0.40)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    @Environment(\.modelContext) private var modelContext
    @Query(sort: \JournalEntry.day) private var entries: [JournalEntry]

    @State private var selectedDay: Date = Calendar.current.startOfDay(for: .now)
    @State private var journalText = ""
    @State private var analysis: SentimentAnalysis?

    @FocusState private var isFocused: Bool

    private let calendar = Calendar.current

    var body: some View {
        NavigationStack {
            ZStack {
                backgroundGradient.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 24) {
                        monthlyCalendarSection
                        entrySection
                        if let analysis {
                            AnalysisCardView(analysis: analysis)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 4)
                    .padding(.bottom, 18)
                }
                .scrollDismissesKeyboard(.interactively)
                .navigationTitle("Mood Journal")
                .navigationBarTitleDisplayMode(.large)
            }
            .onAppear(perform: loadSelectedEntry)
            .onChange(of: selectedDay) { loadSelectedEntry() }
        }
    }

    // MARK: - Calendar

    private var monthDays: [Date] {
        let today = Date.now
        guard let interval = calendar.dateInterval(of: .month, for: today),
              let range = calendar.range(of: .day, in: .month, for: today) else { return [] }
        return range.compactMap { day in
            calendar.date(byAdding: .day, value: day - 1, to: interval.start)
        }
    }

    private var monthTitle: String {
        Date.now.formatted(.dateTime.month(.wide).year())
    }

    private func entry(for day: Date) -> JournalEntry? {
        entries.first { calendar.isDate($0.day, inSameDayAs: day) }
    }

    private var monthlyCalendarSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(monthTitle)
                .font(.system(size: 18, weight: .bold))

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 7), spacing: 12) {
                ForEach(monthDays, id: \.self) { day in
                    dayCell(day)
                }
            }
            .padding(16)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 24)
                    .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.12), radius: 8, x: 0, y: 4)
        }
    }

    private func dayCell(_ day: Date) -> some View {
        let isSelected = calendar.isDate(day, inSameDayAs: selectedDay)
        let isFuture = day > Date.now
        let dayEntry = entry(for: day)
        let fill = dayEntry?.analysis.sentiment.sentimentColor ?? Color.white.opacity(0.25)

        return Button {
            selectedDay = day
        } label: {
            VStack(spacing: 6) {
                Text(day.formatted(.dateTime.weekday(.abbreviated)).uppercased())
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.primary.opacity(0.8))

                ZStack {
                    Circle()
                        .fill(fill.opacity(isSelected ? 1 : 0.65))
                        .frame(width: 36, height: 36)
                    if isSelected {
                        Circle()
                            .stroke(Color.primary, lineWidth: 2)
                            .frame(width: 36, height: 36)
                    }
                    Text(day.formatted(.dateTime.day()))
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(dayEntry == nil ? Color.primary : Color.white)
                }
            }
            .padding(.vertical, 4)
            .frame(maxWidth: .infinity)
            .scaleEffect(isSelected ? 1.12 : 1.0)
            .animation(.spring(response: 0.25, dampingFraction: 0.85), value: selectedDay)
        }
        .buttonStyle(.plain)
        .disabled(isFuture)
        .opacity(isFuture ? 0.35 : 1)
        .accessibilityLabel(day.formatted(date: .complete, time: .omitted))
        .accessibilityValue(dayEntry?.analysis.label ?? "No entry")
    }

    // MARK: - Entry

    private var promptTitle: String {
        if calendar.isDateInToday(selectedDay) {
            return "How do you feel today?"
        }
        return "How did you feel on \(selectedDay.formatted(.dateTime.month(.abbreviated).day()))?"
    }

    private var trimmedText: String {
        journalText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var entrySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(promptTitle)
                    .font(.system(size: 18, weight: .bold))
                Spacer()
                if entry(for: selectedDay) != nil {
                    Button(role: .destructive, action: deleteEntry) {
                        Image(systemName: "trash")
                            .font(.system(size: 16, weight: .semibold))
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel("Delete entry")
                }
            }

            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 20)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(Color.white.opacity(0.08), lineWidth: 1)
                    )

                TextEditor(text: $journalText)
                    .scrollContentBackground(.hidden)
                    .padding(12)
                    .font(.system(size: 16))
                    .focused($isFocused)

                if trimmedText.isEmpty {
                    Text("Type your thoughts here…")
                        .font(.system(size: 16))
                        .foregroundStyle(.primary.opacity(0.4))
                        .padding(.horizontal, 18)
                        .padding(.vertical, 20)
                        .allowsHitTesting(false)
                }
            }
            .frame(height: 180)

            Button(action: analyzeAndSave) {
                HStack {
                    Image(systemName: "waveform.and.magnifyingglass")
                        .font(.system(size: 17, weight: .semibold))
                    Text("Analyze & Save")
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

    private func loadSelectedEntry() {
        let existing = entry(for: selectedDay)
        journalText = existing?.text ?? ""
        analysis = existing?.analysis
    }

    private func analyzeAndSave() {
        let text = trimmedText
        guard !text.isEmpty else { return }

        let result = SentimentAnalysis(text: text)
        if let existing = entry(for: selectedDay) {
            existing.text = text
            existing.score = result.score
        } else {
            modelContext.insert(JournalEntry(day: calendar.startOfDay(for: selectedDay), text: text, score: result.score))
        }

        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
            analysis = result
        }
        isFocused = false
    }

    private func deleteEntry() {
        guard let existing = entry(for: selectedDay) else { return }
        modelContext.delete(existing)
        journalText = ""
        analysis = nil
    }
}

#Preview {
    MoodJournalView()
        .modelContainer(for: JournalEntry.self, inMemory: true)
}
