#!/usr/bin/env python3
from pathlib import Path

root = Path(__file__).resolve().parent.parent
path = root/'native-app/prepare_native_app.py'
s = path.read_text()
anchor = "runpy.run_path(str(root / 'manual-google/integrate.py'))['apply'](root)"
assert s.count(anchor) == 1
s = s.replace(anchor, anchor + "\nrunpy.run_path(str(root / 'candidate-fix/apply.py'))['apply'](root)")
s = s.replace('2.10.1', '2.13.2').replace("['CURRENT_PROJECT_VERSION'] = '19'", "['CURRENT_PROJECT_VERSION'] = '24'")
s = s.replace('2.13.2/19', '2.13.2/24')
path.write_text(s)
print('Enabled native 2.13.2 / Build 24 symbol layouts, bracket candidates and raw commit fix')
