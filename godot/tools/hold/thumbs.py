# (build 102) The support thumb on every handguard and pump, laid forward along the gun's side instead of hooked up over
# it or off in the air. The hand stays where it is; only the thumb's five numbers change.
#   python3 thumbs.py EXPORT_DIR holds.json OUT.json [models]
import sys, json, numpy as np
from rig import Rig
from hand import Hand
from solve import Gun, nrm
from pistol import Table

if __name__ == '__main__':
    D, Hf, O = sys.argv[1:4]
    hd = json.load(open(Hf)); hand = Hand(Rig(D + '/rig.json'), 'l'); tab = Table(hand); idx = hand.R.idx
    # a finer, less bent set of thumbs than the handguns': bend 0 to 0.8
    sz = np.linspace(-1.2, 1.2, 13); sy = np.linspace(-1.2, 1.2, 13); bd = [(a, b) for a in (0.0, 0.2, 0.4) for b in (0.0, 0.25, 0.5)]
    J = [[a, b, b * 0.8, z, y] for z in sz for y in sy for a, b in bd]
    V = []; E = []
    for q in J:
        ja = [0.0] * 18; ja[12:17] = q
        V.append(hand.verts(ja, tab.tsel)); r = hand.rel(ja, [idx['thumb_02_l'], idx['thumb_04_leaf_l']])
        E.append(np.concatenate([r[idx['thumb_02_l']][:3, 3], r[idx['thumb_04_leaf_l']][:3, 3]]))
    V = np.array(V); E = np.array(E); J = np.array(J)
    out = {}
    only = sys.argv[4].split(',') if len(sys.argv) > 4 else sorted(hd)
    for glb in only:
        h = hd[glb]; k = h['s'] if isinstance(h['s'], str) else h['s'][0]
        if k not in ('under', 'pump'):
            continue
        a = h['l']; R = np.stack([a[0:3], a[3:6], a[6:9]], 1); t = np.array(a[9:12])
        g = Gun(D, glb); lat = g.P[np.abs(g.P[:, 2] - (t + R @ np.array([0.03, 0.1, 0.09]))[2]) < 0.05]
        F = g.field('th', t + R @ np.array([0.02, 0.07, 0.04]), np.array([0.11, 0.11, 0.11]), h=0.00125)
        # (the gun's top over the hand, from its solid: a long part has no vertices in its middle)
        zc = (t + R @ np.array([0.03, 0.1, 0.09]))[2]; ys = np.arange(t[1] - 0.02, t[1] + 0.2, 0.002)
        col = np.array([[F(np.stack([np.full(len(ys), x), ys, np.full(len(ys), z)], 1)) < 0 for x in np.linspace(g.xc - 0.015, g.xc + 0.015, 5)] for z in (zc - 0.02, zc, zc + 0.02)]).any((0, 1))
        top = ys[col].max() if col.any() else 9.0
        def rate(v, e):
            d = F(v.reshape(-1, 3) @ R.T + t).reshape(len(v), -1)
            tip = np.maximum(0, d[:, tab.tj == 2].min(1)); mid = np.maximum(0, d[:, tab.tj == 1].min(1)); inn = np.maximum(0, -d.min(1) - 0.0003)
            p = e[:, :3] @ R.T; q = e[:, 3:] @ R.T; u = (q - p) / np.linalg.norm(q - p, axis=1)[:, None]
            want = nrm(np.array([0.12, 0.42, -0.9]))
            return (1 - u @ want) * 1.5 + np.minimum(tip, 0.05) * 60 + np.minimum(mid, 0.05) * 25 + inn * 1500 + 45 * np.maximum(0, q[:, 1] + t[1] - (top - 0.004)) + 60 * np.maximum(0, q[:, 0] + t[0] - (g.xc - 0.014)), tip, u
        c, tip, u = rate(V, E); c = c + 0.25 * (J[:, 0] + J[:, 1])
        ja = list(h['jl']); r = hand.rel(ja, [idx['thumb_02_l'], idx['thumb_04_leaf_l']])
        c0, t0, u0 = rate(hand.verts(ja, tab.tsel)[None], np.concatenate([r[idx['thumb_02_l']][:3, 3], r[idx['thumb_04_leaf_l']][:3, 3]])[None])
        i = int(np.argmin(c))
        take = c[i] < c0[0] + 0.25 * (ja[12] + ja[13]) - 0.05
        print('%-20s was %.2f (tip %.0f mm) now %.2f (tip %.0f mm) along %s %s' % (glb, c0[0], t0[0] * 1000, c[i], tip[i] * 1000, u[i].round(2), 'taken' if take else 'kept'), flush=True)
        if take:
            # and how it lifts off as the hand lets go ("tho"), clear all the way along the hand's own way off
            # (viewmodel.gd: 6 cm along "leave"; [4] 0 opening as it goes, 1 opening first, 2 going first)
            lv = (list(h.get('leave', [])) + [0, 0])[:5] if len(h.get('leave', [])) >= 3 else [0, -1, 0, 0, 0]
            m = int(lv[4]); way = {0: [(x, x) for x in (0.15, 0.3, 0.45, 0.6, 0.8, 1.0)], 1: [(0.3, 0), (0.65, 0), (1, 0), (1, 0.2), (1, 0.5), (1, 1)],
                                   2: [(0, 0.15), (0, 0.3), (0, 0.5), (0, 1.0), (0.5, 1), (1, 1)]}[m]
            F3 = g.field('th3', t + R @ np.array([0.02, 0.07, 0.04]) + np.array(lv[:3]) * 0.03, np.array([0.15, 0.15, 0.15]), h=0.002)
            got = None
            for hc in np.argsort(c)[:400:8]:
                if c[hc] > c[i] + 0.5 or not c[hc] < c0[0] + 0.25 * (ja[12] + ja[13]) - 0.05:
                    break
                j0 = J[hc]
                order = np.argsort(np.abs(J - (j0 + np.array([0, 0, 0, 0, 0]))).sum(1))
                for o in order[::12]:
                    ok = True
                    for b, k in way[::-1]:
                        q = [0.0] * 18; q[12:17] = list(j0 + (J[o] - j0) * b)
                        d = F3(hand.verts(q, tab.tsel) @ R.T + t + np.array(lv[:3]) * 0.06 * k).min()
                        if d < 0.0008:
                            ok = False; break
                    if ok:
                        got = (hc, o); break
                if got:
                    break
            if not got:
                print('   no clear way off: kept as it was'); continue
            ja[12:17] = [round(float(x), 4) for x in J[got[0]]]
            out[glb] = dict(jl=ja, tho=[round(float(x), 4) for x in J[got[1]]])
    json.dump(out, open(O, 'w'))
