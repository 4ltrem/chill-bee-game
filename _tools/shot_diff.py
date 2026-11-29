#!/usr/bin/env python3
"""Compare two folders of PNG shots and report the mean absolute pixel difference per image.

    python -I _tools/shot_diff.py A B [--limit 2]

A and B are folders searched recursively for *.png; images are matched by relative path. For each
image in both, prints `path  mean`, where mean is the mean absolute per-channel difference of RGB
on the 0-255 scale. Images of different sizes are reported as a failure (size mismatch). Then lists
the files over the limit (default 2), files only in A and files only in B, and a summary line:
`shot_diff: N compared, K over 2, a only-in-A, b only-in-B`. Exit 0 only if nothing is over the
limit, mismatched or missing on either side; otherwise exit 1. Plan: _meta/drafts/0.3.2/plan-fast-tests.md,
CP4 Q4. Needs Pillow (as contact_sheet.py does); nothing else.
"""
import argparse
import sys
from pathlib import Path

try:
    from PIL import Image
except ImportError:  # `python -I` leaves out the user site-packages, where Pillow lives
    import site
    sys.path.append(site.getusersitepackages())
    from PIL import Image


def find_pngs(root):
    """Map relative posix path -> absolute Path for every PNG under root."""
    root = Path(root)
    return {p.relative_to(root).as_posix(): p for p in sorted(root.rglob("*.png"))}


def mean_abs_diff(bytes_a, bytes_b):
    """Mean absolute difference of two equal-length byte sequences (0 for empty)."""
    if len(bytes_a) != len(bytes_b):
        raise ValueError("length mismatch")
    if not bytes_a:
        return 0.0
    return sum(abs(x - y) for x, y in zip(bytes_a, bytes_b)) / len(bytes_a)


def compare_images(path_a, path_b):
    """Return (mean, None) or (None, reason) when the sizes differ."""
    with Image.open(path_a) as ia, Image.open(path_b) as ib:
        if ia.size != ib.size:
            return None, f"size {ia.size[0]}x{ia.size[1]} vs {ib.size[0]}x{ib.size[1]}"
        return mean_abs_diff(ia.convert("RGB").tobytes(), ib.convert("RGB").tobytes()), None


def diff_folders(dir_a, dir_b, limit=2.0):
    """Compare two folders. Returns a dict: rows, over, mismatched, only_a, only_b."""
    a, b = find_pngs(dir_a), find_pngs(dir_b)
    rows, over, mismatched = [], [], []
    for rel in sorted(set(a) & set(b)):
        mean, why = compare_images(a[rel], b[rel])
        if why:
            mismatched.append((rel, why))
            rows.append((rel, why))
            continue
        rows.append((rel, f"{mean:.3f}"))
        if mean > limit:
            over.append((rel, mean))
    return {"rows": rows, "over": over, "mismatched": mismatched,
            "only_a": sorted(set(a) - set(b)), "only_b": sorted(set(b) - set(a))}


def main(argv=None):
    ap = argparse.ArgumentParser(description="Mean absolute difference between two folders of PNG shots.")
    ap.add_argument("a")
    ap.add_argument("b")
    ap.add_argument("--limit", type=float, default=2.0)
    args = ap.parse_args(argv)
    for d in (args.a, args.b):
        if not Path(d).is_dir():
            print(f"shot_diff: not a folder: {d}")
            return 1
    r = diff_folders(args.a, args.b, args.limit)
    for rel, text in r["rows"]:
        print(f"{rel}  {text}")
    if r["over"]:
        print(f"over {args.limit:g}:")
        for rel, mean in r["over"]:
            print(f"  {rel}  {mean:.3f}")
    if r["mismatched"]:
        print("size mismatch:")
        for rel, why in r["mismatched"]:
            print(f"  {rel}  {why}")
    if r["only_a"]:
        print("only in A:")
        for rel in r["only_a"]:
            print(f"  {rel}")
    if r["only_b"]:
        print("only in B:")
        for rel in r["only_b"]:
            print(f"  {rel}")
    print(f"shot_diff: {len(r['rows'])} compared, {len(r['over'])} over {args.limit:g}, "
          f"{len(r['only_a'])} only-in-A, {len(r['only_b'])} only-in-B")
    bad = r["over"] or r["mismatched"] or r["only_a"] or r["only_b"]
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
