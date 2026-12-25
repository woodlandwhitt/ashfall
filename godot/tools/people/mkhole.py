#!/usr/bin/env python3
"""Build 111: what's in the Hole: stilt-whales, jelly-moths, eye-snakes, clock-deer, the eye's lids, trees that hang from the sky,
stairs, doors, standing stones cut with its letters, the ferry. All made here.
  mkhole.py OUT [name ...]    -> NAME.bin/.json for tools/people/things_to_res.gd, petals.png, mothwing.png
"""
import sys, os
import numpy as np, cv2
_v = sys.argv; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.argv = [_v[0], _v[1], '-']
from mkthings import Part, sweep, line, lathe, cbox, rot, card, write_out, noise, fbm, ss, ridge, bump, normals
from skimage.measure import marching_cubes
sys.argv = _v; OUT = _v[1]; ONLY = _v[2:]; A = np.array

def blob(P, k=.08, res=70, disp=None):
	"""round-ended tapering limbs melted into one skin. P: (from, to, radius there, radius there[, squash x, y, z])"""
	P = [(A(a, float), A(b, float), ra, rb, A(q[0], float) if q else np.ones(3)) for a, b, ra, rb, *q in P]; r = max(max(p[2], p[3]) for p in P); al = np.concatenate([[p[0], p[1]] for p in P]); lo, hi = al.min(0) - r * 1.3, al.max(0) + r * 1.3; h = (hi - lo).max() / res; N = np.ceil((hi - lo) / h).astype(int) + 1; g = np.stack(np.meshgrid(*[lo[i] + np.arange(N[i]) * h for i in range(3)], indexing='ij'), -1); s = 0
	for a, b, ra, rb, q in P: ab = (b - a) / q; pa = (g - a) / q; t = np.clip((pa @ ab) / max(ab @ ab, 1e-9), 0, 1); d = (np.linalg.norm(pa - t[..., None] * ab, axis=-1) - (ra + (rb - ra) * t)) * q.min(); s = s + np.exp(-d / k)
	v, f, _, _ = marching_cubes(-k * np.log(np.maximum(s, 1e-30)), 0., spacing=(h,) * 3); v = v + lo; n = normals(v, f)
	if ((v - v.mean(0)) * n).sum() < 0: f = f[:, ::-1]; n = -n
	if disp: v = v + n * disp(v, n)[:, None]
	return v, f

