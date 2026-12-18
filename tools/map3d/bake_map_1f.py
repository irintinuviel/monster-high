"""Parter mapy według planu art/maps/plan_1f.png (2000 x 2000 px).

Współrzędne poniżej to osie ścian w pikselach tego planu. Skrypt dosuwa je do siatki mapy
(komórka = 1/7 pokoju w akademiku) i zapisuje art/maps/game/1f.png, 1f_ids.png oraz wpis 1f
w game/ui/map_data.gd. Pozostałe piętra zostają (2F robi bake_map3d.py).

usage (w folderze gry):  python tools/map3d/bake_map_1f.py
"""
import os
import numpy as np
from PIL import Image
from scipy import ndimage as nd

GAME = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(GAME, "art/maps/game")
DATA = os.path.join(GAME, "game/ui/map_data.gd")

S = 5                                  # px obrazka na komórkę
DORM_X0, DORM_W = 224.0, 63.65         # lewa ściana akademika i szerokość pokoju
CELL = DORM_W / 7                      # px planu na komórkę
PX_M = 17.55                           # px planu na metr korytarzy 3D
ZERO = (878.5, 1351.0)                 # punkt (0, 0) świata gry na planie

COR = (236, 224, 247)
ROOM = (192, 146, 226)
LINE = (46, 18, 66)
STAIR = (214, 196, 236)
GLOW = np.array([176, 98, 240])

HALLS = [("hall_west", "West Hallway", (804, 689, 953, 1365)), ("hall_north", "North Hallway", (734, 559, 1278, 689)),
         ("hall_east", "East Hallway", (1128, 689, 1278, 1365)), ("hall_south", "South Hallway", (1278, 1215, 1536, 1365)),
         ("dorms", "Dorm Hallway", (177, 989, 804, 1140))]
ROOMS = [("entrance", "entrance hall", "", (720, 1365, 1387, 1765)), ("library", "library", "", (574, 1217, 804, 1365)),
         ("projector_room", "projector room", "history class", (953, 1005, 1128, 1365)),
         ("creepateria", "creepateria", "", (953, 762, 1128, 1005)), ("toilets", "girls' toilets", "", (499, 516, 734, 750)),
         ("casketball_court", "casketball court", "", (841, 315, 1084, 559)), ("locker_room", "locker room", "", (1084, 315, 1328, 559)),
         ("aula", "aula", "", (1278, 979, 1536, 1215)), ("biteology", "biteology", "", (1387, 1365, 1536, 1601)),
         ("school_shop", "school shop", "", (1536, 1163, 1748, 1425)), ("kitchen", "kitchen", "", (953, 689, 1128, 762)),
         ("backstage", "backstage", "", (1278, 735, 1536, 979)), ("bathrooms", "bathrooms", "", (1298, 143, 1565, 315)),
         ("pool", "pool", "", (1328, 315, 1565, 559)), ("boys_toilets", "boys' toilets", "", (1278, 559, 1565, 735)),
         ("@1", "2F", "", (734, 1140, 804, 1217)), ("@3", "B", "", (1278, 979, 1348, 1108))]
DORMS = [("Toralei Scarah Operetta Jackson Ghoulia Draculaura Cleo Clawd", 912, 989),
         ("Spectra Rochelle Lagoona Heath Frankie Deuce Clawdeen Abbey", 1140, 1217)]
