"""List mutations whose `find` string is missing from its file (read-only)."""
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
with open(os.path.join(HERE, "mutations.json"), encoding="utf-8") as fh:
    muts = json.load(fh)
if isinstance(muts, dict):
    muts = muts.get("mutations", list(muts.values()))
bad = 0
for m in muts:
    p = os.path.join(ROOT, m["file"])
    if not os.path.exists(p):
        print("MISSING FILE:", m["name"], m["file"])
        bad += 1
        continue
    with open(p, encoding="utf-8") as fh:
        txt = fh.read()
    if m["find"] not in txt:
        print("STALE:", m["name"], "|", m["file"], "|", m["find"][:80])
        bad += 1
print(len(muts), "mutations,", bad, "stale")
