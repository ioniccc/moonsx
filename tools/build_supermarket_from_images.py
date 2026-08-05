"""从网上下载 18 张《ヤニすう》官方/新闻图，拼接 supermarket.tga（9 列 × 2 行）。"""
from __future__ import annotations

import hashlib
import urllib.request
from io import BytesIO
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
WORK = ROOT / "tools" / "image_work" / "supermarket"
OUT_TGA = ROOT / "Media" / "Textures" / "supermarket.tga"
PREVIEW_PNG = ROOT / "preview" / "supermarket-atlas.png"
MANIFEST = WORK / "sources.txt"

FRAME = 512
COLS = 9
ROWS = 2
TOTAL = 18

# 18 张不同官方素材（AnimateTimes / 電撃 Online）
IMAGE_SOURCES: list[tuple[str, str]] = [
    ("author_celebrate", "https://img2.animatetimes.com/2025/07/20be57fe91e97c6148f818c4ed968ce36879cecbceffe9_30381989_15424d104cf58e3f5a86892c726526fd74138a07.jpg"),
    ("scene_night_smoke", "https://cimg.kgl-systems.io/camion/files/dengeki/75483/a8ce5ac2686a8afb8fe4371fac7967b5b.jpg"),
    ("scene_sasaki_tired", "https://cimg.kgl-systems.io/camion/files/dengeki/75483/a79260cff125dac470d9e32aa221695f8.jpg"),
    ("scene_yamada_smile", "https://cimg.kgl-systems.io/camion/files/dengeki/75483/a593a7b17e3677d35190800ab8a704f7b.jpg"),
    ("scene_cut_4", "https://cimg.kgl-systems.io/camion/files/dengeki/75483/a5036a0c4b11e60de9202602e25315d3a.jpg"),
    ("scene_cut_5", "https://cimg.kgl-systems.io/camion/files/dengeki/75483/ac13ee4df3cd5bfe20aeb077bd90edf23.jpg"),
    ("scene_cut_6", "https://cimg.kgl-systems.io/camion/files/dengeki/75483/abd11c632086bc0b46505f899e0e900ca.jpg"),
    ("scene_cut_7", "https://cimg.kgl-systems.io/camion/files/dengeki/75483/a34bc62f70805f3eeada44835c6ff6d93.jpg"),
    ("scene_closeup", "https://www.animatetimes.com/wp-content/uploads/2026/07/fc9fad41f687efec899252b55b8fa2da6a6c60a49a4643_97991691_4638127348fa67a5502a10bf83f9d168597ca99f.jpg"),
    ("scene_yamada_sparkle", "https://www.animatetimes.com/wp-content/uploads/2026/07/0a7db3e2a9d564b17c4d92a2a85307586a62d4684c2de1_08171728_7d17b938a932dcb2d0de3154bf82336027eb5d4d.jpg"),
    ("scene_cut_8", "https://cimg.kgl-systems.io/camion/files/dengeki/75483/a32984ca50789601dca0a4271f8b60be9.jpg"),
    ("scene_cut_9", "https://cimg.kgl-systems.io/camion/files/dengeki/75483/a31fd3ab814812f7df32bf6cd3e8b0472.jpg"),
    ("ep_duo_back", "https://cimg.kgl-systems.io/camion/files/dengeki/75483/add21b8e6ec3f31a84c1b53baf618df0f.jpg"),
    ("ep1_smoke_duo", "https://img2.animatetimes.com/2026/07/699d467bcfe8fcaa0dbb8083cc3dea8a6a45f8e294b069_28914930_6c276bfe7a92bfd62636f35d0b035c99acf34623.jpg"),
    ("ep1_tayama_smoke", "https://img2.animatetimes.com/2026/07/cf8f7fe433419cc996fa3c2cba360d166a45f8f626d060_47170238_6d86fc5d0b1ff3186a34aa0c6e8303ba9517e55b.jpg"),
    ("ep2_headscarf", "https://img2.animatetimes.com/2026/07/a20c360fbbef1c86e3752d2c572bf64d6a5deebb1fc6b3_72463737_526b7d968f199bc2eeddfa565e2e2e2fe1b63e07.jpg"),
    ("ep2_supermarket", "https://img2.animatetimes.com/2026/07/78d7d701332606021f60d02ae72c28a86a5deebd2086e8_75945878_edf5e54c5a60b0268cfea53bdebc56756c32c8e1.jpg"),
    ("ep5_aisle", "https://img2.animatetimes.com/2026/07/da27ba87bf08c2aa098697807e7e90066a6c60b89aee15_62889121_1830ea9f1f43c6a00628915e52d13a44b49fc0cf.jpg"),
]