# drzwi: (oś ściany, od, do); "h" = ściana pozioma, "v" = pionowa; ostatnie: w którą stronę wchodzi próg
# (przejście locker room - pool, oś 1328, jest dodane: nie ma go na plan_1f.png;
# ściana w projector room na y 1292 jest na planie przez pomyłkę i jest pominięta)
DOORS = [("h", 315, 1425, 1474, -1), ("v", 1084, 412, 462, -1), ("v", 1328, 412, 462, -1), ("h", 559, 981, 1030, -1), ("h", 559, 1138, 1187, -1),
         ("v", 734, 599, 648, -1), ("v", 1278, 599, 648, 1), ("h", 762, 1016, 1065, -1), ("v", 953, 858, 908, 1),
         ("v", 953, 1124, 1173, 1), ("v", 1128, 1124, 1173, -1), ("v", 804, 1246, 1295, -1), ("h", 1365, 852, 901, 1),
         ("h", 1365, 1285, 1333, 1), ("h", 1365, 1437, 1486, 1), ("h", 1215, 1437, 1486, -1), ("h", 979, 1437, 1486, 1),
         ("v", 1536, 1272, 1321, 1), ("v", 804, 1145, 1186, 0), ("v", 1278, 1035, 1102, 0)]

rooms = list(ROOMS)
icons = {}
for names, y0, y1 in DORMS:
    for i, n in enumerate(names.split()):
        x = DORM_X0 + i * DORM_W
        rooms.append(("dorm_" + n.lower(), "", "", (x, y0, x + DORM_W, y1)))
        icons["dorm_" + n.lower()] = "res://art/ui/skulettes_mono/%s.png" % n
        DOORS.append(("h", 989 if y0 < 989 else 1140, x + 5, x + 45, 0))

MARG = 6                                                   # komórki na poświatę
X0 = DORM_X0 - CELL * (round((DORM_X0 - 177) / CELL) + MARG)
Y0 = 143 - CELL * MARG
cx = lambda v: int(round((v - X0) / CELL))
cy = lambda v: int(round((v - Y0) / CELL))
gw, gh = cx(1748) + 1 + MARG, cy(1765) + 1 + MARG

ids = np.zeros((gh, gw), np.int32)
fill = np.zeros((gh, gw, 3), np.float32)
wall = np.zeros((gh, gw), bool)
info = [{"index": 1, "id": "", "label": "", "sub": "", "pos": None, "w": 0}]


def area(r):
    return cx(r[0]), cy(r[1]), cx(r[2]), cy(r[3])          # ściany leżą w komórkach x0, x1, y0, y1


def frame(x0, y0, x1, y1):
    wall[y0, x0:x1 + 1] = wall[y1, x0:x1 + 1] = True
    wall[y0:y1 + 1, x0] = wall[y0:y1 + 1, x1] = True


idx = 2
for rid, name, r in HALLS:
    x0, y0, x1, y1 = area(r)
    ids[y0:y1 + 1, x0:x1 + 1] = idx
    fill[y0:y1 + 1, x0:x1 + 1] = COR
    frame(x0, y0, x1, y1)
    info.append({"index": idx, "id": rid, "label": name, "sub": "", "pos": None, "w": 0})
    idx += 1
# korytarze łączą się bez ścian
for a, b in ((0, 1), (1, 2), (2, 3), (0, 4)):
    A, B = area(HALLS[a][2]), area(HALLS[b][2])
    x0, y0, x1, y1 = max(A[0], B[0]), max(A[1], B[1]), min(A[2], B[2]), min(A[3], B[3])
    if x0 == x1:
        wall[y0 + 1:y1, x0] = False
    else:
        wall[y0, x0 + 1:x1] = False
