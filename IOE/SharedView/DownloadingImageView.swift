//
//  DownloadingImageView.swift
//  DowloadingImages
//
//  Created by Hoang Minh Tien on 11/9/24.
//

import SwiftUI
import AVFoundation

@MainActor
struct DownloadingImageView: View {
//    @Environment(ImageLoadingViewModel.self) var ivm
    @State private var player: AVAudioPlayer?
    @StateObject var loader : ImageLoadingViewModel
    @StateObject var audioLoader: AudioLoadingViewModel
    var autoPlay: Bool = true
    var size: CGFloat? = 100
    var isShowSpeaker: Bool = true
    @State private var isValidImageUrl: Bool = false
    @State private var isValidAudioUrl: Bool = false
    
//    let index: Int
//    let currentPage: Int
//    var isCurrentPage: Bool {index == currentPage}
    init(url: String, key:  String, audioUrl: String, audioKey : String, size: CGFloat? = 100, isShowSpeaker: Bool = true
//         , index: Int, currentPage: Int
    ){
        _loader = StateObject(wrappedValue: ImageLoadingViewModel(url: url, key: key.filter{!$0.isWhitespace}))
        _audioLoader = StateObject(wrappedValue: AudioLoadingViewModel(url: audioUrl, key: audioKey.filter{!$0.isWhitespace}))
        self.size = size
//        self.index = index
//        self.currentPage = currentPage
        self.isShowSpeaker = isShowSpeaker  // ✅
    }
    var body: some View {
        VStack {
            // Display image only if URL is valid
            if isValidImageUrl {
                if let loadedImage = loader.image {
                    Image(uiImage: loadedImage)
                        .resizable()
//                        .scaledToFill()
//                        .frame(/*width: size, */height: size)
//                        .clipShape(RoundedRectangle(cornerRadius: 10))
                } else {
                    ProgressView()
                        .frame(height: size)
                }
            } else if !loader.urlSring.isEmpty {
                // Validating URL - show a temporary indicator
                ProgressView()
                    .frame(height: size)
            }
            
            // Display speaker only if audio URL is valid
            if isValidAudioUrl, let _ = audioLoader.audioData, isShowSpeaker {
                Button {
                    if let path = audioLoader.manager.getAudioPath(key: audioLoader.audioKey) {
                        playDownloadedAudio(path)
                    }
                } label: {
                    Image(systemName: "speaker.wave.2.fill")
                        .resizable()
                        .scaledToFit()
                        .frame(width: DeviceType.scaled(50), height: DeviceType.scaled(50))
                }
//                .onAppear {
//                    guard autoPlay else { return }
//                    guard isCurrentPage else { return }
//                    if let path = audioLoader.manager.getAudioPath(key: audioLoader.audioKey){
//                        playDownloadedAudio(path)
//                    }
//                }
            }
        }
        .task {
            let imageManager = PhotoModelFileManager.instance
            // Audio lives in AudioModelFileManager; checking the photo cache here made every
            // speaker wait on a network HEAD request, so cached audio never showed offline.
            if let path = audioLoader.manager.getAudioPath(key: audioLoader.audioKey),
               FileManager.default.fileExists(atPath: path.path) {
                print("✅ [] Audio cached: \(self.audioLoader.audioKey))")
              isValidAudioUrl = true
            } else  if !audioLoader.urlSring.isEmpty {
                isValidAudioUrl = await audioLoader.urlSring.isValidURL()
//                print("✅ Audio URL valid: \(isValidAudioUrl)")
            }
            
            // Validate URLs asynchronously
            if imageManager.exists(key: self.loader.imageKey) {
                print("✅ [] Image cached: \(self.loader.imageKey))")
                isValidImageUrl = true
            }
            else if !loader.urlSring.isEmpty {
                isValidImageUrl = await loader.urlSring.isValidImageURL()
//                print("✅ Image URL valid: \(isValidImageUrl)")
            }
            
//            if !audioLoader.urlSring.isEmpty {
//                isValidAudioUrl = await audioLoader.urlSring.isValidURL()
////                print("✅ Audio URL valid: \(isValidAudioUrl)")
//            }
            
//            print("📊 Final state - Image valid: \(isValidImageUrl), Audio valid: \(isValidAudioUrl)")
//            print("🖼️ Image loaded: \(loader.image != nil)")
//            print("🔊 Audio data loaded: \(audioLoader.audioData != nil)")
        }
//        .onChange(of: currentPage) {  newValue in
//            if newValue == index {
//                            // this view just became active
//                if let path = audioLoader.manager.getAudioPath(key: audioLoader.audioKey){
//                    playDownloadedAudio(path)
//                }
//                        }
//        }
    
    }
}

extension DownloadingImageView{
    func playDownloadedAudio(_ audioPath: URL?){
        print("Check Audio input: \(String(describing: audioPath))")
        guard let url = audioPath else {return}
        print("🥲 setup Audio: \(url)")
        
        guard FileManager.default.fileExists(atPath: url.path) else {
            print("File does not exist at path: \(url.path)")
            return
        }
        
        do{
            player = try AVAudioPlayer(contentsOf: url)
            player?.prepareToPlay()
            player?.play()
        }catch{
            print("Error loading audio: \(error)")
        }
    }
}




#Preview {
//    let ivm = ImageLoadingViewModel(url: "https://via.placeholder.com/600/92c952")
//    return 
    HStack(spacing: 0){
        DownloadingImageView(url: "https://hoangminhtiendev.github.io/ioe/photos/rice.png", key: "black", audioUrl: "https://hoangminhtiendev.github.io/audios/colors/blue.mp3", audioKey: "blue")
            .frame(width: 300, height: 300)
    }
//        .previewLayout(.sizeThatFits)
      
}
