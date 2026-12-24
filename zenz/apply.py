from pathlib import Path
import shutil

def once(s,a,b):
    assert s.count(a)==1,(a,s.count(a))
    return s.replace(a,b,1)

def apply(root):
    source=Path(__file__).resolve().parent
    shutil.copy(source/'AiKanaZenz.swift',root/'KeyboardExtension/AiKanaZenz.swift')
    p=root/'KeyboardExtension/KeyboardViewController.swift';s=p.read_text()
    s=once(s,'      private var candidateIndex = 0','      private let zenz = AiKanaZenz()\n      private var candidateIndex = 0')
    s=once(s,'          let sortedNormal = AiKanaCandidateRanking.rank(','''          var zenzNormal = normal
          if mode == .japanese {
              var left = editingProxy.documentContextBeforeInput ?? ""
              if left.hasSuffix(composingText) { left.removeLast(composingText.count) }
              zenzNormal = zenz.rank(reading: composingText, context: left, candidates: normal) { [weak self] in
                  guard let self else { return }
                  let selected = self.candidateIndex > 0 && self.candidateIndex < self.cachedNormal.count
                      ? self.cachedNormal[self.candidateIndex] : nil
                  self.cachedReading = ""
                  _ = self.candidates()
                  if let selected, let index = self.cachedNormal.firstIndex(of: selected) { self.candidateIndex = index }
                  self.refreshCandidates()
              }
          }
          let sortedNormal = AiKanaCandidateRanking.rank(''')
    s=once(s,'reading: composingText, candidates: normal, learned: learnedCounts,','reading: composingText, candidates: zenzNormal, learned: learnedCounts,')
    s=once(s,'      private func finishComposition(with value: String, learn: Bool) {','      private func finishComposition(with value: String, learn: Bool) {\n          zenz.cancel()')
    s=once(s,'      override func viewWillDisappear(_ animated: Bool) {','      override func viewWillDisappear(_ animated: Bool) {\n          zenz.suspend()')
    s=once(s,'          addRow(["クリップボード", "診断", "ABC", "123"])','''          addRow(["クリップボード", "診断", "ABC", "123"])
          addRow([AiKanaZenz.enabled ? "Zenz：ON" : "Zenz：OFF"])''')
    s=once(s,'                          case "診断":','''                          case "Zenz：ON", "Zenz：OFF":
                              AiKanaZenz.enabled.toggle()
                              zenz.suspend()
                              cachedReading = ""
                              showUtilityMenu()
                          case "診断":''')
    # A low-memory event releases the model instead of restarting the keyboard.
    s=once(s,'      private func showUtilityMenu() {','''      override func didReceiveMemoryWarning() {
          super.didReceiveMemoryWarning()
          zenz.pauseForMemoryPressure()
      }

      private func showUtilityMenu() {''')
    p.write_text(s)
    print('ZENZ_ASYNC_CANDIDATE_INTEGRATION_PASS')
if __name__=='__main__':
    import sys
    apply(Path(sys.argv[1]).resolve())
