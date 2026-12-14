"""Tworzy font „MH Alphabet” z obrazka z alfabetem Monster High (mhfont.jpg):
wycina każdy znak, powiększa, wygładza, obrysowuje krzywymi (potrace) i składa font OTF.
użycie: python make_mhfont.py <mhfont.jpg> <wyjście.otf>"""
import sys
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage
import potrace
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.t2CharStringPen import T2CharStringPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.recordingPen import RecordingPen

src, out = sys.argv[1], sys.argv[2]
rgb = np.asarray(Image.open(src).convert("RGB")).astype(float)
ink = np.clip((rgb[:, :, 0] - rgb[:, :, 1]) / 200.0, 0, 1)       # róż = dużo R, mało G
mask = ink > 0.35

UP = 8                 # powiększenie przed obrysem (gładsze krzywe)
CAP_PX = 78.0          # wysokość wielkiej litery w pikselach obrazka
CAP = 720.0            # ... w jednostkach fontu
S = CAP / CAP_PX
SB = 45                # odstęp z boku litery
GROW = 1.1             # pogrubienie kresek (px obrazka z każdej strony)
HOLE = 0.9             # powiększenie otworów w literach (R, P, B, A...)

def boxes(a, b):
    cols = mask[a:b].sum(0) > 0
    out, s = [], None
    for x, c in enumerate(list(cols) + [False]):
        if c and s is None: s = x
        if not c and s is not None:
            out.append((s, x)); s = None
    return out

# rzędy: (góra wycinka, dół wycinka, linia bazowa, znaki)
ROWS = [
    (131, 213, 211, "ABCDEFGHIJKLMN"),
    (227, 321, 319, "ÑOPQRSTUVWXYZ"),
    (347, 438, None, "123456789¡!¿?"),
    (456, 549, None, "()$@&"),
]

def trace(crop):
    """crop: wycinek 'ink' 0..1 -> lista konturów [(start, [segmenty])] w px wycinka"""
    img = Image.fromarray((crop * 255).astype(np.uint8))
    img = img.resize((crop.shape[1] * UP, crop.shape[0] * UP), Image.LANCZOS)
    img = img.filter(ImageFilter.GaussianBlur(UP * 0.45))
    k = int(GROW * UP) * 2 + 1
    if k > 1:
        # otwory w literach (R, B, A, O...) zapamiętane przed pogrubieniem,
        # żeby pogrubienie ich nie zalało
        hk = int(HOLE * UP) * 2 + 1
        ink_m = ndimage.binary_closing(crop > 0.35, iterations=1)
        holes = ndimage.binary_fill_holes(ink_m) & ~ink_m
        lab, n = ndimage.label(holes)
        for idx in range(1, n + 1):                      # drobne dziurki to szum obrazka, nie otwory
            if (lab == idx).sum() < 6:
                holes[lab == idx] = False
        hole_img = Image.fromarray((holes * 255).astype(np.uint8)).resize(img.size, Image.LANCZOS)
        hole_img = hole_img.filter(ImageFilter.GaussianBlur(UP * 0.5))
        hole_img = hole_img.point(lambda v: 255 if v > 110 else 0)
        hole_img = hole_img.filter(ImageFilter.MaxFilter(hk)).filter(ImageFilter.GaussianBlur(UP * 0.3))
        h = np.asarray(hole_img).astype(float) / 255.0
        img = img.filter(ImageFilter.MaxFilter(k))     # pogrubienie
        img = img.filter(ImageFilter.GaussianBlur(UP * 0.3))
        a = np.asarray(img).astype(float) * (1.0 - h)   # otwory wycięte z powrotem, trochę większe
        img = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    bm = potrace.Bitmap(np.asarray(img) <= 120)       # potrace: ciemne = tusz
    return bm.trace(turdsize=UP * UP * 2, alphamax=1.1, opticurve=True, opttolerance=0.35)

glyphs = {}            # nazwa -> (RecordingPen w jednostkach fontu, szerokość)

def to_pen(plist, x0, baseline, crop_top):
    """kontury potrace -> RecordingPen; x od lewej krawędzi znaku, y w górę od linii bazowej"""
    rec = RecordingPen()
    def P(p):
        px = p.x / UP; py = p.y / UP + crop_top
        return ((px - x0 + GROW) * S + SB, (baseline - py - GROW * 0.5) * S)
    for curve in plist:
        rec.moveTo(P(curve.start_point))
        for seg in curve.segments:
            if seg.is_corner:
                rec.lineTo(P(seg.c)); rec.lineTo(P(seg.end_point))
            else:
                rec.curveTo(P(seg.c1), P(seg.c2), P(seg.end_point))
        rec.closePath()
    return rec

