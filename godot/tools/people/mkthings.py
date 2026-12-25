#!/usr/bin/env python3
"""Build 111: the rad scorpion, the vulture, the sentry drone and the scavengers' drone, built and painted here from nothing.
  mkthings.py OUT [name ...]    -> NAME.bin/.json for tools/people/things_to_res.gd, feather.png
"""
import sys, os, json
import numpy as np, trimesh, cv2
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); _a = sys.argv; sys.argv = [_a[0], '', '']
from mkbeasts import noise, fbm, ss, ridge, bump, normals, occl
sys.argv = _a; OUT = _a[1]; ONLY = _a[2:]
def rot(x=0, y=0, z=0): cx, sx, cy, sy, cz, sz = np.cos(x), np.sin(x), np.cos(y), np.sin(y), np.cos(z), np.sin(z); return np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]) @ np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]]) @ np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])

class Part:          # what's painted on it goes with it: colour, bare (1) or not, rough, glow
	def __init__(s, pivot=(0, 0, 0)): s.pv = np.array(pivot, float); s.V, s.F, s.C, s.N, s.R, s.G, s.k = [], [], [], [], [], [], 0; s.cards = []
	def add(s, v, f, col, rough=.5, glow=0., n=None, flat=False):
		v = np.asarray(v, float); f = np.asarray(f, int)
		if flat: v = v[f].reshape(-1, 3); f = np.arange(len(v)).reshape(-1, 3); n = None
		n = normals(v, f) if n is None else n; c = np.broadcast_to(np.array(col(v, n) if callable(col) else col, float), v.shape); s.V.append(v); s.F.append(f + s.k); s.k += len(v); s.C.append(c); s.N.append(n); s.R.append(np.broadcast_to(np.asarray(rough, float), (len(v),))); s.G.append(np.broadcast_to(np.asarray(glow, float), (len(v),))); return s

def sweep(path, a, b, up=(0, 1, 0), e=2.0, seg=18, cap=True, prof=None):
	"""a skin round a line: half-width a and half-height b at each point, e how square; prof(angle, i) bends the outline"""
	P = np.array(path, float); n = len(P); a = np.broadcast_to(a, (n,)); b = np.broadcast_to(b, (n,)); T = np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True); up = np.array(up, float); v = []; th = np.arange(seg) / seg * 2 * np.pi; c, s = np.cos(th), np.sin(th); r = (np.abs(c) ** e + np.abs(s) ** e) ** (-1 / e)
	for i in range(n):
		x = np.cross(up, T[i]); x /= np.linalg.norm(x); y = np.cross(T[i], x); k = r * (prof(th, i / (n - 1)) if prof else 1); v.append(P[i] + np.outer(c * k * a[i], x) + np.outer(s * k * b[i], y))
	v = np.concatenate(v); I = np.arange(n - 1)[:, None] * seg; j = np.arange(seg); q = (j + 1) % seg; f = np.concatenate([np.stack([I + j, I + q, I + seg + q], -1).reshape(-1, 3), np.stack([I + j, I + seg + q, I + seg + j], -1).reshape(-1, 3)])
	if cap: v = np.concatenate([v, P[:1], P[-1:]]); m = n * seg; f = np.concatenate([f, np.stack([np.full(seg, m), q, j], -1), np.stack([np.full(seg, m + 1), m - seg + j, m - seg + q], -1)])
	return v, f
def line(*p, n=12):          # a smooth line through these points
	p = np.array(p, float); t = np.linspace(0, len(p) - 1, n); q = np.concatenate([[2 * p[0] - p[1]], p, [2 * p[-1] - p[-2]]]); i = np.minimum(t.astype(int), len(p) - 2); u = (t - i)[:, None]; a, b, c, d = q[i], q[i + 1], q[i + 2], q[i + 3]; return .5 * (2 * b + (c - a) * u + (2 * a - 5 * b + 4 * c - d) * u ** 2 + (3 * b - a - 3 * c + d) * u ** 3)
def lathe(prof, seg=24, M=np.eye(3), o=(0, 0, 0)):          # prof: (radius, height) up the y axis
	pr = np.array(prof, float); n = len(pr); th = np.arange(seg) / seg * 2 * np.pi; v = np.stack([np.outer(pr[:, 0], np.sin(th)), np.repeat(pr[:, 1:], seg, 1), np.outer(pr[:, 0], np.cos(th))], -1).reshape(-1, 3); I = np.arange(n - 1)[:, None] * seg; j = np.arange(seg); q = (j + 1) % seg
	f = np.concatenate([np.stack([I + j, I + q, I + seg + q], -1).reshape(-1, 3), np.stack([I + j, I + seg + q, I + seg + j], -1).reshape(-1, 3)]); return v @ M.T + np.array(o, float), f
def cbox(sz, ch, M=np.eye(3), o=(0, 0, 0), taper=(1, 1)):          # a box with its edges taken off; taper: the front face's size to the back's
	h = np.array(sz, float) / 2; p = []
	for sx in (-1, 1):
		for sy in (-1, 1):
			for sz_ in (-1, 1): p += [[sx * (h[0] - ch), sy * (h[1] - ch), sz_ * h[2]], [sx * (h[0] - ch), sy * h[1], sz_ * (h[2] - ch)], [sx * h[0], sy * (h[1] - ch), sz_ * (h[2] - ch)]]
	p = np.array(p); k = ((p[:, 2] / h[2]) + 1) / 2; p[:, 0] *= 1 + (taper[0] - 1) * k; p[:, 1] *= 1 + (taper[1] - 1) * k; m = trimesh.Trimesh(p).convex_hull; return m.vertices @ M.T + np.array(o, float), m.faces
