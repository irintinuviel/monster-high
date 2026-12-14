"""Taguje efekty dźwiękowe modelem AudioSet (AST) i zapisuje JSON dla przeglądarki w grze.
użycie: python sfx_tag.py <folder_wav> <plik_json>"""
import glob, json, os, sys
import numpy as np, torch
from scipy.io import wavfile
from scipy.signal import resample_poly
from transformers import ASTFeatureExtractor, ASTForAudioClassification

src, out = sys.argv[1], sys.argv[2]
NAME = "MIT/ast-finetuned-audioset-10-10-0.4593"
fe = ASTFeatureExtractor.from_pretrained(NAME)
model = ASTForAudioClassification.from_pretrained(NAME).eval()
labels = model.config.id2label

def load(f):
    sr, d = wavfile.read(f)
    x = d.astype(np.float32)
    if x.ndim > 1: x = x.mean(1)
    if d.dtype == np.int16: x /= 32768
    elif d.dtype == np.int32: x /= 2 ** 31
    elif d.dtype == np.uint8: x = (x - 128) / 128
    return sr, x

def category(dur, cen, onsets, tonal):
    if dur >= 6: return "ambience"
    if onsets >= 6: return "sequence"
    if tonal >= 0.25: return "jingle"
    if dur <= 0.5: return "click"
    if cen < 700: return "impact"
    return "whoosh"

res = {}
for f in sorted(glob.glob(os.path.join(src, "*.wav"))):
    name = os.path.basename(f)
    sr, x = load(f)
    dur = len(x) / sr
    if dur < 0.02 or np.abs(x).max() < 1e-4:
        print(name, "empty - skipped"); continue
    n = min(len(x), sr * 2)
    sp = np.abs(np.fft.rfft(x[:n] * np.hanning(n))); fr = np.fft.rfftfreq(n, 1 / sr)
    cen = float((sp * fr).sum() / (sp.sum() + 1e-9))
    tonal = float(np.sort(sp)[-20:].sum() / (sp.sum() + 1e-9))
    hop = int(sr * 0.02)
    env = np.array([np.sqrt(np.mean(x[i:i + hop] ** 2)) for i in range(0, max(len(x) - hop, 1), hop)])
    onsets = int(((env[1:] > env[:-1] * 2.5) & (env[1:] > env.max() * 0.2)).sum()) if len(env) > 1 else 0
    y = resample_poly(x, 16000, sr) if sr != 16000 else x
    inp = fe(y[: 16000 * 10], sampling_rate=16000, return_tensors="pt")
    with torch.no_grad():
        p = torch.sigmoid(model(**inp).logits)[0]
    top = torch.topk(p, 6)
    tags = [[labels[int(i)], round(float(s), 3)] for s, i in zip(top.values, top.indices) if float(s) >= 0.04]
    res[name] = {"duration": round(dur, 2), "category": category(dur, cen, onsets, tonal), "tags": tags}
    print(name, res[name]["category"], ", ".join("%s %.0f%%" % (t, s * 100) for t, s in tags[:3]))
with open(out, "w", encoding="utf-8") as fh:
    json.dump(res, fh, indent=1, ensure_ascii=False)
print("saved", len(res))
