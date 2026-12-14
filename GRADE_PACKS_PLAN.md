# Grade packs plan (decided and coded 2026-11-29; not yet verified with real purchases)

Parents tick any grades. The price depends only on how many. Mechanism = `hocky2lop3` packs, with
grades (5) instead of semesters (10).

## 1. Products

| Ticked | Product | New? | Unlocks via |
|---|---|---|---|
| 1 | the grade's current product (offering `grade<N>`, grade 3 falls back to `current`) | no | entitlement, as today |
| 2 | `ioe.pack_2`, then `ioe.pack_2_b` | yes | picks |
| 3 | `ioe.pack_3` | yes | picks |
| 4 | `ioe.pack_4` | yes | picks |
| 5 | `ioe.allgrades.lifetime` | no | entitlements, as today |

All non-consumable. The `ioe.` prefix avoids clashing with the semester app's `pack_N` ids.
In code and in the backup the pack id is the unprefixed `pack_2`, `pack_2_b`, …

## 2. The one change from hocky2: packs get NO RevenueCat entitlement

Installed versions would unlock grade 3 for free if a pack had one:
- v2.2 unlocks on *any* active entitlement.
- v3.0 `GradeAccess` unlocks grade 3 on any entitlement that is not another grade's.

So owned packs are read from StoreKit: `Transaction.currentEntitlements`, filtered to the pack
product ids, keyed by `originalID`. Refunded (revoked) transactions drop out by themselves.
RevenueCat still makes the purchase and records the revenue.

**Never attach a pack product to any entitlement.**

## 3. Code

New (port from `~/Desktop/Thi Hoc Ky Tieng Anh Lop 3/`, working tree, which has uncommitted
invalid-receipt handling):

| IOE file | From | Changes |
|---|---|---|
| `GradePack.swift` | `Domain/UseCases/Purchases/SemesterPack.swift` | sizes 2...4, copies 5 / size, `ioe.` prefix |
| `PackSelectionStore.swift` | `Data/Purchases/` | grade ids `grade1`…`grade5` |
| `PickBackup.swift` | `Data/Purchases/` | collection `ioePackPicks`, field `grades` |
| `GradePackTests.swift` | `…Tests/Data/SemesterPackTests.swift` | add: a pack never unlocks grade 3 by itself |

Changed:
- `EntitlementStore`: published `unlockedGrades` = entitlement grades ∪ picked grades. An
  entitlement update must not wipe picked grades. Orders and picks are persisted for offline launches.
- `PaywallStore`: multi-select, next unowned pack copy, claim mode for free slots.
- `IOEPaywallView`: five grade cells replace the two tiles; `PaywallCopy` updated.
- `project.pbxproj`: `IOE/` is a classic group, add each new file by hand.

Screens that read `EntitlementStore` (picker badges, level screens) need no change.

Purchase rules:
- Confirm before buying or claiming a pack ("Sau khi mở khóa sẽ không đổi được.").
- Save pending picks before the payment sheet.
- Success only if every ticked grade is unlocked.
- Cancelled: clear pending. Ask to Buy, network, invalid receipt: keep pending.
- Already purchased: restore, no second charge.
- While picks are still loading from the server, sell nothing.
- Restore waits for the pick sync before reporting.

