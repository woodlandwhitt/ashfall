# (build 102) Both hands on a handgun, searched together from what makes a pistol grip look held: the gun hand's web high
# on the back of the grip and its palm on the right of it, the forearm behind the barrel, the fingers closed from open
# until each meets something, the index on the trigger, the thumb along the left of the frame; the support hand's palm
# on the left of the grip, its fingers round the front of the gun hand's, its wrist straight and low, its thumb forward
# under the other. (cup.py's support hands came over the top with the wrist kinked, solve.py's gun hands sat beside the
# grip with its back bare.) A pose is searched by sampling (cross-entropy); a finger's bend is one of a table of ways
# to close, skinned beforehand, so a pose costs a few lookups in the gun's distance field.
#   python3 pistol.py EXPORT_DIR holds.json [models]      (rewrites r, l, jr, jl)
import sys, json, numpy as np
from rig import Rig, rot
from hand import Hand
from solve import Gun, nrm, frame, sel_of, hand_tris, Pose, pad_point, xf12

rng = np.random.default_rng(5)
HARD = 1.0                        # (--polish: how much harder the gun is)
SOFT = 0.0008                     # skin gives this much against what it's pressed on
C = np.linspace(0.0, 1.0, 21)     # how far closed
# (knuckle, middle, tip) at fully closed: from a hook to a rolled fist
WAYS = [(0.35, 1.75, 1.2), (0.7, 1.75, 1.15), (1.0, 1.65, 1.05), (1.3, 1.5, 0.95), (1.5, 1.2, 0.8)]

class Table:
    """each finger's skin for every way and step of closing, in the hand's frame"""
    def __init__(self, hand):
        self.h = hand; self.f = {}
        for fi in range(4):
            sel = sel_of(hand, [fi]); V = np.zeros((len(WAYS), len(C), len(sel), 3)); A = np.zeros((len(WAYS), len(C), 3))
            for w, m in enumerate(WAYS):
                for k, c in enumerate(C):
                    ja = [0.0] * 18
                    a = [-0.12 + (m[0] + 0.12) * c, 0.12 + (m[1] - 0.12) * c, 0.08 + (m[2] - 0.08) * c]
                    ja[fi * 3:fi * 3 + 3] = a
                    V[w, k] = hand.verts(ja, sel); A[w, k] = a
            self.f[fi] = (V, A, hand.vj[sel])
        self.sz = np.linspace(-1.1, 1.1, 9); self.sy = np.linspace(-1.1, 1.1, 9); self.tc = np.linspace(0.0, 1.0, 5)
        sel = sel_of(hand, [4]); self.tsel = sel
        self.TV = np.zeros((9, 9, 5, len(sel), 3)); self.TA = {}
        for i, a in enumerate(self.sz):
            for j, b in enumerate(self.sy):
                for k, c in enumerate(self.tc):
                    ja = [0.0] * 18; ja[12:15] = [0.35 * c, 0.7 * c, 0.6 * c]; ja[15] = a; ja[16] = b
                    self.TV[i, j, k] = hand.verts(ja, sel); self.TA[(i, j, k)] = ja[12:17]
        self.palm = sel_of(hand, palm=True); self.PV = hand.verts([0.0] * 18, self.palm)
        self.front = self.PV[:, 0] * (-1 if hand.side == 'r' else 1) > 0.004
        self.tj = hand.vj[sel]
        rel = hand.rel([0.0] * 18); idx = hand.R.idx
        self.wrist = np.zeros(3)

def close(tab, F, R, t, fi, soft=SOFT):
    """the finger closed from open until it meets F, for the way of closing that lies along it best"""
    V, A, vj = tab.f[fi]
    P = V.reshape(-1, 3) @ R.T + t
    d = F(P).reshape(V.shape[:3])                 # way, step, vertex
    dm = d.min(2)
    best = None
    for w in range(len(WAYS)):
        bad = np.where(dm[w] < -soft)[0]
        k = len(C) - 1 if len(bad) == 0 else bad[0] - 1
        if k < 0:
            continue
        gaps = [max(0.0, d[w, k][vj == j].min()) for j in range(3)]
        sc = sum(min(g, 0.02) for g in gaps) * 60 - 0.25 * C[k] + (0.8 if len(bad) == 0 else 0)
        if best is None or sc < best[0]:
            best = (sc, A[w, k], gaps, V[w, k], len(bad) == 0)
    return best

