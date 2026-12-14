//
//  TimeRemainingView.swift
//  IOE
//
//  Created by Hoang Minh Tien on 3/2/25.
//

import SwiftUI

struct TimeRemainingView: View {
    var text: String
    var value: Int
    @EnvironmentObject var questionViewModel: ViewModel
    var valueString: String{
        let minutes = value / 60
        let seconds = value % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
    var body: some View {
        HStack{
//            Text(text)
//                .font(.system(size: 23))
//                .fontWeight(.bold)
//                .foregroundStyle(.blue)
//                .opacity(questionViewModel.isTimeOver ? 0 : 1)
            Image(systemName: "clock.arrow.trianglehead.counterclockwise.rotate.90")
                .foregroundStyle(.blue)
            Text(valueString)
                .foregroundStyle(value > 10 ? .green : .red)
//                .opacity(questionViewModel.isTimeOver ? 0 : 1)
        }
        .font(DeviceType.isIPad ? .largeTitle : .title)
        .fontWeight(.bold)
        .padding(DeviceType.scaled(5))
        .frame(minWidth: DeviceType.scaled(140))
        .background(.orange.opacity(0.1), in: .capsule)

    }
    
    
}

#Preview {
    TimeRemainingView(text: "Test", value: 150)
        .environmentObject(ViewModel())
}
