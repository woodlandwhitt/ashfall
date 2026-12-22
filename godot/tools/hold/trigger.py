# Where each trigger really is (build 72): the hand-read marks (marks.py, off a side profile where the near side of
# the gun hides the guard) were up to 3 cm off. This finds it in the gun's own middle slice: the front face of the
# trigger blade inside the guard (a thin piece with room for a finger in front, the nearest such to the mark), or, where the
# model has no blade, the back wall of the guard's opening, at the height a finger lies there.
#   python3 trigger.py EXPORT_DIR OUT.json [models]   -> {model: [x, y, z] in metres, the gun's fitted frame}
import sys, json, numpy as np
from solve import Gun
from field import solid

H = 0.0005

def slice_at(g, T):
    lo = np.array([g.xc - 0.004, T[1] - 0.045, T[2] - 0.07]); hi = np.array([g.xc + 0.09, T[1] + 0.03, T[2] + 0.05])
    o = solid(g.T, lo, hi, H).astype(bool)                 # [x, y, z]
    # empty in the middle and on the way out to the right side (where the finger comes in from)
    ix = int(round(0.004 / H))
    reach = ~o[ix:].any(0)                                 # [y, z]
    # as [y, u] with u forward
    return lo, reach[:, ::-1]

def runs(row, i, d):
    """how many cells from i (exclusive) in direction d keep the value row[i+d]"""
    v = row[i + d]; k = 0; j = i + d
    while 0 <= j < len(row) and row[j] == v:
        k += 1; j += d
    return k

def find(g):
    from scipy.ndimage import label
    m = g.m
    T = g.pt(*m['t'], m.get('gx'))
    lo, reach = slice_at(g, T)
    ny, nu = reach.shape
    u0 = -(lo[2] + nu * H)        # u of column 0 (z flipped)
    uT = int(round((-T[2] - u0) / H)); yT = int(round((T[1] - lo[1]) / H))
    # the open space in pieces: a guard's inside is a piece of its own, closed all round (touching no edge)
    lab, n = label(reach)
    edge = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    faces = []
    for yi in range(max(1, yT - int(0.014 / H)), min(ny - 1, yT + int(0.014 / H))):
        row = reach[yi]
        for ui in range(max(1, uT - int(0.022 / H)), min(nu - 2, uT + int(0.04 / H))):
            if not row[ui] and row[ui + 1]:       # solid then open going forward: a face looking forward
                free = runs(row, ui, 1) * H
                tk = runs(row, ui + 1, -1)
                ua = min(nu - 1, ui + int(0.006 / H))
                col = reach[:, ua]
                up = dn = 0
                while yi + up + 1 < ny and col[yi + up + 1]: up += 1
                while yi - dn - 1 >= 0 and col[yi - dn - 1]: dn += 1
                ahead = lab[yi, ui + 1]
                inside = ahead not in edge
                # a blade: thin, with the guard's inside behind it as well as in front (round its free end); not the
                # guard's own back wall, which has the outside behind it
                gap = ui - tk
                blade = tk * H <= 0.011 and gap >= 0 and inside and lab[yi, gap] == ahead
                faces.append((yi, ui, free, tk * H, (up + dn + 1) * H, inside, blade, dn * H <= 0.02 and yi - dn - 1 >= 0))
    ok = [f for f in faces if f[2] >= 0.012 and f[4] >= (0.006 if f[5] else 0.009)]
    # a blade inside a guard; else the back of a guard's inside; else over a guard open at the front; else anything
    pick = [f for f in ok if f[6]] or [f for f in ok if f[5]] or [f for f in ok if f[7]] or ok
    if not pick:
        return None, dict(kind='none', faces=len(faces))
    kind = 'blade' if pick[0][6] else ('guard' if pick[0][5] else ('over' if pick[0][7] else 'open'))
    # the one nearest where it was marked along the gun
    uc = min(pick, key=lambda f: abs(f[1] - uT) + 0.5 * abs(f[0] - yT))[1]
    near = [f for f in pick if abs(f[1] - uc) <= int(0.006 / H)]
    ys = sorted(f[0] for f in near)
    yi = ys[len(ys) // 2]
    ui = max(f[1] for f in near if f[0] == yi)
    u = u0 + (ui + 1) * H + 0.0005
    y = lo[1] + (yi + 0.5) * H
    room = [f[4] for f in near if f[0] == yi][0]
    p = np.array([g.xc, y, -u])
    if g.glb.startswith('bl/'):
        # (the blaster kit: bodies 6-7 cm across with openings lower than a finger is thick, which no finger gets
        # into far): the pad at the opening's mouth on the right side, the tip just in, which from the eye is a
        # finger on the trigger. The side there: the furthest out the gun is solid round the opening
        from field import solid as _solid
        lo2 = np.array([g.xc, y - 0.008, -(u + 0.015)]); hi2 = np.array([g.xc + 0.09, y + 0.008, -(u - 0.01)])
        o = _solid(g.T, lo2, hi2, H).astype(bool)
        xs = np.where(o.any(axis=(1, 2)))[0]
        if len(xs):
            p[0] = lo2[0] + (xs.max() + 0.5) * H - 0.004
            kind += '-side'
    return p, dict(kind=kind, faces=len(faces), room=room)

if __name__ == '__main__':
    D, out = sys.argv[1:3]
    from marks import M
    # read by eye where the slice has no guard to go by: [forward, up] mm from the mark
    BY_EYE = {"lp_launcher": [13, 2]}
    only = sys.argv[3].split(',') if len(sys.argv) > 3 else sorted(M)
    res = {}
    for glb in only:
        g = Gun(D, glb)
        if 'gx' in g.m:          # (a trigger on a side handle: as marked)
            continue
        T = g.pt(*g.m['t'], g.m.get('gx'))
        p, info = find(g)
        if glb in BY_EYE:
            p = T + np.array([0, BY_EYE[glb][1], -BY_EYE[glb][0]]) / 1000.0; info = dict(kind='eye')
        if p is None:
            print('%-20s none found (%d faces)' % (glb, info['faces']))
            continue
        res[glb] = [round(float(v), 5) for v in p]
        d = (p - T) * 1000
        print('%-20s %-10s forward %+5.1f up %+5.1f out %+5.1f mm  room %.1f' % (glb, info['kind'], -d[2], d[1], d[0], info.get('room', 0) * 1000))
    json.dump(res, open(out, 'w'), indent=1)
