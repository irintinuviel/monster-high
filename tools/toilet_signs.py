"""Piktogramy na drzwi toalet: syrena (dziewczęta) i tryton (chłopcy).
Uruchom w folderze gry:  python tools/toilet_signs.py
Zapisuje art/ui/toilet_signs/siren.png i triton.png (256x256, dwukolorowe jak ikony sal)."""
import math, os
from PIL import Image, ImageDraw

BG = (52, 16, 72)
FG = (255, 150, 214)
S = 1024
OUT = os.path.join(os.path.dirname(__file__), "..", "art", "ui", "toilet_signs")


def bez(p0, p1, p2, n=40):
    return [((1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * p1[0] + t * t * p2[0],
             (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * p1[1] + t * t * p2[1]) for t in [k / n for k in range(n + 1)]]


def tail(d, x0, sway):
    # ogon: od bioder zwęża się i skręca, na końcu płetwa
    left = bez((x0 - 120, 560), (x0 - 110 + sway, 740), (x0 - 20 + sway * 1.6, 860))
    right = bez((x0 + 120, 560), (x0 + 120 + sway, 720), (x0 + 30 + sway * 1.6, 860))
    d.polygon(left + right[::-1], fill=FG)
    fx, fy = x0 + 5 + sway * 1.6, 850
    d.polygon([(fx, fy), (fx - 150, fy + 90), (fx - 110, fy + 125), (fx, fy + 70),
               (fx + 110, fy + 125), (fx + 150, fy + 90)], fill=FG)
    for k in range(3):                       # łuski
        y = 610 + k * 70
        d.arc([x0 - 70 + sway * k * 0.3, y - 30, x0 + 10 + sway * k * 0.3, y + 30], 20, 160, fill=BG, width=14)
        d.arc([x0 - 10 + sway * k * 0.3, y - 30, x0 + 70 + sway * k * 0.3, y + 30], 20, 160, fill=BG, width=14)


def siren():
    im = Image.new("RGB", (S, S), BG); d = ImageDraw.Draw(im)
    x0 = 470
    # długie włosy falujące w wodzie za głową (w lewo), trzy pasma
    for k, (dy, ln) in enumerate(((0, 1.0), (40, 0.9), (80, 0.75))):
        top = bez((x0 - 10, 165 + dy), (x0 - 200 * ln, 240 + dy), (x0 - 150 * ln, 420 + dy))
        bot = bez((x0 - 150 * ln, 420 + dy), (x0 - 300 * ln, 330 + dy * 0.5), (x0 - 60, 200 + dy))
        d.line(top, fill=FG, width=58 - k * 8, joint="curve")
        d.line(bez((x0 - 150 * ln, 420 + dy), (x0 - 250 * ln, 520 + dy), (x0 - 320 * ln, 470 + dy)), fill=FG,
               width=44 - k * 8, joint="curve")
    d.ellipse([x0 - 72, 130, x0 + 72, 274], fill=FG)            # głowa
    d.pieslice([x0 - 84, 118, x0 + 84, 286], 150, 330, fill=FG)  # grzywka
    d.rectangle([x0 - 22, 266, x0 + 22, 320], fill=FG)          # szyja
    # tułów - talia osy, biodra przechodzą w ogon
    d.polygon([(x0 - 92, 320), (x0 + 92, 320), (x0 + 60, 450), (x0 + 120, 560), (x0 - 120, 560), (x0 - 60, 450)], fill=FG)
    # stanik z muszelek
    for sx in (-1, 1):
        cx, cy = x0 + sx * 42, 378
        d.pieslice([cx - 40, cy - 34, cx + 40, cy + 40], 180, 360, fill=BG)
        for k in range(3):
            a = math.radians(205 + k * 65)
            d.line([(cx, cy + 2), (cx + 36 * math.cos(a), cy + 2 + 36 * math.sin(a))], fill=FG, width=8)
    # ręce: lewa na biodrze, prawa macha
    d.line([(x0 - 84, 335), (x0 - 160, 430), (x0 - 80, 480)], fill=FG, width=40, joint="curve")
    d.line([(x0 + 84, 335), (x0 + 175, 300), (x0 + 220, 200)], fill=FG, width=40, joint="curve")
    d.ellipse([x0 + 195, 160, x0 + 250, 215], fill=FG)
    tail(d, x0, 70)
    return im


def triton():
    im = Image.new("RGB", (S, S), BG); d = ImageDraw.Draw(im)
    x0 = 450
    # trójząb w prawej ręce
    tx = x0 + 230
    d.rectangle([tx - 16, 120, tx + 16, 900], fill=FG)
    d.rectangle([tx - 110, 220, tx + 110, 255], fill=FG)
    for dx in (-110, 0, 110):
        d.rectangle([tx + dx - 16, 110 if dx else 70, tx + dx + 16, 240], fill=FG)
        d.polygon([(tx + dx - 34, 120 if dx else 80), (tx + dx + 34, 120 if dx else 80), (tx + dx, 50 if dx else 10)], fill=FG)
    # korona
    d.polygon([(x0 - 85, 175), (x0 - 70, 105), (x0 - 35, 150), (x0, 90), (x0 + 35, 150), (x0 + 70, 105), (x0 + 85, 175)], fill=FG)
    d.ellipse([x0 - 78, 160, x0 + 78, 320], fill=FG)            # głowa
    d.rectangle([x0 - 34, 300, x0 + 34, 350], fill=FG)          # szyja
    d.polygon([(x0 - 150, 350), (x0 + 150, 350), (x0 + 120, 560), (x0 - 120, 560)], fill=FG)  # szerokie barki
    d.line([(x0 - 60, 420), (x0, 450), (x0 + 60, 420)], fill=BG, width=12)   # mięśnie klatki
    d.line([(x0, 450), (x0, 540)], fill=BG, width=10)
    # ręce: lewa w bok, prawa trzyma trójząb
    d.line([(x0 - 145, 365), (x0 - 230, 480), (x0 - 180, 580)], fill=FG, width=54, joint="curve")
    d.line([(x0 + 145, 365), (tx - 10, 440)], fill=FG, width=54)
    d.ellipse([tx - 40, 410, tx + 40, 480], fill=FG)
    tail(d, x0, -60)
    return im


def finish(im):
    out = im.resize((256, 256), Image.LANCZOS)
    return out


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for name, fn in (("siren", siren), ("triton", triton)):
        finish(fn()).save(os.path.join(OUT, name + ".png"))
        print("ok", name)
