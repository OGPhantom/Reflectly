//
//  DiaryView.swift
//  SentimentAnalyzer
//
//  The Diary tab: the month as a mosaic of mood colours, then its entries.
//

import SwiftData
import SwiftUI

struct DiaryView: View {
    @State private var month: Date = DiaryView.startOfMonth(.now)
    @State private var path: [Int] = []
    @State private var composeDay: ComposeDay?

    private let calendar = Calendar.current

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    MonthContent(
                        month: month,
                        calendar: calendar,
                        onOpen: { path.append($0) },
                        onWrite: { composeDay = ComposeDay(dayKey: $0) }
                    )
                    .id(monthKey)
                    .transition(.opacity)
                }
                .padding(.horizontal, DiaryTheme.padding)
                .padding(.top, 8)
                .padding(.bottom, 32)
            }
            .background(DiaryTheme.paper.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Int.self) { dayKey in
                EntryDetailView(dayKey: dayKey)
            }
            .sheet(item: $composeDay) { day in
                EntryEditorSheet(dayKey: day.dayKey)
            }
        }
    }

    // MARK: Header

    private var header: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .center, spacing: 12) {
                monthTitle
                Spacer(minLength: 0)
                monthButtons
            }
            VStack(alignment: .leading, spacing: 8) {
                monthTitle
                monthButtons
            }
        }
        .padding(.top, 10)
    }

    private var monthTitle: some View {
        Text(monthTitleText)
            .font(DiaryTheme.serif(.largeTitle, weight: .semibold))
            .foregroundStyle(DiaryTheme.ink)
            .accessibilityAddTraits(.isHeader)
    }

    private var monthButtons: some View {
        HStack(spacing: 4) {
            MonthButton(systemImage: "chevron.left", label: "Previous month") {
                step(by: -1)
            }
            MonthButton(systemImage: "chevron.right", label: "Next month") {
                step(by: 1)
            }
            .disabled(isCurrentMonth)
        }
    }

    private var monthTitleText: String {
        let sameYear = calendar.component(.year, from: month) == calendar.component(.year, from: .now)
        return sameYear
            ? month.formatted(.dateTime.month(.wide))
            : month.formatted(.dateTime.month(.wide).year())
    }

    private var monthKey: Int {
        let parts = calendar.dateComponents([.year, .month], from: month)
        return (parts.year ?? 0) * 100 + (parts.month ?? 0)
    }

    private var isCurrentMonth: Bool {
        calendar.isDate(month, equalTo: .now, toGranularity: .month)
    }

    private func step(by months: Int) {
        guard let next = calendar.date(byAdding: .month, value: months, to: month) else { return }
        let target = Self.startOfMonth(next, calendar: calendar)
        guard target <= Self.startOfMonth(.now, calendar: calendar) else { return }
        withAnimation(.easeInOut(duration: 0.2)) { month = target }
    }

    static func startOfMonth(_ date: Date, calendar: Calendar = .current) -> Date {
        calendar.dateInterval(of: .month, for: date)?.start ?? calendar.startOfDay(for: date)
    }
}

private struct ComposeDay: Identifiable {
    let dayKey: Int
    var id: Int { dayKey }
}

private struct MonthButton: View {
    let systemImage: String
    let label: LocalizedStringKey
    let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(DiaryTheme.ink.opacity(isEnabled ? 1 : 0.3))
                .frame(width: 44, height: 44)
                .background(DiaryTheme.ink.opacity(0.06), in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

// MARK: - Month

/// The mosaic and the entry list of one month, fed by a query for that month only.
private struct MonthContent: View {
    let month: Date
    let calendar: Calendar
    let onOpen: (Int) -> Void
    let onWrite: (Int) -> Void

    @Query private var entries: [JournalEntry]

    init(month: Date, calendar: Calendar, onOpen: @escaping (Int) -> Void, onWrite: @escaping (Int) -> Void) {
        self.month = month
        self.calendar = calendar
        self.onOpen = onOpen
        self.onWrite = onWrite
        let parts = calendar.dateComponents([.year, .month], from: month)
        let first = (parts.year ?? 0) * 10_000 + (parts.month ?? 0) * 100 + 1
        let last = first + 30
        _entries = Query(
            filter: #Predicate<JournalEntry> { $0.dayKey >= first && $0.dayKey <= last },
            sort: \JournalEntry.dayKey,
            order: .reverse
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            MonthMosaic(month: month, calendar: calendar, entries: entries, onOpen: onOpen, onWrite: onWrite)
            entryList
        }
    }

    @ViewBuilder
    private var entryList: some View {
        if entries.isEmpty {
            Text("No entries this month")
                .font(DiaryTheme.serif(.title3))
                .italic()
                .foregroundStyle(DiaryTheme.inkSecondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.top, 28)
        } else {
            LazyVStack(alignment: .leading, spacing: 0) {
                ForEach(entries) { entry in
                    NavigationLink(value: entry.dayKey) {
                        EntryRow(entry: entry, calendar: calendar)
                    }
                    .buttonStyle(.plain)
                    Rectangle()
                        .fill(DiaryTheme.line)
                        .frame(height: 1)
                        .accessibilityHidden(true)
                }
            }
            .padding(.top, 4)
        }
    }
}

private struct EntryRow: View {
    let entry: JournalEntry
    let calendar: Calendar

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            RoundedRectangle(cornerRadius: 3, style: .continuous)
                .fill(entry.mood.color.opacity(Mood.fillOpacity(for: entry.score)))
                .frame(width: 6)
                .frame(maxHeight: .infinity)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text("\(DiaryDates.dayName(for: entry.dayKey, calendar: calendar)) · \(entry.mood.title)")
                    .font(DiaryTheme.overline)
                    .tracking(0.4)
                    .textCase(.uppercase)
                    .foregroundStyle(DiaryTheme.inkSecondary)
                Text(preview)
                    .font(DiaryTheme.serif(.title3))
                    .foregroundStyle(DiaryTheme.ink)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.vertical, 14)
        .frame(minHeight: 44)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityHint("Opens the entry")
    }

