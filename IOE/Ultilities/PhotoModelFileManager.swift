//
//  PhotoModelFileManager.swift
//  DowloadingImages
//
//  Created by Hoang Minh Tien on 12/9/24.
//

import Foundation
import SwiftUI

class PhotoModelFileManager{
    static let instance = PhotoModelFileManager()
    let folderName = "downloaded_photos"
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
        guard let filePath = getImagePath(key: imageName) else {return false}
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
        guard let imagePath = getImagePath(key: key)?.path() else {return false}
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
    func getImagePath(key: String) -> URL?{
        guard let folder = getFolderPath() else {return  nil}
        return folder.appendingPathComponent(key + ".png")
    }
    func add(key: String, value: UIImage){
        guard
            let data = value.pngData(),
            let url = getImagePath(key: key) else {print ("Cannot add image")
            return}
        //removed when reviewing the lesson https://www.youtube.com/watch?v=fmVuOu8XOvQ&t=2922s
//        guard checkImageValid(key: key) else { return}
        do{
            try data.write(to: url)
        }catch{
            print("Error saving photos to file manager. \(error)")
        }
    }
    /// Cheap cache check — use this instead of `get(key:) != nil`, which decodes the whole image.
    func exists(key: String) -> Bool {
        guard let url = getImagePath(key: key) else { return false }
        return FileManager.default.fileExists(atPath: url.path)
    }
    func get(key: String) ->  UIImage?{
        guard let url = getImagePath(key: key), FileManager.default.fileExists(atPath: url.path) else {return nil}

        //removed when reviewing the lesson https://www.youtube.com/watch?v=fmVuOu8XOvQ&t=2922s
        //        guard checkImageValid(key: key) else { print("invalid image")
//                remove(key: key)
//            return nil
//        }
        return UIImage(contentsOfFile: url.path)
        
    }
    
    func remove(key: String){
        guard let url = getImagePath(key: key), FileManager.default.fileExists(atPath: url.path) else {return }
        do {
            try FileManager.default.removeItem(at: url)
            print("Successfully deleted file!")
        } catch {
            print("Error deleting file: \(error)")
        }
    }
    
}
