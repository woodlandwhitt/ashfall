#!/usr/bin/env python3
# Build 74: folds the reload fits found in the game (main.gd --rltune, RLTUNE lines) into data/grip_fix.json, each
# gun's "rl": [away x, y, z, gap under, gap beside, tip] (Viewmodel._rl). A line whose whole reload still left more of
# a hand in the gun than the one already there (rl_all) is left out.
#   python3 rlmerge.py data/grip_fix.json LOG...
import json, re, sys

path = sys.argv[1]
gf = json.load(open(path))
n = 0
for log in sys.argv[2:]:
    for line in open(log):
        m = re.match(r'RLTUNE (\S+) (\[[^\]]*\]) all (\d+)', line)
        if not m:
            continue
        wid, par, alln = m.group(1), json.loads(m.group(2)), int(m.group(3))
        e = gf.setdefault(wid, {})
        if 'rl_all' in e and e['rl_all'] < alln:
            continue
        e['rl'] = par
        e['rl_all'] = alln
        n += 1
open(path, 'w').write(json.dumps(gf, indent='\t') + '\n')
print('merged', n)
