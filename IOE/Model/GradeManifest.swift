//
//  GradeManifest.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Created by Hoang Minh Tien on 29/10/26.
//

import Foundation

/// One question-type JSON file inside a grade's `Content/grade<N>/` folder.
/// The raw value is the file name without `.json`, identical in every grade.
enum ContentFile: String, CaseIterable, Codable, Sendable {
    case wordTopics
    case multiChoiceTopics
    case pairingGameTopics
    case choosePhotoTopics
    case completeSentenceTopics
    case grammarTopics
    case testTopics
}

/// Decoded `Content/grade<N>/manifest.json`: where a grade's JSON can be refreshed from
/// and which exam levels (Cấp trường, Cấp tỉnh, …) it has.
struct GradeManifest: Codable, Equatable, Sendable {
    struct Remote: Codable, Equatable, Sendable {
        /// Folder URL the remote copies live in, ending in `/`.
        let baseURL: String
        /// Files that have a remote copy; the others are bundle-only.
        let files: [ContentFile]
    }

    struct Level: Codable, Equatable, Identifiable, Sendable {
        struct TopicIds: Codable, Equatable, Sendable {
            let from: Int
            let to: Int
        }

        /// `ExamLevel` raw value.
        let key: String
        /// Must equal `ExamLevel.slotId` (checked by tests). Grade 3's values (1–4) are
        /// what v2.2 stored progress under, so they must never change.
        let slotId: Int
        /// Tab bar label.
        let name: String
        /// Heading on the level screen; defaults to "<name> Grade Test" (grade 3's text).
        let title: String?
        let icon: String
        let color: String
        let topicIds: TopicIds

        var id: String { key }
        var topicIdRange: ClosedRange<Int> { topicIds.from...topicIds.to }
        var displayTitle: String { title ?? "\(name) Test" }
    }

    /// The question count the paywall advertises ("gần 10.000 câu hỏi").
    struct Paywall: Codable, Equatable, Sendable {
        /// "gần" (just under) or "hơn" (over); keep it truthful for the bundled content.
        let qualifier: String
        let questionCount: Int

        /// Grade 3's v2.2 copy (9,600 questions → "gần 10.000").
        static let standard = Paywall(qualifier: "gần", questionCount: 10_000)
    }

    let grade: Int
    let remote: Remote?
    let paywall: Paywall?
    /// Questions in one generated test (grades 1–2: 100, grades 3–5: 200).
    let questionsPerTest: Int?
    let levels: [Level]

    /// `questionsPerTest`, or v2.2's 200 when the manifest omits it.
    var testQuestionCount: Int { questionsPerTest ?? AppConfig.numberOfQuestionsPerTest }

    /// Remote URL for each file that has one.
    var remoteURLs: [ContentFile: URL] {
        guard let remote, let base = URL(string: remote.baseURL) else { return [:] }
        return Dictionary(uniqueKeysWithValues: remote.files.map {
            ($0, base.appending(path: "\($0.rawValue).json"))
        })
    }

    /// Used when a bundled manifest can't be read: topics still load from the bundle,
    /// only remote refreshes and level metadata are missing.
    static func empty(for grade: Grade) -> GradeManifest {
        GradeManifest(grade: grade.number, remote: nil, paywall: nil, questionsPerTest: nil, levels: [])
    }
}
