//
//  EntryDetailView.swift
//  SentimentAnalyzer
//
//  One day's entry: the date, its mood, the text with mood words marked.
//

import SwiftData
import SwiftUI

struct EntryDetailView: View {
    let dayKey: Int

    @Query private var matches: [JournalEntry]
    @State private var isEditing = false
    @State private var isConfirmingDelete = false
    @State private var sharedFile: DiarySharedFile?
    @State private var errorMessage: String?

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    init(dayKey: Int) {
        self.dayKey = dayKey
        _matches = Query(filter: #Predicate<JournalEntry> { $0.dayKey == dayKey })
    }

    var body: some View {
        Group {
            if let entry = matches.first {
                content(for: entry)
            } else {
                Color.clear
            }
        }
        .background(DiaryTheme.paper.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if let entry = matches.first {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    shareMenu(for: entry)
                    Button("Delete", systemImage: "trash", role: .destructive) {
                        isConfirmingDelete = true
                    }
                    Button("Edit") { isEditing = true }
                }
            }
        }
        .sheet(isPresented: $isEditing) {
            EntryEditorSheet(dayKey: dayKey, entry: matches.first)
        }
        .sheet(item: $sharedFile) { file in
            DiaryActivityView(url: file.url) { sharedFile = nil }
                .presentationDetents([.medium, .large])
                .ignoresSafeArea()
        }
        .confirmationDialog("Delete this entry?", isPresented: $isConfirmingDelete, titleVisibility: .visible) {
            Button("Delete Entry", role: .destructive, action: delete)
        } message: {
            Text("This can’t be undone.")
        }
        .alert("Something went wrong", isPresented: isShowingError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    // MARK: Content

    private func content(for entry: JournalEntry) -> some View {
        let reading = entry.reading

        return ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(DiaryDates.weekday(for: dayKey))
                        .font(DiaryTheme.overline)
                        .tracking(0.4)
                        .textCase(.uppercase)
                        .foregroundStyle(DiaryTheme.inkSecondary)
                    Text(DiaryDates.title(for: dayKey))
                        .font(DiaryTheme.serif(.largeTitle, weight: .semibold))
                        .foregroundStyle(DiaryTheme.ink)
                        .accessibilityAddTraits(.isHeader)
                }
                .accessibilityElement(children: .combine)

                DiaryMoodRow(reading: reading)
                    .diaryCard(padding: 16)

                Text(MoodLexicon.highlighted(entry.text))
                    .font(DiaryTheme.serif(.title3))
                    .foregroundStyle(DiaryTheme.ink)
                    .lineSpacing(5)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)

                if !reading.brightWords.isEmpty {
                    DiaryWordChips(title: "Bright words", words: reading.brightWords, tint: DiaryTheme.warm, tintOpacity: 0.28)
                }
                if !reading.heavyWords.isEmpty {
                    DiaryWordChips(title: "Heavy words", words: reading.heavyWords, tint: DiaryTheme.low, tintOpacity: 0.18)
                }
            }
            .padding(.horizontal, DiaryTheme.padding)
            .padding(.top, 8)
            .padding(.bottom, 32)
        }
    }

    private func shareMenu(for entry: JournalEntry) -> some View {
        Menu {
            Button("Export PDF", systemImage: "doc.richtext") { export(entry, as: .pdf) }
            Button("Export Image", systemImage: "photo") { export(entry, as: .png) }
        } label: {
            Label("Share", systemImage: "square.and.arrow.up")
        }
    }

    // MARK: Actions

    private var isShowingError: Binding<Bool> {
        Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })
    }

    private func export(_ entry: JournalEntry, as format: ReportExporter.Format) {
        do {
            let url = try ReportExporter.export(
                text: entry.text,
                reading: entry.reading,
                date: entry.date(),
                format: format
            )
            sharedFile = DiarySharedFile(url: url)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func delete() {
        guard let entry = matches.first else { return }
        context.delete(entry)
        do {
            try context.save()
            dismiss()
        } catch {
            context.rollback()
            errorMessage = error.localizedDescription
        }
    }
}

#if DEBUG
#Preview {
    let container = try! ModelContainer(
        for: JournalEntry.self,
        configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )
    MockData.seed(into: container.mainContext)
    return NavigationStack {
        EntryDetailView(dayKey: JournalEntry.dayKey(for: .now))
    }
    .modelContainer(container)
}
#endif
