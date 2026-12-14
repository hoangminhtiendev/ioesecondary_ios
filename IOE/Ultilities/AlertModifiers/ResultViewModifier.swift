//
//  ResultViewModifier.swift
//  IOE
//
//  Created by Hoang Minh Tien on 28/2/25.
//

import SwiftUI

struct ResultAlertViewModifier: ViewModifier {
    @Binding var showResult: Bool
    @Binding var showReview: Bool
    @Binding var showHintAfterSubmit: Bool
    @EnvironmentObject var viewModel: ViewModel
//    let testId: Int?
    let calledFromReview: Bool
//    @State private var test: Test?
    @Environment(\.dismiss) var dismiss
    @State private var shouldNavigate = false
    @Binding var answers: [MixedAnswerDataType]
    @Binding var currentQuestionIndex: Int
    @EnvironmentObject var router: Router
//    let test: Test?
//    var doItAgain: (()->())
    // Computed (not body-local `let`s) so the alert reads them when it opens,
    // after the last answer has been saved.
    private var correct: Int { viewModel.answeredQuestions.count(where: { $0 == true }) }
    private var wrongAnswer: Int { viewModel.answeredQuestions.count(where: { $0 == false }) }
    private var undone: Int { viewModel.answeredQuestions.count(where: { $0 == nil }) }
    private var tier: ResultTier { ResultTier(correct: correct, total: viewModel.answeredQuestions.count) }

    func body(content: Content) -> some View {
        content
            .kidAlert(tier.title, isPresented: $showResult, message: tier.subtitle,
                      badge: ("🏁 Kết quả", .green), tint: tier.color, celebrate: tier.stars == 3,
                      buttons: resultButtons(wrongAnswer: wrongAnswer)) {
                ResultScoreBadge(tier: tier, score: viewModel.getScore(), maxScore: viewModel.answeredQuestions.count * 10)
            } extra: {
                ResultStatChips(correct: correct, wrong: wrongAnswer, undone: undone)
            }
    }

    private func resultButtons(wrongAnswer: Int) -> [KidAlertButton] {
        var buttons = [
            // Exit to main screen button
            KidAlertButton(title: "Thoát", icon: "house.fill", color: .orange) {
                router.shouldDismissToRoot = true  // Set flag
            }
        ]
        // Review wrong answers button
        if !calledFromReview && wrongAnswer > 0 {
            buttons.append(KidAlertButton(title: "Xem câu sai", icon: "book.fill", color: .green) {
                showReview.toggle()
                showHintAfterSubmit = true
            })
        }
        // Do it again button
        if viewModel.currentTest != nil {
            buttons.append(KidAlertButton(title: "Làm lại", icon: "arrow.counterclockwise", color: .blue) {
                doItAgain()
            })
        }
        // Close/OK button
        buttons.append(KidAlertButton(title: wrongAnswer > 0 ? "Đóng" : "OK",
                                      icon: wrongAnswer > 0 ? "xmark" : "hand.thumbsup.fill",
                                      color: .purple))
        return buttons
    }

    private func doItAgain() {
        guard let currentTest = viewModel.currentTest else { return }
        currentQuestionIndex = 0
        viewModel.allQuestionsForReview = []
        viewModel.allQuestionsForReview = currentTest.questions
        viewModel.setupAnsweredQuestion(numberOfQuestion: currentTest.questions.count)
        answers = []
        currentTest.questions.forEach { question in
            switch question {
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

extension View{
    func showResultAlert(showResult: Binding<Bool>, showReview:  Binding<Bool>, showHintAfterSumit:  Binding<Bool>, /*questionViewModel: QuestionViewModel,*/ /*testId: Int?, */ calledFromReview: Bool, answers: Binding<[MixedAnswerDataType]>, currentQuestionIndex: Binding<Int>) -> some View{
        self.modifier(ResultAlertViewModifier(showResult: showResult, showReview: showReview, showHintAfterSubmit: showHintAfterSumit, /*questionViewModel: questionViewModel,*/ /*testId: testId,*/ calledFromReview: calledFromReview, answers: answers, currentQuestionIndex: currentQuestionIndex))
    }
}
