# AiKanaKeyboard 2.9.3 / Build 17: 無変換の再修正

## Report

The user reported that 無変換 still requires more than one tap in 2.9.2. The actual iPhone/host-app interaction has not been reproduced on that device. Do not equate a passing in-process UIKit test with an on-device fix.

## Change

In 2.9.2, `AiKanaKeyboardInteraction.commit` skipped `insertText` whenever the committed text matched the stored marked reading. The raw-input and punctuation paths therefore called only `unmarkText`, whereas a changed conversion used insertion followed by unmarking.

2.9.3 uses **insertion followed by unmarking for every nonempty active composition**, including the unchanged reading. This is one user action with two ordered host API calls, not an automatic second tap. It does not insert an extra space, delete surrounding text, re-mark the reading, or schedule a delayed retry. It does not consult prediction candidates when 無変換 is chosen. Already inserted bracket/quote pairs still commit without inserting any text.

The controller continues to clear its composition and candidate state before host callbacks. Keys retain their stable action identifiers and are not rebuilt on every keystroke. The requested layout remains:

```
定型文  あ  か  さ  ⌫
  ←     た  な  は  →
  ⚙     ま  や  ら  空白/無変換
 あA1   @   わ  、。 改行/確定
```

Mozc engine, dictionary, predictions and kana-modifier choices are unchanged.

## Verification required by the workflow

- Raw and converted compositions each emit exactly one insertion before cleanup. Empty already-inserted pairs emit no edits.
- Existing UIKit tests still cover layout, modes, quotes, punctuation, raw commit and conversion replacement.
- Seven additional tests use the generated production controller with real `UITextView` text handling, plus a FIFO proxy that simulates delayed host operations.
- A deliberate fault-injection fixture ignores a bare unmark when no explicit insert has occurred. A negative control demonstrates the old unmark-only path leaving marked text. This fixture models a failure condition; it is **not** evidence that all iOS hosts behave that way.
- Additional checks cover entering the next character before callbacks arrive, text on both sides of the cursor, quoted input, punctuation, decomposed kana and multi-scalar emoji. No test needs a second input action to finalize the first raw composition.
- Native Mozc conversion/prediction tests, iPhone arm64 linking, dictionary checksum, version 2.9.3/build 17 and IPA integrity checks remain mandatory.

## On-device acceptance

After installing the native-Mozc artifact, confirm the keyboard displays `AiKana 2.9.3`. In the actual affected app, type `かんじ`, tap 無変換 once, and verify the reading remains `かんじ`, the candidate/composition state clears, no space or newline appears, and the next `あ` produces `かんじあ` instead of replacing or joining the previous marked range.

If this still fails, record the affected app and whether the key label changes to 空白 and the candidate shelf clears after the first tap. That distinguishes a missed button event from a host marked-text finalization issue. Do not remove the installed keyboard or saved phrases solely for diagnosis.