def thumb(tab, F, R, t, want, left=None, quick=False):
    """the thumb laid along want (gun frame), touching, clear; its tip across to the left of left (m)"""
    TV = tab.TV
    if quick:                                     # (while searching: every other way, every third point)
        return thumb_quick(tab, F, R, t, want, left)
    P = TV.reshape(-1, 3) @ R.T + t
    d = F(P).reshape(TV.shape[:4])
    dm = d[:, :, :, tab.tj > 0].min(3); al = d.min(3)
    hand = tab.h; idx = hand.R.idx; best = None
    for i, j, k in np.argwhere(al > -0.0015):
        ja = [0.0] * 18; ja[12:17] = tab.TA[(i, j, k)]
        rel = hand.rel(ja, [idx['thumb_02_' + hand.side], idx['thumb_04_leaf_' + hand.side]])
        v = R @ nrm(rel[idx['thumb_04_leaf_' + hand.side]][:3, 3] - rel[idx['thumb_02_' + hand.side]][:3, 3])
        sc = (1 - v @ want) * 1.6 + min(max(0.0, dm[i, j, k]), 0.06) * 60 + 0.12 * (abs(tab.sz[i]) + abs(tab.sy[j])) + max(0.0, -al[i, j, k] - 0.0004) * 600
        if left is not None:
            sc += 60 * max(0.0, (R @ rel[idx['thumb_04_leaf_' + hand.side]][:3, 3] + t)[0] - left)
        if best is None or sc < best[0]:
            best = (sc, tab.TA[(i, j, k)], float(max(0.0, dm[i, j, k])), v)
    return best

def thumb_quick(tab, F, R, t, want, left):
    if not hasattr(tab, 'Q'):
        q = tab.TV[::2, ::2, ::2, ::3]; tab.Q = q; hand = tab.h; idx = hand.R.idx; e = []
        for i in range(0, 9, 2):
            for j in range(0, 9, 2):
                for k in range(0, 5, 2):
                    ja = [0.0] * 18; ja[12:17] = tab.TA[(i, j, k)]
                    r = hand.rel(ja, [idx['thumb_02_' + hand.side], idx['thumb_04_leaf_' + hand.side]])
                    e.append(np.concatenate([r[idx['thumb_02_' + hand.side]][:3, 3], r[idx['thumb_04_leaf_' + hand.side]][:3, 3]]))
        tab.QE = np.array(e)
    d = F(tab.Q.reshape(-1, 3) @ R.T + t).reshape(-1, tab.Q.shape[3]).min(1)
    a = tab.QE[:, :3] @ R.T + t; b = tab.QE[:, 3:] @ R.T + t; v = b - a; v /= np.linalg.norm(v, axis=1)[:, None]
    sc = (1 - v @ want) * 1.6 + np.minimum(np.maximum(0, d), 0.03) * 40 + np.maximum(0, -d - 0.001) * 500
    if left is not None:
        sc = sc + 60 * np.maximum(0, b[:, 0] - left)
    return float(sc.min())

