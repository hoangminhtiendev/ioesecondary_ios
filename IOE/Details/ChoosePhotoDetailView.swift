//
//  ChoosePhotoDetailView.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Created by Hoang Minh Tien on 3/4/25.
//

import SwiftUI

struct ChoosePhotoDetailView: View {
    @AppStorage("showHintAfterSubmit") var showHintAfterSubmit = false
    let currentScene: ChoosePhoto
    let numberOfQuestions: Int
    let testId: Int?
    @Binding var currentQuestionIndex: Int
    @Binding var answers: [MixedAnswerDataType]
    let calledFromReview: Bool
    let wrongAnswerIndex: [Int]?
    var calledFromTest: Bool = false
    @Binding var showFinishConfirmation: Bool?
    var onExitReview: (() -> Void)? = nil
    
    @State private var showFinishAlert = false
    @State private var showChooseAlert = false
    @State private var showResult = false
    @State private var showReview = false
    @State private var showDoneAlert = false
    @State private var showHint: Bool = false
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var viewModel: ViewModel
    @EnvironmentObject var router: Router
    @State private var selectedIndex: Int? = nil
    @State private var choiceOrigins: [Int: CGPoint] = [:]
    let manager = AudioModelFileManager.instance
    
    @State private var player: AVAudioPlayer?
    @State private var isPlaying = false
    @State private var totalTime: TimeInterval = 0.0
    @State private var currentTime: TimeInterval = 0.0
    @State private var isAudioFileURLValid: Bool = false
    
    // ✅ Track image loading and rendering state
    @State private var imagesLoaded: [Bool] = [false, false, false]
    @State private var allImagesLoaded: Bool = false
    @State private var imagesRendered: [Bool] = [false, false, false]
    @State private var allImagesRendered: Bool = false
    // ✅ Tracks which images fell back to showing `imageName` as text
    // (invalid url), so the layout can switch to a VStack when that text is
    // long enough to look cramped in a row.
    @State private var imagesFallingBack: [Bool] = [false, false, false]
    
    @EnvironmentObject var  triggerParticle:  TriggerParicle
    
    private var audioName: String? {
        currentScene.audioUrl.fileNameWithoutExtension
    }
    // ✅ The view's own available width, measured live via .onGeometryChange
    // below instead of reading UIScreen.main.bounds (which doesn't track
    // this view's actual layout space).
    @State private var measuredContainerWidth: CGFloat = 375
    
    // Width of the stacked text-fallback row: just wide enough for the
    // longest imageName (so short names don't get stretched into an
    // oversized box), but never more than 80% of the available width.
    private var textRowWidth: CGFloat {
        min(maxImageNameTextWidth, measuredContainerWidth * 0.8)
    }
    
    // The box width needed to show the longest imageName on one line, using
    // the same font + horizontal padding as OptimizedImageView's hug-content
    // fallback rendering (28pt bold rounded, 20pt padding each side).
    private var maxImageNameTextWidth: CGFloat {
        let fontSize = OptimizedImageView.fallbackFontSize
        let baseFont = UIFont.systemFont(ofSize: fontSize, weight: .bold)
        let font: UIFont
        if let roundedDescriptor = baseFont.fontDescriptor.withDesign(.rounded) {
            font = UIFont(descriptor: roundedDescriptor, size: fontSize)
        } else {
            font = baseFont
        }
        let horizontalTextPadding: CGFloat = 40
        let widestTextWidth = currentScene.imageNames
            .map { ($0 as NSString).size(withAttributes: [.font: font]).width }
            .max() ?? 0
        return widestTextWidth + horizontalTextPadding
    }
    // ✅ A row of text fallbacks reads fine when short, but a long one
    // (>10 characters) gets cramped next to the others — stack vertically
    // instead once that's the case.
    private var shouldStackImagesVertically: Bool {
        currentScene.imageUrls.indices.contains { index in
            (imagesFallingBack[safe: index] ?? false) && (currentScene.imageNames[safe: index]?.count ?? 0) > 6
        }
    }
    private var imageSpacing: CGFloat { DeviceType.isIPad ? 40 : 30 }

