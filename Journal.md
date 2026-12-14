# The Journal — "Thi Hoc Ky Tieng Anh Lop 3"

A living dev diary. If you're new here: grab a coffee, this is meant to be read, not skimmed.

## The Big Picture

Picture a Vietnamese third-grader in the last week before their end-of-semester English exam. They don't want a textbook — they want something that feels like a game: swipe through flashcards, tap the right photo, drag words into the right order, take a mock test, and get a little "Great job!" screen when they nail it.

That's this app. It's a SwiftUI iOS study app built around six practice modes (word flashcards, multiple choice, pairing/matching games, "choose the photo," complete-the-sentence, grammar) plus a timed mock Test mode that mirrors the actual exam format. Under the hood it's basically a content player: all the actual questions live in JSON files, and the Swift code is the engine that turns that JSON into tappable, swipeable, audio-narrated quiz screens — with progress tracking, achievements, and a RevenueCat paywall for the "Pro" tier bolted on.

## Architecture Deep Dive

Think of the app like a small restaurant:

- **AppConfig** is the recipe card pinned to the wall — grade level, semester, branding strings, JSON filenames, RevenueCat keys. Nothing else should hardcode these; if you're opening a new "location" (a different grade), this card is (almost) all you touch.
- **Manager** is the pantry delivery guy. Every screen that needs data (topics, tests, games) asks `Manager.instance` for it, and `Manager` knows how to go fetch a JSON file and turn it into typed Swift structs (`Word`, `MultiChoiceTopic`, `PairGameTopic`, etc. — all defined in `Model/Models.swift`).
- **ViewModel** is the head waiter — a single `@MainActor ObservableObject` injected into the view hierarchy via `.environmentObject`. It asks `Manager` for everything up front (`fetchData()`), holds it in `@Published` arrays, and every screen reads from the waiter instead of going to the pantry directly.
- **TabViews / Details / SharedView** are the dining room — the actual SwiftUI screens, organized by "which practice mode" (`TabViews/`) and "the screen you land on inside that mode" (`Details/`), with cross-cutting pieces (score view, hint bubble, toast, custom tab bar) in `SharedView/`.
- **Ultilities** (yes, spelled that way in the codebase — see Gotchas below) is the utility drawer: audio session handling, Core Data, network monitoring, file caching for downloaded images/audio.

The data flow for a typical screen is: `App.swift` calls `viewModel.fetchData()` once on launch → `ViewModel` asks `Manager` for each topic type in parallel (`async let`) → `Manager` decodes the JSON into models → `ViewModel` publishes the arrays → SwiftUI views subscribe and render.

## The Codebase Map

```
Thi Hoc Ky Tieng Anh Lop 3/
├── AppConfig.swift              ← orphaned duplicate, NOT in the build target (see Gotchas!)
├── Thi_Hoc_Ky_Tieng_Anh_Lop_3App.swift   ← @main entry point, launch-time data fetch
├── Model/Models.swift           ← every Codable struct the JSON decodes into
├── ViewModel/
│   ├── AppConfig.swift          ← the REAL AppConfig (this is the one that compiles)
│   ├── Manager.swift            ← JSON loading (bundled + now remote-with-fallback)
│   └── ViewModel.swift          ← the single source of truth for @Published app data
├── TabViews/                    ← one file per practice mode's landing tab
├── Details/                     ← the actual quiz/game screens per mode
├── SharedView/                  ← reusable views (score, hints, toasts, cards, tab bar)
├── Ultilities/                  ← audio, Core Data, file/image caching, network monitor
├── JsonData/                    ← the bundled JSON content (the "included files" fallback)
└── Assets.xcassets              ← images or exam illustrations
```

## Tech Stack & Why

- **SwiftUI** — the whole app is declarative views + `@Published`/`@StateObject`. Chosen because this is a small, single-developer educational app where SwiftUI's speed-of-iteration beats UIKit's ceremony, and the animations (balloon particles, card flips) are exactly what SwiftUI is good at.
- **Swift Concurrency (`async`/`await`, `async let`, `Task`)** — all data loading uses structured concurrency instead of completion handlers, so `ViewModel.fetchData()` can fire off seven independent JSON loads in parallel with `async let` and just... read them back like normal variables. No callback pyramid, no manual dispatch-group bookkeeping.
- **RevenueCat** — handles the Pro subscription/paywall so we don't have to hand-roll StoreKit receipt validation.
- **Bundled JSON + `JSONDecoder`** — no backend, no server team, no API to maintain. Content is just JSON files shipped in the app bundle. Simple, offline-first, and (as of today) upgradeable without an App Store release — see below.

## The Journey

### 2026-08-24 — Teaching the app to phone home for fresh content

**The ask:** the exam content (topics, questions) currently only updates when a new build ships to the App Store. That's slow — if a typo or a wrong answer key gets caught, everyone's stuck with it until the next release. The fix: on launch, have the app check a handful of hosted JSON URLs (GitHub Pages) and use whatever's there *if it's valid*, otherwise silently keep using the JSON already bundled in the app.

**Where it landed:**
- `AppConfig.remoteJsonURLs` — a `[filename: urlString]` map pointing at `hoangminhtiendev.github.io/hocki2lop3/urls/*.json`. Six of the seven topic files are covered (word flashcards aren't hosted remotely — that's an existing-content decision, not an oversight).
- `Manager.updateTopicsFromServer()` — fires all six downloads in parallel via `withTaskGroup`, each with a 6-second timeout so a dead link can't hang app launch. A download only gets written to a local cache file (`Caches/RemoteJson/`) if the HTTP response is 2xx *and* `JSONSerialization` can parse the body at all.
- `Manager.load(_:)` — now checks the cache directory first and tries to `JSONDecoder().decode(T.self, ...)` it into whatever type the caller actually wants. If that fails for any reason (cache missing, network never wrote it, or the JSON parses but doesn't match the expected shape), it transparently falls through to the original bundled-JSON path. This is the real safety net: validity isn't just "is this JSON," it's "does this decode into a `MultiChoiceTopic`," etc.
- `ViewModel.fetchData()` — now `await`s `updateTopicsFromServer()` before kicking off the `async let` loads, so a fresh, valid download gets used on the very same launch that fetched it (not "next time").

**Aha moment:** validation didn't need a second code path. Instead of writing a bespoke JSON-schema checker per topic type, the *existing* generic `load<T: Decodable>` already tries to decode into the caller's expected type — so reusing that exact call site as the validation gate means "invalid" and "doesn't match the model" are handled by the same one-liner (`try? JSONDecoder().decode(...)`), for free, with zero duplicated logic.

**Design choice worth flagging:** this blocks app launch on network for up to ~6 seconds in the worst case (all six requests timing out). That's a deliberate tradeoff to satisfy "check for updates at launch, use them if valid" — if this ever feels laggy in practice, the next move is to load bundled/cached data immediately and let the remote check happen in the background for *next* launch instead.

### 2026-09-05 — Complete-the-sentence learns to have more than one blank

**The ask:** every "complete the sentence" question so far has had exactly one blank and one answer — `CompleteSentence.answer` was hard-typed as a single `String`. But some content naturally wants more than one blank per sentence, e.g. `"a _ _ _ _ and a _ _ _"` needing both `cake` *and* `cup`. Needed: a sentence with N separate blanks, each checked against its own answer, without breaking any of the 328 existing single-blank questions already live in `JsonData/completeSentenceTopics 2.json`.

**Where it landed:**
- `CompleteSentence.answer` is now `[String]` (`Models.swift`), with a hand-written `init(from:)` that accepts *any* of the shapes the JSON already used for this field (see the Aha moment below) and normalizes them all to an array.
- `CompleteSentenceDetailView.sentenceSegments(for:)` replaces the old `sentence.split(separator: "_")` (which only ever handled 1–2 pieces). It's a regex walk — `_+(?:[ \t]+_+)*` — that treats any run of underscores, even ones separated by single spaces (`"_ _ _ _"`), as *one* blank, while a real word in between (`"a _ _ _ _ and a _ _ _"`) correctly starts a new blank group. Blank index `i` in the sentence maps positionally to `answer[i]`.
- `userAnswer: String` became `userAnswers: [String]` (one slot per blank, resized on question change), and `SpaceView` no longer takes the whole `CompleteSentence` — just the one word it's responsible for (`expectedAnswer: String` + a `Binding<String>` into that slot). That's what let two `SpaceView`s render side-by-side for a two-blank sentence without either one knowing the other exists.
- `checkAnswer()` now zips `userAnswers` against `completeSentence.answer` element-by-element instead of comparing two whole strings.
- `MixedAnswerDataType.completeSentence` went from `String` → `[String]` too, so the "already answered" / review-mode rendering (`AnsweredString`, and the inline per-blank `Text` in `sentenceView`) shows the right word under the right blank.

**Aha moment (the real gotcha):** I assumed I only had to support "single string" (existing 328 questions) vs. "JSON array" (the one seed example, id 46) as the two `answer` shapes. Wrong — a scan of the live JSON turned up **10 more entries already using a *third* format**: a comma-separated string, e.g. `"answer": "cat, cup"` (ids 19–23, 48, 49, 51, 53), clearly hand-authored before this feature existed in code. Decoding those as a 1-element array (`["cat, cup"]`) would've silently mismatched a 2-blank sentence against a 1-element answer array for 10 real questions. Fix: the fallback decode path for a plain string now also splits on `,` and trims — verified safe by grepping the whole dataset for any single-blank answer that happens to contain a comma (zero hits, so the split can't misfire on legitimate content).
- Also found while grepping: ids 50 and 51 have a comma-bearing `answer` (`"car, cup"` / `"cat, cake"`) but their `sentence` has **no underscores at all** — a pre-existing content typo, not a code bug. Left alone; flagged for whoever edits that JSON next.

**How I actually verified this** (not just "it builds"): wrote a standalone Swift script (outside the Xcode target) that pulls in the exact same decode-and-segment-parse logic and runs it against the *real* `completeSentenceTopics 2.json` — all 330 scenes, not a hand-picked sample. Then ran the app in the iOS Simulator and manually stepped through all 19 questions of the "In the school playground" topic via `xcrun simctl`-booted device + the simulator-control tool, confirming both the single-blank path (no regression) and the new two-blank path (`"b_ l_"`, question 19) render as two independent input fields that each track their own character count.

**Design choice worth flagging:** the blank-grouping regex treats "how many separate underscore-runs are in the sentence" as the source of truth for how many answers to expect — *not* "how many characters are in each run." A run's underscore *count* is purely a cosmetic hint from whoever wrote the JSON (e.g. `"_ _ _ _"` for a 4-letter word); the actual input field width still comes from `answer[i].count`, exactly like the old single-blank code did with `sentence.answer.count`. Don't try to "fix" a mismatched underscore count to match the answer length — it's unnecessary and the UI never uses it as a width source.

### 2026-09-05 — The second blank that wouldn't count itself

**The ask (a bug report on the feature above):** in a two-blank sentence like `"b_ l_"`, the *first* blank always worked, but the *second* one had a genuinely uncanny bug: type a letter into it, and the character visibly appears in the field (native text input echoing fine) — but its `"count / expected"` label stays frozen at `"0 / 1"` forever, no matter what's typed. Reproduced identically by the user testing on their own device via Xcode, which ruled out "it's just the simulator" from the start.

**The chase (four wrong turns before the real one):** the visible symptom — cursor moves, characters echo, state never updates — pattern-matches almost every classic SwiftUI focus bug in the book, so that's where the investigation went first:
1. Swapped a shared `@FocusState` enum for per-`SpaceView` boolean `@FocusState` (the theory: sibling `TextField`s losing sync). Didn't fix it.
2. Found and fixed a real but *secondary* bug along the way: `sentenceView`'s blank-rendering branched between a live `Binding` and a `.constant("")` fallback depending on whether `userAnswers` had resized yet for the new question. Switching which case of an `if`/`else` a `ViewBuilder` renders **always tears down and rebuilds that view**, `.id()` or not — which resets `@FocusState` and can drop a keystroke mid-flight. Fixed by making the blank's `Binding` unconditionally safe (bounds-checked get/set) instead of branching. Real fix, but not *the* fix — the reported bug still reproduced after this.
3. Added `.textContentType(.oneTimeCode)` (suppresses iOS's QuickType predictive bar, a real source of "input isn't committed yet") and an explicit `.simultaneousGesture` to force focus on tap rather than trust `TextField`'s implicit wiring. Both reasonable hardening; neither was the cause.
4. Only after wiring an `NSLog` directly inside the blank's `Binding.set` closure (bypassing SwiftUI's `onChange` entirely, in case the diffing itself was the problem) did the actual cause show up in the console: **`DEBUG_BINDING_SET index=1 newValue=l answersCount=1`.** `answersCount=1` on a question with two blanks. The eager resize (`userAnswers = Array(repeating: "", count: completeSentence.answer.count)`, run from `.onChange(of: currentQuestionIndex)`) just wasn't keeping up with the actual render — so the *original* bounds-checked setter from step 2 (`guard userAnswers.indices.contains(index) else { return }`) was hitting its guard on every single keystroke into the second blank and silently discarding the write. Forever. No error, no crash, nothing to see except a counter that never moves.

**Where it actually landed:** the blank's `Binding` setter now *grows* `userAnswers` to fit instead of bailing out when it's too short:
```swift
set: { newValue in
    if userAnswers.count <= index {
        userAnswers.append(contentsOf: Array(repeating: "", count: index - userAnswers.count + 1))
    }
    userAnswers[index] = newValue
}
```
That's the one-line fix for the one-sentence bug report. Everything from the four wrong turns stayed in, because each one *is* a real fix for a real (if secondary) problem — just not the one in the bug report.

**Aha moment:** a bounds guard (`guard ... else { return }`) and a self-healing resize (`grow, then write`) look almost identical at a glance, but they fail in opposite directions. The guard is "correct" in the sense that it can't crash — but it achieves that by *silently discarding data*, which is worse than a crash for something that's supposed to save what the user typed. Whenever a write path has a size/bounds precondition that "should never be violated in practice," ask what happens on the keystroke where it's violated anyway (a stale resize, a race, an off-by-one) — silently dropping it is rarely the right answer.

**How this was actually verified:** drove the simulator through the exact repro (`"b_ l_"`, question 19: type `a` into blank 1, tap blank 2, type `l`) after landing the grow-instead-of-guard fix, and confirmed `DEBUG_SPACEVIEW expectedAnswer=l userAnswer_now=l` in the console *and* the on-screen `"1 / 1"` counter updated — first time either had happened in the entire debugging session. The user had independently produced the pinpointing evidence in the first place: their own real-hardware console log showed the exact same `answersCount=1` line before the fix went in, which is what turned this from a guess into a confirmed root cause — this bug was never simulator-specific, and neither was the fix.

**Design choice worth flagging:** this leaves *two* mechanisms that both try to keep `userAnswers` sized correctly — the eager resize on question change, and the now-self-healing setter. That's deliberate belt-and-suspenders, not redundancy to clean up: the eager resize is what makes `hasIncompleteAnswer`/`checkAnswer` see a correctly-sized array *before* the user types anything, and the self-healing setter is what makes a single keystroke correct even if that resize hasn't landed yet for whatever reason. Removing either one reopens a version of this exact bug.

### 2026-09-06 — Turning the blank into a row of boxes

**The ask:** the blanks in Complete Sentence were a single continuous `TextField` — dotted placeholder, native cursor, characters flowing left-to-right with no visual structure. Kid-friendly it was not. The request was to port an existing Android Jetpack Compose component (`AnswerBoxes`) that renders one bordered, colorable box per expected character — the "enter your code" look — and use it in place of the plain field.

**Where it landed:**
- New `SharedView/AnswerBoxesView.swift` — one `RoundedRectangle` box per character of `expectedAnswer`, sized off `fontSize * 34/26` (the exact ratio the Android version used), with `isLocked`/`correct` params that flip border/fill to `.quizCorrect`/`.quizWrong` (new `Color` statics in `EXTs/ColorExtx.swift`) when set.
- `SpaceView.swift` keeps its entire focus/auto-advance/debounce machinery untouched — it's still one real `TextField` per blank, driving the same shared `FocusState<BlankFocus?>`. Only the *visual* layer changed: the old invisible `Text(expectedAnswer).opacity(0)` (there purely to size the hit target) is now `AnswerBoxesView` doing double duty as both the visible UI and the sizing/tap-target layer, with the real `TextField` still overlaid on top but now fully hidden (`.foregroundColor(.clear)`, `.tint(.clear)`) so its own glyphs and caret don't show through the boxes underneath.
- Losing the native caret needed a replacement "where do I type next" cue, so `AnswerBoxesView` takes an `isActive` flag (`focusedBlank.wrappedValue == focusValue`, computed in `SpaceView`) and gives the next-to-fill box a thicker highlighted border. Small addition beyond a literal Android port, but necessary — without it there'd be zero indication of caret position at all.

**The real design question, settled with data, not guesses:** `AnswerBoxesView` needed one box per character — but does `expectedAnswer` ever contain spaces or punctuation, which would need different handling than letters? Rather than guess, I actually queried `completeSentenceTopics.json` and `completeSentenceTopics 2.json` for real answer lengths/shapes. Verdict: **overwhelmingly single-letter-run fragments inside a word** (`"sev___een"` → `"ent"`), but a *few real, currently-committed* entries (ids 60, 177 in the "2" file) are full phrases typed into one blank — `"I have a cup."`, `"It's a red bell."` — spaces, apostrophe, and a trailing period all included and all counted in `expectedAnswer.count`. So: box-per-character including punctuation (it has to be literally typed, per real data), but a space character renders as a plain gap instead of a bordered box — a box drawn around a space is visually indistinguishable from an empty box, and would make the two phrase-style questions look like one long undifferentiated 13-box strip. The typing mechanics didn't change at all — the kid still has to actually press spacebar for the space to register, exactly like before; only what gets *drawn* at that character index changed.

**Gotcha (new one, not the rotation one below):** the new file didn't compile at first — not a code error, an Xcode target-membership one. `SharedView/` is a classic `PBXGroup` with explicit file references, *not* one of the `PBXFileSystemSynchronizedRootGroup` folders (`EXTs/`, `...Tests/`, `...UITests/` are the only three that auto-pick-up new files dropped on disk). A file created directly on disk under `SharedView/` silently isn't part of any build target until something adds it to `project.pbxproj` — `xcodebuild` failed with "cannot find 'AnswerBoxesView' in scope" even though the file existed right next to `SpaceView.swift`. Fixed by installing the `xcodeproj` Ruby gem and scripting the same group+target insertion Xcode's "Add Files" would do (`group.new_reference` + `target.add_file_references`) — a 10-line diff to `project.pbxproj`, not a hand-edit.

**How this was actually verified:** built via `xcodebuild` (caught the target-membership issue above for real, not just in theory), then ran the app in a **freshly-created** simulator (`xcrun simctl create`) rather than the one already booted — the existing one had a stuck system "Apple Account Verification" alert from a signed-in iCloud account that no synthetic tap could dismiss (it's a springboard-level alert, outside the app process XCTest-style automation can reach — not a bug in anything here, just a reason to keep a clean throwaway simulator around for UI testing). From there, navigated Grammar → Complete tab → a real "ball" question, typed `b` into the single-character blank, and watched it render inside the box with the correct border color, then confirmed the `1/1` counter updated — first real on-device confirmation that the box swap works end-to-end, not just "the types line up."

**Design choice worth flagging:** `AnswerBoxesView`'s `isLocked`/`correct` params are always passed as `false`/`nil` from `SpaceView` today. The post-submit "already answered" rendering (`sentenceView`'s `else` branch — a plain `Text` with a translucent black background) is a completely separate code path that was never touched, so per-blank right/wrong coloring doesn't show up after Submit yet even though the component supports it. Wiring that up would mean computing per-index correctness in `checkAnswer()` (today it's one whole-array `==` comparison) and swapping that `Text` branch for a locked `AnswerBoxesView` too — deliberately left alone since it wasn't part of what was asked, but it's the obvious next step if per-blank feedback coloring is wanted.

**Follow-up the same day — flashing "you are here" border + backspace across blanks:** two usability gaps came back from actually handing the boxes to a kid: (1) with the caret gone (hidden on purpose above), there was no obvious sign of *which* box was live besides a slightly thicker static border — easy to miss; (2) backspacing an empty blank did nothing, so clearing a wrong answer in blank 2 of a multi-blank sentence meant reaching over and tapping blank 1 by hand.
- **The flash:** `AnswerBoxesView` now owns `@State private var isFlashing`, flipped once in `.onAppear` inside a `.repeatForever(autoreverses: true)` animation — cheap because there's normally at most 1–2 `AnswerBoxesView`s alive per question, so a handful of always-running animations cost nothing noticeable. Only the box where `isNextToFill` is true reads it, alternating its stroke between the normal theme color and `.orange`; every other box, and the same box once it locks, is unaffected.
- **The backspace jump:** `SpaceView`'s hidden `TextField` gained `.onEmptyBackspace { ... }` — checks `userAnswer.isEmpty` and, if so and this isn't already the first blank, sets `focusedBlank.wrappedValue = .blank(index - 1)` and reports the keypress as handled; otherwise reports it as ignored so the system performs the normal single-character delete. This is deliberately the mirror image of the forward auto-advance block a few lines above it (`newValue.count == expectedAnswer.count` → `.blank(index + 1)`), which has been in production and untouched since the two-blank feature landed — same shared-`FocusState` mechanism, opposite direction, so it inherits that mechanism's track record rather than being a new risk.
- **The gotcha:** the obvious API for "did the user press delete" — SwiftUI's `.onKeyPress(.delete)` — needs iOS 17, but this app target's actual `IPHONEOS_DEPLOYMENT_TARGET` is **16.0** (the project-level default of 18.2 grepped for during the first pass was a red herring — only the *project* defaults and the test targets sit at 18.2; the real app target's Debug/Release configs are the 16.0 ones, further down in `project.pbxproj`). Fix: a small `View.onEmptyBackspace(_:)` extension in `Extensions.swift` that branches on `if #available(iOS 17.0, *)` and is a silent no-op below it, so the app still builds and runs for the 16/pre-17 floor — the feature just doesn't activate there. Lesson: when a build setting matters, grep for *every* occurrence and check which one actually governs the target you're editing, not just the first match.
- **How this was verified, and where verification stopped:** the flashing border was confirmed live in the simulator — screenshots show the active single-character blank cycling to an orange stroke, and correctly reverting to the static theme-color border the instant it's filled (no next box to flash to, since the blank's length was 1). The backspace jump could **not** be driven live: this simulator-control tool's `text` action only injects printable ASCII + newline ("6 unsupported characters dropped" was the tool's own answer when a raw backspace byte was tried), and it has no separate key-press action for Delete — a real gap in what's automatable here, not a gap in the app. Confidence in this one rested on code review and its structural symmetry with the already-proven forward-advance path, not on an on-device replay. **That confidence was wrong — see the correction right below.**

