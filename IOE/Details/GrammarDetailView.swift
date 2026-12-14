//
//  GrammarDetailView.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Created by Hoang Minh Tien on 3/4/25.
//

import SwiftUI

struct GrammarDetailView: View {
    @Environment(\.dismiss) var dismiss
    @AppStorage("showHintAfterSubmit") var showHintAfterSubmit = true
    @EnvironmentObject var viewModel: ViewModel
    @EnvironmentObject var  triggerParticle:  TriggerParicle
    // Selected chip positions in `tags`, in tap order; the answer words are derived from them
    // so duplicate words in `tags` stay distinguishable.
    @State private var selectedIndices: [Int] = []
    private var userAnswer: [String] {
        selectedIndices.compactMap { tags.indices.contains($0) ? tags[$0] : nil }
    }
    let grammar: Grammar
    @Binding var currentQuestionIndex: Int
    @Binding var answers: [MixedAnswerDataType]
    let calledFromReview: Bool
    let numberOfQuestions: Int
    @State private var finishAlert = false
    @State private var showAlert = false

    @State private var tags: [String] = []
    @State private var showResult = false
    @State private var showReview = false
    @State private var testId: Int? = nil
    @State private var showHint: Bool = false
    @State private var showUndoneAlert: Bool = false
    @State private var showDoneAlert = false
    @State private var showTooManyWordsAlert = false
    @State private var showTooFewWordsAlert = false
    // Position of the assembled-answer text, tracked live so the celebration bursts
    // from there instead of the submit button.
    @State private var answerTextOrigin: CGPoint?
    var calledFromTest: Bool = false
    @Binding var showFinishConfirmation: Bool?
    var onExitReview: (() -> Void)? = nil


