import re
import urllib.request

PAGES = [
    "https://animatetimes.com/news/details.php?id=1752811034",
    "https://dengekionline.com/article/202605/75483",
    "https://spice.eplus.jp/articles/340901",
    "https://eeo.today/media/2026/01/16/303875/",
]

UA = {"User-Agent": "Mozilla/5.0"}
seen = set()
for page in PAGES:
    try:
        html = urllib.request.urlopen(
            urllib.request.Request(page, headers=UA), timeout=25
        ).read().decode("utf-8", "replace")
    except Exception as exc:
        print("FAIL", page, exc)
        continue
    for u in re.findall(
        r"https?://[^\s\"'<>]+\.(?:jpg|jpeg|png|webp)(?:\?[^\s\"'<>]*)?",
        html,
        re.I,
    ):
        if any(
            x in u.lower()
            for x in ("icon", "logo", "banner", "share", "no_image", "android-chrome")
        ):
            continue
        ok = (
            "img2.animatetimes.com/2025/07" in u
            or "img2.animatetimes.com/2026/06" in u
            or "img2.animatetimes.com/2026/07" in u
            or "www.animatetimes.com/wp-content/uploads/2026/07" in u
            or "cimg.kgl-systems.io/camion/files/dengeki/75483" in u
            or "cimg.kgl-systems.io/camion/files/75483/" in u
            or "spice.eplus.jp/images/" in u
        )
        if ok and u not in seen:
            seen.add(u)
            print(u)
