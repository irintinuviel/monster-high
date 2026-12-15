"""Grafiki planszy FREE TIME (game/ui/free_time_banner.gd).

Styl wzięty z inspiracji Monster High: czarne tło z różowymi ikonkami (nietoperze, serca,
czaszki, gwiazdki), pasy w kratę argyle róż/błękit/czerń z białymi przeszyciami,
i skulette jako naklejka z białym obrysem.

Wynik: art/ui/free_time/*.png. Renderuje w 2x i zmniejsza (gładkie krawędzie).
Skulette: art/ui/present_machine/skulette.png (wzór od autorki gry).

Użycie (z katalogu gry):  python tools/free_time_art.py
"""
import math
import random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = "art/ui/free_time/"
SKULL = "art/ui/present_machine/skulette.png"
SS = 2
PINK = (255, 46, 139)
PINK_DARK = (176, 18, 92)
BLUE = (90, 199, 242)
BLACK = (18, 8, 23)
INK = (29, 16, 36)
WHITE = (255, 255, 255)


def down(im, size):
    return im.resize(size, Image.LANCZOS)


# ---------- kształty ikon (współrzędne względne, rozmiar s) ----------

def heart(d, cx, cy, s, fill):
    r = s * 0.27
    d.ellipse((cx - 2 * r, cy - r * 1.6, cx, cy + r * 0.4), fill=fill)
    d.ellipse((cx, cy - r * 1.6, cx + 2 * r, cy + r * 0.4), fill=fill)
    d.polygon([(cx - 1.93 * r, cy - 0.35 * r), (cx + 1.93 * r, cy - 0.35 * r), (cx, cy + s * 0.5)], fill=fill)


def bat(d, cx, cy, s, fill):
    k = s / 100.0
    pts = [(0, -14), (6, -24), (9, -12), (24, -22), (50, -26), (40, -14), (44, -2), (30, -6),
           (24, 6), (14, -2), (0, 14), (-14, -2), (-24, 6), (-30, -6), (-44, -2), (-40, -14),
           (-50, -26), (-24, -22), (-9, -12), (-6, -24)]
    d.polygon([(cx + x * k, cy + y * k) for x, y in pts], fill=fill)


def star(d, cx, cy, s, fill, rot=0.0):
    pts = []
    for i in range(10):
        r = s * (0.5 if i % 2 == 0 else 0.22)
        a = rot + i * math.pi / 5 - math.pi / 2
        pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    d.polygon(pts, fill=fill)


def bolt(d, cx, cy, s, fill):
    k = s / 100.0
    pts = [(10, -50), (-26, 6), (-2, 6), (-14, 50), (26, -10), (2, -10), (18, -50)]
    d.polygon([(cx + x * k, cy + y * k) for x, y in pts], fill=fill)


def bone(d, cx, cy, s, fill, rot):
    c, sn = math.cos(rot), math.sin(rot)
    L, r = s * 0.36, s * 0.13
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * L, sy * r * 0.8
            px, py = cx + x * c - y * sn, cy + x * sn + y * c
            d.ellipse((px - r, py - r, px + r, py + r), fill=fill)
    w = r * 0.75
    corners = [(-L, -w), (L, -w), (L, w), (-L, w)]
    d.polygon([(cx + x * c - y * sn, cy + x * sn + y * c) for x, y in corners], fill=fill)


def skull_silhouette(size):
    sk = Image.open(SKULL).convert("RGBA")
    sk.thumbnail((size, size), Image.LANCZOS)
    return sk


def stitches(d, p0, p1, color, dash, gap, width):
    """Przerywana linia przeszycia."""
    x0, y0 = p0
    x1, y1 = p1
    L = math.hypot(x1 - x0, y1 - y0)
    ux, uy = (x1 - x0) / L, (y1 - y0) / L
    t = 0.0
    while t < L:
        e = min(t + dash, L)
        d.line((x0 + ux * t, y0 + uy * t, x0 + ux * e, y0 + uy * e), fill=color, width=width)
        t += dash + gap


# ---------- pas argyle ----------

def argyle(w, h, cell):
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    p = np.stack([xx / cell, yy / cell], -1)
    q = np.stack([p[..., 0] + p[..., 1], p[..., 1] - p[..., 0]], -1)
    idx = np.floor(q)
    k = np.mod(idx[..., 0] + idx[..., 1], 2)
    m = np.mod(idx[..., 0], 2)
    out = np.zeros((h, w, 3), np.float32)
    out[:] = BLACK
    out[(k > 0.5) & (m < 0.5)] = PINK
    out[(k > 0.5) & (m >= 0.5)] = BLUE
    f = q - idx
    st = ((np.abs(f[..., 0] - 0.5) < 0.02) & (np.mod(f[..., 1] * 8, 1) < 0.55)) | \
         ((np.abs(f[..., 1] - 0.5) < 0.02) & (np.mod(f[..., 0] * 8, 1) < 0.55))
    out[st] = out[st] * 0.35 + np.array(WHITE) * 0.65
    return Image.fromarray(out.astype(np.uint8), "RGB").convert("RGBA")


