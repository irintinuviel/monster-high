# Uzycie: python separate.py <utwor.mp3> <folder> dla Lesson i dla Fright Song,
# potem w folderze Lesson: python remix.py <folder_FS>. Wynik: remix2.wav
# Druga wersja: "Mr. Monokuma's Lesson" w stylu "Fright Song".
# - bez ścieżki ze śpiewem (vocals), bas oryginalny i cichszy
# - swing wyprostowany, tempo jak "Fright Song" (120 BPM), takty równo na siatce
# - perkusja: pętla 2 taktów wycięta z refrenu "Fright Song" (jego stem drums)
# - popowe ósemki "power chord" (piła z przesterem) po dźwiękach basu
# Uruchom w folderze ze stemami Lesson; FS = folder ze stemami Fright Song.
import sys, numpy as np, soundfile as sf, librosa, scipy.signal as ss
FS = sys.argv[1] if len(sys.argv) > 1 else '../fs'
SR = 44100; BPM = 120.0; P = SR * 60 / BPM
def load(p):
    y, sr = sf.read(p); y = y.T.astype(np.float32)
    return librosa.resample(y, orig_sr=sr, target_sr=SR) if sr != SR else y
other, bass, drums = load('other.wav'), load('bass.wav'), load('drums.wav')
N = other.shape[1]

