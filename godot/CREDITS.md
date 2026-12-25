# Credits (Godot build)

All third-party assets are free and need no sign-up.

- **People and animations:** Quaternius, CC0 1.0. Universal Base Characters (Standard), Modular Character
  Outfits - Fantasy (Standard) and Universal Animation Library (Standard). Obtained via the GitHub mirrors
  Mesh2Motion/mesh2motion-assets, dtrajko/MoravaEngine, glanderness/BeefTV and dramaclaw/dramaclaw.
  See chars/LICENSE_Quaternius.txt. The extra outfits (Noble, Wizard, Knight cloth), hair styles and the
  second animation library (UAL2) are the same Quaternius CC0 packs, obtained via kirbycope/godot-npc-village.
- **Guns:** Quaternius "Ultimate Guns", CC0 (same models as the WebView build). Build 13's guns (guns/lp_*.glb)
  are the "low-poly guns" from zees-games/zee-dot-weapons, kitbashed from Quaternius's Ultimate Low Poly Guns
  Pack, CC0 (guns/LICENSE-zee-low-poly-guns.txt). The energy weapons and two grenades (guns/bl/) are Kenney's
  Blaster Kit, CC0; the melee tools and blades (guns/ml/) are Kenney's Survival Kit and Weapon Pack, CC0 (licence
  files alongside), both via the same repository. All are repainted in game.
- **Textures, props, sounds and world models:** exported from the WebView build. Their sources and licences are
  listed in assets/CREDITS.txt at the repository root (Poly Haven CC0, Kenney CC0, ambientCG CC0 and others).