    // Side of each photo: 150 on iPhone. iPad grows it, but still fits every photo of
    // the scene side by side in the measured width (portrait iPads are the tight case).
    private var photoSide: CGFloat {
        guard DeviceType.isIPad else { return 150 }
        let count = CGFloat(max(currentScene.imageUrls.count, 1))
        let fitting = (measuredContainerWidth - 80 - imageSpacing * (count - 1)) / count
        return max(150, min(Self.maxIPadPhotoSide, fitting))
    }
    private static let maxIPadPhotoSide: CGFloat = 240

    var body: some View {
        VStack{
//            Text(currentScene.question)
            AttributedText(currentScene.question)
                .font(.system(size: DeviceType.scaled(32), weight: .bold, design: .rounded))
                .minimumScaleFactor(0.5)
                .padding(.leading, 10)
            let imagesLayout: AnyLayout = shouldStackImagesVertically
            ? AnyLayout(VStackLayout(spacing: DeviceType.scaled(20)))
            : AnyLayout(HStackLayout(spacing: imageSpacing))
            imagesLayout {
                //                        ForEach(0..<photoNumbers, id:\.self){index in
                ForEach(currentScene.imageUrls.indices, id: \.self) { index in
                    // ✅ Optimized image view with render tracking
                    OptimizedImageView(
                        url: currentScene.imageUrls[index],
                        // `[safe:]`: a scene's imageNames can be shorter than its imageUrls.
                        imageName: currentScene.imageNames[safe: index],
                        key: currentScene.imageUrls[index].fileNameWithoutExtension ?? "image_\(index)",
                        // Downsampled once on load, so iPad asks for the largest size it may show
                        // (photoSide can still grow after the first width measurement).
                        maxSize: DeviceType.isIPad
                            ? CGSize(width: Self.maxIPadPhotoSide, height: Self.maxIPadPhotoSide)
                            : CGSize(width: 150, height: 150),
                        // Guarded: the flag arrays are only resized in `.task`, so they
                        // can briefly lag a scene with a different number of images.
                        onRendered: {
                            if imagesRendered.indices.contains(index) { imagesRendered[index] = true }
                            checkAllImagesRendered()
                        },
                        onFallbackChanged: { isFallingBack in
                            if imagesFallingBack.indices.contains(index) { imagesFallingBack[index] = isFallingBack }
                        },
                        fallbackHeightHugsContent: shouldStackImagesVertically
                    ).frame(
                        minWidth: shouldStackImagesVertically ? nil : photoSide,
                        maxWidth: shouldStackImagesVertically ? textRowWidth : photoSide,
                        minHeight: shouldStackImagesVertically ? nil : photoSide,
                        maxHeight: shouldStackImagesVertically ? nil : photoSide
                    )
                    .overlay{
                        if viewModel.answeredQuestions[answeredQuestionsIndex] == nil{
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(lineWidth: 5)
                                .foregroundStyle(selectedIndex == index ? .blue : .gray)
                        }else{
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(lineWidth: 5)
                                .foregroundStyle( getRectColor(atIndex: index))
                            
                        }
                    }
                    .onTapGesture { _ in
                        withAnimation{
                            selectedIndex = index
                            SoundManager.instance.playSound(sound: .waterDrop)
                        }
                        
                    }
                    .trackAnswerOrigin(id: index, into: $choiceOrigins)
                }
            }
            .padding(.top, shouldStackImagesVertically ? 40 : 0)
            
            if isAudioFileURLValid, allImagesRendered, let audioName = audioName {
                
                DownloadingImageView(
                    url: "",
                    key: "None",
                    audioUrl: currentScene.audioUrl,
                    audioKey: audioName,
                    isShowSpeaker: true
                    
                    //currentScene.imageNames[currentScene.correctIndex]
                )
                .frame(height: DeviceType.scaled(60))
                
                //                .frame(width: 50, height: 50)  // Hide the audio-only image view
                .padding()
                
            }else {
                ProgressView()
            }
            //            .hidden()  // Make it completely hidden
            
            
        }
        .task (id: currentScene.id){
            // ✅ Reset state for new scene
            stopAudio()
            player = nil
            isAudioFileURLValid = false
            allImagesLoaded = false
            allImagesRendered = false
            // Sized from the scene, not hard-coded to 3 — a JSON row with 2 or 4
            // images used to index past the end of these arrays.
            let imageCount = currentScene.imageUrls.count
            imagesLoaded = Array(repeating: false, count: imageCount)
            imagesRendered = Array(repeating: false, count: imageCount)
            imagesFallingBack = Array(repeating: false, count: imageCount)
            
            print("🎬 Scene changed to: \(currentScene.id)")
            print("🔊 Audio URL: '\(currentScene.audioUrl)'")
            
            // ✅ STEP 1: Load all 3 images in parallel
            print("🖼️ Starting parallel image loading...")
                await loadAllImagesInParallel()
            print("✅ All images loaded!")
            
            // ✅ STEP 2: Wait for images to be rendered on screen
            print("⏳ Waiting for images to render...")
            // Note: Audio will play when allImagesRendered becomes true
            // (triggered by OptimizedImageView's onRendered callbacks)
            
            // ✅ STEP 3: Download (if needed) and set up audio
            guard !currentScene.audioUrl.isEmpty, let audioName = audioName else {
                print("⚠️ No audio for this scene")
                return
            }
            
            if !isValidCachedAudio(key: audioName) {
                print("🌐 Audio not cached, downloading: \(audioName)")
                await downloadAudioFile(from: currentScene.audioUrl, key: audioName)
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
                await downloadAudioFile(from: currentScene.audioUrl, key: audioName)
                guard !Task.isCancelled else { return }
                if isValidCachedAudio(key: audioName), let audioPath = manager.getAudioPath(key: audioName) {
                    await setupDownloadedAudio(audioPath)
                }
            }
            
            guard !Task.isCancelled, player != nil else {
                print("❌ Scene audio unavailable: \(currentScene.audioUrl)")
                return
            }
            
            isAudioFileURLValid = true
            
            // ✅ STEP 4: Play if images are already rendered — otherwise
            // checkAllImagesRendered() plays it once they finish rendering.
            if allImagesRendered {
                try? await Task.sleep(for: .seconds(0.2))
                playAudio()
            }
        }
        //        .task (id: currentScene.id){
        //            // stop previous
        //            stopAudio()
        //            player = nil
        //            isAudioFileURLValid = false
        //
        //            if !currentScene.audioUrl.isEmpty {
        //                isAudioFileURLValid = await currentScene.audioUrl.isValidURL()
        ////                print("✅ Audio URL valid: \(isAudioFileURLValid)")
        //            }
        //            if isAudioFileURLValid, let audioName = audioName{
        //                if
        //                    let path = manager.getAudioPath(key: audioName)
        //
        //                {
        //                    setupDownloadedAudio(path)
        //
        //                    Task { @MainActor in
        //                        try? await Task.sleep(for: .seconds(0.5))
        //                                    playAudio()
        //                      }
        //                }
        //            }
        //        }
        .id("choosePhoto-\(currentScene.id))")
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.size.width
        } action: { newWidth in
            if newWidth > 0 { measuredContainerWidth = newWidth }
        }
        .overlay (alignment: .bottomTrailing){
            Button{
                //                if !calledFromReview{
                //                    if viewModel.answeredQuestions[currentQuestionIndex] == nil
                //                    {
                //
                //                        if let selectedIndex{
                //                            answers[currentQuestionIndex] = .choosePhoto(selectedIndex)
                //    //                        if currentScene.correctIndex == selectedIndex{
                //    //                            print("right")
                //    //                            viewModel.answeredQuestions[currentQuestionIndex]  = true
                //    //                        }else{
                //    //                            viewModel.answeredQuestions[currentQuestionIndex]  = false
                //    //                            print("wrong")
                //    //                        }
                //                            viewModel.answeredQuestions[currentQuestionIndex] = currentScene.correctIndex == selectedIndex
                //                            if  viewModel.answeredQuestions[currentQuestionIndex] == true {
                //                                triggerParticle.trigger = true
                //                                SoundManager.instance.playSound(sound: .correctSound)
                //                                HapticManager.instance.notification(type: .success)
                //                            }else {
                //                                SoundManager.instance.playSound(sound: .wrongSound)
                //                                HapticManager.instance.notification(type: .error)
                //                            }
                //                                if !showHintAfterSubmit{
                //                                    if currentScene.correctIndex == selectedIndex || calledFromTest{
                //                                        if currentQuestionIndex < numberOfQuestions - 1{
                //                                            currentQuestionIndex += 1
                //                                        }else{
                //            //                                showFinishAlert.toggle()
                //                                            showResult.toggle()
                //                                        }
                //                                    }else if !calledFromTest{
                //                                        showHint.toggle()
                //                                    }
                //
                //                                }else if !calledFromTest{
                //                                    showHint.toggle()
                //                                }
                ////                            print("check \(currentQuestionIndex) - \(numberOfQuestions)")
                //
                //                        }else{
                ////                            print("check 2 \(currentQuestionIndex) - \(numberOfQuestions)")
                //                            showChooseAlert.toggle()
                //
                //                        }
                //                    }else{
                //                        showDoneAlert.toggle()
                //                    }
                //                }else if !calledFromTest{
                //                    showHint.toggle()
                //                }
                
                if !calledFromReview {
                    guard viewModel.answeredQuestions[currentQuestionIndex] == nil else {
                        //                        showDoneAlert.toggle()
                        //                        return
                        if currentQuestionIndex < numberOfQuestions - 1 {
//                            showDoneAlert.toggle()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
                                    withAnimation {
                                    currentQuestionIndex += 1
                                    }
                                }
                        } else if calledFromTest {
                            showFinishConfirmation = true
                        }
                        return
                    }
                    
                    guard let selectedIndex else {
                        showChooseAlert.toggle()
                        return
                    }
                    
                    // Save answer
                    answers[currentQuestionIndex] = .choosePhoto(selectedIndex)
                    
                    let isCorrect = currentScene.correctIndex == selectedIndex
                    viewModel.answeredQuestions[currentQuestionIndex] = isCorrect
                    
                    // Feedback
                    if isCorrect {
//                        if !calledFromTest{
                            triggerParticle.celebrate(origin: choiceOrigins[selectedIndex])
//                        }
                        SoundManager.instance.playSound(sound: .correctSound)
                        HapticManager.playSuccess()
                    } else {
                        SoundManager.instance.playSound(sound: .wrongSound)
                        HapticManager.playError()
                    }
                    
                    // Navigation
                    if showHintAfterSubmit && !calledFromTest {
                        showHint.toggle()
                    } else if isCorrect || calledFromTest {
                        if currentQuestionIndex < numberOfQuestions - 1 {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
                                withAnimation {
                                    currentQuestionIndex += 1
                                }
                            }
                        } else {
                            if !calledFromTest{
                                showResult.toggle()
                            } else {
                                showFinishConfirmation = true
                                
                            }
                        }
                    } else {
                        // Wrong answer, not in test mode, hint not shown after submit
                        showHint.toggle()
                    }
                }
                else if !calledFromTest{
                    showHint.toggle()
                }
                //                print("current index: \(currentQuestionIndex) / \(sceneNumbers)")
            }label: {
                TextSubmitButtonView(calledFromReview: calledFromReview, currentQuestionIndex: currentQuestionIndex, numberOfQuestion: numberOfQuestions)
            }
        }
        //        .onAppear{
        //            print("current \(currentQuestionIndex)")
        //            print("current chosePhoto\(currentScene)")
        //        }
        .onChange(of: currentScene){_ in
            selectedIndex = nil
            // Stop audio when scene changes
            stopAudio()
            player = nil
        }
        .showResultAlert(showResult: $showResult, showReview: $showReview, showHintAfterSumit: $showHintAfterSubmit/*, questionViewModel: questionViewModel*//*, testId: testId,*/, calledFromReview: calledFromReview, answers: $answers, currentQuestionIndex: $currentQuestionIndex)
        .showSubmitedAlert(showDoneAlert: $showDoneAlert, currentQuestionIndex: $currentQuestionIndex, showResult: $showResult, calledFromReview: calledFromReview, numberOfQuestions: numberOfQuestions/*, questions: questions*/, hint: currentScene.hint,answers: $answers, testId: testId, showHint: $showHint/*, questionViewModel: questionViewModel*/)
        .systemTrayView($showHint){
            HintView(currentQuestionIndex: $currentQuestionIndex, hint: currentScene.hint, result: viewModel.answeredQuestions[currentQuestionIndex] ?? false, numberOfQuestions: numberOfQuestions, answers: $answers, calledFromReview: calledFromReview, onExitReview: onExitReview/*, testId: nil*/)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(.background)
        }
        .fullScreenCover(isPresented: $showReview) {
            ReviewWrongAnswersView(/*questions: questions ?? [],*/ answers: answers ,dismiss: dismiss)
        }
        //        .background(.red)
        //        .id("photo-\(photoTopic.id)-\(currentQuestionIndex)")
        .navigationBarBackButtonHidden()
        .kidAlert("Hoàn thành!", isPresented: $showFinishAlert, emoji: "🏁",
                  message: "Bạn đã làm xong rồi. Giỏi quá!", tint: .green)
        .kidAlert("Chưa hoàn thành", isPresented: $showChooseAlert, emoji: "🖼️",
                  message: "Hãy chọn một đáp án nhé!", tint: .orange)
    }
    
    // In review mode, `currentQuestionIndex` only counts the wrong-answer
    // subset shown here, while `viewModel.answeredQuestions` is indexed by
    // the full original question list — map through `wrongAnswerIndex` so
    // we look up the right slot in that full array.
    private var answeredQuestionsIndex: Int {
        if calledFromReview, let wrongIndex = wrongAnswerIndex?[safe: currentQuestionIndex] {
            return wrongIndex
        }
        return currentQuestionIndex
    }
    
    private func getRectColor(atIndex: Int) -> Color{
        
        guard currentQuestionIndex < answers.count else { return .gray }
        
        let currentIndex = answeredQuestionsIndex
        
        guard currentIndex < viewModel.answeredQuestions.count else { return .gray }
        
        let isAnsweredCorrectly = viewModel.answeredQuestions[currentIndex] == true
        
        switch answers[currentQuestionIndex] {
        case .choosePhoto(let index):
            if atIndex == index {
                return isAnsweredCorrectly ? .green : .red
            } else {
                return .gray
            }
        default:
            return .clear
        }
    }
    
    /// ✅ Check if all images are rendered, then play audio
    private func checkAllImagesRendered() {
        let allRendered = imagesRendered.allSatisfy { $0 }
        
        guard allRendered, !allImagesRendered else { return }
        
        allImagesRendered = true
        print("✅ All images RENDERED on screen!")
        
        // ✅ Play audio now that images are visible
        if isAudioFileURLValid, player != nil {
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(0.2))
                playAudio()
            }
        }
    }
    //    private func getColor(choice: Int) -> Color {
    //        let mayaBlue = Color(red: 115/255, green: 194/255, blue: 251/255)
    //        let incorrectColor = Color.red.opacity(0.8)
    //
    //        guard currentQuestionIndex < answers.count else { return mayaBlue }
    //
    //        if !calledFromReview {
    //            print("getcolor \(choice) - \(selectedChoiceIndex)")
    //            if let isCorrect = questionViewModel.answeredQuestions[currentQuestionIndex] {
    //                switch answers[currentQuestionIndex] {
    //                case .completeSentence:
    //                    return .clear
    //                case .multiChoice(let selectedChoice):
    //                    return choice == selectedChoice ? (isCorrect ? .green : incorrectColor) : mayaBlue
    //                case .grammar(_):
    //                    return .clear
    //                case .paringGame(_):
    //                     return   .clear
    //                case .choosePhoto(_):
    //                    return .clear
    //                }
    //            } else {
    //                print("getcolor \(choice) - \(selectedChoiceIndex)")
    //                return selectedChoiceIndex == choice ? .blue : mayaBlue
    //            }
    //        } else {
    //            print("getcolor2 \(choice) - \(selectedChoiceIndex)")
    //            switch answers[currentQuestionIndex] {
    //            case .completeSentence:
    //                return .clear
    //            case .multiChoice(let selectedChoice):
    //                return choice == selectedChoice
    //                    ? (multiChoice.correctAnswerIndex == selectedChoice ? .green : incorrectColor)
    //                    : mayaBlue
    //            case .grammar(_):
    //                return .clear
    //            case .paringGame(_):
    //                return .clear
    //            case .choosePhoto(_):
    //                return .clear
    //            }
    //        }
    //    }
    
    
    
}

