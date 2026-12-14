//
//  UIWindowExt+.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Created by Hoang Minh Tien on 10/7/26.
//
// Force the keyboard to US
import UIKit

extension UIWindow {
    open override var textInputMode: UITextInputMode? {
        let forcedLanguage = "en-US"
        
        // Loop through active keyboard layouts available on the user's device
        for inputMode in UITextInputMode.activeInputModes {
            if let language = inputMode.primaryLanguage, language == forcedLanguage {
                return inputMode
            }
        }
        
        // Fallback to default system behavior if en-US is not available
        return super.textInputMode
    }
}
