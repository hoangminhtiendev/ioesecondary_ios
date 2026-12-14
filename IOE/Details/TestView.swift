//
//  TestView.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Created by Hoang Minh Tien on 2/4/25.
//

import SwiftUI

struct TestView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var viewModel: ViewModel
    @EnvironmentObject var router: Router
    /// Scores belong to the grade this test was generated for.
    private var scoreManager: TestScoreManager { .shared(for: viewModel.grade) }
    @State private var mixedArray: [MixedQuestionDataType] = []
    @State private var answers: [MixedAnswerDataType] = []
    @State private var currentQuestionIndex: Int = 0
    @State private var currentTestQuestions: [MixedQuestionDataType] = []
    @Environment(\.presentationMode) var presentationMode

    let test: Test
    let calledFromReview: Bool
    
    // ✅ Add these two
        @State private var timeRemaining: Int = 0
        @State private var timer: Timer? = nil
        @State private var startTime: Date = Date()
        @State private var testDuration: Int = 1800//1200 // 20 minutes default
    // ✅ Compute score from answered questions
    @State private var keyboardHeight: CGFloat = 0
    @State private var showResult = false
    @State private var showReview = false
    @State private var scoreChanged : Bool?
    
//    @State private var timeRemaining = 1800
//    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    
    @State private var showResultAlert: Bool = false
    @State private var showFinishConfirmation: Bool = false
    @State private var showHint: Bool = false
    // How this run compares with the saved best. Set in saveTestScore() *before*
    // recording, because afterwards the stored best already includes this run.
    @State private var recordStatus: TestRecordStatus = .firstAttempt
    // Question the key button is unlocked for: set whenever we *arrive* at a
    // question that is already done (strip tap, Next, auto-advance). Answering
    // the current question doesn't change the index, so it never unlocks it —
    // no key flash between answering and moving on.
    @State private var keyUnlockedIndex: Int? = nil
    
       var score: Int {
           viewModel.getScore()
//           viewModel.answeredQuestions.filter { $0 == true }.count
       }
    //Play background music
    
