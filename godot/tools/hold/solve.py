# Works out how each gun is held (build 72): both hands placed from the gun's own shape (marks.py: the grip's back,
# the trigger, the fore-end) and closed round it joint by joint until each finger meets the gun, with nothing of
# either hand inside the gun (or inside the other hand). Writes data/holds.json for scripts/viewmodel.gd:
#   holds[model] = {"r": hand pose, "l": hand pose, "jr": [18], "jl": [18], ...}
# a hand pose is the hand bone's transform in the gun's fitted frame (metres, muzzle -Z, top +Y): 12 numbers, the
# basis columns then the origin, as Godot's Transform3D.
#   python3 solve.py EXPORT_DIR OUT.json [model,model...]
import sys, os, json, time, numpy as np
from rig import Rig, rot
from hand import Hand
from field import Field, load_gun
from marks import M

TOL = 0.0003          # how far a vertex may sit in the gun (under the grid's error, so nothing is really in)
STEP = 0.035
MAXJ = [1.55, 1.75, 1.3]
MINJ = [-0.25, 0.0, 0.0]
RATIO = [1.0, 1.0, 0.8]
T_MAXJ = [0.9, 1.1, 1.1]

def nrm(v):
    v = np.asarray(v, float); return v / np.linalg.norm(v)

def frame(X, Y, Z):
    m = np.stack([X, Y, Z], 1)
    u, _, vt = np.linalg.svd(m)
    r = u @ vt
    if np.linalg.det(r) < 0:
        r[:, 2] *= -1
    return r

class Gun:
    def __init__(self, D, glb):
        self.glb = glb
        self.T = load_gun(D, glb)
        self.P = self.T.reshape(-1, 3)
        self.m = M[glb]
        g = self.m['g']
        # the grip's middle across: the gun's vertices near the grip
        a = np.array([0, g[1] / 100, -g[0] / 100]); b = np.array([0, g[3] / 100, -g[2] / 100])
        near = (np.abs(self.P[:, 1] - (a[1] + b[1]) / 2) < 0.06) & (np.abs(self.P[:, 2] - (a[2] + b[2]) / 2) < 0.06)
        xs = self.P[near, 0] if near.sum() > 10 else self.P[:, 0]
        self.xc = 0.5 * (np.percentile(xs, 2) + np.percentile(xs, 98))
        self.fields = {}
        # the trigger: where trigger.py found it in the gun's middle slice, else as marked
        try:
            tj = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'triggers.json')))
        except Exception:
            tj = {}
        self.trig = np.array(tj[glb]) if glb in tj else self.pt(*self.m['t'], self.m.get('gx'))

    def pt(self, u, y, x=None):
        return np.array([self.xc if x is None else x, y / 100.0, -u / 100.0])

    def xc_at(self, u, y, r=0.03):
        """the middle across of the gun's vertices near (u, y) cm"""
        near = (np.abs(self.P[:, 1] - y / 100.0) < r) & (np.abs(self.P[:, 2] + u / 100.0) < r)
        if near.sum() < 6:
            return self.xc
        xs = self.P[near, 0]
        return 0.5 * (np.percentile(xs, 2) + np.percentile(xs, 98))

    def field(self, key, centre, half, extra=None, h=0.00125):
        if key in self.fields and extra is None:
            return self.fields[key]
        lo = np.asarray(centre) - half; hi = np.asarray(centre) + half
        # only the triangles near the box
        T = self.T
        tl = T.min(1); th = T.max(1)
        keep = np.all((th >= lo - 0.01) & (tl <= hi + 0.01), axis=1)
        # (rays along all three axes need whole parts: every triangle)
        TT = T
        if extra is not None and len(extra):
            TT = np.concatenate([TT, extra])
        F = Field(TT, lo, hi, h)
        if extra is None:
            self.fields[key] = F
        return F

# ---------------------------------------------------------------- one hand on the gun
class Pose:
    def __init__(self, hand, R, t, ja):
        self.hand = hand; self.R = R; self.t = np.asarray(t, float); self.ja = list(ja)

    def world(self, P):
        return P @ self.R.T + self.t

    def verts(self, sel=None, ja=None):
        return self.world(self.hand.verts(self.ja if ja is None else ja, sel))

