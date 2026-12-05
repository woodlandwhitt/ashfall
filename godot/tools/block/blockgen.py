#!/usr/bin/env python3
"""Build 35: what the player walks into. The old map's collision is boxes (region.json solids) round most things,
but plenty of what's drawn has none at all: the rubble mounds round the quarry shafts, wrecks' upper halves, piles,
sign boards, rocks. You walked straight through them. This finds, for every chunk of an area's map, the drawn
triangles that no solid accounts for (not inside or against any box), stands above knee height, and belongs to a
piece big enough to stop a body (not a can or a bottle you'd step over), and writes them out as a triangle soup
per chunk (float32 x,y,z per corner) that the game loads as collision only the player meets.
    python3 tools/block/blockgen.py <godot dir> [area ...]
"""
import sys, os, json, glob
import numpy as np
import trimesh

SKIP = ("shrub", "branch", "leaf", "flame", "glass", "light_", "basic", "grass", "fern", "foliage", "water")


def ground_fn(adir, R):
    hw, hd = R["heightSize"]
    x0, z0 = R["region"]["x0"], R["region"]["z0"]
    hm = np.fromfile(os.path.join(adir, "height.f32"), dtype=np.float32)
    if hm.size != hw * hd:
        return lambda x, z: np.full_like(x, -1e9)
    hm = hm.reshape(hd, hw)

    def g(x, z):
        fx = np.clip(x - x0, 0, hw - 1.001)
        fz = np.clip(z - z0, 0, hd - 1.001)
        ix = fx.astype(int)
        iz = fz.astype(int)
        tx = fx - ix
        tz = fz - iz
        a = hm[iz, ix] * (1 - tx) + hm[iz, ix + 1] * tx
        b = hm[iz + 1, ix] * (1 - tx) + hm[iz + 1, ix + 1] * tx
        return a * (1 - tz) + b * tz
    return g


def chunk_tris(path):
    s = trimesh.load(path, process=False)
    out = []
    for node in s.graph.nodes_geometry:
        T, gname = s.graph[node]
        m = s.geometry[gname]
        mat = getattr(m.visual, "material", None)
        nm = (getattr(mat, "name", "") or "").lower()
        if any(w in nm for w in SKIP) or any(w in node.lower() for w in ("grass", "shrub")):
            continue
        if len(m.faces) == 0:
            continue
        v = trimesh.transform_points(m.vertices, T)
        out.append(v[m.faces])
    if not out:
        return np.zeros((0, 3, 3), np.float32)
    return np.concatenate(out).astype(np.float32)


def components(tris, link=0.02):
    """connected pieces of a triangle soup (corners closer than 'link' join)"""
    n = len(tris)
    q = np.round(tris.reshape(-1, 3) / link).astype(np.int64)
    key = q[:, 0] * 73856093 ^ q[:, 1] * 19349663 ^ q[:, 2] * 83492791
    _, inv = np.unique(key, return_inverse=True)
    parent = np.arange(n)

    def find(a):
        while parent[a] != a:
            parent[a] = parent[parent[a]]
            a = parent[a]
        return a
    first = {}
    for i, k in enumerate(inv):
        t = i // 3
        if k in first:
            ra, rb = find(first[k]), find(t)
            if ra != rb:
                parent[ra] = rb
        else:
            first[k] = t
    return np.array([find(i) for i in range(n)])


def main():
    root = sys.argv[1] if len(sys.argv) > 1 else "."
    areas = sys.argv[2:] or ["world", "vault", "cells"]
    for area in areas:
        adir = os.path.join(root, "data") if area == "world" else os.path.join(root, "data", area)
        R = json.load(open(os.path.join(adir, "region.json")))
        sol = np.array([s[:6] for s in R["solids"]], dtype=np.float64) if R["solids"] else np.zeros((0, 6))
        ground = ground_fn(adir, R)
        interior = area != "world"
        odir = os.path.join(adir, "block")
        os.makedirs(odir, exist_ok=True)
        kept_all = 0
        for path in sorted(glob.glob(os.path.join(adir, "world", "c_*.glb"))):
            tris = chunk_tris(path)
            name = os.path.basename(path)[:-4]
            if len(tris) == 0:
                continue
            c = tris.mean(axis=1)
            lo, hi = tris.min(axis=1), tris.max(axis=1)
            # covered: the triangle lies within (or against) one of the old boxes
            bb0, bb1 = lo.min(axis=0) - 1, hi.max(axis=0) + 1
            near = sol[(sol[:, 1] > bb0[0]) & (sol[:, 0] < bb1[0]) & (sol[:, 3] > bb0[2]) & (sol[:, 2] < bb1[2])] if len(sol) else sol
            covered = np.zeros(len(tris), bool)
            g = 0.25
            for k in range(0, len(near), 256):
                S = near[k:k + 256]
                inside = ((c[:, None, 0] > S[None, :, 0] - g) & (c[:, None, 0] < S[None, :, 1] + g) &
                          (c[:, None, 2] > S[None, :, 2] - g) & (c[:, None, 2] < S[None, :, 3] + g) &
                          (c[:, None, 1] > S[None, :, 4] - g) & (c[:, None, 1] < S[None, :, 5] + g))
                covered |= inside.any(axis=1)
            # above the knee and below the clouds: low stuff you step over, high stuff you can't reach
            gy = ground(c[:, 0], c[:, 2]) if not interior else np.full(len(c), -1e9)
            if interior:
                # an interior's floor is its lowest solid top under the point; use the triangle's own lowest corner
                # against the floor of the room (the bottom of the nearest solid below it is good enough: none)
                up = hi[:, 1] - lo[:, 1]
                tall = np.ones(len(c), bool)
            else:
                tall = (hi[:, 1] - gy > 0.4) & (c[:, 1] - gy < 9.0)
            keep = ~covered & tall
            if keep.sum() == 0:
                continue
            kt = tris[keep]
            # whole pieces only, and only pieces big enough to stop a body
            comp = components(kt)
            out = []
            for cid in np.unique(comp):
                pc = kt[comp == cid]
                ext = pc.reshape(-1, 3).max(axis=0) - pc.reshape(-1, 3).min(axis=0)
                if max(ext[0], ext[2]) < 0.6 or ext[1] < 0.35:
                    continue
                out.append(pc)
            if not out:
                continue
            arr = np.concatenate(out).astype(np.float32)
            arr.tofile(os.path.join(odir, name + ".f32"))
            kept_all += len(arr)
        print(area, "blocking triangles:", kept_all)


if __name__ == "__main__":
    main()
