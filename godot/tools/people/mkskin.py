#!/usr/bin/env python3
"""Build 105: the faces' skin, painted from the head itself (mkheads.py's ref.npz), one set for everyone; each person's
own tone, brows, stubble, age and lips are the shader's (scripts/skin.gd).
  mkskin.py REF.npz OUT
face_m.png   R blood (cheeks, nose, ears, lids)  G brow hairs  B beard's shadow  A lips
face_n.png   RG the skin's grain (pores, fine lines)  BA age's lines (forehead, crow's feet, nose to mouth)
"""
import sys, numpy as np, cv2
from scipy.spatial import cKDTree
z = np.load(sys.argv[1]); OUT = sys.argv[2]; S = 1024
P, uv, T, tp = z['p'], z['uv'], z['tris'], z['tpart']
T = T[tp == 0]
# where on the head each pixel is
pos = np.zeros((S, S, 3), np.float32); hit = np.zeros((S, S), bool); att = {k: np.zeros((S, S), np.float32) for k in ('lips', 'nose', 'cheek', 'ear', 'lid')}
for t in T:
	a = uv[t] * S - 0.5
	x0, y0 = np.floor(a.min(0)).astype(int) - 1; x1, y1 = np.ceil(a.max(0)).astype(int) + 2
	x0, y0 = max(x0, 0), max(y0, 0); x1, y1 = min(x1, S), min(y1, S)
	if x1 <= x0 or y1 <= y0 or (x1 - x0) > 300: continue
	X, Y = np.meshgrid(np.arange(x0, x1), np.arange(y0, y1)); d = (a[1, 1] - a[2, 1]) * (a[0, 0] - a[2, 0]) + (a[2, 0] - a[1, 0]) * (a[0, 1] - a[2, 1])
	if abs(d) < 1e-9: continue
	b0 = ((a[1, 1] - a[2, 1]) * (X - a[2, 0]) + (a[2, 0] - a[1, 0]) * (Y - a[2, 1])) / d; b1 = ((a[2, 1] - a[0, 1]) * (X - a[2, 0]) + (a[0, 0] - a[2, 0]) * (Y - a[2, 1])) / d; b2 = 1 - b0 - b1
	m = (b0 > -0.02) & (b1 > -0.02) & (b2 > -0.02)
	B = np.stack([b0, b1, b2], -1)[m]; Yi, Xi = Y[m], X[m]
	pos[Yi, Xi] = B @ P[t]; hit[Yi, Xi] = True
	for k in att: att[k][Yi, Xi] = B @ z[k][t]
x, y, zz = pos[..., 0], pos[..., 1], pos[..., 2]; ax = np.abs(x)      # metres from between the eyes
ss = lambda a, b, v: (lambda t: t * t * (3 - 2 * t))(np.clip((v - a) / (b - a), 0, 1))
R = np.random.default_rng(12)
def noise(p, f, seed):
	"""smooth noise in the head's own space"""
	g = np.random.default_rng(seed).random((64, 64, 64)).astype(np.float32); q = p * f; i = np.floor(q).astype(int); t = q - i; t = t * t * (3 - 2 * t); o = 0
	for dx in (0, 1):
		for dy in (0, 1):
			for dz in (0, 1):
				o = o + g[(i[..., 0] + dx) % 64, (i[..., 1] + dy) % 64, (i[..., 2] + dz) % 64] * (t[..., 0] if dx else 1 - t[..., 0]) * (t[..., 1] if dy else 1 - t[..., 1]) * (t[..., 2] if dz else 1 - t[..., 2])
	return o
