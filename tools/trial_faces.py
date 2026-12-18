"""Zbliżenia twarzy do profilu mówiącego na rozprawie (game/ui/trial_profile.gd).
Wycina je ze sprite'ów; wynik: art/ui/trial/faces/<Imię>.png
użycie: python tools/trial_faces.py"""
import os
from PIL import Image

OUT = "art/ui/trial/faces/"
W, H = 480, 660                  # kadr; w grze rysowany w 2/3 tej wielkości
EYES = (225, 305)                # tu mają wypaść oczy (środek między nimi)
FACE = 375                       # tyle szerokości ma mieć twarz
# imię: sprite, środek oczu (x, y) i szerokość twarzy, wszystko w ułamkach szerokości sprite'a
CAST = {
    "Abbey": ("ABB/ABB_00_neutral", .547, .272, .23), "Clawdeen": ("CLD/CLD_00_neutral", .495, .39, .29),
    "Cleo": ("CLE/CLE_00_neutral", .534, .29, .23), "Clawd": ("CWD/CWD_00_neutral", .524, .285, .21),
    "Deuce": ("DEU/DEU_00_neutral", .524, .277, .21), "Draculaura": ("DRA/DRA_00_neutral", .454, .24, .26),
    "Frankie": ("FRA/FRA_00_neutral", .524, .267, .23), "Ghoulia": ("GHO/GHO_00_neutral", .545, .325, .25),
    "Heath": ("HEA/HEA_00_neutral", .466, .282, .21), "Holt": ("HOL/HOL_00_neutral", .484, .292, .22),
    "Jackson": ("JAC/JAC_00_neutral", .504, .262, .21), "Lagoona": ("LAG/LAG_00_neutral", .509, .287, .25),
    "Monstromi": ("MON/MON_00_neutral", .49, .50, .62), "Operetta": ("OPE/OPE_00_neutral", .504, .275, .23),
    "Rochelle": ("ROC/ROC_00_neutral", .5, .27, .23), "Scarah": ("SCA/SCA_00_neutral", .49, .255, .22),
    "Spectra": ("SPE/SPE_00_neutral", .507, .295, .24), "Toralei": ("TOR/TOR_00_neutral", .585, .295, .21),
}
os.makedirs(OUT, exist_ok=True)
for name, (path, x, y, w) in CAST.items():
    im = Image.open(f"art/sprites/{path}.png").convert("RGBA")
    s = w * im.width / FACE                      # pikseli sprite'a na piksel kadru
    left, top = x * im.width - EYES[0] * s, y * im.width - EYES[1] * s
    box = (round(left), round(top), round(left + W * s), round(top + H * s))
    im.crop(box).convert("RGBa").resize((W, H), Image.LANCZOS).convert("RGBA").save(OUT + name + ".png")
print(len(CAST), "twarzy")
