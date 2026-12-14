"""Tworzy font „MH Balloon” w stylu Yellow Balloon: grube, kreskówkowe litery
z nierówną, podskakującą linią bazową. Podstawa: Luckiest Guy (Apache 2.0).
użycie: python make_balloon.py <LuckiestGuy.ttf> <wyjście.ttf>"""
import math, sys, hashlib
from fontTools.ttLib import TTFont
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.recordingPen import DecomposingRecordingPen

src, out = sys.argv[1], sys.argv[2]
f = TTFont(src)
gs = f.getGlyphSet()
glyf = f["glyf"]; hmtx = f["hmtx"]
upm = f["head"].unitsPerEm
cmap = f.getBestCmap()
letters = {g for c, g in cmap.items() if chr(c).isalnum()}

def jitter(name, salt):
    h = hashlib.md5((name + salt).encode()).digest()
    return h[0] / 255.0 * 2 - 1           # -1..1, stałe dla danej litery

new = {}
for name in f.getGlyphOrder():
    if name not in letters:
        continue
    rec = DecomposingRecordingPen(gs)
    gs[name].draw(rec)
    adv, lsb = hmtx[name]
    cx = adv / 2; cy = upm * 0.35
    ang = math.radians(jitter(name, "r") * 8.0)        # przechył do ±8°
    dy = jitter(name, "y") * upm * 0.085               # podskok do ±8,5% em
    s = 1.0 + jitter(name, "s") * 0.05                # lekko różne rozmiary
    ca, sa = math.cos(ang) * s, math.sin(ang) * s
    # obrót i skala wokół środka litery, potem przesunięcie w pionie
    t = (ca, sa, -sa, ca, cx - ca * cx + sa * cy, cy - sa * cx - ca * cy + dy)
    pen = TTGlyphPen(None)
    rec.replay(TransformPen(pen, t))
    new[name] = pen.glyph()
for name, g in new.items():
    glyf[name] = g
    g.recalcBounds(glyf)
    hmtx[name] = (hmtx[name][0], g.xMin if hasattr(g, "xMin") else 0)
# litery ciaśniej, jak w logotypach
for name in new:
    adv, lsb = hmtx[name]
for rec in f["name"].names:
    try:
        txt = rec.toUnicode()
    except Exception:
        continue
    if rec.nameID in (1, 4, 16, 18):
        rec.string = "MH Balloon"
    elif rec.nameID == 6:
        rec.string = "MHBalloon-Regular"
    elif rec.nameID == 3:
        rec.string = "MH Balloon Regular 1.0"
if "kern" in f:
    pass
f.save(out)
print("saved", out, len(new), "glyphs bounced")
