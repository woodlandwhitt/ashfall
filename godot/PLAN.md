# Ashfall: Meridian, Godot overhaul: master prompt

Use this file as the brief for every session that works on the Godot version. Read it first, follow the phase
order, and update the "Status" lines as phases land.

## The brief

Rebuild Ashfall: Meridian natively in Godot 4.5 (Mobile renderer, Android first), replacing the WebView/three.js
build in `/app`. The Godot version must have **every feature of the WebView build (builds 1-13) and more**,
look clearly better, run smoothly on mid-range Android phones, and tell a deeper story. It must stay a
Fallout-3-style first-person open-world RPG set in the irradiated valley around the Meridian reactor.

Hard rules:
- Assets must be free with no sign-up: CC0, or CC BY with credit in `godot/CREDITS.md`. Pull them from GitHub or
  other places the build machine can reach. Never use paid or "free with account" assets.
- Ship every milestone. Merge to `main` → GitHub Actions builds `godot-N` → send the user
  `https://github.com/woodlandwhitt/ashfall/releases/download/godot-N/AshfallMeridian.apk`.
- Work on the `godot-slice` branch and only merge to `main` when the self-test passes. Pushes to other branches
  don't build.
- Test before shipping: `-- --selftest` (headless) must pass, and look at `-- --shot` screenshots of anything visual.
- Keep the WebView build working until the Godot build has full feature parity.

## Performance budget (the first priority, measured on the user's phone)

The godot-2 baseline had lows of 11 FPS on Medium and 16 on Low. Targets:
- **Medium:** 45+ FPS steady, with "low" no worse than 35.
- **Low:** 60 FPS. **High:** 30+ on a flagship.
- **Per frame:** under ~350 draw calls and under ~400k triangles on screen.
- **Limits:** at most 8 shadowed objects near the camera, and no shader compiles during play (pre-warm materials
  on the loading screen).
- **How to get there:**
  - The world streams in 64 m chunks. Small props draw only near the camera; buildings use a long range.
  - Characters merge to a single mesh with a LOD.
  - AnimationPlayers turn off beyond 55 m. Physics stops for anything standing still or far away.
  - A cheap terrain shader on Low. Render scale per preset.
- **Measure:** `-- --perf --at=x,z,yaw` prints draw surfaces and triangles split by characters, small and big
  chunks, and grass. Keep a table of results in this file.

## Graphics overhaul

- **People:** Quaternius Universal Base Characters and Modular Outfits (CC0), all on one 65-bone skeleton,
  animated with the Universal Animation Library (45 clips). Outfits are tinted from each NPC's look in the old
  `entities.js`. To add: UAL2 animations, more outfits (sci-fi, modern), hair, hats, and faction colours.
- **First person:** the player's own arms (vault-suit sleeves) holding the weapon, with aim, shoot and reload
  clips. Every weapon gets a grip offset and its own reload.
- **World:**
  - Re-export every location from the three.js build, then dress it further: more buildings, interiors, props
    (Poly Haven CC0, Kenney, KayKit, Quaternius kits), and decals for dirt, cracks and blood.
  - Better skies: dust storms, rad storms, lightning, a night sky with stars, and a moon.
- **Lighting:** a baked-feel look on mobile (light probes or a VoxelGI-like fake on High), warm interior lamps,
  fog volumes on High.
- **Post:** tonemapping, glow, colour grade, and drug and K-hole screen effects (from `khole.js` and `drugs.js`).

## Mechanics to port (from the WebView build; nothing gets dropped)

Source of truth is `/home/claude/wasteland/src` (`data.js` has 68 quests, 71 dialogue trees, 134 items,
23 locations, 15 lore entries, 19 vendors, plus PERKS, RECIPES, BOUNTIES, COMPANIONS, RADIO, ENDINGS and KARMA).

- **Opening:** the vault start, story intro, character creation (stats: might, agility, endurance, aim, luck,
  charm), the vault exodus.
- **Stats:** XP, levels, perks, karma and karma titles.
- **Weapons:** every gun from builds 11-12 with its real model, plus grenades, molotovs and the pulse grenade.
  Also melee, ammo types, reloads and recoil.
- **FOCUS:** the targeting mode, VATS-like, with AP.
- **Inventory:** the Pip menu with inventory, stats, quests, map and radio. Barter with 19 vendors, crafting at
  workbenches, lockpicking, terminals and lore.
- **Drugs:** chems and addiction (`drugs.js`), and the ketarad K-hole (blackout or the Hole, with its creatures,
  beings and quests).
- **People:** companions, bounties, road events, attackable townsfolk.
- **Driving:** the Rust Runner vehicle.
- **World:** day/night with dayrate, weather (rain, lightning, radstorms), water dynamics, radio stations.
- **Interiors:** interior cells for every important building, with enter and exit doors.
- **Saving:** save and load (several slots plus autosave), the map, fast travel between discovered locations.
- **Endings:** all three, plus the epilogue slides.

New mechanics to add after parity:
- Cover-aware enemy AI with flanking, using the navmesh.
- Factions with reputation.
- A dynamic radio DJ that reacts to your deeds.
- Settlement building at Dustwell. (Build 61: Dustwell Works.)

## Story overhaul

Keep every existing quest and line, then deepen them:
- **Main quest:** make Haven 12's dying recycler and Meridian's reactor one mystery. Add three or four new
  investigation beats that point at the Haven Co. memo, the Ironside order and the Meridian logs before the
  final choice.
- **Factions:** Dustwell (settlers), Ironside (order), the Toll Kings (raiders on the I-9), the Kettle Hollow
  junkies, and Meridian's last engineers. Each gets a questline of 3+ quests and an effect on the endings.
- **Companions:** each gets a personal quest and opinions on your choices.
- **Endings:** keep the three; vary their epilogue slides by faction standing and karma.
- **Voices:** voiced lines with device text-to-speech, per-character pitch and rate (as now), and subtitles.

## Content pipeline (how the port works)

- `tools/export_region.mjs` (in `/home/claude/godot/tools`) runs the three.js build headlessly and exports any
  rectangle of the world.
  - **World:** 64 m chunk GLBs with small and big tagging. Then `share_textures.py` dedupes their textures.
  - **Terrain:** heightmap (`height.f32`) and ground mask.
  - **Data:** colliders, points, pools, lamps, NPC and enemy spawns, and their models.
- `tools/export/` holds the whole pipeline (see its README). `dialogue.mjs` converts `data.js` dialogue and LOOKS. It must grow into a full converter for quests,
  items, vendors, perks and recipes into JSON, so the Godot game is data-driven: logic in GDScript, content in
  JSON.
- `tools/make_heads.py` cuts heads from the base bodies so they can be worn with outfits.

## Phases (each one ships a godot-N build)

1. **godot-3:** performance pass, Quaternius people and first-person arms, graphics presets, the plan.
   *Status: shipped.*
2. **godot-4:** the whole map streamed (all 23 locations). Save/load, inventory, the Pip menu, every weapon,
   stats and levels. *Status: shipped (plus grenades).*
3. **godot-5:** all quests and dialogue data-driven from JSON, vendors and barter, lockpicking, terminals and
   lore, crafting. *Status: shipped. `tools/export/logic.mjs` stores the original's quest and dialogue functions
   as syntax trees; `scripts/jsvm.gd` runs them against `scripts/gapi.gd` (the original G API). Locked doors open
   by stepping through; interiors, casino, companions and the vehicle answer "in a later build" until their
   phase.*
4. **godot-6:** the vault opening and character creation, perks, karma, FOCUS targeting, companions, bounties,
   road events. *Status: shipped. Haven 12 is the first interior area (`data/vault/`, its own chunks, heightmap,
   people and objects; `Game.load_area`), which godot-7's building interiors will reuse. Radstorms wait for the
   weather system.*
5. **godot-7:** day/night, weather, radio, the vehicle, drugs, the K-hole, interiors for every important
   building. *Status: shipped. A 1000-second day with sun, moon and stars; clear, cloudy, rain, storms with
   thunder, and radstorms; radiation and Rad Flush; the radio (DJ, news, music) on the Pip-Boy; the Rust Runner
   buggy; chems with buffs, crashes and addiction; the K-hole (blackout, or two minutes in the Hole:
   `data/khole/`, drawn by `scripts/khole.gd`); and the 21 building interiors (`data/cells/`, entered through
   their street doors). Also in this build: townsfolk look different from each other, guns sit in the hands
   properly, and townsfolk can be shot (essential people yield, guards join in).*
6. **godot-8:** a fixes-and-feel build from play-testing godot-7. *Status: shipped. Enemies see and hurt you
   again (their line of sight was hitting your own body) and fight with tactics: gunmen keep their distance,
   strafe, fire in bursts, take cover when hurt and run when nearly dead; animals and brawlers spread out,
   circle and wind up their blows. Hit markers (white, yellow for criticals and head hits, red for kills), a
   red wedge showing where a hit came from, the target's name and health, head hits for half again. Every gun
   is held by its own grip and handguard (measured off side views, `tools/gunside.tscn`) with the hands pinned
   by IK; melee weapons are modelled and swing. The Pip-Boy is rebuilt in sections (STAT, INV, DATA, RADIO,
   SYS) with deeper pages. Haven 12 has panel ceilings, tiled floors, strip lights, wall ribs, sliding doors and
   a cog door that rolls aside. HUD corners no longer run under the touch buttons.*
7. **godot-9:** voices, tools and fixes. *Status: shipped. Every scripted line (conversations, companions, radio,
   the DJ, the intro) is voiced by its own speaker with Piper and the LibriTTS voice (`tools/voice/`), with
   effects for the radio, the Core and the people of the Hole; unrecorded lines fall back to the device's speech.
   A developer menu (F1, or DEVELOPER in the pause menu: cheats, player, world, spawning, quests, areas, voices,
   rendering and a command console) and Forge mode (F2, or FORGE in the pause menu: build walls, floors, ramps,
   stairs, cover, props, lights, loot, workbenches and enemy spawn points, kept with the save per area, with three
   portable map slots). Haven 12's walls are painted steel panels; handguns are held out two-handed and the
   support hand reaches the handguard on long guns.*
8. **godot-10:** story and feel. *Status: shipped. The story layer (`tools/story/story10.mjs` -> `data/story.json`,
   merged over logic.json): six factions with standing (Pip DATA > FACTIONS; shop prices follow it), the council
   beat "Five Hands on One Lever" (hear each power's claim on the core and pledge to one; the epilogue remembers
   whether you kept your word), Jory's "The Lead Wagon" and Sable's "Burning Bridges", fourteen new epilogue
   paragraphs. Sneaking (detection, sneak attacks), stealing (owned things and containers; seen or unseen),
   two raised fists, a darker Haven 12 and wallpapered town interiors, walls drawn both ways, the security
   locker, full-resolution near terrain (props no longer float), two radio stations with music and more DJ.*
9. **godot-11:** more of the valley. *Status: shipped. The Silver Spur's tables (`scripts/casino.gd`): blackjack
   (six-deck shoe, 3:2, double, split), single-zero roulette with inside and outside bets, dice (pass, don't pass,
   field) and four slot machines, Old Patsy paying by what you did about her governor chip; a nightly house limit
   (win too much and Knuckles walks you out until tomorrow), VIP chips, the High Roller tally. Companion approval
   (Jory and Renn like decency, Sable likes larceny; karma, quests and the tables move it; Pip DATA > PARTY),
   personal conversations at 30 that make them loyal (tougher, harder-hitting, they stay whatever your karma),
   leaving for good at -40. Deputy Renn joins as a companion with his quest "Old Colours" (Mags Coyle's bounty, the
   dry wash camp, and who in Saltreach sold the wagon routes). Story layers now stack (`story10.mjs`,
   `story11.mjs`). No grass through the Spur's carpet. Console: casino, approve, loyal, recruit.*
10. **godot-12:** *Status: shipped.* Furnished interiors: every town room and Haven 12's eleven rooms get
   photoscanned furniture (Poly Haven, CC0) by room type, plus the wasteland kit's crates, barrels and junk, all
   aged (`furnish.gd`, `furniture.gd`). Weathered props outdoors (`weathering.gd`). Real fires (`fire_fx.gd`).
   Item models on the ground (`item_models.gd`). Ghouls with rotting skin and rags; everyone dressed from mixed outfit
   parts and dyes (`Humanoid.mix_spec`). Enemies strafe with hips turned (`leg_twist.gd`), face you to shoot, come
   at you a few at a time. Terminals with password hacking (`terminal.gd`). Third-person camera (`third_person.gd`).
   Chem quick button. Intelligence (7th S.P.E.C.I.A.L.). Pip-Boy drag scrolling; pause closes menus; queued
   messages; pools lie on the ground; provoked townsfolk calm down; no stealing through doors; Forge furniture.