- **Furniture and clutter (props/*.glb):** photoscanned models from Poly Haven (CC0), via
  github.com/RazorEdge-wyh/unity-nature-pbr-asset-library, converted and reduced for mobile. The wasteland kit
  (props/wasteland_kit.glb: barrels, crates, pallets, tyres, rubbish) is Quaternius and Kenney (CC0), via the WebView build.
- **The brain in Halcyon's tank** (props/brain.glb): the right-hemisphere cortex surface from
  github.com/lorifranke/shader (MIT licence, Loraine Franke 2022), mirrored for the left and reduced. See
  props/brain_LICENSE.txt.
- **The Silver Spur:** card, chip, dice and shuffle sounds (sfx/k_card*, k_chip*, k_dice, k_shuffle) are Kenney's
  Casino Audio (CC0); the lounge music (sfx/x_lounge*) is Kenney Music Loops (CC0); the room's murmur (sfx/o_crowd)
  is from the Oculus Audio Pack. All via the WebView build; see assets/CREDITS.txt.
- **Scanned surfaces** (tex/ground_*, tex/wall_*, build 105): photographs and measurements of real ones by Poly Haven
  (polyhaven.com) and ambientCG (ambientcg.com), all CC0 1.0, obtained via two CC0 collections on GitHub:
  Papyszoo/cc0-public-domain-textures and petroulacl/fps-asset-kit; put together by tools/tex/scans.py, which lists each.
  The pines (tex/pine.png) were drawn for this game (tools/tex/pine.py). Since build 106 the grass and the leaves, fern
  and twigs on the ground (tex/grass.png, tex/litter.png) are cut from CC0 photographs by ambientCG and TextureCan, and the
  guns' wood and steel (tex/gun_d.png, gun_n.png) from CC0 scans, by way of the same collections (tools/tex/plants.py, gun.py).
- **Scanned things** (props/ph/, build 106): models by Poly Haven (polyhaven.com), all CC0 1.0, from their own site, made
  lighter for a phone by tools/scans/polyhaven.py (with gltfpack, MIT). The loose drums, crates, tyres and tins, loot boxes,
  the axe, pickaxe, spade, sledge and machete, and what has fallen in the woods: machete, sledgehammer_01, picke_dirty_01, rusted_spade_01, wooden_axe, old_tyre, wooden_bucket_01, can_rusted, wooden_crate_02, wooden_crate_01, russian_food_cans_01, metal_jerrycan, metal_jerrycan_green, Barrel_01, Barrel_02, barrel_03, oil_tin, trashbag, ammo_box, metal_toolbox, medical_box, vintage_suitcase, old_military_crate, circuit_board, alarm_clock_01, food_apple_01, small_oil_can_01, Camera_01, vintage_pocket_watch, mantel_clock_01, old_gas_mask, tree_stump_01, tree_stump_02, dead_tree_trunk, dead_tree_trunk_02, namaqualand_boulder_02, namaqualand_boulder_04, namaqualand_boulder_06, concrete_road_barrier_02, covered_car, barrel_stove, portable_generator, cardboard_box_01, metal_trash_can, propane_tank, cement_bag.
- **Weeds, scrub and rubbish** (tex/scrub.png, tex/trash.png, build 110): photographs of Poly Haven's scanned models (CC0 1.0):
  searsia lucida, wild rooibos, othonna, didelta, heliophila, stinkkruid, nettle, dandelion, weed and shrubs; tins, a box, bottles.
  The newspaper and the rag are drawn by tools/tex/trash.py. And in people's yards (props/ph): the wheel rim, hand truck, barrel,
  watering can, buckets, gas bottle, fire pit, basket, jug, planter, broom, hatchet, air conditioner and ladder, same source.
- **People's heads** (chars/heads/, tex/face_*.png, build 105): made from the MakeHuman base mesh, its shape files and
  facial expression units, released CC0 1.0 by the MakeHuman project (github.com/makehumancommunity/makehuman,
  LICENSE.ASSETS.md; copyright holders Data Collection AB, Joel Palmius, Jonas Hauquier). Fitted, painted and packed by
  tools/people/. None of MakeHuman's program code (AGPL) is used.
- **Gunshots** (sfx/pistol, pistol45, revolver, ak, carbine, rifle, sniper, smg, smg2, shotgun, shotgun2 and the _far ones,
  build 105): The Free Firearm Sound Library, CC0 1.0 (opengameart.org/content/the-free-firearm-sound-library), obtained via
  petroulacl/fps-asset-kit on GitHub; cut and levelled by tools/sfx/guns.py.
- **The sounds of a fight** (sfx/m_*, b_*, body_fall*, shell_*, v_effort*, build 106): put together by tools/sfx/combat.py,
  which names each, from CC0 1.0 recordings on OpenGameArt.org, among them "37 hits/punches", "40 wet towel club/pound/hit/
  attack sounds", "12 wet towel hitting/falling/punching floor sounds", "8 wet squish/slurp impacts", "5 break/crunch
  impacts", "35 wooden cracks/hits/destructions", "15 vocal male strain/hurt/pain/jump sounds" (Independent.nu), "Swish -
  bamboo stick weapon swhoshes", "Swishes Sound Pack" and "100 CC0 metal and wood SFX", obtained via
  zuujis-cc0/opengameart-sound-effect* on GitHub, and from petroulacl/fps-asset-kit (CC0).
- **Voices:** generated offline with Piper (github.com/rhasspy/piper, MIT licence) using its "en-us-libritts-high"
  voice from the Piper GitHub release v0.0.2. That voice was trained on LibriTTS (Zen et al., 2019,
  openslr.org/60), CC BY 4.0. Each character speaks with one of its 904 speakers. See tools/voice/.
- **Radio music** (music/), from filmmusic.io under its standard licence (CC BY 4.0: free with attribution), obtained
  via SomeTroglodyte/Additional-Music-Various on GitHub:
  - "Apocalypse Blues", "Sunset Fields", "The Northern Path" by Alexander Nakarada (filmmusic.io)
  - "Horsemen Approach" and "Tavern Brawl" by Alexander Nakarada feat. Kevin MacLeod (filmmusic.io)
  - "Teller of the Tales", "Devonshire Waltz Allegretto", "Grand Dark Waltz Allegro", "Adeste Fideles Waltz",
    "Suonatore di Liuto" by Kevin MacLeod (incompetech.com / filmmusic.io)
  - "Waltz Primordial" by Kevin MacLeod feat. Alexander Nakarada (filmmusic.io)
  Licence: https://filmmusic.io/standard-license
- **Biscuit** (chars/dog/): the "Fox" model from the Khronos glTF Sample Assets (github.com/KhronosGroup/glTF-Sample-Assets):
  low-poly fox by PixelMannen (CC0); rigging and animation by tomkranis on Sketchfab (CC BY 4.0); glTF conversion by
  @AsoboStudio and @scurest. Texture recoloured for this game as a tan mutt.
- **Alarm klaxon** (sfx/alarm.wav) and the boot splash: made for this game (tools inline in the build 17 notes).
- **Player sounds** (sfx/p_hit*, sfx/p_thud*): Kenney's Impact Sounds (CC0), via series-ai/jam-ready-assets on
  GitHub. The grunts (sfx/p_hurt*, p_jump*, p_land1) are voiced with Piper like the characters (see Voices).
- **WMRD radio announcer** (voice/wmrd/, build 57): voiced with Piper like the characters (see Voices), then
  filtered with ffmpeg to sound like a 1920s broadcast (tools/voice/gen.py).
- **Sign lettering** (fonts/, build 32), via the Fontsource packages on npm: Permanent Marker by Font Diner and Rock
  Salt by Font Diner (Apache License 2.0), Special Elite by Astigmatic (Apache License 2.0), Stardos Stencil by Vernon
  Adams (SIL Open Font License 1.1).
- **Creature voices** (sfx/c_*, builds 34 and 66): synthesized for this game (tools/sfx/creaturegen.py), including
  each animal's own attack and bite sounds and the snake's hiss and rattle.
- **Quest cues** (sfx/q_new, q_update, q_done, build 32): plucked-string stingers made for this game
  (tools/sfx/questgen.py).
- **Engine:** Godot Engine 4.5, MIT licence.
- **The husks, the Glow Brute and Mother Rust** (chars/monsters/, build 111): sculpted from the MakeHuman base mesh, its shape files,
  joints and default weights, released CC0 1.0 by the MakeHuman project (github.com/makehumancommunity/makehuman, data only),
  by our own tools/people/mkmonsters.py. None of MakeHuman's program code (AGPL) is used.
- **Hounds, stalkers, oxen, boars and Old Tusker, remade** (chars/fauna/*.hd, build 111): from Quaternius's wolf and bull (below, CC0) by
  our own tools/people/mkbeasts.py.
- **The rad scorpion, the vulture and the drones** (chars/things/, build 111): our own (tools/people/mkthings.py).
- **The Hole, and what lives in it** (chars/things/{whale,jelly,snake,deer,lids,htree,stairs,door,stones,ferry,growth}.hd, tex/petals.png,
  tex/mothwing.png, sfx/o_hole*, build 111), **the valley's dead trees** (chars/things/deadtree.hd, tex/deadtwig.png) and **the Silver Spur's
  cards, chips, wheel, dice and reels** (tex/casino.webp, felt.webp, walnut.webp): made by the project's own code (tools/people/mkhole.py,
  mkdead.py, tools/tex/casino.py, tools/sfx/hole.py).
- **Rye** (Nicole Fally, Sorkin Type) and **Playfair Display** (Claus Eggers Sørensen), in the casino: SIL Open Font Licence 1.1
  (fonts/LICENSE_Rye_OFL.txt, fonts/LICENSE_PlayfairDisplay_OFL.txt).
- **Fonts for the screens** (build 111): Share Tech, copyright 2012 The Share Tech Project Authors (Carrois), SIL Open Font License 1.1,
  cut larger and so renamed "Ashfall Tech" (fonts/ashfall-tech.woff2, tools/tex/uifont.py; it stays under the OFL); Bebas Neue,
  copyright 2019 The Bebas Neue Project Authors (Dharma Type), SIL Open Font License 1.1. Licences beside them in fonts/.
- **Animals** (chars/fauna/: the hounds, dust stalkers and wild ox, build 40): Quaternius "Ultimate Animated Animals",
  CC0 1.0 (chars/fauna/LICENSE_Quaternius_Animals.txt), obtained via Dustyluc123/goblo on GitHub; reskinned in our
  own shader (scripts/fauna.gd).
- **The boars** (chars/fauna/Pig.glb, build 55): the pig from Quaternius "LowPoly Animated Farm Animal Pack", CC0 1.0,
  obtained via gfxfundamentals/threejsfundamentals on GitHub (threejs/resources/models/animals; packed from glTF to
  GLB); recoloured in our shader, with tusks and a bristle crest added in code.
- **Meridian's trees** (props/trees/CommonTree_1..5.glb, build 57): Quaternius "Ultimate Nature Pack", CC0 1.0, obtained
  via Rumpunzel/Strongerholder on GitHub; made over into vertex-coloured meshes in code (scripts/dream_life.gd).
- **The wagon horse** (chars/fauna/Horse.glb, build 57): the horse from Quaternius "LowPoly Animated Farm Animal Pack",
  CC0 1.0, obtained via gfxfundamentals/threejsfundamentals on GitHub (packed from glTF to GLB).
- **Meridian's horses** (chars/fauna/HorseD.glb, build 64): the horse from Quaternius "Ultimate Animated Animals",
  CC0 1.0 (chars/fauna/LICENSE_Quaternius_Animals.txt), obtained via xxfrigorizxx/The-Legacy-Of-Seroka on GitHub
  (_tmp_quaternius_animals/glTF/Horse.gltf); packed by tools/fauna/pack_horse.py, coated, and given bridles, saddles
  and harness in code (scripts/dream_horse.gd).
- **The dream's intrusive thoughts** (voice/thought/, voice/thought_g/, build 64): voiced with Piper like the characters
  (see Voices), with effects of our own (tools/voice/gen.py).
- **Meridian's flowers and hedges** (scripts/dream_flora.gd, build 64): made in code for this game.
- **WMRD's music** (music/the_entertainer_1923.ogg, build 57): "The Entertainer" (Scott Joplin, public domain)
  performed by Kevin MacLeod (incompetech.com), CC BY 4.0, given a gramophone's sound for this game.
- **WMRD's records** (music/wmrd_*.ogg, build 67): "Maple Leaf Rag" (Scott Joplin, 1899), "Alexander's Ragtime
  Band" (Irving Berlin, 1911), "Jeanie with the Light Brown Hair" (Stephen Foster, 1854), "Aloha 'Oe" (Lili'uokalani,
  1878) and "The Butcher's March" (Ryan's Mammoth Collection, 1883), all public domain, played for this game by
  tools/dream/music.py from the scores in the music21 corpus (BSD licence) with synthesized instruments and a gramophone's
  sound; "The Halcyon Waltz" is written for this game.
- **The city's sounds** (sfx/d_whistle, d_tram_bell, d_horn, d_clop, d_chuff, build 57): made for this game
  (tools/sfx/dreamgen.py).
- **The scuttler** (chars/fauna/Crawler.glb, build 69): the Mire Crawler from WaySel's Moonlit Moat
  (github.com/WaySel-org/moonlit-moat), MIT licence (chars/fauna/LICENSE_WaySel_MoonlitMoat_MIT.txt), its own rig and
  idle, walk, attack, hurt and death; repainted in the game as dusty chitin (scripts/shell.gdshader).
- **1923** (build 107): the ship, the fronts, the clothes, the shops, tex/cityleaf.png (tools/tex/cityleaf.py) and the
  harbour's sounds (sfx/d_ship, d_noon, d_lap, d_gull*; tools/sfx/harbour.py) are made by the project's own code. The Noon
  Boat's voices are Kokoro's (Apache 2.0), as the rest are.
