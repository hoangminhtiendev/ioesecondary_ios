//
//  TestScoreManager.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Created by Hoang Minh Tien on 29/6/26.
//

import Foundation

struct TestScore: Codable {
    let testId: Int
    var highestScore: Int
    var totalQuestions: Int
    var lastAttemptDate: Date
    var attemptCount: Int
    var testTime: Int // Time taken in seconds
    // Optional so scores saved before these fields existed still decode (they come back nil).
    var lastScore: Int?
    /// Most recent scores, oldest first, capped at `TestScore.recentLimit`.
    var recentScores: [Int]?

    static let recentLimit = 5

    /// Scores are 10 points per correct answer.
    var maxScore: Int { totalQuestions * 10 }

    var percentageScore: Double {
        guard totalQuestions > 0 else { return 0 }
        return Double(highestScore) / Double(totalQuestions) * 100
    }
}

@MainActor
final class TestScoreManager: ObservableObject {
    /// Grade 3's scores, the only grade the screens show until they take a `Grade`.
    static var shared: TestScoreManager { shared(for: .legacy) }

    private static var instances: [Grade: TestScoreManager] = [:]

    /// One manager per grade, so every screen of a grade shares the same published scores.
    static func shared(for grade: Grade) -> TestScoreManager {
        if let manager = instances[grade] { return manager }
        let manager = TestScoreManager(grade: grade)
        instances[grade] = manager
        return manager
    }

    let grade: Grade
    private let userDefaults: UserDefaults
    /// e.g. `"g3.test_scores"`; keyed inside by level slotId.
    private let scoresKey: String
    
    @Published private(set) var testScores: [Int: TestScore] = [:]
    
    init(grade: Grade, userDefaults: UserDefaults = .standard) {
        self.grade = grade
        self.userDefaults = userDefaults
        self.scoresKey = grade.storagePrefix + "test_scores"
        loadScores()
    }
    
    // Load all scores from UserDefaults
    func loadScores() {
        if let data = userDefaults.data(forKey: scoresKey),
           let decoded = try? JSONDecoder().decode([Int: TestScore].self, from: data) {
            testScores = decoded
        }
    }
    
    // Save all scores to UserDefaults
    private func saveScores() {
        if let encoded = try? JSONEncoder().encode(testScores) {
            userDefaults.set(encoded, forKey: scoresKey)
        }
    }
    
    // Record a new test result
    func recordTestResult(testId: Int, score: Int, totalQuestions: Int, timeTaken: Int) {
        if var existingScore = testScores[testId] {
            // Update existing score if this one is higher
            if score > existingScore.highestScore {
                existingScore.highestScore = score
                existingScore.testTime = timeTaken
            }
            existingScore.lastAttemptDate = Date()
            existingScore.attemptCount += 1
            existingScore.totalQuestions = totalQuestions
            existingScore.lastScore = score
            existingScore.recentScores = Array(((existingScore.recentScores ?? []) + [score]).suffix(TestScore.recentLimit))
            testScores[testId] = existingScore
        } else {
            // Create new score entry
            let newScore = TestScore(
                testId: testId,
                highestScore: score,
                totalQuestions: totalQuestions,
                lastAttemptDate: Date(),
                attemptCount: 1,
                testTime: timeTaken,
                lastScore: score,
                recentScores: [score]
            )
            testScores[testId] = newScore
        }
        saveScores()
    }
    
    // Get score for a specific test
    func getScore(for testId: Int) -> TestScore? {
        return testScores[testId]
    }
    
    // Check if test has been attempted
    func hasAttempted(testId: Int) -> Bool {
        return testScores[testId] != nil
    }
    
    // Format time for display (MM:SS)
    func formatTime(_ seconds: Int) -> String {
        let minutes = seconds / 60
        let remainingSeconds = seconds % 60
        return String(format: "%02d:%02d", minutes, remainingSeconds)
    }
    
    // Clear all scores (for testing or reset)
    func clearAllScores() {
        testScores.removeAll()
        userDefaults.removeObject(forKey: scoresKey)
    }
    
    // Clear score for specific test
    func clearScore(for testId: Int) {
        testScores.removeValue(forKey: testId)
        saveScores()
    }
}
