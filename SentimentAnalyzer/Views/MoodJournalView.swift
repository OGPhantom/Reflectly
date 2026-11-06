//
//  MoodJournalView.swift
//  SentimentAnalyzer
//
//  Created by Никита Сторчай on 07.12.2025.
//

import SwiftData
import SwiftUI

struct MoodJournalView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \JournalEntry.day) private var entries: [JournalEntry]

    @State private var selectedDay: Date = Calendar.current.startOfDay(for: .now)
    @State private var journalText = ""
    @State private var analysis: SentimentAnalysis?

    @FocusState private var isFocused: Bool

    private let calendar = Calendar.current
    private let circleSize: CGFloat = 38
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.sectionSpacing) {
                    calendarCard
                    entryCard
                    if let analysis {
                        AnalysisCardView(analysis: analysis)
                    }
                }
                .padding(.horizontal, Theme.padding)
                .padding(.vertical, 8)
            }
            .scrollDismissesKeyboard(.interactively)
            .screenBackground()
            .navigationTitle("Mood Journal")
            .navigationBarTitleDisplayMode(.large)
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

    /// Month days preceded by empty cells so day 1 sits under its weekday.
    private var gridCells: [Date?] {
        let days = monthDays
        guard let first = days.first else { return [] }
        let leading = (calendar.component(.weekday, from: first) - calendar.firstWeekday + 7) % 7
        let blanks: [Date?] = Array(repeating: nil, count: leading)
        return blanks + days.map { Optional($0) }
    }

    /// Very short weekday symbols starting at the calendar's first weekday.
    private var weekdaySymbols: [String] {
        let symbols = calendar.veryShortWeekdaySymbols
        let start = calendar.firstWeekday - 1
        return Array(symbols[start...]) + Array(symbols[..<start])
    }

    private var monthTitle: String {
        Date.now.formatted(.dateTime.month(.wide).year())
    }

    private func entry(for day: Date) -> JournalEntry? {
        entries.first { calendar.isDate($0.day, inSameDayAs: day) }
    }

    private var calendarCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(monthTitle)

            LazyVGrid(columns: columns, spacing: 4) {
                ForEach(Array(weekdaySymbols.enumerated()), id: \.offset) { _, symbol in
                    Text(symbol)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                        .accessibilityHidden(true)
                }

                ForEach(Array(gridCells.enumerated()), id: \.offset) { _, day in
                    if let day {
                        dayCell(day)
                    } else {
                        Color.clear
                            .frame(height: 44)
                            .accessibilityHidden(true)
                    }
                }
            }

            legend
        }
        .card()
    }

    private func dayCell(_ day: Date) -> some View {
        let isSelected = calendar.isDate(day, inSameDayAs: selectedDay)
        let isToday = calendar.isDateInToday(day)
        let isFuture = day > Date.now
        let dayEntry = entry(for: day)

        let numberColor: Color
        if dayEntry != nil {
            numberColor = .white
        } else if isToday {
            numberColor = Theme.accent
        } else {
            numberColor = .primary
        }

        return Button {
            selectedDay = day
        } label: {
            ZStack {
                Circle()
                    .fill(dayEntry?.analysis.sentiment.sentimentColor ?? Theme.fieldBackground)
                    .frame(width: circleSize, height: circleSize)

                // Selected: full accent ring; today otherwise: a faint one.
                if isSelected || isToday {
                    Circle()
                        .strokeBorder(Theme.accent.opacity(isSelected ? 1 : 0.5), lineWidth: isSelected ? 2.5 : 1.5)
                        .frame(width: circleSize + 6, height: circleSize + 6)
                }

                Text(day.formatted(.dateTime.day()))
                    .font(.system(.callout, design: .rounded).weight(isToday ? .bold : .semibold))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .foregroundStyle(numberColor)
                    .frame(width: circleSize - 4)
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(isFuture)
        .opacity(isFuture ? 0.35 : 1)
        .animation(.easeOut(duration: 0.15), value: isSelected)
        .accessibilityLabel(day.formatted(date: .complete, time: .omitted))
        .accessibilityValue(dayEntry?.analysis.label ?? "No entry")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var legend: some View {
        HStack(spacing: 16) {
            legendItem("Positive", color: Sentiment.positive.sentimentColor)
            legendItem("Neutral", color: Sentiment.moderate.sentimentColor)
            legendItem("Negative", color: Sentiment.negative.sentimentColor)
        }
        .font(.footnote)
        .foregroundStyle(.secondary)
        .accessibilityElement(children: .combine)
    }

    private func legendItem(_ title: LocalizedStringKey, color: Color) -> some View {
        HStack(spacing: 6) {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
            Text(title)
        }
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

    private var entryCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                SectionTitle(promptTitle)
                if entry(for: selectedDay) != nil {
                    Button(role: .destructive, action: deleteEntry) {
                        Image(systemName: "trash")
                            .font(.body.weight(.semibold))
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel("Delete entry")
                }
            }
            .frame(minHeight: 44)

            ZStack(alignment: .topLeading) {
                TextEditor(text: $journalText)
                    .scrollContentBackground(.hidden)
                    .font(.body)
                    .padding(12)
                    .focused($isFocused)

                if trimmedText.isEmpty {
                    Text("Type your thoughts here…")
                        .font(.body)
                        .foregroundStyle(.tertiary)
                        .padding(.horizontal, 17)
                        .padding(.vertical, 20)
                        .allowsHitTesting(false)
                }
            }
            .frame(height: 160)
            .background(Theme.fieldBackground, in: RoundedRectangle(cornerRadius: 14, style: .continuous))

            Button(action: analyzeAndSave) {
                Label("Analyze & Save", systemImage: "waveform.and.magnifyingglass")
            }
            .buttonStyle(.primary)
            .disabled(trimmedText.isEmpty)
        }
        .card()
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
        // Autosave is deferred; save now so the entry survives the app being closed right away.
        try? modelContext.save()

        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
            analysis = result
        }
        isFocused = false
    }

    private func deleteEntry() {
        guard let existing = entry(for: selectedDay) else { return }
        modelContext.delete(existing)
        try? modelContext.save()
        journalText = ""
        analysis = nil
    }
}

#Preview {
    MoodJournalView()
        .modelContainer(for: JournalEntry.self, inMemory: true)
}
