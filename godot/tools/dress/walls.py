# The old map's walls, found in it (build 108): which boxes of its collision list are the walls of one house, what each is
# made of, where its windows and its door are, what's already on it, and what sort of roof it has.
# Writes data/walls.json for scripts/valley_dress.gd.   python3 tools/dress/walls.py   (from godot/)
import sys, os, glob, json, collections
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from glb import load
MAT = {'111': 'concrete', '112': 'rust', '113': 'tin', '114': 'plank', '115': 'plaster', '116': 'brick'}
R = json.load(open('data/region.json'))
S = [s for s in R['solids'] if s[4] > -900]
tris = []; mats = []
win = []
for f in sorted(glob.glob('data/world/c_*.glb')):
    for n, m, v, t, mm, at in load(f):
        p = v[t]
        if m == 'MeshStandardMaterial_119':
            for k in range(0, len(t), 12):
                q = p[k:k + 12].reshape(-1, 3); a, b = q.min(0), q.max(0)
                if (b - a).max() < 2: win.append((a, b))
            continue
        tris.append(p); mats += [m[-3:] if m.startswith('MeshStandardMaterial_1') and m[-3:] in ('111','112','113','114','115','116','117','118') else 'x'] * len(p)
P = np.concatenate(tris); M = np.array(mats); lo = P.min(1); hi = P.max(1)
N = np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0]); N /= np.maximum(np.linalg.norm(N, axis=1), 1e-9)[:, None]
print(len(P), 'triangles', len(win), 'windows')
W = []
for s in S:
    x0, x1, z0, z1, y0, y1 = s[:6]; w, d, h = x1 - x0, z1 - z0, y1 - y0
    if h < 2.2 or max(w, d) < 1.4: continue
    if 0.3 < min(w, d) < 0.45 or (min(w, d) < .9 and h > 6): W.append([x0, x1, z0, z1, y0, y1])
W = [list(t) for t in dict.fromkeys(tuple(round(q, 2) for q in w) for w in W)]
par = list(range(len(W)))
def find(a):
    while par[a] != a: par[a] = par[par[a]]; a = par[a]
    return a
for i, a in enumerate(W):
    for j in range(i):
        b = W[j]
        if a[0] < b[1] + .05 and b[0] < a[1] + .05 and a[2] < b[3] + .05 and b[2] < a[3] + .05 and abs(a[4] - b[4]) < .6: par[find(i)] = find(j)
# (the two halves of a front, either side of its door, meet through the side walls)
G = collections.defaultdict(list)
for i in range(len(W)): G[find(i)].append(W[i])
def near(a, b, pad=0.0):
    k = np.all((lo < np.array(b) + pad) & (hi > np.array(a) - pad), axis=1); return np.nonzero(k)[0]
def face(w, ax, sg):
    # one side of a wall: what it's made of, its windows, what stands against it: [s0, s1, y0, y1] along it
    x0, x1, z0, z1, y0, y1 = w
    if ax == 0: a = [x1 if sg > 0 else x0 - .55, y0, z0]; b = [x1 + .55 if sg > 0 else x0, y1 + .2, z1]; pl = x1 if sg > 0 else x0; o = 2
    else: a = [x0, y0, z1 if sg > 0 else z0 - .55]; b = [x1, y1 + .2, z1 + .55 if sg > 0 else z0]; pl = z1 if sg > 0 else z0; o = 0
    k = near(a, b, .02)
    n = np.abs(N[k][:, ax * 2] if ax else N[k][:, 0]) > .9
    c = P[k][:, :, 0 if ax == 0 else 2]
    on = np.abs(c - pl).max(1) < .03
    mt = collections.Counter()
    for q in k[on]:
        if M[q] in MAT: mt[MAT[M[q]]] += float(np.linalg.norm(np.cross(P[q, 1] - P[q, 0], P[q, 2] - P[q, 0])))
    ws = []; ob = []
    for (wa, wb) in win:
        cc = (wa + wb) / 2
        if abs(cc[0 if ax == 0 else 2] - pl) < .12 and a[o] < cc[o] < b[o] and y0 < cc[1] < y1: ws.append([round(float(cc[o]), 2), round(float(cc[1]), 2), round(float(wb[o] - wa[o]), 2), round(float(wb[1] - wa[1]), 2)])
    out = (c.max(1) > pl + .04) if sg > 0 else (c.min(1) < pl - .04)
    for q in k[out]:
        l, u = lo[q], hi[q]
        s0, s1, h0, h1 = max(l[o], a[o]), min(u[o], b[o]), l[1], u[1]
        if h0 < y0 + .1 and h1 < y0 + .25: continue      # (the ground's own scatter)
        if h0 > y1 - .12: continue                       # (the eaves)
        cq = [(s0 + s1) / 2, (h0 + h1) / 2]
        if any(abs(cq[0] - e[0]) < e[2] / 2 + .15 and abs(cq[1] - e[1]) < e[3] / 2 + .15 for e in ws): continue
        ob.append([s0, s1, h0, h1])
    # run together
    ch = True
    while ch:
        ch = False
        for i in range(len(ob)):
            for j in range(i):
                e, g = ob[i], ob[j]
                if e[0] < g[1] + .15 and g[0] < e[1] + .15 and e[2] < g[3] + .15 and g[2] < e[3] + .15:
                    ob[j] = [min(e[0], g[0]), max(e[1], g[1]), min(e[2], g[2]), max(e[3], g[3])]; ob.pop(i); ch = True; break
            if ch: break
    return (mt.most_common(1)[0][0] if mt else ''), ws, [[round(float(q), 2) for q in e] for e in ob]
