#!/usr/bin/env python3
"""Build 111: the hounds, the dust stalkers, the wild oxen, the boars and Old Tusker, from Quaternius's animated wolf and bull
(CC0): each made sixteen times finer, given ribs, joints, scars and a hide, and grown over with tufts of hair. They keep
their skeletons, so they keep their walk, their gallop and their bite.
  mkbeasts.py FAUNA_DIR OUT [name ...]     -> NAME.bin/.json for tools/people/beasts_to_res.gd, tuft.png
"""
import sys, os, json, struct
import numpy as np, scipy.sparse as sp, trimesh, cv2
from trimesh.ray.ray_pyembree import RayMeshIntersector
D, OUT = sys.argv[1:3]; ONLY = sys.argv[3:]

def _h(i, s): i = i.astype(np.int64); n = (i[..., 0] * 73856093) ^ (i[..., 1] * 19349663) ^ (i[..., 2] * 83492791) ^ (s * 2654435); n = (n ^ (n >> 13)) * 1274126177; return ((n ^ (n >> 16)) & 0xffffff) / 16777215.0
def noise(p, f, s=0):
	q = p * f; i = np.floor(q); t = q - i; t = t * t * (3 - 2 * t); r = 0
	for a in (0, 1):
		for b in (0, 1):
			for c in (0, 1): r = r + _h(i + np.array([a, b, c]), s) * (t[..., 0] if a else 1 - t[..., 0]) * (t[..., 1] if b else 1 - t[..., 1]) * (t[..., 2] if c else 1 - t[..., 2])
	return r
def fbm(p, f, o=4, s=0): return sum(noise(p, f * 2 ** k, s + k) * .5 ** k for k in range(o)) / sum(.5 ** k for k in range(o))
def ss(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def ridge(x): return 1 - np.abs(2 * x - 1)
def bump(x, c, r): return np.exp(-((x - c) / r) ** 2)
def g3(p, c, r): return np.exp(-(((p - np.array(c)) / np.array(r)) ** 2).sum(-1))

def load(n):
	b = open(f'{D}/{n}.glb', 'rb').read(); L = struct.unpack('<I', b[12:16])[0]; J = json.loads(b[20:20 + L]); B = b[28 + L:]
	def acc(i):
		a = J['accessors'][i]; v = J['bufferViews'][a['bufferView']]; t = {5121: 'u1', 5123: '<u2', 5125: '<u4', 5126: '<f4'}[a['componentType']]; c = {'SCALAR': 1, 'VEC3': 3, 'VEC4': 4}[a['type']]; return np.frombuffer(B, t, a['count'] * c, v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, c)
	names = [J['nodes'][j]['name'] for j in J['skins'][0]['joints']]; V, W, F, Q = [], [], [], []; k = 0
	for p in J['meshes'][0]['primitives']:
		P = acc(p['attributes']['POSITION']).astype(float); j = acc(p['attributes']['JOINTS_0']).astype(int); w = acc(p['attributes']['WEIGHTS_0']).astype(float); w = w / (255 if w.max() > 1.5 else 1); M = np.zeros((len(P), len(names)))
		for q in range(4): np.add.at(M, (np.arange(len(P)), j[:, q]), w[:, q])
		f = acc(p['indices']).reshape(-1, 3).astype(int) + k; V.append(P); W.append(M / np.maximum(M.sum(1, keepdims=True), 1e-9)); F.append(f); Q += [J['materials'][p['material']]['name']] * len(f); k += len(P)
	V = np.concatenate(V); W = np.concatenate(W); F = np.concatenate(F); Q = np.array(Q); _, ix, inv = np.unique((V / .002).round().astype(int), axis=0, return_index=True, return_inverse=True); F = inv.ravel()[F]; ok = (F[:, 0] != F[:, 1]) & (F[:, 1] != F[:, 2]) & (F[:, 0] != F[:, 2])
	return V[ix], W[ix], F[ok], Q[ok], names
def loop(n, F):
	e = np.sort(np.concatenate([F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]]]), 1); op = np.concatenate([F[:, 2], F[:, 0], F[:, 1]]); E, inv, cnt = np.unique(e, axis=0, return_inverse=True, return_counts=True); inv = inv.ravel(); m = len(E); inner = cnt == 2
	r, c, v = [], [], []
	def add(a, b, x): r.append(a); c.append(b); v.append(np.broadcast_to(x, a.shape))
	i = np.arange(m); s = np.where(inner, 3 / 8, .5); add(n + i, E[:, 0], s); add(n + i, E[:, 1], s); k = inner[inv]; add(n + inv[k], op[k], np.array(1 / 8))
	bd = np.zeros(n, bool); bd[E[~inner]] = True; deg = np.zeros(n); np.add.at(deg, E.ravel(), 1); be = np.where(deg == 3, 3 / 16, 3 / (8 * np.maximum(deg, 1))); a = np.arange(n); inn = ~bd & (deg > 0); add(a[inn], a[inn], 1 - deg[inn] * be[inn])
	for x, y in ((0, 1), (1, 0)): k = inn[E[:, x]]; add(E[k, x], E[k, y], be[E[k, x]]); k = bd[E[:, x]] & ~inner; add(E[k, x], E[k, y], np.array(1 / 8))
	add(a[bd], a[bd], np.array(.75)); add(a[deg == 0], a[deg == 0], np.array(1.)); S = sp.csr_matrix((np.concatenate(v), (np.concatenate(r), np.concatenate(c))), shape=(n + m, n)); d = np.asarray(S.sum(1)).ravel(); S = sp.diags(1 / np.maximum(d, 1e-9)) @ S
	T = len(F); a, b, g = n + inv[:T], n + inv[T:2 * T], n + inv[2 * T:]; return S, np.concatenate([np.stack([F[:, 0], a, g], 1), np.stack([a, F[:, 1], b], 1), np.stack([g, b, F[:, 2]], 1), np.stack([a, b, g], 1)])
