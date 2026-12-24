#!/usr/bin/env python3
"""Index licensed source dictionaries for read-only, offline keyboard lookups."""
from collections import defaultdict
import argparse
import csv
import gzip
import hashlib
from pathlib import Path
import re
import shutil
import sqlite3
import subprocess
import tarfile
import tempfile
import unicodedata
import xml.etree.ElementTree as ET

SOURCES = {
    "wordnet.tar.xz": (
        "https://github.com/bond-lab/wnja/releases/download/v2.1/wnja-2.1.tar.xz",
        "e6f141db243a78c729f5ef29a0dd2bdf434087dae170ad49b01034f19d9ff584",
    ),
    "ppdb.tsv": (
        "https://raw.githubusercontent.com/tmu-nlp/simple-jppdb/37a15d56ef3222684626f844a710b45904d3956b/simple-ppdb-japanese.tsv",
        "e8dd409ac0f0c30d6aa63677ae9e9b974bb8698768bc4ff752e08ce44cf92189",
    ),
    "jmnedict.gz": ("https://www.edrdg.org/pub/Nihongo/JMnedict.xml.gz", None),
    "gsi.pdf": ("https://www.gsi.go.jp/common/000238259.pdf", None),
}
KANA = re.compile(r"[ぁ-ゖーゝゞ]+\Z")
GAZETTEER_ROW = re.compile(r"^\s*\d+\s+\d{4}\s+(.+?)\s{2,}([ぁ-ゖァ-ヺーゝゞヽヾ・ ]+?)\s{2,}")
NAME_TYPES = {
    "family or surname", "full name of a particular person", "place name",
    "given name or forename, gender not specified", "female given name or forename",
    "male given name or forename", "unclassified name", "railway station",
}
ERRATA = {
    ("新城島", "あらぐすくしま"): "あらぐすくじま",
    ("喜界島", "きかいしま"): "きかいじま",
    ("明神ヶ岳", "みょうじんがだけ"): "みょうじんがたけ",
    ("大引島", "おおひきしま"): "おおひきじま",
    ("猿ヶ石川", "さるがいしがわ"): "さるかいしがわ",
}

def normalized(text):
    return unicodedata.normalize("NFC", text.strip())

def reading(text):
    text = unicodedata.normalize("NFKC", text).replace(" ", "").replace("・", "")
    return "".join(chr(ord(c) - 0x60) if "ァ" <= c <= "ヶ" or c in "ヽヾ" else c for c in text)

def fetch(cache):
    for name, (url, checksum) in SOURCES.items():
        if name == "gsi.pdf" and Path(__file__).with_name("gazetteer-2021.tsv").is_file():
            continue
        path = cache / name
        if not path.exists():
            temporary = path.with_suffix(".download")
            subprocess.run([
                "curl", "--fail", "--silent", "--show-error", "--location",
                "--retry", "3", "--connect-timeout", "20", "--max-time", "240",
                "--output", str(temporary), url,
            ], check=True)
            temporary.replace(path)
        with path.open("rb") as stream:
            digest = hashlib.file_digest(stream, "sha256").hexdigest()
        if checksum and digest != checksum:
            raise ValueError(f"{name}: unexpected SHA-256 {digest}")
        print(f"{name}: {digest}", flush=True)

def elements(stream, name):
    # Release XML files can exceed 100 MB. Drop processed siblings.
    stack = []
    for event, node in ET.iterparse(stream, events=("start", "end")):
        if event == "start":
            stack.append(node)
            continue
        if node.tag == name:
            yield node
        if not any(parent.tag == name for parent in stack[:-1]):
            if len(stack) > 1:
                stack[-2].remove(node)
            node.clear()
        stack.pop()

