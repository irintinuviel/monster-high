"""Ikony sal (dwukolorowe) do tabliczek obok drzwi w korytarzach.
Uruchom w folderze gry:  python tools/room_icons.py
Zapisuje art/ui/room_icons/<id pokoju>.png (256x256): jasny symbol na ciemnym tle."""
import math, os
from PIL import Image, ImageDraw

BG = (52, 16, 72)
FG = (255, 150, 214)
S = 1024                     # rysujemy 4x większe i zmniejszamy (gładkie krawędzie)
OUT = os.path.join(os.path.dirname(__file__), "..", "art", "ui", "room_icons")


def new():
    im = Image.new("RGB", (S, S), BG)
    return im, ImageDraw.Draw(im)


def rot_poly(pts, cx, cy, ang):
    a = math.radians(ang)
    return [(cx + (x - cx) * math.cos(a) - (y - cy) * math.sin(a),
             cy + (x - cx) * math.sin(a) + (y - cy) * math.cos(a)) for x, y in pts]


def ellipse_poly(cx, cy, rx, ry, ang=0.0, n=72):
    pts = [(cx + rx * math.cos(2 * math.pi * k / n), cy + ry * math.sin(2 * math.pi * k / n)) for k in range(n)]
    return rot_poly(pts, cx, cy, ang)


def thick_line(d, pts, w, col):
    d.line(pts, fill=col, width=w, joint="curve")
    for p in (pts[0], pts[-1]):
        d.ellipse([p[0] - w / 2, p[1] - w / 2, p[0] + w / 2, p[1] + w / 2], fill=col)


def library(d):            # otwarta książka
    d.polygon([(130, 300), (500, 360), (500, 760), (130, 700)], fill=FG)
    d.polygon([(894, 300), (524, 360), (524, 760), (894, 700)], fill=FG)
    for k in range(4):
        y = 420 + k * 70
        d.line([(190, y - 40 + k * 2), (440, y)], fill=BG, width=22)
        d.line([(834, y - 40 + k * 2), (584, y)], fill=BG, width=22)
    d.polygon([(110, 720), (512, 790), (914, 720), (914, 760), (512, 830), (110, 760)], fill=FG)


def projector_room(d):     # szpula filmu
    d.ellipse([200, 200, 760, 760], fill=FG)
    for k in range(6):
        a = 2 * math.pi * k / 6 - math.pi / 2
        cx, cy = 480 + 170 * math.cos(a), 480 + 170 * math.sin(a)
        d.ellipse([cx - 62, cy - 62, cx + 62, cy + 62], fill=BG)
    d.ellipse([445, 445, 515, 515], fill=BG)
    d.polygon([(700, 640), (900, 820), (840, 880), (640, 700)], fill=FG)
    for k in range(3):
        t = 0.25 + k * 0.25
        x, y = 700 + 170 * t, 640 + 180 * t
        d.rectangle([x - 14, y - 14, x + 14, y + 14], fill=BG)


def creepateria(d):        # klosz na talerzu
    d.pieslice([200, 300, 824, 924], 180, 360, fill=FG)
    d.ellipse([462, 240, 562, 340], fill=FG)
    d.rounded_rectangle([140, 620, 884, 680], 30, fill=FG)
    d.arc([290, 390, 734, 834], 200, 250, fill=BG, width=34)


def toilets(d):            # sedes
    d.rounded_rectangle([300, 160, 724, 380], 40, fill=FG)
    d.ellipse([220, 400, 804, 600], fill=FG)
    d.polygon([(300, 540), (724, 540), (640, 800), (384, 800)], fill=FG)
    d.rounded_rectangle([340, 790, 684, 860], 20, fill=FG)
    d.rounded_rectangle([380, 220, 480, 260], 15, fill=BG)
    d.ellipse([300, 440, 724, 560], fill=BG)
    d.ellipse([330, 455, 694, 545], fill=FG)


