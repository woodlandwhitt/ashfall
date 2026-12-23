#!/usr/bin/env python3
"""Build 105: people's heads, made from MakeHuman's anatomical body and its shape files (both CC0 1.0).

  mkheads.py MAKEHUMAN_DATA QDIR OUT
MAKEHUMAN_DATA  makehuman/makehuman/data of github.com/makehumancommunity/makehuman
QDIR            the old heads' points, normals, bones (tools/people/dump_heads.gd), whose necks and scalps the new ones
                are wrapped onto, so every collar, hood, hat, beard and head of hair still fits
OUT             where the heads go, for tools/people/heads_to_res.gd to make into meshes, and tex/face_*.png

Each head has the skin of the head and neck, the inside of the mouth, teeth, tongue, lashes and two eyeballs, and
fifteen shapes made of the face's own muscles.
"""
import sys, os, json
import numpy as np, trimesh, cv2
from scipy.spatial import cKDTree
from trimesh.ray.ray_pyembree import RayMeshIntersector
D, Q, OUT = sys.argv[1:4]
_c = {}
def T(n, side=False):
	if n not in _c:
		rows = [l.split() for l in open(f'{D}/targets/{n}.target') if l.strip() and l[0] != '#']
		d = np.zeros((19158, 3))
		if rows:
			a = np.array(rows, float); d[a[:, 0].astype(int)] = a[:, 1:4]
		_c[n] = d
	return _c[n]
def X(e, n): return T(f'expression/units/{e}/{n}')
def LR(f, n): return T(f'{f}/l-{n}') + T(f'{f}/r-{n}')

# ---- the body
v0 = []; vt = []; F = {}; cur = None
for l in open(f'{D}/3dobjs/base.obj'):
	p = l.split()
	if not p: continue
	if p[0] == 'v': v0.append([float(x) for x in p[1:4]])
	elif p[0] == 'vt': vt.append([float(x) for x in p[1:3]])
	elif p[0] == 'g': cur = p[1]
	elif p[0] == 'f': F.setdefault(cur, []).append([[int(y) - 1 for y in x.split('/')[:2]] for x in p[1:]])
v0 = np.array(v0); vt = np.array(vt)

SHAPES = {
	'jaw': [('mouth-open', 1.0)],
	'wide': [('mouth-retraction', 1.0), ('mouth-upward-retraction', 0.2)],
	'round': [('mouth-pursing', 1.0), ('mouth-protusion', 0.2)],
	'press': [('mouth-compression', 0.8)],
	'upper': [('mouth-elevation', 1.0)],
	'lower': [('mouth-depression-retraction', 1.0)],
	'funnel': [('mouth-protusion', 1.0)],
	'smile': [('mouth-corner-puller', 0.9), ('eye-left-slit', 0.15), ('eye-right-slit', 0.15)],
	'sad': [('mouth-depression', 1.0)],
	'blink': [('eye-left-closure', 1.0), ('eye-right-closure', 1.0)],
	'squint': [('eye-left-slit', 0.8), ('eye-right-slit', 0.8)],
	'wideeye': [('eye-left-opened-up', 1.0), ('eye-right-opened-up', 1.0)],
	'raise': [('eyebrows-left-up', 1.0), ('eyebrows-right-up', 1.0), ('eyebrows-left-extern-up', 0.5), ('eyebrows-right-extern-up', 0.5)],
	'inner': [('eyebrows-left-inner-up', 1.0), ('eyebrows-right-inner-up', 1.0)],
	'frown': [('eyebrows-left-down', 1.0), ('eyebrows-right-down', 1.0), ('nose-compression', 0.4)],
}
# name: [sex, {ancestry: share}, years (0 young .. 1 old), what sets this face apart]
HEADS = {
	'm0': ['male', {'caucasian': 1}, 0.15, [('head/head-square', .5), ('nose/nose-hump-incr', .5), ('chin/chin-width-incr', .4)]],
	'm1': ['male', {'caucasian': 1}, 0.75, [('head/head-fat-incr', .35), ('nose/nose-volume-incr', .5)]],
	'm2': ['male', {'african': 1}, 0.2, [('head/head-oval', .4), ('chin/chin-prominent-incr', .3)]],
	'm3': ['male', {'asian': 1}, 0.25, [('head/head-rectangular', .4)]],
	'm4': ['male', {'caucasian': .6, 'african': .4}, 0.4, [('head/head-fat-decr', .6), ('nose/nose-curve-convex', .6), ('cheek/LR-cheek-volume-decr', .5)]],
	'm5': ['male', {'caucasian': .7, 'asian': .3}, 0.05, [('head/head-triangular', .3), ('nose/nose-point-up', .4), ('mouth/mouth-scale-horiz-incr', .4)]],
	'm6': ['male', {'african': .8, 'caucasian': .2}, 0.85, [('head/head-fat-decr', .3), ('forehead/forehead-scale-vert-incr', .4)]],
	'f0': ['female', {'caucasian': 1}, 0.1, [('head/head-oval', .5), ('mouth/mouth-lowerlip-volume-incr', .3)]],
	'f1': ['female', {'caucasian': 1}, 0.7, [('head/head-square', .25), ('nose/nose-hump-incr', .35)]],
	'f2': ['female', {'african': 1}, 0.15, [('head/head-round', .3)]],
	'f3': ['female', {'asian': 1}, 0.2, [('head/head-oval', .4), ('chin/chin-height-decr', .3)]],
	'f4': ['female', {'caucasian': .5, 'african': .5}, 0.35, [('head/head-diamond', .5), ('cheek/LR-cheek-bones-incr', .6)]],
	'f5': ['female', {'caucasian': .6, 'asian': .4}, 0.05, [('nose/nose-point-up', .4), ('head/head-invertedtriangular', .3), ('eyes/LR-eye-scale-incr', .4)]],
}

