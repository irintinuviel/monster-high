"""Mapa 2. piętra i katakumb (B) zgodna z korytarzami 3D.
Parter (1F) rysuje teraz bake_map_1f.py według planu art/maps/plan_1f.png; tu jest pomijany.

Czyta:
  art/maps/layout3d.json  - korytarze i drzwi z gry (tools/map3d/export_layout3d.tscn)
  art/maps/rooms3d.json   - prostokąty pokoi w METRACH (świat gry: x w prawo, z w dół mapy).
                            Edytujesz ręcznie. Gdy pliku nie ma (albo --reset), skrypt sam
                            dobiera pokoje: każdy za swoimi drzwiami.
                            "to": ["pool"] = przejście (przerwa w ścianie) do sąsiedniego pokoju.
                            "hidden": true = ukryte miejsce (przerywany kontur, kratka wokół, bez przejść).
                            "pipes": true = piszczałki organów przy górnej ścianie (sala koncertowa).
                            Katakumby (b) mają pokoje wpisane tylko ręcznie.
Zapisuje art/maps/game/<piętro>.png i <piętro>_ids.png oraz podmienia wpisy 2f i b
w game/ui/map_data.gd (pozostałe piętra zostają). Styl jak w starej mapie.

usage (w folderze gry):  python tools/map3d/bake_map3d.py [--reset [1f|2f]]
"""
import json, os, re, sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd

GAME = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
LAYOUT = os.path.join(GAME, "art/maps/layout3d.json")
ROOMS = os.path.join(GAME, "art/maps/rooms3d.json")
OUT = os.path.join(GAME, "art/maps/game")
DATA = os.path.join(GAME, "game/ui/map_data.gd")

RES = 0.5                      # metry na komórkę mapy
SCALE = {"1f": 5, "2f": 7, "b": 11, "3f": 9}     # px obrazka na komórkę
TITLES = {"1f": "Ground Floor", "2f": "Second Floor", "b": "Catacombs"}
COR = np.array([236, 224, 247])
ROOM = np.array([192, 146, 226])
LINE = np.array([46, 18, 66])
STAIR = np.array([214, 196, 236])
GLOW = np.array([176, 98, 240])

# drzwi do korytarza innego piętra = schody na mapie ("@<numer piętra w map_data>")
STAIRS = {"hall_2f": ("@1", "2F"), "hall_west": ("@0", "1F"), "hall_east": ("@0", "1F"), "attic": ("@2", "3F"),
          "catacombs": ("@3", "B")}
# pokoje bez drzwi na korytarz: obok którego pokoju leżą (tylko przy --reset)
CHILDREN = {"1f": {"kitchen": "creepateria", "backstage": "aula", "pool": "locker_room", "bathrooms": "pool"}}
# przejścia między pokojami (tylko przy --reset; potem pole "to" w rooms3d.json)
LINKS = {"locker_room": ["casketball_court", "pool"], "pool": ["bathrooms"], "creepateria": ["kitchen"], "aula": ["backstage"]}
LABELS = {"projector_room": ("projector room", "history class"), "aula": ("aula", ""),
          "teachers_lounge": ("teachers' lounge", ""), "headmistress_office": ("headmistress' office", ""),
          "entrance": ("entrance hall", "")}


def label_of(rid, door_label=""):
    if rid in LABELS:
        return LABELS[rid]
    return (rid.replace("_", " "), "")


# ---------- akademik ----------
# Korytarz akademika to osobna scena; na mapie parteru leży za drzwiami "Dorms"
# korytarza zachodniego: początek w ORIGIN, w kierunku FWD, przesunięty o OFF metrów
# (krótkie przejście od korytarza zachodniego).
DORMS = {"origin": (-4.0, -16.5), "fwd": (-1.0, 0.0), "off": 3.0, "depth": 5.0}
MONO = "res://art/ui/skulettes_mono/%s.png"


