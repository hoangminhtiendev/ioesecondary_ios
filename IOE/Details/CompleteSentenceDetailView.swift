//
//  CompleteSentenceDetailView.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Created by Hoang Minh Tien on 3/4/25.
//

import SwiftUI
import AVFAudio

struct CompleteSentenceDetailView: View {
//    @State private var calledFromReview: Bool = false
    @State private var userAnswers: [String] = []
    @State private var showFeedback = false
    @State private var feedbackMessage = ""
    @State private var score = 0
    @State private var showHint: Bool = false
    @State private var showResult = false
    @State private var showReview = false
    @State private var showAlert = false
    @State private var showDoneAlert = false
    @State private var testId: Int? = nil
    @State private var isKeyboardVisible = false
    // Plain @State, not @FocusState: each blank's keyboard focus is now driven manually
    // (see BackspaceAwareTextField), and @FocusState silently resets itself to nil the
    // instant no view in the tree claims it via `.focused(_:equals:)` — which is exactly
    // what a UIViewRepresentable-backed field can never do. Plain @State has no such
    // "must be claimed" bookkeeping, so it just holds whatever this app assigns it.
    @State private var focusedBlank: BlankFocus?
    // iPad only: visible height of the scroll view, used to center the sentence in it.
    @State private var viewportHeight: CGFloat = 0
//    @State private var keyboardHeight: CGFloat = 0


    let manager = AudioModelFileManager.instance
    @EnvironmentObject var questionViewModel: ViewModel
    @Environment(\.dismiss) var dismiss
    let completeSentence: CompleteSentence
    let numberOfQuestion: Int

    @Binding var currentQuestionIndex: Int
    @Binding var answers: [MixedAnswerDataType]
    let calledFromReview: Bool
    @EnvironmentObject var triggerParticle: TriggerParicle
    // Position of each blank's answer box, keyed by blank index, plus which one was
    // typed into most recently — the celebration bursts from there instead of the
    // submit button.
    @State private var blankOrigins: [Int: CGPoint] = [:]
    @State private var lastTypedBlankIndex: Int?
    @AppStorage("showHintAfterSubmit") var showHintAfterSubmit = true
//    let completeQuestions: [Question]?
//    @State private var isAudioFileURLValid: Bool = false
    @State private var player: AVAudioPlayer?
   