def whale():
	P = {}; b = Part(); Y = 0.; body = [((0, 0, 4.6), (0, .1, 2.2), .95, 1.75, (1.05, .8, 1)), ((0, .1, 2.2), (0, 0, -.8), 1.75, 1.6, (1, .92, 1)), ((0, 0, -.8), (0, .35, -4.6), 1.5, .5, (.9, 1, 1)), ((0, .35, -4.6), (0, .6, -6.4), .5, .2, (.8, 1.1, 1)), ((0, -.35, 4.6), (0, -.2, 2.4), .72, 1.2, (1.1, .7, 1)), ((0, 1.35, -1.9), (0, 1.75, -2.5), .3, .08, (.35, 1, 1))]
	for s in (-1, 1): body += [((0, .6, -6.2), (s * 1.9, .75, -7.2), .3, .12, (1, .28, 1)), ((s * .8, .65, -6.6), (s * 2.5, .8, -7.7), .26, .05, (1, .25, 1)), ((s * 1.5, -.5, 2.0), (s * 3.3, -1.3, .7), .42, .16, (1, .35, 1)), ((s * 3.3, -1.3, .7), (s * 4.0, -1.4, -.4), .18, .05, (1, .4, 1))]
	def dp(v, n): th = np.arctan2(v[:, 0], -v[:, 1] - .1); gr = ss(.15, .75, -n[:, 1]) * ss(-1.2, .2, v[:, 2]) * ss(5.3, 4.6, v[:, 2]) * ss(2.2, 1.6, np.abs(v[:, 0])); return -gr * .07 * (np.sin(th * 34) > .2) + (fbm(v, 1.1, 3, 3) - .5) * .12 + ss(.72, .82, noise(v, 3.2, 8)) * .05 * ss(.0, .5, n[:, 1] + .3 * (v[:, 2] > 3))
	v, f = blob(body, .16, 118, dp); n = normals(v, f)
	c = A([.05, .055, .12]) + (A([.32, .3, .42]) - A([.05, .055, .12])) * (ss(.2, -.75, n[:, 1]) * .9)[:, None] + (fbm(v, 2.3, 4, 5)[:, None] - .5) * A([.05, .03, .08]); d = noise(v * 1., 2.6, 41); lines = ss(.975, .995, ridge(fbm(v, .75, 2, 17))) * ss(.6, -.1, np.abs(n[:, 1])); dots = ss(.86, .92, noise(v, 5.2, 9)) * ss(.75, .2, np.abs(n[:, 1])); gl = np.clip(lines * .7 + dots * .9, 0, 1)
	b.add(v, f, lambda q, m: c + np.outer(gl, [.25, .5, .5]), .32, gl * .9)
	for s in (-1, 1): v, f = lathe([(1e-3, -.17), (.13, -.12), (.17, 0), (.13, .12), (1e-3, .17)], 16, np.eye(3), (s * 1.62, .02, 3.55)); b.add(v, f, (.8, .6, .25), .06, .55); v, f = lathe([(1e-3, -.08), (.08, 0), (1e-3, .08)], 10, np.eye(3), (s * 1.75, .02, 3.6)); b.add(v, f, (.0, .0, .0), .05)
	P['body'] = b; L = 15.5
	for i, (s, z) in enumerate(((-1, 1.7), (1, 1.7), (-1, -2.0), (1, -2.0))):
		l = Part((s * 1.05, -.7, z)); k = 1 if i < 2 else -1; p = [A([0, 0, 0]), A([s * .9, -L * .36, k * 1.3]), A([s * .5, -L * .74, -k * .4]), A([s * .7, -L * .97, k * .1])]
		for j, (r0, r1) in enumerate(((.34, .13), (.17, .085), (.1, .06))): t = np.linspace(0, 1, 11); r = np.interp(t, [0, .1, .5, .9, 1], [r0, r0 * .86, (r0 + r1) * .42, r1, r1 * 1.7 if j < 2 else r1]); v, f = sweep(line(p[j], (p[j] + p[j + 1]) / 2 + A([0, 0, k * .12]), p[j + 1], n=11), r, r, up=(.2, .1, .97), seg=10); v += normals(v, f) * ((fbm(v, 5, 3, 4) - .5) * .03)[:, None]; l.add(v, f, lambda q, m: A([.2, .19, .28]) * (.55 + .8 * fbm(q, 4, 3, 6))[:, None], .5)
		for j in (1, 2): v, f = lathe([(1e-3, -.2), (.17, -.12), (.2, 0), (.16, .13), (1e-3, .2)], 12, np.eye(3) * (1.15 if j == 1 else .72), p[j]); l.add(v, f, (.2, .4, .42), .4, .32)
		for a in range(3): th = a * 2.1 + i; v, f = sweep(line(p[3], p[3] + A([np.cos(th) * .28, -L * .012, np.sin(th) * .28]), p[3] + A([np.cos(th) * .55, -L * .03, np.sin(th) * .55]), n=6), np.linspace(.07, .015, 6), np.linspace(.06, .012, 6), up=(.1, .98, .1), seg=7); l.add(v, f, (.11, .1, .17), .5)
		P[f'leg{i}'] = l
	return P
def jelly():
	P = {}; b = Part(); R = np.random.default_rng(4); seg = 48; pr = [(1e-3, .78), (.3, .74), (.58, .6), (.8, .38), (.93, .1), (.98, -.1), (.9, -.16), (.86, -.05), (.7, .3), (.4, .5), (1e-3, .56)]; v, f = lathe(pr, seg); th = np.arctan2(v[:, 0], v[:, 2]); r = np.hypot(v[:, 0], v[:, 2]); lo = ss(.2, -.12, v[:, 1]); v[:, 1] -= lo * .1 * (np.cos(th * 12) * .5 + .5); v[:, [0, 2]] *= (1 + .05 * np.cos(th * 12) * ss(.2, .9, r))[:, None]; ca = ss(.86, .98, np.cos(th * 12)) * ss(.05, .3, r)
	b.add(v, f, lambda q, n: A([.5, .3, .75]) + np.outer(ca, [.4, .5, .3]), .2, .25 + .6 * ca + .5 * lo)
	v, f = blob([((0, .3, 0), (0, -.1, 0), .22, .14), ((.12, .25, 0), (.2, .1, 0), .1, .08), ((-.12, .25, 0), (-.2, .1, 0), .1, .08), ((0, .25, .12), (0, .1, .2), .1, .08), ((0, .25, -.12), (0, .1, -.2), .1, .08)], .05, 34); b.add(v, f, (.9, .5, .3), .2, .95)
	for i in range(16):
		a = i / 16 * 2 * np.pi; rr = .82 if i % 2 else .3; L = R.uniform(2.2, 3.6) if i % 2 else R.uniform(1.6, 2.4); w = .035 if i % 2 else .16; card(b, A([np.cos(a) * rr, -.05, np.sin(a) * rr]), A([np.cos(a) * .1, -1, np.sin(a) * .1]), A([np.cos(a), 0, np.sin(a)]), L, w, A([.55, .6, .9]) if i % 2 else A([.85, .5, .8]), 0 if i % 2 else 1, 0, 9)
	P['body'] = b
	for s in (-1, 1):
		w = Part((s * .12, .5, 0)); card(w, A([0, 0, 0]), A([s, .1, 0.]), A([0, 1., 0]), 2.1, 2.1, A([.75, .8, .7]), 2, -.12, 5); u = w.cards[-1][3]
		P['wingL' if s < 0 else 'wingR'] = w
	for s in (-1, 1): v, f = sweep(line([s * .06, .72, .1], [s * .2, .98, .3], [s * .42, 1.08, .55], n=9), np.linspace(.02, .004, 9), np.linspace(.02, .004, 9), up=(.3, .2, .9), seg=6); b.add(v, f, (.8, .75, .6), .5, .3)
	return P