def normals(p, f):
	n = np.zeros_like(p); c = np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]])
	for k in range(3): np.add.at(n, f[:, k], c)
	return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
def smooth(p, f, k, it, lam=.5):
	e = np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]); e = np.concatenate([e, e[:, ::-1]])
	for _ in range(it):
		s = np.zeros_like(p); c = np.zeros(len(p)); np.add.at(s, e[:, 0], p[e[:, 1]]); np.add.at(c, e[:, 0], 1); m = c > 0; q = p.copy(); q[m] = p[m] + (s[m] / c[m, None] - p[m]) * lam * k[m, None]; p = q
	return p
def occl(p, n, f, rays, far):
	m = RayMeshIntersector(trimesh.Trimesh(p, f, process=False)); R = np.random.default_rng(1); r = np.zeros(len(p))
	for k in range(rays): d = R.normal(size=p.shape); d /= np.linalg.norm(d, axis=1, keepdims=True); d = d + n * 1.02; d /= np.linalg.norm(d, axis=1, keepdims=True); hit, ri = m.intersects_id(p + n * far, d, multiple_hits=False, return_locations=False); r[ri] += 1
	return 1 - r / rays
def lod(b): return lambda W, nm: sum(W[:, i] for i, x in enumerate(nm) if any(x.startswith(y) for y in b))
LEG = ('Front', 'Back', 'FF', 'IK'); 

def horn(root, dirs, r, seg=10):          # a curved tapering point: its middle line, how thick
	P = np.array(dirs, float); n = len(P); T = np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True); up = np.array([.3, .1, .9]); v, f = [], []
	for i in range(n):
		a = np.cross(T[i], up); a /= np.linalg.norm(a); b = np.cross(T[i], a); rr = r * (1 - (i / (n - 1)) ** 1.4 * .97)
		for k in range(seg): t = 2 * np.pi * k / seg; v.append(P[i] + (a * np.cos(t) + b * np.sin(t)) * rr)
	for i in range(n - 1):
		for k in range(seg): a, b, c, d = i * seg + k, i * seg + (k + 1) % seg, (i + 1) * seg + (k + 1) % seg, (i + 1) * seg + k; f += [[a, b, c], [a, c, d]]
	v = np.array(v); f = np.array(f); m = trimesh.Trimesh(v, f, process=False)
	c = v.mean(0); nn = normals(v, f); 
	if ((v - P[np.repeat(np.arange(n), seg)]) * nn).sum() < 0: f = f[:, ::-1]
	return v, f
