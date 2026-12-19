# The gun hand placed again where its index finger could not reach the trigger (build 72: the triggers found in the
# gun's middle slice by trigger.py were up to 4 cm from the marks the first holds went by). Only a hand that gets
# its finger at least 3 mm nearer the trigger, with nothing in the gun, replaces the old one; a handgun's support hand
# (round the gun hand) is then placed again round the new one.
#   python3 regrip.py EXPORT_DIR holds.json OUT.json [models]   -> OUT.json: {model: {"r","jr"[,"l","jl"], "trig_mm"}}
import sys, json, time, numpy as np
from solve import Gun, Pose, grip_hand, pad_point, hand_tris, xf12, penetration
from rig import Rig
from hand import Hand
from marks import M

def pose_of(hand, a12, ja):
    R = np.stack([a12[0:3], a12[3:6], a12[6:9]], 1)
    return Pose(hand, R, np.array(a12[9:12]), list(ja))

if __name__ == '__main__':
    D, H, OUT = sys.argv[1:4]
    hd = json.load(open(H))
    only = sys.argv[4].split(',') if len(sys.argv) > 4 else sorted(hd)
    rig = Rig(D + '/rig.json'); hr = Hand(rig, 'r'); hl = Hand(rig, 'l')
    try:
        res = json.load(open(OUT))
    except Exception:
        res = {}
    for glb in only:
        if glb in res:
            continue
        h = hd[glb]; gun = Gun(D, glb); m = gun.m; g = m['g']; gx = m.get('gx')
        top = gun.pt(g[0], g[1], gx); bot = gun.pt(g[2], g[3], gx); trig = gun.trig
        c = (top + bot) / 2
        Fr = gun.field('r', c + np.array([0, -0.02, 0.0]), np.array([0.13, 0.15, 0.15]))
        old = pose_of(hr, h['r'], h['jr'])
        old_dd = np.linalg.norm(pad_point(hr, old.ja) @ old.R.T + old.t - trig)
        t0 = time.time()
        pistol = m['s'][0] == 'cup'
        el = (0.15, -0.25, 1.0) if pistol else (0.25, -0.35, 1.0)
        br = grip_hand(gun, hr, Fr, top, bot, trig, 'r', wrist=bool(m.get('wrist')), elbow=el, keep=16)
        if br is None:
            br = grip_hand(gun, hr, Fr, top, bot, trig, 'r', wrist=bool(m.get('wrist')), elbow=el, by_trigger=False, keep=16)
        o = {"old_mm": round(float(old_dd) * 1000, 1)}
        if br is not None and br[2]['pen'] == 0 and br[2]['trig_mm'] < old_dd * 1000 - 3.0:
            o["r"] = [round(float(x), 5) for x in xf12(br[1])]
            o["jr"] = [round(float(x), 5) for x in br[1].ja]
            o["trig_mm"] = round(float(br[2]['trig_mm']), 1)
            if pistol:
                extra = hand_tris(br[1])
                Fl = gun.field('l', c + np.array([0, -0.02, 0.0]), np.array([0.13, 0.15, 0.15]), extra=extra)
                bl = grip_hand(gun, hl, Fl, top, bot, None, 'l', cant=20.0, drop=0.02, wrist=False, elbow=(-0.3, -0.3, 1.0))
                if bl is None:
                    o.pop("r"); o.pop("jr"); o["why"] = "no support hand round it"
                else:
                    o["l"] = [round(float(x), 5) for x in xf12(bl[1])]
                    o["jl"] = [round(float(x), 5) for x in bl[1].ja]
        else:
            o["why"] = 'none nearer' if br is not None else 'no fit'
            if br is not None:
                o["best_mm"] = round(float(br[2]['trig_mm']), 1)
        o["s"] = round(time.time() - t0, 1)
        print(glb, o.get('old_mm'), '->', o.get('trig_mm', o.get('why')), o.get('best_mm', ''), '%.0fs' % o['s'], flush=True)
        res[glb] = o
        json.dump(res, open(OUT, 'w'), indent=1)