MIN_SIDE = 360

UA = {"User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36"}


def download(name: str, url: str, dest: Path, force: bool = False) -> None:
    dest.parent.mkdir(parents=True, exist_ok=True)
    if dest.exists() and dest.stat().st_size > 1024 and not force:
        return
    req = urllib.request.Request(url, headers=UA)
    with urllib.request.urlopen(req, timeout=40) as resp:
        data = resp.read()
    dest.write_bytes(data)


def load_frame(path: Path) -> Image.Image:
    img = Image.open(path).convert("RGB")
    w, h = img.size
    if min(w, h) < MIN_SIDE:
        raise SystemExit(f"Image too small ({w}x{h}): {path.name}")
    if max(w, h) / max(min(w, h), 1) > 3.5:
        raise SystemExit(f"Image looks like a banner/logo: {path.name}")
    return crop_square(img)


def crop_square(img: Image.Image) -> Image.Image:
    w, h = img.size
    side = min(w, h)
    left = (w - side) // 2
    top = (h - side) // 2
    return img.crop((left, top, left + side, top + side)).resize(
        (FRAME, FRAME), Image.Resampling.LANCZOS
    )


def frame_fingerprint(img: Image.Image) -> str:
    small = img.resize((16, 16), Image.Resampling.LANCZOS).convert("L")
    return hashlib.md5(small.tobytes()).hexdigest()


def build_atlas(frames: list[Image.Image]) -> None:
    atlas_w = COLS * FRAME
    atlas_h = ROWS * FRAME
    atlas = Image.new("RGB", (atlas_w, atlas_h))

    for i, frame in enumerate(frames):
        col = i % COLS
        row = i // COLS
        atlas.paste(frame, (col * FRAME, row * FRAME))

    OUT_TGA.parent.mkdir(parents=True, exist_ok=True)
    atlas.save(OUT_TGA, format="TGA")
    PREVIEW_PNG.parent.mkdir(parents=True, exist_ok=True)
    atlas.save(PREVIEW_PNG, format="PNG")

    mb = OUT_TGA.stat().st_size / (1024 * 1024)
    print(f"Atlas: {OUT_TGA} ({atlas_w}x{atlas_h}, {len(frames)} frames, {mb:.2f} MB)")
    print(f"Preview: {PREVIEW_PNG}")


def main() -> None:
    force = "--force" in __import__("sys").argv
    if len(IMAGE_SOURCES) != TOTAL:
        raise SystemExit(f"Need exactly {TOTAL} image sources")

    WORK.mkdir(parents=True, exist_ok=True)
    frames: list[Image.Image] = []
    seen: set[str] = set()
    lines: list[str] = []

    for i, (name, url) in enumerate(IMAGE_SOURCES):
        ext = Path(url.split("?", 1)[0]).suffix or ".jpg"
        dest = WORK / f"{i:02d}_{name}{ext}"
        print(f"[{i + 1}/{TOTAL}] {name}")
        download(name, url, dest, force=force)
        square = load_frame(dest)
        fp = frame_fingerprint(square)
        if fp in seen:
            raise SystemExit(f"Duplicate frame detected for {name}")
        seen.add(fp)
        frames.append(square)
        lines.append(f"{i:02d} {name} {url}")

    MANIFEST.write_text("\n".join(lines) + "\n", encoding="utf-8")
    build_atlas(frames)


if __name__ == "__main__":
    main()
