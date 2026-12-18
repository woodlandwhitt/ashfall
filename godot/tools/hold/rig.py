# The first-person arms (Quaternius Male_Peasant) on the CPU: bones, forward kinematics, linear-blend skinning, as Godot
# does them, from the export made by --holdexport (scripts/hold_tool.gd).
import json, numpy as np

def xf(a):
    """12 floats (basis columns x, y, z, then origin) -> 4x4"""
    m = np.eye(4)
    m[:3, 0] = a[0:3]; m[:3, 1] = a[3:6]; m[:3, 2] = a[6:9]; m[:3, 3] = a[9:12]
    return m

def rot(axis, ang):
    axis = np.asarray(axis, float); axis = axis / np.linalg.norm(axis)
    x, y, z = axis; c, s = np.cos(ang), np.sin(ang); C = 1 - c
    return np.array([[c + x*x*C, x*y*C - z*s, x*z*C + y*s],
                     [y*x*C + z*s, c + y*y*C, y*z*C - x*s],
                     [z*x*C - y*s, z*y*C + x*s, c + z*z*C]])

def ortho(m3):
    u, _, vt = np.linalg.svd(m3)
    r = u @ vt
    return r

FS = ["index", "middle", "ring", "pinky", "thumb"]

class Rig:
    def __init__(self, path):
        d = json.load(open(path))
        self.names = [b["name"] for b in d["bones"]]
        self.idx = {n: i for i, n in enumerate(self.names)}
        self.parent = [b["parent"] for b in d["bones"]]
        self.rest = [xf(b["rest"]) for b in d["bones"]]
        self.pose = [xf(b["pose"]) for b in d["bones"]]
        self.gpose = [xf(b["gpose"]) for b in d["bones"]]
        self.skel_xf = xf(d["skel_xf"])
        V, B, W, I = [], [], [], []
        self.binds = None
        nv = 0
        for m in d["meshes"]:
            binds = [(bd["bone"], xf(bd["pose"])) for bd in m["binds"]]
            for s in m["surfs"]:
                v = np.array(s["v"], float).reshape(-1, 3)
                n = len(v)
                if not s["b"]:
                    continue
                per = len(s["b"]) // n
                bo = np.array(s["b"], int).reshape(n, per)
                we = np.array(s["w"], float).reshape(n, per)
                # bind index -> (bone, bind pose); fold into one list over all meshes
                if self.binds is None:
                    self.binds = binds
                    off = 0
                else:
                    off = len(self.binds)
                    self.binds = self.binds + binds
                V.append(v); B.append(bo + off); W.append(we)
                if s["i"]:
                    I.append(np.array(s["i"], int).reshape(-1, 3) + nv)
                nv += n
        self.V = np.concatenate(V); self.B = np.concatenate(B); self.W = np.concatenate(W)
        self.I = np.concatenate(I) if I else np.zeros((0, 3), int)
        self.bind_bone = np.array([b for b, _ in self.binds])
        self.bind_pose = np.array([p for _, p in self.binds])
        # each vertex's main bone
        main = self.B[np.arange(len(self.V)), np.argmax(self.W, axis=1)]
        self.vbone = self.bind_bone[main]

    def chain_global(self, local):
        G = [None] * len(local)
        for i in range(len(local)):
            p = self.parent[i]
            G[i] = local[i] if p < 0 else G[p] @ local[i]
        return G

    def finger_locals(self, side, ja):
        """local transforms of the finger bones for 18 joint numbers (scripts/finger_curl.gd setup_joints)"""
        out = {}
        tsw = np.eye(3); isw = np.eye(3)
        if len(ja) >= 17:
            tsw = rot([0, 0, 1], ja[15]) @ rot([0, 1, 0], ja[16])
        if len(ja) >= 18:
            isw = rot([0, 0, 1], ja[17])
        for fi, f in enumerate(FS):
            for j in range(3):
                n = "%s_0%d_%s" % (f, j + 1, side)
                if n not in self.idx:
                    continue
                b = self.idx[n]
                pre = np.eye(3)
                if j == 0:
                    pre = tsw if fi == 4 else (isw if fi == 0 else np.eye(3))
                L = self.pose[b].copy()
                L[:3, :3] = ortho(self.rest[b][:3, :3]) @ pre @ rot([1, 0, 0], ja[fi * 3 + j])
                out[b] = L
        return out

    def skin(self, G, sel=None):
        """skinned positions (skeleton space) of the vertices (all, or the index array sel)"""
        M = np.array([G[b] @ p for b, p in zip(self.bind_bone, self.bind_pose)])   # per bind
        V = self.V if sel is None else self.V[sel]
        B = self.B if sel is None else self.B[sel]
        W = self.W if sel is None else self.W[sel]
        Vh = np.concatenate([V, np.ones((len(V), 1))], 1)
        out = np.zeros((len(V), 3))
        for j in range(B.shape[1]):
            T = M[B[:, j]]                       # n x 4 x 4
            out += W[:, j:j+1] * np.einsum('nij,nj->ni', T, Vh)[:, :3]
        return out

    def hand_subtree(self, side):
        root = self.idx["hand_" + side]
        sub = []
        for i in range(len(self.names)):
            j = i
            while j >= 0 and j != root:
                j = self.parent[j]
            if j == root:
                sub.append(i)
        return sub
