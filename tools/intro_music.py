"""Gitara z końca odcinka (plansze przedstawienia postaci) w wersji dla każdej postaci.

Uruchomienie (python z numpy i scipy):
  python tools/intro_music.py <GeneralUser.sf2> <gitara.wav> <folder wyjściowy> [Postać ...]

  GeneralUser.sf2     GeneralUser GS (darmowy bank brzmień): https://www.schristiancollins.com
  gitara.wav          oryginalna gitara: audio/sfx_library/MH_INTRO_GUITAR.wav

Wynik: MH_INTRO_<Postać>.wav: oryginalna gitara przepuszczona przez filtr postaci, pod nią ciszej
instrumenty postaci. Koniec wypada w połowie długości pliku z gitarą (2,375 s).
Aranżacje są na dole pliku: jedna funkcja na postać.
Czas nut liczony jest w ósemkach, numery instrumentów to General MIDI (od zera).
"""
import os, struct, sys
import numpy as np
from scipy.io import wavfile
from scipy.ndimage import maximum_filter1d, uniform_filter1d
from scipy.signal import butter, sosfilt, fftconvolve, lfilter, resample_poly

SR = 44100
U = 0.1655            # ósemka w sekundach (zmierzone z nagrania)
LEN = 4.75
N = int(LEN * SR)
T = np.arange(N) / SR
E = T / U             # czas w ósemkach
SRC = ""
BANK = None
rng = np.random.default_rng(13)

# ---------------------------------------------------------------- nuty: (początek, długość, wysokość)
MEL = [(0, 1, 73), (1, 1, 68), (2, 1, 73), (3, 3, 80), (6, 1, 76), (7, 3, 81), (10, 1, 76), (11, 2, 80),
       (13, 1, 71), (14, 1, 73), (15, 1, 76), (16, 1, 73), (17, 9, 78)]
# akordy: (początek, długość, pryma, czy dur)
CH = [(0, 3, 42, 0), (3, 3, 45, 1), (6, 5, 40, 1), (11, 3, 40, 1), (14, 2, 45, 1), (16, 10, 42, 0)]


def triad(r, maj):
    return [r, r + (4 if maj else 3), r + 7]


def mel(m=MEL, tr=0, v=105):
    return [(a, d * .95, p + tr, v) for a, d, p in m]


def power(ch=CH, tr=0, v=110, pat=None):
    """Akordy kwintowe; pat = co ile ósemek uderzać (None = jeden długi akord)."""
    o = []
    for a, d, r, _ in ch:
        step = d if a >= 16 or pat is None else pat
        for t in np.arange(0, d, step):
            o += [(a + t, step * .9, r + tr + k, v) for k in (0, 7, 12)]
    return o


def pads(ch=CH, tr=12, v=85):
    return [(a, d, p + tr, v) for a, d, r, m in ch for p in triad(r, m)]


def chop(times, ch=CH, tr=12, v=100, d=.6):
    """Krótkie akordy w podanych momentach i długi na koniec."""
    return [(t, d, p + tr, v) for t in times for a, n, r, m in ch if a <= t < a + n for p in triad(r, m)] + pads(ch[-1:], tr, v)


def bass(ch=CH, tr=-12, v=110, step=1, alt=False):
    o = []
    for a, d, r, _ in ch[:-1]:
        for k, t in enumerate(np.arange(0, d, step)):
            o.append((a + t, min(step, d - t) * .88, r + tr + (7 if alt and k % 2 else 0), v))
    return o + [(16, 8, ch[-1][2] + tr, v)]


def arp(ch=CH, tr=24, v=85, step=.5, order=(0, 1, 2, 3, 2, 1), last=10):
    o = []
    for a, d, r, m in ch:
        c = triad(r, m) + [r + 12]
        for k in range(int(min(d, last) / step)):
            o.append((a + k * step, step * 1.1, c[order[k % len(order)]] + tr, v - 12 * (k % 2)))
    return o


def hits(note, times, v=110):
    return [(t, .5, note, v) for t in times]


def every(step, a=0, b=16):
    return list(np.arange(a, b, step))


def scoop(times, semi=-2, d=.6):
    """Podciągnięcia dźwięku: zacznij `semi` półtonów obok i dojedź w d ósemek."""
    o = []
    for t in times:
        o += [(t - .02, 0), (t - .01, semi), (t + d, 0)]
    return o