//    let testId: Int?
    //    @Binding var selectedChoiceIndex: Int?
    var body: some View {
//        let currentTestQuestions = test.questions
        Group{
            //            if currentTestQuestions.count > 0
            if currentTestQuestions.indices.contains(currentQuestionIndex){
                //
                switch currentTestQuestions[currentQuestionIndex]{
                case . choosePhoto(let choosePhotoSentence):
                    ChoosePhotoDetailView(currentScene: choosePhotoSentence, numberOfQuestions: currentTestQuestions.count, testId: nil, currentQuestionIndex: $currentQuestionIndex, answers: $answers, calledFromReview: false, wrongAnswerIndex: nil, calledFromTest: true, showFinishConfirmation: Binding<Bool?>(
                        get: { showFinishConfirmation },
                        set: { showFinishConfirmation = $0 ?? false }
                    ))
                case .completeSentence (let completeSentence):
                    CompleteSentenceDetailView(completeSentence: completeSentence, numberOfQuestion: currentTestQuestions.count, currentQuestionIndex: $currentQuestionIndex, answers: $answers, calledFromReview: false, calledFromTest: true, showFinishConfirmation: Binding<Bool?>(
                        get: { showFinishConfirmation },
                        set: { showFinishConfirmation = $0 ?? false }
                    ))
                        .padding(.bottom, keyboardHeight > 0 ? keyboardHeight + 10 : 0)
                case .grammar(let grammarSentence):
                    GrammarDetailView(grammar: grammarSentence, currentQuestionIndex: $currentQuestionIndex, answers: $answers, calledFromReview: false, numberOfQuestions: currentTestQuestions.count, calledFromTest: true, showFinishConfirmation: Binding<Bool?>(
                        get: { showFinishConfirmation },
                        set: { showFinishConfirmation = $0 ?? false }
                    ))
                case .multiChoice(let multiChoiceSentence):
                    MultiChoiceDetailView(multiChoice: multiChoiceSentence, numberOfQuestion: currentTestQuestions.count, testId: nil, currentQuestionIndex: $currentQuestionIndex, answers: $answers, calledFromReview: false, calledFromTest: true, showFinishConfirmation: Binding<Bool?>(
                        get: { showFinishConfirmation },
                        set: { showFinishConfirmation = $0 ?? false }
                    ))
                case .pairingGame(let pairingGame):
                    PairingGameDetailView(pairGame: pairingGame, numberOfQuestions: currentTestQuestions.count, currentQuestionIndex: $currentQuestionIndex, answers: $answers, calledFromReview: false, calledFromTest: true, showFinishConfirmation: Binding<Bool?>(
                        get: { showFinishConfirmation },
                        set: { showFinishConfirmation = $0 ?? false }
                    ))

                }
                
            }
            else{
                LoadingView()
//                Text("Empty 1")
            }
        }
        .background(
               Image("background_lesson")
                .resizable()
                .scaledToFill()
        )
//        .overlay(alignment: .bottomTrailing) {
//          
//            .padding(.bottom, keyboardHeight > 0 ? keyboardHeight + 80 : 80)
//        }
        // Kid alert instead of a system confirmationDialog: on iOS 26 the dialog is a
        // UIKit glass popover that hit Address Sanitizer stops on device.
        .kidAlert("Nộp bài thi", isPresented: $showFinishConfirmation, emoji: "📝",
                  message: finishConfirmationMessage(), tint: .blue,
                  buttons: finishConfirmationButtons())
//        .onReceive(timer) { _ in
//            if timeRemaining > 0{
//                timeRemaining -= 1
//            } else{
//                showResult.toggle()
//                questionViewModel.isTimeOver = true
//               
//            timeRemaining = 3000
////                score = 0
//            }
//        }
        // ✅ Pass real values
//                .showStatus(
//                    timeRemaining: timeRemaining,
//                    score: score,
//                    numberOfQuestions: currentTestQuestions.count,
//                    keyboardHeight: 0,
//                    currentQuestionIndex: $currentQuestionIndex, calledFromTest: router.callFromTest
//                )
                .showStatus(timeRemaining: timeRemaining, score: score, numberOfQuestions: currentTestQuestions.count, keyboardHeight: keyboardHeight, currentQuestionIndex: $currentQuestionIndex, calledFromTest: router.callFromTest,
                            showMusicButton: true, showFinishConfirmation: $showFinishConfirmation,
                            onShowHint: keyUnlockedIndex == currentQuestionIndex ? { showHint = true } : nil) {
                    // Lives inside the status bar so it is laid out next to the
                    // timer/buttons instead of overlapping them.
                    TopQuestionScrollView(currentQuestionIndex: $currentQuestionIndex, numberOfQuestions: currentTestQuestions.count)
                }
        //        .padding(.bottom, keyboardHeight > 0 ? keyboardHeight - 10 : 0)
                .onChange(of: currentQuestionIndex) { newIndex in
                    let isDone = viewModel.answeredQuestions.indices.contains(newIndex) && viewModel.answeredQuestions[newIndex] != nil
                    keyUnlockedIndex = isDone ? newIndex : nil
                }
                .onChange(of: router.shouldDismissToRoot) { shouldDismiss in
                    if shouldDismiss {
                        router.resetDismissFlag()
                        presentationMode.wrappedValue.dismiss()
                    }
                }
                // onReceive unsubscribes with the view; addObserver in onAppear leaked observers on every visit.
                .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { noti in
                    if let frame = noti.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect {
                        keyboardHeight = frame.height
                    }
                }
                .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
                    keyboardHeight = 0
                }
