import re
import urllib.request

url = "https://natalie.mu/comic/news/661566"
html = urllib.request.urlopen(
    urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"}),
    timeout=30,
).read().decode("utf-8", "replace")

for u in sorted(set(re.findall(r"https://ogimg\.natalie\.mu/[^\s\"'<>]+", html))):
    print(u)
