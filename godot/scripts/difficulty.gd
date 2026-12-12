# Build 41: how hard the valley is. ("Outside Haven 12 there are so many mobs that rush you; make a system where
# certain enemies aren't in early parts of the game and they don't swarm you all at once, and the toughness improves
# as you level up. Implement a difficulty system.")
#  - a setting (Easy, Normal, Hard, Survival): how much they can take and how hard they hit
#  - the worse things come out as you grow: below the level a kind belongs to, the wild sends something lesser in its
#    place (a stalker comes as a hound, a marauder as a raider); the ones a quest puts somewhere are always there
#  - near Haven 12, while you're new to the world, the wild is thinner
#  - they take turns: only so many come at you at once; the rest hang back at a distance, circling, waiting for a gap
#  - and they get tougher with you, a little each level
class_name Difficulty
extends RefCounted

const NAMES := ["Easy", "Normal", "Hard", "Survival"]
const HP := [0.7, 1.0, 1.3, 1.6]
const DMG := [0.6, 1.0, 1.3, 1.65]
const AT_ONCE := [2, 3, 4, 6]
# the level each kind starts turning up in the wild at, and what comes in its place before then
const FROM := {"hound": 1, "raider": 1, "scuttler": 1, "ox": 1, "vulture": 1, "jackal": 1, "boar": 2, "ghoul": 2, "snake": 2,
	"sentry": 3, "scavdrone": 3, "marauder": 4, "radscorp": 4, "tusker": 4, "pyro": 5, "stalker": 5, "sniper": 5, "heavy": 6,
	"glowhusk": 6, "brute": 8, "rustqueen": 9, "warlord": 10, "tollking": 10}
const DOWN := {"boar": "hound", "ghoul": "raider", "snake": "scuttler", "sentry": "raider", "scavdrone": "raider", "marauder": "raider",
	"radscorp": "scuttler", "tusker": "boar", "pyro": "raider", "stalker": "hound", "sniper": "raider", "heavy": "marauder",
	"glowhusk": "ghoul", "brute": "glowhusk", "rustqueen": "radscorp", "warlord": "heavy", "tollking": "heavy"}
const START := Vector2(0.0, 205.0)

static func level() -> int:
	return clampi(int(round(Settings.num("difficulty"))), 0, NAMES.size() - 1)

static func set_level(l: int) -> void:
	Settings.set_num("difficulty", float(clampi(l, 0, NAMES.size() - 1)))

static func name() -> String:
	return NAMES[level()]

# what the wild sends of this kind at your level ("" for nothing at all)
static func gate(type: String) -> String:
	var t := type
	for i in 4:
		if int(FROM.get(t, 1)) <= Game.level:
			return t
		t = String(DOWN.get(t, ""))
		if t == "" or not Game.region.etypes.has(t):
			return ""
	return t

const BOSSES := ["warlord", "tollking", "rustqueen", "brute"]
# a spawn that's just the wild (not a quest's, not someone with a name, not a boss): only these are changed
static func wild(d: Dictionary) -> bool:
	var id := String(d.get("id", ""))
	if d.has("q") or d.has("onStart") or d.has("name") or id.begins_with("q_") or String(d.get("type", "")) in BOSSES:
		return false
	for ch in id:
		if ch >= "0" and ch <= "9":
			return true
	return id == ""

# (build 51: "too many enemies still swarm straight out the vault of haven 12, let's limit this to scuttlers and not
# many of them") round Haven 12's door the wild is scuttlers only, and few: whatever else the old map stood there
# (raiders at the camps by the road, a stalker, boars, vultures) isn't sent at all, and a raid on the Camp of the Door
# is a couple of scuttlers out of the rocks. Quest people and the ones with names are still where the story put them.
const VAULT_R := 150.0
static func near_vault(x: float, z: float) -> bool:
	return Game.area == "world" and Vector2(x - START.x, z - START.y).length() < VAULT_R

# what the wild near the vault sends in place of this one: "scuttler", or "" for nothing
static func vault_gate(d: Dictionary) -> String:
	var t := String(d.get("type", ""))
	if t == "ox":
		return t
	return "scuttler" if t == "scuttler" else ""

# how readily it notices you: near the vault while you're new, one in two of the wild ones is dozing (it only
# notices you close by, and doesn't come running from forty metres). Every one still spawns: quests count them
static func calm(d: Dictionary, idx: int) -> float:
	if not wild(d):
		return 1.0
	if Game.area == "world" and Game.level < 4 and Vector2(float(d.x) - START.x, float(d.z) - START.y).length() < 280.0 and idx % 2 == 1:
		return 0.35
	return 1.0

# how much more it takes and hits than its sheet says
static func hp_mul() -> float:
	return HP[level()] * minf(1.0 + 0.05 * (Game.level - 1), 2.0)

static func dmg_mul() -> float:
	return DMG[level()] * minf(1.0 + 0.035 * (Game.level - 1), 1.8)

static func at_once() -> int:
	return AT_ONCE[level()]
