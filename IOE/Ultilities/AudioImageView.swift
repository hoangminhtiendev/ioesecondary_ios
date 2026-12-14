////
////  AudioImageView.swift
////  IOE
////
////  Created by Hoang Minh Tien on 26/1/25.
////
//
//import SwiftUI
//import AVFoundation
//
//struct AudioImageView: View {
//    let imageURL: String?
//    let audioUrl: String?
//    let answer: String
////    let manager = AudioModelFileManager.instance
//@State private var player: AVAudioPlayer?
//    
//    var body: some View {
//        HStack{
//            if let urlString = imageURL, let audioUrlString = audioUrl{
//                if URL(string: urlString) != nil || URL(string: audioUrlString) != nil {
//                    DownloadingImageView(url: urlString, key: answer, audioUrl: audioUrlString, audioKey: answer, size: 100, isShowSpeaker: audioUrl != "none")
//                        .id("\(urlString)-\(answer)") 
//                }
//            }
//        }
//    }
////    func playDownloadedAudio(_ audioPath: URL?){
////        print("Check Audio input: \(String(describing: audioPath))")
////        guard let url = audioPath else {return}
////        
////        guard FileManager.default.fileExists(atPath: url.path) else {
////            print("File does not exist at path: \(url.path)")
////            return
////        }
////        
////        do{
////            player = try AVAudioPlayer(contentsOf: url)
////            player?.prepareToPlay()
////            player?.play()
////        }catch{
////            print("Error loading audio: \(error)")
////        }
////    }
//}
//
//#Preview {
//    AudioImageView(imageURL: "https://hoangminhtiendev.github.io/photos/farmanimals/chicken.png", audioUrl: "https://hoangminhtiendev.github.io/audios/farmanimals/chicken.mp3", answer: "dfdf")
//}
//
//