def subdiv(v, f, L):
	v, f = trimesh.remesh.subdivide_to_size(v, f, L); return v, f

# -------------------------------------------------------------------------------------------------------------- scorpion
def scorpion():
	P = {}; base, dark, pale = np.array([.115, .068, .03]), np.array([.03, .019, .012]), np.array([.24, .165, .08])
	def chit(o=np.zeros(3), lift=0.):
		def c(v, n):
			q = v + o; m = fbm(q, 9, 4, 5); r = base + (dark - base) * ss(.42, .66, m)[:, None]; r = r + (pale - r) * (ss(.0, -.7, n[:, 1]) * .6 + lift)[:, None]; r = r + (np.array([.17, .125, .08]) - r) * (ss(.5, .72, fbm(q, 24, 3, 9)) * .35 * ss(-.2, .8, n[:, 1]))[:, None]; return r
		return c
	def rough_(v, f, o, amt=.008, f0=22): n = normals(v, f); g = ss(.55, .8, noise(v + o, 46, 3)); return v + n * ((fbm(v + o, f0, 3, 2) - .5) * amt * 1.6 + g * amt * .55)[:, None]
	def shell(p, path, a, b, o, e=2.3, seg=22, keel=0, **k):
		pr = (lambda th, t: 1 + keel * sum(np.exp(-((np.angle(np.exp(1j * (th - w)))) / .09) ** 2) for w in (np.pi / 2, np.pi / 2 + .62, np.pi / 2 - .62, .35, np.pi - .35))) if keel else None
		v, f = sweep(path, a, b, e=e, seg=seg, prof=pr); v = rough_(v, f, o); p.add(v, f, chit(o, k.get('lift', 0)), k.get('rough', .34), k.get('glow', 0))
	H = .56; B = Part()
	z = np.linspace(-.12, .46, 12); shell(B, np.stack([0 * z, H + .02 + .03 * np.sin((z + .12) * 5), z], 1), np.interp(z, [-.12, .1, .36, .46], [.27, .285, .2, .13]), np.interp(z, [-.12, .15, .4, .46], [.13, .15, .1, .055]), np.zeros(3), 2.4, 30, .035)
	W_ = [.29, .325, .345, .35, .33, .29, .235]
	for i, w in enumerate(W_):          # the plates down its back, each over the next
		z0 = -.05 - i * .118; t = np.linspace(0, 1, 8); zz = z0 - t * .16; lip = np.interp(t, [0, .5, .82, .93, 1], [.86, .97, 1.07, 1.07, .84]); y = H + .035 + .035 * np.sin(np.pi * (i + 1) / 8); shell(B, np.stack([0 * t, np.full(8, y), zz], 1), w * lip, .165 * (1 - .05 * i) * lip, np.array([0, 0, i * .7]), 2.5, 30, .03)
	z = np.linspace(.3, -.85, 12); shell(B, np.stack([0 * z, np.full(12, H - .07), z], 1), np.interp(z, [-.85, -.4, .3], [.16, .28, .17]), .1, np.array([3., 0, 0]), 2.6, 20, 0, lift=.55, rough=.5)
	R = np.random.default_rng(7)
	for i in range(26):          # sores between the plates
		zz = R.uniform(-.8, .1); s = R.choice([-1, 1]); th = R.uniform(.2, 1.2); w = np.interp(-zz, [.0, .4, .8], [.29, .345, .24]); o = np.array([s * np.cos(th) * w * .97, H + .05 + np.sin(th) * .16, zz]); r = R.uniform(.012, .03); v, f = lathe([(1e-3, -r), (r * .8, -r * .5), (r, 0), (r * .7, r * .55), (1e-3, r * .8)], 9, rot(0, 0, 0), o); B.add(v, f, (.2, .22, .06), .2, .5)
	P['body'] = B
	hp = np.array([0, H, .42]); h = Part(hp)
	for s in (-1, 1):
		for (x, y, z0, r) in ((.03, .1, -.02, .022), (.095, .062, .0, .013), (.105, .045, -.03, .012), (.108, .03, -.055, .011)): v, f = lathe([(1e-3, -r), (r * .8, -r * .6), (r, 0), (r * .7, r * .7), (1e-3, r)], 12, np.eye(3), [s * x, y, z0]); h.add(v, f, (.006, .005, .004), .06)
		for k in (0, 1): shell(h, line([s * .045, -.01, .0], [s * (.05 + .012 * k), -.012 - .02 * k, .07], [s * (.038 - .02 * k), -.03 - .02 * k, .13]), np.linspace(.036, .006, 12), np.linspace(.04, .006, 12), np.array([s * 2., k, 0]), 2.2, 12, lift=.3)
		sh, el, wr = np.array([s * .12, -.05, -.03]), np.array([s * .46, .02, .16]), np.array([s * .42, -.02, .52]); t = np.linspace(0, 1, 12); limb = lambda w0, w1: np.interp(t, [0, .12, .5, .88, 1], [w0 * .7, w0, (w0 + w1) * .56, w1, w1 * .7])
		shell(h, line(sh, (sh + el) / 2 + [0, .06, -.02], el), limb(.062, .072), limb(.06, .068), np.array([s, 0, 5.]), 2.6, 16, .05); shell(h, line(el, (el + wr) / 2 + [s * .05, .04, 0], wr), limb(.082, .085), limb(.075, .08), np.array([s, 0, 9.]), 2.6, 16, .05)
		# the hand, swollen, and its two fingers with their teeth
		c1 = wr + np.array([-s * .02, -.005, .36]); shell(h, line(wr, wr + [s * .03, .02, .1], wr + [s * .02, .015, .24], c1, n=14), np.interp(np.linspace(0, 1, 14), [0, .2, .55, 1], [.06, .125, .14, .055]), np.interp(np.linspace(0, 1, 14), [0, .2, .55, 1], [.055, .1, .11, .05]), np.array([s, 2., 9.]), 2.3, 20, .055)
		for k, (o0, bend, L, w) in enumerate((([s * .05, .0, .3], .1, .36, .05), ([-s * .075, -.01, .27], -.09, .33, .042))):
			o = wr + o0; pth = line(o, o + [s * bend * .9, .02, L * .4], o + [s * bend * .7, .01, L * .75], o + [-s * bend * .25, -.01, L], n=14); shell(h, pth, np.linspace(w, .006, 14), np.linspace(w, .006, 14), np.array([s, k, 13.]), 2.1, 12, .04, lift=.12)
			for i in range(3, 12): v, f = lathe([(.011, 0), (.007, .012), (1e-3, .024)], 6, rot(0, 0, s * (1 if k == 0 else -1) * np.pi / 2), pth[i] + [-s * np.sign(bend) * np.linspace(w, .006, 14)[i] * .85, 0, 0]); h.add(v, f, pale * 1.3, .4)
	P['head'] = h; zs = [.3, .12, -.07, -.28]
	for i, z0 in enumerate(zs):
		for s in (-1, 1):
			pv = np.array([s * .22, H - .06, z0]); l = Part(pv); sp = (1.5 - i) * .42; out = np.array([s, 0, sp]); out /= np.linalg.norm(out); a, b, c, d, e = [0, 0, 0], out * .16 + [0, .05, 0], out * .46 + [0, .3, 0], out * .78 + [0, -.12, 0], out * .92 + [0, -(H - .06) + .012, 0]; o = np.array([i * 2., s, 0]); t = np.linspace(0, 1, 9)
			for (u, w, r0, r1) in ((a, b, .05, .052), (b, c, .056, .042), (c, d, .044, .028), (d, e, .026, .009)): u, w = np.array(u, float), np.array(w, float); shell(l, line(u, (u + w) / 2 + [0, .02, 0], w, n=9), np.interp(t, [0, .12, .85, 1], [r0 * .7, r0, r1 * 1.1, r1 * .7]) * .8, np.interp(t, [0, .12, .85, 1], [r0 * .7, r0, r1 * 1.1, r1 * .7]) * 1.25, o, 2.4, 10)
			for j in range(7): q = np.array(c) + (np.array(d) - np.array(c)) * (.15 + j * .12); dr = -out * .4 + np.array([0, .3, 0]) + R.normal(0, .3, 3); dr /= np.linalg.norm(dr); v, f = sweep(line(q, q + dr * .03, q + dr * .07, n=4), [.004, .003, .002, .0006], [.004, .003, .002, .0006], up=(.3, .2, .9), seg=4); l.add(v, f, dark, .6)
			P[f'leg{i}{"L" if s < 0 else "R"}'] = l
	for i in range(6):
		tl = Part((0, 0, 0)); t = np.linspace(0, 1, 11); L = .255; r = .098 - i * .007
		if i < 5: shell(tl, np.stack([0 * t, 0 * t, t * L * 1.08 - .01], 1), r * np.interp(t, [0, .1, .5, .85, 1], [.62, .92, 1, 1.04, .7]), r * .92 * np.interp(t, [0, .1, .5, .85, 1], [.62, .92, 1, 1.04, .7]), np.array([0, i * 3., 4.]), 2.6, 18, .075)
		else:
			shell(tl, line([0, 0, 0], [0, 0, .08], [0, -.01, .2], [0, -.02, .3], n=14), np.interp(np.linspace(0, 1, 14), [0, .2, .55, 1], [.04, .085, .1, .035]), np.interp(np.linspace(0, 1, 14), [0, .2, .55, 1], [.04, .085, .11, .035]), np.array([0, 20., 4.]), 2.1, 18, .02, lift=.35, glow=.0); B2 = line([0, -.02, .28], [0, -.03, .37], [0, -.1, .45], [0, -.2, .47], n=12); v, f = sweep(B2, np.linspace(.036, .002, 12), np.linspace(.036, .002, 12), seg=12); tl.add(v, f, dark, .16)
			for k in range(9): th = k / 9 * 2 * np.pi; o = np.array([np.cos(th) * .092, np.sin(th) * .1 - .012, .15 + .03 * np.sin(k * 2.)]); r_ = .017; v, f = lathe([(1e-3, -r_), (r_, 0), (1e-3, r_)], 8, np.eye(3), o); tl.add(v, f, (.25, .4, .08), .15, .9)
		P[f'tail{i}'] = tl
	return P

