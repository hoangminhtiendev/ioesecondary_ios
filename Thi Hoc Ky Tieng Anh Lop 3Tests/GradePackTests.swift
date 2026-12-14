//
//  GradePackTests.swift
//  Thi Hoc Ky Tieng Anh Lop 3Tests
//
//  Pack products, picks, the online backup, prices and what packs unlock.
//

import Foundation
import Testing
@testable import IOE

/// In-memory stand-in for Firestore.
private final class FakeBackup: PickBackingUp, @unchecked Sendable {
    var isConfigured = true
    var isReachable = true
    var documents: [String: [String]] = [:]
    private(set) var saves: [(transactionID: String, packID: String, grades: [String])] = []

    func load(transactionID: String) async -> [String]? {
        isReachable ? documents[transactionID] ?? [] : nil
    }

    func save(transactionID: String, packID: String, grades: [String]) async -> Bool {
        guard isReachable else { return false }
        documents[transactionID] = grades
        saves.append((transactionID, packID, grades))
        return true
    }
}

private func makeDefaults() -> UserDefaults {
    let suite = "GradePackTests-\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: suite)!
    defaults.removePersistentDomain(forName: suite)
    return defaults
}

struct GradePackTests {
    /// The four products created in App Store Connect.
    @Test func thereAreFourPackProducts() {
        #expect(GradePack.allIDs.map(GradePack.productID(for:))
                == ["ioe.pack_2", "ioe.pack_2_b", "ioe.pack_3", "ioe.pack_4"])
        #expect(GradePack.size(of: "pack_2_b") == 2)
        #expect(GradePack.size(of: "pack_4") == 4)
        #expect(GradePack.size(of: "pack_5") == 0)
        #expect(GradePack.packID(ofProduct: "ioe.pack_2_b") == "pack_2_b")
        #expect(GradePack.packID(ofProduct: "pack_2") == nil)
        #expect(GradePack.packID(ofProduct: "ioe.allgrades.lifetime") == nil)
    }

    @Test func theNextCopyIsTheFirstOneNotOwned() {
        #expect(GradePack.nextID(size: 2, owned: []) == "pack_2")
        #expect(GradePack.nextID(size: 2, owned: ["pack_2"]) == "pack_2_b")
        #expect(GradePack.nextID(size: 3, owned: ["pack_3"]) == nil)
        #expect(GradePack.nextID(size: 1, owned: []) == nil)
    }

    @Test func serverPicksComeFirstAndStopAtThePackSize() {
        #expect(GradePack.merge(server: ["a", "b"], local: ["c", "a", "d"], size: 3) == ["a", "b", "c"])
    }

    @Test func tickingPastTheFreeSlotsDropsTheOldest() {
        #expect(PaywallSelection.toggle(3, in: [1, 2], limit: 2) == [2, 3])
        #expect(PaywallSelection.toggle(2, in: [1, 2], limit: 2) == [1])
        #expect(PaywallSelection.toggle(3, in: [1, 2], limit: nil) == [1, 2, 3])
    }

    @Test func backupDocumentNameIsTheSHA256OfTheTransaction() {
        #expect(PickBackup.documentName(for: "abc")
                == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")
    }

    @Test func backupBodyMatchesTheFirestoreRules() throws {
        let body = try #require(PickBackup.body(packID: "pack_2", grades: ["grade1", "grade3"]))
        let text = String(decoding: body, as: UTF8.self)
        #expect(text.contains(#""product":{"stringValue":"pack_2"}"#))
        #expect(text.contains(#""grades":{"arrayValue""#))
        #expect(PickBackup.grades(from: body) == ["grade1", "grade3"])
        #expect(PickBackup.collection == "ioePackPicks")
    }
}

/// The 159.000 ₫ ladder of GRADE_PACKS_PLAN.md.
struct PriceCatalogTests {
    private let catalog = PriceCatalog(
        singles: Dictionary(uniqueKeysWithValues: Grade.allCases.map { ($0, Decimal(159_000)) }),
        packs: ["pack_2": 289_000, "pack_2_b": 289_000, "pack_3": 399_000, "pack_4": 499_000],
        allGrades: 599_000)

