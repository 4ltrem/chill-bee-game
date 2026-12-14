#!/usr/bin/env python3
"""Tile a folder of screenshots into one labelled image, so a reviewer reads one image instead of many.

    python _tools/contact_sheet.py FOLDER [--out FILE] [--width 240] [--cols 4] [--match TEXT]

The reviewer (a person or a critic agent) opens the sheet once rather than a dozen full-size PNGs (04-learnings C3).
Each tile is scaled to --width pixels wide and labelled with its file name. Default output: FOLDER/_sheet.png.
Optional: project.json `images.bg` and `images.ink` (RGB lists) set the sheet's background and label colours.
Needs Pillow (`pip install Pillow`), the one non-standard-library dependency in _tools/ besides shot_diff.py: without
it the script says so and exits 2 instead of failing with a traceback. Run it without -I if Pillow lives in your
user site-packages.
"""
import argparse
import os
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))  # -I leaves the script's folder off sys.path
import project  # noqa: E402

try:
    from PIL import Image, ImageDraw
except ImportError:
    Image = ImageDraw = None


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("folder")
    ap.add_argument("--out")
    ap.add_argument("--width", type=int, default=240)
    ap.add_argument("--cols", type=int, default=4)
    ap.add_argument("--match", default="", help="only files whose name contains this text")
    args = ap.parse_args(argv)
    if Image is None:
        print("contact_sheet: Pillow is not installed. Install it with `pip install Pillow` (and run this script "
              "without -I if it lives in your user site-packages).", file=sys.stderr)
        return 2
    files = sorted(f for f in os.listdir(args.folder)
                   if f.lower().endswith(".png") and not f.startswith("_") and args.match in f)
    if not files:
        print("contact_sheet: no PNG files")
        return 1
    tiles = []
    for f in files:
        im = Image.open(os.path.join(args.folder, f)).convert("RGB")
        h = int(im.height * args.width / im.width)
        tiles.append((f, im.resize((args.width, h))))
    label_h, pad = 18, 6
    tile_h = max(t.height for _, t in tiles) + label_h
    cols = min(args.cols, len(tiles))
    rows = (len(tiles) + cols - 1) // cols
    bg = tuple(project.get("images.bg", [247, 247, 245]))
    ink = tuple(project.get("images.ink", [29, 31, 35]))
    sheet = Image.new("RGB", (cols * (args.width + pad) + pad, rows * (tile_h + pad) + pad), bg)
    draw = ImageDraw.Draw(sheet)
    for i, (name, im) in enumerate(tiles):
        x = pad + (i % cols) * (args.width + pad)
        y = pad + (i // cols) * (tile_h + pad)
        draw.text((x, y + 2), name[:40], fill=ink)
        sheet.paste(im, (x, y + label_h))
    out = args.out or os.path.join(args.folder, "_sheet.png")
    sheet.save(out)
    print(f"contact_sheet: {len(tiles)} shots -> {out} ({sheet.width}x{sheet.height})")
    return 0


if __name__ == "__main__":
    sys.exit(main())
