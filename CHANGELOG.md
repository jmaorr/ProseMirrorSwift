# Changelog

## 0.1.3 (2026-12-07)

- PMTextKit: the view scrolls to the selection only after a change made at it: a
  transaction that asks to (`scrollIntoView`), sets the selection, or replaces the text at
  its head. A change made elsewhere (a task ticked away from the caret, an attribute an app
  sets on a block) leaves the reader where they are, and a change kept off the undo history
  (`addToHistory` false: another device's edit, an app's update) never scrolls. Before, any
  change to the document did.

## 0.1.2 (2026-12-07)

- PMTextKit (iOS): chrome control buttons are small glass capsules (a tinted fill before
  iOS 26) with an optional icon (`ChromeControl.symbol`) and a shorter label
  (`ChromeControl.compactTitle`), a 44 pt touch area around them, and no shortcut glyph.
- PMTextKit (iOS): the buttons are placed again in the view's layout pass. Placed during a
  footer's animation they could be measured from estimated layout and sit in the wrong box
  (after a tall paragraph), or over the box's first line.
- PMTextKit (iOS): `ProseTextView.endRoom`, extra scroll range after the text.
  `scrollToSelection` moves the offset itself and reveals the caret's box; text UIKit edits
  itself is followed by UIKit alone. `revealSelection()` and `clampOffset()` for an app that
  moves a bottom inset with the keyboard.
- PMTextKit (iOS): the active box closes when the view gives up first responder, and
  `onTapBelowContent` reports a tap below the last line of text.
- PMTextKit (iOS): in an empty paragraph the typing attributes are the paragraph's own, not
  those of the line the caret came from (typed text, marked text and inline predictions
  showed in the wrong look).
- PMTextKit: an empty first line starts under its line spacing, so a box and its checkbox
  no longer move when the first letter is typed.

## 0.1.1 (2026-11-23)

- PMTextKit (macOS): a node-selected leaf block (an image, a file card, a rule) draws no text
  highlight or caret; the block or the app's chrome shows the selection.
- PMTextKit (macOS): an overhanging view that sets no cursor of its own no longer recurses
  through the text view's cursorUpdate (a crash while hovering it).

## 0.1.0 (2026-11-23)

First public release.

- Ports of prosemirror-model, -transform, -state, -commands, -keymap, -inputrules, -history,
  -markdown (serializer), -tables and y-prosemirror's sync plugin, checked against the
  JavaScript originals.
- PMTextKit: a TextKit 2 editor view for macOS and iOS.
- PMTableView: native tables.
- PMExampleSetup: a basic schema, keymaps, input rules and `BasicStyle` to start from.
- Example apps for macOS and iOS.