    var calledFromTest: Bool = false
    private var audioName: String? {
        completeSentence.audioUrl?.fileNameWithoutExtension
    }
    @Binding var showFinishConfirmation: Bool?
    var onExitReview: (() -> Void)? = nil
    var body: some View {
        ScrollViewReader{ proxy in
            ScrollView( showsIndicators: false){
                VStack(spacing: 5) {
                    //                    let sentence = completeSentenceTopic.scenes[currentQuestionIndex]
//                    if completeSentence.imageUrl != "" || completeSentence.audioUrl != ""{
//                        AudioImageView(imageURL: completeSentence.imageUrl, audioUrl: completeSentence.audioUrl , answer: "\(completeSentence.id)-\(completeSentence.answer)")
//                            .id("\(completeSentence.id)-\(completeSentence.answer)")
//                            .frame(width: 110, height: 110)
//                    }
                    if let audioName = audioName, let url = completeSentence.audioUrl {
                        
                            DownloadingImageView(
                                url: "",
                                key: "None",
                                audioUrl: url,
                                audioKey: audioName,
                                isShowSpeaker: true

                                //currentScene.imageNames[currentScene.correctIndex]
                            )
                            .id("audio-\(completeSentence.id)")  // Force recreation

                            .frame(height: DeviceType.scaled(60))

        //                .frame(width: 50, height: 50)  // Hide the audio-only image view
//                        .padding()

                    }
                    if DeviceType.isIPhone,
                       let answerKey = completeSentence.imageUrl?.fileNameWithoutExtension,
                       let imageUrl = completeSentence.imageUrl {
                        HStack(alignment: .center, spacing: 12) {
                            // ✅ Optimized image view with render tracking
                            OptimizedImageView(
                                url: imageUrl,
                                key: answerKey,
                                maxSize: CGSize(width: 150, height: 150),
                                onRendered: {

                                })
                            .id(answerKey)
                            .frame(width: 100, height: 100)

                            sentenceView(proxy: proxy)
                        }
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .fixedSize(horizontal: false, vertical: true)
                    } else {
                        if let answerKey = completeSentence.imageUrl?.fileNameWithoutExtension, let imageUrl = completeSentence.imageUrl {
                            // ✅ Optimized image view with render tracking
                            // iPad lands here (image above the sentence) and has room for a bigger picture.
                            OptimizedImageView(
                                url: imageUrl,
                                key: answerKey,
                                maxSize: DeviceType.isIPad ? CGSize(width: 260, height: 260) : CGSize(width: 150, height: 150),
                                onRendered: {

                                })
                            .id(answerKey)
                            .frame(width: DeviceType.isIPad ? 200 : 100, height: DeviceType.isIPad ? 200 : 100)
                        }

                        sentenceView(proxy: proxy)
                    }
                }
                .padding(.top, DeviceType.isIPad ? DeviceType.testTopBarInset : 55)
                // iPad: at least as tall as the visible scroll area (TestView already shrinks it
                // by the keyboard height), so the sentence sits centered between the top bar and
                // the keyboard instead of hugging the top bar.
                .iPadOnly { $0.frame(minHeight: viewportHeight) }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                .padding(.horizontal, 20)
//                .padding(.bottom, keyboardHeight > 0 ? keyboardHeight - 10 : 0)
//                .padding()
            }
            .iPadOnly {
                $0.onGeometryChange(for: CGFloat.self) { proxy in
                    proxy.size.height
                } action: { newHeight in
                    viewportHeight = newHeight
                }
            }
            //            .id("complete- \(completeSentence.id)-\(currentQuestionIndex)")
        }
        .padding(.top, 5)
        //        .padding(.bottom, self.keyboardHeight)
        .navigationBarBackButtonHidden()
//        .onAppear{
//            NotificationCenter.default.addObserver(forName: UIResponder.keyboardWillShowNotification, object: nil, queue: .main) { noti in
//                let value = noti.userInfo![UIResponder.keyboardFrameEndUserInfoKey] as! CGRect
//                let height = value.height
//                self.keyboardHeight = height
//            }
//
//            NotificationCenter.default.addObserver(forName: UIResponder.keyboardWillHideNotification, object: nil, queue: .main) { _ in
//
//                self.keyboardHeight = 0
//            }
//
//        }
        .overlay(alignment: .bottomTrailing){
            // Submit button
            Button{
//                if !showHintAfterSubmit{   //Disable 16102026
                    if questionViewModel.answeredQuestions[currentQuestionIndex] != nil{
//                        if !calledFromReview{
//                            showDoneAlert.toggle()// = true
//                        }else if !calledFromTest{
//                            showHint = true
//                        }
                        if !calledFromReview{
                            if currentQuestionIndex < numberOfQuestion - 1 {
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                                        withAnimation {
                                        currentQuestionIndex += 1
                                        }
                                    }
                            } else {
                                showFinishConfirmation = true
                            }
                        } else {
                                                        showHint = true

                        }
                    }else{
                        if hasIncompleteAnswer{
                            HapticManager.playSelection()
                            if !calledFromReview{
                                showAlert = true
                            }else if !calledFromTest{
                                showHint = true
                            }
                        }else{
                            if !calledFromReview{
                                checkAnswer(completeSenntence: completeSentence)
                                if showHintAfterSubmit && !calledFromTest{
                                    showHint = true
                                }
                            }
                        }
                    }
//                }
//                else if !calledFromTest{
//                    checkAnswer(completeSenntence: completeSentence)
//                    showHint = true
//                }
                    //Disable 16102026
//                else {
//                    if questionViewModel.answeredQuestions[currentQuestionIndex] != nil{
//                        if !calledFromReview{
//                            showDoneAlert.toggle()// = true
//                        }
//                    }else{
//                        if hasIncompleteAnswer{
//                            HapticManager.playSelection()
//                            if !calledFromReview{
//                                showAlert = true
//                            }
//                        }else{
//                            if !calledFromReview{
//                                checkAnswer(completeSenntence: completeSentence)
//                                if showHintAfterSubmit && !calledFromTest{
//                                    showHint = true
//                                }
//                            }
//                        }
//                    }
//                }
            }label:{
                TextSubmitButtonView(calledFromReview: calledFromReview, currentQuestionIndex: currentQuestionIndex, numberOfQuestion: numberOfQuestion)
            }
            .padding()
        }
        .showResultAlert(showResult: $showResult, showReview: $showReview, showHintAfterSumit: $showHintAfterSubmit,/* testId: testId, */calledFromReview: calledFromReview, answers: $answers, currentQuestionIndex: $currentQuestionIndex)
        
        .showSubmitedAlert(showDoneAlert: $showDoneAlert, currentQuestionIndex: $currentQuestionIndex, showResult: $showResult, calledFromReview: calledFromReview, numberOfQuestions: numberOfQuestion, /*questions: questions, */hint: completeSentence.hint,answers: $answers, testId: testId, showHint: $showHint/*, questionViewModel: questionViewModel*/)
//        .id("completeSentence-\(completeSentence.id))")
        .onChange(of: currentQuestionIndex){_ in
            showHint = false
            stopAudio()
            userAnswers = Array(repeating: "", count: completeSentence.answer.count)
            //            refreshID = UUID()

        }
     