out = []
for g in G.values():
    bx = [min(w[0] for w in g), max(w[1] for w in g), min(w[2] for w in g), max(w[3] for w in g), min(w[4] for w in g), max(w[5] for w in g)]
    A = np.array(bx)
    side = [any(abs(w[0] - bx[0]) < .05 and w[1] - w[0] < 1.0 for w in g), any(abs(w[1] - bx[1]) < .05 and w[1] - w[0] < 1.0 for w in g), any(abs(w[2] - bx[2]) < .05 and w[3] - w[2] < 1.0 for w in g), any(abs(w[3] - bx[3]) < .05 and w[3] - w[2] < 1.0 for w in g)]
    cx, cz = (bx[0] + bx[1]) / 2, (bx[2] + bx[3]) / 2
    # what's over its middle, and over a point a quarter across each way
    tops = []
    for (px, pz) in ((cx, cz), (bx[0] * .8 + bx[1] * .2, cz), (cx, bx[2] * .8 + bx[3] * .2), (bx[0] * .9 + bx[1] * .1, bx[2] * .9 + bx[3] * .1)):
        k = np.nonzero((lo[:, 0] <= px) & (hi[:, 0] >= px) & (lo[:, 2] <= pz) & (hi[:, 2] >= pz) & (hi[:, 1] > bx[4] + 1.8) & (hi[:, 1] < bx[5] + 6) & (M != 'x') & (np.abs(N[:, 1]) > .15))[0]
        best = None
        for q in k:
            a, b, c = P[q]; d = (b[2] - c[2]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[2] - c[2])
            if abs(d) < 1e-9: continue
            u = ((b[2] - c[2]) * (px - c[0]) + (c[0] - b[0]) * (pz - c[2])) / d; v = ((c[2] - a[2]) * (px - c[0]) + (a[0] - c[0]) * (pz - c[2])) / d
            if u < -1e-6 or v < -1e-6 or u + v > 1 + 1e-6: continue
            y = u * a[1] + v * b[1] + (1 - u - v) * c[1]
            if best is None or y > best[0]: best = (float(y), float(abs(N[q][1])), MAT.get(M[q], M[q]))
        tops.append(best)
    house = sum(side) == 4 and tops[0] is not None
    e = {'box': [round(float(q), 2) for q in bx], 'house': house, 'walls': []}
    if house:
        flat = tops[0][1] > .985
        e['roof'] = [round(t[0], 2) if t else None for t in tops]; e['flat'] = bool(flat); e['rm'] = tops[0][2]
    for w in g:
        ax = 0 if w[1] - w[0] < w[3] - w[2] else 1
        for sg in (-1, 1):
            pl = w[0] if ax == 0 and sg < 0 else w[1] if ax == 0 else w[2] if sg < 0 else w[3]
            if house:
                # only the outside of a house
                edge = bx[0] if ax == 0 and sg < 0 else bx[1] if ax == 0 else bx[2] if sg < 0 else bx[3]
                if abs(pl - edge) > .05: continue
            m, ws, ob = face(w, ax, sg)
            if m == '': continue
            s0, s1 = (w[2], w[3]) if ax == 0 else (w[0], w[1])
            e['walls'].append({'n': [sg, 0] if ax == 0 else [0, sg], 'p': round(pl, 2), 's': [s0, s1], 'y': [w[4], w[5]], 'm': m, 'w': ws, 'o': ob})
    if e['walls']: out.append(e)
# solid blocks (a tower, a works, a bunker's back) and the plant's own wall, which has two faces and a top
for s in S:
    x0, x1, z0, z1, y0, y1 = s[:6]; w, d, h = x1 - x0, z1 - z0, y1 - y0
    hut = 2.5 < h < 3 and 1.9 < min(w, d) < 6 and 5 < max(w, d) < 6.5
    if (h < 4.5 and not hut) or h > 40 or max(w, d) < 4.7 or min(w, d) < 1.4 or z0 > 230 and z0 < 240: continue
    if hut and any(e['house'] and e['box'][0] - .5 < x0 and x1 < e['box'][1] + .5 and e['box'][2] - .5 < z0 and z1 < e['box'][3] + .5 for e in out): continue
    long = min(w, d) < 1.7
    e = {'box': [round(q, 2) for q in (x0, x1, z0, z1, y0, y1)], 'house': False, 'kind': 'rampart' if long else 'block', 'walls': []}
    for ax in (0, 1):
        for sg in (-1, 1):
            m, ws, ob = face([x0, x1, z0, z1, y0, y1], ax, sg)
            pl = (x1 if sg > 0 else x0) if ax == 0 else (z1 if sg > 0 else z0)
            if m == '' or (long and ((z1 - z0) if ax == 0 else (x1 - x0)) < 3): continue
            e['walls'].append({'n': [sg, 0] if ax == 0 else [0, sg], 'p': round(pl, 2), 's': [round(q, 2) for q in ((z0, z1) if ax == 0 else (x0, x1))], 'y': [y0, y1], 'm': m, 'w': ws, 'o': ob})
    if e['walls']: out.append(e); print(e['kind'], e['box'], len(e['walls']))
json.dump(out, open('data/walls.json', 'w'), separators=(',', ':'))
h = [e for e in out if e['house']]
print(len(out), 'groups', len(h), 'houses', sum(len(e['walls']) for e in out), 'faces', os.path.getsize('data/walls.json'))
print(collections.Counter(w['m'] for e in out for w in e['walls'])); print(collections.Counter((e['flat'], e['rm']) for e in h))
print('windows placed', sum(len(w['w']) for e in out for w in e['walls']))
