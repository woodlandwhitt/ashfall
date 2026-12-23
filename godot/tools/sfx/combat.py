# The sound of a fight (build 106): python3 tools/sfx/combat.py OGA FPS OUT
#   OGA: clones of github.com/zuujis-cc0/opengameart-sound-effect* (OpenGameArt's CC0 recordings), FPS: petroulacl/fps-asset-kit (CC0)
# Each blow is built as a foley artist would: a thump low down (weight), a slap in the middle (skin and cloth), and what
# it does on top (a crunch, a wet tear, a ring), from real recordings, every one a little different.
import subprocess as sp, numpy as np, sys, glob, os, re
OGA, FPS, OUT = sys.argv[1:4]; SR = 44100; R = np.random.default_rng(106)
IDX = {}
for d in sorted(glob.glob(OGA + '/opengameart-sound-effect*/')):
	for f in sp.run(['git', '-C', d, 'ls-tree', '-r', '--name-only', '-z', 'HEAD'], capture_output=True, text=True).stdout.split('\0'): IDX.setdefault(f, d)
def find(pat): r = sorted(f for f in IDX if re.search(pat, f) and f.lower().endswith(('.wav', '.ogg', '.flac', '.mp3'))); assert r, pat; return r
C = {}
def rd(f):
	if f in C: return C[f].copy()
	b = sp.run(['git', '-C', IDX[f], 'show', 'HEAD:' + f], capture_output=True).stdout; open('/tmp/_c', 'wb').write(b)
	a = np.frombuffer(sp.run(['ffmpeg', '-v', 'error', '-i', '/tmp/_c', '-ac', '1', '-ar', str(SR), '-f', 'f32le', '-'], capture_output=True).stdout, '<f4').astype(np.float64)
	# from its first sound on
	m = np.abs(a); p = m.max() if len(m) else 0
	if p > 0: s = max(0, int(np.argmax(m > p * .06)) - 60); a = a[s:] / p
	C[f] = a; return a.copy()
def filt(a, lo=None, hi=None, o=2):
	F = np.fft.rfft(a, len(a) * 2); f = np.fft.rfftfreq(len(a) * 2, 1 / SR) + 1e-6
	if lo: F *= 1 / np.sqrt(1 + (lo / f) ** (2 * o))
	if hi: F *= 1 / np.sqrt(1 + (f / hi) ** (2 * o))
	return np.fft.irfft(F)[:len(a)]
def pitch(a, k): n = max(8, int(len(a) / k)); return np.interp(np.arange(n) * k, np.arange(len(a)), a)
def cut(a, s, fade=.05): n = min(len(a), int(s * SR)); a = a[:n].copy(); k = min(n, int(fade * SR)); a[n - k:] *= np.linspace(1, 0, k) ** 1.5; return a
def mix(L):
	n = max(int(t * SR) + len(a) for a, g, t in L); o = np.zeros(n)
	for a, g, t in L: i = int(t * SR); o[i:i + len(a)] += a * g
	return o
def thump(f0, f1, s, drop=.03): n = int(s * SR); t = np.arange(n) / SR; f = f1 + (f0 - f1) * np.exp(-t / drop); return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / (s / 4.5)) * np.minimum(1, t / .0015)
def noise(s): return R.standard_normal(int(s * SR))
def env(n, at, dc): t = np.arange(n) / SR; return np.minimum(1, t / at) * np.exp(-np.maximum(0, t - at) / dc)
def sat(a, k): return np.tanh(a * k) / np.tanh(k)
def out(name, a, db=-1.0):
	a = a - a.mean(); a = a / np.abs(a).max() * 10 ** (db / 20); a[:40] *= np.linspace(0, 1, 40); k = min(len(a), 400); a[-k:] *= np.linspace(1, 0, k)
	sp.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ac', '1', '-ar', str(SR), '-i', '-', '-c:a', 'libvorbis', '-q:a', '5', f'{OUT}/{name}.ogg'], input=a.astype('<f4').tobytes(), check=True)
	print(name, '%.2fs' % (len(a) / SR))
