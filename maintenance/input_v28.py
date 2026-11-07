#!/usr/bin/env python3
"""One-time, checked source migration. Not run by the keyboard or normal IPA build."""
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]
controller = ROOT / 'KeyboardExtension/KeyboardViewController.swift'
expected = 'b3dea68386efe6212772458cbd767c13ef383dab'
actual = subprocess.check_output(['git', 'hash-object', str(controller)], text=True).strip()
if actual != expected:
    raise SystemExit(f'Controller changed ({actual}); refusing to replace newer user work')
s = controller.read_text()

def replace_once(old: str, new: str) -> None:
    global s
    if s.count(old) != 1:
        raise SystemExit(f'Expected exactly one source anchor: {old[:100]!r}')
    s = s.replace(old, new, 1)

replace_once('      private var backspaceRepeatTimer: Timer?', '''      private var backspaceRepeatTimer: Timer?
      private weak var activeModifierKey: AiKanaFlickButton?
      private var heldFlickOptions: [String]?
      private var heldModifierSource: String?

      private func stopBackspaceRepeat() {
          backspaceRepeatTimer?.invalidate()
          backspaceRepeatTimer = nil
      }

      override func viewWillDisappear(_ animated: Bool) {
          stopBackspaceRepeat()
          hideFlickPreview()
          heldFlickOptions = nil
          heldModifierSource = nil
          super.viewWillDisappear(animated)
      }

      deinit { backspaceRepeatTimer?.invalidate() }

      override func textDidChange(_ textInput: UITextInput?) {
          super.textDidChange(textInput)
          updateModifierKeyAppearance()
      }''')
start = s.index('      @objc private func repeatBackspace(')
end = s.index('      private let voiced:', start)
s = s[:start] + '''      @objc private func repeatBackspace(_ recognizer: UILongPressGestureRecognizer) {
          switch recognizer.state {
          case .began:
              stopBackspaceRepeat()
              deleteOneCharacter(refreshLayout: false)
              let timer = Timer(timeInterval: 0.085, repeats: true) { [weak self] timer in
                  guard let self, self.viewIfLoaded?.window != nil else {
                      timer.invalidate()
                      return
                  }
                  self.deleteOneCharacter(refreshLayout: false)
              }
              backspaceRepeatTimer = timer
              // Repeat while the finger is held down, including UI tracking mode.
              RunLoop.main.add(timer, forMode: .common)
          case .ended, .cancelled, .failed:
              stopBackspaceRepeat()
              if mode == .japanese { showKeyboard() }
          default: break
          }
      }

      private func currentModifierSource() -> String? {
          (composingText.last ?? textDocumentProxy.documentContextBeforeInput?.last).map(String.init)
      }

      private func modifierChoices() -> KanaModifierChoices {
          KanaModifierChoices.make(for: currentModifierSource(), voiced: voiced,
                                   semiVoiced: semiVoiced, small: small)
      }

      private func updateModifierKeyAppearance() {
          guard let button = activeModifierKey else { return }
          let choices = modifierChoices()
          button.setTitle(choices.title, for: .normal)
          button.accessibilityLabel = choices.title == "@" ? "アットマーク" : "小文字・濁点・半濁点"
          button.subviews.filter { $0.tag == 7182 }.forEach { $0.removeFromSuperview() }
          addDirectionalHints(to: button, options: choices.options)
      }

      private func applyModifierChoice(_ replacement: String, expectedSource: String?) {
          guard !replacement.isEmpty else { return }
          guard let expectedSource else {
              commitComposition()
              textDocumentProxy.insertText(replacement)
              updateModifierKeyAppearance()
              return
          }
          // Do not replace a different character after the host moves its cursor.
          guard currentModifierSource() == expectedSource else { return }
          if !composingText.isEmpty {
              composingText.removeLast()
              composingText += replacement
              candidateIndex = 0
              updateMarkedComposition()
              refreshCandidates()
          } else {
              textDocumentProxy.deleteBackward()
              textDocumentProxy.insertText(replacement)
          }
          updateModifierKeyAppearance()
      }

''' + s[end:]
replace_once('      private func showKeyboard() {', '      private func showKeyboard() {\n          stopBackspaceRepeat()')
replace_once('      private func showUtilityMenu() {', '      private func showUtilityMenu() {\n          stopBackspaceRepeat()')
replace_once('      private func showPhrases() {', '      private func showPhrases() {\n          stopBackspaceRepeat()')
replace_once('          keyboardIsCollapsed = collapsed', '          stopBackspaceRepeat()\n          keyboardIsCollapsed = collapsed')
replace_once('left.addArrangedSubview(makeKeyRow(["定型文", modifierKeyTitle(), "わ", "、。"]))', 'left.addArrangedSubview(makeKeyRow(["定型文", "゛小", "わ", "、。"]))')
replace_once('''          if mode == .japanese, let options = kana[key] {
              addDirectionalHints(to: button, options: options)
          }
          if mode == .japanese && (kana[key] != nil || key == "、。" || key == "⚙") {''', '''          if mode == .japanese {
              if let options = kana[key] {
                  addDirectionalHints(to: button, options: options)
              } else if key == "、。" {
                  addDirectionalHints(to: button, options: KanaKeyBehavior.punctuationFlick)
              } else if key == "゛小" {
                  button.accessibilityIdentifier = "kanaModifier"
                  activeModifierKey = button
                  updateModifierKeyAppearance()
              }
          }
          if mode == .japanese && (kana[key] != nil || key == "、。" || key == "⚙" || key == "゛小") {''')
replace_once('''              label.text = word
              label.isUserInteractionEnabled = false''', '''              label.text = word
              label.tag = 7182
              label.isUserInteractionEnabled = false''')
