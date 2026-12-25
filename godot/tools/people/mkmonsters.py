#!/usr/bin/env python3
"""Build 111: what's left of people: the husk, the Glow Brute that was Chief Engineer Abbott, and Mother Rust. Bodies from
MakeHuman's anatomical body, its shapes, joints and weights (all CC0 1.0), sculpted, put on the game's own skeleton in its
own standing pose, and painted here point by point.

  mkmonsters.py MAKEHUMAN_DATA SKEL_DIR OUT [name ...]
SKEL_DIR  skel_Male_Peasant.json, skel_Female_Peasant.json (tools/people/dump_skel.gd)
OUT       NAME.bin for tools/people/monsters_to_res.gd, NAME_a.png colour, NAME_n.png bumps, NAME_m.png (shade, rough, glow)
"""
import sys, os, json
import numpy as np, trimesh, cv2
from scipy.spatial import cKDTree
from trimesh.ray.ray_pyembree import RayMeshIntersector
D, Q, OUT = sys.argv[1:4]; ONLY = sys.argv[4:]
_c = {}
def T(n):
	if n not in _c:
		rows = [l.split() for l in open(f'{D}/targets/{n}.target') if l.strip() and l[0] != '#']
		d = np.zeros((19158, 3))
		if rows: a = np.array(rows, float); d[a[:, 0].astype(int)] = a[:, 1:4]
		_c[n] = d
	return _c[n]
def LR(n): f, g = n.rsplit('/', 1); return T(f'{f}/l-{g}') + T(f'{f}/r-{g}')
v0 = []; vt = []; F = {}; cur = None
for l in open(f'{D}/3dobjs/base.obj'):
	p = l.split()
	if not p: continue
	if p[0] == 'v': v0.append([float(x) for x in p[1:4]])
	elif p[0] == 'vt': vt.append([float(x) for x in p[1:3]])
	elif p[0] == 'g': cur = p[1]
	elif p[0] == 'f': F.setdefault(cur, []).append([[int(y) - 1 for y in x.split('/')[:2]] for x in p[1:]])
v0 = np.array(v0); vt = np.array(vt)
RIG = json.load(open(f'{D}/rigs/default.mhskel')); WT = json.load(open(f'{D}/rigs/default_weights.mhw'))['weights']
def joint(v, n): return v[RIG['joints'][n]].mean(0)

# ---------------------------------------------------------------- noise
def _h(i, s): i = i.astype(np.int64); n = (i[..., 0] * 73856093) ^ (i[..., 1] * 19349663) ^ (i[..., 2] * 83492791) ^ (s * 2654435); n = (n ^ (n >> 13)) * 1274126177; return ((n ^ (n >> 16)) & 0xffffff) / 16777215.0
def noise(p, f, s=0):
	q = p * f; i = np.floor(q); t = q - i; t = t * t * (3 - 2 * t); r = 0
	for a in (0, 1):
		for b in (0, 1):
			for c in (0, 1): r = r + _h(i + np.array([a, b, c]), s) * (t[..., 0] if a else 1 - t[..., 0]) * (t[..., 1] if b else 1 - t[..., 1]) * (t[..., 2] if c else 1 - t[..., 2])
	return r
def fbm(p, f, o=4, s=0): return sum(noise(p, f * 2 ** k, s + k) * .5 ** k for k in range(o)) / sum(.5 ** k for k in range(o))
def worley(p, f, s=0):          # nearest, next nearest
	q = p * f; i = np.floor(q); d1 = np.full(q.shape[:-1], 9.); d2 = d1.copy()
	for a in (-1, 0, 1):
		for b in (-1, 0, 1):
			for c in (-1, 0, 1):
				j = i + np.array([a, b, c]); o = np.stack([_h(j, s + 11), _h(j, s + 23), _h(j, s + 37)], -1); d = np.linalg.norm(j + o - q, axis=-1)
				d2 = np.where(d < d1, d1, np.minimum(d2, d)); d1 = np.minimum(d1, d)
	return d1, d2
