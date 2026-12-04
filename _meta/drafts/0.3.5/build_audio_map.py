"""One-off (plan-local-votes T3 step 3): build the full published-path -> source-path
audio map for the Design Votes page, for `compare_page.py add --relink-audio`.

Sources: every git version of design-votes.html.files.json (the json only keeps
the last `add`), plus the sfx2 round, which was never in it:
audio/sfx2-<moment>/<f> -> audio/sfx-harvest-loop/vote-r2/<moment>/<f>.
Every src in the page must map to an existing file, or the script fails.

Usage: python -I _meta/drafts/0.3.5/build_audio_map.py
Writes _meta/drafts/0.3.5/audio-map-full.json
"""
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
PAGE = ROOT / "game/reports/votes/design-votes.html"
JSON = "game/reports/votes/design-votes.html.files.json"
OUT = Path(__file__).with_name("audio-map-full.json")


def git(*args):
    return subprocess.run(["git", *args], cwd=ROOT, capture_output=True,
                          text=True, encoding="utf-8", check=True).stdout


def main():
    amap = {}
    for c in git("log", "--format=%h", "--", JSON).split():
        try:
            amap.update(json.loads(git("show", f"{c}:{JSON}")))
        except (subprocess.CalledProcessError, ValueError):
            pass
    srcs = sorted(set(re.findall(r'src="(audio/[^"]+)"', PAGE.read_text(encoding="utf-8"))))
    out, missing = {}, []
    for s in srcs:
        m = re.match(r"audio/sfx2-([^/]+)/(.+)$", s)
        src = amap.get(s) or (f"audio/sfx-harvest-loop/vote-r2/{m[1]}/{m[2]}" if m else None)
        if src and (ROOT / src).is_file():
            out[s] = src
        else:
            missing.append((s, src))
    OUT.write_text(json.dumps(out, indent=1), encoding="utf-8")
    print(f"page srcs {len(srcs)}, mapped {len(out)}, missing {len(missing)} -> {OUT.name}")
    for s, src in missing:
        print("MISSING", s, "->", src)
    sys.exit(1 if missing else 0)


if __name__ == "__main__":
    main()
