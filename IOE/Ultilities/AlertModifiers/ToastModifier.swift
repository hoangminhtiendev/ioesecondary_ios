//
//  ToastModifier.swift
//  IOE
//
//  Created by Hoang Minh Tien on 14/2/25.
//

import SwiftUI

struct ToastModifier: ViewModifier {
    @Binding var isShowing: Bool
    var message: String
    let duration: TimeInterval

    func body(content: Content) -> some View {
        ZStack {
            content
            if isShowing {
                ToastView(message: message)
                    .onAppear {
                        DispatchQueue.main.asyncAfter(deadline: .now() + duration) {
                            withAnimation {
                                isShowing = false
                            }
                        }
                    }
                    .transition(.opacity) // Fade in/out animation
                    .zIndex(1) // Ensure the toast is on top
            }
        }
    }
}

extension View {
    func toast(isShowing: Binding<Bool>, message: String, duration: TimeInterval = 2) -> some View {
        self.modifier(ToastModifier(isShowing: isShowing, message: message, duration: duration))
    }
}

struct ToastView: View {
    var message: String
    var body: some View {
        Text(message)
            .padding()
            .background(Color.black.opacity(0.5))
            .foregroundColor(Color.white)
            .cornerRadius(10)
            .transition(.move(edge: .leading)) // Slide up/down animation
            .transition(.opacity) // Fade in/out animation
            .frame(maxHeight: .infinity, alignment: .bottom)
            .padding()
    }
}
