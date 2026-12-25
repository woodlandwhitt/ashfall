#!/usr/bin/env python3
"""Build 111: the valley's dead trees, grown: five of them, each a metre tall (deadtree.gd scales them), with roots, a trunk that
twists and forks, limbs that fork by the rule real ones do (what's split adds up to what it split from), snapped ends, and
sprays of dry twigs at the tips from a picture. n0..n4 near, f0..f4 the same trees far off, for a quarter of the points.
  mkdead.py OUT   -> deadtree.bin/.json for tools/people/things_to_res.gd, deadtwig.png
"""
import sys, os, json, math, random
import numpy as np, cv2, cairocffi as C
_v = sys.argv; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.argv = [_v[0], _v[1], '-']
from mkthings import line, noise, fbm, ss, ridge, normals
sys.argv = _v; OUT = _v[1]; A = np.array; os.makedirs(OUT, exist_ok=True)
def tube(P, r, seg, flare=0, seed=0, stub=False):
	n = len(P); T = np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True); ref = A([.31, .1, .94]); ln = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]); V = []; th = np.arange(seg) / seg * 2 * np.pi
	for i in range(n):
		x = np.cross(ref, T[i]); x /= np.linalg.norm(x); y = np.cross(T[i], x); k = 1 + .09 * np.sin(th * 3 + seed + i * .5) + .06 * np.sin(th * 5 + seed * 2 - i * .3)
		if flare: f = math.exp(-ln[i] / .05); k = k * (1 + f * (.75 + .55 * np.sin(th * 5 + seed)))
		V.append(P[i] + np.outer(np.cos(th) * k * r[i], x) + np.outer(np.sin(th) * k * r[i], y))
	V = np.concatenate(V); I = np.arange(n - 1)[:, None] * seg; j = np.arange(seg); q = (j + 1) % seg; F = np.concatenate([np.stack([I + j, I + q, I + seg + q], -1).reshape(-1, 3), np.stack([I + j, I + seg + q, I + seg + j], -1).reshape(-1, 3)]); N = normals(V, F)
	if r[0] > .012: V = V + N * ((ridge(fbm(V * [1, .3, 1] * 9 + seed, 3, 3, 2)) - .5) * .16 * np.repeat(r, seg))[:, None]; N = normals(V, F)
	# its seam, for the bark to wrap
	V = V.reshape(n, seg, 3); N = N.reshape(n, seg, 3); V = np.concatenate([V, V[:, :1]], 1); N = np.concatenate([N, N[:, :1]], 1); m = seg + 1; w = max(1., round(2 * np.pi * r[0] * 6.)); U = np.stack(np.broadcast_arrays(np.arange(m)[None] / seg * w, ln[:, None] * 2.8 + seed), -1); I = np.arange(n - 1)[:, None] * m; F = np.concatenate([np.stack([I + j, I + j + 1, I + m + j + 1], -1).reshape(-1, 3), np.stack([I + j, I + m + j + 1, I + m + j], -1).reshape(-1, 3)]); V, N, U = V.reshape(-1, 3), N.reshape(-1, 3), U.reshape(-1, 2); k = len(V); tip = P[-1] + T[-1] * r[-1] * (1.2 if not stub else 3.5) + (np.random.default_rng(int(seed * 99)).normal(0, r[-1] * .5, 3) if stub else 0)
	return np.concatenate([V, [tip]]), np.concatenate([N, [T[-1]]]), np.concatenate([U, [[w / 2, U[-1, 1] + .1]]]), np.concatenate([F, np.stack([(n - 1) * m + j, (n - 1) * m + j + 1, np.full(seg, k)], -1)]), np.concatenate([np.repeat(np.clip(.62 + ln / max(ln[-1], .05) * .5, 0, 1) if flare else np.ones(n), m), [1.]])