# --------------------------------------------------------------------------------------------------------------- vulture
def card(p, o, d, n, L, w, col, a, curl=.0, steps=4):          # a feather: from o along d, lying in the plane whose normal is n; a which picture
	d = d / np.linalg.norm(d); n = n - d * (n @ d); n /= np.linalg.norm(n); s = np.cross(d, n); t = np.linspace(0, 1, steps + 1); c = o + np.outer(t * L, d) - np.outer(t ** 2 * L * curl, n); v = np.stack([c - s * w / 2, c + s * w / 2], 1).reshape(-1, 3); u = np.stack([np.stack([np.full(steps + 1, a / 3 + .005), 1 - t], 1), np.stack([np.full(steps + 1, (a + 1) / 3 - .005), 1 - t], 1)], 1).reshape(-1, 2); f = np.concatenate([[[2 * i, 2 * i + 1, 2 * i + 3], [2 * i, 2 * i + 3, 2 * i + 2]] for i in range(steps)]); p.cards.append((v, np.tile(n, (len(v), 1)), np.concatenate([np.tile(col, (len(v), 1)), np.repeat(t, 2)[:, None]], 1), u, f))
def vulture():
	P = {}; R = np.random.default_rng(3); fe, fd, ru = np.array([.075, .056, .042]), np.array([.03, .024, .02]), np.array([.3, .25, .19]); B = Part()
	red = lambda v, n: np.array([.32, .07, .045]) * (.45 + 1.0 * fbm(v, 40, 3, 4))[:, None] + np.array([.12, .05, .06]) * ss(.55, .7, fbm(v, 22, 2, 8))[:, None]
	z = np.linspace(-.36, .3, 14); by = .02 * np.sin(z * 5); ra = np.interp(z, [-.36, -.2, .05, .22, .3], [.03, .1, .15, .12, .07]); v, f = sweep(np.stack([0 * z, by, z], 1), ra, ra * .92, seg=18); B.add(v, f, fd, .9)
	neck = line([0, .02, .27], [0, .0, .4], [0, .07, .47], [0, .15, .53], n=16); w = np.interp(np.linspace(0, 1, 16), [0, .3, 1], [.06, .042, .036]); v, f = sweep(neck, w, w, up=(.0, .3, .9) if 0 else (1, 0, 0), seg=16); n_ = normals(v, f); v = v + n_ * ((ridge(noise(v * [1, 3, 3], 30, 2)) - .5) * .009)[:, None]; B.add(v, f, red, .5)
	v, f = sweep(line([0, .145, .5], [0, .17, .55], [0, .165, .61], [0, .15, .65], n=14), np.interp(np.linspace(0, 1, 14), [0, .35, .7, 1], [.03, .047, .036, .022]), np.interp(np.linspace(0, 1, 14), [0, .35, .7, 1], [.034, .05, .04, .027]), seg=16); n_ = normals(v, f); v = v + n_ * ((ridge(noise(v, 60, 2)) - .5) * .006)[:, None]; B.add(v, f, red, .5)
	bk = lambda v, n: np.array([.36, .29, .17]) * (1 - .8 * ss(.69, .755, v[:, 2]))[:, None] + .01
	v, f = sweep(line([0, .158, .635], [0, .158, .69], [0, .14, .745], [0, .095, .755], n=14), np.interp(np.linspace(0, 1, 14), [0, .5, 1], [.021, .016, .001]), np.interp(np.linspace(0, 1, 14), [0, .5, 1], [.02, .019, .002]), up=(1, 0, 0), seg=12); B.add(v, f, bk, .3); v, f = sweep(line([0, .132, .625], [0, .127, .675], [0, .122, .715], n=8), np.linspace(.017, .003, 8), np.linspace(.009, .003, 8), seg=10); B.add(v, f, bk, .3)
	for s in (-1, 1):
		v, f = lathe([(1e-3, -.011), (.009, -.006), (.011, 0), (.008, .007), (1e-3, .01)], 12, np.eye(3), [s * .038, .182, .575]); B.add(v, f, (.5, .24, .03), .08, .25); v, f = lathe([(1e-3, -.006), (.006, 0), (1e-3, .006)], 8, np.eye(3), [s * .0465, .183, .578]); B.add(v, f, (.002, .002, .002), .05)
		v, f = sweep(line([s * .06, -.08, -.08], [s * .065, -.13, -.13], [s * .06, -.12, -.27], n=10), np.linspace(.035, .012, 10), np.linspace(.035, .012, 10), seg=10); B.add(v, f, (.2, .15, .1), .7)
		for k in range(4): a = (k - 1.2) * .5; o = np.array([s * .06, -.12, -.27]); v, f = sweep(line(o, o + [np.sin(a) * .03, -.012, -.04 * np.cos(a)], o + [np.sin(a) * .045, -.045, -.055 * np.cos(a)], n=7), np.linspace(.008, .0012, 7), np.linspace(.008, .0012, 7), up=(.3, .9, .1), seg=6); B.add(v, f, (.05, .04, .035), .4)
	# plumage: shingled back over the body, the pale ruff round the neck, the tail
	for i in range(330):
		zz = R.uniform(-.32, .27); th = R.uniform(0, 2 * np.pi); r = np.interp(zz, [-.36, -.2, .05, .22, .3], [.03, .1, .15, .12, .07]); n = np.array([np.cos(th), np.sin(th) * .92, 0.]); o = np.array([0, .02 * np.sin(zz * 5), zz]) + n * r * .96; c = fe + (fd - fe) * R.random(); c = c + (ru * .5 - c) * ss(.1, -.9, n[1]) * .5; card(B, o, np.array([0, 0, -1.]) + n * .16 + R.normal(0, .1, 3), n, R.uniform(.09, .15), .06, c, 1, .12, 2)
	for i in range(120): th = R.uniform(0, 2 * np.pi); n = np.array([np.cos(th), np.sin(th), .25]); o = np.array([0, .01, R.uniform(.24, .33)]) + n * np.array([.062, .058, 0]); card(B, o, n * .8 + np.array([0, 0, R.uniform(-.8, .5)]), np.array([0, 0, 1.]) + n * .4, R.uniform(.06, .11), .06, ru * R.uniform(.7, 1.25), 2, .25, 2)
	for i in range(11): a = (i - 5) * .105; card(B, np.array([(i - 5) * .012, .0 + abs(i - 5) * .002, -.3]), np.array([np.sin(a), -.02, -np.cos(a)]), np.array([0, 1., 0]), .33 - abs(i - 5) * .008, .075, fe * R.uniform(.6, 1), 0, .03)
	P['body'] = B
	for s in (-1, 1):
		up = np.array([0, 1., 0]); w = Part((s * .12, .05, .08)); v, f = sweep(line([0, 0, 0], [s * .2, .02, .05], [s * .42, .02, .02], [s * .6, .01, -.03], n=14), np.interp(np.linspace(0, 1, 14), [0, .4, 1], [.05, .042, .028]), np.interp(np.linspace(0, 1, 14), [0, .4, 1], [.032, .026, .018]), up=(0, 1, 0), seg=10); w.add(v, f, fd, .9)
		for row, (cnt, L, ww, z0, y0, col, pic) in enumerate(((13, .4, .085, -.03, .0, fe * .8, 0), (13, .25, .075, .0, .014, fe * 1.2, 1), (12, .16, .065, .03, .022, fe * 1.7, 1), (11, .1, .055, .05, .026, fe * 2.1, 1))):
			for i in range(cnt):
				x = (i + .3 + R.uniform(-.1, .1)) / cnt * .62; zc = np.interp(x, [0, .2, .42, .6], [0, .05, .02, -.03])
				for sg in ((1,) if row == 0 else (1, -1)): card(w, np.array([s * x, y0 * sg, zc + z0 * .6]), np.array([s * (.04 + x * .16), -.02 * sg, -1.]), up * sg, L * R.uniform(.92, 1.05), ww, (col if sg > 0 else col * .75 + ru * .12) * R.uniform(.75, 1.2), pic, .05, 3)
		P['wingL' if s < 0 else 'wingR'] = w; o_ = Part((s * .6, 0, 0)); v, f = sweep(line([0, .01, -.03], [s * .16, .01, -.02], [s * .34, .0, -.07], n=10), np.linspace(.028, .01, 10), np.linspace(.018, .007, 10), seg=8); o_.add(v, f, fd, .9)
		for i in range(6): x = .01 + i * .05; card(o_, np.array([s * x, 0, -.04]), np.array([s * (.16 + i * .06), 0, -1.]), up, .39, .085, fe * R.uniform(.6, .9), 0, .04)
		for i in range(8): a = 1.15 - i * .165; x = .24 + .1 * (1 - i / 7); card(o_, np.array([s * x, .002 * i, -.05 - i * .006]), np.array([s * np.sin(a + .35), .05, -np.cos(a + .35)]), up, .5 - abs(i - 3) * .022, .068, fd * R.uniform(.8, 1.3), 0, -.05)
		for row, (cnt, L, col) in enumerate(((8, .22, fe * 1.15), (8, .13, fe * 1.8))):
			for i in range(cnt):
				for sg in (1, -1): x = (i + .3) / cnt * .34; card(o_, np.array([s * x, (.012 + row * .006) * sg, -.03 + row * .02 - x * .1]), np.array([s * (.2 + x * 1.6), -.02 * sg, -1.]), up * sg, L, .07, (col if sg > 0 else col * .75) * R.uniform(.75, 1.2), 1, .05, 3)
		P['outerL' if s < 0 else 'outerR'] = o_
	return P