def nz(k): v = att[k]; return np.clip(v / max(1e-9, np.percentile(v[v > 1e-6], 90)), 0, 1) if (v > 1e-6).any() else v
lipv = z['lips']; lp = P[(lipv > np.percentile(lipv[lipv > 1e-6], 35)) & (P[:, 2] > 0.0)]
mouth = np.array([0, np.median(lp[:, 1]), lp[:, 2].max()]); print('mouth', mouth, 'lip points', len(lp), 'width', lp[:, 0].max())
nosep = P[np.argmax(P[:, 2] * (np.abs(P[:, 0]) < 0.01) * (P[:, 1] > mouth[1] + 0.012) * (P[:, 1] < -0.01))]; print('nose', nosep)
mw = 0.026
# the lips: an ellipse round the mouth's line with a bow, where the lips' own points are
u = x / mw; upy = 0.0085 * np.sqrt(np.clip(1 - u * u, 0, 1)) * (1 - 0.22 * np.exp(-(x / 0.0035) ** 2)); loy = 0.0105 * np.sqrt(np.clip(1 - u * u, 0, 1))
dy = y - mouth[1]; lips = np.where(dy > 0, 1 - ss(0.75, 1.1, dy / np.maximum(upy, 1e-4)), 1 - ss(0.75, 1.1, -dy / np.maximum(loy, 1e-4))) * (np.abs(u) < 1.02) * (zz > mouth[2] - 0.035)
lips = np.maximum(lips * (nz('lips') > 0.02), nz('lips') ** 1.5 * (np.abs(dy) < 0.016) * (zz > mouth[2] - 0.03)) * ss(0.0, 0.25, nz('lips') + 0.15)
# blood near the skin: cheeks, the nose, ears, lids, the chin a little, in blotches
n1 = noise(pos, 60, 1) * 0.6 + noise(pos, 170, 2) * 0.4
ck = np.exp(-(((ax - 0.043) / 0.02) ** 2 + ((y + 0.045) / 0.017) ** 2)) * ss(-0.03, 0.005, zz)
nb = np.exp(-(((x - nosep[0]) / 0.014) ** 2 + ((y - nosep[1]) / 0.013) ** 2 + ((zz - nosep[2]) / 0.02) ** 2))
lid = np.exp(-(((ax - 0.031) / 0.02) ** 2 + (y / 0.012) ** 2)) * (zz > -0.03)
ch = np.exp(-((x / 0.018) ** 2 + ((y - mouth[1] + 0.03) / 0.013) ** 2)) * (zz > 0)
blood = np.clip(0.25 + 0.5 * (n1 - 0.5) + 0.42 * ck + 0.5 * nb + 0.33 * nz('ear') + 0.3 * lid + 0.2 * ch, 0, 1)
# the beard's shadow: the jaw, the chin, the upper lip, up to the ears; not the lips
bl = ss(-0.028, -0.05, y - 0.35 * np.maximum(0, ax - 0.045)) * ss(-0.145, -0.12, y) * ss(-0.045, -0.02, zz)
bl *= 1 - np.exp(-(((ax - 0.04) / 0.018) ** 2 + ((y + 0.043) / 0.02) ** 2)) * 0.95
bl *= 1 - np.exp(-(((x) / 0.02) ** 2 + ((y - nosep[1]) / 0.012) ** 2)); bl *= 1 - np.clip(lips * 1.5, 0, 1)
m = hit & (zz > -0.08); pts = pos[m]; tree = cKDTree(pts); iy, ix = np.nonzero(m)
def near(p): d, i = tree.query(p); return iy[i], ix[i], d
# hairs of the beard, each a dark point
want = np.nonzero((bl[iy, ix] > 0.05))[0]; area_p = np.ones(len(want)); c = R.choice(want, 26000)
dots = np.zeros((S, S), np.float32); keep = R.random(len(c)) < bl[iy[c], ix[c]]; np.add.at(dots, (iy[c][keep], ix[c][keep]), 1.0); dots = np.clip(cv2.GaussianBlur(dots, (0, 0), 0.7) * 2.2, 0, 1)
stub = np.clip(bl * 0.45 + dots * 0.75 * (bl > 0.03), 0, 1)
# brows: some hundreds of hairs, each laid from its root outward and up, longer in the middle
brow = np.zeros((S * 2, S * 2), np.uint8)
for side in (-1, 1):
	for k in range(430):
		t = R.random() ** 0.85; w = (0.0042 - 0.0026 * t) * R.normal(0, 0.62)
		px = 0.0115 + 0.041 * t; py = 0.0185 + 0.0085 * np.sin(min(t, 1) * 2.35) - 0.0045 * t + w
		ang = np.radians(72 - 78 * t + R.normal(0, 10)); L = (0.0052 + 0.0025 * np.sin(np.pi * t)) * R.uniform(0.7, 1.15); pr = None
		for j in range(6):
			f = j / 5; q = np.array([side * (px + np.cos(ang - 0.4 * f) * L * f), py + np.sin(ang - 0.4 * f) * L * f, 0.0])
			# where that is on the face: in front
			ii = tree.query_ball_point([q[0], q[1], 0.012], 0.03); 
			if not ii: break
			ii = np.array(ii); d = np.hypot(pts[ii][:, 0] - q[0], pts[ii][:, 1] - q[1]); jj = ii[np.argmin(d - pts[ii][:, 2] * 0.02)]
			c2 = (int(ix[jj] * 2 * 4), int(iy[jj] * 2 * 4))
			if pr is not None and abs(pr[0] - c2[0]) + abs(pr[1] - c2[1]) < 200: cv2.line(brow, pr, c2, int(255 * (1 - 0.5 * f)), 1 if f > 0.5 else 2, cv2.LINE_AA, 2)
			pr = c2
