//
//  HapticManager.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Created on 3/6/26.
//

import UIKit
import SwiftUI

enum HapticManager {
    static func playSuccess() {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
    }
    
    static func playError() {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.error)
    }
    
    static func playImpact(style: UIImpactFeedbackGenerator.FeedbackStyle = .medium) {
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.impactOccurred()
    }
    
    static func playSelection() {
        let generator = UISelectionFeedbackGenerator()
        generator.selectionChanged()
    }
}

// MARK: - View Extension for Easy Usage
extension View {
    func hapticFeedback(_ type: HapticType, trigger: some Equatable) -> some View {
        self.onChange(of: trigger) { _ in
            type.play()
        }
    }
}

enum HapticType {
    case success, error, impact, selection
    
    func play() {
        switch self {
        case .success: HapticManager.playSuccess()
        case .error: HapticManager.playError()
        case .impact: HapticManager.playImpact()
        case .selection: HapticManager.playSelection()
        }
    }
}

// Usage Example:
// Button("Submit") { isCorrect = true }
//     .hapticFeedback(.success, trigger: isCorrect)
