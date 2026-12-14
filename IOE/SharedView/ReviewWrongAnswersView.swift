//
//  ReviewWrongAnswersView.swift
//  IOE
//
//  Created by Hoang Minh Tien on 3/2/25.
//
//create a new questionarray -> process as usual
import SwiftUI

struct ReviewWrongAnswersView: View {
//    let questions: [MixedQuestionDataType]
    let answers: [MixedAnswerDataType]
    @State private var reviewedQuestions: [MixedQuestionDataType] = []
    @EnvironmentObject var viewModel: ViewModel
    @EnvironmentObject var router: Router
    @State private var wrongAnswerIndexes: [Int] = []
    @State private var currentQuestionIndex = 0
    @AppStorage("showHintAfterSubmit") var showHintAfterSubmit = true
    @Environment(\.dismiss) var dismiss2
    var dismiss: DismissAction
    @State private var reviewedAnswers: [MixedAnswerDataType] = []
    
    var body: some View {
        ZStack{
            if reviewedQuestions.count > 0 {
                switch reviewedQuestions[currentQuestionIndex]{
                case . choosePhoto(let choosePhotoSentence):
                    ChoosePhotoDetailView(currentScene: choosePhotoSentence, numberOfQuestions: reviewedQuestions.count, testId: nil, currentQuestionIndex: $currentQuestionIndex, answers: $reviewedAnswers, calledFromReview: true, wrongAnswerIndex: wrongAnswerIndexes, showFinishConfirmation: .constant(nil), onExitReview: exitReview)
                case .completeSentence (let completeSentence):
                    CompleteSentenceDetailView(completeSentence: completeSentence, numberOfQuestion: reviewedQuestions.count, currentQuestionIndex: $currentQuestionIndex, answers: $reviewedAnswers, calledFromReview: true, showFinishConfirmation: .constant(nil), onExitReview: exitReview)
                case .grammar(let grammarSentence):
                    GrammarDetailView(grammar: grammarSentence, currentQuestionIndex: $currentQuestionIndex, answers: $reviewedAnswers, calledFromReview: true, numberOfQuestions: reviewedQuestions.count, showFinishConfirmation: .constant(nil), onExitReview: exitReview)
                case .multiChoice(let multiChoiceSentence):
                    MultiChoiceDetailView(multiChoice: multiChoiceSentence, numberOfQuestion: reviewedQuestions.count, testId: nil, currentQuestionIndex: $currentQuestionIndex, answers: $reviewedAnswers, calledFromReview: true, showFinishConfirmation: .constant(nil), onExitReview: exitReview)
                case .pairingGame(let pairingGame):
                    PairingGameDetailView(pairGame: pairingGame, numberOfQuestions: reviewedQuestions.count, currentQuestionIndex: $currentQuestionIndex, answers: $reviewedAnswers, calledFromReview: true, showFinishConfirmation: .constant(nil), onExitReview: exitReview)
                }
            }
            VStack(spacing: 0){
                HStack(){ ScrollViewReader{ proxy in
                    ScrollView(.horizontal, showsIndicators: false){
                        HStack{
                            ForEach(0..<wrongAnswerIndexes.count, id:\.self) {index in
                                Spacer()
                                Circle()
                                    .fill(.blue)
                                    .frame(width: DeviceType.scaled(40), height: DeviceType.scaled(40))
                                    .overlay{
                                        Text("\(wrongAnswerIndexes[index] + 1)")
                                            .iPadOnly { $0.font(.title2.bold()) }
                                    }
                                    .padding(5)
                                    .overlay{
                                        if currentQuestionIndex == index {
                                            Circle()
                                                .stroke(lineWidth: 2)
                                                .foregroundStyle(.red)
                                                .padding(4)
                                        }
                                    }
//                                    .scaleEffect(index == currentQuestionIndex /*&& isBouncing*/  ? 1 : 0.8)
                                    .onTapGesture {
                                        currentQuestionIndex = index
//                                        print("wrongAnswerIndexes Current Ques Index: \(currentQuestionIndex)")
                                    }
                                    .id(index)
                            }
                        }
                    }
                    .onChange(of: currentQuestionIndex){ _ in
                        withAnimation{
                            proxy.scrollTo(currentQuestionIndex, anchor: .center)
                        }
                    }
                }
                .frame(minWidth: 100, maxWidth: DeviceType.isIPad ? 640 : 350)
                    
                }
                .frame(maxWidth:.infinity ,maxHeight: .infinity, alignment: .top)
                .padding(.top, DeviceType.isIPad ? 30 : 10)            }
        }
        .overlay(alignment: .topTrailing){
            VStack{
                Button{
                    exitReview()
                }label:{
                    Image("exit")
                        .resizable()
                        .scaledToFit()
                        .frame(width: DeviceType.scaled(50), height: DeviceType.scaled(50))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
//                    Image(systemName:"arrowshape.turn.up.backward.circle")
//                        .font(.largeTitle)
//                        .foregroundStyle(.red)
                }
//                Button{
//                    showHintAfterSubmit.toggle()
//                }label: {
//                    HStack (spacing: 1){
//                        Image(systemName: showHintAfterSubmit ? "lightbulb" : "lightbulb.slash")
//                            .foregroundStyle(.yellow)
//                            .font(.largeTitle)
//                            .padding()
//                    }
//                }
            }
            .padding(20)
            .padding(.top, DeviceType.isIPad ? 10 : 0)
        }
        .edgesIgnoringSafeArea(.all)
        .toolbar(.hidden, for: .tabBar)
        .navigationBarBackButtonHidden()
        .onAppear{
            currentQuestionIndex = 0
            print("review: \(reviewedQuestions)")
            for i in 0 ..< viewModel.answeredQuestions.count{
                if viewModel.answeredQuestions[i] == false {
                    wrongAnswerIndexes.append(i)
                    reviewedQuestions.append(viewModel.allQuestionsForReview[i])
                    reviewedAnswers.append(answers[i])
                }
            }
            print("review: edAnswers: \(reviewedQuestions)")
        }
    }
    
    // Fully exits the review flow, returning to whichever TopicSlideView/TestView
    // presented the original quiz — same as tapping the top-right exit button.
    private func exitReview() {
        currentQuestionIndex = 0

        // Reset router state
        router.hidingTabBar = false
        router.callFromTest = false
        // Clean up viewModel state
        viewModel.currentTest = nil
        viewModel.setupAnsweredQuestion()

        // Use router to coordinate dismissal back to the root
        router.shouldDismissToRoot = true
        // Dismiss the fullScreenCover
        dismiss2()
    }

    func currentQuestionColor(for currentQuest: Int, index: Int) -> Color{
        if let answered = viewModel.answeredQuestions[index]{
            if answered {
                return .green
            }else{
                return .red
            }
        }else{
            if currentQuest == index{
                return .purple
            }else{
                return .yellow
            }
        }
    }
}

//#Preview {
//    ReviewWrongAnswersView(questions: [Question(id: 1, questionType: .completeSentence, questionId: 1)], questionViewModel: QuestionViewModel(), dismiss:DismissAction)
//}
