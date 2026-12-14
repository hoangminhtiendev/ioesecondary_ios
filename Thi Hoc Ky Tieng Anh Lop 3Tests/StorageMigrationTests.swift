//
//  StorageMigrationTests.swift
//  Thi Hoc Ky Tieng Anh Lop 3Tests
//

import Foundation
import Testing
@testable import IOE

/// Each test gets its own UserDefaults suite and Documents folder, so nothing touches
/// the simulator's real data.
@MainActor
struct StorageMigrationTests {
    let defaults: UserDefaults
    let documents: URL

    init() throws {
        let suite = "StorageMigrationTests-\(UUID().uuidString)"
        defaults = try #require(UserDefaults(suiteName: suite))
        documents = URL.temporaryDirectory.appending(path: suite, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: documents, withIntermediateDirectories: true)
    }

    private func migrate() {
        StorageMigration.runIfNeeded(defaults: defaults, documentsDirectory: documents)
    }

    /// What a v2.2 user with two levels played and one free trial used has on disk.
    private func seedV22User() throws {
        let score = TestScore(testId: 1, highestScore: 900, totalQuestions: 200, lastAttemptDate: .now,
                              attemptCount: 3, testTime: 1200, lastScore: 800, recentScores: [700, 800])
        defaults.set(try JSONEncoder().encode([1: score, 2: score]), forKey: "test_scores")
        defaults.set([1, 2], forKey: "free_trial_used_slots")
        defaults.set("2,5", forKey: "selectedPractice")
        defaults.set(true, forKey: "isSubscribed")
    }

    // MARK: - Existing users

    @Test func existingUserGetsGradeThreeAndSkipsThePicker() throws {
        try seedV22User()
        migrate()
        let store = GradeStore(defaults: defaults)
        #expect(store.selectedGrade == .g3)
        #expect(!store.needsGradePicker)
    }

    @Test func existingProgressIsCopiedUnderTheGradeThreePrefix() throws {
        try seedV22User()
        let legacyScores = try #require(defaults.data(forKey: "test_scores"))
        migrate()
        #expect(defaults.data(forKey: "g3.test_scores") == legacyScores)
        #expect(defaults.array(forKey: "g3.free_trial_used_slots") as? [Int] == [1, 2])
        #expect(defaults.string(forKey: "g3.selectedPractice") == "2,5")
    }

    @Test func legacyKeysAreKeptForRollback() throws {
        try seedV22User()
        migrate()
        #expect(defaults.data(forKey: "test_scores") != nil)
        #expect(defaults.array(forKey: "free_trial_used_slots") as? [Int] == [1, 2])
    }

    @Test func gradeThreeManagersReadTheMigratedProgress() throws {
        try seedV22User()
        migrate()
        let scores = TestScoreManager(grade: .g3, userDefaults: defaults)
        let trials = FreeTrialManager(grade: .g3, userDefaults: defaults)
        #expect(scores.getScore(for: 1)?.highestScore == 900)
        #expect(scores.getScore(for: 2)?.attemptCount == 3)
        #expect(trials.hasUsedFreeTrial(for: 1))
        #expect(trials.hasUsedFreeTrial(for: 2))
        #expect(!trials.hasUsedFreeTrial(for: 3))
    }

    @Test func buyerWhoNeverFinishedATestStillCountsAsExisting() {
        defaults.set(true, forKey: "isSubscribed")
        migrate()
        #expect(GradeStore(defaults: defaults).selectedGrade == .g3)
    }

    @Test func downloadedMediaAloneMarksAnExistingUser() throws {
        try FileManager.default.createDirectory(at: documents.appending(path: "downloaded_photos"),
                                                withIntermediateDirectories: true)
        migrate()
        #expect(GradeStore(defaults: defaults).selectedGrade == .g3)
    }

    @Test func existingUserSeesTheUpgradeNoticeOnce() throws {
        try seedV22User()
        migrate()
        let store = GradeStore(defaults: defaults)
        #expect(store.showsUpgradeNotice)
        store.dismissUpgradeNotice()
        #expect(!store.showsUpgradeNotice)
        migrate()
        #expect(!GradeStore(defaults: defaults).showsUpgradeNotice)
    }

    // MARK: - New users

    @Test func newUserSeesThePickerAndHasNoProgress() {
        migrate()
        let store = GradeStore(defaults: defaults)
        #expect(store.needsGradePicker)
        #expect(!store.showsUpgradeNotice)
        #expect(TestScoreManager(grade: .g3, userDefaults: defaults).testScores.isEmpty)
        #expect(defaults.integer(forKey: StorageMigration.versionKey) == StorageMigration.currentVersion)
    }

    // MARK: - Runs once, never overwrites

    @Test func migrationRunsOnlyOnce() throws {
        migrate()                      // fresh install: nothing to migrate
        try seedV22User()              // keys appearing later must not be treated as v2.2 data
        migrate()
        #expect(defaults.object(forKey: "g3.test_scores") == nil)
        #expect(GradeStore(defaults: defaults).needsGradePicker)
    }

    @Test func neverOverwritesNewerScopedProgress() throws {
        try seedV22User()
        defaults.set([4], forKey: "g3.free_trial_used_slots")
        migrate()
        #expect(defaults.array(forKey: "g3.free_trial_used_slots") as? [Int] == [4])
    }

    @Test func gradesKeepSeparateProgress() {
        let gradeOne = FreeTrialManager(grade: .g1, userDefaults: defaults)
        gradeOne.markFreeTrialUsed(for: 1)
        let gradeThree = FreeTrialManager(grade: .g3, userDefaults: defaults)
        #expect(!gradeThree.hasUsedFreeTrial(for: 1))
        #expect(defaults.array(forKey: "g1.free_trial_used_slots") as? [Int] == [1])
    }

    @Test func selectingAGradePersists() {
        GradeStore(defaults: defaults).select(.g1)
        #expect(GradeStore(defaults: defaults).selectedGrade == .g1)
    }
}