    @Test func theCountDecidesTheProduct() {
        #expect(PriceCatalog.item(for: [], ownedPacks: []) == nil)
        #expect(PriceCatalog.item(for: [.g4], ownedPacks: []) == .single(.g4))
        #expect(PriceCatalog.item(for: [.g1, .g4], ownedPacks: []) == .pack("pack_2"))
        #expect(PriceCatalog.item(for: [.g1, .g4], ownedPacks: ["pack_2"]) == .pack("pack_2_b"))
        #expect(PriceCatalog.item(for: Grade.allCases, ownedPacks: []) == .allGrades)
    }

    @Test(arguments: [(1, 159_000, 0), (2, 289_000, 9), (3, 399_000, 16), (4, 499_000, 21), (5, 599_000, 24)])
    func savingsRoundDown(count: Int, total: Int, percent: Int) throws {
        let quote = try #require(catalog.quote(for: Array(Grade.allCases.prefix(count)), ownedPacks: []))
        #expect(quote.total == Decimal(total))
        #expect(quote.savingsPercent == percent)
        #expect(quote.list == (count > 1 ? Decimal(159_000 * count) : nil))
    }

    @Test func upsellIsThePriceOfOneMoreGrade() {
        let others = Grade.allCases
        #expect(catalog.nextStep(after: [.g1], others: others, ownedPacks: []) == 130_000)
        #expect(catalog.nextStep(after: [.g1, .g2, .g3, .g4], others: others, ownedPacks: []) == 100_000)
        #expect(catalog.nextStep(after: others, others: others, ownedPacks: []) == nil)
        // Nothing else left to tick.
        #expect(catalog.nextStep(after: [.g5], others: [.g5], ownedPacks: []) == nil)
    }

    @Test func aProductThatIsNotOnSaleHasNoQuote() {
        var partial = catalog
        partial.packs = [:]
        #expect(partial.quote(for: [.g1, .g2], ownedPacks: []) == nil)
        #expect(partial.nextStep(after: [.g1], others: Grade.allCases, ownedPacks: []) == nil)
    }
}

@MainActor
struct PackSelectionStoreTests {
    private let grades: [Grade] = [.g1, .g2, .g5]
    private let keys = ["grade1", "grade2", "grade5"]

    @Test func pendingPicksApplyWhenThePurchaseShowsUp() async {
        let backup = FakeBackup()
        let defaults = makeDefaults()
        PackSelectionStore(defaults: defaults, backup: backup).setPending(packID: "pack_3", grades: grades)

        // Approved later (Ask to Buy), after a relaunch.
        let store = PackSelectionStore(defaults: defaults, backup: backup)
        store.update(orders: ["pack_3": "tx1"])
        await store.sync()

        #expect(store.unlockedGrades == Set(grades))
        #expect(store.pending == nil)
        #expect(store.freeSlots == 0)
        #expect(backup.documents["tx1"] == keys)
        #expect(backup.saves.first?.packID == "pack_3")
    }

    @Test func aReinstallGetsTheSameGradesBack() async {
        let backup = FakeBackup()
        backup.documents["tx1"] = keys
        let store = PackSelectionStore(defaults: makeDefaults(), backup: backup)
        store.update(orders: ["pack_3": "tx1"])
        await store.sync()

        #expect(store.unlockedGrades == Set(grades))
        #expect(backup.saves.isEmpty)
    }

    @Test func nothingIsFreeUntilTheServerHasAnswered() async {
        let backup = FakeBackup()
        backup.isReachable = false
        let store = PackSelectionStore(defaults: makeDefaults(), backup: backup)
        store.update(orders: ["pack_3": "tx1"])
        await store.sync()
        #expect(store.isRestoringPicks)
        #expect(store.freeSlots == 0)

        backup.isReachable = true
        await store.sync()
        #expect(!store.isRestoringPicks)
        #expect(store.freeSlots == 3)
    }

