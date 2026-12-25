#!/usr/bin/env python3
"""Build 111: the Hole had no sound of its own. A forty-second loop of it (o_hole: a chord that never settles, a fridge's hum,
voices that are only breath, a clock), and what the stilt-whales sing (o_holewhale1/2). Made here from nothing.  hole.py OUT"""
import sys, numpy as np, subprocess
SR = 44100; O = sys.argv[1]; R = np.random.default_rng(12)
def save(n, x, q=4): x = x / np.abs(x).max() * .8; subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', '-', '-c:a', 'libvorbis', '-q:a', str(q), f'{O}/{n}.ogg'], input=x.astype('<f4').tobytes(), check=True)
def band(L, f, w, seed): F = np.fft.rfftfreq(L, 1 / SR); r = np.random.default_rng(seed); z = np.exp(-((F - f) / w) ** 2) * np.exp(1j * r.uniform(0, 6.283, len(F))); x = np.fft.irfft(z, L); return x / np.abs(x).max()          # (noise whose end meets its beginning)
T = 40; L = T * SR; t = np.arange(L) / SR; x = np.zeros((L, 2)); w = 2 * np.pi / T
for i, f in enumerate((55, 82.5, 110.1, 130.8, 164.9, 207.7, 246.9, 311.2)):
	f = round(f * T) / T; k = i % 5 + 1; a = (.5 + .5 * np.sin(w * k * t + i * 1.7)) ** 2 / (1 + i * .42); vib = np.sin(w * (12 + i) * t) * (1.4 + i * .5)
	for d in (-1, 0, 1): g = f + d * round(.3 * T) / T; s = np.sin(2 * np.pi * g * t + vib * .8 + i * d) + .3 * np.sin(4 * np.pi * g * t + vib); pan = .5 + .45 * np.sin(w * (k + 1) * t + i + d); x[:, 0] += s * a * np.sqrt(1 - pan) * .12; x[:, 1] += s * a * np.sqrt(pan) * .12
hum = sum(np.sin(2 * np.pi * 60 * n * t) / n ** 1.5 for n in (1, 2, 3, 5)); x += (hum * .05 * (.6 + .4 * np.sin(w * 3 * t)))[:, None]
for i in range(7):          # breath, shaped like words, some of it backwards
	f = R.uniform(500, 2600); n = band(L, f, 130, i) * 1.; sy = np.zeros(L); c = R.uniform(0, T); 
	for j in range(9): u = ((t - c - j * R.uniform(.22, .4) + T / 2) % T) - T / 2; sy += np.exp(-(u / .07) ** 2) if j % 2 else np.where(u < 0, np.exp(u / .18), np.exp(-u / .02))
	p = R.random(); x[:, 0] += n * sy * .16 * (1 - p); x[:, 1] += n * sy * .16 * p
for i in range(T):          # a clock, not quite on time, going round your head
	u = t - (i + .13 * np.sin(i * 1.3) + .3); e = np.where(u > 0, np.exp(-np.maximum(u, 0) * 160), 0); s = np.sin(2 * np.pi * (2300 if i % 2 else 1750) * t) * e; p = .5 + .5 * np.sin(i * .8); x[:, 0] += s * .07 * (1 - p); x[:, 1] += s * .07 * p
save('o_hole', x)
for n, (T, pts) in enumerate((((6.5), ((0, 95), (1.2, 150), (2.6, 118), (3.8, 215), (5.2, 160), (6.5, 70))), ((5.0), ((0, 180), (.9, 120), (2.2, 260), (3.4, 92), (5, 60))))):
	L = int(T * SR); t = np.arange(L) / SR; f = np.interp(t, *zip(*pts)); k = np.hanning(int(.25 * SR)); f = np.convolve(np.pad(f, len(k) // 2, 'edge'), k / k.sum(), 'same')[len(k) // 2:][:L]; f = f * (1 + .012 * np.sin(2 * np.pi * 5.2 * t)); ph = 2 * np.pi * np.cumsum(f) / SR; s = sum(np.sin(ph * h) / h ** 1.25 * np.exp(-((f * h - 420) / 520) ** 2) for h in range(1, 14)); env = np.sin(np.pi * (t / T) ** .8) ** .7; y = s * env + band(L, 700, 300, 3) * env * .12; out = np.zeros((L + 3 * SR, 2))
	for ch in (0, 1):          # a very large room
		r = np.random.default_rng(ch + 5); h = r.normal(0, 1, 3 * SR) * np.exp(-np.arange(3 * SR) / SR * 1.9); N = len(y) + len(h); w_ = np.fft.irfft(np.fft.rfft(y, N) * np.fft.rfft(h, N), N); out[:, ch] = w_[:len(out)] / np.abs(w_).max() * .55; out[:L, ch] += y / np.abs(y).max() * .6
	save(f'o_holewhale{n + 1}', out, 3)
