# AiKanaKeyboard 2.9.2 / Build 16

This version is produced by **Build AiKana with Native Mozc** (`keyboard-native.yml`). Check the run and its IPA artifact for actual build success; this file alone is not a release-completion claim.

## Japanese key layout

| Left | Kana 1 | Kana 2 | Kana 3 | Right |
| --- | --- | --- | --- | --- |
| 定型文 | あ | か | さ | ⌫ |
| ← | た | な | は | → |
| ⚙ | ま | や | ら | 空白 / 無変換 |
| あA1 | @ / modifier | わ | 、。 | 改行 / 確定 |

All four rows and their five keys have equal dimensions. The previous cursor strip and double-height enter key are removed. The input-view height remains 322 points, including the existing three candidate rows. The system-controlled area below the extension is separate.

`あA1` cycles **Japanese → English → Numbers/symbols → Japanese**. Existing predictive Mozc conversion, synonym rows, paired quotes/brackets, modifiers, and held-backspace behavior remain in the native build.

## Single-tap confirmation

- Space/raw-commit and enter/confirm dispatch by stable control identifiers, not a title that changes during highlighting.
- Enter and raw-commit controls are retained while typing and deleting. Updating text no longer recreates the whole keyboard.
- A raw reading or literal punctuation is already in the host marked range. Commit it with `unmarkText()` without reissuing `setMarkedText` for the same text.
- A converted candidate replaces the marked text using `insertText`, then clears the mark.
- Clear the pending local state before calling the host, so re-entrant text-change callbacks cannot revive it.
- First confirmation of a paired quote/bracket does not insert a newline. Raw commit does not add a space.

## Validation

The workflow requires Swift rule tests and an iOS Simulator XCTest harness using the generated production controller, actual UIButton action handlers and a real UITextView-backed proxy. Tests check key geometry, equal-size enter, punctuation confirmation, raw commit, stale highlighted labels, ordinary conversion, mode cycling and inner-quote cursor placement.

Only the native adapter is stubbed in the UIKit harness. Separate mandatory tests compile the real Mozc engine and verify predictions with the actual dictionary before the production iPhone arm64 IPA is linked. The simulator test injection is behind `AIKANA_UI_TESTS` and is not part of the release build.

On-device testing in real host apps remains necessary. Install the IPA with the keyboard extension retained and confirm that the shelf says `AiKana 2.9.2 | Mozc本体` after input starts.