def sel_of(hand, fingers=None, joints=None, palm=False):
    m = np.zeros(len(hand.vi), bool)
    if palm:
        m |= hand.vf == -1
    if fingers is not None:
        for f in fingers:
            mm = hand.vf == f
            if joints is not None:
                mm &= np.isin(hand.vj, joints)
            m |= mm
    return np.where(m)[0]

FIST = [1.45, 1.7, 1.15]
T_FIST = [0.85, 1.05, 1.0]

def close_finger(pose, F, fi, start=None, maxj=None, tol=TOL):
    """wrap finger fi round whatever F holds: from a fist, opened (all three joints together) just until it's clear,
    for a few settings of the knuckle against the other two; the one that touches along most of its length wins.
    Returns the three angles, which segments touch, and whether any clear setting was found."""
    hand = pose.hand
    ja = list(pose.ja)
    fist = T_FIST if fi == 4 else FIST
    sel = sel_of(hand, [fi])
    vj = hand.vj[sel]
    def dist(angles):
        jj = list(ja)
        for j in range(3):
            jj[fi * 3 + j] = angles[j]
        return F(pose.world(hand.verts(jj, sel)))
    best = None
    # (the knuckle against the other two: from a hook, the first segment straight along the grip's side and the rest
    # round its front, to a fist)
    for dk in ((-1.45, -1.0, -0.6, -0.3, 0.0, 0.3) if fi != 4 else (0.0,)):
        found = None
        c = 1.0
        while c >= -0.001:
            ang = [max(MINJ[0], min(1.55, fist[0] * c + dk * c)), fist[1] * c, fist[2] * c]
            d = dist(ang)
            if not (d < -tol).any():
                found = (c, ang, d)
                break
            c -= 0.025
        if found is None:
            continue
        c, ang, d = found
        # tighten: a little more on the last two joints alone, while it stays clear
        for j in (2, 1):
            for _ in range(8):
                tr = list(ang); tr[j] = min(MAXJ[j], tr[j] + 0.05)
                d2 = dist(tr)
                if (d2 < -tol).any():
                    break
                ang = tr; d = d2
        touched = [bool((d[vj == k] < 0.002).any()) for k in range(3)]
        sc = sum(touched) * 1.0 + c * 0.5
        if best is None or sc > best[0]:
            best = (sc, ang, touched)
    if best is None:
        return [0.0, 0.0, 0.0], [False] * 3, False
    return best[1], best[2], True

def slide(pose, F, sel, dirv, lo, hi, tol=TOL, step=0.003, iters=7):
    """the furthest along dirv (from lo, marching to hi metres) the vertices sel go before they meet F"""
    base = pose.t.copy()
    P0 = pose.hand.verts(pose.ja, sel) @ pose.R.T
    ok = lambda s: not (F(P0 + base + dirv * s) < -tol).any()
    if not ok(lo):
        return None
    a = lo
    while a + step <= hi:
        if not ok(a + step):
            b = a + step
            for _ in range(iters):
                m = (a + b) / 2
                if ok(m):
                    a = m
                else:
                    b = m
            return a
        a += step
    return hi

def pad_point(hand, ja, fi=0):
    """the pad of a fingertip (hand frame): the middle of the last segment, out towards the palm side"""
    rel = hand.rel(ja)
    R = hand.R
    n = '%s_03_%s' % (['index', 'middle', 'ring', 'pinky', 'thumb'][fi], hand.side)
    leaf = '%s_04_leaf_%s' % (['index', 'middle', 'ring', 'pinky', 'thumb'][fi], hand.side)
    b3 = rel[R.idx[n]]; b4 = rel[R.idx[leaf]]
    mid = 0.5 * (b3[:3, 3] + b4[:3, 3])
    # palm side of that segment: the hand's palm normal carried round by the finger's bend
    pn = np.array([-1.0, 0, 0]) if hand.side == 'r' else np.array([1.0, 0, 0])
    rest = hand.rel([0] * 18)[R.idx[n]][:3, :3]
    loc = rest.T @ pn
    return mid + b3[:3, :3] @ loc * 0.007

