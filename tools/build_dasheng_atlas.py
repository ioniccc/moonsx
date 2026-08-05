"""Build wukong.tga + wukong.ogg + preview PNG from Bloodlust42 master."""
from __future__ import annotations

import math
import shutil
import subprocess
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
WORK = ROOT / "tools" / "video_work"
MASTER = WORK / "BlackMyth_Wukong_Chapter6_Bloodlust40.mp4"
FRAME_DIR = WORK / "_wukong_frames"
OUT_TGA = ROOT / "Media" / "Textures" / "wukong.tga"
OUT_PNG = ROOT / "preview" / "wukong-atlas.png"
OUT_OGG = ROOT / "Media" / "Music" / "wukong.ogg"

TOTAL_FRAMES = 256
FRAME_SIZE = 256
COLUMNS = 16
# Drop the first 2s of the ~42s master → ~40s Bloodlust window
SKIP_START_S = 2.0
DURATION_S = 40.0
FPS = TOTAL_FRAMES / DURATION_S  # 6.4


def ffmpeg_exe() -> str:
    import imageio_ffmpeg

    return imageio_ffmpeg.get_ffmpeg_exe()


def run(cmd: list[str]) -> None:
    print("+", " ".join(cmd), flush=True)
    subprocess.run(cmd, check=True)


def next_pow2(n: int) -> int:
    p = 1
    while p < n:
        p *= 2
    return p


def apply_soft_circle(im: Image.Image, feather: int = 10) -> Image.Image:
    """Bake soft circular alpha (Pedro-style) so corners are fully transparent."""
    w, h = im.size
    mask = Image.new("L", (w, h), 0)
    inset = max(1, feather // 2)
    ImageDraw.Draw(mask).ellipse((inset, inset, w - 1 - inset, h - 1 - inset), fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(radius=max(1.0, feather * 0.45)))
    rgba = im.convert("RGBA")
    r, g, b, a = rgba.split()
    a = ImageChops.multiply(a, mask)
    return Image.merge("RGBA", (r, g, b, a))


def extract_frames() -> list[Path]:
    if FRAME_DIR.exists():
        shutil.rmtree(FRAME_DIR)
    FRAME_DIR.mkdir(parents=True)

    # Evenly sample TOTAL_FRAMES after SKIP_START_S; center-crop to square 256.
    vf = (
        f"trim=start={SKIP_START_S:.3f}:duration={DURATION_S:.3f},setpts=PTS-STARTPTS,"
        f"fps={FPS:.8f},"
        f"scale={FRAME_SIZE}:{FRAME_SIZE}:force_original_aspect_ratio=increase,"
        f"crop={FRAME_SIZE}:{FRAME_SIZE},format=rgba"
    )
    pattern = str(FRAME_DIR / "%04d.png")
    run(
        [
            ffmpeg_exe(),
            "-y",
            "-i",
            str(MASTER),
            "-vf",
            vf,
            "-frames:v",
            str(TOTAL_FRAMES),
            pattern,
        ]
    )
    frames = sorted(FRAME_DIR.glob("*.png"))
    if len(frames) < TOTAL_FRAMES:
        raise SystemExit(f"expected {TOTAL_FRAMES} frames, got {len(frames)}")
    return frames[:TOTAL_FRAMES]


def pack_atlas(frame_paths: list[Path]) -> tuple[Image.Image, dict]:
    n = len(frame_paths)
    rows = int(math.ceil(n / COLUMNS))
    aw = next_pow2(COLUMNS * FRAME_SIZE)
    ah = next_pow2(rows * FRAME_SIZE)
    atlas = Image.new("RGBA", (aw, ah), (0, 0, 0, 0))
    for i, path in enumerate(frame_paths):
        im = Image.open(path).convert("RGBA")
        if im.size != (FRAME_SIZE, FRAME_SIZE):
            im = im.resize((FRAME_SIZE, FRAME_SIZE), Image.Resampling.LANCZOS)
        im = apply_soft_circle(im)
        col = i % COLUMNS
        row = i // COLUMNS
        atlas.paste(im, (col * FRAME_SIZE, row * FRAME_SIZE), im)
    meta = {
        "key": "wukong",
        "atlasWidth": aw,
        "atlasHeight": ah,
        "frameWidth": FRAME_SIZE,
        "frameHeight": FRAME_SIZE,
        "columns": COLUMNS,
        "totalFrames": n,
        "fps": round(FPS, 4),
        "duration": int(DURATION_S),
    }
    return atlas, meta


def export_atlas(atlas: Image.Image) -> None:
    OUT_TGA.parent.mkdir(parents=True, exist_ok=True)
    OUT_PNG.parent.mkdir(parents=True, exist_ok=True)
    atlas.save(OUT_TGA, format="TGA")
    atlas.save(OUT_PNG, format="PNG", optimize=True)
    print(f"wrote {OUT_TGA} ({OUT_TGA.stat().st_size} bytes) size={atlas.size}")
    print(f"wrote {OUT_PNG} ({OUT_PNG.stat().st_size} bytes)")


def export_ogg() -> None:
    OUT_OGG.parent.mkdir(parents=True, exist_ok=True)
    run(
        [
            ffmpeg_exe(),
            "-y",
            "-ss",
            f"{SKIP_START_S:.3f}",
            "-t",
            f"{DURATION_S:.3f}",
            "-i",
            str(MASTER),
            "-vn",
            "-c:a",
            "libvorbis",
            "-q:a",
            "6",
            str(OUT_OGG),
        ]
    )
    print(f"wrote {OUT_OGG} ({OUT_OGG.stat().st_size} bytes)")


def main(argv: list[str] | None = None) -> None:
    argv = list(sys.argv[1:] if argv is None else argv)
    reuse = "--reuse-frames" in argv
    skip_ogg = "--skip-ogg" in argv

    if not MASTER.exists() and not reuse:
        raise SystemExit(f"missing master: {MASTER}")
    print(f"master={MASTER} duration_target={DURATION_S}s frames={TOTAL_FRAMES} fps={FPS:.4f}")
    if reuse and FRAME_DIR.exists() and list(FRAME_DIR.glob("*.png")):
        paths = sorted(FRAME_DIR.glob("*.png"))[:TOTAL_FRAMES]
        print(f"reusing {len(paths)} frames from {FRAME_DIR}")
    else:
        paths = extract_frames()
    atlas, meta = pack_atlas(paths)
    meta["circular"] = True
    export_atlas(atlas)
    if not skip_ogg:
        export_ogg()
    print("meta", meta)


if __name__ == "__main__":
    main()
