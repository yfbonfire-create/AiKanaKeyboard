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
    for name in ['AiKanaLatinCandidates.swift', 'AiKanaWordPrediction.swift', 'AiKanaCandidateRanking.swift', 'AiKanaLatinSentence.swift', 'AiKanaLatinPhraseTerms.swift']:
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
                              } else if !AiKanaInputBehavior.bracketCandidates(for: key).isEmpty {
                                  appendKana(key)
                              } else {
                                  commitComposition()
                                  editingProxy.insertText(key)
                              }''', 'English letters stay marked for completion')
    s = once(s, '''          if AiKanaInputBehavior.isLiteralOnly(reading) { return [reading] }
          let native''', '''          let brackets = AiKanaInputBehavior.bracketCandidates(for: reading)
          if !brackets.isEmpty { return brackets }
          if AiKanaInputBehavior.isLiteralOnly(reading) { return [reading] }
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
    members = (source/'expanded-network.txt').read_text()
    s = once(s, '      private var candidateIndex = 0', members + '\n      private var candidateIndex = 0',
             'expanded network lookup')
    s = once(s, '          candidateShelf.onSelect =', """          candidateShelf.onRequestNetwork = { [weak self] in self?.requestNetworkCandidates() }
          candidateShelf.onCloseExpanded = { [weak self] in self?.clearNetworkCandidates() }
          candidateShelf.onSelect =""", 'expanded UI callbacks')
    s = once(s, '          englishPredictor.cancel()\n          insertedPairPending',
             '          clearNetworkCandidates()\n          englishPredictor.cancel()\n          insertedPairPending', 'cancel when hidden')
    s = once(s, '          englishPredictor.cancel()\n          if learn',
             '          clearNetworkCandidates()\n          englishPredictor.cancel()\n          if learn', 'cancel on commit')
    s = once(s, '          updateInputActionKeyLabels()\n          if choosingBracketPair',
             '          updateInputActionKeyLabels()\n          if networkReading != composingText { clearNetworkCandidates() }\n          if choosingBracketPair', 'clear stale results')
    s = once(s, '          guard !composingText.isEmpty, candidates().contains(selected) else { return }',
             """          if candidateShelf.isExpanded, networkReading == composingText, networkWords.contains(selected) {
              finishComposition(with: selected, learn: false)
              return
          }
          guard !composingText.isEmpty, candidates().contains(selected) else { return }""", 'select a remote candidate')
    s = once(s, '          guard isViewLoaded else { return }\n          updateInputActionKeyLabels()',
             '          guard isViewLoaded else { return }\n          if !networkReading.isEmpty { clearNetworkCandidates() }\n          updateInputActionKeyLabels()', 'invalidate on host edit')
    s = once(s, '      private func deleteOneCharacter(', """      override func selectionDidChange(_ textInput: UITextInput?) {
          super.selectionDidChange(textInput)
          if !networkReading.isEmpty { clearNetworkCandidates() }
      }

      private func deleteOneCharacter(""", 'invalidate on host selection change')
    s = once(s, 'let normal = includingProperNames(base, reading: composingText)',
             """let exact = mode == .japanese ? AiKanaRelatedDictionary.exactWords(for: composingText) : []
          let people = mode == .japanese ? AiKanaRelatedDictionary.personNames(for: composingText) : []
          let predictions = mode == .japanese ? AiKanaRelatedDictionary.predictions(for: composingText)
              + AiKanaRelatedDictionary.personPredictions(for: composingText) : []
          let combined = AiKanaCandidateRanking.combine(reading: composingText, native: base,
              exact: exact, names: people, predictions: predictions)
          let normal = includingProperNames(combined, reading: composingText)""", 'complete indexed dictionary')
    start = s.index('          let scores = learnedCounts[composingText] ?? [:]')
    end = s.index('          cachedReading = composingText', start)
    s = s[:start] + """          let sortedNormal = AiKanaCandidateRanking.rank(
              reading: composingText, candidates: normal, learned: learnedCounts,
              preserveLiteral: mode == .english, recent: recentExplicitCandidates)
""" + s[end:]
    s = once(s, '      private func rememberConversion(_ candidate: String) {',
             """      private func rememberConversion(_ candidate: String) {""", 'learning entry point')
    s = once(s, '          counts[candidate] = min((counts[candidate] ?? 0) + 1, 10000)',
             '          counts[candidate] = min(max(0, counts[candidate] ?? 0) + 1, 10000)', 'validate old learning counts')
    s = once(s, '          learnedCounts[composingText] = counts',
             """          let trimmed = counts.filter { $0.key != candidate }
              .sorted { $0.value == $1.value ? $0.key < $1.key : $0.value > $1.value }.prefix(63)
          var kept = Dictionary(uniqueKeysWithValues: trimmed.map { ($0.key, $0.value) })
          kept[candidate] = counts[candidate]
          learnedCounts[composingText] = kept
          recentExplicitCandidates[composingText] = candidate
          UserDefaults.standard.set(recentExplicitCandidates, forKey: "AiKana.lastExplicitCandidate.v1")""", 'bound per-reading learning')
    # The online result is captured before finishComposition clears the request.
    s = once(s, 'finishComposition(with: selected, learn: false)\n              return\n          }\n          guard !composingText.isEmpty',
             'finishComposition(with: selected, learn: true)\n              return\n          }\n          guard !composingText.isEmpty', 'learn selected online candidates')
    s = once(s, '      private var candidateIndex = 0',
             '      private var recentExplicitCandidates = UserDefaults.standard.dictionary(forKey: "AiKana.lastExplicitCandidate.v1") as? [String: String] ?? [:]\n      private var candidateIndex = 0',
             'persist explicit correction preferences')
    path.write_text(s)
    print('OFFLINE_ENGLISH_AND_LATIN_CANDIDATES_PASS')


if __name__ == '__main__':
    import sys
    apply(Path(sys.argv[1]).resolve())