def ss(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def ridge(x): return 1 - np.abs(2 * x - 1)

# ---------------------------------------------------------------- onto the game's bones
FING = ['thumb', 'index', 'middle', 'ring', 'pinky']
def target(b):
	s = '_l' if b.endswith('.L') else '_r'; k = b[:-2] if b[-2] == '.' else b
	if k.startswith('finger'): f, j = int(k[6]), int(k[8]); return [(f'{FING[f - 1]}_0{j}{s}', 1)]
	if k.startswith('toe'): return [('ball' + s, 1)]
	if k.startswith('metacarpal') or k == 'wrist': return [('hand' + s, 1)]
	return {'clavicle': [('clavicle' + s, 1)], 'shoulder01': [('clavicle' + s, .45), ('upperarm' + s, .55)], 'upperarm01': [('upperarm' + s, 1)], 'upperarm02': [('upperarm' + s, 1)], 'lowerarm01': [('lowerarm' + s, 1)], 'lowerarm02': [('lowerarm' + s, 1)],
		'upperleg01': [('thigh' + s, 1)], 'upperleg02': [('thigh' + s, 1)], 'lowerleg01': [('calf' + s, 1)], 'lowerleg02': [('calf' + s, 1)], 'foot': [('foot' + s, 1)], 'neck01': [('neck_01', 1)], 'neck02': [('neck_01', 1)], 'neck03': [('neck_01', .5), ('Head', .5)],
		'breast': [('spine_03', 1)], 'pelvis': [('pelvis', 1)]}.get(k) or ('SPINE' if k.startswith('spine') or k == 'root' else [('Head', 1)])
CH = {'pelvis': 'spine_01', 'spine_01': 'spine_02', 'spine_02': 'spine_03', 'spine_03': 'neck_01', 'neck_01': 'Head'}
for s in '_l', '_r':
	CH.update({'clavicle' + s: 'upperarm' + s, 'upperarm' + s: 'lowerarm' + s, 'lowerarm' + s: 'hand' + s, 'hand' + s: 'middle_01' + s, 'thigh' + s: 'calf' + s, 'calf' + s: 'foot' + s, 'foot' + s: 'ball' + s, 'ball' + s: 'ball_leaf' + s})
	for f in FING: CH.update({f'{f}_01{s}': f'{f}_02{s}', f'{f}_02{s}': f'{f}_03{s}', f'{f}_03{s}': f'{f}_04_leaf{s}'})
def arc(a, b):
	a = a / np.linalg.norm(a); b = b / np.linalg.norm(b); c = np.cross(a, b); d = a @ b; K = np.array([[0, -c[2], c[1]], [c[2], 0, -c[0]], [-c[1], c[0], 0]]); return np.eye(3) + K + K @ K / (1 + d)
def to_game(v, sex, thick):
	SK = json.load(open(f'{Q}/skel_{sex}_Peasant.json'))['bones']; ix = {b[0]: i for i, b in enumerate(SK)}; G = {b[0]: np.array(b[2]) for b in SK}
	J = lambda n: joint(v, n + '____head')
	pel, nek, hed = J('root'), J('neck01'), J('head'); S = {'pelvis': pel, 'neck_01': nek, 'Head': hed}
	gy = lambda b: (G[b][1] - G['pelvis'][1]) / (G['neck_01'][1] - G['pelvis'][1])
	sp = [pel] + [J(f'spine0{k}') for k in (4, 3, 2, 1)] + [nek]; hy = np.array([q[1] for q in sp])
	for b in ('spine_01', 'spine_02', 'spine_03'): y = pel[1] + gy(b) * (nek[1] - pel[1]); S[b] = np.array([0, y, np.interp(y, hy, [q[2] for q in sp])])
	for s, m in (('_l', '.L'), ('_r', '.R')):
		S.update({'clavicle' + s: J('clavicle' + m), 'upperarm' + s: J('upperarm01' + m), 'lowerarm' + s: J('lowerarm01' + m), 'hand' + s: J('wrist' + m), 'thigh' + s: J('upperleg01' + m), 'calf' + s: J('lowerleg01' + m), 'foot' + s: J('foot' + m), 'ball' + s: J('toe2-1' + m), 'ball_leaf' + s: joint(v, 'toe2-3' + m + '____tail')})
		for f, F_ in enumerate(FING):
			for k in (1, 2, 3): S[f'{F_}_0{k}{s}'] = J(f'finger{f + 1}-{k}{m}')
			S[f'{F_}_04_leaf{s}'] = joint(v, f'finger{f + 1}-3{m}____tail')
	k0 = (G['Head'][1] - G['foot_l'][1]) / (hed[1] - J('foot.L')[1])      # its size to the skeleton's
	A = {}
	for b in G:
		if b not in S or b == 'root': continue
		if b in CH and CH[b] in S:
			a, g = S[CH[b]] - S[b], G[CH[b]] - G[b]
			if b.startswith('clavicle') or b.startswith('foot') or b in ('pelvis',) or b.startswith('spine') or b == 'neck_01': R = np.eye(3)
			else: R = arc(a, g)
			ax = a / np.linalg.norm(a); lk = np.linalg.norm(g) / np.linalg.norm(a); t = k0 * thick.get(b.rstrip('lr').rstrip('_') if b[-2] == '_' else b, 1.0)
			if b.startswith(('foot', 'clavicle')): lk = t
			M = R @ (t * np.eye(3) + (lk - t) * np.outer(ax, ax))
		else: M = k0 * thick.get(b, 1.0) * np.eye(3)
		A[b] = (M, G[b] - M @ S[b])
	# whose each point is
	W = np.zeros((len(v), 65)); spw = np.zeros(len(v))
	for b, L in WT.items():
		if not L: continue
		t = target(b); a = np.array(L); i = a[:, 0].astype(int)
		if t == 'SPINE': spw[i] += a[:, 1]
		else:
			for n, k in t: W[i, ix[n]] += a[:, 1] * k
	sy = np.array([S[b][1] for b in ('pelvis', 'spine_01', 'spine_02', 'spine_03')]); mid = (sy + np.append(sy[1:], nek[1])) / 2
	for k, b in enumerate(('pelvis', 'spine_01', 'spine_02', 'spine_03')):
		w = np.interp(v[:, 1], mid, np.eye(4)[k]); W[:, ix[b]] += spw * w
	W[W.sum(1) == 0, ix['Head']] = 1
	W /= W.sum(1, keepdims=True)
	o = np.zeros_like(v)
	for b, (M, t) in A.items():
		w = W[:, ix[b]]; k = w > 0; o[k] += (v[k] @ M.T + t) * w[k, None]
	return o, W, ix, G

# ---------------------------------------------------------------- meshes
def tri(q): return [[q[0], q[1], q[2]], [q[0], q[2], q[3]]] if len(q) == 4 else [q]
def part(*g): return np.array([t for n in g for f in F[n] for t in tri(f)])          # triangles of [point, picture point]
def normals(p, f):
	n = np.zeros_like(p); c = np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]])
	for k in range(3): np.add.at(n, f[:, k], c)
	return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
def smooth(p, f, k, it=1, lam=.5):        # points in k drawn towards their neighbours
	e = np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]); e = np.concatenate([e, e[:, ::-1]])
	for _ in range(it):
		s = np.zeros_like(p); c = np.zeros(len(p)); np.add.at(s, e[:, 0], p[e[:, 1]]); np.add.at(c, e[:, 0], 1); m = c > 0; q = p.copy(); q[m] = p[m] + (s[m] / c[m, None] - p[m]) * lam * k[m, None]; p = q
	return p
def occl(p, n, f, rays=48, far=.45):
	m = RayMeshIntersector(trimesh.Trimesh(p, f, process=False)); R = np.random.default_rng(1); r = np.zeros(len(p))
	for k in range(rays):
		d = R.normal(size=p.shape); d /= np.linalg.norm(d, axis=1, keepdims=True); d = d + n * 1.02; d /= np.linalg.norm(d, axis=1, keepdims=True)
		hit, ri = m.intersects_id(p + n * .004, d, multiple_hits=False, return_locations=False); r[ri] += 1
	return 1 - r / rays
