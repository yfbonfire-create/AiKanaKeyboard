#!/usr/bin/env python3
"""Build an offline AiKana lexicon from Mozc OSS dictionary source files.

This imports *dictionary data*, not Mozc's C++ conversion engine. No network
requests take place at keyboard runtime. The CI checkout supplies Mozc source.
"""
from __future__ import annotations

import os
from pathlib import Path

MOZC = Path(os.environ.get("MOZC_SOURCE", "third_party/mozc"))
ROOT = MOZC / "src" / "data" / "dictionary_oss"
OUTPUT = Path("KeyboardExtension/lexicon.tsv")
NOTICE = Path("KeyboardExtension/mozc-dictionary-notices.txt")
MAX_KEYS = 100_000
MAX_CANDIDATES = 12
POPULAR_READINGS = 25_000
OTHER_CANDIDATES = 4


def main() -> None:
    files = [ROOT / f"dictionary{i:02d}.txt" for i in range(10)]
    if not all(path.is_file() for path in files):
        raise SystemExit("Mozc OSS dictionary source is missing or incomplete")

    # Cost-sorted, per-reading candidate list. Keep a small bounded number of
    # candidates to avoid exceeding iOS keyboard extension memory budgets.
    entries: dict[str, dict[str, int]] = {}
    for path in files:
        with path.open(encoding="utf-8") as source:
            for line in source:
                fields = line.rstrip("\n").split("\t")
                if len(fields) < 5:
                    continue
                reading, _, _, raw_cost, value = fields[:5]
                if not reading or not value or len(reading) > 32 or len(value) > 48:
                    continue
                try:
                    cost = int(raw_cost)
                except ValueError:
                    continue
                words = entries.setdefault(reading, {})
                old = words.get(value)
                if old is None or cost < old:
                    words[value] = cost

    # Preserve high-ranked readings, keep a deterministic stable build.
    ranked = sorted(entries.items(), key=lambda item: (min(item[1].values()), item[0]))
    selected = ranked[:MAX_KEYS]
    if len(selected) < 10_000:
        raise SystemExit(f"Mozc dictionary unexpectedly small: {len(selected)} readings")

    # Merge previously shipped sample entries, which provide reliable fixtures.
    existing: dict[str, list[str]] = {}
    if OUTPUT.is_file():
        for line in OUTPUT.read_text(encoding="utf-8").splitlines():
            parts = line.split("\t", 1)
            if len(parts) == 2 and parts[0] and parts[1] and not line.startswith("#"):
                existing.setdefault(parts[0], []).append(parts[1])

    result: dict[str, list[str]] = {}
    for rank, (reading, words) in enumerate(selected):
        # Spend candidate budget on frequently used, low-cost readings.
        # Keep the total dictionary size similar to the former 6-per-key
        # export to avoid excessive memory use in the keyboard extension.
        limit = MAX_CANDIDATES if rank < POPULAR_READINGS else OTHER_CANDIDATES
        result[reading] = [
            word for word, _ in sorted(words.items(), key=lambda item: (item[1], item[0]))
        ][:limit]
    for reading, words in existing.items():
        for word in words:
            values = result.setdefault(reading, [])
            if word not in values:
                values.insert(0, word)

    with OUTPUT.open("w", encoding="utf-8", newline="\n") as output:
        output.write("# Mozc OSS dictionary extract: reading<TAB>candidate\n")
        for reading in sorted(result):
            for word in result[reading][:MAX_CANDIDATES]:
                output.write(f"{reading}\t{word}\n")

    license_path = MOZC / "LICENSE"
    readme_path = ROOT / "README.txt"
    if not license_path.is_file() or not readme_path.is_file():
        raise SystemExit("Required Mozc license information missing")
    NOTICE.write_text(
        "Mozc OSS dictionary data used by AiKanaKeyboard\n"
        "Source: https://github.com/google/mozc\n"
        "Mozc is not Google Japanese Input or a Google-supported iOS product.\n\n"
        "===== MOZC LICENSE =====\n"
        + license_path.read_text(encoding="utf-8")
        + "\n===== DICTIONARY LICENSES AND ATTRIBUTION =====\n"
        + readme_path.read_text(encoding="utf-8"),
        encoding="utf-8",
    )
    print(f"Imported Mozc OSS dictionary: {len(result)} readings, {sum(map(len, result.values()))} candidates")
    print(f"Output size: {OUTPUT.stat().st_size} bytes")


if __name__ == "__main__":
    main()
