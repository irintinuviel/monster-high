"""Kafelek kamiennej posadzki katakumb (art/corridor/floor_flagstone.png), 1024x1024, powtarzalny.
Nieregularne płyty w fioletowo-szarym kolorze z ciemną fugą, jak posadzka na art/rooms/catacombs.png."""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
import random
N = 1024
random.seed(11)
rng = np.random.default_rng(11)
img = Image.new("RGB", (N, N), (28, 20, 36))
d = ImageDraw.Draw(img)
rows = [0, 180, 330, 520, 690, 860, 1024]
for ri in range(len(rows) - 1):
    y0, y1 = rows[ri], rows[ri + 1]
    x = -random.randint(0, 200)
    while x < N:
        w = random.randint(180, 330)
        base = random.randint(78, 104)
        col = (base + random.randint(-6, 10), base - 14 + random.randint(-6, 6), base + 18 + random.randint(-4, 12))
        for dx in (-N, 0, N):                      # zawijanie w poziomie
            box = [x + dx + 7, y0 + 7, x + dx + w - 7, y1 - 7]
            d.rounded_rectangle(box, radius=random.randint(8, 22), fill=col)
            # jaśniejsza górna krawędź i ciemniejsza dolna (lekka wypukłość)
            d.line([box[0] + 12, box[1] + 4, box[2] - 12, box[1] + 4], fill=tuple(min(c + 22, 255) for c in col), width=5)
            d.line([box[0] + 12, box[3] - 4, box[2] - 12, box[3] - 4], fill=tuple(max(c - 26, 0) for c in col), width=6)
        x += w
a = np.asarray(img).astype(float)
noise = rng.normal(0, 1, (N // 8, N // 8))
noise = np.asarray(Image.fromarray(((noise + 3) * 40).clip(0, 255).astype(np.uint8)).resize((N, N), Image.BICUBIC)).astype(float) / 255.0 - 0.5
a += noise[..., None] * 34
fine = rng.normal(0, 7, (N, N))
a += fine[..., None]
# pęknięcia
crack = Image.new("L", (N, N), 0)
cd = ImageDraw.Draw(crack)
for _ in range(14):
    x, y = random.randint(0, N), random.randint(0, N)
    pts = [(x, y)]
    for _ in range(random.randint(3, 6)):
        x += random.randint(-40, 40); y += random.randint(-40, 40); pts.append((x, y))
    cd.line(pts, fill=255, width=2)
cr = np.asarray(crack.filter(ImageFilter.GaussianBlur(0.6))).astype(float) / 255.0
a = a * (1 - cr[..., None] * 0.55)
Image.fromarray(a.clip(0, 255).astype(np.uint8)).save("art/corridor/floor_flagstone.png")
print("ok")