# ---------------------------------------------------------------------------------------------------------------- drones
STEEL, BLACK, RUST = np.array([.12, .12, .118]), np.array([.018, .018, .019]), np.array([.15, .052, .02])
def fan(P, k, o, r, col, M=np.eye(3), blades=5, duct=True, cage=True):
	b = P['body']; o = np.array(o, float)
	if duct:
		v, f = lathe([(r * 1.0, -.07), (r * 1.12, -.085), (r * 1.2, -.05), (r * 1.2, .035), (r * 1.13, .07), (r * 1.03, .062), (r * 1.0, .04), (r * 1.0, -.07)], 36, M, o); b.add(v, f, col, .5)
		for a in np.arange(3) * 2 * np.pi / 3 + .4: v, f = cbox((.022, .014, r * 1.0), .004, M @ rot(0, a, 0), o + M @ rot(0, a, 0) @ np.array([0, -.045, r * .5])); b.add(v, f, STEEL, .5, flat=True)
	if cage:
		for q in (.35, .62, .86): v, f = sweep(np.stack([np.cos(np.linspace(0, 2 * np.pi, 33)) * r * q, np.full(33, .062 - .0 * q), np.sin(np.linspace(0, 2 * np.pi, 33)) * r * q], 1) @ M.T + o, .0045, .0045, up=M @ np.array([0, 1., 0]), seg=5, cap=False); b.add(v, f, BLACK * 2, .5)
		for a in np.arange(6) * np.pi / 3: v, f = cbox((.007, .007, r), .002, M @ rot(0, a, 0), o + M @ rot(0, a, 0) @ np.array([0, .062, r * .5])); b.add(v, f, BLACK * 2, .5, flat=True)
	v, f = lathe([(1e-3, -.06), (.036, -.055), (.04, .0), (.03, .03), (1e-3, .038)], 14, M, o); b.add(v, f, STEEL * .7, .45); p = Part(o); 
	for a in np.arange(blades) * 2 * np.pi / blades:
		t = np.linspace(.03, r * .96, 7); tw = np.linspace(.75, .22, 7); ch = np.interp(t / r, [0, .4, 1], [.03, .05, .032]); c_, s_ = np.cos(tw), np.sin(tw); e = np.stack([np.stack([-ch * c_, -ch * s_, t], 1), np.stack([ch * c_, ch * s_, t], 1)], 1).reshape(-1, 3); f = np.concatenate([[[2 * i, 2 * i + 1, 2 * i + 3], [2 * i, 2 * i + 3, 2 * i + 2]] for i in range(6)]); e = e @ rot(0, a, 0).T; p.add(np.concatenate([e, e + [0, .003, 0]]), np.concatenate([f, f[:, ::-1] + len(e)]), BLACK * 1.5, .45)
	p.M = M; P[k] = p
