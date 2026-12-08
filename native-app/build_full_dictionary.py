#!/usr/bin/env python3
"""Build an indexed, cost-ranked dictionary from every pinned Mozc OSS entry."""
from pathlib import Path
import re
import sqlite3
import sys

def build(source, output):
    output.parent.mkdir(parents=True, exist_ok=True)
    temporary = output.with_suffix(".building")
    temporary.unlink(missing_ok=True)
    kana = re.compile(r"[ぁ-ゖーゝゞ]{1,40}")
    with sqlite3.connect(temporary) as db:
        db.execute("CREATE TABLE words(reading TEXT, word TEXT, cost INTEGER, PRIMARY KEY(reading,word)) WITHOUT ROWID")
        for number in range(10):
            batch = []
            with (source / f"dictionary{number:02d}.txt").open(encoding="utf-8") as rows:
                for line in rows:
                    fields = line.rstrip("\n").split("\t")
                    if len(fields) < 5:
                        continue
                    reading, _, _, cost, word = fields[:5]
                    if not kana.fullmatch(reading) or not word or len(word) > 80:
                        continue
                    batch.append((reading, word, int(cost)))
                    if len(batch) == 10000:
                        db.executemany("INSERT INTO words VALUES(?,?,?) ON CONFLICT(reading,word) DO UPDATE SET cost=min(cost,excluded.cost)", batch)
                        batch.clear()
                db.executemany("INSERT INTO words VALUES(?,?,?) ON CONFLICT(reading,word) DO UPDATE SET cost=min(cost,excluded.cost)", batch)
        db.execute("CREATE INDEX ranked_readings ON words(reading,cost,word)")
        db.execute("ANALYZE")
        count = db.execute("SELECT count(*) FROM words").fetchone()[0]
        readings = db.execute("SELECT count(DISTINCT reading) FROM words").fetchone()[0]
        assert count > 100000
        assert db.execute("PRAGMA quick_check").fetchone()[0] == "ok"
    temporary.replace(output)
    print(f"FULL_MOZC_DICTIONARY_PASS: {readings} readings, {count} entries")

if __name__ == "__main__":
    build(Path(sys.argv[1]), Path(sys.argv[2]))
