//
//  AudioModelFileManager.swift
//  Ezy English
//
//  Created by Hoang Minh Tien on 4/10/24.
//

import Foundation
import SwiftUI
import AVFAudio
import AVFoundation
class AudioModelFileManager{
    static let instance = AudioModelFileManager()
    let folderName = "downloaded_audios"
    /// Grade subfolder (`Grade.mediaCacheFolder`), so grades whose files share a name
    /// (`apple.png`, `grammar-5`) don't overwrite each other. `nil` = grade 3, which keeps
    /// the root folder v2.2 already filled. Set by `ViewModel.switchGrade(to:)`.
    var gradeFolder: String? {
        didSet { createFolderIfNeeded() }
    }
    private init(){
        createFolderIfNeeded()
    }
    private func createFolderIfNeeded(){
        guard let url = getFolderPath() else {return}
        if !FileManager.default.fileExists(atPath: url.path){
            do{
                try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true, attributes: nil)
                print ("Created folder!")
            }catch{
                print ("Error creating folder: \(error)")
            }
        }
    }
    private func checkFileExist(imageName: String) -> Bool {
        guard let filePath = getAudioPath(key: imageName) else {return false}
        let fileManger = FileManager.default
        
        if fileManger.fileExists(atPath: filePath.path) {
            print("FILE: \(imageName) is AVAILABLE")
            return true
        } else {
            print("FILE: \(imageName) NOT AVAILABLE")
            return false
        }
    }
    
    func getDocumentsDirectory() -> URL {
        let paths = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)
        let documentsDirectory = paths[0]
        return documentsDirectory
    }
    
    func checkImageValid(key: String) -> Bool{
        guard let imagePath = getAudioPath(key: key)?.path() else {return false}
        do {
            let fileManager = FileManager.default
            let attributes = try fileManager.attributesOfItem(atPath: imagePath)
            print("File Attributes size: \(attributes[FileAttributeKey.size] as! UInt64) ")
            if (attributes[FileAttributeKey.size] as! UInt64) <= 0 {
                return false
            }
            for item in attributes {
                print(item)
            }
        } catch {
            print("Error in check image valid: \(error.localizedDescription)")
        }
        return true
    }
    
    private func getFolderPath() -> URL?{
        
        let root = FileManager
            .default
            .urls(for: .documentDirectory, in: .userDomainMask)
//            .urls(for: .cachesDirectory, in: .userDomainMask)
            .first?
            .appendingPathComponent(folderName)
        guard let gradeFolder else { return root }
        return root?.appendingPathComponent(gradeFolder, isDirectory: true)
    }
    //.../downloaded_photos/image_name.png
    func getAudioPath(key: String) -> URL?{
        guard let folder = getFolderPath() else {return  nil}
        return folder.appendingPathComponent(key.filter{!$0.isWhitespace} + ".mp3") //.mp3
    }
    func add(key: String, value: Data?){

        guard
            let data = value,
            let url = getAudioPath(key: key.filter{!$0.isWhitespace}) else {print ("Cannot add Audio")
            return}
        //removed when reviewing the lesson https://www.youtube.com/watch?v=fmVuOu8XOvQ&t=2922s
//        guard checkImageValid(key: key) else { return}
        do{
            
            try data.write(to: url, options: .completeFileProtectionUnlessOpen)
            print("Add audio \(data) OK at \(url)")
        }catch{
            print("Error saving Audio to file manager. \(error)")
        }
    }
    func get(key: String) ->  Data?{
        guard let url = getAudioPath(key: key.filter{!$0.isWhitespace}), FileManager.default.fileExists(atPath: url.path) else { print("getBack maybe error here: \(key)")
            return nil}

        //removed when reviewing the lesson https://www.youtube.com/watch?v=fmVuOu8XOvQ&t=2922s
        //        guard checkImageValid(key: key) else { print("invalid image")
//                remove(key: key)
//            return nil
//        }
        do{
//            print("getBack maybe error here key: \(key) ủrl: \(url)")
                return try Data(contentsOf: url)
         
        }catch{
            print("Cannot get the data")
            return nil
            
        }
        
//        return nil
        
    }
    
    func remove(key: String){
        guard let url = getAudioPath(key: key), FileManager.default.fileExists(atPath: url.path) else {return }
        do {
            try FileManager.default.removeItem(at: url)
            print("Successfully deleted file!")
        } catch {
            print("Error deleting file: \(error)")
        }
    }
    
}
