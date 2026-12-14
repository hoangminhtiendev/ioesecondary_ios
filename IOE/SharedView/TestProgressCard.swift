//
//  TestProgressCard.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Created by Hoang Minh Tien on 25/10/26.
//

import SwiftUI

/// The progress row above "Bắt đầu thi": an invitation before the first test,
/// then best score (with stars), latest score and its change, a mini chart of
/// recent tests, how many tests were taken and when. Kids get a nudge to try
/// again; parents get an honest picture of the trend.
struct TestProgressCard: View {
    let score: TestScore?
    let color: Color

    var body: some View {
        Group {
            if let score {
                ProgressContent(score: score, color: color)
            } else {
                emptyState
            }
        }
        .padding(.horizontal, DeviceType.scaled(14))
        .padding(.vertical, DeviceType.scaled(10))
        .background(
            RoundedRectangle(cornerRadius: DeviceType.scaled(22), style: .continuous)
                .fill(color.opacity(0.10))
        )
        .overlay(
            RoundedRectangle(cornerRadius: DeviceType.scaled(22), style: .continuous)
                .strokeBorder(color.opacity(0.35), lineWidth: 2)
        )
    }

    private var emptyState: some View {
        HStack(spacing: DeviceType.scaled(12)) {
            Text("🚀")
                .font(.system(size: DeviceType.scaled(36)))
            VStack(alignment: .leading, spacing: 2) {
                Text("Chưa có bài thi nào")
                    .font(.system(size: DeviceType.scaled(18), weight: .heavy, design: .rounded))
                    .foregroundStyle(color)
                Text("Làm bài đầu tiên để nhận ⭐ nhé!")
                    .font(.system(size: DeviceType.scaled(15), weight: .medium, design: .rounded))
                    .foregroundStyle(.secondary)
            }
            HStack(spacing: 2) {
                ForEach(0..<3, id: \.self) { _ in
                    Image(systemName: "star.fill")
                        .foregroundStyle(Color.gray.opacity(0.3))
                }
            }
            .font(.system(size: DeviceType.scaled(18)))
        }
    }
}

private struct ProgressContent: View {
    let score: TestScore
    let color: Color

