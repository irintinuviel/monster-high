"""Grafiki ekranu automatu z prezentami (game/ui/present_machine.gd).

Rysuje automat od przodu, korbę, kapsuły i srebrną monetę ze skulette, z cieniowaniem.
Wynik: art/ui/present_machine/*.png. Renderuje w 3x i zmniejsza (gładkie krawędzie).
Skulette: art/ui/present_machine/skulette.png (wzór od autorki gry, nie zmieniamy go).

Użycie (z katalogu gry):  python tools/present_machine_art.py
Współrzędne poniżej są w pikselach ekranu 1920x1080, tak jak w present_machine.gd
(M = środek automatu). Zmieniasz je tu - zmień też stałe w skrypcie gry.
"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageChops

OUT = "art/ui/present_machine/"
SKULL = OUT + "skulette.png"
CREST = "art/ui/icoffin/rules/crest.png"
SS = 3                                   # nadpróbkowanie
M = 560.0
ORIGIN = (250, 90)                       # lewy górny róg obrazków automatu na ekranie
SIZE = (620, 940)
GLOBE_C, GLOBE_R = (M, 420), 240
PLATE, PIVOT, SLOT = (M - 92, 770), (M - 92, 792), (M - 92, 712)
INK = (29, 16, 36, 255)


# ---------- narzędzia ----------

def P(x, y):
    return ((x - ORIGIN[0]) * SS, (y - ORIGIN[1]) * SS)


def canvas():
    return Image.new("RGBA", (SIZE[0] * SS, SIZE[1] * SS), (0, 0, 0, 0))


def mask_poly(pts, size=None):
    m = Image.new("L", size or (SIZE[0] * SS, SIZE[1] * SS), 0)
    ImageDraw.Draw(m).polygon([P(*p) for p in pts] if size is None else pts, 255)
    return m


def mask_ellipse(c, rx, ry, size=None):
    m = Image.new("L", size or (SIZE[0] * SS, SIZE[1] * SS), 0)
    if size is None:
        (x, y) = P(*c)
        rx, ry = rx * SS, ry * SS
    else:
        x, y = c
    ImageDraw.Draw(m).ellipse((x - rx, y - ry, x + rx, y + ry), 255)
    return m


def grad(size, stops, direction=(0, 1), center=None, radius=None):
    """Gradient: liniowy w kierunku direction albo kołowy (center, radius)."""
    w, h = size
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    if center is not None:
        t = np.hypot(xx - center[0], yy - center[1]) / radius
    else:
        dx, dy = direction
        t = (xx * dx + yy * dy)
        t = (t - t.min()) / max(t.max() - t.min(), 1e-6)
    t = np.clip(t, 0, 1)
    pos = np.array([s[0] for s in stops], np.float32)
    cols = np.array([s[1] for s in stops], np.float32)
    out = np.zeros((h, w, 4), np.float32)
    for c in range(4):
        out[..., c] = np.interp(t, pos, cols[:, c])
    return Image.fromarray(out.astype(np.uint8), "RGBA")


def rgba(hexs, a=255):
    hexs = hexs.lstrip("#")
    return (int(hexs[0:2], 16), int(hexs[2:4], 16), int(hexs[4:6], 16), a)


def paint(img, m, fill, outline=6.0, shade=True):
    """Kształt z obrysem; fill: kolor albo obraz (gradient) wielkości płótna."""
    if outline:
        r = int(outline * SS / 2)
        ring = m.filter(ImageFilter.MaxFilter(r * 2 + 1)) if r > 0 else m
        img.alpha_composite(Image.new("RGBA", img.size, INK), (0, 0)) if False else None
        ink = Image.new("RGBA", img.size, INK)
        img.paste(ink, (0, 0), ring)
    layer = fill if isinstance(fill, Image.Image) else Image.new("RGBA", img.size, fill)
    if shade:
        # ciemniejszy brzeg w środku kształtu (objętość)
        edge = ImageChops.subtract(m, m.filter(ImageFilter.MinFilter(9 * SS // 3 * 2 + 1)))
        edge = edge.filter(ImageFilter.GaussianBlur(4 * SS))
        dark = Image.new("RGBA", img.size, (10, 0, 20, 255))
        layer = layer.copy()
        layer.paste(Image.blend(layer, dark, 0.45), (0, 0), ImageChops.multiply(edge, m))
    img.paste(layer, (0, 0), m)


def gloss(img, m, box, alpha=110, blur=6):
    """Miękki biały połysk ograniczony do kształtu m; box = elipsa połysku (ekran)."""
    g = Image.new("L", img.size, 0)
    (x0, y0), (x1, y1) = P(box[0], box[1]), P(box[2], box[3])
    ImageDraw.Draw(g).ellipse((x0, y0, x1, y1), alpha)
    g = ImageChops.multiply(g.filter(ImageFilter.GaussianBlur(blur * SS)), m)
    img.paste(Image.new("RGBA", img.size, (255, 255, 255, 255)), (0, 0), g)


def line(img, a, b, col, w):
    ImageDraw.Draw(img).line([P(*a), P(*b)], col, int(w * SS))


def screw(img, c, r=7):
    paint(img, mask_ellipse(c, r, r), grad(img.size, [(0, rgba("#f2f1f6")), (1, rgba("#77748a"))], (1, 1)), 3)
    line(img, (c[0] - r * 0.6, c[1] - r * 0.6), (c[0] + r * 0.6, c[1] + r * 0.6), rgba("#4a4658"), 2)


def save(img, name):
    img.resize((img.width // SS, img.height // SS), Image.LANCZOS).save(OUT + name)


def skull_img(px, silver=False):
    s = Image.open(SKULL).convert("RGBA")
    s.thumbnail((px, px), Image.LANCZOS)
    if silver:
        a = np.array(s).astype(np.float32)
        lum = a[..., :3].mean(2, keepdims=True)
        pink = (a[..., 0] > 180) & (a[..., 1] < 140)
        silv = np.concatenate([lum * 0.95 + 8, lum * 0.95 + 8, lum + 14], 2)
        a[..., :3] = np.where(pink[..., None], a[..., :3] * 0.9, silv)
        s = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")
    return s


# ---------- automat ----------

def machine():
    W, H = SIZE[0] * SS, SIZE[1] * SS
    gx, gy = P(*GLOBE_C)
    gr = GLOBE_R * SS
    globe = mask_ellipse(GLOBE_C, GLOBE_R, GLOBE_R)

    # wnętrze kuli (za kapsułami)
    back = canvas()
    back.paste(grad((W, H), [(0, rgba("#3a2d55")), (0.7, rgba("#1f1631")), (1, rgba("#120b1e"))],
                    center=(gx - gr * 0.25, gy - gr * 0.35), radius=gr * 1.3), (0, 0), globe)
    shadow = ImageChops.subtract(globe, mask_ellipse((GLOBE_C[0], GLOBE_C[1] + 60), GLOBE_R * 0.95, GLOBE_R * 0.95))
    back.paste(Image.new("RGBA", (W, H), (5, 0, 12, 255)), (0, 0), shadow.filter(ImageFilter.GaussianBlur(20 * SS)).point(lambda v: v * 0.5))
    save(back, "machine_back.png")

    img = canvas()
    # szkło: odbicia i obrys
    rim = ImageChops.subtract(globe, mask_ellipse(GLOBE_C, GLOBE_R - 16, GLOBE_R - 16)).filter(ImageFilter.GaussianBlur(4 * SS))
    img.paste(Image.new("RGBA", (W, H), (215, 205, 255, 255)), (0, 0), rim.point(lambda v: v * 0.30))
    cres = ImageChops.subtract(mask_ellipse((GLOBE_C[0] - 18, GLOBE_C[1] - 14), GLOBE_R * 0.86, GLOBE_R * 0.86),
                               mask_ellipse((GLOBE_C[0] + 12, GLOBE_C[1] + 14), GLOBE_R * 0.84, GLOBE_R * 0.84))
    cres = ImageChops.multiply(cres, mask_poly([(M - 260, 160), (M + 40, 160), (M - 120, 420), (M - 260, 520)]))
    img.paste(Image.new("RGBA", (W, H), (255, 255, 255, 255)), (0, 0), cres.filter(ImageFilter.GaussianBlur(3 * SS)).point(lambda v: v * 0.75))
    gloss(img, globe, (M - 120, 215, M - 60, 260), 200, 3)
    gloss(img, globe, (M + 70, 520, M + 220, 640), 70, 14)
    ring = ImageChops.subtract(globe.filter(ImageFilter.MaxFilter(3 * SS * 2 + 1)), globe)
    img.paste(Image.new("RGBA", (W, H), INK), (0, 0), ring)
    ring2 = ImageChops.subtract(globe, mask_ellipse(GLOBE_C, GLOBE_R - 2.5, GLOBE_R - 2.5))
    img.paste(Image.new("RGBA", (W, H), (255, 255, 255, 140)), (0, 0), ring2)

    pinkg = lambda: grad((W, H), [(0, rgba("#ff69c0")), (0.45, rgba("#d3328f")), (1, rgba("#7c1755"))], (0.25, 1))
    # pokrywa
    lid = mask_poly([(M - 150, 148), (M + 150, 148), (M + 214, 206), (M - 214, 206)])
    paint(img, lid, pinkg())
    gloss(img, lid, (M - 150, 140, M + 60, 172), 150, 5)
    band = mask_poly([(M - 214, 206), (M + 214, 206), (M + 214, 226), (M - 214, 226)])
    paint(img, band, grad((W, H), [(0, rgba("#8e1f66")), (1, rgba("#4f0f3a"))]))
    for i in range(9):
        screw(img, (M - 184 + i * 46, 216), 5)
    knob = mask_ellipse((M, 150), 42, 28)
    knob = ImageChops.multiply(knob, mask_poly([(M - 60, 100), (M + 60, 100), (M + 60, 150), (M - 60, 150)]))
    paint(img, knob, pinkg())
    gloss(img, knob, (M - 26, 124, M + 4, 140), 210, 2)

    # kołnierz (lampki dorysowuje gra)
    col = mask_poly([(M - 208, 626), (M + 208, 626), (M + 208, 688), (M - 208, 688)])
    paint(img, col, pinkg())
    gloss(img, col, (M - 200, 620, M + 200, 640), 120, 3)
    strip = mask_poly([(M - 190, 646), (M + 190, 646), (M + 190, 676), (M - 190, 676)])
    paint(img, strip, grad((W, H), [(0, rgba("#2a0f24")), (1, rgba("#4c1a3d"))]), 3, False)
    for i in range(9):
        c = (M - 168 + i * 42, 661)
        paint(img, mask_ellipse(c, 13, 13), grad((W, H), [(0, rgba("#e8e6f0")), (1, rgba("#6a6680"))], (1, 1)), 3, False)
        paint(img, mask_ellipse(c, 9, 9), rgba("#3b1532"), 0, False)

    # obudowa
    body = mask_poly([(M - 194, 688), (M + 194, 688), (M + 242, 966), (M - 242, 966)])
    paint(img, body, grad((W, H), [(0, rgba("#5a4f6c")), (0.18, rgba("#3a3247")), (0.75, rgba("#2a2335")), (1, rgba("#17121f"))], (1, 0.15)))
    inner = mask_poly([(M - 172, 704), (M + 172, 704), (M + 214, 950), (M - 214, 950)])
    edge = ImageChops.subtract(inner, inner.filter(ImageFilter.MinFilter(2 * SS + 1)))
    img.paste(Image.new("RGBA", (W, H), (255, 255, 255, 55)), (0, 0), edge)
    edge2 = ImageChops.subtract(inner.filter(ImageFilter.MaxFilter(2 * SS + 1)), inner)
    img.paste(Image.new("RGBA", (W, H), (0, 0, 0, 160)), (0, 0), edge2)
    gloss(img, body, (M - 260, 690, M - 170, 980), 60, 10)
    for c in [(M - 176, 700), (M + 176, 700), (M - 222, 950), (M + 222, 950)]:
        screw(img, c, 6)

    # herb (wytłoczony na obudowie)
    crest = Image.open(CREST).convert("RGBA").resize((176 * SS, 176 * SS), Image.LANCZOS)
    a = np.array(crest).astype(np.float32)
    a[..., :3] = a[..., :3] * np.array([1.0, 0.86, 1.0]) * 0.92
    crest = Image.fromarray(a.clip(0, 255).astype(np.uint8))
    cx, cy = P(M + 106, 776)
    sh = Image.new("RGBA", crest.size, (0, 0, 0, 200))
    img.paste(sh, (int(cx - 88 * SS + 4 * SS), int(cy - 88 * SS + 5 * SS)), crest.split()[3].filter(ImageFilter.GaussianBlur(3 * SS)))
    img.alpha_composite(crest, (int(cx - 88 * SS), int(cy - 88 * SS)))

    # srebrna płytka
    pts = [(PLATE[0] + x, PLATE[1] + y) for x, y in [(-62, -82), (62, -82), (80, -20), (72, 72), (42, 94), (-42, 94), (-72, 72), (-80, -20)]]
    plate = mask_poly(pts)
    paint(img, plate, grad((W, H), [(0, rgba("#f4f3f8")), (0.45, rgba("#bdbac9")), (1, rgba("#6f6b80"))], (0.6, 1)), 5)
    bev = mask_poly([(PLATE[0] + x * 0.86, PLATE[1] + y * 0.86) for x, y in [(-62, -82), (62, -82), (80, -20), (72, 72), (42, 94), (-42, 94), (-72, 72), (-80, -20)]])
    e = ImageChops.subtract(bev.filter(ImageFilter.MaxFilter(2 * SS + 1)), bev)
    img.paste(Image.new("RGBA", (W, H), (60, 55, 75, 150)), (0, 0), e)
    for c in [(PLATE[0] - 54, PLATE[1] - 68), (PLATE[0] + 54, PLATE[1] - 68), (PLATE[0] - 34, PLATE[1] + 82), (PLATE[0] + 34, PLATE[1] + 82)]:
        screw(img, c, 6)
    slot = mask_poly([(SLOT[0] - 36, SLOT[1] - 11), (SLOT[0] + 36, SLOT[1] - 11), (SLOT[0] + 36, SLOT[1] + 11), (SLOT[0] - 36, SLOT[1] + 11)])
    paint(img, slot, grad((W, H), [(0, rgba("#9c98ad")), (1, rgba("#4a4658"))]), 4, False)
    paint(img, mask_poly([(SLOT[0] - 28, SLOT[1] - 4), (SLOT[0] + 28, SLOT[1] - 4), (SLOT[0] + 28, SLOT[1] + 4), (SLOT[0] - 28, SLOT[1] + 4)]), rgba("#06030b"), 0, False)
    disc = mask_ellipse(PIVOT, 56, 56)
    paint(img, disc, grad((W, H), [(0, rgba("#f0eff5")), (0.6, rgba("#a4a0b4")), (1, rgba("#5e5a70"))], (0.7, 1)), 5)
    for rr in (44, 30):
        ImageDraw.Draw(img).ellipse([P(PIVOT[0] - rr, PIVOT[1] - rr), P(PIVOT[0] + rr, PIVOT[1] + rr)], outline=(70, 65, 88, 160), width=2 * SS)

    # wylot
    ch = mask_poly([(M - 78, 870), (M + 78, 870), (M + 86, 962), (M - 86, 962)])
    paint(img, ch, pinkg())
    gloss(img, ch, (M - 78, 862, M + 78, 884), 120, 3)
    mouth = mask_poly([(M - 56, 886), (M + 56, 886), (M + 60, 956), (M - 60, 956)])
    paint(img, mouth, grad((W, H), [(0, rgba("#000000")), (0.6, rgba("#120818")), (1, rgba("#2c1530"))]), 4, False)
    flap = mask_poly([(M - 56, 886), (M + 56, 886), (M + 50, 912), (M - 50, 912)])
    img.paste(Image.new("RGBA", (W, H), (255, 160, 220, 255)), (0, 0), flap.point(lambda v: v * 0.22))
    line(img, (M - 50, 912), (M + 50, 912), (255, 190, 230, 120), 2)

    # podstawa
    base = mask_poly([(M - 268, 962), (M + 268, 962), (M + 268, 1014), (M - 268, 1014)])
    paint(img, base, pinkg())
    gloss(img, base, (M - 260, 956, M + 260, 976), 130, 3)
    for c in [(M - 240, 988), (M + 240, 988)]:
        screw(img, c, 7)
    save(img, "machine_front.png")


def crank():
    S = 3
    w, h = 190, 110
    img = Image.new("RGBA", (w * S, h * S), (0, 0, 0, 0))
    px, py = 150 * S, 64 * S                  # oś w pliku (zapisana też w present_machine.gd)
    tip = (px - 112 * S, py - 22 * S)
    arm = Image.new("L", img.size, 0)
    ImageDraw.Draw(arm).line([(px, py), tip], 255, 26 * S)
    ink = arm.filter(ImageFilter.MaxFilter(7 * S // 3 * 2 + 1))
    img.paste(Image.new("RGBA", img.size, INK), (0, 0), ink)
    img.paste(grad(img.size, [(0, rgba("#f3f2f7")), (0.5, rgba("#b4b0c2")), (1, rgba("#66627a"))], (0.2, 1)), (0, 0), arm)
    hl = Image.new("L", img.size, 0)
    ImageDraw.Draw(hl).line([(px - 6 * S, py - 7 * S), (tip[0] + 6 * S, tip[1] - 7 * S)], 150, 4 * S)
    img.paste(Image.new("RGBA", img.size, (255, 255, 255, 255)), (0, 0), hl.filter(ImageFilter.GaussianBlur(S)))
    kn = Image.new("L", img.size, 0)
    ImageDraw.Draw(kn).ellipse((tip[0] - 30 * S, tip[1] - 22 * S, tip[0] + 30 * S, tip[1] + 22 * S), 255)
    img.paste(Image.new("RGBA", img.size, INK), (0, 0), kn.filter(ImageFilter.MaxFilter(7 * S // 3 * 2 + 1)))
    img.paste(grad(img.size, [(0, rgba("#ff7cc8")), (0.5, rgba("#d3328f")), (1, rgba("#7c1755"))], center=(tip[0] - 10 * S, tip[1] - 10 * S), radius=40 * S), (0, 0), kn)
    sp = Image.new("L", img.size, 0)
    ImageDraw.Draw(sp).ellipse((tip[0] - 18 * S, tip[1] - 15 * S, tip[0] - 2 * S, tip[1] - 6 * S), 220)
    img.paste(Image.new("RGBA", img.size, (255, 255, 255, 255)), (0, 0), sp.filter(ImageFilter.GaussianBlur(2 * S)))
    cap = Image.new("L", img.size, 0)
    ImageDraw.Draw(cap).ellipse((px - 20 * S, py - 20 * S, px + 20 * S, py + 20 * S), 255)
    img.paste(Image.new("RGBA", img.size, INK), (0, 0), cap.filter(ImageFilter.MaxFilter(5 * S // 3 * 2 + 1)))
    img.paste(grad(img.size, [(0, rgba("#f6f5fa")), (1, rgba("#77738a"))], center=(px - 7 * S, py - 7 * S), radius=26 * S), (0, 0), cap)
    ImageDraw.Draw(img).ellipse((px - 5 * S, py - 5 * S, px + 5 * S, py + 5 * S), INK)
    img.resize((w, h), Image.LANCZOS).save(OUT + "crank.png")


# ---------- kapsuły i moneta ----------

CAPS = {"pink": ("#ff5cb4", "#e0207f", "#8d0f50"), "purple": ("#c27ef0", "#9b45c9", "#4f1b78"),
        "teal": ("#7ff0f5", "#2fc3d3", "#0f6a78"), "lime": ("#c6f58a", "#7fd94a", "#3b7a19")}


def capsule():
    R = 128                       # promień kuli w pliku (plik 2R+16)
    S = 3
    n = (2 * R + 16) * S
    c = n / 2
    r = R * S
    full = Image.new("L", (n, n), 0)
    ImageDraw.Draw(full).ellipse((c - r, c - r, c + r, c + r), 255)
    top_m = full.copy()
    ImageDraw.Draw(top_m).rectangle((0, c, n, n), 0)
    bot_m = full.copy()
    ImageDraw.Draw(bot_m).rectangle((0, 0, n, c), 0)
    outline = lambda m: m.filter(ImageFilter.MaxFilter(7 * S // 3 * 2 + 1))

    def half(m, fill, top):
        img = Image.new("RGBA", (n, n), (0, 0, 0, 0))
        img.paste(Image.new("RGBA", (n, n), INK), (0, 0), outline(m))
        img.paste(fill, (0, 0), m)
        # objętość: ciemny brzeg kuli
        edge = ImageChops.subtract(full, full.filter(ImageFilter.MinFilter(int(r * 0.25) // 2 * 2 + 1))).filter(ImageFilter.GaussianBlur(r * 0.12))
        img.paste(Image.new("RGBA", (n, n), (20, 0, 30, 255)), (0, 0), ImageChops.multiply(edge, m).point(lambda v: v * 0.55))
        # pierścień (łączenie połówek)
        band = Image.new("L", (n, n), 0)
        y0, y1 = (c - r * 0.13, c) if top else (c, c + r * 0.13)
        ImageDraw.Draw(band).rectangle((0, y0, n, y1), 255)
        band = ImageChops.multiply(band, m)
        img.paste(grad((n, n), [(0, rgba("#efe9f6")), (1, rgba("#8a7d99"))], (0.3, 1)), (0, 0), band)
        line_m = Image.new("L", (n, n), 0)
        ImageDraw.Draw(line_m).line((0, c, n, c), 255, 3 * S)
        img.paste(Image.new("RGBA", (n, n), INK), (0, 0), ImageChops.multiply(line_m, outline(m)))
        return img

    # dół: perłowy, półprzezroczysty biały
    bot = half(bot_m, grad((n, n), [(0, rgba("#ffffff")), (0.55, rgba("#e9e1f0")), (1, rgba("#a99bb8"))], center=(c - r * 0.3, c - r * 0.1), radius=r * 1.25), False)
    gl = Image.new("L", (n, n), 0)
    ImageDraw.Draw(gl).ellipse((c + r * 0.25, c + r * 0.35, c + r * 0.7, c + r * 0.6), 90)
    bot.paste(Image.new("RGBA", (n, n), (255, 255, 255, 255)), (0, 0), ImageChops.multiply(gl.filter(ImageFilter.GaussianBlur(r * 0.06)), bot_m))
    bot.resize((n // S, n // S), Image.LANCZOS).save(OUT + "capsule_bottom.png")

    skull = skull_img(int(r * 0.95))
    for name, (lt, mid, dk) in CAPS.items():
        fill = grad((n, n), [(0, rgba(lt)), (0.55, rgba(mid)), (1, rgba(dk))], center=(c - r * 0.35, c - r * 0.6), radius=r * 1.5)
        top = half(top_m, fill, True)
        sh = Image.new("RGBA", skull.size, (40, 0, 40, 255))
        sx, sy = int(c - skull.width / 2), int(c - r * 0.56 - skull.height / 2)
        top.paste(sh, (sx + 2 * S, sy + 4 * S), skull.split()[3].filter(ImageFilter.GaussianBlur(3 * S)).point(lambda v: v * 0.45))
        top.alpha_composite(skull, (sx, sy))
        # połysk na wierzchu (nad czaszką)
        g = Image.new("L", (n, n), 0)
        ImageDraw.Draw(g).ellipse((c - r * 0.78, c - r * 0.9, c - r * 0.18, c - r * 0.52), 150)
        top.paste(Image.new("RGBA", (n, n), (255, 255, 255, 255)), (0, 0), ImageChops.multiply(g.filter(ImageFilter.GaussianBlur(r * 0.05)), top_m))
        top.resize((n // S, n // S), Image.LANCZOS).save(OUT + "capsule_top_%s.png" % name)


def silver_skull(px):
    """Cała skulette (z kokardą) w srebrze: odcienie z jasności oryginału, kokarda nieco ciemniejsza."""
    s = Image.open(SKULL).convert("RGBA")
    k = px / max(s.size)                                     # także powiększa (thumbnail tylko zmniejsza)
    s = s.resize((max(1, int(s.width * k)), max(1, int(s.height * k))), Image.LANCZOS)
    a = np.array(s).astype(np.float32)
    lum = a[..., :3].mean(2)
    pink = (a[..., 0] > 150) & (a[..., 0] > a[..., 1] + 50)
    t = np.clip(lum / 255.0, 0, 1)
    t = np.where(pink, 0.38 + t * 0.35, t)                  # kokarda: średnie srebro
    lo, hi = np.array([50, 47, 66], np.float32), np.array([232, 232, 242], np.float32)
    a[..., :3] = lo + (hi - lo) * t[..., None]
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")


def coin():
    """Srebrna Skull Coin: fazowany rant z ząbkami, pierścień z perełkami, wypukła srebrna skulette."""
    R = 128
    S = 3
    n = (2 * R + 8) * S
    c = n / 2
    r = R * S
    img = Image.new("RGBA", (n, n), (0, 0, 0, 0))

    def disc(k):
        m = Image.new("L", (n, n), 0)
        ImageDraw.Draw(m).ellipse((c - r * k, c - r * k, c + r * k, c + r * k), 255)
        return m

    full = disc(1.0)
    img.paste(Image.new("RGBA", (n, n), INK), (0, 0), full.filter(ImageFilter.MaxFilter(4 * S // 2 * 2 + 1)))
    # rant: fazowanie (jasny lewy górny brzeg, ciemny prawy dolny)
    img.paste(grad((n, n), [(0, rgba("#ffffff")), (0.4, rgba("#d4d3df")), (0.75, rgba("#8c8aa0")), (1, rgba("#55526a"))], (0.7, 1)), (0, 0), full)
    # ząbkowanie na rancie
    d = ImageDraw.Draw(img)
    for i in range(132):
        ang = 2 * np.pi * i / 132
        d.line([(c + np.cos(ang) * r * 0.9, c + np.sin(ang) * r * 0.9),
                (c + np.cos(ang) * r * 0.985, c + np.sin(ang) * r * 0.985)], (72, 68, 90, 190), max(2, S))
    # wewnętrzny, odwrotnie fazowany pierścień (wgłębienie)
    ring_in = disc(0.885)
    img.paste(Image.new("RGBA", (n, n), (52, 48, 68, 255)), (0, 0), ring_in)
    img.paste(grad((n, n), [(0, rgba("#6f6c84")), (0.5, rgba("#b9b8c8")), (1, rgba("#f2f2f8"))], (0.7, 1)), (0, 0), disc(0.865))
    # pole: szczotkowane srebro (delikatne koncentryczne prążki)
    field = disc(0.79)
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    rad = np.hypot(xx - c, yy - c) / r
    base = np.array(grad((n, n), [(0, rgba("#f9f9fd")), (0.55, rgba("#d6d5e1")), (1, rgba("#9896ad"))], (0.6, 1))).astype(np.float32)
    rng = np.random.default_rng(3)
    brush = (np.sin(rad * 260.0) * 3.0 + rng.normal(0, 2.2, (n, n)))[..., None]
    base[..., :3] = np.clip(base[..., :3] + brush, 0, 255)
    img.paste(Image.fromarray(base.astype(np.uint8), "RGBA"), (0, 0), field)
    img.paste(Image.new("RGBA", (n, n), (70, 66, 88, 255)), (0, 0),
              ImageChops.subtract(field.filter(ImageFilter.MaxFilter(2 * S + 1)), field))
    # perełki wokół pola
    for i in range(48):
        ang = 2 * np.pi * i / 48
        px, py = c + np.cos(ang) * r * 0.827, c + np.sin(ang) * r * 0.827
        br = r * 0.018
        d.ellipse((px - br + S, py - br + S, px + br + S, py + br + S), (60, 56, 78, 200))
        d.ellipse((px - br, py - br, px + br, py + br), (236, 236, 244, 255))
    # skulette: duża, srebrna, wytłoczona (cień w prawo-dół, światło w lewo-górę)
    sk = silver_skull(int(r * 1.2))
    sx, sy = int(c - sk.width / 2), int(c - sk.height / 2 + r * 0.02)
    al = sk.split()[3]
    sh = Image.new("L", (n, n), 0); sh.paste(al, (sx + 3 * S, sy + 4 * S))
    img.paste(Image.new("RGBA", (n, n), (36, 32, 50, 255)), (0, 0),
              ImageChops.multiply(sh.filter(ImageFilter.GaussianBlur(2 * S)).point(lambda v: v * 0.75), field))
    hl = Image.new("L", (n, n), 0); hl.paste(al, (sx - 2 * S, sy - 2 * S))
    img.paste(Image.new("RGBA", (n, n), (255, 255, 255, 255)), (0, 0), hl.point(lambda v: v * 0.85))
    img.alpha_composite(sk, (sx, sy))
    # połysk i iskra na rancie
    g = Image.new("L", (n, n), 0)
    ImageDraw.Draw(g).ellipse((c - r * 0.78, c - r * 0.9, c - r * 0.05, c - r * 0.42), 95)
    img.paste(Image.new("RGBA", (n, n), (255, 255, 255, 255)), (0, 0),
              ImageChops.multiply(g.filter(ImageFilter.GaussianBlur(r * 0.07)), full))
    gx, gy = c - r * 0.6, c - r * 0.6
    for (dx, dy, w) in [(1, 0, 0.16), (0, 1, 0.16)]:
        d.line([(gx - dx * r * w, gy - dy * r * w), (gx + dx * r * w, gy + dy * r * w)], (255, 255, 255, 230), max(2, S))
    d.ellipse((gx - S * 2, gy - S * 2, gx + S * 2, gy + S * 2), (255, 255, 255, 255))
    img.resize((n // S, n // S), Image.LANCZOS).save(OUT + "coin.png")


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    machine()
    crank()
    capsule()
    coin()
    print("gotowe:", sorted(os.listdir(OUT)))
