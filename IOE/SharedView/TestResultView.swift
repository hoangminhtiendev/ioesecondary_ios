//
//  TestResultView.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Created by Hoang Minh Tien on 25/10/26.
//

import SwiftUI
import StoreKit

/// Decides when to ask for an App Store rating after a great result.
///
/// Apple never tells an app whether the user already rated it. `requestReview`
/// is throttled by the system (at most 3 prompts per 365 days, and it stays
/// silent for someone who already reviewed this version), so we add our own
/// guard on top: ask at most once per app version and never more than
/// `maxPrompts` times in total, so we never nag.
struct ReviewPrompt {
    static let maxPrompts = 3
    static let lastVersionKey = "review.lastPromptedVersion"
    static let countKey = "review.promptCount"

    var defaults: UserDefaults = .standard
    var appVersion: String = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"

    func shouldAsk(after summary: TestResultSummary) -> Bool {
        guard summary.tier.stars == 3 else { return false }
        guard defaults.integer(forKey: Self.countKey) < Self.maxPrompts else { return false }
        return defaults.string(forKey: Self.lastVersionKey) != appVersion
    }

    func recordAsked() {
        defaults.set(appVersion, forKey: Self.lastVersionKey)
        defaults.set(defaults.integer(forKey: Self.countKey) + 1, forKey: Self.countKey)
    }
}

/// How this run compares with the saved best. Decided *before* the run is
/// recorded, otherwise the saved best already includes this run.
enum TestRecordStatus: Equatable {
    case firstAttempt
    case newRecord
    case notBeaten(best: Int)
}

struct TestResultSummary {
    let correct: Int
    let wrong: Int
    let undone: Int
    let score: Int
    let maxScore: Int
    let timeTaken: Int
    let record: TestRecordStatus
    let isTimeOver: Bool

    var tier: ResultTier { ResultTier(correct: correct, total: correct + wrong + undone) }

    var shouldCelebrate: Bool {
        tier.stars == 3 || record == .newRecord
    }
}

/// Kid-friendly replacement for the plain system alert shown when a test ends.
/// Shown as an overlay over TestView, so the test stays visible (dimmed) behind it.
struct TestResultView: View {
    let summary: TestResultSummary
    let onReview: () -> Void
    let onExit: () -> Void

    @Environment(\.requestReview) private var requestReview

    /// "Thoát": leave first, then (after a great result) ask for a rating once
    /// the result card and test screen are gone, so the system sheet doesn't
    /// pop up over the confetti.
    private func exitAndMaybeAskForReview() {
        onExit()
        let prompt = ReviewPrompt()
        guard prompt.shouldAsk(after: summary) else { return }
        prompt.recordAsked()
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1))
            requestReview()
        }
    }

    var body: some View {
        let tier = summary.tier
        KidAlertView(
            badge: summary.isTimeOver ? ("⏰ Hết giờ rồi!", .red) : ("🎒 Nộp bài xong!", .green),
            title: tier.title,
            message: tier.subtitle,
            tint: tier.color,
            buttons: (summary.wrong != 0
                ? [KidAlertButton(title: "Xem lại bài", icon: "book.fill", color: .green, action: onReview)]
                : [])
                + [KidAlertButton(title: "Thoát", icon: "house.fill", color: .orange, action: exitAndMaybeAskForReview)],
            celebrate: summary.shouldCelebrate
        ) {
            ResultScoreBadge(tier: tier, score: summary.score, maxScore: summary.maxScore)
        } extra: {
            VStack(spacing: DeviceType.scaled(10)) {
                ResultStatChips(correct: summary.correct, wrong: summary.wrong, undone: summary.undone)
                HStack(spacing: DeviceType.scaled(8)) {
                    Label(TestScoreManager.shared.formatTime(summary.timeTaken), systemImage: "clock.fill")
                        .foregroundStyle(.blue)
                    recordBadge
                }
                .font(.system(size: DeviceType.scaled(15), weight: .bold, design: .rounded))
            }
        }
    }

    @ViewBuilder
    private var recordBadge: some View {
        switch summary.record {
        case .newRecord:
            Text("🎉 Kỷ lục mới!")
                .foregroundStyle(.white)
                .padding(.horizontal, 10).padding(.vertical, 4)
                .background(Color.pink, in: .capsule)
        case .firstAttempt:
            Text("🎉 Lần làm đầu tiên!")
                .foregroundStyle(.white)
                .padding(.horizontal, 10).padding(.vertical, 4)
                .background(Color.teal, in: .capsule)
        case .notBeaten(let best):
            Label("Cao nhất: \(best)", systemImage: "trophy.fill")
                .foregroundStyle(.orange)
        }
    }
}

#Preview {
    TestResultView(
        summary: TestResultSummary(correct: 18, wrong: 1, undone: 1, score: 180, maxScore: 200,
                                   timeTaken: 754, record: .newRecord, isTimeOver: false),
        onReview: {}, onExit: {}
    )
}
