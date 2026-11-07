#!/usr/bin/env python3
"""Apply checked native integration and input-editing rules in the CI workspace."""
from pathlib import Path
import json
import re
import runpy
import shlex
import yaml

root = Path(__file__).resolve().parent.parent
controller = root / 'KeyboardExtension/KeyboardViewController.swift'
text = controller.read_text()
old = 'private let bundledDictionary = AiKanaLexicon.load()'
assert text.count(old) == 1, 'Unexpected dictionary storage declaration'
text = text.replace(old, 'private lazy var bundledDictionary = AiKanaLexicon.load()')
anchor = '''      private func normalCandidates(for reading: String) -> [String] {
          guard !reading.isEmpty else { return [] }'''
assert text.count(anchor) == 1, 'Candidate integration anchor changed'
insert = '''
          let native = AiKanaNativeMozc.shared
          if !native.isUnavailable {
              native.request(reading) { [weak self] returnedReading, _ in
                  guard let self, self.composingText == returnedReading else { return }
                  self.cachedReading = ""
                  self.candidateIndex = 0
                  self.refreshCandidates()
                  if native.isUnavailable {
                      self.showKeyboardNotice("Mozc読込失敗：辞書方式で動作中")
                  }
              }
              var values = native.cachedCandidates(for: reading) ?? (conversionDictionary[reading] ?? [])
              values.append(reading)
              values.append(reading.applyingTransform(.hiraganaToKatakana, reverse: false) ?? reading)
              return AiKanaTypeAhead.merge(reading: reading, native: values,
                                          learned: learnedCounts, limit: 240)
          }
          // Explicit fallback only; never load the large TSV while native Mozc
          // is healthy or still initializing.
'''
text = text.replace(anchor, anchor + insert)
controller.write_text(text)
runpy.run_path(str(root / 'input-editing/patch_keyboard.py'))['apply'](root)
runpy.run_path(str(root / 'input-editing/patch_interaction.py'))['apply'](root)

shelf = root / 'KeyboardExtension/AiKanaCandidateShelf.swift'
text = shelf.read_text()
text, count = re.subn(r'versionLabel.text = "AiKana [0-9.]+"',
                     'versionLabel.text = "AiKana 2.9.3 | " + AiKanaNativeMozc.shared.displayStatus', text)
assert count == 1, 'Candidate version marker changed'
anchor = '    func update(normal: [String], synonyms: [String], selected: String?) {'
assert text.count(anchor) == 1
text = text.replace(anchor, anchor + '\n        versionLabel.text = "AiKana 2.9.3 | " + AiKanaNativeMozc.shared.displayStatus')
text = text.replace('fullNormal = Array(normal.prefix(100))', 'fullNormal = Array(normal.prefix(240))')
shelf.write_text(text)
app = root / 'App/AiKanaApp.swift'
text = re.sub(r'AiKanaKeyboard 2\.[0-9]+', 'AiKanaKeyboard 2.9.3', app.read_text())
app.write_text(text)

project = yaml.safe_load((root / 'project.yml').read_text())
project['settings']['base']['MARKETING_VERSION'] = '2.9.3'
project['settings']['base']['CURRENT_PROJECT_VERSION'] = '17'
project['targets']['AiKanaKeyboard']['settings']['base']['PRODUCT_BUNDLE_IDENTIFIER'] = 'jp.aikana.keyboard.v2'
ext = project['targets']['AiKanaExtension']
settings = ext['settings']['base']
settings['PRODUCT_BUNDLE_IDENTIFIER'] = 'jp.aikana.keyboard.v2.extension'
settings['SWIFT_OBJC_BRIDGING_HEADER'] = '$(SRCROOT)/NativeMozc/aikana_mozc_bridge.h'
settings['CLANG_CXX_LIBRARY'] = 'libc++'
settings['APPLICATION_EXTENSION_API_ONLY'] = 'YES'
manifest = json.loads((root / 'NativeMozc/link-manifest.json').read_text())
flags = ['$(inherited)', '$(SRCROOT)/NativeMozc/libAiKanaMozc.a', '-lc++', '-framework', 'Foundation']
for flag in manifest['link_flags']:
    flags.extend(shlex.split(flag))
settings['OTHER_LDFLAGS'] = flags
ext['sources'] += [
    {'path': 'native-app/AiKanaNativeMozc.swift'},
    {'path': 'input-editing/AiKanaInputBehavior.swift'},
    {'path': 'input-editing/AiKanaTypeAhead.swift'},
    {'path': 'input-editing/AiKanaKeyboardInteraction.swift'},
    {'path': 'NativeMozc/mozc.data', 'buildPhase': 'resources'},
    {'path': 'NativeMozc/NOTICE.txt', 'buildPhase': 'resources'},
    {'path': 'NativeMozc/build-info.json', 'buildPhase': 'resources'},
]
(root / 'project-native.json').write_text(json.dumps(project, ensure_ascii=False, indent=2))
source = controller.read_text()
assert 'native.request(reading)' in source
assert source.index('if AiKanaInputBehavior.isLiteralOnly(reading)') < source.index('let native = AiKanaNativeMozc.shared')
assert 'case "無変換":' in source and 'editingProxy.adjustTextPosition(byCharacterOffset: pair.cursorOffset)' in source
assert 'AiKanaKeyboardInteraction.action(identifier: sender.accessibilityIdentifier)' in source
assert 'SWIFT_OBJC_BRIDGING_HEADER' in (root / 'project-native.json').read_text()
print('Native 2.9.3/17 generated: explicit raw-text commit; unchanged compact layout and predictive Mozc')
