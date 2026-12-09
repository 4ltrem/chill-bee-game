#!/usr/bin/env python3
"""Check the measurable prose rules on a draft before the critic agent sees it: no agent call.

    python -I _tools/prose_check.py <draft.md> [--round N]

Template: the plumbing is kept, the rules are yours. Rules, banned terms and word limits come from
`_tools/prose_terms.json` (path: project.json `prose.terms_file`); the document drafts are checked against is
`project.source_of_truth`. A critic agent costs tokens and judges tone; what a script can measure belongs here, so a
FAIL goes straight back to the writer with no critic call (04-learnings C3, mechanical jobs at model prices).

R1 Sources: every section of the source document the draft cites exists there under that name, and its number
   when one is given. Citations are read from the `**Sources:**` line's `<doc> (...)` list (a quote after a name,
   a sub-part after a dash and a "§N" are allowed; "A > B" checks each level) and from "<doc> §N Name" anywhere in
   the draft. Headings are matched without case or punctuation.
R2 Terms: terms the source document's glossary marks Rejected, and the terms in prose_terms.json (confirmed: a
   FAIL row; unconfirmed: a "(minor)" row). Lines under a second-language heading are skipped.
R3 Completeness: a table row with an empty cell, or a cell that is only a placeholder, after its first cell.
R4 Length: a prose line over `rules.max_words_per_line` words, or a draft outside `rules.min_words_total` /
   `rules.max_words_total` (0 = off).
R5 Citations: every sentence carrying the fact tag (`rules.fact_marker`, default "[fact]") has a citation matching
   `rules.citation_regex` (a URL, a "[n]" or "(Source: ...)").
Tone, truth and judgement stay with the critic.

Prints a `### Script check, round N` block in the critic's verdict format (VERDICT, Checked, findings table) and
exits 1 on FAIL. generate.py calls check() each round. Standard library only. Tests: python -I _tools/test_loops.py
"""
import argparse
import json
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))  # -I leaves the script's folder off sys.path
import project  # noqa: E402

HEADER = "| # | Check | Quote from draft | Source section | Fix |\n|---|---|---|---|---|"
DEFAULT_RULES = {
    "rule_ids": {"sources": "R1", "terms": "R2", "complete": "R3", "length": "R4", "cite": "R5"},
    "sources_marker": "**Sources:**",
    "glossary": {"heading": "## Glossary", "rejected_marker": "**Rejected.**"},
    "second_language_heading_regex": r"\(FR\)|French|fran[cç]ais",
    "placeholders": ["to write", "tbd", "todo", "(proposed)", "...", "…", ""],
    "rules": {"max_words_per_line": 0, "max_words_total": 0, "min_words_total": 0,
              "fact_marker": "[fact]", "citation_regex": r"https?://|\[\d+\]|\(Source:"},
    "terms": [],
}


def terms_path():
    return project.ROOT / project.get("prose.terms_file", "_tools/prose_terms.json")


def load_rules(path=None):
    """prose_terms.json merged over the defaults (keys starting `//` are comments)."""
    f = Path(path) if path else terms_path()
    data = json.loads(f.read_text(encoding="utf-8")) if f.is_file() else {}
    out = json.loads(json.dumps(DEFAULT_RULES))
    for k, v in data.items():
        if k.startswith("//"):
            continue
        if isinstance(v, dict) and isinstance(out.get(k), dict):
            out[k].update(v)
        else:
            out[k] = v
    return out


def doc_stem():
    return Path(project.get("project.source_of_truth", "SPEC.md")).stem


def norm(s):
    return " ".join(re.sub(r"[^a-z0-9]+", " ", s.lower()).split())


def headings(doc):
    """(number or None, name, own) for every heading and bold bullet heading (e.g. `* **Part B: Name**`). A part
    inside a numbered section carries that section's number with own False."""
    out, current = [], (0, None)   # (level, number) of the numbered section we are in
    for line in doc.splitlines():
        m = re.match(r"(#{1,6})\s+(?:(\d+)\.\s+)?(.+?)\s*$", line)
        if m:
            level = len(m.group(1))
            if m.group(2):
                current = (level, m.group(2))
            elif level <= current[0]:
                current = (0, None)
            out.append((m.group(2) or current[1], m.group(3), bool(m.group(2))))
            continue
        m = re.match(r"\s*[*-]\s+\*\*(.+?)\*\*\s*$", line)
        if m:
            out.append((current[1], m.group(1), False))
    return out


def split_top(s):
    """Split on commas and semicolons outside brackets."""
    parts, depth, cur = [], 0, ""
    for ch in s:
        depth += ch in "([" and 1 or ch in ")]" and -1 or 0
        if ch in ",;" and depth == 0:
            parts.append(cur)
            cur = ""
        else:
            cur += ch
    return parts + [cur]