import AVKit
extension ChoosePhotoDetailView {
    
    /// ✅ Load all of the scene's images in parallel and wait for completion
    private func loadAllImagesInParallel() async {
        //        let imageManager = PhotoModelFileManager.instance

        // A task group over the scene's own URLs instead of three hard-coded
        // `async let`s reading imageUrls[0...2] — those trapped on any scene with
        // fewer than 3 images (device crash report, 21 Sep). Snapshot the URLs so
        // a scene change mid-load can't shift the indices under us.
        let urls = currentScene.imageUrls
        var results = [Bool](repeating: false, count: urls.count)
        await withTaskGroup(of: (Int, Bool).self) { group in
            for (index, url) in urls.enumerated() {
                group.addTask {
                    let loaded = await loadSingleImage(
                        url: url,
                        key: url.fileNameWithoutExtension ?? "image_\(index)",
                        index: index
                    )
                    return (index, loaded)
                }
            }
            // ✅ Wait for ALL images to complete
            for await (index, loaded) in group {
                results[index] = loaded
            }
        }

        print("📊 Loading results: \(results)")
        allImagesLoaded = true
    }
    
    /// Load a single image (either from cache or download)
    private func loadSingleImage(url: String, key: String, index: Int) async -> Bool {
        let imageManager = PhotoModelFileManager.instance
        let cleanKey = key.filter { !$0.isWhitespace }
        
        print("🖼️ [\(index)] Starting load for: \(cleanKey)")
        
        // Check if image exists in cache/file manager
        if imageManager.exists(key: cleanKey) {
            print("✅ [\(index)] Image cached: \(cleanKey)")
            if imagesLoaded.indices.contains(index) { imagesLoaded[index] = true }
            return true
        }
        
        // Image not cached - validate URL
        guard await url.isValidImageURL() else {
            print("❌ [\(index)] Invalid image URL: \(url)")
            return false
        }
        
        // Download image
        guard let imageUrl = URL(string: url) else {
            print("❌ [\(index)] Invalid URL format")
            return false
        }
        
        do {
            let (data, _) = try await URLSession.shared.data(from: imageUrl)
            
            if let image = UIImage(data: data) {
                // Save to file manager
                imageManager.add(key: cleanKey, value: image)
                print("✅ [\(index)] Image downloaded and cached: \(cleanKey)")
                if imagesLoaded.indices.contains(index) { imagesLoaded[index] = true }
                return true
            } else {
                print("❌ [\(index)] Failed to create UIImage from data")
                return false
            }
        } catch {
            print("❌ [\(index)] Download error: \(error)")
            return false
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
            print("LDV ❌ Error downloading scene audio: \(error)")
        }
    }
    