KIND = [dict(fork=.42, spread=.62, up=.35, lean=.05, n=5), dict(fork=.3, spread=.75, up=.2, lean=.16, n=5), dict(fork=.55, spread=.5, up=.5, lean=.03, n=5), dict(fork=.36, spread=.8, up=.05, lean=.1, n=5, twist=1), dict(fork=.62, spread=.6, up=.3, lean=.04, n=5, snap=1)]
def grow(v, far):
	K = KIND[v]; R = random.Random(700 + v * 13); wood = []; cards = []; S = [11, 8, 6, 4, 3] if not far else [6, 4, 3, 3, 3]
	def vec(): return A([R.gauss(0, 1) for _ in range(3)])
	def limb(p, d, L, r, k, path=None):
		n = [9, 6, 5, 4, 3][k]; P = [p]; dd = d; kink = [.1, .2, .26, .3, .3][k]
		for i in range(n - 1): dd = dd + vec() * kink * (1.6 if R.random() < .25 else .7) + A([0, .10 if k < 3 else .04, 0]); dd /= np.linalg.norm(dd); P.append(P[-1] + dd * L / (n - 1))
		stub = (k in (1, 2) and R.random() < .2) or (k == 0 and K.get('snap')); r1 = r * (.74 if k == 0 else .6) * (1 if not stub else 1.15); P = A(P); rs = np.linspace(r, r1, n) if not k else np.interp(np.linspace(0, 1, n), [0, .12, 1], [r * 1.15, r, r1]); sd = R.uniform(0, 6)
		if not (far and k >= 3): wood.append(tube(P[::2] if far and n > 4 else P, rs[::2] if far and n > 4 else rs, S[k], k == 0, sd, stub))
		if k >= 2:
			for i in range({2: 1, 3: 1, 4: 0}[k] if not far or R.random() < .7 else 0): t = R.uniform(.25, .95); q = P[min(int(t * (n - 1)), n - 2)]; e = dd + vec() * .7; cards.append((q, e, R.uniform(.12, .2) * (1.25 if far else 1), R.randrange(2), R.random()))
		if k == 4 or r1 < .0016: cards.append((P[-1], dd, R.uniform(.13, .2) * (1.25 if far else 1), R.randrange(2), R.random())); return
		# side limbs, then the fork at its end
		sides = {0: K['n'] - 2, 1: 2, 2: 1, 3: 1}[k]; a0 = R.uniform(0, 6.28)
		for i in range(sides):
			t = (K['fork'] + (1 - K['fork']) * (i + .3) / sides) if k == 0 else R.uniform(.3, .85); f = t * (n - 1); i0 = min(int(f), n - 2); q = P[i0] + (P[i0 + 1] - P[i0]) * (f - i0); a = a0 + i * 2.4; u = np.cross(dd, [.3, .1, .9]); u /= np.linalg.norm(u); w = np.cross(dd, u); e = dd * .35 + (u * math.cos(a) + w * math.sin(a)) * (K['spread'] + .25) + A([0, K['up'], 0]); e /= np.linalg.norm(e); rr = np.interp(t, [0, 1], [r, r1]) * R.uniform(.42, .62); limb(q - e * rr * .4, e, L * R.uniform(.5, .75) * (1.05 if k == 0 else 1), rr, k + 1)
		if stub: return
		a = R.uniform(0, 6.28); q = R.uniform(.3, .5)
		for s, m in ((1, q), (-1, 1 - q)): u = np.cross(dd, [.3, .1, .9]); u /= np.linalg.norm(u); w = np.cross(dd, u); big = s < 0; e = dd + s * (u * math.cos(a) + w * math.sin(a)) * K['spread'] * R.uniform(.7, 1.1) * (.42 if big else 1.0) + A([0, K['up'] * .3, 0]); e /= np.linalg.norm(e); limb(P[-1] - (dd * r1 * .5 if big else e * r1 * .3), e, L * R.uniform(.55, .78), r1 * (.96 if big else m ** .5), k + 1)
	d0 = A([K['lean'] * 2, 1, K['lean']]); limb(A([0, -.05, 0]), d0 / np.linalg.norm(d0), .5, .044, 0)
	for i in range(0 if far else 5): a = i * 1.257 + R.uniform(-.3, .3); o = A([math.cos(a), 0, math.sin(a)]); wood.append(tube(line(o * .02 + [0, .035, 0], o * .06 + [0, .004, 0], o * R.uniform(.09, .13) + [0, -.012, 0], o * R.uniform(.15, .2) + [0, -.05, 0], n=6), np.linspace(.021, .005, 6), 5, 0, i))
	V, N, U, F, G, k = [], [], [], [], [], 0
	for a, b, c, f, g in wood: V.append(a); N.append(b); U.append(c); F.append(f + k); G.append(g); k += len(a)
	V, N, U, F, G = map(np.concatenate, (V, N, U, F, G)); top = V[:, 1].max(); cv, cn, cu, cc, cf, k = [], [], [], [], [], 0
	R.shuffle(cards); cards = cards[:80 if far else 150]
	for p, d, s, pic, q in cards:
		d = d / np.linalg.norm(d); x = np.cross(d, vec()); x /= np.linalg.norm(x); nn = np.cross(x, d); nn = nn * np.sign(nn[1] + .01) * .5 + d * .4 + A([0, .5, 0]); nn /= np.linalg.norm(nn)
		for a, b in ((-1, 0), (1, 0), (1, 1), (-1, 1)): cv.append(p - d * s * .04 + x * a * s * .5 + d * b * s); cn.append(nn); cu.append([(pic + .5 + a * .49) / 2, 1 - b * .995]); cc.append([.8 + q * .4] * 3 + [1.])
		cf += [[k, k + 1, k + 2], [k, k + 2, k + 3]]; k += 4
	sc = 1 / top; return V * sc, N, U, F, G, A(cv) * sc, A(cn), A(cu), A(cc), A(cf)
