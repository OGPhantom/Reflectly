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
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor
    @Query(sort: \JournalEntry.dayKey) private var entries: [JournalEntry]

    /// Start of the current day; refreshed after midnight, time changes and on return to the app.
    @State private var today: Date
    @State private var displayedMonth: Date
    @State private var selectedDay: Date
    /// The day whose entry is in the editor, so returning to the tab keeps unsaved text.
    @State private var loadedDay: Date?
    @State private var journalText = ""
    @State private var analysis: SentimentAnalysis?

    /// Day the user tapped while the editor has unsaved changes.
    @State private var pendingDay: Date?
    @State private var showDeleteConfirmation = false
    @State private var saveError: String?

    @FocusState private var isFocused: Bool

    private let calendar = Calendar.autoupdatingCurrent
    private let circleSize: CGFloat = 38
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)

    init() {
        let calendar = Calendar.autoupdatingCurrent
        let today = calendar.startOfDay(for: .now)
        _today = State(initialValue: today)
        _selectedDay = State(initialValue: today)
        _displayedMonth = State(initialValue: calendar.dateInterval(of: .month, for: today)?.start ?? today)
    }

    var body: some View {
        // Built once per update instead of searching the entries for every day cell.
        let entriesByKey = Dictionary(entries.map { ($0.dayKey, $0) }, uniquingKeysWith: { first, _ in first })

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.sectionSpacing) {
                    calendarCard(entriesByKey)
                    entryCard(hasEntry: entriesByKey[selectedKey] != nil)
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
            .onAppear {
                if loadedDay != selectedDay { loadSelectedEntry() }
                refreshToday()
            }
            .onChange(of: selectedDay) { loadSelectedEntry() }
            .onChange(of: journalText) {
                // A result always describes the saved text shown in the editor.
                if analysis != nil, trimmedText != savedEntry?.text { analysis = nil }
            }
            .onChange(of: scenePhase) {
                if scenePhase == .active { refreshToday() }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
                refreshToday()
            }
            .confirmationDialog(
                "Discard changes?",
                isPresented: Binding(
                    get: { pendingDay != nil },
                    set: { if !$0 { pendingDay = nil } }
                ),
                titleVisibility: .visible,
                presenting: pendingDay
            ) { day in
                Button("Discard Changes", role: .destructive) {
                    selectedDay = day
                }
            } message: { _ in
                Text("Your edits to this entry haven't been saved.")
            }
            .alert("Couldn't save the journal", isPresented: Binding(
                get: { saveError != nil },
                set: { if !$0 { saveError = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(saveError ?? "")
            }
        }
    }

    // MARK: - Calendar

    private var displayedMonthDays: [Date] {
        guard let interval = calendar.dateInterval(of: .month, for: displayedMonth),
              let range = calendar.range(of: .day, in: .month, for: displayedMonth) else { return [] }
        return range.compactMap { day in
            calendar.date(byAdding: .day, value: day - 1, to: interval.start)
        }
    }

    /// Month days preceded by empty cells so day 1 sits under its weekday.
    private var gridCells: [Date?] {
        let days = displayedMonthDays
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
        displayedMonth.formatted(.dateTime.month(.wide).year())
    }

    private var isShowingCurrentMonth: Bool {
        calendar.isDate(displayedMonth, equalTo: today, toGranularity: .month)
    }

    private func startOfMonth(_ date: Date) -> Date {
        calendar.dateInterval(of: .month, for: date)?.start ?? date
    }

    private func showMonth(offset: Int) {
        guard let month = calendar.date(byAdding: .month, value: offset, to: displayedMonth) else { return }
        displayedMonth = startOfMonth(month)
    }

    private func calendarCard(_ entriesByKey: [Int: JournalEntry]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 0) {
                SectionTitle(monthTitle)
                monthButton("chevron.left", label: "Previous month") { showMonth(offset: -1) }
                monthButton("chevron.right", label: "Next month") { showMonth(offset: 1) }
                    .disabled(isShowingCurrentMonth)
            }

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
                        dayCell(day, entry: entriesByKey[JournalEntry.dayKey(for: day, calendar: calendar)])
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

    private func monthButton(_ systemImage: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.body.weight(.semibold))
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .accessibilityLabel(label)
    }

    private func dayCell(_ day: Date, entry dayEntry: JournalEntry?) -> some View {
        let isSelected = calendar.isDate(day, inSameDayAs: selectedDay)
        let isToday = calendar.isDate(day, inSameDayAs: today)
        let isFuture = day > today
        let sentiment = dayEntry?.analysis.sentiment
        let showsIcon = differentiateWithoutColor && sentiment != nil

        return Button {
            select(day)
        } label: {
            ZStack {
                Circle()
                    .fill(sentiment.map { $0.sentimentColor.opacity(0.25) } ?? Theme.fieldBackground)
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
                    .foregroundStyle(dayEntry == nil && isToday ? Theme.accent : Color.primary)
                    .frame(width: circleSize - 4)
                    .offset(y: showsIcon ? -4 : 0)

                // Without colour the sentiment's symbol tells the days apart.
                if showsIcon, let sentiment {
                    Image(systemName: sentiment.icon)
                        .font(.system(size: 8, weight: .heavy))
                        .foregroundStyle(.primary)
                        .offset(y: 11)
                        .accessibilityHidden(true)
                }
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
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 16) { legendItems }
            VStack(alignment: .leading, spacing: 6) { legendItems }
        }
        .font(.footnote)
        .foregroundStyle(.secondary)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var legendItems: some View {
        legendItem("Positive", sentiment: .positive)
        legendItem("Neutral", sentiment: .neutral)
        legendItem("Negative", sentiment: .negative)
    }

    private func legendItem(_ title: LocalizedStringKey, sentiment: Sentiment) -> some View {
        HStack(spacing: 6) {
            if differentiateWithoutColor {
                Image(systemName: sentiment.icon)
                    .font(.caption2.weight(.heavy))
                    .foregroundStyle(sentiment.sentimentColor)
            } else {
                Circle()
                    .fill(sentiment.sentimentColor)
                    .frame(width: 8, height: 8)
            }
            Text(title)
        }
        .fixedSize()
    }

    // MARK: - Entry

    private var selectedKey: Int {
        JournalEntry.dayKey(for: selectedDay, calendar: calendar)
    }

    /// The saved entry of the selected day.
    private var savedEntry: JournalEntry? {
        let key = selectedKey
        return entries.first { $0.dayKey == key }
    }

    private var promptTitle: String {
        if calendar.isDate(selectedDay, inSameDayAs: today) {
            return "How do you feel today?"
        }
        let sameYear = calendar.isDate(selectedDay, equalTo: today, toGranularity: .year)
        let date = sameYear
            ? selectedDay.formatted(.dateTime.month(.abbreviated).day())
            : selectedDay.formatted(.dateTime.month(.abbreviated).day().year())
        return "How did you feel on \(date)?"
    }

    private var trimmedText: String {
        journalText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// The editor holds text that differs from the saved entry, or text for a day without one.
    private var hasUnsavedChanges: Bool {
        trimmedText != (savedEntry?.text ?? "")
    }

    private func entryCard(hasEntry: Bool) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                SectionTitle(promptTitle)
                if hasEntry {
                    Button(role: .destructive) {
                        showDeleteConfirmation = true
                    } label: {
                        Image(systemName: "trash")
                            .font(.body.weight(.semibold))
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel("Delete entry")
                    .confirmationDialog(
                        "Delete this entry?",
                        isPresented: $showDeleteConfirmation,
                        titleVisibility: .visible
                    ) {
                        Button("Delete Entry", role: .destructive, action: deleteEntry)
                    } message: {
                        Text("This can't be undone.")
                    }
                }
            }
            .frame(minHeight: 44)

            ZStack(alignment: .topLeading) {
                TextEditor(text: $journalText)
                    .scrollContentBackground(.hidden)
                    .font(.body)
                    .padding(12)
                    .focused($isFocused)
                    .accessibilityLabel("Journal entry")

                if journalText.isEmpty {
                    Text("Type your thoughts here…")
                        .font(.body)
                        .foregroundStyle(.tertiary)
                        .padding(.horizontal, 17)
                        .padding(.vertical, 20)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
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

    /// Selects a day, asking first when that would drop unsaved text.
    private func select(_ day: Date) {
        guard !calendar.isDate(day, inSameDayAs: selectedDay) else { return }
        if hasUnsavedChanges {
            pendingDay = day
        } else {
            selectedDay = day
        }
    }

    private func loadSelectedEntry() {
        let existing = savedEntry
        journalText = existing?.text ?? ""
        analysis = existing?.analysis
        loadedDay = selectedDay
    }

    /// Moves "today" forward after midnight or a time change while the app stays open.
    private func refreshToday() {
        let newToday = calendar.startOfDay(for: .now)
        guard newToday != today else { return }
        let oldToday = today
        today = newToday

        if calendar.isDate(displayedMonth, equalTo: oldToday, toGranularity: .month) || displayedMonth > newToday {
            displayedMonth = startOfMonth(newToday)
        }
        let wasToday = calendar.isDate(selectedDay, inSameDayAs: oldToday)
        if (wasToday || selectedDay > newToday) && !hasUnsavedChanges {
            selectedDay = newToday
        }
    }

    private func analyzeAndSave() {
        let text = trimmedText
        guard !text.isEmpty else { return }

        let result = SentimentAnalysis(text: text)
        if let existing = savedEntry {
            existing.text = text
            existing.score = result.score
        } else {
            modelContext.insert(JournalEntry(dayKey: selectedKey, text: text, score: result.score))
        }
        // Autosave is deferred; save now so the entry survives the app being closed right away.
        guard persistChanges() else { return }

        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
            analysis = result
        }
        isFocused = false
    }

    private func deleteEntry() {
        guard let existing = savedEntry else { return }
        modelContext.delete(existing)
        guard persistChanges() else { return }
        journalText = ""
        analysis = nil
    }

    /// Saves the context; on failure undoes the pending changes and shows an alert.
    private func persistChanges() -> Bool {
        do {
            try modelContext.save()
            return true
        } catch {
            modelContext.rollback()
            saveError = error.localizedDescription
            return false
        }
    }
}

#Preview {
    MoodJournalView()
        .modelContainer(for: JournalEntry.self, inMemory: true)
}
