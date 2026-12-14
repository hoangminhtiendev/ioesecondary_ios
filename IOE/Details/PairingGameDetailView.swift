//
//  PairingGameDetailView.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Created by Hoang Minh Tien on 3/4/25.
//

import SwiftUI
import AVFoundation

struct PairingGameDetailView: View {
    
    @State private var playerItems = [PairItem](repeating: PairItem.init(en: "", vi: ""), count: 4)
    @State private var activeItems = [PairItem](repeating: PairItem.init(en: "", vi: ""), count: 4)


    @State private var matches = [Bool](repeating: false, count: 4)
    @State private var matchePlayer = [Bool](repeating: false, count: 4)
    @State private var timeRemaining = 300
    @State private var score = 0
//    @State private var scrollID: Int? = nil
    // Tap-to-pair selection: an armed English slot or bank word, waiting for a tap on
    // the other row to complete the pair. Tapping the same row again just re-arms.
    @State private var selectedSlot: Int? = nil
    @State private var selectedWordIndex: Int? = nil

    
    @State private var refreshID = UUID()
    @State private var refreshID2 = UUID()
    @State private var isFinished = false
    @State private var isFinishedLevel1 = false
    @State private var player: AVAudioPlayer?
    @State private var showDoneAlert = false

//    @Binding var hidingTabBar: Bool
//    @State private var imageUrlArrray  = [String](repeating: "", count: 4)
//    let game: PairGameTopic
    let pairGame: PairGameScene
    let numberOfQuestions: Int
    @Binding var currentQuestionIndex: Int
    @Binding var answers: [MixedAnswerDataType]
    let calledFromReview: Bool
//    let wrongAnswerIndex: [Int]?
    @AppStorage("showHintAfterSubmit") var showHintAfterSubmit = true
//    let manager = AudioModelFileManager.instance
//    let possibleBugs = ["ant.fill",  "ladybug.fill", "tortoise.fill"]
//    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    
    @State private var isLoading = true
//    @State private var isLoadeds = [Bool](repeating: false, count: 4)
    
    
    @Environment(\.dismiss) var dismiss
    @State private var results : [String] = []
    @State private var numberOfScene: Int = 0
    let numberOfSceneInALevel = 5
    @State private var numberOfLevel: Int = 0
    @State private var currentLevel: Int = 1
    
    @State private var playMusic = true
    @State private var gameOver = false
    @State private var playerBackground: AVAudioPlayer?
//    @Environment(\.scenePhase) var scenePhase
    @EnvironmentObject private var router : Router
    @EnvironmentObject private var viewModel: ViewModel
    @State private var userAnswers: [String] = ["", "", "", ""]
    // English slot → index of the Vietnamese card paired with it. Tracked by index (not
    // by text like `userAnswers`) so a line points at the exact card even if two
    // Vietnamese cards share the same text.
    @State private var slotToWord: [Int?] = [nil, nil, nil, nil]
    // Card frames in `pairingBoardSpace`, used to anchor the pairing lines.
    @State private var topItemFrames: [Int: CGRect] = [:]
    @State private var bottomItemFrames: [Int: CGRect] = [:]
    static let pairingBoardSpace = "pairingBoard"
    // Pairing cards shrink toward the min on short screens and stop at the max on tall ones.
    static let minCardHeight: CGFloat = DeviceType.isIPad ? 90 : 64
    static let maxCardHeight: CGFloat = DeviceType.isIPad ? 150 : 100
    // Gap between the two rows, where the pairing lines are drawn.
    static let maxRowGap: CGFloat = DeviceType.isIPad ? 140 : 70
    // iPad: four cards share the measured board width (so portrait still fits), up to a cap.
    @State private var boardWidth: CGFloat = UIScreen.main.bounds.width
    private var cardWidth: CGFloat {
        guard DeviceType.isIPad else { return 170 }
        return max(150, min(260, (boardWidth - 32 - 3 * 20) / 4))
    }
    // One color per English slot while playing; none of them is blue (selection) or
    // green/red (graded result), so a pair's color never means something else.
    private let pairColors: [Color] = [.orange, .purple, .teal, Color(hex: "#ff66c4")]
    