def rivets(b, pts, n, r=.007, col=STEEL):
	n = np.array(n, float); n /= np.linalg.norm(n); a = np.cross(n, [.3, .2, .9]); a /= np.linalg.norm(a); M = np.stack([a, n, np.cross(a, n)], 1)
	for q in pts: v, f = lathe([(r, 0), (r * .85, r * .5), (1e-3, r * .7)], 7, M, q); b.add(v, f, col, .4)
def eye(b, o, r, col, g=1.0, M=None):
	M = rot(np.pi / 2, 0, 0) if M is None else M; v, f = lathe([(r * 1.45, -.05), (r * 1.5, .0), (r * 1.42, .03), (r * 1.15, .035), (r * 1.08, .012), (r * 1.0, .008)], 28, M, o); b.add(v, f, BLACK * 1.6, .35); v, f = lathe([(r * 1.0, .008), (r * .82, .02), (r * .5, .03), (1e-3, .034)], 28, M, o); b.add(v, f, BLACK, .04); v, f = lathe([(r * .55, .028), (r * .42, .034), (r * .2, .037), (1e-3, .038)], 20, M, np.array(o)); b.add(v, f, col, .1, g)
def cable(b, *p, r=.009, col=BLACK): v, f = sweep(line(*p, n=18), r, r, up=(.31, .2, .93), seg=7); b.add(v, f, col, .55)
def gun(b, o, L, col=BLACK * 1.6):
	o = np.array(o, float); v, f = cbox((.075, .095, .3), .012, np.eye(3), o); b.add(v, f, col, .38, flat=True); v, f = lathe([(.02, 0), (.02, L * .55), (.026, L * .56), (.026, L * .62), (.017, L * .63), (.017, L * .9), (.025, L * .91), (.025, L), (.013, L), (.012, L * .9)], 14, rot(np.pi / 2, 0, 0), o + [0, .012, .14]); b.add(v, f, col, .3)
	for i in range(7): v, f = lathe([(.03, 0), (.033, .003), (.033, .009), (.03, .012)], 14, rot(np.pi / 2, 0, 0), o + [0, .012, .17 + i * .022]); b.add(v, f, col * .8, .4)
	v, f = cbox((.09, .13, .12), .01, np.eye(3), o + [.085, -.02, -.02]); b.add(v, f, (.07, .075, .045), .6, flat=True); return o + [0, .012, .14 + L]
