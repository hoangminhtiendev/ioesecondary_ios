# CLAUDE.md — Luyện IOE (multi-grade)

Read this before changing anything. Swift/SwiftUI style rules live in `IOE/CLAUDE.md` (agent guide);
the learning log lives in `Journal.md` and must be updated for every non-trivial change.

## Project overview

Live App Store app "Luyện IOE Lớp 3" — English IOE exam practice for Vietnamese primary pupils.
Apple rejected a separate grade 1 app under guideline 4.3 (spam), so **all IOE grades (1–5) are being
consolidated into this one app**. Current milestone: **grades 1, 2, 3 playable**; grades 4 and 5
are wired up (enum, entitlements, logos) but show "Sắp ra mắt" until they have their own content.

**Hard rule: grade 3 must keep working exactly as in v2.2** — same content, same media, same unlock,
same progress for existing users. Every change must be checked against an upgrade from a v2.2 install.

## Terminology (read this first — it was confusing before)

- **Grade** (`Grade` enum, `.g1` … `.g5`) = school year: Lớp 1 … Lớp 5.
- **Level** (`ExamLevel`, formerly `GradeTabEnum`) = IOE exam round: Cấp trường, Cấp xã/phường,
  Cấp tỉnh, Cấp quốc gia. Before the multi-grade work the code called levels "grades"
  (`GradeTabEnum`, `GradeTopicsView(grade:)`); those were renamed to `ExamLevel` / `LevelTestView`.

## Architecture

- **Content:** `IOE/Content/grade<N>/` (an Xcode *folder reference*, copied into the bundle as
  `Content/grade<N>/`) holds 7 JSON files, one per question type (`ContentFile`), plus
  `manifest.json` (`GradeManifest`: remote base URL + which files have remote copies, and the levels).
  `ContentRepository(grade:)` downloads newer copies from the manifest's URLs and loads cache-first,
  bundle-fallback. Grade 3 caches in `Caches/RemoteJson/` (same as v2.2); other grades in
  `Caches/RemoteJson/g<N>/`.
- **Selected grade flow:** `GradeStore` (environment object from `IOE`) → `.task(id: selectedGrade)`
  in `IOE` calls `viewModel.switchGrade(to:)`, which swaps `content`, clears every pool and reloads.
  `fetchData()` awaits all files before publishing and drops results if the grade changed meanwhile.
  Screens read `viewModel.grade`; the TabView is `.id(viewModel.grade)` so no page state crosses grades.
- **Levels:** `ExamLevel` (raw value = manifest `key`) only gives a level its icon, color and
  slotId. Which levels a grade has, their tab names, screen titles (`title`, default
  "<name> Grade Test") and topic ranges come from the manifest via `viewModel.levels` /
  `viewModel.info(for:)`. Tests check every shipped manifest maps to `ExamLevel`s with matching slotIds.
- **Grade picker:** `GradePickerView`, drawn over everything in `IOE`'s root `ZStack` when
  `gradeStore.showsGradePicker` (new user, no close button; or "Đổi lớp" in `LevelTestView`'s
  header, closable). Grades without a bundled manifest show "Sắp ra mắt" and can't be picked
  (`GradeStore.availableGrades()`).
- **Media:** remote URLs inside the JSON (`…/ioe3/…`, `…/ioe1/…`), downloaded on demand into
  `Documents/downloaded_photos` / `downloaded_audios`, keyed by the URL's filename without extension
  (grammar audio: `grammar-<id>`). Grade 3 uses those folders' root (v2.2's cache stays valid);
  other grades use a `g<N>/` subfolder (`Grade.mediaCacheFolder`), because 339 file names collide
  between grades 1 and 3. `ViewModel.switchGrade` sets `PhotoModelFileManager` /
  `AudioModelFileManager.instance.gradeFolder`. Only sound effects are bundled (`IOE/Resouces/Audio`).
- **Grade 1 content** came from the rejected grade 1 app (`../ioelop1_ios/IOE1/JsonData`, identical
  to `…/ioe1/urls/`). That app's remote URLs pointed at `ioe2` (grade 2's content): a bug, not
  carried over. `wordTopics.json` was left out (it held grade 3 vocabulary and nothing reachable
  uses it). Paywall question count per grade is in the manifest's `paywall` (grade 1: "hơn 7.000";
  grade 3 omits it and keeps "gần 10.000").
- **Grade 2 content** is the live `…/ioe2/urls/` JSON (8 topics per type, 6.400 questions, paywall
  "hơn 6.000", levels 1–3 / 4–6 / 7–8). The grade 2 app's bundled JSON was a copy of grade 1's and
  its remote URLs pointed at `ioe1`, so neither was usable.