def curve(a, b, c, n=9): t = np.linspace(0, 1, n)[:, None]; a, b, c = map(np.array, (a, b, c)); return a * (1 - t) ** 2 + 2 * b * t * (1 - t) + c * t * t

def make(name):
	wolf = name in ('hound', 'stalker'); V, W, F, Q, nm = load('Wolf' if wolf else 'Bull')
	if name in ('boar', 'tusker'): k = Q != 'Horns'; F, Q = F[k], Q[k]
	one = {q: np.zeros(len(V)) for q in set(Q)}
	for q in one: np.maximum.at(one[q], F[Q == q].ravel(), 1)
	# finer, without shrinking: what the rounding takes off is put on first
	S1, F1 = loop(len(V), F); S2, F2 = loop(S1.shape[0], F1); S = S2 @ S1; Q2 = np.tile(np.tile(Q, 4), 4); lim = (S @ V)[:len(V)]; V2 = V + (V - lim) * .8; p = S @ V2; W = S @ W; part = {q: S @ one[q] for q in one}; F = F2
	n = normals(p, F); B = lambda *b: sum(W[:, i] for i, x in enumerate(nm) if any(x.startswith(y) for y in b)); leg = np.clip(B(*LEG), 0, 1); head = B('Head', 'Ear'); neck = B('Neck'); tail = B('Tail'); body = np.clip(1 - leg - head - tail - neck, 0, 1); x, y, z = p.T; extra = []          # extra: [points, faces, bone, colour, roughness]
	hb = 'Head'
	if wolf:
		st = name == 'stalker'
		# starved: up under the loins, ribs, the row of its spine, hips and shoulder blades
		tk = body * bump(z, -.3, .45) * ss(1.75, 1.3, y); p[:, 1] += tk * .2; p[:, 0] *= 1 - .16 * body * bump(z, -.25, .4)
		rib = np.sin((z + (y - 1.6) * .35) * 2 * np.pi / .155) * bump(z, .42, .36) * bump(y, 1.62, .27) * body * ss(.1, .22, np.abs(x)); p += n * (rib * .032)[:, None]
		kn = np.maximum(0, np.sin(z * 2 * np.pi / .15)) * bump(x, 0, .05) * ss(.3, .8, n[:, 1]) * (body + .6 * neck); p += n * (kn * .035)[:, None]
		for s in (-1, 1): p += n * (.05 * g3(p, [s * .2, 2.13, .92], [.12, .13, .16]) + .05 * g3(p, [s * .2, 2.12, -.72], [.11, .1, .16]) - .05 * g3(p, [s * .3, 1.85, .72], [.12, .2, .09]) - .045 * g3(p, [s * .32, 1.8, -.35], [.12, .18, .1]))[:, None]
		# lean legs with joints in them
		for s in (-1, 1):
			for (cy, cz) in ((.98, .82), (.14, 1.05), (.85, -1.22), (.2, -1.05)): p += n * (.022 * g3(p, [s * .3, cy, cz], [.3, .09, .16]))[:, None]
		thin = leg * ss(1.2, .8, y) * ss(.12, .25, y); p -= n * (.018 * thin)[:, None]
		# the face: longer, sunk under the eyes and along the muzzle, the brow heavy; ears torn
		p[:, 2] += head * ss(2.05, 2.5, z) * .1; p -= n * (.03 * sum(g3(p, [s * .16, 2.12, 2.22], [.07, .06, .14]) for s in (-1, 1)))[:, None]; p += n * (.03 * sum(g3(p, [s * .17, 2.36, 2.08], [.08, .04, .08]) for s in (-1, 1)))[:, None]
		p[:, 1] -= tail * ss(-1.1, -2.6, z) * .55; p[:, 1] -= (tail * ss(2.0, 1.6, p[:, 1]) * 0); c_ = np.array([0, 2.0, 0]); th = tail * ss(-1.15, -1.5, z); p[:, 0] *= 1 - .35 * th; p[:, 1] += th * (np.interp(z, [-3, -2, -1.2], [1.45, 1.8, 1.98]) - p[:, 1]) * .45
		p += n * ((fbm(p, 5, 3, 3) - .5) * .05 * (body + neck * .8 + leg * .3) + (fbm(p, 17, 2, 8) - .5) * .018 * (1 - head * .6))[:, None]
		if st:      # the stalker: a ridge of bone spurs broken out through the back, and growths
			R = np.random.default_rng(5)
			for k, zz in enumerate(np.linspace(1.45, -.95, 13)):
				i = np.argmax(np.where((np.abs(p[:, 2] - zz) < .06) & (np.abs(p[:, 0]) < .08), p[:, 1], -9)); o = p[i]; h = (.2 + .13 * np.sin(k / 12 * np.pi)) * R.uniform(.75, 1.2); extra.append([*horn(0, curve(o - [0, .05, 0], o + [0, h * .6, -.02], o + [R.uniform(-.04, .04), h, -h * .7]), .036), i, (.3, .26, .19), .5])
			for c, r, h in (([.33, 1.95, .55], .13, .07), ([-.3, 1.75, -.7], .12, .07), ([.2, 2.2, 1.35], .1, .05), ([-.26, 2.02, .1], .11, .05)): p += n * (h * g3(p, c, [r] * 3))[:, None]
		# the teeth it can't cover any more
		m = trimesh.Trimesh(p, F, process=False); R = np.random.default_rng(4)
		for s in (-1, 1):
			for k, zz in enumerate(np.linspace(2.5, 2.12, 8)):
				for up in (0, 1):
					yy = 1.985 + (zz - 2.3) * .06; loc, ri, _ = RayMeshIntersector(m).intersects_location([[s * 1.0, yy, zz]], [[-s, 0, 0]], multiple_hits=False)
					if len(loc) == 0: continue
					o = loc[0] - [s * .012, 0, 0]; big = (.105 if not up else .085) if k == 1 else .04 * R.uniform(.7, 1.2); d = 1 if up else -1; o = o + [0, -d * .012, (.022 if up else 0)]; extra.append([*horn(0, curve(o, o + [s * .012, d * big * .5, .01], o + [s * .004, d * big, -.012], 4), .014 if k == 1 else .0095, 5), 'Head', (.5, .42, .27), .4])
	else:
		boar = name != 'ox'
		if boar:
			# the bull made into a boar: a wedge of a head hung low, a mountain of shoulder, narrow behind, short in the neck
			t = ss(4.2, 5.0, z) * head; hw_ = np.clip(head + neck * ss(2.9, 3.8, z), 0, 1); c0 = np.array([0, 3.35, 3.5])
			big = c0 + (p - c0) * np.array([1.5, 1.38, 1.34]); p = p + (big - p) * hw_[:, None]; p[:, 1] -= hw_ * .62 + t * .2; p[:, 2] += t * .28; p[:, 0] *= 1 - .3 * t
			sz = ss(4.6, 5.9, p[:, 2]) * head; cy = np.interp(p[:, 2], [4.4, 5.9], [2.75, 2.2]); p[:, 1] = p[:, 1] + (cy + (p[:, 1] - cy) * .74 - p[:, 1]) * sz
			hump = bump(z, 1.9, 1.5) * ss(2.6, 4.0, y) * (body + neck * .8 + leg * .4); p[:, 1] += hump * .5; p[:, 0] *= 1 + .1 * bump(z, 1.6, 1.3) * (body + leg * .3) - .16 * bump(z, 1.9, 1.6) * ss(3.8, 4.9, p[:, 1])
			p[:, 1] += (bump(z, -.6, .9) * ss(2.6, 1.7, y) * body) * .28; p[:, 0] *= 1 - .12 * ss(-.6, -2.2, z) * (1 - tail)
			p[:, 1] -= ss(-1.2, -2.9, z) * ss(2.6, 3.8, y) * .35 * (1 - tail); thin = leg * ss(1.9, 1.3, y) * ss(.35, .6, y); p -= n * (.05 * thin)[:, None]
			th = tail; p[:, 0] *= 1 - .45 * th
		else:
			# the ox: worn to the frame: ribs, hips like coat hooks, a dewlap
			p[:, 1] += bump(z, -.9, .7) * ss(2.4, 1.7, y) * body * .3
			for s in (-1, 1): p += n * (.12 * g3(p, [s * .62, 3.75, -1.7], [.25, .2, .3]) + .08 * g3(p, [s * .5, 3.8, 1.75], [.25, .3, .3]) - .1 * g3(p, [s * .8, 3.2, -1.1], [.3, .4, .28]))[:, None]
			p[:, 1] -= neck * bump(x, 0, .22) * ss(3.0, 2.4, y) * .3
		x, y, z = p.T; n = normals(p, F)
		rib = np.sin((z + (y - 2.6) * .3) * 2 * np.pi / .36) * bump(z, .1, .8) * bump(y, 2.75, .55) * body * ss(.4, .7, np.abs(x)); p += n * (rib * (.075 if not boar else .03))[:, None]
		kn = np.maximum(0, np.sin(z * 2 * np.pi / .34)) * bump(x, 0, .1) * ss(.3, .8, n[:, 1]) * body; p += n * (kn * (.05 if not boar else .02))[:, None]
		p += n * ((fbm(p, 2.4, 3, 3) - .5) * .13 * (body + neck * .8 + leg * .4) + (fbm(p, 8, 2, 8) - .5) * .045)[:, None]
		if boar:
			o = p[(head > .5)]; g = 1.0 if name == 'boar' else 1.75
			for s in (-1, 1):
				m = RayMeshIntersector(trimesh.Trimesh(p, F, process=False))
				for zz, fy, L, rr in ((5.5, .36, .62, .085), (5.2, .42, .32, .07)):
					nr = (np.abs(p[:, 2] - zz) < .09) & (head > .5); lo_, hi_ = p[nr, 1].min(), p[nr, 1].max(); yy = lo_ + (hi_ - lo_) * fy; loc, ri, _ = m.intersects_location([[s * 3., yy, zz]], [[-s, 0, 0]], multiple_hits=False)
					if len(loc) == 0: continue
					q = loc[0] - [s * .1, 0, 0]; L2 = L * (g if L > .5 else 1.1); extra.append([*horn(0, curve(q, q + [s * L2 * .75, L2 * .1, L2 * .35], q + [s * L2 * .5, L2 * 1.05, L2 * .12 if name == 'boar' else -L2 * .05]), rr * (1 + .5 * (g - 1))), 'Head', (.42, .34, .2), .42])
			if name == 'tusker':      # what others have left in him: rebar, a broken spear, a road sign's post
				for (cx, cz, dx, dz, L, rr) in ((.35, .4, .25, -.35, 1.25, .045), (-.45, 1.9, -.4, -.2, .95, .05), (-.15, -.6, .1, -.6, .7, .035)):
					i = np.argmax(np.where((np.abs(p[:, 0] - cx) < .15) & (np.abs(p[:, 2] - cz) < .15), p[:, 1], -9)); o = p[i]; d = np.array([dx, 1, dz]); d /= np.linalg.norm(d); v, f = horn(0, [o - d * .25 + d * t for t in np.linspace(0, L + .25, 6)], rr, 6); k = np.repeat(np.arange(6), 6); v = o - d * .25 + d * np.linspace(0, L + .25, 6)[k][:, None] + (v - (o - d * .25 + d * np.linspace(0, L + .25, 6)[k][:, None])) / np.maximum(1 - (k / 5) ** 1.4 * .97, .03)[:, None] * 1; extra.append([v, f, i, (.13, .05, .02), .8])
	n = normals(p, F); ao = occl(p, n, F, 40, .01 if wolf else .02); x, y, z = p.T
	U = 1.0 if wolf else .52; q = p * U; mot = fbm(q, 2.2, 4, 50); fine = fbm(q, 14, 3, 51); mix = lambda a, b, k: a + (np.array(b) - a) * np.clip(k, 0, 1)[:, None]; H = y.max()
	eye = sum(part[k] for k in part if k.startswith('Eye')); nose = sum(part[k] for k in part if k in ('Nose', 'Muzzle')); hoof = part.get('Hooves', 0 * x); hornp = part.get('Horns', 0 * x)
	C = {'hound': ((.135, .105, .072), (.055, .043, .032), (.23, .185, .13)), 'stalker': ((.045, .04, .037), (.018, .016, .016), (.12, .1, .082)), 'ox': ((.14, .095, .062), (.065, .046, .033), (.24, .18, .12)), 'boar': ((.13, .092, .062), (.062, .046, .034), (.25, .195, .135)), 'tusker': ((.12, .07, .046), (.055, .036, .027), (.23, .165, .11))}[name]
	top = ss(.55, .8, y / H) if wolf else ss(.5, .78, y / H); c = mix(np.tile(np.array(C[0]), (len(p), 1)), C[1], top * (.55 + mot * .6)); c = mix(c, C[2], ss(.1, -.6, n[:, 1]) * .55 + ss(.55, .75, mot) * .35 + (neck * .3 if wolf else 0))
	mg = {'hound': .56, 'stalker': .42, 'ox': .62, 'boar': .72, 'tusker': .56}[name]; bare = ss(mg, mg + .07, fbm(q, 1.7, 4, 9) + .1 * leg * (1 if wolf else .4) - .12 * neck); bare = np.maximum(bare, ss(.45, .9, nose)); face = head * ss(2.2 if wolf else (5.2 if name != 'ox' else 4.7), 2.45 if wolf else (5.8 if name != 'ox' else 5.0), z); bare = np.maximum(bare, face * .75)
	sk = np.tile(np.array((.19, .125, .105) if name != 'stalker' else (.1, .075, .072)), (len(p), 1)); sk = mix(sk, (.09, .055, .05), ss(.45, .65, fine)); sk = mix(sk, (.26, .09, .07), ss(.6, .72, fbm(q, 6, 3, 33)) * .8); c = mix(c, sk, bare)
	if wolf: mo = head * ss(1.98 + .1, 1.98, y) * ss(1.95, 2.15, z); c = mix(c, (.07, .012, .008), mo * ss(.35, .6, fbm(q, 9, 3, 71)) * .95); lip = head * np.exp(-((y - (1.985 + (z - 2.3) * .06)) / .022) ** 2) * ss(2.0, 2.1, z); c = mix(c, (.02, .008, .007), lip)
	scar = ss(.022, .0, np.abs((q[:, 2] * .8 + q[:, 1] * .55 + noise(q, 3, 2) * .14) % .72 - .36)) * ss(.6, .68, noise(q, 2.1, 12)) * (name in ('tusker', 'hound', 'ox')); c = mix(c, (.3, .17, .15), scar * .8); bare = np.maximum(bare, scar)
	c = mix(c, (.1, .072, .045), ss(.32, .05, y / H) * .65 * (1 - hoof)); c = mix(c, (.012, .01, .009), np.maximum(ss(.4, .7, nose), 0)); c = mix(c, (.03, .024, .018), ss(.4, .6, hoof)); c = mix(c, (.2, .15, .09), ss(.4, .6, hornp)); c = mix(c, (.015, .012, .01), ss(.4, .6, hornp) * ss(.6, .9, fine)); c *= (.3 + .7 * ao)[:, None] * (.82 + .36 * fine)[:, None]
	glow = np.zeros(len(p)); sores = {'stalker': .765, 'tusker': .785}.get(name)
	if sores: glow = ss(sores, sores + .05, fbm(q, 5.5, 3, 90) + .06 * bare) * (1 - head)
	ek = ss(.35, .6, eye); c = mix(c, {'hound': (.55, .33, .06), 'stalker': (.5, .75, .3), 'ox': (.02, .015, .01), 'boar': (.12, .03, .01), 'tusker': (.5, .5, .46)}[name], ek); glow = np.maximum(glow, ek * {'hound': .1, 'stalker': .8, 'tusker': .12}.get(name, 0)); rough = np.where(ek > .5, .1, np.where(nose > .5, .3, .92 - .42 * bare - .3 * ss(.4, .6, hoof + hornp)))
	bw = np.clip(bare + ek + ss(.4, .6, hoof + hornp + nose), 0, 1)
	A = [p, n, np.concatenate([np.sqrt(np.clip(c, 0, 1)), glow[:, None]], 1), np.concatenate([q, bw[:, None]], 1), W, F, rough]
	for v, f, b, col, ro in extra:
		k = len(A[0]); w = np.zeros((len(v), W.shape[1])); w[:] = W[b] if not isinstance(b, str) else np.eye(W.shape[1])[nm.index(b)]; cc = np.array(col) * (.65 + .5 * fbm(v * U, 12, 2, 3))[:, None]; t = np.linspace(.45, 1.1, len(v))[:, None]
		A = [np.concatenate([A[0], v]), np.concatenate([A[1], normals(v, f)]), np.concatenate([A[2], np.concatenate([np.sqrt(np.clip(cc * t, 0, 1)), np.zeros((len(v), 1))], 1)]), np.concatenate([A[3], np.concatenate([v * U, np.ones((len(v), 1))], 1)]), np.concatenate([A[4], w]), np.concatenate([A[5], f + k]), np.concatenate([A[6], np.full(len(v), ro)])]
	# ---- the hair: tufts lying back along the body like shingles
	R = np.random.default_rng(3); ar = np.linalg.norm(np.cross(p[F[:, 1]] - p[F[:, 0]], p[F[:, 2]] - p[F[:, 0]]), axis=1); hk = 1 - np.clip(bw * 1.3, 0, 1); den = (hk * (1 - .75 * ss(.35, .15, y / H)) * (1 - .92 * head * (ss(2.0, 2.2, z) if wolf else ss(4.4, 5.0, z))) + 0) * (1 + 1.2 * neck + .9 * tail * wolf); pr = ar * den[F].mean(1); N = {'hound': 950, 'stalker': 700, 'ox': 1100, 'boar': 1700, 'tusker': 2000}[name]
	t = R.choice(len(F), N, p=pr / pr.sum()); b = R.dirichlet((1, 1, 1), N); at = lambda a: (a[F[t]] * b[..., None]).sum(1); o, nn, cc, w, qq = at(p), at(n), at(c), at(W), at(q); nn /= np.linalg.norm(nn, axis=1, keepdims=True); yy = o[:, 1] / H; lg = at(leg[:, None])[:, 0]; nk = at(neck[:, None])[:, 0]; tl = at(tail[:, None])[:, 0]
	fl = np.stack([R.normal(0, .18, N), -.45 - .7 * lg + R.normal(0, .15, N), -1 + .6 * lg + R.normal(0, .1, N)], 1); fl -= nn * (fl * nn).sum(1, keepdims=True); fl /= np.linalg.norm(fl, axis=1, keepdims=True); lift = {'hound': .3, 'stalker': .22, 'ox': .25, 'boar': .26, 'tusker': .28}[name] + .25 * nk * wolf
	d = fl + nn * (lift * R.uniform(.6, 1.3, N))[:, None]; ln = {'hound': .19, 'stalker': .15, 'ox': .27, 'boar': .27, 'tusker': .27}[name] * R.uniform(.7, 1.25, N) * (1 - .4 * lg) * (1 + .5 * nk * wolf + .5 * tl * wolf); wd = ln * R.uniform(.75, 1.05, N)
	if name in ('boar', 'tusker'):       # the crest, stood up along the spine
		cr = np.exp(-(o[:, 0] / .16) ** 2) * ss(-1.8, .3, o[:, 2]) * ss(.4, .8, nn[:, 1]); up = np.stack([R.normal(0, .15, N), np.ones(N), np.full(N, -.55)], 1); d = d * (1 - cr[:, None]) + up * cr[:, None]; ln *= 1 + 1.3 * cr
	d /= np.linalg.norm(d, axis=1, keepdims=True); sd = np.cross(d, nn); sd /= np.maximum(np.linalg.norm(sd, axis=1, keepdims=True), 1e-6); o = o - nn * (.012 / U); tip = o + d * ln[:, None]; col = np.sqrt(np.clip(cc * R.uniform(.85, 1.5, (N, 1)), 0, 1)); a = R.integers(0, 4, N) / 4.
	hv = np.stack([o - sd * wd[:, None] / 2, o + sd * wd[:, None] / 2, tip + sd * wd[:, None] / 2, tip - sd * wd[:, None] / 2], 1).reshape(-1, 3); hu = np.stack([np.stack([a + .01, np.ones(N)], 1), np.stack([a + .24, np.ones(N)], 1), np.stack([a + .24, np.zeros(N)], 1), np.stack([a + .01, np.zeros(N)], 1)], 1).reshape(-1, 2); hf = (np.arange(N)[:, None, None] * 4 + np.array([[0, 1, 2], [0, 2, 3]])).reshape(-1, 3)
	hn = np.repeat(nn * .8 + d * .2, 4, 0); hn /= np.linalg.norm(hn, axis=1, keepdims=True); hc = np.repeat(np.concatenate([col, np.zeros((N, 1))], 1), 4, 0); hc[0::4, 3] = hc[1::4, 3] = 0; hc[2::4, 3] = hc[3::4, 3] = 1; hw = np.repeat(w, 4, 0)
	return A, [hv, hn, hc, hu, hw, hf]

