"""Regenerate preview/*-atlas.png from Media/Textures/*.tga for browser demos."""
from __future__ import annotations

from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
PAIRS = (
    ("Media/Textures/supermarket.tga", "preview/supermarket-atlas.png"),
    ("Media/Textures/pedro.tga", "preview/pedro-atlas.png"),
    ("Media/Textures/sailormoon.tga", "preview/sailormoon-atlas.png"),
    ("Media/Textures/wukong.tga", "preview/wukong-atlas.png"),
)


def main() -> None:
    for src_rel, dst_rel in PAIRS:
        src = ROOT / src_rel
        dst = ROOT / dst_rel
        im = Image.open(src)
        if im.mode != "RGBA":
            im = im.convert("RGBA")
        dst.parent.mkdir(parents=True, exist_ok=True)
        im.save(dst, format="PNG", optimize=True)
        print(f"wrote {dst.relative_to(ROOT)} ({dst.stat().st_size} bytes) from {src_rel}")


if __name__ == "__main__":
    main()