    @State private var showResult = false
    @State private var showReview = false
    @State private var testId: Int? = nil
    @State private var showHint: Bool = false
    @State private var showUndoneAlert: Bool = false
    // Position of each ItemView (English slot / Vietnamese word), keyed by its index in
    // its own row, plus whichever one the kid tapped most recently — the celebration
    // bursts from there instead of the submit button.
    @State private var topItemOrigins: [Int: CGPoint] = [:]
    @State private var bottomItemOrigins: [Int: CGPoint] = [:]
    @State private var lastTappedItemOrigin: CGPoint?
    @EnvironmentObject var triggerParticle: TriggerParicle
    var calledFromTest: Bool = false

    @Binding var showFinishConfirmation: Bool?
    var onExitReview: (() -> Void)? = nil

    var body: some View {
        ZStack{
            // Cards and the gap between the rows flex between a min and a max, so the
            // board shrinks to the height it's offered (e.g. an XS Max with Display Zoom
            // is only 375pt tall in landscape) instead of overflowing and pushing the
            // showStatus top bar off the screen. The gap stays wide when there's room
            // so the pairing lines can be seen.
            VStack(spacing: 0){
                        HStack(spacing: 20){
                            ForEach(0..<4){number in
                                VStack (spacing: 0){
//                                    ItemView(pair: activeItems[number], size: 100, isEn: true)
                                    ItemView(pair: activeItems[number], size: 100, isEn: true, fontSize: computeFontSize(for: activeItems.map { $0.en }), width: cardWidth)
//                                        .background(.red)
                                        .allowsHitTesting(false)
                                }
                                .frame(width: cardWidth)
                                .frame(minHeight: Self.minCardHeight, maxHeight: Self.maxCardHeight)
//                                    .opacity(matches[number] ? 1 : 0)

                                    .trackAnswerOrigin(id: number, into: $topItemOrigins)
                                    .onGeometryChange(for: CGRect.self) { proxy in
                                        proxy.frame(in: .named(Self.pairingBoardSpace))
                                    } action: { frame in
                                        topItemFrames[number] = frame
                                    }
                                    .animation(.bouncy, value: matches[number])
//                                    .allowsHitTesting(false)
                                    .overlay{
                                        let pairColor = lineColor(forSlot: number)
                                        RoundedRectangle(cornerRadius: 10)
                                            .stroke(selectedSlot == number ? Color.blue : pairColor ?? Color(hex:"#ff66c4").opacity(0.5), lineWidth: selectedSlot == number || pairColor != nil ? 4 : 3)
                                            .shadow(color: .black.opacity(0.2), radius: 1, y: 1)

                                    }
                                    .foregroundStyle(matches[number] ? .orange : .yellow)
//
//                                    .overlay(alignment: .bottomTrailing){
//                                      showAnswer(atIndex: number)
//                                            .padding(2)
//                                    }
                                    .contentShape(Rectangle())
                                    .onTapGesture {
                                        tapEnglishSlot(number)
                                    }
                                    .allowsHitTesting(viewModel.answeredQuestions[currentQuestionIndex] != nil ? false : true)
                                    .background(
                                        Color(hex: "3F8F9FA")
//                                        .orange.opacity(0.3)
                                                , in : RoundedRectangle(cornerRadius: 10))

                            }
//                            .id(refreshID2)
                        }
                        Spacer(minLength: 24)
                            .frame(maxHeight: Self.maxRowGap)
                        HStack(spacing: 20){
                            //                                          if  checkIsAllLoaded(){
                            ForEach(0..<4){number in
//                                ItemView(pair: playerItems[number], size: 139, isEn: false)
                                ItemView(pair: playerItems[number], size: 139, isEn: false, fontSize: computeFontSize(for: playerItems.map { $0.vi }), width: cardWidth)
//                                .overlay{
//                                    Image(systemName: "puzzlepiece.extension")
//                                        .resizable()
//                                        .scaledToFit()
//                                        .frame(height: 130)
//                                        .rotationEffect(.degrees(90))
//                                }
                                .frame(minHeight: Self.minCardHeight, maxHeight: Self.maxCardHeight)
//                                .opacity(matches[number] ? 1 : 0)
                                .trackAnswerOrigin(id: number, into: $bottomItemOrigins)
                                .onGeometryChange(for: CGRect.self) { proxy in
                                    proxy.frame(in: .named(Self.pairingBoardSpace))
                                } action: { frame in
                                    bottomItemFrames[number] = frame
                                }
                                .animation(.bouncy, value: matches[number])
                                .overlay{
                                    let pairColor = lineColor(forWord: number)
                                    RoundedRectangle(cornerRadius: 10)
                                        .stroke(selectedWordIndex == number ? Color.blue : pairColor ?? Color.blue.opacity(0.5), lineWidth: selectedWordIndex == number || pairColor != nil ? 4 : 3)
                                        .shadow(color: .black.opacity(0.2), radius: 1, y: 1)
                                }
                                .foregroundStyle(matchePlayer[number] ? .orange : .yellow)
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    tapVietWord(number)
                                }
//                                .background(.red)
                                .disabled(calledFromReview || viewModel.answeredQuestions[currentQuestionIndex] != nil)
//                                        .opacity(matchePlayer[number] ? 0 : 1)
                                .background(.blue.opacity(0.1), in : RoundedRectangle(cornerRadius: 10))
                            }
                            .id(refreshID)
                            //                                            }
                        }
                }
                .coordinateSpace(name: Self.pairingBoardSpace)
                .overlay {
                    // One line per pair, from the bottom edge of the English card to the
                    // top edge of its Vietnamese card. Never steals taps from the cards.
                    ZStack {
                        ForEach(currentPairs()) { pair in
                            if let top = topItemFrames[pair.slot], let bottom = bottomItemFrames[pair.word] {
                                PairLineView(from: CGPoint(x: top.midX, y: top.maxY),
                                             to: CGPoint(x: bottom.midX, y: bottom.minY),
                                             color: lineColor(forSlot: pair.slot) ?? .clear)
                                    .transition(.opacity)
                            }
                        }
                    }
                    .allowsHitTesting(false)
                }
                .padding()
                // Reserve room for the showStatus top bar (timer, question strip, buttons)
                // and the bottom-trailing Next button, otherwise the centered board slides
                // under them on short screens like the XS Max.
                .padding(.vertical, DeviceType.testTopBarInset)
//            }
//        }
        }
        .showResultAlert(showResult: $showResult, showReview: $showReview, showHintAfterSumit: $showHintAfterSubmit, /*testId: testId,*/ calledFromReview: calledFromReview, answers: $answers, currentQuestionIndex: $currentQuestionIndex)
        .systemTrayView($showHint){
            HintView(currentQuestionIndex: $currentQuestionIndex, hint: pairGame.hint, result: viewModel.answeredQuestions[currentQuestionIndex] ?? false/*, questions: questions*/, numberOfQuestions: numberOfQuestions, answers: $answers/*,questionViewModel: questionViewModel*/, calledFromReview: calledFromReview, onExitReview: onExitReview/*, testId: testId*/)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(.background)
        }
        .showSubmitedAlert(showDoneAlert: $showDoneAlert, currentQuestionIndex: $currentQuestionIndex, showResult: $showResult, calledFromReview: calledFromReview, numberOfQuestions: numberOfQuestions, /*questions: questions, */hint: pairGame.hint,answers: $answers, testId: testId, showHint: $showHint/*, questionViewModel: questionViewModel*/)
        .fullScreenCover(isPresented: $showReview) {
            ReviewWrongAnswersView(/*questions: questions ?? [],*/ answers: answers ,dismiss: dismiss)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.size.width
        } action: { newWidth in
            if newWidth > 0 { boardWidth = newWidth }
        }
        .overlay(alignment: .bottomTrailing){
            Button{
                if !calledFromReview{
                if viewModel.answeredQuestions[currentQuestionIndex] == nil {
                        if countDone() == 4{
                            answers[currentQuestionIndex] = MixedAnswerDataType.paringGame(userAnswers)
                            
                            viewModel.answeredQuestions[currentQuestionIndex] = checkAnswer()
                            if  viewModel.answeredQuestions[currentQuestionIndex] == true{
//                                if !calledFromTest{
                                    triggerParticle.celebrate(origin: lastTappedItemOrigin)
//                                }
                                if showHintAfterSubmit && !calledFromTest{
                                    showHint.toggle()
                                } else{
                                    if currentQuestionIndex < numberOfQuestions - 1 {
//                                        if !calledFromTest{
                                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
                                                withAnimation {
                                                    currentQuestionIndex += 1
                                                }
                                            }
//                                        }else {
//                                            withAnimation {
//                                                currentQuestionIndex += 1
//                                            }
//                                        }
                                    }else {
                                        if !calledFromTest{
                                            showResult.toggle()
                                        } else {
                                            showFinishConfirmation = true
                                        }
                                    }
                                }
                                SoundManager.instance.playSound(sound: .correctSound)
                                HapticManager.playSuccess()
                            }else {
                                SoundManager.instance.playSound(sound: .wrongSound)
                                HapticManager.playError()
                                if !calledFromTest{
                                    showHint.toggle()
                                } else {
                                    if currentQuestionIndex < numberOfQuestions - 1 {
                                        currentQuestionIndex += 1
                                    } else {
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
                            
                        }else{
                            showUndoneAlert.toggle()
                            
                        }
                }else {
                    if currentQuestionIndex < numberOfQuestions - 1 {
//                        showDoneAlert.toggle()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                                withAnimation {
                                currentQuestionIndex += 1
                                }
                            }
                    } else if calledFromTest {
                        showFinishConfirmation = true
                    }
                    print("da xong")
                }
                }else if !calledFromTest{
                    showHint.toggle()
                }

            }label: {
                TextSubmitButtonView(calledFromReview: calledFromReview, currentQuestionIndex: currentQuestionIndex, numberOfQuestion: numberOfQuestions)
//                    .frame(maxWidth: .infinity, alignment: .bottomTrailing)
            }
//            .alert("Finished", isPresented: $finishAlert) {
//                Button("OK", role: .cancel){}
//            }
        }
//        .background(.blue.opacity(0.33))
        .navigationBarBackButtonHidden()
//        .overlay(alignment: .top){
//            TopQuestionScrollView(currentQuestionIndex: $currentQuestionIndex, numberOfQuestions: numberOfQuestions)
//        }
//        
//        .onChange(of: currentQuestionIndex) { newValue in
//            print("pairGame  1: \(pairGame)")
//            isLoading = true
//            matches = [Bool](repeating: false, count: 4)
//            matchePlayer = [Bool](repeating: false, count: 4)
//            activeItems = pairGame.title
//            playerItems = activeItems.shuffled()
//            playAudio(fileName: "Transition")
//            refreshID = UUID()
//            refreshID2 = UUID()
//            isLoading = false
//            timeRemaining = 30
//        }
        .onChange(of: pairGame){newValue in
            print("pairGame  2: \(newValue)")
            isLoading = true
            matches = [Bool](repeating: false, count: 4)
            matchePlayer = [Bool](repeating: false, count: 4)
            activeItems = newValue.title
            playerItems = activeItems.shuffled()
            slotToWord = [nil, nil, nil, nil]
            selectedSlot = nil
            selectedWordIndex = nil
            playAudio(fileName: "Transition")
            refreshID = UUID()
            refreshID2 = UUID()
            isLoading = false
            timeRemaining = 30
        }
        .onAppear{
//            questionViewModel.setupAnsweredQuestion()
//            playBackgroundAudio(fileName: "Musicgame2")
            currentLevel = 1
            numberOfScene = numberOfQuestions
            if numberOfScene % numberOfSceneInALevel > 0{
                numberOfLevel = numberOfScene / numberOfSceneInALevel + 1
            }else{
                numberOfLevel = numberOfScene / numberOfSceneInALevel
            }
            activeItems =  pairGame.title
            playerItems = activeItems.shuffled()
            startGame()
            isLoading = false
//            hidingTabBar = true
//            print("pairing game :\(pairGame)")
//            print("pairing game answer :\(answers)")
            
         
        }
        .sheet(isPresented: $isFinished) {
            FinishedCongratulationsView(){
                print(router.hidingTabBar)
                if !router.hidingTabBar{
                    dismiss()
                }
            }
        }
        .kidAlert("Bạn chưa ghép xong", isPresented: $showUndoneAlert, emoji: "🔗",
                  message: "Hãy ghép hết các cặp nhé!", tint: .orange)
    }
}
//#Preview {
//    StartTab()
//        .environmentObject(ViewModel())
//}

