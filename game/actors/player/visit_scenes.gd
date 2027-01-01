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
## IN HER OWN PEN (owner 2026-12-22): a visit that is due is set up in her pen while you are not
## looking (encounters/visits/visit_set.gd: her props, and her at her mark), so there is something
## to see from across the yard, and walking up to it starts the scene. It starts from the game's
## own picture and from her exactly as she stands, and leaves her where she ends. What was set up
## goes when you next look away. Held Skip skips it as it skips a first meeting; whatever it left
## in the world is swept up, and you get control back facing her pen, the camera behind you.

const ReaderScript := preload("res://systems/reader.gd")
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
## A set is put up or taken down only from further off than this, however your back is turned.
const UNSEEN_FROM := 5.0
const SEEN_VAR := "visit_seen"

## A visit is playing.
var busy := false
var _poll := 0.0
## Seconds each visit's ponies have been penned together this session, by visit id.
var _together := {}
## The sets that are up, by visit id (VisitSet).
var _sets := {}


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


## THOSE WHO PLAY IT ARE PUT TOGETHER AS YOU COME NEAR HER PEN, on workers: made in the scene's first frame, Maud and Pinkie
## stopped it for 62 ms (docs/LAG.md). Till they are there it does not begin.
const AHEAD := 24.0
## Visit id -> [[data, model or ""], ...] ordered for it.
var _cast := {}
## The same as the scene names them: [[pony, model or ""], ...].
var _named := {}


func _cast_ready(v: Dictionary, r: Node, pen: Pen, you: Vector3) -> bool:
	if ReaderScript.no_picture:
		return true
	var id: StringName = v["id"]
	var far := Vector2(pen.global_position.x - you.x, pen.global_position.z - you.z).length()
	if far > AHEAD + (8.0 if _cast.has(id) else 0.0):
		_let_cast_go(id)
		return false
	var script := _script_of(v)
	var names: Array = script.call("cast", r) if script.has_method("cast") else []
	# (Who puts her head in at the gate goes by whom you have, and that can change while you stand there.)
	if _named.get(id) != names:
		_let_cast_go(id)
		_named[id] = names
		_cast[id] = names.map(func(who: Array) -> Array: return [load("res://data/ponies/%s.tres" % who[0]), who[1]])
		for one: Array in _cast[id]:
			PonyVisuals.order(one[0], one[1])
	return _bodies_ready(id)


func _bodies_ready(id: StringName) -> bool:
	return _cast[id].all(func(one: Array) -> bool:
		return PonyVisuals.ordered_ready(one[0], one[1]) and PonyVisuals.ordered_painted(one[0], one[1]))


func _let_cast_go(id: StringName) -> void:
	for one: Array in _cast.get(id, []):
		PonyVisuals.cancel_order(one[0], one[1])
	_cast.erase(id)
	_named.erase(id)


func _exit_tree() -> void:
	for id: StringName in _cast.keys():
		_let_cast_go(id)


func _physics_process(delta: float) -> void:
	if busy:
		return
	# (A little paint a tick.)
	for id: StringName in _cast:
		if not _bodies_ready(id):
			break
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
	_tend(r, gs.get("story"), pens, int(world.call("cycle_index")),
		int(world.call("phase")) == WorldStateScript.Phase.DAY, player)
	# And one whose set is not up yet has nothing to show you.
	for e: Dictionary in VISITS:
		var up := Alive.or_null(_sets.get(e["id"])) as VisitSet
		if gates.has(e["host"]) and (up == null or up.played or not _cast_ready(e, r, pens[e["host"]], player.global_position)):
			gates[e["host"]] = pens[e["host"]].gate_point() + Vector3(0, 0, 9999.0)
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
			# (Nor one who is out in a story of her own: visible is false, her pen is not where she is.)
			var body := pen.body_for(inst.uid) as Node3D
			if body == null or body.has_meta(StageActor.AWAY):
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


