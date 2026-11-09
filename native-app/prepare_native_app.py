#!/usr/bin/env python3
"""Apply checked native integration, input rules and manual-only network lookup."""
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
          // Fallback only; do not load the TSV while native Mozc is healthy.
'''
text = text.replace(anchor, anchor + insert)
controller.write_text(text)
runpy.run_path(str(root / 'input-editing/patch_keyboard.py'))['apply'](root)
runpy.run_path(str(root / 'input-editing/patch_interaction.py'))['apply'](root)
runpy.run_path(str(root / 'manual-google/integrate.py'))['apply'](root)

shelf = root / 'KeyboardExtension/AiKanaCandidateShelf.swift'
text = shelf.read_text()
text, count = re.subn(r'versionLabel.text = "AiKana [0-9.]+"',
                     'versionLabel.text = "AiKana 2.10.1 | " + AiKanaNativeMozc.shared.displayStatus', text)
assert count == 1, 'Candidate version marker changed'
anchor = '    func update(normal: [String], synonyms: [String], selected: String?) {'
assert text.count(anchor) == 1
text = text.replace(anchor, anchor + '\n        versionLabel.text = "AiKana 2.10.1 | " + AiKanaNativeMozc.shared.displayStatus')
assert 'fullNormal = Array(normal.prefix(400))' in text
shelf.write_text(text)
app = root / 'App/AiKanaApp.swift'
text = re.sub(r'AiKanaKeyboard 2\.[0-9]+', 'AiKanaKeyboard 2.10.1', app.read_text())
app.write_text(text)

project = yaml.safe_load((root / 'project.yml').read_text())
project['settings']['base']['MARKETING_VERSION'] = '2.10.1'
project['settings']['base']['CURRENT_PROJECT_VERSION'] = '19'
project['targets']['AiKanaKeyboard']['settings']['base']['PRODUCT_BUNDLE_IDENTIFIER'] = 'jp.aikana.keyboard.v2'
ext = project['targets']['AiKanaExtension']
settings = ext['settings']['base']
settings['PRODUCT_BUNDLE_IDENTIFIER'] = 'jp.aikana.keyboard.v2.extension'
settings['SWIFT_OBJC_BRIDGING_HEADER'] = '$(SRCROOT)/NativeMozc/aikana_mozc_bridge.h'
settings['CLANG_CXX_LIBRARY'] = 'libc++'
settings['APPLICATION_EXTENSION_API_ONLY'] = 'YES'
assert ext['info']['properties']['NSExtension']['NSExtensionAttributes']['RequestsOpenAccess'] is True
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
for name in ('WordNet.sqlite', 'SimplePPDB.sqlite', 'JMnedict.sqlite', 'Gazetteer.sqlite', 'WordNet-License.txt'):
    resource = f'RelatedDictionaries/{name}'
    if (root / resource).is_file():
        ext['sources'].append({'path': resource, 'buildPhase': 'resources'})
(root / 'project-native.json').write_text(json.dumps(project, ensure_ascii=False, indent=2))
source = controller.read_text()
assert 'native.request(reading)' in source
assert source.index('if AiKanaInputBehavior.isLiteralOnly(reading)') < source.index('let native = AiKanaNativeMozc.shared')
assert 'case "無変換":' in source and 'editingProxy.adjustTextPosition(byCharacterOffset: pair.cursorOffset)' in source
assert 'AiKanaKeyboardInteraction.action(identifier: sender.accessibilityIdentifier)' in source
assert 'AiKanaLatinCandidates.augment' in source and source.count('googleClient?.fetch') == 1
assert 'editingProxy.documentIdentifier' not in source, 'Do not force-bridge unavailable host identity'
assert 'guard isViewLoaded else { return }' in source
print('Native 2.10.1/19: lazy nil-safe host identity; manual Google, offline Latin, Mozc and raw-commit retained')
