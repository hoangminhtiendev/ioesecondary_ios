//
//  MultiChoiceDetailView.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Created by Hoang Minh Tien on 2/4/25.
//

import SwiftUI
import AVFAudio

struct MultiChoiceDetailView: View {
    @AppStorage("showHintAfterSubmit") var showHintAfterSubmit = false
    // iPhone (landscape-only) sizes everything from the screen. iPad measures this view
    // instead, so the cards and image follow rotation and Split View.
    @State private var measuredSize: CGSize = UIScreen.main.bounds.size
    private var layoutSize: CGSize { DeviceType.isIPad ? measuredSize : UIScreen.main.bounds.size }
    // A quarter of an iPad's width is too narrow for the bigger iPad font, so use a third (capped).
    private var cardWidth: CGFloat { DeviceType.isIPad ? min(layoutSize.width / 3, 340) : layoutSize.width / 4 }
    // Cards without a question image are 1.5× wider. On iPad two of those must still fit side
    // by side; otherwise the row overflows and pushes the whole screen (top bar too) sideways.
    private var wideCardWidth: CGFloat {
        DeviceType.isIPad ? min(cardWidth * 1.5, (layoutSize.width - 80) / 2) : cardWidth * 1.5
    }
    private var cardHeight: CGFloat { layoutSize.width / 15 }
    private var screenHeight: CGFloat { layoutSize.height }
    let multiChoice: MultiChoiceQuestion
    let numberOfQuestion: Int
    let testId: Int?
    @Binding var currentQuestionIndex: Int
    @Binding var answers: [MixedAnswerDataType]
    let calledFromReview: Bool
    @State private var selectedChoiceIndex: Int?
    @State private var currentImageUrl = ""
    @State private var currentAudioUrl = ""
    @State private var player: AVAudioPlayer?
    let manager = AudioModelFileManager.instance
    @EnvironmentObject var questionViewModel: ViewModel
    @Environment(\.dismiss) var dismiss
//    var selectedChoice: ((Int) -> ())?
//    @State var answers: [MixedAnswerDataType] = []
    @State private var showResult = false
    @State private var showReview = false
    @State private var showAlert = false
    @State private var showDoneAlert = false
    
    @State private var showHint: Bool = false
    @State private var choiceOrigins: [Int: CGPoint] = [:]
    @EnvironmentObject var triggerParticle: TriggerParicle
    var calledFromTest: Bool = false
    @Binding var showFinishConfirmation: Bool?
    var onExitReview: (() -> Void)? = nil
//    @State private var hasImage: Bool = false

    private var audioName: String? {
        multiChoice.questionAudioUrl?.fileNameWithoutExtension
    }

    var body: some View {
        VStack{
            HStack(spacing: 12) {
                AttributedText(multiChoice.question)
//                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .font(.system(size: DeviceType.scaled(32), design: .rounded))
                    .minimumScaleFactor(0.5)
                    .padding(.leading, 10)

                if multiChoice.questionAudioUrl != nil, multiChoice.questionAudioUrl != "" {
                    Button {
                        playAudio()
                    } label: {
                        Image(systemName: "speaker.wave.2.fill")
                            .resizable()
                            .scaledToFit()
                            .frame(width: DeviceType.scaled(32), height: DeviceType.scaled(32))
                    }
                }
            }
            .padding(.horizontal, 25)

            if DeviceType.isIPhone && multiChoice.choices.count == 4{
                HStack(alignment: .top, spacing: 5){
                    imageView
                        .frame(width: screenHeight / 2, height: screenHeight / 2)
                    choicesView
                }
            } else {
                VStack(alignment: .center, spacing: 20){
                    imageView
                        .frame(width: screenHeight / 3, height: screenHeight / 3)
                    choicesView
                }
            }
        }
        .foregroundStyle(Color(hex: "#3b46aa"))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.top, DeviceType.testTopBarInset)
        .onGeometryChange(for: CGSize.self) { proxy in
            proxy.size
        } action: { newSize in
            if newSize.width > 0, newSize.height > 0 { measuredSize = newSize }
        }
        .id("multichoice-\(multiChoice.id))")
        

