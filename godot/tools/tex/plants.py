#!/usr/bin/env python3
"""Build 106: grass and what lies under the trees, from photographs (ambientCG, TextureCan; CC0, by way of
Papyszoo/cc0-public-domain-textures, KTX2 made PNG by Godot).   plants.py K1 OUT
  grass.png   four tufts, two by two, 512 each: dry meadow grass, reeds, the two mixed, a low thin one
  litter.png  eight things, four by two, 512 each: leaves strewn thick, thin, a few; sticks | a fern gone brown, single
              leaves, needles and a twig, pebbly bits of bark
alpha: how much is there. Colour bled out under the edges so nothing has a dark rim."""
import sys, glob, numpy as np, cv2
K, OUT = sys.argv[1:3]; H = 512; R = np.random.default_rng(3)
def pick(d, *k):
	f = [x for x in sorted(glob.glob(f'{K}/{d}/*.png')) if any(q in x.split('/')[-1] for q in k)]; return cv2.imread(f[0])
def srgb(f): f = f.astype(np.float32) / 255; return np.where(f <= .0031308, f * 12.92, 1.055 * np.maximum(f, 1e-6) ** (1 / 2.4) - .055)
def plant(d):
	c = srgb(pick(d, 'color', 'Color')); a = pick(d, 'opacity', 'Opacity')[..., 0].astype(np.float32) / 255
	if a.std() < .02: a = (c.max(2) > .02).astype(np.float32)
	return c, a
def bleed(c, a):
	m = (a > .5).astype(np.float32); o = c * m[..., None]; w = m.copy(); r, rw = o.copy(), w.copy()
	for s in (2, 6, 18, 60):
		bo, bw = cv2.GaussianBlur(o, (0, 0), s), cv2.GaussianBlur(w, (0, 0), s); f = (rw < .02) & (bw > 1e-3); r[f] = bo[f] / bw[f][:, None]; rw[f] = 1
	return np.where(m[..., None] > 0, c, r)
def dry(c, hue, k, lo=.12):      # bleached: its light and dark kept, its green gone to straw
	g = c @ np.float32([.11, .59, .3]); t = np.float32(hue)[::-1]; return np.clip(c * (1 - k) + (g / max(.05, g[g > .02].mean() if (g > .02).any() else .3))[..., None] * t * k, 0, 1)
def fit(c, a, box, flip=False, sx=1.0):
	ys, xs = np.where(a > .3); c, a = c[ys.min():ys.max() + 1, xs.min():xs.max() + 1], a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
	if flip: c, a = c[:, ::-1], a[:, ::-1]
	k = min(box[0] / (a.shape[1] * sx), box[1] / a.shape[0]); w, h = max(2, int(a.shape[1] * k * sx)), max(2, int(a.shape[0] * k)); return cv2.resize(c, (w, h), interpolation=cv2.INTER_CUBIC), cv2.resize(a, (w, h), interpolation=cv2.INTER_CUBIC)
def put(C, A, c, a, x, y, b=1.0):      # laid over, its middle bottom at x, y
	h, w = a.shape; x0, y0 = int(x - w / 2), int(y - h); X0, Y0, X1, Y1 = max(0, x0), max(0, y0), min(H, x0 + w), min(H, y0 + h)
	if X1 <= X0 or Y1 <= Y0: return
	c, a = c[Y0 - y0:Y1 - y0, X0 - x0:X1 - x0] * b, np.clip(a[Y0 - y0:Y1 - y0, X0 - x0:X1 - x0], 0, 1); s = (Y0 + 0, Y1, X0, X1)
	C[s[0]:s[1], s[2]:s[3]] = C[s[0]:s[1], s[2]:s[3]] * (1 - a[..., None]) + c * a[..., None]; A[s[0]:s[1], s[2]:s[3]] = np.maximum(A[s[0]:s[1], s[2]:s[3]], a)
def rot(c, a, deg, k=1.0):
	h, w = a.shape; d = int(np.hypot(h, w) * k) + 4; M = cv2.getRotationMatrix2D((w / 2, h / 2), deg, k); M[:, 2] += [d / 2 - w / 2, d / 2 - h / 2]; return cv2.warpAffine(c, M, (d, d), flags=cv2.INTER_LINEAR), cv2.warpAffine(a, M, (d, d), flags=cv2.INTER_LINEAR)