    private func setupDownloadedAudio(_ audioPath: URL?) async {
        print("LDV 🔵 setupDownloadedAudio called")
        
        guard let url = audioPath else {
            print("LDV ❌ audioPath is nil!")
            return
        }
        
        print("LDV 🎵 Setting up audio from: \(url.lastPathComponent)")
        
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
            totalTime = player?.duration ?? 0.0
            print("LDV ✅ Player ready - duration: \(totalTime)s")
        } catch {
            print("LDV ❌ Error creating player: \(error)")
        }
    }
    
    private func setupAudio(_ audioName: String){
        guard let url = Bundle.main.url(forResource: audioName, withExtension: ".mp3") else {return}
        print("setup audio OK: \(url)")
        do{
            player = try AVAudioPlayer(contentsOf: url)
            player?.prepareToPlay()
            totalTime = player?.duration ?? 0.0
            //            print("settup audio")
        }catch{
            print("Error loading audio: \(error)")
        }
    }
    private func playAudio(){
        //        player?.setVolume(5, fadeDuration: 0)
        //        player?.play()
        //        isPlaying = true
        
        guard let player = player else {
            print("❌ playAudio() called but player is nil!")
            return
        }
        
        print("🎵 playAudio() - player exists, attempting to play...")
        print("📊 Player duration: \(player.duration)s")
        print("📊 Player isPlaying: \(player.isPlaying)")
        
        //        player.setVolume(5, fadeDuration: 0)
        let didPlay = player.play()
        isPlaying = didPlay
        
        print("📊 play() returned: \(didPlay)")
        print("📊 Player isPlaying after play(): \(player.isPlaying)")
        
        if !didPlay {
            print("❌ Audio failed to play! Retrying shortly...")
            // Session may still be settling right after entering the quiz
            // (racing with BackgroundMusicManager start/stop) — retry once.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                isPlaying = player.play()
            }
        } else {
            print("✅ Audio is playing!")
        }
        //        print("play audio")
    }
    private func stopAudio(){
        player?.stop()
        isPlaying = false
    }
    private func updateProgress(){
        guard let player = player else {return}
        currentTime = player.currentTime
    }
    
    private func audioTime(to time: TimeInterval){
        player?.currentTime = time
    }
    
    private func timeString(time: TimeInterval) -> String{
        let minute = Int (time) / 60
        let seconds = Int (time) % 60
        return String(format: "%02d:%02d", minute, seconds)
    }
    func playAudio(fileName: String) {
        if let url = Bundle.main.url(forResource: fileName, withExtension: "mp3") {
            do {
                //                print("😀 url audio check: ")
                player = try AVAudioPlayer(contentsOf: url)
                player?.play()
            } catch {
                //                print("Error playing audio: \(error)")
            }
        }
    }
    
    //    func playBackgroundAudio(fileName: String) {
    //        if let url = Bundle.main.url(forResource: fileName, withExtension: "mp3") {
    //            do {
    //                //                print("😀 url audio check: ")
    //                playerBackground = try AVAudioPlayer(contentsOf: url)
    //                playerBackground?.setVolume(0.1, fadeDuration: 5)
    //                playerBackground?.numberOfLoops = 100
    //                playerBackground?.play()
    //            } catch {
    //                print("Error playing audio: \(error)")
    //            }
    //        }
    //    }
    //
    //    func pauseBackgroundAudio() {
    //        playerBackground?.pause()
    //    }
    
}

