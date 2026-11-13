#!/usr/bin/env python3
"""Index kana-to-Latin spellings from the pinned Mozc OSS dictionary."""

from pathlib import Path
import re
import sqlite3
import sys
import unicodedata

KANA = re.compile(r"[ぁ-ゖーゝゞ]{2,32}")
LATIN = re.compile(r"[A-Za-z]{2}")
ALLOWED = re.compile(r"[A-Za-z0-9 ._+&/!?#%'’@():-]+")


def build(source: Path, output: Path) -> None:
    spellings: dict[tuple[str, str], int] = {}
    for number in range(10):
        with (source / f"dictionary{number:02d}.txt").open(encoding="utf-8") as entries:
            for line in entries:
                fields = line.rstrip("\n").split("\t")
                if len(fields) < 5:
                    continue
                reading, _, _, cost, word = fields[:5]
                if not KANA.fullmatch(reading):
                    continue
                word = unicodedata.normalize("NFKC", word)
                if len(word) > 48 or not LATIN.search(word) or not ALLOWED.fullmatch(word):
                    continue
                key = reading, word
                score = int(cost)
                spellings[key] = min(score, spellings.get(key, score))

    if not spellings:
        raise RuntimeError("No Latin spellings found in the Mozc dictionary")
    output.parent.mkdir(parents=True, exist_ok=True)
    with sqlite3.connect(output) as database:
        database.execute("DROP TABLE IF EXISTS spellings")
        database.execute("""
            CREATE TABLE spellings (
                reading TEXT NOT NULL, word TEXT NOT NULL, cost INTEGER NOT NULL,
                PRIMARY KEY (reading, word)
            ) WITHOUT ROWID
        """)
        database.executemany("INSERT INTO spellings VALUES (?, ?, ?)",
                             ((reading, word, cost) for (reading, word), cost in sorted(spellings.items())))
    print(f"MOZC_LATIN_DICTIONARY: {len(spellings)} spellings across "
          f"{len({reading for reading, _ in spellings})} readings")


if __name__ == "__main__":
    build(Path(sys.argv[1]), Path(sys.argv[2]))