# ---------- pas planszy ----------

def make_band():
    W, H = 2600, 330
    w, h = W * SS, H * SS
    strip = 46 * SS
    im = Image.new("RGBA", (w, h), BLACK + (255,))
    # pionowy gradient czerni
    g = np.linspace(0, 1, h - 2 * strip, dtype=np.float32)[:, None]
    top, bot = np.array((34, 12, 40), np.float32), np.array((10, 4, 14), np.float32)
    body = (top * (1 - g) + bot * g)[:, None, :].repeat(w, 1)
    im.paste(Image.fromarray(body.astype(np.uint8), "RGB"), (0, strip))

    # wzór z ikonek: przyciemniony róż
    pat = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(pat)
    rnd = random.Random(13)
    skull = skull_silhouette(int(56 * SS))
    sk = np.array(skull).astype(np.float32)
    lum = sk[..., :3].mean(-1) / 255.0                 # tylko białe części czaszki (oczy zostają puste)
    sk_a = Image.fromarray((sk[..., 3] * np.clip((lum - 0.35) / 0.3, 0, 1)).astype(np.uint8), "L")
    sk_tint = Image.new("RGBA", skull.size, PINK_DARK + (255,))
    step = 92 * SS
    for gy, y in enumerate(range(strip + step // 3, h - strip, int(step * 0.72))):
        for gx, x in enumerate(range(-step // 2 + (gy % 2) * step // 2, w + step, step)):
            jx, jy = rnd.uniform(-14, 14) * SS, rnd.uniform(-8, 8) * SS
            cx, cy = x + jx, y + jy
            kind = (gx * 3 + gy * 5 + rnd.randint(0, 4)) % 6
            s = rnd.uniform(40, 58) * SS
            col = PINK_DARK + (255,)
            if kind == 0:
                heart(d, cx, cy, s, col)
            elif kind == 1:
                bat(d, cx, cy, s * 1.1, col)
            elif kind == 2:
                star(d, cx, cy, s, col, rnd.uniform(0, 1))
            elif kind == 3:
                bone(d, cx, cy, s, col, rnd.uniform(-1, 1))
            elif kind == 4:
                bolt(d, cx, cy, s * 0.9, col)
            else:
                pat.paste(sk_tint, (int(cx - skull.width / 2), int(cy - skull.height / 2)), sk_a)
    a = np.array(pat)
    a[..., 3] = (a[..., 3].astype(np.float32) * 0.42).astype(np.uint8)
    pat = Image.fromarray(a)
    im.alpha_composite(pat)

    # pasy argyle u góry i u dołu
    arg = argyle(w, strip, 34 * SS)
    im.paste(arg, (0, 0))
    im.paste(arg.transpose(Image.FLIP_TOP_BOTTOM), (0, h - strip))
    d = ImageDraw.Draw(im)
    # obszycie: czarne krawędzie pasów i różowa linia
    for y in (strip, h - strip):
        d.line((0, y, w, y), fill=INK + (255,), width=5 * SS)
    for y in (strip + 7 * SS, h - strip - 7 * SS):
        d.line((0, y, w, y), fill=PINK + (255,), width=3 * SS)
    # białe przeszycia wewnątrz
    for y in (strip + 18 * SS, h - strip - 18 * SS):
        stitches(d, (0, y), (w, y), WHITE + (215,), 16 * SS, 11 * SS, 3 * SS)
    # zewnętrzne obszycie czarne
    d.rectangle((0, 0, w, 4 * SS), fill=INK + (255,))
    d.rectangle((0, h - 4 * SS, w, h), fill=INK + (255,))
    down(im, (W, H)).save(OUT + "band.png")


# ---------- wstążka ----------

def make_ribbon():
    W, H = 1080, 132
    w, h = W * SS, H * SS
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    tail = 110 * SS
    body_top, body_bot = 22 * SS, h - 22 * SS
    # ogony (ciemniejsze, z wcięciem), lekko niżej
    for side in (-1, 1):
        x0 = 0 if side < 0 else w
        xi = tail if side < 0 else w - tail
        notch = 42 * SS * (1 if side < 0 else -1)
        pts = [(x0, body_top + 18 * SS), (xi + 30 * SS * -side, body_top + 18 * SS), (xi + 30 * SS * -side, h - 2 * SS),
               (x0, h - 2 * SS), (x0 + notch, (body_top + 18 * SS + h) / 2)]
        d.polygon(pts, fill=INK + (255,))
        inset = 6 * SS
        pts2 = [(x0 + inset * -side * -1, body_top + 18 * SS + inset), (xi + 30 * SS * -side, body_top + 18 * SS + inset),
                (xi + 30 * SS * -side, h - 2 * SS - inset), (x0 + inset * -side * -1, h - 2 * SS - inset),
                (x0 + notch + inset * -side * -1 * 1.6, (body_top + 18 * SS + h) / 2)]
        d.polygon(pts2, fill=PINK_DARK + (255,))
        # cień zawinięcia
        d.polygon([(xi, body_bot), (xi + 30 * SS * -side, body_bot), (xi + 30 * SS * -side, h - 2 * SS)], fill=(60, 8, 34, 255))
    # korpus wstążki
    d.rectangle((tail - 4 * SS, body_top - 6 * SS, w - tail + 4 * SS, body_bot + 6 * SS), fill=INK + (255,))
    body = Image.new("RGBA", (w - 2 * tail, body_bot - body_top), PINK + (255,))
    g = np.linspace(0, 1, body.height, dtype=np.float32)[:, None, None]
    c0, c1 = np.array((255, 98, 170), np.float32), np.array((226, 24, 118), np.float32)
    arr = (c0 * (1 - g) + c1 * g).repeat(body.width, 1)
    body = Image.fromarray(np.dstack([arr, np.full(arr.shape[:2], 255, np.float32)]).astype(np.uint8), "RGBA")
    im.alpha_composite(body, (tail, body_top))
    # połysk
    gl = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    ImageDraw.Draw(gl).rectangle((tail + 8 * SS, body_top + 6 * SS, w - tail - 8 * SS, body_top + 22 * SS), fill=(255, 255, 255, 60))
    im.alpha_composite(gl.filter(ImageFilter.GaussianBlur(4 * SS)))
    d = ImageDraw.Draw(im)
    for y in (body_top + 9 * SS, body_bot - 9 * SS):
        stitches(d, (tail + 14 * SS, y), (w - tail - 14 * SS, y), WHITE + (235,), 14 * SS, 9 * SS, 3 * SS)
    down(im, (W, H)).save(OUT + "ribbon.png")


# ---------- naklejki ----------

def sticker(draw_fn, size, rot):
    S = size * SS
    shape = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    draw_fn(shape, S)
    shape = shape.rotate(rot, resample=Image.BICUBIC, center=(S / 2, S / 2))
    a = shape.split()[3]
    rim = a.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.MaxFilter(9))
    out = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    # cień
    sh = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    sh.paste((10, 0, 14, 150), (int(4 * SS), int(7 * SS)), rim)
    out.alpha_composite(sh.filter(ImageFilter.GaussianBlur(4 * SS)))
    # czarny kontur + biały obrys
    dark = rim.filter(ImageFilter.MaxFilter(5))
    out.paste(INK + (255,), (0, 0), dark)
    white = Image.new("RGBA", (S, S), WHITE + (255,))
    out.paste(white, (0, 0), rim)
    edge = a.filter(ImageFilter.MaxFilter(5))
    out.paste(INK + (255,), (0, 0), edge)
    out.alpha_composite(shape)
    return down(out, (size, size))


def make_stickers():
    def f_heart(im, S):
        d = ImageDraw.Draw(im)
        heart(d, S / 2, S * 0.48, S * 0.62, BLUE + (255,))
        # szew przez środek serca
        cx = S / 2
        d.line((cx, S * 0.3, cx + S * 0.03, S * 0.72), fill=INK + (255,), width=max(2, S // 70))
        for i in range(5):
            y = S * 0.34 + i * S * 0.08
            d.line((cx - S * 0.05, y, cx + S * 0.07, y + S * 0.015), fill=INK + (255,), width=max(2, S // 80))
        gl = Image.new("RGBA", im.size, (0, 0, 0, 0))
        ImageDraw.Draw(gl).ellipse((S * 0.26, S * 0.26, S * 0.38, S * 0.36), fill=(255, 255, 255, 170))
        im.alpha_composite(gl)

    def f_bat(im, S):
        bat(ImageDraw.Draw(im), S / 2, S / 2, S * 0.78, PINK + (255,))
        d = ImageDraw.Draw(im)
        for ex in (-1, 1):
            d.ellipse((S / 2 + ex * S * 0.05 - S * 0.02, S * 0.43, S / 2 + ex * S * 0.05 + S * 0.02, S * 0.47), fill=WHITE + (255,))

    def f_bolt(im, S):
        bolt(ImageDraw.Draw(im), S / 2, S / 2, S * 0.7, BLUE + (255,))

    def f_star(im, S):
        star(ImageDraw.Draw(im), S / 2, S / 2, S * 0.7, PINK + (255,), 0.15)

    def f_skull(im, S):
        sk = skull_silhouette(int(S * 0.7))
        im.alpha_composite(sk, (int((S - sk.width) / 2), int((S - sk.height) / 2)))

    sticker(f_skull, 230, 0).save(OUT + "sticker_skull.png")


if __name__ == "__main__":
    import os
    os.makedirs(OUT, exist_ok=True)
    make_band()
    make_stickers()
    print("ok")
