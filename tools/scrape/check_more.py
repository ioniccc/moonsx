"""Check extra candidate URLs for 8 new frames."""
import urllib.request
from io import BytesIO
from PIL import Image

CANDIDATES = [
    ("cut8", "https://cimg.kgl-systems.io/camion/files/dengeki/75483/a32984ca50789601dca0a4271f8b60be9.jpg"),
    ("cut9", "https://cimg.kgl-systems.io/camion/files/dengeki/75483/a31fd3ab814812f7df32bf6cd3e8b0472.jpg"),
    ("cut10", "https://cimg.kgl-systems.io/camion/files/dengeki/75483/a34bc62f70805f3eeada44835c6ff6d93.jpg"),
    ("pv5", "https://www.animatetimes.com/wp-content/uploads/2026/07/c62d3f860351a1b1c747850999521fc96a605175d29c48_17788246_3a99e37aef426687bb2309bc2d246d5fdc148890.jpg"),
    ("pv2", "https://www.animatetimes.com/wp-content/uploads/2026/07/a8fdc80acdd32dd99f1800692f4c4d456a6c44b12d5984_52931155_650707f1a2842fc9ee383a0862f0d5166ee6c638.png"),
    ("aug1", "https://www.animatetimes.com/wp-content/uploads/2026/08/15163df5fe0f24a24ac21268191d21186a703493b30644_87171567_42d0b21645c19da5d2ff2899d1530be0df55b43a.jpg"),
    ("aug2", "https://www.animatetimes.com/wp-content/uploads/2026/08/951ecf7b4ec08818ad2951d38a4ee5056a706376551525_89423156_11c57f85d226a723d25644110352c6570c3279fb.jpg"),
    ("aug3", "https://www.animatetimes.com/wp-content/uploads/2026/08/0af199e934c12f8879613e41372a38816a7026b3bc8b56_73034865_76c9f780fe92856cd43f5fc21e4cec8ee9216ec9.jpg"),
    ("aug4", "https://www.animatetimes.com/wp-content/uploads/2026/07/b9dfab03148cb2dd005500c0f219d5606a6ad85c0a23b3_07797016_9c652f707dc4fafce7e89a8c75f67aeb8071d9dc.jpg"),
    ("aug5", "https://www.animatetimes.com/wp-content/uploads/2026/08/8a9102513ed398c8f3866ebb03bd48776a7083ec965f85_69460120_df8492627d8233c3482d80c604215e5c923886cd.jpg"),
    ("aug6", "https://www.animatetimes.com/wp-content/uploads/2026/08/505e5f6964d9224a58a63aa81445f06e6a70085e29e7a6_24797134_921b705fc51780f1af614fb18819515cfdb6f181.jpg"),
    ("aug7", "https://www.animatetimes.com/wp-content/uploads/2026/07/11c6c4bbe125e63d7fcd93091250b71d6a6c295e2dbc94_37015186_9781517bb2c72ed5c4c71d908b7b5929e9d8ee5d.jpg"),
    ("aug8", "https://www.animatetimes.com/wp-content/uploads/2026/07/05c4c3f4ca54132926d5bf3a93a1f5d16a6704bf235c33_80317584_830b4d62eb76cc368398d774b509342d32abd7c1.jpg"),
    ("aug9", "https://www.animatetimes.com/wp-content/uploads/2026/07/c80860b45bd645948573f83cfe155f906a6998464b5652_41527135_d5892a1c1ba728617d75e0a270fd747ba753ad36.jpg"),
    ("aug10", "https://www.animatetimes.com/wp-content/uploads/2026/07/37af23d5ab7a0c3920c7027f281467816a66ffff294337_82896132_6888b7596cb03b0770ce2febc2575aaef30bf8cc.jpg"),
    ("announce", "https://img2.animatetimes.com/2025/07/3866051f464ad934d508bdfa7b8de8526879cbd4b02b62_34090504_2ff190764761f44b4ac23a578c11ee25300bac0e.jpg"),
    ("img06", "https://img2.animatetimes.com/2026/06/7e9701f8699eee125fa9a8da6fa7827f6a42202c84e179_72706161_6aad6330e3058da009b76c50ed3c68a26c10448e.png"),
    ("img05", "https://img2.animatetimes.com/2026/05/a0a7cafd156c85cf03afb049ec21d2926a192d5bddca38_21538491_b7b07ad7129817378479d79ea844c8b0d356fffa.png"),
    ("img06b", "https://img2.animatetimes.com/2026/06/c2c2ebab148d9fde12d0e56f918c67126a34d438ca62c5_15149552_e38a9bc493494807da195ada04436ae2cf02a159.png"),
    ("dec", "https://img2.animatetimes.com/2025/12/ea8e5aecc309f888689fd5d74a38357e696d951593efc1_52649821_d8dcaaf45fbf84bfc3c554f507630fd2669a93b0.jpg"),
    ("jul", "https://img2.animatetimes.com/2026/07/74e775b79f1bbbd1e3bd3e9da4750b356a68227c465af3_05589031_f588bb3c228da3b1e3eafb3900a70822cf3361ca.png"),
]

UA = {"User-Agent": "Mozilla/5.0"}
for name, url in CANDIDATES:
    try:
        data = urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=30).read()
        img = Image.open(BytesIO(data))
        print(f"{name:10} {img.size[0]:4}x{img.size[1]:<4}")
    except Exception as exc:
        print(f"{name:10} FAIL {exc}")