def cited(text, rules=None):
    """(as written, name, number or None) for each source-document section the draft cites."""
    rules = rules or load_rules()
    stem = re.escape(doc_stem())
    out = []
    marker = rules["sources_marker"]
    line = next((l for l in text.splitlines() if l.lstrip().startswith(marker)), "")
    line = re.sub(r'"[^"]*"|“[^”]*”', "", line)  # quoted wording from the document is not a section name
    m = re.search(rf"{stem}(?:\.md)?`?\s*\(", line)
    if m:
        depth, i = 1, m.end()
        while i < len(line) and depth:
            depth += {"(": 1, ")": -1}.get(line[i], 0)
            i += 1
        for item in split_top(line[m.end():i - 1]):
            item = re.sub(r"\s+[—–-]\s+.*", "", item).strip(" :")  # "Part C: Habitat — its table"
            num = re.search(r"\(?§\s?(\d+)\)?", item)
            name = re.sub(r"\(?§\s?\d+\)?", "", item).strip(" :")
            for level in name.split(">"):
                if level.strip():
                    out.append((item, level.strip(), num.group(1) if num and ">" not in name else None))
    for m in re.finditer(rf"{stem}(?:\.md)?`?\s*§\s?(\d+)\s+([A-Z][A-Za-z]*(?:\s+(?:&|[A-Z][A-Za-z]*|\d+\b))*)", text):
        out.append((m.group(0), m.group(2), m.group(1)))
    return out


def section_problem(name, num, heads):
    """None if the section exists; else what is wrong with the citation."""
    n = norm(name)
    named = [h for h in heads if norm(h[1]) == n]
    if named and (num is None or any(h[0] == num for h in named)):
        return None
    if num and any(h[0] == num and norm(h[1]).startswith(n + " ") for h in heads):
        return None  # "Trees §3" for "### 3. Trees & Balance", "§2 Stage 1" for a part of §2
    at = [h[1] for h in heads if h[0] == num and h[2]] if num else []
    if named:
        return f"the section is numbered §{named[0][0]}, not §{num}" if named[0][0] else f"the section has no number §{num}"
    if at:
        return f"§{num} is \"{at[0]}\"; cite the section by its exact heading"
    return "no heading has this name; cite the section by its exact heading"


def glossary_rejected(doc, rules=None):
    """The first cell of each glossary row marked Rejected."""
    g = (rules or load_rules())["glossary"]
    start = doc.find("\n" + g["heading"])
    gloss = doc[start:] if start >= 0 else ""
    return [m.group(1).strip() for m in re.finditer(
        rf"^\|\s*([^|]+?)\s*\|.*{re.escape(g['rejected_marker'])}", gloss, re.M)]


def body_lines(text):
    """The draft's lines without the frontmatter."""
    return re.sub(r"\A---\n.*?\n---\n", "", text, flags=re.S).splitlines()


def main_language(text, rules):
    """The draft's lines without the second-language sections (an H2 matching the heading regex, to the next H2):
    listed terms are words of the main language only."""
    keep, other = [], False
    for line in body_lines(text):
        if line.startswith("## "):
            other = bool(re.search(rules["second_language_heading_regex"], line, re.I))
        if not other:
            keep.append(line)
    return keep


def term_rows(text, doc, terms, rules):
    """(check, quote, section, fix, blocking) for each line using a rejected or listed term."""
    ids = rules["rule_ids"]
    found = [(re.escape(t), f"{t} (Rejected)", "Glossary", f"remove \"{t}\": the glossary marks it Rejected", True)
             for t in glossary_rejected(doc, rules)]
    found += [(t["pattern"], t.get("use", ""), t.get("section", "Terms"),
               f"use \"{t['use']}\"" if t.get("use") else "reword", bool(t.get("confirmed"))) for t in terms]
    rows = []
    for pattern, _, section, fix, blocking in found:
        for line in main_language(text, rules):
            m = re.search(rf"\b(?:{pattern})\b", line, re.I)
            if m:
                quote = line.strip()[:90].replace("|", "/")
                rows.append((f"Terms ({ids['terms']})", quote, section, fix, blocking))
                break  # one row per term: the writer fixes every use
    return rows


