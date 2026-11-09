#!/usr/bin/env python3
"""Applied after native/input/Google integration. Checked, reproducible edits."""
from pathlib import Path
import shutil


def once(s, old, new, label):
    if s.count(old) != 1:
        raise RuntimeError(f'{label}: expected one anchor, got {s.count(old)}')
    return s.replace(old, new, 1)


def section(s, begin, end, replacement):
    if s.count(begin) != 1 or s.count(end) != 1:
        raise RuntimeError(f'Changed section: {begin}')
    a, b = s.index(begin), s.index(end)
    if b <= a: raise RuntimeError('Invalid section order')
    return s[:a] + replacement + '\n\n' + s[b:]


def apply(root: Path):
    source = Path(__file__).resolve().parent
    for name in ['AiKanaInlineConsent.swift', 'AiKanaWordPrediction.swift']:
        shutil.copyfile(source/name, root/'KeyboardExtension'/name)
    path = root/'KeyboardExtension/KeyboardViewController.swift'
    s = path.read_text()
    s = section(s, '      private func googleDocumentIdentifier() -> UUID? {',
                '      private func clearGoogleCandidates() {', '''      // Identity is now local to this keyboard's edit session. Never call a
      // remote Objective-C documentIdentifier getter, including on button taps.
      private var googleInputSession = UUID()
      private func googleDocumentIdentifier() -> UUID? {
          guard isViewLoaded, !composingText.isEmpty else { return nil }
          return googleInputSession
      }

      private func advanceGoogleInputSession() {
          googleInputSession = UUID()
          if googleRequestToken != nil || !googleWords.isEmpty { clearGoogleCandidates() }
          if googleInlinePanel != nil { dismissGoogleInlinePanel() }
      }''')
    s = once(s, '''          super.textDidChange(textInput)
          // Host callbacks''', '''          super.textDidChange(textInput)
          // Fail closed on any host text event, even when its reading is equal.
          advanceGoogleInputSession()
          // Host callbacks''', 'host text invalidates request generation')
    s = once(s, '''          super.selectionDidChange(textInput)
          // Moving''', '''          super.selectionDidChange(textInput)
          advanceGoogleInputSession()
          // Moving''', 'selection invalidates consent and results')
    a = s.index('          guard UserDefaults.standard.bool(forKey: AiKanaGoogleCandidates.consentKey) else {',
                s.index('      @objc private func requestGoogleCandidates()'))
    b = s.index('          beginGoogleLookup(reading: reading, document: document)\n      }', a)
    s = s[:a] + '''          guard UserDefaults.standard.bool(forKey: AiKanaGoogleCandidates.consentKey) else {
              requestGoogleConsent(reading: reading, document: document)
              return
          }
''' + s[b:]
    s = section(s, '      private func showGooglePrivacySettings() {',
                '      private var candidateIndex =', (source/'panel-members.txt').read_text())
    s = once(s, '''      override func viewWillDisappear(_ animated: Bool) {
          clearGoogleCandidates()''', '''      override func viewWillDisappear(_ animated: Bool) {
          advanceGoogleInputSession()
          dismissGoogleInlinePanel()
          englishPredictor.cancel()
          clearGoogleCandidates()''', 'hide cancels all transient operations')
    s = once(s, '''      private func finishComposition(with value: String, learn: Bool) {
          if learn''', '''      private func finishComposition(with value: String, learn: Bool) {
          englishPredictor.cancel()
          if learn''', 'commit cancels English completion')
    s = once(s, '''                          default:
                              if mode == .japanese && kana[key] != nil { appendKana(key) }
                              else { commitComposition(); editingProxy.insertText(key) }''', '''                          default:
                              if mode == .japanese && kana[key] != nil { appendKana(key) }
                              else if mode == .english && AiKanaWordPrediction.isLetter(key) {
                                  appendKana(key)
                              } else {
                                  commitComposition()
                                  editingProxy.insertText(key)
                              }''', 'English letters stay marked for completion')
    s = once(s, '''          if AiKanaInputBehavior.isLiteralOnly(reading) { return [reading] }
          let native''', '''          if AiKanaInputBehavior.isLiteralOnly(reading) { return [reading] }
          if mode == .english && AiKanaWordPrediction.isWord(reading) {
              englishPredictor.request(reading) { [weak self] returned in
                  guard let self, self.mode == .english, self.composingText == returned else { return }
                  self.cachedReading = ""
                  self.refreshCandidates()
              }
              return AiKanaWordPrediction.suggestions(reading: reading,
                  system: englishPredictor.cached(reading), learned: learnedCounts)
          }
          let native''', 'offline English word pipeline')
    s = once(s, '''          let sortedNormal = normal.sorted {
              let a = scores[$0] ?? 0''', '''          let sortedNormal = normal.sorted {
              // Explicit confirm preserves an English prefix even if the user
              // previously selected a completion. Candidate taps can complete it.
              if mode == .english {
                  if $0 == composingText { return $1 != composingText }
                  if $1 == composingText { return false }
              }
              let a = scores[$0] ?? 0''', 'no automatic English word replacement')
    s = once(s, 'let positions = Dictionary(uniqueKeysWithValues: normal.enumerated().map { ($0.element, $0.offset) })',
             'let positions = Dictionary(normal.enumerated().map { ($0.element, $0.offset) }, uniquingKeysWith: min)',
             'defensive duplicate ranking')
    s = once(s, '''          cachedCorrections = mode == .japanese
              ? AiKanaRelatedDictionary.corrections(for: composingText, excluding: Set(normal)) : []''',
             '''          cachedCorrections = mode == .english
              ? englishPredictor.corrections(for: composingText)
              : mode == .japanese
                  ? AiKanaRelatedDictionary.corrections(for: composingText, excluding: Set(normal)) : []''',
             'English spelling suggestions use the existing optional correction lane')
    assert 'present(alert' not in s[s.index('private var googleClient'):s.index('private var candidateIndex')]
    assert 'perform(getter)' not in s and 'NSSelectorFromString("documentIdentifier")' not in s
    path.write_text(s)

    latin = root/'KeyboardExtension/AiKanaLatinCandidates.swift'
    s = latin.read_text()
    s = once(s, '    static var entryCount: Int { entries.count }', '''    static var entryCount: Int { entries.count }
    static let allSpellings: [String] = Array(Set(entries.values.flatMap { $0 })).sorted()

    static func prefixCandidates(for reading: String) -> [String] {
        let prefix = normalized(reading)
        guard prefix.count >= 2, prefix.count <= 32,
              prefix.unicodeScalars.allSatisfy({ (0x3041...0x3096).contains($0.value) || $0.value == 0x30FC }) else { return [] }
        let keys = entries.keys.filter { $0.count > prefix.count && $0.hasPrefix(prefix) }
            .sorted { $0.count == $1.count ? $0 < $1 : $0.count < $1.count }
        var seen = Set<String>()
        return Array(keys.flatMap { entries[$0] ?? [] }.filter { seen.insert($0).inserted }.prefix(16))
    }''', 'short kana reading produces alphabetic completions')
    s = once(s, 'let spellings = candidates(for: reading)',
             'let spellings = candidates(for: reading) + prefixCandidates(for: reading)', 'include partial spelling choices')
    latin.write_text(s)
    print('CANDIDATE_ADD_SAFE_AND_ENGLISH_PREFIX_PATCH_PASS')


if __name__ == '__main__':
    import sys
    apply(Path(sys.argv[1]).resolve())
