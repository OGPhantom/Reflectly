# 💬 Sentiment Analyzer

A **mood diary for iOS that reads how you feel from what you write**, built with **SwiftUI**, **SwiftData**, **Swift Charts** and Apple's **Natural Language** framework.
Write a few lines about your day: the app reads their tone on the device, highlights the words that lift you up or weigh you down, and over weeks shows how your mood moves. No text ever leaves the iPhone.

> 🎓 **Research project (2025).** This app is the practical part of my research on sentiment analysis in mobile intelligent systems: how well on-device NLP on iOS can classify the emotional tone of short personal texts in real time, without a server, and how to make the result useful to a person rather than just a number.

---

<p align="center">
  <img src="docs/screenshots/today.png" width="230" alt="Today: writing the day's entry with highlighted mood words">
  <img src="docs/screenshots/diary.png" width="230" alt="Diary: month mosaic coloured by mood">
  <img src="docs/screenshots/insights.png" width="230" alt="Insights: the week's mood wave">
</p>

---

## ✨ Features

**Today**
- Write the day's entry in a calm, book-like editor
- The mood is read live as you type: *Warm*, *Even* or *Low*, with a score from −1 to +1
- Words that lift you are highlighted amber, words that weigh on you blue
- A soft mood glow behind the text follows the tone (a gentle cross-fade with Reduce Motion)
- Add text from the clipboard or a `.txt` file

**Diary**
- The month as a mosaic: each day coloured by its mood, earlier months one tap away
- Every entry with its mood, highlighted text and the words behind the score
- Edit, delete, or export an entry as a **PDF** or **image**
- Write for a day you missed

**Insights**
- Week or month at a glance, summed up in one sentence ("A mix of warm and low days")
- A mood wave chart: every day of the week, or one point per week for the month
- How many days were warm, even or low, and how many you wrote
- The words that lift you and the words that weigh on you most often

**Design**
- Warm paper, ink and a serif for your own words; amber and blue for moods (they differ in lightness, not just hue)
- Light and dark mode, Dynamic Type, VoiceOver labels and an audio graph for the chart

<p align="center">
  <img src="docs/screenshots/entry.png" width="230" alt="An entry with its highlighted words">
  <img src="docs/screenshots/insights-month.png" width="230" alt="Insights for the month">
  <img src="docs/screenshots/today-dark.png" width="230" alt="Today in dark mode">
</p>

---

## 🧠 How the mood is read

1. **Apple's model.** `NLTagger` with the `.sentimentScore` scheme scores each sentence from −1 to +1; the text gets the mean.
2. **Mood words.** A small hand-made lexicon finds words like *great*, *grateful*, *tired* or *deadline*, and flips a word after a negation (*not happy*).
3. **Blend.** On its own the model leans negative on everyday sentences (*"Planning to review PRs after lunch"* scores −0.6), and it rates single words poorly (*happy* alone gets −0.2). So when a text has mood words their balance carries 65% of the score; when it has none, the model's score is damped.
4. **Mood.** Above +0.2 is *Warm*, below −0.2 is *Low*, anything between is *Even*.

Found during the research: the blend fixes cases the model alone gets wrong, such as *"The feedback from the client was overwhelmingly positive"* (model −0.6, blend +0.4) and *"My app crashes randomly"* (model +0.6, blend −0.4).

**Limitations.** English only; the lexicon is small and does not understand sarcasm or context. A custom Core ML model trained on diary-style texts would be the next step.

---

## 🛠️ Tech Stack

- **SwiftUI**: the whole interface
- **SwiftData**: one entry per day, keyed by a time-zone-independent day key
- **Swift Charts**: the mood wave
- **Natural Language** (`NLTagger`): on-device sentence sentiment
- **ImageRenderer**: PDF and image export
- **SF Symbols**, system serif (New York)

---

## 📄 Requirements

- iOS 18.5+
- Xcode 16+

## 🚀 Installation

```bash
git clone https://github.com/OGPhantom/SentimentAnalyzer.git
open SentimentAnalyzer/SentimentAnalyzer.xcodeproj
```

Choose an iPhone simulator and press **Run**.

To see the app with a demo diary of about six weeks, add the launch argument `-SeedMockData YES` to the scheme (Debug builds only).
