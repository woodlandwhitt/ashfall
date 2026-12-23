# How each gun is held (build 72)

`data/holds.json` says, for every gun model, where both hands go and how every finger bends, worked out from the
gun's own shape. Nothing here runs in the game.

1. `godot --path godot -- --holdexport=DIR` writes each gun model's triangles in its fitted first-person frame
   (metres, muzzle -Z, top +Y) and the first-person arms' rig (`scripts/hold_tool.gd`).
2. `marks.py` holds what was read off each model's side profile (`profile.py DIR OUT` draws them with a centimetre
   grid): the back of the grip (top and bottom), the trigger, where the support hand goes (under a handguard or
   pump, round a foregrip, over a handle, or round the gun hand on a handgun) and where a magazine goes in.
3. `solve.py DIR OUT.json [models]` places each hand from that: the gun hand's grip across the palm on a slant (web
   high on the back of the grip, palm against its side) at the trigger's height, the index bent onto the trigger,
   the other fingers wrapped from a fist opened just until clear; the support hand palm up under the handguard (or as
   a grip hand on a foregrip, or round the gun hand). Everything is tested against the gun as a millimetre signed
   distance field (`field.py`, `vox.c`), the hand skinned on the CPU exactly as Godot skins it (`rig.py`, `hand.py`;
   `check_rig.py` compares the two). `look.py` draws a solved hold from six sides (`view.py`, `zr.c`).
4. `merge.py DIR data/holds.json OUT.json...` gathers the solves; `frame.py DIR data/holds.json` adds where each gun
   sits in view ("at": the gun hand's palm on the screen and its depth) so all of the gun in front of the eye stays
   below the crosshair and both palms stay in view.
5. `godot -- --holdshots=DIR [--only=...]` photographs every gun as held (from the eye, each hand from outside, four
   moments of a reload) and measures each hand against the gun at rest and through the reload; `--b72test` checks it.

A second pass before build 72 shipped added three steps:

- `trigger.py DIR triggers.json` finds each trigger in the gun's own middle slice (the marks in `marks.py` were read
  off a side profile, where the near side of the gun hides the guard, and were up to 4 cm off): the front face of the
  blade inside the guard nearest the mark, else the back wall of the guard's inside, else of an opening over a guard
  bar, else the grip's front. A blaster's openings are lower than a finger is thick, so there the point is the
  opening's mouth on the right side. `solve.py` and `retrigger.py` aim the index finger at these points.
- `regrip.py DIR holds.json OUT.json [models]` places the gun hand again (more candidates carried through to the
  trigger) where its index finger was more than 6 mm from the trigger; only a hand that gets at least 3 mm nearer,
  with nothing in the gun, replaces the old one (and a handgun's support hand is placed again round it).
- `mags.py DIR holds.json` writes "mp" for the eight guns whose magazine shows but is only a part of the model's one
  mesh: a point on each of the magazine's connected pieces, from which `viewmodel.gd` `_split_mag()` cuts those
  pieces out into a mesh of their own at equip, so the reload takes out the gun's own magazine and puts it back. "m"
  is set to the middle of its foot.

Order: `trigger.py`, `solve.py`, `merge.py`, `regrip.py` (merged in), `retrigger.py`, `mags.py`, `frame.py`,
`leave.py`.

A third pass (still before build 72 shipped) checked every arm in the game itself, where the forearm's pose (the
IK's, which these tools don't model) moves the skin round the wrist and the thumb's root, and fixed it there:

- `--holdaudit [--only=ids] [--auditsteps=N] [--poles=x,y,z;...]` (HoldTool.audit): each gun's arms at rest and all
  through a finely stepped reload, which bones are in the gun and how deep; with `--poles` each elbow pole tried.
- `--holdfix --only=ids` (HoldTool.fix): for each arm with anything over 1 mm in at rest, first its elbow pole (long
  guns), then a pattern search on the hand's place (millimetres), turn (degrees) and each finger's closing, kept near
  where it was and the index near its trigger. HOLDFIX lines.
- `--holdpath --only=ids` (HoldTool.paths): for each gun whose reload goes into it, the support hand's way off and
  back ("rl_off", "rl_ddx", "rl_out") and its way off the hold ("leave") tried from sets. HOLDPATH lines.
- `fixmerge.py holds.json LOG...` folds HOLDFIX and HOLDPATH lines into holds.json (only what leaves less in the gun).
- `cup.py DIR holds.json [models]`: the handguns' support hand, thumbs forward (palm on the grip's left side, fingers
  round the front of the gun hand's, thumb along the frame), replacing the first solver's hand, which lay flat on
  the side of the grip or off the gun hand.

Order after the second pass: `cup.py`, then `--holdfix` and `--holdpath` in the game, `fixmerge.py`, `retrigger.py`.

A last pass went over every hold for fingers that were clear of the gun but looked wrong, from close-up renders of
both hands from the side, from below and from about where the eye is:

- `finish.py DIR holds.json [models]`: each finger more than 3 mm off everything (the gun hand's index excepted, it's
  on its trigger) closed onto the gun or the other hand, or, with nothing to touch, curled into the palm; each thumb
  laid on (a 13 x 13 grid of its two swings). Kept only where it goes in no deeper and comes at least 1 mm closer.
- `finish2.py DIR holds.json [models]`: support thumbs standing straight up a handguard's side leaned forward
  toward the muzzle (as far as the hand's placement lets them, still touching), and on SMGs and machine pistols held
  by the side the support index that pointed up past the top of the gun swung down to lie level along it. Hooked
  fingers (bent at the middle joints, straight at the knuckle) were left alone: on a handguard they wrap its far
  side, and knuckle-led curls pushed the fingertips up past its top.

Order after the third pass: `finish.py`, `finish2.py`, then `--b72test` in the game, and every finger it finds in a
gun put back as it was (only the joints of that finger: holds.json's `jr`/`jl` 12-16 for a thumb, 3k..3k+2 for the
others). In the game a thumb these tools find clear can still go in: 8 gun-hand thumbs laid on by `finish.py`
at rest (the skin round the thumb's root moves with the forearm), and 12 of `finish2.py`'s 14 leaned support thumbs,
most in the reload's last step, as the hand closes back on the hold.

## Build 102

- `pistol.py DIR holds.json [models] [--polish]`: both hands on a handgun, searched together (the gun hand's web on the
  back of the grip with its thumb across to the left, the support hand round the front of it from below, thumbs
  forward). Run once, then again with `--polish` from what the first run found; then `--holdfix` in the game.
- `thumbs.py DIR holds.json OUT.json`: the support thumb on handguards and pumps laid forward along the gun's side, and
  "tho", how it lifts off as the hand lets go, clear all along the hand's way off ("leave").
- `frame.py` and holds.json's "at" are no longer used: `Viewmodel._frame` puts the gun where builds 23-68 and 74-101 did.
- `res://tools/handlab.tscn` photographs guns in hand from the eye and from round about, without loading the game.
