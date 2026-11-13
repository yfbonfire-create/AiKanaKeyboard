#!/usr/bin/env python3
"""Applied after native/input integration. Checked, reproducible edits."""
from pathlib import Path
import shutil


def once(s, old, new, label):
    if s.count(old) != 1:
        raise RuntimeError(f'{label}: expected one anchor, got {s.count(old)}')
    return s.replace(old, new, 1)


def apply(root: Path):
    source = Path(__file__).resolve().parent
    for name in ['AiKanaLatinCandidates.swift', 'AiKanaWordPrediction.swift']:
        shutil.copyfile(source/name, root/'KeyboardExtension'/name)
    path = root/'KeyboardExtension/KeyboardViewController.swift'
    s = path.read_text()
    s = once(s, '      private var candidateIndex = 0',
             '      private let englishPredictor = AiKanaWordPrediction()\n      private var candidateIndex = 0',
             'offline prediction storage')
    s = once(s, """      override func viewWillDisappear(_ animated: Bool) {
          insertedPairPending = false""", """      override func viewWillDisappear(_ animated: Bool) {
          englishPredictor.cancel()
          insertedPairPending = false""", 'cancel prediction when hidden')
    s = once(s, '          super.textDidChange(textInput)',
             '          super.textDidChange(textInput)\n          guard isViewLoaded else { return }',
             'ignore callbacks before keyboard load')
    s = once(s, 'let base = normalCandidates(for: composingText)',
             'let base = AiKanaLatinCandidates.augment(reading: composingText,\n              local: normalCandidates(for: composingText),\n              additional: mode == .japanese ? AiKanaRelatedDictionary.latinSpellings(for: composingText) : [])',
             'offline Latin candidates in normal lane')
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
    path.write_text(s)
    print('OFFLINE_ENGLISH_AND_LATIN_CANDIDATES_PASS')


if __name__ == '__main__':
    import sys
    apply(Path(sys.argv[1]).resolve())