def index_on(hand, F, R, t, T):
    """the index bent so its pad is on the trigger, from the right side of the guard, clear of the gun"""
    sel = sel_of(hand, [0]); Tl = (T - t) @ R; best = None
    def ev(q):
        nonlocal best
        ja = [0.0] * 18; ja[0], ja[1], ja[2], ja[17] = q
        p = pad_point(hand, ja); dd = np.linalg.norm(p - Tl)
        if best is not None and dd > best[0] + 0.004:
            return
        d = F(hand.verts(ja, sel) @ R.T + t).min()
        sc = dd + max(0.0, -d - SOFT) * 25 + 0.002 * abs(q[3]) + 0.0015 * max(0.0, -q[0])
        if best is None or sc < best[0]:
            best = (sc, q, dd, d)
    for a in np.linspace(-0.2, 1.1, 8):
        for b in np.linspace(0.05, 1.5, 8):
            for c in (0.5, 0.9):
                for s in (-0.25, 0.0, 0.25):
                    ev((a, b, b * c, s))
    for st in (0.08, 0.04, 0.02, 0.01):
        for _ in range(3):
            q = best[1]
            for i in range(4):
                for sg in (1, -1):
                    z = list(q); z[i] += sg * st
                    if -0.3 <= z[0] <= 1.4 and 0 <= z[1] <= 1.7 and 0 <= z[2] <= 1.2 and abs(z[3]) <= 0.35:
                        ev(tuple(z))
    return best

def search(cost, mean, sd, n=90, elite=12, it=22):
    mean = np.array(mean, float); sd = np.array(sd, float); best = (1e9, mean)
    for k in range(it):
        X = mean + rng.normal(size=(n, len(mean))) * sd
        X[0] = best[1]
        c = np.array([cost(x) for x in X]); o = np.argsort(c)
        if c[o[0]] < best[0]:
            best = (c[o[0]], X[o[0]])
        E = X[o[:elite]]; mean = 0.7 * E.mean(0) + 0.3 * best[1]; sd = 0.35 * sd + 0.65 * (E.std(0) + 1e-4)
    return best

def Rof(base, rv):
    a = np.linalg.norm(rv)
    return (rot(rv / a, a) if a > 1e-9 else np.eye(3)) @ base

WT = nrm(np.array([-0.25, -0.05, -1.0]))
WTL = nrm(np.array([0.1, 0.12, -1.0]))
WEB_R = np.array([-0.030, 0.078, 0.036])

def warm(R, t, base):
    """a pose as the search's numbers"""
    M = R @ base.T; a = np.arccos(np.clip((np.trace(M) - 1) / 2, -1, 1))
    ax = np.array([M[2, 1] - M[1, 2], M[0, 2] - M[2, 0], M[1, 0] - M[0, 1]])
    return np.concatenate([ax / (2 * np.sin(a)) * a if a > 1e-6 else np.zeros(3), t])