def u(a, b): return R.uniform(a, b)
def one(L): return rd(L[R.integers(len(L))])
hits = find('37-hitspunches/'); towel = find('40-wet-towel.*on_body/'); floor = find('12-wet-towel'); wet = find('8-wet-squish'); crunch = find('5-break-crunch'); wood = find('35-wooden-cracks')
heavy = find('impact_punch_heavy'); medium = find('impact_punch_medium'); slice_ = find('knife_slice'); swish = find('44|swish-bamboo.*swoshes/'); swish = [f for f in swish if 'bamboo' in f]; sw2 = find('swishes-sound-pack')
clash = find('sword-knife-clash'); therm = find('sword-thermos-hit|sword-table-leg'); strain = find('15-vocal-male'); squeeze = find('sheath-squeeze|quiver-leather'); metal100 = find('100-cc0-metal-and-wood.*(metal|hammer)')
# ---- swings: a fist or a knife, a pipe or a bat, something it takes two hands to lift
def swing(k, hi, s, air, lead):      # the recorded swish for its body, air torn over the edge for its top; the loudest part early, as the arm is already moving
	a = pitch(one(swish), k); a = cut(np.concatenate([a, np.zeros(SR // 10)]), s + .35, .1); e = np.convolve(np.abs(a), np.hanning(1400) / 700, 'same'); e /= e.max(); pk = int(np.argmax(e)); st = max(0, pk - int(lead * SR))
	x = filt(a, 90, 7000) + filt(noise(len(a) / SR), hi, hi * 4.5) * e ** 1.6 * air; return cut(x[st:], s, s * .4)
for i in range(4): out(f'm_swing{i+1}', swing(u(1.0, 1.25), 1500, .28, .34, .07), -4)
for i in range(4): out(f'm_swingh{i+1}', swing(u(.6, .75), 620, .42, .42, .11), -2)
# ---- landing: fists, a blunt weight, an edge, and the one that finishes it
for i in range(6): out(f'm_punch{i+1}', sat(mix([(cut(pitch(one(hits), u(.85, 1.05)), .4), 1, 0), (filt(cut(pitch(one(towel), u(1.0, 1.3)), .22), 500), .55, .002), (thump(130, 58, .2), .8, 0)]), 1.6))
for i in range(5): out(f'm_blunt{i+1}', sat(mix([(cut(pitch(one(heavy), u(.75, .92)), .5), .9, 0), (cut(pitch(one(hits), u(.7, .85)), .45), .7, .003), (filt(cut(pitch(one(crunch), u(.9, 1.2)), .3), 700), .33, .012), (thump(105, 44, .32), 1.0, 0)]), 1.9))
for i in range(5): out(f'm_blade{i+1}', sat(mix([(filt(cut(pitch(one(slice_), u(.85, 1.1)), .4), 900), .5, 0), (cut(pitch(one(towel), u(.85, 1.1)), .3), .9, .012), (cut(pitch(one(wet), u(.9, 1.2)), .45, .15), .5, .03), (thump(110, 60, .16), .45, .01)]), 1.6))
for i in range(3): out(f'm_kill{i+1}', sat(mix([(cut(pitch(one(heavy), u(.6, .72)), .6), 1, 0), (cut(pitch(one(crunch), u(.7, .85)), .5), .75, .008), (cut(pitch(one(wet), u(.7, .85)), .7, .3), .55, .04), (thump(95, 36, .5), 1.2, 0)]), 2.0))
for i in range(4): a = one(clash); out(f'm_clang{i+1}', mix([(cut(pitch(a, u(.62, .8)), .9, .4), 1, 0), (cut(pitch(one(medium), .8), .25), .5, 0), (thump(160, 90, .1), .4, 0)]), -2)
# ---- a round going into somebody: a smack, sharp and wet, not a boom
for i in range(5): out(f'b_flesh{i+1}', sat(mix([(filt(cut(pitch(one(towel), u(1.15, 1.5)), .2), 350), 1, 0), (filt(noise(.012), 1500) * env(int(.012 * SR), .0004, .003), .5, 0), (cut(pitch(one(wet), u(1.1, 1.5)), .3, .15), .42, .018), (thump(170, 75, .11), .65, 0)]), 2.0))
for i in range(2): out(f'b_head{i+1}', sat(mix([(filt(cut(pitch(one(crunch), u(1.2, 1.5)), .22), 500), .9, 0), (cut(pitch(one(towel), u(.9, 1.1)), .3), .7, .004), (cut(pitch(one(wet), u(.8, 1.0)), .5, .25), .6, .03), (thump(150, 60, .14), .7, 0)]), 2.0))
# ---- and into the ground, rock, wood, steel
def grit(s, dens, lo, hi):      # bits thrown up, coming down
	n = int(s * SR); o = np.zeros(n)
	for k in range(int(dens)): t = R.exponential(s / 4); i = int(t * SR); m = int(u(.001, .006) * SR); i + m < n and o.__setitem__(slice(i, i + m), o[i:i + m] + R.standard_normal(m) * np.exp(-np.arange(m) / (m / 4)) * u(.05, 1) * np.exp(-t / s * 2.5))
	return filt(o, lo, hi)
for i in range(4): out(f'b_dirt{i+1}', sat(mix([(filt(noise(.12), 120, 1600) * env(int(.12 * SR), .001, .02), 1, 0), (thump(190, 70, .12), .8, 0), (grit(.6, 90, 700, 6000), .5, .03)]), 1.8), -2)
rock = [f for f in ('x_rock0', 'x_rock1')]
for i in range(4): out(f'b_stone{i+1}', sat(mix([(filt(noise(.03), 1800, 11000) * env(int(.03 * SR), .0003, .005), 1.2, 0), (filt(noise(.08), 500, 3000) * env(int(.08 * SR), .0005, .013), .8, 0), (grit(.7, 70, 1800, 10000), .75, .02), (thump(260, 120, .06), .4, 0)]), 1.8), -2)
for i in range(4): out(f'b_wood{i+1}', sat(mix([(cut(pitch(one(wood), u(1.0, 1.35)), .35), 1, 0), (filt(noise(.02), 1500, 9000) * env(int(.02 * SR), .0003, .004), .6, 0), (thump(230, 110, .09), .5, 0)]), 1.7), -2)
def ring(f0, s, n, sp_):      # plate or pipe struck: a handful of partials that don't line up
	t = np.arange(int(s * SR)) / SR; o = np.zeros(len(t)); f = f0
	for k in range(n): o += np.sin(2 * np.pi * f * t + u(0, 6)) * np.exp(-t / (s / 5 / (1 + k * .35))) * u(.4, 1) / (1 + k * .4); f *= u(1.25, sp_)
	return o / np.abs(o).max()
for i in range(4): out(f'b_metal{i+1}', sat(mix([(cut(pitch(one(therm + clash), u(.8, 1.3)), .5, .3), .55, 0), (ring(u(520, 1100), .55, 7, 1.7), .5, 0), (filt(noise(.015), 2500) * env(int(.015 * SR), .0002, .003), .8, 0), (thump(320, 150, .05), .4, 0)]), 1.6), -2)
# a round off stone or steel at a slant: tumbling away, its whine falling as it goes
for i in range(5):
	s = u(.5, 1.0); n = int(s * SR); t = np.arange(n) / SR; f = u(2300, 4200) * np.exp(-t / u(.7, 1.6)); wob = 1 + .035 * np.sin(2 * np.pi * np.cumsum(u(55, 95) * np.exp(-t * .8)) / SR); ph = 2 * np.pi * np.cumsum(f * wob) / SR
	w = (np.sin(ph) + .4 * np.sin(2.01 * ph) + .2 * np.sin(3.2 * ph)) * (.55 + .45 * np.sin(2 * np.pi * np.cumsum(u(60, 100) * np.exp(-t)) / SR)) * env(n, .008, s / 3.2)
	out(f'b_rico{i+1}', mix([(w, .6, .004), (filt(noise(s), 2500, 9000) * env(n, .004, s / 5), .1, 0), (filt(noise(.02), 1800) * env(int(.02 * SR), .0003, .004), .9, 0)]), -4)
# one that misses you: the crack of it, faster than sound, then the air closing behind
for i in range(5):
	n = int(.006 * SR); N = np.concatenate([np.linspace(1, -1, max(8, int(u(.00025, .0005) * SR))), np.zeros(n)]); s = u(.16, .3); m = int(s * SR); t = np.arange(m) / SR
	hiss = noise(s) * np.exp(-((t - .02) / (s / 4)) ** 2); hiss = filt(hiss, u(1400, 2400), u(6000, 9000))
	out(f'b_whiz{i+1}', mix([(filt(N, 350), 1.1, .0), (filt(noise(.03), 700, 6000) * env(int(.03 * SR), .0003, .006), .55, .0), (filt(N, 700), .4, .0042), (hiss, .3, 0), (grit(.25, 12, 2000, 9000), .06, .01)]), -2)
# ---- a body going down: the weight, then an arm, on cloth and gear
for i in range(4): out(f'body_fall{i+1}', sat(mix([(cut(pitch(one(floor), u(.55, .7)), .6, .2), .8, 0), (cut(pitch(one(heavy), u(.55, .65)), .5), .8, .01), (filt(cut(pitch(one(squeeze), u(.7, .9)), .5, .2), 250), .4, .03), (cut(pitch(one(floor), u(.8, 1.0)), .4), .4, u(.13, .22)), (thump(85, 40, .3), .9, 0)]), 1.6), -2)
# ---- brass on the ground: hard floor, dirt
for i in range(4):
	L = []; t = 0; g = 1
	for k in range(5): L.append((ring(u(3600, 5200), .16, 5, 1.55), g, t)); t += u(.05, .13) * (1 - k * .12); g *= u(.45, .7)
	out(f'shell_hard{i+1}', filt(mix(L), 1800), -7)
for i in range(3): out(f'shell_dirt{i+1}', mix([(ring(u(3300, 4600), .05, 4, 1.6), .35, 0), (filt(noise(.05), 500, 4000) * env(int(.05 * SR), .001, .01), .5, .001), (ring(u(3300, 4600), .04, 4, 1.6), .16, u(.06, .1))]), -9)
# ---- the effort of it
S = [f for f in strain]; print(len(S), [os.path.basename(x) for x in S])
k = 0
for f in S:
	a = rd(f)
	if .12 < len(a) / SR < 1.3 and k < 8: k += 1; out(f'v_effort{k}', filt(cut(a, 1.0), 90, 9000), -3)