Paywall: current grade pre-ticked, "Chọn tất cả", cells ticked / free / "Đã mở" / "Sắp có", total,
struck-through list price (sum of the ticked grades' single prices), per-grade price, saving rounded
down, "Thêm 1 lớp nữa chỉ +X", buy button visible without scrolling on a small iPhone, Terms plus a
privacy policy link. Parental gate unchanged.

The `remaining4/3/2` tiers are no longer shown. Keep them in the stores for installed versions.

## 4. Backup (Firestore)

- Same Firebase project as the semester app (`tienganhtieuhoc-2d8fe`), new collection `ioePackPicks`,
  document = SHA-256 of the original transaction id.
- Add rules to `~/Downloads/GitHub/hocky2lop3_android/firebase/firestore.rules` **beside** the
  `packPicks` block. Publishing replaces the whole rules file, so never publish an IOE-only file.
- Rules: `product` matches `^pack_(2(_b)?|3|4)$`; `grades` is a unique subset of `grade1`…`grade5`,
  no longer than the pack size; add only, never swap; no list or delete.
- Config in the git-ignored `IOE/Config/PickBackup.plist` (copy `PickBackup.example.plist`).
  Without it picks stay on the device, so check it is in the release build.

Block to publish, inside `match /databases/{database}/documents`:

```
match /ioePackPicks/{purchase} {
  function valid() {
    let data = request.resource.data;
    return data.keys().hasOnly(['product', 'grades'])
      && data.product is string
      && data.product.matches('^pack_(2(_b)?|3|4)$')
      && data.grades is list
      && data.grades.size() <= int(data.product.split('_')[1])
      && data.grades.toSet().size() == data.grades.size()
      && data.grades.hasOnly(['grade1', 'grade2', 'grade3', 'grade4', 'grade5']);
  }

  allow get: if true;
  allow create: if valid();
  allow update: if valid()
    && request.resource.data.product == resource.data.product
    && request.resource.data.grades.hasAll(resource.data.grades);
  allow list, delete: if false;
}
```

## 5. Your setup

1. App Store Connect: 4 non-consumables, Family Sharing off, review screenshot, submit with the build.
2. RevenueCat: import the 4 products, **no entitlements**; offering `packs` with 4 custom packages.
   Leave `current`, `grade<N>` and `bundles` alone.
   **Done (seen in screenshots, 2026-11-29):** products imported with no entitlements; offering
   `packs` exists. Its package identifiers are the full `ioe.pack_*` names, so the app must find a
   pack's package by its **store product id**, not by the package identifier.
3. Check grades 4 and 5 have single products, entitlements and offerings (the release checklist
   postponed them).
4. App Privacy label: Purchase History for App Functionality and Analytics, not linked, no tracking.
   The privacy policy must say purchase data goes to RevenueCat and Firestore.

## 6. Prices (proposed 2026-11-29, single grade = 159.000 ₫)

| Grades | Price | Per grade | This step adds | Saving shown (rounded down) |
|---|---|---|---|---|
| 1 | 159.000 | 159.000 | 159.000 | none |
| 2 | 289.000 | 144.500 | 130.000 | 9% |
| 3 | 399.000 | 133.000 | 110.000 | 16% |
| 4 | 499.000 | 124.750 | 100.000 | 21% |
| 5 | 599.000 | 119.800 | 100.000 | 24% |

Rules: the single grade is the anchor; the discount grows with the commitment; every extra grade
adds at least 100.000; one big pack is cheaper than two small ones with the same total.
Buying in stages costs more (2 + 2 = 578.000 against 4 = 499.000).

| Product | Price |
|---|---|
| Each single grade, grade 3's included | 159.000 |
| `ioe.pack_2`, `ioe.pack_2_b`, `ioe.allgrades.remaining2` | 289.000 |
| `ioe.pack_3`, `ioe.allgrades.remaining3` | 399.000 |
| `ioe.pack_4`, `ioe.allgrades.remaining4` | 499.000 |
| `ioe.allgrades.lifetime` | 599.000 |

- The `remaining` tiers are matched so installed v3.0 apps show the same ladder.
- A price change on an existing product reaches installed apps too. Schedule it for the release day.
- This replaces the earlier rule "leave grade 3's price unchanged". Id and entitlement stay as they are.
- Not checked: whether Apple's VND price list has these exact amounts. If one is missing, take the
  nearest lower point and keep the order rising.
- The app shows store prices only, so no price goes into the code.

## 7. Order of work

1. Commit the current uncommitted work.
2. Pure rules, stores, backup, tests.
3. Paywall model, then UI.
4. StoreKit configuration file for local testing.
5. Sandbox / TestFlight on a real device.

## 8. Must verify on a device (hocky2 never verified packs, purchases or restore)

- [ ] Buy a pack with no entitlement: it appears in `Transaction.currentEntitlements`.
- [ ] Delete, reinstall, restore: same `originalID`, same grades.
- [ ] Buy 2 grades twice: the second uses `ioe.pack_2_b`.
- [ ] Ask to Buy approval applies the pending picks.
- [ ] Refund locks the pack's grades.
- [ ] Offline launch keeps picked grades unlocked.
- [ ] A pack buyer on installed v3.0 does **not** get grade 3.