11. **godot-13:** *Status: shipped.* The arsenal (`data/arsenal.json` from `tools/arsenal/`): every gun its own
   model (zee-dot-weapons' kitbashed low-poly guns and Kenney blasters, CC0), repainted in worn finishes
   (`gun_paint.gd`), with grips read off side views (`tools/gunside.tscn`, `tools/fpall.tscn`); 30 new weapons
   (rocket tube, energy guns with beam colours, ion, splash and burn; modelled melee tools), 10 grenades (sticky,
   incendiary, smoke that blocks sight, flashbang stun, cryo slow, rad cloud, plasma, nail bleed, proximity mine,
   dynamite) and 20 chems. Town life (`town_life.gd`): baked navmeshes, people walk to chairs, desks, shelves and
   benches near home and sit or work there; you can sit too. Gunmen hold their aim while moving (`aim_hold.gd`) with
   their own sidearms. Flying vultures (`vulture.gd`). Haven 12's atrium walls, the tunnel behind the great door,
   decor set on real surfaces (`Furniture.surfaces`), signs kept clear, thinner rooms, desks under floating
   terminals; fires settle out of rocks; bodies step out of solids (`clear_spot.gd`). Save from the pause menu, a
   Settings panel with on-screen DEV/FORGE buttons. Quest tracking stays on what you follow; side quests fail
   when their giver dies. **In-app updates** (`patcher.gd`, `updater.gd`): each release carries a patch pack cut
   against the base build's full pack (`godot/patch_base.txt`; "self" makes a build the new base), downloaded from
   the title screen and mounted at the next start.
12. **godot-14:** *Status: shipped as the first in-game update (patch against build 13).* Navigation rebuilt for
   townspeople (`town_life.gd`): their own navigation map, apart from the coarse one hostiles use; indoor rooms and
   Haven 12 baked whole, the valley in 32 m tiles with trimmed borders so they join; gathering spots at wells,
   fires, boards and gaming tables; neighbours stop to talk; people step round you; companions path round walls;
   walkable-distance spot choice; stuck recovery; a Developer-menu navmesh view. A Graphics menu (presets to Ultra
   plus thirteen settings, `quality.gd`). Fifteen perks with level gates. Sixteen foods. The Tuttle hill family at
   Hollerback Holler, synths, guardbots and power-armoured Iron Wardens (`machine.gd`), and wearable power armour.
   The gunsmith (`gun_mods.gd`, Pip menu GUNSMITH): seventeen parts across six slots. Voices read for mood
   (`tools/voice/gen.py`).
13. **godot-15:** *Status: shipped as a new base (one reinstall, for the new launcher icon) plus a patch for
   build 13 installs.* A new icon (ember sun, ridges, the relay tower). Townspeople no longer repeat themselves:
   each sit, chat, stand or job is a beat of its own length, chats take turns, spots they've just used are avoided,
   idles vary. **The map doubled, eastward** (`tools/terrain/expand.py`, keeping the original square as it was): the
   Ashwood, 2 km by 1 km, reached by Kettle Pass, a road cut through the old east wall (props and colliders there
   settle with the ground, `chunks.cut_at`). Roads, mesas, a dry river canyon, mountain edges, and a forest of
   low-poly pines and dead snags (`flora.gd`, `data/flora.png`; near and far detail, a sparse horizon forest).
   Settlements and ruins built in code (`frontier.gd`, `builds.gdshader`: boards, tin, canvas, logs, concrete), walls
   in the solid list so both navigations route through the doors: **Cinder Gap** (store, saloon, clinic, town
   hall, workshop with a bench, market, water tower, gate), the **Ashborn** camp (palisade, hide tents, longhouse,
   totems, the Ember Mother), **Crane's Lookout** (a climbable fire tower and a cabin), **Mercy Falls** (ruins and
   the hospital) and the **Sunset Drive-In**. Rooms are furnished and lit. Twenty-three new people
   (`tools/story/story15.mjs`, with flag-gated people, story fights, guards, shops and places in the story format),
   four quests that cross each other (The Mercy Road, The Burning Man, Mercy's Ledger, Last Call), new factions,
   a fire-watch broadcast, twelve epilogue lines, voiced. The Pip map keeps the map's shape. `--ashtest` plays all of
   it through.
14. **godot-16:** *Status: shipped as a patch (to build 15, and to build 13).* **The map is three times its old
   size**: a northern band 2 km by 512 m (`tools/terrain/north.py`; z0 is -1012 so the old chunk files keep their
   grid, re-numbered at load by `region.glb_origin`). Three roads climb into it: Northgate above KDST Radio, the
   Airfield Cut above Kestrel Airfield, and a gap through the Ashwood's northern ridge. **Stillwater** on its
   reservoir (a real lake you can wade, piers, skiffs, a windmill, co-op, smokehouse, harbourmaster, boathouse),
   **Old Meridian** (a street grid of ruined towers painted with empty windows, fallen blocks and burnt cars, the
   Highrisers' **Spire** with its lobby and cage, and the **Garage** market under a parking deck) and the **Glass
   Bowl** (a bomb crater floored with glass and glowing pools, the **Children of the Glass** on its rim, **Silo 9**
   and its blockhouse at the bottom). Seventeen new people, three quests (Still Waters, The Spire, Children of the
   Glass) that all meet at the silo's console, a sermon on the shortwave, nine epilogue lines, voiced; world points
   can open a conversation (`G.talk`). `--northtest` plays it through.
15. **godot-17:** *Status: shipped as a patch (to build 15, and to build 13); a fresh install also gets the new
   intro.* Fixes from play: Dustwell's floating roof slab settled (`data/settle.json`, `tools/settle/`); the brown
   "dust balls" are soft specks now (`dust.gdshader`); steps climb without a jump; run 8.6 m/s, higher jump; no
   talking to the downed; red prompts for crimes, no stealing through walls, more to steal indoors; **pickpocketing**
   (`pockets.gd`: crouch behind someone; caught three times and they fight); **storage** in any container, corpse or
   safe (PUT IN); the chem button forgets what you've run out of; corpses drop cleanly; gunmen only hold their aim
   facing you. **Explosive drums** (`barrels.gd`): the WebView build's baked red drums (and their glowing yellow
   plate) folded away and replaced by live ones that burn when shot, blow and chain, plus one beside most raider
   camps. **Ammo types** (`ammo.gd`): the 10mm pistol takes 10mm; FMJ (+60% on machines, slugs for shotguns) and
   explosive (bursts) for every calibre, crafted, looted and sold; tap the ammo count to switch. The build 13 guns
   finally reach traders (their stock had been merged into a table nothing read). Terminal menus scroll; a lockout
   says it clears tomorrow. **The Meridian reactor** opens into a 16 x 14 m containment hall (`reactor.gd`, Frontier
   `reactor_hall`): the vessel, coolant loop, tanks, desks; the Glow Brute starts caged, the klaxon goes when you
   walk in and the cell lifts four seconds later; big enemies' collision now fits their models. **Hangar 2** has
   the crashed relief plane and a blinking flight recorder. **Interface:** an animated Ashfall intro and themed
   loading screen (`loader.gd`, `boot.gd`, `boot_splash.png`) in place of Godot's splash; Load Game on the title and
   pause menus; quest ACTIVE/HISTORY tabs; a trade card with stats, comparison and a quantity slider, the list keeping
   its place; a corner radar and red hostile ticks on the compass; the map pans, pinch-zooms and travels on a double
   tap; holster (HOLS). **AI:** enemies hunt where they last saw you and give up and go home; gangs break when their
   own fall; townsfolk keep hours. Biscuit is a rigged, animated dog (glTF sample Fox, CC0/CC-BY). **The story**
   (`story17.mjs`): **Lantern Row**, a new trading street, and the **Quiet Hands** thieves' guild (Light Fingers, The
   Collector's Safe, Old Debts; members pick pockets easier and Dace pays better); **Starfall**, a crashed saucer, Orrin
   Pike and the Visitor (Lights Over the Ridge, Not Alone, The Signal Home, the Visitor's Blaster); **the main
   quest's third act** at the **Camp of the Door** outside Haven 12 (The Long Way Home, Dials and Needles, Fish Glue
   and Tyre Rubber, Iron and Fire, Haven's Doubt, The Last Nine Days: 21 stages, so the main line runs 13 quests and
   39 stages); radio news that follows what you've done; voiced. `--b17test` plays it through.
16. **godot-18:** *Status: shipped as a patch (to build 15, and to build 13).* **The roads' stair-steps are gone**
   (`tools/terrain/destep.py`): build 15 and 16 laid roads from height samples 4 m apart, each cell taking its
   nearest sample, so a road down a slope became a flight of treads (2 m risers into the Glass Bowl). Every road is
   re-laid from a surface interpolated along it, the treads are rounded off, and a finer pass catches the small ones;
   the original square's pass cuts are only smoothed, with cut grids so its props follow the ground down.
   **Silo 9 for real** (`silo.gd`, `story18.mjs`): the two-man rule (the Iron Angel's key and Tobiah's override);
   launch, and a klaxon counts forty-five seconds, the missile climbs out of the hatch on fire and smoke, rolls
   north-east and bursts over the old test range: a white sky, a fireball, a mushroom cloud on the horizon for the
   day, the rumble a dozen seconds later, fallout over the north for a day. Scuttle the core, and you have ninety
   seconds to clear the Bowl's floor before the silo folds into the ground (rubble from then on). The Ash Wind follows a
   launch (warn Nell, shut the reservoir sluice, get the Children under a roof, wait it out); an emergency broadcast,
   radio news, epilogue lines. `--silo=launch|scuttle`, `--b18test`.
17. **godot-19:** *Status: shipped as a patch (to build 15, and to build 13).* **Fixes:** road signs letter each line
   to fit the board and only on their own side (no more mirrored text through the board); the vault's cog door turns
   its spokes off the "12" and gains a backing plate; the corner radar is gone (the compass ticks stay); **hold SWAP
   to holster** (tap to swap), the HOLS button removed. **Starfall remade:** a tilted saucer with tiers, rim ports, a
   cracked dome, a breach and a soil berm, one leg torn off, and its plating and the furrow lying on the ground (every
   piece follows the terrain). **Towns fight back** (`npc.gd _defend`): armed guards shoot the raiders, beasts and
   ghouls that come into town (and draw their fire), townsfolk run, and nobody in town dies of it (they go down and get
   up); kills by guards pay you no XP. **Raids** (`events.gd _raid`) hit a guarded settlement you're standing in now
   and then. **Factions count:** a hated faction's guards attack on sight, its folk won't talk and its traders won't
   trade; a respected one's guards cover you further out and hit harder. New guards: two Dustwell deputies and a vault
   officer at the Camp of the Door (`story19.mjs`, voiced). **Settlement detail:** sandbag posts, washing lines, crate
   stacks, water tanks, tables, scrap heaps and lamp posts in the Camp of the Door, Dustwell, Cinder Gap, Lantern Row,
   Stillwater, the Ashborn camp, the Garage and the Children's camp. **Floating:** watchtower and water-tower legs reach
   the ground on slopes; tents, shrines and parked wrecks settle into slopes (`--floataudit` lists what still hangs).
   `--b19test`.
18. **godot-20:** *Status: shipped as a patch (to build 15, and to build 13); the APK is renamed.* The game is
   **Ashfall: Meridian** on the phone (app name, project name, `AshfallMeridian.apk`, release titles); the name
   change itself needs the new APK installed, since a patch can't change project settings. **Doors:** every frontier
   shack, hall and cabin has a board ramp up to its floor, and the step-up tries a low step before a tall one, so you
   walk in without jumping (`--doortest` walks into all of them). **Sprint** 7.9 m/s, between build 16's 7.2 and build
   17's 8.6. **Prompts follow the crosshair:** containers and pickups must be in front of your eyes to be offered, the
   closest to the centre wins, and looking away takes the prompt and the USE with it; a container whose mesh never
   made it into the world (the reactor's safe) gets a visible safe or footlocker where it stands. **Floating:**
   barrels found their floor through an invisible collider (fixed), fence runs follow slopes sheet by sheet, log seats
   have closed ends and sit into the ground (no seeing through them at the Camp of the Door). **Biscuit** bites for
   75% and a little slower. **Camp of the Door:** a cook pot on a tripod, more seats, a tarp over the stores, a
   generator and aerial, a notice board, string lights, a garden plot, drums, pallets and tyres. **New places:**
   Wayside 9 (a fuel stop raiders hold as a toll post), Holloway Farm (burnt, ghouls in the fields) and Relay Station K
   (sentry robots still on guard), each with a stash. `--b20test`.
19. **godot-21:** *Status: shipped as a patch (to build 15, and to build 13); the new boot splash needs the APK.*
   **Main menu** (`scripts/menu.gd`, `MainMenu`): full screen over the live valley, a camera drifting round where you
   are through three slow views, the menu down the left (RESUME when you came from the game, CONTINUE with where and
   when, NEW GAME with an are-you-sure when there's a game to lose, LOAD GAME, OPTIONS, CREDITS, EXPLORE THE VALLEY,
   QUIT), pages in a panel on the right. **Options:** graphics preset, field of view, look sensitivity, volume, radio
   volume, camera, DEV and FORGE buttons (sensitivity and volumes are new, in `Settings`). **Intro and loading:** two
   cards before the title (powered by Godot, headphones), a framed gauge with a gradient fill, a light running along
   it, a glowing edge, tenth ticks and a boxed percentage; a stage line (loading, building, streaming, ready); tips that
   change every seven seconds. The boot splash is now the intro's own last frame. **Quests for build 20's places**
   (`story21.mjs`): The Toll Road (Hob Kettering, Wayside 9), Holloway Ground (Ada Holloway, the farm and its
   graves), Dead Air (Relay Station K's sentries and console, a broadcast on Meridian Free Radio). The old screenshots'
   issues re-checked in the game: Lantern Row's sign, tower and fence, the camp's logs, the reactor safe, door steps.
   `--b21test`, `--screen=menu[:options|load|credits]`, `--screen=loader:intro|splash`, `--heights=x0,z0,x1,z1,step`.
20. **godot-22:** *Status: shipped as a patch (to build 15, and to build 13).* **Falls hurt:** a drop of more than
   about four metres costs health (six metres a little, twelve nearly half), with a thud and a grunt; anything more
   than a hop lands with a thud. **Sounds:** a hit lands with a punch (Kenney's Impact Sounds, CC0) and now and then a
   grunt; a jump rustles and sometimes grunts (grunts voiced with Piper, like everyone else). **The fire lookout**
   (`_lookout`) is rebuilt to be climbed: eight railed flights, landings railed on their open side, a U-shaped cab
   floor that no longer sits on your head over the last flights, legs and the first step down to the ground, a cot,
   a stool, the aerial, a bell (`--towertest` climbs it). **Fire pits** (`FireFX.make_pit`): every campfire burns in a
   ring of stones or of bricks, a cast-iron stove, a cut-down drum, or a cross of logs on its ashes, chosen by where
   it is. **Rifles to the shoulder** (`Humanoid.shoulder_gun`): in third person and in raider hands a long gun rides
   the chest with the butt in the shoulder and both hands on it, so it no longer points at the sky; the gun stays up
   on your aim whatever your legs do. **Sharpshooters** carry rifles, keep 26-58 m off, back away when you close in
   and hold still to shoot; the last gunmen still on the old stick rig (sharpshooters, hunters, hired guns,
   warlords) are people now. **Two-handed tools** (axe, pickaxe, shovel, sledge, bat) take both hands in first
   person and no longer run back past the camera. `--b22test`, `--sidecam_e`, `--tpside`.
21. **godot-23:** *Status: shipped as a patch (to build 15, and to build 13).* **DEV, Silo 9:** LAUNCH, SCUTTLE, WATCH
   THE LAUNCH / WATCH THE SCUTTLE (from the ridge), TO THE SILO and RESET in the DEV panel's world page. **Gun
   add-ons** sit on the gun: the scope and the reflex sight find the real top of the receiver from the mesh, the
   muzzle line from its front slice (`GunMods._points/_section`). **Gunfire** (`scripts/gunfx.gd`, `GunFX`): a flame
   of crossed quads and a star at the muzzle along the aim, sparks, a puff of smoke, a brass case that's thrown,
   bounces and clicks; tracers that travel; enemies flash too. **Impacts** by what's hit (dirt, stone, wood, metal):
   dust, chips, sparks, and a hole left on the surface (the last 48); an enemy's miss kicks up the ground near you.
   **Interiors:** every furnished room (the town's cells, Haven 12) is mapped on a 20 cm grid of where a body fits;
   doorways and passages (floor between two walls no wider than 1.7 m) are kept clear of furniture, chairs included,
   and nothing hangs on a door jamb; if furniture still cuts floor off from the door the piece responsible is taken
   out with what stood on it. The old map's own loose pieces in a doorway go (the clinics' armchairs); a shut door
   baked into a room's model opens now (you step through, like the town's other doors). `--area=cells --furntest`,
   `--area=vault --furntest`. **Furniture and lights:** the view across a wide phone screen is held to 100 degrees
   (75 tall was nearly 120 across, which made every room and chair look tiny and far), the arms drawn as before;
   frontier homes get a real table with the lantern on it, the clinic's chair at the doctor's table; hanging lights
   (`Furniture.hang`) hang from the actual ceiling, flush on a ceiling plate, no lower than 2.15 m, the shack's lamp
   at the bulb. **Light:** indoors (a frontier building, or roofed and walled in) the sky's fill eases down and the
   lamps do the work; rain stays outside; the town's rooms have less flat fill and their lamps cast shadows in the
   room you're in; Haven 12 a little dimmer; outdoors a little more sun and less fill. `--b23test`, `--fireat=N`,
   `--tonemap=filmic|agx|aces`.
22. **godot-24:** *Status: shipped as a patch (to build 15) and as its own base.* **Updates:** every build is now a
   base of its own (its APK says so and its whole pack, base-N.pck, stays on its release); each release carries
   patches for the last three bases before it, plus build 15's (the base of every APK from 15 to 23). Build 13's
   patch goes from build 25 (build 24's own release still carried one: the roll reached back past the builds that
   kept no base pack; it now starts at 24, ROLL_FROM in the workflow). **Starfall remade:** a smooth solid saucer half buried in its
   furrow, the breach on the north side, a cracked dome over a furnished cockpit, the pod split open in its own
   scorch, crystals, a probe, the dead crew, the Visitor and the Wreck Sentinel as greys; nothing loose floats, and
   you can't walk into the cockpit through its hull. **Quest spots glint** (`QuestGlint`): anything a quest wants
   searched shows a slow pale glint within 50 m and a ring of light on the ground close by, while the quest wants
   it. **Floating things:** wrecks are laid on the slope with all four wheels down; seats, benches, tables, crates
   and the like come down to the lowest ground under them; eleven of the old map's props that hung in the air are
   lowered (`--propscan`, data/settle.json); the fire lookout's cab has a ceiling, its aerial on the roof's peak and
   its bell on a bracket. **Dead trees regrown** (`DeadTree`, data/deadtrees.json from tools/trees/scan.gd): the 910
   old dead trees, whose limbs were flat boards stood off the trunk, are grown again where they stood and as tall:
   a tapering crooked trunk, six to nine limbs from inside it, forks, the old mossy bark wrapped round. **Arms:**
   rifles held with the elbows down and the shoulders out of view; the sledge's left hand grips the haft. **Havoc**
   (`Havoc`): tyres, traffic cones, buckets, cans, crates and fuel cans lie round the settlements and road stops
   (no cones out in the wilds), real rigid bodies that a bullet sends skidding, a blast throws and you kick aside.
   **People:** clothes fitted (no borrowed sleeves or foreign armour, hats seated), grime on clothes, raiders in gas
   masks, bandanas, goggles, tyre and scrap pauldrons, bandoliers and scrap-plate vests; faces with eye colour,
   brows, scars, glasses. **Hit glow:** a broad soft glow towards the screen edge on the side a hit came from (no
   more thin red slivers round the sights), none in god mode. **Intro and loading:** no engine card and no tap to
   skip; WhitCo Productions first (the name kindling letter by letter, burning away into the ash) with the sky
   rising behind it into the title; the boot splash is the dark the intro starts from; 38 tips; the far ground is
   built a few chunks a frame behind the loading screen (no more eight-second freeze) and the bar follows it.
   `--b24test`, `--quest=id`, `--at=x,z,yaw,pitch,height`.
23. **godot-25:** *Status: shipped as patches (to builds 24 and 15).* **Houses for sale** (`scripts/homes.gd`, `Homes`;
   story layer `story25.mjs`). The Tinsmith's Shack at the east end of Cinder Gap (Mags Tinley sells it), Row House
   Nine on Lantern Row (Orla Penn) and the Lockwood Place by the water at Stillwater (Deacon Hale), each an 8 by 7 m
   shack with a FOR SALE board by its door. **Their quests:** Squatters' Rights (scuttlers nested under the shack's
   floor: a quarter off), A Roof Over Your Head (look at the roof, bring Orla six scrap and two rolls of tape: 30%
   off), The Lockwood Deed (the deed is in a lockbox under the boathouse floor: the house for its filing fee), and
   Housewarming once you own one (three pieces of furniture, a companion living with you, a night in your own bed).
   **Prices:** the town's standing (hated: no sale; disliked +20%; liked -10%, respected -20%, idolised -30%), the
   house's quest, karma, Charisma, and a Charisma 6 haggle (-10%); the town's standing takes up to 22% off upgrades
   and furnishings too. **Upgrades:** a proper bed (you wake Well Rested: +10% XP for a while, +15% after
   Housewarming), wall lockers (+250 lbs in the stash), a workbench, an armory (racks and a stand, a store for
   weapons, armour and ammo with no weight limit), a water purifier (three bottles a day), a planter and grow lamp
   (two pickings a day), companion bunks, a medicine cabinet (a night at home takes 40 rads off). **Furnishing:** a
   rug, a table (and chairs), a chair, shelves, something on the wall, a light, a keepsake, from three to five choices
   each, all from the house's ledger by the door (UPGRADES, FURNISH, WHO LIVES HERE). **Companions:** with the bunks
   up to two live in a house; they stand by their bunk while you're away, come along when you ask, go back there when
   you part, and bring home what they find (Jory food and medicine, Sable caps and parts, Renn ammunition, Biscuit
   whatever he digs up). **The stash:** one stash for every house you own (150 lbs, 400 with lockers), filled by the
   purifier, the planter and the residents while you're away (up to a week's worth). Sleeping at home: morning, full
   health, the game saved. **Chests:** every chest and safe out in the world is blasted (`Scorch`): no gloss, charred
   from the side a blast came from and from the bottom up, blistered paint, soot, ash on top, shrapnel pits; the old
   chest model, whose texture never loaded (plain white and glossy), is now planks under iron straps with iron
   handles and a brass lock. DEV world page: GIVE, FIT OUT and GO for each house. `--b25test`,
   `--home=id[:full[:companion]]`, `--homescreen=id[:tab]`.
24. **godot-26:** *Status: shipped as patches (to builds 25, 24 and 15).* **Doors that swing** (`scripts/doors.gd`,
   `Doors`): the old map's doorway slabs (narrower and shorter than the opening, so you saw past them into the next
   room, and only "went through" by a jump) are found by shape and by the gap in the wall they stand in or in front
   of, cut out of the room's model and out of the collision, and replaced by a panelled door (a pair for a wide
   opening) hung on the jamb, filling the opening, that swings away from whoever opens it, stops short of what's
   behind it, and shuts with a latch; townsfolk and companions open them for themselves and pull them to behind them;
   the four locked doors are picked, then swing open the same way (steel, ribbed). A building big enough to have its
   own cell still loads its cell. **Pictures and signs:** a picture is only hung where its whole frame finds the same
   flat wall at the same depth (not off a corner, over a doorway, a door or a window), nothing stands in front of
   it, it keeps clear of doors, signs and the other things on the wall, its back on the plaster, at eye height; the
   old map's own pictures and signs are slid along their wall to where they hang whole, under the ceiling, or taken
   down. **The sky** (`scripts/sky.gdshader`, `scripts/heavens.gd`, `Heavens`): Rayleigh blue overhead paling and
   dusting to the horizon, a Mie glare round the sun, sunrises and sunsets with the Earth's shadow opposite; a
   limb-darkened sun the colour of the air it shines through; a moon that is a lit sphere (its phase is the sun's
   angle to it, on a five-day month) with maria, highlands and craters, earthshine on its dark side; thousands of
   twinkling coloured stars wheeling through the night and the Milky Way; heaped cumulus on the wind (self-shadowed,
   silver-edged near the sun, sunset-coloured underneath, as much of the sky as the weather says) and high cirrus;
   the sunlight dims as a cloud crosses the sun and its shadows soften. **Eclipses:** a solar eclipse around noon on
   days 5, 15, 25... (the moon slides across the sun; at totality the corona and a red prominence, the stars out, a
   sunset all round the horizon) and a lunar eclipse around midnight on days 8, 18, 28... (the moon goes copper-red);
   the DEV world page shows the moon's phase and the next eclipses and jumps to either. **The Umbrals:** only in an
   eclipse's dark, thin black figures of smoke with coal eyes come at you out of the dark (3 to 7, by level), and
   come apart into smoke when the light returns. **Light:** sunlight coloured by the air (not a fixed tint), moonlight
   as bright as the phase, the ambient a little sky-blue from above and a warm bounce off the dust. **Map:** the
   Pip-Boy's map is a survey drawn from the valley at a metre a pixel (`PipMenu.bake_map`, `--mapbake`): hillshade
   from the north-west, contours every 5 m (heavier every 25), stippled woods, the lake and pools (the glowing ones
   bright), cased roads, every building's walls in plan; zoom to 14x. **Dropping things:** DROP and DROP ALL put the
   item on the ground in front of you (its own model; equipped things come off first), where it stays across saves
   until you pick it up. **A model for everything:** every item has its own shape on the ground (the chems,
   grenades, food, keepsakes, papers, parts, armour, melee weapons and special ammo that were a plain crate or a
   parcel), glass less see-through. **The saucer:** Not Alone could not be finished (the tracks were a bare spot
   you had to aim straight down at); the tracks are a trail of three-toed prints and blue drops from the pod to the
   Visitor now, and the markers of Not Alone and The Signal Home point at the Visitor and the cockpit; the hull is
   panelled alloy, scorched back from its leading edge, the crash a burn and a furrow on the ground, its fires
   burning wreckage (no fire pits in the debris). **Hands and clothes:** the support hand closes on the handguard's
   real underside (the gun's own shape), fingers curled, on every long gun; guards and heavies wear a sleeved shirt
   under their armour (the knight's padding left their shoulders bare), the skin under every collar is cut away so it
   can't push through, pale yokes take the shirt's colour, no horned helms on townsfolk. DEV's TO QUEST MARKER goes to
   the objective (into the building or the vault if that's where it is). `--b26test`, `--eclipse=solar|lunar[:t]`,
   `--day=N`, `--itemshow=N`, `--dooropen`, `--doordbg`, `--hungdbg`, `--umbralnear`, `--meshdump=npc`.
25. **godot-27:** *Status: shipped as patches (to builds 26, 25 and 15).* **A house in Dustwell:** Corran's House, a
   plank shack on the west side of town with its door to the square, sold by Ezra Mott, Dustwell's undertaker (new,
   voiced). **A Grave Matter:** Abe Corran went after his strayed mule in the spring and the Jackals had him in the
   gully west of town; Ezra won't sell a dead man's roof while he lies out there. His remains lie in the gully (bones,
   his coat, his hat, a boot) with three Jackals laid up by them; bring Ezra his tags (and his mule's bell) and the house
   is a third cheaper. All the build 25 house systems apply (upgrades, furnishing, residents, stash). **The weather on
   its way:** the next weather is chosen ahead, and for its last two minutes a storm shows on the horizon it's coming
   from: a bank of dark cloud rising as it nears with grey murk and rain shafts under it (and silent lightning in it
   before a thunderstorm, a far grumble now and then), a brown wall of dust standing up from the ground before a dust
   storm, a green cast before a radstorm. **Interiors:** a piece set along a wall must have the wall right behind both
   its back corners (no standing off an alcove or a gap), and nothing taller than a sideboard stands across a window.
   **Hands:** every weapon in the game checked in hand from the eye and from the side (`--gunaudit=DIR`); the support
   hand is fit to the gun's own triangles in its lower half only (a scope or carry handle above the hand no longer
   pulls it up: the Long Silence was held by its scope), searched a little either side and back and forth so a thin
   barrel isn't missed, and set snug under the handguard; worked out once per gun (22 ms at worst). `--b27test`,
   `--front=kind[:near[:angle]]`, `--gunaudit=DIR`.
26. **godot-28:** *Status: shipped as patches (to builds 27, 26 and 15).* **Fixes from the phone's pictures.**
   **Heads:** the women's head mesh carries extra vertex channels; the neck trim handed it back without their formats,
   the surface was refused and the head went with it (Mags Tinley a hood with a cap over nothing). The channels are
   dropped, the trim keeps the head whole if a surface is ever refused, and its cache holds the mesh itself (an id could
   be handed on). A cap or hat goes on a bare head, never over a hood. **Doors:** an open door was still a wall: its
   physics body hung under the turning hinge and kept its collision where the door was shut. The body is its own now,
   set from the leaf as it swings, and a door's leaf isn't solid while it's open (solid again once shut); narrow
   doors had stopped at 73 degrees on their own jamb (the swing room is tested from a third of the way out).
   `--doorwalk` opens every door in the area and sweeps a body your size through it. **The sky:** a dotted black line
   up the sky and black squares on shiny walls were one fault: a pow() of a hair below zero in the sky shader (the
   dusk glow opposite the sun) made NaNs, drawn black and carried into the sky's reflections. Every pow() in it is
   guarded. **Light:** AgX tone mapping (the desert and the sky by the sun no longer wash out white), a touch more
   saturation and contrast, more lift at night. **Tumbleweeds** (`scripts/tumbleweed.gd`): balls of twigs the wind
   rolls across the open, bouncing and spinning with the ground, catching on things; a couple on a still day, a stream
   in a dust storm. The blowing-dust cards (hard brown discs on phones) are gone. **The crash site:** the earth the
   saucer shoved up is one smooth heap in the ground's own texture (the flat wedges read as a dark sheet floating over
   the sand); the furrow's lips are heaps too, not rows of cones; the hull is less of a mirror (its reflected clouds
   looked see-through) and its dust finer; the dome is smoked glass. **Rust** on corrugated sheet runs in streaks
   from the seams, pitted at its edges, and the building shader's noise holds its detail on phones. **The house:** the
   gun rack, the lockers and the top bunk sat across the shack's windows; moved beside them. `--b28test`.
27. **godot-29:** *Status: shipped as patches (to builds 28, 27, 26 and 15).* **Companions from the north.** **Mara
   Lind**, Stillwater's boatwright, a rifle, once the reservoir runs clean (Still Waters); **The Drowned Road**: her
   brother Teo is in a cage at the Drowners' camp on the north shore, and Kettle has the key. **Brother Amon** of the
   Children of the Glass, a pipe and a steady nerve, once the Children are turned from the silo (or Sel is dead);
   **Last Rites**: the eleven who died of the Glass lie in the hollow below the shrine with the glowing dead nesting
   among them; clear it, and stand with him while he reads their names. Both with barks, approval tastes and reactions,
   personal talks and loyalty, epilogue lines, voiced (`tools/story/story29.mjs`). **Bullet holes** belong to what
   they're in: a crate knocked flying, a tyre, a can, a door carries its holes, and they go when it does (a drum blown
   up, a piece of the map unloaded). **Updates:** an APK too old for any release to patch is offered the newest
   release's whole pack (`base-N.pck`) instead, so no installed build is ever stranded; with that, base 15's patch is
   carried through build 30 only (`patch_base.txt` takes `base:until`), and each release patches the last three bases.
   `--b29test`.
