# Magazines that are only a part of a gun's one mesh (build 72): the pieces that make the magazine, found as the
# mesh's connected pieces nearest a point read off its side view (PICK, u/y cm), written into holds.json as "mp":
# a point on each piece (the middle of one of its triangles, the gun's fitted frame), from which viewmodel.gd
# _split_mag() finds the same pieces in the game and cuts them out into a mesh of their own for the reload to take
# out and put back. "m" (where the hand takes a magazine and seats one) is set to the middle of its foot.
#   python3 mags.py EXPORT_DIR holds.json
import sys, json, numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from solve import Gun

PICK = {
    "AssaultRifle2_2": [(18, -10)],
    "AssaultRifle_3": [(38, -12)],
    "Bullpup_1": [(-17, -2)],
    "SubmachineGun_3": [(12.5, -8)],
    "lp_battle_rifle": [(-4, -3)],
    "lp_bullpup": [(-19.5, -1)],
    "lp_marksman": [(-6, -4.5), (-7, -6.8)],
    "lp_drum_shotgun": [("box", -3, 12.5, -11, 4)],     # (every piece wholly inside: the drum's rings and hub)
}

def pieces(T):
    P = T.reshape(-1, 3)
    key = np.round(P / 1e-5).astype(np.int64)
    _, inv = np.unique(key, axis=0, return_inverse=True)
    inv = inv.reshape(-1, 3)
    nv = inv.max() + 1; nt = len(T)
    rows = np.repeat(np.arange(nt), 3); cols = inv.ravel() + nt
    A = coo_matrix((np.ones(len(rows)), (rows, cols)), shape=(nt + nv, nt + nv))
    return connected_components(A, directed=False)[1][:nt]

if __name__ == '__main__':
    D, H = sys.argv[1:3]
    hd = json.load(open(H))
    for glb, pts in PICK.items():
        g = Gun(D, glb); T = g.T; lab = pieces(T); C = T.mean(1)
        sel = []
        for pt in pts:
            if pt[0] == "box":
                _, u0, u1, y0, y1 = pt
                for l in np.unique(lab):
                    Q = T[lab == l].reshape(-1, 3)
                    if (-Q[:, 2]).min() >= u0 / 100 and (-Q[:, 2]).max() <= u1 / 100 and Q[:, 1].min() >= y0 / 100 and Q[:, 1].max() <= y1 / 100:
                        sel.append(int(l))
                continue
            u, y = pt
            p = np.array([g.xc, y / 100, -u / 100])
            l = int(lab[np.argmin(np.linalg.norm((C - p)[:, 1:], axis=1))])
            if l not in sel:
                sel.append(l)
        seeds = [[round(float(v), 5) for v in C[np.where(lab == l)[0][0]]] for l in sel]
        S = T[np.isin(lab, sel)].reshape(-1, 3)
        # the foot: the lowest 8 mm of it
        foot = S[S[:, 1] < S[:, 1].min() + 0.008]
        u = -foot[:, 2].mean(); y = S[:, 1].min()
        hd[glb]['mp'] = seeds
        hd[glb]['m'] = [hd[glb]['m'][0], round(float(u) * 100, 1), round(float(y) * 100, 1)]
        print('%-16s pieces %s (%d tris) foot u %.1f y %.1f cm' % (glb, sel, int(np.isin(lab, sel).sum()), u * 100, y * 100))
    json.dump(hd, open(H, 'w'), indent=None, separators=(',', ':'))
