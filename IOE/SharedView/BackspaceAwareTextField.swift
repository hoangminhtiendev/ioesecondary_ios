//
//  BackspaceAwareTextField.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Created by Hoang Minh Tien on 6/9/26.
//

import SwiftUI
import UIKit

// A minimal UIViewRepresentable text field used because SwiftUI has no reliable way to
// (a) detect "backspace pressed while the field is already empty" from the on-screen
// keyboard, (b) reposition the caret to an arbitrary character index (needed so a kid
// can tap a specific box in AnswerBoxesView to fix just that letter), or (c) even learn
// *where* a tap landed on this field at all. `.onKeyPress(.delete)` looks like the
// obvious fit for (a), but — verified by hand, not just by reading the docs — it
// doesn't fire for the software keyboard's delete key here. For (c): a SwiftUI
// `.simultaneousGesture` on the views *underneath* this field was tried twice (a plain
// tap and a `SpatialTapGesture`, both on the surrounding box row) and neither one ever
// fired — confirmed live via logging showing zero calls — because this field's own
// native touch handling answers the touch first and SwiftUI's gesture recognizer never
// sees it. The reliable fix is a `UITapGestureRecognizer` added directly to this same
// `UITextField`, so there is no separate view fighting over the same touch.
// `tintColor = .clear` (below) hides the blinking caret's *color* but not its shape,
// nor the selection-handle "loupe" grips iOS draws for a non-empty `selectedTextRange`
// (the black bar with round grab handles a kid would see after tapping a box to edit
// it, per Vietnamese term "black cursor") — the field still selects a character
// internally when a box is tapped (see `applyCaretIndex`), it just shouldn't ever be
// *drawn*, since `AnswerBoxesView`'s own boxes are what's meant to show that. Zeroing
// out the geometry these two overrides report is what actually suppresses the drawing,
// independent of color; `selectedTextRange` itself, and the replace-on-type behavior
// it drives, is untouched.
private final class InvisibleCaretTextField: UITextField {
    override func caretRect(for position: UITextPosition) -> CGRect {
        .zero
    }

    override func selectionRects(for range: UITextRange) -> [UITextSelectionRect] {
        []
    }

    // Drops the "Select / Select All / AutoFill" system callout that a real
    // selection would otherwise pop up — no clipboard/lookup actions make sense for a
    // one-letter quiz box, and the menu was appearing over the boxes without this.
    // Must not blanket-deny *every* action, though: `UIResponder.target(forAction:
    // withSender:)` — what `UIApplication.sendAction(_:to:from:for:)` uses to find a
    // target when called with `to: nil` — asks this exact method whether the
    // current first responder can perform the action before deciding "yes, resign
    // this one." A flat `false` here answered no even for `resignFirstResponder`
    // itself, so the "hide keyboard" button elsewhere in this screen (which calls
    // exactly that via `sendAction`) silently skipped past this field to some
    // other, irrelevant responder up the chain — a no-op that looked like the
    // button doing nothing at all. Explicitly falling through to `super` for that
    // one selector keeps it working while every menu action stays suppressed.
    override func canPerformAction(_ action: Selector, withSender sender: Any?) -> Bool {
        if action == #selector(UIResponder.resignFirstResponder) {
            return super.canPerformAction(action, withSender: sender)
        }
        return false
    }
}

struct BackspaceAwareTextField: UIViewRepresentable {
    // Marks a box that was explicitly cleared (tap it, then delete) without disturbing
    // any other box. A plain deletion of the selected character would shrink the
    // string, silently shifting every later character left by one — deleting box 2 of
    // "oll" would turn box 3's letter into box 2's and leave box 3 empty, corrupting
    // boxes the kid never touched (confirmed live, exactly that symptom). Writing this
    // sentinel over the deleted position instead keeps every other index untouched.
    // U+E000 is the first Private Use Area code point — guaranteed to never appear in
    // real quiz content, so it can't be confused with an intentionally-typed character.
    static let clearedSlot: Character = "\u{E000}"

