//
//  DotCarouselIndicator.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Created by Hoang Minh Tien on 4/4/25.
//

import SwiftUI

// Page dots shown below a paged TabView. Reusable across any screen that
// paginates content — pass the color param to tint the dots with the
// screen's own tab color (see TabViewEnum.tabItem.color).
struct DotCarouselIndicator: View {
    let pageCount: Int
    let currentPage: Int
    var color: Color = .indigo

    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 6) {
                ForEach(0..<pageCount, id: \.self) { index in
                    Capsule()
                        .fill(index == currentPage ? color : color.opacity(0.25))
                        .frame(width: index == currentPage ? 16 : 6, height: 6)
                }
            }
            .animation(.easeInOut(duration: 0.25), value: currentPage)
        }
        .padding(.vertical, 4)
    }
}
