"""Wycina portrety (cała głowa) z wesołych/neutralnych sprite'ów do rombów w menu głównym.
Użycie: python tools/make_menu_faces.py [podgląd.png]  ->  art/ui/menu_faces/<Imię>.png (512x512)
Romb w menu pokazuje środek obrazka, więc twarz musi być na środku z zapasem dookoła.
Poprawki kadru: OFFSETS = {imię: (dx, dy, skala)} w ułamkach szerokości głowy."""
import numpy as np
from PIL import Image, ImageDraw
import sys

# imię -> sprite (tylko neutralne i wesołe miny)
CAST = {"Frankie": "FRA/FRA_07_idea", "Draculaura": "DRA/DRA_00_neutral", "Clawdeen": "CLD/CLD_10_sassy",
        "Lagoona": "LAG/LAG_01_kind", "Cleo": "CLE/CLE_01_elegant_smile", "Ghoulia": "GHO/GHO_06_proud",
        "Abbey": "ABB/ABB_01_slight_smile", "Operetta": "OPE/OPE_07_smile", "Spectra": "SPE/SPE_00_neutral",
        "Rochelle": "ROC/ROC_00_neutral", "Toralei": "TOR/TOR_02_smirk", "Scarah": "SCA/SCA_00_neutral",
        "Deuce": "DEU/DEU_03_cool", "Clawd": "CWD/CWD_03_thumbs_up", "Heath": "HEA/HEA_00_neutral",
        "Jackson": "JAC/JAC_00_neutral"}
OFFSETS = {"Abbey": (0.0, 0.03, 1.18), "Draculaura": (0.0, 0.0, 0.8), "Cleo": (0.08, 0.0, 1.0),
           "Frankie": (-0.1, 0.03, 1.0), "Clawdeen": (0.0, 0.0, 0.88),
           "Toralei": (0.1, 0.25, 1.45), "Scarah": (-0.04, 0.1, 1.35), "Deuce": (0.0, 0.12, 1.45),
           "Clawd": (0.0, 0.3, 1.5), "Heath": (-0.04, 0.12, 1.55), "Jackson": (0.0, 0.1, 1.35)}
SIZE = 512
ZOOM = 1.25      # bok kadru = ZOOM * szerokość głowy (więcej = dalej)

def crop(name, path):
    im = Image.open(f"art/sprites/{path}.png").convert("RGBA")
    a = np.array(im)[:, :, 3] > 40
    ys = np.where(a.any(1))[0]
    top, h = ys[0], ys[-1] - ys[0]
    band = a[top:top + int(h * 0.2)]
    xs = np.where(band.any(0))[0]
    cx = (xs[0] + xs[-1]) / 2
    head_w = xs[-1] - xs[0]
    dx, dy, sc = OFFSETS.get(name, (0.0, 0.0, 1.0))
    side = head_w * ZOOM * sc
    cy = top + h * 0.13 + dy * head_w
    cx += dx * head_w
    box = (int(cx - side / 2), int(cy - side / 2), int(cx + side / 2), int(cy + side / 2))
    out = im.crop(box).resize((SIZE, SIZE), Image.LANCZOS)
    bg = Image.new("RGBA", (SIZE, SIZE), (255, 46, 139, 255))
    bg.alpha_composite(out)
    bg.save(f"art/ui/menu_faces/{name}.png")
    return bg

def diamond_preview(t, w=210, h=300):
    # to samo co shader w menu: środek obrazka (proporcja w/h) w kształcie rombu
    cw = int(SIZE * w / h)
    face = t.crop(((SIZE - cw) // 2, 0, (SIZE + cw) // 2, SIZE)).resize((w, h)).convert("RGB")
    m = Image.new("L", (w, h), 0)
    ImageDraw.Draw(m).polygon([(w / 2, 0), (w, h / 2), (w / 2, h), (0, h / 2)], fill=255)
    out = Image.new("RGB", (w, h), (30, 10, 40))
    out.paste(face, (0, 0), m)
    return out

if __name__ == "__main__":
    tiles = [crop(n, p) for n, p in CAST.items()]
    if len(sys.argv) > 1:
        sheet = Image.new("RGB", (8 * 220, 2 * 310), (30, 10, 40))
        for i, t in enumerate(tiles):
            sheet.paste(diamond_preview(t), ((i % 8) * 220, (i // 8) * 310))
        sheet.save(sys.argv[1])