# ---------------------------------------------------------------- bank brzmień SF2 -> dźwięk
class SoundFont:
    """Mały odtwarzacz SF2: strefy, pętle, obwiednia głośności, filtr, strojenie."""
    ADD = {51, 52, 48, 17, 8, 33, 34, 35, 36, 37, 38}      # parametry, które preset dodaje do instrumentu

    def __init__(self, path):
        b = open(path, "rb").read()
        self.c = {}
        pos = 12
        while pos < len(b) - 8:
            size = struct.unpack_from("<I", b, pos + 4)[0]
            if b[pos:pos + 4] == b"LIST":
                q = pos + 12
                while q < pos + 8 + size:
                    n = struct.unpack_from("<I", b, q + 4)[0]
                    self.c[b[q:q + 4].decode("latin1")] = (q + 8, n); q += 8 + n + (n & 1)
            pos += 8 + size + (size & 1)
        o, n = self.c["smpl"]; self.pcm = np.frombuffer(b, "<i2", n // 2, o).astype(np.float32) / 32768
        rec = lambda k, f: list(struct.iter_unpack(f, b[self.c[k][0]:self.c[k][0] + self.c[k][1]]))
        self.phdr = rec("phdr", "<20sHHHIII"); self.pbag = rec("pbag", "<HH"); self.pgen = rec("pgen", "<HH")
        self.inst = rec("inst", "<20sH"); self.ibag = rec("ibag", "<HH"); self.igen = rec("igen", "<HH")
        self.shdr = rec("shdr", "<20sIIIIIBbHH")

    def zones(self, bags, gens, a, b, end):
        glob, out = {}, []
        for i in range(a, b):
            g = {}
            for k in range(bags[i][0], bags[i + 1][0]):
                op, v = gens[k]
                g[op] = (v & 255, v >> 8) if op in (43, 44) else v if op in (41, 53) else v - 65536 * (v > 32767)
            if end in g: out.append({**glob, **g})
            elif i == a: glob = g
        return out

    def find(self, bank, prog, key, vel):
        i = next((k for k, p in enumerate(self.phdr[:-1]) if p[1] == prog and p[2] == bank), None)
        if i is None: raise KeyError(f"brak brzmienia bank {bank} nr {prog}")
        inr = lambda z: z.get(43, (0, 127))[0] <= key <= z.get(43, (0, 127))[1] and z.get(44, (0, 127))[0] <= vel <= z.get(44, (0, 127))[1]
        for pz in self.zones(self.pbag, self.pgen, self.phdr[i][3], self.phdr[i + 1][3], 41):
            if not inr(pz): continue
            n = pz[41]
            for iz in self.zones(self.ibag, self.igen, self.inst[n][1], self.inst[n + 1][1], 53):
                if inr(iz):
                    z = dict(iz)
                    for k in self.ADD & pz.keys():
                        z[k] = z.get(k, {8: 13500, 33: -12000, 34: -12000, 35: -12000, 36: -12000, 38: -12000}.get(k, 0)) + pz[k]
                    yield z

    def note(self, bank, prog, key, vel, dur, bend=None, oneshot=False):
        """Jedna nuta; bend = półtony w kolejnych próbkach."""
        tc = lambda z, k: 2 ** (z.get(k, -12000) / 1200)
        n = int(min(LEN + .2, dur + 2.5) * SR); out = np.zeros((n, 2))
        for z in self.find(bank, prog, key, vel):
            _, s, e, ls, le, sr, root, corr, _, _ = self.shdr[z[53]]
            s += z.get(0, 0) + 32768 * z.get(4, 0); e += z.get(1, 0) + 32768 * z.get(12, 0)
            ls += z.get(2, 0) + 32768 * z.get(45, 0); le += z.get(3, 0) + 32768 * z.get(50, 0)
            root = z[58] if z.get(58, -1) >= 0 else root
            semi = (key - root) * z.get(56, 100) / 100 + z.get(51, 0) + (z.get(52, 0) + corr) / 100
            step = sr / SR * 2 ** ((semi + (0 if bend is None else bend[:n])) / 12)
            p = np.cumsum(np.broadcast_to(step, (n,))) - np.atleast_1d(step)[0]
            loop = z.get(54, 0) in (1, 3) and le > ls + 4
            if loop:
                k = p >= le - s; p = np.where(k, (p - (ls - s)) % (le - ls) + (ls - s), p)
            live = p < e - s - 1; p = np.minimum(p, e - s - 2); i = p.astype(int); f = p - i
            x = (self.pcm[s + i] * (1 - f) + self.pcm[np.minimum(s + i + 1, len(self.pcm) - 1)] * f) * live
            t = np.arange(n) / SR - tc(z, 33)
            at, ho, de, re = tc(z, 34), tc(z, 35), tc(z, 36), tc(z, 38)
            sus = np.clip(z.get(37, 0), 0, 1000) / 10
            db = -np.clip((t - at - ho) / de * 100, 0, sus)
            off = max(dur, at) if not oneshot else LEN
            db -= np.maximum(t - off, 0) / max(re, .02) * 100
            env = 10 ** (np.maximum(db, -120) / 20) * np.clip(t / at, 0, 1) * (db > -100)
            fc = 8.176 * 2 ** (z.get(8, 13500) / 1200)
            if fc < 15000: x = sosfilt(butter(2, max(fc, 60), fs=SR, output="sos"), x)
            g = 10 ** (-z.get(48, 0) * .4 / 200) * (vel / 127) ** 2
            q = (np.clip(z.get(17, 0), -500, 500) / 1000 + .5) * np.pi / 2
            out += (x * env * g)[:, None] * np.array([np.cos(q), np.sin(q)])
        return out


def midi(prog, notes, drum=False, swing=0.0, bend=None):
    """Zagraj nuty instrumentem GM (drum=True: zestaw perkusyjny o numerze prog)."""
    y = np.zeros((N, 2))
    curve = None if not bend else np.interp(np.arange(N + SR) / SR / U, *zip(*bend))
    for t, d, p, v in notes:
        s = t * U
        if swing and abs(t - round(t)) < .01 and round(t) % 2 == 1: s += swing * U
        if t not in (0, 16): s = max(0, s + rng.normal(0, .003))      # ludzka niedokładność
        i = int(s * SR); b = None
        if curve is not None:
            b = curve[i:]; b = np.pad(b, (0, N + SR), "edge")
        x = BANK.note(128 if drum else 0, int(prog), int(p), int(np.clip(v + rng.integers(-5, 6), 1, 127)), d * U, b, drum)
        k = min(N - i, len(x)); y[i:i + k] += x[:k]
    return y


def fit(x):
    if x.ndim == 1: x = np.stack([x, x], 1)
    y = np.zeros((N, 2)); k = min(N, len(x)); y[:k] = x[:k]
    return y


# ---------------------------------------------------------------- efekty
def flt(x, kind, f, order=2):
    return sosfilt(butter(order, f, kind, fs=SR, output="sos"), x, axis=0)


def lp(x, f, o=2): return flt(x, "low", f, o)
def hp(x, f, o=2): return flt(x, "high", f, o)
def bp(x, a, b, o=2): return flt(x, "band", (a, b), o)


def norm(x, db=-18):
    """Głośność z najgłośniejszego pół sekundy, żeby pojedyncze uderzenia nie wybuchały."""
    p = fftconvolve((x ** 2).mean(1), np.ones(SR // 2) / (SR // 2))
    return x * 10 ** (db / 20) / np.sqrt(max(p.max(), 1e-12))


def reverb(x, t=1.2, wet=.3, bright=5000, pre=.012):
    n = int(t * 1.3 * SR)
    ir = rng.normal(0, 1, (n, 2)) * np.exp(-6.9 * np.arange(n) / SR / t)[:, None]
    ir = hp(lp(ir, bright, 1), 180, 1)
    ir = np.vstack([np.zeros((int(pre * SR), 2)), ir]); ir /= np.sqrt((ir ** 2).sum(0))
    return x + wet * np.stack([fftconvolve(x[:, c], ir[:, c])[:N] for c in (0, 1)], 1)


def echo(x, beats=1.5, fb=.4, wet=.35, n=5):
    y = x.copy(); src = lp(x, 5000, 1)
    for k in range(1, n):
        d = int(beats * U * SR * k)
        if d >= N: break
        e = np.zeros_like(x); e[d:] = src[:N - d] * wet * fb ** (k - 1)
        y += e[:, ::-1] if k % 2 else e
    return y


def drive(x, g=8, dc=.12):
    """Przester: nadpróbkowanie 4x i miękkie obcięcie."""
    u = resample_poly(x / (abs(x).max() + 1e-9), 4, 1, axis=0) * g
    return fit(resample_poly(np.tanh(u + dc) - np.tanh(dc), 1, 4, axis=0))


def amp(x, g=25):
    """Wzmacniacz gitarowy: przester + głośnik."""
    y = lp(hp(drive(hp(x, 110, 1), g), 85), 4600, 3)
    return y + .5 * bp(y, 1400, 3200, 1)


def double(x, cents=9, ms=17):
    """Dwie gitary: lewa i prawa, druga lekko spóźniona i rozstrojona."""
    m = x.mean(1); t = np.arange(N) * 2 ** (cents / 1200) - ms / 1000 * SR
    return np.stack([m, np.interp(t, np.arange(N), m, 0, 0)], 1)


def chorus(x, depth=.003, rate=.8, wet=.6):
    t = np.arange(N); o = x.copy()
    for c in (0, 1):
        d = (.012 + depth * np.sin(2 * np.pi * rate * T + c * np.pi / 2)) * SR
        o[:, c] += wet * np.interp(t - d, t, x[:, c], 0, 0)
    return o


def trem(x, rate, depth=.6):
    return x * (1 - depth * (.5 + .5 * np.sin(2 * np.pi * rate * T)))[:, None]


def pan(x, p):
    return x * np.array([min(1, 1 - p), min(1, 1 + p)])


def crush(x, bits=6, down=6):
    s = abs(x).max() + 1e-9; q = 2 ** (bits - 1)
    return np.round(np.repeat(x[::down], down, 0)[:N] / s * q) / q * s


def duck(x, times, depth=.8, rel=.14):
    """Pompowanie: przyciszenie przy każdej stopie."""
    g = np.ones(N)
    for h in times:
        k = T >= h * U; g[k] = np.minimum(g[k], 1 - depth * np.exp(-(T[k] - h * U) / rel))
    return x * g[:, None]


def wah(x, beats=1, lo=450, hi=2400, q=.25):
    pos = (1 - (E / beats) % 1) * 8; o = np.zeros_like(x)
    for i, f in enumerate(np.geomspace(lo, hi, 9)):
        o += bp(x, f * (1 - q), f * (1 + q), 1) * np.clip(1 - abs(pos - i), 0, 1)[:, None]
    return o


def original(lo=None, hi=None):
    """Oryginalne nagranie z odcinka."""
    x = fit(wavfile.read(SRC)[1].astype(float) / 32768)
    if lo: x = hp(x, lo)
    if hi: x = lp(x, hi)
    return x


# ---------------------------------------------------------------- własne syntezatory
def osc(f, kind="saw"):
    ph = np.cumsum(f) / SR
    if kind == "sin": return np.sin(2 * np.pi * ph)
    o = np.zeros(N)
    for k in range(1, 60, 2 if kind == "sq" else 1):
        a = np.where(f * k < 16000, 1 / k, 0)
        if not a.any(): break
        o += a * np.sin(2 * np.pi * k * ph)
    return o * .6


def synth(notes, kind="saw", det=(0, 0), port=.006, vib=0.0, rate=5.5):
    """Jednogłosowa linia; det = rozstrojenie oscylatorów w centach (na przemian lewy, prawy)."""
    p = np.full(N, float(notes[0][2])); e = np.zeros(N)
    for t, d, q, v in notes:
        a = int(t * U * SR); p[a:] = q; e[a:min(N, int((t + d) * U * SR))] = v / 127
    def smooth(x, s):
        k = int(s * SR) | 1; w = np.hanning(k + 2)[1:-1]; w /= w.sum()
        return np.convolve(np.pad(x, k // 2, "edge"), w, "valid")
    p = smooth(p, port); e = smooth(e, .012)
    f = 440 * 2 ** ((p + vib * np.sin(2 * np.pi * rate * T) - 69) / 12)
    return np.stack([sum(osc(f * 2 ** (c / 1200), kind) for c in det[s::2]) for s in (0, 1)], 1) * e[:, None]


def poly(notes, **k):
    o = np.zeros((N, 2)); left = sorted(notes)
    while left:                                   # rozdziel akordy na jednogłosowe linie
        line, rest, end = [], [], -1
        for n in left:
            if n[0] >= end - .06: line.append(n); end = n[0] + n[1]
            else: rest.append(n)
        o += synth(line, **k); left = rest
    return o


def noise(a, d, att=.01, pw=2):
    """Szum od ósemki a przez d ósemek; att = jaka część długości narasta."""
    x = np.zeros((N, 2)); i = int(a * U * SR); m = int(d * U * SR); n = min(m, N - i)
    t = np.arange(n) / m
    e = np.where(t < att, (t / att) ** 2, np.clip(1 - (t - att) / (1 - att), 0, 1) ** pw)
    x[i:i + n] = rng.normal(0, .3, (n, 2)) * e[:, None]
    return x


def kick808(times, f0=48, dec=.35):
    x = np.zeros(N); t = np.arange(int(.6 * SR)) / SR
    k = np.sin(2 * np.pi * (f0 * t + 2.6 * (1 - np.exp(-t * 45)))) * np.exp(-t / dec * 2)
    for h in times:
        i = int(h * U * SR); m = min(len(k), N - i); x[i:i + m] += k[:m]
    return fit(x)


# ---------------------------------------------------------------- filtry na gitarę
def shift(x, semi, win=.06):
    """Zmiana wysokości bez zmiany tempa (dwie głowice czytające z przenikaniem)."""
    r = 2 ** (semi / 12); w = win * SR; t = np.arange(N); o = np.zeros_like(x)
    for ph in (0, .5):
        f = (t * (1 - r) / w + ph) % 1
        for c in (0, 1):
            o[:, c] += np.interp(t - f * w, t, x[:, c], 0, 0) * np.sin(np.pi * f) ** 2
    return o


def comb(x, midi_note, fb=.95, damp=.3):
    """Struna rezonująca na danym dźwięku (jak struny burdonowe sitaru)."""
    d = int(round(SR / (440 * 2 ** ((midi_note - 69) / 12))))
    a = np.zeros(d + 2); a[0] = 1; a[d] = -fb * (1 - damp); a[d + 1] = -fb * damp
    return lfilter([1.0], a, x, axis=0)


def flanger(x, rate=.5, depth=.002, fb=.7):
    t = np.arange(N); d = (.0025 + depth * (.5 + .5 * np.sin(2 * np.pi * rate * T))) * SR; o = x.copy()
    for k in (1, 2, 3):
        o += fb ** k * np.stack([np.interp(t - k * d, t, x[:, c], 0, 0) for c in (0, 1)], 1)
    return o


def stutter(x, beats, div=.5, rep=2):
    """Zacięcie: kawałek od ósemki b powtórzony rep razy (brzegi przenikają się przez 6 ms, żeby nie strzelały)."""
    y = x.copy(); n = int(div * U * SR); f = int(.006 * SR)
    w = np.ones(n + f); w[:f] = np.linspace(0, 1, f); w[-f:] = np.linspace(1, 0, f); w = w[:, None]
    for b in beats:
        i = int(b * U * SR)
        for k in range(1, rep):
            j = i + k * n; y[j:j + n + f] = y[j:j + n + f] * (1 - w) + x[i:i + n + f] * w
    return y


def gate(x, div=2, duty=.62):
    g = ((E * div) % 1 < duty).astype(float)
    return x * np.convolve(g, np.ones(120) / 120, "same")[:, None]


# ---------------------------------------------------------------- wspólne partie
def drums(kit, *groups):
    return midi(kit, [n for g in groups for n in g], True)


def rhythm(ch=CH, pat=None, g=28):
    return double(amp(midi(27, power(ch, 0, 112, pat)), g))


# ---------------------------------------------------------------- aranżacje
# Każda funkcja dostaje oryginalną gitarę g i zwraca: (gitara po filtrze, [(dodatek, dB)], o ile dB dodatki są ciszej)
def Abbey(g):       # zima: lodowaty pogłos oktawę wyżej, dzwonki, śnieżna zamieć (bez trzasków)
    ice = lp(hp(shift(g, 12), 900), 8000)
    f = g + .25 * chorus(g, .002, .6, .5) + .7 * (reverb(ice, 2.6, 1.6, 9000) - ice)
    gl = midi(9, mel(tr=12, v=95)) + midi(8, arp(tr=36, v=75, step=1, last=5))
    wind = lp(bp(noise(0, 22, .5, 1), 500, 1800), 2500) * (.7 + .3 * np.sin(T * 5))[:, None]
    return f, [(reverb(gl, 2.4, .6, 9000), -17), (reverb(midi(92, pads(tr=24, v=90)), 2, .5), -20), (wind, -24),
               (reverb(midi(98, [(0, 6, 85, 90), (6, 6, 88, 90), (11, 6, 92, 90)]), 2, .5), -23)], 6.5


def Clawd(g):       # hip-hop boom bap + ciężka gitara elektryczna (bez trzasków)
    f = stutter(g, (5, 9.5)) + .35 * lp(amp(g, 5), 3500)
    dr = drums(25, hits(36, [0, 2.5, 6, 7.5, 10, 13.5], 118), hits(40, [3, 7, 11], 112)) + drums(2, hits(38, [3, 7, 11], 105), hits(42, every(1), 72))
    sub = synth([(a, d * .9, r - 12, 120) for a, d, r, _ in CH], "sin", port=.05)
    return f, [(lp(rhythm(pat=1.5, g=16), 3500), -18), (lp(dr, 7500), -16), (kick808([0, 2.5, 6, 7.5, 10, 13.5], 50, .4), -16), (sub, -18.5)], 5.5


def Clawdeen(g):    # hip-hop/trap + gitara z kaczką i podciąganym solo
    f = .75 * g + 1.5 * wah(g, 2, 500, 2800)
    rolls = [(t, .2, 42, v) for t, v in [(x, 88) for x in every(.5)] + [(x, 74) for x in (2.25, 2.75, 6.25, 6.5, 6.75, 10.25, 10.75, 13.25, 13.5, 13.75)]]
    dr = drums(25, rolls, hits(39, [3, 7, 11], 125), hits(38, [11], 100), hits(46, [5, 12], 80))
    bass808 = drive(synth([(0, 2.6, 30, 120), (3, 2.6, 33, 120), (6, 1.4, 28, 120), (7.5, 2.3, 28, 115), (10, 1, 40, 105), (11, 3, 28, 120), (14, 2, 33, 120)], "sin", port=.09), 2.5)
    solo = reverb(echo(amp(midi(27, mel(v=118), bend=scoop((3, 7, 11))), 22), 1.5, .3, .25), .8, .2)
    return f, [(dr, -16), (bass808, -15.5), (solo, -19.5), (kick808([0, 2.5, 6, 9, 10], 50, .22), -18)], 5


def Cleo(g):        # Egipt, oszczędnie: gitara, jeden sitar na dźwiękach akordów i prosta darbuka
    at = lambda note, ts, v: [(t / U, .5, note, v) for t in ts]          # czasy w sekundach: prawdziwe uderzenia gitary
    sit = midi(104, [(t / U, d / U, p, 105) for t, d, p in ((.006, .48, 73), (.496, .45, 76), (.962, .72, 71), (1.701, .31, 71), (2.013, .8, 68))])
    dar = drums(0, at(64, (.006, .962, 1.701), 115), at(62, (.496, 1.325, 2.013), 92))
    return g, [(reverb(sit, 1, .25), -16), (reverb(lp(dar, 5000), .6, .15), -18)], 8


def Deuce(g):       # Grecja: buzuki z tremolem pod przesterowaną gitarą
    bz = [(a + i * .25, .3, p + o, 112 - 12 * (i % 2)) for a, d, p in MEL for i in range(int(min(d, 4) * 4)) for o in (0, -12)]
    return g + .5 * amp(g, 8), [(reverb(chorus(hp(midi(25, bz), 250), .0015, 1.5, .5), .8, .2), -15.5), (midi(34, bass()), -20),
               (pan(drums(0, hits(54, every(2, 1), 95)), .4), -25), (drums(16, hits(36, [0, 4, 8, 12], 105), hits(38, [3, 7, 11], 105)), -20)], 6


def Draculaura(g):  # zamek Drakuli: gitara w kościelnym pogłosie, organy, klawesyn
    f = g + .35 * lp(shift(g, -12), 900) + .5 * (reverb(g, 3, 1, 4000) - g)
    org = midi(19, pads(tr=12, v=100) + pads(tr=24, v=90) + bass(step=9))
    harp = midi(6, mel(v=118) + mel(tr=-12, v=95) + arp(tr=24, v=80))
    return f, [(reverb(org, 2.6, .5), -17), (reverb(harp, 1.4, .25), -16), (reverb(midi(47, hits(42, [0, 3, 6, 7, 11, 13, 13.5], 118)), 2, .4), -21),
               (reverb(midi(14, [(0, 8, 66, 110), (11, 8, 64, 110)]), 3, .5), -23)], 5.5


def Frankie(g):     # prąd bez trzasków: gitara pulsuje jak żarówka, pod nią czysta cewka Tesli i buczenie
    f = trem(g, 12.08, .28) + .25 * flanger(hp(g, 500), .6)
    te = lp(synth(mel(v=105), "sq", (-4, 4), port=.02), 3800)
    hum = lp(synth([(a, d, r, 110) for a, d, r, _ in CH], "saw", (-5, 5), port=.03), 700)
    return f, [(reverb(te, .9, .3), -18), (reverb(midi(11, mel(tr=12, v=85)), 1, .3), -23), (hum, -19), (kick808([0, 6], 45), -21)], 6.5


def Ghoulia(g):     # cyberpunk: gitara cięta i skruszona do 6 bitów, pompujący bas
    k = every(2)
    f = duck(gate(.5 * g + .9 * crush(stutter(g, (2, 6, 9, 13)), 6, 5)), k, .45)
    ln = [(a + i * .5, .42, r - 12 + (12 if i % 4 == 3 else 0), 115) for a, d, r, _ in CH[:-1] for i in range(d * 2)]
    bs = drive(synth(ln, "saw", (-9, 9, 0, 4)), 4); bs = lp(bs, 900) + lp(bs, 4500) * .5 * (1 - .75 * ((E * 2) % 1) ** .5)[:, None]
    ar = lp(poly(arp(tr=36, v=90, order=(0, 2, 3, 2, 1, 3), last=5), kind="sq", det=(-6, 6)), 6500)
    ld = lp(synth(mel(v=115), "saw", (-14, 14, -5, 5, 0, 0), port=.03, vib=.12), 6000)
    return f, [(duck(bs, k), -16), (duck(reverb(echo(ar, .75), 1, .2), k, .5), -22), (reverb(ld, 1.2, .3), -21), (kick808(k), -17),
               (drums(24, hits(42, every(.5), 78), hits(46, every(2, 1), 70)), -24), (reverb(drums(25, hits(39, [3, 7, 11], 115)), .35, .7), -21)], 4.5


def Heath(g):       # ogień: gitara ciepło dopalona, szum płomieni, podwójna stopa (bez trzasków)
    f = g + .4 * lp(amp(g, 5), 3200)
    fire = lp(bp(noise(0, 18, .1, 1.2), 90, 900), 1200) * (.8 + .2 * np.sin(T * 11 + np.sin(T * 5) * 2))[:, None]
    return f, [(fire, -17), (lp(drums(16, hits(36, every(1), 108), hits(38, [3, 7, 11], 110), hits(49, [0, 6], 100)), 9000), -19), (lp(rhythm(pat=1, g=18), 3500), -19)], 6.5


def Holt(g):        # DJ: gitara skreczowana i pompowana, wobble
    k = every(2); o = hp(g, 200); sc = g.copy(); src = np.arange(N)
    for a, b in ((2, 3), (9.5, 11), (13, 14)):                      # skrecz: nagranie szarpane w przód i w tył
        i, j = int(a * U * SR), int(b * U * SR); t = np.arange(j - i) / SR / U
        q = i + (np.sin(2 * np.pi * t * 2) * .28 + .3) * U * SR
        sc[i:j] = 1.3 * np.stack([np.interp(q, src, o[:, c]) for c in (0, 1)], 1) * abs(np.cos(2 * np.pi * t * 2))[:, None] ** .5
    w = drive(synth([(a, d * .98, r - 12, 120) for a, d, r, _ in CH], "saw", (-10, 10, 0, 5)), 6)
    l = (.5 - .5 * np.cos(2 * np.pi * np.cumsum(np.where(E < 6, 1, 2)) / SR / U))[:, None]
    return duck(sc, k, .5), [(duck(lp(w, 250) + lp(w, 3800) * l + .6 * bp(w, 700, 1900) * l ** 2, k, .7), -16), (kick808(k, 52, .25), -15),
               (drums(24, hits(39, [3, 7, 11], 120), hits(46, every(2, 1), 92), hits(42, every(.5), 72)), -19)], 4.5


def Jackson(g):     # nerd: gitara z 8-bitowej gry, piski konsoli, stukanie w klawiaturę
    f = .55 * g + .75 * lp(crush(g, 5, 9), 7000)
    def pulse(notes): return crush(synth(notes, "sq", (0, 0)) + .5 * synth([(a, d, p + 12, v) for a, d, p, v in notes], "sq"), 5, 3)
    tri = crush(synth(bass(tr=0, step=.5), "sin"), 4, 4)
    nd = sum(hp(noise(t, .35, .01, 4), 5000) for t in every(1)) + 2 * sum(noise(t, .8, .01, 3) for t in (3, 7, 11))
    coin = synth([(5, .3, 95, 110), (5.35, 1.2, 100, 110), (13, .3, 95, 110), (13.35, 1.2, 100, 110)], "sq")
    key = sum(bp(noise(t, .15, .05, 4), 1800, 5000) for t in (.5, 1.25, 1.5, 4, 4.4, 4.9, 8, 8.3, 8.75, 12, 12.35, 12.6))
    return f, [(pulse(mel(tr=12, v=110)), -18), (pulse(arp(tr=36, v=85, step=.5, order=(0, 1, 2, 3))), -22), (tri, -19), (crush(nd, 4, 6), -23), (coin, -25), (key, -25)], 5.5


def Lagoona(g):     # surf: sprężynowy pogłos i tremolo, stalowe bębny, fala
    f = trem(g, 7, .35) + .55 * (reverb(hp(g, 300), 1.5, 1, 4200, .035) - hp(g, 300))
    sea = lp(noise(0, 9, .4, 1.4) + noise(8, 10, .5, 1.4), 2600, 1)
    return f, [(reverb(midi(114, mel(v=110) + arp(tr=24, v=70, step=1, last=4)), 1, .25), -17), (sea, -20), (pan(midi(24, chop(every(1), tr=24, d=.5)), .35), -22),
               (drums(8, hits(51, every(1), 80), hits(48, [13, 13.5], 110), hits(38, [2.5, 3, 6.5, 7, 10.5, 11], 100)), -21)], 5.5


def Operetta(g):    # rockabilly: gitara z krótkim echem, czysta gitara z twangiem na akordach, kontrabas, lekki werbel
    at = lambda note, ts, v: [(t / U, .5, note, v) for t in ts]          # czasy w sekundach: prawdziwe uderzenia gitary
    f = echo(g + .35 * bp(g, 1500, 4000, 1), .7, 0, .28, 2)              # slapback: jedno odbicie po ok. 0,12 s
    ch = ((.006, .45, (66, 69, 73)), (.496, .43, (64, 69, 73)), (.962, .7, (64, 68, 71)), (1.701, .6, (64, 68, 71)))
    tw = midi(27, [(t / U + i * .06, d / U, p, 108) for t, d, c in ch for i, p in enumerate(c)])
    tw = echo(drive(hp(tw, 150), 1.6), .7, 0, .3, 2)
    ub = midi(32, [(t / U, d / U, p, 115) for t, d, p in ((.006, .3, 42), (.496, .3, 45), (.962, .3, 40), (1.325, .3, 47), (1.701, .3, 40), (2.013, .3, 47))])
    sn = lp(drums(40, at(38, (.496, 1.136, 1.853), 95)), 7000)
    return f, [(reverb(tw, .7, .2), -16), (ub, -17), (reverb(sn, .5, .15), -23)], 7


def Rochelle(g):    # Paryż: gitara jak ze starej płyty, akordeon, skrzypce, kamień
    f = .6 * g + .7 * bp(chorus(g, .002, 5, .6), 250, 4500)
    return f, [(reverb(chorus(midi(21, mel(v=110) + mel(tr=-12, v=82)), .002, 5, .7), 1, .25), -15.5), (midi(23, chop(every(2, 1), tr=24, v=90)), -21),
               (reverb(midi(40, mel(v=92)), 1.2, .3), -21), (midi(32, bass(step=1.5, alt=True, v=112)), -19), (reverb(lp(drums(48, hits(41, [0, 6, 11], 125)), 600), 1.5, .5), -21)], 5.5


def Scarah(g):      # Irlandia i banshee: gitara z zawodzącym ogonem, skrzypce, harfa, bodhrán
    tail = shift(bp(g, 400, 2500), 7)
    f = g + .8 * (reverb(tail, 2.8, 1.2, 4500) - tail)
    jig = []
    for a, d, p, v in mel(v=108):
        jig += [(a, .5, p, v), (a + .5, .25, p + 2, v - 10), (a + .75, .25, p, v - 10), (a + 1, d - 1, p, v)] if d > 1.5 else [(a, d, p, v)]
    bo = lp(drums(48, hits(41, [0, 3, 6, 8, 11], 122), hits(43, [1, 2, 4, 5, 7, 9, 10, 12, 13], 92)), 1200)
    wa = sum(q * synth([(8, 3, 78 + o, 70), (11, 5, 85 + o, 100)], "sin", port=.3, vib=.5, rate=6) for q, o in ((1, 0), (.3, 12)))
    return f, [(reverb(midi(110, jig), 1.2, .3), -16.5), (reverb(midi(46, arp(tr=24, v=98, order=(0, 1, 2, 3), last=4)), 1.6, .35), -19), (reverb(bo, 1, .25), -18), (reverb(wa, 3, 1), -20)], 5.5


def Spectra(g):     # duchy: gitara falująca zza ściany, theremin, chór, pozytywka
    f = trem(g, 6.04, .45) + .3 * chorus(g, .005, .9, .9) + .5 * (reverb(g, 3, 1.1, 3800) - g) + .3 * reverb(shift(bp(g, 300, 3000), 12), 2.5, 1)
    th = sum(q * synth(mel(tr=o), "sin", port=.07, vib=.35, rate=6.2) for q, o in ((1, 0), (.18, 12)))
    return f, [(reverb(echo(th), 2.6, .6), -17.5), (reverb(midi(52, pads(tr=24, v=95)) + midi(91, pads(tr=12, v=80)), 3, .8), -17.5),
               (reverb(midi(10, mel(tr=12, v=90)), 2, .5), -21), (bp(noise(0, 24, .5, 1), 350, 1100) * (1 + .5 * np.sin(T * 7))[:, None], -27)], 5.5


def Toralei(g):     # skradający się kot: gitara z leniwą kaczką, kontrabas, pstrykanie, trąbka z tłumikiem
    f = .7 * g + 1.1 * wah(g, 4, 350, 1600)
    walk = [42, 45, 44, 45, 49, 43, 40, 44, 47, 44, 42, 40, 47, 46, 45, 43]
    sn = sum(noise(t, .35, .02, 6) for t in (1, 3, 5, 7, 9, 11, 13))
    return reverb(f, .7, .2), [(midi(32, [(t, .9, p - 12, 118) for t, p in enumerate(walk)]), -15.5), (reverb(bp(sn, 1500, 3200), .5, .35), -21),
               (reverb(midi(59, mel(v=105), bend=scoop((3, 7, 11), -1.8)), 1.2, .35), -20), (reverb(midi(11, chop((0, 3, 6, 9, 11), tr=24, v=85, d=1.5)), 1.4, .3), -21),
               (drums(40, hits(51, every(1), 80)), -25)], 5.5


ALL = [Abbey, Clawd, Clawdeen, Cleo, Deuce, Draculaura, Frankie, Ghoulia, Heath, Holt, Jackson, Lagoona, Operetta, Rochelle, Scarah, Spectra, Toralei]
HALF = N // 2            # wynik kończy się w połowie długości pliku z gitarą


def master(guitar, extras, below):
    part = sum(norm(t[:HALF], db) for t, db in extras)
    g = norm(guitar[:HALF], -14)
    x = hp(g + norm(part, -14 - below), 32)
    x *= 10 ** (-15.5 / 20) / np.sqrt((x[:2 * SR] ** 2).mean())
    w = int(.004 * SR)                                             # ogranicznik z wyprzedzeniem
    need = np.minimum(1, .84 / np.maximum(maximum_filter1d(abs(x).max(1), 2 * w + 1), 1e-9))
    x *= uniform_filter1d(need, w)[:, None]
    f = int(.32 * SR); x[-f:] *= (np.cos(np.linspace(0, np.pi, f)) * .5 + .5)[:, None]
    a = int(.002 * SR); x[:a] *= np.linspace(0, 1, a)[:, None]
    return x


if __name__ == "__main__":
    BANK = SoundFont(sys.argv[1]); SRC, out = sys.argv[2:4]
    for fn in ALL:
        if sys.argv[4:] and fn.__name__ not in sys.argv[4:]:
            continue
        rng = np.random.default_rng(13)
        guitar, extras, below = fn(original()); x = master(guitar, extras, below)
        dead = [i for i, (t, _) in enumerate(extras) if abs(t[:HALF]).max() < 1e-4 or not np.isfinite(t).all()]
        wavfile.write(os.path.join(out, f"MH_INTRO_{fn.__name__}.wav"), SR, (x * 32767).astype(np.int16))
        print(f"{fn.__name__:<11} {len(x) / SR:.3f} s  szczyt {abs(x).max():.2f}" + (f"  PUSTE ŚCIEŻKI: {dead}" if dead else ""), flush=True)
