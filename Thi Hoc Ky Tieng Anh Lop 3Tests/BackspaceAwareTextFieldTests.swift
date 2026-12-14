//
//  BackspaceAwareTextFieldTests.swift
//  Thi Hoc Ky Tieng Anh Lop 3Tests
//
//  Created by Hoang Minh Tien on 6/9/26.
//

import Testing
import SwiftUI
import UIKit
@testable import IOE

// The iOS Simulator automation available in this environment can only inject
// printable ASCII text, not an actual Backspace keypress, so the "tap a box, then
// delete it" bug (deleting shifted every later box left by one, corrupting boxes
// the kid never touched) can't be reproduced by driving the real on-screen
// keyboard here. This drives the exact same UIKit delegate callback UIKit itself
// calls for that keypress instead.
@MainActor
struct BackspaceAwareTextFieldTests {
    @Test func deletingATappedBoxClearsOnlyThatPosition() throws {
        final class Holder { var text = "oll" }
        let holder = Holder()
        let field = BackspaceAwareTextField(
            text: Binding(get: { holder.text }, set: { holder.text = $0 }),
            caretIndex: .constant(1),
            isFocused: true,
            onBecomeFirstResponder: {},
            onEmptyBackspace: {},
            onTapAtX: { _ in }
        )
        let coordinator = field.makeCoordinator()
        let textField = UITextField()
        textField.text = "oll"

        // Simulates tapping box index 1 (the middle "l"): selects that one character.
        coordinator.applyCaretIndex(1, to: textField)

        // Simulates pressing Backspace while that selection is active — UIKit always
        // calls this with the selected range and an empty replacement string.
        let shouldChange = coordinator.textField(
            textField,
            shouldChangeCharactersIn: NSRange(location: 1, length: 1),
            replacementString: ""
        )

        #expect(shouldChange == false)
        let expected = "o" + String(BackspaceAwareTextField.clearedSlot) + "l"
        #expect(textField.text == expected)
        #expect(holder.text == expected)
    }

    @Test func ordinaryBackspaceWithoutATapStillShiftsNormally() throws {
        final class Holder { var text = "oll" }
        let holder = Holder()
        let field = BackspaceAwareTextField(
            text: Binding(get: { holder.text }, set: { holder.text = $0 }),
            caretIndex: .constant(3),
            isFocused: true,
            onBecomeFirstResponder: {},
            onEmptyBackspace: {},
            onTapAtX: { _ in }
        )
        let coordinator = field.makeCoordinator()
        let textField = UITextField()
        textField.text = "oll"

        // No tap happened first, so there is no `pendingSelectionIndex` — a plain
        // backspace at the end of the string (deleting the last character) must still
        // fall through to UIKit's normal shrink-and-shift behavior.
        let shouldChange = coordinator.textField(
            textField,
            shouldChangeCharactersIn: NSRange(location: 2, length: 1),
            replacementString: ""
        )

        #expect(shouldChange == true)
    }

    @Test func repeatedBackspaceAfterATapWalksBackwardThroughTheBlank() throws {
        final class Holder { var text = "oll" }
        let holder = Holder()
        let field = BackspaceAwareTextField(
            text: Binding(get: { holder.text }, set: { holder.text = $0 }),
            caretIndex: .constant(2),
            isFocused: true,
            onBecomeFirstResponder: {},
            onEmptyBackspace: {},
            onTapAtX: { _ in }
        )
        let coordinator = field.makeCoordinator()
        let textField = UITextField()
        textField.text = "oll"

        // Tap the last box (index 2).
        coordinator.applyCaretIndex(2, to: textField)

        // Mirrors what a real Backspace press does: UIKit always calls the delegate
        // with whatever the field's *current* selection actually is.
        func pressBackspace() -> Bool {
            let offset = coordinator.currentCaretOffset(in: textField)
            return coordinator.textField(
                textField,
                shouldChangeCharactersIn: NSRange(location: offset, length: 1),
                replacementString: ""
            )
        }
        let X = String(BackspaceAwareTextField.clearedSlot)

        // First press clears the tapped box (index 2) and must hand the "active" box
        // to index 1 — not leave the selection stuck back on index 2 — or every
        // press after this one would just keep re-clearing the same already-empty
        // box forever instead of walking backward.
        #expect(pressBackspace() == false)
        #expect(textField.text == "ol" + X)

        // Second press must therefore land on index 1, not index 2 again.
        #expect(pressBackspace() == false)
        #expect(textField.text == "o" + X + X)

        // Third press clears index 0, the last real character in this blank.
        #expect(pressBackspace() == false)
        #expect(textField.text == X + X + X)
        #expect(coordinator.isEffectivelyEmpty(textField.text) == true)
    }

    @Test func retypingAFullBlankFromTheFirstBoxReplacesInPlaceWithoutShifting() throws {
        final class Holder { var text = "XYZ" }
        let holder = Holder()
        let field = BackspaceAwareTextField(
            text: Binding(get: { holder.text }, set: { holder.text = $0 }),
            caretIndex: .constant(0),
            isFocused: true,
            onBecomeFirstResponder: {},
            onEmptyBackspace: {},
            onTapAtX: { _ in }
        )
        let coordinator = field.makeCoordinator()
        let textField = UITextField()
        textField.text = "XYZ"

        // Tap box 0 of an already-fully-filled blank.
        coordinator.applyCaretIndex(0, to: textField)

        // Mirrors a real keystroke: UIKit always reports the field's *current*
        // selection/caret as `range`, whatever this coordinator last set it to.
        func typeCharacter(_ character: String) -> Bool {
            let offset = coordinator.currentCaretOffset(in: textField)
            let length = coordinator.pendingSelectionIndex == offset ? 1 : 0
            return coordinator.textField(
                textField,
                shouldChangeCharactersIn: NSRange(location: offset, length: length),
                replacementString: character
            )
        }

        // Box 0 was an actual selection (from the tap), so this much already worked
        // before this fix — included here as a baseline.
        #expect(typeCharacter("A") == false)
        #expect(textField.text == "AYZ")

        // This is the exact reported bug: after replacing box 0, the field is left
        // with a plain *collapsed* caret sitting between box 1 and box 2 — not a
        // selection — so without this fix, typing here is a plain insert. It grows
        // "AYZ" to 4 characters and `limitText` (not exercised by this bare
        // `UITextField`, but this is exactly the string it would truncate) would chop
        // the real last letter off the end, leaving box 2 holding box 1's *old*
        // letter "Y" instead of the newly typed one — corrupting a box the kid never
        // touched, with no error at all.
        #expect(typeCharacter("B") == false)
        #expect(textField.text == "ABZ")

        // Continuing into box 2 the same way must work too, and land the field back
        // in the normal "fully typed, caret at the end" state.
        #expect(typeCharacter("C") == false)
        #expect(textField.text == "ABC")
        #expect(coordinator.currentCaretOffset(in: textField) == 3)
        #expect(coordinator.pendingSelectionIndex == nil)
    }
}
