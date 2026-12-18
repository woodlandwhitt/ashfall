# One hand in its own bone's frame (fingers +Y, thumb side +Z; the right palm faces -X, the left +X), skinned on the
# CPU for any set of finger joints (scripts/finger_curl.gd setup_joints: 18 numbers).
import numpy as np
from rig import Rig, FS, rot, ortho

class Hand:
    def __init__(self, rig: Rig, side):
        self.R = rig; self.side = side
        self.hb = rig.idx['hand_' + side]
        self.sub = rig.hand_subtree(side)
        subset = set(self.sub)
        # vertices mostly on the hand and fingers
        bb = rig.bind_bone[rig.B]                     # n x per: the bone of each weight
        on = np.isin(bb, list(subset))
        wsum = (rig.W * on).sum(1)
        self.vi = np.where(wsum >= 0.5)[0]
        W = rig.W[self.vi] * on[self.vi]
        self.W = W / W.sum(1, keepdims=True)
        self.Bi = rig.B[self.vi]                      # bind indices
        self.V = np.concatenate([rig.V[self.vi], np.ones((len(self.vi), 1))], 1)
        self.vbone = rig.vbone[self.vi]
        # which finger (0..4) each vertex belongs to, -1 for the palm
        self.vf = np.full(len(self.vi), -1)
        self.vj = np.full(len(self.vi), -1)
        self.joint = {}                               # bone -> (finger, joint 0..2) for the bones FingerCurl turns
        for fi, f in enumerate(FS):
            for j in range(4):
                n = ('%s_0%d_%s' % (f, j + 1, side)) if j < 3 else ('%s_04_leaf_%s' % (f, side))
                if n in rig.idx:
                    m = self.vbone == rig.idx[n]
                    self.vf[m] = fi; self.vj[m] = min(j, 2)
                    if j < 3:
                        self.joint[rig.idx[n]] = (fi, j)
        loc = np.full(len(rig.V), -1); loc[self.vi] = np.arange(len(self.vi))
        tri = loc[rig.I]
        self.I = tri[(tri >= 0).all(1)]
        self.rest_rot = {b: ortho(rig.rest[b][:3, :3]) for b in self.sub}
        self._need = {}

    def local(self, b, ja):
        R = self.R
        if b not in self.joint:
            return R.pose[b]
        fi, j = self.joint[b]
        pre = np.eye(3)
        if j == 0:
            if fi == 4 and len(ja) >= 17:
                pre = rot([0, 0, 1], ja[15]) @ rot([0, 1, 0], ja[16])
            elif fi == 0 and len(ja) >= 18:
                pre = rot([0, 0, 1], ja[17])
        L = R.pose[b].copy()
        L[:3, :3] = self.rest_rot[b] @ pre @ rot([1, 0, 0], ja[fi * 3 + j])
        return L

    def rel(self, ja, bones=None):
        """bone transforms relative to the hand bone (all of the hand's, or just bones and what they hang from)"""
        R = self.R
        out = {self.hb: np.eye(4)}
        todo = self.sub if bones is None else bones
        def get(b):
            if b in out:
                return out[b]
            m = get(R.parent[b]) @ self.local(b, ja)
            out[b] = m
            return m
        for b in todo:
            get(b)
        return out

    def verts(self, ja, sel=None):
        """skinned vertices in the hand bone's frame (all, or the index array sel into this hand's vertices)"""
        R = self.R
        key = None if sel is None else (len(sel), int(sel[0]) if len(sel) else -1, int(sel[-1]) if len(sel) else -1, int(np.sum(sel)))
        if key not in self._need:
            Bi = self.Bi if sel is None else self.Bi[sel]
            W = self.W if sel is None else self.W[sel]
            binds = np.unique(Bi[W > 0])
            self._need[key] = (binds, [int(R.bind_bone[k]) for k in binds])
        binds, bones = self._need[key]
        rel = self.rel(ja, bones)
        M = np.zeros((len(R.bind_bone), 4, 4))
        for k, b in zip(binds, bones):
            M[k] = rel[b] @ R.bind_pose[k]
        V = self.V if sel is None else self.V[sel]
        Bi = self.Bi if sel is None else self.Bi[sel]
        W = self.W if sel is None else self.W[sel]
        out = np.zeros((len(V), 3))
        for j in range(Bi.shape[1]):
            T = M[Bi[:, j]]
            out += W[:, j:j + 1] * np.einsum('nij,nj->ni', T, V)[:, :3]
        return out
