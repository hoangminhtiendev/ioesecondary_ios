//
//  TestGenerator.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Created by Hoang Minh Tien on 20/9/26.
//

import Foundation

enum TestGenerator {
    /// Builds a randomly-assembled `Test` for `level`, drawn from the 7 question-type
    /// pools carved out of the 5 topic sources loaded on `viewModel`, restricted to that
    /// level's slice of topic ids (from the grade's manifest) within each of those sources.
    ///
    /// `grammarTopics` and `multiChoicetopics` each hold two sub-types, so they're split
    /// into their own pools to make sure both sub-types show up evenly in every test:
    /// - grammar → `orderElement` (eraseFlag != 1, put the words in order) and
    ///   `removeElement` (eraseFlag == 1, remove the extra words)
    /// - multiChoice → `multiChoice` (4 choices) and `trueFalse` (2 choices)
    ///
    /// The result's `id` is set to `level.slotId` (not a real test id) so the existing
    /// `id`-keyed `TestScoreManager`/`TestView` code tracks scores per level tab for
    /// free, with no changes needed there.
    @MainActor
    static func makeTest(
        for level: ExamLevel,
        viewModel: ViewModel,
        numberOfQuestions: Int? = nil
    ) -> Test {
        // Defaults to the grade's manifest count (100 for grades 1–2, 200 for 3–5).
        let numberOfQuestions = numberOfQuestions ?? viewModel.questionsPerTest
        // A level missing from the manifest has no range, which falls back to every
        // topic below.
        let range = viewModel.info(for: level)?.topicIdRange
        let title = viewModel.info(for: level)?.name ?? level.tabItem.name

        // Falls back to the type's *full*, unfiltered set of topics when the level's
        // topic-id slice has no matching question — this happens whenever the loaded
        // JSON's topic ids don't line up with `range` (e.g. the bundled offline-fallback
        // JSON uses ids 1-9 while the live remote JSON uses 11-20), or when a sub-type
        // only exists in other levels' topics, so a tab never silently ends up without
        // a question type just because the id scheme shifted.
        func pool<Topic: Identifiable, Scene>(
            _ topics: [Topic],
            scenes: (Topic) -> [Scene],
            where isIncluded: (Scene) -> Bool = { _ in true }
        ) -> [Scene] where Topic.ID == Int {
            let matching = topics.filter { range?.contains($0.id) ?? false }.flatMap(scenes).filter(isIncluded)
            return matching.isEmpty ? topics.flatMap(scenes).filter(isIncluded) : matching
        }

        // One pool per question type, in the order they're listed in a test set
        // before shuffling. A type whose pool is empty (e.g. no true/false questions in
        // the loaded JSON yet) is simply left out and its share goes to the others.
        let pools: [[MixedQuestionDataType]] = [
            pool(viewModel.choosePhotoTopics, scenes: \.scenes, where: {$0.imageUrls != ["","",""]}).map(MixedQuestionDataType.choosePhoto),
            //choose text
            pool(viewModel.choosePhotoTopics, scenes: \.scenes, where: {$0.imageUrls == ["","",""]}).map(MixedQuestionDataType.choosePhoto),

            pool(viewModel.pairGameTopics, scenes: \.scenes).map(MixedQuestionDataType.pairingGame),
            pool(viewModel.completeSentenceTopics, scenes: \.scenes).map(MixedQuestionDataType.completeSentence),
            // orderElementPool
            pool(viewModel.grammarTopics, scenes: \.scenes, where: { $0.eraseFlag != 1 }).map(MixedQuestionDataType.grammar),
            // removeElementPool
            pool(viewModel.grammarTopics, scenes: \.scenes, where: { $0.eraseFlag == 1 }).map(MixedQuestionDataType.grammar),
            // multiChoicePool
            pool(viewModel.multiChoicetopics, scenes: \.scenes, where: { $0.choices.count != 2 }).map(MixedQuestionDataType.multiChoice),
            // trueFalsePool
            pool(viewModel.multiChoicetopics, scenes: \.scenes, where: { $0.choices.count == 2 }).map(MixedQuestionDataType.multiChoice)
        ].filter { !$0.isEmpty }

        guard !pools.isEmpty, numberOfQuestions > 0 else {
            return Test(id: level.slotId, testTitle: title, testImageUrl: "", questions: [])
        }

        // Samples without replacement for as long as possible — a question only repeats
        // once every other question of that type has already appeared once — so a thin
        // pool (e.g. `pairingGame`, with far fewer scenes per level than the other
        // types) still lets the test reach the full requested count instead of capping
        // the whole test down to that type's unique total.
        func sample<Element>(_ pool: [Element], count: Int) -> [Element] {
            guard !pool.isEmpty, count > 0 else { return [] }
            var result: [Element] = []
            result.reserveCapacity(count)
            while result.count < count {
                result.append(contentsOf: pool.shuffled().prefix(count - result.count))
            }
            return result
        }

        // Every type gets an equal share; when `numberOfQuestions` doesn't divide evenly
        // (200 over 8 types), a random handful of types get one extra question, which
        // ends up in a final, shorter set.
        let perType = numberOfQuestions / pools.count
        let extraTypes = Set(pools.indices.shuffled().prefix(numberOfQuestions % pools.count))
        let sampled = pools.indices.map { index in
            sample(pools[index], count: perType + (extraTypes.contains(index) ? 1 : 0))
        }

        // Arrange into sets of one question of each type, with the types shuffled
        // independently within each set.
        var questions: [MixedQuestionDataType] = []
        questions.reserveCapacity(numberOfQuestions)
        for index in 0..<(sampled.map(\.count).max() ?? 0) {
            var set = sampled.compactMap { index < $0.count ? $0[index] : nil }
            set.shuffle()
            questions.append(contentsOf: set)
        }

        return Test(id: level.slotId, testTitle: title, testImageUrl: "", questions: questions)
    }
}