def trigger_finger(pose, F, T, tol=TOL):
    """bend the index finger so its pad lies on the trigger (T, gun frame) without going into the gun"""
    hand = pose.hand
    sel = sel_of(hand, [0])
    best = None
    Tl = (np.asarray(T) - pose.t) @ pose.R       # the trigger in the hand's frame
    for j1 in np.linspace(-0.2, 1.2, 9):
        for j2 in np.linspace(0.0, 1.5, 8):
            for j3k in (0.6, 1.0):
                for sw in (-0.2, 0.0, 0.2):
                    ja = list(pose.ja); ja[0] = j1; ja[1] = j2; ja[2] = min(1.2, j2 * j3k); ja[17] = sw
                    p = pad_point(hand, ja)
                    dd = np.linalg.norm(p - Tl)
                    if best is not None and dd > best[0] + 0.02:
                        continue
                    d = F(pose.world(hand.verts(ja, sel)))
                    if (d < -tol).any():
                        continue
                    if best is None or dd < best[0]:
                        best = (dd, j1, j2, ja[2], sw)
    if best is None:
        return None
    # refine round the best
    dd, j1, j2, j3, sw = best
    for _ in range(3):
        for dj in [(0.06, 0, 0, 0), (-0.06, 0, 0, 0), (0, 0.06, 0, 0), (0, -0.06, 0, 0), (0, 0, 0.06, 0), (0, 0, -0.06, 0), (0, 0, 0, 0.05), (0, 0, 0, -0.05)]:
            c = (j1 + dj[0], j2 + dj[1], j3 + dj[2], sw + dj[3])
            if not (-0.3 <= c[0] <= 1.4 and 0 <= c[1] <= 1.75 and 0 <= c[2] <= 1.3 and -0.35 <= c[3] <= 0.35):
                continue
            ja = list(pose.ja); ja[0], ja[1], ja[2], ja[17] = c
            p = pad_point(hand, ja)
            d2 = np.linalg.norm(p - Tl)
            if d2 >= dd:
                continue
            if (F(pose.world(hand.verts(ja, sel))) < -tol).any():
                continue
            dd, j1, j2, j3, sw = d2, *c
    return dd, [j1, j2, j3], sw

def close_thumb(pose, F, tol=TOL):
    """the thumb swung out from the palm as far round as suits, then closed onto the gun"""
    hand = pose.hand
    sel = sel_of(hand, [4])
    best = None
    for sz in np.linspace(-0.9, 0.9, 7):
        for sy in np.linspace(-0.9, 0.9, 7):
            ja = list(pose.ja); ja[15] = sz; ja[16] = sy; ja[12] = ja[13] = ja[14] = 0.0
            p2 = Pose(hand, pose.R, pose.t, ja)
            a, touched, ok = close_finger(p2, F, 4, start=[0, 0, 0])
            if not ok:
                continue
            ja[12:15] = a
            d = F(Pose(hand, pose.R, pose.t, ja).verts(sel))
            gap = max(0.0, d.min())
            # touching, and closed some way round
            sc = gap * 40 + (0 if any(touched) else 0.5) - 0.05 * sum(a)
            if best is None or sc < best[0]:
                best = (sc, sz, sy, a, gap, touched)
    return best

def palm_front(hand):
    """the front of the palm, by the roots of the fingers and the web: what meets a grip"""
    P = hand.verts([0.0] * 18)
    return np.where((hand.vf == -1) & (P[:, 1] > 0.07))[0]

def penetration(pose, F, tol=0.0015):
    d = F(pose.verts())
    return int((d < -tol).sum()), float(-d.min()) if len(d) else 0.0

