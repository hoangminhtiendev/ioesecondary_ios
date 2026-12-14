//
//  GradeAccessTests.swift
//  Thi Hoc Ky Tieng Anh Lop 3Tests
//

import Foundation
import Testing
@testable import IOE

struct GradeAccessTests {
    private let premium = "1yearPermernant"

    private func unlocked(_ active: Set<String>) -> Set<Grade> {
        GradeAccess.unlockedGrades(activeEntitlements: active)
    }

    @Test func identifiersMatchTheRevenueCatSetup() {
        #expect(GradeAccess.entitlementID(for: .g3) == premium)
        #expect(GradeAccess.entitlementID(for: .g1) == "ioe1Premium")
        #expect(GradeAccess.entitlementID(for: .g2) == "ioe2Premium")
        #expect(GradeAccess.entitlementID(for: .g4) == "ioe4Premium")
        #expect(GradeAccess.entitlementID(for: .g5) == "ioe5Premium")
        #expect(Grade.allCases.map(GradeAccess.offeringID(for:)) == ["grade1", "grade2", "grade3", "grade4", "grade5"])
        #expect(GradeAccess.allGradesPackageID == "allgrades")
    }

    @Test func everyGradeHasItsOwnEntitlement() {
        #expect(Set(Grade.allCases.map(GradeAccess.entitlementID(for:))).count == Grade.allCases.count)
    }

    /// A purchase of any other grade must not fall into grade 3's "any entitlement" rule.
    @Test(arguments: [Grade.g1, .g2, .g4, .g5])
    func otherGradePurchaseUnlocksOnlyThatGrade(grade: Grade) {
        #expect(unlocked([GradeAccess.entitlementID(for: grade)]) == [grade])
    }

    @Test func nothingActiveUnlocksNothing() {
        #expect(unlocked([]).isEmpty)
    }

    @Test func existingPremiumBuyersKeepGradeThreeOnly() {
        #expect(unlocked([premium]) == [.g3])
    }

    /// v2.2 unlocked on any active entitlement in case it got renamed again; buyers
    /// under an old name must not lose grade 3.
    @Test func renamedLegacyEntitlementStillUnlocksGradeThree() {
        #expect(unlocked(["pro"]) == [.g3])
    }

    @Test func gradeOnePurchaseDoesNotUnlockGradeThree() {
        #expect(unlocked(["ioe1Premium"]) == [.g1])
    }

    // MARK: Products attached to the wrong entitlement in RevenueCat

    @Test func singleGradeProductsAreRecognised() {
        #expect(GradeAccess.grade(ofProduct: "ioe1Premium") == .g1)
        #expect(GradeAccess.grade(ofProduct: "ioe2Premium") == .g2)
        #expect(GradeAccess.grade(ofProduct: "ioe.grade1.lifetime") == .g1)
        #expect(GradeAccess.grade(ofProduct: "ioe.grade5.lifetime") == .g5)
        #expect(GradeAccess.grade(ofProduct: GradeAccess.allGradesProductID) == nil)
        #expect(GradeAccess.grade(ofProduct: "ioe1year") == nil)
        #expect(GradeAccess.grade(ofProduct: "ioe_99k_1y") == nil)
        #expect(GradeAccess.grade(ofProduct: "") == nil)
    }

    /// The reported bug: `ioe.grade1.lifetime` also attached to grade 3's entitlement.
    @Test func gradeOneProductOnGradeThreeEntitlementDoesNotOpenGradeThree() {
        let active = ["ioe1Premium": "ioe.grade1.lifetime", premium: "ioe.grade1.lifetime"]
        #expect(GradeAccess.unlockedGrades(activeEntitlements: active) == [.g1])
    }

    /// Same, through an old entitlement name that grade 3's safety net would accept.
    @Test func gradeOneProductOnALegacyEntitlementDoesNotOpenGradeThree() {
        let active = ["ioe1Premium": "ioe.grade1.lifetime", "pro": "ioe.grade1.lifetime"]
        #expect(GradeAccess.unlockedGrades(activeEntitlements: active) == [.g1])
    }

    @Test func gradeOneProductOnGradeTwoEntitlementDoesNotOpenGradeTwo() {
        let active = ["ioe1Premium": "ioe.grade1.lifetime", "ioe2Premium": "ioe.grade1.lifetime"]
        #expect(GradeAccess.unlockedGrades(activeEntitlements: active) == [.g1])
    }

