//
//  Grade.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Created by Hoang Minh Tien on 29/10/26.
//

import Foundation

/// A school year (Lớp 1, Lớp 3, …) whose IOE content the app can serve.
/// Not to be confused with `ExamLevel`, the exam round (Cấp trường, Cấp tỉnh, …) inside a grade.
enum Grade: Int, Identifiable, CaseIterable, Codable, Sendable {
    case g1 = 1
    case g2 = 2
    case g3 = 3
    case g4 = 4
    case g5 = 5

    var id: Self { self }

    var number: Int { rawValue }

    var displayName: String { "Lớp \(rawValue)" }

    /// "IOE 1" / "IOE 3" logo asset, so the kid can see which grade they're in.
    var logoName: String { "logo_g\(rawValue)" }

    /// Prefix for this grade's per-grade storage keys, e.g. `"g3."` + `"test_scores"`.
    var storagePrefix: String { "g\(rawValue)." }

    /// Subfolder for this grade's downloaded photos and audio. Grade 3 has none: its files
    /// stay where v2.2 cached them.
    var mediaCacheFolder: String? { self == .legacy ? nil : "g\(rawValue)" }

    /// The grade existing (pre-multi-grade) users were on.
    static let legacy: Grade = .g3
}
