#!/usr/bin/env python3
"""Fill IPA, English definitions and example sentences into Shared/Resources/words.json.

Run convert_vocabulary.py first, then:

    pip install pyyaml
    python3 Tools/enrich_vocabulary.py --oewn path/to/english-wordnet/src/yaml

Sources, in priority order (see Tools/data/SOURCES.md for licenses):
  IPA:        Tools/data/overrides.json > spreadsheet (verbs) > Open English WordNet (GB, then other)
  definition: Tools/data/overrides.json > Open English WordNet
  example:    Tools/data/overrides.json > Open English WordNet (same sense as the definition)
  meaningTR:  Tools/data/overrides.json > spreadsheet (fixes truncated cells such as "son" for deadline)

Anything that comes from overrides.json was drafted by Claude, not taken from a
dictionary, and is marked "needsReview": true in words.json until a person
checks it and sets "reviewed": true in overrides.json.

Writes words.json (in place) and Tools/data/gaps.md.
"""
import argparse
import glob
import json
import os
import re
from collections import Counter
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parent.parent
WORDS = ROOT / "Shared" / "Resources" / "words.json"
DATA = Path(__file__).resolve().parent / "data"

# Turkish endings that hint at the part of speech of the spreadsheet meaning.
TR_VERB = re.compile(r"(mek|mak)$")
TR_ADV = re.compile(r"(olarak|şekilde|biçimde|ca|ce|ça|çe)$")


def load_oewn(directory):
    loader = getattr(yaml, "CLoader", yaml.Loader)
    entries, synsets = {}, {}
    for f in sorted(glob.glob(os.path.join(directory, "*.yaml"))):
        name = os.path.basename(f)
        if name.startswith("entries-"):
            entries.update(yaml.load(open(f, encoding="utf-8"), Loader=loader))
        elif re.match(r"(noun|verb|adj|adv)\.", name):
            synsets.update(yaml.load(open(f, encoding="utf-8"), Loader=loader))
    return entries, synsets


def tidy_ipa(ipa):
    """Normalise Wiktionary-style IPA to the spreadsheet's dictionary style."""
    ipa = ipa.strip().strip("/[]")
    ipa = re.sub(r"\(ɹ\)|\(r\)", "", ipa)      # optional rhotic, e.g. dɪˈpɑː(ɹ)tjə(ɹ)
    ipa = ipa.replace("͡", "").replace("ɹ", "r").replace(".", "").replace("ɪ̯", "ɪ").replace("ʊ̯", "ʊ").replace("ɐ", "ʌ")
    ipa = re.sub(r"[()]", "", ipa)
    return f"/{ipa}/"


def tr_pos_hint(meaning):
    """Guess the POS from the first Turkish meaning (e.g. 'kabul etmek' -> v)."""
    if not meaning:
        return None
    first = re.split(r"[,;/(]", meaning)[0].strip().lower()
    if TR_VERB.search(first):
        return "v"
    if TR_ADV.search(first) and " " in first:
        return "r"
    return None


def us_spellings(word):
    """US spellings of a British word, so 'behaviour' finds 'the behavior of ...'."""
    w = word.lower()
    out = set()
    for uk, us in (("our", "or"), ("ogue", "og"), ("ise", "ize"), ("isation", "ization"),
                   ("tre", "ter"), ("ence", "ense"), ("lled", "led"), ("lling", "ling"), ("mme", "m")):
        if uk in w:
            out.add(w.replace(uk, us))
    return out - {w}


def word_regex(word):
    """Regex that matches the word and its usual inflections in a sentence."""
    w = re.escape(word.lower())
    stems = {w}
    if len(word) > 3 and word[-1] in "ey":
        stems.add(re.escape(word.lower()[:-1]))
    if len(word) > 2 and re.match(r".*[^aeiou][aeiou][bdgklmnprt]$", word.lower()):
        stems.add(w + re.escape(word[-1].lower()))
    return re.compile(r"\b(" + "|".join(sorted(stems, key=len, reverse=True)) + r")\w*", re.I)