28. **godot-30:** *Status: shipped as patches (to builds 29, 28, 27 and 15).* **The hands on every gun, measured.**
   `scripts/clip_audit.gd`: the first-person arms are skinned on the CPU from the skeleton's final pose (caught in
   `skeleton_updated`: read afterwards, the IK's and the finger curl's work is gone) and every vertex of the hands
   and forearms near the gun is tested against the gun's own triangles in its own space (a point is inside when rays
   from it leave through the backs of the gun's faces; Jolt turns a back face's normal to face the ray, so each hit
   face's true normal is looked up in a grid of the triangles). `--clipaudit=data/grip_fix.json` then finds, per gun
   and per hand, the least move (up to 3 cm) that takes the palm (and the fingers' first joints) out of the gun, and
   each finger's curl (`FingerCurl.setup_each`) as far closed as it can go and stay out, never opener than a hand
   on a gun is held; a hand that came out no better keeps its old grip. The viewmodel applies the entry on equip
   (`Viewmodel.nudge`). Measured over all 54 guns: 14,322 points of hand inside a gun before, 5,416 after (the right
   thumb is held closed even where it dips into the stock: opened out of it, it stood up beside the gun). Not zero:
   what's left is mostly the thumb and the heel of the support hand sunk into the wood or the receiver, on the far
   side from the eye; true zero wants a hand pose solved per finger joint, or grips modelled into each gun. `--clipaudit=-` measures; `--gunaudit` takes `--only` and shoots each hand close up.
   **Jump and landing sounds** (`tools/sfx/jumpgen.py`, made from scratch): the push-off and the two boots coming
   down on what's underfoot (grit, boards, concrete, deck plate) with the kit settling, heavier the further you
   fall; the grunt every few jumps is gone. **The ground:** sand sampled two ways and blended (no rows of the same
   pattern to the horizon), rock sampled across a slope's face (no streaks down cliffs) and laid in bands, washes
   down the slopes and gravel at their feet, roads cracked and crumbling at the edges; the terrain, water and tree
   shaders' noise without sin() (blocks on phones). `--b30test`.
29. **godot-31:** *Status: shipped as patches (to builds 30, 29 and 28).* **Faces, bodies, and things in your hands.**
   **Faces** (`scripts/face.gd`): the stock heads have no face rig, so one is made when a person loads: blend
   shapes cut into the head mesh itself (`jaw`: the chin and lower lip turned down about a hinge behind the mouth;
   `wide` and `round`: the corners drawn out or in), a lid shape on the eyes (`blink`) and two on the brows
   (`raise`, `frown`), and a thin shell over the lips whose shader draws the open mouth: the dark gap, the upper
   teeth and the tongue, opening with the jaw. **The mouth follows the voice:** every spoken line plays through a
   `Voice` bus with a spectrum analyser, and the speaker's jaw, width and rounding are driven each frame by the
   energy in three bands (vowel body, front vowels, sibilants), smoothed, so the lips move with the actual words
   and close on the pauses. Everyone blinks (every 2 to 5 s). **Heads turn** (`Face.HeadLook`, a skeleton
   modifier): the neck and head turn toward you in conversation, when you walk up close in front of someone, and
   now and then from a companion; limits keep it human. **Body language in dialogue** (`NPC.body_for`): a line
   that starts yes/sure/thanks nods; no/never/won't shakes the head; the angry ones (get out, back off, two
   exclamations) frown and fold their arms to listen; a question lifts the brows; they gesture while talking and
   stand to listen while you choose. **Ragdolls** (`scripts/ragdoll.gd`): the dead go limp (a PhysicalBone3D body
   per bone: pelvis, spine, head, arms, legs; cone joints, hinged knees and elbows), knocked the way the shot was
   going; blasts throw them. Six at a time; older ones are frozen as they lie. Loot is at the body, wherever it
   fell. **Things in your hands** (`scripts/carry.gd`): crates, barrels and the other loose props can be
   picked up (USE), carried on a spring in front of you, set down, or thrown (FIRE); a throw hurts what it hits,
   and a crate thrown hard enough breaks. **Crates break:** shot, blown up or smashed, they splinter into boards
   that tumble and settle. **The hunters' map:** the navmesh is baked round everything solid (the kit's walls,
   rubble, wrecks and furniture: `NavProps`), not only buildings; open doors' leaves are left out, the grid is
   1 m (was 2), the patch is 200 m and rebaked after 40 m. Measured at Dustwell, 60 random paths: 6 to 8 ran through
   something solid before, 0 after. Hunters that stall (less than a third of their pace for a second) step aside
   and repath. `--b31test`, `--ragtest`, `--facecam`.
30. **godot-32:** *Status: shipped as patches (to builds 31, 30 and 29).* **Hands, hitches, homes, and the towns talking.**
   **Hands on the guns:** a long gun was pulled a fixed 0.2 m back toward the shoulder, which put the grip of a
   short one (a sawed-off, a compact SMG, the plasma lance's pistol grip) beside your cheek: you saw only the support
   hand, under nothing. Now it comes back only as far as leaves the right hand on the grip in view (the grip 0.3 m in
   front of the eye; `Viewmodel.PULL_Z`), so both hands show on every long gun; `--gunaudit` takes `--fponly`, and
   shoots from behind and below as well. **Shooting loose things** (a cone, a bucket, a tyre): a speed of their own as
   well as the spin, across the ground rather than into it (they barely twitched once they'd settled to sleep).
   **The specks along the hills** (black on phones, through the ground): the slit where a near chunk of ground (1 m
   grid) met a far one (8 m) showed the sky; every chunk hangs a skirt now. Terrain, trees, grass and buildings
   without specular (the sparkle at a low sun). **Stutter:** the walk through the valley measured (`--hitch`, with
   `Prof`): a chunk's ground built from one height read per post, its normals and tangents worked out directly (a
   quarter of the work); the people on new ground come in one a frame; the townspeople's map tiles one at a time
   a few milliseconds a frame (their solids filed by tile, not searched 5,600 at a time); the hunters' navmesh
   simpler (160 m, 2 m ground grid) and baked a few rows a frame; bakes off the high-priority threads. Worst frame on
   the test walk 440 ms to about 130. **Quest cues:** new sounds (a plucked steel string, slide and drone: new, moved
   on, done), and taken in turn: three quests at once is one cue. **Dialogue** choices wrap, and the box sizes itself
   to what it holds and scrolls past the screen. **Biscuit** doesn't talk: a bark or a woof, and her lines are what
   she does. Women who had men's voices (Ruth, Hesper, Magpie, Deputy Kell and two others) revoiced. **Homes:** a real
   workbench along the side wall (the Forge crate went through the lockers), the purifier on legs (it hung in the
   air), the armour stand a mannequin, the planter's herbs in their soil; old map pieces standing in each other are
   taken out (`Furnish._untangle`). **Guards and companions** carry their pistols in a hip holster and draw when
   there's something to aim at. **The watchtower** rebuilt: splayed, cross-braced legs, joists, a walled deck, a
   pitched roof on posts, a real ladder. **Signs** (`scripts/signs.gd`): fixed to the wall under the eaves, painted on
   mismatched planks in a marker hand, cut from scrap tin letter by letter, or bent neon that glows and lights the
   wall (some sputter); neon OPEN / BAR / EAT / + by the doors that keep late hours. **The towns talking**
   (`scripts/chatter.gd`, CHATTER in tools/story/story32.mjs): thirteen conversations between neighbours, voiced,
   with the words over the speaker's head when you're near; they meet, face each other, look at whoever's talking.
   Three, overheard, start quests: Walt's Crate (Dustwell), The Halloran Wagon (Cinder Gap), The Drop (Lantern Row).
   `--b32test`, `--hitch`, `--roomshots`, `--hide`.
31. **godot-33:** *Status: shipped as patches (to builds 32, 31 and 30).* **Company that keeps up, faces that talk, a fuller dev menu.**
   **Following** rewritten (`NPC._follow`): the place they walk to is beside and behind you by the way you're going,
   not the way you look (turning the camera sent them running round you); standing still, they stay put within a few
   metres and never crowd you; paths on the townspeople's map where it's baked (it is round you, with company) or
   the hunters' map, else straight; a pace that matches yours at your side and eases in and out; held up, they try
   round the side; stuck out of sight or left far behind, they catch you up out of sight. Biscuit (no agent of her
   own) walks the same way. On the test walk (130 m, four corners): on average 4.7 m from you (it was 11). **Mouths:**
   the men's heads took their necks for their chins, so the mouth opened under the jaw; the chin is now found down
   the middle of the face, and on those heads the teeth are a band under the lip, not one fang. Faces at rest no
   longer reset their blend shapes every frame; the mouth's shell is hidden while it's shut. **Tumbleweeds** drawn by
   a shader of their own (on phones the plain material drew them as solid brown discs). **Far trees** stand on the
   far (8 m) ground as it's drawn, not on the true ground a metre or three off it. **Stutter:** the townspeople's
   map in fewer, larger polygons (each new tile was a 100 ms stall in the navigation step); worst frame on the walk
   183 ms to 115, frames over 100 ms 9 to 1. **Guns:** the right thumb swung out at its root and the trigger finger
   at its knuckle where they sat in the gun (hand-in-gun points 4,402 to 2,836, five guns clean); on pistols the gun
   hand's thumb wraps the grip and the support thumb lies along the frame (no thumbs-up). **Dev menu:** a PEOPLE page
   (your company: follow, wait, bring; recruit; start any of the towns' conversations; everyone within 40 m: talk,
   bring, go to), Umbrals and loose things to spawn, tumbleweeds, a ragdoll, a 10-second stutter profile. The
   console has 32 more commands (umbral, thing, tumble, ragdoll, wipe, npcs, talk, bring, goto, follow, wait, party,
   chat, chats, eclipse, day, karma, rep, fps, fov, hud, quality, hitch, navshow, unstuck, home, gun, cue, save,
   update...); `--b33test` runs 69 of them and builds every page. **Updates:** RESTART NOW on the title screen when a
   download finishes. `--weather=`, `--facedbg`, `--followdbg`, `--thumbonly`, `--indexonly`.
32. **godot-34:** *Status: shipped as patches (to builds 33, 32 and 31).* **Shots that land where they hit, animals with
   bodies, a vault put right.** **Shooting:** the old map's collision is boxes roughly round what's drawn; a round
   that struck one hit the air in front of a sign or never touched the cone inside it. Every drawn piece of the map
   (and every settlement's boards and tin) now has a shape of its own triangles on a layer only shots and the
   third-person camera see, built a slice a frame as the map streams in (`Chunks.vis_shape`); `Main.shot_ray` passes
   through the old boxes, and anything drawn that's been taken away, once a piece's shapes are in (until then the
   boxes stop rounds as before). Trees take holes in the bark of a tapering trunk, not a 4 m post. On the test
   (240 shots round Dustwell) none strikes a box. **Vault:** the cell bars standing loose in the security office and
   their posts taken out of the map (`Game.ERASE`, triangles cut and solids dropped); the old invisible pillars where
   each person once stood gone; the blast doors rebuilt (framed leaves, a hazard band, wired ports, a status lamp
   red shut and green open) without the two grab bars that read as one black bar down the middle. **Sitting:** the
   pose's hips are a third of a metre behind its origin, so people sat in the chair's back with their legs through
   the seat; they sit on the seat now. **Faces:** settlers' bandanas go round the neck (only raiders mask up), and a
   beard moves with the jaw. **Signs:** lettering sized by its real width in its hand (the rough script runs half
   again as wide as it was sized for) and set on its baseline; blood thrown across some boards. **Camera:** the
   third-person camera is a ball swept out from the head against walls and drawn roofs, so it stays in the room.
   **Flicker:** the boards', tin's, canvas's and vault plate's fine detail fades to its average as it shrinks under
   a pixel; the sun's shadow acne biased off, its cascades blended. **Light:** every lamp's pool reaches half again
   as far and fades out instead of stopping at a ring; glow on from medium up, wider and softer, stronger at night.
   **Animals:** the ox, boar, tusker and hound grown from rounded flesh (`Beast`: hide shader with a darker spine,
   pale belly and mange; horns, tusks, ribs, ears, tails), on the same limb pivots. **Voices:** every creature its
   own hurt, death and alert cries (`tools/sfx/creaturegen.py`: bellow, squeal, yelp, growl, chitter, rasp, screech,
   roar, machine whine); people grunt when hit like you do, each at their own pitch. **Settlements:** the dressing
   (sandbags, crates, tables, scrap, tanks) is set down clear of the old map's furniture and the buildings (7
   moved). **Loot:** things lying about on tables, counters and crates in every piece of the map (40 round
   Dustwell), set on the drawn tops; pickups re-seated on them. **Homes:** the armory a gun rack standing on the
   floor with three real rifles in it. **Oddities:** six strange things about the valley to find (`Eggs`).
   **Memory:** the map pieces you've passed through are kept in memory (48), so walking back doesn't reread them.
   `--nearlist`, `--tridump`, `--sitnear`, `--beasts`, `--b34test`.
33. **godot-35:** *Status: shipped as patches (to builds 34, 33 and 32).* **Nothing you walk through, surfaces that
   hold up close, reloads done by hand, the Spire a town.** **Clipping:** the old map draws plenty it gave no
   collision (the rubble mounds round the quarry shafts, wrecks, piles, rocks, boards): `tools/block/blockgen.py`
   finds, per chunk, the drawn triangles no solid accounts for that stand above the knee in pieces big enough to stop
   a body (118k triangles across the world) and the game loads them as collision only the player meets
   (`Chunks.BLOCK_LAYER`; doorway slabs, tidied-away pieces and erased ones left out). Scrap heaps, rubble and the
   broken towers' debris are laid as piles (`Kit.pile`: every piece rests on the ground or the pieces under it, never
   through them; the rubble solid underfoot). Furniture is checked as each piece really stands, turned and offset
   (`Furnish._obb`/`obb_hit`) and against the old map's own boxes: 75 pieces standing in others across the town's
   rooms before, none now. Tumbleweeds sweep their whole ball against walls, drawn pieces and people. The porch
   roofs are built on a beam and rafters (the sheet hung in the air showed as stripes across the front) and a hall's
   sign is on its false front; neon lettering fits its frame with its glow. Tables carry real tins, bottles and
   ammo, not cubes. **Surfaces:** one shared noise (`scripts/noise.gdshaderinc`: gradient noise, a sin-free hash,
   octaves turned) in place of the value noise whose grid made every rust patch, stain and crack blocky; a new
   Surface detail setting (Low to Ultra, the `gfx_detail` shader global) sums more octaves on High and Ultra, adds
   a fine grain and its bump to every textured prop, and a near-field ground grain (Ultra: its bump too). The
   sin() hashes left in the people's, vault's, signs' and scorch shaders are replaced (phones' GPUs break them up).
   **Weathering:** loose props (cones, buckets, tyres, cans) and the kit's metal, paint and army pieces weather like
   the rest; every frontier piece has a wear by where it stands (`Frontier.wear_of`: kept towns 0.55, the wastes and
   ruins 1.0) for splashed dirt up its foot, streaks and settled dust. **Guns:** the reload is done by hand: the gun
   rolls about its own barrel to show its well, the support hand strips the magazine, stows it, brings a fresh one
   (seen in the hand), seats it and works the charging handle or racks the slide; shotguns and lever guns are fed
   shell by shell and pumped; revolvers take a speed loader; energy guns swap cells. **You:** sitting down plays the
   sitting pose on the seat in third person (it knelt through it); what you wear shows (each apparel its outfit,
   colour, plate and pauldrons; the hands kept clear) and your first-person sleeves take its colour. **The Spire:**
   four towers on its square open as a gunsmith, a bar, a clinic and a salvage yard (counters, shelves of real
   stock, lamps), stalls, lights, a fire and benches on the square, ten Highrisers living there with their own
   talk, four of them trading; the Duchess's crews can be talked to. `--safe`, `--wear`, `--rlpose`, `--beastd`,
   `--b35test`.
34. **godot-36:** *Status: shipped as patches (to builds 35, 34 and 33).* **Voices that sound like people, hands
   that hold the gun.** **Voices:** all 1,106 spoken lines re-recorded with Kokoro (`tools/voice/kgen.py`, the
   82M-parameter model run locally in place of Piper): each of the 153 speakers is a blend of two Kokoro voices with
   their own pace and accent (US or British), the old mood and effect filters (radio, the core, the Ferryman, the
   Committee) kept on top; `tools/voice/voices_kokoro.json` lists each speaker's blend. **Grips:** the clip audit
   had cleared the gun hand out of every long gun by leaving it open beside the receiver, fingers flat along it. A
   wrap audit (`--wrapaudit`, then `--wrapfine`) searches where the hand sits so its three lower fingers meet the
   grip well round their curl (not at once, against the gun's side, nor never, a fist under it) with the palm
   clear, closes each finger to just short of the grip, lays the trigger finger along the guard and brings the
   thumb over; kept only where the hand comes out at least as clean as before. 21 long guns took it (the Homestead
   and lever rifle set by eye); 28 guns now hold their grip closed, 17 before. **Reloads:** what the hand brings is
   shaped like the real thing: a curved ribbed rifle magazine with its baseplate, a pistol's slim raked one with a
   round at the lips, an SMG's stick, a shell with its brass head, a cell with its glowing band, a speed-loader of
   six rounds, a rocket. **Books:** the encyclopedia set (no textures of its own) has cloth covers in a set's
   colour, gilt bands and a title block on the spine, ruled cream page edges. `--prop`, `--rn`/`--fr`,
   `--b36test`.
35. **godot-37:** *Status: shipped as patches (to builds 36, 35 and 34).* **Hands on the grip, props that move,
   a market city.** **Guns:** the wrap audit searched a wider box (and finer round the best spot) for the nine long
   guns it had left open; seven took it and three more were set by hand: 33 guns hold their grip closed (28). Melee
   weapons are held in a hammer grip: the fingers across the handle and closed round it, the thumb up it (they ran
   along it, the index sticking up the pipe). **Bugs from the photos:** a cliff's rock is blended from three
   projections by its colours (blended coordinates smeared it and cut chevrons); dead trees are planted on the ground
   as it is now (126 had been floating where the passes were cut); buildings on slopes stand on a footing down to
   the lowest ground under them; counters have a painted front (their dark body vanished against the floor); a
   picture is tested against the triangles standing out from the wall where it would hang, so it never goes half
   behind a window; a container whose piece was tidied away gets a footlocker or crate (the "steal" prompt over bare
   floor). **Props:** a round that meets anything else right at a loose cone, tyre or bucket still sends it, and one
   left inside the old map's boxes is cleared once they load. **Stealing:** the prompt reads red (it never did: it
   checked "[USE] Steal" for "Steal"); someone else's locker is headed NOT YOURS with STEAL buttons; what you take is
   marked STOLEN in red in your pack until it's sold, used or dropped. **Traders** don't stock what their own talk asks
   you to bring them, nor any quest item (Bo sold the duct tape and fuel can his quest wants). **Voices:** the
   Highriser crews greeted you with "undefined" (a story function reaching for a variable it can't carry): fixed, and
   every opening and reply is now recorded but the dog's, the machines' and the house prices. **The Spire:** the four
   blocks on its square's corners are market rows: twelve new shops (clothes, noodles, chems, a pawnshop, water,
   hardware, radios, a butcher, explosives, a quiet bar, ammunition, provisions), each with its keeper, stock, talk
   and voice, a tenement behind each row, lamps and lights over the streets, six more people about, new chatter.
   **Hats:** the hair under a cap or a wide hat is pressed inside its crown. `--havoctest`, `--voicecheck`,
   `--wrapwide`, `--b37test`.