#Preview {
    PairingGameDetailView(pairGame: games[0].scenes[1], numberOfQuestions: gameScenes.count, currentQuestionIndex: .constant(0), answers: .constant([MixedAnswerDataType.paringGame(["","","",""]), MixedAnswerDataType.paringGame(["","","",""])]), calledFromReview: false, showFinishConfirmation: .constant(nil))
        .environmentObject(ViewModel())
        .environmentObject(TriggerParicle())
}

extension PairingGameDetailView{

    /// One shared font size for every card in a row, driven by the longest string
    /// among them, so cards don't each auto-shrink to a different size and look
    /// unbalanced next to their siblings. Thresholds are picked so most sentences
    /// fit without ItemView's minimumScaleFactor safety net kicking in at all.
    func computeFontSize(for texts: [String]) -> CGFloat {
        let maxLength = texts.map { $0.count }.max() ?? 0
        let size: CGFloat
        switch maxLength {
        case ..<12: size = 30
        case 12..<20: size = 26
        case 20..<30: size = 22
        case 30..<40: size = 18
        default: size = 16
        }
        return DeviceType.scaled(size)
    }

    struct PairConnection: Identifiable {
        let slot: Int
        let word: Int
        // Re-pairing a slot to a different word gives a new id, so the old line fades
        // out and the new one draws in rather than sliding across.
        var id: Int { slot * 100 + word }
    }

