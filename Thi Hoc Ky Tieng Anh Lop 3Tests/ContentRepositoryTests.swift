//
//  ContentRepositoryTests.swift
//  Thi Hoc Ky Tieng Anh Lop 3Tests
//

import Foundation
import Testing
@testable import IOE

struct ContentRepositoryTests {

    /// A fresh, empty cache folder so tests never see real downloaded JSON.
    private func makeCacheRoot() -> URL {
        URL.temporaryDirectory.appending(path: "ContentRepositoryTests-\(UUID().uuidString)", directoryHint: .isDirectory)
    }

    @Test func gradeThreeManifestMatchesTheShippedLevels() throws {
        let manifest = try ContentRepository.loadManifest(for: .g3)
        #expect(manifest.grade == 3)
        #expect(manifest.levels.map(\.slotId) == ExamLevel.allCases.map(\.slotId))
        #expect(manifest.levels.map(\.key) == ExamLevel.allCases.map(\.rawValue))
        // v2.2's hard-coded ranges; grade 3 tests must keep drawing from the same topics.
        #expect(manifest.levels.map(\.topicIdRange) == [1...3, 4...6, 7...9, 10...12])
        #expect(manifest.levels.map(\.name) == ExamLevel.allCases.map(\.tabItem.name))
        // No custom titles: the screen keeps v2.2's "<name> Grade Test".
        #expect(manifest.levels.map(\.displayTitle) == ["School Grade Test", "District Grade Test", "Province Grade Test", "National Grade Test"])
        #expect(manifest.levels.map(\.icon) == ExamLevel.allCases.map(\.tabItem.imageName))
    }

    @Test func gradeThreeRemoteURLsAreUnchangedFromV22() throws {
        let manifest = try ContentRepository.loadManifest(for: .g3)
        let base = "https://hoangminhtiendev.github.io/ioe3/urls/"
        let expected: [ContentFile: String] = [
            .choosePhotoTopics: base + "choosePhotoTopics.json",
            .completeSentenceTopics: base + "completeSentenceTopics.json",
            .grammarTopics: base + "grammarTopics.json",
            .multiChoiceTopics: base + "multiChoiceTopics.json",
            .pairingGameTopics: base + "pairingGameTopics.json",
            .testTopics: base + "testTopics.json",
        ]
        #expect(manifest.remoteURLs.mapValues(\.absoluteString) == expected)
    }

    /// The offline fallback: every bundled grade 3 file must decode on its own.
    @Test func everyBundledGradeThreeFileDecodes() async throws {
        let repository = ContentRepository(grade: .g3, cacheRoot: makeCacheRoot())
        let words: [WordTopic] = try repository.loadBundled(.wordTopics)
        let multiChoice: [MultiChoiceTopic] = try repository.loadBundled(.multiChoiceTopics)
        let pairing: [PairGameTopic] = try repository.loadBundled(.pairingGameTopics)
        let choosePhoto: [ChoosePhotoTopic] = try repository.loadBundled(.choosePhotoTopics)
        let completeSentence: [CompleteSentenceTopic] = try repository.loadBundled(.completeSentenceTopics)
        let grammar: [GrammarTopic] = try repository.loadBundled(.grammarTopics)
        // `Test` clashes with Swift Testing's macro type, so let the fetcher infer it.
        let tests = try await repository.getTests()
        #expect(!words.isEmpty)
        #expect(multiChoice.count == 12)
        #expect(pairing.count == 12)
        #expect(choosePhoto.count == 12)
        #expect(completeSentence.count == 12)
        #expect(grammar.count == 12)
        #expect(!tests.isEmpty)
    }

    /// Every shipped manifest's levels must map to an `ExamLevel` with the same slot id,
    /// or that level's scores and free trial would land in another level's slot.
    @Test func everyShippedManifestUsesKnownLevelsAndSlots() throws {
        for grade in GradeStore.availableGrades() {
            let manifest = try ContentRepository.loadManifest(for: grade)
            #expect(manifest.grade == grade.number)
            #expect(!manifest.levels.isEmpty)
            for level in manifest.levels {
                let examLevel = try #require(ExamLevel(rawValue: level.key), "unknown level \(level.key) in \(grade)")
                #expect(examLevel.slotId == level.slotId)
            }
        }
    }

    @Test func gradeThreeShipsInThisBuild() {
        #expect(GradeStore.availableGrades().contains(.g3))
    }

    @Test func gradeThreeKeepsTheLegacyCacheFolder() {
        let root = makeCacheRoot()
        let repository = ContentRepository(grade: .g3, cacheRoot: root)
        #expect(repository.cachedFileURL(for: .grammarTopics) == root.appending(path: "grammarTopics.json"))
    }

    @Test func otherGradesGetTheirOwnCacheFolder() {
        let root = makeCacheRoot()
        let repository = ContentRepository(grade: .g1, cacheRoot: root)
        #expect(repository.cachedFileURL(for: .grammarTopics) == root.appending(path: "g1/grammarTopics.json"))
    }

    @Test func loadPrefersAValidCachedCopy() throws {
        let repository = ContentRepository(grade: .g3, cacheRoot: makeCacheRoot())
        let cached = #"[{"id": 99, "imageUrl": "", "text": "Cached", "scenes": []}]"#
        try Data(cached.utf8).write(to: repository.cachedFileURL(for: .grammarTopics))
        let topics: [GrammarTopic] = try repository.load(.grammarTopics)
        #expect(topics.map(\.id) == [99])
    }

    @Test func loadFallsBackToTheBundleWhenTheCacheIsInvalid() throws {
        let repository = ContentRepository(grade: .g3, cacheRoot: makeCacheRoot())
        try Data("not json".utf8).write(to: repository.cachedFileURL(for: .grammarTopics))
        let topics: [GrammarTopic] = try repository.load(.grammarTopics)
        #expect(topics.count == 12)
    }
}
