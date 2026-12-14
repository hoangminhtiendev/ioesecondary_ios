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
class ImageLoadingViewModel: ObservableObject{
    @Published  var image: UIImage? = nil
    @Published  var isLoading: Bool = false
    var cancellables = Set<AnyCancellable>()
    
//    let manager = PhotoModelCacheManager.instance
    let manager = PhotoModelFileManager.instance
    let urlSring: String
    let imageKey: String
    init(url: String,  key: String){
        print("😀 Init Image VM here: \(url)")
        urlSring.self = url
        imageKey.self = key.filter{!$0.isWhitespace}
//        getImage()
        getImage()
    }
    
    func getImage(){
        if let savedImage =  manager.get(key: imageKey){
            image = savedImage
            print("Getting saved Image!")
            print("Path of saved Image: \(String(describing: manager.getImagePath(key: imageKey)))")
        }else{
            print("Downloading Image now!")
            Task{
                await downloadImage2()
            }
            
//            Task{
//                await downloadImage()
//                print("Downloading Image now!")
//            }
        }
        
    }
    
    func downloadImage2() async{
        isLoading = true
        guard let url =  URL(string: urlSring) else{return}
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            
            //convert data to UIImage on the main thread
            if let image = UIImage(data: data){
                self.image = image
                self.manager.add(key: self.imageKey, value: image)
                self.isLoading = false
            }
            else{
                self.isLoading = false
            }
            
        } catch  {
            self.isLoading = false
            print("Error in downloading Image")
        }
        
    }
    
//    
//    func downloadImage(){
//        isLoading = true
//        guard let   url =  URL(string: urlSring) else{return}
//        URLSession.shared.dataTaskPublisher(for: url)
//            .map{UIImage(data: $0.data)}
//            .receive(on: DispatchQueue.main)
//            .sink {[weak self] _ in
//                self?.isLoading = false
//            } receiveValue: { [weak self] (returnedImage) in
//                guard let self = self,
//                      let image = returnedImage else{
//                    return
//                }
//                self.image = image
//                self.manager.add(key: self.imageKey, value: image)// add to the cache
//            }
//            .store(in: &cancellables)

//            .map{ (data, response) -> UIImage? in
//                return UIImage(data: data)
//            }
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