def casketball_court(d):   # piłka
    d.ellipse([170, 170, 854, 854], fill=FG)
    d.line([(512, 170), (512, 854)], fill=BG, width=30)
    d.line([(170, 512), (854, 512)], fill=BG, width=30)
    d.arc([-60, 250, 400, 774], -55, 55, fill=BG, width=30)
    d.arc([624, 250, 1084, 774], 125, 235, fill=BG, width=30)


def locker_room(d):        # szafka-trumna
    pts = [(400, 130), (624, 130), (760, 380), (680, 900), (344, 900), (264, 380)]
    d.polygon(pts, fill=FG)
    for k in range(4):
        y = 250 + k * 50
        d.rounded_rectangle([440, y, 584, y + 22], 10, fill=BG)
    d.rounded_rectangle([600, 520, 640, 660], 16, fill=BG)


def aula(d):               # scena z kurtyną
    d.rectangle([140, 150, 884, 230], fill=FG)                    # lambrekin
    for k in range(6):
        x = 140 + k * 124
        d.pieslice([x, 170, x + 124, 290], 0, 180, fill=FG)
    d.polygon([(160, 230), (380, 230), (300, 560), (330, 760), (160, 760)], fill=FG)   # kurtyny
    d.polygon([(864, 230), (644, 230), (724, 560), (694, 760), (864, 760)], fill=FG)
    for x in (210, 260):
        d.line([(x, 260), (x, 740)], fill=BG, width=14)
    for x in (814, 764):
        d.line([(x, 260), (x, 740)], fill=BG, width=14)
    d.rounded_rectangle([100, 770, 924, 860], 20, fill=FG)          # deski sceny
    d.ellipse([462, 560, 562, 660], fill=FG)                       # mikrofon na statywie
    d.rectangle([502, 650, 522, 770], fill=FG)
    d.polygon([(450, 770), (574, 770), (512, 730)], fill=FG)


def biteology(d):          # muchołówka w doniczce: otwarta paszcza u góry, zamknięta niżej, liść
    def shape(pts):                      # wypełniony kształt z ciemnym obrysem (oddziela części)
        d.polygon(pts, fill=FG, outline=BG, width=14)

    def half(cx, cy, rx, ry_top, ry_bot, ang, n=48):
        pts = [(cx + rx * math.cos(math.pi + math.pi * k / n), cy - ry_top * math.sin(math.pi * k / n)) for k in range(n + 1)]
        pts += [(cx + rx * math.cos(math.pi * k / n), cy + ry_bot * math.sin(math.pi * k / n)) for k in range(1, n)]
        return rot_poly(pts, cx, cy, ang)

    def teeth(cx, cy, rx, ry, ang, a0, a1, n, ln, w=15):
        for k in range(n):
            t = math.radians(a0 + (a1 - a0) * k / (n - 1))
            x, y = cx + rx * math.cos(t), cy + ry * math.sin(t)
            p0 = rot_poly([(x, y), (x + ln * math.cos(t), y + ln * math.sin(t))], cx, cy, ang)
            thick_line(d, p0, w, FG)

    # doniczka: rant, korpus zwężający się w dół, pas
    d.polygon([(355, 700), (685, 700), (645, 950), (395, 950)], fill=FG)
    d.line([(372, 820), (668, 820)], fill=BG, width=14)
    d.rounded_rectangle([320, 640, 720, 718], 22, fill=FG, outline=BG, width=12)
    d.ellipse([372, 650, 668, 690], fill=BG)                                   # ziemia
    # dolna, zamknięta pułapka (z lewej)
    teeth(370, 575, 150, 85, -14, 195, 345, 9, 42)
    shape(half(370, 575, 150, 85, 42, -14))
    thick_line(d, [(500, 600), (548, 556)], 32, FG)
    # łodyga i liść
    stem = [(515, 668), (528, 590), (565, 510), (618, 430), (645, 350), (628, 290), (612, 240)]
    for i in range(len(stem) - 1):                                              # gładka łodyga z kółek
        for k in range(12):
            t = k / 12.0
            x = stem[i][0] + (stem[i + 1][0] - stem[i][0]) * t
            y = stem[i][1] + (stem[i + 1][1] - stem[i][1]) * t
            d.ellipse([x - 20, y - 20, x + 20, y + 20], fill=FG)
    shape(ellipse_poly(728, 448, 120, 46, -12))
    d.line([(625, 468), (830, 426)], fill=BG, width=12)
    # otwarta paszcza: dolna szczęka (miska z wnętrzem) i uniesiona górna kopuła
    teeth(430, 330, 205, 82, -10, 100, 250, 8, 44)
    shape(ellipse_poly(430, 330, 205, 82, -10))
    d.polygon(ellipse_poly(435, 318, 150, 44, -10), fill=BG)
    teeth(425, 205, 215, 0, -12, 165, 15, 9, 0)
    for k in range(9):                                                          # zęby pod kopułą
        x = 250 + k * 44
        p0 = rot_poly([(x, 210), (x - 6, 262)], 425, 205, -12)
        thick_line(d, p0, 14, FG)
    shape(half(425, 205, 215, 125, 18, -12))
    d.polygon(ellipse_poly(390, 140, 75, 24, -22), fill=BG)                     # połysk