    @Binding var text: String
    // Which character position is being edited. Two-way in spirit: SwiftUI can push a
    // new value here (a tap on an earlier box) and this view pushes back whenever the
    // real caret moves for any other reason (typing, deleting, arrow keys on a
    // hardware keyboard) via `textFieldDidChangeSelection`, so it never goes stale.
    @Binding var caretIndex: Int
    var isFocused: Bool
    var onBecomeFirstResponder: () -> Void
    var onEmptyBackspace: () -> Void
    // Reports the tapped point's x-position in this view's own local coordinates, so
    // the caller can translate it into a specific box index (see AnswerBoxesView.
    // boxIndex(atX:)) and jump the caret straight there instead of wherever this
    // field's own default tap handling would have placed it.
    var onTapAtX: (CGFloat) -> Void

    func makeUIView(context: Context) -> UITextField {
        let textField = InvisibleCaretTextField()
        textField.delegate = context.coordinator
        textField.keyboardType = .asciiCapable
        textField.autocapitalizationType = .none
        textField.autocorrectionType = .no
        // Suppresses the QuickType predictive-text bar the same way `.textContentType
        // (.oneTimeCode)` did on the SwiftUI TextField this replaces — without it iOS can
        // hold a just-typed character as "marked" text, which never reaches `text`.
        textField.textContentType = .oneTimeCode
        textField.textColor = .clear
        textField.tintColor = .clear
        textField.textAlignment = .left
        textField.addTarget(context.coordinator, action: #selector(Coordinator.editingChanged), for: .editingChanged)
        textField.addGestureRecognizer(
            UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleTap(_:)))
        )
        return textField
    }

    func updateUIView(_ uiView: UITextField, context: Context) {
        context.coordinator.parent = self
        if uiView.text != text {
            uiView.text = text
        }
        // Calling become/resignFirstResponder synchronously inside `updateUIView` can lose
        // the race against this view actually finishing installation in the window for
        // that update pass — the exact "well-known SwiftUI race" `SpaceView`'s own
        // auto-focus already has a comment about, worked around there with a one-runloop-
        // tick delay. Missing it here doesn't just mistime one focus — since nothing else
        // forces another `updateUIView` call once `isFocused` stops changing, a failed
        // `becomeFirstResponder()` here silently and *permanently* never shows the
        // keyboard at all, which is exactly what happened before this dispatch was added.
        //
        // The caret-reposition step (below, inline) has to ride along in this *same*
        // deferred block rather than being its own independent check — tapping a box in
        // a blank that wasn't already focused needs both to happen, in this order, and
        // checking `uiView.isFirstResponder` synchronously here (before becoming first
        // responder has even run) was a real bug: it read false, so the caret fix was
        // skipped outright, with nothing left to ever retry it once `isFocused` stopped
        // changing. Confirmed live via logging — zero calls to `applyCaretIndex` for
        // exactly this case, while typing afterward still landed at the old position.
        let targetCaretIndex = caretIndex
        if isFocused, !uiView.isFirstResponder {
            DispatchQueue.main.async {
                if !uiView.isFirstResponder {
                    uiView.becomeFirstResponder()
                }
                if uiView.isFirstResponder, context.coordinator.currentCaretOffset(in: uiView) != targetCaretIndex {
                    context.coordinator.applyCaretIndex(targetCaretIndex, to: uiView)
                }
            }
        }
        // No explicit "resign when not focused" branch: when focus moves from this
        // blank to the next one, the next field's own `becomeFirstResponder()` call
        // above already resigns this one as a normal side effect of the responder
        // chain — and doing it that way keeps the keyboard on screen the whole time,
        // with no animation at all. Calling `resignFirstResponder()` here ourselves
        // used to run *first*, as its own separate deferred step, which was enough of
        // a gap for iOS to actually start (and the kid to actually see) the keyboard's
        // dismiss animation before the very next tick's `becomeFirstResponder()` put
        // it right back — a hide-then-reshow flicker on every jump between blanks.
        // The one real "no next field is coming, actually dismiss" case — the
        // explicit "hide keyboard" button elsewhere in this screen — already resigns
        // the responder chain directly via `UIApplication.shared.sendAction`, so it
        // never went through this binding-driven path anyway.
        else if uiView.isFirstResponder, context.coordinator.currentCaretOffset(in: uiView) != targetCaretIndex {
            // Already the focused field (this render didn't need to change that) but a
            // tap landed on a different box within it. Still deferred a tick: this
            // field's own native tap-to-position-cursor handling runs from the same
            // touch and its ordering relative to this isn't guaranteed — confirmed live,
            // it can silently overwrite a selection set synchronously here.
            DispatchQueue.main.async {
                if uiView.isFirstResponder, context.coordinator.currentCaretOffset(in: uiView) != targetCaretIndex {
                    context.coordinator.applyCaretIndex(targetCaretIndex, to: uiView)
                }
            }
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    final class Coordinator: NSObject, UITextFieldDelegate {
        var parent: BackspaceAwareTextField
        // Set only when `applyCaretIndex` selects a single existing character (a tap on
        // a filled box); cleared by any edit that isn't the matching clear-in-place
        // delete below. This is what distinguishes "delete the box I just tapped" from
        // an ordinary backspace at the same numeric position/length, since UIKit
        // reports both identically (same range, same empty replacement string).
        var pendingSelectionIndex: Int?

        init(_ parent: BackspaceAwareTextField) {
            self.parent = parent
        }

        @objc func editingChanged(_ textField: UITextField) {
            parent.text = textField.text ?? ""
        }

        @objc func handleTap(_ recognizer: UITapGestureRecognizer) {
            guard let view = recognizer.view else { return }
            parent.onTapAtX(recognizer.location(in: view).x)
        }

        func textFieldDidBeginEditing(_ textField: UITextField) {
            parent.onBecomeFirstResponder()
        }

        func textFieldDidChangeSelection(_ textField: UITextField) {
            let offset = currentCaretOffset(in: textField)
            guard offset != parent.caretIndex else { return }
            // Deferred, not written straight into the binding: this delegate method can
            // fire *synchronously* as a side effect of `updateUIView` setting `uiView.text
            // = text` (assigning `.text` while a selection exists can itself move the
            // selection). Writing `parent.caretIndex` right here would then be mutating
            // SwiftUI state from inside SwiftUI's own update pass for this view — exactly
            // what triggers the "Modifying state during view update, this will cause
            // undefined behavior" runtime warning. Pushing the write to the next run loop
            // tick, the same way this file already defers `becomeFirstResponder`/
            // `applyCaretIndex` calls for the analogous reason, keeps it outside that pass.
            DispatchQueue.main.async { [weak self] in
                guard let self, self.currentCaretOffset(in: textField) == offset else { return }
                if offset != self.parent.caretIndex {
                    self.parent.caretIndex = offset
                }
            }
        }

        func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
            if string.isEmpty, range.length == 0, isEffectivelyEmpty(textField.text) {
                parent.onEmptyBackspace()
                return false
            }
            // Backspacing a box that's currently selected because it was tapped (not
            // just "the cursor happens to sit after this character") — clear that one
            // position in place instead of letting UIKit remove it and shift the rest.
            if string.isEmpty, range.length == 1, pendingSelectionIndex == range.location {
                clearCharacter(at: range.location, in: textField)
                return false
            }
            // Typing exactly one character onto a position that already holds a box's
            // worth of content must overwrite that box in place, never insert — and
            // that has to hold whether `range` is an actual selection (`length == 1`,
            // from tapping the box) or just a plain collapsed caret sitting between
            // two already-typed boxes (`length == 0`). The collapsed case is the one
            // that bites: `applyCaretIndex`/`replaceCharacter` below always leave the
            // caret collapsed right after a box they just filled, and that collapsed
            // caret is *not itself a selection* — so left to UIKit's own default
            // behavior, the very next keystroke there is a plain insert. It grows the
            // string by one and shifts every later box right, and the pre-existing
            // `limitText` truncation silently chops the real last character off the
            // end to compensate. Confirmed live: tap box 1 of an already-full blank,
            // type a letter (fine, box 1 updates), type a second letter into what
            // looks like box 2 — box 2 shows the new letter correctly, but box 3
            // silently ends up holding box 2's *old* letter, having quietly lost the
            // blank's real last letter with no error of any kind.
            if string.count == 1, range.length <= 1, range.location < (textField.text?.count ?? 0) {
                replaceCharacter(at: range.location, with: Character(string), in: textField)
                return false
            }
            // Any other edit invalidates a previously-tracked tap selection — otherwise
            // an unrelated later backspace that happens to land at the same numeric
            // position could be mistaken for "clear this tapped box" again.
            pendingSelectionIndex = nil
            return true
        }

        func currentCaretOffset(in textField: UITextField) -> Int {
            guard let range = textField.selectedTextRange else { return textField.text?.count ?? 0 }
            return textField.offset(from: textField.beginningOfDocument, to: range.start)
        }

        // A field is only "nothing left to delete here, jump to the previous blank"
        // once every position is either truly absent or a cleared slot — a blank fully
        // typed and then cleared box-by-box never becomes an actually-empty string
        // (clearing keeps its length), so length alone can't answer this anymore.
        func isEffectivelyEmpty(_ text: String?) -> Bool {
            guard let text, !text.isEmpty else { return true }
            return text.allSatisfy { $0 == BackspaceAwareTextField.clearedSlot }
        }

        // Tapping box `index` selects that single character, so the next keystroke
        // overwrites it in place (standard "type replaces selection" behavior) — or,
        // for the first empty box past the typed text, just places a plain insertion
        // caret there, which is today's normal "append" behavior.
        func applyCaretIndex(_ index: Int, to textField: UITextField) {
            guard let start = textField.position(from: textField.beginningOfDocument, offset: index) else { return }
            let length = textField.text?.count ?? 0
            if index < length, let end = textField.position(from: start, offset: 1) {
                textField.selectedTextRange = textField.textRange(from: start, to: end)
                pendingSelectionIndex = index
            } else {
                textField.selectedTextRange = textField.textRange(from: start, to: start)
                pendingSelectionIndex = nil
            }
        }

        // Writes the cleared-slot sentinel over exactly one position, leaving every
        // other character (and the string's length) untouched. Done via `.text`
        // directly rather than letting UIKit apply its own delete — that's the whole
        // point, since UIKit's own delete is the shrink-and-shift behavior this avoids.
        // `.text =` doesn't fire the `.editingChanged` target the way a real keystroke
        // does, so `parent.text` is updated by hand right alongside it.
        func clearCharacter(at index: Int, in textField: UITextField) {
            guard var characters = textField.text.map({ Array($0) }), characters.indices.contains(index) else { return }
            characters[index] = BackspaceAwareTextField.clearedSlot
            let newText = String(characters)
            textField.text = newText
            parent.text = newText
            // Hand the "active" spot to the box immediately *before* this one, not back
            // to the box that was just cleared. Re-selecting the same cleared box (the
            // original behavior here) left Backspace permanently re-clearing that one
            // already-empty box on every subsequent press — a kid who tapped the last
            // box and pressed Backspace repeatedly, expecting it to walk backward
            // through the whole word one box at a time like a PIN-code field, would
            // get stuck after the very first press. Moving the selection back one
            // index instead means the next Backspace naturally lands on *that* box,
            // and so on — and once index 0 itself gets cleared this way, a plain
            // collapsed caret is left at the very start with nothing selected, which
            // is exactly what lets a further Backspace fall through to
            // `isEffectivelyEmpty` and jump to the previous blank, continuing the walk
            // across blanks too.
            if index > 0 {
                applyCaretIndex(index - 1, to: textField)
            } else if let start = textField.position(from: textField.beginningOfDocument, offset: 0) {
                textField.selectedTextRange = textField.textRange(from: start, to: start)
                pendingSelectionIndex = nil
            }
        }

        // Writes one typed character over exactly one existing position, leaving
        // every other character (and the string's length) untouched — the forward
        // mirror of `clearCharacter` above, for the same reason: UIKit's own default
        // "insert at a collapsed caret" always shifts everything after it, which is
        // exactly wrong for a fixed-width row of boxes. Done via `.text` directly
        // rather than letting UIKit apply its own insert, so `parent.text` is updated
        // by hand right alongside it, same as `clearCharacter`.
        func replaceCharacter(at index: Int, with newCharacter: Character, in textField: UITextField) {
            guard var characters = textField.text.map({ Array($0) }), characters.indices.contains(index) else { return }
            characters[index] = newCharacter
            let newText = String(characters)
            textField.text = newText
            parent.text = newText
            // Advance the "active" box to the one right after this — so if the kid
            // keeps typing without tapping again, the *next* keystroke also lands as
            // a proper in-place replace (via this same branch) instead of falling
            // back into the insert-and-shift bug this method exists to avoid. Once
            // there's no next box left, `applyCaretIndex` already leaves a plain
            // collapsed caret at the end, which is exactly today's normal "append"
            // behavior for continuing past the tapped position into fresh boxes.
            applyCaretIndex(index + 1, to: textField)
        }
    }
}