for rid, label, sub, r in rooms:
    x0, y0, x1, y1 = area(r)
    k = idx if rid else 1
    old = ids[y0:y1 + 1, x0:x1 + 1]
    inner = np.zeros_like(old, bool)
    inner[1:-1, 1:-1] = True
    put = inner | (old == 0)
    old[put] = k
    stairs = rid.startswith("@")
    if stairs:
        wall[y0:y1 + 1, x0:x1 + 1] = False
        fill[y0:y1 + 1, x0:x1 + 1] = STAIR
        for y in range(y0, y1 + 1):                        # stopnie: równe odstępy od góry do dołu
            n = int(round((y1 - y0) / 2.75))
            if y in [round(y0 + j * (y1 - y0) / n) for j in range(n + 1)]:
                wall[y, x0:x1 + 1] = True
    else:
        fill[y0:y1 + 1, x0:x1 + 1][put] = ROOM
    frame(x0, y0, x1, y1)
    if rid:
        e = {"index": idx, "id": rid, "label": label, "sub": sub,
             "pos": ((x0 + x1 + 1) / 2 * S, (y0 + y1 + 1) / 2 * S), "w": (x1 - x0 - 1) * S}
        if rid == "aula":                                  # napis obok schodów, nie na nich
            xs = area(ROOMS[-1][3])[2]
            e["pos"] = ((xs + x1 + 1) / 2 * S, e["pos"][1])
            e["w"] = (x1 - xs - 1) * S
        if stairs:
            e["pos"] = (e["pos"][0], (y0 - 1.2) * S)       # napis nad schodami
        if rid in icons:
            e["icon"] = icons[rid]
        info.append(e)
        idx += 1
for kind, axis, a, b, step in DOORS:
    if kind == "h":
        c, lo, hi = cy(axis), cx(a), cx(b)
        ys = sorted((c, c + step))
        for y in range(ys[0], ys[1] + 1):
            fill[y, lo:hi] = COR
            wall[y, lo:hi] = False
    else:
        c, lo, hi = cx(axis), cy(a), cy(b)
        xs = sorted((c, c + step))
        for x in range(xs[0], xs[1] + 1):
            fill[lo:hi, x] = COR
            wall[lo:hi, x] = False

fill[wall] = LINE
big = np.repeat(np.repeat(fill, S, 0), S, 1)
sil = np.repeat(np.repeat((ids > 0).astype(np.float32), S, 0), S, 1)
glow = np.clip(nd.gaussian_filter(sil, 2.6 * S) * 1.9, 0, 1) * 0.85
out = np.zeros(big.shape[:2] + (4,), np.float32)
out[..., :3] = np.where(sil[..., None] > 0, big, GLOW)
out[..., 3] = np.maximum(glow, sil) * 255
Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), "RGBA").save(os.path.join(OUT, "1f.png"), optimize=True)
Image.fromarray(ids.astype(np.uint8), "L").save(os.path.join(OUT, "1f_ids.png"))


def gd(v):
    if isinstance(v, dict):
        return "{" + ", ".join('"%s": %s' % (k, gd(x)) for k, x in v.items()) + "}"
    if isinstance(v, tuple):
        return "Vector2(%s, %s)" % (round(float(v[0]), 3), round(float(v[1]), 3))
    if isinstance(v, list):
        return "[" + ", ".join(gd(x) for x in v) + "]"
    if v is None:
        return "null"
    return '"%s"' % v if isinstance(v, str) else str(v)


px_m = PX_M / CELL * S
# środek komórki ze ścianą = oś ściany na planie, stąd pół komórki
world = {"origin": ((X0 - ZERO[0]) / PX_M - 0.5 * S / px_m, (Y0 - ZERO[1]) / PX_M - 0.5 * S / px_m), "px_per_m": round(px_m, 3),
         "places": {"dorms": {"o": (-4.0, -16.5), "f": (-1.0, 0.0), "off": 3.0}}}
text = open(DATA, encoding="utf-8").read().split("\n")
for i, l in enumerate(text):
    if l.startswith('\t{"key": "1f"'):
        text[i] = '\t{"key": "1f", "title": "Ground Floor", "world": %s, "rooms": %s},' % (gd(world), gd(info))
text[0] = "## Generated by _backup_placeholdery/bake_map.py (3F, B), tools/map3d/bake_map_1f.py (1F) and tools/map3d/bake_map3d.py (2F) - do not edit by hand."
open(DATA, "w", encoding="utf-8", newline="\n").write("\n".join(text))
print("1f: komórki", gw, gh, "obrazek", gw * S, gh * S, "px/m", px_m)
