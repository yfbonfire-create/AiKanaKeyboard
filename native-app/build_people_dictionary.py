#!/usr/bin/env python3
"""Extract reading/spelling pairs tagged as people from pinned SudachiDict.

No morphological engine is bundled. The resulting index is an optional exact
name/prefix supplement, never the source of the ordinary conversion ranking.
"""
import argparse
import csv
import hashlib
import io
from pathlib import Path
import re
import sqlite3
import subprocess
import unicodedata
import zipfile

VERSION = "20261015"
ARCHIVES = {
    "core_lex.zip": "e9ac06222f0ce401a0fef9b129e61e93d59e3ff395a1b037f498962ee5b8ad8b",
    "notcore_lex.zip": "16072d75abe6a048947aacbcecfe1ab65a200965a9f1ddb7ceab366348fa21f2",
}

def kana(value):
    value = unicodedata.normalize("NFKC", value).replace(" ", "").replace("・", "")
    return "".join(chr(ord(c)-0x60) if "ァ" <= c <= "ヶ" else c for c in value)

def decode(value):
    return re.sub(r"\\u([0-9a-fA-F]{4})", lambda m: chr(int(m[1],16)), value)

def build(out, cache):
    out.mkdir(parents=True, exist_ok=True)
    cache.mkdir(parents=True, exist_ok=True)
    temporary = out / "People.building"
    temporary.unlink(missing_ok=True)
    with sqlite3.connect(temporary) as db:
        db.execute("CREATE TABLE names(reading TEXT, word TEXT, tier INTEGER, cost INTEGER, PRIMARY KEY(reading,word)) WITHOUT ROWID")
        for tier, (name, checksum) in enumerate(ARCHIVES.items()):
            source = cache/name
            if not source.exists():
                download = source.with_suffix(".download")
                subprocess.run(["curl", "-fsSL", "--retry", "2", "--max-time", "240",
                    f"https://sudachi.s3.ap-northeast-1.amazonaws.com/sudachidict-raw/v1/{VERSION}/{name}",
                    "-o", str(download)], check=True)
                download.replace(source)
            assert hashlib.sha256(source.read_bytes()).hexdigest() == checksum, name
            batch=[]
            with zipfile.ZipFile(source) as archive:
                with archive.open(name.replace(".zip", ".csv")) as stream:
                    for row in csv.DictReader(io.TextIOWrapper(stream, encoding="utf8")):
                        if row["POS2"] != "固有名詞" or row["POS3"] != "人名":
                            continue
                        word = unicodedata.normalize("NFC", decode(row["Headword"] or row["IndexForm"]))
                        reading = kana(decode(row["ReadingForm"]))
                        if not re.fullmatch(r"[ぁ-ゖー]{2,48}", reading) or not 2 <= len(word) <= 64:
                            continue
                        if any(c in word for c in "\n\r\t"):
                            continue
                        batch.append((reading,word,tier,int(row["Cost"])))
                        if len(batch) >= 10000:
                            db.executemany("INSERT INTO names VALUES(?,?,?,?) ON CONFLICT(reading,word) DO UPDATE SET tier=min(tier,excluded.tier),cost=min(cost,excluded.cost)",batch)
                            batch.clear()
            db.executemany("INSERT INTO names VALUES(?,?,?,?) ON CONFLICT(reading,word) DO UPDATE SET tier=min(tier,excluded.tier),cost=min(cost,excluded.cost)",batch)
        db.execute("CREATE INDEX names_rank ON names(reading,tier,cost,word)")
        db.execute("ANALYZE")
        count=db.execute("SELECT count(*) FROM names").fetchone()[0]
        assert count > 300000, count
        assert db.execute("PRAGMA quick_check").fetchone()[0] == "ok"
        for reading, word in [("めぐろれん","目黒蓮"),("おおたにしょうへい","大谷翔平"),("いまだみお","今田美桜"),("ほしのげん","星野源")]:
            assert db.execute("SELECT 1 FROM names WHERE reading=? AND word=?",(reading,word)).fetchone(), (reading,word)
    temporary.replace(out/"People.sqlite")
    print(f"SUDACHI_PEOPLE_EXACT_READING_INDEX_PASS: {count:,} reading/spelling pairs", flush=True)

if __name__ == "__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument("out",type=Path)
    parser.add_argument("--cache",type=Path,required=True)
    args=parser.parse_args()
    build(args.out,args.cache)