def snake():
	P = {}; s = Part(); v, f = lathe([(.2, .3), (.33, .24), (.43, .05), (.5, -.2), (.47, -.24), (.34, -.12), (.2, -.1)], 26, rot(np.pi / 2, 0, 0)); th = np.arctan2(v[:, 1], v[:, 0]); v[:, :2] *= (1 + .07 * np.abs(np.sin(th * 6.5)) * ss(.1, -.24, v[:, 2]))[:, None]; v[:, 1] *= .86; top = ss(-.2, .7, np.sin(th)); e = ss(-.12, -.22, v[:, 2])
	s.add(v, f, lambda q, n: A([.09, .06, .16]) + np.outer(top, [.06, .16, .2]) + np.outer(e, [.3, .24, .1]), .22, e * .28 * top); P['ring'] = s; h = Part()
	v, f = blob([((0, 0, -.3), (0, .06, .25), .42, .44, (1.05, .8, 1)), ((0, -.1, .3), (0, -.12, .8), .32, .2, (1.2, .55, 1)), ((.24, .22, .15), (.3, .3, -.2), .12, .05), ((-.24, .22, .15), (-.3, .3, -.2), .12, .05)], .07, 60, lambda q, n: (ss(.55, .7, noise(q, 11, 3)) * .012)); h.add(v, f, lambda q, n: A([.09, .06, .16]) + np.outer(ss(-.1, .8, n[:, 1]), [.06, .16, .2]), .22)
	for x in (-1, 1):
		for k in range(3): p = A([x * (.3 + .06 * k), .22, -.1 - .14 * k]); v, f = sweep(line(p, p + A([x * .1, .16, -.14]), p + A([x * .12, .2, -.36]), n=7), np.linspace(.045, .004, 7), np.linspace(.045, .004, 7), up=(.3, .8, .3), seg=6); h.add(v, f, (.5, .42, .22), .35, .12)
	P['head'] = h; return P
