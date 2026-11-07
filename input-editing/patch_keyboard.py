#!/usr/bin/env python3
"""Checked edits applied to the native build workspace, alongside Mozc integration.

Fail closed if upstream controller anchors change. The generated source diff is
included in the existing native-integration.patch diagnostic artifact.
"""
from pathlib import Path


def replace_once(text: str, old: str, new: str, label: str) -> str:
    if text.count(old) != 1:
        raise RuntimeError(f'{label}: expected one source anchor, found {text.count(old)}')
    return text.replace(old, new, 1)


def apply(root: Path) -> None:
    path = root / 'KeyboardExtension/KeyboardViewController.swift'
    text = path.read_text()
    text = replace_once(text, '      private var hasActiveMarkedText = false', '''      private var hasActiveMarkedText = false
      // An auto-inserted pair is already in the document, with the caret inside.
      // Its first confirm action must NOT insert a newline or duplicate the pair.
      private var insertedPairPending = false
      private var inputActionLabels: AiKanaInputBehavior.Labels {
          AiKanaInputBehavior.labels(composition: composingText,
                                     insertedPairPending: insertedPairPending)
      }

      private func updateInputActionKeyLabels() {
          let labels = inputActionLabels
          func visit(_ view: UIView) {
              if let button = view as? UIButton {
                  switch button.accessibilityIdentifier {
                  case "inputSpace":
                      let title = mode == .japanese || labels.hasPendingInput ? labels.space : "space"
                      button.setTitle(title, for: .normal)
                      button.accessibilityLabel = title
                      button.titleLabel?.font = .systemFont(ofSize: title == "無変換" ? 15 : 21)
                  case "inputCommit":
                      let title = mode == .japanese || labels.hasPendingInput ? labels.enter : "return"
                      button.setTitle(title, for: .normal)
                      button.accessibilityLabel = title
                  default: break
                  }
              }
              for child in view.subviews { visit(child) }
          }
          visit(keyboardStack)
      }

      private func insertModifierSymbol(_ symbol: String) {
          guard !symbol.isEmpty else { return }
          if let pair = AiKanaInputBehavior.pairInsertion(for: symbol) {
              commitComposition()
              utilityCandidates = []
              textDocumentProxy.insertText(pair.text)
              textDocumentProxy.adjustTextPosition(byCharacterOffset: pair.cursorOffset)
              insertedPairPending = true
              cachedReading = ""
              refreshCandidates()
              if mode == .japanese { showKeyboard() }
          } else {
              // @ is also pending input; it must not immediately turn confirm
              // into newline just because no kanji conversion is available.
              appendKana(symbol)
          }
      }

      private func commitRawComposition() {
          let raw = composingText
          // No candidates() lookup or learning: preserve the exact reading.
          if !raw.isEmpty { commitMarkedComposition(raw) }
          composingText = ""
          insertedPairPending = false
          candidateIndex = 0
          cachedReading = ""
          utilityCandidates = []
          refreshCandidates()
          if !keyboardIsCollapsed && mode == .japanese { showKeyboard() }
      }''', 'pending-input state and helpers')

    text = replace_once(text, '''          guard let expectedSource else {
              commitComposition()
              textDocumentProxy.insertText(replacement)
              updateModifierKeyAppearance()
              return
          }''', '''          guard let expectedSource else {
              insertModifierSymbol(replacement)
              updateModifierKeyAppearance()
              return
          }''', '@ symbol insertion')

    text = replace_once(text, 'let second = makeKeyRow(["123", "た", "な", "は", "空白"])',
                        'let second = makeKeyRow(["123", "た", "な", "は", inputActionLabels.space])',
                        'space/raw-commit key')
    text = replace_once(text, 'let confirm = makeKey(composingText.isEmpty ? "改行" : "確定")',
                        'let confirm = makeKey(inputActionLabels.enter)', 'confirm key state')
    text = replace_once(text, '''          button.layer.cornerRadius = 6
          if mode == .japanese {''', '''          button.layer.cornerRadius = 6
          if ["空白", "space", "無変換"].contains(key) {
              button.accessibilityIdentifier = "inputSpace"
              if key == "無変換" { button.titleLabel?.font = .systemFont(ofSize: 15) }
          } else if ["改行", "return", "確定"].contains(key) {
              button.accessibilityIdentifier = "inputCommit"
          }
          if mode == .japanese {''', 'in-place action-key updates')

    text = replace_once(text, '''      private func insertPunctuation(_ punctuation: String) {
          commitComposition()
          textDocumentProxy.insertText(punctuation)
      }''', '''      private func insertPunctuation(_ punctuation: String) {
          // Keep punctuation in marked text until explicit confirm/raw-commit.
          // This also keeps a lone 、 or 。 from switching the key to newline.
          appendKana(punctuation)
      }''', 'punctuation remains pending')

    text = replace_once(text, '''                          case "空白", "space":
                              if mode == .japanese && !composingText.isEmpty {
                                  let options = candidates()
                                  candidateIndex = (candidateIndex + 1) % options.count
                                  refreshCandidates()
                              } else { textDocumentProxy.insertText(" ") }''', '''                          case "無変換":
                              commitRawComposition()

                          case "空白", "space":
                              if inputActionLabels.hasPendingInput {
                                  commitRawComposition()
                              } else { textDocumentProxy.insertText(" ") }''', 'literal unconverted commit')
    text = replace_once(text, '''                          case "改行", "return":
                              commitComposition()
                              textDocumentProxy.insertText("\\n")''', '''                          case "改行", "return":
                              // Also guard against an outdated key title during
                              // a host text callback: never confirm AND newline.
                              if inputActionLabels.hasPendingInput {
                                  commitComposition()
                              } else {
                                  textDocumentProxy.insertText("\\n")
                              }''', 'no accidental newline while pending')

    text = replace_once(text, '''      private func appendKana(_ value: String) {
          utilityCandidates = []''', '''      private func appendKana(_ value: String) {
          insertedPairPending = false
          utilityCandidates = []''', 'new text takes ownership of pending state')
    text = replace_once(text, '''      private func normalCandidates(for reading: String) -> [String] {
          guard !reading.isEmpty else { return [] }''', '''      private func normalCandidates(for reading: String) -> [String] {
          guard !reading.isEmpty else { return [] }
          if AiKanaInputBehavior.isLiteralOnly(reading) { return [reading] }''',
                        'literal input bypasses Mozc')
    text = replace_once(text, '''      private func synonymCandidates(for reading: String, normal: [String]) -> [String] {
          let sources = [reading] + normal''', '''      private func synonymCandidates(for reading: String, normal: [String]) -> [String] {
          guard !AiKanaInputBehavior.isLiteralOnly(reading) else { return [] }
          let sources = [reading] + normal''', 'no fabricated literal synonyms')
    text = replace_once(text, '''      private func refreshCandidates() {
          if !utilityCandidates.isEmpty {''', '''      private func refreshCandidates() {
          updateInputActionKeyLabels()
          if !utilityCandidates.isEmpty {''', 'refresh action labels without interrupting held delete')
    text = replace_once(text, '''          rememberConversion(selected)
          commitMarkedComposition(selected)
          composingText = ""
          candidateIndex = 0''', '''          rememberConversion(selected)
          commitMarkedComposition(selected)
          composingText = ""
          insertedPairPending = false
          candidateIndex = 0''', 'candidate tap clears confirmation state')
    text = replace_once(text, '''      private func commitComposition() {
          guard !composingText.isEmpty else { return }
          let options = candidates()''', '''      private func commitComposition() {
          guard !composingText.isEmpty else {
              if insertedPairPending {
                  insertedPairPending = false
                  refreshCandidates()
                  if !keyboardIsCollapsed && mode == .japanese { showKeyboard() }
              }
              return
          }
          insertedPairPending = false
          let options = candidates()''', 'confirm an inserted pair without reinserting it')
    text = replace_once(text, '''      override func viewWillDisappear(_ animated: Bool) {
          stopBackspaceRepeat()''', '''      override func viewWillDisappear(_ animated: Bool) {
          insertedPairPending = false
          stopBackspaceRepeat()''', 'no pair confirmation leaking across keyboard sessions')
    text = replace_once(text, '''          } else {
              textDocumentProxy.deleteBackward()
          }
      }

      @objc private func repeatBackspace''', '''          } else {
              insertedPairPending = false
              textDocumentProxy.deleteBackward()
              updateInputActionKeyLabels()
              updateModifierKeyAppearance()
          }
      }

      @objc private func repeatBackspace''', 'delete updates action labels in place')
    path.write_text(text)

    modifier = root / 'KeyboardExtension/KanaModifierChoices.swift'
    text = replace_once(modifier.read_text(),
                        'Self(title: "@", options: ["@", "[", "\\\"", "(", ""], source: nil)',
                        'Self(title: "@", options: ["@", "[]", "\\\"\\\"", "()", ""], source: nil)',
                        'paired labels on existing @ flick directions')
    modifier.write_text(text)
    print('INPUT_EDITING_PATCH_PASS: paired @ symbols, literal confirm, raw commit and repeat-delete labels')


if __name__ == '__main__':
    import sys
    apply(Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent)
