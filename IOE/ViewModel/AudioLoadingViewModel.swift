//
//  AudioLoadingViewModel.swift
//  Ezy English
//
//  Created by Hoang Minh Tien on 6/10/24.
//

//
//  ImageLoadingViewModel.swift
//  DowloadingImages
//
//  Created by Hoang Minh Tien on 11/9/24.
//

import Foundation
import SwiftUI
import Combine

//@Observable
@MainActor
class AudioLoadingViewModel: ObservableObject{
    @Published  var audioData: Data? = nil
    @Published  var isLoading: Bool = false
    var cancellables = Set<AnyCancellable>()
    
//    let manager = PhotoModelCacheManager.instance
    let manager = AudioModelFileManager.instance
    let urlSring: String
    let audioKey: String
    init(url: String,  key: String){
        print("😀 Init Audio VM here: \(key)")
        urlSring.self = url
        audioKey.self = key.filter{!$0.isWhitespace}
//        getImage()
        getAudio()
        print("😀 End of Init Audio VM here: \(key)")
    }
    
    
    func getAudio(){
        if let savedAudio =  manager.get(key: audioKey){
            audioData = savedAudio
            print("Getting saved Audio!: \(audioKey)")
        }else{
            print("Downloading Audio now!:  \(audioKey)")
//            downloadAudio()
            Task{
                await downloadAudio2()
            }
            
//            Task{
//                await downloadImage()
//                print("Downloading Image now!")
//            }
        }
        
    }
    
    func downloadAudio2() async{
        self.isLoading = true
        guard let   url =  URL(string: urlSring) else{return}
        do{
            let (data, _) = try await URLSession.shared.data(from: url)
            self.audioData = data
            self.isLoading = false
            self.manager.add(key: self.audioKey, value: self.audioData)
        }catch{
            self.isLoading = false
            print("Error in loading Audio: \(error)")
        }
    }
    
//    func downloadAudio(){
//        isLoading = true
//        guard let   url =  URL(string: urlSring) else{return}
//        URLSession.shared.dataTaskPublisher(for: url)
////            .map{Data($0.data)}
//            .map{$0.data}
//            .receive(on: DispatchQueue.main)
//            .sink {[weak self] _ in
//                self?.isLoading = false
//            } receiveValue: { [weak self] returnedAudio in
//                guard let self = self
////                      let audioData = returnedAudio
//                else{
//                    return
//                }
//                self.audioData = returnedAudio
//                self.manager.add(key: self.audioKey, value: self.audioData)// add to the cache
//            }
//            .store(in: &cancellables)
//
////            .map{ (data, response) -> UIImage? in
////                return UIImage(data: data)
////            }
//    }
    
    //that the point to change from Combine to Async temporary disble for the lesson
//    func downloadImage() async{
//
//        isLoading = true
//        guard let url = URL(string: urlSring) else {
//            isLoading = false
//            return}
//        do{
//            let (data, _) = try await URLSession.shared.data(from: url)
//            isLoading = false
//            guard let image = UIImage(data: data) else {return }
//            self.image = image
//            manager.add(key: self.imageKey, value: image)
//        }catch{
//            print("error: \(error)")
//        }
//    }
}