def rd(n):
	b = open(f'{Q}/{n}.bin', 'rb').read(); nv, ni, k = np.frombuffer(b[:12], '<i4'); o = 12; r = []
	for c, t in ((3, 'f4'), (3, 'f4'), (2, 'f4'), (k, 'i4'), (k, 'f4')):
		r.append(np.frombuffer(b, '<' + t, nv * c, o).reshape(nv, c).copy()); o += nv * c * 4
	r.append(np.frombuffer(b, '<i4', ni, o).reshape(-1, 3).copy()); return r
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))

def shape_v(sex, eth, old, extra):
	v = v0.copy()
	for e, w in eth.items():
		for a, k in (('young', 1 - old), ('old', old)):
			v += (T(f'macrodetails/{e}-{sex}-{a}')) * w * k
	for a, k in (('young', 1 - old), ('old', old)): v += T(f'macrodetails/universal-{sex}-{a}-averagemuscle-averageweight') * k
	for n, k in extra:
		f, m = n.split('/'); v += (LR(f, m[3:]) if m.startswith('LR-') else T(n)) * k
	return v

def tri(q): return [[q[0], q[1], q[2]], [q[0], q[2], q[3]]] if len(q) == 4 else [q]
EYE = (np.arange(14598, 14670), np.arange(14670, 14742))
def eye_c(v, k): e = v[EYE[k]]; return (e.min(0) + e.max(0)) / 2, float((e.max(0) - e.min(0))[0]) / 2

# which skin to take: the head and the neck down to a hand above the collarbone (picked once, on the first head, so all share points)
ref = shape_v('male', {'caucasian': 1}, 0.0, [])
c0 = (eye_c(ref, 0)[0] + eye_c(ref, 1)[0]) / 2
faces = []   # (corner (v, vt)), part)
for q in F['body']:
	p = ref[[c[0] for c in q]]
	if p[:, 1].min() > c0[1] - 2.45 and abs(p[:, 0]).max() < 1.05: faces.append((q, 0))
inner = {c[0] for q in F['body'] for c in q if vt[c[1]][1] < 0.16 and vt[c[1]][0] > 0.7}
faces = [(q, 1 if all(c[0] in inner for c in q) else p) for q, p in faces]
for k in ('helper-upper-teeth', 'helper-lower-teeth'): faces += [(q, 2) for q in F[k]]
faces += [(q, 3) for q in F['helper-tongue']]
for k in F:
	if 'eyelashes' in k: faces += [(q, 4) for q in F[k]]