    /// Real IDs from a sandbox log: a grade 1 product attached to grade 3's entitlement.
    @Test func realGradeOneProductOnGradeThreeEntitlementDoesNotOpenGradeThree() {
        let active = ["ioe1Premium": "ioe1Premium", premium: "ioe1Premium"]
        #expect(GradeAccess.unlockedGrades(activeEntitlements: active) == [.g1])
    }

    /// The sandbox log of 2026-10-30: the account owned both, so both are open.
    @Test func gradeThreeBuyerWhoAlsoBuysGradeOneHasBoth() {
        let active = [premium: "ioe1year", "ioe1Premium": "ioe1Premium"]
        #expect(GradeAccess.unlockedGrades(activeEntitlements: active) == [.g1, .g3])
    }

    @Test func allGradesProductOpensEveryGrade() {
        let active = Dictionary(uniqueKeysWithValues: Grade.allCases.map {
            (GradeAccess.entitlementID(for: $0), GradeAccess.allGradesProductID)
        })
        #expect(GradeAccess.unlockedGrades(activeEntitlements: active) == Set(Grade.allCases))
    }

    /// `ioe.allgrades.lifetime` is attached to every grade's entitlement.
    @Test func allGradesPurchaseUnlocksEveryGrade() {
        #expect(unlocked(Set(Grade.allCases.map(GradeAccess.entitlementID(for:)))) == Set(Grade.allCases))
    }
}

/// v3.0 sold "remaining grades" tiers; their owners must keep every grade.
struct BundleTierOwnerTests {
    @Test(arguments: [2, 3, 4])
    func tierProductsStillOpenEveryGrade(count: Int) {
        let product = "ioe.allgrades.remaining\(count)"
        #expect(GradeAccess.grade(ofProduct: product) == nil)
        let active = Dictionary(uniqueKeysWithValues: Grade.allCases.map { (GradeAccess.entitlementID(for: $0), product) })
        #expect(GradeAccess.unlockedGrades(activeEntitlements: active) == Set(Grade.allCases))
    }

    @Test func singleGradePackagesAreNotMistakenForBundles() {
        #expect(GradeAccess.isBundlePackage("allgrades"))
        #expect(GradeAccess.isBundlePackage("allgrades4"))
        #expect(!GradeAccess.isBundlePackage("$rc_lifetime"))
    }
}

@MainActor
struct EntitlementStoreTests {
    let defaults: UserDefaults

    init() throws {
        defaults = try #require(UserDefaults(suiteName: "EntitlementStoreTests-\(UUID().uuidString)"))
    }

    @Test func newInstallStartsLocked() {
        #expect(EntitlementStore(defaults: defaults, readPackOrders: { [:] }).unlockedGrades.isEmpty)
    }

    /// Offline first launch after the upgrade: v2.2's flag keeps grade 3 open until
    /// RevenueCat answers.
    @Test func upgradedSubscriberStartsWithGradeThreeUnlocked() {
        defaults.set(true, forKey: "isSubscribed")
        #expect(EntitlementStore(defaults: defaults, readPackOrders: { [:] }).unlockedGrades == [.g3])
    }

    @Test func unlockSurvivesARelaunch() {
        EntitlementStore(defaults: defaults, readPackOrders: { [:] }).update(activeEntitlements: ["ioe1Premium"])
        #expect(EntitlementStore(defaults: defaults, readPackOrders: { [:] }).unlockedGrades == [.g1])
    }

    @Test func legacyFlagMirrorsGradeThreeForRollback() {
        let store = EntitlementStore(defaults: defaults, readPackOrders: { [:] })
        store.update(activeEntitlements: ["ioe1Premium"])
        #expect(defaults.bool(forKey: "isSubscribed") == false)
        store.update(activeEntitlements: ["ioe1Premium", "1yearPermernant"])
        #expect(defaults.bool(forKey: "isSubscribed") == true)
    }

    @Test func refundOrExpiryLocksAgain() {
        let store = EntitlementStore(defaults: defaults, readPackOrders: { [:] })
        store.update(activeEntitlements: ["1yearPermernant"])
        store.update(activeEntitlements: [])
        #expect(!store.isUnlocked(.g3))
    }
}
