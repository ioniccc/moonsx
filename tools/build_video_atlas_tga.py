"""Build WoW-ready atlas TGA from a pre-extracted PNG frame sequence.

用于从视频抽帧序列构建素材（如 supermarket 佐佐木和山田小姐·吸烟版）：
帧序列（去水印/裁剪/缩放由 ffmpeg 前置完成）→ 圆形 alpha 烘焙 → 4096² TGA + 预览 PNG。
"""
from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image

from build_gif_atlas_tga import ROOT, export, pack_atlas

FRAME_SIZE = 256
COLUMNS = 16


def load_sequence(frames_dir: Path) -> list[Image.Image]:
    paths = sorted(frames_dir.glob("f*.png"))
    if not paths:
        raise SystemExit(f"no frames in {frames_dir}")
    return [Image.open(p).convert("RGBA") for p in paths]


def circular_mask(size: int) -> Image.Image:
    # 4x 超采样画圆再缩小，边缘抗锯齿
    s = size * 4
    mask = Image.new("L", (s, s), 0)
    from PIL import ImageDraw

    ImageDraw.Draw(mask).ellipse((0, 0, s - 1, s - 1), fill=255)
    return mask.resize((size, size), Image.Resampling.LANCZOS)


def bake_circular(frames: list[Image.Image]) -> list[Image.Image]:
    mask = circular_mask(FRAME_SIZE)
    return [Image.composite(fr, Image.new("RGBA", fr.size, (0, 0, 0, 0)), mask) for fr in frames]


def main() -> None:
    if len(sys.argv) < 3:
        raise SystemExit("usage: build_video_atlas_tga.py <frames_dir> <key>")
    frames_dir = Path(sys.argv[1])
    key = sys.argv[2]

    frames = bake_circular(load_sequence(frames_dir))
    atlas, meta = pack_atlas(frames, FRAME_SIZE, columns=COLUMNS)
    export(
        atlas,
        ROOT / "Media" / "Textures" / f"{key}.tga",
        ROOT / "preview" / f"{key}-atlas.png",
    )
    meta["fps"] = 6.4
    meta["duration"] = 40
    meta["circular"] = True
    meta["key"] = key
    print("meta", meta)


if __name__ == "__main__":
    main()
