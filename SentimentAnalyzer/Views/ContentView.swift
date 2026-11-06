 //
//  ContentView.swift
//  SentimentAnalyzer
//
//  Created by Никита Сторчай on 28.11.2025.
//
import SwiftData
import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            SentimentAnalyzerView()
                .tabItem {
                    Label("Analyze", systemImage: "bubble.left.and.bubble.right.fill")
                }

            MoodJournalView()
                .tabItem {
                    Label("Journal", systemImage: "calendar")
                }

            ToolsView()
                .tabItem {
                    Label("Tools", systemImage: "square.and.pencil")
                }
        }
        .tint(Theme.accent)
    }
}

#Preview {
    ContentView()
        .modelContainer(for: JournalEntry.self, inMemory: true)
}
