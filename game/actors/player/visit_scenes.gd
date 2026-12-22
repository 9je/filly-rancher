class_name VisitScenes
extends Node
## LATER VISITS (friends build 2026-12-18; docs/FRIENDS_BUILD_PLAN.md night 2 item 7; take-8
## notes T8F2, T8A1 and PLAN.md's "flock of seagulls" bit). A canon pony's first meeting plays
## where you find her (canon_scenes.gd); a VISIT plays at the ranch, later, once she lives
## there: Fluttershy brings her bunnies, Maud brings Pinkie a rock, Applejack eats the apples.
##
## When one plays: every pony it needs is in one of your pens, each has lived on the ranch for
## `days` days (the day she was first seen in a pen is kept in the story, "visit_seen"), all of
## them have been penned together for `settle` seconds of this session (never the moment you
## close the gate on her), it is DAY, nothing else is on screen (a menu, a talk, another
## scene), and you are within NEAR meters of the host's pen gate. It plays once: the story flag
## "visit_<id>" is set as it starts, so a crash or a skip never replays it.
##
## The scene stands its own actors just outside the host's pen gate, facing out; the game's
## ponies round it are folded away for it (Staging.play's clear_set) and come back after. Held
## Skip skips it as it skips a first meeting; whatever it left in the world is swept up, and you
## get control back where it stood you, facing her pen, the camera behind you.

const CanonScenesScript := preload("res://actors/player/canon_scenes.gd")
const WorldStateScript := preload("res://systems/world_state.gd")
const LayersScript := preload("res://world/collision_layers.gd")

const VISITS := [
	# T8F2: "Would you like to meet my bunnies?" was said in her first meeting and went
	# nowhere. A day later she brings them.
	{"id": &"fluttershy_bunnies", "who": [&"fluttershy"], "host": &"fluttershy",
		"scene": "fluttershy_bunnies", "days": 1, "settle": 20.0},
	# PLAN.md: needs both sisters on the ranch; Maud comes to Pinkie's pen.
	{"id": &"seagulls", "who": [&"pinkiepie", &"maudpie"], "host": &"pinkiepie",
		"scene": "maud_pinkie_seagulls", "days": 0, "settle": 45.0},
	# T8A1: APPLE.MOV is its own scene, at her pen, a day after she moves in.
	{"id": &"applemov", "who": [&"applejack"], "host": &"applejack",
		"scene": "applejack_applemov", "days": 1, "settle": 20.0},
]
## How near her pen's gate you must be (flat meters).
## (6, was 10: N67, "triggered random af": it fired as you passed two pens away. You also have to
## be looking at her pen, _looking_at().)
const NEAR := 6.0
## How often the conditions are read (seconds).
const POLL := 0.5
## Where the scene stands her: this far out of the gate.
const OUT_OF_GATE := 3.2
const SEEN_VAR := "visit_seen"

## A visit is playing.
var busy := false
var _poll := 0.0
## Seconds each visit's ponies have been penned together this session, by visit id.
var _together := {}


static func flag(id: StringName) -> String:
	return "visit_%s" % String(id)


static func entry(id: StringName) -> Dictionary:
	for v: Dictionary in VISITS:
		if v["id"] == id:
			return v
	return {}


## THE RULE, pure (the test drives it): is visit `v` due? `penned` holds the ids in a pen now,
## `seen` the day each was first seen in one, `today` the day now, `together` the seconds the
## visit's ponies have been penned together, `day` whether it is daylight, `near` whether you
## are by the host's pen, `played` whether its flag is set.
static func due(v: Dictionary, penned: Dictionary, seen: Dictionary, today: int, together: float,
		day: bool, near: bool, played: bool) -> bool:
	if played or not day or not near:
		return false
	for who: StringName in v["who"]:
		if not penned.has(who):
			return false
		if today - int(seen.get(String(who), today)) < int(v["days"]):
			return false
	return together >= float(v["settle"])


func _ranch() -> Node:
	return get_tree().current_scene if is_inside_tree() else null