def wordnet(cache, out):
    with tarfile.open(cache / "wordnet.tar.xz", "r:xz") as archive:
        with archive.extractfile("wnja/LICENSE") as license_file:
            (out / "WordNet-License.txt").write_bytes(license_file.read())
        with archive.extractfile("wnja/wnja-2.1.xml") as xml:
            groups = defaultdict(dict)
            lookup = set()
            readings = set()
            lemmas = set()
            entry_count = 0
            for entry in elements(xml, "LexicalEntry"):
                entry_count += 1
                lemma = normalized(entry.find("Lemma").get("writtenForm"))
                if not lemma:
                    continue
                lemmas.add(lemma)
                aliases = {lemma}
                for form in entry.findall("Form"):
                    alias = normalized(form.get("writtenForm", ""))
                    if not alias:
                        continue
                    aliases.add(alias)
                    kana = reading(alias)
                    if KANA.fullmatch(kana):
                        aliases.add(kana)
                        readings.add((kana, lemma))
                if KANA.fullmatch(reading(lemma)):
                    readings.add((reading(lemma), lemma))
                for sense in entry.findall("Sense"):
                    group = sense.get("synset")
                    frequency = sum(int(n.text) for n in sense.findall("Count") if (n.text or "").isdigit())
                    groups[group][lemma] = max(groups[group].get(lemma, 0), frequency)
                    lookup.update((alias, group, lemma, frequency) for alias in aliases)
    if entry_count < 90000 or len(lemmas) < 80000:
        raise ValueError(f"WordNet appears incomplete: {len(lemmas)} headwords")
    with sqlite3.connect(out / "WordNet.sqlite") as db:
        db.executescript("""
            CREATE TABLE members (group_id TEXT, word TEXT, frequency INTEGER,
                PRIMARY KEY(group_id, word)) WITHOUT ROWID;
            CREATE TABLE aliases (source TEXT, group_id TEXT, lemma TEXT, frequency INTEGER,
                PRIMARY KEY(source, group_id, lemma)) WITHOUT ROWID;
            CREATE TABLE readings (reading TEXT, word TEXT, PRIMARY KEY(reading, word)) WITHOUT ROWID;
        """)
        db.executemany("INSERT INTO members VALUES (?,?,?)",
                       ((group, word, freq) for group, words in groups.items() for word, freq in words.items()))
        db.executemany("""INSERT INTO aliases VALUES (?,?,?,?)
            ON CONFLICT(source, group_id, lemma) DO UPDATE SET frequency=max(frequency, excluded.frequency)""", lookup)
        db.executemany("INSERT INTO readings VALUES (?,?)", readings)
    print(f"WordNet: {entry_count:,} lexical entries, {len(lemmas):,} unique headword spellings, {len(groups):,} groups, {len(readings):,} reading pairs")

def paraphrases(cache, out):
    def rows():
        with (cache / "ppdb.tsv").open(encoding="utf-8") as source:
            for score, original, replacement, *_ in csv.reader(source, delimiter="\t", quoting=csv.QUOTE_NONE):
                original, replacement = normalized(original), normalized(replacement)
                if original and replacement and original != replacement:
                    yield original, replacement, float(score)
    with sqlite3.connect(out / "SimplePPDB.sqlite") as db:
        db.executescript("""
            CREATE TABLE rewrites (source TEXT, replacement TEXT, score REAL,
                PRIMARY KEY(source, replacement)) WITHOUT ROWID;
        """)
        db.executemany("""INSERT INTO rewrites VALUES (?,?,?)
            ON CONFLICT(source, replacement) DO UPDATE SET score=max(score, excluded.score)""", rows())
        pairs = db.execute("SELECT count(*) FROM rewrites").fetchone()[0]
        keys = db.execute("SELECT count(DISTINCT source) FROM rewrites").fetchone()[0]
        if pairs < 330000:
            raise ValueError(f"Simple PPDB appears incomplete: {pairs} pairs")
    print(f"Simple PPDB: {pairs:,} directed pairs, {keys:,} source expressions")

