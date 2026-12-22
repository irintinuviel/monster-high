"""Mapa 3. piętra (strych) w tym samym stylu co 2F i B (rysuje bake() z bake_map3d.py).

3F nie ma korytarza 3D: są same pokoje, wpisane niżej w metrach [x0, z0, x1, z1]
(x w prawo, z w dół mapy). "to" = przejście w ścianie, "hidden" = ukryte miejsce
(przerywany kontur i kratka wokół). Zapisuje art/maps/game/3f.png, 3f_ids.png
i wpis 3f w game/ui/map_data.gd.

usage (w folderze gry):  python tools/map3d/bake_map_3f.py
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bake_map3d as bm

ROOMS = [
    {"id": "@1", "label": "2F", "sub": "", "rects": [[-1.0, 5.5, 3.0, 10.5]]},
    {"id": "attic", "label": "attic", "sub": "", "rects": [[3.0, 0.0, 23.0, 16.0]], "to": ["@1"]},
    {"id": "camera_room", "label": "camera room", "sub": "", "rects": [[27.0, 1.0, 35.0, 8.0]],
     "to": ["monstromi_spares"], "hidden": True},
    {"id": "monstromi_spares", "label": "monstromi's spares", "sub": "", "rects": [[27.0, 8.0, 35.0, 15.0]],
     "hidden": True},
]


def main():
    info, _world = bm.bake("3f", [], ROOMS)
    for e in info:                                  # schody: napis z boku (map.gd bez "world")
        if e["id"].startswith("@"):
            x, y = e["pos"]
            e["pos"] = (x - e["w"] / 2.0, y + bm.SCALE["3f"] * 5.2)
    line = '\t{"key": "3f", "title": "Attic", "rooms": %s},' % bm.gd(info)
    text = open(bm.DATA, encoding="utf-8").read().split("\n")
    for i, l in enumerate(text):
        if l.startswith('\t{"key": "3f"'):
            text[i] = line
    open(bm.DATA, "w", encoding="utf-8", newline="\n").write("\n".join(text))
    print("gotowe")


main()
