# The index finger onto the trigger again (build 72), with the trigger point first brought out to the gun's surface
# (read off a side profile, some lie inside a blaster's body: the pad can only rest on its skin), straight down from
# where it was marked. Only the index finger's joints change.
import sys, json, numpy as np
from solve import Gun, Pose, trigger_finger, close_finger, sel_of, TOL
from rig import Rig
from hand import Hand

def snap(F, T):
    if F(T[None])[0] >= 0:
        return T
    for k in range(1, 60):
        q = T + np.array([0, -0.001 * k, 0])
        if F(q[None])[0] >= 0.0005:
            return q
    return T

if __name__ == '__main__':
    D, H = sys.argv[1:3]
    rig = Rig(D + '/rig.json'); hr = Hand(rig, 'r')
    hd = json.load(open(H))
    only = sys.argv[3].split(',') if len(sys.argv) > 3 else sorted(hd)
    for glb in only:
        h = hd[glb]
        g = Gun(D, glb); m = g.m
        T = g.pt(*m['t'], m.get('gx'))
        R = np.stack([h['r'][0:3], h['r'][3:6], h['r'][6:9]], 1)
        pose = Pose(hr, R, np.array(h['r'][9:12]), list(h['jr']))
        top = g.pt(m['g'][0], m['g'][1], m.get('gx'))
        F = g.field('r', top + np.array([0, -0.02, 0]), np.array([0.13, 0.15, 0.15]))
        T2 = snap(F, T)
        from solve import pad_point
        before = np.linalg.norm(pad_point(hr, pose.ja) @ R.T + pose.t - T2)
        tf = trigger_finger(pose, F, T2)
        if tf is not None and tf[0] < before - 0.001:
            dd, js, sw = tf
            h['jr'][0:3] = [round(float(x), 5) for x in js]; h['jr'][17] = round(float(sw), 5)
            print('%-20s trigger %+.1f mm down; index %.1f -> %.1f mm' % (glb, (T2[1] - T[1]) * 1000, before * 1000, dd * 1000))
        else:
            print('%-20s trigger %+.1f mm down; index stays %.1f mm' % (glb, (T2[1] - T[1]) * 1000, before * 1000))
    json.dump(hd, open(H, 'w'), indent=None, separators=(',', ':'))
