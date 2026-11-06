//
//  TodayView.swift
//  SentimentAnalyzer
//
//  Today: write the day's entry, watch its mood read live, save it to the diary.
//

import SwiftData
import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct TodayView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// The day the draft belongs to; follows the calendar unless there are unsaved edits.
    @State private var dayKey = JournalEntry.dayKey(for: .now)
    @State private var draft = ""
    /// Text of the stored entry for `dayKey`, "" when there is none.
    @State private var savedText = ""
    @State private var reading = MoodReading.empty
    @State private var hasRead = false
    @State private var hasLoaded = false

    @State private var saveCount = 0
    @State private var showsSaved = false
    @State private var isImporting = false
    @State private var notice: Notice?
    @FocusState private var isEditing: Bool

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    header

                    VStack(alignment: .leading, spacing: 18) {
                        editor
                        if hasText {
                            ReadingCard(reading: reading)
                                .transition(.opacity)
                        }
                    }
                    .padding(.top, 26)
                    .background {
                        MoodAura(mood: reading.mood, isQuiet: !hasText)
                            .offset(x: -45, y: 30)
                    }

                    saveButton
                        .padding(.top, 18)
                }
                .padding(.horizontal, 24)
                .padding(.top, 8)
                .padding(.bottom, 32)
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.3), value: hasText)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(DiaryTheme.paper.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { isEditing = false }
                        .fontWeight(.semibold)
                }
            }
        }
        .task(id: draft) { await updateReading() }
        .onAppear { syncWithStore() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { syncWithStore() }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
            syncWithStore()
        }
        .fileImporter(isPresented: $isImporting, allowedContentTypes: [.plainText]) { result in
            importFile(result)
        }
        .alert(notice?.title ?? "", isPresented: noticeIsPresented, presenting: notice) { _ in
            Button("OK") {}
        } message: { notice in
            Text(notice.message)
        }
        .sensoryFeedback(.success, trigger: saveCount)
    }

    // MARK: Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .center, spacing: 12) {
                Text(JournalEntry.date(forDayKey: dayKey).formatted(.dateTime.weekday(.wide).day().month(.wide)))
                    .font(DiaryTheme.overline)
                    .tracking(0.4)
                    .textCase(.uppercase)
                    .foregroundStyle(DiaryTheme.inkSecondary)
                Spacer(minLength: 0)
                addMenu
            }
            Text(savedText.isEmpty ? "What\u{2019}s on your mind?" : "Today\u{2019}s entry")
                .font(DiaryTheme.serif(.largeTitle, weight: .semibold))
                .foregroundStyle(DiaryTheme.ink)
                .accessibilityAddTraits(.isHeader)
        }
    }

    private var addMenu: some View {
        Menu {
            Button {
                paste()
            } label: {
                Label("Paste", systemImage: "doc.on.clipboard")
            }
            Button {
                isImporting = true
            } label: {
                Label("Import .txt", systemImage: "doc.text")
            }
        } label: {
            Image(systemName: "text.badge.plus")
                .font(.body.weight(.semibold))
                .foregroundStyle(DiaryTheme.ink)
                .frame(width: 44, height: 44)
                .background(DiaryTheme.ink.opacity(0.06), in: Circle())
        }
        .accessibilityLabel("Add text from\u{2026}")
    }

    // MARK: Writing

    /// The serif page. While editing it is a `TextEditor`; otherwise the same text is shown
    /// with its mood words highlighted, which a `TextEditor` cannot do on iOS 18.
    private var editor: some View {
        pageText
            .frame(maxWidth: .infinity, minHeight: 230, alignment: .topLeading)
            .background(alignment: .topLeading) {
                TextEditor(text: $draft)
                    .font(Self.pageFont)
                    .lineSpacing(Self.pageLineSpacing)
                    .foregroundStyle(DiaryTheme.ink)
                    .scrollContentBackground(.hidden)
                    .scrollDisabled(true)
                    .focused($isEditing)
                    .opacity(showsHighlights ? 0 : 1)
                    .accessibilityLabel("Today\u{2019}s entry")
                    .accessibilityHidden(showsHighlights)
            }
            .overlay(alignment: .topLeading) {
                if draft.isEmpty {
                    Text("Start writing\u{2026}")
                        .font(Self.pageFont)
                        .foregroundStyle(DiaryTheme.inkSecondary)
                        .padding(Self.pageInsets)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
    }

    /// Sizes the page to its text (the editor itself does not grow inside a scroll view).
    @ViewBuilder
    private var pageText: some View {
        if showsHighlights {
            Text(MoodLexicon.highlighted(draft))
                .font(Self.pageFont)
                .lineSpacing(Self.pageLineSpacing)
                .foregroundStyle(DiaryTheme.ink)
                .padding(Self.pageInsets)
                .frame(maxWidth: .infinity, minHeight: 230, alignment: .topLeading)
                .contentShape(Rectangle())
                .onTapGesture { isEditing = true }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Today\u{2019}s entry")
                .accessibilityValue(draft)
                .accessibilityAddTraits(.isButton)
                .accessibilityHint("Edits the entry")
        } else {
            // A trailing space keeps a final empty line in the measurement.
            Text(draft + " ")
                .font(Self.pageFont)
                .lineSpacing(Self.pageLineSpacing)
                .padding(Self.pageInsets)
                .hidden()
        }
    }

    private static let pageFont = DiaryTheme.serif(.title2)
    private static let pageLineSpacing: CGFloat = 8
    /// Matches the text insets of `TextEditor` (UITextView: 8 pt top and bottom, 5 pt padding).
    private static let pageInsets = EdgeInsets(top: 8, leading: 5, bottom: 8, trailing: 5)

    private var showsHighlights: Bool { !isEditing && !draft.isEmpty }

    // MARK: Save

    @ViewBuilder
    private var saveButton: some View {
        if !savedText.isEmpty && !hasUnsavedEdits && !showsSaved {
            // Nothing to save: a quiet status instead of a greyed-out button.
            Label("In your diary", systemImage: "checkmark")
                .font(.headline)
                .foregroundStyle(DiaryTheme.inkSecondary)
                .frame(maxWidth: .infinity, minHeight: 54)
                .overlay(Capsule().strokeBorder(DiaryTheme.line, lineWidth: 1.5))
        } else {
            activeSaveButton
        }
    }

    private var activeSaveButton: some View {
        Button(action: save) {
            Group {
                if showsSaved && !hasUnsavedEdits {
                    Label("Saved", systemImage: "checkmark")
                } else {
                    Text("Save to diary")
                }
            }
            .contentTransition(.opacity)
        }
        .buttonStyle(InkButtonStyle())
        .disabled(!canSave)
        .opacity(canSave || showsSaved ? 1 : 0.35)
        .animation(.easeInOut(duration: 0.2), value: showsSaved)
    }

    private func save() {
        let text = trimmedDraft
        guard !text.isEmpty else { return }
        let key = dayKey
        let score = Scorer().score(text)

        do {
            if let entry = try entry(for: key) {
                entry.text = text
                entry.score = score
            } else {
                modelContext.insert(JournalEntry(dayKey: key, text: text, score: score))
            }
            try modelContext.save()
        } catch {
            modelContext.rollback()
            notice = Notice(title: "Couldn\u{2019}t save", message: error.localizedDescription)
            return
        }

        isEditing = false
        if draft != text { draft = text }
        savedText = text
        saveCount += 1
        showsSaved = true
        let token = saveCount
        Task {
            try? await Task.sleep(for: .seconds(1.6))
            if saveCount == token { showsSaved = false }
        }
    }

    // MARK: Reading

    private func updateReading() async {
        let text = draft
        // Debounce typing; the first read of a loaded entry is immediate.
        if hasRead {
            do { try await Task.sleep(for: .milliseconds(400)) } catch { return }
        }
        let next = await Task.detached(priority: .userInitiated) { Scorer().read(text) }.value
        guard !Task.isCancelled else { return }
        if !text.isEmpty { hasRead = true }
        reading = next
    }

    // MARK: Store

    /// Loads today's entry, and moves to a new day after midnight, unless there are unsaved edits.
    private func syncWithStore() {
        let today = JournalEntry.dayKey(for: .now)
        if hasLoaded && hasUnsavedEdits { return }
        if hasLoaded && isEditing && today == dayKey { return }

        dayKey = today
        let stored = ((try? entry(for: today)) ?? nil)?.text ?? ""
        savedText = stored
        if draft != stored { draft = stored }
        hasLoaded = true
    }

    private func entry(for key: Int) throws -> JournalEntry? {
        var descriptor = FetchDescriptor<JournalEntry>(predicate: #Predicate { $0.dayKey == key })
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first
    }

    // MARK: Adding text

    private func paste() {
        let pasteboard = UIPasteboard.general
        guard pasteboard.hasStrings, let text = pasteboard.string,
              !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            notice = Notice(title: "Nothing to paste", message: "The clipboard has no text.")
            return
        }
        append(text)
    }

    private func importFile(_ result: Result<URL, Error>) {
        switch result {
        case .success(let url):
            Task {
                do {
                    let text = try await Task.detached(priority: .userInitiated) {
                        try TextFileReader.read(url)
                    }.value
                    append(text)
                } catch {
                    notice = Notice(title: "Couldn\u{2019}t import", message: error.localizedDescription)
                }
            }
        case .failure(let error):
            notice = Notice(title: "Couldn\u{2019}t import", message: error.localizedDescription)
        }
    }

    /// Adds `text` to the end of the draft as a new paragraph.
    private func append(_ text: String) {
        let addition = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !addition.isEmpty else { return }
        var base = draft
        while base.last?.isWhitespace == true { base.removeLast() }
        draft = base.isEmpty ? addition : base + "\n\n" + addition
    }

    // MARK: State helpers

    private var trimmedDraft: String { draft.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var hasText: Bool { !trimmedDraft.isEmpty }
    private var hasUnsavedEdits: Bool {
        trimmedDraft != savedText.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    private var canSave: Bool { hasText && hasUnsavedEdits }

    private var noticeIsPresented: Binding<Bool> {
        Binding(get: { notice != nil }, set: { if !$0 { notice = nil } })
    }
}

/// A message shown in an alert.
private struct Notice {
    let title: String
    let message: String
}

/// The one primary action: ink capsule with paper text.
private struct InkButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(DiaryTheme.paper)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(DiaryTheme.ink, in: Capsule())
            .opacity(configuration.isPressed ? 0.82 : 1)
            .contentShape(Capsule())
    }
}

#Preview {
    ContentPreview()
        .modelContainer(for: JournalEntry.self, inMemory: true)
}

/// Today inside a tab bar, as the app shows it.
private struct ContentPreview: View {
    var body: some View {
        TabView {
            Tab("Today", systemImage: "pencil.line") {
                TodayView()
            }
        }
        .tint(DiaryTheme.ink)
    }
}
