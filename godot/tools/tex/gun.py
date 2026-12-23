# The guns' surfaces (scripts/gun.gdshader): python3 tools/tex/gun.py SCANS OUT   (SCANS: Wood094, Metal055A, Metal063, ambientCG, CC0)
#   gun_d.png  R wood's figure  G scratches  B steel's grain and pits  A smears and wear
#   gun_n.png  RG the wood's slope  BA the steel's
import sys, numpy as np, cv2
S, OUT = sys.argv[1], sys.argv[2]; N = 1024
def lum(f):
	im = cv2.imread(f'{S}/{f}.jpg').astype(np.float32); im = cv2.resize(im, (N, N), interpolation=cv2.INTER_AREA)
	return im @ np.float32([.11, .59, .3]) / 255
def tile(a):      # the edges blended round so it repeats
	b = 96; w = np.linspace(0, 1, b, dtype=np.float32); c = a.copy()
	c[:, :b] = a[:, :b] * w + a[:, -b:] * (1 - w) if False else a[:, :b] * w + np.roll(a, b, 1)[:, :b] * (1 - w)
	d = c.copy(); d[:b] = c[:b] * w[:, None] + np.roll(c, b, 0)[:b] * (1 - w[:, None]); return d
def flat(a, s, k):
	d = a - cv2.GaussianBlur(a, (0, 0), s, borderType=cv2.BORDER_WRAP if False else cv2.BORDER_REFLECT); return np.clip(.5 + d * k / max(d.std(), 1e-4) * .16, 0, 1)
wood = tile(flat(lum('Wood094'), 90, 1.15)); grain = tile(flat(lum('Metal063'), 40, 1.1)); smear = tile(flat(lum('Metal055A'), 200, 1.2))
r = np.random.default_rng(5); sc = np.zeros((N, N), np.uint8)
for i in range(1500):      # most run along the gun, short and shallow; a few long and deep; a few any way at all
	a = r.normal(0, .16) if r.random() < .75 else r.uniform(0, np.pi); L = r.exponential(46) + 6; x, y = r.uniform(0, N, 2); b = int(r.choice([50, 80, 120, 200], p=[.45, .3, .18, .07]))
	bend = r.normal(0, .0025); p = [(x, y)]
	for k in range(8): x += np.cos(a) * L / 8; y += np.sin(a) * L / 8; a += bend * L / 8; p.append((x, y))
	for ox in (-N, 0, N):
		for oy in (-N, 0, N):
			q = np.int32((np.array(p) + [ox, oy]) * 16)
			if (q.max(0) > 0).all() and (q.min(0) < N * 16).all(): t = np.zeros_like(sc); cv2.polylines(t, [q], False, b, 1, cv2.LINE_AA, 4); sc = np.maximum(sc, t)
d = np.dstack([grain * 255, sc, wood * 255, smear * 255]).astype(np.uint8)      # (cv2 writes B G R A)
cv2.imwrite(f'{OUT}/gun_d.png', d)
def slope(h, k): gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * k; gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * k; return np.clip(.5 - gx, 0, 1), np.clip(.5 - gy, 0, 1)
wx, wy = slope(cv2.GaussianBlur(wood, (0, 0), .8), 1.1); mx, my = slope(cv2.GaussianBlur(grain, (0, 0), .7) - sc / 255. * .5, 1.0)
cv2.imwrite(f'{OUT}/gun_n.png', (np.dstack([mx, wy, wx, my]) * 255).astype(np.uint8))
