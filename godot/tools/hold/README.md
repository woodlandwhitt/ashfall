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
