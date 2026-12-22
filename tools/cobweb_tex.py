"""Pajęczyna w rogu (art/corridor/cobweb.png): białe nitki na przezroczystym tle, róg w lewym górnym rogu."""
import math
from PIL import Image, ImageDraw, ImageFilter
N = 512
im = Image.new("RGBA", (N, N), (0, 0, 0, 0))
d = ImageDraw.Draw(im)
spokes = 7
angs = [math.radians(4 + i * (82 / (spokes - 1))) for i in range(spokes)]
for a in angs:
    d.line([(0, 0), (math.cos(a) * N * 1.05, math.sin(a) * N * 1.05)], fill=(240, 235, 255, 210), width=3)
for k in range(1, 9):
    r = k * N / 9.0
    pts = []
    for i in range(spokes - 1):
        a0, a1 = angs[i], angs[i + 1]
        for t in [j / 6 for j in range(7)]:
            a = a0 + (a1 - a0) * t
            sag = 1.0 - 0.13 * math.sin(t * math.pi)      # nitka zwisa między szprychami
            pts.append((math.cos(a) * r * sag, math.sin(a) * r * sag))
    d.line(pts, fill=(235, 230, 255, 170 - k * 10), width=2)
im = im.filter(ImageFilter.GaussianBlur(0.5))
im.save("art/corridor/cobweb.png")
print("ok")
