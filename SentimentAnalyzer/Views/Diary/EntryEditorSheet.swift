//
//  EntryEditorSheet.swift
//  SentimentAnalyzer
//
//  Writes or rewrites the entry of one day.
//

import SwiftData
import SwiftUI

struct EntryEditorSheet: View {
    let dayKey: Int
    private let originalText: String

    @State private var text: String
    @State private var saveError: String?
    @FocusState private var isFocused: Bool

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    init(dayKey: Int, entry: JournalEntry? = nil) {
        self.dayKey = dayKey
        originalText = entry?.text ?? ""
        _text = State(initialValue: entry?.text ?? "")
    }

    private var trimmed: String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var hasChanges: Bool { text != originalText }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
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

                    ZStack(alignment: .topLeading) {
                        if text.isEmpty {
                            Text("How was this day?")
                                .font(DiaryTheme.serif(.title2))
                                .foregroundStyle(DiaryTheme.inkSecondary)
                                .padding(.top, 8)
                                .padding(.leading, 5)
                                .accessibilityHidden(true)
                        }
                        TextEditor(text: $text)
                            .font(DiaryTheme.serif(.title2))
                            .foregroundStyle(DiaryTheme.ink)
                            .lineSpacing(4)
                            .scrollContentBackground(.hidden)
                            .scrollDisabled(true)
                            .frame(minHeight: 260)
                            .focused($isFocused)
                            .accessibilityLabel("Entry")
                    }
                }
                .padding(.horizontal, DiaryTheme.padding)
                .padding(.top, 8)
                .padding(.bottom, 32)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(DiaryTheme.paper.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .fontWeight(.semibold)
                        .disabled(trimmed.isEmpty || !hasChanges)
                }
            }
            .alert("Couldn’t save", isPresented: isShowingError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(saveError ?? "")
            }
        }
        .interactiveDismissDisabled(hasChanges && !trimmed.isEmpty)
        .onAppear { isFocused = true }
    }

    private var isShowingError: Binding<Bool> {
        Binding(get: { saveError != nil }, set: { if !$0 { saveError = nil } })
    }

    private func save() {
        let body = trimmed
        guard !body.isEmpty else { return }
        let score = Scorer().score(body)
        let key = dayKey
        do {
            let descriptor = FetchDescriptor<JournalEntry>(predicate: #Predicate { $0.dayKey == key })
            if let existing = try context.fetch(descriptor).first {
                existing.text = body
                existing.score = score
            } else {
                context.insert(JournalEntry(dayKey: key, text: body, score: score))
            }
            try context.save()
            dismiss()
        } catch {
            context.rollback()
            saveError = error.localizedDescription
        }
    }
}

#Preview {
    EntryEditorSheet(dayKey: JournalEntry.dayKey(for: .now))
        .modelContainer(for: JournalEntry.self, inMemory: true)
}
