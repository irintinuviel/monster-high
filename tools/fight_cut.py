"""Wycina zielone tło z obrazków do walki (Gemini) i zapisuje je w art/ui/trial/fight/.
Użycie: python tools/fight_cut.py <folder z DRA_WING / DRA_MASK / DRA_BAT / DRA_DEFEAT / DRA_EVIL>"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage

SRC = Path(sys.argv[1])
OUT = Path(__file__).resolve().parent.parent / "art/ui/trial/fight"


def key(path):
    a = np.asarray(Image.open(path).convert("RGB")).astype(float)
    bg = np.median(np.concatenate([a[:8].reshape(-1, 3), a[-8:].reshape(-1, 3)]), axis=0)
    ex = a[..., 1] - np.maximum(a[..., 0], a[..., 2])
    k = ex / (bg[1] - max(bg[0], bg[2]))
    al = 1 - np.clip((k - 0.05) / 0.87, 0, 1)
    rgb = (a - bg * (1 - al[..., None])) / np.maximum(al[..., None], 0.05)
    rgb = np.clip(rgb, 0, 255)
    rgb[..., 1] = np.minimum(rgb[..., 1], np.maximum(rgb[..., 0], rgb[..., 2]))      # bez zielonej poświaty
    lab, n = ndimage.label(al > 0.1)                       # okruchy i znak wodny precz
    if n > 1:
        sz = ndimage.sum(np.ones_like(lab), lab, range(1, n + 1))
        print(path.name, "kawałki:", sorted(map(int, sz))[::-1][:6])
        al[lab != 1 + int(np.argmax(sz))] = 0
    # kolor tuż za krawędzią, żeby skalowanie nie dawało ciemnych obwódek
    idx = ndimage.distance_transform_edt(al < 0.5, return_distances=False, return_indices=True)
    rgb = np.where((al < 0.02)[..., None], rgb[idx[0], idx[1]], rgb)
    return Image.fromarray(np.dstack([rgb, al * 255]).round().astype(np.uint8), "RGBA")


def crop(im, pad=6):
    b = im.getchannel("A").point(lambda v: 255 if v > 8 else 0).getbbox()
    print("  kadr", b)
    return im.crop((b[0] - pad, b[1] - pad, b[2] + pad, b[3] + pad))


def width(im, w):
    return im.resize((w, round(im.height * w / im.width)), Image.LANCZOS)


crop(key(SRC / "DRA_WING.jpeg")).save(OUT / "dra_wing.png")
width(crop(key(SRC / "DRA_MASK.jpeg")), 560).save(OUT / "dra_mask.png")
width(crop(key(SRC / "DRA_BAT.jpeg")), 340).save(OUT / "dra_bat.png")
Image.open(SRC / "DRA_EVIL.png").convert("RGBA").save(OUT / "dra_evil.png")
# klęcząca postać na płótnie, które daje jej tę samą wielkość głowy co stojącej
d = crop(key(SRC / "DRA_DEFEAT.jpeg"))
c = Image.new("RGBA", (900, 1592))
c.paste(d, ((900 - d.width) // 2, (1592 - d.height) // 2))
c.save(OUT / "dra_defeat.png")
