"""Build moonsx v4 icon: left-tilted moon + vertical star at crescent mouth."""
from __future__ import annotations

import math
from collections import deque
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
V2 = Path(
    r"C:\Users\lizijian\.cursor\projects\c-Users-lizijian-Desktop-moonsx\assets\moonsx-icon-v2.png"
)
SOURCE = ROOT / "tools" / "icon" / "moonsx-icon-source.png"

S = 1024
MARGIN = int(S * 0.035)
RAD = int(S * 0.22)
ACCENT = (115, 189, 245, 255)
HI = (235, 248, 255)
LO = (70, 140, 200)
MID = (150, 205, 250)
PLATE0 = (12, 20, 32, 255)
PLATE1 = (32, 54, 80, 255)
OUT = (8, 11, 18, 255)
TILT = 32
SCALE = 0.86  # icon legibility; φ analysis reported separately
PHI = 1.6180339887
PHI_INV = 1 / PHI  # ≈ 0.618


def extract_mark(src: Image.Image) -> Image.Image:
    arr = np.asarray(src).astype(np.float32)
    lum = arr[:, :, :3].mean(axis=2)
    ys, xs = np.where(lum > 40)
    pad = 40
    mark = src.crop(
        (
            max(0, int(xs.min()) - pad),
            max(0, int(ys.min()) - pad),
            min(src.width, int(xs.max()) + pad + 1),
            min(src.height, int(ys.max()) + pad + 1),
        )
    )
    ma = np.asarray(mark).copy()
    ml = ma[:, :, :3].astype(np.float32).mean(axis=2)
    alpha = np.clip((ml - 8) / 35.0, 0, 1)
    alpha = np.where(ml > 45, np.maximum(alpha, 0.92), alpha)
    ma[:, :, 3] = (alpha * 255).astype(np.uint8)
    return Image.fromarray(ma, "RGBA")


def _label_components(solid: np.ndarray) -> tuple[np.ndarray, int, int]:
    h, w = solid.shape
    labels = np.zeros((h, w), dtype=np.int32)
    best_label, best_count, next_id = 0, 0, 0
    for y in range(h):
        for x in range(w):
            if not solid[y, x] or labels[y, x]:
                continue
            next_id += 1
            q = deque([(x, y)])
            labels[y, x] = next_id
            count = 0
            while q:
                cx, cy = q.popleft()
                count += 1
                for nx, ny in (
                    (cx - 1, cy),
                    (cx + 1, cy),
                    (cx, cy - 1),
                    (cx, cy + 1),
                    (cx - 1, cy - 1),
                    (cx + 1, cy - 1),
                    (cx - 1, cy + 1),
                    (cx + 1, cy + 1),
                ):
                    if 0 <= nx < w and 0 <= ny < h and solid[ny, nx] and not labels[ny, nx]:
                        labels[ny, nx] = next_id
                        q.append((nx, ny))
            if count > best_count:
                best_count = count
                best_label = next_id
    return labels, best_label, best_count


def keep_crescent_only(mark: Image.Image) -> Image.Image:
    """Remove baked-in star: hard-threshold disconnect, keep largest, restore AA edge."""
    arr = np.asarray(mark).copy()
    # Hard core to detach star AA bridges
    hard = arr[:, :, 3] > 170
    labels, best_label, _ = _label_components(hard)
    core = labels == best_label

    # Dilate core a few px to recover soft moon edge, without reclaiming distant star
    core_img = Image.fromarray((core * 255).astype(np.uint8), mode="L")
    for _ in range(3):
        core_img = core_img.filter(ImageFilter.MaxFilter(3))
    keep = np.asarray(core_img) > 0

    # Also drop any remaining small bright islands outside keep
    soft = (arr[:, :, 3] > 40) & keep
    labels2, best2, _ = _label_components(soft)
    keep = labels2 == best2

    arr[~keep, :] = 0
    return Image.fromarray(arr, "RGBA")