def tidy_sentence(text):
    text = text.strip().strip('"“”').strip()
    if not text:
        return text
    text = text[0].upper() + text[1:]
    if text[-1] not in ".!?":
        text += "."
    return text


def tidy_definition(text):
    text = text.strip().rstrip(";").strip()
    return text[0].upper() + text[1:] if text else text


def example_texts(synset):
    for ex in synset.get("example", []) or []:
        if isinstance(ex, dict):
            ex = ex.get("text", "")
        if ex:
            yield str(ex)


def best_example(synset, word):
    rx = word_regex(word)
    cands = [e for e in example_texts(synset) if rx.search(e)]
    for us in us_spellings(word):
        # Use a US-spelled example but write the word the British way.
        urx = re.compile(r"\b" + re.escape(us) + r"(?=\w*)", re.I)
        cands += [urx.sub(lambda m: word if m.group(0).islower() else word.capitalize(), e)
                  for e in example_texts(synset) if urx.search(e)]
    if not cands:
        return None
    # Prefer full sentences (5+ words) of moderate length.
    def score(e):
        n = len(e.split())
        return (n >= 5, -abs(n - 10))
    best = max(cands, key=score)
    return best if len(best.split()) >= 3 else None


def choose(word, meaning, is_verb, entries, synsets):
    """Return (pos, synset_id, flags) for the most likely learner sense."""
    keys = [word] if word in entries else [k for k in (word.lower(), word.capitalize(), word.upper()) if k in entries]
    if not keys:
        return None, None, ["noLemma"]
    entry = {}
    for k in keys:
        for pos, data in entries[k].items():
            entry.setdefault("a" if pos == "s" else pos, []).extend(data.get("sense", []))
    hint = "v" if is_verb else tr_pos_hint(meaning)
    flags = []
    if hint in entry:
        pos = hint
    else:
        non_verb = [p for p in ("n", "a", "r") if p in entry]
        if not non_verb:
            pos = next(iter(entry))
        else:
            # Pick the POS with the most senses; ties go n > a > r.
            pos = max(non_verb, key=lambda p: len(entry[p]))
            if len(non_verb) > 1:
                flags.append("posGuessed")
    senses = entry[pos]
    return pos, senses[0]["synset"], flags


