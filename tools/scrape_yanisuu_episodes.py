import re
import urllib.request

PAGES = [
    "https://www.animatetimes.com/news/details.php?id=1782968716",
    "https://www.animatetimes.com/news/details.php?id=1783912441",
    "https://www.animatetimes.com/news/details.php?id=1784538604",
    "https://animatetimes.com/news/details.php?id=1784861268",
    "https://www.animatetimes.com/news/details.php?id=1785486699",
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
    imgs = re.findall(
        r"https?://(?:www\.)?(?:img2\.)?animatetimes\.com/[^\s\"'<>]+\.(?:jpg|jpeg|png|webp)",
        html,
        re.I,
    )
    ep = page.split("=")[-1]
    new = [u for u in imgs if u not in seen and "share" not in u and "no_image" not in u]
    print(f"\n# ep {ep}: {len(new)} new")
    for u in new:
        seen.add(u)
        print(u)