def sentry():
	P = {}; b = Part(); P['body'] = b; pnt = np.array([.13, .14, .105]); hi = np.array([.42, .25, .03]); v, f = cbox((.4, .2, .74), .05, np.eye(3), (0, 0, 0), (.7, .8)); b.add(v, f, BLACK * 1.5, .55, flat=True)
	def plate(sz, M, o, col=pnt, ch=.012, tp=(1, 1)): v, f = cbox(sz, ch, M, o, tp); b.add(v, f, col, .52, flat=True)
	plate((.34, .03, .36), rot(-.05), (0, .115, -.16)); plate((.3, .03, .26), rot(.2), (0, .1, .19), tp=(.78, 1)); plate((.05, .16, .5), rot(0, 0, .22), (.215, .02, -.08)); plate((.05, .16, .5), rot(0, 0, -.22), (-.215, .02, -.08)); plate((.3, .05, .24), rot(-.12), (0, -.105, .16)); plate((.28, .15, .05), rot(.35), (0, .0, -.385)); plate((.2, .055, .16), rot(), (0, .145, -.2), pnt * .7)
	for s in (-1, 1):
		plate((.13, .13, .05), rot(0, s * .5, 0), (s * .13, .012, .345)); plate((.2, .045, .12), rot(0, 0, s * .12), (s * .3, .02, -.05), STEEL * .8); plate((.012, .1, .1), rot(0, 0, -s * .22), (s * .246, .02, .1), hi, .004)
		fan(P, 'fan0' if s < 0 else 'fan1', (s * .54, .03, -.05), .19, pnt * .9, rot(0, 0, 0)); rivets(b, [[s * x, .133 - (z + .16) * -.05, z] for x in (.145,) for z in (-.31, -.2, -.09, .0)], (0, 1, 0)); plate((.03, .16, .2), rot(-.35, 0, s * .18), (s * .13, .165, -.33), pnt * .85, .01, (1, .5)); cable(b, [s * .1, -.05, -.3], [s * .24, -.12, -.2], [s * .36, -.05, -.05], r=.011); cable(b, [s * .09, -.08, .2], [s * .16, -.19, .1], [s * .05, -.16, -.02], r=.008)
	eye(b, (0, .012, .385), .058, (.9, .06, .02), 1.0); eye(b, (.1, .075, .33), .018, (.1, .6, .7), .5); P['muzzle'] = Part(gun(b, (0, -.175, .06), .42)); v, f = lathe([(.05, 0), (.055, .03), (.035, .05)], 16, np.eye(3), (0, -.135, .02)); b.add(v, f, STEEL, .4)
	for (x, h) in ((.08, .34), (-.06, .2)): v, f = lathe([(.012, 0), (.012, .03), (.004, .04), (.002, h), (1e-3, h + .002)], 8, rot(-.25), (x, .16, -.26)); b.add(v, f, BLACK, .4)
	v, f = lathe([(1e-3, 0), (.012, .003), (.013, .012), (1e-3, .02)], 10, rot(-.25), (.08, .485, -.344)); b.add(v, f, (.9, .05, .02), .2, .9); return P
