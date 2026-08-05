"""Black Myth: Wukong Chapter6 Bloodlust Edition — 40.000s A/V-locked master + previews."""
from __future__ import annotations

import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
WORK = ROOT / "tools" / "video_work"
SRC = WORK / "dasheng-trim.mp4"
MASTER = WORK / "BlackMyth_Wukong_Chapter6_Bloodlust40.mp4"
PREVIEW = WORK / "BlackMyth_Wukong_Chapter6_Bloodlust40_preview1080.mp4"
AUDIO = WORK / "BlackMyth_Wukong_Chapter6_Bloodlust40_audio.m4a"

SEGMENTS = [
    (6.0, 1.00),
    (12.0, 1.08),
    (14.0, 1.00),
    (7.0, 1.03),
]
# Motion 39s + hold. Hold is 3s so cutoff is 2s later than the original 40s cut.
HOLD_DUR = 3.0
FADE_DUR = 0.3
MOTION_DUR = sum(d for d, _ in SEGMENTS)  # 39.0
TARGET_DUR = MOTION_DUR + HOLD_DUR  # 42.0
FPS = 60

VGRADE = (
    "eq=contrast=1.05:saturation=1.04:brightness=-0.01,"
    "colorlevels=rimax=0.97:gimax=0.97:bimax=0.97,"
    "unsharp=5:5:0.35:5:5:0.0"
)


def ffmpeg_exe() -> str:
    import imageio_ffmpeg

    return imageio_ffmpeg.get_ffmpeg_exe()


def run(cmd: list[str]) -> None:
    print("+", " ".join(cmd), flush=True)
    subprocess.run(cmd, check=True)


def source_span() -> tuple[float, float]:
    """Return (motion_source_end, hold_audio_end)."""
    t = 0.0
    for out_dur, speed in SEGMENTS:
        t += out_dur * speed
    return t, t + HOLD_DUR


def motion_av_filter() -> str:
    """Paired A/V speed segments → [vout][aout] for MOTION_DUR only."""
    parts: list[str] = []
    v_labels: list[str] = []
    a_labels: list[str] = []
    src_t = 0.0
    for i, (out_dur, speed) in enumerate(SEGMENTS):
        start = src_t
        end = src_t + out_dur * speed
        src_t = end
        vi, ai = f"v{i}", f"a{i}"
        v_labels.append(f"[{vi}]")
        a_labels.append(f"[{ai}]")
        if abs(speed - 1.0) < 1e-6:
            parts.append(
                f"[0:v]trim=start={start:.6f}:end={end:.6f},setpts=PTS-STARTPTS[{vi}]"
            )
            parts.append(
                f"[0:a]atrim=start={start:.6f}:end={end:.6f},asetpts=PTS-STARTPTS[{ai}]"
            )
        else:
            parts.append(
                f"[0:v]trim=start={start:.6f}:end={end:.6f},"
                f"setpts=(PTS-STARTPTS)/{speed:.6f}[{vi}]"
            )
            parts.append(
                f"[0:a]atrim=start={start:.6f}:end={end:.6f},asetpts=PTS-STARTPTS,"
                f"atempo={speed:.6f}[{ai}]"
            )
    n = len(SEGMENTS)
    concat_in = "".join(f"{v_labels[i]}{a_labels[i]}" for i in range(n))
    parts.append(f"{concat_in}concat=n={n}:v=1:a=1[vc][ac]")
    parts.append(f"[vc]fps={FPS},setpts=PTS-STARTPTS,format=yuv420p[vout]")
    parts.append(
        f"[ac]aformat=sample_fmts=fltp:channel_layouts=stereo,asetpts=PTS-STARTPTS[aout]"
    )
    return ";".join(parts)


def encode_motion(out: Path, scale: str | None, preset: str, crf: str) -> None:
    ff = ffmpeg_exe()
    fc = motion_av_filter()
    if scale:
        fc = fc.replace(
            ",format=yuv420p[vout]",
            f",{scale},format=yuv420p[vout]",
        )
    run(
        [
            ff,
            "-y",
            "-i",
            str(SRC),
            "-filter_complex",
            fc,
            "-map",
            "[vout]",
            "-map",
            "[aout]",
            "-t",
            f"{MOTION_DUR:.3f}",
            "-c:v",
            "libx264",
            "-preset",
            preset,
            "-crf",
            crf,
            "-pix_fmt",
            "yuv420p",
            "-r",
            str(FPS),
            "-c:a",
            "aac",
            "-b:a",
            "320k",
            "-ar",
            "44100",
            str(out),
        ]
    )


