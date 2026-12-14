//
//  GradeOneContentTests.swift
//  Thi Hoc Ky Tieng Anh Lop 3Tests
//

import Foundation
import Testing
@testable import IOE

/// Serialized: the media-cache tests and the grade switch both change the shared
/// `PhotoModelFileManager` / `AudioModelFileManager` grade folder.
@Suite(.serialized)
struct GradeOneContentTests {

    /// Grades 4 and 5 have no content of their own yet (the `ioe4`/`ioe5` server folders
    /// are copies of grade 3), so they show as "Sắp ra mắt".
    @Test func gradesOneTwoThreeShipAndCanBePicked() {
        #expect(GradeStore.availableGrades() == [.g1, .g2, .g3])
    }

    @Test func gradeTwoHasThreeLevelsOverEightTopics() throws {
        let manifest = try ContentRepository.loadManifest(for: .g2)
        #expect(manifest.grade == 2)
        #expect(manifest.levels.map(\.key) == ["school", "district", "province"])
        #expect(manifest.levels.map(\.topicIdRange) == [1...3, 4...6, 7...8])
        #expect(manifest.paywall == .init(qualifier: "hơn", questionCount: 6000))
    }

    /// Grades 1–2 tests have 100 questions, grades 3–5 keep v2.2's 200.
    @Test func questionsPerTestComeFromEachManifest() throws {
        let counts = try Grade.allCases.map { try ContentRepository.loadManifest(for: $0).testQuestionCount }
        #expect(counts == [100, 100, 200, 200, 200])
    }

    @MainActor
    @Test func gradeOneTestHasOneHundredQuestions() async throws {
        let viewModel = ViewModel()
        defer {
            viewModel.switchGrade(to: .g3)
            viewModel.cancelTask()
        }
        viewModel.switchGrade(to: .g1)
        for _ in 0..<300 where !viewModel.poolsReady {
            try await Task.sleep(for: .milliseconds(50))
        }
        #expect(viewModel.questionsPerTest == 100)
        #expect(TestGenerator.makeTest(for: .school, viewModel: viewModel).questions.count == 100)
    }

    @Test func gradeTwoRefreshesFromItsOwnFolder() throws {
        let urls = try ContentRepository.loadManifest(for: .g2).remoteURLs.values.map(\.absoluteString)
        #expect(urls.count == 6)
        #expect(urls.allSatisfy { $0.hasPrefix("https://hoangminhtiendev.github.io/ioe2/urls/") })
    }

    @Test func everyBundledGradeTwoFileDecodes() async throws {
        let cacheRoot = URL.temporaryDirectory.appending(path: "GradeTwoContentTests-\(UUID().uuidString)")
        let repository = ContentRepository(grade: .g2, cacheRoot: cacheRoot)
        #expect(try await repository.getChoosePhotoTopics().count == 8)
        #expect(try await repository.getCompleteSentenceTopics().count == 8)
        #expect(try await repository.getGrammarTopics().count == 8)
        #expect(try await repository.getMutiChoiceTopics().count == 8)
        #expect(try await repository.getPairGames().count == 8)
        #expect(try await !repository.getTests().isEmpty)
    }

    @Test func gradeOneHasThreeLevels() throws {
        let manifest = try ContentRepository.loadManifest(for: .g1)
        #expect(manifest.grade == 1)
        #expect(manifest.levels.map(\.key) == ["school", "district", "province"])
        #expect(manifest.levels.map(\.name) == ["Cấp trường", "Cấp xã/phường", "Cấp tỉnh"])
        #expect(manifest.levels.map(\.topicIdRange) == [1...3, 4...6, 7...9])
    }

    /// The rejected grade 1 app pointed at `ioe2` (grade 2's content) by mistake.
    @Test func gradeOneRefreshesFromItsOwnFolder() throws {
        let urls = try ContentRepository.loadManifest(for: .g1).remoteURLs.values.map(\.absoluteString)
        #expect(urls.count == 6)
        #expect(urls.allSatisfy { $0.hasPrefix("https://hoangminhtiendev.github.io/ioe1/urls/") })
    }