        .task (id : completeSentence.id){
            stopAudio()
            player = nil

            guard let audioUrl = completeSentence.audioUrl, !audioUrl.isEmpty, let audioName = audioName else {
                print("⚠️ No audio for this scene")
                return
            }

            if !isValidCachedAudio(key: audioName) {
                print("🌐 Audio not cached, downloading: \(audioName)")
                await downloadAudioFile(from: audioUrl, key: audioName)
            } else {
                print("💾 Audio already cached locally: \(audioName)")
            }
            guard !Task.isCancelled else {
                print("⚠️ Task cancelled after download")
                return
            }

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
                await downloadAudioFile(from: audioUrl, key: audioName)
                guard !Task.isCancelled else { return }
                if isValidCachedAudio(key: audioName), let audioPath = manager.getAudioPath(key: audioName) {
                    await setupDownloadedAudio(audioPath)
                }
            }

            guard !Task.isCancelled, player != nil else {
                print("❌ Sentence audio unavailable: \(audioUrl)")
                return
            }

            // Small delay before playing
            try? await Task.sleep(for: .seconds(0.2))
            playAudio()
        }
        .onAppear{
            showHintAfterSubmit = false
            if userAnswers.count != completeSentence.answer.count {
                userAnswers = Array(repeating: "", count: completeSentence.answer.count)
            }
        }
        // onReceive unsubscribes with the view; addObserver in onAppear leaked one pair per question shown.
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
            isKeyboardVisible = true
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            isKeyboardVisible = false
        }
        .systemTrayView($showHint){
            HintView(currentQuestionIndex: $currentQuestionIndex, hint: completeSentence.hint, result: questionViewModel.answeredQuestions[currentQuestionIndex] ?? false/*, questions: questions*/, numberOfQuestions: numberOfQuestion, answers: $answers/*,questionViewModel: questionViewModel*/, calledFromReview: calledFromReview, onExitReview: onExitReview/*, testId: testId*/)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(.background)
        }
        .kidAlert("Bạn chưa điền đủ chữ", isPresented: $showAlert, emoji: "⌨️",
                  message: "Hãy điền hết các ô trống nhé!", tint: .orange)
        .fullScreenCover(isPresented: $showReview) {
            ReviewWrongAnswersView(/*questions: questions ?? [],*/ answers: answers ,dismiss: dismiss)
        }
        
    }
    // A run of "_" (letters of a blank may be space-separated, e.g. "_ _ _ _" for a
    // 4-letter word) becomes one blank; everything else is literal text. Blanks are
    // matched positionally to `completeSentence.answer`.
    private enum SentenceSegment {
        case text(String)
        case blank(Int)
    }

    // --- Old implementation: a "blank" was any run of underscore-groups glued by
    // ANY amount of whitespace (`[ \t]+`, one-or-more) — so a template like
    // "_ _ _ _  _ _   _ _   _ _ _" (four words, double/triple-spaced apart) always
    // collapsed into a SINGLE blank no matter how many words the author meant.
    // That's exactly the reported bug for topic id 89 ("This, is, my, can" — the
    // template has 4 word-groups, but this always produced 1 `.blank` segment, so
    // only `completeSentence.answer[0]` ("This", 4 letters) ever rendered and the
    // other 3 answers had nowhere to go. Commented out, not deleted, per request. ---
    // private func sentenceSegments(for sentence: String) -> [SentenceSegment] {
    //     guard let regex = try? NSRegularExpression(pattern: "_+(?:[ \\t]+_+)*") else {
    //         return [.text(sentence)]
    //     }
    //     let nsrange = NSRange(sentence.startIndex..<sentence.endIndex, in: sentence)
    //     var segments: [SentenceSegment] = []
    //     var lastEnd = sentence.startIndex
    //     var blankIndex = 0
    //     regex.enumerateMatches(in: sentence, range: nsrange) { match, _, _ in
    //         guard let match = match, let range = Range(match.range, in: sentence) else { return }
    //         if range.lowerBound > lastEnd {
    //             segments.append(.text(String(sentence[lastEnd..<range.lowerBound])))
    //         }
    //         segments.append(.blank(blankIndex))
    //         blankIndex += 1
    //         lastEnd = range.upperBound
    //     }
    //     if lastEnd < sentence.endIndex {
    //         segments.append(.text(String(sentence[lastEnd..<sentence.endIndex])))
    //     }
    //     return segments
    // }

    // The template's underscore/whitespace layout is ambiguous on its own: a run of
    // underscore-groups joined by whitespace can mean either "one blank, and the
    // space itself is a literal character of that blank's answer" (e.g. "_ _  _ _ _"
    // → answer "my hat", ONE blank, 6 boxes including the space — see the AnswerBoxesView
    // change that made a space a usual, boxed character) or "several separate blanks,
    // conventionally single-spaced within a word and double/triple-spaced apart" (e.g.
    // "_ _ _ _  _ _   _ _   _ _ _" → answer "This, is, my, can", 4 blanks). The sentence
    // text alone can't tell those apart — `completeSentence.answer.count` is the one
    // unambiguous source of truth for how many blanks were actually intended, so it
    // picks between the two readings:
    //   1. Group underscores into "regions" exactly like the old parser (glued by ANY
    //      run of whitespace). If that already yields one region per answer, use it as
    //      is — the common case, and every existing single-word blank keeps working
    //      unchanged.
    //   2. Otherwise, re-split each region into "word-groups" glued by exactly ONE
    //      space/tab — a run of 2+ whitespace is now a boundary, not glue. If THAT
    //      yields one word-group per answer, use those as the blanks instead.
    //   3. If neither count matches, fall back to one blank per region (old behavior)
    //      rather than guessing further.
    private func sentenceSegments(for sentence: String, answerCount: Int) -> [SentenceSegment] {
        guard let regionRegex = try? NSRegularExpression(pattern: "_+(?:[ \\t]+_+)*"),
              let wordGroupRegex = try? NSRegularExpression(pattern: "_+(?:[ \\t]_+)*") else {
            return [.text(sentence)]
        }
        let nsrange = NSRange(sentence.startIndex..<sentence.endIndex, in: sentence)
        var regionRanges: [Range<String.Index>] = []
        regionRegex.enumerateMatches(in: sentence, range: nsrange) { match, _, _ in
            guard let match = match, let range = Range(match.range, in: sentence) else { return }
            regionRanges.append(range)
        }

        let splitIntoWordGroups: Bool
        if regionRanges.count == answerCount {
            splitIntoWordGroups = false
        } else {
            let totalWordGroups = regionRanges.reduce(0) { total, range in
                let regionText = String(sentence[range])
                let subRange = NSRange(regionText.startIndex..<regionText.endIndex, in: regionText)
                return total + wordGroupRegex.numberOfMatches(in: regionText, range: subRange)
            }
            splitIntoWordGroups = totalWordGroups == answerCount
        }

        var segments: [SentenceSegment] = []
        var lastEnd = sentence.startIndex
        var blankIndex = 0
        for range in regionRanges {
            if range.lowerBound > lastEnd {
                segments.append(.text(String(sentence[lastEnd..<range.lowerBound])))
            }
            if splitIntoWordGroups {
                let regionText = String(sentence[range])
                let subNsrange = NSRange(regionText.startIndex..<regionText.endIndex, in: regionText)
                var subLastEnd = regionText.startIndex
                wordGroupRegex.enumerateMatches(in: regionText, range: subNsrange) { subMatch, _, _ in
                    guard let subMatch = subMatch, let subRange = Range(subMatch.range, in: regionText) else { return }
                    if subRange.lowerBound > subLastEnd {
                        segments.append(.text(String(regionText[subLastEnd..<subRange.lowerBound])))
                    }
                    segments.append(.blank(blankIndex))
                    blankIndex += 1
                    subLastEnd = subRange.upperBound
                }
                if subLastEnd < regionText.endIndex {
                    segments.append(.text(String(regionText[subLastEnd..<regionText.endIndex])))
                }
            } else {
                segments.append(.blank(blankIndex))
                blankIndex += 1
            }
            lastEnd = range.upperBound
        }
        if lastEnd < sentence.endIndex {
            segments.append(.text(String(sentence[lastEnd..<sentence.endIndex])))
        }
        return segments
    }

    // One non-breaking chunk of the sentence: a word, a blank, or a blank glued to the
    // punctuation right after it (".", "?"). The flow layout may only break between units.
    private enum SentencePiece {
        case word(String)
        case blank(Int)
    }

    private struct SentenceUnit: Identifiable {
        let id: Int
        var pieces: [SentencePiece]
        // A "\n" in the template. Rendered as a zero-size item that forces a new row.
        var isLineBreak = false
    }

    // Splits the segments from `sentenceSegments` at whitespace. Text and blanks that touch
    // (no whitespace between them) end up in the same unit.
    private func sentenceUnits(for sentence: String, answerCount: Int) -> [SentenceUnit] {
        var units: [SentenceUnit] = []
        var pieces: [SentencePiece] = []
        var word = ""
        func closeWord() {
            if !word.isEmpty { pieces.append(.word(word)); word = "" }
        }
        func closeUnit() {
            closeWord()
            if !pieces.isEmpty { units.append(SentenceUnit(id: units.count, pieces: pieces)); pieces = [] }
        }
        for segment in sentenceSegments(for: sentence, answerCount: answerCount) {
            switch segment {
            case .blank(let index):
                closeWord()
                pieces.append(.blank(index))
            case .text(let string):
                for character in string {
                    if character.isNewline {
                        closeUnit()
                        units.append(SentenceUnit(id: units.count, pieces: [], isLineBreak: true))
                    } else if character.isWhitespace {
                        closeUnit()
                    } else {
                        word.append(character)
                    }
                }
            }
        }
        closeUnit()
        return units
    }

    // Width of a space in the sentence font, used as the gap between units (the gap the
    // old `Text(" … ")` segments produced).
    private var wordGap: CGFloat {
        let size = DeviceType.scaled(28)
        let base = UIFont.systemFont(ofSize: size, weight: .bold)
        let font = base.fontDescriptor.withDesign(.rounded).map { UIFont(descriptor: $0, size: size) } ?? base
        return (" " as NSString).size(withAttributes: [.font: font]).width
    }

    private var hasIncompleteAnswer: Bool {
        // Indexes into `userAnswers` with the same `[safe:]` subscript the blanks
        // themselves write through, rather than requiring `userAnswers.count` to
        // already match `completeSentence.answer.count`. The eager resize
        // (.onChange(of: currentQuestionIndex)) can still lag a render behind, and
        // requiring an exact count match here meant a fully, correctly filled-in
        // answer got rejected as "incomplete" whenever that resize hadn't caught up
        // yet — the submit button would refuse to work even though every blank
        // visibly showed its full character count.
        completeSentence.answer.indices.contains { index in
            guard let answer = userAnswers[safe: index] else { return true }
            // A box tapped-then-deleted holds `clearedSlot`, not nothing (see
            // BackspaceAwareTextField) — it still counts toward `.count`, so length
            // alone would call this blank "complete" with a hole punched in the middle.
            return answer.count < completeSentence.answer[index].count
                || answer.contains(BackspaceAwareTextField.clearedSlot)
        }
    }

    @ViewBuilder
    private func sentenceView(proxy: ScrollViewProxy) -> some View {
        let isAnswered = questionViewModel.answeredQuestions[currentQuestionIndex] != nil || calledFromReview
        let answeredWords: [String] = {
            if case .completeSentence(let words) = answers[currentQuestionIndex] { return words }
            return []
        }()

        HStack(spacing: 0) {
            // Was: one flat HStack of Text/SpaceView segments (wrapped in a VStack above 100
            // characters). Boxes are fixed-width, so each Text only got the leftover width and
            // wrapped inside it while the row of boxes never reflowed. Now every word and every
            // blank is its own item in a flow layout, so the sentence wraps like a paragraph.
            // Pieces with no whitespace between them (a blank followed by ".") stay in one
            // unit and are never split across rows.
            WrappingSentenceLayout(hSpacing: wordGap, vSpacing: 6) {
                ForEach(sentenceUnits(for: completeSentence.sentence, answerCount: completeSentence.answer.count)) { unit in
                    if unit.isLineBreak {
                        Color.clear
                            .frame(width: 0, height: 0)
                            .layoutValue(key: SentenceLineBreakKey.self, value: true)
                    } else {
                        HStack(alignment: .center, spacing: 0) {
                            ForEach(Array(unit.pieces.enumerated()), id: \.offset) { _, piece in
                                switch piece {
                                case .word(let string):
                                    Text(string)
                                case .blank(let index):
                        if !isAnswered {
                            // Bounds-checked get/set instead of `$userAnswers[index]` (which would
                            // crash if out of range) — and, just as importantly, this keeps SpaceView
                            // as a single, unconditional view rather than branching between a real
                            // binding and `.constant("")`, which tears down and rebuilds the view
                            // (resetting @FocusState and dropping in-progress typing) every time it
                            // switches.
                            //
                            // The eager resize in .onChange(of: currentQuestionIndex)/.onAppear can
                            // still lag behind — confirmed live: typing into blank 1 of a 2-blank
                            // question logged `answersCount=1`, so `userAnswers` still had the
                            // *previous* single-blank question's size. With a plain bounds guard that
                            // write is silently dropped forever (the array never grows), which is
                            // exactly the "characters echo in the field but the count never updates"
                            // bug. Growing the array on write, instead of just guarding it, makes the
                            // setter correct regardless of whether the resize effect has caught up.
                            SpaceView(
                                expectedAnswer: completeSentence.answer[safe: index] ?? "",
                                userAnswer: Binding(
                                    get: { userAnswers[safe: index] ?? "" },
                                    set: { newValue in
                                        if userAnswers.count <= index {
                                            userAnswers.append(contentsOf: Array(repeating: "", count: index - userAnswers.count + 1))
                                        }
                                        userAnswers[index] = newValue
                                        lastTypedBlankIndex = index
                                    }
                                ),
                                focusedBlank: $focusedBlank,
                                focusValue: .blank(index),
                                autoFocus: index == 0,
                                fieldId: "blank-\(completeSentence.id)-\(index)",
                                isLastBlank: index == completeSentence.answer.count - 1
                            )
                            .id("blank-\(completeSentence.id)-\(index)")
                            .trackAnswerOrigin(id: index, into: $blankOrigins)
                        } else {
                            Text(answeredWords[safe: index] ?? "")
                                .background(.black.opacity(0.3))
                        }
                                }
                            }
                        }
                    }
                }
            }

            if isKeyboardVisible{
                Button{
                    // Resigning the responder chain directly hides the keyboard, but
                    // `focusedBlank` still points at whatever blank was just resigned —
                    // and `BackspaceAwareTextField.updateUIView` treats "isFocused but
                    // not first responder" as "should become first responder again."
                    // The keyboard-hide notification this resign triggers (see
                    // CompleteSentenceView's keyboardWillHideNotification observer,
                    // which updates keyboardHeight) causes exactly that re-render a
                    // moment later, popping the keyboard right back up with nothing
                    // ever visibly staying dismissed. Clearing `focusedBlank` first
                    // makes `isFocused` false for every blank, so that re-render finds
                    // nothing to re-focus.
                    focusedBlank = nil
                    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                }label: {
                    Image(systemName: "keyboard.chevron.compact.down")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(.white)
                        .padding(5)
                        .background(Color.blue)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .shadow(radius: 5)
                    //                                                   .padding()
                }.padding()
            }
        }
        .font(.system(size: DeviceType.scaled(28), weight: .bold, design: .rounded))
        .foregroundStyle(Color(hex:"#3b46aa"))
        .multilineTextAlignment(.center)
        .id(2)
        .onTapGesture {
            withAnimation {
                proxy.scrollTo(2, anchor: .center)
            }
        }
    }
    func checkAnswer(completeSenntence: CompleteSentence) {
        let correctAnswers = completeSenntence.answer.map { $0.lowercased().trimmingCharacters(in: .whitespacesAndNewlines) }
        // Built by indexing into `userAnswers` per expected blank (via `[safe:]`)
        // rather than mapping `userAnswers` directly — if its count hasn't caught up
        // to `completeSentence.answer.count` yet, `userAnswers.map { ... } ==
        // correctAnswers` would always be false (different array lengths), rejecting
        // a fully and correctly answered question as wrong.
        let submittedAnswers = completeSenntence.answer.indices.map { index in
            (userAnswers[safe: index] ?? "").lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if submittedAnswers == correctAnswers {
            questionViewModel.answeredQuestions[currentQuestionIndex] = true
            let lastBlankIndex = lastTypedBlankIndex ?? completeSentence.answer.count - 1
//            if !calledFromTest{
                triggerParticle.celebrate(origin: blankOrigins[lastBlankIndex])
//            }
            answers[currentQuestionIndex] = .completeSentence(userAnswers)

            if !showHintAfterSubmit{
                if currentQuestionIndex < numberOfQuestion - 1{
//                    if !calledFromTest{
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
                                withAnimation {
                                currentQuestionIndex += 1
                                }
                            }
//                    }
//                    else {
//                        withAnimation{
//                            currentQuestionIndex += 1
//                        }
//                    }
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

            SoundManager.instance.playSound(sound: .correctSound)
            HapticManager.playSuccess()
        } else {
            //             feedbackMessage = "Try again!"
            questionViewModel.answeredQuestions[currentQuestionIndex] = false
            answers[currentQuestionIndex] = .completeSentence(userAnswers)
            if !calledFromTest {
                showHint = true
            } else {
                if currentQuestionIndex < numberOfQuestion - 1{
//                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
//                            withAnimation {
//                            currentQuestionIndex += 1
//                            }
//                        }
                    withAnimation{
                        currentQuestionIndex += 1
                    }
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
            SoundManager.instance.playSound(sound: .wrongSound)
            HapticManager.playError()
        }
        userAnswers = Array(repeating: "", count: completeSentence.answer.count)

    }

    /// A cached file counts as valid only if it exists and isn't a truncated/corrupted leftover
    /// from an interrupted or overlapping download (a real mp3 is always well over 1KB).
    private func isValidCachedAudio(key: String) -> Bool {
        guard let path = manager.getAudioPath(key: key),
              FileManager.default.fileExists(atPath: path.path) else { return false }
        let size = (try? FileManager.default.attributesOfItem(atPath: path.path)[.size] as? Int64) ?? nil
        return (size ?? 0) > 1024
    }

    private func downloadAudioFile(from urlString: String, key: String) async {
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
            print("LDV ❌ Error downloading sentence audio: \(error)")
        }
    }

    private func setupDownloadedAudio(_ audioPath: URL?) async {
        print("LDV 🔵 setupDownloadedAudio called")

        guard let url = audioPath else {
            print("LDV ❌ audioPath is nil!")
            return
        }

        // File existence already checked in caller, but double-check for safety
        guard FileManager.default.fileExists(atPath: url.path) else {
            print("LDV ❌ File does not exist (should not happen!)")
            return
        }

        // ✅ Configure the audio session off the main thread to avoid blocking UI.
        // .mixWithOthers matches BackgroundMusicManager's category so switching
        // between them doesn't interrupt/deactivate each other's playback.
        await Task.detached(priority: .utility) {
            do {
                try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [.mixWithOthers])
                try AVAudioSession.sharedInstance().setActive(true)
            } catch {
                print("LDV ❌ Error configuring audio session: \(error)")
            }
        }.value

        do {
            player = try AVAudioPlayer(contentsOf: url)
            player?.prepareToPlay()
            print("LDV ✅ Player ready - duration: \(player?.duration ?? 0)s")
        } catch let error as NSError {
            print("LDV ❌ Error creating player: \(error)")
        }
    }
    private func playAudio(){
        guard let player = player else {
            print("❌ playAudio() called but player is nil!")
            return
        }

        if !player.play() {
            // Session may still be settling right after entering the quiz
            // (racing with BackgroundMusicManager start/stop) — retry once.
            print("❌ Audio failed to play! Retrying shortly...")
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                _ = player.play()
            }
        }
    }
    private func stopAudio(){
        player?.stop()
//        isPlaying = false
    }
}