start = s.index('      private func processFlick(')
end = s.index('      private func handleGearGesture(', start)
s = s[:start] + '''      private func processFlick(for button: UIButton,
                                phase: AiKanaFlickButton.Phase,
                                translation: CGPoint) {
          let isModifier = button.accessibilityIdentifier == "kanaModifier"
          let key = button.currentTitle ?? ""
          if phase == .began {
              if isModifier {
                  let choices = modifierChoices()
                  heldFlickOptions = choices.options
                  heldModifierSource = choices.source
              } else {
                  heldModifierSource = nil
                  heldFlickOptions = key == "⚙" ? ["⚙", "日時", "貼付", "定型文", "⚙"] :
                      (key == "、。" ? KanaKeyBehavior.punctuationFlick : kana[key])
              }
          }
          guard let options = heldFlickOptions, options.count == 5 else {
              hideFlickPreview()
              return
          }
          let index = KanaKeyBehavior.directionIndex(
              dx: Double(translation.x), dy: Double(translation.y),
              threshold: Double(flickThreshold)
          )
          switch phase {
          case .began, .changed:
              showFlickPreview(for: button, options: options, selected: index)
          case .ended:
              let source = heldModifierSource
              heldFlickOptions = nil
              heldModifierSource = nil
              hideFlickPreview()
              guard !options[index].isEmpty else { return }
              if isModifier { applyModifierChoice(options[index], expectedSource: source) }
              else if key == "⚙" { handleGearGesture(index) }
              else if key == "、。" { insertPunctuation(options[index]) }
              else { appendKana(options[index]) }
          case .cancelled:
              heldFlickOptions = nil
              heldModifierSource = nil
              hideFlickPreview()
          }
      }

''' + s[end:]
replace_once('showKeyboardNotice("2.6 |', 'showKeyboardNotice("2.8 |')

helper = '''import Foundation

/// Direction order is center, left, up, right, down (same as kana flicks).
/// Nil source means inserting symbols; a source means replacing that kana.
struct KanaModifierChoices {
    let title: String
    let options: [String]
    let source: String?

    static func make(for source: String?, voiced: [String: String],
                     semiVoiced: [String: String], small: [String: String]) -> Self {
        guard let source else { return symbols }
        let base = voiced.first(where: { $0.value == source })?.key
            ?? semiVoiced.first(where: { $0.value == source })?.key
            ?? small.first(where: { $0.value == source })?.key
            ?? source
        let little = small[base] ?? ""
        let voicedValue = voiced[base] ?? ""
        let semiValue = semiVoiced[base] ?? ""
        guard !little.isEmpty || !voicedValue.isEmpty || !semiValue.isEmpty else { return symbols }
        var variants = [base]
        for value in [little, voicedValue, semiValue] where !value.isEmpty && !variants.contains(value) {
            variants.append(value)
        }
        let position = variants.firstIndex(of: source) ?? 0
        let next = variants[(position + 1) % variants.count]
        let title = (!little.isEmpty ? "小" : "") + (!voicedValue.isEmpty ? "゛" : "") + (!semiValue.isEmpty ? "゜" : "")
        return Self(title: title, options: [next, voicedValue, little, semiValue, base], source: source)
    }

    private static var symbols: Self {
        Self(title: "@", options: ["@", "[", "\\\"", "(", ""], source: nil)
    }
}
'''
tests = '''import Foundation

@main
struct ModifierChoiceTests {
    static func main() {
        let voiced = ["か": "が", "つ": "づ", "は": "ば"]
        let semi = ["は": "ぱ"]
        let small = ["あ": "ぁ", "つ": "っ", "や": "ゃ"]
        func choices(_ text: String?) -> KanaModifierChoices {
            KanaModifierChoices.make(for: text, voiced: voiced, semiVoiced: semi, small: small)
        }
        precondition(choices(nil).title == "@")
        precondition(choices("A").title == "@")
        precondition(choices("あ").options == ["ぁ", "", "ぁ", "", "あ"])
        precondition(choices("ぁ").options[0] == "あ")
        precondition(choices("は").options == ["ば", "ば", "", "ぱ", "は"])
        precondition(choices("ば").options[0] == "ぱ")
        precondition(choices("ぱ").options[0] == "は")
        precondition(choices("つ").options == ["っ", "づ", "っ", "", "つ"])
        precondition(choices("が").options[0] == "か")
        print("Modifier cross choices and @ fallback passed")
    }
}
'''
project_path = ROOT / 'project.yml'
project = project_path.read_text()
assert "MARKETING_VERSION: '2.7.0'" in project and "CURRENT_PROJECT_VERSION: '12'" in project
project = project.replace("MARKETING_VERSION: '2.7.0'", "MARKETING_VERSION: '2.8.0'").replace("CURRENT_PROJECT_VERSION: '12'", "CURRENT_PROJECT_VERSION: '13'")
labels = {}
for path, old, new in [
    ('KeyboardExtension/AiKanaCandidateShelf.swift', 'AiKana 2.7', 'AiKana 2.8'),
    ('App/AiKanaApp.swift', 'AiKanaKeyboard 2.7', 'AiKanaKeyboard 2.8'),
]:
    text = (ROOT / path).read_text()
    if text.count(old) != 1:
        raise SystemExit(f'Unexpected version marker in {path}')
    labels[path] = text.replace(old, new)
# All checks above pass before touching tracked source.
controller.write_text(s)
(ROOT / 'KeyboardExtension/KanaModifierChoices.swift').write_text(helper)
(ROOT / 'scripts/ModifierChoiceTests.swift').write_text(tests)
project_path.write_text(project)
for path, text in labels.items():
    (ROOT / path).write_text(text)
print('Applied input 2.8 migration. Run tests and iOS build before installing.')
