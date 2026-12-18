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