brow = cv2.resize(brow, (S, S), interpolation=cv2.INTER_AREA).astype(np.float32) / 255; brow = np.clip(brow * 0.85 + cv2.GaussianBlur(brow, (0, 0), 3) * 0.2, 0, 1)
# the grain: pores set apart from one another, deepest on the nose and cheeks; the skin's fine criss-cross
samp = pts[R.choice(len(pts), 90000)]; tr2 = cKDTree(samp); d, _ = tr2.query(pos[hit], k=2)
pore = np.zeros((S, S), np.float32); pore[hit] = np.clip(1 - d[:, 0] / 0.00055, 0, 1) ** 1.5
deep = 0.35 + 0.65 * np.clip(ck + nb + ch * 0.7 + 0.35 * ss(0.03, 0.05, y) * (zz > 0), 0, 1)
fine = noise(pos, 900, 5) * 0.6 + noise(pos * np.array([1, .4, 1]), 1400, 6) * 0.4
liplines = np.sin(x * 5200 + noise(pos, 500, 8) * 5) * lips
h1 = -pore * deep * (1 - lips) * 1.0 + (fine - 0.5) * 0.7 * (1 - lips * 0.5) + liplines * 0.35 - np.clip(brow, 0, 1) * 0.2 + dots * 0.35
# age: lines across the forehead, between the brows, crow's feet, from the nose to the mouth's corners, under the eyes
w1 = noise(pos, 45, 9) - 0.5
h2 = np.zeros((S, S), np.float32)
for i, yy in enumerate((0.040, 0.0485, 0.057, 0.066)): h2 -= np.exp(-((y - yy - w1 * 0.006 - 0.10 * x * x / 0.05) / 0.0011) ** 2) * ss(0.045, 0.03, ax) * (zz > 0) * (1 - 0.15 * i) * (0.6 + noise(pos, 80, 10) * 0.8)
for s in (-1, 1):
	h2 -= np.exp(-((x - s * (0.0065 + (y - 0.02) * 0.12) - w1 * 0.002) / 0.0010) ** 2) * ss(0.006, 0.014, y) * ss(0.036, 0.026, y) * (zz > 0) * 0.8
	cx, cy = s * 0.047, 0.0015; an = np.arctan2(y - cy, (x - cx) * s); rr = np.hypot(x - cx, y - cy)
	for a0 in (-0.75, -0.35, 0.05, 0.42, 0.8): h2 -= np.exp(-((an - a0 - w1 * 0.25) * rr / 0.0007) ** 2) * ss(0.003, 0.007, rr) * ss(0.026, 0.012, rr) * (np.abs(an) < 1.3) * 0.75
	# nose to mouth: a curve from the nostril's wing down and out
	tt = np.clip((nosep[1] + 0.004 - y) / 0.036, 0, 1.15); lx = 0.0175 + 0.0135 * tt ** 0.8; h2 -= np.exp(-((ax - lx) / 0.0019) ** 2) * ss(0.0, 0.12, tt) * ss(1.15, 0.85, tt) * (zz > 0) * 0.5
	h2 -= np.exp(-((y + 0.0165 + (ax - 0.03) ** 2 * -9.0 - w1 * 0.002) / 0.0011) ** 2) * ss(0.012, 0.018, ax) * ss(0.046, 0.038, ax) * (zz > 0) * 0.55
def slope(h, k):
	"""how the skin leans, as a picture in uv: what the shader adds to the normal along uv's own axes"""
	h = np.where(hit, h, cv2.GaussianBlur(h, (0, 0), 2)); gx = cv2.Sobel(h, cv2.CV_32F, 1, 0, ksize=3) / 8; gy = cv2.Sobel(h, cv2.CV_32F, 0, 1, ksize=3) / 8
	return np.clip(0.5 - gx * k, 0, 1), np.clip(0.5 - gy * k, 0, 1)
def bleed(im):
	k = cv2.dilate(im, np.ones((5, 5))); return np.where(hit, im, k)
a, b = slope(h1.astype(np.float32), 1.6); c_, d_ = slope(cv2.GaussianBlur(h2, (0, 0), 0.8), 2.6)
M = [bleed(q.astype(np.float32)) for q in (stub, brow, blood, lips)]     # opencv writes B G R A
cv2.imwrite(f'{OUT}/face_m.png', (np.clip(np.stack(M, -1), 0, 1) * 255).astype(np.uint8))
cv2.imwrite(f'{OUT}/face_n.png', (np.stack([c_, b, a, d_], -1) * 255).astype(np.uint8))
print('hit %.2f' % hit.mean())