    @Test func claimingSpendsSlotsAcrossPacks() async {
        let store = PackSelectionStore(defaults: makeDefaults(), backup: FakeBackup())
        store.update(orders: ["pack_2": "tx1", "pack_2_b": "tx2"])
        await store.sync()
        #expect(store.freeSlots == 4)

        store.claim(grades)
        await store.sync()
        #expect(store.unlockedGrades == Set(grades))
        #expect(store.freeSlots == 1)
    }

    @Test func aRefundedPackLocksItsGrades() async {
        let store = PackSelectionStore(defaults: makeDefaults(), backup: FakeBackup())
        store.setPending(packID: "pack_3", grades: grades)
        store.update(orders: ["pack_3": "tx1"])
        await store.sync()
        store.update(orders: [:])
        #expect(store.unlockedGrades.isEmpty)
        #expect(store.freeSlots == 0)
    }

    @Test func withoutABackupPicksStayOnTheDevice() {
        let backup = FakeBackup()
        backup.isConfigured = false
        let store = PackSelectionStore(defaults: makeDefaults(), backup: backup)
        store.update(orders: ["pack_2": "tx1"])
        #expect(!store.isRestoringPicks)
        #expect(store.freeSlots == 2)
    }
}

/// Packs and entitlements adding up in `EntitlementStore`.
@MainActor
struct PackAccessTests {
    private func makeStore(_ defaults: UserDefaults) -> EntitlementStore {
        EntitlementStore(defaults: defaults, backup: FakeBackup(), readPackOrders: { [:] })
    }

    private func buy(_ grades: [Grade], on store: EntitlementStore) async {
        store.packs.setPending(packID: "pack_2", grades: grades)
        store.packs.update(orders: ["pack_2": "tx1"])
        await store.packs.sync()
    }

    @Test func pickedGradesAddToEntitlementGrades() async {
        let defaults = makeDefaults()
        let store = makeStore(defaults)
        store.update(activeEntitlements: ["ioe5Premium": "ioe5Premium"])
        await buy([.g1, .g2], on: store)
        #expect(store.unlockedGrades == [.g1, .g2, .g5])

        // A fresh answer from RevenueCat, which knows nothing about packs, keeps them.
        store.update(activeEntitlements: ["ioe5Premium": "ioe5Premium"])
        #expect(store.unlockedGrades == [.g1, .g2, .g5])
        // And so does an offline relaunch.
        #expect(makeStore(defaults).unlockedGrades == [.g1, .g2, .g5])
    }

    @Test func aRefundedPackLocksOnlyItsOwnGrades() async {
        let defaults = makeDefaults()
        let store = makeStore(defaults)
        store.update(activeEntitlements: ["ioe5Premium": "ioe5Premium"])
        await buy([.g1, .g2], on: store)
        store.packs.update(orders: [:])
        #expect(store.unlockedGrades == [.g5])
        #expect(makeStore(defaults).unlockedGrades == [.g5])
    }

    /// The rule that keeps old versions safe must hold here too.
    @Test func aPackNeverUnlocksGradeThreeByItself() async {
        let store = makeStore(makeDefaults())
        await buy([.g1, .g2], on: store)
        #expect(!store.isUnlocked(.g3))
        // Even if someone attaches the pack product to an entitlement in the dashboard.
        store.update(activeEntitlements: ["pack_2": "ioe.pack_2", "1yearPermernant": "ioe.pack_2"])
        #expect(store.unlockedGrades == [.g1, .g2])
    }

    @Test func gradeThreePickedInAPackSetsTheLegacyFlag() async {
        let defaults = makeDefaults()
        let store = makeStore(defaults)
        await buy([.g3, .g4], on: store)
        #expect(defaults.bool(forKey: EntitlementStore.legacySubscribedKey))
    }

    @Test func refreshingPacksAppliesWhatStoreKitOwns() async {
        let backup = FakeBackup()
        backup.documents["tx9"] = ["grade2", "grade4"]
        let store = EntitlementStore(defaults: makeDefaults(), backup: backup, readPackOrders: { ["pack_2": "tx9"] })
        await store.refreshPacks()
        await store.packs.sync()
        #expect(store.unlockedGrades == [.g2, .g4])
    }
}
