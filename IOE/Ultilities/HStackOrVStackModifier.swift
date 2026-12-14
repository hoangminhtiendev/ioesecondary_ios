//
//  HStackOrVStackModifier.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Created by Hoang Minh Tien on 20/4/25.
//

import SwiftUI

struct HStackOrVStackModifier: ViewModifier{
    let numberOfCharactor: Int
    func body(content: Content) -> some View{
        if numberOfCharactor > 100 {
            VStack(spacing: 0){
                content
            }
            .frame(maxWidth: UIScreen.main.bounds.width * 0.7)
        }else{
           
                content
           
        }
    }
}

extension View{
    func ifInVstack(numberOfCharactor: Int) -> some View{
        self.modifier(HStackOrVStackModifier(numberOfCharactor: numberOfCharactor))
    }
}