        .overlay(alignment: .bottomTrailing){
            Button{
                if questionViewModel.answeredQuestions[currentQuestionIndex] != nil{
                    if !calledFromReview{
                       
                        if currentQuestionIndex < numberOfQuestion - 1 {
//                            showDoneAlert.toggle()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                                    withAnimation {
                                    currentQuestionIndex += 1
                                    }
                                }
                        } else if calledFromTest {
                            showFinishConfirmation = true
                        }
                        
                        
                    }else if !calledFromTest{
                        showHint = true
                    }
                }else{
                    if let selectedChoiceIndex {
                        questionViewModel.answeredQuestions[currentQuestionIndex] = selectedChoiceIndex == multiChoice.correctAnswerIndex
                        answers[currentQuestionIndex] = .multiChoice(selectedChoiceIndex)
                        if questionViewModel.answeredQuestions[currentQuestionIndex] == true{
//                            print("done 1")
//                            if !calledFromTest{
                                triggerParticle.celebrate(origin: choiceOrigins[selectedChoiceIndex])
//                            }
                            if showHintAfterSubmit && !calledFromTest{
//                                print("done 2")
                                showHint = true
                            }else{
                                if currentQuestionIndex < numberOfQuestion - 1{
//                                    if !calledFromTest{
                                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
                                            withAnimation {
                                                currentQuestionIndex += 1
                                            }
                                        }
//                                    }else{
//                                        withAnimation{
//                                            currentQuestionIndex += 1
//    //                                        print("done 3")
//                                        }
//                                    }
                                } else /*if questions.count > 0*/{
                                    if !calledFromReview, !calledFromTest{
                                        showResult.toggle()
                                        
                                    }
                                    if calledFromTest {
                                        showFinishConfirmation?.toggle()
                                    }
                                }
                            }
                        
                            SoundManager.instance.playSound(sound: .correctSound)
                            HapticManager.playSuccess()
                        }else{
                            
//                            print("done 11")
//                            if showHintAfterSubmit{
//                                print("done 21")
//                                showHint = true
//                            }else{
//                                if currentQuestionIndex < numberOfQuestion - 1{
//                                    withAnimation{
//                                        currentQuestionIndex += 1
//                                        print("done 31")
//                                    }
//                                } else /*if questions.count > 0*/{
//                                    if !calledFromReview{
//                                        showResult.toggle()
//                                        
//                                    }
//                                }
//                            }
                            SoundManager.instance.playSound(sound: .wrongSound)
                            HapticManager.playError()
                            if  !calledFromTest{
                                showHint = true
                            } else {
                                if currentQuestionIndex < numberOfQuestion - 1{
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
                                        withAnimation {
                                            currentQuestionIndex += 1
                                        }
                                    }
                                } else {
                                    if !calledFromReview, !calledFromTest{
                                        showResult.toggle()
                                    }
                                    if calledFromTest {
                                        showFinishConfirmation?.toggle()
                                    }
                                }
                            }
                        }
                    }else{
                        HapticManager.playImpact()
                        if !calledFromReview{
                            showAlert = true
                        }else if !calledFromTest{
                            showHint = true
                        }
                    }
                }
                
            }label: {
                TextSubmitButtonView(calledFromReview: calledFromReview, currentQuestionIndex: currentQuestionIndex, numberOfQuestion: numberOfQuestion)
                
            }
        }
        .showResultAlert(showResult: $showResult, showReview: $showReview, showHintAfterSumit: $showHintAfterSubmit,/* testId: testId, */calledFromReview: calledFromReview, answers: $answers, currentQuestionIndex: $currentQuestionIndex)
        
        .showSubmitedAlert(showDoneAlert: $showDoneAlert, currentQuestionIndex: $currentQuestionIndex, showResult: $showResult, calledFromReview: calledFromReview, numberOfQuestions: numberOfQuestion, /*questions: questions, */hint: multiChoice.hint,answers: $answers, testId: testId, showHint: $showHint/*, questionViewModel: questionViewModel*/)
//        .overlay(alignment: .top){
//            TopQuestionScrollView(currentQuestionIndex: $currentQuestionIndex, numberOfQuestions: numberOfQuestion)
//        }
        .onChange(of: multiChoice){ _ in
            selectedChoiceIndex  = nil
            stopAudio()
            player = nil
        }
        .task(id: multiChoice.id) {
            stopAudio()
            player = nil

            guard let audioUrl = multiChoice.questionAudioUrl, !audioUrl.isEmpty, let audioName else {
                return
            }

            if !isValidCachedAudio(key: audioName) {
                await downloadQuestionAudio(from: audioUrl, key: audioName)
            }
            guard !Task.isCancelled else { return }

            if isValidCachedAudio(key: audioName), let audioPath = manager.getAudioPath(key: audioName) {
                await setupDownloadedAudio(audioPath)
            }
            guard !Task.isCancelled else { return }

            if player == nil {
                // The cached file may be corrupted (e.g. from a previous
                // interrupted/overlapping download) — wipe it and retry once.
                if let badPath = manager.getAudioPath(key: audioName) {
                    try? FileManager.default.removeItem(at: badPath)
                }
                await downloadQuestionAudio(from: audioUrl, key: audioName)
                guard !Task.isCancelled else { return }
                if isValidCachedAudio(key: audioName), let audioPath = manager.getAudioPath(key: audioName) {
                    await setupDownloadedAudio(audioPath)
                }
            }

            guard !Task.isCancelled, player != nil else {
                print("❌ Question audio unavailable: \(audioUrl)")
                return
            }

            try? await Task.sleep(for: .seconds(0.2))
            playAudio()
        }
    
