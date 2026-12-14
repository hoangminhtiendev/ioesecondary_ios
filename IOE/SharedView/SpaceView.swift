//
//  SpaceView.swift
//  IOE
//
//  Created by Hoang Minh Tien on 28/2/25.
//

import SwiftUI
import Combine

// Identifies one blank within a sentence so a single shared focus value (living in
// the parent) can track which one currently has the keyboard. A separate, plain
// `@FocusState private var isFocused: Bool` per SpaceView instance was tried here
// and looked right in isolation, but with several sibling TextFields mounted at
// once it produced a real, reproducible bug: tapping the second blank visibly
// moved the text cursor there and the native control kept echoing typed
// characters, but the SwiftUI binding never fired again — the character counter
// froze at "0/N" forever. Routing all blanks through one shared optional in the
// parent (the pattern Apple's own docs use for "which field is active") fixes it:
// there is exactly one first-responder handoff to track, not N independently-
// animating ones.
//
// That shared value is plain `@State`, not `@FocusState`, even though it plays the
// same "which blank is active" role: keyboard focus is driven manually here (see
// BackspaceAwareTextField, needed to detect backspace-on-empty, which SwiftUI's own
// focus system has no reliable way to report). `@FocusState` resets itself to nil
// the instant no view in the tree claims it via `.focused(_:equals:)` — which a
// UIViewRepresentable-backed field can never do — so pairing manual focus
// management with actual `@FocusState` silently discards every assignment.
enum BlankFocus: Hashable {
    case blank(Int)
}

struct SpaceView: View {
    let expectedAnswer: String
    @Binding var userAnswer: String
    @State private var filterAnswer = ""
    // Which character position is being edited within *this* blank — decoupled from
    // `userAnswer.count` specifically so a kid can tap an earlier box (see
    // BackspaceAwareTextField's `onTapAtX` below) and have the flashing highlight, and
    // the next keystroke, land there instead of always at the end.
    @State private var caretIndex = 0
    let answerPublisher = PassthroughSubject<String, Never>()
    var focusedBlank: Binding<BlankFocus?>
    let focusValue: BlankFocus
    // True only for the sentence's first blank, so it can claim focus automatically
    // whenever a new question loads.
    let autoFocus: Bool
    // A unique key per blank (e.g. "blank-19-1"), used as the TextField's own `.id()`
    // so SwiftUI never conflates two structurally-identical sibling fields.
    let fieldId: String
    // Whether this is the sentence's final blank — once filled, there's no next blank
    // to advance focus to, so auto-advance is skipped rather than pointing focus at a
    // BlankFocus value no view claims (which would just dismiss the keyboard).
    let isLastBlank: Bool

    @EnvironmentObject var questionViewModel: ViewModel

    private var isFocused: Bool { focusedBlank.wrappedValue == focusValue }

