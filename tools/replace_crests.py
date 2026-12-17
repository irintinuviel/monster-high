"""Podmienia krzywe (wygenerowane przez AI) herby Monster High w tłach pokoi na prawdziwy
herb art/trial/mh_crest.png.

Dla każdego herbu: stary herb jest zamalowywany (inpainting z otoczenia, obszar `cover`),
a nowy wklejany w czworokąt `quad` (lewy-górny, prawy-górny, prawy-dolny, lewy-dolny róg
obrazka herbu) albo w prostokąt o środku `c`, szerokości `w` i obrocie `rot` (stopnie).
Kolory nowego herbu dopasowują się do oświetlenia: najjaśniejsze i najciemniejsze kolory
starego herbu wyznaczają, jak jasna jest biel i czerń w tym miejscu.

Oryginały tła: _stare_sprite/tla/herby/<pokój>.png (skrypt zawsze startuje od nich).
uruchom: python tools/replace_crests.py [pokój ...]"""
import sys, os, shutil
import numpy as np, cv2
from PIL import Image

CREST = 'art/trial/mh_crest.png'
BAK = '_stare_sprite/tla/herby/'

# cover: [x0, y0, x1, y1] (prostokąt) albo lista punktów (wielokąt) - stary herb do zamalowania
# level: o ile przyciemnić względem starego herbu (1 = tak samo)
# top_only: kolor tkaniny tylko z pasa nad herbem (gdy pod nim jest wcięcie proporca)
# fill: "fabric" = kolor tkaniny z pasów nad i pod herbem, kolumna po kolumnie (sztandary,
#       także dwukolorowe), "flat" = jeden kolor tła wokół, domyślnie inpainting (ściany, podłogi)
# "clone" = ściana odtworzona kopią czystego kawałka tej samej ściany (cegły zostają ostre);
#           przesunięcie dobierane automatycznie tak, by cegły pasowały do otoczenia
# board: wielokąt - po zamalowaniu rysowana jest w nim nowa tabliczka (kolor dawnego znaku,
#        ciemna obwódka), a herb na niej
CRESTS = {
    "casketball_court": [
        {"c": (722, 808), "w": 128, "rot": -4, "cover": [662, 712, 790, 892], "fill": "flat"},
        {"c": (1155, 598), "w": 112, "rot": 3, "cover": [1100, 524, 1210, 668], "fill": "flat"},
        {"c": (3058, 808), "w": 106, "rot": 0, "cover": [3012, 734, 3108, 882], "fill": "flat"},
        {"quad": [(1858, 1388), (2322, 1388), (2548, 1650), (1720, 1650)],
         "cover": [(1840, 1418), (2330, 1418), (2530, 1540), (2545, 1625), (1835, 1625), (1840, 1540)]},
    ],
    "art_class": [
        {"c": (1077, 684), "w": 78, "cover": [1036, 634, 1118, 730], "fill": "fabric"},
        {"c": (3006, 848), "w": 78, "cover": [2966, 783, 3048, 912], "fill": "fabric"},
        {"c": (3430, 806), "w": 100, "cover": [3378, 723, 3484, 884], "fill": "fabric"},
    ],
    "concert_hall": [
        {"c": (585, 552), "w": 100, "cover": [530, 468, 640, 632], "fill": "fabric"},
        {"c": (1055, 668), "w": 70, "cover": [1016, 612, 1094, 722], "fill": "fabric"},
        {"c": (632, 1386), "w": 135, "cover": [563, 1298, 702, 1470], "fill": "fabric"},
        {"c": (3505, 1388), "w": 140, "cover": [3434, 1298, 3577, 1472], "fill": "fabric"},
    ],
    "creepateria": [
        {"c": (858, 616), "w": 340, "cover": [(775, 412), (975, 430), (975, 680), (1012, 720), (1012, 790),
                                             (800, 822), (690, 760), (690, 650), (775, 640)], "fill": "blocks",
         # "blocks": kolejne prostokąty maski wypełniane jednym dużym, ostrym kawałkiem czystej ściany;
         # dx / dy: zakres przesunięcia źródła (wybierane najlepsze dopasowanie brzegów)
         "blocks": [
             {"rect": [680, 400, 850, 700], "dx": (330, 420), "dy": (-70, 70)},       # ściana: kopia z prawej
             {"rect": [850, 400, 1020, 700], "dx": (170, 250), "dy": (-70, 70)},
             {"rect": [680, 700, 880, 840], "dx": (-30, 30), "dy": (-260, -90),       # niżej: kopia z góry
              "below": [(820, 800), (880, 786), (1020, 786)]},                          # (bez automatu)
             {"rect": [880, 700, 1020, 800], "dx": (-30, 30), "dy": (-260, -90),
              "below": [(820, 800), (880, 786), (1020, 786)]},
             {"rect": [815, 780, 880, 840], "dx": (0, 0), "dy": (30, 60),             # bok automatu (z dołu)
              "above": [(820, 800), (880, 786), (1020, 786)]},
             {"rect": [880, 780, 1020, 840], "dx": (70, 120), "dy": (-4, 4),          # górna rama automatu
              "above": [(820, 800), (880, 786), (1020, 786)]},                          # (z prawej)
         ]},
        {"c": (1661, 553), "w": 130, "cover": [1594, 460, 1730, 642], "fill": "fabric"},
        {"c": (2831, 548), "w": 145, "cover": [2754, 450, 2908, 642], "fill": "fabric"},
    ],
    "aula": [
        {"c": (1668, 1248), "w": 68, "cover": [1636, 1203, 1701, 1290], "fill": "flat"},
    ],
    "dead_languages": [
        {"c": (2381, 456), "w": 205, "cover": [2276, 336, 2486, 574]},
    ],
    "egyptology": [
        {"c": (981, 903), "w": 86, "cover": [936, 850, 1026, 955]},
        {"c": (980, 1108), "w": 60, "cover": [950, 1056, 1010, 1160]},
    ],
    "headmistress_office": [
        {"c": (1459, 668), "w": 100, "cover": [1410, 604, 1508, 732], "fill": "fabric"},
        {"c": (2585, 664), "w": 104, "cover": [2533, 598, 2637, 727], "fill": "fabric"},
    ],
    "library": [
        {"c": (715, 694), "w": 132, "cover": [646, 584, 784, 828], "fill": "fabric", "top_only": True},
        {"c": (2242, 716), "w": 140, "cover": [2163, 634, 2320, 810], "fill": "fabric", "top_only": True},
    ],
    "pool": [
        {"c": (2505, 582), "w": 175, "cover": [2428, 472, 2584, 684]},
        {"c": (2338, 672), "w": 64, "cover": [2310, 612, 2368, 732], "fill": "fabric"},
        {"c": (2676, 655), "w": 74, "cover": [2644, 588, 2708, 722], "fill": "fabric"},
    ],
    "teachers_lounge": [
        {"c": (1288, 708), "w": 140, "cover": [1218, 610, 1358, 805], "fill": "fabric"},
        {"c": (2932, 708), "w": 140, "cover": [2862, 610, 3002, 805], "fill": "fabric"},
        {"quad": [(3278, 610), (3348, 604), (3348, 744), (3278, 750)], "cover": [3274, 570, 3350, 780], "fill": "fabric"},
        {"quad": [(4024, 330), (4200, 318), (4200, 650), (4024, 656)],
         "cover": [(4062, 296), (4128, 296), (4128, 662), (4012, 662), (4012, 420), (4062, 420)], "fill": "fabric"},
    ],
    "school_shop": [
        {"c": (684, 545), "w": 140, "cover": [585, 282, 792, 878],
         "board": [(606, 302), (760, 292), (762, 765), (684, 838), (608, 772)]},
        {"c": (3389, 1632), "w": 220, "cover": [3272, 1492, 3506, 1782], "fill": "fabric"},
    ],
}