def extract_last_frame(video: Path, png: Path) -> None:
    ff = ffmpeg_exe()
    run(
        [
            ff,
            "-y",
            "-sseof",
            "-0.05",
            "-i",
            str(video),
            "-frames:v",
            "1",
            str(png),
        ]
    )


def build_hold_clip(png: Path, out: Path, size: str) -> None:
    """1s still from last frame, matching resolution."""
    ff = ffmpeg_exe()
    w, h = size.split("x")
    run(
        [
            ff,
            "-y",
            "-loop",
            "1",
            "-i",
            str(png),
            "-t",
            f"{HOLD_DUR:.3f}",
            "-vf",
            f"scale={w}:{h}:flags=lanczos,fps={FPS},format=yuv420p",
            "-c:v",
            "libx264",
            "-preset",
            "veryfast",
            "-crf",
            "18",
            "-pix_fmt",
            "yuv420p",
            "-r",
            str(FPS),
            "-an",
            str(out),
        ]
    )


def concat_videos(a: Path, b: Path, out: Path) -> None:
    ff = ffmpeg_exe()
    lst = WORK / "_concat_list.txt"
    lst.write_text(
        f"file '{a.resolve().as_posix()}'\nfile '{b.resolve().as_posix()}'\n",
        encoding="utf-8",
    )
    run(
        [
            ff,
            "-y",
            "-f",
            "concat",
            "-safe",
            "0",
            "-i",
            str(lst),
            "-c",
            "copy",
            str(out),
        ]
    )


def grade_fade_video(inp: Path, out: Path) -> None:
    ff = ffmpeg_exe()
    fade_st = TARGET_DUR - FADE_DUR
    run(
        [
            ff,
            "-y",
            "-i",
            str(inp),
            "-vf",
            f"{VGRADE},fade=t=out:st={fade_st:.3f}:d={FADE_DUR:.3f}",
            "-c:v",
            "libx264",
            "-preset",
            "fast",
            "-crf",
            "18",
            "-pix_fmt",
            "yuv420p",
            "-r",
            str(FPS),
            "-an",
            str(out),
        ]
    )


def build_full_audio(out: Path) -> None:
    """Same segment speeds as video + 1s continue + synced afade."""
    ff = ffmpeg_exe()
    parts: list[str] = []
    labels: list[str] = []
    src_t = 0.0
    for i, (out_dur, speed) in enumerate(SEGMENTS):
        start = src_t
        end = src_t + out_dur * speed
        src_t = end
        lab = f"a{i}"
        labels.append(f"[{lab}]")
        if abs(speed - 1.0) < 1e-6:
            parts.append(
                f"[0:a]atrim=start={start:.6f}:end={end:.6f},asetpts=PTS-STARTPTS[{lab}]"
            )
        else:
            parts.append(
                f"[0:a]atrim=start={start:.6f}:end={end:.6f},asetpts=PTS-STARTPTS,"
                f"atempo={speed:.6f}[{lab}]"
            )
    hold_start = src_t
    hold_end = src_t + HOLD_DUR
    parts.append(
        f"[0:a]atrim=start={hold_start:.6f}:end={hold_end:.6f},asetpts=PTS-STARTPTS[ah]"
    )
    labels.append("[ah]")
    n = len(labels)
    parts.append(f"{''.join(labels)}concat=n={n}:v=0:a=1[ac]")
    fade_st = TARGET_DUR - FADE_DUR
    parts.append(
        f"[ac]afade=t=out:st={fade_st:.6f}:d={FADE_DUR:.6f},"
        f"atrim=0:{TARGET_DUR:.6f},asetpts=PTS-STARTPTS,"
        f"aformat=sample_fmts=fltp:channel_layouts=stereo[aout]"
    )
    run(
        [
            ff,
            "-y",
            "-i",
            str(SRC),
            "-filter_complex",
            ";".join(parts),
            "-map",
            "[aout]",
            "-c:a",
            "aac",
            "-b:a",
            "320k",
            "-ar",
            "44100",
            str(out),
        ]
    )


def mux(video: Path, audio: Path, out: Path) -> None:
    ff = ffmpeg_exe()
    run(
        [
            ff,
            "-y",
            "-i",
            str(video),
            "-i",
            str(audio),
            "-map",
            "0:v:0",
            "-map",
            "1:a:0",
            "-c:v",
            "copy",
            "-c:a",
            "aac",
            "-b:a",
            "320k",
            "-ar",
            "44100",
            "-t",
            f"{TARGET_DUR:.3f}",
            "-movflags",
            "+faststart",
            str(out),
        ]
    )