//        .showStatus(timeRemaining: 19, score: 19, numberOfQuestions: currentTestQuestions.count, keyboardHeight: 0, currentQuestionIndex: $currentQuestionIndex)
                .ignoresSafeArea()
                // Key button on an answered question (e.g. revisited from
                // TopQuestionScrollView). calledFromReview + onExitReview makes
                // Next on the last question just close the tray instead of
                // raising the practice result alert mid-test.
                .systemTrayView($showHint) {
                    if currentTestQuestions.indices.contains(currentQuestionIndex) {
                        HintView(currentQuestionIndex: $currentQuestionIndex, hint: currentTestQuestions[currentQuestionIndex].hint, result: viewModel.answeredQuestions[currentQuestionIndex] ?? false, numberOfQuestions: currentTestQuestions.count, answers: $answers, calledFromReview: true, onExitReview: { showHint = false })
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(.background)
                    }
                }

        // ✅ Theo dõi isTimeOver → hiện alert
        .onChange(of: viewModel.isTimeOver) { isOver in
            if isOver {
                stopTimer()
                saveTestScore()
                showResultAlert = true
            }
        }
        // ✅ Kid-friendly result card (replaces the plain system alert)
        .overlay {
            if showResultAlert {
                TestResultView(
                    summary: getResultSummary(),
                    onReview: {
                        showResultAlert = false
                        showReview = true
                    },
                    onExit: {
                        router.hidingTabBar = false
                        dismiss()
                    }
                )
            }
        }
        .fullScreenCover(isPresented: $showReview) {
            ReviewWrongAnswersView(/*questions: questions ?? [],*/ answers: answers ,dismiss: dismiss)
        }
        .navigationBarBackButtonHidden()
        .toolbar(.hidden, for: .navigationBar)
        .onAppear{
//            questionViewModel.isTimeOver = false
            viewModel.currentTest = test
            getQuestions()
            router.hidingTabBar = true
            router.callFromTest = true
            startTimer()
        }
        .onDisappear{
            viewModel.currentTest = nil
            viewModel.setupAnsweredQuestion()
            router.hidingTabBar = false
            router.callFromTest = false
            stopTimer()
        }
    }
    
    private func startTimer() {
            // Set however many seconds the test allows, e.g. 2 minutes per question
            startTime = Date()
            timeRemaining = testDuration //currentTestQuestions.count * 120
            timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
                if timeRemaining > 0 {
                    timeRemaining -= 1
                } else {
                    SoundManager.instance.playSound(sound: .endSound)
                    stopTimer()
//                    saveTestScore()
                    viewModel.isTimeOver = true
                }
            }
        }

        private func stopTimer() {
            timer?.invalidate()
            timer = nil
        }
    
    // Calculate how much time was actually used
    private func getTimeTaken() -> Int {
        return testDuration - timeRemaining
    }
    
    // Save the test score
    private func saveTestScore() {
        let score = viewModel.getScore()
        let timeTaken = getTimeTaken()
        if let previousScore = scoreManager.getScore(for: test.id) {
            recordStatus = score > previousScore.highestScore
                ? .newRecord
                : .notBeaten(best: previousScore.highestScore)
        } else {
            recordStatus = .firstAttempt
        }
        scoreManager.recordTestResult(
            testId: test.id,
            score: score,
            totalQuestions: currentTestQuestions.count,
            timeTaken: timeTaken
        )
    }
    
    private func finishConfirmationMessage() -> String {
        getNumberOfAnsweredQuestion() < test.questions.count
            ? "Bạn có chắc muốn nộp bài không? Bạn còn \(test.questions.count - getNumberOfAnsweredQuestion()) câu chưa làm. Thời gian còn lại: \(timeRemaining / 60) phút \(timeRemaining % 60) giây."
            : "Bạn đã hoàn thành bài thi trong \(getTimeTaken()/60) phút \(getTimeTaken() % 60) giây."
    }

    private func finishConfirmationButtons() -> [KidAlertButton] {
        var buttons = [
            KidAlertButton(title: "Nộp bài", icon: "paperplane.fill", color: .green) {
                SoundManager.instance.playSound(sound: .submitSound)
                finishTest()
            }
        ]
        if getNumberOfAnsweredQuestion() < test.questions.count {
            buttons.append(KidAlertButton(title: "Tiếp tục làm", icon: "pencil", color: .blue) {
                moveUndoneQuestionsToEnd()
            })
        }
        return buttons
    }

    // Everything the result card shows.
    private func getResultSummary() -> TestResultSummary {
        let answered = viewModel.answeredQuestions
        return TestResultSummary(
            correct: answered.count(where: { $0 == true }),
            wrong: answered.count(where: { $0 == false }),
            undone: answered.count(where: { $0 == nil }),
            score: viewModel.getScore(),
            maxScore: answered.count * 10,
            timeTaken: getTimeTaken(),
            record: recordStatus,
            isTimeOver: viewModel.isTimeOver
        )
    }
    
    // Finish test early (manual submission)
    private func finishTest() {
        stopTimer()
        saveTestScore()
//        viewModel.isTimeOver = true
        showResultAlert = true
    }
    
    // Stable-partition the test so answered questions keep their order up front
    // and undone ones are grouped at the end of TopQuestionScrollView, then jump
    // to the first undone one. Every index-aligned array (questions, answers,
    // answeredQuestions, review list) must be permuted together or the result
    // colors / review screen would point at the wrong question.
    private func moveUndoneQuestionsToEnd() {
        let count = currentTestQuestions.count
        guard count > 0,
              answers.count == count,
              viewModel.answeredQuestions.count >= count else { return }

        let indices = Array(0..<count)
        let doneIndices = indices.filter { viewModel.answeredQuestions[$0] != nil }
        let undoneIndices = indices.filter { viewModel.answeredQuestions[$0] == nil }
        guard !undoneIndices.isEmpty else { return }
        keyUnlockedIndex = nil

        let newOrder = doneIndices + undoneIndices
        if newOrder != indices {
            let reorderedQuestions = newOrder.map { currentTestQuestions[$0] }
            answers = newOrder.map { answers[$0] }
            viewModel.answeredQuestions = newOrder.map { viewModel.answeredQuestions[$0] }
            viewModel.allQuestionsForReview = reorderedQuestions
            if let currentTest = viewModel.currentTest {
                viewModel.currentTest = Test(id: currentTest.id, testTitle: currentTest.testTitle,
                                             testImageUrl: currentTest.testImageUrl, questions: reorderedQuestions)
            }
            currentTestQuestions = reorderedQuestions
        }
        currentQuestionIndex = doneIndices.count
    }

    private func getNumberOfAnsweredQuestion () -> Int {
        viewModel.answeredQuestions.count { $0 != nil}
    }
    
    func getQuestions(){
        currentQuestionIndex = 0
        viewModel.allQuestionsForReview = []
        viewModel.allQuestionsForReview = test.questions
        viewModel.setupAnsweredQuestion(numberOfQuestion: test.questions.count)
        currentTestQuestions = []
        currentTestQuestions = test.questions
        answers = []
        test.questions.forEach { question in
            switch question{
            case .multiChoice(_):
                answers.append(MixedAnswerDataType.multiChoice(100))
            case .grammar(_):
                answers.append(MixedAnswerDataType.grammar([""]))
            case .completeSentence(_):
                answers.append(MixedAnswerDataType.completeSentence([]))
            case .pairingGame(_):
                answers.append(MixedAnswerDataType.paringGame(["","","",""]))
            case .choosePhoto(_):
                answers.append(MixedAnswerDataType.choosePhoto(100))
            }
        }
    }
}



#Preview {
    TestView(test: testExamples[1], calledFromReview: false)
        .environmentObject(TriggerParicle())
        .environmentObject(ViewModel())
        .environmentObject(Router())
}