def tuft():
	W_, H_ = 1024, 256; a = np.zeros((H_ * 2, W_ * 2), np.uint8); s = np.zeros((H_ * 2, W_ * 2), np.uint8); R = np.random.default_rng(8)
	for k in range(4):
		for i in range(130):
			x0 = (k + .5 + R.normal(0, .15)) * 512; x1 = x0 + (x0 - (k + .5) * 512) * R.uniform(.2, 1.1) + R.normal(0, 26); x0, x1 = np.clip([x0, x1], k * 512 + 24, (k + 1) * 512 - 24); L = R.uniform(.45, .97) * (1 - .35 * abs(x1 - (k + .5) * 512) / 256); t = np.linspace(0, 1, 26); xs = x0 + (x1 - x0) * t ** 1.6 + np.sin(t * R.uniform(2, 5) + R.uniform(0, 6)) * 5; ys = 511 - t * L * 500; sh = int(R.uniform(110, 255))
			for j in range(25): w = max(1, int(round(9 * (1 - t[j]) ** .8))); cv2.line(a, (int(xs[j]), int(ys[j])), (int(xs[j + 1]), int(ys[j + 1])), 255, w, cv2.LINE_AA); cv2.line(s, (int(xs[j]), int(ys[j])), (int(xs[j + 1]), int(ys[j + 1])), int(sh * (.55 + .45 * t[j])), w, cv2.LINE_AA)
	a = cv2.resize(a, (W_, H_), interpolation=cv2.INTER_AREA); s = cv2.resize(s, (W_, H_), interpolation=cv2.INTER_AREA); s = np.where(a > 8, np.minimum(255, s.astype(float) * 255 / np.maximum(a, 8)), 150).astype(np.uint8); cv2.imwrite(f'{OUT}/tuft.png', np.dstack([s, s, s, a]))

