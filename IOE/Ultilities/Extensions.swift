//
//  Extensions.swift
//  IOE
//
//  Created by Hoang Minh Tien on 13/2/25.
//

import SwiftUI

extension View {
    // Hard-caps input at exactly `characterLimit` — a blank's TextField should accept
    // typing up to the expected answer's length and then stop, like a fixed-width code
    // field. Once at the limit, further keystrokes are simply rejected (a delete is
    // needed to correct a wrong letter), which is the standard behavior for this kind
    // of fixed-length entry.
    func limitText(_ text: Binding<String>, to characterLimit: Int) -> some View {
        self
            .onChange(of: text.wrappedValue) { _ in
                if text.wrappedValue.count > characterLimit {
                    text.wrappedValue = String(text.wrappedValue.prefix(characterLimit))
                }
            }
    }
}

extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