//extension String {
//    var fileNameWithoutExtension: String? {
//        guard let url = URL(string: self) else { return nil }
//        return url.deletingPathExtension().lastPathComponent
//    }
//
//    // Add this new method
//    func isValidURL() async -> Bool {
//        guard let url = URL(string: self) else { return false }
//
//        var request = URLRequest(url: url)
//        request.httpMethod = "HEAD"
//        request.timeoutInterval = 10
//
//        do {
//            let (_, response) = try await URLSession.shared.data(for: request)
//
//            if let httpResponse = response as? HTTPURLResponse {
//                return (200...299).contains(httpResponse.statusCode)
//            }
//            return false
//        } catch {
//            return false
//        }
//    }
//
//    // For images specifically
//    func isValidImageURL() async -> Bool {
//        guard let url = URL(string: self) else { return false }
//
//        do {
//            let (data, response) = try await URLSession.shared.data(from: url)
//
//            guard let httpResponse = response as? HTTPURLResponse,
//                  (200...299).contains(httpResponse.statusCode) else {
//                return false
//            }
//
//            return UIImage(data: data) != nil
//        } catch {
//            return false
//        }
//    }
//        //usage
////    let isValid = await "https://example.com/image.jpg".isValidURL()
////    let isValidImage = await "https://example.com/image.jpg".isValidImageURL()
//}