func _physics_process(delta: float) -> void:
	if busy:
		return
	_poll += delta
	if _poll < POLL:
		return
	var dt := _poll
	_poll = 0.0
	var r := _ranch()
	if r == null or not r.has_method("_plot_slots") or not bool(r.get("_interactive")):
		return
	var gs: Object = r.get("_game_state")
	var world: Object = r.get("_world")
	var player := r.get("player") as Node3D
	if gs == null or world == null or player == null:
		return
	var pens := _penned_now(r)
	var gates := {}
	for id: StringName in pens:
		var pen := pens[id] as Pen
		# A pen you are not looking at is out of reach: nothing starts behind your back.
		gates[id] = pen.gate_point() if _looking_at(pen) else pen.gate_point() + Vector3(0, 0, 9999.0)
	var v := check(gs.get("story"), gates, int(world.call("cycle_index")),
		int(world.call("phase")) == WorldStateScript.Phase.DAY, player.global_position, dt, _quiet(r, player))
	if not v.is_empty():
		_play(v, pens[v["host"]])


## ONE READ OF THE CONDITIONS (the test drives it). `gates` is every named pony in a pen now,
## id -> her pen's gate point; `today` the day; `day` whether it is daylight; `you` where you
## are; `dt` the seconds since the last read; `quiet` whether nothing else has the screen.
## Records the day each pony is first seen penned. Returns the visit to play now, its flag
## already set (so it is claimed exactly once), or {}.
func check(story: Story, gates: Dictionary, today: int, day: bool, you: Vector3, dt: float,
		quiet: bool) -> Dictionary:
	if story == null:
		return {}
	var seen: Dictionary = story.get_var(SEEN_VAR, {})
	var grew := false
	for id: StringName in gates:
		if not seen.has(String(id)):
			seen[String(id)] = today
			grew = true
	if grew:
		story.set_var(SEEN_VAR, seen)
	for v: Dictionary in VISITS:
		var all_in := true
		for who: StringName in v["who"]:
			all_in = all_in and gates.has(who)
		_together[v["id"]] = float(_together.get(v["id"], 0.0)) + dt if all_in else 0.0
		if not all_in or not quiet:
			continue
		var g: Vector3 = gates[v["host"]]
		var near := Vector2(g.x - you.x, g.z - you.z).length() <= NEAR
		if due(v, gates, seen, today, float(_together[v["id"]]), day, near, story.has_flag(flag(v["id"]))):
			story.set_flag(flag(v["id"]))
			return v
	return {}


## Every named pony standing in a pen now, id -> her Pen (not one out racing or on the wire).
static func _penned_now(r: Node) -> Dictionary:
	var out := {}
	for slot: Node in r.call("_plot_slots"):
		var pen := slot.call("get_built") as Pen
		if pen == null:
			continue
		for inst: PonyInstance in pen.ponies():
			if inst.is_stock() or bool(r.call("is_racing", inst.uid)):
				continue
			if pen.body_for(inst.uid) == null:
				continue
			out[inst.data_id] = pen
	return out


## Nothing else has the screen: no scene, menu, talk, palace, or first meeting under way.
func _quiet(r: Node, player: Node3D) -> bool:
	if Cinematic.is_playing() or bool(player.get(&"hop_blocked")):
		return false
	var canon := get_parent() as CanonScenesScript
	if canon != null and canon.busy:
		return false
	if bool(r.get("_derpy_opening_on")):
		return false
	var people: Object = r.get("people")
	if people != null and people.has_method("is_talking") and bool(people.call("is_talking")):
		return false
	return player.process_mode != Node.PROCESS_MODE_DISABLED