def gun_hand(gun, tab, F, g0, g1, was=None):
    hand = tab.h; up = nrm(g0 - g1); T = gun.trig
    arm = nrm(np.array([0.40, -0.22, 1.0]))
    base = frame(nrm(np.array([1.0, 0, -0.36])), nrm(np.array([-0.36, -0.10, -1.0])), np.array([0, 1.0, 0]))
    web0 = g0 - up * 0.006
    def cost(x, full=False):
        R = Rof(base, x[:3]); t = x[3:]
        dp = F(tab.PV @ R.T + t); pen = np.maximum(0, -dp - SOFT)
        c = (pen.sum() * 120 + pen.max() * 500) * HARD
        w = R @ WEB_R + t
        c += 9000 * max(0.0, abs(F(w[None])[0] - 0.004) - 0.002) ** 2 * 4
        dv = w - web0; h = dv @ up; c += 2500 * (min(0, h + 0.012) ** 2 + max(0, h) ** 2) + 4500 * max(0.0, abs(dv[0] - 0.004) - 0.004) ** 2 + 900 * max(0.0, (dv - up * h)[2] - 0.012) ** 2
        c += (1 - (-R[:, 1]) @ arm) * 5.0
        c += 25 * max(0.0, np.percentile(np.maximum(0, dp[tab.front]), 25) - 0.002)
        fs = []
        for fi in (1, 2, 3):
            b = close(tab, F, R, t, fi)
            if b is None:
                c += 4; fs.append(None); continue
            c += b[0] * 0.8; fs.append(b)
            tip = b[3][tab.f[fi][2] == 2].mean(0) @ R.T + t
            c += 40 * max(0.0, tip[0] + 0.004)       # (round the front to the other side)
        c += 1.2 * min(6.0, thumb(tab, F, R, t, WT, gun.xc - 0.02, True))
        V0 = tab.f[0][0]; d0 = F(V0[:, ::3].reshape(-1, 3) @ R.T + t).reshape(len(WAYS), -1, V0.shape[2]).min(2).max()
        c += 900 * HARD * max(0.0, -d0 - 0.0005)      # (the index clear of the gun somehow, its root too)
        kn = R @ np.array([-0.009, 0.115, 0.032]) + t  # the index's root: near enough to the trigger, not past it
        rch = np.linalg.norm(kn - T); c += 60 * max(0.0, rch - 0.088) + 60 * max(0.0, 0.035 - rch)
        return (c, fs, R, t) if full else c
    t0 = web0 - base @ WEB_R + np.array([0.004, 0, 0.004])
    if was is not None:
        b = search(cost, warm(was[0], was[1], base), [0.05, 0.05, 0.05, 0.003, 0.003, 0.003], n=80, it=22)
    else:
        b = min((search(cost, np.concatenate([[p, y, r], t0]), [0.22, 0.2, 0.22, 0.012, 0.014, 0.014]) for p, y, r in ((0, 0, 0), (0.25, 0, 0), (-0.2, 0.15, 0))), key=lambda q: q[0])
    c, fs, R, t = cost(b[1], True)
    ja = [0.0] * 18
    for fi, f in zip((1, 2, 3), fs):
        ja[fi * 3:fi * 3 + 3] = list(f[1]) if f else [0.3, 0.3, 0.2]
    ix = index_on(hand, F, R, t, T); ja[0], ja[1], ja[2], ja[17] = ix[1]
    th = thumb(tab, F, R, t, WT, gun.xc - 0.02)
    if th: ja[12:17] = th[1]
    ja = [float(v) for v in ja]
    return Pose(hand, R, t, ja), dict(c=round(c, 2), idx_mm=round(ix[2] * 1000, 1), gaps=[[round(g * 1000) for g in f[2]] if f else None for f in fs], thumb=round(th[2] * 1000, 1) if th else None)

