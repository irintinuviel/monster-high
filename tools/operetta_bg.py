"""Wzór Operetty: białe pajęczyny na czerwieni (jak na jej gitarze-trumnie), połączone w jedną sieć.

  python tools/operetta_bg.py <folder wyjściowy>      (numpy, scipy, pillow)

Tworzy:
  bg_Operetta.png   tło planszy przedstawienia  -> art/ui/intro/bg_Operetta.png
  bar_Operetta.png  pasek boczny w dialogach    -> art/ui/bars/Operetta.png

Jak to działa: węzły pajęczyn (HUBS) dzielą obraz na komórki. Na granicy dwóch komórek leżą
wspólne punkty, do których dochodzą nici z obu stron, więc każda pajęczyna łączy się z sąsiednimi.
"""
import os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.spatial import Voronoi

RED, WHITE = (158, 17, 40), (250, 243, 240)


def network(size, hubs, thick, step, rings, ss, seed):
    """Maska (0-255) sieci. step = odstęp nici na granicy komórek, thick = grubość nici w pikselach."""
    rng = np.random.default_rng(seed)
    W, H = size
    mask = Image.new("L", (W * ss, H * ss), 0); d = ImageDraw.Draw(mask)

    def stroke(f, length, w0, w1):
        n = max(8, int(length * ss / 2))
        for i, t in enumerate(np.linspace(0, 1, n)):
            x, y = f(t) * ss; r = (w0 + (w1 - w0) * t) * ss / 2
            d.ellipse((x - r, y - r, x + r, y + r), fill=255)

    hubs = np.array(hubs, float)
    v = Voronoi(hubs)
    nodes = [[] for _ in hubs]                     # wspólne punkty na granicach komórek
    for (a, b), (i, j) in zip(v.ridge_points, v.ridge_vertices):
        if min(i, j) < 0: continue
        p, q = v.vertices[i], v.vertices[j]
        if max(np.linalg.norm(p - hubs[a]), np.linalg.norm(q - hubs[a])) > 8 * step: continue      # skraj siatki, poza obrazem
        n = max(1, round(np.linalg.norm(q - p) / step))
        pts = [p] + [p + (q - p) * (k + rng.uniform(-.12, .12)) / n for k in range(1, n)] + [q]
        nodes[a] += pts; nodes[b] += pts
        for e, f in zip(pts, pts[1:]):             # wspólna nić graniczna: łuki ugięte w stronę jednego z węzłów
            c = hubs[a if (a + b) % 2 else b]; mid = (e + f) / 2; L = np.linalg.norm(f - e)
            ctl = mid + (c - mid) / np.linalg.norm(c - mid) * L * .28
            stroke(lambda t: (1 - t) ** 2 * e + 2 * t * (1 - t) * ctl + t * t * f, L * 1.1, thick * .95, thick * .95)
    for c, pts in zip(hubs, nodes):
        if len(pts) < 3: continue
        lo, hi = np.min(pts, 0), np.max(pts, 0)
        if hi[0] < 0 or hi[1] < 0 or lo[0] > W or lo[1] > H: continue               # cała pajęczyna poza obrazem
        pts = sorted(pts, key=lambda p: np.arctan2(*(p - c)[::-1]))
        keep = []
        for p in pts:                              # ten sam narożnik należy do dwóch granic; zlej bliźniaki
            if not keep or np.linalg.norm(p - keep[-1]) > step * .12: keep.append(p)
        if np.linalg.norm(keep[0] - keep[-1]) <= step * .12: keep.pop()
        ends = np.array(keep); n = len(ends)
        bow = rng.uniform(-.02, .02, n)

        def on(k, t):
            s = ends[k] - c
            return c + s * t + bow[k] * np.sin(np.pi * t) * np.array([-s[1], s[0]])

        for k in range(n):
            stroke(lambda t: on(k, t), np.linalg.norm(ends[k] - c), thick * 1.3, thick)
        for j, l in enumerate(np.linspace(.2, .82, rings)):
            r = l * rng.uniform(.955, 1.045, n)
            for k in range(n):
                m = (k + 1) % n
                p, q = on(k, r[k]), on(m, r[m])
                u, w = p - c, q - c
                ang = np.arccos(np.clip(u @ w / np.linalg.norm(u) / np.linalg.norm(w), -1, 1))
                ctl = c + ((p + q) / 2 - c) * (1 - .20 + .12 * l - .22 * min(ang, 1))        # łuk ugięty w stronę węzła
                stroke(lambda t: (1 - t) ** 2 * p + 2 * t * (1 - t) * ctl + t * t * q, np.linalg.norm(q - p) * 1.2, thick * .9, thick * .9)
        R = np.linalg.norm(ends - c, axis=1).mean()
        x, y = c * ss; r = (R * .05 + thick * .45) * ss                             # pełny biały węzeł
        d.ellipse((x - r, y - r, x + r, y + r), fill=255)
    return mask.resize(size, Image.LANCZOS)


def paint(mask, shadow, vignette=.3, grain=.6):
    W, H = mask.size; rng = np.random.default_rng(5)
    yy, xx = np.mgrid[0:H, 0:W]
    g = 1 + vignette * (.2 - np.hypot((xx - W / 2) / W, (yy - H / 2) / H))
    base = np.array(RED)[None, None] * g[..., None] + rng.normal(0, grain, (H, W, 1))
    sh = mask.transform(mask.size, Image.AFFINE, (1, 0, -shadow * .7, 0, 1, -shadow)).filter(ImageFilter.GaussianBlur(shadow * .6))
    base = base * (1 - .45 * np.asarray(sh, float)[..., None] / 255)                # nici są wypukłe: lekki cień
    m = np.asarray(mask, float)[..., None] / 255
    return Image.fromarray(np.clip(base * (1 - m) + np.array(WHITE) * m, 0, 255).round().astype("uint8"))


def grid(xs, ys, shift, jitter, seed):
    """Węzły w rzędach na zakładkę, lekko porozrzucane."""
    rng = np.random.default_rng(seed)
    return [(x + shift * (r % 2) + rng.uniform(-jitter, jitter), y + rng.uniform(-jitter, jitter) * .6) for r, y in enumerate(ys) for x in xs]


out = sys.argv[1]
# plansza: rzędy węzłów na wysokości pasów widocznych nad i pod czarną szarfą
hubs = grid(np.arange(-1500, 4900, 900), (-900, -290, 340, 940, 1520, 2140, 2750), 450, 105, 4)
paint(network((3280, 1880), hubs, 14, 250, 4, 2, 31), 9).save(os.path.join(out, "bg_Operetta.png"), optimize=True)
# pasek 124 px: węzły na zmianę po lewej i prawej; wzór wysoki na cały ekran, więc się nie powtarza
hubs = [(x + 62 + dx, y) for k, y in enumerate(range(-330, 1400, 110)) for dx in ((-34, 34)[k % 2],) for x in (-190, 0, 190)]
paint(network((124, 1080), hubs, 3, 46, 3, 6, 12), 2, 0, 0).convert("RGBA").save(os.path.join(out, "bar_Operetta.png"), optimize=True)
