#!/usr/bin/env python3
"""Apply after input/interaction patches. Never add a call from typing to fetch."""
from pathlib import Path
import shutil


def once(text, old, new, name):
    if text.count(old) != 1:
        raise RuntimeError(f'{name}: expected one anchor, found {text.count(old)}')
    return text.replace(old, new, 1)


def apply(root: Path):
    folder = Path(__file__).resolve().parent
    controller = root / 'KeyboardExtension/KeyboardViewController.swift'
    text = controller.read_text()
    members = (folder/'controller-members.txt').read_text()
    members = members.replace('''          clearGoogleCandidates()
          synchronizeGoogleContext()
      }

      @objc private func requestGoogleCandidates()''', '''          clearGoogleCandidates()
          refreshCandidates()
      }

      @objc private func requestGoogleCandidates()''')
    text = once(text, '      private var candidateIndex = 0',
                members + '\n      private var candidateIndex = 0', 'manual-only lookup members')
    text = once(text, '''          candidateShelf.onSelect = { [weak self] text in''', '''          candidateShelf.onRequestNetwork = { [weak self] in self?.requestGoogleCandidates() }
          candidateShelf.onSelect = { [weak self] text in''', 'explicit button callback')
    text = once(text, '''      override func viewWillDisappear(_ animated: Bool) {
          insertedPairPending = false''', '''      override func viewWillDisappear(_ animated: Bool) {
          clearGoogleCandidates()
          googleConsentPromptVisible = false
          insertedPairPending = false''', 'cancel when hidden')
    text = once(text, '''          super.textDidChange(textInput)
          updateInputActionKeyLabels()''', '''          super.textDidChange(textInput)
          // Host callbacks may invalidate a request; they NEVER start one.
          synchronizeGoogleContext()
          updateInputActionKeyLabels()''', 'host context isolation')
    text = once(text, '''          if learn && !AiKanaInputBehavior.isLiteralOnly(composingText) { rememberConversion(value) }
          // Clear local state''', '''          if learn && !googleWords.contains(value) && !AiKanaInputBehavior.isLiteralOnly(composingText) { rememberConversion(value) }
          clearGoogleCandidates()
          // Clear local state''', 'clear on commit; no network-result persistence')
    text = once(text, '''      private func candidates() -> [String] {
          guard !composingText.isEmpty''', '''      private func candidates() -> [String] {
          synchronizeGoogleContext()
          guard !composingText.isEmpty''', 'current-reading-only candidates')
    text = once(text, '''          cachedReading = composingText
          cachedNormal = sortedNormal
          cachedSynonyms = synonyms
          let conversions = Set(sortedNormal)
          cachedAll = sortedNormal + (paraphrases + synonyms).filter { !conversions.contains($0) }''', '''          let extras = AiKanaGoogleCandidates.additions(googleWords, excluding: sortedNormal)
          let merged = AiKanaGoogleCandidates.merge(local: sortedNormal, network: extras)
          candidateShelf.setNetworkLookup(enabled: AiKanaGoogleCandidates.isEligible(composingText),
              loading: googleRequestToken != nil, values: Set(extras))
          cachedReading = composingText
          cachedNormal = merged
          cachedSynonyms = synonyms
          let conversions = Set(merged)
          cachedAll = merged + (paraphrases + synonyms).filter { !conversions.contains($0) }''', 'non-default manual additions')
    text = once(text, '''      private func refreshCandidates() {
          updateInputActionKeyLabels()''', '''      private func refreshCandidates() {
          synchronizeGoogleContext()
          updateInputActionKeyLabels()''', 'cancel on reading changes')
    text = once(text, '          addRow(["クリップボード", "診断", "ABC", "123"])',
                '          addRow(["クリップボード", "診断", "ABC", "123"])\n          addRow(["ネット候補"])', 'privacy settings entry')
    text = once(text, '''                          case "日時":
                              showDateTimeChoices()''', '''                          case "ネット候補":
                              showGooglePrivacySettings()

                          case "日時":
                              showDateTimeChoices()''', 'privacy settings handler')
    controller.write_text(text)
    shutil.copyfile(folder/'AiKanaGoogleCandidates.swift', root/'KeyboardExtension/AiKanaGoogleCandidates.swift')

    shelf = root/'KeyboardExtension/AiKanaCandidateShelf.swift'
    text = shelf.read_text()
    text = once(text, '    var onSelect: ((String) -> Void)?', '''    var onSelect: ((String) -> Void)?
    var onRequestNetwork: (() -> Void)?
    private let networkButton = UIButton(type: .system)
    private var networkValues = Set<String>()

    func setNetworkLookup(enabled: Bool, loading: Bool, values: Set<String>) {
        networkValues = values
        networkButton.setTitle(loading ? "取得中…" : "候補追加", for: .normal)
        networkButton.isEnabled = enabled && !loading
        networkButton.alpha = networkButton.isEnabled ? 1 : 0.45
        networkButton.accessibilityLabel = loading ? "Google候補を取得中" : "Googleの変換候補を追加"
    }''', 'lookup header properties')
    text = once(text, '''        header.addArrangedSubview(versionLabel)
        header.addArrangedSubview(toggleButton)''', '''        header.spacing = 4
        header.addArrangedSubview(versionLabel)
        networkButton.setTitle("候補追加", for: .normal)
        networkButton.titleLabel?.font = .systemFont(ofSize: 12, weight: .semibold)
        networkButton.accessibilityIdentifier = "googleCandidateLookup"
        networkButton.tintColor = .systemBlue
        networkButton.widthAnchor.constraint(equalToConstant: 86).isActive = true
        networkButton.heightAnchor.constraint(equalToConstant: 18).isActive = true
        networkButton.addAction(UIAction { [weak self] _ in self?.onRequestNetwork?() }, for: .touchUpInside)
        header.addArrangedSubview(networkButton)
        toggleButton.widthAnchor.constraint(equalToConstant: 30).isActive = true
        header.addArrangedSubview(toggleButton)''', 'candidate button without key-layout changes')
    text = once(text, 'fullNormal = Array(normal.prefix(100))',
                'fullNormal = Array(normal.prefix(400))', 'room for local, proper-name and network choices')
    text = once(text, '''        button.setTitle(value, for: .normal)
        button.setTitleColor(.white, for: .normal)''', '''        let network = networkValues.contains(value)
        button.setTitle(network ? "ネット · " + value : value, for: .normal)
        button.setTitleColor(network ? UIColor.systemTeal : .white, for: .normal)
        if network { button.accessibilityIdentifier = "googleCandidate:" + value }''', 'network provenance label')
    text = once(text, '        button.accessibilityLabel = value',
                '        button.accessibilityLabel = network ? "ネット候補、" + value : value', 'spoken provenance')
    shelf.write_text(text)
    assert text.count('onRequestNetwork?()') == 1
    print('MANUAL_GOOGLE_PATCH_PASS: explicit button only, no key-layout changes, privacy and stale-result guards')


if __name__ == '__main__':
    import sys
    apply(Path(sys.argv[1]).resolve())