def load_crest():
    a = np.array(Image.open(CREST).convert('RGBA')).astype(np.float32)
    return a


def quad_of(it, cw, ch):
    if 'quad' in it:
        return np.array(it['quad'], np.float32)
    cx, cy = it['c']; w = it['w']; h = w * ch / cw
    pts = np.array([(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2)], np.float32)
    r = np.deg2rad(it.get('rot', 0))
    R = np.array([[np.cos(r), -np.sin(r)], [np.sin(r), np.cos(r)]], np.float32)
    return pts @ R.T + np.array([cx, cy], np.float32)


def cover_mask(it, shape):
    m = np.zeros(shape[:2], np.uint8)
    cv = it['cover']
    if len(cv) == 4 and not isinstance(cv[0], (tuple, list)):
        x0, y0, x1, y1 = cv
        m[y0:y1, x0:x1] = 255
    else:
        cv2.fillPoly(m, [np.array(cv, np.int32)], 255)
    return m


def fill_fabric(img, m):
    """Jednolity kolor tkaniny z pierścienia wokół (bez jasnych napisów), z drobnym ziarnem."""
    ring = cv2.dilate(m, np.ones((25, 25), np.uint8)) - m
    px = img[ring > 0].astype(np.float32)
    lum = px.mean(1)
    base = np.median(px[lum <= np.percentile(lum, 50)], 0)
    sd = px[lum <= np.percentile(lum, 50)].std(0).mean() * 0.5
    rng = np.random.default_rng(1)
    noise = cv2.GaussianBlur(rng.normal(0, 1, img.shape[:2]).astype(np.float32), (0, 0), 1.2)[..., None] * sd
    fill = (base + noise).clip(0, 255)
    a = cv2.GaussianBlur(m.astype(np.float32) / 255, (0, 0), 2.0)[..., None]
    return (img * (1 - a) + fill * a).clip(0, 255).astype(np.uint8)