def scavdrone():
	P = {}; b = Part(); P['body'] = b; tank = np.array([.26, .07, .03]); yel = np.array([.36, .22, .035]); bl = np.array([.05, .1, .14]); R = np.random.default_rng(9)
	v, f = lathe([(1e-3, -.36), (.09, -.355), (.165, -.32), (.19, -.27), (.19, .0), (.196, .004), (.196, .02), (.19, .024), (.19, .22), (.165, .28), (.09, .31), (1e-3, .315)], 30, rot(np.pi / 2, 0, 0), (0, 0, 0)); b.add(v, f, tank, .5)          # (an old gas bottle, on its side)
	for z in (-.2, .15): v, f = lathe([(.192, -.018), (.203, -.018), (.203, .018), (.192, .018)], 30, rot(np.pi / 2, 0, 0), (0, 0, z)); b.add(v, f, STEEL, .45)
	for (s, z, col, k) in ((-1, .22, yel, 0), (1, .22, bl, 1), (-1, -.24, STEEL * 1.3, 2), (1, -.24, yel * .8, 3)):
		a, c = np.array([s * .13, .13, z * .7]), np.array([s * .46, .17, z * 1.5]); v, f = sweep(np.linspace(a, c, 4), .017, .017, e=6, seg=8); b.add(v, f, col, .5); c2 = c * .55 + a * .45; v, f = sweep(np.linspace([s * .19, -.04, z * .8], c2, 4), .009, .009, seg=7); b.add(v, f, RUST, .8); cable(b, a, (a + c) / 2 + [0, -.05, .02], c + [0, -.02, 0], r=.006, col=(.2, .03, .02) if k % 2 else BLACK); v, f = lathe([(.034, -.04), (.04, -.035), (.04, .03), (.03, .036)], 14, np.eye(3), c); b.add(v, f, BLACK * 1.8, .4); fan(P, f'fan{k}', c + [0, .055, 0], .2, col, blades=3, duct=False, cage=False)
	for (o, M, sz, col) in (((0, .19, .03), rot(.04, .1, .05), (.2, .016, .26), bl), ((-.17, .08, -.04), rot(0, 0, 1.1), (.15, .012, .3), STEEL * 1.2), ((.18, -.03, .05), rot(0, .1, -1.6), (.17, .012, .2), yel)): v, f = cbox(sz, .004, M, o); b.add(v, f, col, .6, flat=True); h = np.array(sz) / 2; rivets(b, [np.array(o) + M @ np.array([i * (h[0] - .015), .008, j * (h[2] - .015)]) for i in (-1, 1) for j in (-1, 0, 1)], M @ np.array([0, 1., 0]), .006, RUST)
	v, f = cbox((.17, .13, .1), .014, rot(.1), (0, .02, .34)); b.add(v, f, BLACK * 2, .5, flat=True); eye(b, (0, .025, .395), .05, (.95, .75, .35), 1.0); v, f = cbox((.13, .1, .17), .01, rot(), (.02, .25, -.1)); b.add(v, f, (.045, .05, .035), .6, flat=True); cable(b, [.05, .3, -.1], [.15, .33, 0], [.12, .16, .15]); cable(b, [-.02, .3, -.14], [-.14, .3, -.2], [-.12, .1, -.28], col=(.02, .05, .11)); P['muzzle'] = Part(gun(b, (-.12, -.2, .1), .3, RUST * .8)); v, f = cbox((.03, .12, .05), .005, np.eye(3), (-.11, -.17, .0)); b.add(v, f, STEEL, .5, flat=True)
	for s in (-1, 1):          # its hands
		o = np.array([s * .1 + .06, -.16, -.12]); e = o + [s * .09, -.17, .08]; w = e + [-s * .03, -.12, .13]
		for q, u in ((o, e), (e, w)): v, f = sweep(np.linspace(q, u, 4), .014, .014, e=5, seg=8, up=(.3, .2, .9)); b.add(v, f, STEEL, .5); v, f = lathe([(1e-3, -.022), (.024, -.018), (.024, .018), (1e-3, .022)], 12, rot(0, 0, np.pi / 2), u); b.add(v, f, RUST, .6)
		for k in range(3): a = k * 2 * np.pi / 3 + s; d = np.array([np.cos(a), 0, np.sin(a)]); v, f = sweep(line(w, w + d * .045 + [0, -.03, 0], w + d * .05 + [0, -.075, 0], w + d * .015 + [0, -.115, 0], n=9), np.linspace(.01, .004, 9), np.linspace(.013, .004, 9), up=(.3, .1, .9), seg=6); b.add(v, f, BLACK * 2.5, .4)
	for i in range(8): a = i / 8 * 2 * np.pi; cable(b, [.0 + .12 * np.cos(a), -.17, -.17 + .1 * np.sin(a)], [.0 + .15 * np.cos(a), -.27, -.18 + .13 * np.sin(a)], [.0 + .02 * np.cos(a), -.38, -.18 + .02 * np.sin(a)], r=.004, col=(.12, .1, .06))
	for i in range(9): o = np.array([R.normal(0, .045), R.uniform(-.34, -.24), -.18 + R.normal(0, .04)]); v, f = cbox(R.uniform(.03, .09, 3), .006, rot(*R.uniform(0, 3, 3)), o); b.add(v, f, [RUST, STEEL, bl, yel][i % 4] * .8, .6, flat=True)
	v, f = lathe([(.01, 0), (.004, .03), (.002, .3), (1e-3, .302)], 7, rot(-.3, 0, .15), (.08, .2, -.18)); b.add(v, f, BLACK, .4); return P

