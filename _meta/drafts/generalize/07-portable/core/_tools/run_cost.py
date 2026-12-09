#!/usr/bin/env python3
"""Price agent runs in US dollars from their transcripts.

    python -I _tools/run_cost.py PATH [PATH ...] [--by file|dir] [--csv OUT.csv]

Each PATH is a transcript (.jsonl) or a folder of them (searched recursively), e.g. a run folder or a
main-session transcript. Token counts come from the transcript source (see export_session.py):
`calls(path)` returns (ts, usage) once per model call, where usage is

    {model, input_tokens, output_tokens, cache_read_tokens, cache_write_5m_tokens, cache_write_1h_tokens}

(missing keys count as 0; the source de-duplicates calls). With no source it prints a message and exits 0.

Prices are in project.json, $ per million tokens, so they can be kept current without a code change:
  run_cost.prices                  {model-name prefix: [input, output, cache read]}; longest matching prefix wins
  run_cost.cache_write_multipliers [5-minute cache write, 1-hour cache write] times the input price (default [1.25, 2.0])
  run_cost.fallback_model          a prefix in `prices` used for models not listed (they are named under
                                   `unpriced`); unset, an unlisted model costs 0 and is named under `unpriced`
A subscription plan does not pay per token: this is what the same tokens would cost at list prices.
Standard library only.
"""
import argparse
import csv
import sys
from collections import defaultdict
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))  # -I leaves the script's folder off sys.path
import export_session  # noqa: E402
import project  # noqa: E402

FIELDS = ("input", "write_5m", "write_1h", "cache_read", "output")


def price_for(model):
    """((input, output, cache read), known) for a model name."""
    prices = project.get("run_cost.prices", {}) or {}
    for prefix in sorted(prices, key=len, reverse=True):
        if model.startswith(prefix):
            return prices[prefix], True
    fb = project.get("run_cost.fallback_model")
    return (prices[fb] if fb in prices else (0, 0, 0)), False


def tally(src, path):
    tokens = defaultdict(lambda: dict.fromkeys(FIELDS, 0))
    for _, u in src.calls(path):
        t = tokens[u.get("model") or "unknown"]
        t["input"] += u.get("input_tokens") or 0
        t["output"] += u.get("output_tokens") or 0
        t["cache_read"] += u.get("cache_read_tokens") or 0
        t["write_5m"] += u.get("cache_write_5m_tokens") or 0
        t["write_1h"] += u.get("cache_write_1h_tokens") or 0
    return tokens


def dollars(model, t):
    (inp, out, read), known = price_for(model)
    w5, w1 = project.get("run_cost.cache_write_multipliers", [1.25, 2.0])
    cost = (t["input"] * inp + t["write_5m"] * inp * w5 + t["write_1h"] * inp * w1
            + t["cache_read"] * read + t["output"] * out) / 1e6
    return cost, known


def files_of(path):
    p = Path(path)
    return sorted(p.rglob("*.jsonl")) if p.is_dir() else [p]


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("paths", nargs="+")
    ap.add_argument("--by", choices=("file", "dir"), default="dir")
    ap.add_argument("--csv")
    a = ap.parse_args(sys.argv[1:] if argv is None else argv)
    src = export_session.load_source()
    if src is None or not hasattr(src, "calls"):
        print(export_session.no_source_message("run_cost"))
        return 0
    rows, unpriced = [], set()
    for root in a.paths:
        groups = defaultdict(list)
        for f in files_of(root):
            name = f.relative_to(root).as_posix() if Path(root).is_dir() else f.name
            groups[name if a.by == "file" else Path(root).name].append(f)
        for label, files in groups.items():
            per_model = defaultdict(lambda: dict.fromkeys(FIELDS, 0))
            for f in files:
                for model, t in tally(src, f).items():
                    for k in FIELDS:
                        per_model[model][k] += t[k]
            for model, t in sorted(per_model.items()):
                cost, known = dollars(model, t)
                if not known:
                    unpriced.add(model)
                rows.append({"run": label, "model": model, **t, "total_tokens": sum(t.values()),
                             "usd": round(cost, 4)})
    if not rows:
        print("run_cost: no model calls with usage found")
        return 0
    w = max(len(r["run"]) for r in rows)
    print(f"{'run':<{w}}  {'model':<18} {'tokens':>12} {'cache read':>12} {'output':>9} {'usd':>9}")
    for r in rows:
        print(f"{r['run']:<{w}}  {r['model']:<18} {r['total_tokens']:>12,} {r['cache_read']:>12,} "
              f"{r['output']:>9,} {r['usd']:>9.2f}")
    print(f"TOTAL {sum(r['total_tokens'] for r in rows):,} tokens, ${sum(r['usd'] for r in rows):.2f}")
    if unpriced:
        fb = project.get("run_cost.fallback_model")
        print("unpriced (" + (f"charged at {fb}" if fb else "no price configured: run_cost.prices") + "):",
              ", ".join(sorted(unpriced)))
    if a.csv:
        with open(a.csv, "w", newline="", encoding="utf-8") as f:
            cw = csv.DictWriter(f, fieldnames=list(rows[0]))
            cw.writeheader()
            cw.writerows(rows)
    return 0


if __name__ == "__main__":
    sys.exit(main())
