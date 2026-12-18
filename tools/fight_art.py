"""Grafika walki z culpritem (game/ui/trial_fight.gd): zbroja Draculaury (skrzydła, nietoperz, maska)
oraz ściana i posadzka korytarza. Wynik: art/ui/trial/fight/*.png
użycie: python tools/fight_art.py"""
import math
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/ui/trial/fight"
S = 2                                   # nadpróbkowanie
INK = (18, 6, 26, 255)


def bez(a, c, b, n=24):
    t = np.linspace(0, 1, n)[:, None]
    a, c, b = (np.array(v, float) for v in (a, c, b))
    return [tuple(p) for p in (1 - t) ** 2 * a + 2 * t * (1 - t) * c + t ** 2 * b]


def sc(pts, k=S):
    return [(x * k, y * k) for x, y in pts]


def line(d, pts, w, col):
    pts = sc(pts)
    d.line(pts, fill=col, width=int(w * S), joint="curve")
    for x, y in (pts[0], pts[-1]):
        r = w * S / 2
        d.ellipse([x - r, y - r, x + r, y + r], fill=col)


def taper(d, pts, w0, w1, col):
    n = len(pts)
    for i, (x, y) in enumerate(pts):
        r = (w0 + (w1 - w0) * i / (n - 1)) * S / 2
        d.ellipse([x * S - r, y * S - r, x * S + r, y * S + r], fill=col)


def gradient(w, h, stops, ang=0.0):
    yy, xx = np.mgrid[0:h, 0:w]
    t = (xx / w) * math.cos(ang) + (yy / h) * math.sin(ang)
    t = (t - t.min()) / (t.max() - t.min())
    ch = [np.interp(t, [s[0] for s in stops], [s[1][i] for s in stops]) for i in range(3)]
    return Image.fromarray(np.dstack(ch + [np.full((h, w), 255)]).astype(np.uint8), "RGBA")


