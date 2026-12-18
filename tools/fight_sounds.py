"""Dźwięki walki w rytm (game/ui/trial_fight.gd). Wynik: audio/sfx_library/MH_FIGHT_*.wav
użycie: python tools/fight_sounds.py"""
import wave
from pathlib import Path
import numpy as np

SR = 44100
OUT = Path(__file__).resolve().parent.parent / "audio/sfx_library"
rng = np.random.default_rng(3)


def T(s):
    return np.arange(int(SR * s)) / SR


def noise(n, lo, hi):
    f = np.fft.rfftfreq(n, 1 / SR)
    z = np.fft.rfft(rng.standard_normal(n)) * ((f > lo) & (f < hi))
    x = np.fft.irfft(z, n)
    return x / np.abs(x).max()


def sweep(t, a, b, k):
    return np.sin(2 * np.pi * np.cumsum(b + (a - b) * np.exp(-k * t)) / SR)


def put(x, y, at):
    i = int(at * SR)
    n = min(len(y), len(x) - i)
    x[i:i + n] += y[:n]


def zap(t, f):                                   # iskra: piła z drżącą wysokością
    ph = np.cumsum(f * (1 + 0.25 * np.repeat(rng.uniform(-1, 1, len(t) // 300 + 1), 300)[:len(t)])) / SR
    return (ph % 1) * 2 - 1


def save(name, x, peak):
    x = np.tanh(x / np.abs(x).max() * 1.4)
    x *= np.clip((len(x) - np.arange(len(x))) / (SR * 0.03), 0, 1) * peak / np.abs(x).max()
    with wave.open(str(OUT / f"MH_FIGHT_{name}.wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())


t = T(.28)
hit = sweep(t, 420, 95, 45) * np.exp(-18 * t) + .5 * noise(len(t), 1500, 9000) * np.exp(-60 * t) + .25 * zap(t, 900) * np.exp(-30 * t)
save("HIT", hit, .62)
t = T(.6)
crit = sweep(t, 620, 80, 35) * np.exp(-11 * t) + .6 * noise(len(t), 2000, 12000) * np.exp(-40 * t) + .3 * zap(t, 1400) * np.exp(-20 * t)
for i, f in enumerate([1568, 2093, 3136]):
    u = T(.45)
    put(crit, .28 * np.sin(2 * np.pi * f * u) * np.exp(-9 * u), .02 + i * .035)
save("CRITICAL", crit, .72)
t = T(.3)
save("MISS", sweep(t, 190, 60, 20) * np.exp(-13 * t) + .4 * noise(len(t), 100, 700) * np.exp(-25 * t), .6)
t = T(1.8)
brk = 1.2 * sweep(t, 160, 34, 9) * np.exp(-4 * t) + .8 * noise(len(t), 300, 8000) * np.exp(-9 * t)
for _ in range(46):
    u = T(.3)
    put(brk, rng.uniform(.05, .22) * np.sin(2 * np.pi * rng.uniform(1800, 7500) * u) * np.exp(-rng.uniform(14, 40) * u), rng.uniform(.02, 1.1) ** 1.3)
save("ARMOR", brk, .85)
t = T(1.2)
up = np.sin(2 * np.pi * np.cumsum(120 + 900 * (t / 1.2) ** 2) / SR) * (t / 1.2) ** .7 + .45 * zap(t, 180 + 900 * t) * (t / 1.2)
put(up, 1.6 * crit, .85)
save("OVERCHARGE", up, .75)
t = T(.5)
wd = sweep(t, 240, 70, 30) * np.exp(-12 * t)
for f in (523, 784, 1046):
    wd += .3 * np.sin(2 * np.pi * f * t) * np.exp(-8 * t)
save("WORD", wd, .65)