    /// The answer text for a slot: the saved/submitted one if there is one (review, or
    /// coming back to an answered question), otherwise what the kid has paired so far.
    private func answerText(atSlot slot: Int) -> String {
        if case .paringGame(let saved) = answers[currentQuestionIndex], slot < saved.count, saved[slot] != "" {
            return saved[slot]
        }
        return userAnswers[slot]
    }

    /// Every slot → word pair to draw. Uses `slotToWord` when we know the exact card,
    /// and falls back to matching by text for answers that only exist as strings
    /// (saved answers in review mode). Each Vietnamese card is used at most once.
    func currentPairs() -> [PairConnection] {
        var used = Set<Int>()
        var pairs: [PairConnection] = []
        for slot in slotToWord.indices {
            if let word = slotToWord[slot] {
                used.insert(word)
                pairs.append(PairConnection(slot: slot, word: word))
            }
        }
        for slot in slotToWord.indices where slotToWord[slot] == nil {
            let text = answerText(atSlot: slot)
            guard text != "",
                  let word = playerItems.indices.first(where: { !used.contains($0) && playerItems[$0].vi == text })
            else { continue }
            used.insert(word)
            pairs.append(PairConnection(slot: slot, word: word))
        }
        return pairs
    }

    /// The line/border color for a paired slot, or nil if it isn't paired. While
    /// playing each pair gets its own color; once answered, green = right, red = wrong.
    func lineColor(forSlot slot: Int) -> Color? {
        guard let pair = currentPairs().first(where: { $0.slot == slot }) else { return nil }
        if viewModel.answeredQuestions[currentQuestionIndex] != nil {
            return activeItems[slot].vi == playerItems[pair.word].vi ? .green : .red
        }
        return pairColors[slot % pairColors.count]
    }

