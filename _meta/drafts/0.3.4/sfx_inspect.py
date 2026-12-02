"""Lead's helper for T5 of plan-sfx-cuts.md: read analysis.json and print, for one file, its bursts,
a coarse level profile and the best windows of a given length (steadiest, densest).

    python -I _meta/drafts/0.3.4/sfx_inspect.py ANALYSIS.json NAME_PART [--win S] [--bin S]
"""
import argparse
import json


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("analysis")
    ap.add_argument("name")
    ap.add_argument("--win", type=float, default=4.0)
    ap.add_argument("--bin", type=float, default=0.5)
    ap.add_argument("--bursts", action="store_true")
    a = ap.parse_args()
    data = json.load(open(a.analysis, encoding="utf-8"))
    entries = data if isinstance(data, list) else data.get("files", data)
    if isinstance(entries, dict):
        entries = list(entries.values())
    e = next(x for x in entries if a.name in x["path"])
    env, fs = e["envelope"], e["frame_ms"] / 1000.0
    th = e["silence_db"]
    print(e["path"], "dur", e["duration"], "peak", e["peak_db"], "silence below", th)
    print("onsets", len(e["onsets"]), "gaps", e["gaps"])
    if a.bursts:
        for s, l in e["bursts"]:
            seg = env[int(s / fs):int((s + l) / fs) + 1]
            print(f"  burst {s:7.3f} +{l:6.3f}  peak {max(seg):6.1f}")
    nb = max(1, int(round(a.bin / fs)))
    prof = []
    for i in range(0, len(env), nb):
        seg = env[i:i + nb]
        prof.append(f"{i * fs:5.1f}:{max(seg):4.0f}/{sum(seg) / len(seg):4.0f}")
    print("profile t:max/mean")
    for i in range(0, len(prof), 8):
        print("  " + "  ".join(prof[i:i + 8]))
    nw = int(round(a.win / fs))
    step = max(1, int(round(0.25 / fs)))
    rows = []
    for i in range(0, max(1, len(env) - nw + 1), step):
        seg = sorted(env[i:i + nw])
        p10, p90 = seg[len(seg) // 10], seg[len(seg) * 9 // 10]
        t0, t1 = i * fs, (i + nw) * fs
        dens = sum(1 for t in e["onsets"] if t0 <= t < t1)
        rows.append((round(t0, 2), round(p90 - p10, 1), round(sum(seg) / len(seg), 1), dens, round(seg[-1], 1)))
    print(f"steadiest {a.win} s windows (start, p90-p10 spread dB, mean dB, onsets, max dB):")
    for r in sorted(rows, key=lambda r: r[1])[:6]:
        print("  ", r)
    print("densest windows:")
    for r in sorted(rows, key=lambda r: -r[3])[:6]:
        print("  ", r)


if __name__ == "__main__":
    main()
