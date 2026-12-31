class_name CanonSpots
extends RefCounted
## WHERE THE CANON PONIES ARE FOUND (friends build, 2026-12-18; docs/FRIENDS_BUILD_PLAN.md
## night 1 item 2). Each pony with a staged scene (encounters/scenes/) stands at one fixed spot
## in the RnL valley from Day 1, one of her, never left to the random draw; walking up to her
## plays her scene once (actors/player/canon_scenes.gd), then she is won over.
##
## A spot is where SHE stands (`spot`, x and z) and `you`, the way from her to where you end
## up standing to talk (the scenes' `you_dir`). Each was picked so the scene's cameras, which
## all sit on one side of the line between you, look over open ground: no walls, water or
## houses in their paths (the scenes' SIGHT_HIDE lines list what they had to fold away).
## Maud's scene takes a bank and a point out on the water instead.
##
## The played-once flag is a story flag, "cine_<id>", so it rides in the save with the rest of
## the story; Derpy's opening (the homestead arrival, played from ranch.gd) uses the same.

const SCENES := {
	# In the Everfree's edge trees, east of her cottage's hill.
	&"fluttershy": {"scene": "fluttershy_hi", "spot": Vector2(94.0, 44.0), "you": Vector2(-1.0, 0.0)},
	# In Sweet Apple Acres' rows, east of the barn.
	&"applejack": {"scene": "applejack_hi", "spot": Vector2(-55.0, 38.0), "you": Vector2(0.71, -0.71)},
	# The riverbank by the windmill (the spot her scene was tuned at).
	&"maudpie": {"scene": "maud_boulder", "spot": Vector2(50.5, -17.5), "water": Vector2(54.0, -12.0)},
	# On her cloud over the square, east of the fountain.
	&"rainbowdash": {"scene": "rainbow_hi", "spot": Vector2(6.0, -6.0), "you": Vector2(-0.71, 0.71)},
	# The quiet lakeshore under the castle, away from town.
	&"octavia": {"scene": "octavia_hi", "spot": Vector2(80.0, -37.0), "you": Vector2(1.0, 0.0)},
	# The open west side of the square by the fountain, room for her stage and a crowd.
	&"trixie": {"scene": "trixie_hi", "spot": Vector2(-8.0, -3.0), "you": Vector2(1.0, 0.0)},
	# Just up the lane from Sugarcube Corner.
	&"pinkiepie": {"scene": "pinkie_hi", "spot": Vector2(-10.6, -16.8), "you": Vector2(0.6, 0.8)},
	# Outside the Carousel Boutique.
	&"rarity": {"scene": "rarity_hi", "spot": Vector2(40.0, 24.0), "you": Vector2(-0.6, -0.8)},
}
const DERPY := &"derpyhooves"

## BIG FINDS, SPACED OUT (owner 2026-12-18): the first day (1-based) each is out in the valley.
## Derpy's is ranch.gd's _derpy_find() (Day 2, the Market).
const DAYS := {
	&"applejack": 1, &"fluttershy": 1,
	&"rarity": 2, &"pinkiepie": 2, &"rainbowdash": 2,
	&"maudpie": 3, &"octavia": 3, &"trixie": 3,
}


static func out_on(id: StringName, cycle: int) -> bool:
	return cycle + 1 >= int(DAYS.get(id, 1))

## Walk up to her inside this (flat metres) and face her, and her scene plays.
const TRIGGER_RADIUS := 6.0
## How square to her you must be: the cosine between your heading and the way to her.
const TRIGGER_FACING := 0.45
## Rainbow naps on a cloud this high over her spot (the scene's own cloud height).
const CLOUD_HEIGHT := 3.0

## Tests and the clip harness can move a spot without editing the table.
static var overrides := {}


static func ids() -> Array:
	return SCENES.keys()


static func has(id: StringName) -> bool:
	return SCENES.has(id)


static func flag(id: StringName) -> String:
	return "cine_%s" % String(id)


static func entry(id: StringName) -> Dictionary:
	var e: Dictionary = SCENES.get(id, {}).duplicate()
	if overrides.has(id):
		e.merge(overrides[id], true)
	return e


## entry(id)["spot"], and nothing copied for it.
static func place_of(id: StringName) -> Vector2:
	return overrides[id]["spot"] if overrides.has(id) and (overrides[id] as Dictionary).has("spot") else SCENES[id]["spot"]


## Her spot on the ground, in the world.
static func spot_of(id: StringName, ground: Callable) -> Vector3:
	var s: Vector2 = entry(id).get("spot", Vector2.ZERO)
	return Vector3(s.x, float(ground.call(s.x, s.y)), s.y)


## The way from her to you (flat, unit).
static func you_dir(id: StringName) -> Vector3:
	var e := entry(id)
	if e.has("water"):
		# Maud: you stand up the bank from her, away from the water (maud_boulder.gd's talk).
		var s: Vector2 = e["spot"]
		var w: Vector2 = e["water"]
		var out := Vector3(w.x - s.x, 0, w.y - s.y).normalized()
		var side := out.cross(Vector3.UP).normalized()
		return -(out * 2.2 + side * 1.6).normalized()
	var y: Vector2 = e.get("you", Vector2(0, 1))
	return Vector3(y.x, 0, y.y).normalized()


## Its script read and made ready on a worker as you walk up (canon_scenes.gd _body_ahead): here it was 15 to 30 ms of the
## film's first frame. Asked again till it is there; then it is kept.
static var _asked := {}
static var _script := {}


static func _file(id: StringName) -> String:
	return "res://encounters/scenes/%s.gd" % String(entry(id)["scene"])


static func read_ahead(id: StringName) -> void:
	const Reader := preload("res://systems/reader.gd")
	if Reader.no_picture or _script.has(id) or not SCENES.has(id):
		return
	var file := _file(id)
	if not _asked.has(id):
		_asked[id] = Reader.ask(file) == OK
	elif _asked[id] and Reader.status(file) == ResourceLoader.THREAD_LOAD_LOADED:
		_script[id] = Reader.take(file)


static func _script_of(id: StringName) -> GDScript:
	if not _script.has(id):
		# (Asked for and not taken yet: what is on its way is waited for, not read a second time.)
		_script[id] = (preload("res://systems/reader.gd")).take(_file(id)) if _asked.get(id, false) else load(_file(id))
	return _script[id]


## Play her scene where she stands. Returns when it is over (or skipped).
static func play(id: StringName, ranch: Node, player: Node3D) -> void:
	var e := entry(id)
	var script := _script_of(id)
	var s: Vector2 = e["spot"]
	if e.has("water"):
		var w: Vector2 = e["water"]
		await script.call("run", ranch, player, Vector3(s.x, 0, s.y), Vector3(w.x, 0, w.y))
	else:
		await script.call("run", ranch, player, Vector3(s.x, 0, s.y), you_dir(id))