def support_hand(gun, tab, F, g0, g1, rp, was=None):
    hand = tab.h; up = nrm(g0 - g1)
    RV = rp.verts(); vf = rp.hand.vf
    knk = RV[np.isin(vf, [1, 2, 3])].mean(0)          # the middle of the gun hand's wrapped fingers
    arm = nrm(np.array([-0.42, -0.42, 0.85]))
    Y = nrm(np.array([0.32, -0.42, -0.85])); X = nrm(np.array([1.0, 0.15, 0.25]) - Y * (np.array([1.0, 0.15, 0.25]) @ Y))
    base = frame(X, Y, np.cross(X, Y))
    pc = np.array([0.030, 0.070, 0.005])              # the palm's face
    left = gun.xc
    def cost(x, full=False):
        R = Rof(base, x[:3]); t = x[3:]
        dp = F(tab.PV @ R.T + t); pen = np.maximum(0, -dp - SOFT)
        c = (pen.sum() * 120 + pen.max() * 500) * HARD
        c += 45 * max(0.0, np.percentile(np.maximum(0, dp[tab.front]), 20) - 0.002)
        c += (1 - (-R[:, 1]) @ arm) * 6.0
        fs = []
        for fi in (0, 1, 2, 3):
            b = close(tab, F, R, t, fi)
            if b is None:
                c += 4; fs.append(None); continue
            c += b[0] * 0.7; fs.append(b)
            tip = b[3][tab.f[fi][2] == 2].mean(0) @ R.T + t
            c += 45 * max(0.0, knk[0] - 0.002 - tip[0]) + 25 * max(0.0, tip[2] - knk[2])
        p = R @ pc + t
        c += 900 * max(0.0, abs((p - (g0 + g1) / 2) @ up) - 0.025) ** 2
        c += 2600 * max(0.0, ((g0 + g1) / 2 - p)[2] - 0.022) ** 2      # (back on the grip's panel)
        c += 1.2 * min(5.0, thumb(tab, F, R, t, WTL, None, True))
        ti = R @ np.array([0.009, 0.115, 0.032]) + t      # under the trigger guard, not over it
        c += 1500 * max(0.0, ti[1] - (gun.trig[1] - 0.012)) ** 2
        return (c, fs, R, t) if full else c
    t0 = np.array([left - 0.045, knk[1] + 0.005, (g0[2] + knk[2]) / 2]) - base @ pc
    if was is not None:
        b = search(cost, warm(was[0], was[1], base), [0.05, 0.05, 0.05, 0.003, 0.003, 0.003], n=80, it=22)
    else:
        b = min((search(cost, np.concatenate([[p, y, r], t0]), [0.25, 0.25, 0.25, 0.012, 0.016, 0.018]) for p, y, r in ((0, 0, 0), (0.3, 0.2, 0), (-0.3, 0, 0.2))), key=lambda q: q[0])
    c, fs, R, t = cost(b[1], True)
    ja = [0.0] * 18
    for fi, f in zip((0, 1, 2, 3), fs):
        ja[fi * 3:fi * 3 + 3] = list(f[1]) if f else [0.3, 0.3, 0.2]
    th = thumb(tab, F, R, t, WTL)
    if th: ja[12:17] = th[1]
    ja = [float(v) for v in ja]
    return Pose(hand, R, t, ja), dict(c=round(c, 2), gaps=[[round(g * 1000) for g in f[2]] if f else None for f in fs], thumb=round(th[2] * 1000, 1) if th else None)

if __name__ == '__main__':
    D, Hf = sys.argv[1:3]
    hd = json.load(open(Hf)); rig = Rig(D + '/rig.json')
    tr = Table(Hand(rig, 'r')); tl = Table(Hand(rig, 'l'))
    kind = lambda v: v['s'] if isinstance(v['s'], str) else v['s'][0]
    only = sys.argv[3].split(',') if len(sys.argv) > 3 else sorted(g for g in hd if kind(hd[g]) == 'cup')
    out = {}; polish = '--polish' in sys.argv
    if polish:
        HARD = 7.0
    xR = lambda a: (np.stack([a[0:3], a[3:6], a[6:9]], 1), np.array(a[9:12]))
    for glb in only:
        gun = Gun(D, glb); g = gun.m['g']; g0 = gun.pt(g[0], g[1], gun.m.get('gx')); g1 = gun.pt(g[2], g[3], gun.m.get('gx'))
        c = (g0 + g1) / 2 + np.array([0, 0, -0.02])
        F = gun.field('grip', c, np.array([0.12, 0.13, 0.15]), h=0.00125)
        rp, rl = gun_hand(gun, tr, F, g0, g1, xR(hd[glb]['r']) if polish else None)
        F2 = gun.field('cup', c, np.array([0.12, 0.13, 0.15]), extra=hand_tris(rp), h=0.00125)
        lp, ll = support_hand(gun, tl, F2, g0, g1, rp, xR(hd[glb]['l']) if polish else None)
        for nm, q, f in (('R', rp, F), ('L', lp, F2)):
            d = f(q.verts()); print('   %s in the gun: %d points past 1 mm, deepest %.1f mm' % (nm, (d < -0.001).sum(), -d.min() * 1000))
        print('%-20s R %s\n%20s L %s' % (glb, json.dumps(rl), '', json.dumps(ll)), flush=True)
        out[glb] = dict(r=[round(float(v), 5) for v in xf12(rp)], jr=[round(v, 4) for v in rp.ja], l=[round(float(v), 5) for v in xf12(lp)], jl=[round(v, 4) for v in lp.ja])
        json.dump(out, open('/tmp/pistol_%s.json' % only[0].replace('/', '_'), 'w'))
