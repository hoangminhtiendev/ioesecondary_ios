//
//  CardView.swift
//  IOE
//
//  Created by Hoang Minh Tien on 26/1/25.
//

import SwiftUI

struct CardView: View {
    let width: CGFloat
    let height: CGFloat
    let title: String
    @State private var testText = AttributedString()
//    @State private var markdown :  String?
//    @State private var finalstring = ""
//    @State private var tempString = ""
    var bgColor: Color = Color(red: 115/255, green: 194/255, blue: 251/255)
    var body: some View {
        RoundedRectangle(cornerRadius: 20)
            .frame(width: width, height: height )
//            .shadow(color: .white.opacity(10), radius: 10, x:1, y: 1)
            .foregroundColor(bgColor)

            .overlay{
                //                Text(LocalizedStringKey(title))
//                Text(testText)
                AttributedText(title)
//                            .foregroundColor(Color(hex: "#1f48ff")) //blue 3b46aa
                            .foregroundStyle(Color(hex:"#3b46aa"))

//                    .foregroundColor(.black)
            }

    }
}

#Preview {
    CardView(width: UIScreen.main.bounds.width / 5, height: UIScreen.main.bounds.width / 10, title: "t&ea&ching someone", bgColor: Color(red: 115/255, green: 194/255, blue: 251/255))
}