## Where a visit at `pen` is staged: her spot just out of the gate, and the way out (to you). If
## the ground there climbs or something stands on it, the pen's next side round that is level and
## clear (N67: "player is halfway in a mountain"; south of the second pen the hill starts).
static func stage_of(pen: Pen) -> Array:
	var g := pen.gate_point()
	var out := g - pen.global_position
	out.y = 0.0
	var reach := out.length()
	out = out.normalized() if reach > 0.1 else Vector3(0, 0, 1)
	var best := [g + out * OUT_OF_GATE, out]
	if not pen.is_inside_tree():
		return best
	var low := INF
	for turn: float in [0.0, PI * 0.5, -PI * 0.5, PI]:
		var o := out.rotated(Vector3.UP, turn)
		var spot := pen.global_position + o * (reach + OUT_OF_GATE)
		var off := _roughness(pen, spot, o)
		if off < low - 0.01:
			low = off
			best = [Vector3(spot.x, g.y, spot.z), o]
		if low < 0.35:
			break
	return best


## How unfit the ground is for a scene at `spot` facing `out`: the most any point her actors and
## cameras use stands off the pen's own level, plus a lot for anything solid on it.
static func _roughness(pen: Pen, spot: Vector3, out: Vector3) -> float:
	var space := pen.get_world_3d().direct_space_state
	var side := Vector3(-out.z, 0.0, out.x)
	var most := 0.0
	for p: Vector2 in [Vector2.ZERO, Vector2(2.2, 0), Vector2(4.4, 0), Vector2(6.5, 0),
			Vector2(1, 3.5), Vector2(4, 3.5), Vector2(1, -3.5), Vector2(4, -3.5)]:
		var at := spot + out * p.x + side * p.y
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 30, 0),
			at - Vector3(0, 30, 0), LayersScript.TERRAIN | LayersScript.PROPS))
		if not hit.is_empty():
			most = maxf(most, absf((hit["position"] as Vector3).y - pen.global_position.y))
	return most


## The lens is on her pen (or near enough), so the scene starts from what you were looking at.
static func _looking_at(pen: Pen) -> bool:
	var cam := pen.get_viewport().get_camera_3d() if pen.is_inside_tree() else null
	if cam == null:
		return true
	var to := pen.global_position - cam.global_position
	var fwd := -cam.global_basis.z
	to.y = 0.0
	fwd.y = 0.0
	return fwd.normalized().dot(to.normalized()) > 0.6


func _play(v: Dictionary, pen: Pen) -> void:
	busy = true
	# The hunt and the first meetings hold still while it plays (they wait on canon.busy).
	var canon := get_parent() as CanonScenesScript
	if canon != null:
		canon.busy = true
	var r := _ranch()
	var player := r.get("player") as Node3D
	print("VISIT_TRIGGER %s %d" % [String(v["id"]), Engine.get_process_frames()])
	var before := CanonScenesScript.snapshot(r)
	var st: Array = stage_of(pen)
	var spot: Vector3 = st[0]
	var out: Vector3 = st[1]
	var script := load("res://encounters/visits/%s.gd" % String(v["scene"])) as GDScript
	Staging.skippable = true
	if script != null:
		await script.call("run", r, player, spot, out)
	Staging.skippable = false
	var cleaned := CanonScenesScript.sweep(r, before)
	_hand_back(r, player, pen)
	print("VISIT_DONE %s cleaned=%d %d" % [String(v["id"]), cleaned, Engine.get_process_frames()])
	if canon != null:
		canon.busy = false
	busy = false


## Control back where the scene stood you, facing her pen, the camera behind you.
static func _hand_back(r: Node, player: Node3D, pen: Pen) -> void:
	player.visible = true
	var d := pen.global_position - player.global_position
	d.y = 0.0
	var yaw := atan2(-d.x, -d.z) if d.length() > 0.1 else 0.0
	player.rotation = Vector3.ZERO
	var vis := player.get_node_or_null(^"Visuals") as Node3D
	if vis != null:
		vis.rotation.y = yaw
	if player is CharacterBody3D:
		(player as CharacterBody3D).velocity = Vector3.ZERO
	if player.has_method("reset_tick_blend"):
		player.call("reset_tick_blend")
	var rig := player.get_node_or_null(^"CameraPivot/CameraRig")
	if rig != null and rig.has_method("reset_look"):
		rig.call("reset_look", yaw)
