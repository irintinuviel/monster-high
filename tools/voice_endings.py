"""Naturalne końcówki głosów: nagrania urwane w pół dźwięku dostają krótkie wybrzmienie.

  python tools/voice_endings.py [--test <folder>] [KOD lub nazwa pliku ...]      (numpy, scipy)

Bez argumentów sprawdza całe audio/voice. Pliki, które kończą się ciszą, zostają nietknięte.
Nic nie jest dogrywane z kreskówki: ostatnia głoska jest przedłużana z samego nagrania
(predykcja liniowa), cichnie, lekko opada i ciemnieje, jak na końcu wypowiedzianego zdania.
Oryginały trafiają do audio/voice_przed_wygladzeniem/; plik, który już tam jest, nie jest przerabiany drugi raz.
--test zapisuje wyniki do podanego folderu i nie rusza gry.
"""
import glob, os, shutil, sys
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, lfilter, sosfilt, fftconvolve

VOICE, BACKUP = "audio/voice", "audio/voice_przed_wygladzeniem"
db = lambda v: 20 * np.log10(v + 1e-6)
rms = lambda s: float(np.sqrt((s ** 2).mean())) if len(s) else 0.0


def burg(x, order):
    """Współczynniki predykcji liniowej (metoda Burga, zawsze stabilna)."""
    f, b, a = x[1:].copy(), x[:-1].copy(), np.array([1.0])
    for _ in range(order):
        k = -2 * (f @ b) / (f @ f + b @ b + 1e-12)
        a = np.append(a, 0) + k * np.append(a, 0)[::-1]
        f, b = (f + k * b)[1:], (b + k * f)[:-1]
    return a


def diagnose(x, sr):
    """Zwraca (rodzaj, gdzie zacząć wybrzmienie, poziom na końcu względem mowy).

    "urwane"    głos trwa do samego końca pliku: przedłuż ostatnią głoskę
    "ściszone"  głos znika w kilka setnych sekundy: dodaj tylko pogłos (tam bywa końcowe t, d, k)
    """
    n = int(.01 * sr)
    nz = np.nonzero(abs(x) > 2e-4)[0]
    if len(nz) < sr * .1: return None, len(x), -99
    end = nz[-1] + 1
    lv = np.array([db(rms(x[max(0, end - (k + 1) * n):end - k * n])) for k in range(25)])   # od końca, co 10 ms
    full = np.array([rms(x[i:i + n]) for i in range(0, len(x) - n, n)])
    lv -= db(np.percentile(full, 90))
    last = db(rms(x[end - int(.015 * sr):end])) - db(np.percentile(full, 90))
    if last > -30:                                     # głos trwa do samego końca pliku
        for k in range(2, 8):                          # strzęp następnego słowa (narasta do końca pliku): odetnij go
            if last > -14 and last > lv[:k].max() - 2 and lv[k] < last - 14:
                frag = x[end - k * n:end]              # dźwięczny strzęp; szum to końcowe t, s albo k i zostaje
                low = sosfilt(butter(2, 1200, fs=sr, output="sos"), frag)
                if rms(low) > .75 * rms(frag) and (k <= 4 or lv[k] < lv[k + 1:k + 12].max() - 14):
                    return "urwane", end - k * n, lv[k]
        voc = sosfilt(butter(2, 1000, fs=sr, output="sos"), x[max(0, end - int(.4 * sr)):end]); h = n // 2
        lo = np.array([db(rms(voc[len(voc) - (k + 1) * h:len(voc) - k * h])) for k in range(16)])     # co 5 ms
        for k in range(3, 8):                          # cichy strzęp (do 40 ms) po szumie: widać go tylko w paśmie głosu
            if last > -14 and lo[:k].max() > lo[k:k + 4].max() + 9:
                return "urwane", end - k * h, lv[2]
        return "urwane", end, last
    if lv[2:6].max() > -18 and lv[2:6].max() - lv[0] > 16:   # ściszone w kilka setnych sekundy
        return "ściszone", end, last
    return None, end, last


def room(out, sr, cut, wet, rng):
    """Odrobina pomieszczenia na końcówce, żeby cisza nie zapadła nagle."""
    k = int(.17 * sr)
    ir = rng.normal(0, 1, k) * np.exp(-6 * np.arange(k) / k)
    ir = sosfilt(butter(1, 3000, fs=sr, output="sos"), ir); ir /= np.sqrt((ir ** 2).sum())
    s = max(0, cut - int(.14 * sr)); r = min(len(out) - s, int(.04 * sr))
    src = out.copy(); src[:s] = 0; src[s:s + r] *= np.linspace(0, 1, r)
    out = out + wet * fftconvolve(src, ir)[:len(out)]
    f = int(.05 * sr); out[-f:] *= np.linspace(1, 0, f) ** 2
    return out