    /// Offline fallback for grade 1: every bundled file decodes, 9 topics each.
    @Test func everyBundledGradeOneFileDecodes() async throws {
        let cacheRoot = URL.temporaryDirectory.appending(path: "GradeOneContentTests-\(UUID().uuidString)")
        let repository = ContentRepository(grade: .g1, cacheRoot: cacheRoot)
        #expect(try await repository.getChoosePhotoTopics().count == 9)
        #expect(try await repository.getCompleteSentenceTopics().count == 9)
        #expect(try await repository.getGrammarTopics().count == 9)
        #expect(try await repository.getMutiChoiceTopics().count == 9)
        #expect(try await repository.getPairGames().count == 9)
        #expect(try await !repository.getTests().isEmpty)
    }

    @Test func paywallAdvertisesEachGradesRealSize() throws {
        #expect(try ContentRepository.loadManifest(for: .g1).paywall == .init(qualifier: "hơn", questionCount: 7000))
        // Grade 3 has no override, so it keeps v2.2's "gần 10.000".
        #expect(try ContentRepository.loadManifest(for: .g3).paywall == nil)
    }

    // MARK: - Media cache

    @Test func gradeThreeKeepsTheLegacyMediaFolders() {
        #expect(Grade.g3.mediaCacheFolder == nil)
        #expect(Grade.g1.mediaCacheFolder == "g1")
    }

    /// Grade 1 and grade 3 both have an `apple.png` (339 file names overlap), so each grade
    /// caches into its own folder.
    @Test func gradesCacheMediaInSeparateFolders() throws {
        let photos = PhotoModelFileManager.instance
        let audios = AudioModelFileManager.instance
        defer {
            photos.gradeFolder = nil
            audios.gradeFolder = nil
        }

        photos.gradeFolder = Grade.g3.mediaCacheFolder
        audios.gradeFolder = Grade.g3.mediaCacheFolder
        let gradeThreePhoto = try #require(photos.getImagePath(key: "apple"))
        let gradeThreeAudio = try #require(audios.getAudioPath(key: "grammar-5"))
        #expect(gradeThreePhoto.path().hasSuffix("/downloaded_photos/apple.png"))
        #expect(gradeThreeAudio.path().hasSuffix("/downloaded_audios/grammar-5.mp3"))

        photos.gradeFolder = Grade.g1.mediaCacheFolder
        audios.gradeFolder = Grade.g1.mediaCacheFolder
        #expect(try #require(photos.getImagePath(key: "apple")).path().hasSuffix("/downloaded_photos/g1/apple.png"))
        #expect(try #require(audios.getAudioPath(key: "grammar-5")).path().hasSuffix("/downloaded_audios/g1/grammar-5.mp3"))
    }

    // MARK: - Switching grades

    @MainActor
    @Test func switchingGradeSwapsPoolsLevelsAndMediaFolder() async throws {
        let viewModel = ViewModel()
        defer {
            viewModel.switchGrade(to: .g3)
            viewModel.cancelTask()
        }
        viewModel.switchGrade(to: .g3)
        // Loading tries the remote copies first (6 s timeout), then the bundle.
        for _ in 0..<300 where !viewModel.poolsReady {
            try await Task.sleep(for: .milliseconds(50))
        }
        #expect(viewModel.poolsReady)
        #expect(viewModel.levels == ExamLevel.allCases)

        viewModel.switchGrade(to: .g1)
        #expect(viewModel.grade == .g1)
        #expect(viewModel.choosePhotoTopics.isEmpty)  // grade 3's pools are gone at once
        #expect(viewModel.levels == [.school, .district, .province])
        #expect(PhotoModelFileManager.instance.gradeFolder == "g1")
        #expect(AudioModelFileManager.instance.gradeFolder == "g1")
        for _ in 0..<300 where !viewModel.poolsReady {
            try await Task.sleep(for: .milliseconds(50))
        }
        #expect(viewModel.poolsReady)
        #expect(viewModel.choosePhotoTopics.count == 9)  // grade 1's topics, not grade 3's 12
    }
}
