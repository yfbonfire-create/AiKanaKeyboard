import UIKit

final class KeyboardViewController: UIInputViewController {

      private enum Mode {
                case japanese, english, symbols
      }

      private var mode: Mode = .japanese
      private let keyboardStack = UIStackView()
      private let candidateLabel = UILabel()
      private var composingText = ""
      private let kana: [String: [String]] = [
          "あ": ["あ", "い", "う", "え", "お"],
          "か": ["か", "き", "く", "け", "こ"],
          "さ": ["さ", "し", "す", "せ", "そ"],
          "た": ["た", "ち", "つ", "て", "と"],
          "な": ["な", "に", "ぬ", "ね", "の"],
          "は": ["は", "ひ", "ふ", "へ", "ほ"],
          "ま": ["ま", "み", "む", "め", "も"],
          "や": ["や", "（", "ゆ", "）", "よ"],
          "ら": ["ら", "り", "る", "れ", "ろ"],
          "わ": ["わ", "を", "ん", "ー", "〜"]
      ]
      private let flickThreshold: CGFloat = 22

      override func viewDidLoad() {
                super.viewDidLoad()

                view.backgroundColor = UIColor(
                              red: 0.12, green: 0.13, blue: 0.15, alpha: 1
                )

                keyboardStack.axis = .vertical
                keyboardStack.spacing = 5
                keyboardStack.distribution = .fillEqually
                keyboardStack.translatesAutoresizingMaskIntoConstraints = false

                view.addSubview(keyboardStack)

                NSLayoutConstraint.activate([
                              keyboardStack.leadingAnchor.constraint(
                                                equalTo: view.leadingAnchor, constant: 4
                              ),
                              keyboardStack.trailingAnchor.constraint(
                                                equalTo: view.trailingAnchor, constant: -4
                              ),
                              keyboardStack.topAnchor.constraint(
                                                equalTo: view.topAnchor, constant: 4
                              ),
                              keyboardStack.bottomAnchor.constraint(
                                                equalTo: view.bottomAnchor, constant: -4
                              ),
                              view.heightAnchor.constraint(
                                                greaterThanOrEqualToConstant: 270
                              )
                ])

                showKeyboard()
      }

      private func showKeyboard() {
                keyboardStack.arrangedSubviews.forEach {
                              keyboardStack.removeArrangedSubview($0)
                              $0.removeFromSuperview()
                }

                switch mode {
                          case .japanese:
                              addRow(["記号", "あ", "か", "さ", "⌫"])
                              addRow(["123", "た", "な", "は", "空白"])
                              addRow(["ABC", "ま", "や", "ら", "改行"])
                              addRow(["定型文", "😊", "わ", "、。", "🌐"])

                          case .english:
                              addRow(Array("1234567890").map(String.init))
                              addRow(Array("QWERTYUIOP").map(String.init))
                              addRow(Array("ASDFGHJKL").map(String.init))
                              addRow(Array("ZXCVBNM").map(String.init))
                              addRow(["あA", "記号", "space", "⌫", "return"])

                          case .symbols:
                              addRow(Array("1234567890").map(String.init))
                              addRow(["@", "#", "¥", "&", "-", "+", "(", ")"])
                              addRow(["*", "\"", ":", ";", "!", "?"])
                              addRow(["あA", "ABC", "space", "⌫", "return"])
                }
      }

      private func addRow(_ keys: [String]) {
                let row = UIStackView()
                row.axis = .horizontal
                row.spacing = 4
                row.distribution = .fillEqually

                for key in keys {
                              let button = UIButton(type: .system)
                              button.setTitle(key, for: .normal)
                              button.titleLabel?.font = .systemFont(
                                                ofSize: key.count > 3 ? 15 : 24
                              )
                              button.setTitleColor(.white, for: .normal)
                              button.backgroundColor = UIColor(
                                                red: 0.28, green: 0.30, blue: 0.32, alpha: 1
                              )
                              button.layer.cornerRadius = 7
                              button.addTarget(
                                                self,
                                                action: #selector(keyPressed(_:)),
                                                for: .touchUpInside
                              )
                              if mode == .japanese && kana[key] != nil {
                                  let pan = UIPanGestureRecognizer(target: self, action: #selector(kanaFlick(_:)))
                                  button.addGestureRecognizer(pan)
                              }
                              row.addArrangedSubview(button)
                }

                keyboardStack.addArrangedSubview(row)
      }

      @objc private func kanaFlick(_ gesture: UIPanGestureRecognizer) {
          guard gesture.state == .ended,
                let button = gesture.view as? UIButton,
                let key = button.currentTitle,
                let options = kana[key] else { return }
          let translation = gesture.translation(in: button)
          guard hypot(translation.x, translation.y) >= flickThreshold else { return }
          let index: Int
          if abs(translation.x) > abs(translation.y) {
              index = translation.x < 0 ? 1 : 3
          } else {
              index = translation.y < 0 ? 2 : 4
          }
          textDocumentProxy.insertText(options[index])
      }

      @objc private func keyPressed(_ sender: UIButton) {
                guard let key = sender.currentTitle else { return }

                switch key {
                          case "ABC":
                              mode = .english
                              showKeyboard()

                          case "あA":
                              mode = .japanese
                              showKeyboard()

                          case "123", "記号":
                              mode = .symbols
                              showKeyboard()

                          case "⌫":
                              textDocumentProxy.deleteBackward()

                          case "空白", "space":
                              textDocumentProxy.insertText(" ")

                          case "改行", "return":
                              textDocumentProxy.insertText("\n")

                          case "定型文":
                              showPhrases()

                          case "戻る":
                              showKeyboard()

                          case "クリップボード":
                              if let copied = UIPasteboard.general.string, !copied.isEmpty {
                                  textDocumentProxy.insertText(copied)
                              }

                          case "🌐":
                              advanceToNextInputMode()

                          case "😊":
                              textDocumentProxy.insertText("😊")

                          default:
                              textDocumentProxy.insertText(key)
                }
      }

      private func showPhrases() {
                keyboardStack.arrangedSubviews.forEach {
                              keyboardStack.removeArrangedSubview($0)
                              $0.removeFromSuperview()
                }

                addRow(["戻る", "クリップボード"])
                addRow(["お世話になっております。"])
                addRow(["よろしくお願いいたします。"])
                addRow(["後ほどご連絡いたします。"])
      }
}
