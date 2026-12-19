# Two more kinds of awkward fingers (build 72, last pass), seen in close-up renders of every hold:
# - a support hand under a handguard with its thumb standing straight up the handguard's side ("thumbs up"): leaned
#   forward toward the muzzle as far as the hand's placement lets it, still touching the side (it can't lie flat
#   along the side without the whole hand turning; the metacarpal's bend is searched free of the other two joints);
# - a support hand on the side of a short gun (an SMG or machine pistol) with its index pointing up past the top of
#   the gun into the air: swung down to lie level along the side, pointing at the muzzle, the way a support index
#   lies along a frame. A foregrip index left floating is closed round the grip.
# Hooked fingers (straight at the knuckle, bent at the middle joints) were tried too and left alone: on a handguard
# they are what wraps the far side, and knuckle-led curls pushed the fingertips up past its top.
# What --b72test made of it: the leaned thumbs were clear at rest here but in the game went into the gun as the hand
# closed back on the hold at the end of a reload (up to 92 points) or at rest on 12 of the 14; those were put back.
# Kept: two blasters' thumbs and the three side-held guns' index. Always run --b72test after this.
#   python3 finish2.py EXPORT_DIR holds.json [models]
import sys, json, numpy as np
from solve import Gun, Pose, sel_of, hand_tris, close_finger, nrm
from rig import Rig
from hand import Hand
from field import Field
from cup import pose_of

TOL = 0.0006

def tip_dir(hand, ja, R, fi):
    rel = hand.rel(ja)
    nm = ['index', 'middle', 'ring', 'pinky', 'thumb'][fi]
    a = rel[hand.R.idx['%s_02_%s' % (nm, hand.side)]][:3, 3]; b = rel[hand.R.idx['%s_04_leaf_%s' % (nm, hand.side)]][:3, 3]
    return R @ nrm(b - a)

TGT = nrm(np.array([0.0, 0.4, -0.92]))

def thumb_cost(d, g):
    return (1.0 - float(d @ TGT)) * 2.5 + max(0.0, g - 0.0015) * 300

def thumb_forward(p, F):
    # the metacarpal's bend free of the other two joints, so the thumb can lie forward along the side and not only
    # stand up it (one swing alone moves it only across the palm)
    hand = p.hand
    sel = sel_of(hand, [4]); seg = sel_of(hand, [4], [1, 2])
    best = None
    for sz in np.linspace(-1.2, 1.2, 13):
        for sy in np.linspace(-1.5, 1.5, 11):
            for m in np.linspace(-0.3, 1.2, 6):
                for k in (0.0, 0.3, 0.6):
                    ja = list(p.ja); ja[15] = sz; ja[16] = sy; ja[12:15] = [m, k, k * 0.8]
                    q = Pose(hand, p.R, p.t, ja)
                    if F(q.verts(sel)).min() < -TOL:
                        continue
                    d = tip_dir(hand, ja, p.R, 4)
                    if d[0] > 0.4:
                        continue
                    g = float(F(q.verts(seg)).min())
                    sc = thumb_cost(d, g) + 0.1 * abs(sy - p.ja[16])
                    if best is None or sc < best[0]:
                        best = (sc, ja, g, d)
    return best

def index_round(p, F):
    hand = p.hand
    sel = sel_of(hand, [0]); seg = sel_of(hand, [0], [1, 2])
    best = None
    for m in np.linspace(-0.2, 1.5, 12):
        for pi in np.linspace(0.0, 1.7, 12):
            for di in (0.0, 0.3, 0.6, 0.9):
                if di > pi * 0.9 + 0.15:
                    continue
                ja = list(p.ja); ja[0:3] = [m, pi, di]
                q = Pose(hand, p.R, p.t, ja)
                d = F(q.verts(sel))
                if d.min() < -TOL:
                    continue
                g = float(F(q.verts(seg)).min())
                # touching, and as closed as it goes (a hand round a grip), its tip not out in the air
                sc = max(0.0, g - 0.0015) * 300 - (m + pi + di) * 0.4
                if best is None or sc < best[0]:
                    best = (sc, ja, g)
    return best

