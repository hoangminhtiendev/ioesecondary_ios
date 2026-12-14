//
//  StringExt+.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Created by Hoang Minh Tien on 25/6/26.
//

import Foundation
import UIKit


// MARK: - String Extensions for URL Validation
extension String {
    var fileNameWithoutExtension: String? {
        guard let url = URL(string: self) else { return nil }
        return url.deletingPathExtension().lastPathComponent
    }
    
    func isValidURL() async -> Bool {
        guard let url = URL(string: self) else { 
            print("❌ Invalid URL string: \(self)")
            return false 
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "HEAD"
        request.timeoutInterval = 10
        
        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            
            if let httpResponse = response as? HTTPURLResponse {
                let isValid = (200...299).contains(httpResponse.statusCode)
                print("🔍 URL validation for \(self): \(isValid) (status: \(httpResponse.statusCode))")
                return isValid
            }
            print("❌ No HTTP response for: \(self)")
            return false
        } catch {
            print("❌ URL validation error for \(self): \(error)")
            return false
        }
    }
    
    func isValidImageURL() async -> Bool {
        guard let url = URL(string: self) else { 
            print("❌ Invalid image URL string: \(self)")
            return false 
        }
        
        do {
            let (data, response) = try await URLSession.shared.data(from: url)
            
            guard let httpResponse = response as? HTTPURLResponse,
                  (200...299).contains(httpResponse.statusCode) else {
                print("❌ Invalid HTTP response for image: \(self)")
                return false
            }
            
            let canCreateImage = UIImage(data: data) != nil
            print("🔍 Image URL validation for \(self): \(canCreateImage)")
            return canCreateImage
        } catch {
            print("❌ Image validation error for \(self): \(error)")
            return false
        }
    }
}