# ---------------------------------------------------------------- the hand on a grip (the gun hand; the support hand on
# a vertical foregrip or round the gun hand)
def seat(pose, F, lat, side_dir, fwd_dir, rounds=3):
    """slide the hand in sideways until the palm meets the grip, then forward until the web meets its back"""
    hand = pose.hand
    palm = sel_of(hand, palm=True)
    # (the palm, the fingers' first joints and the ball of the thumb: the web between thumb and fingers stops on the grip)
    body = np.concatenate([palm, sel_of(hand, [0, 1, 2, 3], [0]), sel_of(hand, [4], [0])])
    for it in range(rounds):
        s = slide(pose, F, body, side_dir, 0.0, 0.12)
        if s is None:
            return False
        pose.t = pose.t + side_dir * s
        s2 = slide(pose, F, body, fwd_dir, 0.0, 0.08)
        if s2 is None:
            return False
        pose.t = pose.t + fwd_dir * s2
        if s < 0.0005 and s2 < 0.0005:
            break
    return True

def wrap(pose, F, fingers=(1, 2, 3)):
    wrapped = 0.0; touch = 0
    for fi in fingers:
        a, touched, ok = close_finger(pose, F, fi, start=[0, 0, 0])
        if not ok:
            return None
        pose.ja[fi * 3:fi * 3 + 3] = a
        wrapped += sum(a); touch += any(touched)
    return wrapped, touch

def section(F, c0, ax, ay, r=0.045, h=0.001, ywin=None):
    """the solid cross-section through c0 in the plane of ax, ay (unit vectors): the piece nearest c0 (only what lies
    between ywin[0] and ywin[1] along ay, if given). Returns its middle and its extent along ax and ay (or None)"""
    from scipy.ndimage import label
    n = int(r / h)
    g = np.arange(-n, n + 1) * h
    A, B = np.meshgrid(g, g, indexing='ij')
    P = c0 + A.reshape(-1, 1) * ax + B.reshape(-1, 1) * ay
    ins = (F(P) < 0).reshape(A.shape)
    if ywin is not None:
        ins &= (B >= ywin[0]) & (B <= ywin[1])
    if not ins.any():
        return None
    lab, k = label(ins)
    # the piece nearest the middle
    idx = np.argwhere(lab > 0)
    d = ((idx - n) ** 2).sum(1)
    pick = lab[tuple(idx[np.argmin(d)])]
    m = lab == pick
    aa = A[m]; bb = B[m]
    lo_a, hi_a = aa.min(), aa.max(); lo_b, hi_b = bb.min(), bb.max()
    mid = c0 + ax * (lo_a + hi_a) / 2 + ay * (lo_b + hi_b) / 2
    return mid, hi_a - lo_a + h, hi_b - lo_b + h

def arm_cost(pose, elbow):
    """how far the forearm (back from the wrist, -Y of the hand) is turned from where the elbow is"""
    return 1.0 - float(np.dot(-pose.R[:, 1], nrm(elbow)))

