"""Fetch yanisuu image URLs from news pages."""
import re
import urllib.request

PAGES = [
    "https://spice.eplus.jp/articles/340901",
    "https://animatetimes.com/news/details.php?id=1752811034",
    "https://eeo.today/media/2026/01/16/303875/",
    "https://natalie.mu/comic/news/661566",
    "https://natalie.mu/comic/anime/1430",
    "https://dengekionline.com/article/202507/47593",
    "https://dengekionline.com/article/202605/75483",
]

UA = {"User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36"}


def fetch(url: str) -> str:
    req = urllib.request.Request(url, headers=UA)
    with urllib.request.urlopen(req, timeout=25) as resp:
        return resp.read().decode("utf-8", "replace")


def main() -> None:
    seen = set()
    for page in PAGES:
        try:
            html = fetch(page)
        except Exception as exc:
            print("FAIL", page, exc)
            continue
        for u in re.findall(r"https?://[^\s\"'<>]+\.(?:jpg|jpeg|png|webp)(?:\?[^\s\"'<>]*)?", html, re.I):
            u = u.split("?")[0] if "thumb" not in u else u
            if any(x in u.lower() for x in ("icon", "logo", "banner", "avatar", "1x1", "spacer")):
                continue
            if u not in seen:
                seen.add(u)
                print(u)


if __name__ == "__main__":
    main()