    private var preview: String {
        entry.text
            .split(whereSeparator: \.isNewline)
            .joined(separator: " ")
            .trimmingCharacters(in: .whitespaces)
    }
}

// MARK: - Mosaic

private struct MonthMosaic: View {
    let month: Date
    let calendar: Calendar
    let entries: [JournalEntry]
    let onOpen: (Int) -> Void
    let onWrite: (Int) -> Void

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 0), count: 7)

    var body: some View {
        let byDay = Dictionary(entries.map { ($0.dayKey, $0) }, uniquingKeysWith: { first, _ in first })
        let todayKey = JournalEntry.dayKey(for: .now, calendar: calendar)

        VStack(spacing: 6) {
            weekdayRow
            LazyVGrid(columns: columns, spacing: 0) {
                ForEach(cells, id: \.self) { cell in
                    if cell < 0 {
                        Color.clear
                            .aspectRatio(1, contentMode: .fit)
                            .accessibilityHidden(true)
                    } else {
                        let key = monthPrefix + cell
                        DayTile(
                            day: cell,
                            dayKey: key,
                            entry: byDay[key],
                            isToday: key == todayKey,
                            isFuture: key > todayKey,
                            calendar: calendar
                        ) {
                            if byDay[key] != nil { onOpen(key) } else { onWrite(key) }
                        }
                    }
                }
            }
        }
        // Tiles reach into their gaps, so the negative padding keeps edges aligned.
        .padding(.horizontal, -DayTile.inset)
    }

    private var weekdayRow: some View {
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        let shift = calendar.firstWeekday - 1
        let ordered = Array(symbols[shift...] + symbols[..<shift])
        return HStack(spacing: 0) {
            ForEach(ordered.indices, id: \.self) { index in
                Text(ordered[index])
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(DiaryTheme.inkSecondary)
                    .frame(maxWidth: .infinity)
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .accessibilityHidden(true)
    }

    private var monthPrefix: Int {
        let parts = calendar.dateComponents([.year, .month], from: month)
        return (parts.year ?? 0) * 10_000 + (parts.month ?? 0) * 100
    }

    /// Leading blanks as negative numbers, so day 1 sits under its weekday, then the days.
    private var cells: [Int] {
        let weekday = calendar.component(.weekday, from: month)
        let blanks = (weekday - calendar.firstWeekday + 7) % 7
        let days = calendar.range(of: .day, in: .month, for: month) ?? 1..<31
        return (0..<blanks).map { -1 - $0 } + Array(days)
    }
}

private struct DayTile: View {
    /// Half of the gap between tiles; the gap belongs to the tap target.
    static let inset: CGFloat = 3.5

    let day: Int
    let dayKey: Int
    let entry: JournalEntry?
    let isToday: Bool
    let isFuture: Bool
    let calendar: Calendar
    let action: () -> Void

    @Environment(\.self) private var environment
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: 11, style: .continuous)
    }

    var body: some View {
        Button(action: action) {
            tile
                .aspectRatio(1, contentMode: .fit)
                .padding(Self.inset)
                .contentShape(Rectangle())
        }
        .buttonStyle(TileButtonStyle())
        .disabled(isFuture)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityHint(isFuture ? "" : (entry != nil ? "Opens the entry" : "Write about this day"))
    }

    private var tile: some View {
        ZStack(alignment: .bottomLeading) {
            background
            Text(verbatim: "\(day)")
                .font(.caption2.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(numberColor)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .padding(5)

            if differentiateWithoutColor, let entry {
                Image(systemName: entry.mood.symbol)
                    .font(.caption2)
                    .foregroundStyle(numberColor)
                    .padding(5)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .overlay {
            if isToday {
                shape
                    .inset(by: -3)
                    .stroke(DiaryTheme.ink, lineWidth: 2)
            }
        }
    }

    @ViewBuilder
    private var background: some View {
        if let entry {
            shape.fill(entry.mood.color.opacity(Mood.fillOpacity(for: entry.score)))
        } else if isFuture {
            shape.fill(DiaryTheme.ink.opacity(0.035))
        } else if isToday {
            shape.fill(DiaryTheme.card)
        } else {
            shape.strokeBorder(DiaryTheme.ink.opacity(0.2), style: StrokeStyle(lineWidth: 1.5, dash: [3, 3]))
        }
    }

    private var numberColor: Color {
        if let entry {
            return MoodInk.color(for: entry.mood, opacity: Mood.fillOpacity(for: entry.score), in: environment)
        }
        if isFuture { return DiaryTheme.inkSecondary.opacity(0.45) }
        return isToday ? DiaryTheme.ink : DiaryTheme.inkSecondary
    }

    private var accessibilityLabel: String {
        let date = JournalEntry.date(forDayKey: dayKey, calendar: calendar)
        let name = date.formatted(.dateTime.weekday(.wide).day().month(.wide))
        let prefix = isToday ? String(localized: "Today, ") : ""
        if let entry { return prefix + name + ", " + entry.mood.title }
        if isFuture { return name }
        return prefix + name + ", " + String(localized: "No entry")
    }
}

private struct TileButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

#Preview("Diary") {
    DiaryView()
        .modelContainer(for: JournalEntry.self, inMemory: true)
}

#if DEBUG
#Preview("Diary with entries") {
    let container = try! ModelContainer(
        for: JournalEntry.self,
        configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )
    MockData.seed(into: container.mainContext)
    return DiaryView()
        .modelContainer(container)
}
#endif
