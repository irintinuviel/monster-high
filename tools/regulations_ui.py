"""Grafiki regulaminu w iCoffinie (game/ui/regulations.gd) z herbu Monster High.

  python tools/regulations_ui.py <herb.png>      (numpy, pillow, scipy)

art/ui/icoffin/rules/crest.png   cały herb w odcieniach szarości (nagłówek i znak wodny)
art/ui/icoffin/rules/emblem.png  herb bez monogramu MH - w to miejsce gra wpisuje numer zasady
"""
import os, sys
import numpy as np
from PIL import Image
from scipy import ndimage

OUT = "art/ui/icoffin/rules/"
os.makedirs(OUT, exist_ok=True)
src = Image.open(sys.argv[1]).convert("RGBA")
A = np.asarray(src).astype(float)
rgb, alpha = A[..., :3], A[..., 3]
grey = rgb @ [.30, .59, .11]
pink = (rgb[..., 0] > 150) & (rgb[..., 1] < 120)
blue = (rgb[..., 2] > 150) & (rgb[..., 0] < 120)
grey = np.where(pink, 128 + (grey - 90) * .3, grey)      # kokarda i paski: średnia szarość
grey = np.where(blue, 178 + (grey - 150) * .3, grey)
grey = np.clip((grey - 36) / (255 - 36), 0, 1)


def picture(light, dark_rgb, dark_a):
    """Jasne kreski nieprzezroczyste, czarne pola półprzezroczyste."""
    a = alpha / 255 * (dark_a + (1 - dark_a) * np.clip(light * 2.2, 0, 1))
    col = np.array(dark_rgb)[None, None] * (1 - light[..., None]) + 255 * light[..., None]
    return Image.fromarray(np.dstack([col, a * 255]).clip(0, 255).astype("uint8"))


small = lambda im, s: im.resize((s, s), Image.LANCZOS)
small(picture(grey, (38, 34, 42), .95), 900).save(OUT + "crest.png")

# herb na numer: usuń monogram, paski i niebieskie pole; zostaw tarczę, czaszkę i wstęgę
lab, n = ndimage.label(grey > .25)
empty = grey.copy()
for k, s in enumerate(ndimage.find_objects(lab), 1):
    y0, y1, x0, x1 = s[0].start, s[0].stop, s[1].start, s[1].stop
    inside = x0 > 235 and x1 < 915 and y0 > 295 and y1 < 905
    tm = x0 > 955 and y0 > 785 and y1 < 815
    if inside or tm:
        empty[ndimage.binary_dilation(lab == k, iterations=4)] = 0
small(picture(empty, (28, 12, 38), .82), 720).save(OUT + "emblem.png")
