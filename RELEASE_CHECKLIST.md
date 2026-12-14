# Release checklist

## Grade packs (coded 2026-11-29) — do these before submitting

Setup and prices: `GRADE_PACKS_PLAN.md`. Where the older sections below mention "remaining"
bundle tiles, they describe v3.0: this version sells grade packs instead.

- [ ] `IOE/Config/PickBackup.plist` exists with the API key; Firestore rules published and tested.
- [ ] `ioe.pack_*` have no entitlement; offering `packs` is not current; products submitted with the build.
- [ ] Buy 1 grade, then 2, then 2 again (uses `ioe.pack_2_b`): only the ticked grades unlock.
- [ ] A `ioePackPicks` document appears after buying and after claiming.
- [ ] Delete, reinstall, restore: the **same** grades unlock.
- [ ] Restore offline: nothing is sold while picks are loading.
- [ ] Ask to Buy: picks apply after approval. Cancelled sheet: nothing unlocks later.
- [ ] Refund a pack: its grades lock. Offline launch keeps picked grades open.
- [ ] A pack buyer opening the installed v3.0 does **not** get grade 3.
- [ ] App Store Connect: privacy policy URL https://sites.google.com/view/luyenthiioe/home/policy
      (also linked on the paywall) and App Privacy label: Purchase History for
      App Functionality and Analytics, not linked to identity, no tracking. The policy page must say
      that purchase data goes to RevenueCat and Firestore.

## Multi-grade update (v3.0, grades 1, 2, 3)

Branch `multi-grade`. Grades 4 and 5 ship as "Sắp ra mắt" (no content yet), so they need no
products this release. Everything below needs a person: it touches App Store Connect, RevenueCat,
real devices or sandbox money. The code side is covered by the unit tests
(`xcodebuild … test -only-testing:"Thi Hoc Ky Tieng Anh Lop 3Tests"`, all must pass).

## 1. App Store Connect

- [ ] Create non-consumables `ioe1Premium` (exists) and `ioe2Premium` (price, Vietnamese name/description, review screenshot).
- [ ] Create non-consumable `ioe.allgrades.lifetime` (priced above the single-grade unlock).
- [ ] Create the "remaining grades" tiers as non-consumables: `ioe.allgrades.remaining4`,
      `ioe.allgrades.remaining3`, `ioe.allgrades.remaining2`. Each must cost less than that many
      single grades and more than one grade, e.g. 199k / 179k / 149k / 119k for 5 / 4 / 3 / 2 at 79k.
      Review note: "Price of unlocking all grades depends on how many grades the customer already owns."
      Don't mark them as promoted IAPs (a cheap tier must only be reachable from the app).
- [ ] Leave the existing grade 3 Premium product **unchanged** (ID, price, entitlement).
- [ ] Submit the new products together with the app version (first IAPs must ship with a build).

## 2. RevenueCat (project with key `appl_HbJB…`)

- [ ] Entitlement `ioe1Premium` → attach `ioe1Premium` (product) and `ioe.allgrades.lifetime`.
- [ ] Entitlement `ioe2Premium` → attach `ioe2Premium` (product) and `ioe.allgrades.lifetime`.
- [ ] Entitlement `1yearPermernant` (grade 3) → also attach `ioe.allgrades.lifetime`.
- [ ] Offering `grade1`: package `$rc_lifetime` = `ioe1Premium` (product), plus a **custom** package
      `allgrades` = `ioe.allgrades.lifetime`.
- [ ] Offering `grade2`: same shape with `ioe2Premium` (product).
- [ ] Later, when grades 4/5 get content: entitlements `ioe4Premium` / `ioe5Premium` (with
      `ioe.allgrades.lifetime` attached, or all-grades buyers miss them) and offerings `grade4` / `grade5`.
- [ ] Grade 3: either keep the current default offering, or create offering `grade3` (the app tries
      `grade3` first, then falls back to the current offering).
- [ ] If the all-grades option should appear on the grade 3 paywall, add a **custom** package
      `allgrades` to that offering. **Never** add it as `$rc_lifetime` to the current offering: v2.2
      installs buy `offerings.current.lifetime` and would sell it at the grade 3 price.
- [ ] Attach `ioe.allgrades.remaining4/3/2` to **every** grade entitlement (same as `ioe.allgrades.lifetime`).
- [ ] Offering `bundles` with custom packages `allgrades` = `ioe.allgrades.lifetime`,
      `allgrades4` / `allgrades3` / `allgrades2` = the tier products. The app shows the one matching
      the customer's locked-grade count (falls back to the grade's own offering for the same id).
      A missing tier just hides the bundle tile; it never falls back to a pricier tier.
