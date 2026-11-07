#!/usr/bin/env python3
from pathlib import Path
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys

root = Path(__file__).resolve().parent.parent
source = (root / 'mozc-native/src').resolve()
execution_root = Path(sys.argv[1]).resolve()
manifest = json.loads((source / 'bazel-bin/ios/aikana_native_inputs.json').read_text())
archives = [(execution_root / name).resolve() for name in manifest['archives']]
assert len(archives) > 10, 'A bridge-only archive is not a complete engine'
assert all(path.is_file() for path in archives), 'Missing transitive static library'
out = root / 'NativeMozc'
out.mkdir(exist_ok=True)
(out / 'archive-files.txt').write_text('\n'.join(map(str, archives)) + '\n')
subprocess.run(['xcrun', 'libtool', '-static', '-o', str(out / 'libAiKanaMozc.a'),
                '-filelist', str(out / 'archive-files.txt')], check=True)
archs = subprocess.check_output(['xcrun', 'lipo', '-archs', str(out / 'libAiKanaMozc.a')], text=True).strip()
assert archs == 'arm64', f'Unexpected native architectures: {archs}'
report = subprocess.check_output(['xcrun', 'otool', '-l', str(out / 'libAiKanaMozc.a')], text=True)
(out / 'archive-platforms.txt').write_text(report)
assert re.search(r'platform\s+(?:2|IOS)\b', report, re.I), 'No iPhone platform objects'
assert not re.search(r'platform\s+(?:1|MACOS)\b', report, re.I), 'macOS objects mixed into iPhone library'
shutil.copy2(root / 'native-app/aikana_mozc_bridge.h', out)
(out / 'link-manifest.json').write_text(json.dumps(manifest, indent=2))
assert (out / 'mozc.data').stat().st_size > 1_000_000, 'Real dictionary missing'

# Preserve actual license texts, including dictionary-specific notices, not
# merely links. Extra build-tool notices are harmless and aid auditing.
notice = ['AiKanaKeyboard native Mozc build',
          'Mozc revision: ' + os.environ['MOZC_REVISION'],
          'No Google Japanese Input branding or proprietary data is included.']
roots = [('mozc', source.parent)]
external = execution_root / 'external'
if external.exists():
    roots += [(p.name, p.resolve()) for p in external.iterdir() if p.is_dir()]
seen = set()
for label, base in roots:
    for folder, dirs, files in os.walk(base):
        dirs[:] = [d for d in dirs if d not in {'.git', '__pycache__', 'node_modules'} and not d.startswith('bazel-')]
        for name in files:
            lower = name.lower()
            if not (lower.startswith(('license', 'copying', 'notice', 'copyright')) or
                    (name == 'README.txt' and 'dictionary_oss' in folder)):
                continue
            p = Path(folder) / name
            try:
                if p.stat().st_size > 1_000_000: continue
                text = p.read_text(errors='replace')
            except OSError:
                continue
            digest = hashlib.sha256(text.encode()).hexdigest()
            if digest in seen: continue
            seen.add(digest)
            notice += ['\n===== ' + label + '/' + str(p.relative_to(base)) + ' =====\n', text]
(out / 'NOTICE.txt').write_text('\n'.join(notice))
info = {
    'engine': 'native Mozc C++', 'mozc_revision': os.environ['MOZC_REVISION'],
    'aikana_revision': os.environ.get('GITHUB_SHA', ''),
    'archive_count': len(archives), 'architecture': archs,
    'dictionary_sha256': hashlib.sha256((out / 'mozc.data').read_bytes()).hexdigest(),
    'library_sha256': hashlib.sha256((out / 'libAiKanaMozc.a').read_bytes()).hexdigest(),
}
(out / 'build-info.json').write_text(json.dumps(info, indent=2))
print(json.dumps(info, indent=2))