def save(im, name):
    im.resize((im.width // S, im.height // S), Image.LANCZOS).save(OUT / name)


def wing():
    W, H = 1100, 1000
    sh, el, wr = (50, 640), (330, 250), (520, 70)
    tips = [(1060, 300), (1010, 620), (820, 830), (560, 920), (270, 900)]
    edge = bez(sh, (150, 330), el) + bez(el, (400, 120), wr) + bez(wr, (820, 60), tips[0])
    pull = [(930, 440), (860, 680), (660, 800), (420, 830)]
    for a, b, c in zip(tips, tips[1:], pull):
        edge += bez(a, c, b)
    edge += bez(tips[-1], (190, 740), sh)
    mask = Image.new("L", (W * S, H * S), 0)
    ImageDraw.Draw(mask).polygon(sc(edge), fill=255)
    im = Image.new("RGBA", (W * S, H * S))
    im.paste(gradient(W * S, H * S, [(0, (255, 60, 160)), (.35, (150, 20, 120)), (1, (46, 8, 74))], -0.5), (0, 0), mask)
    deco = Image.new("RGBA", im.size)
    d = ImageDraw.Draw(deco)
    for i, tip in enumerate(tips):                           # cienie przy kościach i jasne smugi
        c = ((wr[0] + tip[0]) / 2 + (60 if i < 3 else -30), (wr[1] + tip[1]) / 2 - 50)
        b = bez(wr, c, tip, 900)
        taper(d, [(x + 16, y + 20) for x, y in b], 46, 10, (20, 0, 40, 90))
        taper(d, [(x - 34, y + 46) for x, y in b[210:690]], 4, 13, (255, 120, 205, 90))
    im.paste(Image.alpha_composite(im, deco), (0, 0), mask)
    d = ImageDraw.Draw(im)
    line(d, edge + [edge[0]], 13, INK)
    for i, tip in enumerate(tips):
        c = ((wr[0] + tip[0]) / 2 + (60 if i < 3 else -30), (wr[1] + tip[1]) / 2 - 50)
        b = bez(wr, c, tip, 400)
        taper(d, b, 25, 9, INK)
        taper(d, b[:380], 13, 3, (255, 105, 190, 255))
    for seg, w0, w1 in [(bez(sh, (150, 330), el, 300), 46, 38), (bez(el, (400, 120), wr, 300), 38, 30)]:
        taper(d, seg, w0, w1, INK)
        taper(d, seg, w0 - 16, w1 - 14, (214, 38, 138, 255))
        taper(d, [(x - 4, y - 5) for x, y in seg[20:280]], 7, 5, (255, 170, 220, 255))
    d.polygon(sc([(496, 92), (520, -2 + 8), (560, 84)]), fill=INK)          # pazur
    d.polygon(sc([(510, 84), (522, 30), (544, 80)]), fill=(240, 235, 250, 255))
    inner = edge[70:]                                        # biały szew przy brzegu błony
    cx, cy = 480, 480
    pts = [(x + (cx - x) * .06, y + (cy - y) * .06) for x, y in inner]
    acc, on = 0.0, True
    for p, q in zip(pts, pts[1:]):
        acc += math.dist(p, q)
        if on:
            line(d, [p, q], 4, (255, 215, 240, 235))
        if acc > 22:
            acc, on = 0.0, not on
    save(im, "dra_wing.png")


def bat():
    W, H = 300, 190
    im = Image.new("RGBA", (W * S, H * S))
    half = bez((150, 60), (175, 40), (186, 62)) + bez((186, 62), (235, 10), (290, 34)) + bez((290, 34), (262, 70), (268, 112)) \
        + bez((268, 112), (236, 90), (222, 126)) + bez((222, 126), (196, 104), (178, 140)) + bez((178, 140), (164, 160), (150, 166))
    pts = half + [(W - x, y) for x, y in half[::-1]]
    ears = [[(126, 72), (118, 16), (148, 52)], [(174, 72), (182, 16), (152, 52)]]
    d = ImageDraw.Draw(im)
    for e in ears:
        d.polygon(sc(e), fill=INK)
        line(d, e + [e[0]], 12, (255, 95, 185, 255))
    line(d, pts + [pts[0]], 14, (255, 95, 185, 255))
    d.polygon(sc(pts), fill=(40, 10, 58, 255))
    for e in ears:
        d.polygon(sc(e), fill=(40, 10, 58, 255))
    for s in (1, -1):
        for a, c, b in [((176, 80), (220, 60), (268, 108)), ((172, 92), (204, 90), (222, 122))]:
            line(d, [(150 + s * (x - 150), y) for x, y in bez(a, c, b)], 4, (150, 30, 120, 255))
        x = 150 + s * 15
        d.polygon(sc([(x - 9 * s, 86), (x + 9 * s, 78), (x + 6 * s, 98), (x - 4 * s, 98)]), fill=(255, 240, 120, 255))
        d.polygon(sc([(150 + s * 5, 118), (150 + s * 13, 118), (150 + s * 9, 134)]), fill=(255, 255, 255, 255))
    save(im, "hall_bat.png")


def mask():
    W, H = 620, 340
    im = Image.new("RGBA", (W * S, H * S))
    half = bez((310, 120), (345, 86), (372, 96)) + bez((372, 96), (470, 20), (606, 30)) + bez((606, 30), (548, 96), (560, 168)) \
        + bez((560, 168), (500, 150), (476, 218)) + bez((476, 218), (420, 260), (360, 214)) + bez((360, 214), (328, 204), (310, 262))
    pts = half + [(W - x, y) for x, y in half[::-1]]
    m = Image.new("L", im.size, 0)
    md = ImageDraw.Draw(m)
    md.polygon(sc(pts), fill=255)
    eyes = []
    for s in (1, -1):
        e = bez((352, 182), (390, 118), (468, 128)) + bez((468, 128), (456, 200), (398, 204)) + bez((398, 204), (366, 204), (352, 182))
        eyes.append([(310 + s * (x - 310), y) for x, y in e])
    im.paste(gradient(W * S, H * S, [(0, (70, 14, 96)), (.5, (30, 6, 46)), (1, (90, 12, 96))], 1.2), (0, 0), m)
    d = ImageDraw.Draw(im)
    line(d, pts + [pts[0]], 18, INK)
    line(d, pts + [pts[0]], 7, (255, 79, 174, 255))
    for e in eyes:
        d.polygon(sc(e), fill=(0, 0, 0, 0))
        line(d, e + [e[0]], 13, (255, 79, 174, 255))
        line(d, e + [e[0]], 4, (255, 200, 232, 255))
    for x, r in [(250, 5), (370, 5), (205, 4), (415, 4)]:
        d.ellipse([(x - r) * S, (84 - r) * S, (x + r) * S, (84 + r) * S], fill=(255, 225, 245, 255))
    hx, hy = 310, 150                                        # serce na czole
    h = [(hx + 2.0 * 16 * math.sin(t) ** 3, hy - 2.0 * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t))) for t in np.linspace(0, math.tau, 60)]
    line(d, h, 12, INK)
    d.polygon(sc(h), fill=(255, 60, 150, 255))
    line(d, bez((288, 140), (290, 126), (302, 128)), 5, (255, 220, 240, 255))
    save(im, "dra_mask.png")


def tinted(path, size, col, gain=1.0):
    a = np.asarray(Image.open(ROOT / path).convert("L").resize(size, Image.LANCZOS), float) / 255
    a = np.clip((a - a.mean()) * 1.3 + 0.5, 0, 1) * gain
    return Image.fromarray(np.dstack([a * c for c in col] + [np.full(a.shape, 255)]).clip(0, 255).astype(np.uint8), "RGBA")


def gothic(cx, w, y0, spring, top):
    """Ostrołuk: prostokąt od y0 (dół) do spring, dalej dwa łuki do top."""
    return [(cx - w, y0), (cx - w, spring)] + bez((cx - w, spring), (cx - w * .85, top + (spring - top) * .3), (cx, top)) \
        + bez((cx, top), (cx + w * .85, top + (spring - top) * .3), (cx + w, spring)) + [(cx + w, y0)]


