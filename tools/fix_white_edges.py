"""Usuwa białą obwódkę (resztki białego tła) z krawędzi sprite'ów postaci.

Użycie:  python tools/fix_white_edges.py art/sprites/TOR art/sprites_half/TOR
Nadpisuje pliki PNG w podanych folderach - najpierw zrób kopię!
Dla postaci z ciemnym konturem dookoła. Wymaga: pillow, numpy, scipy.

Z opcją --delikatnie (Heath, Holt: białe elementy stroju przy krawędzi, kolorowy kontur)
poprawia tylko półprzezroczystą krawędź i białe plamy zamknięte w ognistych włosach.
"""
import sys, glob, os
import numpy as np
from PIL import Image
from scipy import ndimage as nd


def fix(path):
    im = np.array(Image.open(path).convert("RGBA"))
    rgb, al = im[..., :3].astype(float), im[..., 3].astype(float)
    hi, lo = rgb.max(2), rgb.min(2)
    depth = nd.distance_transform_edt(np.pad(al > 2, 1))[1:-1, 1:-1]
    pale = (lo > 60) & (hi - lo < 45) & (al > 2)            # szarobiałe piksele

    # 1. białe kliny w szczelinach: cienkie, jasne plamy stykające się z krawędzią
    disk = np.hypot(*np.mgrid[-5:6, -5:6]) <= 5
    thick = nd.binary_dilation(nd.binary_opening(pale, disk), disk, iterations=2)
    lab, n = nd.label(pale, np.ones((3, 3)))
    ids = np.arange(1, n + 1)
    touch = (nd.minimum(depth, lab, ids) <= 2) & (nd.maximum(lo, lab, ids) > 140) if n else []
    if n:                                                    # odcięte czubki klinów: małe i półprzezroczyste
        touch |= (nd.sum(pale, lab, ids) < 60) & (nd.mean(al, lab, ids) < 235) & (nd.minimum(depth, lab, ids) <= 7)
    isthick = nd.maximum(thick, lab, ids) > 0 if n else []
    wedge = np.isin(lab, ids[np.logical_and(touch, ~np.asarray(isthick, bool))]) & (depth <= 40) if n else pale & False
    grey = np.zeros_like(pale)                               # duże szare elementy (np. podeszwy) to nie resztki tła
    if n:
        g = ids[(nd.sum(pale, lab, ids) > 800) & (nd.median(lo, lab, ids) < 150)]
        grey = np.isin(lab, g)
        wedge &= ~grey
        grey = nd.binary_dilation(grey, iterations=3)
    solid = np.isin(lab, ids[np.asarray(isthick, bool)]) if n else pale & False   # kolce, biżuteria
    solid = nd.binary_dilation(solid, iterations=2) | grey
    # kolor konturu = najbliższy czysty, ciemny lub barwny, pełny piksel w głębi
    clean = (al >= 235) & (depth >= 4) & ~nd.binary_dilation(pale, iterations=1)
    idx = nd.distance_transform_edt(~clean, return_distances=False, return_indices=True)
    F = rgb[idx[0], idx[1]]
    lum, flum = rgb.mean(2), F.mean(2)
    dark = flum < 110
    halo = nd.binary_dilation(wedge, iterations=2) & (lum > flum + 12) & dark & (al > 2) & ~solid
    white = np.clip((lum - flum) / np.maximum(255 - flum, 1), 0, 1)
    na = np.where(halo & (depth > 2), al * (1 - np.clip(white * 1.25, 0, 1)), al)

    # 2. obwódka: półprzezroczysta krawędź jaśniejsza od konturu dostaje jego kolor
    edge = (depth <= 5) & (al > 0) & (al < 250) & (lum > flum + 12) & dark & ~grey
    out = np.where((edge | halo)[..., None], F, rgb)
    # niewidoczne piksele też bez bieli (filtrowanie tekstury miesza je z krawędzią)
    near = (al <= 2) & (nd.distance_transform_edt(al <= 2) < 12)
    out[near] = np.where(dark[near][:, None], F[near], out[near])
    res = np.dstack([out, na]).round().astype(np.uint8)
    Image.fromarray(res).save(path, optimize=True)
    print(os.path.basename(path), "krawędź:", int(edge.sum()), "kliny:", int((na < al - 20).sum()), flush=True)


def fix_soft(path):
    im = np.array(Image.open(path).convert("RGBA"))
    rgb, al = im[..., :3].astype(float), im[..., 3].astype(float)
    hi, lo, lum = rgb.max(2), rgb.min(2), rgb.mean(2)
    # białe plamy tła zamknięte między płomieniami: prawie cała otoczka jest ognista
    fire = (rgb[..., 0] > 130) & (rgb[..., 2] < 110) & (rgb[..., 0] - rgb[..., 2] > 80) & (al > 200)
    white = (lo > 170) & (hi - lo < 70) & (al > 20)
    lab, n = nd.label(white, np.ones((3, 3)))
    holes = np.zeros(al.shape, bool)
    top = np.flatnonzero((al > 2).any(1))[0]
    for i, sl in enumerate(nd.find_objects(lab)):
        y, x = sl
        if y.start > top + 480 or not 4 <= (lab[sl] == i + 1).sum() < 400:   # większe to logo słuchawek
            continue
        big = (slice(max(0, y.start - 9), y.stop + 9), slice(max(0, x.start - 9), x.stop + 9))
        m = lab[big] == i + 1
        ring = nd.binary_dilation(m, iterations=8) & ~nd.binary_dilation(m, iterations=4) & (al[big] > 200)
        if ring.sum() and fire[big][ring].mean() > 0.6:
            holes[big] |= m
            print("   plama", x.start, y.start, int(m.sum()))
    holes = nd.binary_propagation(holes, mask=holes | ((lo > 120) & (hi - lo < 120) & (al > 2)))   # blade ogonki plam
    # czysty kolor = najbliższy kryjący piksel, który nie jest rozjaśniony bielą
    lab, n = nd.label(holes, np.ones((3, 3)))
    size = np.r_[0, np.bincount(lab.ravel(), minlength=n + 1)[1:]]
    zone = nd.binary_dilation(size[lab] >= 30, iterations=4) | nd.binary_dilation(holes)
    clean = (al >= 235) & ~zone
    idx = nd.distance_transform_edt(~clean, return_distances=False, return_indices=True)
    F = rgb[idx[0], idx[1]]
    flum = F.mean(2)
    whiteness = np.clip((lo - F.min(2)) / np.maximum(255 - F.min(2), 1), 0, 1)
    na = np.where(zone, al * (1 - whiteness), al)
    edge = (al > 0) & (al < 235) & (lum > flum + 8) & (lo > F.min(2) + 15)   # tylko rozjaśnione bielą, nie żółte iskry
    out = np.where((edge | zone)[..., None], F, rgb)
    near = (al <= 2) & (nd.distance_transform_edt(al <= 2) < 12)
    out[near] = F[near]
    Image.fromarray(np.dstack([out, na]).round().astype(np.uint8)).save(path, optimize=True)
    print(os.path.basename(path), "krawędź:", int(edge.sum()), "plamy:", int(holes.sum()), flush=True)


if __name__ == "__main__":
    soft = "--delikatnie" in sys.argv
    for d in [a for a in sys.argv[1:] if a != "--delikatnie"]:
        if soft:
            for f in sorted(glob.glob(os.path.join(d, "*.png"))):
                fix_soft(f)
            continue
        for f in sorted(glob.glob(os.path.join(d, "*.png"))):
            fix(f)
            fix(f)      # drugie przejście zbiera czubki klinów odcięte w pierwszym
