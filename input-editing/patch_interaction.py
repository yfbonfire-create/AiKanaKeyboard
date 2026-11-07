#!/usr/bin/env python3
"""Apply after patch_keyboard.py; keep key identities stable during composition."""
from pathlib import Path


def once(text, old, new, label):
    count = text.count(old)
    if count != 1:
        raise RuntimeError(f'{label}: expected one anchor, got {count}')
    return text.replace(old, new, 1)


def method(text, start, end, replacement):
    if text.count(start) != 1 or text.count(end) != 1:
        raise RuntimeError(f'Method boundary changed: {start}')
    a, b = text.index(start), text.index(end)
    if b <= a:
        raise RuntimeError('Method order changed')
    return text[:a] + replacement + '\n\n' + text[b:]


def apply(root: Path):
    path = root / 'KeyboardExtension/KeyboardViewController.swift'
    text = path.read_text()
    text = once(text, '''      private enum Mode {
                case japanese, english, symbols
      }''', '''      private typealias Mode = AiKanaKeyboardInteraction.InputMode
      private var lastMarkedText: String?
      #if AIKANA_UI_TESTS
      var testingDocumentProxy: UITextDocumentProxy?
      #endif
      private var editingProxy: UITextDocumentProxy {
          #if AIKANA_UI_TESTS
          if let proxy = testingDocumentProxy { return proxy }
          #endif
          return textDocumentProxy
      }''', 'stable mode and test proxy')
    # Only replace member calls; the real proxy getter above remains unchanged.
    text = text.replace('textDocumentProxy.', 'editingProxy.')
    text = method(text, '      private func showKeyboard() {',
                  '      private func makeKey(_ key:', r'''      private func showKeyboard() {
          stopBackspaceRepeat()
          keyboardStack.arrangedSubviews.forEach {
              keyboardStack.removeArrangedSubview($0)
              $0.removeFromSuperview()
          }
          activeModifierKey = nil
          keyboardStack.distribution = .fillEqually
          switch mode {
          case .japanese:
              // Four equal-height rows, five equal-width keys per row.
              // Arrows flank た/は; space is next to ら; enter is next to 、。.
              for row in AiKanaKeyboardInteraction.kanaRows(
                  space: inputActionLabels.space, enter: inputActionLabels.enter
              ) { addRow(row) }
          case .english:
              addRow(Array("1234567890").map(String.init))
              addRow(Array(englishUppercase ? "QWERTYUIOP" : "qwertyuiop").map(String.init))
              addRow(Array(englishUppercase ? "ASDFGHJKL" : "asdfghjkl").map(String.init))
              addRow(Array(englishUppercase ? "ZXCVBNM" : "zxcvbnm").map(String.init))
              addRow(["あA1", "⇧", "空白", "⌫", "改行"])
          case .symbols:
              addRow(Array("1234567890").map(String.init))
              addRow(["@", "#", "¥", "&", "-", "+", "(", ")"])
              addRow(["*", "\"", ":", ";", "!", "?", "⌫"])
              addRow(["あA1", "←", "空白", "→", "改行"])
          }
          updateInputActionKeyLabels()
      }''')
    text = once(text, '''          button.layer.cornerRadius = 6
          if ["空白", "space", "無変換"].contains(key) {''', '''          button.layer.cornerRadius = 6
          button.isExclusiveTouch = true
          button.titleLabel?.adjustsFontSizeToFitWidth = true
          button.titleLabel?.minimumScaleFactor = 0.7
          if key == "あA1" {
              button.accessibilityIdentifier = "inputMode"
              button.accessibilityLabel = "かな・英字・数字を切り替え"
              button.titleLabel?.font = .systemFont(ofSize: 17)
          }
          if ["空白", "space", "無変換"].contains(key) {''', 'button identities')
    text = once(text, '''      @objc private func keyPressed(_ sender: UIButton) {
                guard let key = sender.currentTitle else { return }''', '''      @objc private func keyPressed(_ sender: UIButton) {
                // Never dispatch mutable labels such as 空白/無変換 or 改行/確定.
                // The identity survives highlight transitions and host callbacks.
                if let action = AiKanaKeyboardInteraction.action(identifier: sender.accessibilityIdentifier) {
                    switch action {
                    case .commit:
                        if inputActionLabels.hasPendingInput { commitComposition() }
                        else { editingProxy.insertText("\\n") }
                    case .space:
                        if inputActionLabels.hasPendingInput { commitRawComposition() }
                        else { editingProxy.insertText(" ") }
                    case .nextMode:
                        commitComposition()
                        mode = mode.next
                        showKeyboard()
                    }
                    return
                }
                guard let key = sender.currentTitle else { return }''', 'stable action dispatch')
    text = method(text, '      private func commitRawComposition() {',
                  '      private var candidateIndex =', '''      private func commitRawComposition() {
          finishComposition(with: composingText, learn: false)
      }

      private func finishComposition(with value: String, learn: Bool) {
          if learn && !AiKanaInputBehavior.isLiteralOnly(composingText) { rememberConversion(value) }
          // Clear local state BEFORE calls into the host (which may call back).
          composingText = ""
          insertedPairPending = false
          candidateIndex = 0
          cachedReading = ""
          cachedNormal = []
          cachedSynonyms = []
          cachedAll = []
          utilityCandidates = []
          updateInputActionKeyLabels()
          commitMarkedComposition(value)
          refreshCandidates()
          updateModifierKeyAppearance()
      }''')
    text = method(text, '      private func updateMarkedComposition() {',
                  '      private func appendKana(', '''      private func updateMarkedComposition() {
          if composingText.isEmpty {
              let wasMarked = hasActiveMarkedText
              hasActiveMarkedText = false
              lastMarkedText = nil
              if wasMarked {
                  editingProxy.setMarkedText("", selectedRange: NSRange(location: 0, length: 0))
                  editingProxy.unmarkText()
              }
              return
          }
          let length = (composingText as NSString).length
          lastMarkedText = composingText
          hasActiveMarkedText = true
          editingProxy.setMarkedText(composingText, selectedRange: NSRange(location: length, length: 0))
      }

      private func commitMarkedComposition(_ value: String) {
          let marked = hasActiveMarkedText ? lastMarkedText : nil
          hasActiveMarkedText = false
          lastMarkedText = nil
          AiKanaKeyboardInteraction.commit(value: value, markedText: marked,
              insert: { self.editingProxy.insertText($0) },
              unmark: { self.editingProxy.unmarkText() })
      }''')
    text = method(text, '      private func commitCandidateText(_ selected:',
                  '      private func rememberConversion(', '''      private func commitCandidateText(_ selected: String) {
          if utilityCandidates.contains(selected) {
              editingProxy.insertText(selected)
              utilityCandidates = []
              candidateShelf.setCollapsed(false)
              refreshCandidates()
              return
          }
          guard !composingText.isEmpty, candidates().contains(selected) else { return }
          finishComposition(with: selected, learn: true)
      }

      private func commitComposition() {
          guard !composingText.isEmpty else {
              if insertedPairPending { finishComposition(with: "", learn: false) }
              return
          }
          // A literal such as 、 has nothing to convert; commit exactly once.
          if AiKanaInputBehavior.isLiteralOnly(composingText) {
              commitRawComposition()
              return
          }
          let options = candidates()
          let selected = options.indices.contains(candidateIndex) ? options[candidateIndex] : composingText
          finishComposition(with: selected, learn: true)
      }''')
    # No keystroke, confirmation or delete should destroy a tracked UIButton.
    # Rebuild only for actual mode/panel changes, not when text is appended.
    text = once(text, '''          refreshCandidates()
          if mode == .japanese { showKeyboard() }
      }

      // Exact-match conversion''', '''          refreshCandidates()
          updateModifierKeyAppearance()
      }

      // Exact-match conversion''', 'typing retains controls')
    text = once(text, 'if refreshLayout && mode == .japanese { showKeyboard() }',
                'if refreshLayout { updateModifierKeyAppearance() }', 'delete retains controls')
    text = once(text, '''              stopBackspaceRepeat()
              if mode == .japanese { showKeyboard() }
          default: break''', '''              stopBackspaceRepeat()
              updateInputActionKeyLabels()
              updateModifierKeyAppearance()
          default: break''', 'held delete retains controls')
    text = once(text, '''              refreshCandidates()
              if mode == .japanese { showKeyboard() }
          } else {
              // @ is also pending input''', '''              refreshCandidates()
              updateModifierKeyAppearance()
          } else {
              // @ is also pending input''', 'paired insertion retains controls')
    # Keep labels Japanese and consistent in every input mode.
    text = once(text, 'mode == .japanese || labels.hasPendingInput ? labels.space : "space"',
                'labels.space', 'space label')
    text = once(text, 'mode == .japanese || labels.hasPendingInput ? labels.enter : "return"',
                'labels.enter', 'enter label')
    text = once(text, '''          super.textDidChange(textInput)
          updateModifierKeyAppearance()''', '''          super.textDidChange(textInput)
          updateInputActionKeyLabels()
          updateModifierKeyAppearance()''', 'host callback updates labels')
    assert 'cursorBar' not in text
    assert 'lower.heightAnchor' not in text
    assert 'setMarkedText(value' not in text
    assert 'AiKanaKeyboardInteraction.action(identifier: sender.accessibilityIdentifier)' in text
    path.write_text(text)
    print('COMPACT_PATCH_PASS: 4x5 layout, stable controls and atomic one-tap commit')


if __name__ == '__main__':
    import sys
    apply(Path(sys.argv[1]).resolve())