def school_shop(d):        # torba na zakupy
    d.polygon([(220, 360), (804, 360), (860, 880), (164, 880)], fill=FG)
    d.arc([350, 160, 674, 520], 180, 360, fill=FG, width=50)
    d.ellipse([340, 410, 390, 460], fill=BG)
    d.ellipse([634, 410, 684, 460], fill=BG)


def dead_languages(d):     # zwój
    d.rectangle([260, 230, 764, 790], fill=FG)
    d.rounded_rectangle([200, 170, 824, 270], 50, fill=FG)
    d.rounded_rectangle([200, 750, 824, 850], 50, fill=FG)
    d.line([(220, 220), (804, 220)], fill=BG, width=14)
    d.line([(220, 800), (804, 800)], fill=BG, width=14)
    for k in range(6):
        y = 330 + k * 70
        d.rounded_rectangle([330, y, 694 - (k % 3) * 60, y + 26], 13, fill=BG)


def clawculus(d):          # + − × ÷
    d.rounded_rectangle([190, 330, 450, 390], 25, fill=FG)
    d.rounded_rectangle([290, 230, 350, 490], 25, fill=FG)
    d.rounded_rectangle([574, 330, 834, 390], 25, fill=FG)
    for a in (45, -45):
        d.polygon(rot_poly([(190, 605), (450, 605), (450, 665), (190, 665)], 320, 635, a), fill=FG)
    d.rounded_rectangle([574, 605, 834, 665], 25, fill=FG)
    d.ellipse([674, 505, 734, 565], fill=FG)
    d.ellipse([674, 705, 734, 765], fill=FG)


def greenhouse(d):         # roślina w doniczce
    d.polygon([(330, 600), (694, 600), (640, 880), (384, 880)], fill=FG)
    d.rectangle([300, 570, 724, 630], fill=FG)
    d.rectangle([494, 300, 530, 590], fill=FG)
    d.polygon(ellipse_poly(380, 400, 150, 60, -35), fill=FG)
    d.polygon(ellipse_poly(644, 340, 150, 60, 35), fill=FG)
    d.polygon(ellipse_poly(512, 200, 60, 130, 0), fill=FG)
    d.line([(390, 640), (634, 640)], fill=BG, width=18)


def art_class(d):          # paleta i pędzel
    d.polygon(ellipse_poly(470, 540, 330, 250, -15), fill=FG)
    d.ellipse([500, 600, 600, 700], fill=BG)
    for cx, cy in [(300, 520), (370, 400), (500, 360), (630, 400), (330, 650)]:
        d.ellipse([cx - 45, cy - 45, cx + 45, cy + 45], fill=BG)
    d.polygon(rot_poly([(700, 160), (740, 160), (740, 600), (700, 600)], 720, 380, 35), fill=FG)
    d.polygon(rot_poly([(690, 590), (750, 590), (720, 700)], 720, 380, 35), fill=FG)


