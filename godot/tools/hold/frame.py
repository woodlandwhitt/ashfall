# Where each gun sits in the first-person view (build 72): as near as it can be while everything of it in front of
# the eye stays below the crosshair (TOP, in halves of the view's height) and both palms stay in view; written into
# holds.json as "at": [palm across, palm down (halves of the view's height), palm depth (m)] for the gun hand's palm,
# which scripts/viewmodel.gd _frame() places there (the view is VM_FOV tall whatever the screen).
import sys, json, numpy as np
from solve import Gun
from look import pose_from
from rig import Rig
from hand import Hand

VM_FOV = 62.0
K = np.tan(np.radians(VM_FOV / 2))
PALM_R = np.array([-0.035, 0.075, 0.0]); PALM_L = np.array([0.035, 0.075, 0.0])
TOP = -0.04
BAND = 0.24         # nearer than this, anything of the gun no higher than BAND_TOP
BAND_TOP = -0.62         # the gun's top no higher than this on screen
NEAR = 0.14         # nearer than this (or behind the eye) a part of it must pass below the eye by CHIN
CHIN = 0.05

PITCH_LONG = 0.09   # the muzzle a little down (aimed below the crosshair, as from the hip), radians
PITCH_PISTOL = 0.05

def rx(a):
    c, s = np.cos(a), np.sin(a)
    return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])

def frame(T, pr, pl, pistol):
    P = T.reshape(-1, 3)
    # turned muzzle-down about the gun hand's palm
    Rp = rx(-(PITCH_PISTOL if pistol else PITCH_LONG))
    P = (P - pr) @ Rp.T + pr
    pl = Rp @ (pl - pr) + pr
    xn = 0.36 if pistol else 0.66
    best = None
    for d in np.arange(0.3 if not pistol else 0.34, 0.57 if not pistol else 0.5, 0.01):
        # camera space = fitted + off, off = (x - pr.x, dy, -d - pr.z); dy found from the top
        x = xn * K * d
        oz = -d - pr[2]
        zc = P[:, 2] + oz
        front = -zc > NEAR
        # in front: y + dy <= TOP * K * depth; near or behind: y + dy <= -CHIN; and what's within BAND of the eye (the
        # stock, the back of the receiver) low in the view, in its corner, not filling the side of it
        top = np.where(-zc < BAND, BAND_TOP, TOP)
        lim = np.where(front, top * K * (-zc) - P[:, 1], -CHIN - P[:, 1])
        # (only what's near the eye's line across: a stock far out to the side can't come up into the view)
        xc = P[:, 0] + (x - pr[0])
        lim = np.where(np.abs(xc) < 0.25, lim, 1.0)
        dy = lim.min()
        yr = (pr[1] + dy) / (K * d)
        zl = -(pl[2] + oz)
        yl = (pl[1] + dy) / (K * zl) if zl > 0.05 else -9
        xl = (pl[0] + x - pr[0]) / (K * zl) if zl > 0.05 else 9
        sc = min(yr, yl)
        ok = sc >= -0.76 and abs(xl) < 1.4
        # (as near a comfortable distance as the rest allows: a gun right up at the face looks like a toy)
        key = (ok, -abs(d - (0.45 if pistol else 0.43)) if ok else sc)
        if best is None or key > best[0]:
            best = (key, d, yr, yl, xl)
    _, d, yr, yl, xl = best
    return [round(float(xn), 3), round(float(max(-0.9, min(-0.3, yr))), 3), round(float(d), 3)], (yr, yl, xl)

if __name__ == '__main__':
    D, H = sys.argv[1:3]
    rig = Rig(D + '/rig.json'); hr = Hand(rig, 'r'); hl = Hand(rig, 'l')
    hd = json.load(open(H))
    for glb, h in sorted(hd.items()):
        if 'r' not in h or 'l' not in h:
            continue
        g = Gun(D, glb)
        R = np.stack([h['r'][0:3], h['r'][3:6], h['r'][6:9]], 1); pr = R @ PALM_R + np.array(h['r'][9:12])
        L = np.stack([h['l'][0:3], h['l'][3:6], h['l'][6:9]], 1); pl = L @ PALM_L + np.array(h['l'][9:12])
        at, info = frame(g.T, pr, pl, h.get('s') == 'cup')
        h['at'] = at
        print('%-22s at %s  right %.2f left %.2f left-x %.2f' % (glb, at, *info))
    json.dump(hd, open(H, 'w'), indent=None, separators=(',', ':'))
