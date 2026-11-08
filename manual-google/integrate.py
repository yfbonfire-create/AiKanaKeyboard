#!/usr/bin/env python3
from pathlib import Path
import runpy
import shutil


def once(text, old, new, label):
    count = text.count(old)
    if count != 1:
        raise RuntimeError(f'{label}: expected one anchor, got {count}')
    return text.replace(old, new, 1)


def apply(root: Path):
    folder = Path(__file__).resolve().parent
    runpy.run_path(str(folder/'patch_manual_google.py'))['apply'](root)
    shutil.copyfile(folder/'AiKanaLatinCandidates.swift', root/'KeyboardExtension/AiKanaLatinCandidates.swift')
    controller = root/'KeyboardExtension/KeyboardViewController.swift'
    text = controller.read_text()
    text = once(text, 'let normal = normalCandidates(for: composingText)',
                'let normal = AiKanaLatinCandidates.augment(reading: composingText, local: normalCandidates(for: composingText))',
                'Latin candidates in normal lane')
    text = once(text, 'let local = self.normalCandidates(for: reading)',
                'let local = AiKanaLatinCandidates.augment(reading: reading, local: self.normalCandidates(for: reading))',
                'deduplicate Google against Latin spellings too')
    controller.write_text(text)

    # Google documents hiragana input. Normalize ONLY the explicitly submitted
    # reading; keep the user's marked text and request identity unchanged.
    client = root/'KeyboardExtension/AiKanaGoogleCandidates.swift'
    text = client.read_text()
    text = once(text, '    static func isEligible(_ reading: String) -> Bool {', '''    static func queryReading(for reading: String) -> String {
        let wide = reading.folding(options: .widthInsensitive, locale: Locale(identifier: "ja_JP"))
        return (wide.applyingTransform(.hiraganaToKatakana, reverse: true) ?? wide)
            .precomposedStringWithCanonicalMapping
    }

    static func isEligible(_ reading: String) -> Bool {''', 'katakana query normalization')
    text = once(text, 'reading.unicodeScalars.contains { (0x3041...0x3096).contains($0.value) }',
                'queryReading(for: reading).unicodeScalars.contains { (0x3041...0x3096).contains($0.value) }',
                'accept hira/kata kana')
    text = once(text, '!reading.contains(",")', '!queryReading(for: reading).contains(",")', 'avoid API segment-control injection')
    text = once(text, 'URLQueryItem(name: "text", value: reading)',
                'URLQueryItem(name: "text", value: queryReading(for: reading))', 'only reading sent')
    text = once(text, 'reading.precomposedStringWithCanonicalMapping else { throw Failure.response }',
                'queryReading(for: reading) else { throw Failure.response }', 'validate normalized response')
    client.write_text(text)
    print('GOOGLE_LATIN_INTEGRATION_PASS: offline spellings, katakana normalization and manual-only network')


if __name__ == '__main__':
    import sys
    apply(Path(sys.argv[1]).resolve())