- [ ] Do not rename or delete `1yearPermernant`.

## 3. Branding (owner's decision, before submitting)

- [ ] App icon and in-app `logo` asset still say "IOE 3".
- [ ] Display name `LuyệnThiIOELớp3`, App Store name, subtitle, keywords and screenshots still say lớp 3.
- [ ] App Review notes: explain the separate grade 1 app was folded into this one after the 4.3
      rejection (one app, a grade picker, per-grade unlocks), and give the parental-gate answer hint.

## 4. Upgrade test on a real device (most important)

Install the **current App Store v2.2**, use it, then install the new build over it (TestFlight).

- [ ] Before upgrading: finish or partly play a School test so a score exists, and use the free trial.
- [ ] After upgrading: no grade picker; lands on grade 3; scores, recent-score chart and the lock
      state are exactly as before.
- [ ] A grade 3 buyer (sandbox account that bought Premium on v2.2) is still unlocked after the
      upgrade, **including when launched offline** (airplane mode).
- [ ] Đổi lớp → Lớp 1 → back to Lớp 3: grade 3 scores are untouched and grade 1 has its own free trial.
- [ ] "Có gì mới?" notice appears once after the upgrade: a grade 3 buyer sees "Gói Premium bạn đã
      mua được giữ nguyên cho Lớp 3…", a non-buyer "Kết quả luyện Lớp 3… được giữ nguyên…".
      It never appears again, and never on a fresh install.

Simulated on 2026-10-29 by seeding v2.2's keys into a fresh install: the score card showed
1.500 / 1.200 / 2 attempts and the lock. Still needs the real App Store build → TestFlight path.

## 5. Purchases (sandbox, real device)

Use a **new sandbox tester per row**. A lifetime product stays owned; "buying" it again only
returns the old transaction, and clearing purchase history in App Store Connect isn't instant.
Check the `[IAP] purchase … products=[…]` log line: it lists everything the Apple ID owns.

| Account state | Buy | Expect |
|---|---|---|
| Nothing bought | Grade 1 on the Lớp 1 paywall | Lớp 1 unlocked, **Lớp 3 still locked** |
| Nothing bought | Grade 3 on the Lớp 3 paywall | Lớp 3 unlocked, Lớp 1 still locked |
| Nothing bought | All grades (either paywall) | Both unlocked |
| Has grade 3 (`ioe1year`) | Bundle on the Lớp 1 paywall | Tile reads "4 lớp còn lại", log `bundle=allgrades4`; everything unlocked |
| Has grade 1 | Bundle on the Lớp 3 paywall | "4 lớp còn lại", scope ends "Bạn đã có Lớp 1."; everything unlocked |
| Has grades 1, 2, 3, 4 | Lớp 5 paywall | Only the single-grade tile |
| Bought Lớp 1 on device A | Open the Lớp 1 paywall on device B (same Apple ID, after Restore or login) | "Bạn đã mua rồi!" card, no price shown |

- [ ] After each purchase: thank-you card names the grade bought; "Xem các lớp khác" opens the
      picker, whose badges show ✓ Đã mở khóa only on what was bought.
- [ ] Paywall "Tiết kiệm X%" badge matches the real prices (all-grades vs. playable grades × single price).
- [ ] Ask to Buy (child account): pending message appears, unlock happens after the parent approves.
- [ ] Cancel at the Apple sheet: paywall stays, no error alert.

## 6. Restore Purchases

- [ ] Delete app, reinstall, Restore on the Lớp 3 paywall with a grade 3 buyer → unlocks Lớp 3.
- [ ] Restore on the Lớp 3 paywall with a grade 1-only buyer → message
      "Đã khôi phục gói Lớp 1. Gói này chưa bao gồm Lớp 3." and Lớp 1 is unlocked.
- [ ] Restore with an all-grades buyer → both unlocked.
- [ ] Restore with a fresh account → "Không tìm thấy giao dịch nào…".

## 7. New user and offline

- [ ] Fresh install: grade picker appears with no ✕; both grades selectable.
- [ ] Fresh install in airplane mode: pick Lớp 1, then Lớp 3; both load from the bundled JSON.
- [ ] iPad, both orientations: picker, Đổi lớp button and paywall layout.

## 8. Next release (cleanup)

- [ ] Bump `StorageMigration.currentVersion` to 2 and delete the legacy keys `test_scores`,
      `free_trial_used_slots`, `selectedPractice` once this release has been stable (keep `isSubscribed`
      only if rollback to v2.2 is still a concern).
