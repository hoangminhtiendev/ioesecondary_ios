//
//  ViewModel.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Created by Hoang Minh Tien on 23/3/25.
//

import Foundation

@MainActor
final class ViewModel: ObservableObject{
    /// The grade whose content is loaded. Changed with `switchGrade(to:)`.
    @Published private(set) var grade: Grade = .legacy
    private(set) var content = ContentRepository(grade: .legacy)
    @Published var topics: [WordTopic] = []
    @Published var multiChoicetopics: [MultiChoiceTopic] = []
    @Published var pairGameTopics : [PairGameTopic] = []
    @Published var choosePhotoTopics: [ChoosePhotoTopic] = []
    @Published var grammarTopics: [GrammarTopic] = []
    @Published var completeSentenceTopics: [CompleteSentenceTopic] = []
    @Published var answeredQuestions = [Bool?](repeating: nil, count: 200)
    @Published var allTests : [Test] = []
//    @Published private(set) var allQuestions: [Question] = []
    @Published var currentTest: Test? = nil
    
    @Published var allQuestionsForReview: [MixedQuestionDataType] = []
    @Published var wrongAnswers: [MixedAnswerDataType] = []
    
    @Published var isTimeOver = false
    
    private var tasks: [Task<Void,Never>]  = []
    // ✅ Track loading state
    @Published var isLoading = false

    // A pool is ready once every question-type source has finished loading at
    // least once — matches what `fetchData()` populates.
    var poolsReady: Bool {
        !choosePhotoTopics.isEmpty
            && !pairGameTopics.isEmpty
            && !completeSentenceTopics.isEmpty
            && !grammarTopics.isEmpty
            && !multiChoicetopics.isEmpty
    }

//    init(){
//        self.fetchData()
//    }
//    func fetchData() {
//        let task = Task{
//            do{
//                topics = try await content.getTopics()
//                multiChoicetopics = try await content.getMutiChoiceTopics()
//                pairGameTopics = try await content.getPairGames()
//                choosePhotoTopics = try await content.getChoosePhotoTopics()
//                completeSentenceTopics = try await content.getCompleteSentenceTopics()
//                grammarTopics = try await content.getGrammarTopics()
//                allTests = try await content.getTests()
//            }catch{
//                print(error)
//            }
//        }
//        tasks.append(task)
//    }
    
    init(){
        // ✅ Don't fetch in init - let the app control when
        // self.fetchData()  // Remove this
    }
    
    // MARK: - Grade

    /// Loads `newGrade`'s content, dropping the previous grade's pools first so no screen
    /// ever mixes two grades. Calling it again for the current grade only loads what's missing.
    func switchGrade(to newGrade: Grade) {
        if newGrade != grade {
            cancelTask()
            isLoading = false
            grade = newGrade
            content = ContentRepository(grade: newGrade)
            PhotoModelFileManager.instance.gradeFolder = newGrade.mediaCacheFolder
            AudioModelFileManager.instance.gradeFolder = newGrade.mediaCacheFolder
            topics = []
            multiChoicetopics = []
            pairGameTopics = []
            choosePhotoTopics = []
            grammarTopics = []
            completeSentenceTopics = []
            allTests = []
            currentTest = nil
        }
        if !poolsReady { fetchData() }
    }

    /// This grade's exam levels, in manifest order (grade 1 has 3, grade 3 has 4).
    var levels: [ExamLevel] {
        content.manifest.levels.compactMap { ExamLevel(rawValue: $0.key) }
    }

    /// Questions in one generated test for the current grade (manifest `questionsPerTest`).
    var questionsPerTest: Int { content.manifest.testQuestionCount }

    /// Name, title and topic range of `level` in the current grade.
    func info(for level: ExamLevel) -> GradeManifest.Level? {
        content.manifest.levels.first { $0.key == level.rawValue }
    }

    // ✅ Optimized: Load all data in parallel with proper error handling
    func fetchData() {
        guard !isLoading else { return }  // Prevent duplicate fetches
        isLoading = true
        // Captured so a load that finishes after a grade switch can tell it's stale.
        let content = self.content

        let task = Task{
            // ✅ Check for fresher JSON online first (falls back to bundled files if unreachable/invalid)
            await content.updateTopicsFromServer()

            // ✅ Use async let for parallel loading
            async let topicsResult = content.getTopics()
            async let multiChoiceResult = content.getMutiChoiceTopics()
            async let pairGamesResult = content.getPairGames()
            async let choosePhotoResult = content.getChoosePhotoTopics()
            async let completeSentenceResult = content.getCompleteSentenceTopics()
            async let grammarResult = content.getGrammarTopics()
            async let testsResult = content.getTests()

            // Await everything before touching published state, so a grade switch
            // mid-load can't leave one grade's pools next to another's.
            let topicsValue = try? await topicsResult
            let multiChoiceValue = try? await multiChoiceResult
            let pairGamesValue = try? await pairGamesResult
            let choosePhotoValue = try? await choosePhotoResult
            let completeSentenceValue = try? await completeSentenceResult
            let grammarValue = try? await grammarResult
            let testsValue = try? await testsResult
            guard content === self.content else { return }

            // ✅ Each result is applied independently so one broken/missing
            // JSON file (e.g. a legacy topic file) can't take the rest down
            // with it — a single shared `do/catch` here previously meant any
            // one throw aborted every other assignment, including `allTests`.
            if let topicsValue { topics = topicsValue }
            else { print("❌ Error loading topics") }

            if let multiChoiceValue { multiChoicetopics = multiChoiceValue }
            else { print("❌ Error loading multiChoicetopics") }

            if let pairGamesValue { pairGameTopics = pairGamesValue }
            else { print("❌ Error loading pairGameTopics") }

            if let choosePhotoValue { choosePhotoTopics = choosePhotoValue }
            else { print("❌ Error loading choosePhotoTopics") }

            if let completeSentenceValue { completeSentenceTopics = completeSentenceValue }
            else { print("❌ Error loading completeSentenceTopics") }

            if let grammarValue { grammarTopics = grammarValue }
            else { print("❌ Error loading grammarTopics") }

            if let testsValue { allTests = testsValue }
            else { print("❌ Error loading allTests") }

            isLoading = false
        }
        tasks.append(task)
    }
    
    func setupAnsweredQuestion(numberOfQuestion: Int = 200){
        answeredQuestions = [Bool?](repeating: nil, count: numberOfQuestion)

    }
    
    func cancelTask(){
        tasks.forEach({$0.cancel()})
        tasks = []
    }
    func getResult() -> String{
        let trueAnswer = answeredQuestions.count(where: {$0 == true})
        let wrongAnswer = answeredQuestions.count(where: {$0 == false})
        let undone = answeredQuestions.count(where: {$0 == nil})
        return "Điểm thi: \(getScore()).\n Số câu trả lời đúng: \(trueAnswer).\n Số câu trả lời sai: \(wrongAnswer). \n Số câu chưa làm: \(undone)"
//        return "Number of true answers: \(trueAnswer).\n Number of wrong answers: \(wrongAnswer). \n Number of undone: \(undone)"
    }
    func getScore() -> Int{
        answeredQuestions.count(where: {$0 == true}) * 10
    }
  
    
//    func loadGame(){
//        Task{
//            do{
//                pairGameTopics = try await content.getGames()
//            }catch{
//                print("Error in loading games: \(error)")
//            }
//        }
//    }
}



