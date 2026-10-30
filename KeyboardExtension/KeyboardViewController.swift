import UIKit

final class KeyboardViewController: UIInputViewController {

      private enum Mode {
                case japanese, english, symbols
      }

      private var mode: Mode = .japanese
      private let keyboardStack = UIStackView()
      private let candidateLabel = UILabel()
      private var composingText = ""
      private var candidateIndex = 0
      private let learningKey = "AiKana.conversionLearning.v1"
      private var learnedCounts: [String: [String: Int]] = [:]
      private let bundledDictionary = AiKanaLexicon.load()
      private lazy var completionIndex: [String: [String]] = {
          let readings = Set(conversionDictionary.keys).union(bundledDictionary.keys).sorted()
          var index: [String: [String]] = [:]
          for reading in readings {
              let chars = Array(reading)
              guard chars.count > 1 else { continue }
              for length in 1..<chars.count {
                  let prefix = String(chars.prefix(length))
                  if (index[prefix]?.count ?? 0) < 12 {
                      index[prefix, default: []].append(reading)
                  }
              }
          }
          return index
      }()
      private let conversionDictionary: [String: [String]] = [
          "こんにちは": ["今日は", "こんにちは"],
          "ありがとう": ["有難う", "ありがとう"],
          "おはよう": ["お早う", "おはよう"],
          "きょう": ["今日", "京", "きょう"],
          "あした": ["明日", "あした"],
          "わたし": ["私", "わたし"],
          "にほん": ["日本", "二本", "にほん"],
          "かんじ": ["漢字", "感じ", "幹事"],
          "へんかん": ["変換", "返還"],
          "てんき": ["天気", "転機"],
          "すごい": ["凄い", "すごい", "素晴らしい"],
          "よろしく": ["宜しく", "よろしく"],
          "おねがい": ["お願い"],
          "おつかれさま": ["お疲れ様"],
          "こんばんは": ["今晩は", "こんばんは"],
          "げんき": ["元気"],
          "じかん": ["時間"],
          "でんわ": ["電話"],
          "れんらく": ["連絡"],
          "かいしゃ": ["会社"],
          "しごと": ["仕事"],
          "かいぎ": ["会議"],
          "よてい": ["予定"],
          "しゅうまつ": ["週末"],
          "らいしゅう": ["来週"],
          "こんしゅう": ["今週"],
          "きのう": ["昨日", "機能"],
          "あさって": ["明後日"],
          "じゅうしょ": ["住所"],
          "なまえ": ["名前"],
          "にゅうりょく": ["入力"],
          "せってい": ["設定"],
          "かくにん": ["確認"],
          "ほぞん": ["保存"],
          "へんしゅう": ["編集"],
          "さくじょ": ["削除"],
          "こうしん": ["更新"],
          "せいこう": ["成功"],
          "しっぱい": ["失敗"],
          "もんだい": ["問題"],
          "かいけつ": ["解決"],
          "たいおう": ["対応"],
          "せつめい": ["説明"],
          "りよう": ["利用"],
          "むりょう": ["無料"],
          "ゆうりょう": ["有料"],
          "へんこう": ["変更"],
          "とうろく": ["登録"],
          "しゅうせい": ["修正"],
          "すばらしい": ["素晴らしい"],
          "だいじょうぶ": ["大丈夫"],
          "たのしい": ["楽しい"],
          "うれしい": ["嬉しい"],
          "おもしろい": ["面白い"],
          "べんり": ["便利"],
          "あんぜん": ["安全"],
          "ひつよう": ["必要"],
          "じゅうよう": ["重要"]
      ]
      // Local paraphrases share the ordinary candidate row.
      // Cloud candidates will be supplied here only after explicit network consent.
      private let paraphraseDictionary: [String: [String]] = [
          "すごい": ["素晴らしい", "見事", "驚異的"],
          "ありがとう": ["感謝します", "ありがとうございます"],
          "よろしく": ["よろしくお願いします", "どうぞよろしく"],
          "だいじょうぶ": ["問題ありません", "差し支えありません"],
          "たのしい": ["愉快", "面白い"],
          "うれしい": ["喜ばしい", "幸せ"],
          "ひつよう": ["不可欠", "必要不可欠"],
          "じゅうよう": ["大切", "肝心"],
          "かくにん": ["チェック", "点検"],
          "へんこう": ["修正", "切り替え"]
      ]
      private var remoteCandidates: [String] = []
      private var remoteCandidatesReading = ""
      private let compositionBar = UIStackView()
      private let candidateScroll = UIScrollView()
      private let compositionLabel = UILabel()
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
      private let cloudConsentKey = "AiKana.cloudConsent.v1"
      private var cloudConsent = false
      private var temporaryTestToken: String?
      private let cloudClient = AiKanaCloudCandidates()
      private let cloudEndpoint = URL(string: "https://aikana-ai.yfbonfire-068.workers.dev/candidates")
      private var pendingCloudRequest: DispatchWorkItem?
      private let phraseKey = "AiKana.savedPhrases.v1"
      private var phrases: [String] = []
      private let defaultPhrases = ["お世話になっております。", "よろしくお願いいたします。", "後ほどご連絡いたします。"]
      private let flickThreshold: CGFloat = 22
      private let voiced: [String: String] = [
          "か":"が","き":"ぎ","く":"ぐ","け":"げ","こ":"ご",
          "さ":"ざ","し":"じ","す":"ず","せ":"ぜ","そ":"ぞ",
          "た":"だ","ち":"ぢ","つ":"づ","て":"で","と":"ど",
          "は":"ば","ひ":"び","ふ":"ぶ","へ":"べ","ほ":"ぼ"
      ]
      private let semiVoiced: [String: String] = [
          "は":"ぱ","ひ":"ぴ","ふ":"ぷ","へ":"ぺ","ほ":"ぽ"
      ]
      private let small: [String: String] = [
          "あ":"ぁ","い":"ぃ","う":"ぅ","え":"ぇ","お":"ぉ",
          "や":"ゃ","ゆ":"ゅ","よ":"ょ","つ":"っ","わ":"ゎ"
      ]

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
                              keyboardStack.topAnchor.constraint(equalTo: view.topAnchor, constant: 46),
                              keyboardStack.bottomAnchor.constraint(
                                                equalTo: view.bottomAnchor, constant: -4
                              ),
                              view.heightAnchor.constraint(
                                                greaterThanOrEqualToConstant: 270
                              )
                ])

                candidateLabel.textAlignment = .center
                candidateLabel.textColor = .white
                candidateLabel.font = .systemFont(ofSize: 17, weight: .medium)
                candidateLabel.backgroundColor = UIColor(white: 0.20, alpha: 1)
                candidateLabel.isHidden = true
                candidateLabel.translatesAutoresizingMaskIntoConstraints = false
                view.addSubview(candidateLabel)
                NSLayoutConstraint.activate([
                    candidateLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 8),
                    candidateLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -8),
                    candidateLabel.bottomAnchor.constraint(equalTo: view.topAnchor, constant: 0),
                    candidateLabel.heightAnchor.constraint(equalToConstant: 32)
                ])
                phrases = UserDefaults.standard.stringArray(forKey: phraseKey) ?? defaultPhrases
                cloudConsent = UserDefaults.standard.bool(forKey: cloudConsentKey)
                learnedCounts = UserDefaults.standard.dictionary(forKey: learningKey) as? [String: [String: Int]] ?? [:]
                candidateScroll.showsHorizontalScrollIndicator = false
                candidateScroll.translatesAutoresizingMaskIntoConstraints = false
                view.addSubview(candidateScroll)
                candidateScroll.addSubview(compositionBar)
                compositionBar.axis = .horizontal
                compositionBar.spacing = 4
                compositionBar.translatesAutoresizingMaskIntoConstraints = false
                NSLayoutConstraint.activate([
                    candidateScroll.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 4),
                    candidateScroll.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -4),
                    candidateScroll.topAnchor.constraint(equalTo: view.topAnchor, constant: 4),
                    candidateScroll.heightAnchor.constraint(equalToConstant: 38),
                    compositionBar.leadingAnchor.constraint(equalTo: candidateScroll.contentLayoutGuide.leadingAnchor),
                    compositionBar.trailingAnchor.constraint(equalTo: candidateScroll.contentLayoutGuide.trailingAnchor),
                    compositionBar.topAnchor.constraint(equalTo: candidateScroll.contentLayoutGuide.topAnchor),
                    compositionBar.bottomAnchor.constraint(equalTo: candidateScroll.contentLayoutGuide.bottomAnchor),
                    compositionBar.heightAnchor.constraint(equalTo: candidateScroll.frameLayoutGuide.heightAnchor)
                ])
                // The composition bar occupies the top area, above the keyboard rows.
                candidateLabel.isHidden = true
                refreshCandidates()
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
                              addRow(["定型文", "゛小", "わ", "、。", "🌐"])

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
                                  pan.cancelsTouchesInView = true
                                  button.addGestureRecognizer(pan)
                              }
                              if phrases.contains(key) {
                                  let hold = UILongPressGestureRecognizer(target: self, action: #selector(editPhrase(_:)))
                                  button.addGestureRecognizer(hold)
                              }
                              row.addArrangedSubview(button)
                }

                keyboardStack.addArrangedSubview(row)
      }

      @objc private func kanaFlick(_ gesture: UIPanGestureRecognizer) {
          guard let button = gesture.view as? UIButton,
                let key = button.currentTitle,
                let options = kana[key] else { return }
          let translation = gesture.translation(in: button)
          let index: Int
          if hypot(translation.x, translation.y) < flickThreshold {
              index = 0
          } else if abs(translation.x) > abs(translation.y) {
              index = translation.x < 0 ? 1 : 3
          } else {
              index = translation.y < 0 ? 2 : 4
          }
          switch gesture.state {
          case .began, .changed:
              candidateLabel.text = options[index]
              candidateLabel.isHidden = false
              keyboardStack.alpha = 0.88
          case .ended:
              candidateLabel.isHidden = true
              keyboardStack.alpha = 1
              // The pan recognizer cancels the button's touchUpInside for a real flick.
              if index != 0 { appendKana(options[index]) }
          case .cancelled, .failed:
              candidateLabel.isHidden = true
              keyboardStack.alpha = 1
          default: break
          }
      }

      private func transformLastKana() {
          guard let last = composingText.last ?? textDocumentProxy.documentContextBeforeInput?.last else { return }
          let value = String(last)
          let replacement: String?
          if let v = voiced[value] { replacement = v }
          else if let v = semiVoiced[value] { replacement = v }
          else if let v = small[value] { replacement = v }
          else if let original = voiced.first(where: { $0.value == value })?.key { replacement = original }
          else if let original = semiVoiced.first(where: { $0.value == value })?.key { replacement = original }
          else if let original = small.first(where: { $0.value == value })?.key { replacement = original }
          else { replacement = nil }
          if let replacement {
              if !composingText.isEmpty { composingText.removeLast(); appendKana(replacement) }
              else { textDocumentProxy.deleteBackward(); textDocumentProxy.insertText(replacement) }
          }
      }

      @objc private func keyPressed(_ sender: UIButton) {
                guard let key = sender.currentTitle else { return }

                switch key {
                          case "ABC":
                              commitComposition()
                              mode = .english
                              showKeyboard()

                          case "あA":
                              mode = .japanese
                              showKeyboard()

                          case "123", "記号":
                              commitComposition()
                              mode = .symbols
                              showKeyboard()

                          case "⌫":
                              if !composingText.isEmpty {
                                  composingText.removeLast()
                                  candidateIndex = 0
                                  refreshCandidates()
                              } else { textDocumentProxy.deleteBackward() }

                          case "空白", "space":
                              if mode == .japanese && !composingText.isEmpty {
                                  let options = candidates()
                                  candidateIndex = (candidateIndex + 1) % options.count
                                  refreshCandidates()
                              } else { textDocumentProxy.insertText(" ") }

                          case "改行", "return":
                              textDocumentProxy.insertText("\n")

                          case "定型文":
                              commitComposition()
                              showPhrases()

                          case "戻る":
                              showKeyboard()

                          case "＋登録":
                              promptPhrase(nil)

                          case "AI設定":
                              showCloudSettings()

                          case "クリップボード":
                              if let copied = UIPasteboard.general.string, !copied.isEmpty {
                                  textDocumentProxy.insertText(copied)
                              }

                          case "🌐":
                              advanceToNextInputMode()

                          case "゛小":
                              transformLastKana()

                          case "😊":
                              textDocumentProxy.insertText("😊")

                          default:
                              if mode == .japanese && kana[key] != nil { appendKana(key) }
                              else { commitComposition(); textDocumentProxy.insertText(key) }
                }
      }


      // Future cloud responses must match the current reading to avoid stale suggestions.
      // No network requests or typed text transmission are performed in this version.
      private func applyRemoteCandidates(_ suggestions: [String], for reading: String) {
          guard reading == composingText else { return }
          remoteCandidatesReading = reading
          remoteCandidates = Array(suggestions.filter { !$0.isEmpty && $0.count <= 80 }.prefix(8))
          refreshCandidates()
      }

      private func appendKana(_ value: String) {
          composingText += value
          remoteCandidates = []
          remoteCandidatesReading = ""
          candidateIndex = 0
          refreshCandidates()
          scheduleCloudCandidates()
      }

      private func scheduleCloudCandidates() {
          pendingCloudRequest?.cancel()
          guard cloudConsent, hasFullAccess,
                temporaryTestToken != nil,
                !composingText.isEmpty else { return }
          let reading = composingText
          let token = temporaryTestToken
          let work = DispatchWorkItem { [weak self] in
              guard let self, self.composingText == reading else { return }
              self.cloudClient.fetch(reading: reading, endpoint: self.cloudEndpoint,
                                     consent: self.cloudConsent && self.hasFullAccess,
                                     testToken: token) { [weak self] result in
                  DispatchQueue.main.async {
                      guard let self, self.composingText == reading, self.cloudConsent else { return }
                      if case .success(let candidates) = result {
                          self.applyRemoteCandidates(candidates, for: reading)
                      }
                  }
              }
          }
          pendingCloudRequest = work
          DispatchQueue.main.asyncAfter(deadline: .now() + 0.35, execute: work)
      }

      private func candidates() -> [String] {
          guard !composingText.isEmpty else { return [] }
          var values = bundledDictionary[composingText] ?? []
          for candidate in conversionDictionary[composingText] ?? [] where !values.contains(candidate) {
              values.append(candidate)
          }
          // Always preserve the original reading as a safe fallback.
          for suggestion in paraphraseDictionary[composingText] ?? [] where !values.contains(suggestion) {
              values.append(suggestion)
          }
          if remoteCandidatesReading == composingText {
              for suggestion in remoteCandidates where !values.contains(suggestion) {
                  values.append(suggestion)
              }
          }
          if !values.contains(composingText) { values.append(composingText) }
          // Add katakana as an alternative for readings, including unknown words.
          let katakana = composingText.applyingTransform(.hiraganaToKatakana, reverse: false) ?? composingText
          if katakana != composingText && !values.contains(katakana) {
              values.append(katakana)
          }
          // Prefix completion is a prediction, not a replacement for full conversion.
          // Limit to a few matches so candidates remain responsive.
          let completions = (completionIndex[composingText] ?? []).prefix(3)
          for reading in completions {
              if let first = (bundledDictionary[reading] ?? conversionDictionary[reading])?.first, !values.contains(first) {
                  values.append(first)
              }
          }
          let scores = learnedCounts[composingText] ?? [:]
          let positions = Dictionary(uniqueKeysWithValues: values.enumerated().map { ($0.element, $0.offset) })
          return values.sorted {
              let a = scores[$0] ?? 0
              let b = scores[$1] ?? 0
              return a == b ? (positions[$0] ?? 0) < (positions[$1] ?? 0) : a > b
          }
      }

      private func refreshCandidates() {
          compositionBar.arrangedSubviews.forEach {
              compositionBar.removeArrangedSubview($0)
              $0.removeFromSuperview()
          }
          guard !composingText.isEmpty else { return }
          let options = candidates()
          for (index, candidate) in options.enumerated() {
              let button = UIButton(type: .system)
              button.setTitle(candidate, for: .normal)
              button.setTitleColor(.white, for: .normal)
              button.titleLabel?.font = .systemFont(ofSize: 15)
              button.backgroundColor = index == candidateIndex ? .systemBlue : .darkGray
              button.layer.cornerRadius = 5
              button.contentEdgeInsets = UIEdgeInsets(top: 5, left: 12, bottom: 5, right: 12)
              button.tag = index
              button.addTarget(self, action: #selector(commitCandidate(_:)), for: .touchUpInside)
              compositionBar.addArrangedSubview(button)
          }
          if compositionBar.arrangedSubviews.indices.contains(candidateIndex) {
              candidateScroll.scrollRectToVisible(compositionBar.arrangedSubviews[candidateIndex].frame, animated: false)
          }
      }

      @objc private func commitCandidate(_ sender: UIButton) {
          let options = candidates()
          guard options.indices.contains(sender.tag) else { return }
          let selected = options[sender.tag]
          rememberConversion(selected)
          textDocumentProxy.insertText(selected)
          composingText = ""
          candidateIndex = 0
          refreshCandidates()
      }

      private func commitComposition() {
          guard !composingText.isEmpty else { return }
          let options = candidates()
          if options.indices.contains(candidateIndex) {
              let selected = options[candidateIndex]
              rememberConversion(selected)
              textDocumentProxy.insertText(selected)
          }
          composingText = ""
          candidateIndex = 0
          refreshCandidates()
      }

      private func rememberConversion(_ candidate: String) {
          guard !composingText.isEmpty else { return }
          var counts = learnedCounts[composingText] ?? [:]
          counts[candidate] = min((counts[candidate] ?? 0) + 1, 10000)
          learnedCounts[composingText] = counts
          UserDefaults.standard.set(learnedCounts, forKey: learningKey)
      }

      private func showPhrases() {
                keyboardStack.arrangedSubviews.forEach {
                              keyboardStack.removeArrangedSubview($0)
                              $0.removeFromSuperview()
                }

                addRow(["戻る", "クリップボード", "＋登録", "AI設定"])
                for phrase in phrases { addRow([phrase]) }
      }
      private func showCloudSettings() {
          let status = cloudConsent ? "オン（利用希望のみ）" : "オフ"
          let accessStatus = hasFullAccess ? "許可済み" : "未許可"
          let message = """
          クラウド変換の利用希望: \(status)
          iOSフルアクセス: \(accessStatus)

          現在は接続先が未設定のため、オンにしても入力内容は送信されません。
          将来の通信実装では、フルアクセス許可と接続先の確認が必要です。
          このバージョンはオフライン候補のみ利用します。
          """
          let alert = UIAlertController(title: "AI変換の設定", message: message, preferredStyle: .alert)
          alert.addTextField { field in
              field.placeholder = "テスト用Secret（保存しません）"
              field.isSecureTextEntry = true
          }
          alert.addAction(UIAlertAction(title: "オフにする", style: .default) { [weak self] _ in
              self?.cloudConsent = false
              self?.temporaryTestToken = nil
              self?.pendingCloudRequest?.cancel()
              UserDefaults.standard.set(false, forKey: self?.cloudConsentKey ?? "AiKana.cloudConsent.v1")
          })
          alert.addAction(UIAlertAction(title: "利用希望をオン", style: .default) { [weak self, weak alert] _ in
              guard let self else { return }
              self.cloudConsent = true
              // Prototype only. Token is held in memory, never saved to UserDefaults.
              self.temporaryTestToken = alert?.textFields?.first?.text
              UserDefaults.standard.set(true, forKey: self.cloudConsentKey)
              self.scheduleCloudCandidates()
          })
          alert.addAction(UIAlertAction(title: "キャンセル", style: .cancel))
          present(alert, animated: true)
      }

      private func savePhrases() {
          UserDefaults.standard.set(phrases, forKey: phraseKey)
          showPhrases()
      }

      @objc private func editPhrase(_ recognizer: UILongPressGestureRecognizer) {
          guard recognizer.state == .began,
                let button = recognizer.view as? UIButton,
                let phrase = button.currentTitle,
                phrases.contains(phrase) else { return }
          promptPhrase(phrase)
      }

      private func promptPhrase(_ original: String?) {
          let alert = UIAlertController(title: original == nil ? "定型文を登録" : "定型文を編集",
                                        message: "文章を入力してください", preferredStyle: .alert)
          alert.addTextField { field in
              field.text = original
              field.placeholder = "定型文"
          }
          alert.addAction(UIAlertAction(title: "キャンセル", style: .cancel))
          if let original {
              alert.addAction(UIAlertAction(title: "削除", style: .destructive) { [weak self] _ in
                  guard let self else { return }
                  self.phrases.removeAll { $0 == original }
                  self.savePhrases()
              })
          }
          alert.addAction(UIAlertAction(title: "保存", style: .default) { [weak self, weak alert] _ in
              guard let self,
                    let value = alert?.textFields?.first?.text?.trimmingCharacters(in: .whitespacesAndNewlines),
                    !value.isEmpty else { return }
              if let original, let index = self.phrases.firstIndex(of: original) {
                  self.phrases[index] = value
              } else {
                  self.phrases.append(value)
              }
              self.savePhrases()
          })
          present(alert, animated: true)
      }

}
