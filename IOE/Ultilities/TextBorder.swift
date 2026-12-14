//
//  TestBorder.swift
//  Ezy English
//
//  Created by Hoang Minh Tien on 9/11/24.
//

import SwiftUI


struct TextBorder: ViewModifier {
    var color: Color
    var lineWidth: Int
    
    func body(content: Content) -> some View {
        applyShadow(content: AnyView(content), lineWidth: lineWidth)
    }
    
    func applyShadow(content: AnyView, lineWidth: Int) -> AnyView{
        if lineWidth == 0 {
            return content
        } else{
            return applyShadow(content: AnyView(content.shadow(color: color,  radius: 1)), lineWidth: lineWidth - 1)
        }
    }
}

extension View{
    func textBorder(color: Color, lineWidth: Int) -> some View{
        self.modifier(TextBorder(color: color, lineWidth: lineWidth))
    }
}
