"""Quick-check candidate image URLs."""
import urllib.request
from io import BytesIO
from PIL import Image

CANDIDATES = [
    ("announce", "https://img2.animatetimes.com/2025/07/3866051f464ad934d508bdfa7b8de8526879cbd4b02b62_34090504_2ff190764761f44b4ac23a578c11ee25300bac0e.jpg"),
    ("author", "https://img2.animatetimes.com/2025/07/20be57fe91e97c6148f818c4ed968ce36879cecbceffe9_30381989_15424d104cf58e3f5a86892c726526fd74138a07.jpg"),
    ("logo", "https://img2.animatetimes.com/2025/07/b5950b52be7c39e346560b7bddf89a3b6879cedd372562_49280718_df72e53b03bb8733cee6c546597b4d0b9e0c91b0.jpg"),
    ("kv_dengeki", "https://cimg.kgl-systems.io/camion/files/75483/thumbnail_iosu.jpg?x=1280"),
    ("cut1", "https://cimg.kgl-systems.io/camion/files/dengeki/75483/a8ce5ac2686a8afb8fe4371fac7967b5b.jpg"),
    ("cut2", "https://cimg.kgl-systems.io/camion/files/dengeki/75483/a79260cff125dac470d9e32aa221695f8.jpg"),
    ("cut3", "https://cimg.kgl-systems.io/camion/files/dengeki/75483/a593a7b17e3677d35190800ab8a704f7b.jpg"),
    ("cut4", "https://cimg.kgl-systems.io/camion/files/dengeki/75483/a5036a0c4b11e60de9202602e25315d3a.jpg"),
    ("cut5", "https://cimg.kgl-systems.io/camion/files/dengeki/75483/ac13ee4df3cd5bfe20aeb077bd90edf23.jpg"),
    ("cut6", "https://cimg.kgl-systems.io/camion/files/dengeki/75483/abd11c632086bc0b46505f899e0e900ca.jpg"),
    ("cut7", "https://cimg.kgl-systems.io/camion/files/dengeki/75483/a34bc62f70805f3eeada44835c6ff6d93.jpg"),
    ("pv1", "https://www.animatetimes.com/wp-content/uploads/2026/07/fc9fad41f687efec899252b55b8fa2da6a6c60a49a4643_97991691_4638127348fa67a5502a10bf83f9d168597ca99f.jpg"),
    ("pv2", "https://www.animatetimes.com/wp-content/uploads/2026/07/a8fdc80acdd32dd99f1800692f4c4d456a6c44b12d5984_52931155_650707f1a2842fc9ee383a0862f0d5166ee6c638.png"),
    ("pv3", "https://www.animatetimes.com/wp-content/uploads/2026/07/af9050363e39e1456fad8f6f92d456656a685148e33023_26306746_250bb86f95ad59159dbba5f1f22985c55159dfbd.jpg"),
    ("pv4", "https://www.animatetimes.com/wp-content/uploads/2026/07/0a7db3e2a9d564b17c4d92a2a85307586a62d4684c2de1_08171728_7d17b938a932dcb2d0de3154bf82336027eb5d4d.jpg"),
    ("pv5", "https://www.animatetimes.com/wp-content/uploads/2026/07/c62d3f860351a1b1c747850999521fc96a605175d29c48_17788246_3a99e37aef426687bb2309bc2d246d5fdc148890.jpg"),
]

UA = {"User-Agent": "Mozilla/5.0"}

for name, url in CANDIDATES:
    try:
        data = urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=30).read()
        img = Image.open(BytesIO(data))
        print(f"{name:12} {img.size[0]:4}x{img.size[1]:<4} mode={img.mode}")
    except Exception as exc:
        print(f"{name:12} FAIL {exc}")