    var body: some View {
        HStack(alignment: .bottom){
            VStack(spacing: 0){
                AnswerBoxesView(
                    expectedAnswer: expectedAnswer,
                    value: userAnswer,
                    isLocked: false,
                    correct: nil,
                    isActive: isFocused,
                    activeIndex: caretIndex
                )
                    .contentShape(Rectangle())
                    .overlay{
                        // AnswerBoxesView is what the child actually sees; this text field stays
                        // mounted only to keep the keyboard/focus/auto-advance machinery below
                        // working, so its own glyphs and caret are hidden (see the view itself).
                        // A plain SwiftUI `TextField` used to sit here, but detecting "backspace
                        // on an already-empty field" (below) has no reliable SwiftUI-only signal
                        // — `.onKeyPress(.delete)` does not fire for the on-screen keyboard's
                        // delete key — so this is a small UIKit-backed replacement instead.
                        //
                        // Tap-to-focus used to be a separate SwiftUI `.simultaneousGesture` here,
                        // on the theory (per Apple's own docs on overlay layouts) that it needed
                        // to co-fire alongside this field's own native touch handling. Confirmed
                        // live via logging that it never actually fired — not once, in any test —
                        // while focus still moved correctly, meaning this field's own native tap
                        // handling was always what set focus, unassisted. So `onTapAtX` below asks
                        // this same view directly (via a `UITapGestureRecognizer` added straight to
                        // it) where a tap landed, which is what makes tap-to-edit-a-specific-box
                        // actually work: the caret needs to land at *that* box, not just "focus
                        // this blank somewhere."
                        BackspaceAwareTextField(
                            text: $userAnswer,
                            caretIndex: $caretIndex,
                            isFocused: isFocused,
                            onBecomeFirstResponder: { focusedBlank.wrappedValue = focusValue },
                            onEmptyBackspace: {
                                guard case .blank(let index) = focusValue, index > 0 else { return }
                                focusedBlank.wrappedValue = .blank(index - 1)
                            },
                            onTapAtX: { x in
                                if let index = AnswerBoxesView.boxIndex(atX: x, expectedAnswer: expectedAnswer) {
                                    caretIndex = index
                                }
                                focusedBlank.wrappedValue = focusValue
                            }
                        )
                        .limitText($userAnswer, to: expectedAnswer.count)
                        .onChange(of: userAnswer) {  newValue in
                            answerPublisher.send(newValue)
                            // Auto-advance to the next blank once this one is filled to its
                            // expected length — the same "type and jump ahead" feel as a native
                            // SMS-code entry field. Skipped for the last blank (nothing to jump
                            // to) and guarded to fire only the instant the count is first
                            // reached, so it doesn't refire on every subsequent body re-render.
                            if !isLastBlank, newValue.count == expectedAnswer.count,
                               !newValue.contains(BackspaceAwareTextField.clearedSlot),
                               case .blank(let index) = focusValue {
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                                    focusedBlank.wrappedValue = .blank(index + 1)
                                }
                            }
                        }
                        .onReceive(answerPublisher.debounce(for: .seconds(0.3), scheduler: DispatchQueue.main)) { text in
                            filterAnswer = text
                            print("FILTER ANSWER: \(filterAnswer)")
                        }
                        .id(fieldId)
                    }
                    .onChange(of: expectedAnswer){ _ in
                        filterAnswer = ""
                        caretIndex = 0
                        if autoFocus {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                                focusedBlank.wrappedValue = focusValue
                            }
                        }
                    }

                // Display the character count
                HStack{
                    Text("\(userAnswer.count) / \(expectedAnswer.count)")
                        .foregroundColor(filterAnswer.count > expectedAnswer.count ? .red : .gray)
                        .font(.caption)

                }
            }
        }
        .offset(y: 8)
        .onAppear{
            // Setting @FocusState synchronously inside onAppear is a well-known SwiftUI
            // race: the TextField's underlying UIKit view isn't reliably installed in the
            // window yet at that exact moment, so the assignment is silently dropped. A
            // one-runloop-tick delay lets the view finish mounting first.
            if autoFocus {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                    focusedBlank.wrappedValue = focusValue
                }
            }
        }
    }
}
//let completeSentenceEx = CompleteSentence(
//    id: 1,
//    sentence: "I am Robert. This is a photo of my family. This is my father. He is forty-two years old. He likes reading news. This is my mother. She is thirty-five years old. She is a housewife. She likes cooking. This is my brother. His name is Jack. Jack is only two years old. This is my sister. Her name is Ann. She is eight years old. I am eleven years old. I love my family.\n\n2. What does his mother like doing?\n\n___",
//    imageUrl: "",
//    audioUrl: "",
//    answer: "He is forty-two years old.",
//    hint: "He is forty-two years old."
//)
//#Preview {
//    SpaceView(sentence: completeSentenceEx, userAnswer: .constant(""), isFocused: .constant(true))
//}
#Preview {
 
    let completeSentenceEx = CompleteSentence(
        id: 1,
        sentence: "I am Robert. This is a photo of my family. This is my father. He is forty-two years old. He likes reading news. This is my mother. She is thirty-five years old. She is a housewife. She likes cooking. This is my brother. His name is Jack. Jack is only two years old. This is my sister. Her name is Ann. She is eight years old. I am eleven years old. I love my family.\n\n2. What does his mother like doing?\n\n___",
        imageUrl: "",
        audioUrl: "",
        answer: ["He is forty-two years old."],
        hint: "He is forty-two years old."
    )

//    )
    CompleteSentenceDetailView(completeSentence: completeSentenceEx, numberOfQuestion: 2, currentQuestionIndex: .constant(1), answers: .constant([MixedAnswerDataType.completeSentence(["100"])]), calledFromReview: false, showFinishConfirmation: .constant(nil))
        .environmentObject(ViewModel())
        .environmentObject(TriggerParicle())
      
    
    
}
