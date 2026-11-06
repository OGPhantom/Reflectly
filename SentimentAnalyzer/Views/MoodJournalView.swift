//
//  MoodJournalView.swift
//  SentimentAnalyzer
//
//  Created by Никита Сторчай on 03.12.2025.
//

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

    @State private var monthDays: [MoodDay] = MoodDay.monthDays()
    @State private var selectedDayId: UUID? = nil

    @State private var journalText: String = ""
    @State private var sentimentResult: SentimentResult? = nil

    @FocusState private var isFocused: Bool

    var body: some View {
        NavigationStack {
            ZStack {
                backgroundGradient.ignoresSafeArea()

                VStack{
                    ScrollView(showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 24) {
                            monthlyCalendarSection
                            todayInputSection
                            sentimentSection
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 4)
                    }
                }
                .padding(.bottom, 18)
                .navigationTitle("Mood Journal")
                .navigationBarTitleDisplayMode(.large)
            }
            .onAppear {
                if selectedDayId == nil {
                    selectedDayId = monthDays.first?.id
                }
            }
        }
    }

    private var monthlyCalendarSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("This Month")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(.primary)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 7),
                      spacing: 12) {

                ForEach(monthDays) { day in
                    Button {
                        selectedDayId = day.id
                    } label: {
                        VStack(spacing: 6) {

                            Text(day.shortWeekday)
                                .font(.system(size: 10, weight: .medium))
                                .foregroundColor(.primary.opacity(0.8))

                            ZStack {
                                Circle()
                                    .fill(
                                        day.mood.color
                                            .opacity(selectedDayId == day.id ? 0.99 : 0.65)
                                    )
                                    .frame(width: 36, height: 36)

                                Text(day.dayNumber)
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundColor(.white)
                            }
                        }
                        .padding(.vertical, 4)
                        .frame(maxWidth: .infinity)
                        .scaleEffect(selectedDayId == day.id ? 1.12 : 1.0)
                        .animation(.spring(response: 0.25, dampingFraction: 0.85), value: selectedDayId)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(16)
            .background(
                .ultraThinMaterial,
                in: RoundedRectangle(cornerRadius: 24, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 24)
                    .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.12), radius: 8, x: 0, y: 4)
        }
    }

    private var todayInputSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("How do you feel today?")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(.primary)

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
                    .foregroundColor(.primary)
                    .focused($isFocused)

                if journalText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text("Type your thoughts here…")
                        .font(.system(size: 16))
                        .foregroundColor(.primary.opacity(0.4))
                        .padding(.horizontal, 18)
                        .padding(.vertical, 16)
                }
            }
            .frame(maxHeight: 180)

            Button(action: analyzeSentiment) {
                HStack {
                    Image(systemName: "waveform.and.magnifyingglass")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                    Text("Analyze Mood")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                    Spacer()
                }
                .padding(.vertical, 12)
                .padding(.horizontal, 16)
                .background(
                    LinearGradient(
                        colors: [.orange, .red],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .cornerRadius(18)
                )
                .foregroundColor(.black)
            }
            .disabled(journalText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
    }

    private var sentimentSection: some View {
        Group {
            if let result = sentimentResult {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 10) {
                        Text("Sentiment Analysis")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundColor(.white)
                        Spacer()
                        Text(result.labelText)
                            .font(.system(size: 13, weight: .semibold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(
                                Capsule()
                                    .fill(result.moodType.color.opacity(0.3))
                            )
                            .foregroundColor(.white)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Overall score: \(Int(result.score * 100))%")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(.white.opacity(0.8))

                        GeometryReader { proxy in
                            ZStack(alignment: .leading) {
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(Color.white.opacity(0.12))
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(result.moodType.color)
                                    .frame(width: proxy.size.width * CGFloat(result.score))
                            }
                        }
                        .frame(height: 10)
                    }

                    Text(result.explanation)
                        .font(.system(size: 14))
                        .foregroundColor(.white.opacity(0.85))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(16)
                .background(
                    RoundedRectangle(cornerRadius: 20)
                        .fill(Color.black.opacity(0.55))
                        .overlay(
                            RoundedRectangle(cornerRadius: 20)
                                .stroke(Color.white.opacity(0.08), lineWidth: 1)
                        )
                )
            }
        }
    }

    private func analyzeSentiment() {
        let text = journalText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else {
            sentimentResult = nil
            return
        }

        let scorer = Scorer()
        let score = scorer.score(text)

        let moodType: MoodType
        if score > 0.2 {
            moodType = .positive
        } else if score < -0.2 {
            moodType = .negative
        } else {
            moodType = .moderate
        }

        let explanation: String
        switch moodType {
        case .positive:
            explanation = "Your thoughts indicate a generally positive emotional tone."
        case .moderate:
            explanation = "Your text shows mixed or neutral emotional signals."
        case .negative:
            explanation = "Your writing contains signs of tension or negative emotions."
        }

        let normalizedScore = (score + 1) / 2.0

        sentimentResult = SentimentResult(
            moodType: moodType,
            score: normalizedScore,
            explanation: explanation
        )

        isFocused = false
    }

}

private enum MoodType {
    case positive
    case moderate
    case negative

    var color: Color {
        switch self {
        case .positive: return .teal
        case .moderate: return .gray
        case .negative: return .red
        }
    }
}

private struct MoodDay: Identifiable {
    let id = UUID()
    let date: Date
    let mood: MoodType

    var dayNumber: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "d"
        return formatter.string(from: date)
    }

    var shortWeekday: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "EEE"
        return formatter.string(from: date).uppercased()
    }

    static func monthDays() -> [MoodDay] {
        let calendar = Calendar.current
        let today = Date()

        let range = calendar.range(of: .day, in: .month, for: today)!
        let moods: [MoodType] = [.positive, .moderate, .negative]

        return range.compactMap { day -> MoodDay? in
            var components = calendar.dateComponents([.year, .month], from: today)
            components.day = day
            guard let date = calendar.date(from: components) else { return nil }

            return MoodDay(date: date, mood: moods.randomElement()!)
        }
    }
}

private struct SentimentResult {
    let moodType: MoodType
    let score: Double
    let explanation: String

    var labelText: String {
        switch moodType {
        case .positive: return "Mostly Positive"
        case .moderate: return "Mixed / Neutral"
        case .negative: return "Mostly Negative"
        }
    }
}

private struct JournalEntry: Identifiable {
    let id = UUID()
    let date: Date
    let mood: MoodType
    let preview: String

    var dateString: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter.string(from: date)
    }
}

#Preview {
    MoodJournalView()
}
