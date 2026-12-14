//
//  LearnDetailView.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Created by Hoang Minh Tien on 22/3/25.
//

import SwiftUI
import AVKit
//import SpriteKit

struct LearnDetailView: View {
    //    @Binding var isShowingWelcomeSheet: Bool
    @State private var currentPage = 0 // ✅ Track the current page index
    @State private var player: AVAudioPlayer?
    @State private var isPlaying = false
    @State private var totalTime: TimeInterval = 0.0
    @State private var currentTime: TimeInterval = 0.0
    @State private var scrollPosition: String? = nil
    @State private var itemName: String? = nil
    @State private var scrollID: Int? = 0
    @State private var isAudioFileURLValid: Bool = false
    
    @Environment(\.dismiss) private var dismiss
    let manager = AudioModelFileManager.instance
    var topic: WordTopic
    //    @Binding var hidingTabBar : Bool
    @State private var changing = 1.0
    @State private var isFinishedTheLesson = false
    @Environment(\.scenePhase) var scenePhase
    @State private var playMusic = true
    
    @State private var total = 0
    let height = UIScreen.main.bounds.height
    
    @EnvironmentObject var router: Router
    //    @EnvironmentObject var audioLoader: AudioLoadingViewModel
    
    
    @State private var animationTimer: Timer?
    
    @State private var audioName: String?
    