# points: one for each (place, uv), the eyeballs added after
key = {}; vi = []; ti = []; part = []
fc = []
for q, p in faces:
	r = []
	for a, b in q:
		k = (a, b, p)
		if k not in key: key[k] = len(vi); vi.append(a); ti.append(b); part.append(p)
		r.append(key[k])
	fc += [(t, p) for t in tri(r)]
vi = np.array(vi); ti = np.array(ti); part = np.array(part)
tris = np.array([t for t, p in fc]); tpart = np.array([p for t, p in fc])
# the picture's layout: the skin's own, its middle (the eyes, nose, mouth) given twice the room
uv0 = vt[ti]
def warp(t, a): return t * (1 + a) / (1 + a * np.abs(t))
uv = np.zeros((len(vi), 2))
main = (part == 0) & (uv0[:, 0] > 0.6)
uv[main, 0] = 0.5 + 0.5 * warp((uv0[main, 1] - 0.4838) / 0.336, 1.1)
tv = uv0[main, 0] - 0.862
uv[main, 1] = 0.60 + np.where(tv > 0, 0.255 * warp(np.clip(tv / 0.133, 0, 1), 0.5), 0.595 * warp(np.clip(tv / 0.222, -1, 0), 1.3))
nk = (part == 0) & (uv0[:, 0] < 0.6) & (uv0[:, 1] > 0.8)       # the neck's own strip, along the bottom
if nk.any():
	a = uv0[nk]; uv[nk, 0] = 0.02 + 0.96 * (a[:, 0] - a[:, 0].min()) / np.ptp(a[:, 0]); uv[nk, 1] = 0.995 - 0.13 * (a[:, 1] - a[:, 1].min()) / np.ptp(a[:, 1])
sock = (part == 0) & ~main & ~nk                               # the eyes' sockets: out of sight, in the corners
uv[sock] = np.array([0.01, 0.01]) + (uv0[sock] - uv0[sock].min(0)) * 0.3 if sock.any() else 0
lash = part == 4
uv[lash] = uv0[lash]
_sk = cKDTree(ref[vi[part == 0]]); _ld = _sk.query(ref[vi[lash]])[0]
_lv = ref[vi[lash]]; _s = np.sign(_lv[:, 0])
uv[lash, 0] = (np.abs(_lv[:, 0]) - 0.17) / 0.33 + (_s > 0) * 2 + (_lv[:, 1] < c0[1] - 0.005) * 4
uv[lash, 1] = np.clip(_ld / np.percentile(_ld, 92), 0, 1)
print('points', len(vi), 'triangles', len(tris), 'neck', nk.sum(), 'socket', sock.sum(), 'uv', uv[part == 0].min(0), uv[part == 0].max(0))

def normals(p, t, weld):
	"""smooth over the seams: points that are one place (weld) share a normal"""
	fn = np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]])
	n = np.zeros((weld.max() + 1, 3))
	for k in range(3): np.add.at(n, weld[t[:, k]], fn)
	n = n[weld]; return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)

# an eyeball: round, with the clear bulge of the cornea in front; its uv is where on the ball a point is, seen from in front
def ball(c, r):
	P = []; U = []; I = []
	A = [0, .12, .24, .36, .48, .6, .75, .95, 1.25, 1.6]; N = 20
	P.append([0, 0, 1]); U.append([0, 0])
	for a in A[1:]:
		for k in range(N):
			b = k * 2 * np.pi / N; P.append([np.sin(a) * np.cos(b), np.sin(a) * np.sin(b), np.cos(a)]); U.append([np.sin(min(a, 1.57)) * np.cos(b), np.sin(min(a, 1.57)) * np.sin(b)])
	for k in range(N): I.append([0, 1 + k, 1 + (k + 1) % N])
	for j in range(len(A) - 2):
		for k in range(N):
			a, b = 1 + j * N + k, 1 + j * N + (k + 1) % N; I += [[a, a + N, b + N], [a, b + N, b]]
	P = np.array(P); n = P / np.linalg.norm(P, axis=1, keepdims=True)
	return c + P * r, n, np.array(U), np.array(I)

