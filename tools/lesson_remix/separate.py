import sys, numpy as np, torch, librosa, soundfile as sf
from demucs.pretrained import get_model
from demucs.apply import apply_model
torch.set_num_threads(4)
src, out = sys.argv[1], sys.argv[2]
m = get_model('htdemucs'); m.eval()
y, sr = librosa.load(src, sr=m.samplerate, mono=False)
if y.ndim == 1: y = np.stack([y, y])
x = torch.tensor(y, dtype=torch.float32)[None]
ref = x.mean(1); x = (x - ref.mean()) / ref.std()
with torch.no_grad():
    s = apply_model(m, x, device='cpu', split=True, overlap=0.25, progress=False)[0]
s = s * ref.std() + ref.mean()
for name, st in zip(m.sources, s):
    sf.write(f'{out}/{name}.wav', st.numpy().T, m.samplerate)
    print(name, float(np.sqrt((st.numpy() ** 2).mean())))
