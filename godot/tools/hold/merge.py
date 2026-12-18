# solver outputs -> data/holds.json (with where the magazine goes, from marks.py, and the grip's middle across)
import sys, json
from marks import M
from solve import Gun
D = sys.argv[1]; OUT = sys.argv[2]; ins = sys.argv[3:]
# the gun hand's elbow pushed further out where the forearm otherwise goes through the stock (checked in the game,
# --holdshots: the sporter stock's butt)
POLES = {"lp_sniper": [1.0, -0.2, 0.4]}
res = {}
for p in ins:
    try:
        res.update(json.load(open(p)))
    except Exception as e:
        print('skip', p, e)
out = {}
for glb, h in sorted(res.items()):
    g = Gun(D, glb)
    o = {k: h[k] for k in ('r', 'l', 'jr', 'jl') if k in h}
    o = {k: [round(float(x), 5) for x in v] for k, v in o.items()}
    o['xc'] = round(float(g.xc), 5)
    o['m'] = M[glb]['m']
    o['s'] = M[glb]['s'][0]
    if glb in POLES:
        o['pole_r'] = POLES[glb]
    out[glb] = o
json.dump(out, open(OUT, 'w'), indent=None, separators=(',', ':'))
print(len(out), 'holds ->', OUT)
