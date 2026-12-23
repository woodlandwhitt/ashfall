import json, numpy as np, sys
from rig import Rig, xf
D = sys.argv[1]
R = Rig(D + '/rig.json')
c = json.load(open(D + '/check.json'))
# forward kinematics: the animation pose, the right hand's fingers set as the export set them
ja = [0.4, 0.5, 0.6, 0.1, 0.2, 0.3, 0.0, 0.0, 0.0, 0.7, 0.7, 0.7, 0.3, 0.2, 0.1, 0.25, -0.3, 0.15]
L = list(R.pose)
for b, t in R.finger_locals('r', ja).items():
    L[b] = t
G = R.chain_global(L)
Gc = [xf(a) for a in c['gpose']]
err = max(np.abs(G[i] - Gc[i]).max() for i in range(len(G)))
print('FK max err', err)
worst = sorted(((np.abs(G[i] - Gc[i]).max(), R.names[i]) for i in range(len(G))), reverse=True)[:5]
print(worst)
P = R.skin(Gc)
SG = xf(c['skel_global'])
P = (SG[:3, :3] @ P.T).T + SG[:3, 3]
side = np.array([R.names[b][-2:] for b in R.vbone])
for s in 'lr':
    ref = np.array(c[s]); mine = P[side == '_' + s]
    print(s, len(ref), len(mine), np.abs(ref - mine).max() if len(ref) == len(mine) else 'count differs')
