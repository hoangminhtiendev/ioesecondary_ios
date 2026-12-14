//
//  GradeTests.swift
//  Thi Hoc Ky Tieng Anh Lop 3Tests
//

import Testing
import UIKit
@testable import IOE

struct GradeTests {

    @Test func gradesOneToFive() {
        #expect(Grade.allCases == [.g1, .g2, .g3, .g4, .g5])
        #expect(Grade.allCases.map(\.number) == [1, 2, 3, 4, 5])
    }

    @Test func storagePrefixesAreDistinct() {
        #expect(Grade.allCases.map(\.storagePrefix) == ["g1.", "g2.", "g3.", "g4.", "g5."])
    }

    /// Only grade 3 keeps v2.2's un-prefixed media cache; file names collide between grades.
    @Test func mediaCacheFolders() {
        #expect(Grade.allCases.map(\.mediaCacheFolder) == ["g1", "g2", nil, "g4", "g5"])
    }

    /// The header and in-test status bar show `logo_g<N>` so kids can tell which grade they're in.
    @Test(arguments: Grade.allCases)
    func everyGradeHasItsLogo(grade: Grade) {
        #expect(UIImage(named: grade.logoName) != nil, "missing asset \(grade.logoName)")
    }

    @Test func legacyUsersAreOnGradeThree() {
        #expect(Grade.legacy == .g3)
    }

    @Test func gradeThreeKeepsItsFourLevelSlots() {
        // Existing scores and free-trial flags are keyed by these slot ids.
        #expect(ExamLevel.allCases.map(\.slotId) == [1, 2, 3, 4])
    }
}