    /// <#Description#>
    var body: some View {
        ZStack{
            if isFinishedTheLesson{
                ZStack{
                    Image("GreatJob")
                        .resizable()
                        .scaledToFill()
                        .ignoresSafeArea()
                    VStack{
                        Text("Congratulations!")
                            .foregroundStyle(.purple.gradient)
                            .font(.system(size: 45))
                            .fontWeight(.bold)
                            .padding(5)
                        Text("You've completed the \(topic.text) lesson!")
                            .foregroundStyle(.blue)
                            .font(.largeTitle)
                            .fontWeight(.bold)
                            .onChange(of: playMusic) { newvalue in
                                if newvalue == true{
                                    //                                    playBackgroundAudio(fileName: "Musicgame1")
                                    SoundManager.instance.playSound(sound: .Musicgame1)
                                }else{
                                    SoundManager.instance.pauseSound()
                                    //                                    pauseBackgroundAudio()
                                }
                            }
                    }
                    
                    .offset(y: -65)
                    
                }
                
                .ignoresSafeArea()
                .onAppear{
                    //                    playAudio(fileName: "cheeringsound")
                    //                    player?.stop()
                    //                    playAudio(fileName: "FinishLesson")
                    SoundManager.instance.playSound(sound: .FinishLesson)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 5){
                        dismiss()
                    }
                }
                HStack{
                    Button{
                        dismiss()
                    }label:{
                        //                                Image(systemName: "arrowshape.turn.up.backward.fill")
                        Image("back-view")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 50, height: 50)
                            .padding(.top, 30)
                            .padding(.trailing, 10)
                    }
                    Button{
                        playMusic.toggle()
                    }label:{
                        //                                Image(systemName: "arrowshape.turn.up.backward.fill")
                        Image(playMusic ? "mute" : "unmute")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 50, height: 50)
                            .padding(.top, 30)
                            .padding(.leading,0)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                
            }
            
            else{
                Group {
                    if total == 0{
                        LoadingView()
                    }
                    else{
                        //                        ZStack {
                        TabView(selection: $currentPage) { // ✅ Bind TabView to currentPage
                            ForEach( topic.scenes.indices/*0 ..< total*/, id:\.self){ index in
                                let topicDetail = topic.scenes[index]
                                Rectangle()
                                    .fill(.clear)
                                    .overlay{
                                        //                                            DownloadingImageView(url: topic.imageUrl, key: topic.text, audioUrl: "", audioKey: "x")
                                        Image("background")
                                            .scaledToFill()
                                    }
                                //                                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                                //                                            .blur(radius: isFinishedTheLesson ? 2 : 0)
                                //                                            .animation(.bouncy, value: isFinishedTheLesson)
                                    .overlay (/*alignment: .center*/){
                                        DownloadingImageView(url: topicDetail.imageUrl, key: topicDetail.word
                                                             , audioUrl: topicDetail.audioUrl
                                                             , audioKey: topicDetail.word
                                        )
                                        
                                        .cornerRadius(10)
                                        .frame(width: height / 1.5, height: height / 1.5)
                                        //                                                    .background(.red)
                                        .scaleEffect(changing)
                                        .rotation3DEffect(Angle.degrees(changing == 1 ? 10 : -10), axis: (x: 0, y: 0, z: 1))
                                        .animation(.linear.repeatForever().speed(0.2), value: changing)
                                    }
                                    .overlay(alignment: .topTrailing){
                                        VStack{
                                            Text(topicDetail.word)
                                                .font(.system(size: 70))
                                            Text(topicDetail.meaning)
                                                .font(.system(size: 50))
                                        }
                                        .fontWeight(.heavy)
                                        .foregroundStyle(.yellow)
                                        .scaleEffect(changing)
                                        .animation(.easeInOut.repeatForever().speed(0.3), value: changing )
                                        .textBorder(color: .black, lineWidth: 5)
                                        .padding(15)
                                    }
                                    .onTapGesture {
                                        if let path = manager.getAudioPath(key: "\(topicDetail.word)"){
                                            playAudio()
                                            
                                        }
                                    }
                                    .task (id: index) {
                                        guard index == currentPage else { return }
                                        stopAudio()
                                        player = nil
                                        isAudioFileURLValid = false
                                        
                                        audioName = topicDetail.audioUrl.fileNameWithoutExtension
                                        
                                        
                                        //                                                print("🎬 Scene changed to: \(currentScene.id)")
                                        //                                                print("🔊 Audio URL: '\(currentScene.audioUrl)'")
                                        
                                        guard !topicDetail.audioUrl.isEmpty, let audioName = audioName else {
                                            print("⚠️ No audio for this scene")
                                            return
                                        }
                                        
                                        // OPTIMIZATION: Check if audio already exists locally
                                        if let path = manager.getAudioPath(key: audioName),
                                           FileManager.default.fileExists(atPath: path.path) {
                                            print("💾 Audio already cached locally: \(path.lastPathComponent)")
                                            isAudioFileURLValid = true
                                            setupDownloadedAudio(path)
                                            try? await Task.sleep(for: .seconds(0.2))
                                            playAudio()
                                            
                                            // Start animation timer
                                            animationTimer?.invalidate()
                                            animationTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
                                                withAnimation(.linear(duration: 1)) {
                                                    changing = changing == 1 ? 0.8 : 1
                                                }
                                            }
                                            return
                                        }
                                        
                                        // Audio NOT cached - validate URL and wait for download
                                        print("🌐 Audio not cached, validating URL...")
                                        isAudioFileURLValid = await topicDetail.audioUrl.isValidURL()
                                        print("✅ Audio URL valid: \(isAudioFileURLValid)")
                                        
                                        guard isAudioFileURLValid else {
                                            print("❌ Invalid audio URL, skipping playback")
                                            return
                                        }
                                        
                                        //                                                print("🎵 Waiting for audio to download: \(audioName)")
                                        
                                        // Wait for audio to be downloaded (retry up to 15 times)
                                        var actualPath: URL? = nil
                                        for attempt in 1...15 {
                                            if let path = manager.getAudioPath(key: audioName),
                                               FileManager.default.fileExists(atPath: path.path) {
                                                actualPath = path
                                                print("📁 ✅ Audio downloaded on attempt \(attempt): \(path.lastPathComponent)")
                                                break
                                            }
                                            print("⏳ Waiting for download... attempt \(attempt)/15")
                                            try? await Task.sleep(for: .seconds(0.3))
                                        }
                                        
                                        if let path = actualPath {
                                            setupDownloadedAudio(path)
                                            try? await Task.sleep(for: .seconds(0.2))
                                            playAudio()
                                        } else {
                                            print("❌ Audio NOT downloaded after 4.5 seconds")
                                        }
                                        
                                        // Start animation timer
                                        animationTimer?.invalidate()
                                        animationTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
                                            withAnimation(.linear(duration: 1)) {
                                                changing = changing == 1 ? 0.8 : 1
                                            }
                                        }
                                    }
                                    .onDisappear {
                                        stopAudio()
                                        animationTimer?.invalidate()
                                        animationTimer = nil
                                    }
                                //                                            .onAppear {
                                //                                                Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { timer in
                                //                                                    withAnimation(.linear(duration: 1)) {
                                //                                                        changing = changing == 1 ? 0.8 : 1
                                //                                                    }
                                //                                                }
                                //                                            }
                                //                                            .overlay {
                                //                                                if isFinishedTheLesson{
                                //                                                    VStack{
                                //                                                        Text("Finish the game")
                                //                                                            .font(.system(size: 25))
                                //                                                            .fontWeight(.bold)
                                //                                                            .foregroundStyle(.green)
                                //                                                    }
                                //                                                    .background(.yellow.opacity(0.3))
                                //                                                    .ignoresSafeArea()
                                //                                                }
                                //                                            }
                                
                                //                                                setupDownloadedAudio(path)
                                //                                                playAudio()
                                
                                
                                
                                //                                    }
                                //                                    .frame(maxWidth: /*@START_MENU_TOKEN@*/.infinity/*@END_MENU_TOKEN@*/, maxHeight: .infinity)
                                    .tag(index) // ✅ Assign a tag to each page
                            }
                        }
                    }
                }
                        .background(.blue)
                        .tabViewStyle(PageTabViewStyle())
                        .ignoresSafeArea()
                        .overlay{
                            VStack (alignment:.leading){
                                HStack{
                                    Button{
                                        dismiss()
                                    }label:{
                                        Image("back-view")
                                            .resizable()
                                            .scaledToFit()
                                            .frame(width: 50, height: 50)
                                            .padding(.top, 10)
                                            .padding(.leading, 30)
                                            .padding(.trailing, 10)
                                    }
                                    Button{
                                        playMusic.toggle()
                                    }label:{
                                        Image(playMusic ? "mute" : "unmute")
                                            .resizable()
                                            .scaledToFit()
                                            .frame(width: 50, height: 50)
                                            .padding(.top, 10)
                                            .padding(.leading,0)
                                    }
                                    
                                }
                                Spacer()
                                // ✅ Navigation Buttons
                                HStack {
                                    Button {
                                        if currentPage > 0 {
                                            withAnimation {
                                                currentPage -= 1
                                            }
                                        }
                                    } label:{
                                        //                                Image(systemName: "backward.end.fill")
                                        Image("back")
                                            .resizable()
                                            .scaledToFit()
                                            .frame(width: 50, height: 50)
                                            .opacity(scrollID == topic.scenes.first?.id ?  0 : 1)
                                            .padding(10)
                                    }
                                    .opacity(currentPage == 0 ? 0 : 1)
                                    .disabled(currentPage == 0) // Disable if on the first page
                                    .padding()
                                    
                                    Spacer()
                                    
                                    Button {
                                        if currentPage < total - 1 {
                                            withAnimation {
                                                currentPage += 1
                                            }
                                        } else {
                                            isFinishedTheLesson = true
                                        }
                                    }     label:{
                                        Image(currentPage == total - 1 ? "Finish" : "next")
                                            .resizable()
                                            .scaledToFit()
                                            .frame(width: 50, height: 50)
                                            .opacity(scrollID == topic.scenes.last?.id ?  0 : 1)
                                            .padding(10)
                                        
                                    }
                                    .padding()
                                }
                                //                                .padding(.top, DeviceType.isIPad ? 900 : 0)
                            }
                        }
                        .ignoresSafeArea()
                    //                        .background(.red)
                        .interactiveDismissDisabled()
                        .onAppear{
                            //                            if currentPage == 0{
                            //                                let path = manager.getAudioPath(key: "\(topic.scenes[0].word)")
                            //                                setupDownloadedAudio(path)
                            //                                DispatchQueue.main.asyncAfter(deadline: .now() + 1){
                            //                                    playAudio()
                            //                                }
                            //                            }
                        }
                        .onChange(of: currentPage) { newValue in
                            changing = Double.random(in: 0.8...1)
                            player?.stop()
                            if let path = manager.getAudioPath(key: "\(topic.scenes[newValue].word)") {
                                setupDownloadedAudio(path)
                                Task { @MainActor in
                                    try? await Task.sleep(for: .seconds(0.5))
                                    playAudio()
                                }
                            }
                            if newValue == topic.scenes.count - 1{
                                DispatchQueue.main.asyncAfter(deadline: .now() + 2){
                                    isFinishedTheLesson = true
                                }
                            }else{
                                isFinishedTheLesson = false
                            }
                        }
               
            }

        }
        .onChange(of: playMusic) { newvalue in
            if newvalue {
                BackgroundMusicManager.shared.play(fileName: "Musicgame1", volume: 0.3)
            } else {
                BackgroundMusicManager.shared.pause()
            }
        }
    
    
        .onChange(of: scenePhase){newScenePhase in
            if (newScenePhase == .inactive || newScenePhase == .background){
                BackgroundMusicManager.shared.pause()
            }else{
                DispatchQueue.main.asyncAfter(deadline: .now() + 2){
                    if playMusic {
                        BackgroundMusicManager.shared.play(fileName: "Musicgame1", volume: 0.3)
                    }
                }
            }
        }
        .toolbar(.hidden, for: .tabBar)
        .navigationBarBackButtonHidden()
        .onAppear {
            UIPageControl.appearance().currentPageIndicatorTintColor = .label
            UIPageControl.appearance().pageIndicatorTintColor = .systemGray
        }
        .onAppear{
            total = topic.scenes.count
            //            print("Total: \(total)")
        }
        .onAppear{
            DispatchQueue.main.asyncAfter(deadline: .now() + 2){
                BackgroundMusicManager.shared.play(fileName: "Musicgame1", volume: 0.3)
            }
            withAnimation(.easeInOut(duration: 0.5)){
                router.hidingTabBar = true
            }
        }
        .onDisappear{
            BackgroundMusicManager.shared.stop()
            withAnimation(.easeInOut(duration: 0.5)){
                router.hidingTabBar = false
            }
        }
    }
    
}
extension LearnDetailView{
    private func setupDownloadedAudio(_ audioPath: URL?){
        guard let url = audioPath else {return}
        print("LDV 🥲 setup Audio: \(url)")
        
        guard FileManager.default.fileExists(atPath: url.path) else {
            print("LDV File does not exist at path: \(url.path)")
            return
        }
        
        do{
            // Configure audio session to allow mixing with background music
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try AVAudioSession.sharedInstance().setActive(true)
            
            //            print("Not error here 1 ")
            player = try AVAudioPlayer(contentsOf: url)
            //            print("Not error here 2")
            player?.prepareToPlay()
            //            print("Not error here 3")
            totalTime = player?.duration ?? 0.0
            //            print("settup audio 4")
        }catch{
            print("ldv Error loading audio: \(error)")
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
        player?.setVolume(5, fadeDuration: 0)
        player?.play()
        isPlaying = true
        //        print("play audio")
    }
    private func stopAudio(){
        player?.stop()
        // Don't stop background music here!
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
}

#Preview {
    LearnDetailView(topic: topics[0])
        .environmentObject(Router())
}



