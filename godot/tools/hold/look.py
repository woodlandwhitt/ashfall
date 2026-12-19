# renders of a solved hold: each hand from four sides, the gun round it
import sys, json, numpy as np
from view import render, look, sheet
from solve import Gun, Pose, hand_tris
from rig import Rig, xf
from hand import Hand

def pose_from(hand, a12, ja):
    R = np.stack([a12[0:3], a12[3:6], a12[6:9]], 1)
    return Pose(hand, R, np.array(a12[9:12]), ja)

def views(gun, poses, centre, dist=0.32, W=420):
    parts = [(gun.T, (150, 150, 160))]
    cols = [(230, 150, 110), (110, 170, 230)]
    for i, p in enumerate(poses):
        if p is not None:
            parts.append((hand_tris(p), cols[i]))
    c = np.asarray(centre)
    cams = [('right', c + np.array([dist, 0.02, 0.0])), ('left', c + np.array([-dist, 0.02, 0.0])),
            ('below', c + np.array([0.05, -dist, 0.03])), ('front-right', c + np.array([dist * 0.6, 0.06, -dist * 0.8])),
            ('behind-left', c + np.array([-dist * 0.55, 0.1, dist * 0.8])), ('above-right', c + np.array([dist * 0.5, dist * 0.8, 0.05]))]
    ims = []
    for name, eye in cams:
        up = (0, 0, -1) if name == 'below' else ((0, 0, -1) if name == 'above-right' else (0, 1, 0))
        ims.append(render(parts, look(eye, c, up), W, W, fov=38))
    return sheet(ims, 3, [n for n, _ in cams])

if __name__ == '__main__':
    D, H, glb, out = sys.argv[1:5]
    rig = Rig(D + '/rig.json'); hr = Hand(rig, 'r'); hl = Hand(rig, 'l')
    hd = json.load(open(H))[glb]
    gun = Gun(D, glb)
    pr = pose_from(hr, hd['r'], hd['jr'])
    pl = pose_from(hl, hd['l'], hd['jl']) if 'l' in hd else None
    views(gun, [pr, pl], pr.t + pr.R @ np.array([-0.03, 0.08, 0.0])).save(out + '_r.png')
    if pl is not None:
        views(gun, [pr, pl], pl.t + pl.R @ np.array([0.03, 0.08, 0.0])).save(out + '_l.png')
