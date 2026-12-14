//
//  TextSubmitButtonView.swift
//  IOE
//
//  Created by Hoang Minh Tien on 28/2/25.
//

import SwiftUI

struct TextSubmitButtonView: View {
    let calledFromReview: Bool
    let currentQuestionIndex: Int
    let numberOfQuestion: Int?
    @EnvironmentObject var questionViewModel: ViewModel
    private var buttonText : String {
        if calledFromReview {
            return "Review"
        } else {
            if let numberOfQues = numberOfQuestion, currentQuestionIndex < numberOfQues - 1 {
                return "Next"
            } else {
                return "Submit"
            }
        }
    }
    var body: some View {
        Text("\(buttonText)")
//            .frame(width: 80, height: 80)
            .iPadOnly { $0.font(.title).bold() }
            .padding(.horizontal, DeviceType.scaled(20))
            .padding(.vertical, DeviceType.scaled(10))
            .background(questionViewModel.answeredQuestions[currentQuestionIndex] == nil || calledFromReview ? Color.blue : Color.gray)
            .foregroundColor(Color.white)
            .clipShape(.capsule)
            .padding(4)
            .overlay{
                Capsule(style: .continuous)
                    .stroke(lineWidth: 2)
                    .foregroundStyle(.blue)
            }
            .shadow(color: .white, radius: 10)
            .padding(.all, DeviceType.isIPad ? 28 : nil)
//            .background(.green)
    }
    
}

#Preview {
    ZStack{
//        Color.accentColor
        TextSubmitButtonView(calledFromReview: false, currentQuestionIndex: 1, numberOfQuestion: nil)
            .environmentObject(ViewModel())
    }
}