//        .showStatus(timeRemaining: 19, score: 19, numberOfQuestions: numberOfQuestion, keyboardHeight: 0, currentQuestionIndex: $currentQuestionIndex)
        .systemTrayView($showHint){
            HintView(currentQuestionIndex: $currentQuestionIndex, hint: multiChoice.hint, result: selectedChoiceIndex == multiChoice.correctAnswerIndex, numberOfQuestions: numberOfQuestion, answers: $answers, calledFromReview: calledFromReview, onExitReview: onExitReview/*, testId: nil*/)
//            Text("Test")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(.background)
        }
        .sheet(isPresented: $showReview) {
//            ReviewWrongAnswersView(questions: questions, answers: answers, questionViewModel: questionViewModel, dismiss: dismiss)
            ReviewWrongAnswersView(answers: answers, dismiss: dismiss)
        }
        .kidAlert("Chưa hoàn thành", isPresented: $showAlert, emoji: "🤔",
                  message: "Hãy chọn một đáp án nhé!", tint: .orange)
        .navigationBarBackButtonHidden()
        .showResultAlert(showResult: $showResult, showReview: $showReview, showHintAfterSumit: $showHintAfterSubmit/*, questionViewModel: questionViewModel*//*, testId: testId*/, calledFromReview: calledFromReview, answers: $answers, currentQuestionIndex: $currentQuestionIndex)
        .showSubmitedAlert(showDoneAlert: $showDoneAlert, currentQuestionIndex: $currentQuestionIndex, showResult: $showResult, calledFromReview: calledFromReview, numberOfQuestions: numberOfQuestion/*, questions: questions*/, hint: multiChoice.hint,answers: $answers, testId: testId, showHint: $showHint/*, questionViewModel: questionViewModel*/)
        .onChange(of: showResult){newValue in
            if newValue{
                if let testId = testId{
//                    lastScoreManager.addOrUpdateScore(testId: testId, lastScore: questionViewModel.getScore())
                }
                
            }
        }

    }
    
    
    @ViewBuilder
    private var imageView: some View {
        if let answerKey = multiChoice.questionImageUrl?.fileNameWithoutExtension, let imageUrl = multiChoice.questionImageUrl {
//            DownloadingImageView(url: imageUrl, key: answerKey, audioUrl: "", audioKey: "")
//                .scaledToFit()
//                .frame(width: cardWidth, height: cardWidth)
            OptimizedImageView(
             url: imageUrl,
             key: answerKey,
             maxSize: CGSize(width: screenHeight / 2, height: screenHeight / 2),
                onRendered: {

                })
            
            .id(answerKey)
        }
    }

    @ViewBuilder
    private var choicesView: some View {
        VStack(alignment: .leading, spacing: 20){
            HStack (spacing: 20){
                ForEach(0..<2){ i in
                    CardView(width: ((multiChoice.questionImageUrl?.fileNameWithoutExtension) != nil) ? cardWidth : wideCardWidth, height: cardWidth / 3, title: multiChoice.choices[i], bgColor:  getColor(choice: i)  /*selectedChoiceIndex == i ? Color.green : .brown*/)
                        .trackAnswerOrigin(id: i, into: $choiceOrigins)
                        .onTapGesture {
                            selectedChoiceIndex = i
//                                selectedChoice(i)
                            SoundManager.instance.playSound(sound: .clickSound)
                            HapticManager.playImpact(style: .medium)
                        }
                }
            }

            if multiChoice.choices.count == 4 {
                HStack (spacing: 20){
                    ForEach(2..<4){ i in
                        CardView(width: ((multiChoice.questionImageUrl?.fileNameWithoutExtension) != nil)  ? cardWidth : wideCardWidth, height: cardWidth / 3, title: multiChoice.choices[i], bgColor: getColor(choice: i) /*selectedChoiceIndex == i ? Color.green : .brown*/)
                            .trackAnswerOrigin(id: i, into: $choiceOrigins)
                            .onTapGesture {
    //                                selectedChoice(i)
                                selectedChoiceIndex = i
                                SoundManager.instance.playSound(sound: .clickSound)
                                HapticManager.playImpact(style: .medium)
                            }
                    }
                }
            }
        }
        .font(.system(size: DeviceType.scaled(28), weight: .bold, design: .rounded))
        .padding(.trailing, 20)
    }

    private func getColor(choice: Int) -> Color {
        let mayaBlue = Color(red: 115/255, green: 194/255, blue: 251/255) //Color(hex: "#3F8F9FA")//
        let incorrectColor = Color.red.opacity(0.8)
        
        guard currentQuestionIndex < answers.count else { return mayaBlue }
        
        if !calledFromReview {
//            print("getcolor \(choice) - \(selectedChoiceIndex)")
            if let isCorrect = questionViewModel.answeredQuestions[currentQuestionIndex] {
                switch answers[currentQuestionIndex] {
                case .completeSentence:
                    return .clear
                case .multiChoice(let selectedChoice):
                    return choice == selectedChoice ? (isCorrect ? .green : incorrectColor) : mayaBlue
                case .grammar(_):
                    return .clear
                case .paringGame(_):
                     return   .clear
                case .choosePhoto(_):
                    return .clear
                }
            } else {
//                print("getcolor \(choice) - \(selectedChoiceIndex)")
                return selectedChoiceIndex == choice ? .blue : .blue.opacity(0.2)//mayaBlue
            }
        } else {
//            print("getcolor2 \(choice) - \(selectedChoiceIndex)")
            switch answers[currentQuestionIndex] {
            case .completeSentence:
                return .clear
            case .multiChoice(let selectedChoice):
                return choice == selectedChoice
                    ? (multiChoice.correctAnswerIndex == selectedChoice ? .green : incorrectColor)
                    : mayaBlue
            case .grammar(_):
                return .clear
            case .paringGame(_):
                return .clear
            case .choosePhoto(_):
                return .clear
            }
        }
    }

    /// A cached file counts as valid only if it exists and isn't a truncated/corrupted leftover
    /// from an interrupted or overlapping download (a real mp3 is always well over 1KB).
    private func isValidCachedAudio(key: String) -> Bool {
        guard let path = manager.getAudioPath(key: key),
              FileManager.default.fileExists(atPath: path.path) else { return false }
        let size = (try? FileManager.default.attributesOfItem(atPath: path.path)[.size] as? Int64) ?? nil
        return (size ?? 0) > 1024
    }

    private func downloadQuestionAudio(from urlString: String, key: String) async {
        guard let url = URL(string: urlString), let destination = manager.getAudioPath(key: key) else { return }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            guard !Task.isCancelled else { return }
            // Write atomically to a unique temp file, then move into place, so a cancelled
            // or overlapping download can never leave a torn/partial file behind.
            let tempURL = destination.appendingPathExtension("tmp-\(UUID().uuidString)")
            try data.write(to: tempURL, options: .atomic)
            _ = try? FileManager.default.removeItem(at: destination)
            try FileManager.default.moveItem(at: tempURL, to: destination)
        } catch {
            print("Error downloading question audio: \(error)")
        }
    }

    private func setupDownloadedAudio(_ audioPath: URL?) async {
        guard let url = audioPath, FileManager.default.fileExists(atPath: url.path) else { return }

        // ✅ Configure the audio session off the main thread to avoid blocking UI.
        // .mixWithOthers matches BackgroundMusicManager's category so switching
        // between them doesn't interrupt/deactivate each other's playback.
        await Task.detached(priority: .utility) {
            do {
                try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [.mixWithOthers])
                try AVAudioSession.sharedInstance().setActive(true)
            } catch {
                print("Error configuring audio session: \(error)")
            }
        }.value

        do {
            player = try AVAudioPlayer(contentsOf: url)
            player?.prepareToPlay()
        } catch {
            print("Error creating player: \(error)")
        }
    }

    private func playAudio() {
        guard let player else { return }
        if !player.play() {
            // Session may still be settling right after entering the quiz
            // (racing with BackgroundMusicManager start/stop) — retry once.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                _ = player.play()
            }
        }
    }

    private func stopAudio() {
        player?.stop()
    }
}

#Preview {
    MultiChoiceDetailView(multiChoice: multiChoiceQuestions[0], numberOfQuestion: 5, testId: nil, currentQuestionIndex: .constant(0), answers: .constant([MixedAnswerDataType.multiChoice(100), MixedAnswerDataType.multiChoice(100)]), calledFromReview: false, showFinishConfirmation: .constant(nil))
        .environmentObject(TriggerParicle())
        .environmentObject(ViewModel())
}
