//
//  HintView.swift
//  IOE
//
//  Created by Hoang Minh Tien on 28/1/25.
//

import SwiftUI

struct HintView: View {
    @AppStorage("showHintAfterSubmit") var showHintAfterSubmit = true
    @Binding var currentQuestionIndex: Int
    
    @Environment(\.dismiss) var dismiss
    let hint: String
    let result: Bool
//    let questions: [Question]
    let numberOfQuestions: Int
    @Binding var answers: [MixedAnswerDataType]
    @State private var showResult = false
    @State private var showReview = false
    @EnvironmentObject var questionViewModel:  ViewModel
    let calledFromReview: Bool
    // When reviewing wrong answers and this is the last one, tapping Next
    // should exit the whole review flow (back to TopicSlideView/TestView)
    // instead of looping back to the first reviewed question.
    var onExitReview: (() -> Void)? = nil
//    let test: Test?
//    @StateObject private var lastScoreManager = LastScoreManager.shared
    
    var body: some View {
        ZStack{
            VStack (spacing: 0){
                HStack(alignment: .center){
                    Button{dismiss()}
                    label:{
                        Image("back-view")
//                        Image(systemName: "xmark.circle.fill")
                            .resizable()
                            .scaledToFit()
                            .frame(width: DeviceType.scaled(50), height: DeviceType.scaled(50))
                            .foregroundStyle(.red)
                    }

                    Spacer()
                    Text("Key - Đáp án")
                        .font(.system(size: DeviceType.scaled(35), weight: .bold, design: .rounded))
                        .foregroundStyle(Color(hex:"#3b46aa"))
                    Spacer()
                    Button{
                        withAnimation {
                            if currentQuestionIndex < /*questions.count*/numberOfQuestions - 1{
                                currentQuestionIndex += 1
                                        dismiss()
                            }else {
    //                                    dismiss()
                                if !calledFromReview{
                                    showResult.toggle()
                                }else if let onExitReview{
                                    onExitReview()
                                }else{
                                    dismiss()
                                    currentQuestionIndex = 0

                                }
                            }
                        }
                        
                    } label:{
                        
                        Image("next")
//                        Image(systemName: "xmark.circle.fill")
                            .resizable()
                            .scaledToFit()
                            .frame(width: DeviceType.scaled(50), height: DeviceType.scaled(50))
                            .foregroundStyle(.red)
                    }
                }
                .padding(.horizontal)
                .padding(.top)
                ScrollView(showsIndicators: false){
                    VStack (spacing: 0){
                        AttributedText(hint)
//                        .font(.title)
                            .font(.system(size: DeviceType.scaled(25), weight: .regular, design: .rounded))
                        .foregroundStyle(Color(hex:"#3b46aa"))
//                        .foregroundColor(.primary)
                    }
                }
                .padding(.horizontal)
                // iPad: keep the explanation to a readable line length in the wide tray.
                .frame(maxWidth: DeviceType.isIPad ? 900 : nil)
//                .background(.green)
            }
        }
        .foregroundStyle(.primary)
        .showResultAlert(showResult: $showResult, showReview: $showReview, showHintAfterSumit: $showHintAfterSubmit, /*testId: testId,*/ calledFromReview: calledFromReview, answers: $answers, currentQuestionIndex: $currentQuestionIndex)
        .onChange(of: showResult){newValue in
//            if newValue{
//                if let testId = testId{
////                    lastScoreManager.addOrUpdateScore(testId: testId, lastScore: questionViewModel.getScore())
//                }
//                
//            }
        }
        .fullScreenCover(isPresented: $showReview) {
            ReviewWrongAnswersView(/*questions: questions, */answers: answers, dismiss: dismiss)
        }
    }
}


extension HintView{
    func showHint() -> some View{
        VStack (spacing: 0){
            Text(hint)
                .font(.title)
//            if !calledFromReview{
//                HStack{
//                    Button("Next"){
//                        withAnimation {
//                            if currentQuestionIndex < questions.count - 1{
//                                currentQuestionIndex += 1
//    //                                    dismiss()
//                            }else {
//    //                                    dismiss()
//                                showResult.toggle()
//                            }
//                        }
//                        
//                    }
//                    Button("Exit", role: .cancel){dismiss()}
//                }
//            }else{
//                if currentQuestionIndex < questions.count - 1{
//                    Button("Next"){
////                        print("calledFromReview next \(calledFromReview)")
//                        currentQuestionIndex += 1
//                        dismiss()
//                    }
//                }
//                else{
//                    HStack(spacing: 20){
//                        Button{
//                            dismiss()
////                            print("calledFromReview exit \(calledFromReview)")
//                        }label: {
//                            Text("Exit")
//                        }
//                        
//                        Button("Cancel", role: .cancel){}
//                    }
//                }
//            }
            
        }
        .buttonStyle(.borderedProminent)
        .padding(.horizontal)
    }
}

#Preview {
     @Environment(\.dismiss) var dismiss
    HintView(currentQuestionIndex: .constant(1), dismiss: _dismiss, hint: "This is <b>bold</b> and <u><i>italic</i></u> text.", result: true, numberOfQuestions: 5, answers: .constant([])/*, questionViewModel: ViewModel()*/, calledFromReview: true/*, testId: nil*/)
        .environmentObject(ViewModel())
//    HintView(showHintAfterSubmit: true, currentQuestionIndex: .constant(1), dismiss: _dismiss, hint: "ABCDDDDDD", result: true, questions: [], answers: .constant([]), showResult: true, showReview: true, questionViewModel: QuestionViewModel(), calledFromReview: true, testId: nil, lastScoreManager: lastScoreManager)
}

//#Preview {
//    @Environment(\.dismiss) var dismiss
//    HintView(showHintAfterSubmit: true, currentQuestionIndex: .constant(1), dismiss: _dismiss, hint: "abc", result: false, questions: [], answers: [], showResult: false, showReview: false, questionViewModel: QuestionViewModel(), calledFromReview: false)
//}
//#Preview{
//    ContentView(questionViewModel: QuestionViewModel())
//}