ITGT = nrm(np.array([0.0, 0.12, -1.0]))

def index_level(p, F):
    # an index laid along the gun's side pointing up into the air, its tip over the top: swung down to lie level
    # along the side, pointing at the muzzle, the way a support index lies along a frame
    hand = p.hand
    sel = sel_of(hand, [0]); seg = sel_of(hand, [0], [1, 2])
    best = None
    for sw in np.linspace(-1.0, 0.2, 13):
        for m in np.linspace(-0.4, 0.4, 9):
            for pi in (0.0, 0.15, 0.3):
                ja = list(p.ja); ja[0:3] = [m, pi, pi * 0.6]; ja[17] = sw
                q = Pose(hand, p.R, p.t, ja)
                if F(q.verts(sel)).min() < -TOL:
                    continue
                g = float(F(q.verts(seg)).min())
                d = tip_dir(hand, ja, p.R, 0)
                sc = (1.0 - float(d @ ITGT)) * 2.5 + max(0.0, g - 0.0015) * 300 + abs(sw) * 0.2
                if best is None or sc < best[0]:
                    best = (sc, ja, g, d)
    return best

if __name__ == '__main__':
    D, H = sys.argv[1:3]
    hd = json.load(open(H))
    only = sys.argv[3].split(',') if len(sys.argv) > 3 else sorted(hd)
    rig = Rig(D + '/rig.json'); hands = {'r': Hand(rig, 'r'), 'l': Hand(rig, 'l')}
    for glb in only:
        v = hd[glb]; gun = Gun(D, glb)
        kind = v['s'] if isinstance(v['s'], str) else v['s'][0]
        pr = pose_of(hands['r'], v['r'], v['jr']); p = pose_of(hands['l'], v['l'], v['jl'])
        V = p.verts(); lo = V.min(0) - 0.03; hi = V.max(0) + 0.03
        F = Field(np.concatenate([gun.T, hand_tris(pr)]), lo, hi, 0.0008)
        msg = []
        if kind in ('under', 'pump'):
            d0 = tip_dir(hands['l'], p.ja, p.R, 4)
            g0 = float(F(p.verts(sel_of(hands['l'], [4], [1, 2]))).min())
            s0 = thumb_cost(d0, g0)
            if d0[1] > 0.75:
                b = thumb_forward(p, F)
                if b is not None and b[0] < s0 - 0.25:
                    p.ja = b[1]
                    msg.append('thumb (%.2f %.2f %.2f) -> (%.2f %.2f %.2f), %.0f mm off' % (*d0, *b[3], b[2] * 1000))
        if kind == 'vgrip' and sum(p.ja[0:3]) < 0.6:
            d0 = tip_dir(hands['l'], p.ja, p.R, 0)
            if d0[1] > 0.4:
                b = index_level(p, F)
                if b is not None and b[3][1] < d0[1] - 0.2:
                    p.ja = b[1]
                    msg.append('index (%.2f %.2f %.2f) -> (%.2f %.2f %.2f), %.0f mm off' % (*d0, *b[3], b[2] * 1000))
        elif kind == 'vgrip':
            g0 = float(F(p.verts(sel_of(hands['l'], [0], [1, 2]))).min())
            if g0 > 0.003 or sum(p.ja[0:3]) < 0.6:
                b = index_round(p, F)
                if b is not None and b[2] < 0.004 and sum(b[1][0:3]) > sum(p.ja[0:3]) + 0.3:
                    p.ja = b[1]
                    msg.append('index %.0f -> %.0f mm off, joints %s' % (g0 * 1000, b[2] * 1000, np.round(b[1][0:3], 2)))
        if msg:
            v['jl'] = [round(float(x), 5) for x in p.ja]
            print('%-20s %s' % (glb, '; '.join(msg)), flush=True)
        json.dump(hd, open(H, 'w'), indent=None, separators=(',', ':'))