// MARK: - Flow layout

/// Marks a subview as a forced line break (see `SentenceUnit.isLineBreak`).
struct SentenceLineBreakKey: LayoutValueKey {
    static let defaultValue = false
}

/// Lays subviews out left to right and wraps to a new row when the next one doesn't fit,
/// like words in a paragraph. Every row is centered, items are centered vertically within
/// their row, and the layout shrink-wraps to its widest row (so a short sentence sits in the
/// same place as it did in the old HStack). Subviews are measured at their ideal size, so
/// nothing is truncated or scaled; a single item wider than the row simply overflows.
struct WrappingSentenceLayout: Layout {
    var hSpacing: CGFloat
    var vSpacing: CGFloat

    struct Cache {
        var sizes: [CGSize]
        var breaks: [Bool]
    }

    struct Row: Equatable {
        var indices: [Int] = []
        var width: CGFloat = 0
        var height: CGFloat = 0
    }

    func makeCache(subviews: Subviews) -> Cache {
        Cache(
            sizes: subviews.map { $0.sizeThatFits(.unspecified) },
            breaks: subviews.map { $0[SentenceLineBreakKey.self] }
        )
    }

    /// Greedy row packing. Pure, so it is unit-tested directly.
    static func pack(sizes: [CGSize], breaks: [Bool], maxWidth: CGFloat, hSpacing: CGFloat) -> [Row] {
        var rows: [Row] = []
        var current = Row()
        for index in sizes.indices {
            if breaks[index] {
                rows.append(current)
                current = Row()
                continue
            }
            let size = sizes[index]
            let needed = current.indices.isEmpty ? size.width : current.width + hSpacing + size.width
            if needed > maxWidth, !current.indices.isEmpty {
                rows.append(current)
                current = Row(indices: [index], width: size.width, height: size.height)
            } else {
                current.indices.append(index)
                current.width = needed
                current.height = max(current.height, size.height)
            }
        }
        if !current.indices.isEmpty || rows.isEmpty { rows.append(current) }
        return rows
    }

