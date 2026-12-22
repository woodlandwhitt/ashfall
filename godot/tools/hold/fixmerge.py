# Folds the game's own fixes into holds.json (build 72): HOLDFIX lines (HoldTool.fix: an arm's target, joints and
# elbow pole) and HOLDPATH lines (HoldTool.paths: the reload's way off and back). Only a fix that leaves fewer points
# in the gun than it found is taken.
#   python3 fixmerge.py holds.json LOG [LOG...]
import sys, json
H = sys.argv[1]
hd = json.load(open(H))
n = 0
for f in sys.argv[2:]:
    for line in open(f):
        if line.startswith('HOLDFIX ') and '{' in line:
            wid, side = line.split()[1:3]
            o = json.loads(line[line.index('{'):])
            h = hd[o['glb']]
            if o['after'][0] < o['before'][0] or (o['after'][0] == 0 and o['before'][0] == 0 and o.get('pole')):
                h[side] = [round(float(v), 5) for v in o['xf']]
                h['j' + side] = [round(float(v), 5) for v in o['j']]
                if o.get('pole'):
                    h['pole_' + side] = [round(float(v), 3) for v in o['pole']]
                n += 1
                print('fix  %-18s %s %s -> %s%s' % (wid, side, o['before'], o['after'], ' pole %s' % o['pole'] if o.get('pole') else ''))
        elif line.startswith('HOLDPATH ') and '{' in line:
            wid = line.split()[1]
            o = json.loads(line[line.index('{'):])
            h = hd[o['glb']]
            if o['after'][3] < o['before'][3]:
                for k in ('rl_off', 'rl_ddx', 'rl_out', 'leave'):
                    if k in o['chosen']:
                        v = o['chosen'][k]
                        h[k] = [round(float(x), 4) for x in v] if isinstance(v, list) else round(float(v), 4)
                    elif k != 'leave':
                        h.pop(k, None)
                n += 1
                print('path %-18s %s -> %s %s' % (wid, o['before'][:4], o['after'][:4], o['chosen']))
json.dump(hd, open(H, 'w'), indent=None, separators=(',', ':'))
print(n, 'taken')