# --- siatka beatów Lesson ---
md = librosa.to_mono(drums)
_, b = librosa.beat.beat_track(y=md, sr=SR, units='samples', tightness=400)
ib = int(np.median(np.diff(b)))
b = np.array(list(range(b[0] - ib, -1, -ib))[::-1] + list(b) + list(range(b[-1] + ib, N, ib)))
bon = librosa.onset.onset_strength(y=librosa.to_mono(bass), sr=SR, hop_length=512)
phase = int(np.argmax([bon[np.clip(b[p::4] // 512, 0, len(bon) - 1)].mean() for p in range(4)]))
b = b[phase:]                      # zaczynamy od "raz"
rms = np.array([np.sqrt((md[x:x + ib] ** 2).mean()) for x in b])
active = rms > .25 * np.median(rms)

# --- mapa czasu: wyjście (prosto, 120 BPM) -> wejście (swing, ~112 BPM) ---
def out_to_in(t_out):
    j = np.floor(t_out / P).astype(int); u = t_out / P - j
    j = np.clip(j, 0, len(b) - 2)
    v = np.where(u < .5, u * 4 / 3, 2 / 3 + (u - .5) * 2 / 3)
    return b[j] + v * (b[j + 1] - b[j])
n_out = int((len(b) - 1) * P)

def warp(x, n_fft=2048, hop=256):
    """Wokoder fazowy o zmiennej prędkości (wg mapy czasu)."""
    out = []
    for ch in x:
        X = librosa.stft(ch, n_fft=n_fft, hop_length=hop)
        steps = out_to_in(np.arange(0, n_out, hop).astype(float)) / hop
        steps = np.clip(steps, 0, X.shape[1] - 2)
        X = np.pad(X, ((0, 0), (0, 2)))
        phi = 2 * np.pi * librosa.fft_frequencies(sr=SR, n_fft=n_fft) * hop / SR
        acc = np.angle(X[:, int(steps[0])])
        Y = np.zeros((X.shape[0], len(steps)), complex)
        prev = steps[0]
        for k, s in enumerate(steps):
            i0 = int(s); a = s - i0
            mag = (1 - a) * np.abs(X[:, i0]) + a * np.abs(X[:, i0 + 1])
            Y[:, k] = mag * np.exp(1j * acc)
            dphi = np.angle(X[:, i0 + 1]) - np.angle(X[:, i0]) - phi
            dphi -= 2 * np.pi * np.round(dphi / (2 * np.pi))
            acc = acc + phi + dphi
        out.append(librosa.istft(Y, hop_length=hop, length=n_out))
    return np.array(out)
w_other, w_bass = warp(other), warp(bass)
print('po wyprostowaniu', n_out / SR, 's')

# --- perkusja z Fright Song: pętla 2 taktów z refrenu ---
fd, _ = sf.read(FS + '/drums.wav'); fd = fd.T
_, fb = librosa.beat.beat_track(y=fd.mean(0), sr=SR, units='samples', tightness=400)
fP = np.median(np.diff(fb))
i0 = 84                                         # refren, początek taktu
loop = fd[:, int(fb[i0]):int(fb[i0 + 8])]
loop = np.array([np.interp(np.linspace(0, loop.shape[1] - 1, int(8 * P)), np.arange(loop.shape[1]), c) for c in loop])
# akcent (talerz) - pierwszy takt refrenu z FS
crash_bar = fd[:, int(fb[80]):int(fb[81])]
crash_bar = np.array([np.interp(np.linspace(0, crash_bar.shape[1] - 1, int(P)), np.arange(crash_bar.shape[1]), c) for c in crash_bar])
drum_bus = np.zeros((2, n_out + int(8 * P)))
side = np.zeros(n_out + int(8 * P))
fade = np.ones(int(8 * P)); f = int(.004 * SR); fade[:f] = np.linspace(0, 1, f); fade[-f:] = np.linspace(1, 0, f)
for j in range(0, len(b) - 1, 8):
    if not active[j:j + 8].mean() > .5: continue
    at = int(j * P)
    drum_bus[:, at:at + loop.shape[1]] += loop * fade
    if (j // 8) % 4 == 0:
        drum_bus[:, at:at + crash_bar.shape[1]] += crash_bar * .5
    for q in range(8):
        k0 = int((j + q) * P); side[k0:k0 + int(.18 * SR)] += np.exp(-np.arange(int(.18 * SR)) / SR * 16)
drum_bus = drum_bus[:, :n_out]; side = np.clip(side[:n_out], 0, 1)

# --- ósemki "power chord" po basie (prosto, jak gitara/syntezator w FS) ---
wb = librosa.to_mono(w_bass)
f0, vf, _ = librosa.pyin(wb, fmin=35, fmax=300, sr=SR, frame_length=4096, hop_length=512)
rng = np.random.default_rng(3)
chug = np.zeros(n_out)
lp = ss.butter(2, 2400 / (SR / 2), 'low')
for e in range(int(n_out / (P / 2)) - 1):
    j = e // 2
    if j >= len(active) or not active[j]: continue
    a = int(e * P / 2); ln = int(P / 2 * .85)
    seg = f0[a // 512:(a + ln) // 512]; seg = seg[~np.isnan(seg)]
    if len(seg) < 2: continue
    m = round(float(np.median(librosa.hz_to_midi(seg))))
    while m < 40: m += 12
    while m > 52: m -= 12
    t = np.arange(ln) / SR; s = 0
    for iv, g in ((0, 1), (7, .8), (12, .6)):
        fr = librosa.midi_to_hz(m + iv)
        for det in (-.06, .06):
            s = s + g * (2 * ((t * fr * 2 ** (det / 12) + rng.random()) % 1) - 1)
    s = np.tanh(ss.lfilter(*lp, s) * 1.8)
    env = np.minimum(t / .003, 1) * np.exp(-t * 6) * np.minimum((ln / SR - t) / .008, 1)
    chug[a:a + ln] += s * env
chug /= np.abs(chug).max() + 1e-9

# --- miks ---
def rmsv(x): return float(np.sqrt((x ** 2).mean()) + 1e-9)
duck = 1 - .3 * side
mo = w_other / rmsv(w_other) * .16
mb = w_bass / rmsv(w_bass) * .07                  # bas wyraźnie ciszej niż poprzednio
md_ = drum_bus / rmsv(drum_bus) * .15
ch = np.stack([chug * .9, chug * 1.0]) / rmsv(chug) * .045
hp = ss.lfilter(*ss.butter(1, 3000 / (SR / 2), 'high'), mo, axis=1)
mix = (mo + .5 * hp) * duck + mb * duck + md_ + ch * duck
mix = np.tanh(mix / np.abs(mix).max() * 1.3) / np.tanh(1.3) * .95
fo = SR; mix[:, -fo:] *= np.linspace(1, 0, fo)
sf.write('remix2.wav', mix.T, SR)
print('zapisano', mix.shape[1] / SR, 's, rms', rmsv(mix))
