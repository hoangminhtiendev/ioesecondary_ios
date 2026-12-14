# Ôn Thi Tiếng Anh HK2 Lớp 3
### English Semester Exam Practice — Grade 3

An iOS app built with SwiftUI to help Vietnamese Grade 3 students practice and review English for their semester exams. Features vocabulary flashcards, six interactive exercise types, timed tests, audio/image support, and a RevenueCat-powered subscription gate.

---

## Architecture Overview

```
App Entry
└── Thi_Hoc_Ky_Tieng_Anh_Lop_3App   (RevenueCat init, ViewModel injection)
    └── StartTab                      (TabView shell + custom tab bar)
        ├── Router                    (tab switching, tab bar visibility)
        ├── TriggerParticle           (fireworks/celebration state)
        └── ViewModel                 (all topic data, score state)
```

The app follows a straightforward **MVVM** pattern with environment-injected shared state.

---

## Layer Breakdown

### Configuration — `AppConfig.swift`
A single `enum` of static constants that defines the grade/semester, app title, RevenueCat API key, and JSON file names. Changing `gradeLevel` and `semester` here rebrands the entire app — designed for reuse across grade 3/4/5 editions.

### Data Layer

| File | Role |
|---|---|
| `Model/Models.swift` | All `Codable` structs: `Word`, `WordTopic`, `MultiChoiceQuestion`, `MultiChoiceTopic`, `PairGameTopic`, `ChoosePhoto`, `CompleteSentence`, `Grammar`, `Test`, `MixedQuestionDataType` |
| `ViewModel/Manager.swift` | Singleton. Loads `.json` files from the app bundle via a generic `load<T: Decodable>()` helper |
| `JsonData/*.json` | Seven bundled JSON files, one per exercise type |

`MixedQuestionDataType` is a polymorphic enum (`Codable`) that lets a single `Test` contain questions of any type — multi-choice, grammar, fill-in-blank, pairing, or photo selection.

### ViewModel — `ViewModel/ViewModel.swift`
`@MainActor final class ViewModel: ObservableObject`

- Holds all loaded topic arrays as `@Published` properties
- On `init`, fires `fetchData()` which calls `Manager` for every topic type concurrently inside a `Task`
- Tracks `answeredQuestions: [Bool?]` (nil = not attempted, true/false = result) and `wrongAnswers` for post-test review
- Owns `currentTest` and `isTimeOver` for the test flow

### Navigation — `StartTab.swift` + `Router`

```
StartTab
  ├── TabView driven by Router.selectedTab
  ├── Toolbar(.hidden) hides the native tab bar
  └── safeAreaInset → CustomTabBar (animated matchedGeometryEffect)
```

`Router` is an `ObservableObject` injected via environment. Any view can navigate to any tab by writing `router.selectedTab = .test` — no deep navigation stack needed for tab switching.

### Tab Views (7 tabs)

| Tab | File | Exercise Type |
|---|---|---|
| Vocabulary | `Learn.swift` | Flashcard slideshow with audio + images |
| MultiChoice | `MultiChoice.swift` | 4-option text/image/audio MCQ |
| Pairing | `Pairing.swift` | Match English ↔ Vietnamese word pairs |
| Grammar | `GrammarPractice.swift` | Arrange scrambled words into a sentence |
| Choose Photo | `ChoosePhotos.swift` | Hear audio, pick the matching photo |
| Sentence | `CompleteSentences.swift` | Fill in the blank |
| Test | `Tests.swift` | Timed mixed-type exam |

Each tab follows the same two-level pattern:

```
<TopicList>View      — shows topic cards (image + title)
  └── <TopicList>DetailView  — paged exercise questions for one topic
        └── SharedView components (ScoreView, HintView, etc.)
```

### Shared UI Components (`SharedView/`)

| Component | Purpose |
|---|---|
| `CardView` | Reusable card with image + label |
| `ScoreView` | Live score display |
| `HintView` | Toggleable hint overlay |
| `StatusView` | Correct/wrong feedback banner |
| `TimeRemainingView` | Countdown for timed tests |
| `ReviewWrongAnswersView` | Post-test wrong-answer review |
| `FinishedCongratulationsView` | Fireworks celebration screen |
| `ChipsView` | Responsive word-chip selector (Grammar/Sentence) |
| `TopicSlideView` | Swipeable topic banner |
| `QuantumParticleView` / `FireworksView` | Particle celebration effects |

### Utilities (`Ultilities/`)

| File | Role |
|---|---|
| `SoundManager.swift` | `AVAudioPlayer` singleton for bundled `.mp3` SFX |
| `AudioModelFileManager.swift` | File-system cache for downloaded audio |
| `PhotoModelFileManager.swift` + `PhotoModelCacheManager.swift` | File-system + in-memory image cache |
| `NetworkManager.swift` | `NWPathMonitor` online/offline state |
| `HapticManager.swift` | UIKit haptic feedback |
| `AudioImageView.swift` | Async-loading image+audio combo view |
| `DownloadingImageView.swift` | Remote image with loading state |
| `Extensions.swift` | Swift/SwiftUI extension helpers |
| `HTML2TextParser.swift` | Strips HTML tags from question strings |
| `AttributeText.swift` | Renders attributed/HTML text in SwiftUI |
| `HStackOrVStackModifier.swift` | Adaptive layout (portrait/landscape) |
| `TextBorder.swift` | Custom bordered text style modifier |
| `TrayHelper.swift` | Bottom tray/sheet helper |
| `DeviceType.swift` | iPad vs iPhone detection |