def placeholder_rows(text, rules):
    """Each table row with an empty or placeholder-only cell (a placeholder inside a sentence stays with the critic)."""
    holders = {p.lower() for p in rules["placeholders"]}
    rows = []
    for line in body_lines(text):
        if not line.lstrip().startswith("|") or set(line.strip()) <= set("|-: "):
            continue
        cells = [c.strip().strip("*_ ").lower() for c in line.strip().strip("|").split("|")]
        bad = [c for c in cells[1:] if c in holders]  # the first cell is the row label or number
        if bad:
            rows.append((f"Completeness ({rules['rule_ids']['complete']})", line.strip()[:90].replace("|", "/"), "-",
                         f"fill the {'empty' if '' in bad else 'placeholder'} cell with a real entry", True))
    return rows


def length_rows(text, rules):
    """R4: prose lines over the word limit, and the whole draft outside its word range."""
    r, rid = rules["rules"], rules["rule_ids"]["length"]
    rows, fence = [], False
    lines = body_lines(text)
    for line in lines:
        if line.strip().startswith("```") or line.strip().startswith("~~~"):
            fence = not fence
        if fence or not line.strip() or line.lstrip().startswith(("|", "#")):
            continue
        n = len(line.split())
        if r.get("max_words_per_line") and n > r["max_words_per_line"]:
            rows.append((f"Length ({rid})", line.strip()[:90].replace("|", "/"), "-",
                         f"{n} words; at most {r['max_words_per_line']} per line", True))
    total = len(" ".join(lines).split())
    if r.get("max_words_total") and total > r["max_words_total"]:
        rows.append((f"Length ({rid})", f"{total} words", "-", f"at most {r['max_words_total']} words in all", True))
    if r.get("min_words_total") and total < r["min_words_total"]:
        rows.append((f"Length ({rid})", f"{total} words", "-", f"at least {r['min_words_total']} words in all", True))
    return rows


def citation_rows(text, rules):
    """R5: each sentence carrying the fact tag must carry a citation too."""
    r, rid = rules["rules"], rules["rule_ids"]["cite"]
    tag, cite = r.get("fact_marker"), r.get("citation_regex")
    rows = []
    if not tag or not cite:
        return rows
    for line in body_lines(text):
        if tag not in line:
            continue
        for s in re.split(r"(?<=[.!?])\s+", line):
            if tag in s and not re.search(cite, s):
                rows.append((f"Citations ({rid})", s.strip()[:90].replace("|", "/"), "-",
                             "cite a source for this fact (URL, [n] or (Source: ...))", True))
    return rows


def check(text, doc, terms=None, n=1, rules=None):
    """(verdict, block) for a draft: verdict PASS or FAIL, block in the critic's format with `### Script check, round n`."""
    rules = rules or load_rules()
    ids = rules["rule_ids"]
    if terms is None:
        terms = rules["terms"]
    heads = headings(doc)
    rows, seen = [], []
    for written, name, num in dict.fromkeys(cited(text, rules)):  # each citation once, however often it is repeated
        seen.append(written if written == name else f"{name} (in \"{written}\")")
        why = section_problem(name, num, heads)
        if why:
            rows.append((f"Sources ({ids['sources']})", written.replace("|", "/"), "headings", why, True))
    rows += term_rows(text, doc, terms, rules)
    holders = placeholder_rows(text, rules)
    rows += holders
    rows += length_rows(text, rules)
    rows += citation_rows(text, rules)
    verdict = "FAIL" if any(r[4] for r in rows) else "PASS"
    table = "\n".join(f"| {i} | {c} | {'' if b else '(minor) '}\"{q}\" | {s} | {f} |"
                      for i, (c, q, s, f, b) in enumerate(rows, 1))
    block = (f"### Script check, round {n}\nVERDICT: {verdict}\nChecked (prose_check.py, no agent call):\n"
             f"- Sources ({ids['sources']}): {'; '.join(seen) or 'no section cited'}\n"
             f"- Terms ({ids['terms']}): {len(glossary_rejected(doc, rules))} Rejected glossary term(s), "
             f"{len(terms)} listed in `prose_terms.json`\n"
             f"- Completeness ({ids['complete']}): {len(holders)} table row(s) with an empty or placeholder cell\n"
             f"- Length ({ids['length']}) and Citations ({ids['cite']}): by the `rules` block of `prose_terms.json`\n"
             f"{HEADER}" + (f"\n{table}" if table else ""))
    return verdict, block


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("draft")
    ap.add_argument("--round", type=int, default=1)
    a = ap.parse_args(argv)
    text = (project.ROOT / a.draft).read_text(encoding="utf-8")
    src = project.path("project.source_of_truth", "SPEC.md")
    doc = src.read_text(encoding="utf-8") if src.is_file() else ""
    verdict, block = check(text, doc, n=a.round)
    print(block)
    return 1 if verdict == "FAIL" else 0


if __name__ == "__main__":
    try:
        sys.stdout.reconfigure(encoding="utf-8")
    except Exception:
        pass
    sys.exit(main())