# what's under each spot of the picture
def raster(uv, tris, H, *attr):
	st = np.concatenate(attr, 1).astype(np.float32); O = np.zeros((H, H, st.shape[1]), np.float32); C = np.zeros((H, H), bool)
	P = uv * [H, -H] + [0, H]
	for t in tris:
		a, b, c = P[t[:, 1]]; lo = np.floor(np.minimum(np.minimum(a, b), c) - 1).astype(int).clip(0, H - 1); hi = np.ceil(np.maximum(np.maximum(a, b), c) + 1).astype(int).clip(0, H - 1); e = (b - a)[0] * (c - a)[1] - (b - a)[1] * (c - a)[0]
		if abs(e) < 1e-9: continue
		x, y = np.meshgrid(np.arange(lo[0], hi[0] + 1), np.arange(lo[1], hi[1] + 1)); q = np.stack([x + .5 - a[0], y + .5 - a[1]], -1)
		u = (q[..., 0] * (c - a)[1] - q[..., 1] * (c - a)[0]) / e; w = ((b - a)[0] * q[..., 1] - (b - a)[1] * q[..., 0]) / e; m = (u > -.12) & (w > -.12) & (u + w < 1.12)
		if not m.any(): continue
		s = st[t[:, 0]]; val = s[0] + u[m][:, None] * (s[1] - s[0]) + w[m][:, None] * (s[2] - s[0]); yy, xx = y[m], x[m]; inn = (u[m] >= 0) & (w[m] >= 0) & (u[m] + w[m] <= 1); k = inn | ~C[yy, xx]; O[yy[k], xx[k]] = val[k]; C[yy[k], xx[k]] |= inn[k]
	return O, (np.abs(O).sum(-1) > 0)
def bleed(i, m):
	k = m.astype(np.uint8); o = i.copy()
	for _ in range(12):
		b = cv2.blur(o * k[..., None], (3, 3)); w = cv2.blur(k.astype(np.float32), (3, 3)); f = (k == 0) & (w > 0); o[f] = b[f] / w[f][:, None]; k[f] = 1
	o[k == 0] = o[k > 0].mean(0); return o

BODY = part('body'); EYES = part('helper-l-eye', 'helper-r-eye'); TEETH = part('helper-upper-teeth', 'helper-lower-teeth'); TONGUE = part('helper-tongue')
def blend(L): return v0 + sum(T(n) * k if '|' not in n else LR(n.replace('|', '')) * k for n, k in L.items())

M = 'macrodetails/'; E_ = 'expression/units/caucasian/'
def mac(sex, age, mus, wei, k=1.0): return {f'{M}universal-{sex}-{age}-{mus}muscle-{wei}weight': k}
SPEC = {
	'husk': dict(sex='Male', mix={f'{M}caucasian-male-old': 1, **mac('male', 'old', 'min', 'min'), 'stomach/stomach-tone-incr': 1, 'torso/torso-muscle-pectoral-decr': 1, '|armslegs/hand-fingers-length-incr': .9, '|armslegs/hand-fingers-diameter-decr': 1,
		'|cheek/cheek-volume-decr': 1, '|cheek/cheek-bones-incr': 1, 'nose/nose-volume-decr': 1, 'nose/nose-scale-depth-decr': 1, E_ + 'mouth-open': .55, E_ + 'mouth-upward-retraction': .5, E_ + 'nasolabial-deepener' if os.path.exists(f'{D}/targets/{E_}nasolabial-deepener.target') else E_ + 'mouth-open': .2}, thick={'upperarm': .86, 'lowerarm': .84, 'thigh': .84, 'calf': .82, 'neck_01': .82, 'hand': 1.04}),
	'brute': dict(sex='Male', mix={f'{M}caucasian-male-young': 1, **mac('male', 'young', 'max', 'max'), '|armslegs/upperarm-shoulder-muscle-incr': 1, '|armslegs/upperarm-muscle-incr': 1, '|armslegs/lowerarm-muscle-incr': 1, 'torso/torso-muscle-dorsi-incr': 1, 'torso/torso-muscle-pectoral-incr': .8,
		'|cheek/cheek-volume-incr': .5, 'chin/chin-jaw-drop-incr': .6, 'nose/nose-volume-decr': .8, E_ + 'mouth-open': .5, E_ + 'mouth-upward-retraction': .6}, thick={'upperarm': 1.42, 'lowerarm': 1.38, 'hand': 1.2, 'spine_03': 1.24, 'spine_02': 1.2, 'spine_01': 1.16, 'clavicle': 1.25, 'neck_01': 1.45, 'thigh': 1.18, 'calf': 1.12, 'pelvis': 1.12, 'foot': 1.15}),
	'rustqueen': dict(sex='Female', mix={f'{M}caucasian-female-old': .7, f'{M}caucasian-female-young': .3, **mac('female', 'old', 'max', 'max', .75), **mac('female', 'young', 'max', 'max', .25), '|armslegs/upperarm-shoulder-muscle-incr': 1, '|armslegs/upperarm-muscle-incr': .8, '|armslegs/lowerarm-muscle-incr': .9,
		'chin/chin-width-incr': .8, '|cheek/cheek-volume-incr': .4}, thick={'upperarm': 1.3, 'lowerarm': 1.26, 'hand': 1.15, 'spine_03': 1.16, 'spine_02': 1.16, 'spine_01': 1.14, 'clavicle': 1.15, 'neck_01': 1.2, 'thigh': 1.14, 'calf': 1.12, 'pelvis': 1.1, 'foot': 1.15}),
}
def g3(p, c, r): return np.exp(-((p - c) ** 2 / np.array(r) ** 2).sum(-1))