## SETS UP AND DOWN, out of your sight: each visit that is due but for you being there gets its
## set; one that has played, or whose pony is gone from the pen, loses it. One to a pen.
func _tend(r: Node, story: Story, pens: Dictionary, today: int, day: bool, player: Node3D) -> void:
	if story == null or Cinematic.is_playing():
		return
	for id: StringName in _sets.keys():
		var s := Alive.or_null(_sets[id]) as VisitSet
		if not is_instance_valid(s):
			_sets.erase(id)
			continue
		var there := is_instance_valid(s.pen) and is_instance_valid(s.pony) and s.pen.body_for(s.uid) == s.pony
		var over := s.played or not there
		for who: StringName in entry(id)["who"]:
			over = over or not pens.has(who)
		if over and (not is_instance_valid(s.pen) or unseen(s.pen, player.global_position)):
			if not s.played and there:
				_script_of(entry(id)).call("finish", s)
				s.let_go()
			s.queue_free()
			_sets.erase(id)
			_let_cast_go(id)
	var seen: Dictionary = story.get_var(SEEN_VAR, {})
	for v: Dictionary in VISITS:
		var id: StringName = v["id"]
		if _sets.has(id) or not due(v, pens, seen, today, float(_together.get(id, 0.0)), day, true, story.has_flag(flag(id))):
			continue
		var pen := pens[v["host"]] as Pen
		var taken := false
		for s: VisitSet in _sets.values():
			taken = taken or is_instance_valid(s) and s.pen == pen
		if taken or not unseen(pen, player.global_position):
			continue
		var body: Node3D = null
		var uid: StringName = &""
		for inst: PonyInstance in pen.ponies():
			if inst.data_id == v["host"]:
				body = pen.body_for(inst.uid)
				uid = inst.uid
		if body == null or bool(body.get(&"scene_hold")) or not _loaded(v):
			continue
		_sets[id] = VisitSet.put_up(v, r as Node3D, pen, body, uid)
		print("VISIT_SET %s %d" % [String(id), Engine.get_process_frames()])
		return


## Scene -> its script, once read; and those that were asked for (as CanonSpots.read_ahead: 15 to 30 ms on the spot).
static var _scripts := {}
static var _asked := {}


static func _script_of(v: Dictionary) -> GDScript:
	var file := "res://encounters/visits/%s.gd" % String(v["scene"])
	if not _scripts.has(file):
		_scripts[file] = ReaderScript.take(file) if _asked.get(file, false) else load(file)
	return _scripts[file]


static func _script_read(v: Dictionary) -> bool:
	var file := "res://encounters/visits/%s.gd" % String(v["scene"])
	if ReaderScript.no_picture or _scripts.has(file):
		return true
	if not _asked.has(file):
		_asked[file] = ReaderScript.ask(file) == OK
	return not _asked[file] or not ReaderScript.status(file) == ResourceLoader.THREAD_LOAD_IN_PROGRESS


## Pinkie's other body is read on a worker first: read in the frame it is worn, it is a freeze.
static func _loaded(v: Dictionary) -> bool:
	if not _script_read(v):
		return false
	if v["host"] != &"pinkiepie":
		return true
	if not ReaderScript.no_picture:
		return PonyVisuals.at_hand(load("res://data/ponies/pinkiepie.tres"), CanonScenesScript.SAD_BODY)
	if ResourceLoader.has_cached(CanonScenesScript.SAD_BODY):
		return true
	var st := ReaderScript.status(CanonScenesScript.SAD_BODY)
	if st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		ReaderScript.ask(CanonScenesScript.SAD_BODY)
		return false
	return st != ResourceLoader.THREAD_LOAD_IN_PROGRESS


## Nothing of `pen` is in the picture, and you are not on top of it.
static func unseen(pen: Pen, you: Vector3) -> bool:
	if not pen.is_inside_tree():
		return true
	if Vector2(pen.global_position.x - you.x, pen.global_position.z - you.z).length() < UNSEEN_FROM:
		return false
	var cam := pen.get_viewport().get_camera_3d()
	if cam == null:
		return true
	for x: float in [-4.0, -2.0, 0.0, 2.0, 4.0]:
		for z: float in [-4.0, -2.0, 0.0, 2.0, 4.0]:
			for h: float in [0.0, 1.8]:
				if cam.is_position_in_frustum(pen.global_position + Vector3(x, h, z)):
					return false
	return true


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
	var s := Alive.or_null(_sets[v["id"]]) as VisitSet
	var script := _script_of(v)
	Staging.skippable = true
	await script.call("run", s, player)
	Staging.skippable = false
	script.call("finish", s)
	s.step_out()
	s.played = true
	_let_cast_go(v["id"])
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