def fill_clone(img, m, forbid, search=420, step=2, dy_max=60):
    """Wypełnia maskę kopią przesuniętego, czystego fragmentu ściany. Przesunięcie wybierane tak,
    by pas wokół maski najlepiej pasował (cegły i fugi się ciągną)."""
    ys, xs = np.where(m > 0)
    y0, y1, x0, x1 = ys.min(), ys.max(), xs.min(), xs.max()
    ring = (cv2.dilate(m, np.ones((31, 31), np.uint8)) > 0) & (m == 0)
    big = forbid
    g = cv2.cvtColor(img, cv2.COLOR_RGB2GRAY).astype(np.float32)
    ry, rx = np.where(ring)
    rv = g[ry, rx]; rmean, rstd, rlo = rv.mean(), rv.std(), np.percentile(rv, 3)
    H, W = g.shape
    best = None
    for dy in range(-dy_max, dy_max + 1, step):
        for dx in range(-search, search + 1, step):
            sy0, sy1, sx0, sx1 = y0 + dy - 20, y1 + dy + 20, x0 + dx - 20, x1 + dx + 20
            if sy0 < 0 or sx0 < 0 or sy1 >= H or sx1 >= W:
                continue
            if big[ys + dy, xs + dx].any():
                continue          # źródło nie może nachodzić na stary znak
            e = np.abs(g[ry + dy, rx + dx] - g[ry, rx]).mean()
            inner = g[ys + dy, xs + dx]
            # kara za obce przedmioty w źródle (inna jasność / kontrast niż ściana wokół)
            e += 1.5 * abs(inner.mean() - rmean) + 1.0 * abs(inner.std() - rstd)
            e += 0.5 * abs(np.percentile(inner, 3) - rlo)
            if best is None or e < best[0]:
                best = (e, dy, dx)
    if best is None:          # brak czystego źródła - zwykłe zamalowanie
        return cv2.inpaint(img, cv2.dilate(m, np.ones((5, 5), np.uint8)), 7, cv2.INPAINT_TELEA)
    e, dy, dx = best
    print('   klon: przesunięcie', dx, dy, 'błąd', round(float(e), 1))
    src = np.roll(np.roll(img, -dy, 0), -dx, 1)
    a = cv2.GaussianBlur((m > 0).astype(np.float32), (0, 0), 3)[..., None]
    a = np.maximum(a, (m > 0)[..., None] * 1.0) * 0 + cv2.GaussianBlur(cv2.dilate(m, np.ones((9, 9), np.uint8)).astype(np.float32) / 255, (0, 0), 3)[..., None]
    return (img * (1 - a) + src * a).clip(0, 255).astype(np.uint8)


