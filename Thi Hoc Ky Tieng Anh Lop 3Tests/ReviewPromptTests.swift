import Testing
import Foundation
@testable import IOE

struct ReviewPromptTests {
    private func makeDefaults() -> UserDefaults {
        let name = "ReviewPromptTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    private func summary(correct: Int, wrong: Int) -> TestResultSummary {
        TestResultSummary(correct: correct, wrong: wrong, undone: 0, score: correct * 10, maxScore: 200,
                          timeTaken: 60, record: .firstAttempt, isTimeOver: false)
    }

    @Test func asksAfterThreeStarResult() {
        let prompt = ReviewPrompt(defaults: makeDefaults(), appVersion: "3.0")
        #expect(prompt.shouldAsk(after: summary(correct: 19, wrong: 1)))
    }

    @Test func doesNotAskAfterWeakResult() {
        let prompt = ReviewPrompt(defaults: makeDefaults(), appVersion: "3.0")
        #expect(!prompt.shouldAsk(after: summary(correct: 12, wrong: 8)))
    }

    @Test func asksOnlyOncePerVersion() {
        let defaults = makeDefaults()
        let good = summary(correct: 20, wrong: 0)
        let v3 = ReviewPrompt(defaults: defaults, appVersion: "3.0")
        v3.recordAsked()
        #expect(!v3.shouldAsk(after: good))
        #expect(ReviewPrompt(defaults: defaults, appVersion: "3.1").shouldAsk(after: good))
    }

    @Test func stopsAfterMaxPrompts() {
        let defaults = makeDefaults()
        for version in ["3.0", "3.1", "3.2"] {
            ReviewPrompt(defaults: defaults, appVersion: version).recordAsked()
        }
        #expect(!ReviewPrompt(defaults: defaults, appVersion: "3.3").shouldAsk(after: summary(correct: 20, wrong: 0)))
    }
}
