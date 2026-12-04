"""One-off (plan-local-votes T3 step 1): merge an ArtifactData export of the
Design Votes `votes` collection into the repo mirror. A doc is copied when the
mirror lacks it or the export's updatedAt is newer. File names keep the export's
encoding (':' as %3A), which the mirror already uses.

Usage: python -I _meta/drafts/0.3.5/merge_votes.py <export votes dir>
"""
import json
import shutil
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
MIRROR = ROOT / "game/reports/votes/design-votes-db/votes"


def main():
    src = Path(sys.argv[1])
    new = newer = same = older = 0
    for f in sorted(src.glob("*.json")):
        dst = MIRROR / f.name
        if not dst.exists():
            shutil.copyfile(f, dst)
            new += 1
            continue
        a = json.loads(f.read_text(encoding="utf-8")).get("updatedAt", "")
        b = json.loads(dst.read_text(encoding="utf-8")).get("updatedAt", "")
        if a > b:
            shutil.copyfile(f, dst)
            newer += 1
        elif a == b:
            same += 1
        else:
            older += 1
    total = len(list(MIRROR.glob("*.json")))
    print(f"new {new}, updated {newer}, same {same}, mirror newer {older}; mirror now {total}")


if __name__ == "__main__":
    main()
