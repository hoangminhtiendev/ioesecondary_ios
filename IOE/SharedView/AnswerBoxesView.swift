//
//  AnswerBoxesView.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Created by Hoang Minh Tien on 6/9/26.
//

import SwiftUI

// Renders one bordered, kid-friendly box per character of `expectedAnswer` (an
// "enter your code" look), in place of a single continuous underlined field.
// --- Old behavior (commented out below, in `boxIndex(atX:)` and `body`): a
// space character in `expectedAnswer` rendered as a plain gap rather than a
// bordered box, and couldn't be tapped, because a box drawn around a space
// looked identical to an empty box. Space is now treated as a usual letter —
// it gets the same bordered, tappable box as any other character. ---
struct AnswerBoxesView: View {
    let expectedAnswer: String
    let value: String
    let isLocked: Bool
    let correct: Bool?
    let isActive: Bool
    // Which character position is actually being edited right now — not just
    // "one past the last typed character": tapping an earlier box (see
    // `SpaceView`'s `SpatialTapGesture` and `boxIndex(atX:...)` below) moves this
    // here too, independent of how much has been typed.
    let activeIndex: Int
    var fontSize: CGFloat = Self.defaultFontSize
    var textColor: Color = Color(hex: "#3b46aa")

    /// Matches the sentence text around the blanks (bigger on iPad).
    static var defaultFontSize: CGFloat { DeviceType.scaled(28) }
    private static let flashColor = Color.orange
    // A pure function of wall-clock time rather than a per-instance `@State` +
    // `withAnimation(.repeatForever)`: that stateful version was tried first and had
    // a real, reproducible bug — the flash could get stuck animating on a box that
    // was no longer active while the box actually being typed into sat static, an
    // artifact of each `AnswerBoxesView` instance owning its own animation phase
    // that could desync or get orphaned across re-renders. Deriving on/off straight
    // from `TimelineView`'s clock has no per-instance state to desync in the first
    // place, and as a bonus every active box across the whole sentence blinks in sync.
    private static let flashInterval: TimeInterval = 0.5

    private var boxSize: CGFloat { fontSize * 34 / 26 }

    private var borderColor: Color {
        switch (isLocked, correct) {
        case (true, .some(true)): return .quizCorrect
        case (true, .some(false)): return .quizWrong
        default: return textColor
        }
    }

    private var fillColor: Color {
        switch (isLocked, correct) {
        case (true, .some(true)): return Color.quizCorrect.opacity(0.12)
        case (true, .some(false)): return Color.quizWrong.opacity(0.12)
        default: return .white
        }
    }

    private var expectedCharacters: [Character] { Array(expectedAnswer) }
    private var typedCharacters: [Character] { Array(value) }

    // Maps a horizontal tap position (in this view's own local coordinate space) to
    // the expected-character index it landed on, or nil for a tap on a space's gap.
    //
    // This exists instead of a per-box tap gesture because a per-box gesture loses
    // the touch: the real (invisible) `UITextField` sits on top of these boxes in
    // z-order for the whole row, and — confirmed live, twice, with two different
    // fixes attempted — neither a plain `.onTapGesture` nor a nested
    // `.simultaneousGesture` on an individual box reliably wins that touch away from
    // the field's own native tap-to-position-cursor handling. The single whole-row
    // `.simultaneousGesture` in `SpaceView` *does* reliably co-fire alongside it
    // (that's already proven — it's what focuses a blank on tap today), so instead of
    // fighting the z-order per box, `SpaceView` uses a `SpatialTapGesture` there to
    // get the tap's location and calls this to turn it into an index.
    static func boxIndex(atX x: CGFloat, expectedAnswer: String, fontSize: CGFloat = defaultFontSize) -> Int? {
        // --- Old behavior: a space got a half-width hit region and never resolved to
        // an index, matching the gap-not-a-box rendering below. Commented out rather
        // than deleted per request; kept in sync with the `body` change below. ---
        // let boxSize = fontSize * 34 / 26
        // let spacing: CGFloat = 3
        // var cursor: CGFloat = 0
        // for (i, char) in expectedAnswer.enumerated() {
        //     let width = char == " " ? boxSize / 2 : boxSize
        //     if x >= cursor, x < cursor + width {
        //         return char == " " ? nil : i
        //     }
        //     cursor += width + spacing
        // }
        // return nil

        // Space is now a usual letter: every character (space included) gets a
        // full-width hit region and resolves to its own index, same as any letter.
        let boxSize = fontSize * 34 / 26
        let spacing: CGFloat = 3
        var cursor: CGFloat = 0
        for (i, _) in expectedAnswer.enumerated() {
            if x >= cursor, x < cursor + boxSize {
                return i
            }
            cursor += boxSize + spacing
        }
        return nil
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: Self.flashInterval)) { context in
            let flashOn = Int(context.date.timeIntervalSinceReferenceDate / Self.flashInterval) % 2 == 0
            HStack(spacing: 3) {
                ForEach(expectedCharacters.indices, id: \.self) { i in
                    // --- Old behavior: a space rendered as a bare gap, no box at all. ---
                    // if expectedCharacters[i] == " " {
                    //     Color.clear.frame(width: boxSize / 2, height: boxSize)
                    // } else {
                    //     box(at: i, flashOn: flashOn)
                    // }

                    // Space is now a usual letter: it gets the same bordered box as
                    // any other character (its glyph just renders as blank).
                    box(at: i, flashOn: flashOn)
                }
            }
        }
    }

    @ViewBuilder
    private func box(at index: Int, flashOn: Bool) -> some View {
        // A box that was tapped and then deleted holds `clearedSlot`, not nothing — the
        // string keeps its length so later boxes don't shift (see BackspaceAwareTextField)
        // — so it has to be treated the same as "nothing typed here yet" for display.
        let rawChar = index < typedCharacters.count ? typedCharacters[index] : nil
        let char = (rawChar == nil || rawChar == BackspaceAwareTextField.clearedSlot) ? "" : String(rawChar!)
        // Highlights where the next keystroke will land now that the real TextField's
        // own caret is hidden (see SpaceView) — without it there'd be no indication
        // at all of which box is "live".
        let isNextToFill = isActive && !isLocked && index == activeIndex
        let strokeColor = isNextToFill ? (flashOn ? Self.flashColor : borderColor) : borderColor.opacity(char.isEmpty && !isLocked ? 0.35 : 1)
        RoundedRectangle(cornerRadius: 8)
            .fill(fillColor)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(strokeColor, lineWidth: isNextToFill ? 3 : 2)
            )
            .frame(width: boxSize, height: boxSize)
            .overlay(
                Text(char)
                    .font(.system(size: fontSize, weight: .bold, design: .rounded))
                    .foregroundStyle(borderColor)
            )
    }
}

#Preview {
    VStack(spacing: 20) {
        AnswerBoxesView(expectedAnswer: "ent", value: "en", isLocked: false, correct: nil, isActive: true, activeIndex: 2)
        AnswerBoxesView(expectedAnswer: "I have a cup.", value: "I have a cup.", isLocked: true, correct: true, isActive: false, activeIndex: 0)
        AnswerBoxesView(expectedAnswer: "dpare", value: "dpar", isLocked: true, correct: false, isActive: false, activeIndex: 0)
    }
    .padding()
}