def deer():
	P = {}; fur = lambda q, n: A([.09, .075, .13]) + np.outer(ss(-.1, -.8, n[:, 1]), [.22, .19, .22]) + (fbm(q * [1, 1, .4], 24, 3, 3)[:, None] - .5) * .07 + np.outer(ss(.82, .87, noise(q, 11, 4)) * ss(.1, .6, n[:, 1]), [.4, .42, .36]); gl = lambda v, n: ss(.82, .87, noise(v, 11, 4)) * ss(.1, .6, n[:, 1]) * .4
	b = Part(); v, f = blob([((0, 1.2, .42), (0, 1.18, -.1), .23, .2, (.86, 1.1, 1)), ((0, 1.18, -.1), (0, 1.22, -.52), .2, .22, (.86, 1, 1)), ((0, 1.3, .46), (0, 1.62, .72), .15, .095), ((0, 1.62, .72), (0, 1.9, .82), .095, .075), ((0, 1.28, -.66), (0, 1.2, -.84), .07, .03), ((.1, 1.05, .4), (.1, .9, .4), .11, .08), ((-.1, 1.05, .4), (-.1, .9, .4), .11, .08), ((.11, 1.1, -.5), (.12, .88, -.52), .15, .09), ((-.11, 1.1, -.5), (-.12, .88, -.52), .15, .09)], .045, 92); n = normals(v, f); b.add(v, f, fur, .8, gl(v, n)); P['body'] = b
	for i, (s, z) in enumerate(((-1, .4), (1, .4), (-1, -.52), (1, -.52))):
		l = Part((s * .11, .95, z)); r = i > 1; k = [A([0, 0, 0]), A([0, -.36, -.1 if r else .02]), A([0, -.42, -.13 if r else .02]), A([0, -.86, -.02 if r else .0]), A([0, -.93, .03])]; v, f = blob([(k[0], k[1], .085, .042), (k[1], k[2], .046, .042), (k[2], k[3], .034, .026), (k[3], k[4], .034, .036)], .02, 60); l.add(v, f, fur, .8); v, f = cbox((.06, .05, .09), .012, np.eye(3), (0, -.925, .04)); l.add(v, f, (.02, .018, .02), .3, flat=True); P[f'leg{i}'] = l
	c = A([0, 2.02, .86]); h = Part(c); M = rot(np.pi / 2, 0, 0); br = (.42, .3, .1)
	v, f = lathe([(1e-3, -.09), (.2, -.085), (.27, -.05), (.3, .0), (.3, .035), (.275, .055), (.25, .04)], 40, M); h.add(v, f, br, .28); v, f = lathe([(.255, .036), (1e-3, .038)], 40, M); h.add(v, f, (.75, .7, .55), .5, .32)
	for i in range(60): a = i / 60 * 2 * np.pi; big = i % 5 == 0; L = .05 if big else .018; v, f = cbox((.011 if big else .004, L, .004), .001, rot(0, 0, -a), A([np.sin(a), np.cos(a), 0]) * (.225 - L / 2) + [0, 0, .041]); h.add(v, f, (.02, .015, .03), .5, flat=True)
	for s in (-1, 1):          # antlers: a clock's hands, branching
		def br_(p, d, L, r, k):
			q = p + d * L; m = (p + q) / 2 + A([s * .03, .01, -.02]); v, f = sweep(line(p, m, q, n=6), np.linspace(r, r * .6, 6), np.linspace(r, r * .6, 6), up=(.2, .3, .9), seg=7); h.add(v, f, br, .3)
			if k == 0: v, f = cbox((.05, .09, .008), .003, rot(0, 0, np.pi / 4), (0, 0, 0)); u = d / np.linalg.norm(d); x = np.cross(u, [0, 0, 1.]); x /= np.linalg.norm(x); Q = np.stack([x, u, np.cross(x, u)], 1); h.add(v @ Q.T + q, f, br, .25, flat=True); return
			for a in ((.5, 0.), (-.35, .3)): e = d @ rot(a[1], 0, a[0] * s).T; br_(q, e / np.linalg.norm(e), L * .74, r * .62, k - 1)
		br_(A([s * .12, .24, -.02]), A([s * .5, .86, -.12]) / 1., .24, .022, 2)
	P['head'] = h; hd = Part(c + [0, 0, .05])
	for L, w, a in ((.2, .016, 0), (.13, .022, 2.2)): v, f = cbox((w, L, .006), .002, rot(0, 0, a), rot(0, 0, a) @ A([0, L * .42, 0])); hd.add(v, f, (.02, .015, .03), .4, flat=True)
	v, f = lathe([(.018, 0), (.018, .014), (1e-3, .02)], 12, M); hd.add(v, f, br, .3); P['hand'] = hd; return P
def lids():
	"""the great eye's: two shells that close over it, lashed, of something between skin and shell; radius 1"""
	P = {}
	for nm, s in (('up', 1), ('low', -1)):
		l = Part(); N, M_ = 34, 46; u, w = np.meshgrid(np.linspace(0, 1, N), np.linspace(-1, 1, M_), indexing='ij'); ph = u * np.pi * .5 - .02; lam = w * np.pi * .56; v = []          # (a quarter of the ball: from its top round to the rim, side to side)
		for r in (1.035, 1.1): R_ = r + (.045 * bump(u, 1, .1) + .012 * np.sin(u * 40) * ss(.2, .7, u) if r > 1.05 else 0); a = np.pi / 2 - ph; v.append(np.stack([np.cos(a) * np.sin(lam) * R_, s * np.sin(a) * R_, np.cos(a) * np.cos(lam) * R_], -1).reshape(-1, 3))
		q = np.arange(N * M_).reshape(N, M_); f1 = np.concatenate([np.stack([q[:-1, :-1], q[1:, :-1], q[1:, 1:]], -1).reshape(-1, 3), np.stack([q[:-1, :-1], q[1:, 1:], q[:-1, 1:]], -1).reshape(-1, 3)]); K = N * M_; e = q[-1]; rim = np.concatenate([np.stack([e[:-1], e[:-1] + K, e[1:] + K], -1), np.stack([e[:-1], e[1:] + K, e[1:]], -1)]); V = np.concatenate(v); F = np.concatenate([f1[:, ::-1], f1 + K, rim]);  F = F if s > 0 else F[:, ::-1]
		V[K:] += normals(V, F)[K:] * ((fbm(V[K:], 5, 4, 3) - .5) * .05)[:, None]; vn = ss(.93, .985, ridge(fbm(V, 2.6, 3, 5))); l.add(V, F, lambda x, n: A([.17, .055, .13]) + (fbm(x, 6, 4, 7)[:, None] - .5) * A([.2, .08, .16]) + np.outer(vn, [.2, .1, .3]), .38, vn * .35)
		for i in range(27): lm = (i / 26 * 2 - 1) * 1.42; o = A([np.sin(lm), 0, np.cos(lm)]) * 1.13; out = A([np.sin(lm), 0, np.cos(lm)]); L = (.34 if s > 0 else .2) * (1 - .35 * abs(lm) / 1.42); v, f = sweep(line(o, o + out * L * .55 + [0, -s * .02, 0], o + out * L * .9 + [0, s * L * .5, 0], n=8), np.linspace(.013, .0015, 8), np.linspace(.013, .0015, 8), up=(.2, .95, .2), seg=6); l.add(v, f, (.025, .015, .04), .4)
		P[nm] = l
	return P
