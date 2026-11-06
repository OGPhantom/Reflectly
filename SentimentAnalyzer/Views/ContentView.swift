//
//  ContentView.swift
//  SentimentAnalyzer
//

import SwiftData
import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            Tab("Today", systemImage: "pencil.line") {
                TodayView()
            }
            Tab("Diary", systemImage: "calendar") {
                DiaryView()
            }
            Tab("Insights", systemImage: "chart.line.uptrend.xyaxis") {
                InsightsView()
            }
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: JournalEntry.self, inMemory: true)
}