def grip_hand(gun, hand, F, top, bot, trig, side, cant=0.0, drop=0.0, wrist=False, log=None, keep=4, obliqs=(15, 30, 40),
              elbow=(0.25, -0.35, 1.0), by_trigger=True):
    """a hand round a grip the way a hand takes a pistol grip: the grip lies across the palm on a slant (from the web
    down to the heel of the hand), the palm against its side, the fingers round its front and the thumb round the
    other side"""
    g0 = np.asarray(top); g1 = np.asarray(bot)
    gdir = nrm(g1 - g0)
    fwd = np.array([0, 0, -1.0])
    lat = 1.0 if side == 'r' else -1.0          # the hand's side of the grip (+x right hand)
    rakes = (-8, 0, 8) if not wrist else (-10, 0, 10, 20)
    cands = []
    front = palm_front(hand)
    palm = sel_of(hand, palm=True)
    body = np.concatenate([palm, sel_of(hand, [0, 1, 2, 3], [0])])
    for rk in rakes:
        gd = rot([1, 0, 0], np.radians(rk)) @ gdir
        gf = nrm(fwd - gd * fwd.dot(gd))
        Z = -gd
        X = np.cross(gf, Z)
        R0 = frame(X, gf, Z)
        for roll in (-12, 0, 12):
            for ob in obliqs:
                R = rot(R0[:, 2], np.radians(roll) * lat) @ R0
                R = rot(R[:, 0], np.radians(ob + cant)) @ R
                # the index finger's row (z 0.03 in the hand) through the trigger, so the middle finger's a little below
                # it, under the trigger guard: the grip's cross-section there, between its back and 5.5 cm forward
                tr_ = trig is not None and by_trigger
                s_i = float((np.asarray(trig) - g0) @ gd) if tr_ else 0.0
                for dz in ((-0.004, 0.004, 0.012) if tr_ else (0.02, 0.03, 0.04, 0.05)):
                    s_m = (s_i + 0.023 if tr_ else 0.0) + dz + drop
                    c0 = g0 + gd * s_m + gf * 0.015
                    sec = section(F, c0, R0[:, 0], gf, ywin=(-0.025, 0.04))
                    if sec is None:
                        continue
                    mid, wx, dy = sec
                    if wx > 0.07 or dy > 0.09:
                        continue
                    for yc in (0.06, 0.072, 0.085):
                        ring = np.array([(-0.03 - wx / 2) * lat, yc + dy / 2, 0.0])
                        t = mid - R @ ring + R[:, 0] * 0.03 * lat
                        pose = Pose(hand, R, t, [0.0] * 18)
                        s = slide(pose, F, body, -R[:, 0] * lat, 0.0, 0.08)
                        if s is None:
                            continue
                        pose.t = pose.t - R[:, 0] * lat * s
                        w = wrap(pose, F)
                        if w is None:
                            continue
                        wrapped, touch = w
                        # the fingertips should end round the grip, not on something in front of it (a trigger guard)
                        tips = 0.0
                        for fi in (1, 2, 3):
                            pp = pad_point(hand, pose.ja, fi) @ pose.R.T + pose.t
                            rel_ = pp - mid
                            along_ = rel_ - gd * (rel_ @ gd)
                            tips += max(0.0, np.linalg.norm(along_) - (max(wx, dy) / 2 + 0.012))
                        pd = F(pose.verts(front))
                        palm_gap = max(0.0, np.percentile(pd, 3))
                        if trig is not None:
                            tl = (np.asarray(trig) - pose.t) @ pose.R
                            trow = abs(tl[2] - 0.03) + max(0.0, tl[1] - 0.2) + max(0.0, 0.12 - tl[1])
                        else:
                            trow = 0.0
                        pre = palm_gap * 60 - wrapped * 0.25 - touch * 0.4 + trow * 25 + arm_cost(pose, elbow) * 3 + tips * 40
                        if log is not None:
                            log.append(('pre', round(pre, 3), rk, roll, ob, dz, yc, round(palm_gap * 1000, 1), round(wrapped, 2), touch, round(trow * 1000)))
                        cands.append((pre, (rk, roll, ob, dz, yc), Pose(hand, R, pose.t.copy(), list(pose.ja)), wrapped, touch, palm_gap, tips))
    cands.sort(key=lambda c: c[0])
    best = None
    for pre, prm, pose, wrapped, touch, palm_gap, tips in cands[:keep]:
        tf = trigger_finger(pose, F, trig) if trig is not None else None
        if tf is not None:
            dd, js, sw = tf
            pose.ja[0:3] = js; pose.ja[17] = sw
        else:
            # (no way onto the trigger that stays out of the gun: the index round the grip with the others)
            a, touched, ok = close_finger(pose, F, 0)
            pose.ja[0:3] = a
            wrapped += sum(a); touch += any(touched)
            dd = 0.0 if trig is None else 0.08
        th = close_thumb(pose, F)
        if th is None:
            continue
        pose.ja[15] = th[1]; pose.ja[16] = th[2]; pose.ja[12:15] = th[3]
        n, deep = penetration(pose, F)
        score = n * 1.0 + deep * 400 + dd * 60 + palm_gap * 60 - wrapped * 0.25 - touch * 0.4 + th[0] + arm_cost(pose, elbow) * 3 + tips * 40
        if log is not None:
            log.append((round(score, 3), prm, round(dd * 1000, 1), n, round(wrapped, 2), touch))
        if best is None or score < best[0]:
            best = (score, pose, dict(trig_mm=dd * 1000, pen=n, deep_mm=deep * 1000, palm_gap_mm=palm_gap * 1000,
                    wrapped=wrapped, touch=touch, prm=prm, thumb_gap_mm=th[4] * 1000, tips_mm=tips * 1000))
    return best

