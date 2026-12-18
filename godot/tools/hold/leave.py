# How the support hand leaves its hold for a reload (and comes back), clear of the gun all the way (build 72): from the
# hold, the palm moving 6 cm one of a few ways while the fingers go from the hold's to an open set, every step tested
# against the gun. Writes holds.json "leave": [dx, dy, dz, open set (0..3)] (gun frame); viewmodel.gd follows it.
import sys, json, numpy as np
from solve import Gun, Pose, nrm
from rig import Rig
from hand import Hand

RL_HAND = [0.5, 0.7, 0.5, 0.5, 0.7, 0.5, 0.5, 0.7, 0.5, 0.5, 0.7, 0.5, 0.2, 0.2, 0.1, -1.0, 0.8, 0.0]

def open_sets(jl):
    jl = list(jl)
    a = [x * 0.3 for x in jl[:15]] + jl[15:]                       # every joint opened, the thumb's swing kept
    b = list(RL_HAND)                                               # the reload's own hand
    c = [x * 0.3 for x in jl[:15]] + [RL_HAND[15], RL_HAND[16], jl[17] if len(jl) > 17 else 0.0]   # opened, thumb out
    d = list(jl)                                                    # as held (slid off)
    return [a, b, c, d]

def path_ok(hand, F, R, t0, d, j0, j1, steps=10, tol=0.0018):
    # (no deeper than the hold itself touches: on a 2 mm grid a hand resting on the gun reads a little in)
    start = F(hand.verts(j0) @ R.T + t0).min()
    tol = tol - min(0.0, start)
    worst = 0.0
    for k in range(1, steps + 1):
        s = k / steps
        ja = [x + (y - x) * s for x, y in zip(j0, j1)]
        P = hand.verts(ja) @ R.T + t0 + d * 0.06 * s
        m = F(P).min()
        if m < -tol:
            return False, m
        worst = min(worst, m)
    return True, worst

if __name__ == '__main__':
    D, H = sys.argv[1:3]
    only = sys.argv[3].split(',') if len(sys.argv) > 3 else None
    rig = Rig(D + '/rig.json'); hl = Hand(rig, 'l')
    hd = json.load(open(H))
    for glb in (only or sorted(hd)):
        h = hd[glb]
        if 'l' not in h:
            continue
        g = Gun(D, glb)
        R = np.stack([h['l'][0:3], h['l'][3:6], h['l'][6:9]], 1); t0 = np.array(h['l'][9:12])
        palm = R @ np.array([0.035, 0.075, 0.0]) + t0
        F = g.field('leave', palm, np.array([0.2, 0.2, 0.2]), h=0.002)
        X = R[:, 0]; Y = R[:, 1]
        dirs = [-X, nrm(-X + np.array([0, -1.0, 0])), np.array([0, -1.0, 0]), nrm(np.array([-1.0, -1.0, 0])),
                np.array([-1.0, 0, 0]), -Y, nrm(-X - Y), nrm(-Y + np.array([0, -1.0, 0]))]
        # (then, if none of those is clear, every way round: build 72, for the minigun's handle)
        n = 48
        for k in range(n):
            zz = 1 - 2 * (k + 0.5) / n; rr = np.sqrt(1 - zz * zz); ph = k * 2.39996
            dirs.append(np.array([rr * np.cos(ph), zz, rr * np.sin(ph)]))
        sets = open_sets(h['jl'])
        # (the first way that stays clear, in order of preference; else the one that goes in least)
        best = None
        least = None
        for si in (2, 0, 1, 3):
            for di, d in enumerate(dirs):
                ok, m = path_ok(hl, F, R, t0, d, h['jl'], sets[si], tol=1.0)
                if m >= -0.0018 and best is None:
                    best = (si, d)
                if least is None or m > least[0]:
                    least = (m, si, d)
        if best is None:
            print('%-20s no clear way off: the least in %.1f mm' % (glb, -least[0] * 1000))
            best = (least[1], least[2])
        si, d = best
        h['leave'] = [round(float(x), 4) for x in d] + [si]
        print('%-20s leaves %s with open set %d' % (glb, np.round(d, 2), si))
    json.dump(hd, open(H, 'w'), indent=None, separators=(',', ':'))