- **Grades 4 and 5 have no content yet:** `…/ioe4/urls/` and `…/ioe5/urls/` serve byte-for-byte
  grade 3's files, and the grade 4/5 apps bundle grade 3's JSON. Don't ship them until real content
  is online. To enable one: add `Content/grade<N>/` (6 JSON + `manifest.json`, validated with
  `python3 -m json.tool`) and the picker picks it up; enum, entitlement and `logo_g<N>` already exist.
- **Tests:** `TestGenerator` builds a random test per level from the topics in that level's
  topic-id range. Its length is the manifest's `questionsPerTest` (grades 1–2: 100, grades 3–5: 200;
  default `AppConfig.numberOfQuestionsPerTest` = 200), exposed as `viewModel.questionsPerTest` and
  also shown by `LevelTestView` and the paywall's feature rows. The `Test.id` is the level's `slotId` (1–4), which is also the score key.
- **State:** `ViewModel` (ObservableObject, single set of pools), singletons `TestScoreManager`,
  `FreeTrialManager`, `Router` (selected level tab).

## Multi-grade decisions (agreed 2026-10-29)

1. **Content per grade:** `Content/grade<N>/` (1, 2, 3 today), each with `manifest.json` listing the
   levels (name, icon, color, topic-id range, slotId), JSON file names and remote URL base.
   Grades 1 and 2 have 3 levels: Cấp trường, Cấp xã/phường, Cấp tỉnh. Grade 3 keeps its 4 levels and slotIds 1–4.
   Grade 3 JSON and media URLs are unchanged.
2. **Question ids stay `Int`** (no `g1-`/`g3-` strings in JSON). Grades are namespaced where content
   could collide instead: storage keys (`g1.` / `g3.` prefix), media cache keys (grade 1 uses a
   `g1/` prefix; grade 3 keys stay un-prefixed so existing caches stay valid) and the remote JSON
   cache (grade 3 keeps `Caches/RemoteJson/`, other grades get a subfolder).
3. **`Grade` enum + `ContentRepository(grade:)`**; screens take `grade` as a parameter.
4. **Grade picker** on first launch for new users; **"Đổi lớp"** button in the header.
5. **One-time migration** (guarded by a `storage.version` key): an existing user (old keys or
   `downloaded_*` folders present) gets grade 3 selected, skips the picker, and old progress keys are
   **copied** to `g3.*`. Old keys are kept for one release (rollback safety), then deleted.