def count_video_frames(path: Path) -> tuple[int, float]:
    ff = ffmpeg_exe()
    proc = subprocess.run(
        [ff, "-i", str(path), "-map", "0:v:0", "-c", "copy", "-f", "null", "-"],
        capture_output=True,
        text=True,
    )
    frames = 0
    time_s = 0.0
    for line in (proc.stderr or "").splitlines():
        if "frame=" in line and "time=" in line:
            try:
                part = line[line.rfind("frame=") :]
                frames = int(part.split("fps")[0].replace("frame=", "").strip())
            except ValueError:
                pass
            try:
                tpart = (
                    line[line.rfind("time=") :]
                    .split("bitrate")[0]
                    .replace("time=", "")
                    .strip()
                )
                h, m, s = tpart.split(":")
                time_s = int(h) * 3600 + int(m) * 60 + float(s)
            except ValueError:
                pass
    return frames, time_s


def assert_av_lock(path: Path) -> None:
    frames, vtime = count_video_frames(path)
    print(f"verify {path.name}: frames={frames} vtime={vtime:.3f}s", flush=True)
    min_frames = int(TARGET_DUR * FPS) - 10
    if frames < min_frames or vtime < TARGET_DUR - 0.15:
        raise SystemExit(
            f"A/V lock failed: video too short (frames={frames}, time={vtime:.3f}, "
            f"expected ~{TARGET_DUR:.1f}s)."
        )


def summarize(path: Path) -> None:
    ff = ffmpeg_exe()
    proc = subprocess.run([ff, "-i", str(path)], capture_output=True, text=True)
    print(f"--- {path.name} ---", flush=True)
    for line in (proc.stderr or "").splitlines():
        if "Duration" in line or "Stream" in line:
            print(line, flush=True)


def build_package(out: Path, scale: str | None, preset: str, crf: str, tag: str) -> None:
    motion = WORK / f"_motion_{tag}.mp4"
    last = WORK / f"_last_{tag}.png"
    hold = WORK / f"_hold_{tag}.mp4"
    joined = WORK / f"_joined_{tag}.mp4"
    graded = WORK / f"_graded_{tag}.mp4"
    audio = WORK / f"_audio_{tag}.m4a"

    print(f"\n=== motion encode ({tag}) ===\n", flush=True)
    encode_motion(motion, scale=scale, preset=preset, crf=crf)

    print(f"\n=== freeze hold ({tag}) ===\n", flush=True)
    extract_last_frame(motion, last)
    # resolve size from motion via ffmpeg -i
    ff = ffmpeg_exe()
    probe = subprocess.run([ff, "-i", str(motion)], capture_output=True, text=True)
    size = "1920x1080"
    for line in probe.stderr.splitlines():
        if "Video:" in line and "x" in line:
            # e.g. 1920x1080
            import re

            m = re.search(r"(\d{3,5})x(\d{3,5})", line)
            if m:
                size = f"{m.group(1)}x{m.group(2)}"
                break
    build_hold_clip(last, hold, size)
    concat_videos(motion, hold, joined)

    print(f"\n=== grade + fade ({tag}) ===\n", flush=True)
    grade_fade_video(joined, graded)

    print(f"\n=== audio 40s ({tag}) ===\n", flush=True)
    build_full_audio(audio)

    print(f"\n=== mux ({tag}) ===\n", flush=True)
    mux(graded, audio, out)
    assert_av_lock(out)
    summarize(out)


def main(argv: list[str] | None = None) -> None:
    argv = list(sys.argv[1:] if argv is None else argv)
    preview_only = "--preview-only" in argv
    master_only = "--master-only" in argv

    if not SRC.exists():
        raise SystemExit(f"missing source: {SRC}")
    WORK.mkdir(parents=True, exist_ok=True)

    motion_src, hold_end = source_span()
    print(
        f"target={TARGET_DUR}s motion_out={MOTION_DUR}s "
        f"motion_src={motion_src:.3f}s hold_audio_end={hold_end:.3f}s",
        flush=True,
    )

    if not master_only:
        build_package(
            PREVIEW,
            scale="scale=1920:1080:flags=lanczos",
            preset="veryfast",
            crf="20",
            tag="p1080",
        )
        # standalone audio copy for review
        run([ffmpeg_exe(), "-y", "-i", str(PREVIEW), "-vn", "-c:a", "copy", str(AUDIO)])
        summarize(AUDIO)

    if not preview_only:
        build_package(MASTER, scale=None, preset="fast", crf="18", tag="u4k")

    print("\nDone.", flush=True)
    for p in (PREVIEW, AUDIO, MASTER):
        if p.exists():
            print(f"  {p}")


if __name__ == "__main__":
    main()
