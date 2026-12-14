//
//  SubmitedModifier.swift
//  IOE
//
//  Created by Hoang Minh Tien on 28/2/25.
//

import SwiftUI

struct SubmitedModifier: ViewModifier{
    @Binding var showDoneAlert: Bool
    @Binding var currentQuestionIndex: Int
    @Binding var showResult: Bool
    let calledFromReview: Bool
//    let questions: [Question]
    let numberOfQuestions: Int
    let hint: String
    @Binding var answers: [MixedAnswerDataType]
    let testId: Int?
    @Binding var showHint: Bool
    @EnvironmentObject var questionViewModel: ViewModel
    func body(content: Content) -> some View {
        content
            .kidAlert("Đã nộp bài", isPresented: $showDoneAlert, emoji: "📮",
                      message: "Câu này không làm lại được nữa nhé!", tint: .green, buttons: buttons)
    }

    private var buttons: [KidAlertButton] {
        var buttons = [KidAlertButton.ok]
        if !calledFromReview {
            if currentQuestionIndex < /*questions.count*/numberOfQuestions - 1 {
                buttons.append(KidAlertButton(title: "Câu tiếp theo", icon: "arrow.right", color: .blue) {
                    currentQuestionIndex += 1
                })
            } else {
                buttons.append(KidAlertButton(title: "Xem kết quả", icon: "star.fill", color: .orange) {
                    showResult.toggle()
                })
            }
            buttons.append(KidAlertButton(title: "Xem đáp án", icon: "key.fill", color: .purple) {
                showHint.toggle()
            })
        }
        return buttons
    }
}

extension View{
    func showSubmitedAlert(showDoneAlert: Binding<Bool>, currentQuestionIndex: Binding<Int>, showResult: Binding<Bool>, calledFromReview: Bool, numberOfQuestions: Int, hint: String, answers: Binding<[MixedAnswerDataType]>, testId: Int?, showHint: Binding<Bool>/*, questionViewModel: ViewModel*/) -> some View{
        self.modifier(SubmitedModifier(showDoneAlert: showDoneAlert, currentQuestionIndex: currentQuestionIndex, showResult: showResult, calledFromReview: calledFromReview, numberOfQuestions: numberOfQuestions/*, questions: questions*/, hint: hint, answers: answers, testId: testId, showHint: showHint/*, questionViewModel: questionViewModel*/))
    }
}