def tree():
	b = Part(); R = np.random.default_rng(21); bark = lambda v, n: A([.075, .06, .09]) * (.5 + 1.1 * ridge(fbm(v * [1, .25, 1], 7, 3, 2)))[:, None] + np.outer(ss(.9, .97, ridge(fbm(v, 1.6, 2, 6))), [.1, .3, .3])
	tips = []
	def grow(p, d, L, r, k):
		q = p + d * L; m = (p + q) / 2 + R.normal(0, L * .07, 3); n_ = 9 if k > 2 else 6; v, f = sweep(line(p, m, q, n=n_), np.linspace(r, r * .68, n_), np.linspace(r, r * .68, n_), up=(.31, .2, .93), seg=12 if k > 3 else (8 if k > 1 else 5)); 
		if k > 2: v = v + normals(v, f) * ((ridge(fbm(v * [1, .3, 1], 5, 2, 8)) - .5) * r * .22)[:, None]
		b.add(v, f, bark, .85, ss(.9, .97, ridge(fbm(v, 1.6, 2, 6))) * .35)
		if k <= 1: tips.append((q, d))
		if k <= 2: tips.append(((p + q) / 2, d))
		if k == 0: return
		for i in range(3 if k > 1 else 2): a = R.uniform(0, 6.28); sp = R.uniform(.35, .75); u = np.cross(d, [.3, .1, .9]); u /= np.linalg.norm(u); w = np.cross(d, u); e = d * np.cos(sp) + (u * np.cos(a) + w * np.sin(a)) * np.sin(sp) + [0, .06, 0]; grow(q, e / np.linalg.norm(e), L * R.uniform(.66, .82), r * .62, k - 1)
	grow(A([0, 0, 0.]), A([.05, 1, .02]), 2.6, .36, 5)
	for i in range(9): a = i / 9 * 6.28 + R.uniform(-.2, .2); o = A([np.cos(a), 0, np.sin(a)]); v, f = sweep(line(o * .12 + [0, .25, 0], o * .7 + [0, -.25, 0], o * R.uniform(1.5, 2.6) + [0, R.uniform(-1.6, -.6), 0], o * R.uniform(2.4, 3.4) + [0, R.uniform(-3.2, -1.6), 0], n=12), np.linspace(.17, .012, 12), np.linspace(.17, .012, 12), up=(.2, .3, .93), seg=8); b.add(v, f, bark, .85)
	for (p, d) in tips:
		for i in range(3): n = R.normal(0, 1, 3); n /= np.linalg.norm(n); u = R.normal(0, 1, 3) + d; card(b, p + R.normal(0, .12, 3), u, n, R.uniform(.5, .85), R.uniform(.5, .8), A([.95, .55, .75]) * R.uniform(.7, 1.1) + A([0, 0, .15]) * R.random(), R.integers(0, 3), .15, 1)
	return {'body': b}
MARB = lambda v, n: A([.34, .31, .42]) * (.6 + .6 * fbm(v, 1.6, 4, 3))[:, None] + np.outer(ss(.95, .99, ridge(fbm(v, .9, 3, 12))), [.25, .45, .45])
MG = lambda v: ss(.95, .99, ridge(fbm(v, .9, 3, 12))) * .45
def rough_box(sz, ch, M, o, amt=.02, L=.4):
	from mkbeasts import trimesh; v, f = cbox(sz, ch, np.eye(3), (0, 0, 0)); v, f = trimesh.remesh.subdivide_to_size(v, f, L); m = trimesh.Trimesh(v, f, process=True); v, f = np.asarray(m.vertices), np.asarray(m.faces); w = v @ M.T + A(o, float); n = normals(w, f); return w + n * ((fbm(w, 1.7 / max(L, .2) * .5, 4, 5) - .5) * amt * 2 - ss(.68, .75, noise(w, 1.3, 6)) * amt)[:, None], f
