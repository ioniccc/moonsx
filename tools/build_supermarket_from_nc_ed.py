"""从 NC ED 原片重制 supermarket.tga：裁去歌词/Staff 区、原画质截帧、无后期特效。"""

from __future__ import annotations



import shutil

import subprocess

import sys

from pathlib import Path



from PIL import Image



ROOT = Path(__file__).resolve().parents[1]

TOOLS = ROOT / "tools"

WORK = TOOLS / "nc_ed_work"

OUT_TGA = ROOT / "Media" / "Textures" / "supermarket.tga"

PREVIEW_PNG = ROOT / "preview" / "supermarket-atlas.png"



YOUTUBE_URL = "https://www.youtube.com/watch?v=9eo3M7-wAtU"

BILIBILI_ED_URL = "https://www.bilibili.com/video/BV1yNEM62Ekj?p=1"



FRAME_SIZE = 512

COLS = 4

ROWS = 3

TOTAL_FRAMES = 12



# 主段落取样（避开片尾 Staff 滚屏）

START_RATIO = 0.10

END_RATIO = 0.42



# 避开顶部歌词带、底部 Staff 滚屏、左侧名单栏

CROP_FILTER = "crop=iw*0.38:ih*0.32:iw*0.44:ih*0.14"



LOCAL_SOURCES = ("ed_pure.mp4", "nc_ed.mp4", "nc_ed_official.mp4")





def ffmpeg_exe() -> str:

    import imageio_ffmpeg



    return imageio_ffmpeg.get_ffmpeg_exe()





def run(cmd: list[str]) -> None:

    print("+", " ".join(cmd))

    subprocess.run(cmd, check=True)





def download_bilibili_ed() -> Path:

    WORK.mkdir(parents=True, exist_ok=True)

    merged = WORK / "ed_pure.mp4"

    if merged.exists():

        return merged



    out_tpl = str(WORK / "ed_pure.%(ext)s")

    ff = ffmpeg_exe()

    run(

        [

            sys.executable,

            "-m",

            "yt_dlp",

            "--no-playlist",

            "-f",

            "bestvideo[height<=1080]+bestaudio/best[height<=1080]/best",

            "--ffmpeg-location",

            ff,

            "--merge-output-format",

            "mp4",

            "-o",

            out_tpl,

            BILIBILI_ED_URL,

        ]

    )

    if merged.exists():

        return merged

    mp4s = sorted(WORK.glob("ed_pure*.mp4"))

    if not mp4s:

        raise SystemExit("Bilibili download failed: no mp4 output")

    if mp4s[0] != merged:

        shutil.move(mp4s[0], merged)

    return merged





def download_youtube_official() -> Path | None:

    WORK.mkdir(parents=True, exist_ok=True)

    merged = WORK / "nc_ed_official.mp4"

    if merged.exists():

        return merged



    out_tpl = str(WORK / "nc_ed_official.%(ext)s")

    ff = ffmpeg_exe()

    try:

        run(

            [

                sys.executable,

                "-m",

                "yt_dlp",

                "-f",

                "bestvideo[height<=1080]+bestaudio/best[height<=1080]/best",

                "--ffmpeg-location",

                ff,

                "--merge-output-format",

                "mp4",

                "-o",

                out_tpl,

                YOUTUBE_URL,

            ]

        )

    except subprocess.CalledProcessError:

        print("YouTube download skipped (network/auth).")

        return None



    return merged if merged.exists() else None





def resolve_video(force: bool = False) -> Path:

    WORK.mkdir(parents=True, exist_ok=True)



    if force:

        official = download_youtube_official()

        if official:

            return official

        return download_bilibili_ed()



    for name in LOCAL_SOURCES:

        path = WORK / name

        if path.exists():

            print(f"Using local source: {path.name}")

            return path



    official = download_youtube_official()

    if official:

        return official

    return download_bilibili_ed()





def probe_duration(video: Path) -> float:

    ff = ffmpeg_exe()

    proc = subprocess.run(

        [ff, "-i", str(video)],

        stderr=subprocess.PIPE,

        stdout=subprocess.PIPE,

        text=True,

        encoding="utf-8",

        errors="replace",

    )

    output = proc.stderr + proc.stdout

    for line in output.splitlines():

        if "Duration:" in line:

            part = line.split("Duration:", 1)[1].split(",", 1)[0].strip()

            h, m, s = part.split(":")

            return int(h) * 3600 + int(m) * 60 + float(s)

    raise SystemExit("Could not read video duration")





def extract_frame(video: Path, timestamp: float, dest: Path) -> None:

    ff = ffmpeg_exe()

    dest.parent.mkdir(parents=True, exist_ok=True)

    run(

        [

            ff,

            "-ss",

            f"{timestamp:.3f}",

            "-i",

            str(video),

            "-vf",

            CROP_FILTER,

            "-frames:v",

            "1",

            "-update",

            "1",

            "-q:v",

            "2",

            "-y",

            str(dest),

        ]

    )





def crop_square(img: Image.Image) -> Image.Image:

    w, h = img.size

    side = min(w, h)

    left = (w - side) // 2

    top = (h - side) // 2

    return img.crop((left, top, left + side, top + side)).resize(

        (FRAME_SIZE, FRAME_SIZE), Image.Resampling.LANCZOS

    )





def build_atlas(frames_dir: Path) -> None:

    frames = sorted(frames_dir.glob("frame_*.jpg"))

    if len(frames) < TOTAL_FRAMES:

        raise SystemExit(f"Expected {TOTAL_FRAMES} frames, got {len(frames)}")



    atlas_w = COLS * FRAME_SIZE

    atlas_h = ROWS * FRAME_SIZE

    atlas = Image.new("RGB", (atlas_w, atlas_h))



    for i, path in enumerate(frames[:TOTAL_FRAMES]):

        col = i % COLS

        row = i // COLS

        frame = crop_square(Image.open(path).convert("RGB"))

        atlas.paste(frame, (col * FRAME_SIZE, row * FRAME_SIZE))



    OUT_TGA.parent.mkdir(parents=True, exist_ok=True)

    atlas.save(OUT_TGA, format="TGA")

    PREVIEW_PNG.parent.mkdir(parents=True, exist_ok=True)

    atlas.save(PREVIEW_PNG, format="PNG")



    mb = OUT_TGA.stat().st_size / (1024 * 1024)

    print(f"Atlas: {OUT_TGA} ({atlas_w}x{atlas_h}, {TOTAL_FRAMES} frames, {mb:.2f} MB)")

    print(f"Preview: {PREVIEW_PNG}")





def main() -> None:

    force_dl = "--force-download" in sys.argv

    WORK.mkdir(parents=True, exist_ok=True)

    frames_dir = WORK / "frames"

    if frames_dir.exists():

        shutil.rmtree(frames_dir)

    frames_dir.mkdir(parents=True, exist_ok=True)



    video = resolve_video(force=force_dl)

    duration = probe_duration(video)

    print(f"Video: {video.name}, duration={duration:.2f}s")



    start_t = duration * START_RATIO

    end_t = duration * END_RATIO

    span = end_t - start_t

    print(f"Segment: {start_t:.1f}s - {end_t:.1f}s (crop={CROP_FILTER})")



    for i in range(TOTAL_FRAMES):

        if TOTAL_FRAMES == 1:

            t = (start_t + end_t) / 2

        else:

            t = start_t + span * (i / (TOTAL_FRAMES - 1))

        extract_frame(video, t, frames_dir / f"frame_{i:02d}.jpg")

        print(f"  frame {i:2d}: t={t:.2f}s")



    build_atlas(frames_dir)





if __name__ == "__main__":

    main()