if __name__ == '__main__':
	os.makedirs(OUT, exist_ok=True); tuft()
	for name in ('hound', 'stalker', 'ox', 'boar', 'tusker'):
		if ONLY and name not in ONLY: continue
		A, H = make(name); J = []
		with open(f'{OUT}/{name}.bin', 'wb') as o:
			def wts(W): t = np.argsort(-W, 1)[:, :4]; w = np.take_along_axis(W, t, 1); return t.astype('<i4'), (w / w.sum(1, keepdims=True)).astype('<f4')
			p, n, c, q, W, F, r = A; t, w = wts(W)
			for a in (p, n, c, q, r): o.write(np.ascontiguousarray(a).astype('<f4').tobytes())
			o.write(t.tobytes()); o.write(w.tobytes()); o.write(F[:, [0, 2, 1]].astype('<i4').tobytes()); J.append(['skin', len(p), F.size])
			p, n, c, u, W, F = H; t, w = wts(W)
			for a in (p, n, c, u): o.write(np.ascontiguousarray(a).astype('<f4').tobytes())
			o.write(t.tobytes()); o.write(w.tobytes()); o.write(F[:, [0, 2, 1]].astype('<i4').tobytes()); J.append(['fur', len(p), F.size])
		json.dump(J, open(f'{OUT}/{name}.json', 'w')); np.savez(f'{OUT}/{name}_view.npz', p=A[0], f=A[5], c=A[2]); print(name, J, A[0].min(0).round(2), A[0].max(0).round(2))