def place_dorms(seg):
    ox, oz = DORMS["origin"]
    fx, fz = DORMS["fwd"]
    rx, rz = -fz, fx
    so, sf = seg["origin"], seg["fwd"]
    sr = (-sf[1], sf[0])

    def tp(p):
        dx, dz = p[0] - so[0], p[1] - so[1]
        al = dx * sf[0] + dz * sf[1] + DORMS["off"]
        lat = dx * sr[0] + dz * sr[1]
        return [ox + fx * al + rx * lat, oz + fz * al + rz * lat]

    def tn(n):
        al = n[0] * sf[0] + n[1] * sf[1]
        lat = n[0] * sr[0] + n[1] * sr[1]
        return [fx * al + rx * lat, fz * al + rz * lat]

    doors = []
    for d in seg["doors"]:
        e = dict(d)
        e["world"] = tp(d["world"])
        e["normal"] = tn(d["normal"])
        doors.append(e)
    out = dict(seg)
    out.update({"origin": [ox, oz], "fwd": [fx, fz], "length": seg["length"] + DORMS["off"], "doors": doors})
    return out


def dorm_rooms(seg):
    """Pokoje uczniów po obu stronach korytarza akademika, podpisane skulette postaci."""
    rooms = []
    half = seg["width"] / 2.0 + 0.5
    for d in seg["doors"]:
        t = d.get("target", "")
        if not t.startswith("dorm_"):
            continue
        wx, wz = d["world"]
        ox, oz = -d["normal"][0], -d["normal"][1]          # na zewnątrz korytarza
        ax, az = abs(oz), abs(ox)
        # środek ściany korytarza naprzeciw drzwi
        cx = wx + ox * (half - abs((wx - seg["origin"][0]) * ox + (wz - seg["origin"][1]) * oz))
        cz = wz + oz * (half - abs((wx - seg["origin"][0]) * ox + (wz - seg["origin"][1]) * oz))
        x0 = min(cx, cx + ox * DORMS["depth"]) - ax * 1.8
        x1 = max(cx, cx + ox * DORMS["depth"]) + ax * 1.8
        z0 = min(cz, cz + oz * DORMS["depth"]) - az * 1.8
        z1 = max(cz, cz + oz * DORMS["depth"]) + az * 1.8
        rooms.append({"id": t, "label": "", "sub": "", "icon": MONO % d["label"],
                      "rects": [[round(x0, 2), round(z0, 2), round(x1, 2), round(z1, 2)]]})
    return rooms


# ---------- domyślne pokoje ----------

def default_rooms(key, segs):
    W = segs[0]["width"]
    occ = []                                          # zajęte prostokąty [x0, z0, x1, z1]
    for s in segs:
        occ.append(seg_rect(s, W + 1.0))
    rooms = {}                                        # id -> {"label", "sub", "rects"}

    def free(r, own=()):
        for o in occ:
            if o in own:
                continue
            if r[0] < o[2] - 1e-3 and r[2] > o[0] + 1e-3 and r[1] < o[3] - 1e-3 and r[3] > o[1] + 1e-3:
                return False
        return True

    for s in segs:
        doors = [d for d in s["doors"] if d.get("style") != "opening" and d.get("target")]
        for d in doors:
            tgt = d["target"]
            rid, lab = STAIRS.get(tgt, (tgt, None))
            if rid == s["id"]:
                continue
            nx, nz = d["normal"]
            out = (-nx, -nz)                          # z korytarza na zewnątrz
            along = (abs(out[1]), abs(out[0]))
            wx, wz = d["world"]
            if rid.startswith("@"):
                span, depth = 4.0, 4.0
            else:
                same = [o for o in doors if o is not d and o["normal"] == d["normal"]]
                gaps = [abs((o["world"][0] - wx) * along[0] + (o["world"][1] - wz) * along[1]) for o in same]
                near = min(gaps) if gaps else 99.0
                span = max(4.0, min(10.0, near - 0.5))
                depth = 9.0
            r = None
            k = depth
            while k >= 1.5:                           # najgłębszy pokój, który się mieści
                r = rect_out(wx, wz, out, along, span, k)
                if free(r):
                    break
                r = None
                k -= RES
            if r is None:
                print("  !! brak miejsca na", rid)
                continue
            occ.append(r)
            if rid in rooms:
                rooms[rid]["rects"].append(r)
            else:
                lab2, sub = (lab, "") if lab else label_of(rid)
                rooms[rid] = {"label": lab2, "sub": sub, "rects": [r]}
    # kilka kawałków tego samego pokoju blisko siebie: jeden prostokąt, jeśli się mieści
    for rid, info in rooms.items():
        rs = info["rects"]
        if len(rs) < 2:
            continue
        bb = [min(r[0] for r in rs), min(r[1] for r in rs), max(r[2] for r in rs), max(r[3] for r in rs)]
        area = sum((r[2] - r[0]) * (r[3] - r[1]) for r in rs)
        if max(bb[2] - bb[0], bb[3] - bb[1]) <= 34 and free(bb, own=rs):
            for r in rs:
                occ.remove(r)
            occ.append(bb)
            info["rects"] = [bb]
    grow(rooms, occ, free)
    # pokoje-dzieci obok rodzica
    for rid, parent in CHILDREN.get(key, {}).items():
        if parent not in rooms:
            continue
        p = rooms[parent]["rects"][0]
        pw, ph = p[2] - p[0], p[3] - p[1]
        placed = None
        for size in (6.0, 5.0, 4.0, 3.0):
            for cand in ([p[0], p[1] - size, p[2], p[1]], [p[0], p[3], p[2], p[3] + size],
                         [p[0] - size, p[1], p[0], p[3]], [p[2], p[1], p[2] + size, p[3]]):
                if free(cand):
                    placed = cand
                    break
            if placed:
                break
        if placed:
            occ.append(placed)
            lab, sub = label_of(rid)
            rooms[rid] = {"label": lab, "sub": sub, "rects": [placed]}
        else:
            print("  !! brak miejsca na", rid, "obok", parent)
    grow(rooms, occ, free)
    out = []
    for rid, v in rooms.items():
        e = {"id": rid, "label": v["label"], "sub": v["sub"], "rects": [[round(c, 2) for c in r] for r in v["rects"]]}
        if rid in LINKS:
            e["to"] = LINKS[rid]
        out.append(e)
    return out