36. **godot-38:** *Status: shipped as patches (to builds 37, 36 and 35).* **The country has its own air, the
   animals are animals, and the Spire goes up.** **From the photos:** the "blocky tumbleweeds" were the dust a shot
   kicks up, and the "mob like html" a shot animal's blood: on the phone, soft sprites blended by alpha came out as
   hard discs and solid squares (the old dust cards did the same). Non-additive smoke, dust, blood and weather
   sprites are dithered on phones now (alpha hash), the dust plume is finer and the blood is round drops. Shots into
   the reservoir or a pool splash (a column of spray, droplets, a ring spreading). **Grips:** straight-stocked guns
   (the Marksman, the lever rifle, the scatter gun, the Homestead) are held with the hand turned along the wrist of
   the stock (grip_fix "tilt"). **Look:** the air of each place, blended as you cross into it: the desert's glare,
   the Ashwood's green mist in its hollows, Old Meridian's smog, the reservoir's damp blue, the Glass Bowl's green,
   the passes' thin clear light (fog, ground mist, sun, shade, saturation, contrast). The forest floor is litter and
   moss under the pines; pebbles on open flat ground. Trees: four pine shapes and three dead ones, needles in clumps
   with a bump, bark ridged, swaying harder in gusts that roll across the forest, every trunk set at the lowest
   ground round its foot. **Creatures:** the scuttler a beetle (carapace, mandibles, six legs in a tripod gait), the
   rad scorpion (claws, a curled segmented tail with a glowing sting), the dust stalker a spined predator, the
   vulture with layered feathered wings, and new: the ash viper (slithers, bites; meat and skin) and crow flocks
   wheeling by day. More loose things on tables and on the ground by wrecks and walls. **The crash site:** the
   furrow's earth was black (the ground's normal map with no tangents, and a multiplying overlay); clods, torn turf
   and hull shards strewn along it; the dead set on the ground clear of the wreck. **The Ashborn:** the palisade
   follows the ground, a tipi no longer blocks the longhouse door, tipis are hollow with an open flap, a hearth, furs
   and a family's bundle with its story (seven lore pieces); the longhouse roof on rafters with an overhang and a
   smoke hole. **The Spire:** floors four and five gutted into one hall with shacks built in it: the Spire Loft (a
   home, held by the Climbers' Guild), the Guild's hall (Wren Halloway, "Off the Ledge"), the Pixel Pit arcade
   (Neon Rourke; a game for two chits); stairs from the lobby and on to a roof garden. Gearhead Garage (Gilly
   Sprockets) to the east, the Tin Chapel and its kitchen (Sister Agnes, "Bread and Bullets") to the west. All voiced.
   `--hashfx`, `--rtilt`, `--atpoint`, `--b38test`.
37. **godot-39:** *Status: shipped as patches (to builds 38, 37 and 36).* **Props that make sense, the Spire's tenth
   floor, the Overseer's secret, and two places under the ground.** **Settlements:** a pass over every settlement's
   loose things (`Frontier._sense`): nothing in a doorway, half in a wall, on the road through town, standing in
   another loose thing, and no fire indoors in a shack; each offender moved to the nearest ground where it makes
   sense (a fire's seats and a table's chairs go with it), 19 moved (the Spire square's fire off the street, its
   tables, the tenement crates out of their walls, the Glass camp's fire and tithe chest off the road, a Lantern
   Row chair out of a door). A tour of all 46 places from the air and the ground (`--tour=DIR`) for the look.
   **The old map's surfaces:** its concrete, roofing, deck and asphalt textures lose their mottling far off (it
   read as camouflage on every roof, deck and runway from above), grime and dust lie in broad drifts on what faces
   the sky, and the boulders are weathered grey-brown stone, not bone-white. **The Spire:** floors ten and eleven
   are a second hall (a tower can have several open runs now): the Updraft (Moss Calloway's bar), the Stacks
   (Prudence Vail's library, a new "library" fit-out), the guards' bunks (Sergeant Orla Brandt), a radio shack;
   both halls dressed between the shacks (tables, benches, crates, a barrel, a board); stairs lobby, fourth, tenth,
   roof. **Main quest act four:** Sealed Orders (Ruth finds the recycler was shut by override, under Adair's code,
   from outside; Relay Station K's message drum), Haven Seven (the Haven Authority's control vault in the hills
   south-west of Tin Row: its door in the slope, guards, an entrance hall, an atrium, the control room with every
   Haven on its screens, the Proctor at her desk; cut the long-line), What the Overseer Knew (Adair comes out to
   the camp; tell everyone or keep it). **Under the ground:** Silo 9's shaft (the bird on its stand, catwalks, red
   lamps, the launch crew's room and their log) and Haven 7's halls, both set deep under their sites with their
   own colliders; the never-fall-through-the-world catch knows them, and below ground the sun, sky and haze go.
   All voiced. `--tour`, `--roadaudit`, `--senselog`, `--b39test`.
38. **godot-40:** *Status: shipped as patches (to builds 39, 38 and 37).* **Up the Spire on your own feet, animals that
   move like animals, two more towns.** **From the photos:** the "plank" across the Spire square was the steps and
   posts of the halls upstairs, run down forty metres to the street (anything standing on a floor now stands on that
   floor); the Spire's floors had no stairs you could climb (a prompt in a lobby corner): a steel fire escape now
   goes up its side, a landing every storey, two lanes for headroom, a rail with a collider, doors in at the fourth
   and tenth floors, and the roof at the top. Gearhead Garage's truck is parked in the lane between its columns. The
   kit's concrete floors and ceilings were camouflage: broad gentle mottling now, slab joints, faint stains, dust in
   drifts. The crash pod lies along the slope under it (tipped and rolled to the ground at its ends and sides), its
   lid likewise, its scorch laid in patches on the ground. **Mobs:** the hounds, the dust stalkers and the wild ox
   are Quaternius's animated animals (Ultimate Animated Animals, CC0: chars/fauna/), smooth-shaded, with a skin of
   our own (fur laid along the body, dark back, pale belly, mange, scars, dirt up the legs, blood at a hound's mouth,
   glowing sores on stalkers), each a little different, and their own idle, walk, gallop, bite, flinch and death
   (Fauna). **Stutter:** the procedural beasts are built once per variant and copied; the first impact, splash,
   blood and muzzle flash are made once at load, out of sight and hearing. **Towns:** Scrapjaw (junkers walled in
   with wrecks, the Boss's Yard, Teeth & Tailpipes, the Oil Can, Patch-Up, the Smelter; quest The Rust Choir; the
   Teal House for sale) and Greenreach (three glasshouses, the Root Hall, Seed Exchange, the Herbalist; quest Blight
   in the Roots; the Pump House for sale), with their people, vendors and chatter, all voiced. `--cam`, `--camrel`,
   `--bigprops`, `--b40test`.
39. **godot-41:** *Status: shipped as patches (to builds 40, 39 and 38).* **Haven 12 and the photos.** **The vault:** the
   post in the middle of every doorway is cut out; a pipe hung at head height in the reclamation hall (nothing to stop
   you walking into it) and a bare slab by the engineer's door are gone; the locker stood against the HAVEN FOR TOMORROW
   poster is gone, and the poster (and the camp's billboard) now says the whole of TOMORROW; the cracks between wall
   pieces are the walls' colour, not black; ceilings sit clear of their overlays; indoors the camera's depth range is
   short (no flicker). Things to steal sit on counters and shelves, never on the floor. **Outside:** the camp's tarp
   and garden are off the road, the tarp is canvas (not camouflage), the gnome lives in Greenreach, and the recycler's
   service panel is a real cabinet on a pad with its pipes and a blinking lamp. **Difficulty** (Easy, Normal, Hard,
   Survival, in Options and Settings): the worse kinds come out as you level (a stalker comes as a hound before level 5,
   a marauder as a raider before 4...), the wild is thinner near the vault while you're new, only a few come at you at
   once (the rest circle at fifteen metres), and they toughen a little every level. **Bodies:** the wear, dust, stains
   and vest painted on clothes are fixed to the cloth at rest (they swam as people moved; a body lying down turned to
   dust from head to foot, white), and the camouflage-like patches are gentle now. **Blood:** a spray, a back-spray and
   a mist on every hit, a pool spreading under the dead, splats on the ground. **Fire and smoke:** our own soft shader
   (no dithered white dots in the night sky), flame tongues, fewer particles. **Sound:** a punch is a swoosh and a
   thud, not a knife. **Voices:** a line is found whatever you're called (the sheriff's reactor line was lost when your
   name turned up inside "Halloran"); panels, logs and consoles are read, not spoken. **Markers:** a stage that names a
   whole place points at the thing there it wants; the compass draws a line through the exact bearing, an arrow at the
   edge when it's behind you, and whether it's above or below. **Animals:** the snake is one skinned body on sixteen
   bones that slithers, rears and flicks its tongue; the tusker is the animated bull, gone feral. **Glow fungus** is a
   clump of glowing caps, and the old map's green capsules where it grows are cut out. **Collectibles:** fifteen tin
   soldiers, one in or near every town (the whole regiment: caps and a point of Aim). `--probe`, `--near`, `--hide`,
   `--difficulty`, `--b41test`.
40. **godot-42:** *Status: shipped as patches (to builds 41, 40 and 39).* **Lighting:** wrap lighting on the land
   (no hard light/dark seam at dusk), softer sun shadows; green meadow ground that blends (no wavy stone lines at
   Greenreach). **Bad Water** rewritten as an eleven-stage investigation (Abel, Sickwater Hollow, the rolled tanker
   and its manifest two ways (two map markers), Rook and Tam's salvage camp, Pump House Three and its Warden, the
   recorder and the valve, back to Voss and Halloran); the Meridian brute no longer skips the search for the
   regulator. **Several quest markers** on the minimap, compass and map when a stage can be done more than one way.
   **Death** offers the last save. **Vultures** keep above roofs and won't stoop on you under cover. **Fixes:** the
   silo's marker clear of the missile pedestal, the shaft floor dressed; the Ashborn longhouse roof and see-through
   tipis; Scrapjaw's water tower braces; the player home's armour stand and grow lamp; glasshouse plants as leafy
   clumps, no grass through floors. **Hangar 2** rebuilt: a twin-prop high-wing plane on its gear, the partition
   gone, tin walls, trusses, a sliding hangar door, poured floor. **Hollow Creek** (from the player's own photos):
   a leaf-litter creek with still pools east of Greenreach and a stone fire ring with white folding chairs.
   **Performance:** character LODs restored (cached), per-part draw distances for Frontier buildings, small props
   unshadowed, upper floors hidden from afar, a lighter cells area. Other main quests are not yet lengthened.
41. **godot-43:** *Status: shipped as patches (to builds 42, 41 and 40).* **Fixes:** loading your last save after
   dying (or any load) no longer greets you with "Dustwell. Find Sheriff Voss" wherever you are. **Lists:** one
   finger-drag scroller for every list in the game (Pip-Boy inventory and tabs, containers, trade, dialogue choices,
   settings, terminals): the list follows the finger from anywhere on it, buttons included, flings on release, and
   a drag never fires the button it started on. **The Signal** rewritten as an eight-stage main quest: Wick's
   stolen trace spool (the Toll King's copper pile, or a blank from the Collapsed Depot, two markers), the
   overpass terminal, its cut handset line strung on old poles to a lineman's hut and a dead Lamplighter scout,
   the Lamplighters' sentry Odell (her badge, a good word or lamp oil), and only then Ro. **Performance:** the
   valley's built places stream (what's within 480 m is built at load, the rest as you come near, and places
   720 m behind you are taken down), cutting Frontier's load from ~1.5 s to ~0.1-0.4 s on desktop; physics slivers
   no longer spam errors. Still to do: Keys, Meridian and the later main quests lengthened toward 30 minutes.
42. **godot-44:** *Status: shipped as patches (to builds 43, 42 and 41).* **The Spire:** an elevator (a door on
   each level: lobby, 4th, 10th, roof; pick a floor, a short dark ride with a floor card); the fire escape and the
   dead-end stair flights taken out; the invisible walls fixed (rooms built on the upper floors had solids running
   from the bottom of the world up through every floor and the lobby, and the navmesh was baked round them too).
   **Floating buildings:** glasshouses and pump houses on slopes stand on timber scaffolding (posts, footings, sill
   beams, cross-braces). **Gardens:** raised beds built level from the low corner (no ground through the soil), and
   every bed (and the glasshouses' beds) can be harvested for vegetables and sown again with Seed Twists, the crop
   growing back over most of a day; the Seed Exchange sells seed. **Keys to Meridian** rewritten as five stages:
   the card (Ro or Halloran, two markers), the core door refuses it, the gatehouse shift log, Supervisor Hale's
   house in the new Meridian Staff Housing, and the code written onto the card by Wick or Ro (two markers).
43. **godot-45:** *Status: shipped as patches (to builds 44, 43 and 42).* **Chits:** the valley's money is chits
   everywhere now (the HUD, the Pip-Boy, prices, rewards, homes, and the few lines of dialogue that said caps; bottle
   caps as things are still bottle caps). **Haven 12's front door** rebuilt the Authority's way, Haven 7's sister:
   a concrete headwall with retaining wings set into an earth berm raised over the shelter, the round opening in a
   hazard-striped ring, the ribbed tunnel and the inner door, the cog door with its painted 12 rolled aside on its
   rail, an apron with floodlights, ventilation stacks on the berm; the old flat box and its solids gone; inside is
   still its own loaded place. **Greenreach:** painted signs and no neon (the Root Hall is a kitchen and meeting
   house with long tables, as Juniper says, not a bar), a west pump at the Pump House she sells, a weeded yard.
   **Meridian Core** seven stages: door, brute, regulator, then the dry coolant loop (two auxiliary pumps in sheds
   at the yard's corners, two markers) and Abbott's shift log before the choice.
44. **godot-46:** *Status: shipped as patches (to builds 45, 44 and 43).* **After the core:** the choice at the
   terminal now starts the last stretch instead of ending the story in one conversation. Either way Kess's crew
   ambushes the road south of Meridian. **Light the Valley** (repair, six stages): Voss says the lights haven't
   come on; Wick says Meridian Substation 4's transformer burnt out; a coil from Kess's Gantry Yard stores or the
   Kestrel Airfield spares (two markers); fit it and throw the breakers at the new substation (Kess's
   wire-strippers there first; its pole line runs on to Dustwell); back to Voss for the lights. **The Regulator Road**
   (scram, three stages): the ambush, Kess's tracker the Bloodhound and his dogs (Haven's door won't take the
   regulator while he's on you), then the door, Voss or Kess (three markers). Fixed on the way: Voss's ending
   conversations were keyed to Meridian Core's old last stage and could no longer be reached after build 45's
   longer quest, and Ruth's line about the regulator coming home ignored the "sealed" ending.
45. **godot-47:** *Status: shipped as patches (to builds 46, 45 and 44).* **Fixes:** the Spire's elevator now offers
   itself at every door (three of its four doors had ids ending in digits, which hid their prompt); the silo's
   invisible barriers at the bottom of the shaft gone, the stencilled plate on the missile you're sent to find, the
   crew hatch on the silo cap drawn; Hale's house roof opened round the tree that grows through it, and the old
   map's leftovers (dead trees, posts) cut out of every new house and hall; the Greenreach glasshouses' floors clear
   the sand (every building's floor now clears the ground under its whole footprint, with a step at the door), the
   Root Hall's table and workbench moved off its porch, the tarp shelter's sheet sloping the right way onto its
   poles. **Quest spots:** the safe, the clipboard, Abbott's desk, the spares crates and field phone, and eight older
   quests' spots that were only a glint now have the thing itself there; every quest item you pick up (and the logs
   you read) go into the Pip-Boy's notes under Found, with what you read when you found it; pop-ups stay up longer
   the longer they are. **Look:** less flat light and haze, more colour and contrast, cooler shade under a warmer sun
   and an outdoor grade; the forest's ripple gone (the bark and needle patterns were sliding over the swaying trees);
   the Bad Water tanker rebuilt as a jackknifed rig with a seeping, glowing spill; wall tents with A-poles and guy
   lines at the Glass camp and elsewhere, smoke flaps and paint on the Ashborn tipis. **What the Roots Keep:** a new
   quest in the Ashwood south-west of Greenreach: the Hollowmouth, a dead oak with a face, voiced slow and deep, in
   a clearing with its own murk; four stages and two endings.
46. **godot-48:** *Status: shipped as a new APK (no in-game update reaches it from build 47 or before).* **Godot 4.8:**
   the game moved from Godot 4.5.1 to 4.8 (the CI builds with 4.8-stable). Every scene, model and texture reimported;
   one script fix for AnimationPlayer's animation names now being StringNames; all 42 test suites pass on 4.8.
   **Updates across engines:** a pack only mounts on the engine that made it, so the update packs are now named
   for their engine ("e4.8-base-N.pck", "e4.8-patch-bN.pck"); the APKs before 48 look only for the bare names and
   never take one, and from now on a build on a newer engine is offered on the title screen as an APK to install.
   **Using the new engine:** texture mip streaming on (distant textures keep only the detail they need, less video
   memory on the phone); the hair textures keep their alpha-test coverage in their smaller mips (no thinning hair at
   a distance); the line-of-sight and footstep rays enemies, guards, companions and the player cast many times a
   second use 4.8's allocation-free ray query; Jolt physics as before, now 5.6. **Found on the way:** build 47's cut
   of old-map clutter out of new buildings tested every triangle of a chunk against every building in the valley,
   costing 50-80 ms whenever a chunk came in: each mesh is now tested only against the buildings it reaches (the
   chunk build back to under 10 ms; on the test run the slowest frame 163 ms on 4.5 to 106 ms, 95th percentile
   33 to 28 ms).
47. **godot-49:** *Status: shipped as a patch (to build 48).* **The drone:** a sound looped for the weather (the
   radiation hum, wind, rain, the radio's static) used to switch looping on in the one shared recording, so every
   one-off play of it afterwards never stopped: the eclipse's and the blood moon's hum, played low for the whole world,
   droned on like an idling engine, and a save made during one started it again on every load. Loops now play their
   own copy; one-offs always stop. **The Hollowmouth, alive:** its eyes are embers that follow you round the clearing,
   breathe, flare when it speaks, under bark lids that narrow as you come close and blink; its jaw drops with its
   voice and breathes between words, a red glow down its throat; your view is drawn to its face while it talks; ash
   motes in the air, leaves falling, sap dripping from its mouth, mist turning over the roots, candles guttering at its
   foot, crows on its limbs watching you, a groan now and then. New furrowed bark, burls, bracket fungus, moss, hanging
   strands, forty-one notches cut beside the face, a doll nailed to it. The noose is gone once you cut it; the grave
   lies open, bones and all, once you dig it. **What the Roots Keep, longer:** six stages: the locket's name sends you
   west to Marsh Hollow's ruined assize hall and its Assize Book, which ends in three new names written in sap
   (Greenreach's children); Sister Juniper gives you her lamp oil; and a third ending, burning it (a black, smoking husk
   with its mouth open in the scream), beside naming and feeding it. Juniper pays you, or doesn't, by how it ended.
48. **godot-50:** *Status: shipped as a patch (to builds 49 and 48).* **The Spire's seventh floor:** the lift has
   always skipped it. Meridian Atomics' valley office, sealed since before the Duchess: reception under the company's
   sign, a floor of cubicles with dead terminals, filing cabinets pulled over, the dropped ceiling half down, a
   glass-walled conference room that scuttlers have made a nest of (resin walls, glowing egg sacs, bones), the records
   vault with its door hanging open, the breaker closet. It's dark until you throw the breaker: a red emergency lamp
   pulses over the lift; then the ceiling tubes stutter on one by one (two never settle), the screens wake, the hum
   comes up (`seventh.gd`). **The Seventh Floor** (Wren Halloway, Climbers' Guild): Old Pell's service key from the
   workshop on ten, the taped-over button, the dark, the breaker, the thing the scuttlers were feeding (it wakes with
   the lights), Meridian's water survey (Drain B's plume reaching Greenreach's aquifer "approx. 90 yrs", which is
   now), the two lost climbers' tags, a terminal of the company's last messages. **Fixes:** story spawns can stand up
   on a building's floor; you're no longer offered a talk with someone on the floor above or below; townsfolk no
   longer panic at something on another floor of their building.
49. **godot-51:** **Godot 4.8 fallout found and fixed:** the characters' skinned meshes came in from 4.8's importer
   with no skeleton bound, so every body drew in its bind pose (the first-person arms stuck out to the sides instead
   of on the gun: "hand placement on all weapons"); any skinned mesh entering the tree without a skeleton is now bound
   to the one it hangs under. The bodies' baked rest meshes are cached per engine version (4.5's no longer fit 4.8's
   imports), the IK's shoulder no longer creeps frame on frame, and `data/settle.json` names vertices by position, not
   number (4.8's re-import reordered them: Dustwell's fallen roof slab floated again over the brick ruin and the shed
   down the road had its roof sunk instead). **Lights:** at most eight lit at once, nearest first, held in place
   (`light_budget.gd`): no more flicker where a big mesh had more lamps than the phone draws (the vault, the Spire),
   and fewer lights to shade. **The vault:** no glow (it blew a bad pixel into black squares), no weather particles
   indoors, a NaN guard in the weathering shader. **The Spire:** the lift's own centred brass panel, unvoiced, its
   seventh button taped over until you've the key. **Dustwell:** the brick ruin is the Calloway house again, two
   storeys, a real stair, a porch with rails, furniture, a pantry crate and a footlocker, a loose floorboard, and its
   papers (how Dustwell got its name, and why the house "fell in"). **Haven 12:** the recycler service station rebuilt
   against the headwall; round the door the wild is a few scuttlers. **Haven 7:** a solid headwall in the hill, a real
   tunnel mouth, and the crack in the rolled-back cog door to squeeze through, with a passage between. **The
   Hollowmouth:** its jaw shapes the words when no voice can be heard, the face turns to follow you, the trunk breathes,
   forty-one eyes open in its bark, the roots whisper; the quest goes on through Judge Cotter's house and journal,
   the cellar of jars, a forty-second jar with your name on it, and the hanged walking home, and the tree tells you
   whose voice is under the others. **Guns:** carried back to the chest when you're up against a wall. **Performance:**
   the light budget, people past 20 m animated a third as often.
50. **godot-52:** **The Visitor:** hit it and it stays itself (it used to turn into a bearded townsman: the provoked
   enemy now builds the alien body for it), and it fights like what it is: it folds through the air round you, shoves
   you from inside your head, splits into echoes at two thirds and a third, and calls the sky down when it's losing
   (`visitor_powers.gd`); beaten to its knees, it begs, and you can still lower the gun. More ways to save it (scrap
   and tape and a stim, a Fungal Stim, Orrin's field kit, water, or just sitting with it), and a drawing it gives
   you, carried in your pack and read from there. Killed, its Thought-Stone calls its family: "The Ones Who Come
   Looking", four Seekers at Starfall after dark, the eldest with its child's powers, and a suit left for you.
   **Vox and notes** (`vox.gd`): voiced recordings and papers lying about the valley, picked up into the Pip's new
   VOX page and its NOTES, some starting quests (the Halcyon courier, Lefty's Stash), from the dead and the living:
   Ruth, Orrin, Ada Calloway, Captain Abara, Tamsin Rook, Haven 7's overseer, Arden and the Authority. **The Halcyon
   Institute** (north of Holloway): a ruin above, a laboratory thirty metres below (`halcyon.gd`): a generator to
   start, a ward of twelve sleep pods, a lab of glassware, a brain in a tank who talks, and Pod 13. **Meridian, 1923**
   (`dream.gd`, `data/dream`, a map of its own, no fast travel): Adelaide Voss's oldest memory, a June Saturday at
   twelve minutes to twelve: Union Station and its train, the clock tower, the Exchange in steel, Market Street's
   shops, the Blue Heron behind the barber's, the wharf and the Constance, trams and motorcars and forty-four people.
   "The Man at the Piano" (find Nils Arden, give him back his daughter, his song and his name), the 11:52 home, and
   then the clocks stop, the city turns to look at you, and the faceless Wardens come; out by the girl at the top of
   the tower with her music box, or through the seam in the sky over the steel. Side stories: "Extra! Extra!", "Gin
   for the Heron", "The Ironworker", "Twelve Minutes to Twelve". Then Adelaide's fate. **Guns:** the clip audit's
   refine pass merged where it helped: 27 guns with fewer finger contacts (the homestead 290 to 17, the lever rifle
   142 to 29, the service rifle 145 to 30, the scatter gun 58 to 2).
51. **godot-53:** the bug photos. **Vehicles:** the box truck by the Grange (and six more cars and vans of the old
   map) laid on the slope under them, tilted to it, not standing level with wheels in the air (`settle.json` "^"
   entries, `Chunks._seat_on_ground`). **The Calloway house:** the old ruin's front wall, which ran a hand inside the
   new one, stood half across the front door (its collision gone now, and its faces cut out to the outside wall); the
   old map's street lamp through the porch roof gone; the door swings in, not out over the porch; the porch rafters
   under the tin; the porch chairs face the street and the desk chair the desk. **Haven 12:** the cog door rolls:
   open as you come out, shut behind you once you've walked clear (amber beacons turning while it moves), open again
   when you go in; a drive housing, a sunk rail, chevrons; the old lamp post off the apron. **The vault's lights:**
   a light coming into the eight or leaving it fades over half a second instead of snapping (the "flicker"), and no
   material anywhere is smoother than roughness 0.22 (a phone's half-float highlight overflowed to the black squares).
   **Chests and benches:** the Spire's workbenches up on their floors were counted at the ground's height and never
   offered; old chests stood in rooms are containers; an emptied container says so ("Pantry Crate (empty)"). **The
   long dead** are bodies now (`corpse.gd`), not boxes: dried, faded, lying where they fell, each one searchable
   ("Remains"), in Silo 9, Haven 7 and Halcyon. **Haven 7's entrance** set into its hill: wing walls, the earth
   heaped over, an apron with floodlights, the 7 over the mouth, a smoother tunnel, no daylight round the crack.
   **The Meridian staff house:** the old map's tree inside it cut out (a building's footprint now cuts trunks whose
   feet go into the ground), and the dead tree's hole in the roof sawn square and framed with a tin skirt. **Spire
   ten:** the scrap heap is walked over, not a knee-high wall. **The Rolled Tanker's leak:** a dark, oily, wet
   liquid with a sick green in it and a ragged edge, soaked into darkened dirt, not lit green discs.
52. **godot-54:** a short build. **Dev menu:** a HALCYON page — every step of The Long Night and The Man at the
   Piano on a button (the Vox, the stairhead, the lobby, power on, the brain, Arden's pod, Pod 13, into the dream; the
   station, the plaza, Sal's word, the Heron, Nick's three things, the train, stop the clocks, the music box, the
   tower, the Exchange, both wakings; Arden awake, Adelaide's decision, reset). **The brain:** a real cortex surface
   (rh.vtk from github.com/lorifranke/shader, MIT, Loraine Franke), decimated to 9k faces a side, the left hemisphere
   its mirror, smooth normals, 1.7x in the tank; credited in CREDITS.md. **Doors, not markers:** PassDoor — a framed
   door (steel, wood or green) that cracks open with a creak before the loading card and swings shut behind you on
   the far side; the Halcyon kiosk, the lobby stair, the clock tower's foot and gallery, and Sal's back door to the
   Heron (Sal's back shelves cut either side of it). No glint or ring in front of a door. b54test.
53. **godot-55:** the carried-over list. **Doors on every way in:** the twenty-one buildings you can enter had a dark
   hole in the front wall and a plank slab inside; each has a real door on both sides now (`cell_doors.gd`, places in
   `data/cells.json`, the old slabs cut out drawn and solid) that cracks open before the card and swings to behind you;
   every PassDoor now cracks away from you into a short dark recess (the Heron's has none: the room's real). **The
   Spire's other floors** (`spire_floors.gd`): two, the Wash (the copper, six tubs, washing on lines, the mangle);
   three, the Flop (bunks by the night, curtains, lockers, the night clerk's cage); eight, the Grow (racks of trays
   under violet tubes, mushrooms in the dark, barrels); twelve, the Cistern (two great tanks, the pump, pipes overhead,
   the pump-man's chalkboard): a lift stop, a paper and a chest on each, the lift's panel nine stops (no ninth: one
   storey between seven and ten; no thirteenth). **Boars** are animated: Quaternius's farm pig (CC0) made wild, coat,
   tusks and a bristle crest on its head bone, its walk quickened for a charge and its jump for a lunge (the scuttler
   stays as it was: no openly licensed animated bug to be had). **The country roads** are roads (`roads.gd`,
   `roads.gdshader`, `data/roads.json`): a crowned asphalt surface along each of the twelve, gravel shoulders with
   ragged edges, a dashed yellow line, worn white edge lines, cracks, patches and potholes. **The WebView build
   retired:** `app/` and its workflow gone, its last state tagged `webview-final`. `--incell`, `--camup`, `--b55test`.
54. **godot-56:** **The ground's own shape** (`tools/terrain/shape.py`, from `--placedump`): ninety-nine dry washes
   (10.5 km) cut down the slopes where the rain would run, a flat sandy bed between soft banks, deeper and wider
   downstream and fanning out at the foot; the steep ground (the region walls, the passes, the hills) laid in tilted
   beds of rock, a tread and a riser, so the walls stand in ledges; rills down the steepest faces. Nothing within
   20 to 30 m of anything built or placed changes, the roads and the lake included, and the original square only
   on its steep walls. The Pip map rebaked. Carried over: the old map's towns' props looked over,
   the scuttler as an animated model if one turns up, a stutter profile on the phone itself, Halcyon, the dream city
   and the new Spire floors looked over on the phone.
55. **godot-57 (branch `meridian-1923`, for review):** **Meridian, 1923, lived in** (`dream_life.gd`). Real trees:
   Quaternius's park trees (CC0), made over into vertex-coloured meshes the Ashwood's sway shader moves, four to a
   lawn in the plaza with hedges, flower beds and benches, and down the avenues in iron grates, 126 in all, trunks
   solid. **A keeper at the door of every shop** near you (pooled, moved out of sight), their wares out under the
   window or a sandwich board on the pavement, who trades (twenty shops' stock, `story57.mjs`) and calls out when you
   pass; Market Street's own keepers trade too. **Carts and newsies:** peanuts, flowers, hot dogs, fruit on the
   wharf, a shoeshine in the station hall, a newsie at every newsstand shouting the Herald. **The crowds:** people
   walking round every block, the plaza's paths, the station hall, the platform and the wharf, some arm in arm,
   pooled so the streets round you are always busy; people waiting at the tram stops and on the platform with their
   luggage, talking in the plaza, sitting on the benches; a hubbub that grows with them. **Traffic:** motorcars round
   the middle blocks and horse-drawn wagons (Quaternius's farm horse, CC0) round the outer ones, waiting for you and
   for the trams; hooves, horns, the tram bell. **The Harbor Line:** an American 4-4-0, its cowcatcher, diamond stack
   and headlamp at the east end facing the way it goes, tender and four coaches behind; its air pump, cylinder steam
   and whistle. Two trams, one each side of the plaza (not through it). **1923's things:** about fifty-five new items
   with their own models (silver dollars, pocket watches, the Herald, sarsaparilla, a suit and a cane...), and their
   own loot: 29 containers (wharf crates, sea chests, steamer trunks, the ticket drawer, the lost property cupboard,
   the Market's tills and Gold's safe, the Heron's liquor cabinet, newsies' cash tins, litter bins) and ten things
   lying about. **WMRD:** the Pip-Boy finds a 1923 station in the dream (and only that), "The Entertainer" and the
   waltzes with an announcer. Fixes: lamps out of the crossings, the newsstands back from the walkers' path (Tommy's
   papers with them), parked cars out of the traffic. `--b57test`. When the clocks stop, everything stops and looks
   at you.
    **Ian's bugs, fixed on the same branch:** the platform's three doorways into Union Station had lintels starting at
    1.5 m, so waking on the platform shut you in (now 3.4 m; `--b57test` walks the player's own capsule out through
    each doorway and back in). The platform canopy now meets the station wall, so its shadow no longer draws a
    saw-toothed line across the wall. The bill posters (Vote Kellerman and the rest) were bare boards standing on the
    plaza's walk with their words running off the edges: now pasted on two green advertising pillars at the plaza's
    corners, each sized to fit. The newsstands' roofs stand on posts instead of floating. The Pip's MAP page in 1923
    drew its lines on top of each other (and so did Haven 12's): now one under another, with a newsstand street plan of
    the city and a dot for you. Fog a little thinner (0.0042). The crowd trimmed for phones: nobody drawn past 62 m,
    the standing-still people looked after every other frame. Carry weight doesn't slow you, and the 1923 goods weigh
    ounces; a big pack weight comes from what you carry in.
56. **godot-61 (branch `dustwell-works`, for review):** **Dustwell Works** (`works.gd`), the last of the "new
   mechanics after parity": settlement building at Dustwell. Open ground on the west side of town, past Corran's
   House (plot centre -165, 88, 24 m round), with a claim notice on a board. Stake the claim for 250 chits if
   Dustwell sees you as neutral or better, and the board is the Works ledger. **Building:** fourteen pieces, each
   for chits and scrap you carry (scrap metal, duct tape, gears, copper wire): a bedroll tent (1 bed), a settler
   shack (3), a garden bed (feeds 2), a hand pump (water for 3), a rain tank (2), a fire pit, a table, a washing
   line, a lamp post and a string of lights (comfort, lit at dusk), a market stall (trade), sandbags and a scrap
   fence (defence) and a watchtower (defence, a guard posts by it). Pick one on the ledger and its outline stands in
   front of you, green where it fits and red where it doesn't (off the plot, too steep, in the way), with the reason
   on screen: walk it to the spot, FIRE places, RLD turns, NADE stops (click or F, R, X on a keyboard). Each piece
   is Frontier's own model with its own colliders, walked round and baked round by the navigation; WHAT'S BUILT
   takes one down for half back. **People:** a settler a day while there's a bed, food and water for one more, up to
   twelve, each with a name, a look, a job and something to say (and how the Works is doing). Every third stands
   guard, armed, counted with the town's deputies when raiders come; the others keep a stall, farm or haul scrap.
   **The crate:** food and water past what the Works needs, herbs, scrap and parts, and the stalls' takings, a day at
   a time, a week at most; TOWN shows the people, beds, food, water, comfort, stalls and defence, and what's keeping
   newcomers away. Dustwell's standing rises at three, six and nine settlers; Meridian Free Radio notices the claim
   and, at six, the town. Kept in `Game.works` with the save. `--b61test` (claim, a town's worth of pieces, six days,
   settlers standing armed, walls solid, the building mode, the ledger, a save's round trip), `--worksdemo` (a town
   built for screenshots; with `--worksplace=shack` or `--worksledger=town`).
   Carried over: the old map's towns' props looked over, the scuttler as an animated model if one turns up, a
   stutter profile on the phone itself, Halcyon, the dream city and the new Spire floors looked over on the phone.
57. **godot-63 (branch `base-fixes-62`):** Ian's base-game list from his phone. **The vault's black
   boxes:** the shell shaders in `vault.gd` (walls, cuts, ceiling, floor) and the interiors' paper shader in `main.gd`
   get the mountains' fix: no specular highlight, smoothstep edges kept apart, and the wall pattern worked from
   coordinates near the vault (an `org` uniform) instead of the far-off world numbers. They didn't show on the
   desktop GL or Vulkan software renderers here, so this is the same cure as the mountains, to be looked at on the
   phone. **The Calloway house (Dustwell's two-storey house):** the upstairs floor's joists ran straight across the
   stairwell and hung over the stair like loose boards; now they stop at a trimmer beside the hole and a header at its
   end. **Things you read:** letters, notes, ledgers and the like open on a reading card (title, the words, and a
   foot line for "Added to your notes" and the rest) and still go into your notes; a card can carry its own buttons.
   The yellow rings show only on what your followed quest wants (within 4 m of its marker), not on everything you can
   pick up or read. **The Well Knows Us** (`calloway.gd`, `story63.mjs`): a tin picture frame on the Calloway
   nightstand, three girls on a porch rail. Read Ada's letters or pick up the photograph and the quest starts: take
   the photograph, call down Dustwell's well, then show Old Tamsin. Give it to her for her late husband's whistle and
   good karma, or keep it. **Guns:** grips re-fitted (`--clipaudit --refine`) and kept only where a fresh measurement
   came out better: Brannock Longhorn, Longhorn, Magnum, Rocket Tube and Thresher. The refine pass made the long guns
   worse when measured fresh, so their old fits stay; 52 of 54 guns still have a finger or heel a centimetre or two in.
   Also: `_rough_now` no longer errors on a node freed before its deferred call. `--b62test` (the stairwell open down
   to the stair, the frame, the letters' card and note, taking the photograph, the rings, the well, Tamsin),
   `--whatat=x,y,z,r`.
58. **godot-65 (branch `base-fixes-65`):** the base game again. **Guns:** found why build 63's grip refine
   made the long guns worse when measured fresh: its writer kept the gun hand's finger curls only when there were
   exactly five of them (the thumb's swing makes seven, so they were dropped) and dropped the hand's `tilt`, so the
   saved fit put the hand back on the animation's grip, deep in the gun. The writer now keeps every key the entry
   had. `--refine --keepgrip` searches only small moves (4 to 12 mm) from where build 36 wrapped each hand round its
   grip, instead of starting over and letting go of it. All 54 guns were re-fitted and 42 kept, each one better in a
   fresh `--clipaudit=-`: hand points inside the gun 2943 to 1672, guns fully clean 2 to 9 (Bullpup, Grease Gun,
   Hunting Rifle, Longshot, Service Pistol, Service Rifle and Steppe Rifle now clean; Long Silence 125 to 3, Gantry
   Bullpup 177 to 4, Laser Rifle 90 to 7, Capacitor Rifle 58 to 3). Still clipping most: the Gamma Blunderbuss,
   Static Pistol, Photon SMG and Microwave (130 to 203 points, a few centimetres of finger in their wide bodies).
   **The Regulator Road, longer** (`story65.mjs`, `regroad.gd`), the first of "the later main quests lengthened":
   five stages instead of three. After the Bloodhound, search his camp in the scrub west of the road (a cold fire
   ring, his bedroll and saddlebag, the dogs' stake and chain): his tally book, on a reading card and into notes,
   says he didn't track you at all; Kess's runners chalk her yard's mark (a cog struck through, and an arrow) on the
   waymarkers along a mark's road. Then scrub the chalk off three waymarker posts on the roads below Meridian (the
   posts stay, the chalk goes) before taking the regulator home, to Voss or to Kess. The haven door turns you away
   until the chalk is gone; Voss's scram talk waits for the last stage; 450 XP (was 300). **Fix:** Halcyon's
   dialogue (story52) called `G.checkQuests()`, which didn't exist, and logged an error on each of those choices.
   `--b65test` (the camp and the posts built, the camp's card, book and note, the three posts scrubbed, the stages),
   `--b46test` updated for the two new stages.
59. **godot-66 (branch `base-fixes-66`, for review):** the base game again. **The four guns that still clipped:**
   opening their fingers made them worse, so the clipping was the gun hand sitting too far into their wide bodies.
   `--gripfile=PATH` measures a trial set of fits (several audits side by side, each with its own file). The gun hand
   now sits 2.4 to 3 cm lower and further out (no further than `--refine --keepgrip` may move it), and the Gamma
   Blunderbuss's middle, ring and little fingers open: hand points inside the gun, measured fresh, Gamma Blunderbuss
   203 to 56, Static Pistol 143 to 52, Photon SMG 138 to 17, Microwave 130 to 28; all 54 guns 1672 to 1208. What's
   left is mostly the support hand and the Static Pistol's trigger finger. **What the Overseer Knew, longer**
   (`story66.mjs`, `weather_station.gd`), the second of "the later main quests lengthened": five stages instead of
   three. Ruth sends you up the east ridge to the old weather station (a lattice mast with its anemometer and vane, an
   instrument screen, a gauge tank, a lean-to of Haven panels and a cairn), where Tobias Adair, the Overseer's father
   and Cycle 5's first walker, made his last camp 34 years ago. His journal, on a reading card and into notes, says
   where he buried the Cycle 5 order: dig it up from under the stones at the mast's foot. At the Camp of the Door,
   Adair can now be confronted with her father's journal and the order (two new talks before the old confrontation);
   both are handed to her. 750 XP for the truth (was 650), 600 and 250 caps otherwise (was 500). `--b66test` (the station and stones built, Ruth's start,
   the journal's card and note, the order dug up, Adair's new talks, the ending), `--b39test` updated for the new
   stages.
   **Then, from the screenshots and notes sent the same morning:** *Signs and posts:* every roadside sign is now
   built in 3D by `roadsign.gd` (was a flat label on a stick), each one its own kind for where it stands: enamel
   pre-war plates on iron posts (Old Meridian, Halcyon, Haven 7, Silo 9, the substation, the staff housing, Relay K,
   Wayside), painted settlement boards (Cinder Gap, Stillwater, Haven 12, Scrapjaw's welded letters, Greenreach,
   Gearhead, Tin Chapel), fingerposts with pointed arms for distances (Lookout, Mercy Falls, Kettle Pass, Northgate,
   the Airfield Cut), hand-painted warnings (the Glass Bowl, the private observatory) and boards hung from a gallows
   arm on chains (Market Row, South Market, the Spire, Holloway Farm). Each has a 3D emblem of its own (Cinder Gap's
   raider helmet, Kettle Pass's kettle, Silo 9's trefoil, a lantern, a cog, a telescope, a churn, a dish, a skull
   for Lookout), lettering sized from each font's own height so lines never overlap, worn edges, nails and rust,
   and a CLOSED plank across Wayside's posts. The two Lantern Row signs stood up the side of the ridge where nobody
   could read them; the town's is now at the foot beside the north tower, and the other is a fingerpost for
   Saltreach over the ridge. `--signshots=DIR[:i,j..]` takes a picture of each sign from where the ground is level
   with it. *Creatures:* snakes and scuttlers barked because every four-legged creature used the dog's sounds for
   its lunge and bite; each animal now has its own attack and bite, and the snake its own hiss, rattle, strike,
   hurt and death (`creaturegen.py`; dogs keep their barks). *Physics:* 38 loose things at each site (was 26) and
   six new kinds: oil drums (some on their sides), bottles in clusters that break when shot, kicked hard or caught
   in a blast, stacked breeze blocks, planks, hubcaps that spin when shot, and paint tins. `--havoctest` now counts
   them by kind, checks none hang in the air, and shoots a bottle and a hubcap. *Floating things:* `--floataudit`
   also measures tilt and one-sided overhangs on slopes; 27 more props settled (`data/settle.json`), and the
   caravan's wagon stands on its four wheels. *Melee:* the black spots on blades were unlit wear decals; wear is now
   painted into the blade (`melee_wear.gd`), and the one-handed grip sits lower in the palm. *Guns:* another
   `--refine --keepgrip` round on the 16 worst: 8 kept (Arc Rifle and Gamma Blunderbuss support hand clean,
   Microwave 28 to 3, Welder Rifle 88 to 72, Static Pistol 52 to 42, Heavy Plasma 17 to 7, Plasma Lance 53 to 35,
   Ridgeback 35 to 28). The pistols' trigger hands (Arc, Pipe, Glow, Derringer, Stinger, Longhorn) still sink a
   centimetre or two into the grip. *1923:* hats sit on the head (band tilt and height per hat, boater and flat
   cap); NPCs no longer show bare shoulders when hit (the skin trim reaches the shoulder tops, and arms are
   trimmed under sleeves); hydrants at the kerb and out of shop doorways; fire escapes have knee braces and a drop
   ladder that meets the lowest landing; the mounted policeman's hands hold the reins. *Voices:* 92 more lines voiced with
   Piper (the 1923 shopkeepers' errands and greetings, Tamsin, Adair's new talks, the Haven journal and others);
   `voice/voices.json` now records every character's voice again. Still unvoiced: lines built at run time (house
   prices) and narration.
60. **godot-67 (branch `wmrd-songs`):** **Six more records on WMRD.** The Pip-Boy's 1923 station had four Kevin
   MacLeod tracks with The Entertainer listed twice; it now also plays "Maple Leaf Rag", "Alexander's Ragtime Band",
   "Jeanie with the Light Brown Hair", "Aloha 'Oe", "The Butcher's March" and "The Halcyon Waltz" (ours), played from
   the public-domain scores in music21's corpus by `tools/dream/music.py` (piano, banjo, brass, fiddle, uke, a dance
   band's drums, then wow, hiss and crackle off a gramophone). `--b57test` loads every WMRD record and counts the six.
61. **godot-68 (branch `grips-68`):** Ian: "not just pistol grips, but all hand grips, front and back hands placement
   should look realistic with zero clipping". **`--gripsolve`** (`grip_solve.gd`) fits both hands on every gun and
   melee weapon the way a hand closes on a grip. Each finger's three joints now bend on their own (`FingerCurl.
   setup_joints`, 18 numbers a hand, grip_fix's `jl`/`jr`): before, one curl a finger bent all three joints alike, so a
   finger on a thick grip could only go into it or stand off it straight. The gun hand's place is searched (a hill
   climb, from a few seeds lower on the grip, `--wrapgrid` for a 1 cm grid) for where the middle, ring and little
   fingers close a long way round the grip before they meet it, as high on the grip as it will go (lower costs score:
   the hand otherwise slid down to wrap the magazine's base). From the hand's grip, a finger that's in the gun opens at
   the joint behind its first segment that's in (the tip's joint for the tip), then all close together, and when a
   segment meets the gun the joints behind it stop while those beyond it keep closing (the "autograsp" of grasp
   planners), coarse then fine, with a hair of air left; anything still in moves the closed hand the least way out.
   `--touchup` eases a fit off by a millimetre or two where it still touches as the game draws it (the gun's sway).
   The viewmodel uses a joint fit exactly as measured (the pistols' thumbs were forced round after the audit, back
   into the grip). Fresh, with rendering: guns with both hands clear 9 to 45 of 54, hand points inside 1087 to 42; the
   gun hand closes round the grip on 50 (the pistols' gun hands had sat high on the frame, fingers through it; the
   Arc, Glow, Tesla, Derringer, Laser, Longhorns now hold the grip itself). Left: the Pulse Carbine's and Ridgeback's
   support palms (at the bottom edge of the view), the Rocket Tube's shoulder in the tube, a few 3 mm touches.
   **Melee** is measured now (the audit couldn't read a weapon built from boxes and cylinders): each finger opens and
   closes onto the handle with the hand and handle where they were (`--melee --mkeep`; moving the handle in the hand
   cleared every haft but left the left hand beside it and the trigger finger pointing, so it isn't used), 3119 points
   to 2614. Still to do: a handle runs through the palm by how the fist is built, and the left hand on a two-handed
   haft is turned across it; each needs the hand re-aimed along the handle. The piston fist is a gauntlet and is left
   out. `--b68test`; `--b36test`/`--b37test` count joint fits as closed; the old `--clipaudit` measures them.
62. **godot-69 (branch `build-69`):** **Iron and Fire, longer** (`story69.mjs`, `iron_fire.gd`), the third of "the
   later main quests lengthened": seven stages instead of three. At Cinder Quarry the furnace's blower turns on
   nothing: its belt is gone, and chalk on the drum says BELT DOWN THE PIT PUMP. The pit pump house (a tin shed over
   the black sump, the pump and its flywheel) has the belt on a hook and the last shift's clipboard (a reading card, and
   into notes); Ruth's mould wants a core of foundry sand from the quarry's bin; then fit the belt, fire, pour, and
   leave the casting banked in the furnace overnight (the last housing split from cooling too fast) before knocking
   it out. 380 XP (was 220). Ruth's new line voiced with Piper (and one of Adair's that was missing). `--b17test`
   walks the new steps. **The old map's towns looked over:** the float audit finds nothing hanging there (Dustwell's
   hits are the Calloway house's upstairs); the Silver Spur and Lakeview Plaza stood bare in the dust and are dressed
   now (`Frontier._old_towns`: the Spur's sign at the road, sandbags by its door, lamps, a bench, the high rollers'
   cars, bins and empties; the Plaza's sign, a car park of rusting cars under light poles, barriers, a loading yard
   with a container). Tin Row's deck is the old map's own geometry (a tin platform with hard square edges, in its
   chunk models) and is left. **The scuttler** is an animated beetle now: WaySel's Mire Crawler (MIT), its own rig
   and idle, walk, attack, hurt and death, repainted from swamp-green and mossy to dark, glossy, dusty chitin
   (`Fauna.CHITIN`). `--b69test`.
   Carried over: melee handles re-aimed in the hand (and the two-handed haft hand), the Pulse Carbine's and
   Ridgeback's support palms, a stutter profile on the phone itself.
63. **godot-70 (branch `melee-grips`):** the melee grips, carried over from build 68 ("all hand grips ... zero
   clipping"). A handle's place in the hand is searched again (`--gripsolve --melee`), now scoring the wrap of all
   four fingers, as a hammer grip closes (scored on three, the handle settled where the index had to point out
   straight), and the thumb stays tucked over the fingers rather than swinging clear (it stood straight out
   sideways): the handle now runs diagonally across the palm to its heel. The left hand on a two-handed haft can be
   turned (`Viewmodel.melee_lorient`, grip_fix's `mlo`): it was set as the bare-fist guard, across the haft, so no
   place on it let the fingers close round it; turned along the haft (all five came out thumb down it, the fingers
   225 degrees round), it closes in a fist on the haft. `--mthumb` then eases each thumb a fifth of a radian at most.
   Melee hand points in the weapon, measured as drawn: 3119 (build 67) to 2614 (68) to 86; 6 of 14 clean (the lead
   pipe, cleaver, shovel, and the 1923 cane, hatpin and razor); what's left is thumb roots against a handle and the
   heel of the hand on the machete and knife. `--b68test` holds melee to 250 points.
64. **godot-70 (branch `gun-holds`):** Ian: "ensure all guns look like they're being held properly". Every gun
   photographed as you see it and from the side. Three rifles' support hands had been lifted off the gun by build
   68's fit (it moved a hand clear of the handguard by the least move, and on these the least move was up, 3 to 8
   cm): the Ridgeback's was a fist in the air over the fore-end, the Lever Rifle's and Frontier BR's closed over the
   top of the receiver. Refitted from the handguard with a support hand allowed at most a centimetre and a half up
   (`--onlyl --nolup`): all three now grip the handguard (1, 7 and 12 points against it). The pistols' gun hands,
   which from the eye can look as if they sit beside the grip, are round it (checked from the side: the index along
   the frame). The other long guns' support hands are under or beside their handguards.
65. **godot-71 (branch `support-palms`):** Ian: "do the guns look like they'd actually be held by a human being?" They
   didn't. Every weapon photographed from the eye and from the side: on nearly every long gun the support hand was a
   fist under or beside the handguard, its fingers closed on air (the fitting's own log: no support finger touched
   the gun on 35 of 40). The clipping measure couldn't see it (a hand that touches nothing has nothing in the gun).
   The support hand's palm faced down (`viewmodel.gd`'s `sgn` was -1): the back of the hand lay against the
   handguard and the fingers curled away from it. Turned palm up, and every long gun's support hand refitted
   (`--onlyl --nolup --lsupport`: placed for where all four fingers close round the handguard and touch it, closing
   on air scored worse than any touch, never more than 2 cm up): every one now rests on its gun, palm up under the
   handguard (the Frontier BR's and Ridgeback's round its side), most with two to four fingers on it, and closed this
   way they go into it nowhere (they went 15 to 223 points into it palm down). Guns as drawn: 44 of 54 clean, 38
   points. Melee looked over too (both hands round the haft on two-handed weapons, the handle across a closed fist
   on one-handed): unchanged, 86 points, thumb roots against handles.

66. **godot-72 (branch `grips-remaster`):** Ian, with five phone screenshots: "This somehow made it worse ... Some
   guns have no arms shown ... when reloading, the hand placement shifts and it clips the gun. Remaster how guns are
   held." He was right, and build 71's claim (entry 65) was wrong. What went wrong: (1) the arms were laid out for a
   view 67 degrees tall (the 16:9 pictures every check was made from) and "grown about the eye" for other views, which
   changes nothing on screen; a phone's wide screen, held to 100 degrees across, is only 52-58 degrees tall, so the
   gun hand and often the whole arm fell off the bottom of it. (2) Both hands were set at one fixed angle for every
   gun and nudged about per gun; build 71 turned the support palm up and counted "fingers touching the gun", which a
   flat hand with straight fingers pressed along the side of a handguard passes. (3) Neither the phone's screen, the
   reload, nor hand-against-hand was ever looked at, and the clip measure can't see a hand that isn't holding
   anything. The remaster: every gun's hold is worked out from its own shape (`tools/hold`, `data/holds.json`): the
   grip's back, trigger, fore-end and magazine marked on each of the 52 models' side profiles; the gun hand placed the
   way a hand takes a pistol grip (across the palm on a slant, web high on its back, at the trigger's height), the
   index finger bent onto the trigger, the other fingers wrapped from a fist opened just until clear; the support
   hand palm up under the handguard with its fingers round the far side, or round a foregrip, or (handguns) round the
   gun hand; everything tested against a millimetre field of the gun with the hand skinned exactly as the game skins
   it, nothing of either hand in the gun or the other hand. The arms are drawn through a view of their own (62
   degrees tall, `Viewmodel.VM_FOV`: squeezed across and up, not in depth, by the ratio to the world's view), so the
   same layout shows on any screen; each gun sits where all of it in front of the eye is below the crosshair and both
   palms are in view (`frame.py`). Both hand targets ride the gun's mount, so recoil and reloads carry them. The reload
   is rebuilt: the gun canted toward the support hand and brought up into view, the gun hand never leaving the grip,
   the support hand opening and backing off the gun before it moves and closing only when it's back, going under the
   magazine to the belt and back; where the magazine is a part of the model (the Quaternius guns' bone, the blaster
   kit's node) that magazine comes out in the hand and goes back in; the pump shotgun's pump rides back with the hand.
   The clip measure (`ClipAudit`) now confirms each point it finds in the gun by winding number (faces wound the other
   way on some blaster models read hands beside them as inside), and is read on drawn frames (read on physics frames
   it measured arms in the animation's pose). `--holdshots` photographs every gun at the phone's screen size from the
   eye and from outside; `--b72test` checks every gun at rest and all through a reload.
   A second pass before it shipped (Ian: "Continue", after the remaster's own list of what was still wrong): (1)
   index fingers short of the trigger: the trigger marks had been read off side profiles, where the near side of the
   gun hides the guard, and were up to 4 cm off (behind the blade, inside the grip). `tools/hold/trigger.py` finds
   each trigger in the gun's own middle slice (the front face of the blade inside the guard nearest the mark, else
   the back of the guard's opening; on the blaster kit, whose openings are lower than a finger is thick, the opening's
   mouth on the right side), and `regrip.py` placed the gun hand again on the 17 guns where that brought the finger
   at least 3 mm nearer: index pad to trigger (measured to the triggers found) was over 15 mm on 28 of the 52 models
   (up to 4.6 cm, half of them over 15.6 mm), now on 5 (the worst 22 mm, a blaster; half under 6.6 mm). (2) A second magazine in a reload: on the eight guns whose magazine shows but is
   only a part of the model's one mesh, `mags.py` records its pieces and `Viewmodel._split_mag()` cuts them out into
   a mesh of their own at equip, so the reload takes out the gun's own magazine and puts it back. The hand had been
   taking hold of a magazine from wherever the palm was in the first frame after the grab (a frame's travel late, at
   a phone's frame rate centimetres off): it's now held from the grab's own waypoint. (3) Tried and left out: turning
   long guns in 7 degrees so the stock swings out of view showed more of a blocky stock's side, not less. Not fixed:
   the drum shotgun's support hand, wrapped round its fore-end, can't leave or come back without its fingers 5 mm
   into it for a moment (no direction clears it); the 15 FPS on the phone.
   A third pass (Ian: "Make sure all weapons have proper hand placement on the grips, triggers, barrels, etc with no
   clipping"): measured in the game itself, 22 guns still had some of an arm in them, at rest or in a reload, that
   tools/hold couldn't see: the skin round the wrist and the thumb's root moves with the forearm, whose pose is the
   IK's (the gun hand's thumb root 7 mm into the Marksman's stock, forearms through the butts of five long guns, a
   support pinky 17 mm into the Service Rifle's magazine on the way down). HoldTool gained --holdaudit, --holdfix (each
   arm's elbow pole, then a pattern search on the hand's place, turn and fingers, in the game), --holdpath (the
   reload's way off and back per gun, and whether the hand opens before, while or after it backs off) and
   --meleefix; tools/hold/cup.py gave the twelve handguns a thumbs-forward support hand (the first ones lay flat
   on the grip's side or off the gun hand). A lever rifle's fore-end isn't pumped any more. --b72test is strict
   now: nothing of a hand 2.5 mm in at rest, an arm only against a stock's butt (2 points), and a reload stepped 40
   times. Left: the Plasma Carbine's support fingers touch its fore-end for one step of the reload's 40 as they let
   go; the butts of the Long Silence and Marksman Carbine against the arm (one point each); a melee knife's or
   hammer's handle pressed into the palm inside the fist on four of fourteen (unseen from the eye). (While doing
   this: the hold tools had been measuring with the game paused, where the rays met the last gun's shape; they
   unpause first now. Their measures still read lower than --b72test's on one gun, which is the one to go by.)
   A last pass (Ian: "Make sure there is no awkward finger placement, retaining the zero clipping"): close-up renders
   of both hands on every gun, from the side, from below and from about the eye, then two tools. tools/hold/finish.py
   laid on each finger that floated more than 3 mm off everything (gun-hand thumbs in the air beside the grip, up to
   23 mm off; support fingers off the blasters' fore-ends, a ring 31 mm off the drum shotgun's) or, with nothing to
   touch, curled it into the palm. tools/hold/finish2.py swung the support index on the three guns held by the side
   (Grease Gun, Rattler, Stinger), which pointed up past the top of the gun into the air, down to lie level along it,
   and leaned the support thumbs that stood straight up a handguard's side forward toward the muzzle. --b72test then
   found a hand in 24 guns (14 at rest) that the tools had seen clear: 8 gun-hand thumbs at rest (the thumb's root
   again), two support thumbs and two ring fingers from finish.py, and 12 of finish2.py's 14 leaned thumbs, mostly in
   the reload's last step as the hand closes back on the hold (up to 92 points); each of those fingers went back to
   what it was, and the rest (78 fingers on 45 guns) stayed. Tried and
   dropped: re-curling hooked support fingers knuckle first (on a handguard the hook is what wraps its far side; the
   new curl pushed the fingertips up past its top). After: at rest 54 of 54 clear (the two stock butts' points), a
   reload 53 of 54 as before (the Plasma Carbine's step). Left: the support thumb still stands up the side on most
   long guns (leaning it is what went in); the four melee handles in the palm; the 15 FPS.
67. **godot-73 (branch `snake-den`):** Ian: "Create a quest with two snakes one with white diamonds and one with
   black with name tags floating above. The one snake has a mint green bow with glasses and is female. Her name is
   Shelby and the other name is Ian, they are romantic partners and voiced like a snake and have a den and a quest."
   **Sssweethearts** (`story73.mjs`). Shelby (slate with white diamonds, a mint-green bow, tortoiseshell glasses, a
   reader) and Ian (sand with black diamonds, squints at everything) keep a den 55 m east of Haven 12's door: an earth
   mound ringed with boulders, a burrow mouth to the vault road, a woven mat, a painted sign (THE DEN / Ian + Shelby /
   please wipe your belly), her books, a lantern, and a heart beating over the two of them (`snake_den.gd`). Their
   bodies (`snake_folk.gd`) are the ash viper's tube and bones (`snake_body.gd`, which now takes a coat of its own) at
   twice the size with a bigger head, held up to talk: the tail coiled on the ground, the neck risen in an S, the head
   level; they breathe, sway, turn their heads to you (to each other when you're not near), nod along to their own
   voices and flick their tongues. Their names float over their heads. Shot at, a snake hisses and Shelby holds it
   against you; neither fights or calls the town. Their anniversary is tomorrow: Ian asks you for wild mint from the
   seep in the gully east of the den and the warm flat basking stone on the ridge to the north-east; Shelby, out of
   his hearing, for the wire spectacles on a lawn chair's armrest under the dead tree north of the vault, because Ian
   has been apologising to a cactus. Give Ian his first, then Shelby gives Ian his: he wears them from then on, the
   stone sits before their door, the mint stands in a jar by her books, and you keep a braided snakeskin charm. Their
   31 lines are voiced (`tools/voice/snakevox.py`): Kokoro, a voice of each's own, and every s, sh and z drawn out
   into a hiss made from its own sound. `--b73test`: den and props built, both bodies posed (head 0.85-0.94 m up, the
   tail on the ground, the name 0.4 m over the head), bow and glasses on, 31 of 31 lines voiced, the quest start to
   finish through both conversations and the three errands, Shelby refusing to go first, Ian's spectacles, the stone
   and the jar after, and a shot snake hissing instead of fighting. `--flags=a,b` sets story flags for a look.
68. **godot-73 (branch `guns-b68`, "build 74" in the code):** Ian: "Revert guns back to build 68. They look awful.
   Keep only the clipping improvements. Look how they are now. It's not acceptable." Side by side at the phone's
   screen size, build 72 held every gun up and across the middle of the view, turned to show its side, both arms
   big in the picture, through an arms' view squeezed across and up but not in depth; build 68 held them low and to
   the right, pointing into the scene, the hands small at the bottom. The guns are build 68's again: viewmodel.gd,
   player.gd, grip_solve.gd and the gun fits in grip_fix.json as build 69 shipped them (build 68's, with the
   Ridgeback's and Pulse Carbine's support hands refitted, its melee changes kept); tools/hold, HoldTool and
   holds.json are gone, and so are builds 70-72's gun holds. Kept, as clipping improvements: build 72's melee fits
   (10 of 14 clean, 13 points, as in build 72), clip_audit.gd's winding-number check, and the snakes. New: build 68's
   reload ran the support hand straight through every gun (0 of 54 reloads clear, 13302 points at the guns' worst
   moments summed, --b74test), and brought the hand back to its place before its fit, where it stayed in the gun
   until you changed weapons. The same reload (the gun tips over, the hand strips the magazine, stows it, brings a
   fresh one, seats it, works the action, goes back) now opens the hand before it leaves (or leaves closed, on
   handguns), drops away first, goes straight down before passing under a long magazine, takes and seats the
   magazine from below the gun's own underside with every joint of the hand clear of it (read from the gun's faces
   at full tip, the hand's joints at rest: the hand keeps its turn to the camera while the gun tips under it), works
   the action from the gun's left side, and comes back from below and the left. Each gun's way round it was fitted
   in the game (--rltune: how far the gun tips, the gaps under and beside, the way off and on, whether the hand
   opens on or off the gun, a pump's rack; tools/rlmerge.py into grip_fix's "rl"). Then the five still worst (Ian:
   "Work on those guns first"), with --rlfix (the steps where the hand is in, found by playing the reload through,
   each number tried there only), two more numbers (how far the hand opens to leave; how far below the magazine's
   seat it travels) and a lift (straight off what the palm rests on before it goes, and straight on at the end):
   the Service Rifle 19 to 0, the Scatter Gun 11 to 0, the Lever Rifle 46 to 4 (2 of them its palm at rest), the
   Ridgeback 30 to 3, the Frontier Battle Rifle 61 to 13. After: at rest 47 of 54 clear, 16 points (46 and 20
   before); a reload 30 of 54 clear, 50 of 54 at 2 points or fewer (3 mm), 55 points summed at the guns' worst
   moments (13302 before). Left: the Frontier Battle Rifle's index finger for a moment as the hand drops off its
   fore-end; the rocket tube's shoulder (out of view, 8); the 15 FPS.
69. **godot-74 (branch `spire-74`):** Ian, with eight phone screenshots: "build 74 and fix these bugs. Make the spire
   floor look way better and more lore appropriate, elevator calls can't see menu at varying floors, bug fixes and
   overall improvements." **The lift:** since build 65 the lift could not be called from floors two, three, eight or
   twelve: `_qp` dropped a point's trailing digits so rr_m0..2 could share rr_m, which turned spire_lift_2 ...
   spire_lift_12 into "spire_lift_", a point nobody wrote (no prompt, no USE); the same sent spire_up2 and spire_down2
   to spire_up's and spire_down's entries and hl_pod13 to hl_pod's. A point's own entry comes first now. The call
   spot was also only found looking down at it from a step back (not at the doors, not at the call button, not where
   the lift leaves you); it answers anywhere within 1.6 m of it, whichever way you face (`pr`). Off the lift you face
   into the room (it set the body's turn, which `yaw` put straight back). The panel scrolls and stays on the screen
   if the screen's too short for its nine stops. **The floors:** the "black blocks" all round every open storey were
   the tower's outside paint (the facade shader's painted windows) on the inside walls, and a one-storey run's
   windows were a slit 0.5 m tall. Inside is old plaster now (`inner`), the painted skin 5 cm on the outside, and
   the windows sill to lintel (0.95 to 2.55 m) in steel frames with a mullion and a transom, some boarded up, some
   with a tarp. Each of the four floors has a floor and walls of its own (the Wash white tile, grouted, with a drain
   and tiled to 1.25 m; the Flop boards, rag rugs and boarding to the dado; the Grow soil-trodden concrete and
   duckboards down the aisles; the Cistern wet concrete, drain grates and waterworks blue), the Highrisers' crown
   over its rules board and over its number, stencilled two-thirds of a metre tall on the shaft by the doors, and the
   Duchess's rent notice by the call button. The rules boards' lines are laid out top to bottom and centred, sized to
   fit (the Flop's ran over its own name), signed BY ORDER OF HER GRACE; the pump-man's chalkboard is sized to its
   board (it ran a third again past its top and bottom). **From the photos:** the hall's school chair stood in the
   workbench (moved clear); the seventh's glass walls have their frames. **Frame rate:** inside the Spire only the
   floor you stand on is drawn (a floor either side was). `--b74spire`: the lift called from 9 of 9 stops facing
   any way, the numbered points on their own entries, each floor's words on its board. `--spiretour=DIR` (`--stops`,
   `--spots=lx:lz:yaw:pitch;...`, `--nomenu`): pictures at each stop and the panel opened. Not changed: the 1923
   station photo (a karma hit for attacking the Conductor): it wasn't clear what was wrong in it.
70. **godot-75 (branch `fixes-75`):** Ian: "Continue", after build 74. **The rest of the Spire** brought up to the
   floors build 74 did. The lobby (`SpireFloors.lobby`), where the Highrisers take the rent: a stone floor with a
   red border and the crown laid in brass in a red disc in the middle; the old desk made the rent window (a wire
   screen, a bell, the token jar) under a board, RENT · TOKENS, ONE TOKEN A ROOM A MONTH · PAID HERE, PAID FIRST, with
   the crown over it and her banners either side; the tenants' pigeonholes on the west wall, eight by four, post in
   some; two benches by the lift; and the tower's directory by the lift (R ROOF GARDEN, 12 THE CISTERN, 10 HER
   GRACE, 8 THE GROW, 7 taped out, 4 THE HALL · THE GUILD, 3 THE FLOP, 2 THE WASH, L LOBBY · RENT). Every lift stop
   now has its number stencilled on the shaft and the crown over it (build 74 did two, three, eight and twelve; now
   L, 4, 7, 10 and R too, `SpireFloors.tower_labels`). The halls' two-storey window openings are two framed windows
   each, either side of the band of wall between the storeys (`_window_pane`). `--b74spire` also counts the tower's
   lettering (8, the directory among them).
71. **godot-76 (branch `build-76`):** Ian: "Continue with next build". **Frame rate in and around the Spire**
   (measured with `--spiretour --tperf`, the desktop's draw calls; the phone was at 10 to 20 FPS there): people and
   the loose physics props (drums, bottles, planks) on the tower's floors are drawn only where you could see them, as
   the floors themselves have been since build 74: from a floor, those on your own floor; from the street or the
   lobby, those up the tower only within a floor or two and 45 m (`_spire_cull`). Floor three 964 draw calls to 744,
   the hall 934 to 802, the lobby 1140 to 919. Everywhere: a loose prop is drawn as far as its size is worth, a
   bottle, can or hubcap to 28 m, a cone or tyre to 50, a drum or crate to 90 as before (they were all drawn to 90).
   **The Spire's roof:** a waist-high parapet all round, capped, with a rail, in place of the ruined towers' broken
   stubs of wall (up to 2.8 m of the outside paint and its black windows, on two sides only). Left: the outside of
   the tower and the square seen through the windows are still drawn from inside (no occlusion culling); the 32
   'material is null' errors the renderer logs at load (not found).
72. **Build 77 (godot-77): set pieces drawn by their size, dug-in rooms only near, 1923's flower beds.** Duet, from
   build 76, on Ian's "Continue". **Draw distances for the hand-built set pieces:** the recycler's service panel,
   Cinder Quarry's blower, sand bin and pump house, the snake den, the great door's works, story props and the loot
   and chests that appear as their ground loads were drawn part by part from anywhere in sight (150 to 380 m off at
   the start in Dustwell). Each part now has a distance by its size, as the towns' buildings have had since build
   42 (`_reach_pass` in main: under 0.8 m to 40 m and no sun shadow, under 4 m to 90, under 10 m to 60% of the land's
   reach, bigger as far as the land; anything given its own keeps it; the player, the people, the sky, the towns and
   the loose props are left alone). **Dug-in rooms:** Haven 7's and Halcyon's rooms under the ground (80,000
   triangles) are drawn only within 110 m or once you're down at their depth (`_below` in frontier). Dustwell's
   start: 779 draw calls to 569. **1923's flower beds:** 30 m squares in place of 120 m (`FLORA_CELL`), drawn to
   50 m. The big squares were drawn whole or not at all by their middles, so the plaza's beds were missing from
   20 m off on one side and the whole of a square drawn on the other; now the near beds show and the far ones don't.
   1923's streets 4 to 9% fewer draw calls. New looks for later: `--perf` names where the "other" draws come from,
   `--perfmm` the heaviest meshes, `--pickray=x,y` what's under a pixel. Left: the GLES3 'material is null' errors
   (only in the desktop test renderer); 1923's sky fragments are meant to be there.
73. **Build 78 (godot-78): 1923's shadows and blocks.** Duet, from build 77, on Ian's "Continue" and then his ask to
   keep going to build 90 (performance, guns, mouths, interface, story, loot), merging as it goes. **1923's
   shadows:** the city set the sun's shadows to 70 m whatever the graphics setting said (Medium asks 40 m), and they
   were over a third of every frame there (340k of 920k triangles, 218 of 656 draws; `--perfsplit` hides each branch
   of the scene in turn and reports what it cost). Now the setting's own reach, no further than 45 m in 1923
   (`Quality.DREAM_SHADOW`), and the edge rows past the avenues cast none. **1923's blocks cut up:** a block was one
   mesh per material, drawn whole into the view and the shadows when any corner was near. `Frontier.split_cells`
   cuts a kit's heavy meshes (1,500 triangles and up) into 48 m squares (`Kit.cell`, set for 1923's kits): 20% fewer
   triangles drawn in the test views for 19% more draws, 0.4 s more loading on a desktop. **Errors on the way to and
   from 1923:** in the moment between loading the other area's data and the scene starting over, the people's
   refresh read the new area's list with the old area's numbers, and the lift menu and talk box could be opened out
   of the tree; guarded.
74. **Build 79 (godot-79): mouths that move to the words.** Duet, on Ian's run to build 90 ("mouth movement"). The
   lips read the voice as it plays (build 31's spectrum on the Voice bus), but most lines have no recording: the
   phone's own text-to-speech reads them, which never passes through the game's sound, or with that off they're only
   shown, and the speaker's mouth stayed shut. Now a line with no recording moves the speaker's mouth to its words
   (`Face.say_text`, `Face.text_levels`): letter by letter at a speaking pace, open on the vowels (wider on a and o),
   stretched on e and i, rounded on o, u and w, shut on m, b and p and between words; in conversations with you and
   in the townsfolk's chatter among themselves. `--b79test`: a Cinder Gap face opened to 0.71, 14 opens and closes in
   90 frames, shut once the line was done.
75. **Build 80 (godot-80): how the guns feel, and the ammo count.** Duet, on Ian's run to build 90 ("gun wise",
   "interface"). The holds stay as they are: the clip audit has 30 of 54 guns clean at rest and 24 touching by a
   fingertip (3 mm); the two that really clip (the rocket tube's tube in the right shoulder, 3 cm; the lever rifle's
   support hand, 1.4 cm) its own refit couldn't better, and Ian sent the last change to the holds back. Instead:
   **held fire walks** (`player.heat`: each shot adds to it, an automatic's more, and it cools in about half a second;
   `cur_spread()` is the gun's spread, more on the move, up to 1.9x hot, less crouched), **a side kick** (each shot
   turns the view a touch left or right as well as up, and it settles back), **crosshair ticks** (`cross_ticks.gd`,
   four short ticks round the + set at the cone a shot may stray in, as it falls on the screen, opening and closing
   with the spread; gone with a blade, bare hands or the gun put away), **the ammo count** (amber with a quarter of the
   magazine left, red empty, NO AMMO when there's none to load). `--b80test`: an SMG's spread 0.055 at rest, 0.105
   after ten quick shots, 0.055 again a second later; the count white, amber, red.
76. **Build 81 (godot-81): loot worth opening, and a loot list you can read.** Duet, on Ian's run to build 90
   ("loot improvements"). **Boxes:** a locked box gives one find more, and that one from the tier above; from level 4
   each roll has a chance (2.5% a level, up to a third by 16) of coming from the tier above. An open common box at
   level 1 averages 2.4 finds worth 32 chits; a locked one at level 12, 3.2 finds worth 117. **Rounds that fit:** ammo
   found in a box is, two times in three, for one of the guns you carry (`WorldObjects.fit_ammo`), count for count;
   rounds you can already use are left as found. **The list:** chits first, then by worth; weapons, armour and
   anything worth 100 or more in gold; each row says its weight and worth, and rounds say which of your guns they're
   for ("for your Pipe Pistol"). TAKE ALL says so if it's left you carrying more than your limit. `--b81test`.
77. **Build 82 (godot-82): the valley talks about everything you do.** Duet, on Ian's run to build 90 ("story
   improvements"). Meridian Free Radio's news (build 17) covered 25 of the story's 69 quests; the rest went
   unremarked however big (lighting the valley, Haven Seven, What the Overseer Knew, the Regulator Road). Now 34 more
   lines, written from each quest's own story and kept to what the valley could know, worded so they hold whichever
   way you settled it (the regulator "gone where it was going", the ledger "left Gantry Yard"). And 1923's WMRD has
   its own news for the city's quests (the seven errands, Extra! Extra!, the gin, the ironworker, the music box):
   `WMRD_NEWS`, `radio_news(list)`. Left out on purpose: The Drop (a thieves' secret), and the dream's own two (The
   Man at the Piano, The Long Night).
78. **Build 83 (godot-83): what the screen tells you.** Duet, on Ian's run to build 90 ("general interface
   improvements"). **Health and AP never over their maximum:** a new game began at 100 of 90 AP, and radiation, a
   level or armour coming off could leave health over its new maximum (the Pip read "HP 100/99"); clamped every step
   and whenever the Pip opens. **A pulse at low health:** under a quarter, the health bar beats red, faster the lower it
   goes. **TAKE ALL says what it took:** "Took 30 chits, Hunting Rifle, Scrap Metal x2 and 2 more." **The quest log
   says which way:** "Objective is 240 m away, to the north-east" (or "right here" within 15 m).
79. **Build 84 (godot-84): the ground draws only the detail you can see.** Duet, on Ian's run to build 90 ("fps
   improvements"). Hiding each part of Dustwell's view in turn (`--perfsplit`, now only what's within 200 m) put the
   ground at 58% of what's drawn: the near ground is a 1 m grid out to two chunks every way, 8,000 triangles a 64 m
   chunk, however far off. Each near chunk now carries coarser versions of itself (every 2nd, 4th and 8th post, the
   same vertices, the skirt under each), keyed by how far each can stray from the real ground (from its sharpest bend:
   bend x stride squared / 8), and the engine draws the coarsest the distance can't tell from the full one. Dustwell's
   start: 393k triangles to 323k (18% fewer), the picture the same. A near chunk costs 1.8 ms more to build (4.8 to
   6.6 ms on a desktop; `--groundbench`). `--nolod` turns it off for comparison.
80. **Build 85 (godot-85): spoken words only, and fewer shadows.** Duet, on Ian's run to build 90 ("mouth movement",
   "fps"). **Stage directions:** the dialogue's "*He leans in and drops his voice.*" and "[Leave the mint]" are the
   page's directions, but with no recording the phone's voice read them out, and since build 79 the lips moved to
   them too. `main.spoken(text)` takes out *...* and [...] before the voice reads a line and before the mouth follows
   it (and in the townsfolk's chatter); a line that's all direction is silent. **People's shadows:** a body throws a
   sun shadow only within 22 m of you (`_shade_cull`, every 0.4 s, only the meshes that cast at all); each one is
   thousands of triangles drawn again into the shadow map. Dustwell's start: 572 draws to 537, 314k triangles to 287k.
   `--b85test`, `--noshadecull`.
81. **Build 86 (godot-86): bodies worth searching, and the reload.** Duet, on Ian's run to build 90 ("loot", "guns",
   "interface"). **Body glint:** a fallen body that still has something on it shows a faint slow gold glint where
   you'd search it, within 22 m (`_glint_bodies`, a quarter-second look; the body's loot is rolled when you first
   come near rather than when you first search, so a body with nothing on it shows none), gone once you've emptied
   it. **Reload ring:** while a magazine goes in, a ring round the crosshair fills over the reload's own time
   (`player.reload_total`, drawn by `cross_ticks.gd` in place of the ticks). `--b86test`.
82. **Build 87 (godot-87): your companions say something when a job's done.** Duet, on Ian's run to build 90
   ("story improvements"). Companions approved of finished quests in silence. Now, a couple of seconds after the
   banner, one of them speaks up, in their own voice (`npc.QUEST_SAY`, `quest_remark`): Jory dry and loyal, Sable
   sardonic, Renn plain, Mara warm, Brother Amon gentle; one set of lines for side quests and another for the main
   story's turns, and their own words when the quest was about them (Jory's lead wagon, Sable's ledger, Renn's old
   colours, Mara's brother, Amon's last rites; that one speaks if they're with you). Biscuit keeps her counsel.
   `--b87test`.
83. **Build 88 (godot-88): aiming.** Duet, on Ian's run to build 90 ("gun wise"). An AIM button on the touch screen
   (above FOCUS; a tap to aim, a tap to stop) and the right mouse button (held): the view narrows to 75% (to 50%
   with a Long Scope fitted, which until now only changed the spread), your shots' spread falls to 55% (the crosshair
   ticks close with it), you walk at most 60% of a walk, and turning slows with the view so the crosshair crosses the
   scene at the same pace. Not with a blade, fists or the gun put away; the gun's hold is unchanged. `--b88test`: view
   59 to 44, scoped 29; spread 0.0080 to 0.0044.
84. **Build 89 (godot-89): picking the thread up after a load.** Duet, on Ian's run to build 90 ("story",
   "interface"). Loading a save now puts a word on where you'd got to, a moment after you arrive (`recap_lines`):
   the quest you're following (or the latest one going), the last stage you finished on it and what's next:
   "Picking up Squatters' Rights. ✓ Clear the scuttlers out of the Tinsmith's Shack." / "Next: Tell Mags Tinley the
   shack is clear." Looked at and left: Old Meridian's draws (844 by the Spire) are people and buildings within 100 m;
   the phone renderer's occlusion culling would hide the city seen through the Spire's windows and can't be timed on
   a phone from here (a software Vulkan device now runs `--rendering-driver vulkan` for checks on the phone's own
   renderer). The havoc test's "0 of 3" was the test run with no gun: `--havoctest=service_rifle` moves 2 of 3.
   `--perf` also counts the "other" draws by distance. `--b89test`.

85. Build 90: the FPS counter can be switched off in Settings (on by default); ammo on bodies leans toward your own guns like chest loot; breaking into a run drops aim. `--b90test`.

86. Build 91 (loading): the ground's collision is cut into 128 m heightfield tiles that share their edge rows. One
   heightfield for the whole 2 km map took Jolt 8.5 of the 10.4 s it takes to set the world up (its cost climbs
   faster than its size); the tiles cost 0.6 s. World setup 10.4 s to 3.4 s on the test machine, launch to play
   22.7 s to 17.0 s, and the same saving on every load and trip between areas. `--loadprof` times each part of
   setting up, `--loadreal` times the real loading path (screen, chunks a few at a time) under a test, `--onehf`
   puts the single heightfield back for comparison. `--b91test`: 2955 points (2000 at seams) meet the height map,
   none off, and walking over a seam stays on the ground.

87. Build 92 (stutter): what a shot strikes was built from each drawn piece's own triangles, read back off the mesh
   as each chunk streamed in. The mesh lives on the GPU, so each read held the frame until the GPU caught up (one was
   167 ms on the test machine's Vulkan). The world's, Haven 12's and the cells' pieces now have their triangles baked
   beside their chunk files (`--visbake` writes data/vis, data/vault/vis, data/cells/vis; 3.5M triangles, 18 MB),
   looked up when the piece's turn comes and checked against its bounds; a piece cut since (a doorway, an old box)
   still reads its own. Settlements' boards and tin keep their triangles from the arrays they're made from, and
   their split into 48 m cells works on those arrays too, so nothing in a settlement is read back either.
   `--b92test`: 241 of 252 pieces from the bake, 11 cut ones read, every shape holding its mesh's triangles.

88. Build 93 (stutter): each person (raider or townsfolk) was built by loading their whole outfit's scene (every
   outfit file carries all its hoods, capes, belts and crowns), loading whole other outfits for borrowed trousers or
   boots, loading the head's scene, and throwing most of it away: 6 ms a person with nothing drawn, 12 to 15 ms in
   the game, one a frame as a town came in. Each file is now taken apart once into its bare skeleton and its parts
   (`Humanoid._template`); a person is a copy of the skeleton (copied as nodes, not by reloading the scene) with
   copies of just the parts they wear. Raider 5.9 to 3.2 ms, townsfolk 6.2 to 2.3 ms; a 300 m walk with drawing off
   has 7 frames over 33 ms where it had 12. `--peoplebench`, `--nohbtpl` for the old way; `--b93test`: 40 people
   (five kinds of enemy, twenty townsfolk) identical part for part, mesh for mesh and material for material.

89. Build 94 (stutter): a chunk's 1 m ground (and its coarser versions) and its grass were worked out on the main
   thread in the frame the chunk was built, 10 to 13 ms. Both are worked out on a worker thread as soon as the chunk
   is queued (`Chunks._prep`); the building frame only hands the arrays to the engine (0.2 ms). The tables the grass
   looks things up in are made on the main thread first. A 300 m walk with drawing off: 36 chunks worked out ahead,
   none waited for, 9 (the first ones round you, built at once) on the main thread; chunk building 0.29 to 0.11 ms a
   frame on average. `--noprep` for the old way; `--b94test`: six chunks' ground and grass identical either way.

90. Build 95 (stutter): a chunk with a doorway or one of the old map's boxes in it cut those triangles out of its
   meshes in the frame it came in, 10 to 16 ms of triangle-by-triangle work. The meshes are read then, the work of
   deciding what stays goes to a worker thread, and the cut meshes go in a frame or two later (four a frame, from
   Chunks._process); a chunk built at once (behind a loading screen, a test, a trip) still has every cut made before
   anyone stands in it. A 300 m walk with drawing off, from build 92 to here: frames over 33 ms 12 to 1, over 50 ms
   6 to 0, worst 81 to 46 ms. `--cutsync` for the old way; `--b95test`: 510 pieces round three spots the same
   triangle for triangle either way. (A test that quits the moment after several trips can stall on the engine's
   own path-finding bakes; it does with the old code too, and waiting a few seconds before quitting clears it.)

91. Build 96 (frame rate): Steady frame rate (Graphics menu; on for Low, Medium and High, off for Ultra). When the
   graphics chip's own measured time for a frame runs past the frame's budget (92% of 1/cap, 60 fps when uncapped),
   the 3D picture's resolution steps down 5% a second, as far as 50%; after two easy seconds in a row (under 68%) it
   steps back up to the preset's resolution. It acts only on the chip's time, so a frame held up by something else
   doesn't soften the picture. (Measured on the software Vulkan device here: 350 ms a frame, stepped to 53%.) The
   game's own scripts were timed one by one in Dustwell for this: 4 ms a frame in all, people and enemies 1.6 ms;
   the rigs are already stepped every third frame past 20 m. `--nodynres`, `--dyncheck`; `--b96test` steps 0.78 to
   0.50 under a heavy load and back to 0.78, leaves it alone for slow frames with an easy chip, and the menu switch.

92. Build 97 (loading, stutter): settlements, the 1923 city and everything else built from Frontier kits went in a
   triangle at a time through SurfaceTools, nine engine calls a triangle (colour, normal, vertex, three times) and
   three little arrays made and thrown away. A kit's surfaces are plain arrays now (`Frontier.KitBuf`), filled
   straight from the kit's boxes, cylinders, cones, prisms and lathes (`Kit._t`); Flora.tri takes either. Entering
   1923 Meridian: its setup 4.5 s to 2.2 s on the test machine (the streets 2.4 s to 1.0 s); the valley's
   settlements at load 0.72 to 0.54 s, and the ones put up as you travel cost less too. `--kitst` for the
   SurfaceTool way; `--b97test`: 122 places across the valley the same either way, all 81,000 triangles, vertex
   for vertex; 1923 views keep the same draws and triangles. `--loadreal` now also logs what the loading screen
   waits on.

93. Build 98 (loading, stutter, a fix): only the ground's collision tiles within 330 m of where you'll stand are made
   as the world is set up (20 of 192); the rest go in behind the loading screen, 12 ms' worth a frame, and any left
   are finished as the screen lifts (a jump with no loading screen makes them all at once, as before). The frozen
   "Raising the wasteland" moment: 3.0 to 2.4 s on the test machine. A fix from build 85: asking a person whether
   their shadow meshes were known (`get_meta` with a null default still complains when the key is missing) printed
   an error for every newcomer every 0.4 s; that error spam also made the test runs hang when they quit. The same
   pattern on a holstered gun's mesh. QUIT waits up to 4 s for a town's way-finding bake on a worker to finish
   (`Game.safe_quit`). 1923's flowers go straight into their arrays too. `--hfall`, `--tpquit`.

94. Build 99 (stutter): the story's scripts (quests, dialogue, the 43 "when this happens" story triggers, world
   objects) run in JsVM, and every call it made into the game (G.questKnown, G.distTo, G.has...) listed every
   method the game API has to see how many arguments it takes. The story triggers are all checked whenever anything
   changes (each kill, each pickup, each quest step) and the ticking ones every 1.5 s: 22 ms each time on the test
   machine, a hitch on every kill. Argument counts are looked up once now (`JsVM._argc`): the triggers 22 to 0.6 ms,
   a raider falling 20 to 28 ms to 3 to 7 ms, and every conversation and quest check cheaper the same way. The map
   page took 130 ms to open the first time (its picture read back off the graphics chip and sent up again); it uses
   the loaded texture, loaded on a worker as the world comes up. `--uibench` (every Pip-Boy page, loot, a
   conversation) and `--fightbench` (a raider falling, the story check, shots' flashes and strikes).

95. Build 100 (frame rate, a way to see it): with the FPS counter on, a second line under it gives the graphics
   chip's own time for a frame and the resolution the 3D picture is drawn at now ("GPU 14 ms · 78% auto"), so a slow
   spot on a phone can be told apart: a chip time near the frame's budget is the drawing (Steady frame rate will
   lower the resolution), a low chip time with a low frame rate is the game's own work. Builds 91 to 100 in short:
   world setup 10.4 to 2.4 s; 1923 setup 4.5 to 2.2 s; a 300 m walk with drawing off from 12 frames over 33 ms to
   2; a kill no longer stalls the frame for 20 ms; Steady frame rate on by default.

96. Build 101 (frame rate, stutter: "a smooth 30+ fps at Ultra"): Ultra was the one preset with no steady frame rate and
   no cap, so a slow spot fell to whatever the phone could draw, unevenly. It now holds a rate the screen divides
   evenly: 60, or 30 where 60 can't be kept (40 as well on a 120 Hz screen); the picture stays at full resolution
   until 30 itself is in danger, and then goes no lower than 60%. The other presets lower the resolution first, as
   before (floor 50%). `dyn_res.gd` acts on frames that come late, whatever held them up; it jumps to what's needed
   in one step and tries the next step up after 5 s of calm, waiting twice as long each time that fails, so it doesn't
   seesaw. A choice saved in the Graphics menu still wins over the preset.
   The view moved only on the sixty physics steps a second, so at 40 to 45 fps it went 7 cm, 15 cm, 7 cm; it's drawn
   between the last two steps now, on foot and in the buggy: the wobble in walking speed at 45 fps from 31% to 0 (as
   worked out by `--b101test`). `--nosmooth` for the old way. A slow frame is caught up on by at most four physics
   steps, not eight.
   Shaders look their noise up in two pictures (`tex/gnoise.png`, `tex/gfbm.png`, from `tools/tex/gnoise.py`) in place
   of working out up to two dozen layers a pixel, and skip the layers that don't show. On the software renderer here
   that's 3 to 10% less, near the edge of what it can tell apart; it hasn't been timed on a phone.
   The pictures are listed in the project's settings, which an in-game update can't change, so `shade_globals.gd` adds
   them at start-up when the installed APK's settings lack them.
   Fixes: a doorway cut still in hand when its chunk was let go logged an error, stack and all (`Doors._cut_apply`),
   and three more places had the same slip (a freed node put in a typed variable before asking whether it's valid; in
   frontier.gd it also stopped that pass over the raised floors short).
   The APK keeps the debug engine. The release engine does the game's own work 5 to 30% faster, but turns a script
   error like those, which the debug engine logs and steps over, into a crash: worth doing once the script errors
   are cleared. `Game._exit_tree` already frees the spare parts that brought it down on quitting.
   The FPS counter's second line also gives the CPU's time and the rate being held. `--gpubench[=DIR]`, `--cpubench`,
   `--gpusplit` (bench.gd), `--b101test`.

97. Build 102 (guns in hand): Ian, with a screenshot of the Frontier Battle Rifle: "Make guns look perfectly natural in
   hand." The support hand was a clenched fist laid over the side of the gun: build 68's fits, brought back in build 74,
   move a hand off the gun until nothing clips and then close its fingers on air (about 38 guns had every support finger
   at its limit), and gun hands sat beneath or beside their grips. The two things in build 72 are apart now: its hands
   (worked out from each gun's own shape, `data/holds.json`, `tools/hold`) and its reload, where the gun's own magazine
   comes out in the hand, are back; its view (the gun up across the middle, side on, squeezed), which Ian had reverted,
   is not. `Viewmodel._frame` puts every gun where build 101 had it (a handgun up to 5 cm higher where its hands were
   off the bottom of a phone's screen).
   New: all 12 handgun models' grips (`tools/hold/pistol.py`); the support thumb along 30 handguards instead of hooked
   or in the air (`thumbs.py`); a revolver's speed loader held in the fingers; the arms' skin less orange.
   `--b102test`: at rest no hand in any of 54 guns; through a reload 53 of 54 (the Plasma Carbine's fingers touch its
   fore-end as they close, 7 points for one step of 40). The shoulder under a stock, behind the eye, isn't counted.
   Not used any more: grip_fix.json's gun entries (melee's are), `--rltune`, `--rlfix`, `--b74test`.
   (From the same screenshot, build 100: 18 fps with the graphics chip at 35 ms, so that spot is held up by the game's
   own work, about 55 ms a frame, which lowering the resolution won't mend.)

98. Build 103 (frame rate where the game's own work is the slow part): Ian's screenshot in 97, 18 fps with the graphics
   chip at 35 ms, among cattle by Haven 12's door. Measured with `--who` (every node's own work, each frame, with the
   slowest frames taken apart), `--herd` and `--draws` (bench.gd). On this machine, build 102 to 103: script time a frame
   4.8 to 3.3 ms there, 5.4 to 3.6 and 6.0 to 4.1 in Dustwell, 7.2 to 5.1 in a fight with five raiders; the slowest
   frames in the fight from 25-31 ms to 15-22. Not measured on a phone.
   - Creatures measured themselves against every other one about, each step, to keep apart (most of what the cattle cost):
     who's near is looked up four times a second. Those standing about or far off think a few times a second (`_doze`
     in enemy.gd, npc.gd), strolling ones past 18 m move every other step.
   - One new route worked out a step (`Game.path_turn`), and none while where it's going has hardly moved;
     `TownLife.ready_at` and `closest` ask the pieces of the map round a point, not every polygon in it (4-8 ms).
   - `shot_ray` made a list of all the valley's old boxes for every ray: kept, until a piece of the map comes or goes.
   - A piece of the map coming in: loose loot looked through all 5,600 solids twice (`_solids_in`); the shapes shots hit
     are read, sliced and cleaned on the worker thread, 900 triangles a slice, a body each; their files were let go
     from a cache of 24 before their turn (49 pieces are in at once). The collision blocks are made on a worker too.
   - The once-a-second chores take turns; walls you might be stuck in are looked through 200 a frame; the prompt is laid
     out again only when it changes.
   - Holding 30 with the game's work over 20 ms a frame, the world moves in thirty steps a second (`dyn_res._pace`).
   - A shot steps past a hidden piece of the map with all its slices at once (it has five goes; a piece can be 27).
   `--b103test`: the shortcuts give what the long way gives. All 83 tests run: failing are the eight known since build
   100 (b28, b32, b33, b36, b37, b44, b61 twice) and b43's tap on a list, one time in four, as on build 101. Sixteen of
   them run again with the world held at thirty steps: nothing new.

99. Build 104 (from Ian's list: Haven 12, the tents, the items, loot, the Spire):
   - Haven 12: the top of the hill had no ground. The box that takes the old bunker out of the map was also cut out of the
     ground tiles (made from the height map since build 91), so the vents, grass and finds up there hung over a hole. The
     ground is no longer cut by those boxes. The hill's slope came out through the thin wing walls in spikes: it starts
     1.65 m further back, inside walls as deep as that. The two painted roads over the hill go round it, its pool is out
     behind it (tools/terrain/haven_roads.py), nothing grows through the concrete, the odd pole on the apron is gone, and
     the name's on a parapet over the door, where the door's ring hid it.
   - Tents: the old map's six camp tents were two boards sloped the wrong way, a V. Cut out; canvas tents stand there
     (Frontier.OLD_TENTS), and camp drums keep 3 m off a tent.
   - Items: item_kit.gd (lathe, bevelled box, tube, sheet, gear, labels, dents; one worn material), item_hd.gd (what
     each thing is), the old plain shapes in item_models.gd bevelled and merged by the same kit. One draw an item, two
     with glass (they were 2 to 30), kept and shared, drawn to 45 m. Labels: tools/items/labels.py, tex/labels.webp.
     Pictures: tools/items/itemlab.tscn.
   - Loot: more on the old map's tops and by its walls; beside what Frontier built, by the roads and in the open
     (WorldObjects._scatter_land); 367 boxes to search in seven sorts, each with its own finds (STASH).
   - The Spire: the seventh floor's three signs that hung in the air are on boards; the nest's glowing balls are egg sacs
     and hatched husks among resin pillars; its ceiling grid was built up inside the floor above. Plaster ceilings, beams
     and pipes on every floor, the empty halves of two, three, eight and twelve furnished, things to pick up on each.
   - The ground's pebbles were a smooth noise cut off at a level: pale blots like spilt paint. Separate stones now, and
     the gravel showing through the roads darker, its edge broken (terrain.gdshader).
   - The models are worked out on a worker thread as the game loads (ItemModels.warm): up to 12 ms each otherwise.
   Draws, 103 to 104, software renderer: Dustwell street 639 to 611, the square 484 to 443. Tests: the full suite's
   failures are those known since build 100. b41's fungus count and b97's names were brought up to date.
   `--b104test`, `--texts` (every sign on the map against the surface behind it), `--looks=FILE` (pictures from a list).

100. Build 105 (Ian: "almost like a different game": light, textures, people, mouths, physics, sound, rooms):
   - Surfaces: 32 scanned ones (CC0; tools/tex/scans.py) in four texture arrays, 12 for the ground, 20 for what's built.
     surf.gdshaderinc and ground.gdshaderinc; ground, roads, buildings, the vault, the old map's walls and props, town
     rooms (room.gdshader: paper hung on broken plaster) and rock all look them up, two reads in place of up to fifteen
     of noise. The arrays are global shader parameters: an update laid over an older APK adds them in shade_globals.gd.
     Grass and pines are cut-out cards (tools/tex/grass.py, pine.py); the dead trees have their own bark.
   - Light: warmer sun against a cool sky, deeper nights, less orange haze. Rooms are lit from a small sky of their own
     (room_light.gd): brighter from above and the lamps, darker from the floor. A probe gives reflections only (on High
     and Ultra): it replaces the fill light otherwise, and the vault went black.
   - People: 13 sculpted heads (tools/people, from MakeHuman's CC0 assets), 15 shapes each, one draw for skin, mouth,
     teeth, tongue and eyes; skin.gdshader lets light into the skin. face.gd turns the words into sounds and the sounds
     into shapes, lips shutting on m, b and p; eyes look about and at you, blink and squint.
   - Physics: what a thing does comes from the push of the contact (havoc_body.gd): how loud it lands, whether it breaks,
     along what (fracture.gd). Rounds hit where they hit; walls stop a blast; small fast things don't pass through the
     ground (bottles did). The living flinch at the part struck (flinch.gd); the dead fall from the hit, with their own
     speed. The buggy has springs, slides, and leaves the ground. Not a new engine: Jolt still, with firmer settings.
   - Sound: 11 guns and three distant ones from real recordings (tools/sfx/guns.py). soundscape.gd: buses, the echo of the
     room you're in or the hills, muffled through walls, far shots late, wind and rain spread to both sides. Of 212
     effects 205 were mono, and the music: things in the world are placed left and right by where they are; the rest is
     spread in the mixer.
   - Found on the way: the atrium wall in Haven 12 was open above the rooms, and showed a flat grey slab. A crate could
     break in your hands (being carried counted as a blow; fixed before it shipped).
   Tests: `--b105test`; the suite's failures are of those known since build 100 (b28, b33, b36, b37, b44, b61 twice);
   b24 and b32 pass now. b24, b31, b79, b86, b93 were brought up to date with what this build changed. Draws, 104 to
   105, software renderer: Dustwell street 611 to 622, the square 444 to 436, open ground 449 to 464. Time to draw a
   frame there: Dustwell 9-11% more, open ground 12%, the edge of the forest 15%, deep under the pines 38% (cut-out
   needles over each other: the first place to look if a phone drops). Not measured on a phone.

101. Build 106 (Ian: eyes, faces, voices in rooms, the sounds of a fight, grips and guns, light, textures, leaves, grass,
     things in the air):
   - Eyes: the gaze is reckoned from the eye itself, and from the head as it's really held after it has turned
     (HeadLook.posed: outside the skeleton's own pass you get the head as it was before). The iris lies behind a cornea.
     Lashes, brows, skin and hair were calmed and made finer (skin.gdshader, hair.gdshader); eight hats are real shapes (hats.gd).
   - Weapons: every surface by the name of its part (gun_paint.gd), scanned wood and steel, edges rounded by the light and
     worn in patches (gun_bevel.gd, on a worker), chequered grips. HOW GUNS SIT IN THE HANDS IS UNCHANGED (see build 68).
     Sixteen melee weapons have new shapes, in the hand and on the ground; axe, pick and shovel are held as the sledge is;
     the one-handed sit in the hollow of the fist, solved from the finger bones (melee_kit.gd).
   - A fight: fight.gd and 83 sounds (tools/sfx/combat.py): the swing, the blow by weapon and by what it lands on, the
     round by surface, near misses, falls, brass.
   - Voices: a bus of their own. How long a room rings comes from its size and what it's made of (Sabine), how much of it
     you hear from how far off the speaker is, and the first echoes from the walls to your left and right.
   - The ground: photographed grass and leaves; ground_cover.gd lays leaves, fern, twigs, stones and tufts within 20 m of
     you, three draws in all. Pine bark in relief.
   - Rooms: corners shade from the room's own walls (room_ao), stronger lamps and less fill. The sun comes in at the
     windows (window_light.gd): room.gdshader asks of each spot whether it can see the sun through a pane (a spotlight
     with a projector picture lit nothing on the Mobile renderer), shaft.gdshader draws the dust in the beam.
     Nose to a wall its own grain is laid over it again, finer (surf.gdshaderinc).
   - Poly Haven (Ian: "utilize polyhaven textures and assets and models"): 46 scans, 26 MB (tools/scans/polyhaven.py,
     api.polyhaven.com). scans.gd bakes each to one mesh in place of what was built of cylinders and boxes: havoc.gd LOOK,
     item_models.gd LYING and BOX_SCAN, furniture.gd SCAN, melee_kit.gd SCAN, the exploding drums, and in the pines
     fallen trunks, root mounds and stones (flora.gd _deadfall). scan.gdshader fades, dirties, rusts and dusts them. They're
     read on the main thread at the start: read on others, all at once, start-up now and then never finished.
   - Floating: floaters.gd (`--floaters`) looks for pieces that touch nothing; 69 moves went into data/settle.json. What it
     still lists is meant to hang (washing, signs, lamps, a crane's hook).
   Tests: `--b106test`; b68 measures the one-handed weapons as they're seen; b104 lets a scanned item be of four pieces.
   Time to draw a frame against 105, software renderer, best of four visits: the square and open ground level (within 3%),
   deep in the pines 5-10% more, about 4% of it what has fallen there (flora.gd DOWN and its range: the first place to look
   if a phone drops in the forest). Textures held: 68 MB more. A place visited once is no measure: the first look is half as
   slow again. Not measured on a phone.
102. Build 107 (Ian: "focus on 1923. Fix npcs hats and enemies hats, make the water actual water and the boat look like a
   ship not blocky. Fix plain shapes and awnings. Improve textures. Buildings look too bland, add real doors and windows
   and make the story better"):
   - Hats, everywhere: hats.gd `fit()` brings each hat to the measured heads (build 105's are 5 cm narrower than the doll's
     head the hats were made for). Boater, peaked cap and sun hat are new. Spectacles are made to each face
     (HeadHD.spectacles): the old rings sat inside the cheeks. tools/looks/hats.tscn lines everybody up.
   - 1923's clothes (dream_dress.gd, dream_cloth.gdshader): six cuts turned round the skeleton, one mesh and one draw, with
     LODs made at load. `_at_ease` stands them like townspeople. The Wardens: grey suits and no face (HeadHD.faceless).
   - Fronts (dream_facade.gd, facade.gdshader): a window or door is one quad, and the shader finds the reveal, the sashes,
     the blind and the room behind. `style_for` picks a building's dress from its own number. Small trim is its own kit
     (`_fine`), drawn to 62 m. city.gdshader is 1923's materials (stone, setts, flags, paint, papered rooms, marble);
     Dream.KEPT renames the valley's to them.
   - Shops, houses, the Heron and the station's hall: dream_fit.gd. Stock is made once a trade and copied (Kit.stamp).
   - S.S. Constance and the sea: dream_ship.gd, hull.gdshader, sea.gdshader (the ship, wharf and pier are found again in the
     water as boxes; a new thing standing in it needs one too). There's a gangway, and she can be walked over.
   - The ground (tools/dream/gen.py floor_at): it was level with the road, so everyone had walked 15 cm deep in the
     pavements, and 25 in the wharf, since build 52.
   - The Noon Boat (tools/story/story107.mjs, Dream._board and noon_sail): the ward roster's eleven, eight of them already in
     the crowd under their own names, and a third way out. 68 lines voiced (tools/voice/kgen.py).
     Whoever's sent to the ship is moved in the region's own list (main.relocate_npc), or they unload with their old street.
   - Trees: leaf cards round a dark solid heart, three weights. As cards alone they were a third of the plaza's frame.
   Tests: `--b107test` plays the quest to its end; `--dream --sailshots=DIR` pictures it; `--dreamtris` counts triangles;
   `--gpusplit --cut=Tree*,Lawn*` times what each thing costs.
   Time to draw a frame in 1923 against 106, software renderer, best of two visits, seven places: 5% less in all of them
   together. The streets 20% less, the plaza 17% more, the wharf 30% and the pier 70% more (still half the plaza's). Not
   measured on a phone.
103. Build 108, released as 106 (Ian: "Continue building game and improving"). The whole valley walked through and looked at as a
   critic would; what let it down was its buildings: 34 bare boxes, a dark pane in each wall.
   - tools/dress/walls.py finds the old map's walls, windows, doorways, what hangs on them and its roofs, from the collision
     list and the map's own meshes, and writes data/walls.json. Run it again if the old map's files ever change.
   - valley_dress.gd (with valley_front.gdshader): windows (dusty, broken, boarded, kept; lit after dark), side doors, shutters,
     vents, bills, gutters, pipes, water butts, gas bottles, wood, ladders, and roofs that are lived on. Streams as pieces of
     Frontier's ("dress"). Small things are Kit.trim() (drawn to 58 m), flat ones Kit.fronts(). The settlements' shacks,
     the towers' ground floors, the blockhouses, the reactor hall and the plant's wall use it too. Containers: CANS.
   - panel.gdshaderinc: the sheets of a tin wall (laps, screws, rust from the foot) and the pours of a concrete one, over the
     scans, in both building shaders. `whole` in builds.gdshader leaves it out.
   - Bad water (water.gdshader) and bomb glass (shard.gdshader, "trinite").
   - Arriving by fast travel: the screen lifted on the bare land, before the settlement's pieces were up (Old Meridian's floors
     hung in the sky). LoadScreen waits on Frontier.owing().
   - The Spire's 4th and 10th floors: a chair stood in the only doorway to the north rooms.
   - b28, b33, b36, b37, b44 and b61 had failed for weeks: the Spire's was real, the rest were out-of-date checks. All pass.
   Tests: `--b108test`. `--looks` loads with drawing off and skips pictures it has. `--b44test --reachmap` prints the floors.
   Time to draw against 107, software renderer: Dustwell and Saltreach the same, within the noise; about 80 more draws.
104. Build 109, released as 107 (Ian: "Continue"). The rooms. All twenty-one behind the town's doors were one room: the same paper,
   the same plank ceiling, nothing in the middle. A saloon with no bar, a gunsmith with no guns.
   - cell_fit.gd (CellFit), called from Furnish._area before the loose furniture: what each business needs, by the room's number.
     `room()` keeps every piece off the way through, the people, the points and the old map's own pieces, and marks it for
     the walking grid (Furnish.fixed). Set CELLFIT=1 in the environment to print what it wouldn't place, and why.
     `gun()` hangs real guns, merged by material; `scan()` draws a stack of one scan in one go (MultiMesh). Fitted rooms get no
     _aisles or _tables from Furnish.
   - room.gdshader finishes walls, ceilings, floors and mats by STYLE (paper, bunker, workshop, clinic, saloon, hall, mall,
     radio). It knows the room by its place in the row of them, 115 m apart.
   - The room's furnished as the picture comes up (main._furnish_first), not up to a second after.
   - tools/scans/merge.py: one thing out of a scan that holds several, as one mesh with its simpler shapes (case_army, case_wood).
   - People's clothes: the cloth pictures are so dark that they gave back 3 or 4% of the light, and people were black shapes
     at noon. humanoid.gd's `_grimy` and `_tatters` level each by its own average.
   - From the branch `Offshoot`: land is built nearest first, what you've left behind is let go a piece a frame (chunks.gd), and the
     sun's clouds are summed five times a second (heavens.gd). The rest of that branch had been overtaken.
   - Saltreach's square is poured and salted (it wore the walls' plaster). Twigs in the litter lie anyhow (tools/tex/twigs.py).
   Tests: `--area=cells --b109test`; `--area=cells --furntest` for what's cut off. `--looks` in the rooms wants `--area=cells`.

105. Build 110, released as 108 (Ian: "Keep improving"). The ground between things. Past the valley, settlements were sheds put down on
   bare earth: nothing led to a door, nothing leaned on a wall, nothing grew at the foot of one.
   - yards.gd (Yards). `plan` runs at the end of Frontier.layout() and adds "yard" and "trod" pieces: a big thing and a small one
     behind each of the 63 homes (ten kinds: wood, truck, works, hutch, fire, junk, hides, wash, butt, stores), the way from
     each door to the road or the fire, and the strip under the eaves (trodden.gdshader). `_free` keeps yards off roads, doors, ways,
     walls and everything in W.points, npcs and chests. Set YARDS=1 in the environment to print where they went; --noyards leaves them out.
   - Weeds and scrub: `Yards.scrub_data`, on the thread that gets a square of land ready; scrub.gdshader's four leaning cards;
     sixteen of Poly Haven's scanned plants (tools/tex/plant_shots.gd photographs them, tools/tex/scrub.py makes tex/scrub.png).
   - Rubbish in place of leaves round houses (ground_cover.gd; tools/tex/trash.py, tex/trash.png).
   - Ruined walls (Frontier._broken) come down in slopes and bites, with bars sticking out and lumps at their feet; they were
     rows of square posts. Mercy Falls hospital has what's left of an upper storey.
   - Washing hangs in folds.
   - A crash going indoors: Game.load_area replaced the map while Chunks' threads were still reading it. Chunks.halt() waits for them
     first. Anything new on those threads must read its own copies, never Game.region or Game.W.
   Tests: `--b110test`. To try the crash: `--area=cells` many times over.

106. Build 111, released as 109 (Ian: "Go through my game as a critic. Every bit of it. Change what you would"). Everything was looked at with
   `--critic=DIR [--only=a_,b_,c_,d_,e_...]` (critic.gd: a picture of every screen, and the creatures in rows) and `--area=vault
   --vaulttour=DIR [--inside=i]`. The three worst things, in order: the monsters, Haven 12, the menus.
   - Monsters. monster.gd (Monster): husks, the Glow Brute (Chief Engineer Abbott, in what's left of his coverall and his hard hat) and
     Mother Rust, sculpted by tools/people/mkmonsters.py from MakeHuman's body, joints and weights onto our own skeleton (dump_skel.gd
     writes it out), so every animation works on them; monsters_to_res.gd packs them (chars/monsters/*.hd). To make one again:
     mkmonsters.py, webp the pictures, monsters_to_res.gd, --import.
   - fauna.gd `HD`: hounds, stalkers, oxen, boars and Old Tusker (who had been a bull) from the wolf and the bull, sixteen times finer,
     resculpted, painted point by point and given tufts of hair (tools/people/mkbeasts.py, beasts_to_res.gd; hide.gdshader, fur.gdshader).
   - things.gd (Things): the scorpion, the vulture and the drones, from tools/people/mkthings.py (things_to_res.gd). The drones fly
     (hover.gd). Their Muzzle node is where shots come from.
   - .hd files are only in a build because export_presets.cfg says `chars/*.hd`.
   - Enemy: `charge` (boar, tusker) and `radHit` (husks that glow, the brute, the scorpion) were in game.json all along and region.json's
     etypes leave them out, so nothing had ever used them; setup() fills them in. `_special` is the charge and the brute's slam. `big`
     is how much larger than a man it is: stride, reach, and no ragdoll over 1.2.
   - Haven 12. haven_fit.gd (HavenFit, a CellFit): `suit` for each of Furnish.VAULT_ROOMS, `halls` for the corridor and the entrance.
     OLD and CLEARED are the old map's blocks taken out (Game.ERASE: a triangle goes when all of it is inside a box, so the boxes
     start below the floor). Two rooms' kinds were wrong in VAULT_ROOMS. vault.gd's walls are two colours, its floor half-metre tiles.
   - Menus. item_pic.gd (ItemPic): `icon(id)` from tex/icons.webp and data/icons.json (retake: `--critic=DIR --only=icons`, then
     tools/tex/icons.py DIR tex/icons.webp data/icons.json; do it when an item's added), `big` a turning model, `figure` you on STATUS.
     ui_font.gd (UIFont) sets the game's fonts at start-up, so an in-game update carries them. Game.num writes 7, not 7.0. The title
     looks out along the three longest views from where you left off (menu.gd `_pick_views`).
   - 1923's shops: `ItemModels._few`, fifty-odd things that were one parcel.
   - The Hole. khole.gd made again round models of its own (tools/people/mkhole.py, things_to_res.gd, chars/things/*.hd): hole_*.gdshader,
     all of them coloured by hole.gdshaderinc. The doors join up (`_through`: in at one, out at the next but two), the stairs hold you,
     you fall slowly (KHole.PULL, player.gd), the Committee has the three heads its quest always gave it, the Ferryman has no face and
     Mother Hum no features. sfx/o_hole and o_holewhale*: tools/sfx/hole.py. `--khtest` walks through a door and stands on the stairs.
   - 1923. The white haze was a bug: quality.gd put the valley's fog over it whenever the settings were applied, so Dream.FOG had never
     once been seen. dream_station.gd (DreamStation) furnishes Union Station and its platform; compass.gdshader, sunpatch.gdshader. The lawns
     are turf; cityleaf.png's leaves are half the size.
   - The Silver Spur. casino.gd draws from tex/casino.webp (a deck, chips, a wheel, dice, reels: tools/tex/casino.py), read the first time
     you sit down.
   - The dead trees. tools/people/mkdead.py grows five (n0-4 near, f0-4 far; DeadTree.NEAR). tools/trees/scan.gd had missed the ones in
     another bark, so 79 squares of the map still had build 23's board-limbed ones: data/deadtrees.json has all 239 squares now. Their twigs are
     blended, not cut out: cut out, they broke into specks.
   - The scuttler was silver in the sun (shell.gdshader). The quiver trees were black (Weathering.ROCKS).
   Left for Ian to decide: "Pip-Boy", "S.P.E.C.I.A.L." and items such as Stimpak's id come from Fallout; and the war is "two hundred years"
   ago for the Overseer, Sal and Marsh but within Brannock's and Tobias's lifetimes. Both are in recorded lines.
   Time to draw a frame against 108, software renderer: five places in the valley 2% more (least time 0.8 less to 5 more), five in 1923 2% more
   (the station's side 12%), the Hole half as much again, which is still under half of a frame in the valley.
   Tests: `--b111test`, and with `--area=vault`. `--oldhaven` leaves the shelter's rooms unfitted. b28's tumbleweeds are waited for, and any of
   them will do (it had failed one run in three, 108's too). A few tests (b62, b65, b66, b90) print their results and are then slow to quit, as before.