def apply_moon_material(mark: Image.Image) -> Image.Image:
    ma = np.asarray(mark).astype(np.float32)
    alpha = ma[:, :, 3]
    rgb = ma[:, :, :3]
    mask_px = alpha > 40
    ys, xs = np.where(mask_px)
    if len(xs) == 0:
        return mark

    x0, x1 = float(xs.min()), float(xs.max())
    y0, y1 = float(ys.min()), float(ys.max())
    nx = (xs - x0) / max(1.0, x1 - x0)
    ny = (ys - y0) / max(1.0, y1 - y0)
    shade = 0.35 + 0.50 * (1.0 - nx) + 0.28 * (1.0 - ny)
    shade = np.clip(shade, 0.28, 1.0)
    for i in range(3):
        rgb[ys, xs, i] = LO[i] * (1.0 - shade) + HI[i] * shade
    ma[:, :, :3] = rgb
    mark = Image.fromarray(ma.astype(np.uint8), "RGBA")

    w, h = mark.size
    spec = Image.new("RGBA", mark.size, (0, 0, 0, 0))
    sd = ImageDraw.Draw(spec)
    for i in range(12):
        sd.ellipse(
            [
                int(w * 0.03),
                int(h * (0.05 + i * 0.016)),
                int(w * 0.62),
                int(h * (0.30 + i * 0.016)),
            ],
            fill=(255, 255, 255, max(6, 22 - i)),
        )
    spec = spec.filter(ImageFilter.GaussianBlur(max(2, w // 32)))
    sa = np.asarray(spec).astype(np.float32)
    sa[:, :, 3] *= np.asarray(mark)[:, :, 3] / 255.0
    mark = Image.alpha_composite(mark, Image.fromarray(sa.astype(np.uint8), "RGBA"))

    edge = mark.split()[-1]
    rim = ImageChops.subtract(
        edge.filter(ImageFilter.MaxFilter(5)),
        edge.filter(ImageFilter.MinFilter(3)),
    )
    rim = rim.point(lambda p: min(255, int(p * 2.1)))
    rim_col = Image.new("RGBA", mark.size, (*HI, 0))
    rim_col.putalpha(rim)
    return Image.alpha_composite(mark, rim_col)


def simple_vertical_star(size: int, cx: float, cy: float, radius: float) -> Image.Image:
    """Minimal upright spark — single solid shape, no extra layers."""
    layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    # N/S longer, short E/W — clean vertical spark
    pts = [
        (cx, cy - radius),
        (cx + radius * 0.22, cy - radius * 0.22),
        (cx + radius * 0.55, cy),
        (cx + radius * 0.22, cy + radius * 0.22),
        (cx, cy + radius),
        (cx - radius * 0.22, cy + radius * 0.22),
        (cx - radius * 0.55, cy),
        (cx - radius * 0.22, cy - radius * 0.22),
    ]
    ImageDraw.Draw(layer).polygon(pts, fill=(*HI, 255))
    return layer


def build() -> Image.Image:
    src = Image.open(V2).convert("RGBA")
    moon = keep_crescent_only(extract_mark(src))
    moon = apply_moon_material(moon)
    moon = moon.rotate(TILT, resample=Image.Resampling.BICUBIC, expand=True, fillcolor=(0, 0, 0, 0))
    moon = moon.crop(moon.split()[-1].getbbox())

    # Plate
    plate = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    pd = ImageDraw.Draw(plate)
    for y in range(MARGIN, S - MARGIN):
        t = (y - MARGIN) / max(1, S - 2 * MARGIN)
        c = tuple(int(PLATE0[i] * (1 - t) + PLATE1[i] * t) for i in range(3)) + (255,)
        pd.line([(MARGIN, y), (S - MARGIN - 1, y)], fill=c)

    mask = Image.new("L", (S, S), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        [MARGIN, MARGIN, S - MARGIN - 1, S - MARGIN - 1], radius=RAD, fill=255
    )
    img = Image.new("RGBA", (S, S), OUT)
    img.paste(plate, (0, 0), mask)

    vig = Image.new("L", (S, S), 0)
    ImageDraw.Draw(vig).ellipse(
        [int(S * 0.06), int(S * 0.06), int(S * 0.94), int(S * 0.94)], fill=255
    )
    vig = Image.eval(vig.filter(ImageFilter.GaussianBlur(int(S * 0.13))), lambda p: 255 - p)
    dark = Image.new("RGBA", (S, S), (0, 0, 0, 110))
    dark.putalpha(Image.eval(vig, lambda p: int(p * 0.65)))
    img = Image.alpha_composite(
        img, Image.composite(dark, Image.new("RGBA", (S, S), (0, 0, 0, 0)), mask)
    )

    wash = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(wash).ellipse(
        [int(S * 0.12), int(S * 0.14), int(S * 0.88), int(S * 0.86)],
        fill=(80, 155, 215, 110),
    )
    wash = wash.filter(ImageFilter.GaussianBlur(int(S * 0.08)))
    img = Image.alpha_composite(
        img, Image.composite(wash, Image.new("RGBA", (S, S), (0, 0, 0, 0)), mask)
    )

    # Moon centered
    target = int((S - 2 * MARGIN) * SCALE)
    mw, mh = moon.size
    sc = target / max(mw, mh)
    nw, nh = int(mw * sc), int(mh * sc)
    moon_r = moon.resize((nw, nh), Image.Resampling.LANCZOS)
    moon_r = ImageEnhance.Contrast(moon_r).enhance(1.08)

    sh = moon_r.split()[-1].point(lambda p: int(p * 0.5)).filter(ImageFilter.GaussianBlur(16))
    shadow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    mx = (S - nw) // 2
    my = (S - nh) // 2
    shadow.paste(
        Image.merge("RGBA", (Image.new("L", (nw, nh), 0),) * 3 + (sh,)),
        (mx + 10, my + 14),
    )
    img = Image.alpha_composite(img, shadow)

    tmp = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    tmp.paste(moon_r, (mx, my), moon_r)
    img = Image.alpha_composite(img, tmp)

    # Star at midpoint of the line joining the two crescent tips
    tip_a, tip_b = find_crescent_tips(moon_r)
    star_cx = mx + (tip_a[0] + tip_b[0]) / 2
    star_cy = my + (tip_a[1] + tip_b[1]) / 2
    tip_span = math.hypot(tip_a[0] - tip_b[0], tip_a[1] - tip_b[1])
    star_r = max(18.0, min(tip_span * 0.09, min(nw, nh) * 0.07))
    star = simple_vertical_star(S, star_cx, star_cy, star_r)
    img = Image.alpha_composite(img, star)

    final = Image.new("RGBA", (S, S), OUT)
    final.paste(img, (0, 0), mask)
    fd = ImageDraw.Draw(final)
    fd.rounded_rectangle(
        [MARGIN + 5, MARGIN + 5, S - MARGIN - 8, S - MARGIN - 8],
        radius=max(4, RAD - 4),
        outline=(200, 230, 255, 55),
        width=2,
    )
    fd.rounded_rectangle(
        [MARGIN + 8, MARGIN + 10, S - MARGIN - 4, S - MARGIN - 4],
        radius=max(4, RAD - 3),
        outline=(0, 0, 0, 100),
        width=3,
    )
    fd.rounded_rectangle(
        [MARGIN, MARGIN, S - MARGIN - 1, S - MARGIN - 1],
        radius=RAD,
        outline=ACCENT,
        width=max(7, S // 96),
    )

    report_golden_ratio(
        final,
        moon_box=(mx, my, nw, nh),
        star_pos=(star_cx, star_cy),
        tips=(tip_a, tip_b),
    )
    return final


def find_crescent_tips(moon_img: Image.Image) -> tuple[tuple[float, float], tuple[float, float]]:
    """Horn tips for left-tilted crescent (opening upper-right).

    From the outer belly (leftmost), the two tips are the farthest silhouette
    points that also stay far from each other — typically top horn + right horn.
    """
    solid = np.asarray(moon_img)[:, :, 3] > 40
    ys, xs = np.where(solid)
    h, w = solid.shape
    if len(xs) < 10:
        return (w * 0.70, h * 0.12), (w * 0.92, h * 0.55)

    i_left = int(np.argmin(xs))
    lx, ly = float(xs[i_left]), float(ys[i_left])
    d_belly = (xs.astype(np.float64) - lx) ** 2 + (ys.astype(np.float64) - ly) ** 2
    i1 = int(np.argmax(d_belly))
    t1 = (float(xs[i1]), float(ys[i1]))

    d1 = (xs.astype(np.float64) - t1[0]) ** 2 + (ys.astype(np.float64) - t1[1]) ** 2
    score = d_belly * d1
    near = d1 < (0.22 * max(w, h)) ** 2
    score[near] = 0
    i2 = int(np.argmax(score))
    t2 = (float(xs[i2]), float(ys[i2]))

    if t1[1] > t2[1]:
        t1, t2 = t2, t1
    return t1, t2


def report_golden_ratio(
    img: Image.Image,
    moon_box: tuple[int, int, int, int],
    star_pos: tuple[float, float],
    tips: tuple[tuple[float, float], tuple[float, float]],
) -> None:
    """Print how close layout is to φ divisions (does not alter pixels)."""
    mx, my, nw, nh = moon_box
    sx, sy = star_pos
    inner = S - 2 * MARGIN
    moon_fill = max(nw, nh) / inner
    # Ideal subject span often near φ^-1 of frame
    fill_err = abs(moon_fill - PHI_INV) / PHI_INV

    # Golden section lines in full canvas
    g1, g2 = S * (1 - PHI_INV), S * PHI_INV  # ≈ 0.382S, 0.618S
    # Star normalized position
    snx, sny = sx / S, sy / S
    # Distance to nearest golden intersections (4 crossings of g1/g2)
    crosses = [(g1, g1), (g1, g2), (g2, g1), (g2, g2)]
    # Prefer upper-right style intersections for this motif
    preferred = [(g2, g1), (g2, g2)]  # (0.618, 0.382) and (0.618, 0.618)
    star_err = min(math.hypot(sx - x, sy - y) / S for x, y in preferred)

    tip_a, tip_b = tips
    tip_mid_x = (tip_a[0] + tip_b[0]) / 2 / nw if nw else 0
    tip_mid_y = (tip_a[1] + tip_b[1]) / 2 / nh if nh else 0

    print("--- golden ratio check ---")
    print(f"phi = {PHI:.3f}, 1/phi = {PHI_INV:.3f}")
    print(f"moon fill of inner plate: {moon_fill:.3f} (ideal ~{PHI_INV:.3f}, err {fill_err*100:.1f}%)")
    print(f"star canvas pos: ({snx:.3f}, {sny:.3f})")
    print(f"nearest UR golden point err: {star_err*100:.1f}% of canvas")
    print(f"tip midpoint in moon bbox: ({tip_mid_x:.3f}, {tip_mid_y:.3f})")
    # Rim / margin vs golden
    margin_ratio = MARGIN / S
    print(f"outer margin/S: {margin_ratio:.3f} (loose ref, not critical)")
    if fill_err < 0.12 and star_err < 0.08:
        print("verdict: close to golden composition")
    elif fill_err < 0.25 and star_err < 0.12:
        print("verdict: roughly harmonious; moon a bit large or star slightly off φ-point")
    else:
        print("verdict: not aligned with golden section (mainly moon scale / star grid)")


def export_from_master(master: Image.Image) -> None:
    icon_dir = ROOT / "tools" / "icon"
    preview = ROOT / "preview"
    icon_dir.mkdir(exist_ok=True)
    master.save(SOURCE, format="PNG", optimize=True)

    def export(size: int, path: Path, sharpen: bool = False) -> None:
        out = master.resize((size, size), Image.Resampling.LANCZOS)
        if sharpen and size <= 64:
            out = out.filter(ImageFilter.UnsharpMask(radius=1.0, percent=120, threshold=2))
        out.save(path, format="PNG", optimize=True)
        print(f"wrote {path.relative_to(ROOT)} {size}")

    export(512, icon_dir / "moonsx-icon-512.png")
    export(256, icon_dir / "moonsx-icon-256.png")
    export(64, icon_dir / "moonsx-icon.png", sharpen=True)
    export(256, preview / "moonsx-icon-256.png")
    export(64, preview / "moonsx-icon.png", sharpen=True)

    tga = master.resize((64, 64), Image.Resampling.LANCZOS)
    tga = tga.filter(ImageFilter.UnsharpMask(radius=1.0, percent=125, threshold=2))
    tga.save(ROOT / "moonsx.tga", format="TGA")
    print("TGA ok")

    imgs = []
    for s in (16, 32, 48, 64, 128, 256):
        im = master.resize((s, s), Image.Resampling.LANCZOS)
        if s <= 64:
            im = im.filter(ImageFilter.UnsharpMask(radius=1.0, percent=120, threshold=2))
        imgs.append(im)
    imgs[-1].save(
        icon_dir / "moonsx-icon.ico",
        format="ICO",
        sizes=[(im.width, im.height) for im in imgs],
        append_images=imgs[:-1],
    )
    print("ICO ok")

    dist = ROOT / "dist" / "moonsx"
    if dist.exists():
        import shutil

        shutil.copy2(ROOT / "moonsx.tga", dist / "moonsx.tga")
        print("synced dist")


def main() -> None:
    master = build()
    export_from_master(master)
    print("v4 star: vertical at moon mouth")


if __name__ == "__main__":
    main()