`CoreDataManager.swift` and `LastScoreManager.swift` are fully commented-out — score persistence was removed/deferred, currently tracked only in memory via `ViewModel.answeredQuestions`.

### In-App Purchase — RevenueCat
`Purchases.configure(withAPIKey:)` runs at app launch. An `@AppStorage("isSubscribed")` bool is refreshed from `customerInfoStream` and used to gate premium content via `PurchaseView`.

---

## Data Flow

```
Bundle JSON
    │
    ▼
Manager.load<T>()          (synchronous, Bundle.main)
    │
    ▼
ViewModel.fetchData()      (async Task, @MainActor)
    │  @Published arrays
    ▼
TabView → DetailView       (reads via @EnvironmentObject)
    │
    ▼
User interaction → ViewModel.answeredQuestions[]
    │
    ▼
ScoreView / ReviewWrongAnswersView / FinishedCongratulationsView
```

---

## Project Structure

```
Thi Hoc Ky Tieng Anh Lop 3/
├── AppConfig.swift                 # Grade/semester config + JSON filenames
├── Thi_Hoc_Ky_Tieng_Anh_Lop_3App.swift
├── Model/
│   └── Models.swift                # All data models
├── ViewModel/
│   ├── AppConfig.swift             # (mirrors root AppConfig)
│   ├── Manager.swift               # JSON loader singleton
│   ├── ViewModel.swift             # Main ObservableObject
│   ├── AudioLoadingViewModel.swift
│   ├── ImageLoadingViewModel.swift
│   └── Mockup.swift
├── TabViews/                       # One file per tab
│   ├── StartTab.swift              # Root TabView + Router
│   ├── Learn.swift
│   ├── MultiChoice.swift
│   ├── Pairing.swift
│   ├── GrammarPractice.swift
│   ├── ChoosePhotos.swift
│   ├── CompleteSentences.swift
│   ├── Tests.swift
│   ├── LaunchView.swift
│   └── PurchaseView.swift
├── Details/                        # Per-topic exercise detail screens
│   ├── LearnDetailView.swift
│   ├── MultiChoiceView.swift / MultiChoiceDetailView.swift
│   ├── PairingGameView.swift / PairingGameDetailView.swift
│   ├── GrammarView.swift / GrammarDetailView.swift
│   ├── ChoosePhotoView.swift / ChoosePhotoDetailView.swift
│   ├── CompleteSentenceView.swift / CompleteSentenceDetailView.swift
│   ├── TestView.swift
│   ├── MatchingGame/
│   │   ├── MatchingCardView.swift
│   │   └── WordOrderView.swift
│   ├── MatchingGamesView.swift
│   ├── MultiBlankSentenceQuizView.swift
│   └── ItemView.swift
├── SharedView/                     # Reusable UI components
├── Custom TabBars/                 # CustomTabBar + SemiCircleTabBar
├── EnumTabs/                       # TabViewEnum + TabItem
├── Ultilities/                     # Managers, helpers, modifiers
├── JsonData/                       # 7 bundled JSON data files
└── Resouces/Audio/                 # Bundled MP3 sound effects
```

---

## Tech Stack

| Technology | Why |
|---|---|
| **SwiftUI** | Declarative UI, fast iteration, native iOS look |
| **Swift Concurrency (async/await)** | Clean async JSON loading without callback hell |
| **RevenueCat** | Subscription management without writing StoreKit boilerplate |
| **AVFoundation** | Bundled audio playback for SFX and topic audio |
| **Network framework** | Lightweight online/offline monitoring |
| **Bundle JSON** | Zero-backend content delivery; works fully offline |

---

## Build & Run

1. Open `Thi Hoc Ky Tieng Anh Lop 3.xcodeproj` in Xcode 15+
2. Select an iOS 16+ simulator or device
3. Build & Run (`⌘R`)

No external package manager steps needed — Swift Package Manager fetches RevenueCat automatically from `Package.resolved`.

To adapt for a different grade/semester, change two lines in `AppConfig.swift`:
```swift
static let gradeLevel = 3
static let semester   = 2
```

---

## Key Design Decisions

- **`TabViewEnum` as a `View`** — each case renders its own tab body, keeping tab registration and routing in one place.
- **`MixedQuestionDataType` enum** — a single `Test` can contain any mix of question types without needing multiple arrays or type erasure via `Any`.
- **Environment injection for `ViewModel`, `Router`, `TriggerParticle`** — avoids prop-drilling through deep view hierarchies.
- **`AppConfig` enum (not struct/class)** — namespace-only, not instantiable, no accidental state.
- **CoreData removed** — score persistence was prototyped with CoreData but removed; `answeredQuestions` lives in memory per session.