def stairs():
	b = Part(); R = np.random.default_rng(6)
	for i in range(26):
		a = i * .19; r = 3.6; h = i * .42 + (max(0, i - 19) ** 1.7) * .09; j = max(0, i - 18); M = rot(R.normal(0, .035 * j), -a + R.normal(0, .05 * j), R.normal(0, .035 * j)); o = A([np.cos(a) * (r + j * .07), h, np.sin(a) * (r + j * .07)]); w = 2.6 - .05 * j; v, f = rough_box((w, .3, .95), .035, M, o, .018, .42); b.add(v, f, MARB, .35, MG(v))
		if i < 20: v, f = rough_box((w * .8, .5 + .25 * R.random(), .75), .08, M, o - [0, .5, 0], .07, .42); b.add(v, f, lambda v, n: MARB(v, n) * .55, .6)
		if i % 2 == 0 and i < 22:
			for s in (-1, 1): p = o + M @ A([s * w * .46, .14, 0]); v, f = lathe([(.1, 0), (.1, .06), (.05, .1), (.085, .3), (.04, .5), (.05, .68), (.09, .74), (.09, .82), (1e-3, .83)], 10, M, p); b.add(v, f, MARB, .35)
	for s in (-1, 1): t = np.linspace(0, 21, 60); a = t * .19; b.add(*sweep(np.stack([np.cos(a) * (3.6 + s * 1.2), t * .42 + 1.0, np.sin(a) * (3.6 + s * 1.2)], 1), .09, .055, e=3, seg=8), MARB, .3)
	return {'body': b}
def door():
	P = {}; b = Part(); wd = lambda v, n: A([.15, .075, .045]) * (.45 + 1.0 * fbm(v * [9, .8, 9], 3, 4, 3))[:, None]; brs = (.45, .31, .1)
	def bx(p, sz, o, col=wd, ch=.012, ro=.5): v, f = cbox(sz, ch, np.eye(3), o); p.add(v, f, col, ro, flat=True)
	for s in (-1, 1): bx(b, (.2, 2.7, .3), (s * .72, 1.35, 0)); bx(b, (.26, .2, .36), (s * .72, .1, 0)); bx(b, (.25, .1, .36), (s * .72, 2.62, 0)); bx(b, (.05, 2.2, .32), (s * .72, 1.35, .012))
	bx(b, (1.9, .22, .34), (0, 2.78, 0)); bx(b, (2.1, .07, .44), (0, 2.93, 0)); bx(b, (1.7, .12, .7), (0, .0, 0), MARB, .02)
	v, f = lathe([(1e-3, 0), (.34, 0), (.36, .05), (.28, .09), (1e-3, .1)], 30, rot(np.pi / 2, 0, 0), (0, 2.97, -.05)); k = v[:, 1] < 2.95; v[k, 1] = 2.95; b.add(v, f, wd, .5); P['frame'] = b; d = Part((.6, 0, 0)); bx(d, (1.2, 2.52, .07), (-.6, 1.32, 0))
	for (x, y, w, h) in ((-.88, 1.92, .4, .86), (-.32, 1.92, .4, .86), (-.88, .72, .4, .9), (-.32, .72, .4, .9)):
		for z in (-1, 1): bx(d, (w, h, .03), (x, y, z * .035), wd, .02); bx(d, (w - .1, h - .1, .03), (x, y, z * .05), wd, .02)
	for z in (-1, 1): v, f = lathe([(.05, 0), (.05, .01), (.018, .02), (.018, .05), (.045, .07), (.05, .1), (.03, .125), (1e-3, .13)], 16, rot(z * np.pi / 2, 0, 0), (-1.1, 1.25, z * .03)); d.add(v, f, brs, .2); bx(d, (.02, .05, .012), (-1.1, 1.12, z * .04), (.005, .005, .008), .003)
	P['leaf'] = d; return P
RUNE = {}
def rune(ch):
	if ch not in RUNE:          # each letter its own few strokes, always the same
		R = np.random.default_rng(ord(ch) * 7 + 3); pts = A([(x, y) for x in (-.36, 0, .36) for y in (-.5, -.17, .17, .5)]); s = []; c = R.integers(0, 12)
		for _ in range(R.integers(3, 5)): d = R.choice([i for i in range(12) if i != c and np.linalg.norm(pts[i] - pts[c]) < .75]); s.append((pts[c], pts[d])); c = d
		RUNE[ch] = (s, pts[c] if R.random() < .55 else None)
	return RUNE[ch]