    var body: some View {
        //        VStack{
        //            Text(grammar.question)
        //                .onAppear{
        //                    print("answer: \(viewModel.answeredQuestions)")
        //                }
        //        }
        VStack (alignment: .center){
            HStack{
                AttributedText(grammar.question)
                    .font(.system(size: DeviceType.scaled(28), /*weight: .medium,*/ design: .rounded))
                    .foregroundStyle(Color(hex:"#3b46aa"))
                
                if grammar.audioUrl != ""{
                    DownloadingImageView(url: "", key: "None", audioUrl: grammar.audioUrl, audioKey: "grammar-\(grammar.id)")
                        .frame(width: DeviceType.scaled(100), height: DeviceType.scaled(100))
                }
            }
            // "Remove the Extras": the instruction stays on top and removed words collect below the chips.
            if isEraseMode{
                if viewModel.answeredQuestions[currentQuestionIndex] == nil{
                    instructionText
                }
            }else{
                answerSection
            }

            ChipsView(tags: tags, selectedIndices: $selectedIndices, hidesSelected: isEraseMode,
                      maxSelection: requiredWordCount, onSelectionLimitReached: {
                HapticManager.playError()
                showTooManyWordsAlert = true
            }) { tag, isSelected in
                //custom view
                ChipView(tag, isSelected: isSelected)
            } didChangeSelection: { selection in
                print(selection)
                SoundManager.instance.playSound(sound: .clickSound)
            }
            // ChipsView keeps its own selection state; a new identity per question resets it.
            .id("grammar_\(grammar.id)")
            .disabled(viewModel.answeredQuestions[currentQuestionIndex] != nil)
            // iPad: a fixed cap plus side padding rather than 80% of the launch-time screen,
            // which would overflow after rotating from landscape to portrait.
            .frame(maxWidth: DeviceType.isIPad ? 900 : UIScreen.main.bounds.size.width * 0.8, alignment: .center)
            .padding(DeviceType.scaled(10))
            .background(.gray.opacity(0.1),  in: .rect(cornerRadius: 20))
            .padding(.horizontal, DeviceType.isIPad ? 40 : 0)

            if isEraseMode{
                answerSection
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        //            .id("grammar-\(grammar.id)")
        //            .navigationTitle("Chips Selections")
        .overlay(alignment: .bottomTrailing){
            Button{
                if !calledFromReview{
                    if viewModel.answeredQuestions[currentQuestionIndex] == nil{
                        // A partial answer can't be submitted; an empty one still falls through to "Chưa làm".
                        if !userAnswer.isEmpty && userAnswer.count < requiredWordCount{
                            HapticManager.playError()
                            showTooFewWordsAlert = true
                        }else if !userAnswer.isEmpty{
                            viewModel.answeredQuestions[currentQuestionIndex] =
                            grammar.eraseFlag == 1 ?  userAnswer.sorted() == grammar.correctAnswer.sorted() :
                            userAnswer.elementsEqual(grammar.correctAnswer)
                            if viewModel.answeredQuestions[currentQuestionIndex] ?? false{
//                                if !calledFromTest{
                                    triggerParticle.celebrate(origin: answerTextOrigin)
//                                }
                                SoundManager.instance.playSound(sound: .correctSound)
                                HapticManager.playSuccess()
                            } else{
                                SoundManager.instance.playSound(sound: .wrongSound)
                                HapticManager.playError()
                            }
                            answers[currentQuestionIndex] = .grammar(userAnswer)
                            // Tests never show the hint tray, so they must always advance here —
                            // otherwise (showHintAfterSubmit on) the Next tap does nothing.
                            if !showHintAfterSubmit || calledFromTest{
                                if viewModel.answeredQuestions[currentQuestionIndex] == true {
                                    //                                        SoundManager.instance.playSound(sound: .correctSound)
                                    //                                        HapticManager.playSuccess()
                                    if currentQuestionIndex < numberOfQuestions - 1{
//                                        if !calledFromTest{
                                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
                                                withAnimation {
                                                    currentQuestionIndex += 1
                                                }
                                            }
//                                        }else {
//                                            withAnimation {
//                                                currentQuestionIndex += 1
//                                            }                                                    }
                                        
                                    }else{// if !calledFromTest{
                                        if !calledFromTest{
                                            showResult.toggle()
                                            //                            if let testId = testId{
                                            //                                lastScoreManager.addOrUpdateScore(testId: testId, lastScore: questionViewModel.getScore())
                                            //                            }
                                        }else {
                                            showFinishConfirmation = true
                                        }
                                    }
                                }else{
                                    //                                        SoundManager.instance.playSound(sound: .wrongSound)
                                    //                                        HapticManager.playError()
                                    if !calledFromTest {
                                        showHint.toggle()
                                    } else{
                                        if currentQuestionIndex < numberOfQuestions - 1{
                                            
                                            currentQuestionIndex += 1
                                            
                                        }else {
                                            if !calledFromTest{
                                                showResult.toggle()
                                                //                            if let testId = testId{
                                                //                                lastScoreManager.addOrUpdateScore(testId: testId, lastScore: questionViewModel.getScore())
                                                //                            }
                                            }else {
                                                showFinishConfirmation = true
                                            }
                                        }
                                    }
                                }
                            }else if !calledFromTest{
                                showHint.toggle()
                            }
                        }else{
                            if currentQuestionIndex < numberOfQuestions - 1 {
//                                showDoneAlert.toggle()
                                showAlert.toggle()

                            } else if calledFromTest {
                                showFinishConfirmation = true
                            }
                            
                        }
                    }else{
                        //                            showDoneAlert.toggle()
                        //                            print("da lam roi, khong lam lai duoc")
                        if currentQuestionIndex < numberOfQuestions - 1 {
//                            showDoneAlert.toggle()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                                    withAnimation {
                                    currentQuestionIndex += 1
                                    }
                                }
                        } else if calledFromTest {
                            showFinishConfirmation = true
                        }
                    }
                }else if !calledFromTest{
                    showHint.toggle()
                    //                        print("showHInt: \(showHint)")
                }
                //                userAnswer = []
            }label: {
                TextSubmitButtonView(calledFromReview: calledFromReview, currentQuestionIndex: currentQuestionIndex, numberOfQuestion: numberOfQuestions)
                //                        .frame(maxWidth: .infinity, alignment: .bottomTrailing)
            }
            .kidAlert("Hoàn thành!", isPresented: $finishAlert, emoji: "🏁",
                      message: "Bạn đã làm xong rồi. Giỏi quá!", tint: .green)
            .kidAlert("Chưa hoàn thành", isPresented: $showUndoneAlert, emoji: "🧩",
                      message: isEraseMode ? "Bỏ chữ/từ thừa để tạo thành từ/câu có nghĩa!" : "Sắp xếp chữ/từ để tạo thành từ/câu có nghĩa!", tint: .orange)
        }
        .ignoresSafeArea()
        .onAppear{
            //            print("CurrentQuestionIndex for Test2 : \(currentQuestionIndex)")
           
            tags = grammar.eraseFlag == 1 ? grammar.scramble : grammar.scramble.shuffled()
            
        }
        //        .onChange(of: currentQuestionIndex) { newValue in
        //            userAnswer = []
        //            tags = grammar.scramble.shuffled()
        //        }
        // Use `newValue`, not `grammar`: inside this closure `grammar` can still be the previous question.
        .onChange(of: grammar) {  newValue in
            selectedIndices = []
            let newTags = newValue.eraseFlag == 1 ? newValue.scramble : newValue.scramble.shuffled()
            tags = newTags
            print("question: \(newValue.question)")
            print("tags - correctAnswer: \(newTags) - \(newValue.correctAnswer)")
        }
        .kidAlert("Bạn chưa làm câu này", isPresented: $showAlert, emoji: "✏️",
                  message: isEraseMode ? "Bỏ chữ/từ thừa để tạo thành từ/câu có nghĩa!" : "Sắp xếp chữ/từ để tạo thành từ/câu có nghĩa!", tint: .orange)
        .kidAlert("Đủ từ rồi!", isPresented: $showTooManyWordsAlert, emoji: "✋",
                  message: "Câu này chỉ cần \(isEraseMode ? "loại bỏ " : "chọn") \(requiredWordCount) từ. Bấm vào một từ đã chọn để bỏ ra, rồi chọn từ khác nhé.",
                  tint: .blue)
        .kidAlert("Chưa \(isEraseMode ? "loại bỏ " : "chọn") đủ từ", isPresented: $showTooFewWordsAlert, emoji: "🔢",
                  message: "Bạn đã \(isEraseMode ? "loại bỏ " : "chọn") \(userAnswer.count)/\(requiredWordCount) từ. Hãy \(isEraseMode ? "loại bỏ " : "chọn") thêm \(max(requiredWordCount - userAnswer.count, 0)) từ nữa nhé.",
                  tint: .orange)
        .showResultAlert(showResult: $showResult, showReview: $showReview, showHintAfterSumit: $showHintAfterSubmit, /*testId: testId,*/ calledFromReview: calledFromReview, answers: $answers, currentQuestionIndex: $currentQuestionIndex)
        .systemTrayView($showHint){
            HintView(currentQuestionIndex: $currentQuestionIndex, hint: grammar.hint, result: viewModel.answeredQuestions[currentQuestionIndex] ?? false/*, questions: questions*/, numberOfQuestions: numberOfQuestions, answers: $answers/*,questionViewModel: questionViewModel*/, calledFromReview: calledFromReview, onExitReview: onExitReview/*, testId: testId*/)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(.background)
        }
        .showSubmitedAlert(showDoneAlert: $showDoneAlert, currentQuestionIndex: $currentQuestionIndex, showResult: $showResult, calledFromReview: calledFromReview, numberOfQuestions: numberOfQuestions, /*questions: questions, */hint: grammar.hint,answers: $answers, testId: testId, showHint: $showHint/*, questionViewModel: questionViewModel*/)
        .fullScreenCover(isPresented: $showReview) {
            ReviewWrongAnswersView(/*questions: questions ?? [],*/ answers: answers ,dismiss: dismiss)
        }
        .navigationBarBackButtonHidden()
    }

    private var isEraseMode: Bool { grammar.eraseFlag == 1 }
    /// How many chips make a full answer — the words to arrange, or the extras to remove in erase mode.
    private var requiredWordCount: Int { grammar.correctAnswer.count }

    private var instructionText: some View {//Remove the Extras
        Text(isEraseMode ? "" : "Put the words in order. Extra words may be included.")
            .font(.system(size: DeviceType.scaled(20), weight: .medium))
            .italic()
            .foregroundStyle(Color.gray)
    }

    /// The assembled answer (or the submitted one). Sits above the chips normally, below them in erase mode.
    private var answerSection: some View {
        Group {
            if viewModel.answeredQuestions[currentQuestionIndex] == nil/* && !calledFromReview*/{
                VStack(spacing: 12){
                    if userAnswer.isEmpty && !isEraseMode{
                        instructionText
                    }
                    // One box per word of the correct answer, so the user knows how many chips to pick.
                    // Tapping a capsule removes the word; ChipsView shares `selectedIndices`, so its chip unselects too.
                    AnswerWordsView(words: userAnswer, showRemoveMark: isEraseMode, onTapWord: { index in
                        // `userAnswer` skips stale positions, so map the tapped word back to its slot in
                        // `selectedIndices`. A capsule that is still fading out keeps its old index and can be
                        // tapped again (easy on slower devices) — ignore it instead of crashing in remove(at:).
                        let positions = selectedIndices.indices.filter { tags.indices.contains(selectedIndices[$0]) }
                        guard positions.indices.contains(index) else { return }
                        SoundManager.instance.playSound(sound: .clickSound)
                        _ = withAnimation(.easeInOut(duration: 0.2)) {
                            selectedIndices.remove(at: positions[index])
                        }
                    }, slotCount: requiredWordCount)
                    .trackAnswerOrigin(into: $answerTextOrigin)
                }
            }else{
                if currentQuestionIndex < answers.count {
                    AnsweredString(answer: answers[currentQuestionIndex], showRemoveMark: isEraseMode)
                } else {
                    Text("No answer available \(currentQuestionIndex)")
                }
            }
        }
        .font(.system(size: DeviceType.scaled(28), weight: .bold, design: .rounded))
        .foregroundStyle(Color(hex:"#3b46aa"))
    }

    @ViewBuilder
    func ChipView(_ tag: String, isSelected: Bool) -> some View{
        HStack(spacing: 10){
            Text(tag)
            //                .font(.callout)
                .font(.system(size: DeviceType.scaled(25), weight: .medium, design: .rounded))
            
                .foregroundStyle(isSelected ? .white : Color(hex:"#3b46aa")/*.primary*/)
            //                .foregroundStyle(Color(hex:"#3b46aa"))
            if isSelected{
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.white)
            }
        }
        .padding(.horizontal, DeviceType.scaled(12))
        .padding(.vertical, DeviceType.scaled(8))
        .background{
            ZStack{
                Capsule()
                    .fill(.background)
                    .opacity(!isSelected ? 1 : 0)
                Capsule()
                    .fill(.green.gradient)
                    .opacity(isSelected ? 1 : 0)
            }
        }
    }
    
}

#Preview {
    GrammarDetailView(grammar: grammarTopics[0].scenes[0], currentQuestionIndex: .constant(1), answers:.constant([MixedAnswerDataType.grammar([""]), MixedAnswerDataType.grammar([""])]), calledFromReview: false, numberOfQuestions: grammarTopics[0].scenes.count, showFinishConfirmation: .constant(nil))
        .environmentObject(ViewModel())
        .environmentObject(TriggerParicle())
}
