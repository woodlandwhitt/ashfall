# A gun (or any triangle soup) as a signed distance field on a millimetre grid: solid from rays along x
# (vox.c), distances from scipy's exact Euclidean transform. Negative inside, metres.
import ctypes, numpy as np, os
from scipy.ndimage import distance_transform_edt
_lib = ctypes.CDLL(os.environ.get('VOXLIB', '/home/claude/wk/libvox.so'))
_lib.voxelize.argtypes = [ctypes.c_int, ctypes.c_void_p, ctypes.c_double, ctypes.c_double, ctypes.c_double, ctypes.c_double,
                          ctypes.c_int, ctypes.c_int, ctypes.c_int, ctypes.c_void_p]

def _solid1(T, lo, hi, h):
    T = np.ascontiguousarray(T, dtype=np.float64).reshape(-1, 9)
    n = np.ceil((np.asarray(hi) - np.asarray(lo)) / h).astype(int)
    out = np.zeros(tuple(n), dtype=np.uint8)
    _lib.voxelize(len(T), T.ctypes.data, lo[0], lo[1], lo[2], h, int(n[0]), int(n[1]), int(n[2]), out.ctypes.data)
    return out

def solid(T, lo, hi, h):
    """solid voxels, by rays along all three axes, two of three agreeing (a part with a face missing, as some of the
    blaster kit's are, leaks along the rays through the gap but not along the other two)"""
    T = np.asarray(T, dtype=np.float64).reshape(-1, 3, 3)
    lo = np.asarray(lo, float); hi = np.asarray(hi, float)
    n = np.ceil((hi - lo) / h).astype(int)
    ox = _solid1(T, lo, lo + n * h, h)
    oy = _solid1(T[:, :, [1, 2, 0]], lo[[1, 2, 0]], (lo + n * h)[[1, 2, 0]], h).transpose(2, 0, 1)
    oz = _solid1(T[:, :, [2, 0, 1]], lo[[2, 0, 1]], (lo + n * h)[[2, 0, 1]], h).transpose(1, 2, 0)
    return ((ox.astype(np.uint8) + oy + oz) >= 2).astype(np.uint8)

class Field:
    def __init__(self, T, lo, hi, h=0.001, occ=None):
        self.lo = np.asarray(lo, float); self.h = h
        self.occ = solid(T, lo, hi, h) if occ is None else occ
        if occ is not None and T is not None and len(T):
            self.occ |= solid(T, lo, hi, h)
        o = self.occ.astype(bool)
        dout = distance_transform_edt(~o) if o.any() else np.full(o.shape, 1e3)
        din = distance_transform_edt(o) if o.any() else np.zeros(o.shape)
        self.sdf = ((dout - 0.5) * (~o) - (din - 0.5) * o) * h
        self.n = np.array(o.shape)

    def __call__(self, P):
        """signed distance at points (n x 3), trilinear; far outside the box: +1"""
        g = (np.asarray(P) - self.lo) / self.h - 0.5
        i0 = np.floor(g).astype(int)
        f = g - i0
        ok = np.all((i0 >= 0) & (i0 < self.n - 1), axis=1)
        out = np.ones(len(P))
        if not ok.any():
            return out
        i = i0[ok]; ff = f[ok]
        s = self.sdf
        acc = np.zeros(len(i))
        for dx in (0, 1):
            wx = ff[:, 0] if dx else 1 - ff[:, 0]
            for dy in (0, 1):
                wy = ff[:, 1] if dy else 1 - ff[:, 1]
                for dz in (0, 1):
                    wz = ff[:, 2] if dz else 1 - ff[:, 2]
                    acc += wx * wy * wz * s[i[:, 0] + dx, i[:, 1] + dy, i[:, 2] + dz]
        out[ok] = acc
        return out

def load_gun(D, glb):
    return np.fromfile(D + '/' + glb.replace('/', '__') + '.tri', dtype=np.float32).astype(np.float64).reshape(-1, 3, 3)
