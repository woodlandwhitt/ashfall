# The support hand on a handgun, thumbs forward (build 72, third pass): the first holds let the left hand lie flat on
# the grip's left side with its fingers straight up the frame, or float a few centimetres off the gun hand. As it's
# done: the support palm fills the grip's left side under the gun hand's thumb, its fingers run forward and down and
# wrap round the front of the gun hand's fingers under the trigger guard, and its thumb lies forward along the frame
# under the slide. Searched over the fingers' slope, how far they turn in round the front, the palm's roll and where
# on the grip it sits; the hand slid in to the grip and the gun hand, the fingers closed onto them, the thumb laid on.
#   python3 cup.py EXPORT_DIR holds.json [models]   (rewrites "l" and "jl" for the handguns' "cup" holds)
import sys, json, numpy as np
from solve import (Gun, Pose, nrm, frame, rot, sel_of, slide, close_finger, pad_point, hand_tris, xf12, penetration,
                   palm_front, TOL)
from rig import Rig
from hand import Hand

def pose_of(hand, a12, ja):
    R = np.stack([a12[0:3], a12[3:6], a12[6:9]], 1)
    return Pose(hand, R, np.array(a12[9:12]), list(ja))

PALM = np.array([0.035, 0.075, 0.0])

def lay_thumb(pose, F, fwd):
    """the thumb swung up and forward along the frame and closed onto it: the setting that points it most along fwd
    while touching and clear"""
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
            rel = hand.rel(ja)
            R_ = hand.R
            b1 = rel[R_.idx['thumb_02_l']][:3, 3]; b4 = rel[R_.idx['thumb_04_leaf_l']][:3, 3]
            d = pose.R @ nrm(b4 - b1)
            gap = max(0.0, F(Pose(hand, pose.R, pose.t, ja).verts(sel)).min())
            sc = (1.0 - float(d @ fwd)) * 2.0 + gap * 60 + (0 if any(touched) else 0.6)
            if best is None or sc < best[0]:
                best = (sc, sz, sy, a)
    return best

def cup_hand(gun, hl, F, top, bot, rpose, log=None):
    g0 = np.asarray(top); g1 = np.asarray(bot)
    gd = nrm(g1 - g0)
    fwd = np.array([0, 0, -1.0])
    gf = nrm(fwd - gd * fwd.dot(gd))
    palm = sel_of(hl, palm=True)
    body = np.concatenate([palm, sel_of(hl, [0, 1, 2, 3], [0]), sel_of(hl, [4], [0])])
    front = palm_front(hl)
    RV = rpose.verts()
    best = None
    for a in (35, 50, 65):
        for yaw in (0, 20, 35):
            for roll in (-25, -10, 5):
                Y = np.array([0, -np.sin(np.radians(a)), -np.cos(np.radians(a))])
                Y = rot([0, 1, 0], -np.radians(yaw)) @ Y
                X = nrm(np.array([1.0, 0, 0]) - Y * Y[0])
                X = rot(Y, np.radians(roll)) @ X
                R = frame(X, Y, np.cross(X, Y))
                for s in (0.015, 0.03, 0.045, 0.06):
                    for f in (-0.025, -0.01, 0.005):
                        P0 = g0 + gd * s + gf * f
                        t = P0 + np.array([-0.07, 0, 0]) - R @ PALM
                        pose = Pose(hl, R, t, [0.0] * 18)
                        sl = slide(pose, F, body, np.array([1.0, 0, 0]), 0.0, 0.1)
                        if sl is None or sl >= 0.0999:
                            continue
                        pose.t = pose.t + np.array([sl, 0, 0])
                        wrapped = 0.0; touch = 0; ok = True
                        for fi in (0, 1, 2, 3):
                            ang, touched, fine = close_finger(pose, F, fi, start=[0, 0, 0])
                            if not fine:
                                ok = False; break
                            pose.ja[fi * 3:fi * 3 + 3] = ang
                            wrapped += sum(ang); touch += any(touched)
                        if not ok:
                            continue
                        # the fingertips round the front, toward the gun hand's side; the palm on the grip
                        reach = 0.0
                        for fi in (1, 2, 3):
                            pp = pad_point(hl, pose.ja, fi) @ pose.R.T + pose.t
                            reach += min(0.02, pp[0] - (gun.xc - 0.01))
                        pd = F(pose.verts(front))
                        palm_gap = max(0.0, np.percentile(pd, 5))
                        arm = 1.0 - float(np.dot(-R[:, 1], nrm(np.array([-0.35, -0.45, 0.8]))))
                        pre = palm_gap * 250 - wrapped * 0.2 - touch * 0.4 - reach * 30 + arm * 2
                        if best is None or pre < best[0] - 1e-9:
                            cand = (pre, Pose(hl, R, pose.t.copy(), list(pose.ja)), dict(a=a, yaw=yaw, roll=roll, s=s, f=f, palm_gap_mm=round(palm_gap * 1000, 1),
                                    wrapped=round(wrapped, 2), touch=touch, reach_mm=round(reach * 1000, 1), arm=round(arm, 2)))
                            # the thumb, then the whole hand clear
                            th = lay_thumb(cand[1], F, nrm(np.array([0, 0.15, -1.0])))
                            if th is None:
                                continue
                            p = cand[1]; p.ja[15] = th[1]; p.ja[16] = th[2]; p.ja[12:15] = th[3]
                            n, deep = penetration(p, F, tol=0.0008)
                            if n:
                                continue
                            sc = pre + th[0] * 0.5
                            if best is None or sc < best[0]:
                                cand[2]['thumb'] = round(th[0], 2)
                                best = (sc, p, cand[2])
    return best

if __name__ == '__main__':
    D, Hf = sys.argv[1:3]
    hd = json.load(open(Hf))
    rig = Rig(D + '/rig.json'); hr = Hand(rig, 'r'); hl = Hand(rig, 'l')
    kinds = {g: (v['s'] if isinstance(v['s'], str) else v['s'][0]) for g, v in hd.items()}
    only = sys.argv[3].split(',') if len(sys.argv) > 3 else sorted(g for g in hd if kinds[g] == 'cup')
    for glb in only:
        h = hd[glb]; gun = Gun(D, glb); m = gun.m; g = m['g']
        top = gun.pt(g[0], g[1], m.get('gx')); bot = gun.pt(g[2], g[3], m.get('gx'))
        rp = pose_of(hr, h['r'], h['jr'])
        c = (top + bot) / 2
        F = gun.field('cup', c + np.array([-0.03, -0.02, -0.02]), np.array([0.11, 0.12, 0.12]), extra=hand_tris(rp), h=0.001)
        b = cup_hand(gun, hl, F, top, bot, rp)
        if b is None:
            print('%-20s no cup found' % glb, flush=True)
            continue
        h['l'] = [round(float(v), 5) for v in xf12(b[1])]
        h['jl'] = [round(float(v), 5) for v in b[1].ja]
        print('%-20s %s' % (glb, json.dumps(b[2])), flush=True)
        json.dump(hd, open(Hf, 'w'), indent=None, separators=(',', ':'))
