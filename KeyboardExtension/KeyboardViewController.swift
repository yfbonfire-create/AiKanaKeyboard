import UIKit

final class KeyboardViewController: UIInputViewController, UIGestureRecognizerDelegate {

      private enum Mode {
                case japanese, english, symbols
      }

      private var mode: Mode = .japanese
      private var englishUppercase = false
      private let keyboardStack = UIStackView()
      private let candidateLabel = UILabel()
      private var composingText = ""
      private var hasActiveMarkedText = false
      private var candidateIndex = 0
      private var cachedReading = ""
      private var cachedNormal: [String] = []
      private var cachedSynonyms: [String] = []
      private var cachedParaphrases: [String] = []
      private var cachedCorrections: [String] = []
      private var cachedAll: [String] = []
      private let learningKey = "AiKana.conversionLearning.v1"
      private var learnedCounts: [String: [String: Int]] = [:]
      private let bundledDictionary = AiKanaLexicon.load()
      private lazy var completionIndex: [String: [String]] = {
          let readings = Set(conversionDictionary.keys).union(bundledDictionary.keys).sorted()
          var index: [String: [String]] = [:]
          for reading in readings {
              let chars = Array(reading)
              guard chars.count > 1 else { continue }
              // The Mozc dictionary is large. Index only short prefixes to keep
              // memory and first-keystroke latency reasonable on an iPhone.
              for length in 1..<min(chars.count, 4) {
                  let prefix = String(chars.prefix(length))
                  if (index[prefix]?.count ?? 0) < 24 {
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
      // Offline synonym suggestions are displayed alongside Japanese conversions.
      private let paraphraseDictionary: [String: [String]] = [
          "すごい": ["素晴らしい", "見事", "卓越した", "驚異的"],
          "凄い": ["素晴らしい", "見事", "驚異的"],
          "素晴らしい": ["見事", "優秀", "卓越した"],
          "ありがとう": ["感謝します", "ありがとうございます", "助かります"],
          "感謝": ["お礼", "謝意", "ありがたい気持ち"],
          "よろしく": ["よろしくお願いします", "どうぞよろしく"],
          "だいじょうぶ": ["問題ありません", "差し支えありません", "支障ありません"],
          "大丈夫": ["問題ありません", "差し支えありません", "平気"],
          "たのしい": ["愉快", "面白い", "わくわくする"],
          "楽しい": ["愉快", "面白い", "心躍る"],
          "うれしい": ["喜ばしい", "幸せ", "ありがたい"],
          "嬉しい": ["喜ばしい", "幸せ", "ありがたい"],
          "ひつよう": ["不可欠", "必須", "欠かせない"],
          "必要": ["不可欠", "必須", "欠かせない"],
          "じゅうよう": ["大切", "肝心", "不可欠"],
          "重要": ["大切", "肝心", "重大"],
          "かくにん": ["チェック", "点検", "照合"],
          "確認": ["チェック", "点検", "照合"],
          "へんこう": ["修正", "切り替え", "変更する"],
          "変更": ["修正", "切り替え", "改定"],
          "はやい": ["迅速", "素早い", "スピーディー"],
          "早い": ["迅速", "素早い", "スピーディー"],
          "おそい": ["ゆっくり", "遅延", "時間がかかる"],
          "べんり": ["使いやすい", "実用的", "手軽"],
          "便利": ["使いやすい", "実用的", "手軽"],
          "あんぜん": ["安心", "危険が少ない", "堅実"],
          "安全": ["安心", "危険が少ない", "堅実"],
          "もんだい": ["課題", "難点", "懸念"],
          "問題": ["課題", "難点", "懸念"],
          "かいけつ": ["解消", "対処", "改善"],
          "解決": ["解消", "対処", "改善"],
          "せつめい": ["解説", "案内", "紹介"],
          "説明": ["解説", "案内", "紹介"],
          "ほうほう": ["手段", "やり方", "手法"],
          "方法": ["手段", "やり方", "手法"],
          "はじめる": ["開始する", "着手する", "取りかかる"],
          "おわる": ["終了する", "完了する", "締めくくる"],
          "きれい": ["美しい", "清潔", "整った"],
          "おおきい": ["巨大", "大規模", "広大"],
          "ちいさい": ["小型", "コンパクト", "わずか"],
          "かんたん": ["容易", "手軽", "シンプル"],
          "簡単": ["容易", "手軽", "シンプル"],
          "むずかしい": ["困難", "複雑", "難解"],
          "難しい": ["困難", "複雑", "難解"],
          "おねがい": ["依頼", "要望", "お願い申し上げます"],
          "れんらく": ["通知", "お知らせ", "ご案内"],
          "連絡": ["通知", "お知らせ", "ご案内"],
          "しごと": ["業務", "作業", "職務"],
          "仕事": ["業務", "作業", "職務"],
          "かいぎ": ["打ち合わせ", "会合", "ミーティング"],
          "会議": ["打ち合わせ", "会合", "ミーティング"],
          "よてい": ["計画", "スケジュール", "見込み"],
          "予定": ["計画", "スケジュール", "見込み"]
      ]
      private let candidateShelf = AiKanaCandidateShelf()
      private var candidateShelfHeight: NSLayoutConstraint?
      private var keyboardHeight: NSLayoutConstraint?
      private var keyboardTop: NSLayoutConstraint?
      private var keyboardIsCollapsed = false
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
      private var utilityCandidates: [String] = []
      private let phraseKey = "AiKana.savedPhrases.v1"
      private var phrases: [String] = []
      private let defaultPhrases = ["お世話になっております。", "よろしくお願いいたします。", "後ほどご連絡いたします。"]
      private let flickThreshold: CGFloat = 17
      private var backspaceRepeatTimer: Timer?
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
      }

      private func deleteOneCharacter(refreshLayout: Bool = true) {
          if !composingText.isEmpty {
              composingText.removeLast()
              candidateIndex = 0
              updateMarkedComposition()
              refreshCandidates()
              if refreshLayout && mode == .japanese { showKeyboard() }
          } else {
              textDocumentProxy.deleteBackward()
          }
      }

      @objc private func repeatBackspace(_ recognizer: UILongPressGestureRecognizer) {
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
          view.backgroundColor = UIColor(red: 0.09, green: 0.10, blue: 0.13, alpha: 1)
          keyboardStack.axis = .vertical
          keyboardStack.spacing = 3
          keyboardStack.distribution = .fillEqually
          keyboardStack.translatesAutoresizingMaskIntoConstraints = false
          candidateShelf.translatesAutoresizingMaskIntoConstraints = false
          view.addSubview(candidateShelf)
          view.addSubview(keyboardStack)
          candidateLabel.backgroundColor = UIColor(red: 0.13, green: 0.22, blue: 0.34, alpha: 0.98)
          candidateLabel.textAlignment = .center
          candidateLabel.textColor = .white
          candidateLabel.font = .systemFont(ofSize: 12, weight: .medium)
          candidateLabel.layer.cornerRadius = 7
          candidateLabel.clipsToBounds = true
          candidateLabel.numberOfLines = 2
          candidateLabel.translatesAutoresizingMaskIntoConstraints = false
          view.addSubview(candidateLabel)
          NSLayoutConstraint.activate([
              candidateLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 8),
              candidateLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -8),
              candidateLabel.topAnchor.constraint(equalTo: view.topAnchor, constant: 8),
              candidateLabel.heightAnchor.constraint(equalToConstant: 35)
          ])
          let shelfHeight = candidateShelf.heightAnchor.constraint(equalToConstant: candidateShelf.preferredHeight)
          let keysTop = keyboardStack.topAnchor.constraint(equalTo: candidateShelf.bottomAnchor, constant: 3)
          keyboardTop = keysTop
          candidateShelfHeight = shelfHeight
          let height = view.heightAnchor.constraint(equalToConstant: candidateShelf.preferredHeight + 206)
          keyboardHeight = height
          NSLayoutConstraint.activate([
              height,
              shelfHeight,
              candidateShelf.leadingAnchor.constraint(equalTo: view.leadingAnchor),
              candidateShelf.trailingAnchor.constraint(equalTo: view.trailingAnchor),
              candidateShelf.topAnchor.constraint(equalTo: view.topAnchor, constant: 2),
              keyboardStack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 3),
              keyboardStack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -3),
              keysTop,
              keyboardStack.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -3)
          ])
          candidateShelf.onSelect = { [weak self] text in
              self?.commitCandidateText(text)
          }
          candidateShelf.onHeightChange = { [weak self] in
              self?.updateKeyboardHeight()
          }
          let down = UISwipeGestureRecognizer(target: self, action: #selector(collapseWithSwipe))
          down.direction = .down
          down.cancelsTouchesInView = false
          down.delegate = self
          candidateShelf.addGestureRecognizer(down)
          candidateLabel.isHidden = true
          loadPhrases()
          learnedCounts = UserDefaults.standard.dictionary(forKey: learningKey) as? [String: [String: Int]] ?? [:]
          refreshCandidates()
          showKeyboard()
      }

      func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                             shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
          return true
      }

      @objc private func collapseWithSwipe() {
          guard !candidateShelf.hidesKeys else { return }
          candidateShelf.setCollapsed(true)
      }

      private func updateKeyboardHeight() {
          let hidesKeys = candidateShelf.hidesKeys
          let reopened = keyboardIsCollapsed && !hidesKeys
          if hidesKeys { stopBackspaceRepeat() }
          keyboardIsCollapsed = hidesKeys
          keyboardStack.isHidden = hidesKeys
          keyboardTop?.isActive = !hidesKeys
          candidateShelfHeight?.constant = candidateShelf.preferredHeight
          keyboardHeight?.constant = candidateShelf.preferredHeight + (hidesKeys ? 4 : 206)
          if hidesKeys { candidateLabel.isHidden = true }
          if reopened {
              utilityCandidates = []
              showKeyboard()
              refreshCandidates()
          }
          view.setNeedsLayout()
      }

      private func showKeyboard() {
          stopBackspaceRepeat()
          keyboardStack.arrangedSubviews.forEach {
              keyboardStack.removeArrangedSubview($0)
              $0.removeFromSuperview()
          }
          if mode == .japanese {
              // Four compact rows. The right action key occupies two rows.
              keyboardStack.distribution = .fill
              let cursorBar = UIStackView()
              cursorBar.axis = .horizontal
              cursorBar.spacing = 5
              let leftCursor = makeKey("←")
              let rightCursor = makeKey("→")
              cursorBar.addArrangedSubview(leftCursor)
              cursorBar.addArrangedSubview(rightCursor)
              cursorBar.addArrangedSubview(UIView())
              leftCursor.widthAnchor.constraint(equalToConstant: 54).isActive = true
              rightCursor.widthAnchor.constraint(equalToConstant: 54).isActive = true
              cursorBar.heightAnchor.constraint(equalToConstant: 25).isActive = true
              keyboardStack.addArrangedSubview(cursorBar)
              let first = makeKeyRow(["⚙", "あ", "か", "さ", "⌫"])
              let second = makeKeyRow(["123", "た", "な", "は", "空白"])
              keyboardStack.addArrangedSubview(first)
              keyboardStack.addArrangedSubview(second)
              let lower = UIStackView()
              lower.axis = .horizontal
              lower.spacing = 3
              lower.distribution = .fill
              let left = UIStackView()
              left.axis = .vertical
              left.distribution = .fillEqually
              left.spacing = 3
              left.addArrangedSubview(makeKeyRow(["ABC", "ま", "や", "ら"]))
              left.addArrangedSubview(makeKeyRow(["定型文", "゛小", "わ", "、。"]))
              let confirm = makeKey(composingText.isEmpty ? "改行" : "確定")
              confirm.titleLabel?.font = .systemFont(ofSize: 20, weight: .semibold)
              lower.addArrangedSubview(left)
              lower.addArrangedSubview(confirm)
              keyboardStack.addArrangedSubview(lower)
              NSLayoutConstraint.activate([
                  first.heightAnchor.constraint(equalTo: second.heightAnchor),
                  lower.heightAnchor.constraint(equalTo: first.heightAnchor, multiplier: 2, constant: 3),
                  confirm.widthAnchor.constraint(equalTo: first.arrangedSubviews[4].widthAnchor)
              ])
          } else {
              keyboardStack.distribution = .fillEqually
              switch mode {
              case .english:
                  addRow(Array("1234567890").map(String.init))
                  addRow(Array(englishUppercase ? "QWERTYUIOP" : "qwertyuiop").map(String.init))
                  addRow(Array(englishUppercase ? "ASDFGHJKL" : "asdfghjkl").map(String.init))
                  addRow(Array(englishUppercase ? "ZXCVBNM" : "zxcvbnm").map(String.init))
                  addRow(["あA", "⇧", "space", "⌫", "return"])
              case .symbols:
                  addRow(Array("1234567890").map(String.init))
                  addRow(["@", "#", "¥", "&", "-", "+", "(", ")"])
                  addRow(["*", "\"", ":", ";", "!", "?"])
                  addRow(["あA", "ABC", "space", "⌫", "return"])
              case .japanese: break
              }
          }
      }

      private func makeKey(_ key: String) -> AiKanaFlickButton {
          let button = AiKanaFlickButton(type: .system)
          button.setTitle(key, for: .normal)
          button.titleLabel?.font = .systemFont(ofSize: key.count > 3 ? 13 : 21)
          button.setTitleColor(.white, for: .normal)
          button.backgroundColor = (key == "確定" || key == "改行")
              ? UIColor.systemBlue
              : UIColor(red: 0.15, green: 0.17, blue: 0.21, alpha: 1)
          button.layer.cornerRadius = 6
          if mode == .japanese {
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
          if mode == .japanese && (kana[key] != nil || key == "、。" || key == "⚙" || key == "゛小") {
              button.onFlick = { [weak self, weak button] phase, translation in
                  guard let self, let button else { return }
                  self.processFlick(for: button, phase: phase, translation: translation)
              }
          } else {
              button.addTarget(self, action: #selector(keyPressed(_:)), for: .touchUpInside)
          }
          if key == "⌫" {
              let hold = UILongPressGestureRecognizer(target: self, action: #selector(repeatBackspace(_:)))
              hold.minimumPressDuration = 0.38
              hold.cancelsTouchesInView = true
              button.addGestureRecognizer(hold)
          }
          if phrases.contains(key) {
              let hold = UILongPressGestureRecognizer(target: self, action: #selector(editPhrase(_:)))
              button.addGestureRecognizer(hold)
          }
          return button
      }

      private func makeKeyRow(_ keys: [String]) -> UIStackView {
          let row = UIStackView()
          row.axis = .horizontal
          row.spacing = 3
          row.distribution = .fillEqually
          for key in keys {
              row.addArrangedSubview(makeKey(key))
          }
          return row
      }

      private func addRow(_ keys: [String]) {
          keyboardStack.addArrangedSubview(makeKeyRow(keys))
      }


      private var flickPreview: UIView?
      private var flickPreviewLabels: [UILabel] = []
      private var flickStartPoint: CGPoint = .zero

      // Draw a compact five-choice overlay in the same coordinate system as
      // the keyboard. The popup never intercepts the original pan gesture.
      private func showFlickPreview(for button: UIButton, options: [String], selected: Int) {
          guard options.count == 5 else { return }
          let popup: UIView
          if let existing = flickPreview {
              popup = existing
          } else {
              let created = UIView()
              created.backgroundColor = UIColor(red: 0.09, green: 0.11, blue: 0.15, alpha: 0.95)
              created.layer.cornerRadius = 13
              created.layer.borderWidth = 1
              created.layer.borderColor = UIColor(white: 0.6, alpha: 0.45).cgColor
              created.layer.shadowColor = UIColor.black.cgColor
              created.layer.shadowOpacity = 0.35
              created.layer.shadowRadius = 7
              created.isUserInteractionEnabled = false
              view.addSubview(created)
              flickPreview = created
              flickPreviewLabels = (0..<5).map { _ in
                  let label = UILabel()
                  label.textAlignment = .center
                  label.textColor = .white
                  label.font = .systemFont(ofSize: 22, weight: .semibold)
                  label.backgroundColor = UIColor(white: 0.25, alpha: 0.95)
                  label.layer.cornerRadius = 8
                  label.clipsToBounds = true
                  created.addSubview(label)
                  return label
              }
              popup = created
          }

          let keyFrame = button.convert(button.bounds, to: view)
          let cell: CGFloat = 43
          let gap: CGFloat = 3
          let step = cell + gap
          let width = step * 3 + gap
          let height = width
          let desiredX = keyFrame.midX - width / 2
          let desiredY = keyFrame.midY - height / 2
          popup.frame = CGRect(
              x: max(2, min(desiredX, max(2, view.bounds.width - width - 2))),
              y: max(2, min(desiredY, max(2, view.bounds.height - height - 2))),
              width: width,
              height: height
          )
          // Index mapping: center=0, left=1, up=2, right=3, down=4.
          let positions: [CGPoint] = [
              CGPoint(x: step, y: step),
              CGPoint(x: 0, y: step),
              CGPoint(x: step, y: 0),
              CGPoint(x: step * 2, y: step),
              CGPoint(x: step, y: step * 2)
          ]
          for index in 0..<5 {
              let label = flickPreviewLabels[index]
              label.frame = CGRect(origin: positions[index], size: CGSize(width: cell, height: cell))
              label.text = options[index]
              label.backgroundColor = index == selected
                  ? UIColor.systemBlue
                  : UIColor(white: 0.25, alpha: 0.95)
              label.layer.borderWidth = index == selected ? 2 : 0
              label.layer.borderColor = UIColor.white.cgColor
          }
          view.bringSubviewToFront(popup)
      }

      private func hideFlickPreview() {
          flickPreview?.removeFromSuperview()
          flickPreview = nil
          flickPreviewLabels = []
      }

      private func addDirectionalHints(to button: UIButton, options: [String]) {
          guard options.count == 5 else { return }
          for (index, word) in [(1, options[1]), (2, options[2]),
                                (3, options[3]), (4, options[4])] {
              let label = UILabel()
              label.font = .systemFont(ofSize: 9, weight: .regular)
              label.textColor = UIColor(white: 0.70, alpha: 1)
              label.textAlignment = .center
              label.text = word
              label.tag = 7182
              label.isUserInteractionEnabled = false
              label.translatesAutoresizingMaskIntoConstraints = false
              button.addSubview(label)
              label.heightAnchor.constraint(equalToConstant: 12).isActive = true
              switch index {
              case 1:
                  label.leadingAnchor.constraint(equalTo: button.leadingAnchor, constant: 2).isActive = true
                  label.centerYAnchor.constraint(equalTo: button.centerYAnchor).isActive = true
              case 2:
                  label.centerXAnchor.constraint(equalTo: button.centerXAnchor).isActive = true
                  label.topAnchor.constraint(equalTo: button.topAnchor, constant: 1).isActive = true
              case 3:
                  label.trailingAnchor.constraint(equalTo: button.trailingAnchor, constant: -2).isActive = true
                  label.centerYAnchor.constraint(equalTo: button.centerYAnchor).isActive = true
              default:
                  label.centerXAnchor.constraint(equalTo: button.centerXAnchor).isActive = true
                  label.bottomAnchor.constraint(equalTo: button.bottomAnchor, constant: -1).isActive = true
              }
          }
      }

      private func processFlick(for button: UIButton,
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

      private func handleGearGesture(_ direction: Int) {
          switch direction {
          case 1: showDateTimeChoices()
          case 2:
              commitComposition()
              if let contents = UIPasteboard.general.string {
                  textDocumentProxy.insertText(contents)
              }
          case 3: showPhrases()
          default: showUtilityMenu()
          }
      }

      private func showUtilityMenu() {
          stopBackspaceRepeat()
          keyboardStack.arrangedSubviews.forEach {
              keyboardStack.removeArrangedSubview($0)
              $0.removeFromSuperview()
          }
          keyboardStack.distribution = .fillEqually
          addRow(["戻る", "定型文", "日時", "🌐"])
          addRow(["クリップボード", "診断", "ABC", "123"])
      }

      private func showDateTimeChoices() {
          commitComposition()
          let date = Date()
          let locale = Locale(identifier: "ja_JP")
          let templates = [
              "yyyy年M月d日(E)", "yyyy/MM/dd", "yyyy-MM-dd", "M月d日(E)",
              "yyyy年M月d日", "yyyy/MM/dd HH:mm", "yyyy-MM-dd HH:mm",
              "HH:mm", "H時mm分", "yyyy年M月", "M/d(E) HH:mm",
              "EEEE", "yyyyMMdd", "HH:mm:ss"
          ]
          utilityCandidates = templates.map { pattern in
              let formatter = DateFormatter()
              formatter.locale = locale
              formatter.dateFormat = pattern
              return formatter.string(from: date)
          }
          refreshCandidates()
          candidateShelf.setUtilityGrid(true)
      }

      private func transformLastKana() {
          guard let last = composingText.last ?? textDocumentProxy.documentContextBeforeInput?.last,
                let replacement = KanaKeyBehavior.nextVariant(of: String(last), voiced: voiced, semiVoiced: semiVoiced, small: small) else { return }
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
      }

      private func insertPunctuation(_ punctuation: String) {
          commitComposition()
          textDocumentProxy.insertText(punctuation)
      }

      @objc private func keyPressed(_ sender: UIButton) {
                guard let key = sender.currentTitle else { return }

                switch key {
                          case "⇧":
                              englishUppercase.toggle()
                              showKeyboard()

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

                          case "←":
                              commitComposition()
                              textDocumentProxy.adjustTextPosition(byCharacterOffset: -1)

                          case "→":
                              commitComposition()
                              textDocumentProxy.adjustTextPosition(byCharacterOffset: 1)

                          case "⌫":
                              deleteOneCharacter()

                          case "空白", "space":
                              if mode == .japanese && !composingText.isEmpty {
                                  let options = candidates()
                                  candidateIndex = (candidateIndex + 1) % options.count
                                  refreshCandidates()
                              } else { textDocumentProxy.insertText(" ") }

                          case "確定":
                              commitComposition()

                          case "改行", "return":
                              commitComposition()
                              textDocumentProxy.insertText("\n")

                          case "定型文":
                              commitComposition()
                              showPhrases()

                          case "戻る":
                              showKeyboard()

                          case "⚙":
                              handleGearGesture(0)

                          case "日時":
                              showDateTimeChoices()
                          
                          case "診断":
                              let normal = composingText.isEmpty ? 0 : normalCandidates(for: composingText).count
                              let synonyms = composingText.isEmpty ? 0 :
                                  synonymCandidates(for: composingText, normal: normalCandidates(for: composingText)).count
                              showKeyboardNotice("2.8 | 辞書\(bundledDictionary.count)語 | 変換\(normal) | 類語\(synonyms)")
                              showKeyboard()

                          case "＋登録":
                              promptPhrase(nil)

                          case "同期":
                              syncPhrasesFromClipboard()

                          case "クリップボード":
                              commitComposition()
                              if let copied = UIPasteboard.general.string, !copied.isEmpty {
                                  textDocumentProxy.insertText(copied)
                              }

                          case "🌐":
                              commitComposition()
                              advanceToNextInputMode()

                          case "、。":
                              insertPunctuation("、")

                          case "゛小", "小", "゛", "゜":
                              transformLastKana()

                          case "😊":
                              commitComposition()
                              textDocumentProxy.insertText("😊")

                          default:
                              if mode == .japanese && kana[key] != nil { appendKana(key) }
                              else { commitComposition(); textDocumentProxy.insertText(key) }
                }
      }


      // Mirror in-progress kana at the host text cursor. UITextDocumentProxy
      // ranges use UTF-16 offsets, so calculate the caret with NSString.length.
      private func updateMarkedComposition() {
          if composingText.isEmpty {
              if hasActiveMarkedText {
                  textDocumentProxy.setMarkedText("", selectedRange: NSRange(location: 0, length: 0))
                  textDocumentProxy.unmarkText()
                  hasActiveMarkedText = false
              }
              return
          }
          let length = (composingText as NSString).length
          textDocumentProxy.setMarkedText(composingText, selectedRange: NSRange(location: length, length: 0))
          hasActiveMarkedText = true
      }

      private func commitMarkedComposition(_ value: String) {
          if hasActiveMarkedText {
              let length = (value as NSString).length
              textDocumentProxy.setMarkedText(value, selectedRange: NSRange(location: length, length: 0))
              textDocumentProxy.unmarkText()
              hasActiveMarkedText = false
          } else if !value.isEmpty {
              textDocumentProxy.insertText(value)
          }
      }

      private func appendKana(_ value: String) {
          utilityCandidates = []
          composingText += value
          candidateIndex = 0
          updateMarkedComposition()
          refreshCandidates()
          if mode == .japanese { showKeyboard() }
      }

      // Exact-match conversion and offline synonyms share a candidate bar.
      private func normalCandidates(for reading: String) -> [String] {
          guard !reading.isEmpty else { return [] }
          var values = bundledDictionary[reading] ?? []
          for word in conversionDictionary[reading] ?? [] where !values.contains(word) {
              values.append(word)
          }
          for segmented in MozcDictionarySegmenter.convert(
              reading, dictionary: bundledDictionary, fallback: conversionDictionary
          ) where !values.contains(segmented) {
              values.append(segmented)
          }
          if !values.contains(reading) { values.append(reading) }
          let katakana = reading.applyingTransform(.hiraganaToKatakana, reverse: false) ?? reading
          if katakana != reading && !values.contains(katakana) { values.append(katakana) }
          if reading.count >= 2 {
              for completion in (completionIndex[reading] ?? []).prefix(18) {
                  let suggestions = bundledDictionary[completion] ?? conversionDictionary[completion] ?? []
                  for word in suggestions.prefix(2) where !values.contains(word) {
                      values.append(word)
                  }
              }
          }
          return values
      }

      private func paraphraseCandidates(for reading: String, normal: [String]) -> [String] {
          guard !reading.isEmpty else { return [] }
          var seen = Set(normal + [reading])
          var values: [String] = []
          for source in [reading] + normal {
              for word in paraphraseDictionary[source] ?? [] where seen.insert(word).inserted {
                  values.append(word)
                  if values.count == 100 { return values }
              }
          }
          values += AiKanaRelatedDictionary.paraphrases(sources: [reading] + normal,
                                                        excluding: seen, limit: 100 - values.count)
          return values
      }

      private func synonymCandidates(for reading: String, normal: [String]) -> [String] {
          let sources = [reading] + normal
          let excluded = Set(normal + [reading])
          let curated = AiKanaOfflineSynonyms.candidates(for: sources, excluding: excluded)
          let expanded = AiKanaRelatedDictionary.synonyms(sources: sources,
              excluding: excluded.union(curated), limit: 100 - curated.count)
          return curated + expanded
      }

      private func includingProperNames(_ candidates: [String], reading: String) -> [String] {
          guard mode == .japanese else { return candidates }
          var seen = Set(candidates)
          let names = AiKanaRelatedDictionary.properNames(for: reading)
              .filter { seen.insert($0).inserted }
          var result = candidates
          result.insert(contentsOf: names, at: min(2, candidates.count))
          return result
      }

      private func candidates() -> [String] {
          guard !composingText.isEmpty else { return [] }
          if cachedReading == composingText { return cachedAll }
          let base = normalCandidates(for: composingText)
          let normal = includingProperNames(base, reading: composingText)
          let paraphrases = mode == .japanese ? paraphraseCandidates(for: composingText, normal: base) : []
          let synonyms = mode == .japanese ? synonymCandidates(for: composingText, normal: base) : []
          cachedParaphrases = paraphrases
          cachedCorrections = mode == .japanese
              ? AiKanaRelatedDictionary.corrections(for: composingText, excluding: Set(normal)) : []
          let scores = learnedCounts[composingText] ?? [:]
          let positions = Dictionary(uniqueKeysWithValues: normal.enumerated().map { ($0.element, $0.offset) })
          let sortedNormal = normal.sorted {
              let a = scores[$0] ?? 0
              let b = scores[$1] ?? 0
              return a == b ? (positions[$0] ?? 0) < (positions[$1] ?? 0) : a > b
          }
          cachedReading = composingText
          cachedNormal = sortedNormal
          cachedSynonyms = synonyms
          let conversions = Set(sortedNormal)
          cachedAll = sortedNormal + (paraphrases + synonyms).filter { !conversions.contains($0) }
          let displayed = Set(cachedAll)
          cachedAll += cachedCorrections.filter { !displayed.contains($0) }
          return cachedAll
      }

      private func refreshCandidates() {
          if !utilityCandidates.isEmpty {
              candidateShelf.setRelatedContext(reading: "", paraphrases: [])
              candidateShelf.update(normal: utilityCandidates, synonyms: [], selected: nil)
              return
          }
          guard !composingText.isEmpty else {
              candidateShelf.setRelatedContext(reading: "", paraphrases: [])
              candidateShelf.update(normal: [], synonyms: [], selected: nil)
              return
          }
          let all = candidates()
          let selected = all.indices.contains(candidateIndex) ? all[candidateIndex] : nil
          candidateShelf.setRelatedContext(reading: composingText, paraphrases: cachedParaphrases,
                                           corrections: cachedCorrections)
          candidateShelf.update(normal: cachedNormal, synonyms: cachedSynonyms, selected: selected)
      }

      private func commitCandidateText(_ selected: String) {
          if utilityCandidates.contains(selected) {
              textDocumentProxy.insertText(selected)
              utilityCandidates = []
              candidateShelf.setCollapsed(false)
              refreshCandidates()
              return
          }
          guard !composingText.isEmpty, candidates().contains(selected) else { return }
          rememberConversion(selected)
          commitMarkedComposition(selected)
          composingText = ""
          candidateIndex = 0
          refreshCandidates()
          if !keyboardIsCollapsed && mode == .japanese { showKeyboard() }
      }

      private func commitComposition() {
          guard !composingText.isEmpty else { return }
          let options = candidates()
          if options.indices.contains(candidateIndex) {
              let selected = options[candidateIndex]
              rememberConversion(selected)
              commitMarkedComposition(selected)
          } else {
              commitMarkedComposition(composingText)
          }
          composingText = ""
          candidateIndex = 0
          refreshCandidates()
          if mode == .japanese { showKeyboard() }
      }

      private func rememberConversion(_ candidate: String) {
          guard !composingText.isEmpty else { return }
          var counts = learnedCounts[composingText] ?? [:]
          counts[candidate] = min((counts[candidate] ?? 0) + 1, 10000)
          learnedCounts[composingText] = counts
          UserDefaults.standard.set(learnedCounts, forKey: learningKey)
          cachedReading = ""
      }

      private func showPhrases() {
          stopBackspaceRepeat()
          keyboardStack.arrangedSubviews.forEach {
              keyboardStack.removeArrangedSubview($0)
              $0.removeFromSuperview()
          }
          keyboardStack.distribution = .fill
          let actions = UIStackView()
          actions.axis = .horizontal
          actions.distribution = .fillEqually
          actions.spacing = 3
          for label in ["戻る", "同期", "クリップボード", "＋登録"] {
              let button = UIButton(type: .system)
              button.setTitle(label, for: .normal)
              button.setTitleColor(.white, for: .normal)
              button.backgroundColor = UIColor(white: 0.23, alpha: 1)
              button.titleLabel?.font = .systemFont(ofSize: 12)
              button.addTarget(self, action: #selector(keyPressed(_:)), for: .touchUpInside)
              actions.addArrangedSubview(button)
          }
          actions.heightAnchor.constraint(equalToConstant: 38).isActive = true
          keyboardStack.addArrangedSubview(actions)

          let scroll = UIScrollView()
          scroll.showsVerticalScrollIndicator = true
          let grid = UIStackView()
          grid.axis = .vertical
          grid.spacing = 4
          grid.translatesAutoresizingMaskIntoConstraints = false
          scroll.addSubview(grid)
          NSLayoutConstraint.activate([
              grid.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor),
              grid.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor),
              grid.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor),
              grid.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor),
              grid.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor)
          ])
          for offset in stride(from: 0, to: phrases.count, by: 2) {
              let row = UIStackView()
              row.axis = .horizontal
              row.spacing = 4
              row.distribution = .fillEqually
              for index in offset..<min(offset + 2, phrases.count) {
                  let button = UIButton(type: .system)
                  button.setTitle(phrases[index], for: .normal)
                  button.titleLabel?.font = .systemFont(ofSize: 13)
                  button.titleLabel?.lineBreakMode = .byTruncatingTail
                  button.setTitleColor(.white, for: .normal)
                  button.backgroundColor = UIColor(white: 0.23, alpha: 1)
                  button.layer.cornerRadius = 7
                  button.addTarget(self, action: #selector(keyPressed(_:)), for: .touchUpInside)
                  button.addGestureRecognizer(UILongPressGestureRecognizer(
                      target: self, action: #selector(editPhrase(_:))))
                  row.addArrangedSubview(button)
              }
              if offset + 1 >= phrases.count { row.addArrangedSubview(UIView()) }
              row.heightAnchor.constraint(equalToConstant: 44).isActive = true
              grid.addArrangedSubview(row)
          }
          keyboardStack.addArrangedSubview(scroll)
      }


      private var settingsPanel: UIView?
      private var settingsValue = ""
      private var settingsReading = ""
      private var settingsUppercase = false
      private var settingsSmallKana = false
      private var settingsLabel: UILabel?
      private var settingsKeys: UIStackView?
      private var settingsCandidates: UIStackView?
      private var settingsMode = 0
      private var settingsSave: ((String) -> Void)?
      private var settingsDelete: (() -> Void)?
      private func dismissSettingsPanel() {
          settingsPanel?.removeFromSuperview()
          settingsPanel = nil
          settingsLabel = nil
          settingsKeys = nil
          settingsCandidates = nil
          settingsSave = nil
          settingsDelete = nil
          settingsReading = ""
      }
      private func settingsOptions() -> [String] {
          guard !settingsReading.isEmpty else { return [] }
          var values = bundledDictionary[settingsReading] ?? []
          for candidate in conversionDictionary[settingsReading] ?? [] where !values.contains(candidate) {
              values.append(candidate)
          }
          for segmented in MozcDictionarySegmenter.convert(
              settingsReading, dictionary: bundledDictionary, fallback: conversionDictionary
          ) where !values.contains(segmented) {
              values.append(segmented)
          }
          if !values.contains(settingsReading) { values.append(settingsReading) }
          let katakana = settingsReading.applyingTransform(.hiraganaToKatakana, reverse: false) ?? settingsReading
          if katakana != settingsReading && !values.contains(katakana) { values.append(katakana) }
          return Array(values.prefix(12))
      }
      private func refreshSettingsPanel() {
          let raw = settingsValue + settingsReading
          settingsLabel?.text = raw
          guard let bar = settingsCandidates else { return }
          bar.arrangedSubviews.forEach { bar.removeArrangedSubview($0); $0.removeFromSuperview() }
          for value in settingsOptions().prefix(5) {
                  let button = UIButton(type: .system)
                  button.setTitle(value, for: .normal)
                  button.titleLabel?.font = .systemFont(ofSize: 13)
                  button.setTitleColor(.white, for: .normal)
                  button.addAction(UIAction { [weak self] _ in
                      guard let self else { return }
                      self.settingsValue += value
                      self.settingsReading = ""
                      self.refreshSettingsPanel()
                  }, for: .touchUpInside)
                  bar.addArrangedSubview(button)
              }
      }
      private func commitSettingsReading() {
          guard !settingsReading.isEmpty else { return }
          settingsValue += settingsReading
          settingsReading = ""
      }
      private func settingsTap(_ key: String) {
          switch key {
          case "⌫":
              if !settingsReading.isEmpty { settingsReading.removeLast() }
              else if !settingsValue.isEmpty { settingsValue.removeLast() }
          case "空白":
              if !settingsReading.isEmpty {
                  settingsValue += settingsOptions().first ?? settingsReading
                  settingsReading = ""
              } else { settingsValue += " " }
          case "確定": commitSettingsReading()
          case "貼付": commitSettingsReading(); settingsValue += UIPasteboard.general.string ?? ""
          case "かな": commitSettingsReading(); settingsMode = 0
          case "ABC": commitSettingsReading(); settingsMode = 1
          case "123": commitSettingsReading(); settingsMode = 2
          case "⇧": settingsUppercase.toggle()
          case "小": settingsSmallKana.toggle()
          case "゛":
              if let last = settingsReading.last {
                  let value = String(last)
                  let transformed = voiced[value] ?? semiVoiced[value] ?? small[value]
                  if let transformed { settingsReading.removeLast(); settingsReading += transformed }
              }
          case "保存":
              commitSettingsReading()
              settingsSave?(settingsValue)
              dismissSettingsPanel()
              return
          case "戻る": dismissSettingsPanel(); return
          case "削除": settingsDelete?(); dismissSettingsPanel(); return
          default:
              if settingsMode == 0 {
                  settingsReading += (settingsSmallKana ? (small[key] ?? key) : key)
              } else {
                  settingsValue += settingsMode == 1 && settingsUppercase ? key.uppercased() : key
              }
          }
          refreshSettingsPanel()
          if ["かな","ABC","123","⇧","小"].contains(key) { renderSettingsKeys() }
      }
      private func renderSettingsKeys() {
          guard let stack = settingsKeys else { return }
          stack.arrangedSubviews.forEach { stack.removeArrangedSubview($0); $0.removeFromSuperview() }
          let rows: [[String]]
          switch settingsMode {
          case 1:
              rows = [Array("1234567890").map(String.init), Array("qwertyuiop").map(String.init),
                      Array("asdfghjkl").map(String.init), Array("zxcvbnm").map(String.init)]
          case 2:
              rows = [Array("1234567890").map(String.init), ["@","#","$","%","&","-","+","="],
                      [".",",","!","?","_",":","/","*"]]
          default:
              rows = [["あ","い","う","え","お","か","き","く","け","こ"],
                      ["さ","し","す","せ","そ","た","ち","つ","て","と"],
                      ["な","に","ぬ","ね","の","は","ひ","ふ","へ","ほ"],
                      ["ま","み","む","め","も","や","ゆ","よ","ら","り","る","れ","ろ","わ","を","ん"]]
          }
          var controls = ["かな","ABC","123"]
          if settingsMode == 1 { controls.append(settingsUppercase ? "⇧" : "⇧") }
          if settingsMode == 0 { controls += ["小","゛","確定"] }
          controls += ["空白","⌫","貼付","戻る","保存"]
          for keys in rows + [controls] {
              let row = UIStackView()
              row.axis = .horizontal
              row.spacing = 2
              row.distribution = .fillEqually
              for key in keys {
                  let button = UIButton(type: .system)
                  button.setTitle(settingsMode == 1 && settingsUppercase && key.count == 1 && key.rangeOfCharacter(from: .letters) != nil ? key.uppercased() : key, for: .normal)
                  button.titleLabel?.font = .systemFont(ofSize: 12)
                  button.setTitleColor(.white, for: .normal)
                  button.backgroundColor = UIColor(white: 0.32, alpha: 1)
                  button.addAction(UIAction { [weak self] _ in self?.settingsTap(key) }, for: .touchUpInside)
                  row.addArrangedSubview(button)
              }
              stack.addArrangedSubview(row)
          }
          if settingsDelete != nil {
              let button = UIButton(type: .system)
              button.setTitle("定型文を削除", for: .normal)
              button.addAction(UIAction { [weak self] _ in self?.settingsTap("削除") }, for: .touchUpInside)
              stack.addArrangedSubview(button)
          }
      }
      private func openSettingsPanel(title: String, initial: String,
                                     onSave: @escaping (String) -> Void,
                                     onDelete: (() -> Void)? = nil) {
          dismissSettingsPanel()
          settingsValue = initial
          settingsMode = 0
          settingsUppercase = false
          settingsSmallKana = false
          settingsSave = onSave
          settingsDelete = onDelete
          let panel = UIView()
          panel.backgroundColor = UIColor(red: 0.16, green: 0.18, blue: 0.22, alpha: 1)
          panel.translatesAutoresizingMaskIntoConstraints = false
          view.addSubview(panel)
          let heading = UILabel()
          heading.text = title
          heading.textColor = .white
          let display = UILabel()
          display.textColor = .white
          display.backgroundColor = UIColor(white: 0.25, alpha: 1)
          display.numberOfLines = 2
          settingsLabel = display
          let choices = UIStackView()
          choices.axis = .horizontal
          choices.spacing = 3
          settingsCandidates = choices
          let keys = UIStackView()
          keys.axis = .vertical
          keys.distribution = .fillEqually
          keys.spacing = 2
          settingsKeys = keys
          let stack = UIStackView(arrangedSubviews: [heading, display, choices, keys])
          stack.axis = .vertical
          stack.spacing = 4
          stack.translatesAutoresizingMaskIntoConstraints = false
          panel.addSubview(stack)
          NSLayoutConstraint.activate([
              panel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 4),
              panel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -4),
              panel.topAnchor.constraint(equalTo: view.topAnchor, constant: 2),
              panel.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -2),
              stack.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: 4),
              stack.trailingAnchor.constraint(equalTo: panel.trailingAnchor, constant: -4),
              stack.topAnchor.constraint(equalTo: panel.topAnchor, constant: 4),
              stack.bottomAnchor.constraint(equalTo: panel.bottomAnchor, constant: -4),
              heading.heightAnchor.constraint(equalToConstant: 20),
              display.heightAnchor.constraint(equalToConstant: 32),
              choices.heightAnchor.constraint(equalToConstant: 26)
          ])
          settingsPanel = panel
          refreshSettingsPanel()
          renderSettingsKeys()
      }
      private let phraseTransferPrefix = "AIKANA_PHRASES_V1:"

      private func loadPhrases() {
          phrases = UserDefaults.standard.stringArray(forKey: phraseKey) ?? defaultPhrases
      }

      override func viewWillAppear(_ animated: Bool) {
          super.viewWillAppear(animated)
          loadPhrases()
      }

      private func savePhrases() {
          UserDefaults.standard.set(phrases, forKey: phraseKey)
          showPhrases()
      }

      private func showKeyboardNotice(_ text: String) {
          candidateLabel.text = text
          candidateLabel.isHidden = false
          view.bringSubviewToFront(candidateLabel)
          DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { [weak self] in
              guard let self, self.candidateLabel.text == text else { return }
              self.candidateLabel.isHidden = true
          }
      }

      private func syncPhrasesFromClipboard() {
          guard let clipboard = UIPasteboard.general.string,
                clipboard.hasPrefix(phraseTransferPrefix) else {
              showKeyboardNotice("アプリで「キーボードへ反映」を押してください")
              return
          }
          let json = String(clipboard.dropFirst(phraseTransferPrefix.count))
          guard let data = json.data(using: .utf8),
                let imported = try? JSONDecoder().decode([String].self, from: data) else {
              showKeyboardNotice("定型文データを読み取れません")
              return
          }
          phrases = imported.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
          savePhrases()
          showKeyboardNotice("定型文を\(phrases.count)件同期しました")
      }

      @objc private func editPhrase(_ recognizer: UILongPressGestureRecognizer) {
          guard recognizer.state == .began,
                let button = recognizer.view as? UIButton,
                let phrase = button.currentTitle,
                phrases.contains(phrase) else { return }
          promptPhrase(phrase)
      }

      private func promptPhrase(_ original: String?) {
          openSettingsPanel(title: original == nil ? "定型文を登録" : "定型文を編集",
                            initial: original ?? "", onSave: { [weak self] value in
              guard let self else { return }
              let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
              guard !trimmed.isEmpty else { return }
              if let original, let index = self.phrases.firstIndex(of: original) {
                  self.phrases[index] = trimmed
              } else {
                  self.phrases.append(trimmed)
              }
              self.savePhrases()
          }, onDelete: original.map { phrase in
              { [weak self] in
                  self?.phrases.removeAll { $0 == phrase }
                  self?.savePhrases()
              }
          })
      }

}