def sculpt(name, p, W, ix, G, f, n, used):
	"""the shape taken past what anatomy allows; p in the game's metres, standing with arms out, facing +z"""
	L = lambda b: W[:, ix[b + '_l']] + W[:, ix[b + '_r']]
	if name == 'husk':
		# starved: the belly gone in under the ribs, ribs and hip bones standing out, the spine a row of knots, thick joints on thin limbs
		tor = W[:, ix['spine_01']] + W[:, ix['spine_02']] + W[:, ix['spine_03']] * .9; fr = ss(-.2, .5, n[:, 2])
		p = p + np.array([0, 0, -1.])[None] * (.034 * tor * fr * np.exp(-((p[:, 1] - 1.12) / .11) ** 2))[:, None]
		rib = np.sin((p[:, 1] - np.abs(p[:, 0]) * .55 + np.maximum(p[:, 2], -.05) * .35) * 2 * np.pi / .034); band = ss(1.13, 1.2, p[:, 1]) * ss(1.42, 1.34, p[:, 1]) * tor * ss(.02, .06, np.abs(p[:, 0])) * (1 - .8 * ss(.1, .16, L('clavicle') + L('upperarm')))
		p = p + n * (rib * .0052 * band)[:, None]
		kn = np.maximum(0, np.sin(p[:, 1] * 2 * np.pi / .038)) * np.exp(-(p[:, 0] / .016) ** 2) * ss(-.3, -.8, n[:, 2]) * (tor + W[:, ix['neck_01']]); p = p + n * (.011 * kn)[:, None]
		for b in ('lowerarm_l', 'lowerarm_r', 'calf_l', 'calf_r', 'hand_l', 'hand_r'): p = p + n * (.009 * g3(p, G[b], (.045,) * 3))[:, None]
		nz = used[(W[used, ix['Head']] > .5) & (np.abs(p[used, 0]) < .012) & (np.abs(p[used, 1] - p[np.unique(EYES[:, :, 0]), 1].mean() + .036) < .016)]; nz = p[nz[np.argmax(p[nz, 2])]]; p = p + np.array([0, 0, -1.]) * (.026 * g3(p, nz, (.013, .02, .03)))[:, None]      # (no nose left)
		p[:, 0] *= 1 - (.1 * ss(1.5, 1.25, p[:, 1]) + .09 * np.exp(-((p[:, 1] - 1.0) / .09) ** 2)) * ss(.6, .85, p[:, 1]) * (1 - np.clip(L('hand') + L('lowerarm') + L('upperarm'), 0, 1))
		# growths: not many, and none the same
		for c, r, h in (((.13, 1.44, -.06), .06, .035), ((-.07, 1.3, -.13), .05, .03), ((-.1, 1.02, .02), .045, .022), ((.05, 1.71, -.08), .035, .02)): p = p + n * (h * g3(p, np.array(c), (r,) * 3))[:, None]
	if name == 'brute':
		# a hump over the neck, the head sunk before it; one arm and shoulder gone to growth; the belly a barrel
		p = p + (n * .5 + np.array([0, .55, -.45])) * (.17 * g3(p, np.array([.03, 1.5, -.17]), (.2, .12, .13)))[:, None]
		ch = used[(np.abs(p[used, 0]) < .2) & (p[used, 1] > 1.15) & (p[used, 1] < 1.42) & (p[used, 2] > .05)]; k_ = np.zeros(len(p)); k_[ch] = 1; p = smooth(p, f, k_, 14, .6)
		p = p + n * (.055 * g3(p, np.array([0, 1.12, .12]), (.2, .14, .16)))[:, None]
		R = np.random.default_rng(12); sw = np.zeros(len(p)); q0 = p.copy()
		sel = used[(W[used, ix['Head']] < .1) & (L('hand')[used] < .3)]
		for k in range(46):                    # lumps, thickest up the left arm, the shoulder and the hump
			i = R.choice(sel); c = p[i]; big = 1.0 if c[0] > .1 and c[1] > 1.2 else .55
			if c[0] < 0 and R.random() < .55: continue
			if c[2] > .1 and 1.2 < c[1] < 1.4: continue
			r = R.uniform(.022, .06) * (1.25 if big == 1 else .9); sw = np.maximum(sw, r * .66 * big * g3(q0, c, (r,) * 3))
		p = p + n * sw[:, None]
		p = p + n * ((.03 * ss(.2, .4, p[:, 0]) * ss(.8, .5, p[:, 0])) * L('upperarm') + .02 * W[:, ix['lowerarm_l']])[:, None]
	if name == 'rustqueen':
		p = p + n * (.03 * g3(p, np.array([0, 1.08, .1]), (.18, .12, .14)))[:, None]
	return p

def isin_(u, n): m = np.zeros(n, bool); m[u] = True; return m
def shell(p, n, W, f, keep, off, u=None):
	"""a layer over the body: the triangles whose points are all in `keep`, stood off it"""
	k = keep[f[:, :, 0]].all(1); t = f[k]; return p + n * off[:, None], t