    /// Honest stars for parents: unlike the result card's ResultTier (always at
    /// least one star to cheer the kid up), a best score of 0 earns no star here.
    private var bestStars: Int {
        guard score.maxScore > 0, score.highestScore > 0 else { return 0 }
        return ResultTier(correct: score.highestScore / 10, total: score.totalQuestions).stars
    }
    private var recent: [Int] { score.recentScores ?? [] }
    /// Change from the test before the latest one; nil until there are two tests on record.
    private var delta: Int? {
        guard recent.count >= 2 else { return nil }
        return recent[recent.count - 1] - recent[recent.count - 2]
    }
    private var daysSinceLast: Int {
        Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: score.lastAttemptDate),
                                        to: Calendar.current.startOfDay(for: Date())).day ?? 0
    }

    var body: some View {
        VStack(spacing: DeviceType.scaled(8)) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: DeviceType.scaled(8)) { tiles }
                VStack(spacing: DeviceType.scaled(8)) {
                    HStack(spacing: DeviceType.scaled(8)) { bestTile; latestTile }
                    HStack(spacing: DeviceType.scaled(8)) { trendTile; attemptsTile }
                }
            }
            encouragement
        }
    }

    @ViewBuilder
    private var tiles: some View {
        bestTile
        latestTile
        trendTile
        attemptsTile
    }

    private var bestTile: some View {
        StatTile(caption: "Cao nhất", color: .orange) {
            HStack(spacing: 1) {
                ForEach(0..<3, id: \.self) { index in
                    Image(systemName: "star.fill")
                        .font(.system(size: DeviceType.scaled(13)))
                        .foregroundStyle(index < bestStars ? Color.yellow : Color.gray.opacity(0.3))
                }
            }
            ScoreText(value: score.highestScore, max: score.maxScore, color: .orange)
        }
    }

    @ViewBuilder
    private var latestTile: some View {
        // Scores saved before `lastScore` existed have no latest score to show.
        if let last = score.lastScore {
            StatTile(caption: "Lần gần nhất", color: .blue) {
                HStack(spacing: 4) {
                    ScoreText(value: last, max: score.maxScore, color: .blue)
                    if let delta, delta != 0 {
                        Text(delta > 0 ? "▲\(delta)" : "▼\(-delta)")
                            .font(.system(size: DeviceType.scaled(12), weight: .heavy, design: .rounded))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .background(delta > 0 ? Color.green : Color.orange, in: .capsule)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var trendTile: some View {
        if recent.count >= 2 {
            StatTile(caption: "\(recent.count) bài gần đây", color: .purple) {
                MiniBars(values: recent, max: score.maxScore, color: .purple)
            }
        }
    }

    private var attemptsTile: some View {
        StatTile(caption: lastAttemptText, color: .green) {
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text("\(score.attemptCount)")
                    .font(.system(size: DeviceType.scaled(20), weight: .heavy, design: .rounded))
                Text("lần thi")
                    .font(.system(size: DeviceType.scaled(13), weight: .bold, design: .rounded))
            }
            .foregroundStyle(.green)
        }
    }

    private var lastAttemptText: String {
        switch daysSinceLast {
        case ..<1: return "Hôm nay"
        case 1: return "Hôm qua"
        default: return "\(daysSinceLast) ngày trước"
        }
    }

    // One line that changes with the kid's situation, most urgent first.
    private var encouragementText: String {
        let last = score.lastScore ?? score.highestScore
        if daysSinceLast >= 3 {
            return "😴 \(daysSinceLast) ngày chưa luyện rồi, làm một bài nhé!"
        }
        if last >= score.maxScore {
            return "🌟 Điểm tuyệt đối! Thử giữ phong độ nào!"
        }
        if let delta, delta > 0 {
            return "📈 Tăng \(delta) điểm so với lần trước. Giỏi lắm!"
        }
        if last < score.highestScore {
            return "🎯 Còn \(score.highestScore - last) điểm nữa là bằng kỷ lục!"
        }
        return "💪 Còn \(score.maxScore - score.highestScore) điểm nữa là đạt điểm tối đa!"
    }

    private var encouragement: some View {
        Text(encouragementText)
            .font(.system(size: DeviceType.scaled(15), weight: .bold, design: .rounded))
            .foregroundStyle(color)
            .multilineTextAlignment(.center)
            .lineLimit(2)
            .minimumScaleFactor(0.8)
    }
}

/// A small rounded box: content on top, caption below.
private struct StatTile<Content: View>: View {
    let caption: String
    let color: Color
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(spacing: 2) {
            content()
            Text(caption)
                .font(.system(size: DeviceType.scaled(12), weight: .semibold, design: .rounded))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(minWidth: DeviceType.scaled(84))
        .padding(.horizontal, DeviceType.scaled(8))
        .padding(.vertical, DeviceType.scaled(6))
        .background(color.opacity(0.12), in: .rect(cornerRadius: DeviceType.scaled(14)))
    }
}

private struct ScoreText: View {
    let value: Int
    let max: Int
    let color: Color

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 1) {
            Text("\(value)")
                .font(.system(size: DeviceType.scaled(20), weight: .heavy, design: .rounded))
                .foregroundStyle(color)
            Text("/\(max)")
                .font(.system(size: DeviceType.scaled(12), weight: .bold, design: .rounded))
                .foregroundStyle(.secondary)
        }
    }
}

/// Tiny bar chart of recent scores, newest on the right and highlighted.
private struct MiniBars: View {
    let values: [Int]
    let max: Int
    let color: Color

    var body: some View {
        HStack(alignment: .bottom, spacing: 3) {
            ForEach(Array(values.enumerated()), id: \.offset) { index, value in
                let fraction = max > 0 ? CGFloat(value) / CGFloat(max) : 0
                RoundedRectangle(cornerRadius: 2)
                    .fill(index == values.count - 1 ? color : color.opacity(0.4))
                    .frame(width: DeviceType.scaled(8),
                           height: DeviceType.scaled(4) + DeviceType.scaled(22) * fraction)
            }
        }
        .frame(height: DeviceType.scaled(26), alignment: .bottom)
        .accessibilityElement()
        .accessibilityLabel("Điểm các bài gần đây: \(values.map(String.init).joined(separator: ", "))")
    }
}

#Preview {
    VStack(spacing: 20) {
        TestProgressCard(score: nil, color: .green)
        TestProgressCard(
            score: TestScore(testId: 1, highestScore: 70, totalQuestions: 8, lastAttemptDate: Date(),
                             attemptCount: 4, testTime: 300, lastScore: 60, recentScores: [30, 50, 70, 60]),
            color: .green)
    }
    .padding()
}
