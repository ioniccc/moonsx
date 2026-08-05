"""Build WoW-ready atlas TGA (+ preview PNG) from a GIF."""
from __future__ import annotations

import math
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]


def load_gif_frames(path: Path) -> list[Image.Image]:
    im = Image.open(path)
    frames: list[Image.Image] = []
    n = getattr(im, "n_frames", 1)
    for i in range(n):
        im.seek(i)
        frames.append(im.convert("RGBA").copy())
    return frames


def sample_frames(frames: list[Image.Image], count: int) -> list[Image.Image]:
    if count >= len(frames):
        return frames
    if count <= 1:
        return [frames[0]]
    out = []
    for i in range(count):
        idx = round(i * (len(frames) - 1) / (count - 1))
        out.append(frames[idx])
    return out


def square_cover(im: Image.Image, size: int) -> Image.Image:
    w, h = im.size
    side = min(w, h)
    left = (w - side) // 2
    top = (h - side) // 2
    crop = im.crop((left, top, left + side, top + side))
    return crop.resize((size, size), Image.Resampling.LANCZOS)


def next_pow2(n: int) -> int:
    p = 1
    while p < n:
        p *= 2
    return p


def pack_atlas(
    frames: list[Image.Image],
    frame_size: int,
    columns: int | None = None,
) -> tuple[Image.Image, dict]:
    n = len(frames)
    if columns is None:
        columns = int(math.ceil(math.sqrt(n)))
    rows = int(math.ceil(n / columns))
    aw = next_pow2(columns * frame_size)
    ah = next_pow2(rows * frame_size)
    # Prefer snug POT that still fits the grid
    while aw // 2 >= columns * frame_size and aw > frame_size:
        aw //= 2
    while ah // 2 >= rows * frame_size and ah > frame_size:
        ah //= 2
    # Ensure still POT after shrink attempts — recompute cleanly
    aw = next_pow2(columns * frame_size)
    ah = next_pow2(rows * frame_size)

    atlas = Image.new("RGBA", (aw, ah), (0, 0, 0, 0))
    for i, fr in enumerate(frames):
        col = i % columns
        row = i // columns
        atlas.paste(square_cover(fr, frame_size), (col * frame_size, row * frame_size))

    meta = {
        "atlasWidth": aw,
        "atlasHeight": ah,
        "frameWidth": frame_size,
        "frameHeight": frame_size,
        "columns": columns,
        "totalFrames": n,
    }
    return atlas, meta


def export(atlas: Image.Image, tga_path: Path, png_path: Path) -> None:
    tga_path.parent.mkdir(parents=True, exist_ok=True)
    png_path.parent.mkdir(parents=True, exist_ok=True)
    rgb = atlas.convert("RGBA")
    rgb.save(tga_path, format="TGA")
    rgb.save(png_path, format="PNG", optimize=True)
    print(f"wrote {tga_path.relative_to(ROOT)} {atlas.size} ({tga_path.stat().st_size} bytes)")
    print(f"wrote {png_path.relative_to(ROOT)} ({png_path.stat().st_size} bytes)")


def build_one(
    gif: Path,
    key: str,
    frame_size: int,
    max_frames: int,
    columns: int,
    fps: int,
) -> dict:
    frames = sample_frames(load_gif_frames(gif), max_frames)
    atlas, meta = pack_atlas(frames, frame_size, columns=columns)
    export(
        atlas,
        ROOT / "Media" / "Textures" / f"{key}.tga",
        ROOT / "preview" / f"{key}-atlas.png",
    )
    meta["fps"] = fps
    meta["key"] = key
    meta["source"] = str(gif)
    print("meta", meta)
    return meta


def main() -> None:
    work = ROOT / "tools" / "image_work" / "posters" / "gif"
    # 悟空已改用 build_dasheng_atlas.py；本脚本保留作其它 GIF 素材工具
    jobs = []
    for job in jobs:
        if not job["gif"].exists():
            raise SystemExit(f"missing {job['gif']}")
        build_one(**job)


if __name__ == "__main__":
    main()
