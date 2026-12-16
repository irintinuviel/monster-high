"""Monochromatyczne skulettes na mapę (pokoje w akademiku): bez kolorowego koła w tle,
czaszka w dwóch kolorach mapy. art/ui/skulettes/*.png -> art/ui/skulettes_mono/*.png"""
import os, numpy as np
from PIL import Image
from scipy import ndimage as nd

GAME = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC, DST = os.path.join(GAME, "art/ui/skulettes"), os.path.join(GAME, "art/ui/skulettes_mono")
INK, PALE = np.array([46, 18, 66.]), np.array([246, 238, 252.])
os.makedirs(DST, exist_ok=True)
AREA = 104.0
CANVAS = 180
# ręczna poprawka dla skulette, których powierzchnia myli (Spectra ma półprzezroczysty,
# zanikający dół - liczy się jako mniejsza i wychodzi za duża)
SCALE = {"Spectra.png": 0.86}

for f in sorted(os.listdir(SRC)):
    if not f.endswith(".png"):
        continue
    a = np.asarray(Image.open(os.path.join(SRC, f)).convert("RGBA")).astype(float)
    A = a[..., 3]
    lum = (a[..., 0] * .299 + a[..., 1] * .587 + a[..., 2] * .114) / 255
    dark = (lum < 0.3) & (A > 0)
    lab, n = nd.label((A > 0) & ~dark)
    outside = nd.binary_dilation(A == 0, iterations=3)
    bg = np.isin(lab, np.unique(lab[outside & (lab > 0)]))
    bg &= lab > 0
    keep = (A > 0) & ~bg
    # obrys tła koła (ciemny pierścień przy krawędzi) też precz
    ring = dark & nd.binary_dilation(bg, iterations=2) & ~nd.binary_dilation(keep & ~dark, iterations=3)
    keep &= ~ring
    small = keep.sum() < 0.25 * (A > 0).sum()

    # ciemna obręcz koła przy brzegu obrazka
    keep &= ~(dark & nd.binary_dilation(A == 0, iterations=10))
    # czaszka "przecieka" do tła (Heath, Spectra): wszystko, co różni się od koloru koła
    if small:
        rim = (A > 0) & nd.binary_dilation(A == 0, iterations=14) & ~dark
        bgc = np.median(a[rim][:, :3], axis=0)
        diff = np.abs(a[..., :3] - bgc).sum(-1) > 90
        keep = (A > 0) & diff & ~nd.binary_dilation(A == 0, iterations=10)
    t = np.clip((lum - 0.25) / 0.5, 0, 1)[..., None]
    rgb = PALE * (1 - t) + INK * t           # odwrócone: ciemna czaszka, jasne oczy (czytelne na małej mapie)
    out = np.dstack([rgb, np.where(keep, A, 0)]).astype(np.uint8)
    im = Image.fromarray(out, "RGBA")
    im = im.crop(im.getbbox())
    # wszystkie ikony w jednym rozmiarze: ta sama powierzchnia sylwetki (pierwiastek z pola
    # = AREA px), wyśrodkowane w kwadracie CANVAS x CANVAS - wtedy żadna nie wychodzi większa
    area = (np.asarray(im)[..., 3] > 127).sum()
    k = AREA / max(np.sqrt(area), 1.0) * SCALE.get(f, 1.0)
    im = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)
    sq = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    sq.alpha_composite(im, ((CANVAS - im.width) // 2, (CANVAS - im.height) // 2))
    sq.save(os.path.join(DST, f))
print("ok")