def stones():
	P = {}
	for i, w in enumerate(["OLLOM", "VESH", "KRR", "TIKKA", "VOON", "ZHAA", "NE", "POR"]):
		b = Part(); H = 8.5 + (i % 3) * 1.1; v, f = rough_box((2.3, H, .95), .16, np.eye(3), (0, H / 2 - .8, 0), .075, .34); tp = ss(H * .55, H - .8, v[:, 1]); v[:, 0] *= 1 - .22 * tp; v[:, 1] += (noise(v * [1, 0, 1], .9, i) - .5) * 1.3 * ss(H - 2.2, H - .8, v[:, 1]); b.add(v, f, lambda v, n: A([.05, .046, .085]) * (.6 + .9 * fbm(v, 2.6, 4, 9))[:, None], .3, 0); sz = min(1.25, (H - 2.2) / len(w) * .82)
		for z in (-1, 1):
			for j, ch in enumerate(w):
				cy = H - 2.0 - (j + .5) * (H - 2.6) / len(w); st, dot = rune(ch)
				for p, q in st: a = A([p[0] * sz * z, cy + p[1] * sz * .8, z * .53]); c = A([q[0] * sz * z, cy + q[1] * sz * .8, z * .53]); v, f = sweep(np.linspace(a, c, 4), sz * .055, .05, up=(0, 0, 1), e=4, seg=6); b.add(v, f, (.45, 1., .9), .4, .95)
				if dot is not None: v, f = lathe([(1e-3, -.03), (sz * .11, 0), (1e-3, .04)], 10, rot(np.pi / 2, 0, 0), (dot[0] * sz * z, cy + dot[1] * sz * .8, z * .54)); b.add(v, f, (.45, 1., .9), .4, .95)
		P[f's{i}'] = b
	return P
def ferry():
	P = {}; b = Part(); N = 40; z = np.linspace(-3.6, 3.6, N); w = .62 * (1 - np.abs(z / 3.7) ** 2.6); kl = .06 + .9 * np.abs(z / 3.6) ** 4; sh = .5 + 1.3 * np.abs(z / 3.6) ** 3.4; V = []; S = 15
	for r in (0., .045):
		for i in range(N): t = np.linspace(-1, 1, S); x = np.sign(t) * np.abs(t) ** .75 * max(w[i] - r, .012); y = kl[i] + r + (sh[i] - kl[i] - r) * np.abs(t) ** 2.4; V.append(np.stack([x, y, np.full(S, z[i])], 1))
	V = np.concatenate(V); q = np.arange(N * S).reshape(N, S); f1 = np.concatenate([np.stack([q[:-1, :-1], q[1:, :-1], q[1:, 1:]], -1).reshape(-1, 3), np.stack([q[:-1, :-1], q[1:, 1:], q[:-1, 1:]], -1).reshape(-1, 3)]); K = N * S; wd = lambda v, n: A([.055, .042, .06]) * (.5 + 1.1 * fbm(v * [3, 9, .8], 2, 4, 3))[:, None]; b.add(V, np.concatenate([f1, f1[:, ::-1] + K]), wd, .5)
	for s in (-1, 1): b.add(*sweep(np.stack([s * np.maximum(w, .015), sh + .02, z], 1), .035, .03, e=3, seg=7), (.35, .25, .09), .3)
	for zz in (-1.6, .2, 1.7): v, f = cbox((.8, .05, .3), .01, np.eye(3), (0, .4, zz)); b.add(v, f, wd, .5, flat=True)
	for s in (-1, 1): e = A([0, sh[-1], 3.6 * s]); c = A([0, 0, float(s)]); b.add(*sweep(line(e, e + c * .3 + [0, .45, 0], e + c * .15 + [0, .85, 0], e - c * .15 + [0, .8, 0], e - c * .1 + [0, .58, 0], n=18), np.linspace(.05, .02, 18), np.linspace(.05, .02, 18), up=(1, 0, 0), seg=8), (.35, .25, .09), .3)
	l = A([0, sh[-1] + .1, 3.72]); b.add(*sweep(np.linspace(l + [0, 0, .05], l + [0, -.12, .05], 3), .008, .008, up=(1, 0, 0), seg=5), (.35, .25, .09), .3); v, f = lathe([(1e-3, .0), (.07, -.02), (.09, -.08), (.09, -.1), (.075, -.1), (.075, -.3), (.095, -.3), (.095, -.33), (1e-3, -.35)], 8, np.eye(3), l + [0, -.12, .05]); b.add(v, f, (.35, .25, .09), .3); v, f = lathe([(1e-3, -.11), (.078, -.115), (.078, -.285), (1e-3, -.29)], 8, np.eye(3), l + [0, -.12, .05]); b.add(v, f, (.45, 1., .95), .2, 1.)
	P['body'] = b; return P