# ---------------------------------------------------------------- the support hand under a handguard (or over a handle)
def under_hand(gun, hand, F, at, mode='under', log=None, keep=4, elbow=(-0.45, -0.55, 0.7)):
    at = np.asarray(at)
    fwd = np.array([0, 0, -1.0])
    cands = []
    front = palm_front(hand)
    for roll in ((10, 25, 40, 55) if mode != 'over' else (0, 15, 30)):
        for yaw in (-40, -25, -10, 5):
            if mode == 'over':
                up = np.array([0, -1.0, 0]); Z0 = -fwd
                X = rot(Z0, np.radians(roll)) @ up
            else:
                up = np.array([0, 1.0, 0]); Z0 = fwd
                # palm (+X of the left hand) up, rolled toward the right side; thumb side (+Z) toward the muzzle
                X = rot(Z0, -np.radians(roll)) @ up
            Z = Z0
            Y = np.cross(Z, X)
            R = frame(X, Y, Z)
            R = rot(R[:, 0], np.radians(yaw)) @ R
            # the roots of the fingers (x_h +0.02, y_h 0.1) under the point, a hand's width below
            ref = np.array([0.02, 0.10, 0.0])
            for along in (-0.02, 0.0, 0.02):
                for lat in (-0.012, 0.0, 0.012):
                    t = at + fwd * along - R @ ref - R[:, 0] * 0.06 + np.array([1.0, 0, 0]) * lat
                    pose = Pose(hand, R, t, [0.0] * 18)
                    palm = sel_of(hand, palm=True)
                    body = np.concatenate([palm, sel_of(hand, [0, 1, 2, 3], [0]), sel_of(hand, [4], [0])])
                    s = slide(pose, F, body, R[:, 0], 0.0, 0.14)
                    if s is None or s >= 0.14:
                        continue
                    pose.t = pose.t + R[:, 0] * s
                    w = wrap(pose, F, (0, 1, 2, 3))
                    if w is None:
                        continue
                    wrapped, touch = w
                    pd = F(pose.verts(front))
                    palm_gap = max(0.0, np.percentile(pd, 3))
                    pre = palm_gap * 80 - touch * 0.5 - wrapped * 0.05 + abs(along) * 5 + arm_cost(pose, elbow) * 3
                    cands.append((pre, roll, yaw, along, lat, Pose(hand, R, pose.t.copy(), list(pose.ja)), wrapped, touch, palm_gap))
    cands.sort(key=lambda c: c[0])
    best = None
    for pre, roll, yaw, along, lat, pose, wrapped, touch, palm_gap in cands[:keep]:
        th = close_thumb(pose, F)
        if th is None:
            continue
        pose.ja[15] = th[1]; pose.ja[16] = th[2]; pose.ja[12:15] = th[3]
        n, deep = penetration(pose, F)
        score = n * 1.0 + deep * 400 + palm_gap * 80 - touch * 0.5 - wrapped * 0.05 + th[0] + abs(along) * 5 + arm_cost(pose, elbow) * 3
        if log is not None:
            log.append((round(score, 3), roll, yaw, along, lat, n, touch, round(wrapped, 2)))
        if best is None or score < best[0]:
            best = (score, pose, dict(pen=n, deep_mm=deep * 1000, palm_gap_mm=palm_gap * 1000, wrapped=wrapped, touch=touch,
                    roll=roll, yaw=yaw, along=along, thumb_gap_mm=th[4] * 1000))
    return best

def hand_tris(pose):
    P = pose.verts()
    return P[pose.hand.I]