MAX_ROOM = 14.0                # pokoje rosną w wolne miejsce do takiego rozmiaru (m)


def grow(rooms, occ, free):
    """Powiększa pokoje (jednoczęściowe, bez schodów) w wolne miejsce, po pół metra na bok,
    żeby plan wyglądał jak budynek, a nie rozsypane pudełka."""
    changed = True
    while changed:
        changed = False
        for rid, info in rooms.items():
            if rid.startswith("@") or len(info["rects"]) != 1:
                continue
            r = info["rects"][0]
            for side in range(4):
                n = list(r)
                n[side] += -RES if side < 2 else RES
                if n[2] - n[0] > MAX_ROOM or n[3] - n[1] > MAX_ROOM:
                    continue
                strip = list(n)
                if side < 2:
                    strip[side + 2] = r[side]
                else:
                    strip[side - 2] = r[side]
                if free(strip, own=[r]):
                    occ[occ.index(r)] = n
                    info["rects"][0] = n
                    r = n
                    changed = True


def seg_rect(s, w):
    ox, oz = s["origin"]
    fx, fz = s["fwd"]
    ex, ez = ox + fx * s["length"], oz + fz * s["length"]
    sx, sz = abs(fz) * w / 2, abs(fx) * w / 2
    return [round(min(ox, ex) - sx, 3), round(min(oz, ez) - sz, 3), round(max(ox, ex) + sx, 3), round(max(oz, ez) + sz, 3)]


def rect_out(wx, wz, out, along, span, depth):
    x0 = wx + min(0, out[0] * depth) - along[0] * span / 2
    x1 = wx + max(0, out[0] * depth) + along[0] * span / 2
    z0 = wz + min(0, out[1] * depth) - along[1] * span / 2
    z1 = wz + max(0, out[1] * depth) + along[1] * span / 2
    # przy drzwiach w ścianie bocznej pokój zaczyna się za ścianą (0.4 m)
    x0 += 0.4 if out[0] > 0 else 0
    x1 -= 0.4 if out[0] < 0 else 0
    z0 += 0.4 if out[1] > 0 else 0
    z1 -= 0.4 if out[1] < 0 else 0
    # dosuń do siatki mapy (bliższa korytarzowi krawędź - od korytarza)
    x0 = (np.ceil if out[0] > 0 else np.floor)(x0 / RES) * RES
    z0 = (np.ceil if out[1] > 0 else np.floor)(z0 / RES) * RES
    x1 = (np.floor if out[0] < 0 else np.ceil)(x1 / RES) * RES
    z1 = (np.floor if out[1] < 0 else np.ceil)(z1 / RES) * RES
    return [round(float(x0), 2), round(float(z0), 2), round(float(x1), 2), round(float(z1), 2)]