def recreation_room(d):    # pad do gier
    d.rounded_rectangle([210, 340, 814, 620], 140, fill=FG)
    d.polygon(ellipse_poly(300, 640, 115, 175, 20), fill=FG)
    d.polygon(ellipse_poly(724, 640, 115, 175, -20), fill=FG)
    d.rounded_rectangle([280, 445, 420, 495], 12, fill=BG)       # krzyżak
    d.rounded_rectangle([325, 400, 375, 540], 12, fill=BG)
    for cx, cy in [(690, 410), (750, 470), (630, 470), (690, 530)]:   # przyciski
        d.ellipse([cx - 32, cy - 32, cx + 32, cy + 32], fill=BG)
    d.ellipse([436, 506, 500, 570], fill=BG)                     # gałki
    d.ellipse([524, 506, 588, 570], fill=BG)


def teachers_lounge(d):    # kubek z parą
    d.rounded_rectangle([230, 420, 660, 860], 50, fill=FG)
    d.ellipse([580, 500, 820, 760], fill=FG)
    d.ellipse([630, 550, 770, 710], fill=BG)
    d.rectangle([560, 520, 640, 740], fill=FG)
    for x in (340, 450, 560):
        d.arc([x - 50, 180, x + 50, 300], 90, 270, fill=FG, width=26)
        d.arc([x - 50, 280, x + 50, 400], 270, 90, fill=FG, width=26)


def egyptology(d):         # ankh
    d.ellipse([352, 120, 672, 470], fill=FG)
    d.ellipse([432, 200, 592, 400], fill=BG)
    d.rectangle([462, 440, 562, 900], fill=FG)
    d.rectangle([250, 470, 774, 560], fill=FG)


def mad_science(d):        # kolba
    d.rectangle([430, 150, 594, 420], fill=FG)
    d.rounded_rectangle([390, 130, 634, 180], 20, fill=FG)
    d.polygon([(430, 400), (594, 400), (840, 820), (184, 820)], fill=FG)
    d.rounded_rectangle([184, 790, 840, 880], 40, fill=FG)
    for cx, cy, r in [(420, 700, 50), (560, 640, 36), (620, 760, 42), (500, 560, 26)]:
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=BG)
    d.line([(450, 260), (574, 260)], fill=BG, width=18)


def infirmary(d):          # krzyż w sercu
    d.ellipse([170, 200, 530, 560], fill=FG)
    d.ellipse([494, 200, 854, 560], fill=FG)
    d.polygon([(190, 450), (512, 880), (834, 450), (512, 400)], fill=FG)
    d.rectangle([462, 330, 562, 690], fill=BG)
    d.rectangle([332, 460, 692, 560], fill=BG)


def headmistress_office(d):  # klucz
    d.ellipse([170, 300, 470, 600], fill=FG)
    d.ellipse([250, 380, 390, 520], fill=BG)
    d.rectangle([450, 415, 880, 485], fill=FG)
    d.rectangle([740, 485, 800, 620], fill=FG)
    d.rectangle([820, 485, 880, 580], fill=FG)
    d.ellipse([290, 410, 350, 470], fill=FG)


# toilets: bez tabliczki (funkcja zostaje, gdyby była potrzebna)
ICONS = [library, projector_room, creepateria, casketball_court, locker_room, aula,
         biteology, school_shop, dead_languages, clawculus, greenhouse, art_class,
         recreation_room, teachers_lounge, egyptology, mad_science, infirmary, headmistress_office]


def main():
    os.makedirs(OUT, exist_ok=True)
    for fn in ICONS:
        im, d = new()
        fn(d)
        im.resize((256, 256), Image.LANCZOS).save(os.path.join(OUT, fn.__name__ + ".png"))
    print("zapisano", len(ICONS), "ikon w", os.path.normpath(OUT))


if __name__ == "__main__":
    main()
