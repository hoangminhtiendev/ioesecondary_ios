//
//  GradeAccess.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Created by Hoang Minh Tien on 29/10/26.
//

import Foundation
import RevenueCat

/// RevenueCat identifiers per grade and the one rule deciding which grades a customer
/// has unlocked. Pure functions of the active entitlement ids, so they're unit-tested
/// without the SDK.
///
/// RevenueCat setup this expects:
/// - Grade 3: the existing Premium product → entitlement `AppConfig.entitlementName`.
/// - Grades 1, 2, 4, 5: product `ioe<N>Premium` → entitlement `ioe<N>Premium` (`AppConfig`).
/// - All grades: `ioe.allgrades.lifetime` → attached to every grade's entitlement.
/// - Grade packs (`ioe.pack_*`): **no** entitlement; see `GradePack` and `EntitlementStore`.
/// - The `ioe.allgrades.remaining4/3/2` tiers stay attached to every entitlement for v3.0
///   installs and past buyers, though this version no longer sells them.
/// - One offering per grade (`grade1` … `grade5`). Grade 3 falls back to the current
///   offering, which is what v2.2 sells from. The all-grades package uses the custom
///   identifier `allgrades`, never `$rc_lifetime`, because v2.2 buys
///   `offerings.current.lifetime` and would otherwise sell the wrong product.
enum GradeAccess {
    static let allGradesPackageID = "allgrades"
    static let allGradesProductID = "ioe.allgrades.lifetime"
    /// Offering holding the all-grades package (a grade's own offering is checked too).
    static let bundlesOfferingID = "bundles"

    /// `allgrades`, and the `allgrades4/3/2` tiers v3.0 still sells.
    static func isBundlePackage(_ packageID: String) -> Bool {
        packageID.hasPrefix(allGradesPackageID)
    }

    /// The grade a single-grade product belongs to; `nil` for anything else (grade 3's
    /// `ioe1year` / `ioe_99k_1y`, all grades, promotional grants). The store uses
    /// `ioe<N>Premium` (e.g. `ioe1Premium`, same as the entitlement id); `ioe.grade<N>.lifetime`
    /// is accepted too in case later grades follow that pattern.
    static func grade(ofProduct productID: String) -> Grade? {
        let number: Substring
        if productID.hasPrefix("ioe"), productID.hasSuffix("Premium") {
            number = productID.dropFirst("ioe".count).dropLast("Premium".count)
        } else if productID.hasPrefix("ioe.grade"), productID.hasSuffix(".lifetime") {
            number = productID.dropFirst("ioe.grade".count).dropLast(".lifetime".count)
        } else {
            return nil
        }
        return Int(number).flatMap(Grade.init(rawValue:))
    }

    static func entitlementID(for grade: Grade) -> String {
        switch grade {
        case .g1: AppConfig.entitlementIOE1
        case .g2: AppConfig.entitlementIOE2
        case .g3: AppConfig.entitlementName
        case .g4: AppConfig.entitlementIOE4
        case .g5: AppConfig.entitlementIOE5
        }
    }

    static func offeringID(for grade: Grade) -> String {
        "grade\(grade.number)"
    }

    /// Grade 3 (the original app) unlocks with *any* active entitlement that doesn't
    /// belong to another grade. That keeps v2.2's "any entitlement" safety net for
    /// existing buyers (the entitlement was renamed in the dashboard before) while another
    /// grade's purchase can't open grade 3. Every other grade needs its own entitlement.
    ///
    /// `activeEntitlements` maps each active entitlement id to the product that granted it
    /// (`EntitlementInfo.productIdentifier`). An entitlement granted by one grade's product
    /// counts only for that grade, whichever entitlement the dashboard attached it to: a
    /// grade 1 purchase that also lands on `1yearPermernant` (or an old `pro`) must not
    /// open grade 3.
    static func isUnlocked(_ grade: Grade, activeEntitlements: [String: String]) -> Bool {
        let counted = Set(activeEntitlements.filter { _, product in
            // Not a single-grade product (nil): the entitlement id alone decides.
            (self.grade(ofProduct: product) ?? grade) == grade
        }.keys)
        guard grade == .legacy else {
            return counted.contains(entitlementID(for: grade))
        }
        let otherGrades = Set(Grade.allCases.filter { $0 != .legacy }.map(entitlementID(for:)))
        return !counted.subtracting(otherGrades).isEmpty
    }

    static func unlockedGrades(activeEntitlements: [String: String]) -> Set<Grade> {
        Set(Grade.allCases.filter { isUnlocked($0, activeEntitlements: activeEntitlements) })
    }

    /// Entitlement ids only, product unknown (tests, and anything without `CustomerInfo`).
    static func unlockedGrades(activeEntitlements: Set<String>) -> Set<Grade> {
        unlockedGrades(activeEntitlements: Dictionary(uniqueKeysWithValues: activeEntitlements.map { ($0, "") }))
    }

    /// `[entitlement id: product id]` of the active entitlements, the input of the rules above.
    static func activeEntitlements(_ info: CustomerInfo) -> [String: String] {
        info.entitlements.active.mapValues(\.productIdentifier)
    }
}