    private func totalHeight(of rows: [Row]) -> CGFloat {
        rows.reduce(0) { $0 + $1.height } + vSpacing * CGFloat(max(rows.count - 1, 0))
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) -> CGSize {
        let rows = Self.pack(sizes: cache.sizes, breaks: cache.breaks, maxWidth: proposal.width ?? .infinity, hSpacing: hSpacing)
        return CGSize(width: rows.map(\.width).max() ?? 0, height: totalHeight(of: rows))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) {
        let rows = Self.pack(sizes: cache.sizes, breaks: cache.breaks, maxWidth: bounds.width, hSpacing: hSpacing)
        var y = bounds.minY
        for row in rows {
            var x = bounds.minX + max(0, (bounds.width - row.width) / 2)
            for index in row.indices {
                let size = cache.sizes[index]
                subviews[index].place(
                    at: CGPoint(x: x, y: y + (row.height - size.height) / 2),
                    anchor: .topLeading,
                    proposal: .unspecified
                )
                x += size.width + hSpacing
            }
            y += row.height + vSpacing
        }
    }
}

#if DEBUG
// MARK: - Previews
//
// Layout stress cases for the sentence row. The original preview used
// `currentQuestionIndex: 1` with a one-element `answers` array, which traps in
// `sentenceView` (`answers[currentQuestionIndex]`), so every case below uses index 0.
//
// Template syntax reminder (see `sentenceSegments`): a *single* space glues underscores
// into one blank ("_ _ _" = one 3-letter word), a *double* space separates two blanks.
// `answer.count` must equal the number of blanks. Pick a landscape iPhone (the app is
// landscape-only) and compare against the app's real behavior: the keyboard hides the
// lower half of the screen, and the Next button overlays the bottom-right corner.
struct CompleteSentencePreviewHost: View {
    let sentence: String
    let answer: [String]
    var review = false
    // iPhone 17 in landscape (the app's only iPhone orientation). `#Preview(traits:)` would
    // need iOS 17 and the app targets iOS 16, so the size is forced with a frame instead.
    var landscape = true

