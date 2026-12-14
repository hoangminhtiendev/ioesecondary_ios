//  ItemView.swift
//  Ezy English
//
//  Created by Hoang Minh Tien on 3/11/24.
//

import SwiftUI

struct ItemView: View {
    let pair: PairItem
    var size: CGFloat
    let isEn: Bool
    // Pre-computed by the caller from all sibling texts in the same row (see
    // PairingGameDetailView.computeFontSize), so every card in a row renders at
    // the same font size instead of each Text auto-shrinking independently.
    var fontSize: CGFloat = 35
    var width: CGFloat = 170

    var body: some View {
        Text(isEn ? pair.en : pair.vi)
            .lineLimit(3)
//            .minimumScaleFactor(0.3)
//            .font(.system(size: 35, weight: .heavy, design: .rounded))
            .minimumScaleFactor(0.7)
            .font(.system(size: fontSize, weight: .heavy, design: .rounded))
            .foregroundStyle(isEn ? Color(hex:"#ff66c4") : Color.blue)
            .padding(5)
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .frame(width: width)
    }
}

#Preview {
    ItemView(pair: gameScenes[0].title[0], size: 139, isEn: true)
        .foregroundStyle(.yellow)
}
