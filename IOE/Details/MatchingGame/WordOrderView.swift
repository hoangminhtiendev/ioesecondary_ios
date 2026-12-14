////
////  MatchingGameView.swift
////  Ezy English
////
////  Created by Hoang Minh Tien on 3/11/24.
////
//
//import SwiftUI
////import AVFoundation
////import SpriteKit
//
//
//
//struct WordOrderView: View {
//    
//    @State private var dropZones = [CGRect](repeating: .zero, count: 4)
//    @State private var timeRemaining = 30
//    @State private var startPoint: CGPoint = .zero
//    @State private var endPoint: CGPoint = .zero
//    @State private var isDragging = false
//    let pairingTopic: OrderTopic
//    
//    @State private var shuffedQuestion = [String](repeating: "", count: 4)
//    @State private var answer = [String](repeating: "", count: 4)
//    @State private var isCardMoved = [Bool](repeating: false, count: 4)
//    
//    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
//    let manager = AudioModelFileManager.instance
//    
//    @Binding var currentQuestionIndex: Int
//    @State var answers: [MixedAnswerDataType] = []
//    //    @Environment(\.scenePhase) var scenePhase
//    let widthOfCard = UIScreen.main.bounds.width / 5
//    @State private var showHint: Bool = false
//    @AppStorage("showHintAfterSubmit") var showHintAfterSubmit = true
//    
//    @EnvironmentObject var questionViewModel: ViewModel
////    let questions: [Question]
//    @State private var showResult = false
//    @State private var showReview = false
//    @State private var showAlert = false
//    @State private var showDoneAlert = false
//    
//    let calledFromReview: Bool
//    let testId: Int?
//    //    @StateObject private var lastScoreManager = LastScoreManager.shared
//    @Environment(\.dismiss) var dismiss
//    //    @State private var refreshID = UUID()
//    //    @State private var trigger: Bool = false
//    @EnvironmentObject var triggerParticle: TriggerParicle
//    @State private var currentPairing: OrderQuestion = pairingTopics[0].pairingQuestions[0]
//    
//    var body: some View {
//        VStack(spacing: 10){
//            HStack(spacing: 10){
//                ForEach(0..<4){ number in
//                    MatchingCardView(title: answer[number], size: widthOfCard, isDragging: $isDragging, startPoint: $startPoint, endPoint: $endPoint)
//                        .overlay{
//                            GeometryReader{geo in
//                                Color.clear
//                                    .onAppear{
//                                        Task{
//                                            DispatchQueue.main.async {
//                                                dropZones[number] = geo.frame(in: CoordinateSpace.global)
//                                            }
//                                        }
//                                    }
//                            }
//                        }
//                        .onTapGesture {
//                            returnCard(at: number)
//                            SoundManager.instance.playSound(sound: .clickSound)
//                            HapticManager.instance.impact(style: .medium)
//                        }
//                }
//            }
//            HStack(spacing: 10){
//                ForEach(0..<4){number in
//                    MatchingCardView(title: shuffedQuestion[number], size: widthOfCard, isDragging: $isDragging, startPoint: $startPoint, endPoint: $endPoint, onChangedPosition: { location, title in
//                        bugMoved(location: location, name: title)
//                    }, onEnded: { location, title in
//                        cardDropped(location: location, index: number, name: title)
//                    })
//                    .onTapGesture {
//                        if let firstEmptyAnswer = findFirstEmptyIndex(){
//                            //                            print("firstEmptyAnswer: \(firstEmptyAnswer)")
//                            answer[firstEmptyAnswer] = shuffedQuestion[number]
//                            isCardMoved[number] = true
//                        }
//                        SoundManager.instance.playSound(sound: .clickSound)
//                        HapticManager.instance.impact(style: .medium)
//                    }
//                    .opacity(isCardMoved[number] ? 0 : 1)
//                }
//            }
//            
//            //            .id(refreshID)
//            Button{
//                
//                currentQuestionIndex += 1
//                //                if questionViewModel.answeredQuestions[currentQuestionIndex] != nil{
//                //                    if !calledFromReview{
//                //                        showDoneAlert.toggle()// = true
//                //                    }else{
//                //                        showHint = true
//                //                    }
//                //                }else{
//                //                    if checkComplete(){
//                //                        answers[currentQuestionIndex] = .wordOrder(answer)
//                //                            if answer.elementsEqual(orderQuestion.question){
//                //                                questionViewModel.answeredQuestions[currentQuestionIndex] = true
//                //                                triggerParticle.trigger = true
//                //        //                        print("Good job")
//                //                                if showHintAfterSubmit{
//                //                                    showHint = true
//                //                                }else{
//                //                                    if currentQuestionIndex < questions.count - 1{
//                //                                        withAnimation {
//                //                                            currentQuestionIndex += 1
//                //                                        }
//                //                                    }else if questions.count > 0{
//                //                                        showResult = true
//                //                                    }
//                //                                }
//                //                                SoundManager.instance.playSound(sound: .correctSound)
//                //                                HapticManager.instance.notification(type: .success)
//                //                            }else{
//                //                                questionViewModel.answeredQuestions[currentQuestionIndex] = false
//                //        //                        print("Wrong, the correct answer is \(orderQuestion.question.joined(separator: " "))")
//                //                                showHint = true // force show Hint if wrong
//                //                                SoundManager.instance.playSound(sound: .wrongSound)
//                //                                HapticManager.instance.notification(type: .error)
//                //                            }
//                //
//                //
//                //                    }else{
//                //                        HapticManager.instance.notification(type: .warning)
//                //                        if !calledFromReview{
//                //                            showAlert = true
//                //                        }
//                //                    }
//                //                }
//            }label: {
//                
//                //                TextSubmitButtonView(calledFromReview: calledFromReview, currentQuestionIndex: currentQuestionIndex, questionViewModel: questionViewModel)
//                //                    .frame(maxWidth: .infinity, alignment: .bottomTrailing)
//            }
//        }
//        
//        //        .sheet(isPresented: $showHint){
//        //            HintView(currentQuestionIndex: $currentQuestionIndex, hint: orderQuestion.hint, result:  answer.elementsEqual(orderQuestion.question), questions: questions, answers: answers, questionViewModel: questionViewModel, calledFromReview: calledFromReview, testId: testId)
//        //        }
//        //        .systemTrayView($showHint){
//        //            HintView(currentQuestionIndex: $currentQuestionIndex, hint: orderQuestion.hint, result:  answer.elementsEqual(orderQuestion.question), questions: questions, answers: $answers, questionViewModel: questionViewModel, calledFromReview: calledFromReview, testId: testId)
//        //                .frame(maxWidth: .infinity)
//        //                .frame(height: UIScreen.main.bounds.height / 2)
//        //                .background(.white)
//        //        }
//        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
//        //        .ignoresSafeArea()
//        .onChange(of: currentQuestionIndex){ _ in
//            answer = [String](repeating: "", count: 4)
//            isCardMoved = [Bool](repeating: false, count: 4)
//            showHint = false
//            //            trigger =  false
//        }
//        //        .onChange(of: orderQuestion, perform: { newValue in
//        ////            refreshID = UUID()
//        ////            trigger =  false
//        //            if !calledFromReview{
//        //                if questionViewModel.answeredQuestions[currentQuestionIndex] != nil{
//        //                    intialEmptyShuffleAndAnswered()
//        //                }else{
//        //                    shuffedQuestion = newValue.question.shuffled()
//        //                }
//        //            }else{
//        //                intialEmptyShuffleAndAnswered()
//        //            }
//        //        })
//        .onAppear{
//            if !calledFromReview{
//                if questionViewModel.answeredQuestions[currentQuestionIndex] != nil{
//                    intialEmptyShuffleAndAnswered()
//                    //                    shuffedQuestion = [String](repeating: "", count: 4)
//                    //                    switch answers[currentQuestionIndex]{
//                    //                    case .completeSentence(_):
//                    //                        answer = [String](repeating: "", count: 4)
//                    //                    case .multiChoice(_):
//                    //                        answer = [String](repeating: "", count: 4)
//                    //                    case .wordOrder(let answerArray):
//                    //                        answer = answerArray
//                    //                    }
//                }else{
//                    //                    shuffedQuestion = orderQuestion.question.shuffled()
//                }
//            }else{
//                intialEmptyShuffleAndAnswered()
//                //                shuffedQuestion = [String](repeating: "", count: 4)
//                //                switch answers[currentQuestionIndex]{
//                //                case .completeSentence(_):
//                //                    answer = [String](repeating: "", count: 4)
//                //                case .multiChoice(_):
//                //                    answer = [String](repeating: "", count: 4)
//                //                case .wordOrder(let answerArray):
//                //                    answer = answerArray
//                //                }
//            }
//        }
//        .sheet(isPresented: $showReview) {
//            //            ReviewWrongAnswersView(questions: questions, questionViewModel: questionViewModel, dismiss: dismiss)
//            //            ReviewWrongAnswersView(questions: questions, answers: answers, questionViewModel: questionViewModel, dismiss: dismiss)
//        }
//        
//        .alert("Bạn chưa hoàn thành", isPresented: $showAlert, actions: {
//            Button("OK"){}
//        }, message: {
//            Text("Hãy sắp xếp tất cả các ô để hoàn thành.")
//        })
//        .showResultAlert(showResult: $showResult, showReview: $showReview, showHintAfterSumit: $showHintAfterSubmit/*, questionViewModel: questionViewModel*/, testId: testId, calledFromReview: calledFromReview, answers: $answers, currentQuestionIndex: $currentQuestionIndex)
//        .showSubmitedAlert(showDoneAlert: $showDoneAlert, currentQuestionIndex: $currentQuestionIndex, showResult: $showResult, calledFromReview: calledFromReview, numberOfQuestions:pairingTopic.pairingQuestions.count/*, questions: questions*/, hint: currentPairing.hint,answers: $answers, testId: testId/*, questionViewModel: questionViewModel*/)
//        .onChange(of: showResult){newValue in
//            if newValue{
//                if let testId = testId{
//                    //                    lastScoreManager.addOrUpdateScore(testId: testId, lastScore: questionViewModel.getScore())
//                }
//            }
//        }
//        //        .background(Color.red)
//        //        .background(BackGroundView(image: .bg42))
//        
//        
//    }
//}
//
//extension WordOrderView{
//    func intialEmptyShuffleAndAnswered(){
//        shuffedQuestion = [String](repeating: "", count: 4)
//        switch answers[currentQuestionIndex]{
//        case .completeSentence(_):
//            answer = [String](repeating: "", count: 4)
//        case .multiChoice(_):
//            answer = [String](repeating: "", count: 4)
//        case .wordOrder(let answerArray):
//            answer = answerArray
//        case .paringGame(_):
//            answer = [String](repeating: "", count: 4)
//        case .choosePhoto(_):
//            answer = [String](repeating: "", count: 4)
//        }
//    }
//    
//    private func checkComplete() -> Bool{
//        //        print("Answer checkComplete: \(answer.count(where: {$0 != ""}))")
//        return answer.count(where: {$0 == ""}) == 0
//        
//    }
//    func bugMoved(location: CGPoint, name: String) -> DragState{
//        //        print(dropZones)
//        //        print(location)
//        if let _ = dropZones.firstIndex(where: {$0.contains(location)}){
//            return .matched
//            
//        }else{
//            return .undefined
//        }
//    }
//    func cardDropped(location: CGPoint, index: Int, name: String){
//        if let dropCard = dropZones.firstIndex(where: {$0.contains(location)}){
//            if answer[dropCard] == ""{
//                answer[dropCard] = name
//                isCardMoved[index] = true
//                print(answer[index])
//            }
//        }
//    }
//    
//    func returnCard(at answerIndex: Int){
//        if let index = shuffedQuestion.firstIndex(where: {$0.elementsEqual(answer[answerIndex])}){
//            isCardMoved[index] = false
//            answer[answerIndex] = ""
//        }
//    }
//    
//    func goToNextLevle(nextLevel: Int){
//        //        isLoading = false
//        timeRemaining = 30
//    }
//    
//    
//    func reStartGame(){
//        //        isLoading = false
//        timeRemaining = 30
//        
//    }
//    
//    func startGame(){
//        timeRemaining = 30
//        
//    }
//    
//    func findFirstEmptyIndex() -> Int?{
//        return answer.firstIndex(where: {$0.elementsEqual("")})
//    }
//}
//
//#Preview {
//    //    WordOrderView(orderQuestion: OrderQuestion(id: 1, question: ["I really","need","some black black no sugar no ice", "coffee"], hint: "The general structure is: Subject + Verb"), currentQuestionIndex: .constant(1), answers: .constant([.wordOrder(["a", "c"])]),  questions: [], calledFromReview: false, testId: nil)
//    //        .environmentObject(ViewModel())
//    WordOrderView(
//        pairingTopic: pairingTopics[0],
//        currentQuestionIndex: .constant(1),
//        calledFromReview: false,
//        testId: nil
//    )
//    .environmentObject(ViewModel())
//}
//
