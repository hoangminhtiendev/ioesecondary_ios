//
//  EntitlementStore.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Created by Hoang Minh Tien on 29/10/26.
//

import Foundation
import RevenueCat
import StoreKit

/// Which grades this customer has unlocked, remembered in UserDefaults so an offline launch
/// doesn't lock a paid grade. Two sources add up:
/// - RevenueCat entitlements: single grades and all grades (`GradeAccess`).
/// - Grade packs: owned packs are read from StoreKit and the grades picked for them come from
///   `packs`. Pack products have **no** entitlement, on purpose: v2.2 and v3.0 would unlock
///   grade 3 on one.
@MainActor
final class EntitlementStore: ObservableObject {
    static let unlockedGradesKey = "unlockedGrades"
    /// The part of `unlockedGrades` that entitlements granted, kept apart so a refunded pack
    /// can lock its grades again.
    static let entitlementGradesKey = "entitlementGrades"
    /// v2.2's global unlock flag. Still written (= grade 3 unlocked) so a rollback to
    /// v2.2 keeps working and `TopicSlideView`'s `@AppStorage` still reads it.
    static let legacySubscribedKey = "isSubscribed"

    @Published private(set) var unlockedGrades: Set<Grade>

    /// Grade packs and which grades they were spent on. Changes there are re-published here.
    let packs: PackSelectionStore

    private var entitlementGrades: Set<Grade>
    private let defaults: UserDefaults
    private let readPackOrders: () async -> [String: String]
    private var packRefresh: Task<Void, Never>?

    init(defaults: UserDefaults = .standard,
         backup: PickBackingUp? = nil,
         readPackOrders: @escaping () async -> [String: String] = EntitlementStore.storeKitPackOrders) {
        self.defaults = defaults
        self.readPackOrders = readPackOrders
        packs = PackSelectionStore(defaults: defaults, backup: backup ?? PickBackup.fromBundle())

        func grades(_ key: String) -> Set<Grade>? {
            (defaults.array(forKey: key) as? [Int]).map { Set($0.compactMap(Grade.init(rawValue:))) }
        }
        // Before packs, `unlockedGrades` held entitlement grades only. Before that (first
        // launch after v2.2), trust its last known unlock until RevenueCat answers.
        entitlementGrades = grades(Self.entitlementGradesKey)
            ?? grades(Self.unlockedGradesKey)
            ?? (defaults.bool(forKey: Self.legacySubscribedKey) ? [.legacy] : [])
        unlockedGrades = entitlementGrades.union(packs.unlockedGrades)

        packs.onChange = { [weak self] in
            self?.objectWillChange.send()
            self?.publish()
        }
    }

    func isUnlocked(_ grade: Grade) -> Bool {
        unlockedGrades.contains(grade)
    }

    func update(activeEntitlements: Set<String>) {
        update(activeEntitlements: Dictionary(uniqueKeysWithValues: activeEntitlements.map { ($0, "") }))
    }

    /// `[entitlement id: product id]`, see `GradeAccess.isUnlocked`.
    func update(activeEntitlements: [String: String]) {
        // A pack product attached to an entitlement by mistake must not unlock anything by it.
        let counted = activeEntitlements.filter { GradePack.packID(ofProduct: $0.value) == nil }
        if counted.count != activeEntitlements.count {
            print("⚠️ A pack product has an entitlement in RevenueCat. Detach it: older app versions unlock grade 3 on it.")
        }
        entitlementGrades = GradeAccess.unlockedGrades(activeEntitlements: counted)
        publish()
    }

    func update(from info: CustomerInfo) {
        let active = GradeAccess.activeEntitlements(info)
        update(activeEntitlements: active)
        // entitlement<-product pairs: shows a product attached to the wrong entitlement.
        let pairs = active.map { "\($0.key)<-\($0.value)" }.sorted()
        print("[IAP] active=\(pairs) -> unlocked=\(unlockedGrades.map(\.displayName).sorted())")
    }

    private func publish() {
        let all = entitlementGrades.union(packs.unlockedGrades)
        if all != unlockedGrades { unlockedGrades = all }
        defaults.set(entitlementGrades.map(\.rawValue).sorted(), forKey: Self.entitlementGradesKey)
        defaults.set(all.map(\.rawValue).sorted(), forKey: Self.unlockedGradesKey)
        defaults.set(all.contains(.legacy), forKey: Self.legacySubscribedKey)
    }

    /// Pack id → original transaction id for every pack this Apple ID owns. The original id
    /// stays the same after a reinstall and restore. Refunded purchases are not listed.
    nonisolated static func storeKitPackOrders() async -> [String: String] {
        var orders: [String: String] = [:]
        for await result in StoreKit.Transaction.currentEntitlements {
            guard case .verified(let transaction) = result, transaction.revocationDate == nil,
                  let packID = GradePack.packID(ofProduct: transaction.productID) else { continue }
            orders[packID] = String(transaction.originalID)
        }
        return orders
    }

    /// Re-reads the owned packs. Works offline. Calls run one after another, so when this
    /// returns the answer it read has been applied.
    func refreshPacks() async {
        let previous = packRefresh
        let task = Task {
            await previous?.value
            let orders = await readPackOrders()
            print("[IAP] packs owned \(orders.keys.sorted())")
            packs.update(orders: orders)
        }
        packRefresh = task
        await task.value
    }

    /// Purchases approved or refunded while the app runs (Ask to Buy, another device).
    func observeTransactions() async {
        for await _ in StoreKit.Transaction.updates {
            await refreshPacks()
        }
    }

    /// Sends every purchase this Apple ID owns to RevenueCat, then publishes the result.
    /// Needed before pricing anything: after a reinstall (or on another device) RevenueCat
    /// starts a new anonymous user who owns nothing until the purchases are synced, so a
    /// plain server fetch says "nothing bought" and the paywall would sell grades again.
    /// Silent with StoreKit 2 (the SDK default): no Apple ID prompt.
    func syncWithAppStore() async {
        var owned: [String] = []
        for await case .verified(let transaction) in StoreKit.Transaction.currentEntitlements {
            owned.append(transaction.productID)
        }
        print("[IAP] App Store owns \(owned.sorted())")
        do {
            update(from: try await Purchases.shared.syncPurchases())
        } catch {
            print("[IAP] syncPurchases error: \(error)")
            await refresh(fetchPolicy: .fetchCurrent)
        }
        await refreshPacks()
        await packs.sync()
    }

    /// `.fetchCurrent` asks RevenueCat's servers instead of the SDK cache (the paywall uses it:
    /// a purchase made on another device must show up there). On failure, e.g. offline, the
    /// last known unlocks stay.
    func refresh(fetchPolicy: CacheFetchPolicy = .default) async {
        await refreshPacks()
        do {
            update(from: try await Purchases.shared.customerInfo(fetchPolicy: fetchPolicy))
        } catch {
            print("[IAP] customerInfo error: \(error)")
        }
    }
}
