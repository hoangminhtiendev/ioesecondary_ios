//
//  AnsweredString.swift
//  IOE
//
//  Created by Hoang Minh Tien on 28/2/25.
//

import SwiftUI

struct AnsweredString: View {
    let answer: MixedAnswerDataType
    /// Grammar "Remove the Extras" (eraseFlag == 1): mark each answer word with an xmark.
    var showRemoveMark: Bool = false

    var body: some View {
        switch answer{
        case .completeSentence(let words):
            Text(words.joined(separator: " "))
                .background(.black.opacity(0.3))
        case .multiChoice(let int):
            Text("\(int)")
        case .grammar(let array):
            AnswerWordsView(words: array, showRemoveMark: showRemoveMark)
        case .paringGame(let array):
            Text("\(array)")
        case .choosePhoto(_):
            Text("")
        }
    }
}

/// Grammar answer words, each in its own capsule, wrapping like the chips.
struct AnswerWordsView: View {
    let words: [String]
    /// "Remove the Extras" mode: each word gets an xmark, since selecting means removing it.
    var showRemoveMark: Bool = false
    /// Called with the tapped word's index; nil makes the capsules read-only.
    var onTapWord: ((Int) -> Void)? = nil
    /// When > 0, every word sits in an answer box and empty square boxes fill the rest,
    /// so the user can see how many words the answer needs.
    var slotCount: Int = 0
    private let wordColor = Color(hex:"#3b46aa")
    /// Side of an empty box — a filled box's height (capsule plus `slotPadding`), so filling one only widens it.
    private let slotSide: CGFloat = DeviceType.isIPad ? 64 : 52
    private let slotPadding: CGFloat = 4

    var body: some View {
        CustomChipLayout(spacing: 8){
            if slotCount > 0 {
                // More words than boxes (extra words picked) still get a box each.
                ForEach(0..<max(slotCount, words.count), id: \.self){ index in
                    slot(index)
                }
            } else {
                ForEach(words.indices, id: \.self){ index in
                    tappableCapsule(index)
                }
            }
        }
        .animation(.easeInOut(duration: 0.2), value: words)
        .frame(maxWidth: DeviceType.isIPad ? 900 : UIScreen.main.bounds.size.width * 0.8)
    }

    private func tappableCapsule(_ index: Int) -> some View {
        capsule(words[index])
            .contentShape(.capsule)
            .onTapGesture { onTapWord?(index) }
    }

    /// A rounded box: square while empty, grown around its word (with a little padding) once filled.
    private func slot(_ index: Int) -> some View {
        ZStack {
            if words.indices.contains(index) {
                tappableCapsule(index)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .padding(slotPadding)
        .frame(minWidth: slotSide, minHeight: slotSide)
        .background(wordColor.opacity(0.05), in: .rect(cornerRadius: 12))
        .overlay{
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(wordColor.opacity(0.4), style: StrokeStyle(lineWidth: 1.5, dash: [6, 4]))
        }
    }

    private func capsule(_ word: String) -> some View {
        HStack(spacing: 6){
            Text(word)
            if showRemoveMark{
                Image(systemName: "xmark")
                    .font(.system(size: DeviceType.scaled(16), weight: .bold))
                    .foregroundStyle(.red)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 4)
        .background(wordColor.opacity(0.1), in: .capsule)
        .overlay{
            Capsule()
                .strokeBorder(wordColor.opacity(0.6), lineWidth: 1.5)
        }
    }
}