def wall():
    W, H = 640, 1024
    im = tinted("art/corridor/stone_blocks.png", (W * S, H * S), (92, 52, 128)).convert("RGB")
    d = ImageDraw.Draw(im, "RGBA")
    glass = gothic(320, 150, 730, 360, 170)
    frame = gothic(320, 182, 762, 352, 118)
    line(d, frame + [frame[0]], 14, INK)
    d.polygon(sc(frame), fill=(58, 26, 78, 255))
    m = Image.new("L", im.size, 0)
    ImageDraw.Draw(m).polygon(sc(glass), fill=255)
    g = gradient(W * S, H * S, [(0, (255, 120, 200)), (.45, (232, 70, 190)), (.75, (120, 60, 220)), (1, (60, 30, 140))], math.pi / 2).convert("RGB")
    gd = ImageDraw.Draw(g, "RGBA")
    rng = np.random.default_rng(4)
    for j in range(-1, 16):                                  # romby witraża
        for i in range(-1, 8):
            x, y = 170 + i * 50 + (25 if j % 2 else 0), 160 + j * 38
            c = [(255, 170, 225), (120, 210, 255), (190, 110, 255), (255, 90, 180)][rng.integers(4)]
            gd.polygon(sc([(x, y - 38), (x + 25, y), (x, y + 38), (x - 25, y)]), fill=c + (int(rng.integers(40, 130)),), outline=(50, 10, 70, 255), width=5)
    bat_im = Image.open(OUT / "hall_bat.png").convert("RGBA").resize((300 * S * 7 // 10, 190 * S * 7 // 10))
    sil = Image.new("RGBA", bat_im.size, (34, 6, 52, 255))
    g.paste(sil, (320 * S - bat_im.width // 2, 400 * S), bat_im.split()[3])
    im.paste(g, (0, 0), m)
    d = ImageDraw.Draw(im, "RGBA")
    line(d, glass + [glass[0]], 11, (255, 110, 195, 255))
    for s in (1, -1):                                        # zasłony spięte po bokach
        for k in range(5):
            x0, x1 = 320 + s * (188 - k * 22), 320 + s * (184 - k * 10)
            c = (150 - k * 10, 14 + k * 3, 92 - k * 4, 255) if k % 2 else (196, 26, 122, 255)
            d.polygon(sc(bez((x0, 150), (x0 - s * 6, 380), (x1, 560)) + bez((x1, 560), (x1 + s * 4, 660), (x1 - s * 16, 800)) + [(320 + s * 196, 800), (320 + s * 196, 150)]), fill=c)
        for k in range(3):                                   # fałdy
            x = 320 + s * (176 - k * 24)
            line(d, bez((x, 180), (x, 420), (320 + s * (180 - k * 12), 552)), 5, (112, 8, 70, 255))
            line(d, bez((320 + s * (182 - k * 12), 566), (x, 680), (x + s * 6, 790)), 5, (112, 8, 70, 255))
        line(d, [(320 + s * 192, 560), (320 + s * 136, 552)], 13, (240, 190, 110, 255))
    d.rectangle([118 * S, 112 * S, 522 * S, 150 * S], fill=(120, 12, 80, 255), outline=INK, width=5 * S)
    for i in range(9):
        x = 118 + i * 45
        d.pieslice([x * S, 128 * S, (x + 45) * S, 178 * S], 0, 180, fill=(206, 34, 132, 255), outline=INK, width=3 * S)
    col = gradient(92 * S, H * S, [(0, (28, 12, 44)), (.35, (142, 84, 176)), (.6, (96, 50, 130)), (1, (22, 8, 34))], 0)   # kolumna na styku przęseł
    im.paste(col.crop((46 * S, 0, 92 * S, H * S)), (0, 0))
    im.paste(col.crop((0, 0, 46 * S, H * S)), ((W - 46) * S, 0))
    d = ImageDraw.Draw(im, "RGBA")
    for y, h, c in [(0, 74, (54, 22, 74)), (74, 12, (255, 90, 180)), (850, 14, (255, 90, 180)), (864, 160, (40, 16, 58))]:
        d.rectangle([0, y * S, W * S, (y + h) * S], fill=c + (255,))
    for i in range(16):
        line(d, [(i * 40 + 8, 944), (i * 40 + 28, 944)], 4, (200, 120, 190, 170))
    save(im, "hall_wall.png")


def floor():
    W = 512
    im = tinted("art/corridor/stone_blocks_grey.png", (W * S, W * S), (70, 40, 104), .9).convert("RGB")
    d = ImageDraw.Draw(im, "RGBA")
    for i in range(2):
        for j in range(2):
            x, y = i * 256, j * 256
            if (i + j) % 2:
                d.rectangle([x * S, y * S, (x + 256) * S, (y + 256) * S], fill=(206, 60, 150, 110))
            d.rectangle([x * S, y * S, (x + 256) * S, (y + 256) * S], outline=(16, 4, 26, 255), width=7 * S)
    save(im, "hall_floor.png")


OUT.mkdir(parents=True, exist_ok=True)
# skrzydło, maska i nietoperz postaci są z tools/fight_cut.py; tu tylko korytarz
bat(); wall(); floor()