**Correction, same day — `.onKeyPress(.delete)` doesn't fire from the software keyboard at all:** the user tried it on a real run and reported no jump ever happened. Not a timing bug, not a guard-condition-off-by-one — `.onKeyPress` simply never received the on-screen keyboard's delete key. In hindsight the earlier "verification stopped here, confidence rests on code review" note was the tell: an API whose actual trigger condition can't be exercised by *any* available tool is exactly the kind of thing that deserves more suspicion, not a pass on the strength of "the docs say it should work." `.onKeyPress` is built around UIKit's hardware key-event pathway (`UIKeyCommand`/press events) — the software keyboard's delete key doesn't reliably travel that path on iOS, only actual physical keyboards do.
- **The real fix:** swapped the plain SwiftUI `TextField` for a new `SharedView/BackspaceAwareTextField.swift`, a small `UIViewRepresentable` wrapping a real `UITextField` whose `Coordinator` implements `UITextFieldDelegate.textField(_:shouldChangeCharactersIn:replacementString:)`. This is the one signature virtually every native "OTP code" input relies on for exactly this: backspacing an *already-empty* field calls it with an empty `replacementString` and a zero-length `range` — a signature no other edit produces, so it's unambiguous and needs no iOS-version gate at all (this delegate method has existed since UITextField itself).
- **Keeping the blast radius small:** the representable only replaces the literal `TextField(...)` initializer and the handful of modifiers that only make sense on a *SwiftUI-native* text input (`.keyboardType`, `.focused`, `.autocapitalization`, `.textContentType`, etc. — none of these do anything on a `UIViewRepresentable`, so they had to move into `makeUIView` as direct `UITextField` property assignments instead). Everything downstream that just watches the `$userAnswer` binding — `.limitText`, the auto-advance `.onChange(of: userAnswer)`, the debounce `.onReceive`, `.id(fieldId)` — didn't need to change at all, because they don't know or care what produced the binding's value.
- **Bridging `@FocusState` to a `UIViewRepresentable`:** there's no automatic version of `.focused(_:equals:)` for a custom UIKit view. The manual equivalent: pass in the already-computed `isFocused: Bool` (the same `focusedBlank.wrappedValue == focusValue` comparison `AnswerBoxesView`'s flash already used), and in `updateUIView` call `becomeFirstResponder()`/`resignFirstResponder()` when it disagrees with `uiView.isFirstResponder` — that's the forward direction (shared state → this field). For the reverse direction (a tap lands directly on the field before `SpaceView`'s own tap gesture claims focus), `textFieldDidBeginEditing` calls back into `onBecomeFirstResponder`, which sets `focusedBlank.wrappedValue = focusValue` — the same belt-and-suspenders shape the existing `.simultaneousGesture` tap handler already used, just mirrored into the delegate.
- **What this means for the iOS 16 floor:** unlike the `.onKeyPress` attempt, this needed no `#available` gate — `UITextFieldDelegate` predates every iOS version this app supports — so the now-dead `View.onEmptyBackspace(_:)` availability-branching extension was deleted from `Extensions.swift` rather than left around unused.
- **Verified:** rebuilt clean via `xcodebuild`, then re-ran in the simulator — typing into the new UIKit-backed field still shows the character in its box and updates the `1/1` counter correctly (the regression risk from swapping the whole text-input implementation), and the flashing border still behaves the same as before. The backspace jump itself is still **not** independently verified live, for the same tooling reason as before — worth being explicit that this remains outstanding, rather than repeating the earlier mistake of treating "I can't find a way this could fail" as equivalent to "I watched it work."