    @State private var index = 0
    @State private var answers: [MixedAnswerDataType]
    @StateObject private var viewModel = ViewModel()
    @StateObject private var particles = TriggerParicle()

    init(sentence: String, answer: [String], review: Bool = false, landscape: Bool = true) {
        self.sentence = sentence
        self.answer = answer
        self.review = review
        self.landscape = landscape
        _answers = State(initialValue: [.completeSentence(review ? answer : [])])
    }

    var body: some View {
        CompleteSentenceDetailView(
            completeSentence: CompleteSentence(
                id: 1,
                sentence: sentence,
                imageUrl: nil,
                audioUrl: nil,
                answer: answer,
                hint: answer.joined(separator: " ")
            ),
            numberOfQuestion: 2,
            currentQuestionIndex: $index,
            answers: $answers,
            calledFromReview: review,
            showFinishConfirmation: .constant(nil)
        )
        .environmentObject(viewModel)
        .environmentObject(particles)
        .background(
            LinearGradient(colors: [.cyan.opacity(0.35), .white], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
        )
        .frame(width: landscape ? 874 : nil, height: landscape ? 402 : nil)
    }
}

#Preview("1 · Short sentence (reference, must not change)") {
    CompleteSentencePreviewHost(
        sentence: "This is my _ _ _.",
        answer: ["dog"]
    )
}