O = open(f'{OUT}/deadtree.bin', 'wb'); J = []; w = lambda a, t='<f4': O.write(np.ascontiguousarray(a).astype(t).tobytes()); P = []
for v in range(5):
	for far in (0, 1):
		V, N, U, F, G, cv_, cn, cu, cc, cf = grow(v, far); w(V); w(N); w(np.concatenate([np.repeat(G[:, None], 3, 1), np.ones((len(V), 1))], 1)); w(np.concatenate([V, np.ones((len(V), 1))], 1)); w(U); w(F[:, [0, 2, 1]], '<i4'); w(cv_); w(cn); w(np.clip(cc, 0, 1)); w(cu); w(cf[:, [0, 2, 1]], '<i4'); J.append(['nf'[far] + str(v), [0, 0, 0], len(V), F.size, len(cv_), cf.size, 1]); print(J[-1][0], 'tris', len(F), 'cards', len(cf) // 2); P.append((V, F, cv_, cf))
json.dump(J, open(f'{OUT}/deadtree.json', 'w')); np.save(f'{OUT}/deadtree_view.npy', np.array(P, dtype=object), allow_pickle=True)
# dry twigs, two sprays: drawn, forking, grey, a scrap of bark and lichen on them
W = 512; sh = C.ImageSurface(C.FORMAT_ARGB32, W * 2, W); c = C.Context(sh); c.set_line_cap(C.LINE_CAP_ROUND)
for k in range(2):
	R = random.Random(5 + k)
	def tw(x, y, a, L, lw, d):
		n = 7; q = R.uniform(.75, 1.15)
		for i in range(n):
			a += R.gauss(0, .13) + (.05 * (-math.pi / 2 - a)); nx, ny = x + math.cos(a) * L / n, y + math.sin(a) * L / n; l = lw * (1 - .55 * i / n); g = q * R.uniform(.85, 1.1)
			for o, cl in ((0, (.30, .265, .23)), (-.28, (.5, .46, .41))): c.set_source_rgb(*[min(1, z * g) for z in cl]); c.set_line_width(l if o == 0 else l * .4); c.move_to(x + o * l, y); c.line_to(nx + o * l, ny); c.stroke()
			x, y = nx, ny
			if d and R.random() < (.62 if d > 1 else .5): tw(x, y, a + R.choice((-1, 1)) * R.uniform(.35, .85), L * R.uniform(.35, .62), l * .66, d - 1)
		if d: tw(x, y, a + .3, L * .4, lw * .4, d - 1); tw(x, y, a - .35, L * .35, lw * .36, d - 1)
	c.save(); c.rectangle(W * k + 3, 3, W - 6, W); c.clip(); [tw(W * k + W / 2, W, -math.pi / 2 + b, W * l, z, 3) for b, l, z in ((0, .5, 8), (.62, .36, 5), (-.6, .38, 5.5))]; c.restore()
a = np.frombuffer(bytes(sh.get_data()), np.uint8).reshape(W, W * 2, 4).astype(np.float32) / 255; al = a[..., 3]; rgb = np.where(al[..., None] > .01, a[..., :3] / np.maximum(al[..., None], .01), 0); acc, ww = rgb * al[..., None], al.copy()
for r in (3, 9, 31, 99): b, bw = cv2.blur(acc, (r * 2 + 1,) * 2), cv2.blur(ww, (r * 2 + 1,) * 2); h = (al < .3) & (bw > 1e-4); rgb = np.where((h & (rgb.sum(-1) == 0))[..., None], b / np.maximum(bw, 1e-5)[..., None], rgb)
cv2.imwrite(f'{OUT}/deadtwig.png', (np.dstack([rgb, al]) * 255).clip(0, 255).astype(np.uint8))