# ---------- rysowanie ----------

def bake(key, segs, rooms):
    S = SCALE[key]
    W = segs[0]["width"] if segs else 0.0          # piętro bez korytarza (3F): same pokoje
    rects = [seg_rect(s, W + 1.0) for s in segs] + [r for rm in rooms for r in rm["rects"]]
    # ukryte miejsca mają ramkę 2 m: obrazek większy, żeby poświata się nie ucinała
    rects += [[r[0] - 2.0, r[1] - 2.0, r[2] + 2.0, r[3] + 2.0] for rm in rooms if rm.get("hidden") for r in rm["rects"]]
    mx = min(r[0] for r in rects) - 3
    mz = min(r[1] for r in rects) - 3
    Mx = max(r[2] for r in rects) + 3
    Mz = max(r[3] for r in rects) + 3
    gw, gh = int(np.ceil((Mx - mx) / RES)), int(np.ceil((Mz - mz) / RES))

    def cells(r):
        return (int(round((r[0] - mx) / RES)), int(round((r[1] - mz) / RES)),
                int(round((r[2] - mx) / RES)), int(round((r[3] - mz) / RES)))

    L = np.zeros((gh, gw), np.int32)          # 0 tło, 1 korytarz, 2+ pokoje
    ids = np.zeros((gh, gw), np.int32)
    info = [{"index": 1, "id": "", "label": "", "sub": "", "pos": None, "w": 0}]
    idx = 2
    for s in segs:
        x0, y0, x1, y1 = cells(seg_rect(s, W + 1.0))
        L[y0:y1, x0:x1] = 1
        ids[y0:y1, x0:x1] = idx
        info.append({"index": idx, "id": s["id"], "label": s["name"], "sub": "", "pos": None, "w": 0})
        idx += 1
    room_idx = {}
    for rm in rooms:
        for r in rm["rects"]:
            x0, y0, x1, y1 = cells(r)
            sub = L[y0:y1, x0:x1]
            m = sub != 1
            sub[m] = idx
            ids[y0:y1, x0:x1][m] = idx
        room_idx[rm["id"]] = idx
        idx += 1
    is_room = L >= 2
    stair = np.zeros_like(is_room)
    for rm in rooms:
        if rm["id"].startswith("@"):
            stair |= L == room_idx[rm["id"]]
    up, dn = np.roll(L, 1, 0), np.roll(L, -1, 0)
    lf, rt = np.roll(L, 1, 1), np.roll(L, -1, 1)
    edge_bg = (L > 0) & ((up == 0) | (dn == 0) | (lf == 0) | (rt == 0))
    wall = is_room & ((up != L) | (lf != L) | ((dn != L) & (dn < 2)) | ((rt != L) & (rt < 2)))
    outline = edge_bg | wall
    # drzwi: przerwa w ścianie pokoju naprzeciw drzwi z korytarza
    gap = np.zeros_like(outline)
    for s in segs:
        for d in s["doors"]:
            if d.get("style") == "opening" or not d.get("target"):
                continue
            tgt = d["target"]
            rid = STAIRS.get(tgt, (tgt,))[0]
            if rid not in room_idx:
                continue
            k = room_idx[rid]
            dw = d.get("width", 2.6 if d.get("style") == "passage" else (2.3 if d.get("double") else 1.5))
            if d.get("side") in ("end", "back"):
                dw = max(dw, 3.0)
            wx, wz = d["world"]
            nx, nz = d["normal"]
            ax, az = abs(nz), abs(nx)
            for t in np.arange(-dw / 2, dw / 2 + 1e-6, RES / 2):
                for o in np.arange(-0.6, 1.2, RES / 2):       # w poprzek ściany
                    px, pz = wx + ax * t - nx * o, wz + az * t - nz * o
                    cx, cy = int((px - mx) / RES), int((pz - mz) / RES)
                    if 0 <= cx < gw and 0 <= cy < gh and L[cy, cx] == k and outline[cy, cx] and not edge_bg[cy, cx]:
                        gap[cy, cx] = True
    # przejścia między pokojami ("to": [...] w rooms3d.json): przerwa na środku wspólnej ściany
    for rm in rooms:
        for other in rm.get("to", []):
            if other not in room_idx:
                print("  !! nieznany pokój w \"to\":", rm["id"], "->", other)
                continue
            A, B = L == room_idx[rm["id"]], L == room_idx[other]
            nb = lambda M: np.roll(M, 1, 0) | np.roll(M, -1, 0) | np.roll(M, 1, 1) | np.roll(M, -1, 1)
            border = (A & nb(B)) | (B & nb(A))
            if not border.any():
                print("  !! pokoje się nie stykają:", rm["id"], other)
                continue
            yy, xx = np.where(border)
            horiz = (xx.max() - xx.min()) >= (yy.max() - yy.min())
            mid = (xx.min() + xx.max()) / 2 if horiz else (yy.min() + yy.max()) / 2
            half = 1.25 / RES
            keep = np.abs((xx if horiz else yy) - mid) <= half
            gap[yy[keep], xx[keep]] = True
    # ukryte miejsca: przerywany kontur, a wokół ciemna kratka w przerywanej ramce
    hidden = np.zeros_like(is_room)
    frame = np.zeros_like(is_room)
    for rm in rooms:
        if rm.get("hidden"):
            m = L == room_idx[rm["id"]]
            hidden |= m
            yy, xx = np.where(m)
            pad = int(round(2.0 / RES))
            fy0, fy1 = max(0, yy.min() - pad), min(gh, yy.max() + 1 + pad)
            fx0, fx1 = max(0, xx.min() - pad), min(gw, xx.max() + 1 + pad)
            frame[fy0:fy1, fx0:fx1] = True
    frame &= L == 0
    img = np.zeros((gh, gw, 4), np.float32)
    if frame.any():
        yy, xx = np.indices((gh, gw))
        chk = ((yy + xx) % 2 == 0)
        img[frame, :3] = np.where(chk[frame][:, None], [74, 52, 94], [58, 40, 76])
        img[frame, 3] = 255
        fe = frame & ~(np.roll(frame, 1, 0) & np.roll(frame, -1, 0) & np.roll(frame, 1, 1) & np.roll(frame, -1, 1))
        dash = ((yy + xx) // 2) % 2 == 0
        img[fe & dash, :3] = [214, 196, 236]
    img[L == 1, :3] = COR
    img[is_room, :3] = ROOM
    img[stair, :3] = STAIR
    rows = np.arange(gh)[:, None] % 3 == 0
    img[stair & np.broadcast_to(rows, stair.shape), :3] = LINE
    img[outline, :3] = LINE
    if hidden.any():
        yy, xx = np.indices((gh, gw))
        dash = ((yy + xx) // 2) % 2 == 0
        img[hidden & outline & ~dash, :3] = ROOM
        img[hidden & outline & dash, :3] = [236, 224, 247]
    img[gap, :3] = COR
    img[L > 0, 3] = 255
    big = np.repeat(np.repeat(img, S, 0), S, 1)
    # piszczałki organów: ciemne pionowe paski przy górnej ścianie, najdłuższe na środku
    for rm in rooms:
        if not rm.get("pipes"):
            continue
        yy, xx = np.where(L == room_idx[rm["id"]])
        top = (yy.min() + 1) * S
        cx = (xx.min() + xx.max() + 1) / 2 * S
        n, step = 9, S * 0.9
        for i in range(n):
            k = abs(i - (n - 1) / 2) / ((n - 1) / 2)
            ln = int(S * (5.0 - 2.4 * k))
            x = int(cx + (i - (n - 1) / 2) * step)
            big[top + 2:top + 2 + ln, x - max(1, S // 5):x + max(1, S // 5) + 1, :3] = LINE
    sil = np.repeat(np.repeat(((L > 0) | frame).astype(np.float32), S, 0), S, 1)
    glow = np.clip(nd.gaussian_filter(sil, 2.6 * S) * 1.9, 0, 1) * 0.85
    out = np.zeros_like(big)
    out[..., :3] = GLOW
    out[..., 3] = glow * 255
    al = big[..., 3:4] / 255
    out[..., :3] = big[..., :3] * al + out[..., :3] * (1 - al)
    out[..., 3] = np.maximum(out[..., 3], big[..., 3])
    Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), "RGBA").save(os.path.join(OUT, key + ".png"), optimize=True)
    Image.fromarray(ids.astype(np.uint8), "L").save(os.path.join(OUT, key + "_ids.png"))
    for rm in rooms:
        m = ids == room_idx[rm["id"]]
        yy, xx = np.where(m)
        bx0, bx1 = xx.min(), xx.max() + 1
        pos = ((bx0 + bx1) / 2 * S, (yy.mean() + 0.5) * S)
        if rm["id"].startswith("@"):
            pos = ((bx0 + bx1) / 2 * S, (yy.min() - 1.2) * S)     # napis nad schodami
        e = {"index": room_idx[rm["id"]], "id": rm["id"], "label": rm["label"], "sub": rm.get("sub", ""),
             "pos": (round(float(pos[0]), 1), round(float(pos[1]), 1)), "w": int((bx1 - bx0) * S)}
        if rm.get("icon"):
            e["icon"] = rm["icon"]
        info.append(e)
    world = {"origin": (round(float(mx), 3), round(float(mz), 3)), "px_per_m": float(S / RES)}
    print(key, "komórki", gw, gh, "obrazek", gw * S, gh * S)
    return info, world


def gd(v):
    if isinstance(v, dict):
        return "{" + ", ".join('"%s": %s' % (k, gd(x)) for k, x in v.items()) + "}"
    if isinstance(v, tuple) and len(v) == 2:
        return "Vector2(%s, %s)" % (float(v[0]), float(v[1]))
    if isinstance(v, list):
        return "[" + ", ".join(gd(x) for x in v) + "]"
    if v is None:
        return "null"
    if isinstance(v, str):
        return '"%s"' % v.replace('"', '\\"')
    return str(v)


def main():
    layout = json.load(open(LAYOUT, encoding="utf-8"))
    # --reset: wszystkie piętra od nowa; --reset 2f: tylko to piętro
    reset = "--reset" in sys.argv
    only = [a for a in sys.argv[1:] if a in layout]
    rooms_all = json.load(open(ROOMS, encoding="utf-8")) if os.path.exists(ROOMS) else {}
    redo = [k for k in ("1f", "2f") if k not in rooms_all or (reset and (not only or k in only))]
    if redo:
        for key in redo:
            rooms_all[key] = default_rooms(key, layout[key])
        with open(ROOMS, "w", encoding="utf-8", newline="\n") as f:
            f.write("{\n")
            keys = list(rooms_all)
            for i, key in enumerate(keys):
                f.write('  "%s": [\n' % key)
                rs = rooms_all[key]
                for j, rm in enumerate(rs):
                    f.write("    " + json.dumps(rm, ensure_ascii=False) + ("," if j < len(rs) - 1 else "") + "\n")
                f.write("  ]" + ("," if i < len(keys) - 1 else "") + "\n")
            f.write("}\n")
        print("zapisano", ROOMS, "(od nowa:", ", ".join(redo) + ")")
    text = open(DATA, encoding="utf-8").read().split("\n")
    for key in ("2f", "b"):                # 1f: bake_map_1f.py
        segs, rooms = list(layout[key]), list(rooms_all[key])
        places = {}
        if key == "1f" and "dorms" in layout:
            dorm = place_dorms(layout["dorms"][0])
            segs.append(dorm)
            rooms += dorm_rooms(dorm)
            places["dorms"] = {"o": tuple(dorm["origin"]), "f": tuple(dorm["fwd"]), "off": DORMS["off"]}
        info, world = bake(key, segs, rooms)
        if places:
            world["places"] = places
        line = '\t{"key": "%s", "title": "%s", "world": %s, "rooms": %s},' % (key, TITLES[key], gd(world), gd(info))
        for i, l in enumerate(text):
            if l.startswith('\t{"key": "%s"' % key):
                text[i] = line
    text[0] = "## Generated by tools/map3d/bake_map_1f.py (1F), tools/map3d/bake_map3d.py (2F, B) and tools/map3d/bake_map_3f.py (3F) - do not edit by hand."
    open(DATA, "w", encoding="utf-8", newline="\n").write("\n".join(text))
    print("gotowe")


if __name__ == "__main__":
    main()