def growth():
	P = {}; e = Part(); v, f = sweep(line([0, -.1, 0], [.05, .35, .02], [-.03, .75, 0], [0, 1.02, 0], n=7), np.linspace(.05, .028, 7), np.linspace(.05, .028, 7), up=(.1, .2, .97), seg=6, cap=False); e.add(v, f, lambda q, n: A([.12, .05, .16]) + np.outer(q[:, 1].clip(0, 1), [.35, .12, .3]), .3, 0.); v, f = lathe([(1e-3, -.15), (.075, -.13), (.13, -.075), (.15, 0), (.13, .075), (.075, .13), (1e-3, .15)], 14, np.eye(3), (0, 1.14, 0)); e.add(v, f, (.9, .86, .8), .08, 1.); P['stalk'] = e
	r = Part(); R = np.random.default_rng(8)
	for i in range(6): a = i * 1.05 + R.uniform(-.3, .3); d = A([np.cos(a), 0, np.sin(a)]); L = R.uniform(.45, 1.); t = np.linspace(0, 1, 5); c = d * .05 + np.outer(t, [0, L, 0]) + np.outer(t ** 2, d * L * .42); w = .028 * (1 - t ** 1.6) + .002; s_ = np.cross(d, [0, 1., 0]); v = np.stack([c - s_ * w[:, None], c + s_ * w[:, None]], 1).reshape(-1, 3); f = np.concatenate([[[2 * j, 2 * j + 1, 2 * j + 3], [2 * j, 2 * j + 3, 2 * j + 2]] for j in range(4)]); r.add(v, f, lambda q, n: np.outer(np.repeat(t, 2), [1, 1, 1]), .2, np.repeat(t, 2), n=np.tile([0, 1., 0], (10, 1)))
	P['reed'] = r; return P

def pics():
	R = np.random.default_rng(2); a = np.zeros((256, 768), np.float32); s = np.ones_like(a) * .8          # blossoms, three ways
	for k in range(3):
		for i in range(26):
			c = np.clip([128 + 256 * k + R.normal(0, 46), 128 + R.normal(0, 46)], [k * 256 + 24, 24], [k * 256 + 232, 232]); r = R.uniform(9, 19); t = R.uniform(0, 6.28); sh = R.uniform(.55, 1.)
			for p in range(5): u = t + p * 1.2566; e = (c + A([np.cos(u), np.sin(u)]) * r * .62).astype(np.float32); cv2.ellipse(a, (int(e[0]), int(e[1])), (int(r * .62), int(r * .42)), np.degrees(u), 0, 360, 1., -1, cv2.LINE_AA); cv2.ellipse(s, (int(e[0]), int(e[1])), (int(r * .62), int(r * .42)), np.degrees(u), 0, 360, sh * (1 - .12 * (p % 2)), -1, cv2.LINE_AA)
			cv2.circle(s, (int(c[0]), int(c[1])), int(r * .22), .35, -1, cv2.LINE_AA)
	cv2.imwrite(f'{OUT}/petals.png', (np.dstack([s, s, s, a]) * 255).astype(np.uint8))
	# a jelly-moth: a tentacle, a frill, and a wing with an eye on it (white on nothing: the shader colours it)
	W, H = 384, 512; a = np.zeros((H, W * 3), np.float32); s = np.ones((H, W * 3), np.float32) * .6; y, x = np.mgrid[0:H, 0:W].astype(np.float32); u = x / W - .5; t = 1 - y / H; a[:, :W] = np.clip((.42 * (1 - .75 * t) + .07 * np.sin(t * 60) - np.abs(u)) * 24, 0, 1); s[:, :W] = .5 + .5 * np.exp(-(u / .1) ** 2) + .3 * (np.sin(t * 60) > .6); fr = .3 * (1 - .5 * t) + .09 * np.sin(t * 24 + np.sign(u) * 1.3) + .035 * np.sin(t * 71); a[:, W:2 * W] = np.clip((fr - np.abs(u)) * 30, 0, 1); s[:, W:2 * W] = .35 + .65 * np.clip(np.abs(u) / np.maximum(fr, .05), 0, 1) ** 2
	r = t; w = np.interp(r, [0, .12, .45, .8, 1], [.04, .16, .44, .42, .05]); fore = np.clip((w * 1.02 * (1 + .025 * np.sin(r * 55)) - np.abs(u + .02)) * 40, 0, 1); ey = np.hypot((u - .06) * 1.0, (t - .66) * H / W); sh = .35 + .25 * np.sin(np.hypot(u * .8, t) * 58) * .4 + .3 * np.clip((np.abs(u + .02) / np.maximum(w, .02) - .8) * 6, 0, 1); vein = np.abs(np.sin(np.arctan2(u, t + .05) * 15)) < .1; sh = np.where(vein, sh + .22, sh); sh = np.where(ey < .19, .95, sh); sh = np.where(ey < .155, .12, sh); sh = np.where(ey < .11, 1., sh); sh = np.where(ey < .055, .04, sh); a[:, 2 * W:] = fore; s[:, 2 * W:] = np.clip(sh, 0, 1); cv2.imwrite(f'{OUT}/mothwing.png', (np.dstack([s, s, s, a]) * 255).clip(0, 255).astype(np.uint8))

if __name__ == '__main__':
	os.makedirs(OUT, exist_ok=True); pics()
	for nm, fn in dict(whale=whale, jelly=jelly, snake=snake, deer=deer, lids=lids, htree=tree, stairs=stairs, door=door, stones=stones, ferry=ferry, growth=growth).items():
		if not ONLY or nm in ONLY: write_out(nm, fn(), OUT)