def paint(name, H, uv, tris, p, n, ao, W, ix, G):
	"""its colour, bumps, and shade / roughness / glow, worked out where each spot of the picture is on the body"""
	L = lambda b: W[:, [ix[b + '_l'], ix[b + '_r']]].sum(1)
	reg = np.stack([W[:, ix['Head']], L('hand') + sum(W[:, i] for b, i in ix.items() if b[:4] in ('thum', 'inde', 'midd', 'ring', 'pink')), L('foot') + L('ball'), L('upperarm') + L('lowerarm'), L('thigh') + L('calf'), W[:, ix['spine_03']] + W[:, ix['spine_02']] + W[:, ix['spine_01']]], 1)
	# (which way the picture runs over the body)
	e1 = p[tris[:, 1, 0]] - p[tris[:, 0, 0]]; e2 = p[tris[:, 2, 0]] - p[tris[:, 0, 0]]; d1 = uv[tris[:, 1, 1]] - uv[tris[:, 0, 1]]; d2 = uv[tris[:, 2, 1]] - uv[tris[:, 0, 1]]; r = d1[:, 0] * d2[:, 1] - d1[:, 1] * d2[:, 0]; r = np.where(np.abs(r) < 1e-12, 1e-12, r)
	tg = (e1 * d2[:, 1:2] - e2 * d1[:, 1:2]) / r[:, None]; bt = (e2 * d1[:, 0:1] - e1 * d2[:, 0:1]) / r[:, None]; TV = np.zeros_like(p); BV = np.zeros_like(p)
	for k in range(3): np.add.at(TV, tris[:, k, 0], tg); np.add.at(BV, tris[:, k, 0], bt)
	O, ok = raster(uv, tris, H, p, n, ao[:, None], reg, TV, BV)
	P, N, A, R = O[..., :3], O[..., 3:6], O[..., 6], O[..., 7:13]; N = N / np.maximum(np.linalg.norm(N, axis=-1, keepdims=True), 1e-6)
	t = O[..., 13:16]; t = t - N * (t * N).sum(-1, keepdims=True); t /= np.maximum(np.linalg.norm(t, axis=-1, keepdims=True), 1e-6); b = np.cross(N, t); b *= np.sign((b * O[..., 16:19]).sum(-1, keepdims=True) + 1e-9)
	sh = lambda q: height(name, q, R, G)[0]
	h0, X = height(name, P, R, G); e = .0011; gx = (sh(P + t * e) - h0) / e; gy = (sh(P + b * e) - h0) / e
	nm = np.stack([-gx, -gy, np.ones_like(gx)], -1); nm /= np.linalg.norm(nm, axis=-1, keepdims=True)
	c, rough, glow = colour(name, P, N, A, R, h0, X, G)
	img = lambda q: (bleed(q.astype(np.float32), ok) * 255).clip(0, 255).astype(np.uint8)
	cv2.imwrite(f'{OUT}/{name}_a.png', img(np.clip(c, 0, 1) ** (1 / 2.2))[..., ::-1])
	cv2.imwrite(f'{OUT}/{name}_n.png', img(nm * .5 + .5)[..., ::-1])
	cv2.imwrite(f'{OUT}/{name}_m.png', img(np.stack([.25 + .75 * A, rough, glow], -1))[..., ::-1])

def height(name, p, R, G):
	head, hand, foot, arm, leg, tor = [R[..., k] for k in range(6)]
	# skin: creases over a finer net of them; veins like roots
	wr = p + .012 * np.stack([noise(p, 21, 3), noise(p, 21, 4), noise(p, 21, 5)], -1)
	d1, d2 = worley(wr, 210, 1); net = np.clip((d2 - d1) * 2.2, 0, 1); fold = ridge(fbm(p * [1, 2.6, 1], 15, 3, 9)); lines = ss(.78, .97, fold)
	va = ridge(fbm(wr, 9, 3, 31)); vein = ss(.93, .985, va) * (arm * 1.0 + leg * .7 + tor * .55 + head * .5 + hand * .6)
	h = net * .00032 - lines * .0011 + vein * .0021 + fbm(p, 90, 3, 41) * .0007
	X = {'vein': vein, 'lines': lines}
	if name == 'husk':
		s = fbm(p, 8.5, 4, 77) - .03 * head; torn = ss(.655, .685, s); edge = ss(.6, .65, s) - torn; ar = np.clip(arm * 1.4, 0, 1); q_ = p + .006 * noise(p, 40, 8)[..., None]; mus = (noise(q_ * [330, 26, 330], 1, 5) * (1 - ar) + noise(q_ * [26, 330, 330], 1, 5) * ar) * 2 - 1
		h = h * (1 - torn) - torn * (.0042 - mus * .00055) + edge * .0016; d, _ = worley(p + .01 * noise(p, 40, 4)[..., None], 62, 6); bl = ss(.42, .1, d) * ss(.6, .74, fbm(p, 7, 3, 88)); h = h + bl * .0026; X.update(torn=torn, edge=edge, bl=bl, mus=mus)
	if name == 'brute':
		a, b_ = worley(p + .02 * noise(p, 14, 9)[..., None], 15, 14); mask = ss(.56, .72, fbm(p, 3.9, 3, 21) + .2 * ss(.12, .4, p[..., 0]) + .13 * ss(1.35, 1.5, p[..., 1]) * ss(.05, -.1, p[..., 2]) - .3 * head - .06 * leg); crack = ss(.02 + .1 * noise(p, 13, 71), .0, b_ - a); crack = crack * mask
		plate = mask * ss(.05, .3, b_ - a); d, _ = worley(p, 46, 3); wart = ss(.4, .1, d) * ss(.4, .62, fbm(p, 7, 2, 66))
		h = h + plate * .0042 - crack * .0065 + wart * .004 + ss(.55, .8, fbm(p, 24, 3, 70)) * .0018; X.update(crack=crack, mask=mask, wart=wart, plate=plate)
	if name == 'rustqueen':
		sc = ss(.012, .0, np.abs((p[..., 0] * .8 + p[..., 1] * .6 + noise(p, 9, 2) * .03) % .21 - .1)) * ss(.62, .7, noise(p, 7, 12)); h = h + sc * .0022; X['scar'] = sc
	return h, X

def sock(c, p, G, k):          # the hollows round the eyes, and the lips and nose gone dark
	for e in G['_eyes']: c = c * (1 - k * np.exp(-(((p - e) / [.021, .017, .05]) ** 2).sum(-1)))[..., None]
	return c * (1 - k * .8 * np.exp(-(((p - G['_nose']) / [.009, .012, .03]) ** 2).sum(-1)))[..., None]