    func lineColor(forWord word: Int) -> Color? {
        guard let pair = currentPairs().first(where: { $0.word == word }) else { return nil }
        return lineColor(forSlot: pair.slot)
    }

    private func unpair(slot: Int) {
        userAnswers[slot] = ""
        slotToWord[slot] = nil
    }

    
    
    
    func countDone() -> Int{
        userAnswers.count(where: {$0 != ""})
    }
    
    func checkAnswer() -> Bool{
        var count: Int = 0
        for i in 0..<4{
            if activeItems[i].vi == userAnswers[i]{
                count += 1
            }
        }
        return count == 4
    }
    
    func getAnswerColorIfDone(atIndex: Int) -> Color{
        if !checkAnswer(){
            return .blue
        }else{
            switch answers[currentQuestionIndex]{
            case .paringGame(let answer):
                return activeItems[atIndex].vi == answer[atIndex] ? .green : .red
            default:
                    return .clear
            }
        }
    }
    
    func playBackgroundAudio(fileName: String) {
        if let url = Bundle.main.url(forResource: fileName, withExtension: "mp3") {
            do {
                print("😀 url audio check: ")
                playerBackground = try AVAudioPlayer(contentsOf: url)
                playerBackground?.setVolume(0.1, fadeDuration: 5)
                playerBackground?.numberOfLoops = 100
                playerBackground?.play()
            } catch {
                print("Error playing audio: \(error)")
            }
        }
    }
    