#Preview("2 · Two blanks, text wraps (bug screenshot)") {
    // "living room": 6 + 4 boxes next to each other, long text on both sides.
    CompleteSentencePreviewHost(
        sentence: "There's a new sofa in the _ _ _ _ _ _  _ _ _ _. Dad is watching a film there.",
        answer: ["living", "room"]
    )
}

#Preview("3 · Five blanks, wider than the screen") {
    CompleteSentencePreviewHost(
        sentence: "_ _ _ _ _  _ _ _  _ _ _ _  _ _ _ _ _ _ _ _ _  _ _ _ _ _ _ _ in the school garden.",
        answer: ["There", "are", "many", "beautiful", "flowers"]
    )
}

#Preview("4 · Blank in the middle of long text") {
    CompleteSentencePreviewHost(
        sentence: "Every Saturday morning my little brother and I go to the park near our house and we _ _ _ _ _ _ _ with our new red ball until lunch time.",
        answer: ["playing"]
    )
}

#Preview("5 · One blank wider than the screen") {
    // 22 boxes ≈ 860 pt: wider than the text area, so this one blank overflows its row.
    // Not in shipped content (longest answer is 14 characters); kept as a known limit.
    CompleteSentencePreviewHost(
        sentence: "What does Dad like doing? ___",
        answer: ["He likes reading news."]
    )
}

#Preview("6 · Long passage with a line break (not in shipped content)") {
    CompleteSentencePreviewHost(
        sentence: "I am Robert. This is a photo of my family. This is my father. He is forty-two years old. He likes reading news. This is my mother. She is thirty-five years old. She is a housewife. She likes cooking. This is my brother. His name is Jack. Jack is only two years old. This is my sister. Her name is Ann. She is eight years old. I am eleven years old. I love my family.\n2. What does his mother like doing? ___",
        answer: ["She likes cooking."]
    )
}

#Preview("7 · Answered / review state") {
    // Same text as case 2, but showing the answered words instead of the input boxes.
    CompleteSentencePreviewHost(
        sentence: "There's a new sofa in the _ _ _ _ _ _  _ _ _ _. Dad is watching a film there.",
        answer: ["living", "room"],
        review: true
    )
}

#Preview("8 · Two blanks, portrait / iPad width") {
    CompleteSentencePreviewHost(
        sentence: "There's a new sofa in the _ _ _ _ _ _  _ _ _ _. Dad is watching a film there.",
        answer: ["living", "room"],
        landscape: false
    )
}
#endif