#Preview {
    ChoosePhotoDetailView(currentScene: photoScenes[0], numberOfQuestions: photoScenes.count, testId: nil, currentQuestionIndex: .constant(0), answers: .constant([MixedAnswerDataType.choosePhoto(100),MixedAnswerDataType.choosePhoto(100)]), calledFromReview: false, wrongAnswerIndex: nil, showFinishConfirmation: .constant(nil))
        .environmentObject(ViewModel())
}
// MARK: - Optimized Image View
/// ✅ Optimized image view that downsamples large images and tracks rendering
struct OptimizedImageView: View {
    let url: String
    var imageName: String? = nil
    let key: String
    let maxSize: CGSize
    let onRendered: () -> Void
    /// ✅ Reports whenever this view switches to (or out of) showing the
    /// `imageName` text fallback, so a parent can react — e.g. rearranging a
    /// row of these views into a column when a fallback's text is long.
    var onFallbackChanged: ((Bool) -> Void)? = nil
    /// ✅ When true, the text fallback sizes itself to its text instead of
    /// filling all available space — for callers (like the stacked-column
    /// case) that want the row's width but a height that wraps the text.
    var fallbackHeightHugsContent: Bool = false
    /// Font size of the `imageName` text fallback; ChoosePhotoDetailView measures text with it too.
    static var fallbackFontSize: CGFloat { DeviceType.scaled(28) }
    