def cell(): return np.zeros((H, H, 3), np.float32), np.zeros((H, H), np.float32)
g2, g3, fern, lv = plant('Plants0002'), plant('Plants0003'), plant('Plants0005'), plant('Plants0001')
STRAW, HAY, UMBER = (.68, .55, .33), (.76, .65, .43), (.46, .34, .19)
T = []
C, A = cell()
for i, (b, h) in enumerate([(.62, 440), (.8, 380), (1.0, 330), (1.05, 250)]): c, a = fit(dry(g2[0], [UMBER, STRAW, HAY, STRAW][i], .9), g2[1], (500, h), i % 2 == 1); put(C, A, c, a, 256 + [-14, 20, -8, 10][i], H - 1, b)
T.append((C, A)); C, A = cell()
for i, (b, w, h) in enumerate([(.65, 380, 505), (.95, 300, 470), (.9, 420, 330)]): s = [g3, g3, g2][i]; c, a = fit(dry(s[0], [UMBER, HAY, STRAW][i], .88), s[1], (w, h), i == 1); put(C, A, c, a, 256 + [20, -40, 0][i], H - 1, b)
T.append((C, A)); C, A = cell()
for i, (b, w, h, x) in enumerate([(.6, 440, 400, 0), (.9, 330, 440, 60), (1.0, 460, 290, -20), (.9, 240, 360, -90)]): s = [g2, g3, g2, g3][i]; c, a = fit(dry(s[0], [UMBER, STRAW, HAY, STRAW][i], .86), s[1], (w, h), i > 1); put(C, A, c, a, 256 + x, H - 1, b)
T.append((C, A)); C, A = cell()
for i, (b, w, h, x) in enumerate([(.7, 500, 260, 0), (1.05, 440, 200, 30)]): c, a = fit(dry(g2[0], [STRAW, HAY][i], .8), g2[1], (w, h), i == 1); put(C, A, c, a, 256 + x, H - 1, b)
T.append((C, A))
def sheet(T, cols, f):
	n = -(-len(T) // cols); O = np.zeros((n * H, cols * H, 4), np.uint8)
	for i, (c, a) in enumerate(T):
		a = np.clip(a, 0, 1); a[:3] = 0; a[:, :3] = 0; a[:, -3:] = 0; y, x = i // cols * H, i % cols * H; c = bleed(np.clip(c, 0, 1), a); O[y:y + H, x:x + H, :3] = np.clip(c * 255, 0, 255); O[y:y + H, x:x + H, 3] = np.clip(a * 255, 0, 255)
	cv2.imwrite(f'{OUT}/{f}', O)
# (darker toward the foot, where the tuft shades itself)
for C, A in T: C *= np.linspace(1.35, 1.0, H, dtype=np.float32)[:, None, None]
sheet(T, 2, 'grass.png')
L = []
yy, xx = np.mgrid[0:H, 0:H].astype(np.float32); rr = np.hypot(xx - 256, yy - 256) / 256
def ragged(r0, soft): n = cv2.GaussianBlur(R.standard_normal((H, H)).astype(np.float32), (0, 0), 20); n /= n.std(); f = cv2.GaussianBlur(R.standard_normal((H, H)).astype(np.float32), (0, 0), 7); f /= f.std(); return rr + n * soft + f * .2 * np.clip(rr * 1.6, 0, 1) < r0
def leaves(d, r0, soft, tone, k):
	c, a = plant(d); m = ragged(r0, soft); lab, n = None, 0; b = (a > .5).astype(np.uint8); n, lab, st, cen = cv2.connectedComponentsWithStats(b)      # whole leaves only: one's in if its middle is
	keep = np.zeros(n, bool)
	for i in range(1, n): x, y, w, h, s = st[i]; keep[i] = s > 25 and x > 4 and y > 4 and x + w < H - 4 and y + h < H - 4 and (m[int(cen[i][1]), int(cen[i][0])] if s < 9000 else False)
	a = a * keep[lab] if a[lab > 0].size and (a * keep[lab]).sum() > .35 * (a * m).sum() else a * m
	return dry(c, tone, k), a
L.append(leaves('ScatteredLeaves001', .72, .13, (.36, .24, .13), .72)); L.append(leaves('ScatteredLeaves007', .8, .12, (.42, .30, .17), .62)); L.append(leaves('ScatteredLeaves006', .92, .12, (.38, .27, .16), .6))
st = plant('StickSet001'); C, A = cell()
for i in range(1): c, a = rot(st[0] * [.55, .62, .55][i], st[1], [70, -35, 15][i], [.98, .6, .5][i]); m = a.shape[0]; put(C, A, c, a, 256 + [0, 60, -70][i], 256 + m / 2 + [0, 40, -30][i])
L.append((C, A))
c, a = rot(np.clip(dry(fern[0], (.62, .41, .21), .85) * 1.5, 0, 1), fern[1], 28, .95); C, A = cell(); put(C, A, c, a, 256, 256 + a.shape[0] / 2); L.append((C, A))
n, lab, ss, cen = cv2.connectedComponentsWithStats((lv[1] > .5).astype(np.uint8)); C, A = cell(); big = [i for i in range(1, n) if ss[i][4] > 2500]
for j in range(24):
	i = big[j % len(big)]; x, y, w, h, s = ss[i]
	c, a = lv[0][y:y + h, x:x + w], (lv[1] * (lab == i))[y:y + h, x:x + w]; c, a = rot(dry(c, [(.44, .27, .12), (.36, .22, .12), (.52, .36, .17), (.30, .19, .12)][R.integers(4)], .85) * R.uniform(.7, 1.1), a, R.uniform(0, 360), R.uniform(.34, .55)); q = R.uniform(0, 2 * np.pi); d = 190 * np.sqrt(R.random()); put(C, A, c, a, 256 + d * np.cos(q), 256 + d * np.sin(q) + a.shape[0] / 2)
L.append((C, A)); C, A = cell()
for j in range(420):      # needles, in pairs as they fall
	q = R.uniform(0, 2 * np.pi); d = 215 * np.sqrt(R.random()); x, y = 256 + d * np.cos(q), 256 + d * np.sin(q); t = R.uniform(0, np.pi); l = R.uniform(26, 58); b = np.float32([(.17, .30, .44), (.13, .22, .35), (.10, .17, .27), (.22, .37, .50)][R.integers(4)]) * R.uniform(.7, 1.1)
	for s in (-.07, .07): p = np.int32(np.array([[x, y], [x + l * np.cos(t + s) * .5, y + l * np.sin(t + s) * .5], [x + l * np.cos(t + s * 1.6), y + l * np.sin(t + s * 1.6)]]) * 16); cv2.polylines(C, [p], False, [float(v) for v in b], 2, cv2.LINE_AA, 4); cv2.polylines(A, [p], False, 1.0, 2, cv2.LINE_AA, 4)
c, a = rot(st[0] * .5, st[1], 110, .42); put(C, A, c, a, 300, 256 + a.shape[0] / 2); L.append((C, A))
bk = srgb(pick('pine_bark', 'albedo')); C, A = cell()
for j in range(46): q = R.uniform(0, 2 * np.pi); d = 200 * np.sqrt(R.random()); x, y = 256 + d * np.cos(q), 256 + d * np.sin(q); s = R.uniform(7, 24); t = np.sort(R.uniform(0, 2 * np.pi, 7)); p = np.int32(np.stack([x + np.cos(t) * s * R.uniform(.6, 1, 7), y + np.sin(t) * s * .7 * R.uniform(.6, 1, 7)], 1)); m = np.zeros((H, H), np.uint8); cv2.fillPoly(m, [p], 255, cv2.LINE_AA); f = m.astype(np.float32) / 255; C[:] = C * (1 - f[..., None]) + np.roll(bk, (j * 37, j * 91), (0, 1)) * R.uniform(.9, 1.5) * f[..., None]; A[:] = np.maximum(A, f)
L.append((C, A)); sheet(L, 4, 'litter.png')