**Second correction, same day — the `BackspaceAwareTextField` swap broke the keyboard entirely:** the user reported the keyboard stopped appearing at all, and the little "hide keyboard" toggle button (driven by `isKeyboardVisible`, itself driven by `UIResponder.keyboardWillShowNotification`) had vanished too. This was a real, self-inflicted regression, and a more fundamental one than the flashing-border/typing checks above happened to catch.
- **Root cause:** `focusedBlank` was still declared `@FocusState<BlankFocus?>` in `CompleteSentenceDetailView`, left over from before `BackspaceAwareTextField` existed. `@FocusState` isn't a passive box — SwiftUI actively resets it to `nil` the instant no view in the current render pass claims that value via `.focused(_:equals:)`. Swapping the SwiftUI `TextField` (which *did* declare `.focused(focusedBlank, equals: focusValue)`) for a `UIViewRepresentable` (which structurally *cannot* — `.focused()` only registers with SwiftUI-native focusable views) meant nothing claimed the value anymore, so every `focusedBlank.wrappedValue = focusValue` assignment — the `onAppear` autofocus, the tap gesture, the forward auto-advance, all of it — got silently discarded on the very next render pass. Not just the new backspace feature: *all* focus in this view, keyboard included, stopped working the moment `BackspaceAwareTextField` replaced the declaring view. The flashing-border check earlier in this entry didn't catch it because that check was screenshotted in the same narrow window before the reset landed.
- **The fix:** stopped using `@FocusState` for this at all. Changed `focusedBlank` to plain `@State private var focusedBlank: BlankFocus?` in `CompleteSentenceDetailView`, and `SpaceView`'s parameter from `FocusState<BlankFocus?>.Binding` to plain `Binding<BlankFocus?>`. Plain `@State` has no "must be actively claimed by a view" bookkeeping — it just holds whatever's assigned to it — which is exactly what's needed now that focus is 100% manually driven through `BackspaceAwareTextField`'s own `becomeFirstResponder`/`resignFirstResponder` calls. Every calling convention (`.wrappedValue`, `==` comparisons) is identical between the two, so this was a type-level change only, not a logic rewrite.
- **How this was actually confirmed, this time:** added temporary `print()` debug logging inside `BackspaceAwareTextField.updateUIView` and launched the app via `xcrun simctl launch --console-pty` (streams the app's real stdout, unlike the screenshot-only simulator-control tool used elsewhere in this session) to watch what actually happened on a real navigation. Before the `@State` fix: `updateUIView` never even saw `isFocused=true` for more than an instant. After the fix: confirmed in the live log that `becomeFirstResponder() -> true`, with a real non-zero window and frame — proof the field was genuinely gaining first-responder status, not just "probably going to work." This is the same category of mistake as the `.onKeyPress` correction above (trusting review over a live signal) — this time the mistake was caught by finally reaching for the live signal that exists (console log streaming) instead of settling for the screenshot-only tool that had been used for every check so far.
- **The still-unresolved wrinkle:** even after confirming `becomeFirstResponder` succeeds and typing genuinely works end-to-end, the on-screen software keyboard itself never visually renders in this particular simulator/tooling session, and `keyboardWillShowNotification` never fires (only a stray `willHide`) — checked with the host's `ConnectHardwareKeyboard` simulator default both on and off, no difference either way. This looks like a characteristic of this specific automation environment rather than anything `BackspaceAwareTextField` controls (the actual, verifiable focus/typing mechanics are confirmed correct), but it means the *visual* keyboard-appearing and toggle-button behavior specifically could not be re-confirmed live the way the underlying focus mechanism was. Worth the user double-checking on their own device/Simulator.app directly rather than trusting this session's screenshots for that one specific piece.
- **All temporary debug `print()` statements (in `BackspaceAwareTextField` and `CompleteSentenceDetailView`'s keyboard notification observers) were removed before shipping** — they did their job for this investigation and had no reason to ship.

### 2026-09-06 (still) — Fixing the flash for real, then teaching boxes to be tapped individually

Two more asks landed the same day: (1) the flashing border was following the *wrong* box — stuck flashing on the first box of the first blank while the box actually being typed into sat static — and (2) each individual character box should be tappable to jump editing straight there, not just "this blank somewhere."

**The flash bug's real cause:** the original flash was `@State private var isFlashing` on `AnswerBoxesView`, flipped once in `.onAppear` inside `withAnimation(.repeatForever)`. That's a *per-instance* animation phase, and with several `AnswerBoxesView`s mounted (one per blank) and re-rendering on every keystroke, nothing guarantees those phases stay attached to the box that's actually active — the symptom was exactly what a desynced/orphaned animation looks like. The fix threw the whole mechanism out: `AnswerBoxesView`'s body is now wrapped in `TimelineView(.periodic(from: .now, by: 0.5))`, and on/off is derived straight from `context.date` — a pure function of wall-clock time, no `@State` to desync in the first place, and every active box across the sentence now blinks in sync as a side effect. Confirmed live: the flash correctly follows focus from blank to blank now, immediately, every time.

**Tap-to-edit-a-specific-box needed a real caret concept that didn't exist yet:** `AnswerBoxesView` previously inferred "the active box" as `typedCharacters.count` — always the next empty slot. That's fine for append-only typing but wrong the moment a kid taps an *earlier*, already-filled box to fix a mistake. Added `SpaceView`-owned `@State private var caretIndex`, decoupled from `userAnswer.count`, fed into `AnswerBoxesView` as `activeIndex`; typing still advances it normally (via `BackspaceAwareTextField`'s `textFieldDidChangeSelection` reporting the real UIKit caret back), but a tap can now override it to any position.

**Getting the tap itself to register took three real attempts, each ruled out with live evidence, not guesses:**
1. **A `.onTapGesture` on each individual box** (inside `AnswerBoxesView`) — silently ate every tap. The real (invisible) `UITextField` sits on top of the boxes in z-order for the whole row, and a plain gesture on a view underneath it just loses that fight.
2. **`.simultaneousGesture` on each box instead** — same result. `.simultaneousGesture` is what already makes `SpaceView`'s existing *whole-row* tap-to-focus work alongside that same overlaid field, so the assumption was it'd work again one level deeper. It didn't — nested per-box simultaneous gestures apparently don't get the same treatment against a native UIKit view's own touch handling that a single outer one does.
3. **Upgrading the whole-row gesture to `SpatialTapGesture`** to get a tap location and resolve the box index from it (piggybacking on the *one* gesture placement already proven to co-fire) — this was the most plausible fix yet, and it still failed: logging proved the gesture's `.onEnded` handler was never called, not once, while focus still correctly moved on tap. That last fact was the real tell — **something was moving focus, and it wasn't any SwiftUI gesture at all.** The field's own native tap-to-focus handling had been doing 100% of that work unassisted the whole time, on every tap, in every earlier single-blank test — the original "belt and suspenders" comment justifying the outer `.simultaneousGesture`'s existence was never actually true; it just never got the chance to be *proven* false until a test needed the tap's *location*, not just its occurrence.
4. **The fix that actually worked:** a `UITapGestureRecognizer` added directly to the same `UITextField` in `makeUIView`. No competing view, no ambiguity about whose touch-handling wins — it's the same view either way.

**Even with the tap detected correctly, the caret still didn't move — a fourth, separate bug:** logging the exact `shouldChangeCharactersIn` range on every edit showed the field kept reporting a plain end-of-text caret `(1, 0)` instead of the intended `(0, 1)` selection, right up until the moment a two-part fix landed:
- The `updateUIView` caret-reposition check required `uiView.isFirstResponder == true` *synchronously*, at the exact moment it ran. Tapping a box in a blank that wasn't already focused hits this exact case: at that instant, first-responder-ness hadn't been granted yet (that's *also* deferred a tick, for the well-documented reason above), so the caret-fix's outer guard read false and skipped entirely — with nothing left to retry it once `isFocused` stopped changing again. Fix: fold the caret-reposition into the *same* deferred block as `becomeFirstResponder()`, in that order, so both land together.
- Separately, even the "already-focused, tap a different box" case needed its own reapplication deferred a tick: the field's own native tap-to-position-cursor handling fires from the same physical touch as the custom recognizer, their relative order isn't guaranteed, and the native one was sometimes winning and silently overwriting a selection set synchronously moments earlier.
- **Verified with the actual delegate payload, not just the visual result:** logged `shouldChangeCharactersIn`'s `range`/`string` directly. Before the fix: `range={1, 0} string=x` on a tapped, already-filled box — a plain append, immediately truncated back to the original character by the pre-existing `limitText` truncation, which is *why* the box visually appeared to "reject" the new letter with no error of any kind. After: `range={0, 1} string=x` — a genuine replace-the-selected-character edit, and the box correctly shows the new letter.

**Design choice worth flagging:** the now-dead `AnswerBoxesView.boxIndex(atX:)` static helper and the `SpatialTapGesture` attempt were deleted rather than left commented out once the `UITapGestureRecognizer` fix landed — `boxIndex(atX:)` itself survived, just called from `BackspaceAwareTextField`'s `onTapAtX` callback instead of a SwiftUI gesture handler, since the geometry math (box size, spacing, space-as-gap) still only needs to live in one place.

**How this was all actually verified:** every one of the four sub-bugs above was diagnosed from a live `xcrun simctl launch --console-pty` log showing the actual `UITextFieldDelegate` callbacks and their exact arguments — never from "the code looks right" or a screenshot alone. The final state was confirmed by a screenshot showing a tapped, retyped box showing the new character, cross-checked against the log line `shouldChangeCharactersIn range={0, 1} string=x` for that exact keystroke.

### War story: the grammar answer that wouldn't forget

**Symptom:** in `GrammarDetailView`, moving to the next word-ordering question and tapping a chip produced an answer glued onto the *previous* question's answer — "I like cats" + "she" = "I like cats she".

**Why:** two sources of truth. `GrammarDetailView` owned `userAnswer` and dutifully wiped it in `.onChange(of: grammar)`. But `ChipsView` owns its *own* `@State private var selectedTags`, and SwiftUI reuses the same `ChipsView` instance when only its `tags` input changes — so `@State` survives. The very next tap appended to the stale selection and reported the whole thing back via `didChangeSelection`, overwriting the freshly-cleared `userAnswer`. Like wiping the whiteboard while your friend still has the old notes in their pocket and reads them back to you.

**Fix:** `.id(grammar)` on the `ChipsView`. A new question means a new identity, which means SwiftUI throws the old view (and its `@State`) away and builds a fresh one.

**Lesson:** resetting a parent's state doesn't reset a child's private `@State`. When a reusable component keeps internal state that belongs to "the current item", tie its identity to that item with `.id(...)`.

**Sequel — the log that lied:** debug prints inside `.onChange(of: grammar) { newValue in ... }` showed a question's text next to a *different* question's chips. The closure was reading `grammar` (the view's property), which inside `onChange` can still hold the *previous* value; only `newValue` is guaranteed fresh. And printing `tags` right after `tags = ...` doesn't reliably show the new value either, since the `@State` write lands on the next render. Fix: build everything from `newValue` into a local `let`, assign it, and print the local. Rule of thumb: inside `onChange`, trust the parameter, not `self`.

### Feature: "pack your bag before the trip" — offline preloading on the start button

**What:** tapping "Bắt đầu thi" now generates the test first, asks `TestMediaPreloader` which of *that test's* images/audio aren't on disk yet, and downloads only those, with the start button itself turning into a progress bar ("Đang tải dữ liệu… 52%"). Everything already cached? The test opens instantly. Like packing a bag before a road trip instead of stopping at every gas station.

**Why per-test, not per-grade:** a test is ~200 random questions, so it needs about 100 files. Downloading only what this test needs keeps the wait short, and over time the cache fills up naturally.

**The key-matching trap:** the preloader is useless unless it saves files under *exactly* the key each question view looks up later (`fileNameWithoutExtension` for most, `"grammar-\(id)"` for grammar audio, whitespace stripped). Those rules live in one place, `TestMediaPreloader.mediaItems(for:)`. If a view changes its key, that function has to change with it.

**War story #1: the offline speaker that never showed.** `DownloadingImageView` checked whether *audio* was cached by asking the *photo* cache. Always a miss, so it fell back to a network HEAD request every time, and offline the speaker button simply never appeared. Fixed to ask `AudioModelFileManager`.

**War story #2: "check your connection" when the connection was fine.** The first real run said 11 files failed. They weren't network failures. Some links 404 (`ioe3/photos/itsblue.png`, …), and some JSON entries had a *sentence* (`"The bed is old."`) in a URL field. Retrying can never fix those, so the preloader now classifies results: 2xx = save, 4xx = broken link (log + skip), network error/5xx = real failure (alert with Thử lại / Vẫn bắt đầu / Huỷ). Non-http strings are filtered out before downloading.

**Lesson:** the free trial is only consumed in `launch(_:)`, when the test actually opens. A kid on bad Wi-Fi shouldn't burn their one free try on a failed download.

### 2026-09-25 — The grammar "Next" button that went on strike during tests

**Symptom:** inside a `TestView`, answering a grammar question and tapping **Next** did… nothing. You'd hear the correct/wrong sound, but you stayed on the same question.

**Why:** the post-submit logic in `GrammarDetailView` was `if !showHintAfterSubmit { advance } else if !calledFromTest { showHint }`. With the default `showHintAfterSubmit = true` in a test, both branches are skipped. It's like a door with two locks, where each key only opens the lock you don't have. `MultiChoiceDetailView` didn't have the bug because it uses `showHintAfterSubmit && !calledFromTest` to decide whether to show the hint, so tests always fall through to "advance".

**Fix:** `if !showHintAfterSubmit || calledFromTest { advance }`. Tests never show the hint tray, so they always go to the advance path, which already had the test-specific branches ready.

**Lesson:** when two flags gate an `if / else if`, list all four combinations and check each one lands somewhere. A combination that falls through both branches doesn't crash, it just does nothing, which makes it easy to miss.

### 2026-09-25 — Tap a word in the answer to take it back

The assembled grammar answer is now a row of capsules (`AnswerWordsView`), and tapping one removes that word and unselects its chip. The catch was that `ChipsView` kept its selection in `@State private var selectedTags`, so no outside view could change it. The fix moves that state up: `ChipsView` now takes `@Binding var selectedTags`, and `GrammarDetailView` passes `$userAnswer`. Now there's one list, and both the chips and the capsules read from it. It's like giving two waiters the same order pad instead of letting each keep their own notes.

**Sequel — the twin words:** when a sentence had the same word twice (two "the"), tapping one highlighted both. Selection was stored as word *values*, so `contains("the")` was true for both chips, and `ForEach(tags, id: \.self)` gave them the same identity. The fix stores *positions* instead: `ChipsView` now binds `selectedIndices: [Int]`, and `userAnswer` is a computed property that maps those positions to words. Words can repeat, but positions can't. If you're selecting from a list that can contain duplicates, store the index, not the value.

**2026-10-14 — "Remove the Extras" actually removes:** in erase mode (`eraseFlag == 1`) a tapped chip used to turn green and stay put, which is odd when the instruction says *remove*. Now `ChipsView` has a `hidesSelected` flag that filters selected indices out of its `ForEach`, so the chip disappears, and the removed words pile up in a tray *below* the chips (the instruction stays on top). Tapping a word in that tray puts the chip back. Since the selection is still just `selectedIndices`, nothing about scoring had to change. Hiding is only a different way of drawing the same state.

**Same day — centering the rows:** wrapping `.frame(alignment: .center)` around the chips did nothing, because `CustomChipLayout` already claims the full width it's offered and then places every row from the left edge. The frame centers the box, not what's inside it. The fix happens inside the layout: it now splits the words into rows first, then shifts each row by `(bounds.width - row.width) / 2`. With a custom `Layout`, alignment is your job.

**Tiny gotcha:** a stored property named `tint` inside a `View` clashes with SwiftUI's `.tint(_:)` modifier, and the compiler reads `tint.opacity(...)` as the method. Don't give view properties the same names as modifiers.

### 2026-10-14 — Pairing game: from "teleporting cards" to colored cables

The pairing game used to *move* a Vietnamese card when you paired it. The card vanished from the bottom row (`opacity 0`) and its text reappeared in small print under the English card. It worked, but it felt like a magic trick: the card disappears and a copy shows up somewhere else. Now both cards stay where they are and a colored line connects them, like plugging cables into a patch panel.

How it fits together:
- **`slotToWord: [Int?]`** stores the pair by *card index*, not text. The old code found the card with `firstIndex(where: { $0.vi == text })`, which gets confused when two cards share the same text. (It's the same lesson as the twin-"the" bug above: store the index, not the value.) `userAnswers` still holds strings, because grading and saving use them.
- **Card frames** are measured with `onGeometryChange` into a local coordinate space on the board's `VStack`. Each line goes from the English card's bottom-middle to the Vietnamese card's top-middle, inside an overlay with `.allowsHitTesting(false)` so the cables never block taps.
- **Colors:** while playing, each English slot has its own color (orange/purple/teal/pink). None of them is blue (that means "selected") or green/red (those mean graded). After submitting, every cable turns green or red.
- **Review mode** only has saved strings, so `currentPairs()` falls back to matching by text and marks each Vietnamese card as used, so two slots never connect to the same card.
- **Animation:** `PairLineView` animates `.trim(from: 0, to: progress)` from 0 to 1 when it appears, so the line "draws" itself. Each line's id is `slot * 100 + word`, so re-pairing fades the old line out and draws a new one, instead of one line sliding across the board.

**Gotcha:** `.coordinateSpace(.named(...))` is iOS 17+, and one target in the scheme still supports iOS 16, so the build failed. Use the older `.coordinateSpace(name:)` like the rest of the codebase does. When the error says "only available in iOS 17", check the *lowest* deployment target in the scheme, not the one you remember.

### 2026-10-15 — Five buckets become seven: splitting the twins hiding inside grammar and multiChoice

`TestGenerator` used to fill a test from 5 buckets, one per JSON file. But two of those files were really two question types each wearing the same coat. Grammar holds both "put the words in order" and "remove the extra words" (`eraseFlag == 1`). MultiChoice holds both normal 4-option questions and 2-option true/false ones. Mixing each pair into one bucket meant a test could, by bad luck, be almost all one twin and hardly any of the other.

Now the generator builds 7 pools: choosePhoto, pairingGame, completeSentence, **orderElement**, **removeElement**, **multiChoice** and **trueFalse**. Every set in the test has one question of each type, shuffled. The views didn't change at all: `GrammarDetailView` already checks `eraseFlag`, and `MultiChoiceDetailView` already lays out 2 or 4 choices. The split is only about *how questions are picked*.

Two things to know:
- **200 ÷ 7 doesn't divide evenly.** Each type gets 28 questions, then 4 random types get a 29th. That makes 28 full sets of 7, plus a last short set of 4. Total stays exactly 200. `AppConfig.questionTypesPerSet` is gone because the number of types is now just the number of pools that have something in them.
- **An empty pool is skipped, not fatal.** In the old code, if any one pool was empty, `min(...)` of the counts became 0 and the whole test came out empty. Today the bundled and remote JSON have no 2-choice questions yet (and no `eraseFlag` field), so that would have meant blank tests. Now an empty sub-type is dropped and the other types share its questions. Each sub-type also falls back to all grades' topics if the grade's own slice has none of it.

### 2026-10-15 — The XS Max that "just closed" mid-test (it was a ghost tap, not RAM)

**The report:** on an old iPhone XS Max the app vanished in the middle of a test. No alert, no error. Everyone's first guess (mine too) was memory: old phone, 200-question test, lots of images, so iOS must be killing it.

**What actually settled it:** I stopped guessing and pulled the phone's own logs over USB with `xcrun devicectl device info files --domain-type systemCrashLogs`. There were two files: a `JetsamEvent` (the app being killed for memory) and an `IOE-*.ips` crash report. The jetsam one was a red herring, because the app was *suspended* in the background at the time and using ~190 MB, which is normal. The crash report was the real culprit: `EXC_BREAKPOINT` → `Array.remove(at:)` → `GrammarDetailView.answerSection`, triggered by a gesture. That's a Swift index-out-of-range trap. A release build reports it the same way as a memory kill: the app just disappears.

**The ghost tap:** tapping a word in the assembled answer removes it with `withAnimation { selectedIndices.remove(at: index) }`. While that capsule fades out (0.2s) it's still on screen, still tappable, and its closure still holds its *old* index. Tap it twice quickly, or let a slower phone deliver a second tap before SwiftUI re-renders, and you call `remove(at: 3)` on a 3-element array. Boom. There was a second mismatch too: `userAnswer` used `compactMap` to skip stale indices, so "capsule #2 on screen" wasn't always "slot #2 in `selectedIndices`".

**Fix:** map the tapped position back through the valid slots and `guard` on it. A tap on an already-removed capsule is now ignored. `ChipsView` got the same treatment, because `selectedIndices.map { tags[$0] }` could trap if a chip from the previous question was tapped while `tags` was being swapped.

**Perf cleanups found along the way:**
- `TestView` and `CompleteSentenceDetailView` called `NotificationCenter.addObserver` in `onAppear` and never removed the observers. A 200-question test shows ~28 sentence questions, so dozens of zombie closures fired on every keyboard show/hide. Switched to `.onReceive(NotificationCenter.default.publisher(for:))`, which unsubscribes when the view dies.
- "Is this image cached?" was being answered with `PhotoModelFileManager.get(key:) != nil`, which **decodes the whole PNG** on the main thread and then throws it away. Added `exists(key:)` (a plain `fileExists`) and used it in `DownloadingImageView` and `ChoosePhotoDetailView.loadSingleImage`.

**Lesson:** "it closes with no error" doesn't mean "out of memory". Read the `.ips` before profiling. The device keeps them, `devicectl` can fetch them, and the very first frame usually names the line.

### 2026-10-15 — "Tiếp tục làm" now herds the skipped questions to the back of the line

**The ask:** a kid taps Nộp bài, the dialog says "you still have 7 undone", they tap **Tiếp tục làm**... and then have to scrub through a 40-circle `TopQuestionScrollView` hunting for the gray dots. Now that button collects every undone question, moves them to the end of the test, and jumps straight to the first one. Answered questions keep their original order up front; the undone ones keep theirs at the back (a stable partition, like a teacher moving the unfinished worksheets to the bottom of the pile without shuffling them).

**The trap to avoid:** this app has *four* arrays that are all secretly indexed by the same integer: `currentTestQuestions`, `answers`, `viewModel.answeredQuestions` (drives the blue/red/gray circles) and `viewModel.allQuestionsForReview` (drives the "review wrong answers" screen). Reorder only the questions and the circles would light up for the wrong questions, and the review screen would show question A next to the answer to question B. `moveUndoneQuestionsToEnd()` in `TestView` computes one permutation (`doneIndices + undoneIndices`) and applies it to all of them, plus `viewModel.currentTest`, in one go.

**Lesson:** parallel arrays are fine until you need to move something. Then every array is a place you can forget. If this grows further, one `[QuestionSlot]` struct (question + answer + result) would make "reorder" a single line.

### 2026-10-15 — Three overlays walk into a bar (and stop bumping into each other)

**The bug:** the test screen's top edge had three tenants who'd never met. `showStatus` pinned the timer and score to `.topLeading`, pinned the music, hint and exit buttons to `.topTrailing`, and `TestView` added a *third* `.overlay(alignment: .top)` for `TopQuestionScrollView`. Overlays don't negotiate space with each other. Each one is laid out as if it had the whole screen to itself, so on anything narrower than a big iPad the question circles slid right under the timer and the buttons.

**The fix:** one overlay owns the whole top edge. `StatusView` is now generic over a `TopCenter` view slot, and `showStatus(...) { TopQuestionScrollView(...) }` hands the strip in. The bar is a single `HStack`: timer/score, circles, then buttons, always in one row. The old `showStatus(...)` call without a trailing closure still works and passes `EmptyView()`.

**The subtle bit:** in an `HStack`, everyone gets squeezed when space runs short, and a squeezed `TimeRemainingView` truncates "12:34" into "1…". So the timer/score and the buttons get `.fixedSize()` (they never shrink), and the circle strip gets `.frame(maxWidth: .infinity)` so it soaks up whatever width is left over. Think of two bookends and a spring between them. (An earlier pass used `ViewThatFits` to wrap onto extra rows, but the design calls for one row, period.)

**Pitfall:** the bookends are wide. The timer and score take about 250pt and the three 50pt buttons about 190pt, so a narrow iPhone has almost no room left for the spring. Shrink the bookends before blaming the strip.

**Lesson:** sibling overlays are like strangers taking turns with the same whiteboard. If things have to sit *next to* each other, put them in one stack that can measure them all.

### 2026-10-15 — The loading screen joins the circus

**Before:** a lone spinning star and a "Loading..." label. Fine, but for a third-grader it's a waiting room with nothing on the walls.

**After:** `LoadingView` now puts on a mini show. An animal (🐻🐰🐼🦊🐸…) hops with squash-and-stretch and a shadow that shrinks as it jumps, and it swaps to a new animal every three hops. The letters of "Loading" do a rainbow wave with three bouncing dots after them, a speech bubble rotates through silly Vietnamese/English lines, and stickers (⭐️🎈🍭🦋) drift up the screen in the background.

**The design trick:** everything comes from *one* number, the seconds since the view appeared, read inside a single `TimelineView(.animation)`. No `@State` toggles, no `onAppear { isAnimating = true }` kicking off `repeatForever`. That matters because the wait is usually short. A state-driven animation starts a frame late and can stutter if the view is re-created, while a time-driven one is already mid-hop on frame one. The animal swaps on hop boundaries (`Int(time / (hop * 3))`), so the switch always happens while it's touching the ground and never in mid-air.

**Small bonus:** the offline message had a typo ("iểm tra" → "kiểm tra"). It also respects Reduce Motion: the timeline pauses, so the kid sees a calm, static frame.

**Lesson:** for looping, decorative motion, a pure function of time is easier to reason about than a pile of `repeatForever` animations fighting each other.

### 2026-10-16 — The pairing board that hid under the status bar

**The bug:** on an iPhone XS Max in landscape, the English row of `PairingGameDetailView` sat underneath the timer, question circles and buttons. The XS Max is only 414pt tall in landscape. The board (two 100pt rows, a 70pt gap and padding) is about 300pt, and it's centered, so its top edge lands around y≈56. The `showStatus` bar is an *overlay* that runs down to about y≈75, and overlays never push content out of the way.

**The fix, take one:** reserve the space with `.padding(.top, 60)` on the board, the same trick `MultiChoiceDetailView` already used. The top row cleared the bar. Then the simulator showed the catch: pushing the board 30pt down drove its bottom-right card into the `Next` button, which is *another* overlay, pinned bottom-trailing. Fixing one overlap had created a new one.

**Take two:** budget the whole height. On a 414pt-tall screen the status bar ends at about 69pt and Next starts at about 349pt, so the cards get 280pt between them. Two 100pt rows with a 70pt gap don't leave any margin. Now the board gets `.padding(.vertical, 60)` and a 50pt row gap when `verticalSizeClass == .compact`. iPads keep the roomy 70pt gap. The rows now run from about 79pt to about 329pt, clear at both ends.

**Lesson:** any screen that lives under `showStatus` has to keep its own margins, top *and* bottom, because overlays won't make room for it. Do the arithmetic for the shortest landscape phone you support, then confirm it in the simulator. The second overlap only showed up on screen.

### 2026-10-16 — The compiler pointed at the wrong line (again)

**The bug:** `StatusView.swift` wouldn't compile, and Xcode flagged the `HStack` inside the new "show answer" key button. Nothing was wrong with the `HStack`. The real mistake sat nine lines up: `.overlay(.bottomLeading) { ... }`. Without the `alignment:` label, Swift tries to match `overlay(_ style: some ShapeStyle)`. `Alignment` isn't a `ShapeStyle`, so type inference falls apart and the error lands deep inside the closure.

**Two more bugs hiding behind it:** the button also used `.contentTransition(.symbolEffect(...))` and `.sensoryFeedback(...)`, and both are iOS 17 APIs. The app target still supports **iOS 16.0**. The symbol never changes (it's always `key.fill`), so the transition did nothing and was removed. Haptics now go through a small `softImpactFeedback(trigger:)` helper that checks `#available(iOS 17.0, *)` and does nothing on iOS 16.

**Lesson:** when SwiftUI reports an error inside a big `@ViewBuilder` closure, look at the modifier that *opens* the closure first. And the app target is iOS 16, so every shiny new modifier needs an availability check.

### 2026-10-16 (still) — The key button gets a job: peeking at the answer mid-test

**The feature:** during a test, the per-question hint is switched off on purpose (`showHintAfterSubmit && !calledFromTest`). That way kids aren't shown the answer the moment they submit. But a kid who jumps *back* to a question they already finished from `TopQuestionScrollView` should be able to look at the key. So `StatusView` now shows the orange key button whenever `answeredQuestions[currentQuestionIndex] != nil`, and tapping it opens the question's `HintView` in the usual tray.

**How it's wired:** `StatusView` is a generic status bar, and it shouldn't know about five different question types. So it doesn't build the hint. It takes an `onShowHint: (() -> Void)?` closure. `nil` means "no key button", so screens that don't opt in never see it. `TestView` passes `{ showHint = true }` and owns the `.systemTrayView`. A new `MixedQuestionDataType.hint` computed property means `TestView` doesn't need a five-case `switch` just to get a string. Think of the status bar as a doorbell: it rings, and the house decides who answers the door.

**Two booby traps we stepped around:**
- `HintView`'s Next button on the *last* question normally raises the practice "show result" alert. In the middle of a timed test, that would be a disaster. So `TestView` passes `calledFromReview: true` plus `onExitReview: { showHint = false }`, and Next on the last question just closes the tray.
- The old code indexed `answeredQuestions[currentQuestionIndex]` directly. `onDisappear` resets that array, so the index could point past the end for a frame. It now checks `indices.contains` first.

### 2026-10-16 (still) — Making the key button kid-proof

**What was wrong:** the first key button was a 40pt orange key on a circle filled... orange, whenever "show hints" was on. Orange on orange. It was hard to see, it was a small target, and it had no words, so an 8-year-old had no idea what it did. Also, the outer padding was applied *before* the stroke overlay, so the ring was drawn around empty space.

**The redo (`HintKeyButton` + `ChunkyButtonStyle` in `StatusView.swift`):**
- **Bigger target:** a 64pt-tall pill. Apple's minimum is 44pt, and kids' fingers are less precise than the guideline assumes.
- **Words plus a picture:** a white key next to **"Đáp án"**. Kids who can't read the label yet still get the key icon.
- **Feels like a real button:** a yellow-to-orange candy face sits on a darker orange "base" 6pt below it. When pressed, the face sinks onto the base, the same trick game UIs use. A white border keeps it visible on any background image.
- **Draws the eye:** the key wiggles slowly back and forth. It stops when Reduce Motion is on.

**Gotcha:** I checked the look with `ImageRenderer` from a little command-line Swift script, since the paywall kept the simulator out of the test. Text doesn't render in that setup at all (even a plain black `Text` vanished), so don't panic if a label is missing in that kind of render. Use the Xcode preview (`#Preview("Key button")`) for the real thing.

### 2026-10-16 (still) — The key that blinked at every answer

**The bug:** the key button's rule was "show when the current question is answered." That's also true for a split second right after a kid answers, before the test moves to the next question. So every answer made a big orange "Đáp án" pill pop in and vanish. For an 8-year-old, that's like a light flickering in the corner of the room: distracting, and it seems to say "look here!" for no reason.

**The fix:** we stopped asking "is it answered?" and started asking "how did we get here?" `TopQuestionScrollView` has a new `onSelect` callback that fires *only* when a circle is tapped, never for Next or auto-advance. `TestView` stores `keyUnlockedIndex`. It's set when the tapped question is *already* answered and cleared when undone questions get reordered. It only passes `onShowHint` to the status bar when `keyUnlockedIndex == currentQuestionIndex`. Because the unlock is tied to one index, it switches itself off the moment the question changes. No reset code needed.

**Lesson:** a UI condition built from state ("answered") can flicker while that state is in the middle of changing. A condition built from *intent* ("the kid tapped this") can't.

**Take two, same day:** "only after a strip tap" was too strict. A kid who presses Next or gets auto-advanced onto a question they already finished should see the key too. The real rule is: *was this question already done when we arrived?* So the strip callback is gone. `TestView` now sets `keyUnlockedIndex` in `.onChange(of: currentQuestionIndex)`, using whether the new question is already answered. Strip taps, Next, auto-advance and HintView's Next all change the index, so they all count. Answering the current question doesn't change the index, so it can never unlock the key, and there's still no flash. The question to ask was never "how did we get here?" It was "what was true when we got here?"

### 2026-10-16 (still) — Auditing the new JSON before blaming it for the National crashes

**The report:** "National tests crash a lot. Are the new JSON files wrong?" A fair suspicion. National is the only grade whose content the bundle doesn't ship at all, so it's the grade that lives or dies by the JSON.

**What the audit found:** a script decoded every file against the exact `Codable` models and checked every index (`correctIndex`, `correctAnswerIndex`), every blank-vs-answer letter count, and every grammar answer-vs-scramble word. The structure was clean. The one real bug was a **spreadsheet fill-down**: 302 "choose the text" scenes (topic 9 id 2099, and roughly 100 each in topics 10–12) had `imageUrls: ["", ".../eleven.png", ".../eleven.png"]` instead of `["", "", ""]`. `TestGenerator` tells photo questions from text questions with `imageUrls == ["","",""]`, so all 302 got filed as *photo* questions, showing two pictures of the number eleven next to "bedroom / bee / bathroom". National ended up with zero text questions while every other grade had a neat 50/50 split. Lopsided per-grade counts are the tell, so count per grade first.

**A false alarm worth remembering: there are two `AppConfig.swift` files.** At first it looked like the server was serving stale semester-1 data that shadowed the bundle, but that came from reading `IOE/AppConfig.swift` (`hocki2lop3/urls/`), which **isn't even in the build target**. The compiled one is `IOE/ViewModel/AppConfig.swift`, which points at `ioe3/urls/`, and those live files are byte-identical to the new JSON. So the app was fine, and the `eleven.png` bug is live on the server too. The corrected `choosePhotoTopics.json` has to be uploaded there. Before believing any config value, check which copy the `.pbxproj` actually compiles, then delete the orphan.

**And the crash itself?** Back to `devicectl` (see the XS Max war story above). Today's report was a Debug build with **Address Sanitizer switched on in the shared IOE3 scheme**: `EXC_BAD_ACCESS` inside a framework `performSelector` callback, with no app frame on the stack. An older report (21 Sep) was a real data-triggered trap: `ChoosePhotoDetailView.loadAllImagesInParallel()` reads `imageUrls[0]`, `[1]` and `[2]` directly, so any scene with fewer than 3 images is an instant index-out-of-range. Today's files all have exactly 3, but that hard-coded 3 is a landmine for the next spreadsheet.

**Lesson:** "the data is wrong" and "the app crashes" are two claims, and each needs its own evidence. A schema check plus per-grade stats answers the first in seconds. Only the `.ips` answers the second.

### 2026-10-16 (still) — Defusing the hard-coded "3"

`ChoosePhotoDetailView` assumed every scene has exactly three pictures, a bit like a restaurant with three chairs bolted to every table. Seat two people and it crashed (`imageUrls[2]` in the three `async let`s). Seat four and it crashed in a different place (`imagesRendered[3]`, because the bookkeeping arrays were literally `[false, false, false]`). Give the table fewer name cards than chairs (`imageNames` shorter than `imageUrls`) and it crashed in a third.

**Fix:** the flag arrays are now sized from `currentScene.imageUrls.count` in `.task`. Every write is guarded with `indices.contains`, because those arrays only resize in `.task` and can lag one render behind a new scene. Reads use `[safe:]`. The three `async let`s became a `withTaskGroup` over a *snapshot* of the URLs, so the images still load in parallel and a mid-load scene change can't shift the indices.

**Verified** by temporarily injecting three malformed questions at the front of a generated test (2 images, 4 images, names shorter than URLs): all three rendered without crashing on the simulator. The injection was then removed. Malformed data now degrades to an odd-looking tile instead of an app that vanishes mid-exam.

### 2026-10-17 — The `<i>` tag that was italic in name only

"*Read and choose True or False.*" was coming out bolt upright. The HTML parser was doing its job: the `<i>` chunk really did get `.italic()`. The catch was that every screen wraps `AttributedText` in `.font(.system(..., design: .rounded))`, and **SF Rounded has no italic face**. Ask it to lean and it just stands there. No warning, no fallback. (`<b>` still worked because Rounded does have bold weights, which made the bug look like a parser problem.)

**First fix (didn't work):** `.fontDesign(.default).italic()`. That switched the run to SF Pro, but it *still* came out upright on an iOS 27 device. The next round of guessing came from the same brain that guessed wrong the first time, so we stopped guessing and measured. A throwaway macOS script used `ImageRenderer` to render each candidate to a PNG:

- `.italic()` under `.rounded` → upright (no italic face, confirmed)
- `.fontDesign(.default).italic()` → upright 🙃
- `.italic().fontDesign(.default)` → italic ✅
- `.fontWeight(.bold).italic().fontDesign(.default)` → upright again!

So **the order of Text modifiers changes the resolved font**. On top of that, `HTML2TextParser` applied tags by iterating a `Set`, so `<b><i>` text got a random order every launch.

**Real fix:** the `"i"` tag is now `.italic().fontDesign(.default)`, and the parser walks its tags in a stable sorted order with `"i"` first. A final render of the real `AttributedText` with the exact JSON strings showed italic, bold, and bold+italic all correct. Size and weight still come from the outer font, so every call site was fixed without touching it.

**Lessons:** when a font modifier "does nothing", check whether the typeface actually has that style. And when a fix fails, render the candidates side by side rather than shipping guess #2. Rendering offline with `ImageRenderer` takes about 30 seconds and settles the question.

### 2026-10-17 — The bouncing animals get a second job: babysitting downloads

Tapping "Bắt đầu thi" for a test whose pictures and audio weren't on disk yet used to show a percentage creeping along inside the start button. That's fine for adults and dull for an 8-year-old. `PlayfulLoadingView` (the hopping-mascot screen from `LoadingView.swift`) was already the most fun thing in the app, so it got promoted from `private` to shared. It also gained an optional `progress` parameter that draws a candy-gradient bar with a big "42%" along the bottom. `GradeTopicsView` overlays it on the whole screen while `mediaPreloader.isDownloading`.

**First try on the simulator:** the animation looked great, but the custom tab bar sat on top of it and hid the progress bar and the message bubble. That tab bar lives in `StartTab`'s `safeAreaInset`, outside the grade screen, so no `zIndex` inside `GradeTopicsView` could ever beat it.

**Fix:** reuse the existing `router.hidingTabBar` switch. It turns on just before the download starts. On success it simply *stays* on, because `TestView` turns it on anyway when it appears, so there's no flicker of the tab bar between the loading screen and the test. It only turns off again on the failure path, right before the "Không tải được…" alert. Bonus: kids can't switch tabs mid-download and strand a half-finished task.

**Lesson:** before fighting a layering problem, find out *which view owns* the thing on top. If it lives in a parent, you have to ask the parent to move it. Stacking harder in the child won't help.

**Follow-up: the mascot on espresso.** During downloads the animal changed several times a second instead of every three hops. The timing math was fine. The culprit was `private let mascots = [...].shuffled()`. A SwiftUI view struct is rebuilt every time its parent's body runs, and the parent re-ran on every `progress` tick, so each rebuild dealt a freshly shuffled deck. "Animal #3" was a different animal every frame. Only `@State` survives those rebuilds (which is why `startDate` was already `@State`). Moving `mascots` and `messages` to `@State` put the cat back on its normal 1.8-second schedule.

**Lesson:** a random value in a `let` on a View is re-rolled on every parent update. If it has to stay stable, keep it in `@State`.

### 2026-10-17 — Grade tabs stop borrowing other people's icons

The four grade tabs (School / District / Province / National) were wearing hand-me-downs: the "learning" kids-on-a-book picture, the grammar book, the quiz check/cross and the test stopwatch. None of them said *where* the competition was. They now have their own matching set, drawn as a ladder that grows with the level: a **schoolhouse** with a bell tower (green flag), a **town hall with an orange map pin** over it, a **folded map with a dotted route** ending at a purple pin, and a **gold trophy with a red star** on an indigo base. Each icon's accent color matches the tab color already set in `GradeTabEnum.tabItem`.

They're hand-written SVGs (`grade_*.imageset`) stored with "Preserve Vector Data" on, so one file stays sharp at every size. No @2x/@3x PNG juggling.

**Gotcha:** the first preview came back as a pink "This page contains the following errors" box. Some elements set `stroke-width` twice (a shared style string plus an override), and SVG is strict XML, so a repeated attribute is a hard parse error and not "last one wins" like CSS. Merging the override into the shared string fixed it. Quick preview trick on a Mac with no SVG tools installed: `qlmanage -t -s 512 -o . file.svg` renders a PNG thumbnail.

### 2026-10-17 (still) — The waiting room gets a jukebox

The hopping animals were entertaining, but downloads were silent. Now a 14.5-second jingle, `LoadingJingle.m4a`, loops while `mediaPreloader.isDownloading` is true. It has a marimba tune, an oom-pah bass, and two cartoon slide-whistles ("wheee!" in bar 4, "wheee-ooo" in bar 8) for the giggles.

**Where it came from:** nowhere. No download, no license to worry about. `tools/compose_loading_jingle.py` builds it from math with numpy: a marimba is a sine plus a fast-dying partial at 4× the pitch, a slide whistle is a sine whose frequency glides with a 7 Hz wobble, and a hi-hat is filtered white noise. Edit the note list and re-run it to change the tune. Two tricks:
- **Seamless loop:** any note still ringing past the last beat is wrapped around (`% N`) onto the start of the buffer. The tail of the loop then *becomes* the tail heard over its beginning, so the jump from end to start has no click.
- **Matching loudness:** the RMS is scaled to about 0.14, the same as `Musicgame1.mp3`. Switching from the jingle to the test music doesn't feel like someone grabbed the volume knob.

**Wiring:** `GradeTopicsView` watches `isDownloading`. It starts the jingle through `BackgroundMusicManager`. (At first it respected the in-test music switch, `@AppStorage("playMusic")`. Later we decided the waiting music should play on *every* download, so that check was removed: the switch only controls music inside tests.) When the download ends it calls the new `stop(ifPlaying: "LoadingJingle")`. That "if" matters: it should silence *only* the jingle, never a track another screen may have started. The manager also gained a `fileExtension:` parameter, because macOS can't encode MP3 out of the box, so the jingle is AAC (`afconvert -d aac`).

**Remix round:** the marimba tune was fine, but we wanted options. `tools/loading_music_variants.py` generated three more: an 8-bit chiptune, a steel-drum calypso, and a circus kazoo polka with bike-horn honks. Hearing them back to back (with `say "Option B"` between them so nobody lost count) made picking easy. **Steel drum won.** It's now `LoadingJingle.m4a`: 17 seconds at 112 BPM, with a calypso bass, shaker, bongos and a "toot-toot" whistle every four bars. The file name didn't change, so no code or project edits were needed. The steel-pan sound is a sine with slightly *out-of-tune* overtones (2.01×, 3.02×, 4.1×), and that small wrongness is what makes it sound like a struck metal drum rather than a flute. Re-run `python3 tools/loading_music_variants.py steelpan out.wav` to tweak it; the original marimba script is still at `tools/compose_loading_jingle.py`.

**Bug report: "the music doesn't play when I tap start."** It did play. It just didn't play *long enough to notice*. The log told the story: `started: LoadingJingle` and then `stopped` right after. The jingle was tied to `isDownloading` and stopped the instant that flipped to false. When only a handful of files were missing, that was about a second after the tap. Meanwhile the loading screen kept showing "Loading… 100%" for its 1-second fade-out, so a kid saw the loading animation with no sound at all. (And if every file was already cached there's no loading screen and no jingle at all — that part is by design.)

**Fix:** start the jingle right inside `prepareAndLaunch` as soon as we know a download is needed, and on success *fade* it out over 1.5 s (`BackgroundMusicManager.fadeOut(ifPlaying:duration:)`) rather than chopping it at 100%. The fade overlaps the loading screen's own exit, and the test's `Musicgame1` comes in about a second later. The fade's delayed `stop()` checks `self.player === fadingPlayer`, so if a new track starts during the fade, it isn't killed by the old timer. The failure path (the "Không tải được…" alert) still stops the music immediately. Simulator timeline after the fix: tap → jingle at +0.1 s → download done → fade → silent at +8.8 s → test music at +9.6 s.

**Lesson:** "it doesn't work" sometimes means "it worked for 900 ms." Log with timestamps before rewriting anything. Also, music tied to a state flag inherits that flag's timing, which isn't always the timing people notice.

### 2026-10-17 (still) — Spring cleaning: the attic held 21 MB of stuff nobody used

The app's source folder was 35 MB. Most of that was in a backpack the kid never opens. We swept the whole project for media and Swift files that nothing loads, and the folder went down to **14 MB**.

**What went in the bin:**
- **21 audio files (~17 MB).** The big ones were `Musicgame2`–`Musicgame7` at 2–3.7 MB each. Only `Musicgame1` ever plays. The rest were leftover sound effects (`ohoh`, `failgame`, `excelent`, `LoseGame`, `Pets`, `Colors`…) and the "v1" twins `correctSound1`/`wrongSound1`.
- **20 image sets (~3 MB)**, for example `mainbackground1/2`, `vocabulary`, `quiz`, `test1 1` (yes, with a space), `showHint`/`hideHint`.
- **17 Swift files of dead code:** `AITutorView`, `AchievementSystem`, `NotificationManager`, `ProgressTracker`, `ProgressChartsView`, `PurchaseView`, `Learn`, `LaunchView`, `SignInView`, `AnswerFeedbackView`, `MultiBlankSentenceQuizView`, `MatchingCardView`, `PhotoModelCacheManager`, `ParticleScene`, the all-comments `HapticManager-delete.swift` and `MatchingGamesView.swift`, and the duplicate root `AppConfig.swift`.
- **8 `.md` docs were being shipped *inside the app*.** `README.md`, `CLAUDE.md`, `AGENTS.md` and friends were in Copy Bundle Resources, so every install carried our notes to the kid. They're still in the project, just no longer bundled.

**How we knew something was unused (and the traps):**
- **Audio:** sounds are loaded by *string*: `SoundManager.SoundOption` raw values, `BackgroundMusicManager.play(fileName:)`, `playAudio(fileName:)`. So we searched for the name as a word, then threw out hits on `//` comment lines. `Musicgame2`, `Colors` and `cheeringsound` were only ever named in commented-out code. The sneaky ones were `correct.mp3` and `wrong.mp3`. A word search found dozens of "uses", but every one was `isCorrect`-style code. Nothing ever loaded the files. Lesson: a common English word as a file name makes "find references" lie to you.
- **Per-lesson audio comes from JSON `audioUrl`s on GitHub Pages**, not the bundle. So a local file named after a topic (`Pets.mp3`) isn't secretly used by the data either. We checked.
- **Images:** we searched for `"name"` in quotes, and also for `Image(.name)`. The project has `ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS = YES`, so typed asset symbols are possible. (None were in use.) `grade_*` icons look unused to a quoted search, but they're reached through `GradeTab.tabItem.imageName`, so they stayed.
- **Swift files:** a file is dead only if *every* type and every `extension View` helper it declares is unused outside the file. `ToastModifier` and `TrayHelper` look dead by type name, but `.toast(...)` and `.systemTrayView(...)` are called everywhere. `TopicSlideView.swift`'s main struct is unused, but `ParentalGateView` inside it is very much alive. We also ran a **second pass** with the dead files removed, to catch code kept alive only by other dead code. That pass found nothing new.
- **Only `EXTs/` is a synchronized folder.** Every other file is an explicit `PBXFileReference`. So deleting from disk isn't enough: a script stripped each file's `PBXFileReference`, `PBXBuildFile` and group lines from `project.pbxproj`, and `plutil -lint` checked the result. Then a full simulator build passed.

**Side discovery:** a Debug simulator build is ~209 MB, but 194 MB of that is `IOE.debug.dylib` plus the Address Sanitizer runtime (`libclang_rt.asan…`). That's Debug-only scaffolding and never reaches the App Store. Don't panic at Debug bundle sizes. Measure an archive.

**Lesson:** "unused" has to be proven for each way a thing can be loaded (string, symbol, JSON, build phase), not with one search. And the cheapest megabytes are the ones you stop shipping.

### 2026-10-17 (still) — Our own shop window instead of RevenueCat's

**The ask:** stop using RevenueCat's hosted paywall (the one designed on their website) and build our own. It should be landscape, aimed at kids *and* parents, and sell the **one-time** unlock.

**Where it landed:** `SharedView/IOEPaywallView.swift`.
- **Two columns, like a shop window.** The left side tells the story for the parent: "Con học rất chăm… nhưng vào phòng thi IOE lại gặp dạng đề lạ?", then the comfort line in a white pill ("Không phải con kém…"), a big **count-up "GẦN 10.000 CÂU HỎI"** with skill chips, and the kid's speech bubble "Dạng này con làm rồi!". The right side is the offer: three feature cards (shuffled 200-question tests, see the answer right away, detailed explanations), then a white price card with "Thanh toán 1 lần · Dùng mãi mãi", a "Không gia hạn" badge, and a chunky orange "toy" button that pulses and has a light sweep across it.
- **`PaywallStore`** is a small `@MainActor ObservableObject` wrapper around RevenueCat. It loads `offerings.current`, picks the `lifetime` package (or the first one), shows `localizedPriceString`, and does `purchase(package:)` / `restorePurchases()` with async/await. `PaywallStore(isPreview: true)` fakes a price so the SwiftUI preview never touches the SDK. That's the dependency injection hook.
- **Wiring:** `ParentalGateView` now opens it with `.fullScreenCover` (not `.sheet`, which looks like a small card on iPad). On success it sets `isSubscribed`, shows a 🎉 overlay, then closes itself. The existing `onDismiss` still asks RevenueCat for the truth afterwards.
- The **"Khôi phục giao dịch"** link and **Điều khoản** (Apple's standard EULA) link are there on purpose: App Review rejects custom paywalls without a restore button.

**War stories from the build:**
- **A new file the compiler couldn't see.** Writing `IOEPaywallView.swift` into `SharedView/` wasn't enough: "cannot find 'IOEPaywallView' in scope". Same gotcha as the spring cleaning above, in reverse: only `EXTs/` is a synchronized folder, so a new file needs its `PBXFileReference`, `PBXBuildFile`, group and Sources-phase lines added to `project.pbxproj`.
- **`Configuration` means two things.** `ButtonStyle.makeBody(configuration: Configuration)` failed with "does not conform to protocol 'ButtonStyle'". The reason: `import RevenueCat` brings in RevenueCat's own `Configuration` type, and it wins the name lookup. Fix: spell it out as `ButtonStyleConfiguration`. Any file that imports RevenueCat should do the same.
- **A default argument isn't on the main actor.** `init(store: PaywallStore = PaywallStore())` failed because default arguments are evaluated outside the main actor, and `PaywallStore` is `@MainActor`. Fix: take `PaywallStore? = nil` and build it inside the init body.
- **`#Preview(traits: .landscapeLeft)` is iOS 17+**, and the app target is iOS 16. `@available(iOS 17.0, *)` above the macro fixes it.

**Follow-up: the parental gate grows up.** The old `ParentalGateView` asked `a + b` with numbers from 5 to 10. Fun fact: that's exactly the math our *target users* do every day, so the gate kept out nobody. Now it asks a two-digit × two-digit multiplication (`12...19 × 11...15`), which is easy for a parent and well past grade 3. Answers go in on a chunky in-app keypad, because the system keyboard in landscape eats half the screen. A wrong answer shakes the box. Three wrong tries swap in a new question, so a kid can't just keep guessing. The kid gets the "Ba mẹ ơi, giúp con với!" speech bubble, and the parent gets a calm "Dành cho phụ huynh" card that says why it's there. It uses `AnyLayout` to go side-by-side in landscape and stacked in a narrow iPad sheet.

**Lesson:** a paywall for a kids' app has two readers. The parent pays, so the left column talks about their worry. The kid nags, so the right column has emoji, colors and a button that wiggles.

### 2026-10-24 — The iPad gets a bigger bowl (and the iPhone keeps its old one)

**The ask:** make every screen feel right on an iPad, without moving a single pixel on the iPhone.

**The problem in one picture:** the whole app was tuned for a landscape iPhone, which is about 390pt tall. An 11" iPad is 1210pt tall in portrait. Every hard-coded `50×50` button, `28pt` font and `150×150` photo was the right size for a phone and looked like a postage stamp on a tablet. Think of a kid's cereal bowl on a dinner table: fine shape, wrong size.

**The rule we picked: "iPhone values are sacred."** Everything goes through two tiny tools in `SharedView/DeviceType.swift`:
- `DeviceType.scaled(x)` returns `x` on iPhone and `x × 1.4` on iPad. So `DeviceType.scaled(28)` is still exactly `28` on every iPhone.
- `.iPadOnly { $0.font(.title) }` adds a modifier only on iPad. This one exists because of a sneaky trap: writing `.font(isIPad ? .title : .body)` *looks* harmless, but on iPhone it forces `.body` and overrides whatever font the parent passed down. "Do nothing on iPhone" has to mean *no modifier at all*, not "a modifier with the default value".
- `DeviceType.testTopBarInset` (60 on iPhone, 110 on iPad) is how far question content starts below the in-test top bar. The iPad bar is taller *and* has to sit under the system status bar, which landscape iPhones never show.

**What changed where:**
- **Start page (`GradeTopicsView`):** text, logo and button grow; the block is centered vertically and capped at 720pt wide, so the start button isn't a 1100pt-long green sausage.
- **Tab bar:** on iPhone it's still 90% of the screen width. On iPad it's flexible and capped at 760pt (see the rotation story below).
- **Test top bar, question strip, Next/Submit button, answer-key button, review screen, hint tray:** bigger targets and fonts. The question strip shows more numbers (640pt wide instead of 300).
- **Multiple choice:** on iPad, cards are a third of the width instead of a quarter, so the bigger font still fits.
- **Choose the photo:** photos grow from 150 up to 240pt, but shrink so all of them fit side by side on a portrait iPad. They're downsampled at the largest iPad size, because downsampling only happens once, when the image loads.
- **Complete the sentence:** a 200pt picture above the sentence, and bigger letter boxes. `AnswerBoxesView.defaultFontSize` is used both to draw the boxes and in `boxIndex(atX:)` to turn a tap into a box. If those two ever disagree, a tap lands on the wrong letter.
- **Grammar:** bigger chips and answer slots. The width is a fixed 900pt cap with side padding, not 80% of the screen.
- **Pairing game:** the four cards share the measured board width (150–260pt each), with taller cards and a wider gap for the lines.
- **Loading screen:** the mascot is scaled up, and the progress bar moved up off the iPad's home indicator.

**War story: the screen that didn't rotate.** A lot of the code reads `UIScreen.main.bounds` once, when a view is created. On iPhone that's fine, because the app only runs in landscape. iPads rotate, and rotating doesn't rebuild these views (the size class stays "regular" both ways). So a tab bar sized at 90% of a landscape iPad (about 1060pt) would stay 1060pt wide after rotating to an 834pt portrait screen, and spill off both edges. The fix on iPad is to measure the real space (`onGeometryChange`) or use a flexible frame with a cap. The iPhone keeps its screen math, untouched.

**Gotcha:** `.padding(isIPad ? 28 : nil)` doesn't compile. The one-argument `padding(_:)` takes a plain `CGFloat`. To get "default padding" on iPhone, use the two-argument form: `.padding(.all, isIPad ? 28 : nil)`.

**Follow-up: the sentence that hugged the ceiling.** On iPad, a complete-the-sentence question sat right under the top bar, with a big empty gap above the keyboard. A `ScrollView` offers its content as much height as it wants, so `.frame(maxHeight: .infinity)` inside it does nothing. The fix: measure the scroll view's visible height (TestView already shrinks it by the keyboard height) and give the content `.frame(minHeight:)` of that height. The default center alignment then puts the sentence midway between the top bar and the keyboard. This is iPad-only, wrapped in `.iPadOnly`.

**Lesson:** "make it work on iPad" is really two jobs. First, make things bigger. Second, stop assuming the screen size never changes. The second one is where the bugs hide.

### 2026-10-25 — The "new record!" banner that could never win

The test result alert was supposed to cheer "🎉 Kỷ lục mới!" when a kid beat their best score. It never did. Not once.

**The culprit: we wrote the score in the record book, then checked if it beat the record book.** Both `finishTest()` and the time-over handler call `saveTestScore()` first, then show the alert. `recordTestResult` bumps `highestScore` up to the new score. Then the alert's message runs `getResultMessage()`, which compares `score > previousScore.highestScore`. But "previous" is now *this* run, so the check is `score > score`, which is always false. Same bug hid "🎉 Lần làm đầu tiên!": by the time we asked "is there a saved score?", we had just saved one.

**The fix:** build the record line inside `saveTestScore()`, *before* calling `recordTestResult`, and keep it in a `@State recordMessage`. The alert just adds that string.

**Lesson:** when a function both reads and writes the same data, check the order. "Compare, then save" and "save, then compare" look almost the same in code. Only one of them works.

**Follow-up: the grey box becomes a gold-star card.** A system `.alert` is a grown-up's dialog: small grey text, a wall of "Số câu trả lời đúng: 18." lines. Eight-year-olds don't read it, they tap whatever's blue. So the result is now `TestResultView` (in `SharedView/`), an overlay drawn over the dimmed test. It has a mascot (🦁 / 🐻 / 🐢), 1 to 3 stars that pop in one by one, a big score, colored chips for right/wrong/skipped answers, a record badge, and two chunky buttons. The star tiers are 90% for three stars and 60% for two. Everyone who finishes gets at least one star, because a zero-star screen tells a kid "you failed" more loudly than any number could. Fireworks go off only for 3 stars or a new record, so they still feel special.

The plumbing change: `recordMessage: String` became `recordStatus: TestRecordStatus` (an enum). The card needs to *style* "new record" differently from "your best is 150", not just print it, so the data has to arrive as data, not as an already-formatted sentence.

**Gotcha:** `FireworksView` ignores the `burstId` it first appears with (that's how it avoids replaying an old lesson's celebration). So the card starts its own counter at 0 and only increments after it's on screen. Every increment is a real burst.

### 2026-10-25 (still) — Every grey alert gets the gold-star treatment

Once the test result looked like a sticker book, the rest of the app's alerts ("Bạn chưa chọn ảnh", "Chưa chọn đủ từ", the practice "Kết quả" box...) looked like tax forms next to it. So there's now one shared component, `SharedView/KidAlert.swift`:

- `.kidAlert("Title", isPresented:, emoji:, message:)` is a drop-in for the simple `.alert`s. It shows a big bobbing emoji, a rounded card and chunky buttons. Tapping outside closes it.
- The richer `.kidAlert(... leading: { } extra: { })` form drives the practice result (mascot + stars + score + right/wrong chips) in `ResultViewModifier`.
- `TestResultView` is now just a thin wrapper around the same `KidAlertView`, so test and practice results can't drift apart.

**Why it lives in its own `UIWindow`, not an `.overlay`:** I first reached for an overlay and then realized where the detail views live. They sit *under* `StatusView`'s top bar overlay, so the dimmed backdrop wouldn't cover the timer or the exit button. `HintView` also shows the result from inside the hint tray (a `fullScreenCover`), where an overlay would be squashed into the bottom half of the screen. A system alert dodges both by living in its own window above everything, so the kid alert does the same (`windowLevel = .alert`). A bonus: the "Xem lại" / "Xem đáp án" buttons open full-screen covers, and since the alert isn't a SwiftUI presentation itself, the two never fight over who's presenting.

**Gotchas:**
- The alert window has no SwiftUI environment (no `ViewModel`, no `Router`), so `KidAlertView` takes plain data and closures only. It also forces the light color scheme, because its sunny card would turn gray text unreadable in dark mode.
- The app target still supports iOS 16, so the two-parameter `onChange(of:) { old, new in }` doesn't compile there. Use the one-parameter version.

### 2026-10-25 (still) — The crash that only happened when Xcode was watching

War story: "it crashes when I finish the test" — but only on the iPhone 11 *when run from Xcode*. Launched from the home screen, same phone, same steps: no crash, and no crash report in the phone's logs either. A bug that disappears when you stop looking is a big hint that the *looking* is part of it.

The culprit was in the scheme, not the Swift: `IOE3.xcscheme` has **Address Sanitizer** switched on for Run. ASan is a strict hall monitor. It stops the app on any memory slip it catches, even ones a normal run shrugs off. The app stopped while the system "Nộp bài thi" `confirmationDialog` was on screen. On iOS 26 that dialog is a UIKit glass popover, and it was already logging an Auto Layout conflict (popover height 480 vs. a 382pt limit on a landscape iPhone).

**The fix:** the submit confirmation is now a `.kidAlert` like every other alert, with 📝 and "Nộp bài" / "Tiếp tục làm" buttons, so the UIKit popover isn't on the path anymore. Bonus: it finally matches the rest of the app.

**Lessons:**
- If a crash happens only under Xcode, check the scheme's Diagnostics tab (Address/Thread Sanitizer, Main Thread Checker) before you blame your own code.
- Xcode's debugger catches the crash before iOS can write a `.ips` report, so "no crash report" doesn't mean "no crash". The ASan message only exists in Xcode's console. Copy it before you hit Stop.

**Plot twist: it still crashed, and the dialog wasn't the (whole) story.** The next stop was in the middle of a grammar question, and Xcode showed the app frozen inside `objc_msgSend` on `ldr x11, [x16, #0x10]`. That's the instruction where the Objective‑C runtime reads an object's class. When it faults there, the object is a ghost: something sent a message to an object that had already been freed.

The only objects we started freeing were the kid alert windows. `KidAlertWindow` made a brand-new `UIWindow`, called `makeKeyAndVisible()` on it, and released it after the fade-out. On iOS 27 (the phone runs a beta), UIKit still had an unretained pointer to that window or its hosting controller, maybe through the key-window chain or the gesture system. The log's "System gesture gate timed out" line hinted at that. Whenever UIKit poked that pointer again, the app stopped.

**The fix: never let the window die.** `KidAlertWindowHost.shared` creates *one* alert window per scene and keeps it forever:
- It shows and hides by flipping `isHidden` and swapping the hosting controller's `rootView`, never by freeing anything.
- It **never becomes key**. Touches still reach it because it's the topmost visible window. The keyboard is dismissed with `sendAction(resignFirstResponder)`, not by stealing key status.
- Each `.kidAlert` modifier holds a small token object, and only the token that showed the alert may hide it. So a view disappearing can't close another view's alert.
- Every show wraps the content in `.id(UUID())`, so the entrance animation and star pops replay even though the hosting controller is reused.

**Lesson:** extra `UIWindow`s are a classic place for lifetime bugs. If you need one, make it a long-lived singleton and toggle it. Don't create and destroy one per alert.

### 2026-10-25 (still) — "You still have 1 question left" (no you don't)

Answer the last question wrong, tap Submit, and the confirmation said "Bạn còn 1 câu chưa làm", and it showed "Tiếp tục làm" too. The counting code was fine: a wrong answer is `false`, not `nil`, so it's never "undone". The problem was *when* the count was taken.

In one tap, the detail view saves the answer to `answeredQuestions` and sets `showFinishConfirmation = true`. `.kidAlert` used to take `message` and `buttons` as plain values, then build the alert inside `onChange(of: isPresented)`. That iOS 16-style `onChange` can run with the modifier copy from *before* the update, a photo taken a split second too early, so the just-saved answer wasn't in the picture yet.

**The fix:** `.kidAlert` now takes `title`, `message`, `tint`, `buttons` (and `badge`/`celebrate`) as `@autoclosure`s and evaluates them only when the alert opens. The call sites look exactly the same, but now they're recipes, not snapshots. A recipe that reads the view model (a reference type) always sees the latest data, even if the closure itself came from an older copy of the view. `ResultViewModifier` got the same treatment: its counts and tier moved from body-local `let`s (snapshots again!) into computed properties.

**Lesson:** anything shown "later" (alerts, windows, async work) should read state when it runs, not capture it when it's created.

**Follow-up (2026-10-26):** the exit confirmation in `StatusView` ("Chưa xong!") was the last system `.alert` on the question screens. It's now a 🙈 kid alert, "Còn N câu chưa làm. Cố làm nốt nhé!". The *stay* button "Làm tiếp" comes first and is green, and "Thoát" is the orange second choice. The order nudges kids to finish without stopping them from leaving. Tapping outside the card also keeps them in the test, just like the old Cancel.

### 2026-10-25 (still) — The lonely trophy becomes a progress card

On each grade tab, the only sign of past effort was a tiny 🏆 and a number, and only once a test had been done. A kid who'd never tried saw nothing to aim for, and a parent couldn't tell "70 once, months ago" from "70 and climbing every day".

`TestProgressCard` (in `SharedView/`) replaces it:
- **No tests yet:** a 🚀 "Chưa có bài thi nào — Làm bài đầu tiên để nhận ⭐ nhé!" with three empty stars waiting to be earned.
- **After tests:** small tiles for the **best score** (with stars), the **latest score** with a ▲/▼ change from the test before, a **mini bar chart** of the last 5 scores, and **how many tests / when** ("Hôm nay", "Hôm qua", "3 ngày trước"). One encouraging line under them picks the most useful nudge: you haven't practiced in 3+ days, you got full marks, you went up N points, N more points to beat your record, or N more to reach full marks.

**Data:** `TestScore` only stored the best score. It now also has `lastScore` and `recentScores` (capped at 5). Both are *optional*, so scores already saved on kids' phones still decode. The synthesized `Codable` treats a missing optional key as `nil`, not an error. Old records just hide the latest/chart tiles until the next test fills them in.

**Honest stars:** the result card's `ResultTier` always gives at least one star, because right after a test a kid deserves a cheer. On a card that parents read to judge progress, 0/80 with a gold star would be a white lie, so the progress card gives no star for a best score of 0.

### 2026-10-25 (still) — The result card that lost its head and feet

On a landscape iPhone the test result card was cut off at the top (badge) and bottom (buttons). The card's max width was 600pt, but side by side the score column plus three stat chips ("21 Đúng · 6 Sai · 173 Chưa làm") need about 620. So `ViewThatFits(in: .horizontal)` quietly picked the stacked layout, which is far taller than a landscape iPhone, and nobody asked whether it fit *vertically*.

Fix: the card can now be 720pt wide (`DeviceType.scaled`), and the whole card is wrapped in `ViewThatFits(in: .vertical) { card; ScrollView { card } }`. If it ever runs out of height (iPhone SE, a long message), it scrolls instead of being clipped.

Also: "Xem lại bài" now only shows when there's at least one wrong answer. There's nothing to review on a perfect paper.

**Lesson:** `ViewThatFits` only checks the axes you give it. Its fallback is the *last* option, whether or not that fits either. Always plan a final option that fits no matter what.

### 2026-10-29 — One app, many grades (and the word "grade" gets evicted)

Apple turned down a separate grade 1 app under guideline 4.3 ("spam"): too much like this one. So the plan flipped: this app becomes the home for every IOE grade, starting with grades 1 and 3. Think of it as turning a one-classroom school into a school with a hallway of classrooms, without moving a single desk in classroom 3.

The first obstacle was a word. In this codebase, "grade" already meant the *exam round*: `GradeTabEnum.school/.district/.province/.national` and `GradeTopicsView(grade:)`. Adding a real `Grade` (Lớp 1, Lớp 3) on top of that would have produced gems like `GradeTopicsView(grade: grade.grade)`. So before anything else, a pure rename with no behavior change:

- `GradeTabEnum` → `ExamLevel`, `GradeTopicsView` → `LevelTestView`, `grade:` → `level:`
- a new `Grade` enum (`.g1`, `.g3`) with `storagePrefix` (`"g3."`) for the per-grade storage keys coming next

Things that didn't change: the on-screen text, every `slotId` (1–4), and therefore every saved score and free-trial flag. A unit test now pins those slot IDs, because they're the keys to every existing kid's progress.

**War story: the tests that couldn't find their school.** Running the unit tests for the first time in a while failed before a single test ran: `Could not find test host … Thi Hoc Ky Tieng Anh Lop 3.app`. Earlier, the app target had been renamed to `IOE`, but the test target's `TEST_HOST` and the `@testable import` still used the old name. It's like a mail carrier with an old address: the house is fine, the label is wrong. After repointing both, all 9 tests pass. The rename broke nothing, but the tests had been silently dead since the rename, so nobody would have known if it had.

**Decisions locked in for the multi-grade work** (full list in `CLAUDE.md`):
- Question IDs stay `Int`. Grades get their own namespace in the places they could collide: storage keys, media cache keys and the remote JSON cache. Grade 3 keeps its current keys and paths, so existing caches keep working.
- Grade 3 is unlocked by any active entitlement except `grade1`. That keeps the old "any entitlement unlocks" safety net for existing buyers, while a grade 1 purchase no longer opens grade 3 by accident.
- The all-grades package must never be a `$rc_lifetime` package in the grade 3 offering. v2.2 buys `offerings.current.lifetime`, so an old app would sell the wrong product.

**Gotcha spotted along the way:** the bundled `grammarTopics.json` has a non-breaking space (byte `C2 A0`) after a comma, which makes it invalid JSON. Grammar has only worked because the remote copy downloads fine; offline, the fallback would fail. To be fixed when the content moves into `Content/grade3/`.

**Lesson:** when a domain grows a new dimension, rename the old one first, in its own commit, with tests proving nothing moved. Mixing a rename with a feature makes both harder to review.

### 2026-10-29 (still) — Every grade gets its own shelf (and a label on the box)

Grade 3's seven JSON files moved from `IOE/JsonData/` to `IOE/Content/grade3/`, next to a new `manifest.json`. The manifest is the label on the box: where fresher copies live online (`…/ioe3/urls/`), which files have a remote copy (6 of the 7; `wordTopics` is bundle-only), and the four levels with their slot IDs and topic ranges. `Manager` became `ContentRepository(grade:)`. It does the same job (cache first, bundle fallback), but it reads the box label instead of having grade 3 baked in, and it takes its bundle, cache folder and URL session as parameters, so the tests can give it an empty temp folder.

**Why a folder reference?** In this project the `IOE/` group is a classic Xcode group, which copies every resource into one flat pile in the app bundle. Two `grammarTopics.json` files (grade 1 and grade 3) would fight over the same spot and fail the build. A folder reference (the blue folder icon) copies the folder as it is, so the bundle gets `Content/grade3/grammarTopics.json`. It's a filing cabinet instead of a heap. Bonus: dropping `grade1/` in later needs no project-file surgery.

**Keeping grade 3 exactly the same:** its remote cache stays at `Caches/RemoteJson/`, where v2.2 put it, so an upgrading user's already-downloaded content is still found. Only new grades get a `g1/` subfolder. Tests pin this, check that the six remote URLs are byte-for-byte the old ones, and check that the manifest's levels match the `ExamLevel` enum the UI still uses.

**War story: the invisible space.** The bundled `grammarTopics.json` had one non-breaking space (`C2 A0`) right after a comma on line 24. To a human it looks like a space. To `JSONSerialization` it's garbage: "No string key for value in object around line 24, column 23." It was never noticed because the remote copy always downloaded first. A kid opening the app offline for the first time would have had no grammar questions at all. Now one test decodes every bundled file straight from the bundle, so the next invisible character fails CI instead of failing a kid.

**Gotcha: `Test` means three things.** In the test target, `Test` is Swift Testing's macro type. The model is also called `Test`, and you can't write `IOE.Test` because the app's `@main` struct is *also* named `IOE`, so the compiler looks inside the struct, not the module. The way out: don't write the type at all, and let `try await repository.getTests()` infer it.

**Verified:** 16/16 unit tests pass, and the app launched on an iOS 26 simulator straight to the grade 3 start screen with every pool loaded.

### 2026-10-29 (still) — Moving house without losing a single sticker

Each grade now keeps its own scores and free-trial flags: `g3.test_scores`, `g1.free_trial_used_slots`, and so on. The tricky part is the kids who already have v2.2 on their iPad, with scores they're proud of. Think of it as moving a family to a bigger house: everything in the old room has to arrive in the new "grade 3" room, and nobody should be asked "which room is yours?" at the door.

`StorageMigration.runIfNeeded()` is the moving company. It runs once, as the very first line of `IOE.init`:
1. **Did someone live here already?** Any v2.2 key (`test_scores`, `free_trial_used_slots`, `selectedPractice`, `isSubscribed`) or a `Documents/downloaded_photos|audios` folder means yes. `isSubscribed` is the clever one: v2.2 writes it on every launch's entitlement check, so it even catches a buyer who never finished a test.
2. **If yes:** select grade 3 (the picker is skipped) and **copy** each old key to its `g3.` twin. It copies, never moves: if v2.3 has to be pulled, v2.2 still finds everything where it left it. The old keys get deleted a release later.
3. **Never overwrite** a `g3.` key that already exists, and stamp `storage.version = 1` so it never runs again.

**Why it must be the first line:** the photo and audio cache managers create their `downloaded_*` folders the moment they're first touched. If anything touched them before the migration ran, a brand-new user would look like an old one and silently skip the grade picker. Order of operations *is* the logic here.

**Gotcha: `@Observable` was a no-go.** The new `GradeStore` started out as an `@Observable` class, as `IOE/CLAUDE.md` recommends. The build disagreed: `'Observable()' is only available in iOS 17.0 or newer`. The app target supports **iOS 16.0** (the test targets say 18.2, which is what fooled me at first). Raising the minimum would drop real users on older iPads, so `GradeStore` is an `ObservableObject` like its neighbours. Lesson: read the *app* target's deployment target, not the first `IPHONEOS_DEPLOYMENT_TARGET` grep finds.

**Tests:** 11 migration tests, each with its own throwaway `UserDefaults` suite and temp Documents folder. They cover a v2.2 user's scores arriving intact, legacy keys surviving, a buyer with no progress, a media-only user, a fresh install, "runs only once", "never overwrites", and grades not leaking into each other. 27/27 pass. Upgrading over an older install in the simulator gave exactly `selectedGrade = 3`, `storage.version = 1`.

### 2026-10-29 (still) — One key per classroom (instead of a master key)

v2.2 had a master key: `hasProAccess` returned true if **any** entitlement was active. That was a deliberate safety net, because the entitlement had been renamed in the RevenueCat dashboard before. In a one-grade app it's harmless. In a multi-grade app it's a bug waiting to happen: the day `grade1` exists, a parent buying grade 1 would also open grade 3 for free.

The fix keeps the safety net but stops the leak. **Grade 3 opens with any active entitlement that doesn't belong to another grade**, and every other grade needs its own entitlement. So `1yearPermernant` (or any old name) opens grade 3, `grade1` opens only grade 1, and the all-grades product (attached to both) opens both. The rules live in `GradeAccess` as pure functions of a `Set<String>`, so the tests check the whole truth table without the RevenueCat SDK.

`EntitlementStore` replaces the `@AppStorage("isSubscribed")` flags that were scattered across four files. It publishes `unlockedGrades`, gets fed by the launch check, `customerInfoStream`, purchases and restores, and remembers the result so an offline launch doesn't lock a paid grade. It keeps writing `isSubscribed` (= grade 3 unlocked) so v2.2 still works after a rollback. On the very first launch after upgrading, before RevenueCat answers, it trusts that old flag, so a paying kid on a plane doesn't hit a padlock.

**The paywall now knows which classroom it's selling.** `PaywallStore(grade:)` loads offering `grade<N>`. Grade 3 falls back to `offerings.current`, which is what v2.2 sells from, so nothing changes until you create the new offerings. If the offering contains an `allgrades` package, a second "Hoặc mở khóa tất cả các lớp" button appears under the main CTA. Today it doesn't exist, so the paywall looks exactly as before. Restore got smarter too: restoring a grade 1 purchase on the grade 3 paywall now says "Đã khôi phục gói Lớp 1. Gói này chưa bao gồm Lớp 3." instead of the misleading "no purchases found".

**Gotcha: the old-app trap.** v2.2 buys `offerings.current.lifetime`. If the all-grades package were added to the current offering as a `$rc_lifetime` package, every v2.2 install still out there would start selling the all-grades product at the grade 3 price point. That's why the code and CLAUDE.md insist on a custom `allgrades` identifier.

**Verified (step 4):** 38/38 unit tests (11 new for the rules and the store). The app launched in the simulator, ran the RevenueCat check and stored `unlockedGrades = []` (correct: no purchases there). Real purchases and restores still need a sandbox run on a device.

### 2026-10-29 (still) — "Bé học lớp mấy?" — the front desk opens

Until now every screen quietly assumed grade 3. Step 5 put a front desk in the lobby.

**The picker.** A new user's first screen is a full-screen "Bé học lớp mấy?" with one big card per grade. There's no close button, because there's nowhere to go yet. Upgrading v2.2 users never see it (the migration already chose grade 3 for them). Everyone else reaches it through a "Lớp 3 ⇄ Đổi lớp" capsule in the top-right of the level screen, and that version can be closed. A grade whose content isn't in the build (grade 1, for now) shows as "Sắp ra mắt" and can't be picked, so nobody lands in an empty classroom. The rule is simply "does `Content/grade<N>/manifest.json` exist in the bundle", so shipping grade 1 is just a matter of dropping its folder in.

**Changing grades without mixing them up.** Think of a restaurant switching from the lunch menu to dinner: you clear every table before seating anyone. `ViewModel.switchGrade(to:)` swaps the `ContentRepository`, empties all seven pools and reloads. The subtle part is a load that's already in the oven. `fetchData()` used to publish each pool as soon as it arrived, with an `await` between each one. If the grade changed between two of those awaits, you could end up with grade 3 grammar next to grade 1 photos. Now it awaits all seven results first, checks that its repository is still the current one, and only then publishes, or throws the stale batch away. The TabView also gets `.id(viewModel.grade)`, so a generated test or an alert from one grade can't follow you into the other.

**Levels move into the manifest.** `ExamLevel` used to know everything, including grade 3's topic ranges (1–3, 4–6…). Now it only says what a level *looks* like (icon, color) and its slot ID. Which levels a grade has, their tab names, screen titles and topic ranges come from the manifest. Grade 1 can have three levels, and grade 3 keeps exactly its four, with the same English names and the same "School Grade Test" heading (the default when a manifest has no `title`). Tests pin grade 3's ranges and titles to the v2.2 values and check that every shipped manifest maps to real `ExamLevel`s with matching slot IDs. A mismatch there would file a kid's score under the wrong level.

**A bug I almost "fixed" that wasn't there.** In the simulator, the picker's close button and cards ignored every tap. I added debug prints and got... nothing, so the taps weren't arriving at all. Then the "Đổi lớp" tap that had worked before stopped working too. The culprit was the coordinate frame: the app is landscape, but the simulator tool wants taps in the device's *portrait* point frame, the same frame as its screenshots. My first tap had used that frame and worked; I then "corrected" to landscape coordinates and was tapping empty space. Back in the portrait frame, every button worked first time. **Lesson:** before debugging the app, prove the instrument works. One known-good tap would have saved four rounds.

**Verified:** 41/41 unit tests, including a new one that loads grade 3, switches to grade 1 and checks the pools are empty and the levels are right. In the simulator: an upgrading user goes straight to grade 3, which looks as before plus the Đổi lớp capsule; Đổi lớp opens the picker and ✕ closes it; a fresh install gets the picker with no ✕, and picking Lớp 3 loads grade 3 and stores `selectedGrade = 3`.

### 2026-10-29 (still) — Grade 1 moves in (and brings 339 lookalikes)

Grade 1's questions came from the rejected grade 1 app (`../ioelop1_ios/IOE1/JsonData`): 9 topics per question type, 7,200 questions, byte-for-byte the same as what's online at `…/ioe1/urls/`. They now live in `Content/grade1/` with a manifest: three levels named Cấp trường, Cấp xã/phường and Cấp tỉnh, headings "Thi Cấp trường"…, and topic ranges 1–3 / 4–6 / 7–9, same as that app. Because `Content/` is a folder reference, the new folder shipped without touching the Xcode project, and the picker's "Sắp ra mắt" badge on Lớp 1 disappeared by itself.

**War story #1: the app that would have taught grade 2.** The grade 1 app's `AppConfig.remoteJsonURLs` pointed at `…/ioe2/urls/`. I downloaded both: `ioe1` is grade 1 (9 topics, media under `ioe1/`), `ioe2` is grade 2 (8 topics, some media under `ioelop3/`). The rejected app would have silently replaced its bundled grade 1 questions with grade 2's on the first successful launch, and with only 8 topics, its "Cấp tỉnh" range 7–9 would have been short a topic. The new manifest points at `ioe1`, and a test checks all six URLs stay there. Maybe Apple did that app a favour.

**War story #2: same name, different apple.** Media files are cached by file name: `…/ioe3/photos/apple.png` is stored as `downloaded_photos/apple.png`. Grade 1 has its own `apple.png`, along with 338 other names that also exist in grade 3 (`ball`, `bed`, `bear`…), and grammar audio is keyed `grammar-<id>`, where ids restart in each grade. Two classrooms, one coat rack, and nobody's name on the hooks: the first grade to download `apple` would have shown its apple in the other grade forever. The fix gives each grade its own rack without moving the existing one. Grade 3 keeps the root folders (so every v2.2 user's downloads stay valid), and other grades get a `g1/` subfolder (`Grade.mediaCacheFolder`), set on the two cache singletons by `switchGrade`. In the simulator, a grade 1 test put 78 photos and 65 audio files in `g1/` and none in the root folders.

**The paywall stops exaggerating.** Grade 3's paywall says "gần 10.000 câu hỏi", which is fair for 9,600 questions. For grade 1 that would be a stretch, so the manifest can override it: grade 1 says "hơn 7.000". Grade 3's manifest has no override, so its copy is unchanged.

**Gotcha: parallel tests and singletons.** Swift Testing runs suites in parallel. The media-folder test and the grade-switch test both change `PhotoModelFileManager.instance.gradeFolder`, so run side by side they could break each other at random. Both now live in one `@Suite(.serialized)`. Lesson: a singleton in a test is a shared kitchen; whoever cooks in it has to book the time slot.

**Left alone on purpose:** the "IOE 3" logo and app icon, and the "LuyệnThiIOELớp3" display name. Rebranding is the owner's call, but a multi-grade app will probably want a grade-neutral name and icon before review.

**Verified:** 48/48 unit tests. In the simulator, switching to Lớp 1 shows three tabs and grade 1's own free trial, and a grade 1 test runs with its pictures.

### 2026-10-29 (still) — Dress rehearsal: a v2.2 kid upgrades

The unit tests proved the migration with fake `UserDefaults`. The question that matters is simpler: does a real kid's score card survive the upgrade? So I staged one. On a fresh install of the new build, before its first launch, I wrote exactly what v2.2 stores into the app's preferences file: a School score (best 1.500, last 1.200, 2 attempts) encoded with v2.2's own `TestScore` shape, a used free trial for slot 1, and `isSubscribed = false`. Then I launched. No picker. Grade 3's School tab showed 1.500 / 1.200 / "2 lần thi" with the recent-score chart and "Mở khóa để tiếp tục" (trial used, not bought), exactly what v2.2 would show. The prefs file now holds both the old keys and their `g3.` copies.

**Gotcha: `defaults write` in the simulator lies a little.** My first attempt used `xcrun simctl spawn … defaults write com.tien.IOE …`. It looked fine, and the migration even ran, but those values went into a simulator-wide domain, not the app container's own plist, which is where a real v2.2 user's data lives. On top of that, `-array 1` stored the *string* `"1"`, which `as? [Int]` quietly rejects. A test fixture that doesn't match production can pass for the wrong reasons. Writing the container plist directly with `plistlib`, with real integers and real `JSONEncoder` bytes, made the rehearsal honest.

**What's left is for humans:** `RELEASE_CHECKLIST.md` lists the App Store Connect products, the RevenueCat entitlements and offerings (with the `allgrades` custom-package trap called out), the real App Store v2.2 → TestFlight upgrade, a sandbox purchase/restore matrix (does buying grade 1 leave grade 3 locked?), offline first launch, iPad, the branding decision, and next release's cleanup of the legacy keys.

### 2026-10-29 (still) — Five chairs at the table, two of them still in plastic

"Extend to grades 2, 4, 5" sounded like copying three folders from the sibling apps. Then I hashed them. **The grade 2 app bundles grade 1's JSON byte for byte, and the grade 4 and 5 apps bundle grade 3's.** Their remote URLs were no better: grade 2's app reads `ioe1`, and while grades 4 and 5 read `ioe4` / `ioe5`, those server folders serve exactly grade 3's files. Copy-paste had travelled the whole family tree. (Together with grade 1's app reading `ioe2`, the grade 1 and grade 2 apps had their content swapped.)

So the honest move: **grade 2 is in, with the real `ioe2` content** (8 topics per type, 6,400 questions, paywall "hơn 6.000", province level 7–8 because there is no topic 9). **Grades 4 and 5 get everything except content:** enum cases, `ioe4Premium` / `ioe5Premium` entitlements, logos, picker colors. They show "Sắp ra mắt" until someone drops a real `Content/grade4/` folder in. Shipping them now would have sold grade 3 questions with a "Lớp 4" sticker on the box.

**Bug squashed before it shipped: the picker that ran out of room.** With five cards, the iPhone landscape picker pushed Lớp 1 under the Dynamic Island and cut Lớp 5 off the screen, and the "Sắp ra mắt" badge made those cards wider and taller than the rest. Cards now share the row equally (`frame(maxWidth: .infinity)`), the circles shrank from 110 to 84 pt, and `fixedSize(vertical:)` plus `maxHeight: .infinity` stretches every card to the tallest. Five equal chairs, nobody sitting in the hallway.

**Following the owner's lead:** grade 1's entitlement had been renamed to `ioe1Premium` in `AppConfig`, so the new grades follow the same `ioe<N>Premium` pattern, and a parameterized test checks that a purchase of any non-grade-3 grade unlocks only that grade (none of them may fall into grade 3's "any entitlement" safety net).

**Verified:** 62 unit tests pass. In the simulator, a fresh install shows all five cards fitting; Lớp 2 opens with the IOE 2 logo and three Vietnamese level tabs, and a grade 2 test loads with its media cached in `downloaded_photos/g2/`.

### 2026-10-30 — "I paid, so why is Lớp 2 locked?" (pre-empting the 1-star review)

One app with five grades and five separate unlocks is a fine business model and a perfect recipe for angry reviews: a parent buys "Premium", taps Lớp 2, sees a lock, and writes "app lừa đảo". The fix wasn't code logic (that was already right), it was **saying the rules out loud at every point where a parent could guess wrong**:

- **Paywall:** the title names the grade ("Mở khóa Luyện IOE Lớp 1"), the single grade and Trọn bộ sit side by side as two tiles so one price is always read next to the other, a line under them says "Áp dụng cho Lớp 1. Mỗi lớp được mở khóa riêng.", and the button says "Mua Lớp 1 – 79.000 ₫" instead of a vague "Mở khóa". Picking the Trọn bộ tile turns the button into "Mua Trọn bộ – 199.000 ₫" and the line into "Áp dụng cho Lớp 1, 2, 3 và Lớp 4, 5 khi ra mắt."
- **Grade picker:** every playable grade wears a badge: ✓ Đã mở khóa, 🔒 Dùng thử (free tests left) or 🔒 Chưa mở khóa. Both locked states show a padlock, so the surprise happens on the picker, not after the tap.
- **After paying:** no more 1.6-second confetti that vanishes. A thank-you card says exactly what opened ("Bạn đã mở khóa Lớp 1.") and, if other grades are still locked, "Muốn luyện thêm lớp khác?" with a "Xem các lớp khác" button that lands on the picker (with its badges).
- **v2.2 users:** a one-time "Có gì mới?" card: "Gói Premium bạn đã mua được giữ nguyên cho Lớp 3. Ứng dụng nay có thêm Lớp 1, 2 (và sắp có Lớp 4, 5)…". It's flagged by `StorageMigration` (`notice.multiGradeUpgrade`) only for existing users, so a new user never sees it.

**The honest-discount moment.** The suggested copy said "Cả 5 lớp – tiết kiệm 50%". But grades 4 and 5 have no content yet, so 50% would be counting classrooms that are still under construction. The badge is computed from the real StoreKit prices against the grades a customer can use **today** (199k vs 3 × 79k = **16%**), shown only at 5% or more, and the all-grades text calls 4 and 5 "khi ra mắt". It'll grow to ~50% by itself the day grades 4 and 5 ship. Truthful copy is also what App Review wants to see.

**Gotcha: `Configuration` isn't yours.** A `ButtonStyle` with `makeBody(configuration: Configuration)` failed with "does not conform to protocol 'ButtonStyle'". Some other type named `Configuration` lives in the module, shadowing the associated type. Writing `ButtonStyleConfiguration` (as the file's older `PressableButtonStyle` already did, now I know why) fixes it.

**Gotcha: the sheet sandwich.** "Xem các lớp khác" lives on a paywall inside a parental-gate sheet, but the grade picker is drawn in the root `ZStack`, *under* any presented sheet. Calling `beginChangingGrade()` right away would open the picker behind two layers of modal. So the button only sets a flag, and `LevelTestView`'s `.sheet(onDismiss:)` opens the picker once the sheets are gone.

**Verified:** all unit tests pass (new `PurchaseCopyTests` pin the wording, the savings maths and the badge rules; a migration test checks the notice shows once and never for new users). In the simulator: paywall with preview prices fits a landscape iPhone (the third feature row is dropped there to make room), the Trọn bộ tile switches the button and scope line, the thank-you card, the v2.2 notice, and picker badges (Dùng thử on 1/2/3, Sắp ra mắt on 4/5). Real purchases still need the sandbox pass.

### 2026-10-30 (still) — A first-grader's test is half as long

200 questions in 30 minutes is a lot to ask of a six-year-old. Grades 1 and 2 now get **100 questions per test**; grades 3, 4 and 5 keep 200. Like everything else that differs between grades, the number lives in the grade's `manifest.json` (`"questionsPerTest": 100`), not in an `if grade == .g1` somewhere in the code. Think of the manifest as each classroom's timetable pinned on the door: the teacher (`TestGenerator`) just reads it.

**Where it flows:** `GradeManifest.testQuestionCount` (falls back to `AppConfig.numberOfQuestionsPerTest`, 200, if a manifest omits it) → `ViewModel.questionsPerTest` → `TestGenerator.makeTest` uses it unless a caller passes an explicit count, `LevelTestView` says "Bài thi gồm 100 câu hỏi", and `IOEPaywallView` reads it from the same manifest it already loaded for the "hơn 7.000 câu hỏi" copy, so the feature rows say "Mỗi đề 100 câu" for grades 1–2. The paywall was quietly promising 200 to first-graders' parents; now it can't drift from what the test actually serves.

**Not changed:** the 30-minute timer is still 30 minutes for every grade. Half the questions in the same time is a gentler test, which seemed right for the youngest kids, but it's the obvious next knob if it should scale too.

**Verified:** new tests check every manifest's count (100, 100, 200, 200, 200) and that a generated grade 1 test really has 100 questions.

### 2026-10-30 (still) — The safety net that caught the wrong fish

Bug report: "I bought Lớp 1 and Lớp 3 unlocked too." The culprit was a rule I was proud of. Grade 3 unlocks on **any** active entitlement that isn't another grade's, so v2.2 buyers survive a renamed entitlement. It works like a lost-and-found box that hands you any coat that isn't clearly labelled for someone else. So if the grade 1 product also activates something that isn't exactly `ioe1Premium` (attached to `1yearPermernant` by mistake, or still hanging off an old `pro` entitlement in RevenueCat), grade 3 opens for free.

The fix makes the rule ask *what was bought*, not just *which badge lit up*. RevenueCat tells us each active entitlement's `productIdentifier`. An entitlement granted by grade M's own product now counts only for grade M, whatever the dashboard attached it to. Grade 3's original product, the all-grades product and promotional grants still go by entitlement id, so the v2.2 safety net stays.

**Lesson:** a lenient fallback rule needs a fence on the side you never want it to reach. Rules that keep old buyers in must not let new products leak into them.

**Debugging aid:** the `[IAP] active=` log now prints `entitlement<-product` pairs, so a dashboard mistake shows up in one line of the Xcode console.

**Plot twist, same day: there was no bug.** The sandbox log said `products=["ioe1Premium", "ioe1year"]`: the test Apple ID already owned grade 3 (`ioe1year`) from an earlier round. After a reinstall RevenueCat starts as a fresh anonymous user with `active=[]`, so everything *looks* locked, and the first purchase syncs everything the Apple ID owns, so grade 3 "unlocks" alongside. Even the purchase wasn't new: the transaction was dated five hours before the tap, because buying a lifetime product you already own just hands back the old receipt. Clearing purchase history in App Store Connect hadn't reached the account yet.

The log taught me something else: the real product ids are `ioe1Premium` (grade 1, same name as its entitlement) and `ioe1year` (grade 3), not the `ioe.grade1.lifetime` I'd assumed. So my shiny product fence had been checking for a product that doesn't exist. `GradeAccess.grade(ofProduct:)` now recognises `ioe<N>Premium` (and still `ioe.grade<N>.lifetime`). **Lesson:** ask for one real log line before designing around a guessed identifier.

### 2026-10-30 (still) — "I already have Lớp 1, why am I paying for it again?"

The "Trọn bộ" tile had one price for everybody. A parent who bought Lớp 1 last month and now wants the rest was quoted the five-grade price, so they'd pay twice for Lớp 1. It's like a buffet charging a full ticket to someone who's already halfway through their plate.

**Aha: StoreKit doesn't haggle.** A lifetime purchase has one price per storefront. Promotional offers, offer codes and win-back offers exist, but only for subscriptions. So "discount the bundle for returning customers" can't be one product with a variable price. It has to be a *shelf* of products, one per "how many grades are left": `ioe.allgrades.lifetime` (5), `ioe.allgrades.remaining4`, `…3`, `…2`. With one grade left there's no bundle at all: that bundle would just be the grade itself.

`BundleOffer` (in `GradeAccess.swift`, pure and unit-tested) counts the locked grades and names the package (`allgrades`, `allgrades4`, …). Every tier is attached to every entitlement, so the existing unlock rules didn't change at all. `PaywallStore` asks for that one package and **never** falls back to a pricier tier. A missing tier just means no bundle tile, which beats quietly overcharging.

**Pitfall dodged: stale ownership.** `EntitlementStore` caches unlocks for offline launches. Picking a tier from that cache could quote "5 lớp" to someone who bought a grade on their iPad an hour ago. So the paywall calls `entitlements.refresh()` before loading offerings.

**Honesty rule, again:** the "Tiết kiệm X%" badge only counts locked grades you can actually *play* today. Someone who owns Lớp 1 while Lớp 4–5 are still "khi ra mắt" gets no badge on the 4-grade tier. That's correct, not a bug: the saving isn't real yet.

### 2026-10-30 (still) — The paywall learns to check your pockets first

Follow-up to the bundle tiers: a price is only as good as the ownership data behind it. The SDK's `customerInfo()` happily returns a cached answer, so a parent who bought Lớp 1 on the iPad could open the iPhone's Lớp 1 paywall and be offered... Lớp 1. Like a shop assistant selling you the jacket you're wearing.

Now every paywall open asks RevenueCat's servers directly (`fetchPolicy: .fetchCurrent`). If the grade is already owned, the paywall shows a "✅ Bạn đã mua rồi!" card and goes straight to "Bắt đầu luyện". Otherwise the tiles and scope lines are built from fresh data ("Bạn đã có Lớp 1.").

**Gotcha: one signal, two meanings.** The paywall already watched `entitlements.isUnlocked(grade)` to celebrate Ask to Buy approvals. The status check flips that same value, which would have thrown confetti and said "Cảm ơn bạn!" to someone who bought nothing today. An `isCheckingStatus` flag tells the observer "this one's not a purchase", and the check shows the already-bought card itself.

**Plot twist (same day): asking the server wasn't enough.** Sandbox test: Lớp 1 and Lớp 3 bought, open the Lớp 2 paywall... and it offered "Trọn bộ", the five-grade price. The paywall only shows that tile when it thinks *all five* grades are locked. So the "fresh" answer from RevenueCat's servers was fresh and empty. After a reinstall the SDK gets a brand-new anonymous user, and RevenueCat only learns what the Apple ID owns once the transactions are sent to it (a purchase, Restore, or `syncPurchases()`). Asking the server about a stranger gets you a stranger's empty wallet. The paywall now calls `syncPurchases()`, which is silent with StoreKit 2, before pricing anything. It also logs `StoreKit.Transaction.currentEntitlements`, Apple's own list, so the next mismatch shows up in one line.

**Lesson:** "fresh" and "complete" are different promises. `.fetchCurrent` is fresh; only a sync makes it complete.

### 2026-10-30 (still) — The price card gets the whole counter

With the "con học rất chăm…" story lines commented out, the paywall's left column held just the big number, while the right column squeezed two feature rows *and* the price card into one narrow stack. On a landscape iPhone that meant 19pt prices and 14pt tile names: exactly where a parent decides between "Lớp 3" and "Trọn bộ", the text was smallest.

Now it's a shop with two counters: the left says what the child gets (big number + feature rows), the right is only the price card. Tiles grew (prices 26pt, names 17pt, about 88pt tall on iPhone), both tiles share the same height, and each has a radio mark (✓ / ○) so it's obvious which one the big button will buy, on top of the red border. The button's own label ("Mua Trọn bộ – $12.99") still repeats the choice, so no one has to infer it from colour alone.

### 2026-11-05 — Asking for five stars at the right moment

Ask for a review right after a bug or a paywall and you collect one-star ratings. Ask right after a child scores 90%+ and you catch them beaming. So `TestResultView`'s "Thoát" button now asks for an App Store rating, but only after a 3-star result (`ResultTier.stars == 3`).

**The catch: Apple won't tell you whether someone already reviewed.** There is no API for it, so "if the user hasn't reviewed yet" can't be answered literally. What we do instead is belt and braces: the system's own `requestReview` already throttles itself (max 3 prompts per 365 days, and it does nothing for someone who already rated this version), and `ReviewPrompt` adds our own rule on top — at most once per app version and never more than 3 times in total (`review.lastPromptedVersion`, `review.promptCount` in UserDefaults). Like a waiter who asks "how was everything?" once per visit, not once per dish.

**Timing:** `onExit()` runs first, then a 1-second sleep, then `requestReview()`. Asking while the result card is still dancing would put the system sheet on top of the confetti.

**Lesson:** the decision ("should we ask?") lives in a tiny struct with an injectable `UserDefaults` and app version, so it's unit-tested (`ReviewPromptTests`); the view only does the asking. Note that `requestReview` always shows in development builds (so you can test the look) but never in TestFlight, and on the App Store the system decides whether it appears at all.

**Follow-up: the rating sheet spoke English to Vietnamese kids.** System UI (the rating sheet, share sheet, permission dialogs) picks its language from the languages the *app declares*, not just from the phone. We only declared `en`, so a Vietnamese iPhone would see English system text around a fully Vietnamese app. It's like a shop with Vietnamese signs whose door says "Push" — the door belongs to the building, not the shop. Fix: `vi` added to `knownRegions` and `CFBundleLocalizations = [en, vi]` in `IOE.plist`. No translated strings needed; we're only telling iOS "yes, we speak Vietnamese".

## If I Were Starting Over… (multi-grade edition)

- Put `grade` in the storage keys and the media cache paths from day one, even for a one-grade app. Every collision fixed today (scores, free trials, the 339 lookalike files, `grammar-<id>`) comes from assuming there would only ever be one classroom.
- Never let "any active entitlement" be the unlock rule. It was a reasonable safety net, but it turned into a hidden bug the moment a second product existed.
- Keep content metadata (levels, ranges, remote URLs) in data files next to the content, not in Swift enums. The `ioe2` URL bug in the grade 1 app was a copy-pasted Swift constant; a manifest sitting next to its own JSON is much harder to mismatch.

## Engineer's Wisdom

- **Reuse validation instead of inventing it.** The remote-JSON feature above is the textbook example: `Manager.load(_:)` already had a "does this decode?" gate built in for the bundled-file path. Routing the downloaded data through that same function instead of writing a parallel "is this valid?" checker means there's exactly one definition of "valid" in the codebase.
- **Fail closed, not open.** Every step of the remote update (`guard` on URL parsing, HTTP status, JSON parsing, decode-into-type) fails by silently keeping the previous/bundled data rather than crashing or showing broken content to an 8-year-old mid-quiz.
- **Parallelize independent I/O.** Both the original `fetchData()` (seven JSON loads) and the new `updateTopicsFromServer()` (six downloads) use Swift concurrency's structured parallelism (`async let` / `TaskGroup`) instead of sequential awaits — the wall-clock cost is "the slowest one," not "the sum of all of them."

- **Protect the layout you already shipped.** When adding iPad support, every change goes through a helper that is a no-op on iPhone (`DeviceType.scaled`, `.iPadOnly`). Then "did the iPhone change?" has one easy answer: no, by construction.

## If I Were Starting Over...

- **Size from the container, not the screen.** Using `UIScreen.main.bounds` everywhere worked until the app met a device that rotates. Measuring the view (`onGeometryChange`) or using flexible frames from the start would have made iPad support mostly free.

- **One `AppConfig.swift`, not two.** For a long time an uncompiled duplicate sat at the project root, left over from a "make AppConfig reusable across grades" refactor. It was finally deleted in the 2026-10-17 cleanup. Lesson: a dead copy of a config file is worse than none, because someone will edit the wrong one.
- **Delete experiments when they're abandoned, not "later".** The 2026-10-17 sweep found 17 dead Swift files and ~20 MB of unused media. Each one was small when it was added. Together they nearly tripled the source folder.
- **Bundled content as a package, not loose JSON in the app target.** If this app family grows to support many grades from one codebase (which the root `AppConfig.swift`'s comments suggest is the goal), the JSON + `AppConfig` constants would be cleaner as a small local Swift package per grade, swapped at the target level, instead of "replace files in `JsonData/` and hope you didn't miss one."
- **A typed remote-manifest format from day one**, e.g. `{ "version": "...", "topics": [...] }`, so a future "what changed since last sync" or "only re-download if the version bumped" optimization doesn't require a breaking change to the hosted JSON files.

## Gotchas & Pitfalls

- **`Ultilities/` is spelled that way on purpose (well — it's a typo, but it's *the* folder name).** Don't "fix" it without also updating the Xcode group reference and re-checking the build; it's baked into `project.pbxproj`.
- **There used to be two `AppConfig.swift` files.** The uncompiled root-level copy was deleted in the 2026-10-17 cleanup. `ViewModel/AppConfig.swift` is the only one now.
- **Most files are explicit `PBXFileReference`s (only `EXTs/` is a synchronized folder).** If you delete a file from disk, also remove it in Xcode (or from `project.pbxproj`). Otherwise the build fails with "file not found".
- **Remote JSON caching lives in `Caches/RemoteJson/` (the OS `.cachesDirectory`), not Documents.** That's intentional — it's disposable content the OS is free to purge under storage pressure, and losing it just means falling back to the bundled JSON, which is always safe.
- **The whole UI renders rotated ~90° relative to the device's own portrait orientation** (status bar stays upright at the top, but all app content — text, buttons, the whole layout — is rotated). This is a real UX decision for the kid-friendly landscape-in-a-portrait-shell look, not a bug, but it means simulator screenshots' visual pixel coordinates do **not** line up 1:1 with the tap coordinate space `xcrun simctl`/simulator-control tools expect (that space is always the plain 393×852-point *portrait* frame). When driving the simulator programmatically, convert screenshot-pixel positions to that portrait point space by scale factor, don't tap where things "look" like they are.
- **`completeSentenceTopics 2.json`'s `answer` field has three different shapes in the wild**, not two: a plain string (single blank, the vast majority), a JSON array (`["cake","cup"]`, currently just id 46), and a comma-separated string (`"cat, cup"`, ids 19–23/48/49/51/53 — hand-authored before the array format existed). `CompleteSentence`'s decoder (`Models.swift`) already normalizes all three to `[String]`; if you add a fourth shape, update that `init(from:)`, not the call sites.
- **Only `EXTs/`, `...Tests/`, and `...UITests/` are Xcode 16 "file system synchronized" groups** (`PBXFileSystemSynchronizedRootGroup` in `project.pbxproj`) — new files dropped on disk there are automatically part of the build target. Every other group (`SharedView/`, `Details/`, `TabViews/`, etc.) is a classic `PBXGroup` with explicit file references: a new `.swift` file created directly on disk under one of those is **not** in any target until `project.pbxproj` says so, and it'll fail with a plain "cannot find X in scope" `xcodebuild` error that looks exactly like a real code mistake. Fix with the `xcodeproj` Ruby gem (`group.new_reference(...)`; `target.add_file_references([...])`) rather than hand-editing the pbxproj — and note `Xcodeproj::Project.open` needs a UTF-8 locale (`RUBYOPT=-Eutf-8 LANG=en_US.UTF-8`) or it chokes on this project's non-ASCII comments.

### 2026-09-06 (still) — The black cursor, and teaching delete to leave neighbors alone

Two more rounds landed the same day, both from a real device this time, not just the simulator.

**The black cursor:** a screenshot from the user's actual phone showed a black bar with round grab handles sitting over a tapped box — the system's native text-selection UI bleeding through. `tintColor = .clear` (already set, to kill the blinking caret's *color*) only hides color, not shape — iOS still draws the caret rectangle and the selection-handle "loupe" grips based on `selectedTextRange` regardless of tint, and this field deliberately keeps a real, non-empty selection alive whenever a box is tapped (that's *how* tap-to-edit-in-place works — see `applyCaretIndex` above). Fix: a small `InvisibleCaretTextField: UITextField` subclass overriding `caretRect(for:)` → `.zero`, `selectionRects(for:)` → `[]`, and `canPerformAction(_:withSender:)` → `false` (the last one drops the "Select / Select All / AutoFill" callout, which makes zero sense over a one-letter quiz box and was appearing without it). None of this touches `selectedTextRange` itself or the replace-on-type behavior it drives — it only zeroes out the *geometry iOS reports for drawing*, which turns out to be a separate concern from the selection actually existing. Confirmed live on device: tapping a box now shows only `AnswerBoxesView`'s own orange highlight, no black bar.

**Deleting a tapped box was shifting every box after it:** the very next report, also with a screenshot — tap a box to select it, press delete, and the *next* box's letter slides left into the gap while the last box goes empty. Obvious in hindsight: a `UITextField` backing a single flat `String`, deleting one character out of the middle can only ever shrink the string and shift everything after it down an index — there's no such thing as "delete this character but keep the string the same length" at the `String` level, so every box after the tapped one silently inherited a letter that was never touched, and the count kept re-deriving from the (now index-shifted) string as if nothing was wrong.
- **The fix:** stopped treating "empty" as "not present" for one specific slot. Added `BackspaceAwareTextField.clearedSlot = "\u{E000}"` (the first Unicode Private Use Area code point — guaranteed to never collide with real quiz content) and a `Coordinator.pendingSelectionIndex: Int?` that `applyCaretIndex` sets whenever a tap selects a single existing character (not when it just places an append-caret past the end). `shouldChangeCharactersIn` now checks: is this an empty-replacement delete of exactly the range that's currently tap-selected? If so, write `clearedSlot` over *only* that index (same string length, everything else untouched) and return `false` so UIKit never gets to run its own shrink-and-shift. Any other edit clears `pendingSelectionIndex` first, so an unrelated ordinary backspace at the same numeric position can never be mistaken for "clear this tapped box" — the two look identical to UIKit (same range, same empty string) and are only told apart by that one piece of state.
- **The ripple effects of a sentinel that isn't really empty:** three other places assumed "index has a character" means "the kid typed something there," and all three needed the same one-line fix — treat `clearedSlot` the same as absent: `AnswerBoxesView.box(at:)` (render it as an empty box, not a mystery glyph), `CompleteSentenceDetailView.hasIncompleteAnswer` (a blank with a cleared box in the middle must still block Submit, even though its `.count` matches the expected length), and `SpaceView`'s auto-advance guard (clearing the last box of an already-full blank must not immediately auto-advance away from it again). Missing any one of these would've reintroduced a version of the exact "looks fine, secretly wrong" bug class this whole session has been chasing.
- **Cross-blank backspace-jump needed the same rethink:** `isEffectivelyEmpty` (gates "nothing left here, jump to the previous blank") used to just check `.isEmpty`, but a blank that was fully typed and then cleared box-by-box never becomes an actually-empty string anymore — it's `clearedSlot` all the way across. Changed the check to `text.allSatisfy { $0 == clearedSlot }` (empty string still trivially satisfies that), so the jump-back feature still works after this kind of clear, not just after never having typed anything.
- **How this was actually verified — and where verification hit a real tooling wall:** rebuilt clean and reran a live tap-then-select in the simulator to confirm the selection itself still worked with the new `InvisibleCaretTextField` (it did, no visual caret, correct box highlighted). But actually pressing *delete* on a tap-selected box turned out to be unautomatable end-to-end here: the iOS-Simulator control tool's `text` action only injects printable ASCII + newline (confirmed by trying the backspace and DEL bytes directly — both silently dropped, "only printable ASCII and newline can be typed"), and disconnecting the simulator's hardware-keyboard passthrough (`defaults write com.apple.iphonesimulator ConnectHardwareKeyboard NO`, then relaunching `Simulator.app`) made no difference — no on-screen keyboard ever rendered to tap a delete key on either way. Rather than ship this on "the code looks right" alone (see the `.onKeyPress` correction earlier in this journal for how that goes), added a small `@testable import`-based unit test instead — `Thi Hoc Ky Tieng Anh Lop 3Tests/BackspaceAwareTextFieldTests.swift` calls `Coordinator.applyCaretIndex` then `Coordinator.textField(_:shouldChangeCharactersIn:replacementString:)` directly with exactly the arguments UIKit itself passes for "delete a selected character," which sidesteps needing a real keypress at all. Both cases pass: a tap-then-delete clears only that index (`"oll"` → `"o<clearedSlot>l"`, box 3 untouched) and returns `false`; an ordinary end-of-string backspace with no prior tap still returns `true` (falls through to normal shrink-and-shift, so existing behavior is provably unchanged). One more tooling wrinkle: the app target's `IPHONEOS_DEPLOYMENT_TARGET` is 16.0, but the *test* targets are pinned to 18.2 (Swift Testing's floor) — the already-booted iOS 18.0 simulator couldn't run them at all ("doesn't match ... deployment target"), so a throwaway iOS 18.2 simulator (`xcrun simctl create`, deleted again after) was needed just to run the test suite.
- **Lesson for next time a delete/backspace-adjacent bug needs live proof:** this automation stack can drive typing and tapping but not a literal Delete keypress, on either the software or (attempted) hardware-keyboard path. A `@testable`-import unit test that calls the exact `UITextFieldDelegate` method UIKit would have called is the reliable fallback for this specific class of untestable-via-UI interaction — worth reaching for immediately next time, rather than after a detour trying to fix the simulator's keyboard settings.

### 2026-09-06 (still) — Keyboard hide-then-reshow flicker jumping between blanks

Same day, one more report: jumping from the first `SpaceView`'s blank to the second (auto-advance after filling it, or a tap) made the keyboard visibly drop and pop back up instead of just staying put — the classic "two separate text fields swapping focus" flicker.

**Root cause:** `BackspaceAwareTextField.updateUIView` had a dedicated branch — `else if !isFocused, uiView.isFirstResponder { ... uiView.resignFirstResponder() }` — that explicitly resigned a blank's field the moment focus moved away from it, deferred via its own `DispatchQueue.main.async`. The destination blank's `becomeFirstResponder()` call lives in a *separate* deferred block on the *other* `SpaceView` instance. Both get scheduled in the same SwiftUI update pass, but because each is its own `main.async` hop, they don't necessarily land in the same run-loop turn — enough of a gap for iOS to actually start playing the keyboard's dismiss animation before the very next tick's `becomeFirstResponder()` puts it right back up. Standard UIKit responder-chain behavior already handles this for free: calling `becomeFirstResponder()` on a new text field automatically resigns whatever was first responder before it, as an internal, unanimated side effect — *provided nothing else resigns it first*. This code was doing exactly that "something else."

**The fix:** deleted the explicit resign branch outright. Before touching it, had an `Explore` agent grep every read/write site of `focusedBlank` and every `resignFirstResponder` call in the codebase to make sure nothing legitimate depended on it — confirmed nothing does: every write to `focusedBlank` targets a concrete sibling blank, never `nil`; the one real "actually dismiss the keyboard" UI (the chevron button in `CompleteSentenceDetailView`) already calls `UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, ...)` directly on the responder chain, bypassing this binding-driven path entirely. So the branch had no legitimate job left to do — it was purely the source of the flicker.

**Verified:** rebuilt clean, relaunched, and retyped "oll" / "all" into the two-blank "volleyball" question end-to-end — focus still auto-advances from blank 1 to blank 2 correctly and typing lands in the right boxes the whole way through, confirming the responder handoff still works with the explicit resign gone. The flicker itself couldn't be *visually* re-confirmed live in this session, for the same standing reason noted earlier in this journal: the simulator here never renders the on-screen software keyboard at all (hardware-keyboard passthrough, per the `ConnectHardwareKeyboard` default), so there's no visible keyboard animation to screenshot either way. This is a code-level fix backed by standard, well-documented `UIResponder` semantics plus a full-codebase audit ruling out any hidden dependency on the old behavior — worth the user confirming the flicker is actually gone on their own device.

### 2026-09-06 (still) — Backspace got stuck re-clearing the same box forever

The very next report: tap the last box of a blank, press Backspace to delete it — fine — but press Backspace *again*, expecting it to delete the box before that one (like walking backward through the whole word one box at a time), and nothing happens. Repeat as many times as you like, it never moves past that first box.

**Root cause — a leftover design choice from the original clear-in-place fix, not the flicker fix just above:** `clearCharacter(at:in:)` re-selected the *same* index it had just cleared, on the theory that "the very next keystroke fills it back in, exactly like tapping a fresh empty box already does." That's true for *typing* — but it means the selection never moves, so pressing Backspace again reports the exact same `range`/`pendingSelectionIndex` match as the first press: it re-clears an already-cleared box and reports "handled" every single time, with nothing ever advancing to the box before it. A kid holding Backspace down would see the first box empty out and then simply nothing else happen, forever.

**The fix:** after clearing box `index`, select box `index - 1` instead (via the existing `applyCaretIndex`) — so the *next* Backspace press naturally targets that box next, continues clearing backward one at a time, and so on. Once index 0 itself gets cleared this way, there's no earlier box left in this blank, so the field is left with a plain collapsed caret at position 0 and `pendingSelectionIndex = nil` instead — which is exactly the shape a further Backspace needs to fall through to the existing `isEffectivelyEmpty` check and trigger `onEmptyBackspace()`, jumping to the *previous blank's* last box. That jump was already built (and already knows to treat an all-`clearedSlot` string as "empty," from the original clear-in-place fix), so walking backward through an entire multi-blank sentence one Backspace at a time now falls out of these two fixes composing, without either one needing to know about the other.

**Verified:** extended `BackspaceAwareTextFieldTests.swift` with `repeatedBackspaceAfterATapWalksBackwardThroughTheBlank()` — taps the last box of `"oll"`, then presses Backspace three times in a row (each press reads the field's *actual current* selection first, exactly like a real keystroke would, rather than hardcoding expected positions), asserting the text after each press: `"ol" + clearedSlot` → `"o" + clearedSlot + clearedSlot` → `clearedSlot × 3`, and that the final state reads as `isEffectivelyEmpty`. All three tests (this one, the original tap-then-delete test, and the plain-backspace-still-shifts test) pass. Same live-typing sanity check as the flicker fix above was re-run afterward (full "oll"/"all" entry across both blanks) to confirm nothing about normal typing regressed from this change to `clearCharacter`.

### 2026-09-06 (still) — Typing forward through an already-full blank had the exact same shift bug, mirrored

Reported right after the walk-backward-Backspace fix above, and it's the forward-typing mirror image of it: on a blank that's already fully filled, tap box 1, type a new letter (fine, box 1 updates) — then type a *second* letter, expecting it to land in box 2. Box 2 does show the new letter, but box 3 silently ends up holding box 2's *old* letter, as if it never got touched. The kid's real last letter is gone with no error shown anywhere.

**Root cause:** the same "fixed-width row of boxes backed by one flat `String`" hazard the delete-in-place fix already solved for Backspace, but nobody had closed the *typing* side of it. Tapping box 1 selects it (`range.length == 1`), so the *first* keystroke there already worked — UIKit's own "replace the selection" behavior is length-preserving on its own, no help needed. But after that replace, UIKit collapses the caret to a plain insertion point sitting between box 2 and box 3 — not a selection. A `String`/`UITextField` has no concept of "this collapsed caret is still morally sitting inside a box"; the very next keystroke there is a plain **insert**, which grows the string by one and shifts box 3 (and everything after it) right by one — and the pre-existing `limitText` truncation, which exists specifically to enforce the fixed max length, quietly chops the real final character off the end to compensate. Same failure shape as the original delete bug (a silent, no-error corruption of a box the kid never touched), just triggered by typing into a collapsed caret instead of deleting a selected one.

**The fix:** `shouldChangeCharactersIn` now treats *any* single-character keystroke landing on a position that already holds a character — whether that position is an actual selection (`range.length == 1`, from a tap) or just a plain collapsed caret sitting between two already-typed boxes (`range.length == 0`) — as an in-place overwrite, never an insert. A new `replaceCharacter(at:with:in:)` (the direct mirror of `clearCharacter`) writes the new character into the `[Character]` array at that exact index, preserving length, then hands the "active" spot to the *next* box via the existing `applyCaretIndex` — so if the kid keeps typing without tapping again, every subsequent keystroke also arrives as a real selection and goes through this same safe path, all the way to the end of the blank. This is deliberately symmetric with the walk-*backward* fix from the entry just above it: that one hands the active spot to `index - 1` after a clear; this one hands it to `index + 1` after a fill. Two independent bugs, same underlying cause, same shape of fix.

**Verified two ways.** First, `BackspaceAwareTextFieldTests.swift` gained `retypingAFullBlankFromTheFirstBoxReplacesInPlaceWithoutShifting()` — taps box 0 of an already-full `"XYZ"`, then types `"A"`, `"B"`, `"C"` in sequence (each keystroke reading the field's *actual current* selection, exactly like the walk-backward test does), asserting after each one: `"AYZ"` → `"ABZ"` (the exact reported corruption this catches: without the fix, box 2 would already be wrong here) → `"ABC"`, ending with a collapsed caret at position 3 and no pending selection — the normal "fully typed" end state. All four tests in the file pass together. Second, reproduced the *exact* reported scenario live in the simulator: filled both blanks of the "volleyball" question ("oll" / "all"), tapped box 0 of the *second* blank, and typed two letters in a row ("x" then "y") — the screenshot shows box 0 → "x", box 1 → "y", box 2 still correctly "l" (its original, untouched letter), with the active-box highlight correctly landed on box 2 for whatever's typed next.

### 2026-09-06 (still) — The "hide keyboard" button quietly stopped working, and it was this session's own doing

Reported after everything above: `CompleteSentenceDetailView`'s little keyboard-chevron button (`UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)`) stopped dismissing the keyboard at all. Its own `focusedBlank = nil` guard (added earlier — see the flicker-fix entry above for the "isFocused but not first responder → re-focus" mechanism it protects against) was already in place and correct. Something else was silently eating the resign call itself.

**Root cause:** `InvisibleCaretTextField.canPerformAction(_:withSender:)` — added for the black-cursor fix, to kill the "Select / Select All / AutoFill" system callout — returned `false` for *every* selector, unconditionally. That's not just consulted for the system edit menu: `UIResponder.target(forAction:withSender:)`, which is exactly what `UIApplication.sendAction(_:to:from:for:)` uses to find a target when called with `to: nil`, asks this same method whether the current first responder can perform the action *before* deciding "yes, this one." A flat `false` answered no even for `resignFirstResponder` itself — so the button's `sendAction` call walked straight past this field (the actual first responder) to some other, unrelated responder further up the chain, which trivially "handled" a no-op resign. Nothing ever visibly stayed dismissed, because nothing that mattered was ever actually asked to dismiss.

**The fix:** one selector gets let through to `super`, everything else stays denied exactly as before:
```swift
override func canPerformAction(_ action: Selector, withSender sender: Any?) -> Bool {
    if action == #selector(UIResponder.resignFirstResponder) {
        return super.canPerformAction(action, withSender: sender)
    }
    return false
}
```

**How this was actually verified — another case of the software keyboard never rendering in this environment getting in the way.** The button itself is gated `if isKeyboardVisible`, and `isKeyboardVisible` is driven by real `keyboardWillShowNotification`/`keyboardWillHideNotification` observers — which, per the standing limitation noted earlier this session, never fire at all here (hardware-keyboard passthrough means no on-screen keyboard session ever begins), so the button never even renders to tap. Screenshots alone couldn't touch this one. Instead: temporarily forced the button's gate to `if true` and added `print` logging to `canPerformAction` and a temporary `resignFirstResponder()` override, rebuilt, tapped the now-always-visible button, and read the live console via `xcrun simctl launch --console-pty`. Before the fix this pairing would never have printed the resign line for *this* field at all (the search would've resolved to a different responder entirely); after the fix: `canPerformAction(resignFirstResponder) -> true` followed by `resignFirstResponder() called, wasFirstResponder=true, result=true` — direct proof this exact field was asked to resign, was genuinely first responder, and succeeded. The screenshot afterward also showed the box's focus border correctly drop from active-orange to plain, confirming the SwiftUI side agreed. All debug logging and the temporary `if true` gate were removed once confirmed, restoring the original `if isKeyboardVisible`.

**Lesson:** `canPerformAction` isn't scoped to "the system edit menu" the way it's easy to assume from where it's usually invoked — it's the actual gate `sendAction`-based responder-chain dispatch uses for *any* selector, including plain `UIResponder` methods with no menu involved at all. A blanket `false` there is a blanket "this responder is invisible to `sendAction`," not just "no clipboard menu here."

### 2026-09-07 — Turning "✓ Correct!" into an actual celebration, and the three invisible bugs that came free with it

**The ask:** the app already told a kid they got a question right, but it did it the way a spreadsheet does — a plain confirmation, nothing that feels like a win. The Android sibling app has a `CelebrationOverlay.kt`: a burst of confetti that explodes outward from wherever the kid actually tapped, arcs downward under fake gravity, and fades away. The ask was to bring that energy to this app's five quiz/game screens (Grammar, Complete-the-Sentence, Pairing Game, Choose-the-Photo, Multi-Choice), anchored to the actual answer the kid tapped — not just a generic center-screen sparkle.

**The physics, ported almost line-for-line from Kotlin:** a `FireworkParticle` (`QuantumParticleView.swift`) is nothing but four random numbers rolled once at birth — an `angle` (a direction to fly in, 0 to 2π), a `speed`, a `color` picked from a six-color palette (gold, coral, teal, violet, green, orange), and a `radius`. There's no per-particle "update every frame" logic and no per-particle timer at all — instead, `FireworksView`'s `Canvas` closure re-derives every particle's *entire* position fresh, every frame, purely as a function of elapsed time `t` (0 to 1 over a fixed one-second burst):
```swift
let dist = particle.speed * CGFloat(t)               // outward travel
let fall = fireworkGravity * CGFloat(t * t)           // gravity: quadratic, not linear
let x = center.x + cos(particle.angle) * dist
let y = center.y + sin(particle.angle) * dist + fall
context.opacity = 1 - t                               // fade out together
```
That "no stored velocity, just re-evaluate the formula at time t" approach is the same trick every particle system in this class uses — it's what makes 42 particles (`fireworkParticleCount`) cheap enough to redraw 60 times a second: there's nothing to *update*, only something to *evaluate*.

**Getting the burst to start from the right place — the actual point of this feature:** a `Canvas` only knows its own local pixel grid; it has no idea where, say, the "cat" button the kid just tapped sits on screen. The fix is the same trick the Android version uses (`onGloballyPositioned` / `positionInRoot`): a shared, named `CoordinateSpace` (`AnswerCelebrationCoordinateSpace`, declared once, applied once via `.coordinateSpace(name:)` on the shared `StatusView` overlay every quiz screen already wraps itself in) that both the tappable answer widgets *and* the fireworks overlay measure themselves against. A tiny `View` extension, `trackAnswerOrigin(into:)` / `trackAnswerOrigin(id:into:)`, reports a widget's center point in that shared space into a `@State` binding every time its layout changes; `FireworksView` does the same for its own corner, then subtracts the two (`origin - overlayOrigin`) to know exactly where "the tapped answer" sits in *its own* local pixel grid. Same idea as GPS: two things reporting their position in one shared coordinate system is what lets either one compute where the other actually is.

**Aha moment #1 — `PreferenceKey` looked right and quietly wasn't:** the first attempt at "report this widget's position upward" used the textbook SwiftUI tool for exactly that, a `PreferenceKey`. It compiled, ran, and the celebration exploded from `(0, 0)` every single time. The cause is a genuinely sharp edge in how `PreferenceKey.reduce` works: it doesn't only run once for the one view that actually sets a real value — it *also* runs, with the key's default value, for every sibling in the same subtree that doesn't set the preference at all, and there's no guaranteed order between "the real value arrived" and "a sibling's default arrived." On this screen, the default kept arriving *after* the real measurement, silently overwriting it back to `.zero` moments later. Swapped every measurement site over to `.onGeometryChange(for:action:)` instead — it reports straight into a binding with no reduce/merge step in the middle for a sibling's default to race against — and the position landed correctly, first try.

**Aha moment #2 — a `Canvas` that draws nothing, forever, because of a guard that fires on frame one:** the very first working version had a sensible-looking guard at the top of the draw closure — `guard !particles.isEmpty else { return }` — to avoid wasting a frame drawing zero circles. Result: the celebration never rendered a single particle, ever, even immediately after `particles` was freshly populated. Bisecting against a `Canvas` with *zero* early-return control flow (just the bare `for particle in particles` loop, which is naturally a no-op on an empty array) proved it conclusively: on this SDK, an early `return` inside a `Canvas` closure gated on `@State` reliably poisons *all* future draw calls for that `Canvas`, even on later frames where the guard's condition is false. This is now a hard rule in the code (see the comment directly above `FireworksView`'s `Canvas` in `QuantumParticleView.swift`): no early-return control flow inside a `Canvas` closure based on `@State` — let a loop's natural no-op behavior do the guarding instead.

**Where the celebration fires from, per screen** — the first version anchored every burst on the shared Submit/"Next" button, which technically worked but felt disconnected from the actual answer. Repositioned per screen to fire from the thing the kid's eyes are actually on:
- **`GrammarDetailView`** — the answer preview itself, `Text(userAnswer.joined(separator: " "))`, via `.trackAnswerOrigin(into: $answerTextOrigin)`.
- **`CompleteSentenceDetailView`** — the *last-typed* blank's `AnswerBoxesView`/`SpaceView`, tracked per-blank-index into `blankOrigins: [Int: CGPoint]`; the per-blank `Binding`'s `set` closure also stamps `lastTypedBlankIndex = index` on every keystroke, so by Submit time the dictionary knows exactly which blank the kid touched most recently (falling back to the final blank if, somehow, nothing was ever typed).
- **`PairingGameDetailView`** — the last-*tapped* item, English or Vietnamese side, whichever the kid touched last; both `tapEnglishSlot(_:)` and `tapVietWord(_:)` stamp `lastTappedItemOrigin` from the matching `topItemOrigins`/`bottomItemOrigins` dictionary as the very first thing they do.
- **`ChoosePhotoDetailView`** / **`MultiChoiceDetailView`** — the specific photo/choice card the kid tapped (`choiceOrigins[selectedIndex]`), not "some card" — each `CardView`/photo already tracks its own origin by index, so the celebration bursts from the one actual correct answer that was tapped.

**Aha moment #3 — a celebration that fires just from *looking* at a Test:** almost immediately after the position work shipped, the celebration started firing during Test mode with no correct answer tapped at all — just from the screen appearing. Root cause: `FireworksView` is driven by `.task(id: burstId)`, and `.task(id:)` fires its body once for whatever `id` a view is holding *the very first time it mounts* — that's not a bug in `.task`, it's exactly what it's documented to do, but it's easy to forget that "the id changed" and "the task's body ran" aren't actually the same event on a freshly-appeared view. Every one of the five detail screens can be entered in a special `calledFromTest`/`calledFromReview` mode that walks through *already-answered* questions non-interactively — and each one of those, on `.onAppear`, was structured in a way that happened to also invoke the same celebrate-on-correct code path meant for live answering. Fix: every real `triggerParticle.celebrate(...)` call site across all five screens is now guarded with `if !calledFromTest { ... }` — a one-line, per-screen guard, applied uniformly.

**Aha moment #4 — the *same* first-mount quirk, wearing a different costume, one level up:** days later: "when I choose a lesson from a topic-slide view, the celebration always fires — why?" Same underlying `.task(id:)` first-mount behavior as #3, but triggered by a completely different path this time. `TriggerParicle` (`TabViews/StartTab.swift`) is a single `@StateObject` created once at the app's root and handed down via `.environmentObject` to the *entire* app — every screen shares the exact same instance, and its `burstId` only ever counts up, never resets. So: answer a question correctly in lesson A (bumping `burstId` to, say, 7), back out, pick a *different* lesson B — a brand-new `FireworksView` mounts fresh inside lesson B's own `StatusView`, but it's handed that same shared `TriggerParicle` whose `burstId` is *still* 7 from lesson A. `.task(id: 7)` on this freshly-mounted view has never run before *for this view instance*, so it fires — replaying lesson A's old celebration on a screen where nothing has been answered yet. The `calledFromTest` guard from #3 didn't touch this at all, because this path isn't Test mode — it's completely normal browsing.
- **The fix:** a `hasProcessedInitialBurstId` flag, private to each `FireworksView` instance, that unconditionally eats the very first `.task(id:)` firing regardless of what `burstId` happens to be:
```swift
.task(id: burstId) {
    guard hasProcessedInitialBurstId else {
        hasProcessedInitialBurstId = true
        return
    }
    guard burstId > 0 else { return }
    particles = (0..<fireworkParticleCount).map { _ in FireworkParticle() }
    ...
}
```
Because the flag lives on the view instance, not on the value of `burstId`, it can't be fooled by coincidence (e.g. a freshly-mounted view whose inherited `burstId` happens to be 0) — it always skips exactly one firing, the mount-time one, and nothing else. Every *genuine* new `celebrate()` call made while the view is already alive still bumps `burstId` and still fires normally, because that firing isn't the view's first.

**Design choice worth flagging — why `FireworksView` is always mounted, never `if trigger { FireworksView(...) }`:** an earlier draft tried the seemingly simpler conditional-mount approach, and it was unreliable — the burst would sometimes silently not appear at all. The theory (backed by this being the same pattern `BubbleEffectOverlay`, the tab bar's own bubble-burst effect, already solved the identical problem with): a conditional mount's appear/disappear timing races against `StatusView`'s own fairly frequent re-renders, so a burst could get its particles set only for the view to unmount before the next `Canvas` frame ever saw them. Keeping `FireworksView` permanently mounted (empty `particles` array = literally nothing drawn, at negligible cost) and driving it purely through `.task(id:)` sidesteps the whole class of race — there's no mount/unmount event in the loop at all, just one long-lived view whose `Canvas` redraws whatever `particles` currently holds.

**How this was actually verified:** built via `xcodebuild` after each fix (clean `BUILD SUCCEEDED`, confirmed no leftover debug `print()` statements via `grep -rn` across the project). Live-verified in the iOS Simulator, using `xcrun simctl terminate`/`uninstall`/`install`/`launch` directly rather than the simulator-control tool's own `launch` (which doesn't reliably force a fresh reinstall, and produced several false "still broken" readings before that was caught) — confirmed: the burst genuinely renders and anchors correctly on a real tapped answer in Grammar and Complete-the-Sentence; Test mode no longer fires a phantom celebration on screen appearance. The topic-navigation fix (aha moment #4) is correct *by construction* — the skip logic never inspects `burstId`'s actual value, so it can't be defeated by whatever value a new lesson happens to inherit — but could not be re-driven end-to-end live in this session: these detail screens render their content pre-rotated ~90° with the back button hidden (a pre-existing, unrelated UX decision documented earlier in this journal), which defeats blind coordinate-based simulator navigation for the specific "go back, pick a second lesson" flow. Worth a quick manual double-check on a real device.

**Engineer's wisdom this feature reinforced:** `.task(id:)` firing on a view's first appearance — for *whatever* value the id currently holds, not only on a genuine transition — is a sharp, easy-to-forget edge that bit this exact feature twice, from two unrelated trigger paths (Test mode, and cross-lesson navigation), before it was recognized as one root cause wearing two costumes. Any time a `.task(id:)` is meant to mean "do this when the value *changes*," ask explicitly what should happen the very first time that view mounts and already holds a non-default value it never actually "changed into" — the answer is almost never "run the task anyway."

### 2026-10-17 — App Store art from real screens (and the "Needs to Be Updated" fake-out)

**The ask:** a Product Page Header (21:9, 3840×1646) and a Search Results asset (3:2, 3840×2560) for the App Store, using real app screens instead of drawn mockups. They live in `AppStoreAssets/`: each image is an HTML page (`header.html`, `search-result.html`, shared `shared.css`) that `render.sh` turns into an opaque PNG with headless Chrome at 2x. Apple rejects images with alpha, so the script flattens to RGB.

**The gotcha:** the first simulator install failed with "Luyện Thi IOE Lớp 3 Needs to Be Updated… Failed to find matching arch". That message sounds like an iOS version problem, but it was an architecture problem. This Mac is **Intel (x86_64)** and I had built with `-arch arm64`. Rebuilding with `-sdk iphonesimulator -arch x86_64` fixed it. Also note the project has no shared scheme, so `xcodebuild -scheme IOE` fails and you need `-target IOE`.

**Second small trick:** the app is landscape-only but the simulator stays in portrait, so `simctl io screenshot` returns a sideways image. Rotating it 90° counter-clockwise gives the real landscape frame. Tap coordinates stay in portrait points: `x = 402 − landscapeY`, `y = landscapeX` (in points).

### 2026-10-17 — The paywall that took the money and stayed open

**The bug:** after a successful purchase, `IOEPaywallView` just sat there. The app *did* unlock behind it, which was the clue.

**Why:** two parts of the app had different rules for "is this user Pro?". The `customerInfoStream` listener in `IOEApp` says yes if the `"pro"` entitlement is active **or any entitlement is active**. The paywall's `hasPro` only checked `"pro"`. When the purchase came back without an active `"pro"` entitlement, the paywall mapped it to `.cancelled` and did nothing quietly. Meanwhile the stream listener flipped `isSubscribed` to true. So the app unlocked and the paywall stayed open.

**Fix:** `hasPro` now uses the same rule as the listener. A paid purchase with no entitlement shows an alert instead of failing silently. The paywall also watches `isSubscribed`, so any unlock path (the stream, an Ask to Buy approval) closes it. `unlock()` has a guard so the button path and the observer can't run it twice.

**Lesson:** a yes/no rule that lives in two places will drift. And "do nothing" is the worst way to handle an unexpected result right after someone has paid. Also, the purple "Publishing changes from within view updates" warning came from alert state living in an `ObservableObject`. Moving it to the view's `@State` fixed it, because SwiftUI allows `@State` writes during an update and doesn't allow `@Published` writes.

### 2026-11-04 — A logo that waves hello

**The ask:** make the grade logo in the top-left of `LevelTestView` (the button that opens the grade picker) wave like a flag.

**How:** `WavingFlagLogo` slices the circular logo into 28 thin vertical strips. Each strip bobs up and down on a sine wave that travels left to right, and the swing grows with distance from the left edge, so the left side acts like the flagpole. Think of a stadium wave: every person does the same motion, just a beat later than their neighbour. A tiny brightness change per strip fakes the light and shadow on the folds. `TimelineView(.animation)` drives it, so there is no timer and no `@State`.

**Why not a shader or `rotation3DEffect`?** `distortionEffect` is iOS 17+ and the app's minimum is iOS 16. A single 3D rotation sways the whole logo like a door instead of rippling it.

**Gotchas:** strips only use `offset`, never `padding` or `frame` changes, so layout is identical to the static image (the iPhone header must not move). A 0.5pt overlap between strips hides hairline seams. With Reduce Motion on, the logo stays still.

**Update (same day):** the header logo now uses `BouncingLogo` (two hops with a squash on landing, then a rest) instead of the flag wave. `WavingFlagLogo` stays in `LevelTestView.swift`, unused for now, ready to be swapped back in. Both are driven by `TimelineView(.animation)` and only move things with `offset`/`scaleEffect`, so the header layout never shifts.

**Update 2:** `BouncingLogo` is now a heartbeat (lub-dub pulse, then a rest) instead of hops. Two smooth sine-squared bumps scale the logo, so the layout never shifts.

**Update 3:** `BouncingLogo` now breathes: a single cosine swell (in, out, in, out) with no resting gap, so the rhythm is perfectly even. Tune it with `period` and `amount`.

### 2026-11-04 — Coin flip before the grade picker

Tapping the header logo now spins it three times around its vertical axis (`rotation3DEffect`, easeOut over 0.8s), plays a coin-on-floor clink, and only then calls `gradeStore.beginChangingGrade()` (about 1.1s later). A `isFlippingCoin` guard ignores taps mid-flip.

**No audio asset:** `SoundManager.playCoinDrop()` synthesises the sound: six decaying hits (each a few inharmonic sine partials plus a 4ms noise click) that bounce closer and quieter, rendered once into an in-memory WAV and played with `AVAudioPlayer(data:)`. That avoids hand-editing `project.pbxproj` for a new file. To use a real recording later, add it to `IOE/Resouces/Audio` and a `SoundOption` case. The "Đổi lớp" capsule on the right still opens the picker immediately.

### 2026-11-05 — A preview that crashed before it could show anything, and a row that refuses to wrap

**The bug report:** in `CompleteSentenceDetailView`, a sentence like "There's a new sofa in the ______ ____. Dad is watching a film there." wraps its *text* into 3 cramped lines while the answer boxes stay on one long row. Cause: the whole sentence is one `HStack`. Boxes have a fixed width, so each flexible `Text` only gets the leftover space and wraps inside it, but the row itself can never reflow. The keyboard-dismiss button sitting in the same `HStack` and the `Next` overlay make it worse. The planned fix is a word-level flow `Layout` (words and blanks as items, rows centered, a blank glued to the punctuation right after it).

**First step, the safety net:** eight `#Preview`s at the bottom of the file (short reference, the screenshot sentence, five blanks wider than the screen, a blank amid long text, one 22-box blank, the >100-character passage, review state, portrait). Landscape is faked with a fixed 874×402 frame because `#Preview(traits:)` needs iOS 17 and the app's minimum is iOS 16.

**War story:** the old preview passed `currentQuestionIndex: 1` with a one-element `answers` array. `sentenceView` reads `answers[currentQuestionIndex]` unconditionally, so that preview trapped before drawing a single pixel. Anything that builds this view needs `answers.count > currentQuestionIndex`.

**Template syntax reminder:** a single space glues underscores into one blank (`_ _ _` = a 3-letter word); a double space separates two blanks, and `answer.count` has to match the blank count or the parser falls back to one blank per region.

**Update (same day) — the sentence now wraps like a paragraph.** `sentenceView` in `CompleteSentenceDetailView` no longer uses the flat `HStack`. The kitchen analogy: the old row was a conveyor belt with one lane, and the boxes were fixed-size trays that couldn't be squeezed, so the words around them got squeezed instead. Now it's a waiter laying out place settings: each word and each blank is a place card (`WrappingSentenceLayout`, a custom `Layout`), and when the next card doesn't fit on the table row, it starts a new row.

- **Units, not words.** `sentenceUnits(for:answerCount:)` splits the existing segments at whitespace, but pieces that touch stay together (`room` + `.` is one unit), so a full stop can never be orphaned onto its own row. A `"\n"` becomes a zero-size item flagged with `SentenceLineBreakKey`.
- **Gap = one space glyph**, measured from the real rounded bold font (`wordGap`), so a sentence that fits on one line looks as it did.
- **`ifInVstack` is no longer used** (the file `HStackOrVStackModifier.swift` is now dead code; removing it needs a hand edit of `project.pbxproj`). No shipped sentence is over 100 characters.
- **Pure packing is unit-tested** (`WrappingSentenceLayoutTests`): `WrappingSentenceLayout.pack` takes sizes and returns rows.
- **How I checked the visuals:** `ImageRenderer` silently drops `ScrollView` content (you get a blank background with only the overlay button), so a temporary test hosted the view in a real `UIWindow` and called `drawHierarchy`. That works for layout checks; text fields render as nothing.
- **Known limits:** a single blank wider than the text area (longer than ~20 characters) still overflows its row; the longest shipped answer is 14 characters, so nothing hits this. The `Next` button overlay is not accounted for. Row gap is 6pt because `SpaceView`'s `offset(y: 8)` pushes the "0 / N" counters down into the gap.
- **Stale tests, not from this change:** five content tests (`GradeOneContentTests`, `ContentRepositoryTests`) fail since v3.0: they still expect grades 4–5 to be "coming soon" and Vietnamese level names, while the manifests now ship English names and grade 4/5 content.

### 2026-11-29 — Packs are coming, without a wristband

**Decision (not built yet):** parents will tick any grades and pay by count, using the semester app's pack mechanism. The full plan is in `GRADE_PACKS_PLAN.md`.

**The trap we spotted before writing code.** The semester app gives every pack its own RevenueCat entitlement. Think of an entitlement as a wristband. Our older doormen are relaxed: v2.2 lets in anyone wearing *any* wristband, and v3.0 opens grade 3 for any band that isn't another grade's. A "2 grades" pack with a wristband would have handed out grade 3 for free on phones that haven't updated. So IOE's packs get no entitlement at all; the app asks StoreKit what was bought.

**Lesson:** you can't patch the app already on someone's phone. When adding a product, ask how the *old* versions will read it.

### 2026-11-29 — Packs, built: a cloakroom for grades

Parents now tick any grades and pay by count. The pieces, as a cloakroom: StoreKit hands out the ticket (an owned `ioe.pack_*` and its original transaction id), `PackSelectionStore` writes on the stub *which* coats (grades) it was for, and `PickBackup` keeps a copy of the stub in Firestore so a reinstall gets the same coats back.

**One list, two suppliers.** Every screen already asked `EntitlementStore.unlockedGrades`. So packs were poured into that same set (entitlement grades ∪ picked grades) and no other screen had to learn the word "pack". The catch: the two halves are stored separately, otherwise a refunded pack would live on in the saved union forever.

**Money rules.** Picks are saved *before* the payment sheet, and only thrown away when we know no money moved (cancel, plain failure). Ask to Buy, network errors and "invalid receipt" keep them.

**Animation trap avoided.** The buy button's pulse used `withAnimation(.repeatForever)` in `onAppear`. Now that price and title change with every tick, that endless transaction could swallow them (the semester app's bouncing-wagon bug). The animation is now scoped to the button's scale with `.animation(_:value:)`.

**Dead end.** I wrote two `SKTestSession` tests to prove StoreKit lists an entitlement-less pack and drops a refunded one. From `xcodebuild` on this Mac the products load but buying fails with `SKInternalErrorDomain 3`, so they were removed. That claim still has to be proven on a real device.

### 2026-11-29 — The files that vanished from Xcode

**Scene:** "Cannot find type 'PickBackingUp' in scope", yet the build from the command line was fine. Then three new files and the `Config` folder disappeared from Xcode's sidebar, while still sitting on disk.

**Cause:** `project.pbxproj` was edited from outside while Xcode was open. Xcode kept working from the copy in its head, and later saved that copy over the file (when `firebáse.swift` was added or on quit), wiping the new entries. Like two people editing the same paper register: whoever writes last wins, even with an old page.

**Fix:** quit Xcode, add the entries again, build from the command line, reopen.

**Rule:** quit Xcode *before* anything edits the project file from outside. Afterwards, check the new files show in the sidebar.
