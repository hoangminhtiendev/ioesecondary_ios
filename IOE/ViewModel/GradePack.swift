//
//  GradePack.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  A pack only says HOW MANY grades were paid for. These are the rules around that: which
//  pack products exist, which one to sell next, how picks merge and what the ticks cost.
//  Pure values, so they're unit-tested without StoreKit or RevenueCat.
//

import Foundation

enum GradePack {
    /// Pack sizes sold. One grade uses that grade's own product, all five use
    /// `ioe.allgrades.lifetime`.
    static let sizes = 2...4

    /// RevenueCat offering holding the pack packages. Packages are matched by their store
    /// product id, whatever the package identifier is.
    static let offeringID = "packs"

    /// App Store product ids are `ioe.pack_2`; the app and the backup say `pack_2`.
    static let productPrefix = "ioe."

    /// A non-consumable can be bought only once per Apple ID, so each size has as many copies
    /// as could ever be needed for five grades: `pack_2`, `pack_2_b`, `pack_3`, `pack_4`.
    static func ids(size: Int) -> [String] {
        guard sizes.contains(size) else { return [] }
        return (0..<(Grade.allCases.count / size)).map { $0 == 0 ? "pack_\(size)" : "pack_\(size)_b" }
    }

    static let allIDs: [String] = sizes.flatMap { ids(size: $0) }

    /// `pack_2_b` pays for 2 grades. Zero for anything that isn't a pack id.
    static func size(of packID: String) -> Int {
        sizes.first { ids(size: $0).contains(packID) } ?? 0
    }

    static func productID(for packID: String) -> String {
        productPrefix + packID
    }

    /// `ioe.pack_3` → `pack_3`; `nil` for any product that isn't a pack.
    static func packID(ofProduct productID: String) -> String? {
        allIDs.first { self.productID(for: $0) == productID }
    }

    /// The first copy of this size not bought yet.
    static func nextID(size: Int, owned: Set<String>) -> String? {
        ids(size: size).first { !owned.contains($0) }
    }

    /// Server picks come first and are never dropped; local ones are added up to the pack size.
    static func merge(server: [String], local: [String], size: Int) -> [String] {
        var seen = Set<String>()
        return Array((server + local).filter { seen.insert($0).inserted }.prefix(max(size, 0)))
    }

    /// How a grade is written in picks and in the backup: `grade3`.
    static func key(for grade: Grade) -> String {
        "grade\(grade.number)"
    }

    static func grade(forKey key: String) -> Grade? {
        Grade.allCases.first { self.key(for: $0) == key }
    }
}

/// The parent's ticks in the paywall.
enum PaywallSelection {
    /// Ticks or unticks `item`. With a `limit` (claiming paid slots), ticking past it drops
    /// the oldest tick.
    static func toggle<T: Equatable>(_ item: T, in ticked: [T], limit: Int?) -> [T] {
        if ticked.contains(item) { return ticked.filter { $0 != item } }
        if let limit, ticked.count >= limit {
            return Array(ticked.dropFirst(ticked.count - limit + 1)) + [item]
        }
        return ticked + [item]
    }

    /// Whole percent saved against `list` (buying one by one), rounded down.
    static func savingsPercent(list: Decimal, total: Decimal) -> Int {
        guard list > 0, total < list else { return 0 }
        let percent = (list - total) * 100 / list
        return Int(NSDecimalNumber(decimal: percent).doubleValue.rounded(.down))
    }
}

/// Store prices of everything the paywall can sell, and what a set of ticks costs.
struct PriceCatalog: Equatable {
    /// Each grade's own product.
    var singles: [Grade: Decimal] = [:]
    /// Pack id → price.
    var packs: [String: Decimal] = [:]
    /// `ioe.allgrades.lifetime`.
    var allGrades: Decimal?

    /// What one purchase of `count` grades would be made of.
    enum Item: Equatable {
        case single(Grade)
        case pack(String)
        case allGrades
    }

    /// The product that sells exactly these grades; `nil` when there is none.
    static func item(for grades: [Grade], ownedPacks: Set<String>) -> Item? {
        switch grades.count {
        case 0: nil
        case 1: .single(grades[0])
        case Grade.allCases.count: .allGrades
        default: GradePack.nextID(size: grades.count, owned: ownedPacks).map(Item.pack)
        }
    }

    func price(of item: Item) -> Decimal? {
        switch item {
        case .single(let grade): singles[grade]
        case .pack(let id): packs[id]
        case .allGrades: allGrades
        }
    }

    struct Quote: Equatable {
        let total: Decimal
        /// The same grades bought one by one; `nil` unless that is more than `total`.
        let list: Decimal?
        let savingsPercent: Int
        /// `nil` for a single grade.
        let perGrade: Decimal?
    }

    func quote(for grades: [Grade], ownedPacks: Set<String>) -> Quote? {
        guard let item = Self.item(for: grades, ownedPacks: ownedPacks),
              let total = price(of: item) else { return nil }
        let prices = grades.compactMap { singles[$0] }
        // A list price is only honest when every ticked grade has its own price.
        let sum = prices.count == grades.count ? prices.reduce(0, +) : 0
        return Quote(
            total: total,
            list: sum > total ? sum : nil,
            savingsPercent: PaywallSelection.savingsPercent(list: sum, total: total),
            perGrade: grades.count > 1 ? total / Decimal(grades.count) : nil
        )
    }

    /// What ticking one more of `others` would add to the price; `nil` when that size isn't
    /// on sale or nothing is left to tick.
    func nextStep(after grades: [Grade], others: [Grade], ownedPacks: Set<String>) -> Decimal? {
        guard !grades.isEmpty, let next = others.first(where: { !grades.contains($0) }),
              let current = quote(for: grades, ownedPacks: ownedPacks)?.total,
              let bigger = quote(for: grades + [next], ownedPacks: ownedPacks)?.total,
              bigger > current else { return nil }
        return bigger - current
    }
}
