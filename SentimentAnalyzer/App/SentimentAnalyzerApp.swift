//
//  SentimentAnalyzerApp.swift
//  SentimentAnalyzer
//
//  Created by Никита Сторчай on 28.11.2025.
//

import SwiftData
import SwiftUI

@main
struct SentimentAnalyzerApp: App {
    let container: ModelContainer = {
        do {
            return try ModelContainer(for: JournalEntry.self)
        } catch {
            fatalError("Could not open the diary store: \(error)")
        }
    }()

    init() {
        #if DEBUG
        if MockData.isRequested {
            MockData.seed(into: container.mainContext)
        }
        #endif
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .tint(DiaryTheme.ink)
        }
        .modelContainer(container)
    }
}
