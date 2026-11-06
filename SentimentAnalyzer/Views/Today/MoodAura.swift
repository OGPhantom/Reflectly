//
//  MoodAura.swift
//  SentimentAnalyzer
//
//  The soft glow of the current mood behind today's writing.
//

import SwiftUI

struct MoodAura: View {
    let mood: Mood
    /// Fainter while there is nothing to read yet.
    var isQuiet = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme
    @State private var breathes = false

    var body: some View {
        ZStack {
            // One glow per mood, cross-faded, so the colour change is a fade, not a hue sweep.
            ForEach(Mood.allCases) { candidate in
                glow(candidate.color)
                    .opacity(candidate == mood ? 1 : 0)
            }
        }
        .opacity(isQuiet ? 0.45 : 1)
        .scaleEffect(breathes ? 1.06 : 1)
        .animation(reduceMotion ? .easeInOut(duration: 0.25) : .easeInOut(duration: 1.2), value: mood)
        .animation(.easeInOut(duration: 0.6), value: isQuiet)
        .onAppear { updateBreathing() }
        // Reset so the breath restarts when the tab comes back.
        .onDisappear { stopBreathing() }
        .onChange(of: reduceMotion) { updateBreathing() }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// Peak opacity is kept low enough that ink stays above 4.5:1 on top of it.
    private var peak: Double { colorScheme == .dark ? 0.30 : 0.45 }

    private func glow(_ color: Color) -> some View {
        Circle()
            .fill(
                RadialGradient(
                    stops: [
                        .init(color: color.opacity(peak), location: 0),
                        .init(color: color.opacity(peak * 0.33), location: 0.45),
                        .init(color: color.opacity(0), location: 0.70),
                    ],
                    center: .center,
                    startRadius: 0,
                    endRadius: 210
                )
            )
            .frame(width: 420, height: 420)
    }

    /// A slow breath; Reduce Motion keeps the glow still.
    private func updateBreathing() {
        if reduceMotion {
            stopBreathing()
        } else {
            withAnimation(.easeInOut(duration: 6).repeatForever(autoreverses: true)) {
                breathes = true
            }
        }
    }

    private func stopBreathing() {
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) { breathes = false }
    }
}

#Preview {
    MoodAura(mood: .warm)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(DiaryTheme.paper)
}
