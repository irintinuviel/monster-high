"""Serce Frankie do rozpraw z obrazka Monster High (czarny kontur + niebieskie wypełnienie).
Uruchom:  python tools/trial_heart.py <obrazek.png>
Zapisuje art/ui/trial/heart_outline.png (kontur i szwy), heart_a.png i heart_b.png
(dwie części wypełnienia po obu stronach szwu, białe - gra barwi je na różowo albo na ciemno)."""
import os, sys
import numpy as np
from PIL import Image
from scipy import ndimage

OUT = os.path.join(os.path.dirname(__file__), "..", "art", "ui", "trial")
SIZE = 256

src = np.asarray(Image.open(sys.argv[1]).convert("RGB")).astype(int)
r, g, b = src[..., 0], src[..., 1], src[..., 2]
dark = (r + g + b) < 200                                # kontur i szwy
blue = (b > 150) & (r < 120) & (b - r > 80)             # wypełnienie
lab, n = ndimage.label(blue)
sizes = ndimage.sum(blue, lab, range(1, n + 1))
order = np.argsort(sizes)[::-1]
a = lab == order[0] + 1                                 # większa część (prawa góra)
bpart = lab == order[1] + 1                             # mniejsza część (lewy dół)
# części trochę pod kontur, żeby nie było szpar
a = ndimage.binary_dilation(a, iterations=3) & ~bpart
bpart = ndimage.binary_dilation(bpart, iterations=3) & ~a
ys, xs = np.where(dark | a | bpart)
y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
side = max(y1 - y0, x1 - x0) + 8
cy, cx = (y0 + y1) // 2, (x0 + x1) // 2


def save(mask, rgb, name):
    h, w = mask.shape
    img = np.zeros((side, side, 4), np.uint8)
    sy, sx = cy - side // 2, cx - side // 2
    for yy in range(side):
        y = sy + yy
        if 0 <= y < h:
            row = mask[y, max(sx, 0):min(sx + side, w)]
            off = max(-sx, 0)
            img[yy, off:off + len(row), 3] = row * 255
    img[..., :3] = rgb
    im = Image.fromarray(img, "RGBA").resize((SIZE, SIZE), Image.LANCZOS)
    im.save(os.path.join(OUT, name))


os.makedirs(OUT, exist_ok=True)
save(dark, (20, 6, 24), "heart_outline.png")
save(a, (255, 255, 255), "heart_a.png")
save(bpart, (255, 255, 255), "heart_b.png")
print("czesci:", int(a.sum()), int(bpart.sum()), "->", os.path.normpath(OUT))