def pronunciation(word, entries):
    for k in (word, word.lower()):
        for data in entries.get(k, {}).values():
            prons = data.get("pronunciation") or []
            for variety in ("GB", "US", None):
                for p in prons:
                    if variety is None or p.get("variety") == variety:
                        return p["value"], "oewn"
    return None, None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--oewn", required=True, help="english-wordnet/src/yaml directory")
    args = ap.parse_args()

    entries, synsets = load_oewn(args.oewn)
    overrides = json.loads((DATA / "overrides.json").read_text(encoding="utf-8")) if (DATA / "overrides.json").exists() else {}

    words = json.loads(WORDS.read_text(encoding="utf-8"))
    stats = Counter()
    gaps = {"meaningTR": [], "noLemma": [], "posGuessed": [], "drafted": [], "noIPA": [], "noDefinition": [], "noExample": []}

    for w in words:
        word = w["word"]
        ov = overrides.get(w["id"], {})

        # IPA (re-runs: only IPA that came from the spreadsheet is kept)
        if w.get("ipaSource") not in (None, "spreadsheet"):
            w["ipa"] = None
        src = "spreadsheet" if w.get("ipa") else None
        if not w.get("ipa"):
            ipa, src = pronunciation(word, entries)
            if ipa:
                w["ipa"] = tidy_ipa(ipa)
        if ov.get("ipa"):
            w["ipa"], src = ov["ipa"], "drafted"
        w["ipaSource"] = src
        if not w["ipa"]:
            gaps["noIPA"].append(w["id"])

        # Definition + example from the same WordNet sense.
        pos, sid, flags = choose(word, w.get("meaningTR"), w.get("isVerb"), entries, synsets)
        definition = example = None
        if sid:
            syn = synsets[sid]
            definition = tidy_definition(syn["definition"][0])
            ex = best_example(syn, word)
            example = tidy_sentence(ex) if ex else None
        w["partOfSpeech"] = {"n": "noun", "v": "verb", "a": "adjective", "r": "adverb"}.get(pos)
        w["definition"], w["definitionSource"] = (definition, "oewn") if definition else (None, None)
        w["example"], w["exampleSource"] = (example, "oewn") if example else (None, None)

        drafted = bool(ov.get("ipa"))
        # Turkish meaning: keep the spreadsheet value so re-runs can fall back to it.
        if "meaningTRSpreadsheet" not in w:
            w["meaningTRSpreadsheet"] = w["meaningTR"]
        if ov.get("meaningTR"):
            w["meaningTR"] = ov["meaningTR"]
            gaps["meaningTR"].append(w["id"])
            drafted = True
        else:
            w["meaningTR"] = w["meaningTRSpreadsheet"]
        for field in ("partOfSpeech", "definition", "example"):
            if ov.get(field):
                w[field] = ov[field]
                if field != "partOfSpeech":
                    w[f"{field}Source"] = "drafted"
                drafted = True
        w["needsReview"] = drafted and not ov.get("reviewed", False)

        for f in flags:
            if f == "posGuessed" and "partOfSpeech" in ov:
                continue
            gaps[f].append(w["id"])
        if drafted:
            gaps["drafted"].append(w["id"])
        if not w["definition"]:
            gaps["noDefinition"].append(w["id"])
        if not w["example"]:
            gaps["noExample"].append(w["id"])
        for f in ("ipa", "definition", "example"):
            stats[f"{f}:{w.get(f + 'Source')}"] += 1

    WORDS.write_text(json.dumps(words, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    write_gaps(words, gaps, stats)
    print(f"Wrote {len(words)} words to {WORDS}")
    for k, v in sorted(stats.items()):
        print(f"  {k}: {v}")
    for k, v in gaps.items():
        print(f"  {k}: {len(v)}")


def write_gaps(words, gaps, stats):
    by_id = {w["id"]: w for w in words}
    lines = ["# Vocabulary data: gaps and items to review", "",
             "Generated by `Tools/enrich_vocabulary.py`. Do not edit by hand; fix entries in",
             "`Tools/data/overrides.json` and re-run.", "", "## Coverage", "",
             "| Field | Source | Words |", "| --- | --- | --- |"]
    for k, v in sorted(stats.items()):
        field, src = k.split(":")
        lines.append(f"| {field} | {src if src != 'None' else '**missing**'} | {v} |")
    titles = {
        "meaningTR": "Turkish meaning fixed (spreadsheet cell was cut off or broken)",
        "drafted": "Drafted by Claude (needs review)",
        "posGuessed": "Part of speech guessed (word has several, check the definition fits the Turkish meaning)",
        "noLemma": "Not found in Open English WordNet",
        "noIPA": "Still missing IPA",
        "noDefinition": "Still missing a definition",
        "noExample": "Still missing an example",
    }
    for key, title in titles.items():
        ids = gaps[key]
        lines += ["", f"## {title}: {len(ids)}", ""]
        if not ids:
            lines.append("None.")
            continue
        if key == "meaningTR":
            lines += ["| Level | Word | Spreadsheet | Fixed |", "| --- | --- | --- | --- |"]
            lines += [f"| {by_id[i]['level']} | {by_id[i]['word']} | {by_id[i]['meaningTRSpreadsheet']} | {by_id[i]['meaningTR']} |" for i in ids]
            continue
        if key in ("drafted", "posGuessed"):
            lines += ["| Level | Word | Turkish | POS | Definition | Example |", "| --- | --- | --- | --- | --- | --- |"]
            for i in ids:
                w = by_id[i]
                cell = lambda s: (s or "").replace("|", "\\|")
                lines.append(f"| {w['level']} | {w['word']} | {cell(w['meaningTR'])} | {w.get('partOfSpeech') or ''} | {cell(w['definition'])} | {cell(w['example'])} |")
        else:
            lines.append(", ".join(f"{by_id[i]['word']} ({by_id[i]['level']})" for i in ids))
    (DATA / "gaps.md").write_text("\n".join(lines) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