def xf12(pose):
    R = pose.R; t = pose.t
    return [*R[:, 0], *R[:, 1], *R[:, 2], *t]

def solve(D, glb, rig, hr, hl, verbose=True):
    gun = Gun(D, glb)
    m = gun.m
    g = m['g']
    gx = m.get('gx')
    top = gun.pt(g[0], g[1], gx); bot = gun.pt(g[2], g[3], gx); trig = gun.trig
    c = (top + bot) / 2
    Fr = gun.field('r', c + np.array([0, -0.02, 0.0]), np.array([0.13, 0.15, 0.15]))
    t0 = time.time()
    pistol = m['s'][0] == 'cup'
    el = (0.15, -0.25, 1.0) if pistol else (0.25, -0.35, 1.0)
    br = grip_hand(gun, hr, Fr, top, bot, trig, 'r', wrist=bool(m.get('wrist')), elbow=el)
    if br is None:
        # (the trigger's row gave the hand nowhere to go: down the grip from its top instead, the index still to it)
        br = grip_hand(gun, hr, Fr, top, bot, trig, 'r', wrist=bool(m.get('wrist')), elbow=el, by_trigger=False)
    out = {"model": glb}
    if br is None:
        print(glb, 'NO RIGHT HAND FIT')
        return None
    out["r"] = [float(x) for x in xf12(br[1])]
    out["jr"] = [float(x) for x in br[1].ja]
    out["r_info"] = br[2]
    if verbose:
        print(glb, 'right %.1fs' % (time.time() - t0), {k: (round(v, 2) if isinstance(v, float) else v) for k, v in br[2].items()})
    s = m['s']
    t0 = time.time()
    if s[0] == 'cup':
        # round the gun hand: the gun and the gun hand together
        extra = hand_tris(br[1])
        Fl = gun.field('l', c + np.array([0, -0.02, 0.0]), np.array([0.13, 0.15, 0.15]), extra=extra)
        bl = grip_hand(gun, hl, Fl, top, bot, None, 'l', cant=20.0, drop=0.02, wrist=False, elbow=(-0.3, -0.3, 1.0))
    elif s[0] == 'vgrip':
        vt = gun.pt(s[1], s[2], gun.xc_at(s[1], s[2])); vb = gun.pt(s[3], s[4], gun.xc_at(s[1], s[2]))
        Fl = gun.field('l', (vt + vb) / 2, np.array([0.13, 0.14, 0.14]))
        bl = grip_hand(gun, hl, Fl, vt, vb, None, 'l', elbow=(-0.35, -0.6, 0.7))
    else:
        at = gun.pt(s[1], s[2], gun.xc_at(s[1], s[2]))
        Fl = gun.field('l', at + np.array([0, 0.0, 0]), np.array([0.13, 0.13, 0.13]))
        bl = under_hand(gun, hl, Fl, at, mode=s[0])
    if bl is None:
        print(glb, 'NO LEFT HAND FIT')
        return out
    out["l"] = [float(x) for x in xf12(bl[1])]
    out["jl"] = [float(x) for x in bl[1].ja]
    out["l_info"] = bl[2]
    if verbose:
        print(glb, 'left %.1fs' % (time.time() - t0), {k: (round(v, 2) if isinstance(v, float) else v) for k, v in bl[2].items()})
    out["_poses"] = (br[1], bl[1])
    return out

if __name__ == '__main__':
    D = sys.argv[1]; OUT = sys.argv[2]
    only = sys.argv[3].split(',') if len(sys.argv) > 3 else sorted(M)
    rig = Rig(D + '/rig.json')
    hr = Hand(rig, 'r'); hl = Hand(rig, 'l')
    res = {}
    try:
        res = json.load(open(OUT))
    except Exception:
        pass
    for glb in only:
        if glb in res and '--redo' not in sys.argv:
            continue
        o = solve(D, glb, rig, hr, hl)
        if o:
            o.pop("_poses", None)
            res[glb] = o
            json.dump(res, open(OUT, 'w'), indent=1)
