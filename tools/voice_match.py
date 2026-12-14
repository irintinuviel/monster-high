"""Wyrównuje głosy AI (GPT-SoVITS, 32 kHz) do nagrań z kreskówki / gier tej samej postaci.

  1. ucina cyfrową ciszę na początku i końcu,
  2. AP-BWE (model z GPT-SoVITS) odtwarza brakujące wysokie tony (powyżej ~12 kHz),
  3. korektor dopasowuje barwę do średniego widma oryginału (maks. +/- 10 dB),
  4. wyrównuje głośność i pilnuje, żeby nic nie przesterowało; zapis 44,1 kHz mono.

Przerabia tylko pliki 32 kHz, więc można go bezpiecznie uruchamiać po dorzuceniu nowych.
Nieprzerobione oryginały: audio/voice_ai_oryginaly/ (Godot ich nie importuje).
Działa wyłącznie na procesorze - nie przeszkadza treningowi na karcie graficznej.

Użycie (z katalogu gry):
  <GPT-SoVITS>/runtime/python.exe tools/voice_match.py <GPT-SoVITS> <folder dataset>
"""
import os, sys, glob, json, shutil
os.environ["CUDA_VISIBLE_DEVICES"] = ""
import numpy as np, torch
from math import gcd
from scipy.io import wavfile
from scipy.signal import welch, resample_poly, firwin2, fftconvolve
torch.set_num_threads(4)

SR = 44100
VOICE, BACKUP = "audio/voice", "audio/voice_ai_oryginaly"
# postać -> lista oryginalnych kwestii (wzór barwy); siła pogłębienia góry przez AP-BWE
REFS = {"ROC": "Rochelle_film/Rochelle_filtered.list", "SCA": "Scarah/Scarah_filtered.list"}
TARGET_DB, PEAK_DB, MAX_EQ = -14.0, -1.0, 10.0


def load(path, to=None):
    sr, d = wavfile.read(path)
    x = d.astype(np.float64)
    if d.dtype.kind == "i":
        x /= np.iinfo(d.dtype).max
    if x.ndim > 1:
        x = x.mean(1)
    if to and sr != to:
        g = gcd(sr, to)
        x, sr = resample_poly(x, to // g, sr // g), to
    return x, sr


def active_db(x, sr):
    n = int(sr * 0.02)
    f = np.array([np.mean(x[i:i + n] ** 2) for i in range(0, max(1, len(x) - n), n)]) + 1e-12
    return 10 * np.log10(f[f > f.max() * 10 ** -3].mean())


def spectrum(clips):
    tot = 0
    for x in clips:
        if len(x) >= 4096:
            fr, p = welch(x, SR, nperseg=2048)
            tot = tot + p / p.sum() * len(x)
    tot = tot / tot.sum()
    grid = np.geomspace(100, 16000, 40)                    # wygładzone pasma ok. 1/4 oktawy
    return grid, np.array([10 * np.log10(tot[(fr >= g / 1.16) & (fr <= g * 1.16)].mean() + 1e-12) for g in grid])


def trim(x, sr):
    e = np.abs(x) > 10 ** (-50 / 20)
    i = np.flatnonzero(e)
    a, b = max(0, i[0] - int(sr * .015)), min(len(x), i[-1] + int(sr * .06))
    x = x[a:b].copy()
    n, m = int(sr * .005), int(sr * .03)
    x[:n] *= np.linspace(0, 1, n); x[-m:] *= np.linspace(1, 0, m)
    return x


def limit(x, ceil):
    """Miękki limiter: ścisza tylko krótkie szczyty ponad sufit."""
    w = int(SR * .004)
    pad = np.pad(np.abs(x), w)
    env = np.array([pad[i:i + 2 * w + 1].max() for i in range(0, len(x), 16)])
    g = np.minimum(1.0, ceil / np.maximum(env, 1e-9))
    g = np.interp(np.arange(len(x)), np.arange(len(g)) * 16, g)
    k = np.hanning(w); g = np.convolve(np.pad(g, w // 2, mode="edge"), k / k.sum(), "same")[w // 2:w // 2 + len(x)]
    return np.clip(x * g, -ceil, ceil)


def main(sovits, dataset):
    tools = os.path.join(sovits, "tools", "AP_BWE_main")
    sys.path.insert(0, tools)
    from datasets1.dataset import amp_pha_stft, amp_pha_istft
    from models.model import APNet_BWE_Model
    class H(dict):
        __getattr__ = dict.__getitem__
    h = H(json.load(open(os.path.join(tools, "24kto48k", "config.json"))))
    net = APNet_BWE_Model(h)
    net.load_state_dict(torch.load(os.path.join(tools, "24kto48k", "g_24kto48k.zip"), map_location="cpu", weights_only=False)["generator"])
    net.eval()

    def widen(x):
        with torch.no_grad():
            t = torch.from_numpy(x.astype(np.float32))[None]
            a, p, _ = amp_pha_stft(t, h.n_fft, h.hop_size, h.win_size)
            a, p, _ = net(a, p)
            return amp_pha_istft(a, p, h.n_fft, h.hop_size, h.win_size).squeeze().numpy().astype(np.float64)

    os.makedirs(BACKUP, exist_ok=True)
    open(os.path.join(BACKUP, ".gdignore"), "a").close()
    for code, ref in REFS.items():
        todo = [f for f in sorted(glob.glob(f"{VOICE}/{code}/*.wav")) if wavfile.read(f)[0] == 32000]
        if not todo:
            continue
        refs = [load(os.path.join(dataset, l.split("|")[0].replace("\\", "/").split("/dataset/")[1]), SR)[0]
                for l in open(os.path.join(dataset, ref), encoding="utf-8") if "|" in l]
        clips = []
        for f in todo:
            x, sr = load(f)
            x = trim(x, sr)
            g = gcd(sr, 24000)                              # vocoder AI kończy się na 12 kHz
            lo = resample_poly(x, 24000 // g, sr // g)
            y = widen(resample_poly(lo, 2, 1))
            clips.append(resample_poly(y, 147, 160))        # 48 kHz -> 44,1 kHz
        grid, want = spectrum(refs)
        _, have = spectrum(clips)
        eq = np.clip(want - have, -MAX_EQ, MAX_EQ)
        eq -= np.average(eq[(grid > 250) & (grid < 2500)])  # środek pasma bez zmian
        eq = np.clip(eq, -6, MAX_EQ)
        eq[grid < 180] = np.minimum(eq[grid < 180], 0)      # nie podbijaj dudnienia
        fir = firwin2(2047, np.r_[0, grid, SR / 2], 10 ** (np.r_[eq[0], eq, eq[-1]] / 20), fs=SR)
        for f, x in zip(todo, clips):
            y = fftconvolve(x, fir, "same")
            y *= 10 ** ((TARGET_DB - active_db(y, SR)) / 20)
            y = limit(y, 10 ** (PEAK_DB / 20))
            dst = os.path.join(BACKUP, code); os.makedirs(dst, exist_ok=True)
            shutil.copy2(f, os.path.join(dst, os.path.basename(f)))
            wavfile.write(f, SR, (y * 32767).astype(np.int16))
        print(code, len(todo), "plików; korekcja dB:", dict(zip(grid.astype(int)[::4].tolist(), np.round(eq[::4], 1).tolist())), flush=True)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
