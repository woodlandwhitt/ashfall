# one thing out of a scan that holds several: its parts put together into one mesh (so the importer gives it simpler
# shapes for far off, and a whole stack can go in one draw).  merge.py IN.glb OUT.glb PART [PART ...]   (build 109)
import json, struct, sys
import numpy as np
src, dst, parts = sys.argv[1], sys.argv[2], sys.argv[3:]
b = open(src, 'rb').read()
n = struct.unpack('<I', b[12:16])[0]
j = json.loads(b[20:20 + n]); bin_ = b[28 + n:]
def acc(i):
    a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]
    w = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3}[a['type']]; t = {5126: '<f4', 5123: '<u2', 5125: '<u4'}[a['componentType']]
    s = np.dtype(t).itemsize * w; st = v.get('byteStride', s); o = v.get('byteOffset', 0) + a.get('byteOffset', 0)
    raw = np.frombuffer(bin_, np.uint8, offset=o, count=st * (a['count'] - 1) + s)
    idx = np.arange(a['count'])[:, None] * st + np.arange(s)[None]
    return raw[idx].copy().view(t).reshape(a['count'], w)
P, N, U, I = [], [], [], []; base = 0
for nd in j['nodes']:
    if nd.get('name') not in parts: continue
    assert 'rotation' not in nd and 'scale' not in nd, nd
    for pr in j['meshes'][nd['mesh']]['primitives']:
        p = acc(pr['attributes']['POSITION']) + np.array(nd.get('translation', [0, 0, 0]), 'f4')
        P.append(p); N.append(acc(pr['attributes']['NORMAL'])); U.append(acc(pr['attributes']['TEXCOORD_0']))
        I.append(acc(pr['indices']).astype('<u4').ravel() + base); base += len(p)
P, N, U, I = np.concatenate(P), np.concatenate(N), np.concatenate(U), np.concatenate(I).astype('<u2')
P -= np.array([(P[:, 0].min() + P[:, 0].max()) / 2, P[:, 1].min(), (P[:, 2].min() + P[:, 2].max()) / 2], 'f4')
blob = b''; views = []
for a, t in ((P, 34962), (N, 34962), (U, 34962), (I, 34963)):
    d = a.astype('<f4').tobytes() if t == 34962 else a.tobytes()
    views.append({'buffer': 0, 'byteOffset': len(blob), 'byteLength': len(d), 'target': t}); blob += d + b'\0' * (-len(d) % 4)
name = dst.split('/')[-1][:-4]
o = {k: j[k] for k in ('samplers', 'images', 'textures', 'materials')}
o.update(asset={'version': '2.0', 'generator': 'merge.py'}, buffers=[{'byteLength': len(blob)}], bufferViews=views,
    accessors=[{'bufferView': 0, 'componentType': 5126, 'count': len(P), 'type': 'VEC3', 'min': P.min(0).tolist(), 'max': P.max(0).tolist()},
        {'bufferView': 1, 'componentType': 5126, 'count': len(P), 'type': 'VEC3'}, {'bufferView': 2, 'componentType': 5126, 'count': len(P), 'type': 'VEC2'},
        {'bufferView': 3, 'componentType': 5123, 'count': len(I), 'type': 'SCALAR'}],
    meshes=[{'name': name, 'primitives': [{'attributes': {'POSITION': 0, 'NORMAL': 1, 'TEXCOORD_0': 2}, 'indices': 3, 'material': 0}]}],
    nodes=[{'name': name, 'mesh': 0}], scenes=[{'nodes': [0]}], scene=0)
s = json.dumps(o, separators=(',', ':')).encode(); s += b' ' * (-len(s) % 4)
open(dst, 'wb').write(struct.pack('<III', 0x46546C67, 2, 28 + len(s) + len(blob)) + struct.pack('<II', len(s), 0x4E4F534A) + s + struct.pack('<II', len(blob), 0x004E4942) + blob)
print(name, len(I) // 3, 'triangles', (P.max(0) - P.min(0)).round(2).tolist())