def colour(name, p, N, A, R, h, X, G):
	head, hand, foot, arm, leg, tor = [R[..., k] for k in range(6)]; mix = lambda a, b, k: a + (np.array(b) - a) * np.clip(k, 0, 1)[..., None]
	mot = fbm(p, 11, 4, 50); fine = fbm(p, 60, 3, 51); dirt = np.clip(1 - A, 0, 1); low = ss(.55, .05, p[..., 1])
	face = np.exp(-((p[..., 0]) / .07) ** 2) * head; nail = 0
	if name == 'husk':
		c = mix(np.broadcast_to(np.array([.235, .2, .142]), p.shape), (.155, .15, .105), ss(.4, .66, mot)); c = mix(c, (.3, .235, .17), ss(.5, .75, fine) * .6); c = mix(c, (.115, .075, .09), ss(.55, .75, fbm(p, 5, 3, 52)) * .6)
		c = mix(c, (.075, .07, .062), X['vein'] * .75); c = mix(c, (.06, .045, .035), X['lines'] * .5)
		c = mix(c, (.21, .09, .06), X['edge'] * .9); fl = np.stack([.115 + .07 * X['mus'], .03 + .024 * X['mus'], .022 + .018 * X['mus']], -1); c = c + (fl - c) * X['torn'][..., None]; c = mix(c, (.27, .2, .12), X['bl'] * .55)
		c = mix(c, (.05, .038, .028), ss(.1, .55, dirt) * .75 + low * .25 + hand * ss(.7, .82, np.abs(p[..., 0])) * .55)
		c = sock(c, p, G, .8); rough = .78 - .36 * X['torn'] - .22 * X['bl']; glow = np.clip(X['bl'] * .55 + X['torn'] * (.35 + .65 * ss(.45, .7, fbm(p, 22, 3, 90))) + X['vein'] * .4 + X['edge'] * .12, 0, 1)
	if name == 'brute':
		c = mix(np.broadcast_to(np.array([.17, .175, .115]), p.shape), (.1, .12, .085), ss(.38, .66, mot)); c = mix(c, (.26, .2, .14), ss(.5, .74, fine) * .55); c = mix(c, (.15, .075, .07), ss(.52, .72, fbm(p, 4.5, 3, 52)) * .7)
		c = mix(c, (.085, .078, .062), X['plate'] * .75); c = mix(c, (.05, .075, .045), X['vein'] * .6); c = mix(c, (.28, .23, .13), X['wart'] * .55); c = mix(c, (.03, .05, .015), X['crack'])
		c = mix(c, (.045, .036, .026), ss(.12, .6, dirt) * .7 + X['lines'] * .35 + low * .3); c = sock(c, p, G, .7); rough = .66 + .2 * X['plate'] - .3 * X['wart'] - .2 * X['crack']; glow = np.clip(X['crack'] * 1.0 + X['vein'] * X['mask'] * .35, 0, 1)
	if name == 'rustqueen':
		c = mix(np.broadcast_to(np.array([.36, .2, .135]), p.shape), (.28, .14, .095), ss(.4, .66, mot)); c = mix(c, (.42, .19, .14), ss(.03, .0, np.abs(p[..., 1] - 1.0) * 0 + 1 - head) * ss(.02, .09, p[..., 2]) * .25); c = mix(c, (.2, .09, .065), ss(.55, .75, fine) * .4)
		c = mix(c, (.45, .27, .22), X['scar'] * .7); c = mix(c, (.18, .1, .075), X['vein'] * .3); c = mix(c, (.07, .045, .032), ss(.08, .5, dirt) * .75 + X['lines'] * .3 + hand * .35 + ss(.5, .75, fbm(p, 13, 3, 93)) * .45); c = sock(c, p, G, .4); rough = .62 + .15 * mot; glow = np.zeros_like(rough)
	# sockets and lips go dark
	return c * (.9 + .2 * fine[..., None]), np.clip(rough, .15, 1), glow

def cloth(name, tag, H, uv, tris, p, n, ao, kind):
	"""the stuff over it: weave or leather or plate, with its holes in the alpha"""
	O, ok = raster(uv, tris, H, p, n, ao[:, None]); P, N, A = O[..., :3], O[..., 3:6], O[..., 6]
	fo = fbm(P * [1, .55, 1], 13, 3, 4); w = noise(P, 380, 1) * .5 + noise(P * [1, 3, 1], 420, 2) * .5; f = fbm(P, 9, 4, 5); g = fbm(P, 34, 3, 8); fold = np.sin(P[..., 1] * 34 + fbm(P, 5, 3, 15) * 16) * .5 + .5; mix = lambda a, b, k: a + (np.array(b) - a) * np.clip(k, 0, 1)[..., None]
	if kind == 'rag': base, lo, hem = (.085, .075, .06), (.035, .03, .026), .5
	if kind == 'coverall': base, lo, hem = (.2, .075, .024), (.05, .032, .02), .62
	if kind == 'leather': base, lo, hem = (.1, .055, .032), (.035, .022, .016), 0
	if kind == 'plate':
		c = mix(np.broadcast_to(np.array([.085, .078, .07]), P.shape), (.17, .058, .02), ss(.42, .62, f)); c = mix(c, (.075, .026, .013), ss(.48, .7, g) * .85); c = mix(c, (.24, .1, .035), ss(.62, .75, fbm(P, 90, 2, 19)) * ss(.45, .6, f) * .6); c = mix(c, (.17, .165, .16), ss(.955, .99, ridge(noise(P @ np.array([[.8, 0, .6], [.1, .2, .1], [-.6, 0, .8]]), 34, 3))) * ss(.55, .4, f) * .4)
		sm = np.minimum(np.abs((np.arctan2(P[..., 0], P[..., 2]) / .52 + .5) % 1 - .5) * .075, np.abs((P[..., 1] / .115) % 1 - .5) * .115); c = mix(c, (.02, .014, .01), ss(.0028, .0, sm)); rv = np.hypot(((np.arctan2(P[..., 0], P[..., 2]) / .13) % 1 - .5) * .022, (np.abs((P[..., 1] / .115) % 1 - .5) - .12) * .115); c = mix(c, (.2, .12, .07), ss(.0052, .004, rv)); rough = .45 + .42 * ss(.36, .56, f); h = fbm(P, 60, 3, 30) * .002; al = np.ones_like(f)
	else:
		c = mix(np.broadcast_to(np.array(base), P.shape), lo, ss(.4, .7, f) * .7 + ss(.56, .36, fo) * .55); c = c * (.8 + .4 * w)[..., None]; c = mix(c, (.05, .04, .03), ss(.1, .6, 1 - A) * .8 + ss(.5, .1, P[..., 1]) * .4); rough = np.full_like(f, .92 if kind != 'leather' else .6)
		# a hem that's been torn, and what the rest of it's caught on
		r = noise(P * [1, .25, 1], 46, 6) * .13 + noise(P * [1, .4, 1], 120, 7) * .05; hl = {'rag': .56, 'coverall': .36, 'leather': -1}[kind]; hl2 = hl + (np.maximum(0, P[..., 1] - .95) * 0); al = ss(0, .008, P[..., 1] - hl2 - r) * (1 - ss(.665, .675, fbm(P, 10, 3, 61) - .5 * np.exp(-((P[..., 1] - (.86 if name == 'brute' else .92)) / (.2 if name == 'brute' else .13)) ** 2))) if kind != 'leather' else np.ones_like(f)
		if kind == 'coverall': c = mix(c, (.55, .55, .5), ss(.004, .0, np.minimum(np.abs(P[..., 1] - .64), np.abs(P[..., 1] - .71)) - .014) * .5 * ss(.35, .5, f + .1))
	img = bleed(np.concatenate([np.clip(c * (.35 + .65 * A)[..., None], 0, 1) ** (1 / 2.2), rough[..., None]], -1).astype(np.float32), ok); cv2.imwrite(f'{OUT}/{name}_{tag}.png', (np.dstack([img[..., 2::-1], cv2.dilate(al.astype(np.float32) * ok, np.ones((3, 3)))]) * 255).clip(0, 255).astype(np.uint8))