    func pauseBackgroundAudio() {
        playerBackground?.pause()
    }
    private func playDownloadedAudio(_ audioPath: URL?){
//        print("Check Audio input: \(String(describing: audioPath))")
        guard let url = audioPath else {return}
//        print("🥲 setup Audio: \(url)")
        
        guard FileManager.default.fileExists(atPath: url.path) else {
            print("File does not exist at path: \(url.path)")
            return
        }
        do{
//            print("Not error here 1 ")
            player = try AVAudioPlayer(contentsOf: url)
//            print("Not error here 2")
            player?.prepareToPlay()
//            print("Not error here 3")
            player?.play()
//            print("settup audio 4")
        }catch{
            print("Error loading audio: \(error)")
        }
    }
    /// Tapping an English slot either arms it, pairs it with an already-armed Vietnamese
    /// word, re-arms a different slot, or (with nothing armed) clears a filled slot —
    /// mirroring the Kotlin reference's tap-to-pair `tapEnglishSlot`.
    func tapEnglishSlot(_ slot: Int) {
        guard slot < userAnswers.count, viewModel.answeredQuestions[currentQuestionIndex] == nil else { return }
        lastTappedItemOrigin = topItemOrigins[slot]
        SoundManager.instance.playSound(sound: .clickSound)
        if let wordIndex = selectedWordIndex {
            assign(wordIndex: wordIndex, toSlot: slot)
        } else if selectedSlot == slot {
            selectedSlot = nil
        } else if userAnswers[slot] != "" {
            withAnimation(.easeOut(duration: 0.25)) {
                unpair(slot: slot)
            }
        } else {
            selectedSlot = slot
        }
    }

    /// Tapping a Vietnamese bank word either arms it, pairs it with an already-armed
    /// English slot, or re-arms a different word — the other half of the tap-to-pair flow.
    func tapVietWord(_ wordIndex: Int) {
        // Already-paired words stay tappable so the kid can move them to another slot.
        guard wordIndex < playerItems.count, viewModel.answeredQuestions[currentQuestionIndex] == nil else { return }
        lastTappedItemOrigin = bottomItemOrigins[wordIndex]
        SoundManager.instance.playSound(sound: .clickSound)
        if let slot = selectedSlot {
            assign(wordIndex: wordIndex, toSlot: slot)
        } else if selectedWordIndex == wordIndex {
            selectedWordIndex = nil
        } else {
            selectedWordIndex = wordIndex
        }
    }

    private func assign(wordIndex: Int, toSlot slot: Int) {
        withAnimation(.easeOut(duration: 0.25)) {
            // A word can only be in one pair — take it out of any other slot first.
            for pair in currentPairs() where pair.word == wordIndex && pair.slot != slot {
                unpair(slot: pair.slot)
            }
            userAnswers[slot] = playerItems[wordIndex].vi
            slotToWord[slot] = wordIndex
        }
        selectedSlot = nil
        selectedWordIndex = nil
        SoundManager.instance.playSound(sound: .waterDrop)
    }
    