    @State private var optimizedImage: UIImage?
    @State private var useFallbackImage = false
    @State private var isLoading = true
    
    var body: some View {
        Group {
            if let image = optimizedImage {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .onAppear {
                        // ✅ Image is now visible on screen
                        onRendered()
                    }
            } else if useFallbackImage, let imageName {
                // ✅ Invalid imageUrl -> fall back to a text rectangle showing imageName
                if fallbackHeightHugsContent {
                    // A bare Shape has no intrinsic size and expands to fill
                    // whatever height it's offered, so overlaying text on one
                    // (as below) can't "wrap" — put the shape in `.background`
                    // instead, which sizes itself to the text it decorates.
                    Text(imageName)
                        .font(.system(size: Self.fallbackFontSize, weight: .bold, design: .rounded))
                        .foregroundStyle(Color(hex:"#3b46aa"))
                        .multilineTextAlignment(.leading)
                        .minimumScaleFactor(0.7)
                        .lineLimit(2)
                        .padding(.vertical, 8)
                        .padding(.horizontal, 8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background {
                            RoundedRectangle(cornerRadius: 10)
                                .fill(.white)
                        }
                    //                        .padding(.horizontal, 20)
                        .onAppear {
                            onRendered()
                        }
                } else {
                    // Same frame as the photo case
                    RoundedRectangle(cornerRadius: 10)
                        .fill(.white)
                        .overlay {
                            Text(imageName)
                                .font(.system(size: Self.fallbackFontSize, weight: .bold, design: .rounded))
                                .foregroundStyle(Color(hex:"#3b46aa"))
                                .multilineTextAlignment(.center)
                                .lineLimit(2)
                                .padding(8)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .onAppear {
                            onRendered()
                        }
                }
            } else {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .task {
            await loadOptimizedImage()
        }
        .onChange(of: useFallbackImage) {  newValue in
            onFallbackChanged?(newValue)
        }
    }
    
    private func loadOptimizedImage() async {
        let imageManager = PhotoModelFileManager.instance
        let cleanKey = key.filter { !$0.isWhitespace }
        
        // Check if image exists in cache
        if let cachedImage = imageManager.get(key: cleanKey) {
            // ✅ Downsample cached image for faster rendering
            optimizedImage = await downsampleImage(cachedImage, to: maxSize)
            isLoading = false
            return
        }
        
        // Not cached - validate and download
        guard await url.isValidImageURL() else {
            print("❌ Invalid image URL: \(url), falling back to imageName: \(imageName ?? "nil")")
            useFallbackImage = imageName != nil
            isLoading = false
            return
        }
        
        guard let imageUrl = URL(string: url) else {
            useFallbackImage = imageName != nil
            isLoading = false
            return
        }
        
        do {
            let (data, _) = try await URLSession.shared.data(from: imageUrl)
            
            if let fullImage = UIImage(data: data) {
                // Save full image to cache
                imageManager.add(key: cleanKey, value: fullImage)
                
                // ✅ Downsample for display
                optimizedImage = await downsampleImage(fullImage, to: maxSize)
                isLoading = false
            } else {
                print("❌ Failed to create UIImage from downloaded data, falling back to imageName: \(imageName ?? "nil")")
                useFallbackImage = imageName != nil
                isLoading = false
            }
        } catch {
            print("❌ Download error: \(error), falling back to imageName: \(imageName ?? "nil")")
            useFallbackImage = imageName != nil
            isLoading = false
        }
    }
    
    /// ✅ Downsample image to target size for faster rendering
    private func downsampleImage(_ image: UIImage, to targetSize: CGSize) async -> UIImage {
        return await Task.detached(priority: .userInitiated) {
            let imageSize = image.size
            
            // If image is already small enough, return it
            if imageSize.width <= targetSize.width && imageSize.height <= targetSize.height {
                return image
            }
            
            // Calculate scale factor
            let widthRatio = targetSize.width / imageSize.width
            let heightRatio = targetSize.height / imageSize.height
            let scaleFactor = max(widthRatio, heightRatio)
            
            let scaledSize = CGSize(
                width: imageSize.width * scaleFactor,
                height: imageSize.height * scaleFactor
            )
            
            // Render downsampled image
            let renderer = UIGraphicsImageRenderer(size: scaledSize)
            let downsampled = renderer.image { _ in
                image.draw(in: CGRect(origin: .zero, size: scaledSize))
            }
            
            print("🖼️ Downsampled: \(imageSize) → \(scaledSize)")
            return downsampled
        }.value
    }
}

