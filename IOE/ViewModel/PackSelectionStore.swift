//
//  PackSelectionStore.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Which grades the parent picked for their packs, as grade keys ("grade3") per StoreKit
//  transaction. Kept on the device and backed up through `PickBackingUp`.
//

import Foundation

@MainActor
final class PackSelectionStore {
    private enum Key {
        static let orders = "pack_orders"
        static let picks = "pack_picks"
        static let synced = "pack_synced"
        static let pendingPack = "pack_pending_id"
        static let pendingGrades = "pack_pending_grades"
    }

    private let defaults: UserDefaults
    private let backup: PickBackingUp

    /// Owned packs: pack id → original transaction id.
    private(set) var orders: [String: String]
    /// Transaction id → picked grades, in order.
    private(set) var picks: [String: [String]]
    /// Transaction id → what the server last held.
    private(set) var synced: [String: [String]]

    /// Called after `orders`, `picks` or `synced` change.
    var onChange: () -> Void = {}

    /// Transactions already compared with the server since the app started.
    private var refreshed = Set<String>()
    private var syncTask: Task<Void, Never>?

    init(defaults: UserDefaults = .standard, backup: PickBackingUp) {
        self.defaults = defaults
        self.backup = backup
        orders = defaults.dictionary(forKey: Key.orders) as? [String: String] ?? [:]
        picks = defaults.dictionary(forKey: Key.picks) as? [String: [String]] ?? [:]
        synced = defaults.dictionary(forKey: Key.synced) as? [String: [String]] ?? [:]
    }

    // MARK: - Queries

    var ownedPackIDs: Set<String> { Set(orders.keys) }

    /// Grades the owned packs pay for. A refunded pack drops out, so they lock again.
    var unlockedGrades: Set<Grade> {
        Set(orders.flatMap { pack, order in
            (picks[order] ?? []).prefix(GradePack.size(of: pack)).compactMap(GradePack.grade(forKey:))
        })
    }

    /// A purchase whose picks may exist online but haven't been fetched yet (reinstall, offline).
    private func isWaiting(_ order: String) -> Bool {
        backup.isConfigured && picks[order] == nil && synced[order] == nil
    }

    /// While true, nothing is sold, so a parent can't pay twice.
    var isRestoringPicks: Bool { orders.values.contains(where: isWaiting) }

    /// Paid-for slots with nothing picked. Waiting purchases don't count until the server answered.
    var freeSlots: Int {
        orders.reduce(0) { total, entry in
            isWaiting(entry.value)
                ? total
                : total + max(GradePack.size(of: entry.key) - (picks[entry.value]?.count ?? 0), 0)
        }
    }

    var pending: (packID: String, grades: [String])? {
        guard let pack = defaults.string(forKey: Key.pendingPack) else { return nil }
        return (pack, defaults.stringArray(forKey: Key.pendingGrades) ?? [])
    }

    // MARK: - Changes

    /// Call with every fresh StoreKit answer.
    func update(orders newOrders: [String: String]) {
        if newOrders != orders {
            orders = newOrders
            defaults.set(newOrders, forKey: Key.orders)
            onChange()
        }
        commitPending()
        Task { await sync() }
    }

    /// Remembers the picks BEFORE the payment sheet opens, so a payment approved later
    /// (Ask to Buy, or after the app was killed) still unlocks what the parent ticked.
    func setPending(packID: String, grades: [Grade]) {
        defaults.set(packID, forKey: Key.pendingPack)
        defaults.set(grades.map(GradePack.key(for:)), forKey: Key.pendingGrades)
    }

    func clearPending() {
        defaults.removeObject(forKey: Key.pendingPack)
        defaults.removeObject(forKey: Key.pendingGrades)
    }

    private func commitPending() {
        guard let pending, let order = orders[pending.packID] else { return }
        savePicks(GradePack.merge(server: picks[order] ?? [], local: pending.grades,
                                  size: GradePack.size(of: pending.packID)),
                  for: order)
        clearPending()
    }

    /// Spends free slots on `grades` without a payment.
    func claim(_ grades: [Grade]) {
        var left = grades.filter { !unlockedGrades.contains($0) }.map(GradePack.key(for:))
        for (pack, order) in orders.sorted(by: { $0.key < $1.key }) where !isWaiting(order) {
            let have = picks[order] ?? []
            let added = Array(left.prefix(max(GradePack.size(of: pack) - have.count, 0)))
            if !added.isEmpty { savePicks(have + added, for: order) }
            left.removeFirst(added.count)
        }
        Task { await sync() }
    }

    /// Brings the device and the server in line for every owned pack. Safe to call often;
    /// overlapping calls run one after another.
    func sync() async {
        let previous = syncTask
        let task = Task {
            await previous?.value
            await performSync()
        }
        syncTask = task
        await task.value
    }

    private func performSync() async {
        guard backup.isConfigured else { return }
        for (pack, order) in orders {
            let size = GradePack.size(of: pack)
            let local = picks[order] ?? []
            if synced[order] == local, refreshed.contains(order) || local.count >= size { continue }
            guard let remote = await backup.load(transactionID: order) else { continue }
            // Re-read the picks: the parent may have claimed while we were waiting.
            let merged = GradePack.merge(server: remote, local: picks[order] ?? [], size: size)
            savePicks(merged, for: order)
            var onServer = true
            if merged != remote {
                onServer = await backup.save(transactionID: order, packID: pack, grades: merged)
            }
            synced[order] = onServer ? merged : remote
            defaults.set(synced, forKey: Key.synced)
            if onServer { refreshed.insert(order) }
            onChange()
        }
    }

    private func savePicks(_ grades: [String], for order: String) {
        guard picks[order] != grades else { return }
        picks[order] = grades
        defaults.set(picks, forKey: Key.picks)
        onChange()
    }
}