def fill_blocks(img, m, blocks, forbid):
    """Maska wypełniana po kawałku: każdy prostokąt to jedna ostra kopia ściany z przesunięciem
    (dx, dy) w podanym zakresie, które najlepiej łączy się z otoczeniem."""
    H, W = img.shape[:2]
    for bl in blocks:
        x0, y0, x1, y1 = bl['rect']
        part = np.zeros_like(m)
        part[y0:y1, x0:x1] = m[y0:y1, x0:x1]
        for key, keep_below in (('below', False), ('above', True)):
            if key in bl:            # linia łamana: 'below' = tylko nad nią, 'above' = tylko pod nią
                line = bl[key]
                yy = np.full(W, 1e9 if keep_below else -1e9, np.float32)
                xs_l = np.array([q[0] for q in line], np.float32); ys_l = np.array([q[1] for q in line], np.float32)
                xr = np.arange(W, dtype=np.float32)
                yy = np.interp(xr, xs_l, ys_l)
                grid = np.arange(H, dtype=np.float32)[:, None]
                part[(grid >= yy[None, :]) if not keep_below else (grid < yy[None, :])] = 0
        if part.sum() == 0:
            continue
        ys, xs = np.where(part > 0)
        ring = (cv2.dilate(part, np.ones((15, 15), np.uint8)) > 0) & (part == 0) & (m == 0)
        g = cv2.cvtColor(img, cv2.COLOR_RGB2GRAY).astype(np.float32)
        ry, rx = np.where(ring)
        best = None
        for dy in range(bl['dy'][0], bl['dy'][1] + 1, 2):
            for dx in range(bl['dx'][0], bl['dx'][1] + 1, 2):
                if (ys + dy).min() < 0 or (ys + dy).max() >= H or (xs + dx).min() < 0 or (xs + dx).max() >= W:
                    continue
                if forbid[ys + dy, xs + dx].any():
                    continue
                ok = (ry + dy >= 0) & (ry + dy < H) & (rx + dx >= 0) & (rx + dx < W)
                e = np.abs(g[ry[ok] + dy, rx[ok] + dx] - g[ry[ok], rx[ok]]).mean() if ok.any() else 0.0
                if best is None or e < best[0]:
                    best = (e, dx, dy)
        if best is None:
            print('   blok', bl['rect'], 'brak źródła')
            continue
        e, dx, dy = best
        print('   blok', bl['rect'], 'przesunięcie', dx, dy, 'błąd', round(float(e), 1))
        src = np.roll(np.roll(img, -dy, 0), -dx, 1)
        # wyrównanie jasności do otoczenia i ostra krawędź (1 px)
        if ring.any():
            sh = img[ry, rx].astype(np.float32).mean(0) - src[ry, rx].astype(np.float32).mean(0)
            src = (src.astype(np.float32) + sh * 0.6).clip(0, 255)
        a = cv2.GaussianBlur((part > 0).astype(np.float32), (0, 0), 1.0)[..., None]
        img = (img * (1 - a) + src * a).clip(0, 255).astype(np.uint8)
        forbid = forbid.copy()
    return img


