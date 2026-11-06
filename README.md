# 💬 Sentiment Analyzer

An **on-device sentiment analysis app for iOS** built with **SwiftUI**, **SwiftData**, **Charts** and Apple's **Natural Language** framework.
Type a thought, keep a daily mood journal, or analyse any text file. Everything is scored locally on the iPhone, so no text ever leaves the device.

> 🎓 **Research project (2025).** This is the practical part of my research on sentiment analysis in mobile intelligent systems: how far on-device NLP on iOS can go in classifying the tone of short user texts in real time, without a server.

---

<p align="center">
  <img src="docs/screenshots/analyze.png" width="230" alt="Analyze screen">
  <img src="docs/screenshots/journal.png" width="230" alt="Mood Journal screen">
  <img src="docs/screenshots/tools.png" width="230" alt="Tools screen">
</p>

---

## ✨ Features

**Analyze**
- Real-time sentiment of any sentence: positive, neutral or negative
- Donut chart of all responses with tappable segments
- Overall sentiment of the conversation with a per-category breakdown

**Mood Journal**
- One entry per day, saved on the device with SwiftData
- Monthly calendar coloured by the mood of each day, with buttons to go back to earlier months
- Open any past day to reread, edit or delete its entry

**Tools**
- Analyse a `.txt` file (up to 1 MB), the clipboard or typed text
- Export the result as a **PDF** or **PNG** report and share it

**Design**
- Native grouped layout with one accent colour and sentiment colours used only for data
- Light and dark mode, Dynamic Type, VoiceOver labels

<p align="center">
  <img src="docs/screenshots/analyze-dark.png" width="230" alt="Analyze screen in dark mode">
  <img src="docs/screenshots/report.png" width="420" alt="Exported PDF report">
</p>

---

## 🧠 How the scoring works

1. `NLTagger` with the `.sentimentScore` scheme scores each sentence from −1 to +1; the text's score is the mean.
2. A small rule layer adjusts it for very short texts, intensifiers (*very*, *really*) and negations (*not*, *never*, *no*, *n't*). Keywords are matched as whole words.
3. The score maps to a category: above +0.2 is positive, below −0.2 is negative, anything between is neutral.

**Limitations.** Apple's built-in model is tuned for English and misreads some texts. For example, *"The feedback from the client was overwhelmingly positive"* scores negative. A custom Core ML model trained on domain data would be the next step.

---

## 🛠️ Tech Stack

- **SwiftUI**: the whole interface
- **SwiftData**: journal storage
- **Swift Charts**: the donut chart
- **Natural Language** (`NLTagger`): on-device sentiment scoring
- **ImageRenderer**: PDF and PNG export
- **SF Symbols**

---

## 📄 Requirements

- iOS 18.5+
- Xcode 16+

## 🚀 Installation

```bash
git clone https://github.com/OGPhantom/SentimentAnalyzer.git
open SentimentAnalyzer/SentimentAnalyzer.xcodeproj
```

Choose an iPhone simulator and press **Run**. No API keys or setup needed.