def feather():
	W_, H_ = 768, 512; a = np.zeros((H_, W_), np.float32); s = np.ones((H_, W_), np.float32) * .6; R = np.random.default_rng(5); y, x = np.mgrid[0:H_, 0:W_].astype(np.float32); t = 1 - y / H_
	for k in range(3):
		u = (x - (k + .5) * 256) / 256; m = np.abs(u) < .5; hw = [np.interp(t, [0, .06, .3, .8, .95, 1], [.02, .1, .3, .36, .2, .0]), np.interp(t, [0, .1, .4, .8, 1], [.05, .28, .42, .36, 0]), np.interp(t, [0, .2, .6, 1], [.1, .36, .46, 0])][k]; sd = np.where(u > 0, 1, .72 if k == 0 else 1); br = t - np.abs(u) * 1.1          # (barbs run up and out from the shaft)
		g = lambda f, z: np.interp((br * f + (u > 0) * 7.3 + k * 13) % 64, np.arange(65), np.append(z, z[0])); n1 = g(60, R.random(64)); n2 = g(22, R.random(64)); split = (n2 > [.86, .9, .62][k]) * np.clip((np.abs(u) / np.maximum(hw, 1e-3) - .35) * 3, 0, 1) if True else 0; e = hw * sd * (1 - .22 * n1 - .3 * split); al = np.clip((e - np.abs(u)) * 60, 0, 1) * (t < .985); sh = np.abs(u) < .012 * (1.1 - t); al = np.maximum(al, (sh & (t < .93)) * 1.); a = np.where(m, al, a); s = np.where(m, np.clip(.45 + .35 * n1 + .25 * (np.sin(br * 260) * .5 + .5) - .25 * np.exp(-((np.abs(u) - e) / .03) ** 2), 0, 1) * (1 - .0 * t) + sh * .4, s)
	cv2.imwrite(f'{OUT}/feather.png', (np.dstack([s, s, s, a]) * 255).clip(0, 255).astype(np.uint8))

def write_out(name, P, OUT):
	J = []; O = open(f'{OUT}/{name}.bin', 'wb'); vV, vF, vC, k = [], [], [], 0; w = lambda a, t='<f4': O.write(np.ascontiguousarray(a).astype(t).tobytes())
	for nm, p in P.items():
		M = getattr(p, 'M', np.eye(3)); nv = ni = 0; at = p.pv
		if name == 'vulture' and nm.startswith('wing'): at = p.pv
		if p.V:
			V, F, C, N, R, G = np.concatenate(p.V), np.concatenate(p.F), np.concatenate(p.C), np.concatenate(p.N), np.concatenate(p.R), np.concatenate(p.G); ao = occl(V, N, F, 40, .004); C = C * (.25 + .75 * ao)[:, None]; w(V); w(N); w(np.concatenate([np.sqrt(np.clip(C, 0, 1)), G[:, None]], 1)); w(np.concatenate([V + (p.pv if name != 'scorpion' or not nm.startswith('tail') else [0, 0, 3 + .3 * int(nm[4])]), np.ones((len(V), 1))], 1)); w(R); w(F[:, [0, 2, 1]], '<i4'); nv, ni = len(V), F.size
			off = at + (P['wing' + nm[-1]].pv if nm.startswith('outer') else 0); off = off + ([0, .62 + .16 * int(nm[4]), -.95] if nm.startswith('tail') else 0); vV.append(V + off); vF.append(F + k); vC.append(C + np.outer(G, [.3, .6, .2])); k += len(V)
		cv = ci = 0
		if p.cards:
			n = 0; F = []
			for c in p.cards: F.append(c[4] + n); n += len(c[0])
			V, N, C, U = [np.concatenate([c[i] for c in p.cards]) for i in range(4)]; F = np.concatenate(F); w(V); w(N); w(np.concatenate([np.sqrt(np.clip(C[:, :3], 0, 1)), C[:, 3:]], 1)); w(U); w(F[:, [0, 2, 1]], '<i4'); cv, ci = len(V), F.size; vV.append(V + at + (P['wing' + nm[-1]].pv if nm.startswith('outer') else 0)); vF.append(F + k); vC.append(C[:, :3]); k += len(V)
		J.append([nm, list(map(float, p.pv)), nv, ni, cv, ci])
	O.close(); json.dump(J, open(f'{OUT}/{name}.json', 'w')); np.savez(f'{OUT}/{name}_view.npz', p=np.concatenate(vV), f=np.concatenate(vF), c=np.concatenate(vC)); print(name, 'triangles', sum(j[3] + j[5] for j in J) // 3, 'parts', len(J))

if __name__ == '__main__':
	os.makedirs(OUT, exist_ok=True); feather()
	for name, fn in dict(scorpion=scorpion, vulture=vulture, sentry=sentry, scavdrone=scavdrone).items():
		if ONLY and name not in ONLY: continue
		write_out(name, fn(), OUT)