6. **RevenueCat:**
   - Grade 3 = existing Premium product (`ioe1year`; `ioe_99k_1y` also sits in an offering) +
     entitlement `1yearPermernant` (unchanged).
   - Grades 1, 2, 4, 5 = product `ioe<N>Premium` (grade 1's is `ioe1Premium`, same name as its
     entitlement; checked in a sandbox log 2026-10-30) → entitlement `ioe<N>Premium`
     (`AppConfig.entitlementIOE<N>`).
   - All grades = `ioe.allgrades.lifetime` → attached to every grade entitlement.
   - Unlock rule: grade N ⇔ `ioe<N>Premium` active. Grade 3 ⇔ any active entitlement **other than**
     the other grades' (keeps today's "any entitlement" fallback for existing buyers while stopping
     another grade's purchase from unlocking grade 3).
   - The rules look at the **product behind each active entitlement** (`[entitlement: product]`):
     an entitlement granted by grade M's product (`ioe<M>Premium`, or `ioe.grade<M>.lifetime`) counts only for grade M, whatever entitlement
     the dashboard attached it to (fixed 2026-10-30: a grade 1 purchase opened grade 3 if
     grade 1's product also activated a non-grade entitlement). The `[IAP] active=` log prints
     `entitlement<-product` pairs to spot such dashboard mistakes.
   - One offering per grade (`grade1` … `grade5`, not one per product); the paywall uses the
     selected grade's offering. `allgrades` is a custom package inside those offerings, not an offering.
   - **Gotcha:** v2.2 buys `offerings.current.lifetime`. The all-grades package in the grade 3
     offering must use a *custom* package identifier, never `$rc_lifetime`, or old app versions
     would sell it.
   - Restore Purchases recomputes every grade's unlock. If the restore only finds another
     grade's purchase, the paywall says which grade it found instead of "nothing found".
   - Code: `GradeAccess` (pure rules and IDs, unit-tested), `EntitlementStore` (published
     `unlockedGrades`, injected from `IOE` as an environment object; sheets get it passed
     explicitly), `PaywallStore(grade:)` / `IOEPaywallView(grade:)` / `ParentalGateView(grade:)`.
     Offering lookup is `grade<N>`; grade 3 falls back to `offerings.current`. The all-grades
     button appears only when the offering contains an `allgrades` package.
   - **Grade packs replaced the bundle tiers on 2026-11-29** (item 9). The
     `ioe.allgrades.remaining4/3/2` products are no longer sold by this version, but stay in the
     stores, attached to every entitlement, for v3.0 installs and past buyers.
   - **Every paywall open re-checks ownership** with `EntitlementStore.syncWithAppStore()`
     (`Purchases.syncPurchases()`, silent with StoreKit 2; falls back to a `.fetchCurrent` fetch).
     A plain server fetch isn't enough: after a reinstall RevenueCat has a new anonymous user who
     owns nothing until purchases are synced. The `[IAP] App Store owns [...]` log line lists
     StoreKit's own view for comparison. If the paywall's grade turns out to be owned
     (another device, Family Sharing), it shows "Bạn đã mua rồi!" (`ThankYouOverlay(alreadyOwned:)`)
     instead of selling it again; the scope lines name owned grades ("Bạn đã có Lớp 1."). Offline,
     the last known unlocks are used.
   - Not testable in the simulator without a StoreKit config or sandbox account: purchases and
     restores still need a manual sandbox pass before release.
8. **Purchase wording, so nobody thinks one grade's purchase covers all:** every line names
   grades (`PaywallCopy`, unit-tested): "Áp dụng cho Lớp 1, 3. Các lớp khác mở khóa riêng.",
   button "Mua Lớp N – <price>" / "Mua N lớp – <price>". After a purchase a thank-you card names
   the unlocked grades. The picker shows `GradeLockStatus` badges. v2.2 users see
   `UpgradeNoticeView` once.
9. **Grade packs (2026-11-29, plan and prices in `GRADE_PACKS_PLAN.md`):** the parent ticks any
   grades; price depends only on the count.
   - 1 → the grade's own product; 2–4 → next unowned `ioe.pack_2`, `ioe.pack_2_b`, `ioe.pack_3`,
     `ioe.pack_4` (offering `packs`, matched by **store product id**, not package id);
     5 → `ioe.allgrades.lifetime`.
   - **Never attach a pack product to a RevenueCat entitlement:** v2.2 and v3.0 would unlock
     grade 3 on it. Owned packs come from StoreKit `Transaction.currentEntitlements`, keyed by
     `originalID` (`EntitlementStore.storeKitPackOrders`).
   - Which grades: `PackSelectionStore` (UserDefaults `pack_*`), backed up by `PickBackup` to
     Firestore `ioePackPicks` over REST. Key in the git-ignored `IOE/Config/PickBackup.plist`
     (copy `PickBackup.example.plist`); without it picks stay on the device. **Check it is
     there before archiving.**
   - `EntitlementStore.unlockedGrades` = entitlement grades ∪ picked grades, so screens that read
     it need no pack code. Tests inject `readPackOrders` and `backup`.
   - Free pack slots (reinstall without picks, interrupted purchase) turn the paywall into a
     claim ("Chọn N lớp đã mua"); while picks are still loading nothing is sold.
   - Pure rules in `GradePack` / `PriceCatalog`, unit-tested in `GradePackTests`. StoreKit test
     sessions don't work from the command line on this Mac; for manual local testing pick
     `IOE.storekit` (in the test folder) under Edit Scheme → Run → Options.
7. **Free tier unchanged, applied per grade:** one free test per level, tracked per grade.

## Storage keys

`StorageMigration.runIfNeeded()` runs first thing in `IOE.init` (layout version 1, key
`storage.version`). It must run before anything reads progress or creates the
`Documents/downloaded_*` folders; otherwise a new user looks like an existing one.

| Key | Scope | Notes |
|---|---|---|
| `selectedGrade` | app-wide | `Grade.rawValue`; absent = new user, show picker (`GradeStore`) |
| `notice.multiGradeUpgrade` | app-wide | `true` = show the one-time v2.2 upgrade notice; set by the migration for existing users, removed on "Đã hiểu" |
| `storage.version` | app-wide | migration version, currently 1 |
| `g<N>.test_scores` | per grade | `[Int: TestScore]` keyed by level slotId (`TestScoreManager.shared(for:)`) |
| `g<N>.free_trial_used_slots` | per grade | `[Int]` slotIds (`FreeTrialManager.shared(for:)`) |
| `g3.selectedPractice` | grade 3 | `TopicSlideView` (currently unreachable) |
| `test_scores`, `free_trial_used_slots`, `selectedPractice` | v2.2 legacy | copied to `g3.*`, **kept one release for rollback**, then delete |
| `unlockedGrades` | app-wide | `[Int]` grade raw values (entitlements + packs), written by `EntitlementStore` for offline launches |
| `entitlementGrades` | app-wide | the entitlement part only, so a refunded pack can lock again |
| `pack_orders`, `pack_picks`, `pack_synced`, `pack_pending_id`, `pack_pending_grades` | app-wide | grade packs (`PackSelectionStore`) |
| `isSubscribed` | legacy global | still written by `EntitlementStore` (= grade 3 unlocked) for rollback and `TopicSlideView`; also marks an existing user for the migration |
| `showHintAfterSubmit`, `playMusic` | app-wide | stay global |

Existing user = any legacy key present, or `Documents/downloaded_photos|audios` exists. A v2.2
user who only ever launched offline with no progress looks new and sees the picker (nothing lost).

## Build / run

- Open `IOE.xcodeproj`, scheme **IOE3**. App target and module are both `IOE` (product `IOE.app`).
- CLI: `xcodebuild -project IOE.xcodeproj -scheme IOE3 -destination 'platform=iOS Simulator,name=iPhone 17' test -only-testing:"Thi Hoc Ky Tieng Anh Lop 3Tests"`
  (use an iOS 26 simulator; older runtimes aren't valid destinations).
- Unit tests (Swift Testing) in `Thi Hoc Ky Tieng Anh Lop 3Tests/` (`@testable import IOE`).
  The test target's `TEST_HOST` must point at `IOE.app/IOE`; it pointed at the old app name until 2026-10-29.
- Only dependency: RevenueCat (SPM).

## Quirks & gotchas

- **Quit Xcode before editing `project.pbxproj` from outside.** An open Xcode keeps its old copy
  and later saves it over the edit, silently dropping new files (2026-11-29).
- The `IOE/` folder is a **classic PBXGroup**, not a synchronized folder: new/renamed Swift files in
  `IOE/` must be added to `project.pbxproj` by hand (build file, file ref, group, Sources phase).
  `EXTs/` and the test folders *are* synchronized.
- Resources in classic groups are copied flat into the bundle, so same-named files collide.
  That's why `Content/` is a folder reference: files dropped into `Content/grade<N>/` ship
  automatically, with no project edits needed.
- The bundled grade 3 `grammarTopics.json` used to contain a non-breaking space (invalid JSON),
  silently breaking the offline fallback (fixed 2026-10-29). `ContentRepositoryTests` now decodes
  every bundled file; also validate new content with `python3 -m json.tool` before shipping.
- In tests, `Test` means Swift Testing's macro and the app struct is also named `IOE`, so the model
  type `IOE.Test` can't be named; let the type be inferred (e.g. `try await repo.getTests()`).
- iPhone is landscape-only, iPad all orientations; the iPhone layout is the reference. Size iPad
  differences through `SharedView/DeviceType.swift` (details in `IOE/CLAUDE.md`). New screens such
  as the grade picker must follow this.
- **Before release:** work through `RELEASE_CHECKLIST.md` (App Store Connect + RevenueCat setup,
  real-device v2.2 → new build upgrade, sandbox purchase/restore matrix, offline, iPad).
- Simulating a v2.2 user: write the keys into the app container's
  `Library/Preferences/com.tien.IOE.plist` (e.g. `plistlib`) after `simctl install` and before the
  first launch. `simctl spawn … defaults write com.tien.IOE` writes a different (simulator-wide)
  domain, and `-array 1` stores strings, not the `[Int]` v2.2 stored.
- Simulator UI automation: the app is landscape-only, but the iOS Simulator tool's tap coordinates
  are in the device's *portrait* point frame (the same frame as its screenshots). Taps given in
  landscape coordinates silently miss.
- In-app logos are per grade: `logo_g<N>` assets via `Grade.logoName` (level header, in-test
  status bar, grade picker). A new grade needs its `logo_g<N>` asset (a unit test checks).
  Still grade 3-branded (owner's call): the app icon says "IOE 3" and the display name is
  "LuyệnThiIOELớp3".
- Tests that touch the shared media-cache managers live in the `.serialized` `GradeOneContentTests`
  suite; Swift Testing runs suites in parallel.
- **The app target's minimum is iOS 16.0** (the test targets say 18.2). `@Observable` is iOS 17+,
  so shared state stays `ObservableObject` despite what `IOE/CLAUDE.md` says. Don't raise the
  minimum: it would drop live users.
- RevenueCat API key in `AppConfig` is the public SDK key (fine to commit). The Firestore key in
  `IOE/Config/PickBackup.plist` is not committed.
- `IOE/Config/` and `IOE/EXTs/` are synchronized folders; the rest of `IOE/` is a classic group.
