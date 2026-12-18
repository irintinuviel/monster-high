"""Dźwięk sędziowskiego młotka (plansza CLASS TRIAL IN SESSION): suche uderzenie drewna o drewno,
niskie tąpnięcie i pogłos dużej sali. Wynik: audio/sfx_library/MH_GAVEL.wav
użycie: python tools/gavel.py"""
import wave
import numpy as np

SR = 44100
rng = np.random.default_rng(7)
t = np.arange(int(SR * 1.9)) / SR


def knock(at, gain):
    """Jedno uderzenie: trzask, drgania drewna i tąpnięcie podstawki."""
    s = np.maximum(t - at, 0.0)
    on = (t >= at).astype(float)
    x = np.zeros_like(t)
    for f, a, d in [(196, 0.9, 34), (437, 1.0, 46), (713, 0.75, 60), (1180, 0.5, 85), (1890, 0.32, 120), (2950, 0.18, 170)]:
        x += a * np.sin(2 * np.pi * f * s + rng.uniform(0, 0.6)) * np.exp(-d * s)
    x += 1.1 * np.sin(2 * np.pi * (62 * s + 5.0 * (1 - np.exp(-30 * s)))) * np.exp(-15 * s)
    n = rng.standard_normal(len(t))
    n = np.convolve(n, np.ones(5) / 5, "same")
    x += 1.6 * n * np.exp(-420 * s)
    return gain * x * on * (1 - np.exp(-6000 * s))


dry = knock(0.0, 1.0)
# pogłos: gęsty szum, który gaśnie i ciemnieje
m = int(SR * 1.5)
k = np.arange(m) / SR
ir = rng.standard_normal(m) * np.exp(-4.2 * k)
ir[: int(0.012 * SR)] = 0
spec = np.fft.rfft(ir)
fr = np.fft.rfftfreq(m, 1 / SR)
ir = np.fft.irfft(spec / (1 + (fr / 1500.0) ** 2), m)
ir /= np.sqrt(np.sum(ir ** 2))
size = len(t) + m
wet = np.fft.irfft(np.fft.rfft(dry, size) * np.fft.rfft(ir, size), size)[: len(t)]
out = np.tanh(1.25 * (dry / np.abs(dry).max() + 0.33 * wet / np.abs(wet).max()))
out *= np.clip((t[-1] - t) / 0.25, 0, 1)
out = out / np.abs(out).max() * 0.94
with wave.open("audio/sfx_library/MH_GAVEL.wav", "wb") as w:
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(SR)
    w.writeframes((out * 32767).astype("<i2").tobytes())
i = int(np.argmax(np.abs(out)))
print("szczyt po %.1f ms, poziom: %s" % (i / SR * 1000, [round(float(np.sqrt(np.mean(out[int(a * SR):int((a + .05) * SR)] ** 2))), 3) for a in (0, .05, .1, .2, .4, .8, 1.4)]))
