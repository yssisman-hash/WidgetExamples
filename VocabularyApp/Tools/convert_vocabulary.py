#!/usr/bin/env python3
"""Convert 'English Vocabulary All Levels.xlsx' into Shared/Resources/words.json.

Usage:
    pip install openpyxl
    python3 Tools/convert_vocabulary.py "path/to/English Vocabulary All Levels.xlsx"

The workbook has two sheets laid out side by side per CEFR level:
  * "General Vocabulary": Word | Meaning (Turkish)            for A2, B1, B2, C1
  * "Verbs":              Word | Meaning (Turkish) | IPA      for A2, B1, B2, C1

The spreadsheet has no English definitions or example sentences yet, so those
fields are written as null. Fill them in later (see README) and re-run.
"""
import json
import re
import sys
from pathlib import Path

import openpyxl

LEVELS = ["A2", "B1", "B2", "C1"]
HEADER_WORDS = {"word", "kelime"}


def clean(value):
    if value is None:
        return None
    text = re.sub(r"\s+", " ", str(value)).strip()
    text = text.strip(",;").strip()
    return text or None


def read_sheet(ws, columns_per_level):
    rows = list(ws.iter_rows(values_only=True))
    header = rows[0]
    starts = [i for i, v in enumerate(header) if clean(v) in LEVELS]
    for start in starts:
        level = clean(header[start])
        for row in rows[2:]:
            cells = list(row[start:start + columns_per_level]) + [None] * columns_per_level
            word, meaning = clean(cells[0]), clean(cells[1])
            ipa = clean(cells[2]) if columns_per_level >= 3 else None
            if not word or word.lower() in HEADER_WORDS:
                continue
            yield level, word, meaning, ipa


def main():
    src = Path(sys.argv[1])
    out = Path(__file__).resolve().parent.parent / "Shared" / "Resources" / "words.json"
    wb = openpyxl.load_workbook(src, read_only=True)

    entries = {}  # (level, lowercased word) -> dict
    stats = {"duplicates": 0, "missingMeaning": []}

    def add(level, word, meaning, ipa, category):
        key = (level, word.lower())
        if key in entries:
            stats["duplicates"] += 1
            e = entries[key]
            e["ipa"] = e["ipa"] or ipa
            if meaning and meaning not in (e["meaningTR"] or ""):
                e["meaningTR"] = f'{e["meaningTR"]}, {meaning}' if e["meaningTR"] else meaning
            if category == "verb":
                e["isVerb"] = True
            return
        if not meaning:
            stats["missingMeaning"].append(f"{level}:{word}")
        entries[key] = {
            "id": f"{level}-{re.sub(r'[^a-z0-9]+', '-', word.lower()).strip('-')}",
            "level": level,
            "word": word,
            "ipa": ipa,
            "meaningTR": meaning,
            "definition": None,
            "example": None,
            "isVerb": category == "verb",
        }

    for level, word, meaning, ipa in read_sheet(wb["Verbs"], 3):
        add(level, word, meaning, ipa, "verb")
    for level, word, meaning, ipa in read_sheet(wb["General Vocabulary"], 2):
        add(level, word, meaning, ipa, "general")

    words = sorted(entries.values(), key=lambda e: (LEVELS.index(e["level"]), e["word"].lower()))
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps(words, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")

    print(f"Wrote {len(words)} words to {out}")
    for level in LEVELS:
        lw = [w for w in words if w["level"] == level]
        print(f"  {level}: {len(lw)} words, {sum(1 for w in lw if w['ipa'])} with IPA")
    print(f"  merged duplicates: {stats['duplicates']}")
    print(f"  missing Turkish meaning: {stats['missingMeaning']}")


if __name__ == "__main__":
    main()