def save(name, parts):
	"""parts: [tag, points, normals, uvs, weights, triangles, shade]"""
	J = []
	with open(f'{OUT}/{name}.bin', 'wb') as o:
		for tag, p, n, u, W, tr, ao in parts:
			key, inv = np.unique(tr.reshape(-1, 2), axis=0, return_inverse=True); i = inv.reshape(-1, 3); q = key[:, 0]
			top = np.argsort(-W[q], 1)[:, :4]; w = np.take_along_axis(W[q], top, 1); w /= w.sum(1, keepdims=True); nn = n[q]
			# (Godot winds the other way about)
			i = i[:, [0, 2, 1]]
			u_ = u[key[:, 1]] * [1, -1] + [0, 1]
			for a, d in ((p[q], '<f4'), (nn, '<f4'), (u_, '<f4'), (top, '<i4'), (w, '<f4'), (ao[q], '<f4'), (i, '<i4')): o.write(np.ascontiguousarray(a).astype(d).tobytes())
			J.append([tag, len(q), i.size]); print(name, tag, len(q), 'points', len(i), 'triangles', (p[q].max(0) - p[q].min(0)).round(2))
	json.dump(J, open(f'{OUT}/{name}.json', 'w'))

os.makedirs(OUT, exist_ok=True)
for name, S in SPEC.items():
	if ONLY and name not in ONLY: continue
	v = blend(S['mix']); p, W, ix, G = to_game(v, S['sex'], S['thick']); allf = np.concatenate([BODY, EYES, TEETH, TONGUE])[:, :, 0]; bf = BODY[:, :, 0]
	n = normals(p, bf); used = np.unique(bf); p = sculpt(name, p, W, ix, G, bf, n, used); n = normals(p, bf); nb = normals(p, allf); n[~np.isin(np.arange(len(p)), used)] = nb[~np.isin(np.arange(len(p)), used)]
	p[:, 1] -= p[used, 1].min(); ao = np.ones(len(p)); ao[used] = occl(p[used], n[used], np.searchsorted(used, bf)); ao = smooth(np.stack([ao] * 3, 1), bf, np.ones(len(p)), 1)[:, 0]
	ey = [p[np.unique(F_[:, :, 0])].mean(0) for F_ in (part('helper-l-eye'), part('helper-r-eye'))]; hd = (W[:, ix['Head']] > .5) & isin_(used, len(p)) & (np.abs(p[:, 0]) < .012); nz = p[np.where(hd & (np.abs(p[:, 1] - ey[0][1] + .035) < .02))[0]]; G['_eyes'] = ey; G['_nose'] = nz[np.argmax(nz[:, 2])]
	H = 2048 if name == 'brute' else 1024; paint(name, H, vt, BODY, p, n, ao, W, ix, G); P = [['skin', p, n, vt, W, BODY, ao]]
	er = np.concatenate([EYES]); P.append(['eyes', p, n, vt, W, er, ao]); P.append(['teeth', p, n, vt, W, TEETH, ao * .7 + .3])
	Ls = lambda b: W[:, [ix[b + '_l'], ix[b + '_r']]].sum(1); hips = W[:, ix['pelvis']] + Ls('thigh') + Ls('calf'); isb = np.isin(np.arange(len(p)), used)
	if name in ('husk', 'brute'):
		wob = noise(p, 14, 3) * .03
		if name == 'husk': top = 1.02 + wob
		else: top = 1.06 + wob * 2 + .5 * ss(.02, -.1, p[:, 0]) * ss(.3, .2, np.abs(p[:, 0] + .13)) # what's left of the bib hangs from the right shoulder
		k = isb & (W[:, ix['Head']] + Ls('lowerarm') + W[:, ix['neck_01']] < .3) & (p[:, 1] < top) & (p[:, 1] > .3 if name == 'brute' else p[:, 1] > .4); base = smooth(p, bf, k * 1., 7, .6); fo = fbm(p * [1, .55, 1], 13, 3, 4)
		off = np.where(k, .009 + .035 * np.maximum(0, fo - .36) + .012 * ss(.8, .5, p[:, 1]), 0); q, t = shell(base, n, W, BODY, k, off); qn = normals(q, t[:, :, 0]); cloth(name, 'c', 512 if name == 'husk' else 1024, vt, t, q, qn, ao, 'rag' if name == 'husk' else 'coverall'); hid = k & (p[:, 1] < (1.0 if name == 'brute' else .97)) & (p[:, 1] > (.68 if name == 'brute' else .8)); P[0][5] = P[0][5][~hid[P[0][5][:, :, 0]].all(1)]          # (what the trousers cover isn't drawn, so it can't come through them)
		P.append(['cloth', q, qn, vt, W, t, ao])
	if name == 'rustqueen':
		tor = W[:, ix['spine_01']] + W[:, ix['spine_02']] + W[:, ix['spine_03']] + W[:, ix['pelvis']]
		x = np.abs(p[:, 0]); y_ = p[:, 1]; ft = Ls('foot') + Ls('ball'); boot = isb & (ft + Ls('calf') > .5) & (p[:, 1] < .44)
		k = isb & ((hips + tor + Ls('clavicle') > .5) & (p[:, 1] < 1.5) & (x < .3) | boot); base = smooth(p, bf, k * 1., 5, .6); base = smooth(base, bf, (boot & (p[:, 1] < .12)) * 1., 30, .7); fo = fbm(p * [1, .55, 1], 13, 3, 4)
		off = np.where(k, .01 + .02 * np.maximum(0, fo - .36) + .012 * boot, 0); q, t = shell(base, n, W, BODY, k, off); q[boot, 1] = np.maximum(q[boot, 1], -.004); qn = normals(q, t[:, :, 0]); cloth(name, 'c', 1024, vt, t, q, qn, ao, 'leather'); under = isb & (tor > .6) & (y_ > 1.14) & (y_ < 1.4) & (x < .2); t = t[~under[t[:, :, 0]].all(1)]; P[0][5] = P[0][5][~k[P[0][5][:, :, 0]].all(1)]; P.append(['cloth', q, qn, vt, W, t, ao])
		# (forged: a barrel for the chest, tubes for the limbs)
		ch = isb & (tor > .6) & (p[:, 1] > 1.1) & (p[:, 1] < 1.44) & (x < .23); arm = isb & (Ls('upperarm') > .5) & (x < .36) & (x > .2); fa = isb & (Ls('lowerarm') > .8) & (x > .47) & (x < .66); sh = isb & (Ls('calf') > .7) & (p[:, 2] > -.03) & (p[:, 1] > .16) & (p[:, 1] < .5); pl = ch | arm | fa | sh; q = p.copy()
		cz = .5 * (p[ch, 2].max() + p[ch, 2].min()); a_ = np.arctan2(p[:, 0], p[:, 2] - cz); y = p[:, 1]; rx = np.interp(y, [1.1, 1.2, 1.32, 1.44], [.19, .215, .235, .2]); rf = np.interp(y, [1.1, 1.2, 1.32, 1.44], [.185, .2, .19, .125]); rb = np.interp(y, [1.1, 1.3, 1.44], [.16, .2, .19]); rz = np.where(np.cos(a_) > 0, rf, rb)
		rr = (np.abs(np.sin(a_) / rx) ** 2.6 + np.abs(np.cos(a_) / rz) ** 2.6) ** (-1 / 2.6); r0 = np.hypot(p[:, 0], p[:, 2] - cz); rr = np.maximum(rr, 0); q[ch] = np.stack([np.sin(a_) * rr, y, cz + np.cos(a_) * rr], 1)[ch]
		for g_, sm_, of in ((arm, 24, .036), (fa, 20, .022), (sh, 20, .024)): bs = smooth(p, bf, g_ * 1., sm_, .7); q[g_] = (bs + n * of)[g_]
		q[arm] += np.array([0, 1, 0]) * (.02 * ss(.36, .2, x))[arm][:, None]
		t = np.concatenate([BODY[m_[bf].all(1)] for m_ in (ch, arm, fa, sh)]); qn = normals(q, t[:, :, 0]); cloth(name, 'p', 1024, vt, t, q, qn, ao, 'plate')
		# (a plate has an edge: its rim turned back in to the body)
		e = np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]); key = np.sort(e[:, :, 0], 1); _, inv, cnt = np.unique(key, axis=0, return_inverse=True, return_counts=True); rim = e[cnt[inv.ravel()] == 1]
		q2 = np.concatenate([q, p + n * .004]); N2 = len(q); add = [[r[0], r[1], [r[1][0] + N2, r[1][1]]] for r in rim] + [[r[0], [r[1][0] + N2, r[1][1]], [r[0][0] + N2, r[0][1]]] for r in rim]; t2 = np.concatenate([t, np.array(add)[:, [1, 0, 2]]]); P.append(['plate', q2, np.concatenate([qn, qn]), vt, np.concatenate([W, W]), t2, np.concatenate([ao, ao * .5])])
		# the skirt of the apron: leather, split at the sides, to below the knee
		NA, NR = 56, 14; A_, V_ = np.meshgrid(np.linspace(0, 2 * np.pi, NA + 1), np.linspace(0, 1, NR + 1)); y = 1.09 - V_ * (.62 + .05 * np.sin(A_ * 5 + 1) + .03 * np.sin(A_ * 13)); pz = p[isb & (np.abs(p[:, 1] - 1.0) < .06), 2]; zc = .5 * (pz.max() + pz.min()); w_ = 1 + .1 * np.sin(A_ * 11 + np.sin(A_ * 3)) * V_ ** 1.2
		sx = (.205 + .05 * V_ + .02 * np.sin(np.pi * np.minimum(1, V_ * 2.4))) * w_; sz = (.175 + .055 * V_ + .025 * np.sin(np.pi * np.minimum(1, V_ * 2.4))) * w_; q = np.stack([np.sin(A_) * sx, y, zc + np.cos(A_) * sz], -1).reshape(-1, 3); id_ = lambda i, j: i * (NA + 1) + j
		tt = np.array([[id_(i, j), id_(i + 1, j), id_(i + 1, j + 1)] for i in range(NR) for j in range(NA)] + [[id_(i, j), id_(i + 1, j + 1), id_(i, j + 1)] for i in range(NR) for j in range(NA)]); u = np.stack([A_ / (2 * np.pi), 1 - V_], -1).reshape(-1, 2); t = np.stack([tt, tt], -1)
		sw = np.zeros((len(q), W.shape[1])); d = ss(.05, .8, V_).reshape(-1) * .62; lf = ss(-.12, .12, q[:, 0]); sw[:, ix['pelvis']] = 1 - d; sw[:, ix['thigh_l']] = d * lf; sw[:, ix['thigh_r']] = d * (1 - lf); qn = normals(q, tt); cv_ = 1 - .5 * ss(.02, -.05, w_ - 1).reshape(-1); cloth(name, 's', 512, u, t, q, qn, cv_, 'leather'); P.append(['skirt', q, qn, u, sw, t, cv_])
	save(name, P)
