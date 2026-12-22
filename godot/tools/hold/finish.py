# Fingers laid on (build 72, last pass: "no awkward finger placement"): a finger or thumb that hangs in the air near
# the gun reads as wrong. Every finger of either hand more than 3 mm from anything (the gun, or the other hand where
# they hold together), the gun hand's index on its trigger excepted, is closed again the way a finger closes, all
# three joints together from a fist, opened just until it's clear, so it lies on what it's round or curls into the
# palm; a thumb out in the air is swung and closed onto the gun the same way. Nothing goes in (0.6 mm on a 0.8 mm field).
#   python3 finish.py EXPORT_DIR holds.json [models]
import sys, json, numpy as np
from solve import Gun, Pose, sel_of, hand_tris, close_finger, T_FIST, FIST
from rig import Rig
from hand import Hand
from field import Field
from cup import pose_of

TOUCH = 0.003
TOL = 0.0006
NAMES = ['index', 'middle', 'ring', 'pinky', 'thumb']

def gaps(pose, F):
    d = F(pose.verts())
    out = []
    for f in range(5):
        s = sel_of(pose.hand, [f], [1, 2])
        out.append(float(d[s].min()))
    return out, float(d.min())

def lay_thumb(pose, F):
    hand = pose.hand
    best = None
    for sz in np.linspace(-1.2, 1.2, 13):
        for sy in np.linspace(-1.2, 1.2, 13):
            ja = list(pose.ja); ja[15] = sz; ja[16] = sy; ja[12] = ja[13] = ja[14] = 0.0
            p2 = Pose(hand, pose.R, pose.t, ja)
            a, touched, ok = close_finger(p2, F, 4, start=[0, 0, 0], tol=TOL)
            if not ok:
                continue
            ja[12:15] = a
            p3 = Pose(hand, pose.R, pose.t, ja)
            d = F(p3.verts(sel_of(hand, [4])))
            if d.min() < -TOL:
                continue
            g = float(F(p3.verts(sel_of(hand, [4], [1, 2]))).min())
            # touching; then the least swing from how it was (a thumb flung out sideways is the other awkwardness)
            sc = max(0.0, g - 0.001) * 300 + abs(sz - pose.ja[15]) * 0.4 + abs(sy - pose.ja[16]) * 0.4 + (0 if any(touched) else 2)
            if best is None or sc < best[0]:
                best = (sc, ja, g)
    return best

if __name__ == '__main__':
    D, H = sys.argv[1:3]
    hd = json.load(open(H))
    only = sys.argv[3].split(',') if len(sys.argv) > 3 else sorted(hd)
    rig = Rig(D + '/rig.json'); hands = {'r': Hand(rig, 'r'), 'l': Hand(rig, 'l')}
    for glb in only:
        v = hd[glb]; gun = Gun(D, glb)
        poses = {s: pose_of(hands[s], v[s], v['j' + s]) for s in 'rl'}
        for s in 'rl':
            p = poses[s]
            V = p.verts(); lo = V.min(0) - 0.03; hi = V.max(0) + 0.03
            F = Field(np.concatenate([gun.T, hand_tris(poses['l' if s == 'r' else 'r'])]), lo, hi, 0.0008)
            g0, d0 = gaps(p, F)
            changed = []
            for f in range(4):
                if s == 'r' and f == 0:
                    continue
                if g0[f] <= TOUCH:
                    continue
                a, touched, ok = close_finger(p, F, f, tol=TOL)
                if not ok:
                    continue
                if not any(touched):
                    # (nothing to lie on: curled into the palm as a hand curls, not hooked at the knuckle-straight end)
                    sel = sel_of(p.hand, [f])
                    for c in (1.0, 0.9, 0.8, 0.7):
                        tr = [FIST[0] * c * 0.85, FIST[1] * c * 0.9, FIST[2] * c * 0.9]
                        jj = list(p.ja); jj[f * 3:f * 3 + 3] = tr
                        if F(Pose(p.hand, p.R, p.t, jj).verts(sel)).min() >= -TOL:
                            a = tr
                            break
                old = list(p.ja[f * 3:f * 3 + 3])
                p.ja[f * 3:f * 3 + 3] = a
                g1, d1 = gaps(p, F)
                if d1 < min(d0, -TOL) - 1e-4 or (g1[f] > g0[f] - 0.001 and abs(a[0] - old[0]) < 0.2):
                    p.ja[f * 3:f * 3 + 3] = old
                    continue
                changed.append('%s %.0f->%.0f mm' % (NAMES[f], g0[f] * 1000, g1[f] * 1000))
            g0, d0 = gaps(p, F)
            if g0[4] > TOUCH:
                b = lay_thumb(p, F)
                if b is not None and b[2] < g0[4] - 0.002:
                    p.ja = b[1]
                    changed.append('thumb %.0f->%.0f mm' % (g0[4] * 1000, b[2] * 1000))
            if changed:
                v['j' + s] = [round(float(x), 5) for x in p.ja]
                print('%-20s %s %s' % (glb, s, ', '.join(changed)), flush=True)
        json.dump(hd, open(H, 'w'), indent=None, separators=(',', ':'))
