# (build 64) Packs chars/fauna/HorseD.glb, Meridian's horses (scripts/dream_horse.gd), from the horse in Quaternius's
# "Ultimate Animated Animals" (CC0 1.0; Horse.gltf, as mirrored in xxfrigorizxx/The-Legacy-Of-Seroka on GitHub under
# _tmp_quaternius_animals/glTF/). Merges its 8 material primitives into one primitive (the material's index goes in
# TEXCOORD_0.x, which dream_horse.gd reads into a palette), keeps the Walk, Gallop, Idle, Idle_2, Idle_Headlow and
# Eating animations, and packs it as GLB.
# Usage: python3 pack_horse.py Horse.gltf HorseD.glb
import json, base64, struct, sys
src, dst = sys.argv[1], sys.argv[2]
g = json.load(open(src))
buf = bytearray(base64.b64decode(g['buffers'][0]['uri'].split(',', 1)[1]))
def read(acc_i):
    a = g['accessors'][acc_i]; bv = g['bufferViews'][a['bufferView']]
    comp = {5126: ('f', 4), 5123: ('H', 2), 5121: ('B', 1), 5125: ('I', 4)}[a['componentType']]
    n = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[a['type']]
    stride = bv.get('byteStride', comp[1] * n)
    off = bv.get('byteOffset', 0) + a.get('byteOffset', 0)
    out = []
    for i in range(a['count']):
        out.append(struct.unpack_from('<' + comp[0] * n, buf, off + i * stride))
    return out, a
mesh = g['meshes'][0]
P, N, J, W, UV, IDX = [], [], [], [], [], []
nmat = len(g['materials'])
for prim in mesh['primitives']:
    base = len(P)
    p, _ = read(prim['attributes']['POSITION']); n, _ = read(prim['attributes']['NORMAL'])
    j, ja = read(prim['attributes']['JOINTS_0']); w, _ = read(prim['attributes']['WEIGHTS_0'])
    idx, _ = read(prim['indices'])
    m = prim['material']
    P += p; N += n; J += j; W += w; UV += [((m + 0.5) / nmat, 0.5)] * len(p)
    IDX += [base + i[0] for i in idx]
names = [mm['name'] for mm in g['materials']]
print('materials', names, 'verts', len(P), 'tris', len(IDX) // 3)
# new binary: keep everything that isn't the mesh's own data (animations, inverse bind matrices) by appending
out = bytearray(buf)
def add(data, fmt, n, typ, comp, target=None, minmax=False):
    while len(out) % 4: out.append(0)
    off = len(out)
    for v in data: out.extend(struct.pack('<' + fmt * n, *v))
    bv = {'buffer': 0, 'byteOffset': off, 'byteLength': len(out) - off}
    if target: bv['target'] = target
    g['bufferViews'].append(bv)
    acc = {'bufferView': len(g['bufferViews']) - 1, 'componentType': comp, 'count': len(data), 'type': typ}
    if minmax:
        acc['min'] = [min(v[k] for v in data) for k in range(n)]; acc['max'] = [max(v[k] for v in data) for k in range(n)]
    g['accessors'].append(acc)
    return len(g['accessors']) - 1
jfmt = 'H' if max(max(v) for v in J) > 255 else 'B'
prim = {'attributes': {
    'POSITION': add(P, 'f', 3, 'VEC3', 5126, 34962, True), 'NORMAL': add(N, 'f', 3, 'VEC3', 5126, 34962),
    'TEXCOORD_0': add(UV, 'f', 2, 'VEC2', 5126, 34962),
    'JOINTS_0': add(J, jfmt, 4, 'VEC4', 5123 if jfmt == 'H' else 5121, 34962), 'WEIGHTS_0': add(W, 'f', 4, 'VEC4', 5126, 34962)},
    'indices': add([(i,) for i in IDX], 'H' if len(P) < 65536 else 'I', 1, 'SCALAR', 5123 if len(P) < 65536 else 5125, 34963), 'material': 0}
mesh['primitives'] = [prim]
g['materials'] = [{'name': 'Coat:' + ','.join(names), 'pbrMetallicRoughness': {'baseColorFactor': [1, 1, 1, 1], 'metallicFactor': 0, 'roughnessFactor': 0.7}}]
KEEP = {'Walk', 'Gallop', 'Idle', 'Idle_2', 'Idle_Headlow', 'Eating'}
g['animations'] = [a for a in g['animations'] if a['name'] in KEEP]
# compact: only the accessors still used, copied into a fresh buffer
used = []
def use(i):
    if i not in used: used.append(i)
    return i
for pr in mesh['primitives']:
    for k in pr['attributes']: use(pr['attributes'][k])
    use(pr['indices'])
for sk in g.get('skins', []):
    if 'inverseBindMatrices' in sk: use(sk['inverseBindMatrices'])
for a in g['animations']:
    for sm in a['samplers']: use(sm['input']); use(sm['output'])
new = bytearray(); views = []; accs = []; remap = {}
for i in used:
    a = dict(g['accessors'][i]); bv = g['bufferViews'][a['bufferView']]
    comp = {5126: 4, 5123: 2, 5121: 1, 5125: 4}[a['componentType']]
    n = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}[a['type']]
    stride = bv.get('byteStride', comp * n); off = bv.get('byteOffset', 0) + a.get('byteOffset', 0)
    while len(new) % 4: new.append(0)
    o = len(new)
    for k in range(a['count']): new.extend(out[off + k * stride: off + k * stride + comp * n])
    v = {'buffer': 0, 'byteOffset': o, 'byteLength': len(new) - o}
    if 'target' in bv: v['target'] = bv['target']
    views.append(v); a['bufferView'] = len(views) - 1; a.pop('byteOffset', None)
    accs.append(a); remap[i] = len(accs) - 1
for pr in mesh['primitives']:
    for k in pr['attributes']: pr['attributes'][k] = remap[pr['attributes'][k]]
    pr['indices'] = remap[pr['indices']]
for sk in g.get('skins', []):
    if 'inverseBindMatrices' in sk: sk['inverseBindMatrices'] = remap[sk['inverseBindMatrices']]
for a in g['animations']:
    for sm in a['samplers']: sm['input'] = remap[sm['input']]; sm['output'] = remap[sm['output']]
g['accessors'] = accs; g['bufferViews'] = views
out = new
while len(out) % 4: out.append(0)
g['buffers'] = [{'byteLength': len(out)}]
js = json.dumps(g, separators=(',', ':')).encode()
while len(js) % 4: js += b' '
glb = struct.pack('<III', 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(out)) + struct.pack('<II', len(js), 0x4E4F534A) + js + struct.pack('<II', len(out), 0x004E4942) + bytes(out)
open(dst, 'wb').write(glb)
print('wrote', dst, len(glb))