def ending(x, sr, kind, cut, level, rng):
    """Nagranie do `cut` + dorobione wybrzmienie."""
    y = x[:cut].copy()
    if kind == "ściszone":
        return room(np.concatenate([y, np.zeros(int(.2 * sr))]), sr, cut, .16, rng)
    m = min(cut, int(.09 * sr))
    seg = y[-m:]
    order = min(int(.014 * sr), m // 3)                # dłużej niż okres głosu, żeby zachować jego wysokość
    a = burg(seg * np.linspace(.6, 1, m), order)
    loud = np.clip((level + 34) / 28, 0, 1)            # im głośniejsze ucięcie, tym dłuższe wybrzmienie
    T = .09 + .13 * loud
    n = int(T * sr)
    zi = -np.array([a[k + 1:] @ seg[::-1][:order - k] for k in range(order)])     # stan filtru z końca nagrania
    ext = lfilter([1.0], a, np.zeros(int(n * 1.1)), zi=zi)[0]
    lim = abs(seg).max(); ext = np.clip(ext, -lim, lim)
    t = np.arange(n) / n
    pos = np.cumsum(1 - .07 * t); pos -= pos[0]         # głos lekko opada
    ext = np.interp(pos, np.arange(len(ext)), ext)
    c = burg(seg, 24)                                  # oddech: szum o barwie ostatniej głoski
    br = lfilter([1.0], c, rng.normal(0, 1, n + 800))[800:]
    br *= rms(seg[-m // 2:]) / (rms(br) + 1e-9) * .16
    dark = sosfilt(butter(2, 1500, fs=sr, output="sos"), np.concatenate([seg, ext]))[m:]
    ext = ext * (1 - t) ** 1.2 + dark * (1 - (1 - t) ** 1.2)     # wysokie tony gasną pierwsze
    fall = 10 ** (-30 * t ** 1.15 / 20) * np.cos(np.pi / 2 * t) ** .8
    ext = ext * fall + br * np.sin(np.pi * np.minimum(t * 1.25 + .05, 1)) * (1 - t)
    pre = int(min(.07 * sr, cut * .3))                 # cichnięcie zaczyna się jeszcze w nagraniu
    drop = 10 ** (-3.5 * loud / 20)
    y[-pre:] *= 1 + (drop - 1) * np.sin(np.linspace(0, np.pi / 2, pre)) ** 2
    out = np.concatenate([y, ext * drop, np.zeros(int(.16 * sr))])
    return room(out, sr, cut, .09, rng)


def process(path, dst):
    sr, d = wavfile.read(path)
    x = d.astype(float) / 32768
    mono = x if x.ndim == 1 else x.mean(1)
    kind, cut, level = diagnose(mono, sr)
    if not kind: return None
    ch = [x] if x.ndim == 1 else [x[:, i] for i in range(x.shape[1])]
    out = [ending(c, sr, kind, cut, level, np.random.default_rng(1)) for c in ch]
    out = out[0] if x.ndim == 1 else np.stack(out, 1)
    wavfile.write(dst, sr, (np.clip(out, -1, 1) * 32767).round().astype(np.int16))
    return kind, level, len(mono) / sr, cut / sr, len(out) / sr


if __name__ == "__main__":
    args = sys.argv[1:]; test = None
    if args[:1] == ["--test"]: test, args = args[1], args[2:]
    done = 0
    for p in sorted(glob.glob(VOICE + "/*/*.wav")):
        rel = os.path.relpath(p, VOICE).replace("\\", "/")
        if args and rel.split("/")[0] not in args and os.path.basename(rel)[:-4] not in args: continue
        keep = os.path.join(BACKUP, rel)
        if os.path.exists(keep): continue
        dst = os.path.join(test or BACKUP + "/_tmp", rel); os.makedirs(os.path.dirname(dst), exist_ok=True)
        r = process(p, dst)
        if r is None: continue
        done += 1
        print("%-48s %-9s koniec %5.1f dB  %.2f s, od %.2f -> %.2f s" % ((rel,) + r))
        if not test:
            os.makedirs(os.path.dirname(keep), exist_ok=True); shutil.copy2(p, keep); shutil.move(dst, p)
    if not test and os.path.isdir(BACKUP):
        open(BACKUP + "/.gdignore", "a").close(); shutil.rmtree(BACKUP + "/_tmp", ignore_errors=True)
    print("poprawione:", done)