def fill_columns(img, m, band=14, top_only=False):
    """Każda kolumna: interpolacja koloru tkaniny z pasa nad i pod obszarem (bez jasnych napisów)."""
    out = img.astype(np.float32).copy()
    ys, xs = np.where(m > 0)
    H = img.shape[0]
    cols = {}
    for x in range(xs.min(), xs.max() + 1):
        col = np.where(m[:, x] > 0)[0]
        if not len(col):
            continue
        y0, y1 = col.min(), col.max()
        def samp(a, b):
            seg = img[max(a, 0):min(b, H), x].astype(np.float32)
            if not len(seg):
                return None
            l = seg.mean(1)
            return np.median(seg[l <= np.percentile(l, 50)], 0)
        cols[x] = (y0, y1, samp(y0 - band, y0 - 2), None if top_only else samp(y1 + 2, y1 + band))
    xs_sorted = sorted(cols)
    # wygładzenie w poziomie, żeby nie było pionowych pasków
    top = np.array([c[2] if c[2] is not None else c[3] for c in (cols[x] for x in xs_sorted)])
    bot = np.array([c[3] if c[3] is not None else c[2] for c in (cols[x] for x in xs_sorted)])
    k = 5
    ker = np.ones(k) / k
    pad = lambda v: np.pad(v, ((k // 2, k // 2), (0, 0)), mode='edge')
    top = np.stack([np.convolve(pad(top)[:, i], ker, 'valid') for i in range(3)], 1)
    bot = np.stack([np.convolve(pad(bot)[:, i], ker, 'valid') for i in range(3)], 1)
    rng = np.random.default_rng(2)
    for i, x in enumerate(xs_sorted):
        y0, y1 = cols[x][0], cols[x][1]
        t = np.linspace(0, 1, y1 - y0 + 1)[:, None]
        out[y0:y1 + 1, x] = top[i] * (1 - t) + bot[i] * t + rng.normal(0, 1.5, (len(t), 1))
    a = cv2.GaussianBlur(m.astype(np.float32) / 255, (0, 0), 1.5)[..., None]
    sm = cv2.GaussianBlur(out, (0, 0), 0.8)
    return (img * (1 - a) + sm * a).clip(0, 255).astype(np.uint8)


def draw_board(img, poly, col, dark):
    """Nowa tabliczka/proporzec w miejscu starego znaku."""
    p = np.array(poly, np.int32)
    out = img.copy()
    cv2.fillPoly(out, [p], [int(v) for v in col], lineType=cv2.LINE_AA)
    # lekki gradient: ciemniej na dole
    m = np.zeros(img.shape[:2], np.uint8); cv2.fillPoly(m, [p], 255)
    ys = np.where(m > 0)[0]; y0, y1 = ys.min(), ys.max()
    g = np.clip((np.arange(img.shape[0]) - y0) / max(y1 - y0, 1), 0, 1)[:, None, None]
    shade = (1 - 0.25 * g)
    out = np.where(m[..., None] > 0, (out * shade).clip(0, 255), out).astype(np.uint8)
    cv2.polylines(out, [p], True, [int(v) for v in dark], 5, lineType=cv2.LINE_AA)
    return out


def process(room, items, crest):
    src = BAK + room + '.png'
    os.makedirs(BAK, exist_ok=True)
    if not os.path.exists(src):
        shutil.copy('art/rooms/%s.png' % room, src)
    img = np.array(Image.open(src).convert('RGB'))
    H, W = img.shape[:2]
    ch, cw = crest.shape[:2]
    for it in items:
        m = cover_mask(it, img.shape)
        # kolory w tym miejscu: najciemniejsze i najjaśniejsze piksele starego herbu
        px = img[m > 0].astype(np.float32)
        lum = px.mean(1)
        lo = px[lum <= np.percentile(lum, 6)].mean(0)
        hi = px[lum >= np.percentile(lum, 97)].mean(0)
        hi = hi * it.get('level', 1.0)
        # zamalowanie starego herbu
        if it.get('fill') == 'clone':
            wall = m.copy()
            if 'board' in it:
                bm = np.zeros_like(m); cv2.fillPoly(bm, [np.array(it['board'], np.int32)], 255)
                wall[cv2.erode(bm, np.ones((7, 7), np.uint8)) > 0] = 0
            forbid = cv2.dilate(m, np.ones((41, 41), np.uint8)) > 0
            for ax0, ay0, ax1, ay1 in it.get('avoid', []):
                forbid[ay0:ay1, ax0:ax1] = True
            parts = []
            for px0, py0, px1, py1 in it.get('parts', [[0, 0, img.shape[1], img.shape[0]]]):
                pm = np.zeros_like(wall); pm[py0:py1, px0:px1] = wall[py0:py1, px0:px1]
                n, lab = cv2.connectedComponents((pm > 0).astype(np.uint8))
                parts += [((lab == k) * 255).astype(np.uint8) for k in range(1, n)]
            for part in parts:
                if part.sum() / 255 < 30:
                    continue
                img = fill_clone(img, part, forbid)
        elif it.get('fill') == 'blocks':
            forbid = np.zeros(img.shape[:2], bool)
            forbid[m > 0] = True
            forbid[700:880, 1100:1190] = True          # plakat z pizzą
            forbid[:300, :] = True                     # sufit i belki
            forbid[:, 1270:] = True                    # filar
            done = np.zeros_like(m)
            for bl in it['blocks']:
                img = fill_blocks(img, m, [bl], forbid & ~(done > 0))
                x0, y0, x1, y1 = bl['rect']
                done[y0:y1, x0:x1] = np.maximum(done[y0:y1, x0:x1], m[y0:y1, x0:x1])
        elif it.get('fill') == 'flat':
            img = fill_fabric(img, m)
        elif it.get('fill') == 'fabric':
            img = fill_columns(img, m, top_only=it.get('top_only', False))
        else:
            img = cv2.inpaint(img, cv2.dilate(m, np.ones((5, 5), np.uint8)), 7, cv2.INPAINT_TELEA)
        if 'board' in it:
            mid = px[(lum > np.percentile(lum, 40)) & (lum < np.percentile(lum, 85))]
            img = draw_board(img, it['board'], np.median(mid, 0) * 0.85, lo)
        # nowy herb w czworokącie
        q = quad_of(it, cw, ch)
        M = cv2.getPerspectiveTransform(np.array([(0, 0), (cw, 0), (cw, ch), (0, ch)], np.float32), q)
        warped = cv2.warpPerspective(crest, M, (W, H), flags=cv2.INTER_AREA if True else cv2.INTER_LINEAR,
                                     borderValue=(0, 0, 0, 0))
        a = warped[..., 3:4] / 255.0
        rgb = warped[..., :3] / 255.0
        # 0..1 -> lo..hi (ten sam kontrast i odcień co w starym herbie), lekko zmiękczone krawędzie
        col = lo + rgb * (hi - lo)
        col = cv2.GaussianBlur(col, (0, 0), 0.6)
        a = cv2.GaussianBlur(a, (0, 0), 0.6)[..., None]
        img = (img * (1 - a) + col * a).clip(0, 255).astype(np.uint8)
    Image.fromarray(img).save('art/rooms/%s.png' % room)
    print(room, len(items), 'herb(y)')


if __name__ == '__main__':
    crest = load_crest()
    rooms = sys.argv[1:] or list(CRESTS)
    for r in rooms:
        process(r, CRESTS[r], crest)