def proper_names(cache, out):
    def rows():
        with gzip.open(cache / "jmnedict.gz", "rb") as xml:
            for entry in elements(xml, "entry"):
                forms = {normalized(n.findtext("keb", "")): bool(n.findall("ke_pri"))
                         for n in entry.findall("k_ele") if not n.findall("ke_inf")}
                for node in entry.findall("r_ele"):
                    key = reading(node.findtext("reb", ""))
                    if not KANA.fullmatch(key):
                        continue
                    restrictions = [normalized(n.text or "") for n in node.findall("re_restr")]
                    for word in restrictions or forms:
                        if word in forms and word and word != key:
                            priority = 2 if forms[word] or node.findall("re_pri") else 1
                            yield key, word, priority
    with sqlite3.connect(out / "JMnedict.sqlite") as db:
        db.execute("""CREATE TABLE names (reading TEXT, word TEXT, priority INTEGER,
            PRIMARY KEY(reading, word)) WITHOUT ROWID""")
        db.executemany("""INSERT INTO names VALUES (?,?,?)
            ON CONFLICT(reading, word) DO UPDATE SET priority=max(priority, excluded.priority)""", rows())
        pairs = db.execute("SELECT count(*) FROM names").fetchone()[0]
        if pairs < 300000:
            raise ValueError(f"JMnedict appears incomplete: {pairs} pairs")
    print(f"JMnedict: {pairs:,} exact reading/spelling pairs")

def geographic_names(cache, out):
    bundled = Path(__file__).with_name("gazetteer-2021.tsv")
    if bundled.is_file():
        pairs = {tuple(line.split("\t",1)) for line in bundled.read_text().splitlines()
                 if line and not line.startswith("#")}
    else:
        if shutil.which("pdftotext"):
            content = subprocess.check_output(["pdftotext", "-layout", str(cache / "gsi.pdf"), "-"], text=True)
        else:
            from pypdf import PdfReader
            content = "\n".join(page.extract_text(extraction_mode="layout")
                                for page in PdfReader(cache / "gsi.pdf").pages)
        pairs = set()
        for line in content.splitlines():
            match = GAZETTEER_ROW.match(line)
            if match:
                word, kana = match.groups()
                word = normalized(word)
                key = reading(kana)
                pairs.add((ERRATA.get((word, key), key), word))
    if len(pairs) < 3000:
        raise ValueError(f"Gazetteer appears incomplete: {len(pairs)} entries")
    with sqlite3.connect(out / "Gazetteer.sqlite") as db:
        db.execute("""CREATE TABLE names (reading TEXT, word TEXT, priority INTEGER,
            PRIMARY KEY(reading, word)) WITHOUT ROWID""")
        db.executemany("INSERT INTO names VALUES (?,?,1)", sorted(pairs))
    print(f"Gazetteer: {len(pairs):,} exact reading/spelling pairs")

def verify(out):
    for file in out.glob("*.sqlite"):
        with sqlite3.connect(file) as db:
            if db.execute("PRAGMA quick_check").fetchone() != ("ok",):
                raise ValueError(f"Database is corrupt: {file}")
    with sqlite3.connect(out / "Gazetteer.sqlite") as db:
        for kana, word in [("ふじさん", "富士山"), ("しなのがわ", "信濃川"), ("びわこ", "琵琶湖"),
                           ("きかいじま", "喜界島"), ("さるかいしがわ", "猿ヶ石川")]:
            if not db.execute("SELECT 1 FROM names WHERE reading=? AND word=?", (kana, word)).fetchone():
                raise ValueError(f"Missing gazetteer regression pair: {kana} / {word}")
    with sqlite3.connect(out / "JMnedict.sqlite") as db:
        for kana, word in [("たなか", "田中"), ("さいとう", "齋藤"), ("はなこ", "花子")]:
            if not db.execute("SELECT 1 FROM names WHERE reading=? AND word=?", (kana, word)).fetchone():
                raise ValueError(f"Missing proper-name regression pair: {kana} / {word}")
    print("OFFLINE_RELATED_DICTIONARIES_PASS")

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("--cache", required=True, type=Path)
    args = parser.parse_args()
    args.cache.mkdir(parents=True, exist_ok=True)
    fetch(args.cache)
    args.output.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=args.output.parent) as temp:
        out = Path(temp)
        wordnet(args.cache, out)
        paraphrases(args.cache, out)
        proper_names(args.cache, out)
        geographic_names(args.cache, out)
        verify(out)
        for file in out.iterdir():
            shutil.move(file, args.output / file.name)

if __name__ == "__main__":
    main()