for top, bot, base, chars in ROWS:
    bx = boxes(top, bot)
    assert len(bx) == len(chars), (chars, len(bx), bx)
    if base is None:     # linia bazowa = mediana dołów zwykłych znaków w rzędzie
        bottoms = []
        for (a, b), ch in zip(bx, chars):
            if ch in "¡¿()":
                continue
            ys = np.where(mask[top:bot, a:b].any(1))[0]
            bottoms.append(top + ys.max() + 1)
        base = float(np.median(bottoms))
    for (a, b), ch in zip(bx, chars):
        pad = 5
        crop = ink[top:bot, a - pad:b + pad].copy()
        crop[crop < 0.12] = 0
        plist = trace(crop)
        rec = to_pen(plist, pad, base, top)
        glyphs[ch] = (rec, (b - a + 2 * GROW) * S + 2 * SB)

# znaki interpunkcyjne dorysowane w stylu kropek z obrazka (romby)
def shifted(rec, dx=0, dy=0):
    r = RecordingPen()
    rec.replay(TransformPen(r, (1, 0, 0, 1, dx, dy)))
    return r

def merge(*recs):
    r = RecordingPen()
    for x in recs:
        x.replay(r)
    return r

def poly(pts):
    r = RecordingPen()
    r.moveTo(pts[0])
    for p in pts[1:]:
        r.lineTo(p)
    r.closePath()
    return r

D = 52                                     # pół-przekątna rombu
dot = poly([(SB + D, 0), (SB + 2 * D, D), (SB + D, 2 * D), (SB, D)])
dot_w = 2 * D + 2 * SB
glyphs["."] = (dot, dot_w)
glyphs[":"] = (merge(dot, shifted(dot, 0, 380)), dot_w)
# apostrof: zwężający się klin pod górną linią
glyphs["'"] = (poly([(SB + 12, CAP), (SB + 2 * D - 12, CAP), (SB + D + 8, CAP - 200), (SB + D - 8, CAP - 200)]), dot_w)
# przecinek: romb z ogonkiem w dół
glyphs[","] = (merge(dot, poly([(SB + D + 4, 20), (SB + 2 * D - 6, 30), (SB + D - 10, -150), (SB + D - 22, -150)])), dot_w)
stroke = 66
glyphs["-"] = (poly([(SB, 300), (SB + 230, 300), (SB + 230, 300 + stroke), (SB, 300 + stroke)]), 230 + 2 * SB)

# ---------- font ----------
names = {" ": "space", ".": "period", ":": "colon", "'": "quotesingle", ",": "comma", "-": "hyphen",
         "¡": "exclamdown", "!": "exclam", "¿": "questiondown", "?": "question", "(": "parenleft",
         ")": "parenright", "$": "dollar", "@": "at", "&": "ampersand", "Ñ": "Ntilde"}
digits = {"1": "one", "2": "two", "3": "three", "4": "four", "5": "five", "6": "six", "7": "seven", "8": "eight", "9": "nine"}
names.update(digits)
def gname(ch): return names.get(ch, ch)

order = [".notdef", "space"] + [gname(c) for c in glyphs]
cmap = {32: "space"}
for ch in glyphs:
    cmap[ord(ch)] = gname(ch)
    if ch.isalpha():
        cmap[ord(ch.lower())] = gname(ch)        # małe litery = wielkie (font ma tylko wersaliki)
cmap[ord("0")] = "O"
cmap[ord("ñ")] = "Ntilde"
cmap[ord("’")] = "quotesingle"
cmap[ord("‘")] = "quotesingle"

fb = FontBuilder(1000, isTTF=False)
fb.setupGlyphOrder(order)
fb.setupCharacterMap(cmap)
charstrings, metrics = {}, {}
def cs(rec, w):
    pen = T2CharStringPen(int(round(w)), None)
    rec.replay(pen)
    return pen.getCharString()
empty = RecordingPen()
charstrings[".notdef"] = cs(empty, 500); metrics[".notdef"] = (500, 0)
charstrings["space"] = cs(empty, 260); metrics["space"] = (260, 0)
for ch, (rec, w) in glyphs.items():
    n = gname(ch)
    charstrings[n] = cs(rec, w)
    metrics[n] = (int(round(w)), SB)
fb.setupCFF("MHAlphabet-Regular", {"FullName": "MH Alphabet"}, charstrings, {})
from fontTools.pens.boundsPen import BoundsPen
lsb = {".notdef": 0, "space": 0}
for ch, (rec, w) in glyphs.items():
    bp = BoundsPen(None); rec.replay(bp)
    lsb[gname(ch)] = int(bp.bounds[0]) if bp.bounds else 0
fb.setupHorizontalMetrics({n: (metrics[n][0], lsb[n]) for n in order})
fb.setupHorizontalHeader(ascent=830, descent=-110)       # wersaliki wyśrodkowane w linii
fb.setupNameTable({"familyName": "MH Alphabet", "styleName": "Regular",
                   "uniqueFontIdentifier": "MH Alphabet Regular 1.0", "fullName": "MH Alphabet",
                   "psName": "MHAlphabet-Regular", "version": "Version 1.0"})
fb.setupOS2(sTypoAscender=830, sTypoDescender=-110, sTypoLineGap=0, usWinAscent=830, usWinDescent=110,
            sCapHeight=int(CAP), sxHeight=int(CAP), achVendID="MHGM")
fb.setupPost()
fb.save(out)
print("saved", out, len(glyphs), "glyphs")
