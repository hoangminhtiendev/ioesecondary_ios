//
//  ScoreView.swift
//  Ezy English
//
//  Created by Hoang Minh Tien on 3/11/24.
//

import SwiftUI

struct ScoreView: View {
    let text: String
    let value: Int
    let total: Int

       
    
    var body: some View {
        HStack (spacing: 1){
//            Text(text)
//                .font(.system(size: 23))
//                .fontWeight(.bold)
//                .foregroundStyle(.blue)
            Image(systemName: "trophy.fill")
                .foregroundStyle(.yellow)
              
            Text("\(value)")///\(total)")
                .foregroundStyle(.orange)
//                .foregroundStyle(value > 10 ? .green : .red)
          
        }
        .font(DeviceType.isIPad ? .largeTitle : .title)
        .fontWeight(.bold)
        .padding(5)
        .background(.orange.opacity(0.1), in: .capsule)
    }
    
}
