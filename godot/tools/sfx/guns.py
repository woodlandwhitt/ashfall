#!/usr/bin/env python3
"""Build 105: the guns, from recordings of real ones (The Free Firearm Sound Library, CC0, via
github.com/petroulacl/fps-asset-kit), in stereo: one shot of each, from its crack to the last of it dying away, as loud
as the sound it takes the place of; and for those that have one, what it sounds like from a long way off.
  guns.py KIT_REPO SFX_DIR
"""
import subprocess, sys, os, numpy as np
from scipy.signal import butter, sosfilt
R, OUT = sys.argv[1:3]; B = 'HEAD:sfx/firearm_sfx/Prepared SFX Library/'
L = {'pistol': ('Walther PPQ/X_39P', 6.44), 'pistol45': ('1911/A_42P', 0.94), 'revolver': ('Smith & Wesson 642/V_27P', 0.80), 'ak': ('AK-47/C_28P', 3.25), 'carbine': ('AR-15/D_32P', 0.70),
	'rifle': ('Mosin Nagant/M_21P', 5.01), 'sniper': ('Tikka/W_29P', 0.57), 'smg': ('PPSh/P_18P', 3.76), 'smg2': ('Carl Gustav M45/G_20P', 5.26), 'shotgun': ('Mossberg/N_30P', 4.96), 'shotgun2': ('Nova/O_21P', 3.46)}
def dec(p, ch=2): return np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', p, '-ar', '44100', '-ac', str(ch), '-f', 'f32le', '-'], capture_output=True).stdout, '<f4').reshape(-1, ch).copy()
def enc(a, p): subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', '44100', '-ac', str(a.shape[1]), '-i', '-', '-c:a', 'libvorbis', '-q:a', '6', p], input=np.clip(a, -0.98, 0.98).astype('<f4').tobytes())
def loud(a): m = np.sqrt((a ** 2).mean(1)); k = 2205; return np.sqrt(np.convolve(m ** 2, np.ones(k) / k, 'valid').max())
for k, (f, at) in L.items():
	open('/tmp/_g.wav', 'wb').write(subprocess.run(['git', '-C', R, 'show', B + f + '.wav'], capture_output=True).stdout)
	a = dec('/tmp/_g.wav'); i = int(at * 44100); w = np.abs(a[i-2205:i+4410]).max(1); on = i - 2205 + int(np.argmax(w > w.max() * 0.12)); on = max(0, on - 60)
	n = int(44100 * (1.9 if k in ('sniper', 'rifle', 'shotgun', 'shotgun2') else 1.5)); s = a[on:on + n]
	mid, side = s.mean(1, keepdims=True), (s[:, :1] - s[:, 1:]) * 0.5; s = np.concatenate([mid + side * 0.85, mid - side * 0.85], 1)
	t = np.arange(len(s)) / 44100; s *= (np.clip(1 - (t - t[-1] * 0.45) / (t[-1] * 0.55), 0, 1) ** 1.5)[:, None]; s[:60] *= np.linspace(0, 1, 60)[:, None]
	old = next((f'{OUT}/{k}{e}' for e in ('.mp3', '.ogg') if os.path.exists(f'{OUT}/{k}{e}')), None); g = loud(dec(old)) / loud(s) if old else 0.8
	s = np.tanh(s * g * 1.15) / 1.0
	enc(s, f'/tmp/_{k}.ogg'); print(k, f, 'gain %.2f peak %.2f len %.2f' % (g, np.abs(s).max(), len(s) / 44100))
	for e in ('.mp3', '.mp3.import'):
		if os.path.exists(f'{OUT}/{k}{e}'): os.remove(f'{OUT}/{k}{e}')
	os.replace(f'/tmp/_{k}.ogg', f'{OUT}/{k}.ogg')
	fk = {'pistol45': 'pistol_far', 'rifle': 'rifle_far', 'shotgun': 'shotgun_far'}.get(k)
	if fk:
		n = int(44100 * 2.4); s = a[on:on + n].mean(1); s = sosfilt(butter(3, 1300, fs=44100, output='sos'), s); r = np.random.default_rng(5); ir = r.normal(size=44100) * np.exp(-np.arange(44100) / 44100 * 4.2); ir = sosfilt(butter(2, [90, 900], 'band', fs=44100, output='sos'), ir)
		m = len(s) + len(ir); wet = np.fft.irfft(np.fft.rfft(s, m) * np.fft.rfft(ir, m), m)[:len(s)]; s = s + wet / max(1e-9, np.abs(wet).max()) * np.abs(s).max() * 0.55; t = np.arange(len(s)) / len(s); s *= np.clip((1 - t) * 2.2, 0, 1)
		old = f'{OUT}/{fk}.mp3'; g = loud(dec(old)) / loud(s[:, None]) if os.path.exists(old) else 0.6; enc((s * g)[:, None], f'{OUT}/{fk}.ogg')
		for e in ('.mp3', '.mp3.import'):
			if os.path.exists(f'{OUT}/{fk}{e}'): os.remove(f'{OUT}/{fk}{e}')