os.makedirs(OUT, exist_ok=True)
meta = {}
RES = {}
for name, (sex, eth, old, extra) in HEADS.items():
	v = shape_v(sex, eth, old, extra)
	q = rd(sex + '_body'); qe = rd(sex + '_eyes')[0]
	L = qe[qe[:, 0] > 0]; qc = (L.min(0) + L.max(0)) / 2
	(cl, r), (cr, _) = eye_c(v, 0), eye_c(v, 1); mid = (cl + cr) / 2
	S = 0.1045 if sex == 'male' else 0.1035
	O = np.array([0, qc[1], qc[2] - 0.002])
	fit = lambda a: (a - mid) * S + O
	p = fit(v[vi]); allp = p.copy()
	# wrapped onto the old scalp (above the hairline and behind the ears) and the old neck
	qm = trimesh.Trimesh(q[0], q[5], process=False); QR = RayMeshIntersector(qm)
	skin = part == 0
	y = p[:, 1] - O[1]; z = p[:, 2]; ax = np.abs(p[:, 0])
	zear = float(np.median(p[skin & (ax > 0.078)][:, 2])) if (skin & (ax > 0.078)).any() else 0.0
	ear = ss(0.062, 0.07, ax) * ss(-0.075, -0.05, y) * ss(0.05, 0.03, y) * ss(zear - 0.045, zear - 0.03, z) * ss(zear + 0.04, zear + 0.025, z)
	up = ss(0.05, 0.085, y + (z < 0) * 0.02); back = ss(zear - 0.005, zear - 0.04, z) * ss(-0.09, -0.05, y)
	w_s = np.maximum(up, back) * (1 - ear) * skin
	chin = v[vi][skin & (np.abs(p[:, 0]) < 0.01) & (y < -0.09)]
	yjaw = -0.118 + 0.082 * ss(0.05, -0.03, z)       # the jaw line, rising toward the ear
	w_n = ss(yjaw - 0.004, yjaw - 0.045, y) * skin
	hc = np.array([0, O[1] + 0.035, -0.005])
	def onto(o, d):
		loc, ir, _ = QR.intersects_location(o, d, multiple_hits=True); best = np.full(len(o), -1.0)
		dist = ((loc - o[ir]) * d[ir]).sum(1); np.maximum.at(best, ir, dist); return best
	d = p - hc; dl = np.linalg.norm(d, axis=1, keepdims=True); t = onto(np.tile(hc, (len(p), 1)), d / dl)
	# (only a nearby skin: a line down and back from the head's middle goes on to the shoulders)
	w_s = w_s * ss(0.04, 0.02, np.abs(t - dl[:, 0])) * (t > 0)
	ps = np.where((t > 0)[:, None], hc + d / dl * (t[:, None] - 0.0006), p)
	nc = np.stack([np.zeros(len(p)), p[:, 1], np.full(len(p), -0.028)], 1); d = p - nc; d[:, 1] = 0; dl = np.maximum(np.linalg.norm(d, axis=1, keepdims=True), 1e-6)
	t = onto(nc, d / dl); ok = (t > 0.02) & (np.abs(t - dl[:, 0]) < 0.03)
	pn = np.where(ok[:, None], nc + d / dl * (t[:, None] + 0.0009), p)
	p = p + (ps - p) * w_s[:, None]; p = p + (pn - p) * np.where(ok, w_n, 0)[:, None]
	still = 1 - np.maximum(w_s, w_n)
	# what of the wider neck still stands off the old skin (the slope to the shoulders) is laid on it, a hair inside; and
	# what goes on down the chest, under the shirt, goes
	off_ = np.nonzero(skin & (y < yjaw - 0.03) & ~ok)[0]
	if len(off_):
		cp, _, ti_ = qm.nearest.on_surface(p[off_]); k = ss(-0.03, -0.055, y[off_] - yjaw[off_])[:, None]
		p[off_] = p[off_] * (1 - k) + (cp - qm.face_normals[ti_] * 0.0008) * k
	bad = ((p[:, 1] - O[1] < -0.178 - 0.034 * ss(0.055, 0.03, np.abs(p[:, 0])) * (z > -0.02)) & skin)[tris].any(1) | ((np.abs(p[:, 0]) > 0.128) & (y < -0.12) & skin)[tris].any(1)
	mytris = tris[~bad]
	# the bone weights of the nearest old skin; the face, mouth and eyes ride the head
	tree = cKDTree(q[0]); dd, ii = tree.query(p, k=3); wt = 1 / np.maximum(dd, 1e-5); wt /= wt.sum(1, keepdims=True)
	nb = 65; W = np.zeros((len(p), nb))
	for k in range(3):
		for j in range(q[3].shape[1]): np.add.at(W, (np.arange(len(p)), q[3][ii[:, k], j]), q[4][ii[:, k], j] * wt[:, k])
	# (which bone the crown rides is the head's)
	top = int(np.argmax(np.bincount(q[3][q[0][:, 1] > O[1] + 0.06].ravel(), weights=q[4][q[0][:, 1] > O[1] + 0.06].ravel(), minlength=nb)))
	hd = np.zeros(nb); hd[top] = 1; face = np.clip(ss(yjaw - 0.03, yjaw + 0.005, y) + (part > 0), 0, 1)[:, None]
	W = W * (1 - face) + hd * face
	bi = np.argsort(-W, axis=1)[:, :4]; bw = np.take_along_axis(W, bi, 1); bw /= bw.sum(1, keepdims=True)
	weld = np.unique(vi * 8 + np.isin(part, (2, 3, 4)) * 1, return_inverse=True)[1]
	n = normals(p, tris, weld)
	# the neck's last ring lies on the old skin and takes its light the same way
	wn = ss(-0.15, -0.175, y)[:, None] * skin[:, None]; n = n * (1 - wn) + q[1][ii[:, 0]] * wn; n /= np.linalg.norm(n, axis=1, keepdims=True)
	SH = {}
	for s, L in SHAPES.items():
		dv = sum(sum(X(e, u) * w for e, w in eth.items()) * k for u, k in L)[vi] * S * still[:, None]
		if s == 'jaw':      # the tongue lies in the lower jaw: it goes down with it
			tg = part == 3; dv[tg] = dv[(part == 2) & (vi < 15060)].mean(0) * [1, 0.95, 0.8]
		pp = p + dv; nn = normals(pp, tris, weld); SH[s] = (dv, nn - normals(p, tris, weld))
	E = [ball(fit(c), r * S * 1.02) for c in (cl, cr)]
	# a throat: the mouth's own lining is open at the back, and an open jaw showed the sky through it. A dark bowl behind the
	# teeth, its lower half going down with them
	mt = fit(v[vi[part == 2]]); mc = mt.mean(0) + [0, 0, -0.012]; bp = []; bi_ = []
	for a in range(7):
		for b in range(17):
			th, ph = a / 6 * np.pi * 0.5, b / 16 * 2 * np.pi; bp.append([np.sin(th) * np.cos(ph) * 0.027, np.sin(th) * np.sin(ph) * 0.021, -np.cos(th) * 0.024])
	for a in range(6):
		for b in range(16): q0 = a * 17 + b; bi_ += [[q0, q0 + 1, q0 + 18], [q0, q0 + 18, q0 + 17]]
	bp = np.array(bp); bn = -bp / np.linalg.norm(bp, axis=1, keepdims=True); bi_ = np.array(bi_)
	fn = np.cross(bp[bi_[60, 1]] - bp[bi_[60, 0]], bp[bi_[60, 2]] - bp[bi_[60, 0]])
	if fn @ bn[bi_[60, 0]] < 0: bi_ = bi_[:, ::-1]
	E.append((bp + mc, bn, np.full((len(bp), 2), 0.0), bi_)); low = ss(0.002, -0.012, bp[:, 1])[:, None]
	lt_ = v0[vi][:, 1] < 6.55; ltm = (part == 2) & (vi < 15060)
	P = np.vstack([p] + [e[0] for e in E]); NN = np.vstack([n] + [e[1] for e in E])
	off = len(p); I = [mytris]; pt = [part]; U = [uv]
	for k, e in enumerate(E):
		I.append(e[3] + off); off += len(e[0]); pt.append(np.full(len(e[0]), 5 + k if k < 2 else 1)); U.append(e[2] * 0.5 + 0.5)
	I = np.vstack(I); pt = np.concatenate(pt); U = np.vstack(U); ne = len(E[0][0]) + len(E[2][0]) / 2; ne2 = int(round(ne * 2))
	B = np.vstack([bi, np.tile([top, 0, 0, 0], (ne2, 1))]); BW = np.vstack([bw, np.tile([1.0, 0, 0, 0], (ne2, 1))])
	# how much of the sky each point sees: the sockets, the nostrils, under the lip and the jaw, inside the ears and mouth
	m = trimesh.Trimesh(P, I, process=False); R = RayMeshIntersector(m)
	g = np.random.default_rng(3).normal(size=(96, 3)); g /= np.linalg.norm(g, axis=1, keepdims=True)
	ao = np.zeros(len(P)); cnt = np.zeros(len(P))
	for d in g:
		dd = np.tile(d, (len(P), 1)); c = (NN * dd).sum(1); flip = c < 0; dd[flip] *= -1; c = np.abs(c)
		o = P + NN * 0.0012 + dd * 0.0004
		loc, ir, _ = R.intersects_location(o, dd, multiple_hits=False); open_ = np.ones(len(P)); open_[ir] = np.clip(np.linalg.norm(loc - o[ir], axis=1) / 0.05, 0, 1) ** 1.0
		ao += open_ * c; cnt += c
	ao = ao / cnt
	RES[name] = dict(p=P, n=NN, uv=U, i=I, part=pt, b=B, w=BW, ao=ao)
	with open(f'{OUT}/{name}.bin', 'wb') as f:
		f.write(np.array([len(P), len(I) * 3, len(SHAPES)], '<i4').tobytes())
		for a, ty in ((P, '<f4'), (NN, '<f4'), (U, '<f4'), (pt / 8.0, '<f4'), (ao, '<f4'), (B, '<i4'), (BW, '<f4'), (I[:, ::-1], '<i4')): f.write(np.ascontiguousarray(a).astype(ty).tobytes())
		z3 = np.zeros((ne2, 3))
		for s in SHAPES:
			z4 = z3.copy(); z4[-len(bp):] = SH[s][0][ltm].mean(0) * low
			f.write(np.vstack([SH[s][0], z4]).astype('<f4').tobytes()); f.write(np.vstack([SH[s][1], z3]).astype('<f4').tobytes())
	mouth = fit(v[T('mouth/mouth-lowerlip-volume-incr').any(1)]); 
	meta[name] = dict(sex=sex, old=old, eth=eth, mouth=[float(mouth[:, 1].max()), float(mouth[:, 2].max())], eye=[float(x) for x in fit(cl)], eye_r=float(r * S * 1.02), cut=float(O[1] - 0.158))
	print(name, 'verts', len(P), 'tris', len(I), 'wrapped %.0f%%' % ((still < .5).mean() * 100), 'move max %.1f mm' % (np.linalg.norm(p - allp, axis=1).max() * 1000), 'ao', ao[part.argmax():].min().round(2) if 0 else ao.min().round(2))
json.dump({'shapes': list(SHAPES), 'heads': meta}, open(f'{OUT}/heads.json', 'w'), indent=1)
np.savez(f'{OUT}/ref.npz', p=fit(shape_v('male', {'caucasian': 1}, 0.0, [])[vi]) * 0 + ((ref[vi] - c0) * 0.1045), uv=uv, tris=tris, tpart=tpart, vi=vi, part=part,
	lips=np.maximum(np.linalg.norm(T('mouth/mouth-lowerlip-volume-incr'), axis=1), np.linalg.norm(T('mouth/mouth-upperlip-volume-incr'), axis=1))[vi],
	nose=np.linalg.norm(T('nose/nose-point-width-incr') + T('nose/nose-flaring-incr'), axis=1)[vi], cheek=np.linalg.norm(LR('cheek', 'cheek-volume-incr'), axis=1)[vi],
	ear=np.linalg.norm(LR('ears', 'ear-scale-incr'), axis=1)[vi], lid=np.linalg.norm(X('caucasian', 'eye-left-closure') + X('caucasian', 'eye-right-closure'), axis=1)[vi])
