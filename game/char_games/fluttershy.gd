extends "res://char_games/char_game.gd"
## FLUTTERSHY: gentle with animals, shy. She peeks from her bush at a hurt bunny a way off.
## Pick it up (E) and bring it to her (E). Come close without it and she hides.

const SHY_RADIUS := 4.0
const PICK := 1.8
const GIVE := 2.6

var bunny: Node3D
var bunny_home := Vector3.ZERO
var held := false
var hide_t := 0.0
var shy_radius := SHY_RADIUS


var _set := false


func _init() -> void:
	# Her show can run again when you ask her (E beside her mid-game; char_game.gd G1).
	replayable = true


## Set up on the first frame, once everything is in the tree (positions are real then).
func _process_game(delta: float, dist: float) -> void:
	if not _set:
		_set = true
		_setup()
	super(delta, dist)


func _setup() -> void:
	timeout = 30.0
	show_seconds = 2.5
	# Her corner of open ground: she settles there behind her bush.
	var c := arena(7.0)
	pony_to(c, 3.5)
	var away := c - player.global_position
	away.y = 0.0
	away = away.normalized() if away.length_squared() > 0.01 else Vector3.FORWARD
	# Her bush, between you and her.
	# (The modelled leafy bush, game/assets/models/bush.glb, not a green ball: playtest
	# 2026-12-20 G11.)
	var bush := (BUSH.instantiate() as Node3D)
	bush.name = "ShyBush"
	add_child(bush)
	bush.global_position = open_spot(c - away * 1.1, 0.6, 3.0)
	bush.scale = Vector3.ONE * 0.95
	bush.look_at(bush.global_position + away.cross(Vector3.UP), Vector3.UP)
	ToonStyler.style(bush, &"foliage", {})
	var side := away.cross(Vector3.UP).normalized()
	# The bunny off to one side, in the open, with a clear walk from it to her.
	bunny_home = Vector3.INF
	for sgn: float in [1.0, -1.0, 0.6, -0.6]:
		var b := open_spot(c.lerp(player.global_position, 0.45) + side * 6.0 * sgn, 0.8, 4.0)
		if open_line(b, c):
			bunny_home = b
			break
	if bunny_home == Vector3.INF:
		bunny_home = open_spot(c.lerp(player.global_position, 0.45) + side * 6.0, 0.8, 4.0)
	bunny = CrittersScript.bunny()
	add_child(bunny)
	bunny.global_position = bunny_home
	bunny.rotation.z = 0.35  # lying a little on her side: hurt


const CrittersScript := preload("res://encounters/critters.gd")
const BUSH := preload("res://assets/models/bush.glb")


func demo(_d: float, st: float) -> void:
	if st < 0.05:
		pony_face(bunny_home)
		pony_act(&"sad")
		say("Oh! The poor little thing...")
	pony.set(&"scene_pose", &"look")


## Tumble sniffs at the hurt bunny until you carry it (tumble_helper.gd).
func hint_point() -> Vector3:
	return bunny.global_position if bunny != null and not held else Vector3.INF


func step(delta: float, dist: float) -> void:
	if hide_t > 0.0:
		hide_t -= delta
		if hide_t <= 0.0:
			pony.set(&"scene_pose", &"look")
		return
	if held:
		bunny.global_position = player.global_position + Vector3(0, 1.45, 0)
	if not held and dist <= shy_radius:
		# Too much: she ducks behind her bush.
		pony.set(&"scene_pose", &"cower")
		pony_act(&"startle")
		if misses < 2:
			say("Eep!")
		hide_t = 2.0
		fail()


func can_act() -> bool:
	if hide_t > 0.0:
		return false
	if not held:
		return flat(player.global_position, bunny.global_position) <= PICK
	return flat(player.global_position, pony.global_position) <= GIVE


func act() -> void:
	if not held:
		held = true
		bunny.rotation = Vector3.ZERO
		sound(&"forage_pick", player.global_position)
		return
	held = false
	bunny.global_position = on_ground(pony.global_position.lerp(player.global_position, 0.4))
	pony.set(&"scene_pose", &"")
	say("There, there. You're safe now.")
	win()


func reset_round() -> void:
	# The bunny hops back out of your hooves to where it was.
	held = false
	bunny.global_position = bunny_home
	bunny.rotation.z = 0.35


func make_easier() -> void:
	shy_radius = 2.8


func bot(want_win: bool) -> Dictionary:
	if not _set:
		return {}
	var target := bunny.global_position if not held else pony.global_position
	if want_win:
		return {"to": target, "act": can_act(), "look": pony.global_position + Vector3(0, 0.8, 0)}
	# Wrong: straight up to her, empty-hoofed.
	return {"to": pony.global_position}
