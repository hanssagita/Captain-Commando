"""Tile preview renders into one labelled contact sheet for the asset-evaluator agent.

Run with the harness venv (needs Pillow):
  tools/loop/.venv/Scripts/python.exe tools/loop/contact_sheet.py --out sheet.png a.png b.png ...
"""
from __future__ import annotations

import argparse
import sys
from pathlib import Path

from PIL import Image, ImageDraw

CELL = 512
LABEL_H = 28
BACKGROUND = (40, 40, 44)
TEXT = (235, 235, 235)


def build(images: list[Path], out: Path) -> None:
    cols = min(len(images), 4)
    rows = (len(images) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * CELL, rows * (CELL + LABEL_H)), BACKGROUND)
    draw = ImageDraw.Draw(sheet)
    for i, path in enumerate(images):
        with Image.open(path) as img:
            img = img.convert("RGB")
            img.thumbnail((CELL, CELL))
            x, y = (i % cols) * CELL, (i // cols) * (CELL + LABEL_H)
            sheet.paste(img, (x + (CELL - img.width) // 2, y + LABEL_H + (CELL - img.height) // 2))
            draw.text((x + 8, y + 7), path.name, fill=TEXT)
    out.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(out)


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", required=True, type=Path)
    parser.add_argument("images", nargs="+", type=Path)
    args = parser.parse_args()
    missing = [str(p) for p in args.images if not p.is_file()]
    if missing:
        print(f"[SETUP] missing images: {missing}")
        return 2
    build(args.images, args.out)
    print(f"contact sheet: {args.out}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