    func countMatch() -> Int{
        var countMatched = 0
        matches.forEach { m in
            if m == true{
                countMatched += 1
            }
        }
        return countMatched
    }
    
    
    func goToNextLevle(nextLevel: Int){
//        //        let startingBugs = possibleBugs.randomElement() ?? "Toys"
////        isLoadeds = [Bool](repeating: false, count: 4)
//        results.removeAll()
//        let sceneNumber = game.scenes.count
////        for _ in 0 ..< sceneNumber{
////            results.append("")
////        }
////
//        if currentLevel < numberOfLevel{
//            for _ in 0 ..< numberOfSceneInALevel{
//                results.append("")
//            }
//        }else{
//            let theRestScene = sceneNumber - (currentLevel - 1) * 5
//            for _ in 0 ..< theRestScene{
//                results.append("")
//            }
//        }
//        scenceIndex += 1
//        activeBugs = ["Pear","Colors","Fruits","Toys"]
//        playerBugs = activeBugs.shuffled()
//        score = 0
////        scenceIndex = (nextLevel - 1)  * numberOfSceneInALevel
////        activeItems = game.scenes[scenceIndex].urls
////        playerItems = activeItems.shuffled()
//        refreshID = UUID()
//        matches = [Bool](repeating: false, count: 4)
//        matchePlayer = [Bool](repeating: false, count: 4)
//        isFinished = false
//        isLoading = false
//        isFinishedLevel1 = false
//        timeRemaining = 30
    }
    
    
    func reStartGame(){
//        //        let startingBugs = possibleBugs.randomElement() ?? "Toys"
////        isLoadeds = [Bool](repeating: false, count: 4)
//        results.removeAll()
//        let sceneNumber = game.scenes.count
////        currentLevel = 1
////        for _ in 0 ..< sceneNumber{
////            results.append("")
////        }
//        if currentLevel < numberOfLevel{
//            for _ in 0 ..< numberOfSceneInALevel{
//                results.append("")
//            }
//        }else{
//            let theRestScene = sceneNumber - (currentLevel - 1) * 5
//            for _ in 0 ..< theRestScene{
//                results.append("")
//            }
//        }
//        activeBugs = ["Pear","Colors","Fruits","Toys"]
//        playerBugs = activeBugs.shuffled()
//        score = 0
//        scenceIndex = 0
//        activeItems = game.scenes[0].title
//        playerItems = activeItems.shuffled()
//        refreshID = UUID()
//        matches = [Bool](repeating: false, count: 4)
//        matchePlayer = [Bool](repeating: false, count: 4)
//        isFinished = false
//        isLoading = false
//        isFinishedLevel1 = false
//        gameOver = false
//        timeRemaining = 30
//
    }
    
    func startGame(){
        //        let startingBugs = possibleBugs.randomElement() ?? "Toys"
//        isLoadeds = [Bool](repeating: false, count: 4)
        results.removeAll()
        let sceneNumber = numberOfQuestions
        currentLevel = 1
//        for _ in 0 ..< sceneNumber{
//            results.append("")
//        }
        if currentLevel < numberOfLevel{
            for _ in 0 ..< numberOfSceneInALevel{
                results.append("")
            }
        }else{
            let theRestScene = sceneNumber - (currentLevel - 1) * 5
            for _ in 0 ..< theRestScene{
                results.append("")
            }
        }
        score = 0
//        currentQuestionIndex = 0
        activeItems = pairGame.title
        playerItems = activeItems.shuffled()
        slotToWord = [nil, nil, nil, nil]
        refreshID = UUID()
        matches = [Bool](repeating: false, count: 4)
        matchePlayer = [Bool](repeating: false, count: 4)
        isFinished = false
        isLoading = false
        isFinishedLevel1 = false
        gameOver = false
        timeRemaining = 30
        
    }
    
    func randomBug() -> String{
//        possibleBugs.randomElement() ?? "pencil"
        "text"
    }
    func playAudio(fileName: String) {
//        if let url = Bundle.main.url(forResource: fileName, withExtension: "mp3") {
//            do {
////                print("😀 url audio check: ")
//                player = try AVAudioPlayer(contentsOf: url)
//                player?.play()
//            } catch {
//                print("Error playing audio: \(error)")
//            }
//        }
    }
}

/// A colored "cable" between a paired English card and Vietnamese card, with a dot
/// at each end. Draws itself from the English end to the Vietnamese end on appear.
struct PairLineView: View {
    let from: CGPoint
    let to: CGPoint
    let color: Color
    @State private var progress: CGFloat = 0

    var body: some View {
        ZStack {
            Path { path in
                path.move(to: from)
                path.addLine(to: to)
            }
            .trim(from: 0, to: progress)
            .stroke(color, style: StrokeStyle(lineWidth: 4, lineCap: .round))
            .shadow(color: .black.opacity(0.2), radius: 1, y: 1)

            Circle()
                .fill(color)
                .frame(width: 12, height: 12)
                .position(from)
            Circle()
                .fill(color)
                .frame(width: 12, height: 12)
                .position(to)
                .opacity(progress == 1 ? 1 : 0)
        }
        .animation(.easeInOut(duration: 0.2), value: color)
        .onAppear {
            withAnimation(.easeOut(duration: 0.3)) {
                progress = 1
            }
        }
    }
}
