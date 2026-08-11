"""Build moonsx icon, Apple-style: flat squircle, minimal crescent + single star.

CurseForge 上传规则对齐：非纯色/渐变底、无游戏 logo、无商标、无 NSFW。
设计取向（Apple HIG + 低对比）：
  · 深空蓝灰底带极轻天光晕，不做硬渐变/纯色
  · 冷白月牙 + 微月海，单颗小星；无文字/无商标
  · 连续圆角 squircle，主体居中
"""
from __future__ import annotations

from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
S = 1024
MARGIN = int(S * 0.045)
RAD = int(S * 0.225)  # iOS-like squircle

BG_TOP = (44, 52, 72, 255)     # 深空蓝灰
BG_BOTTOM = (26, 30, 44, 255)
MOON = (238, 240, 246, 255)    # 冷白（降一点，避免过曝）
MOON_SHADE = (200, 206, 224, 255)
STAR = (255, 250, 235, 255)    # 暖白星点


def squircle_mask(size: int, margin: int, radius: int) -> Image.Image:
    m = Image.new("L", (size, size), 0)
    ImageDraw.Draw(m).rounded_rectangle(
        [margin, margin, size - margin - 1, size - margin - 1],
        radius=radius,
        fill=255,
    )
    return m


def bg_plate(size: int, margin: int) -> Image.Image:
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for y in range(margin, size - margin):
        t = (y - margin) / max(1, size - 2 * margin)
        c = tuple(int(BG_TOP[i] * (1 - t) + BG_BOTTOM[i] * t) for i in range(3)) + (255,)
        d.line([(margin, y), (size - margin - 1, y)], fill=c)
    # 天光晕：冷蓝微光，避免底面像纯色/渐变
    glow = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    ImageDraw.Draw(glow).ellipse(
        [int(size * 0.14), int(size * 0.04), int(size * 0.86), int(size * 0.66)],
        fill=(96, 130, 190, 26),
    )
    glow = glow.filter(ImageFilter.GaussianBlur(size // 14))
    return Image.alpha_composite(img, glow)


def crescent(size: int) -> Image.Image:
    """几何月牙：外圆 - 内切圆（右上偏移），再软化。"""
    layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)

    cx, cy = size * 0.50, size * 0.515
    r = size * 0.27
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=MOON)

    # 咬出月牙：内圆偏右上，形成左月
    r2 = r * 0.94
    ox, oy = r * 0.42, -r * 0.24
    d.ellipse([cx + ox - r2, cy + oy - r2, cx + ox + r2, cy + oy + r2], fill=(0, 0, 0, 0))

    # 用 alpha 复合真正“抠掉”内圆
    outer = Image.new("L", (size, size), 0)
    od = ImageDraw.Draw(outer)
    od.ellipse([cx - r, cy - r, cx + r, cy + r], fill=255)
    inner = Image.new("L", (size, size), 0)
    idr = ImageDraw.Draw(inner)
    idr.ellipse([cx + ox - r2, cy + oy - r2, cx + ox + r2, cy + oy + r2], fill=255)
    inner = inner.filter(ImageFilter.GaussianBlur(size // 220))
    alpha = Image.composite(Image.new("L", (size, size), 0), outer, inner.point(lambda p: 0 if p > 128 else 255))
    alpha = np.minimum(np.asarray(outer, dtype=np.int16) - np.asarray(inner, dtype=np.int16), 255)
    alpha = np.clip(alpha, 0, 255).astype(np.uint8)
    alpha_img = Image.fromarray(alpha, "L").filter(ImageFilter.GaussianBlur(size // 320))

    moon = Image.new("RGBA", (size, size), MOON)
    moon.putalpha(alpha_img)

    # 很轻的下侧月海阴影，避免纯白平面
    shade = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shade)
    sd.ellipse([cx - r * 0.72, cy + r * 0.10, cx + r * 0.10, cy + r * 0.78], fill=MOON_SHADE[:3] + (70,))
    shade = shade.filter(ImageFilter.GaussianBlur(size // 60))
    sh_a = np.asarray(shade).astype(np.float32)
    sh_a[:, :, 3] *= np.asarray(alpha_img, dtype=np.float32) / 255.0
    moon = Image.alpha_composite(moon, Image.fromarray(sh_a.astype(np.uint8), "RGBA"))

    layer = Image.alpha_composite(layer, moon)
    return layer


def four_point_star(size: int, cx: float, cy: float, radius: float) -> Image.Image:
    layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    w = radius * 0.30
    pts = [
        (cx, cy - radius),
        (cx + w, cy - w),
        (cx + radius, cy),
        (cx + w, cy + w),
        (cx, cy + radius),
        (cx - w, cy + w),
        (cx - radius, cy),
        (cx - w, cy - w),
    ]
    ImageDraw.Draw(layer).polygon(pts, fill=STAR)
    return layer.filter(ImageFilter.GaussianBlur(max(1, size // 512)))


def build_master() -> Image.Image:
    mask = squircle_mask(S, MARGIN, RAD)
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    img.paste(bg_plate(S, MARGIN), (0, 0), mask)

    img = Image.alpha_composite(img, crescent(S))

    # 星：更小、暖白，单点不喧宾夺主
    star = four_point_star(S, S * 0.615, S * 0.410, S * 0.046)
    img = Image.alpha_composite(img, star)

    final = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    final.paste(img, (0, 0), mask)
    return final


def export_all(master: Image.Image) -> None:
    icon_dir = ROOT / "tools" / "icon"
    preview = ROOT / "preview"
    icon_dir.mkdir(exist_ok=True)
    master.save(icon_dir / "moonsx-icon-apple-1024.png", format="PNG", optimize=True)

    def export(size: int, path: Path, sharpen: bool = False) -> None:
        out = master.resize((size, size), Image.Resampling.LANCZOS)
        if sharpen and size <= 64:
            out = out.filter(ImageFilter.UnsharpMask(radius=0.8, percent=110, threshold=2))
        out.save(path, format="PNG", optimize=True)
        print(f"wrote {path.relative_to(ROOT)} {size}")

    export(512, icon_dir / "moonsx-icon-512.png")
    export(256, icon_dir / "moonsx-icon-256.png")
    export(64, icon_dir / "moonsx-icon.png", sharpen=True)
    export(256, preview / "moonsx-icon-256.png")
    export(64, preview / "moonsx-icon.png", sharpen=True)

    tga = master.resize((64, 64), Image.Resampling.LANCZOS)
    tga = tga.filter(ImageFilter.UnsharpMask(radius=0.8, percent=115, threshold=2))
    tga.save(ROOT / "moonsx.tga", format="TGA")
    print("TGA ok")

    imgs = []
    for s in (16, 32, 48, 64, 128, 256):
        im = master.resize((s, s), Image.Resampling.LANCZOS)
        if s <= 64:
            im = im.filter(ImageFilter.UnsharpMask(radius=0.8, percent=110, threshold=2))
        imgs.append(im)
    imgs[-1].save(
        icon_dir / "moonsx-icon.ico",
        format="ICO",
        sizes=[(im.width, im.height) for im in imgs],
        append_images=imgs[:-1],
    )
    print("ICO ok")


def main() -> None:
    export_all(build_master())
    print("apple-style icon built")


if __name__ == "__main__":
    main()
