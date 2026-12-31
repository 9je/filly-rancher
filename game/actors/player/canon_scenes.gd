class_name CanonScenes
extends Node
## THE CANON PONIES' SCENES IN THE GAME (friends build 2026-12-18; docs/FRIENDS_BUILD_PLAN.md
## night 1 item 2). Until now the nine staged scenes (encounters/scenes/) only ran in the test
## stage. Here:
##   place_all()  stands each canon pony at her spot (encounters/canon_spots.gd), one of her,
##                from Day 1, unless she is already yours. The spawner's random draw leaves
##                her out (ranch.gd's gate), so she is never also somewhere else.
##   tick()       the hunt hands her here instead of to the trust rules: walk up to her
##                (CanonSpots.TRIGGER_RADIUS) facing her, and her scene plays.
##   after        she is won over exactly as a won encounter is (Hunt._scene_won: she sets off
##                for the pen yard), the story flag "cine_<id>" is set (saved with the story at
##                the next save), and the player, camera, HUD and world are handed back clean:
##                anything the scene left in the world is freed, the player stands where the
##                scene put her, facing the pony, with the camera behind her.
## Skipping: Cinematic's own hold-to-skip (Esc held 1 s, never Space or E; the pill in the corner
## says so), switched on for scenes played here (Staging.skippable).

const LayersScript := preload("res://world/collision_layers.gd")
const CanonSpots := preload("res://encounters/canon_spots.gd")
const CharGamesScript := preload("res://char_games/registry.gd")

## Whose scene ends with her leaving the shot for good. With a game of her own still to play she
## turns up again close by, in front of you (playtest 2026-12-21 N51/N52: "scene triggers no idea
## where she is": she was put at the pen yard, across the valley, and her game was there).
## PINKIE IS MET SAD (owner 2026-12-22: Pinkamena is not a second pony, she is Pinkie when she is
## sad). She stands at her spot with her hair flat; her tea party (char_games/pinkamena.gd) is how
## you meet her and how you win her; then it poofs. Her mailbox scene is not played.
const SAD := &"pinkiepie"
const SAD_BODY := "res://assets/converted/ponies/pinkamena.glb"

const OpenGround := preload("res://world/open_ground.gd")
const GONE_AHEAD := [&"rainbowdash", &"pinkiepie"]

## (pony: Node3D) -> void, the hunt's win.
var win: Callable
var player: Node3D
## A scene is playing: the hunt holds still.
var busy := false
## The props that make her find read before the scene (Rainbow's cloud), by pony id.
var _lures := {}
var _full_said := false

## LATER VISITS (actors/player/visit_scenes.gd): the second scenes, at the ranch, once she
## lives there. Hosted here so the game needs no other wiring; it runs on its own.
const VisitScenesScript := preload("res://actors/player/visit_scenes.gd")
var visits: VisitScenesScript


func _ready() -> void:
	visits = VisitScenesScript.new()
	visits.name = "VisitScenes"
	add_child(visits)


func _ranch() -> Node:
	return get_tree().current_scene if is_inside_tree() else null


func _story() -> Story:
	var r := _ranch()
	var gs: Object = r.get("_game_state") if r != null else null
	return gs.get("story") if gs != null else null


## Is this one of the pinned canon ponies whose scene has not played?
func handles(pony: Node3D) -> bool:
	return pony.has_meta(&"canon_id")


## Stand every canon pony who is not yet yours at her spot. Called once the herd is placed.
## `limit` above 0 stops after that many (the day's new arrivals come out one at a time:
## playtest 2026-12-20 P1, three Mane Six built in the dawn frame froze it for half a second).
## Out today, not won, not standing yet: place_all() places her, next_out() names her.
func _due(r: Node, spawner: Node, owned: Dictionary, story: Object, id: StringName) -> bool:
	if owned.has(id) or (story != null and story.has_flag(CanonSpots.flag(id))):
		return false
	# FLUTTERSHY IS EARNED (owner, 2026-12-22: "it shouldn't be unlocked from the statt"): she comes
	# back to her trees once you have found her in the deep Everfree (world/everfree_story.gd).
	if id == &"fluttershy" and (story == null or not story.has_flag("wood_found")):
		return false
	var w: Object = r.get("_world")
	if w != null and not CanonSpots.out_on(id, int(w.call("cycle_index"))):
		return false
	if r.get_node_or_null(NodePath("Spawner")) != null and _standing(spawner, id):
		return false
	return true


## The model of the next pony place_all() would put out, or "" (ranch.gd _canon_drip loads it
## on a worker thread first: built in the dawn's own frame she was a 118 ms freeze).
func next_model(spawner: Node, owned: Dictionary) -> String:
	var all := due_models(spawner, owned, 1)
	return "" if all.is_empty() else all[0]


## The models of everypony place_all() would put out now (the first `limit` of them; 0 is all).
func due_models(spawner: Node, owned: Dictionary, limit := 0) -> Array[String]:
	var out: Array[String] = []
	var r := _ranch()
	if r == null or spawner == null or not RnlLayout.active:
		return out
	var story := _story()
	for id: StringName in CanonSpots.ids():
		if _due(r, spawner, owned, story, id):
			var data := load("res://data/ponies/%s.tres" % String(id)) as PonyData
			out.append(SAD_BODY if id == SAD else (data.model_path if data != null else ""))
			if limit > 0 and out.size() >= limit:
				break
	return out


func place_all(spawner: Node, owned: Dictionary, limit: int = 0) -> int:
	var r := _ranch()
	if r == null or spawner == null or not RnlLayout.active:
		return 0
	var terrain: Object = r.get("terrain")
	var ground := func(x: float, z: float) -> float:
		return float(terrain.call("height_at", x, z)) if terrain != null else 0.0
	var placed := 0
	var story := _story()
	for id: StringName in CanonSpots.ids():
		if not _due(r, spawner, owned, story, id):
			continue
		var data := load("res://data/ponies/%s.tres" % String(id)) as PonyData
		if data == null:
			continue
		var at := CanonSpots.spot_of(id, ground)
		if id == &"rainbowdash":
			at = _cloud(id, at)
		var pony: CharacterBody3D = spawner.call("spawn_guest", data, {}, at + Vector3(0, 0.3, 0), 0.0,
			SAD_BODY if id == SAD else "")
		if pony == null:
			continue
		pony.name = "Canon_%s" % String(id)
		pony.set_meta(&"canon_id", id)
		pony.set_meta(&"pinned", true)
		pony.set(&"scene_hold", true)
		pony.set(&"trust_engaged", true)
		pony.call("face", CanonSpots.you_dir(id))
		if id == SAD:
			pony.set_meta(&"sad_pinkie", true)
		placed += 1
		if limit > 0 and placed >= limit:
			break
	print("CANON_PLACED %d" % placed)
	return placed


static func _standing(spawner: Node, id: StringName) -> bool:
	for p: Node in spawner.call("get_spawned"):
		if is_instance_valid(p) and p.has_meta(&"canon_id") and StringName(p.get_meta(&"canon_id")) == id:
			return true
	return false


## Rainbow naps on a cloud over the square: a soft white cloud she stands on (it has a body,
## so she rests on it), where the scene's own cloud will be. Returns where she stands.
func _cloud(id: StringName, at: Vector3) -> Vector3:
	var to_you := CanonSpots.you_dir(id)
	var c := Node3D.new()
	c.name = "CanonCloud_%s" % String(id)
	c.set_meta(STAYS, true)
	_ranch().add_child(c)
	c.global_position = at - to_you * 0.6 + Vector3(0, CanonSpots.CLOUD_HEIGHT, 0)
	c.rotation.y = atan2(-to_you.x, -to_you.z)
	var fluff := StandardMaterial3D.new()
	fluff.albedo_color = Color(0.97, 0.98, 1.0)
	fluff.roughness = 1.0
	fluff.emission_enabled = true
	fluff.emission = Color(0.8, 0.84, 0.92)
	fluff.emission_energy_multiplier = 0.55
	for k: Array in [[-0.7, 0.0, 0.0, 0.6], [0.0, 0.12, 0.0, 0.75], [0.75, 0.0, 0.05, 0.6],
			[-0.3, 0.05, 0.45, 0.5], [0.35, 0.05, -0.4, 0.5], [1.25, -0.1, 0.0, 0.4], [-1.25, -0.1, 0.0, 0.42]]:
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = float(k[3])
		sm.height = float(k[3]) * 1.25
		mi.mesh = sm
		mi.material_override = fluff
		c.add_child(mi)
		mi.position = Vector3(float(k[0]), float(k[1]), float(k[2]))
	ToonStyler.style(c, &"prop", {})
	var body := StaticBody3D.new()
	body.collision_layer = LayersScript.PROPS
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.6, 0.3, 1.4)
	shape.shape = box
	body.add_child(shape)
	c.add_child(body)
	body.position = Vector3(0, 0.25, 0)
	_lures[id] = c
	return c.global_position + Vector3(0, 0.45, 0)


## Pinkie's balloons: three on a post where her scene's mailbox stands.
func _balloons(id: StringName, at: Vector3) -> void:
	var to_you := CanonSpots.you_dir(id)
	var pinkie := load("res://encounters/scenes/pinkie_hi.gd") as GDScript
	var post := Node3D.new()
	post.name = "CanonBalloons_%s" % String(id)
	post.set_meta(STAYS, true)
	_ranch().add_child(post)
	post.global_position = at - to_you * 2.0
	var stick := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.09, 0.95, 0.09)
	stick.mesh = pm
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.55, 0.38, 0.25)
	stick.material_override = wood
	post.add_child(stick)
	stick.position.y = 0.475
	var cols: Array = pinkie.get_script_constant_map().get("BALLOON_COLORS", [Color(1, 0.45, 0.75), Color(0.45, 0.75, 1), Color(1, 0.85, 0.35)])
	for i in 3:
		var top := Vector3(-0.22 + i * 0.22, 1.82 + (0.08 if i == 1 else 0.0), -0.1 + i * 0.04)
		var b: Node3D = pinkie.call("_balloon", post, cols[i], Vector3(0, 0.9, 0), top)
		var rest := b.position
		var sw := b.create_tween().set_loops()
		sw.tween_property(b, "position", rest + Vector3(0.04, 0.02, 0), 1.0 + i * 0.13).set_trans(Tween.TRANS_SINE)
		sw.tween_property(b, "position", rest + Vector3(-0.04, 0.0, 0), 1.0 + i * 0.13).set_trans(Tween.TRANS_SINE)
	ToonStyler.style(post, &"prop", {})
	_lures[id] = post


static func on_her_stage(ranch: Node, id: StringName) -> bool:
	if id != &"octavia" or ranch == null:
		return false
	var rec: Variant = ranch.get("_recital")
	return is_instance_valid(rec) and bool((rec as Object).call("cast_out"))


## The scene has its own body of her, and reading and building it was 40 to 90 ms of its first frame: put together on a
## worker as you walk up to her (PonyVisuals.order()), let go again if you walk on.
const AHEAD := 9.0
var _ahead_of: PonyData = null
var _ahead_dist := INF
var _ahead_at := 0
var _waited := 0


func _body_ahead(pony: Node3D, dist: float) -> void:
	if busy or not pony.has_method("get_data") or StringName(pony.get_meta(&"canon_id", &"")) in [&"", SAD]:
		return
	var data := pony.call("get_data") as PonyData
	var now := Engine.get_physics_frames()
	if data == _ahead_of:
		CanonSpots.read_ahead(StringName(pony.get_meta(&"canon_id")))
		_ahead_dist = dist
		_ahead_at = now
		if dist > CanonSpots.TRIGGER_RADIUS + AHEAD + 4.0:
			PonyVisuals.cancel_order(data)
			_ahead_of = null
	elif dist < CanonSpots.TRIGGER_RADIUS + AHEAD and not preload("res://systems/reader.gd").no_picture \
			and (_ahead_of == null or now - _ahead_at > 60 or dist < _ahead_dist - 1.0):
		# (Two of them stand near each other in town: the nearer one's.)
		if _ahead_of != null:
			PonyVisuals.cancel_order(_ahead_of)
		_ahead_of = data
		_ahead_dist = dist
		_ahead_at = now
		PonyVisuals.order(data)


## Something bigger has the day: a story that has you walking past her (the parade), or she is on her stage. Then there is no
## "E Applejack" over her either: pressed, it did nothing (human_days.gd, 2026-12-27).
func held(pony: Node3D) -> bool:
	var r := _ranch()
	return on_her_stage(r, pony.get_meta(&"canon_id", &"")) or r != null and r.has_method("mid_story") and bool(r.call("mid_story"))


## One tick while she is within the hunt's reach. `dist` is flat metres to the player.
func tick(pony: Node3D, dist: float) -> void:
	_body_ahead(pony, dist)
	if busy or dist > CanonSpots.TRIGGER_RADIUS or player == null:
		return
	if bool(player.get(&"hop_blocked")) or Cinematic.is_playing():
		return
	var rg := _ranch()
	# Octavia is on her stage (world/recital.gd): she is not here as well.
	if on_her_stage(rg, pony.get_meta(&"canon_id", &"")):
		return
	# Not over another pony's game (owner 2026-12-24).
	if rg != null and rg.has_method("at_a_game") and bool(rg.call("at_a_game")):
		return
	var story := _story()
	if story != null and not story.has_flag("has_scoop"):
		# The welcome is one bark now and gates nothing: she walked up to a big find before
		# Marigold caught up with her, so the welcome counts as done.
		var rr := _ranch()
		if rr == null or not rr.has_method("finish_arrival"):
			return
		rr.call("finish_arrival")
	# A big find behind a locked gate waits for the gate (naive run 19:30: Applejack's scene
	# played from outside the orchard's fence).
	var r0 := _ranch()
	if r0 != null and r0.has_method("_regions_registry") and r0.has_method("is_region_open"):
		var reg: Variant = r0.call("_regions_registry").call("region_at",
			Vector2(pony.global_position.x, pony.global_position.z))
		if reg != null and not bool(r0.call("is_region_open", reg.id)):
			return
	var to := pony.global_position - player.global_position
	to.y = 0.0
	# (Asked with E she plays whichever way you look.)
	if not pony.has_meta(&"first_turn") and to.length() > 0.5 and _facing(to.normalized()) < CanonSpots.TRIGGER_FACING:
		return
	var r := _ranch()
	if held(pony):
		return
	var beam: Node = player.call("get_magic_beam") if player.has_method("get_magic_beam") else null
	if beam != null and not bool(beam.call("has_follow_room")):
		if not _full_said and r != null and r.has_method("_toast"):
			_full_said = true
			r.call("_toast", "Your line is full. Pen them first.")
		return
	_full_said = false
	# (Her other body is still being put together, if you ran: a moment, not longer.)
	if StringName(pony.get_meta(&"canon_id", &"")) != SAD and pony.has_method("get_data") \
			and not PonyVisuals.at_hand(pony.call("get_data") as PonyData) and _waited < 90:
		_waited += 1
		return
	_waited = 0
	_play(pony)


## Every child of the world now, to tell a scene's leftovers from the game's own after it.
## On a node put under the ranch by something other than the ranch, that outlives any one scene (a pony's own
## game, a visit's set, a night's job): the sweep leaves it to whoever made it.
const STAYS := &"stays"


static func snapshot(world: Node) -> Dictionary:
	var before := {}
	for c in world.get_children():
		before[c.get_instance_id()] = true
	return before


## Free what a scene left in the world since `before`: props, critters, letters, sounds (a
## skipped scene stops before its own clean-up of the effects still in flight). Never a body
## (a pony who walked in meanwhile) or a camera. Returns how many went.
##
## NEVER A NODE THE WORLD ITSELF HOLDS. The ranch builds its stories a few at a time, some of them while the
## Mayor's welcome plays; this freed them and the ranch went on calling them. The editor build prints an
## error for that; the shipped game reads freed memory and dies (owner, 2026-12-24: "crashed after opening
## cutscene").
static func sweep(world: Node, before: Dictionary) -> int:
	var n := 0
	var kept := held_by(world)
	for c in world.get_children():
		if before.has(c.get_instance_id()) or kept.has(c.get_instance_id()) or c.has_meta(STAYS) or c is CharacterBody3D or c is Camera3D:
			continue
		if c is Node3D or c is AudioStreamPlayer or c is AudioStreamPlayer3D:
			c.queue_free()
			n += 1
	return n


## The ids of every object in `world`'s own variables, lists and tables included.
static func held_by(world: Node) -> Dictionary:
	var ids := {}
	for p: Dictionary in world.get_property_list():
		if int(p.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
			continue
		var v: Variant = world.get(p.name)
		var all: Array = [v]
		if v is Array:
			all = v
		elif v is Dictionary:
			all = (v as Dictionary).values()
		for o: Variant in all:
			if typeof(o) == TYPE_OBJECT and is_instance_valid(o):
				ids[(o as Object).get_instance_id()] = true
	return ids


func _facing(to_dir: Vector3) -> float:
	var vis := player.get_node_or_null(^"Visuals") as Node3D
	if vis == null:
		return 1.0
	var fwd := -vis.global_transform.basis.z
	fwd.y = 0.0
	return fwd.normalized().dot(to_dir) if fwd.length_squared() > 0.001 else 1.0


func _play(pony: Node3D) -> void:
	var id: StringName = pony.get_meta(&"canon_id")
	if id == SAD:
		# Straight to her table: the hunt starts her game next frame. The met flag waits for the
		# win (pinkamena.gd): walk off, reload, and she is still sitting there.
		pony.remove_meta(&"canon_id")
		pony.set_meta(&"first_turn", true)
		print("CANON_SAD %s" % String(id))
		return
	busy = true
	var r := _ranch()
	var world := r as Node
	print("CANON_TRIGGER %s %d" % [String(id), Engine.get_process_frames()])
	# What is in the world now: anything new after the scene is the scene's and goes.
	var before := snapshot(world)
	# The wild body steps out of the picture; the scene has its own actor of her.
	pony.visible = false
	pony.process_mode = Node.PROCESS_MODE_DISABLED
	var lure: Node3D = _lures.get(id)
	# The scene builds its own (cloud, mailbox): the lure goes, body and all (its body was in
	# Rainbow's flight path).
	if lure != null and is_instance_valid(lure):
		lure.get_parent().remove_child(lure)
		lure.queue_free()
	var story := _story()
	if story != null:
		story.set_flag(CanonSpots.flag(id))
	# THE SET IS CLEAR even if dressing has since landed on it: anything standing within a
	# couple of metres of her spot or yours is folded away for the scene (the scene's own
	# sight-line clear handles what stands between the cameras and her).
	var terrain: Object = r.get("terrain")
	var gy := func(x: float, z: float) -> float:
		return float(terrain.call("height_at", x, z)) if terrain != null else 0.0
	var at := CanonSpots.spot_of(id, gy)
	var talk := at + CanonSpots.you_dir(id) * 3.6
	var ring: Array[Vector3] = []
	for c: Vector3 in [at, talk]:
		for k in 8:
			var a := TAU * k / 8.0
			ring.append(c + Vector3(cos(a) * 2.4, 0.8, sin(a) * 2.4))
	var keep: Array = [player, pony]
	for path: NodePath in [^"Rnl/Ground", ^"Rnl/Backdrop", ^"Terrain"]:
		var n := r.get_node_or_null(path)
		if n != null:
			keep.append(n)
	var set_hidden := []
	for c: Vector3 in [at, talk]:
		set_hidden.append_array(StageActor.clear_view(world, ring.slice(0 if c == at else 8, 8 if c == at else 16),
			c + Vector3(0, 0.8, 0), keep, 0.2, 12.0))
	var score := get_tree().root.get_node_or_null(^"Music")
	if score != null and score.has_method("scene_dip"):
		score.call("scene_dip", true)
	Staging.skippable = true
	await CanonSpots.play(id, r, player)
	Staging.skippable = false
	if score != null and is_instance_valid(score) and score.has_method("scene_dip"):
		score.call("scene_dip", false)
	StageActor.restore_set(set_hidden)
	if _ahead_of != null:
		PonyVisuals.cancel_order(_ahead_of)  # (Only if the scene had no use for it.)
		_ahead_of = null
	var cleaned := sweep(world, before)
	_lures.erase(id)
	if not is_instance_valid(pony):  # gone while it played
		busy = false
		return
	# Her game wants room, and there is none where she lives: off to a field, in the dark between.
	var field := _field_for(id)
	if field != Vector3.INF and r.has_method("_palace_fade_to"):
		await r.call("_palace_fade_to", 1.0, 0.35)
		if not is_instance_valid(pony) or not is_instance_valid(player):
			r.call("_palace_fade_to", 0.0, 0.35)
			busy = false
			return
		_hand_back(pony, id, field)
		if r.has_method("_toast"):
			r.call("_toast", "Out where there's room")
		r.call("_palace_fade_to", 0.0, 0.6)
	else:
		_hand_back(pony, id)
	print("CANON_DONE %s cleaned=%d %d" % [String(id), cleaned, Engine.get_process_frames()])
	busy = false
	pony.remove_meta(&"canon_id")
	pony.remove_meta(&"pinned")
	pony.set(&"scene_hold", false)
	pony.set(&"trust_engaged", false)
	# A BIG FIND (owner 2026-12-18): the scene is how you meet her; her own game is how you win
	# her. With no canon_id left, the hunt hands her to her char_games game next frame.
	if CharGamesScript.has_game(id):
		pony.set_meta(&"first_turn", true)
		return
	if win.is_valid():
		win.call(pony)


## Open, level ground 7 m from the player with nothing between them, turned well away from `at`
## (where she was last seen) when there is a choice. INF: none.
const POP_UP_DIST := 7.0


func _pop_up_spot(at: Vector3, ground: Callable) -> Vector3:
	var from := player.global_position
	var space := player.get_world_3d().direct_space_state
	var ball := SphereShape3D.new()
	ball.radius = 1.0
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.collision_mask = LayersScript.PROPS | LayersScript.TERRAIN
	var was := at - from
	was.y = 0.0
	for turn: float in [60.0, -60.0, 90.0, -90.0, 35.0, -35.0, 125.0, -125.0, 180.0, 0.0]:
		var way := (was.normalized() if was.length() > 0.5 else Vector3.FORWARD).rotated(Vector3.UP, deg_to_rad(turn))
		var p := from + way * POP_UP_DIST
		p.y = float(ground.call(p.x, p.z))
		if absf(p.y - from.y) > 1.2:
			continue
		q.transform = Transform3D(Basis(), p + Vector3(0, 1.45, 0))
		if not space.intersect_shape(q, 1).is_empty():
			continue
		var ray := PhysicsRayQueryParameters3D.create(from + Vector3(0, 0.9, 0), p + Vector3(0, 0.9, 0),
			LayersScript.PROPS | LayersScript.TERRAIN)
		if space.intersect_ray(ray).is_empty():
			return p
	return Vector3.INF


## The nearest open field for her game, or INF if there is room where she is. One you can walk to: no shut
## region's, level, and not where another find is standing.
const FIELD_ROOM := 7.0


## Her own game's size, never more than FIELD_ROOM.
static func room_for(id: StringName) -> float:
	var r := CharGamesScript.size_of(id)
	return clampf(r - 0.4, 2.5, FIELD_ROOM) if r > 0.0 else FIELD_ROOM


func _field_for(id: StringName) -> Vector3:
	var r := _ranch()
	if r == null or not CharGamesScript.has_game(id) or not OpenGround.ready():
		return Vector3.INF
	var terrain: Object = r.get("terrain")
	var ground := func(x: float, z: float) -> float:
		return float(terrain.call("height_at", x, z)) if terrain != null else 0.0
	var at := CanonSpots.spot_of(id, ground)
	if OpenGround.roomy(at, room_for(id)):
		return Vector3.INF
	var best := Vector3.INF
	for f: Vector2 in OpenGround.FIELDS:
		if OpenGround.room(f.x, f.y) < room_for(id) or OpenGround.kept(f.x, f.y, 2.0):
			continue
		var p := Vector3(f.x, float(ground.call(f.x, f.y)), f.y)
		if best != Vector3.INF and at.distance_to(p) >= at.distance_to(best):
			continue
		if r.has_method("_regions_registry") and r.has_method("is_region_open"):
			var reg: Variant = r.call("_regions_registry").call("region_at", f)
			if reg != null and not bool(r.call("is_region_open", reg.id)):
				continue
		var level := true
		for k in 8:
			var a := TAU * k / 8.0
			level = level and absf(float(ground.call(f.x + cos(a) * 6.0, f.y + sin(a) * 6.0)) - p.y) < 0.9
		if not level or not _built_free(p):
			continue
		var taken := false
		for other: StringName in CanonSpots.ids():
			taken = taken or other != id and CanonSpots.spot_of(other, ground).distance_to(p) < 14.0 \
				and _story() != null and not _story().has_flag(CanonSpots.flag(other))
		if not taken:
			best = p
	return best


## What you have built is not on the map of open ground: the physics knows it.
func _built_free(p: Vector3) -> bool:
	# (A jump, F10, in the first second after a load: she is not here yet. sixteen script errors in the soak, 2026-12-31.)
	if player == null or not player.is_inside_tree():
		return true
	var ball := SphereShape3D.new()
	ball.radius = 5.0
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.collision_mask = LayersScript.PROPS
	q.transform = Transform3D(Basis(), p + Vector3(0, 5.6, 0))
	return player.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## The player where the scene left her, square to the pony, the camera behind her; the pony
## back on the ground at her spot, facing the player.
func _hand_back(pony: Node3D, id: StringName, field := Vector3.INF) -> void:
	var r := _ranch()
	var terrain: Object = r.get("terrain")
	var ground := func(x: float, z: float) -> float:
		return float(terrain.call("height_at", x, z)) if terrain != null else 0.0
	var at := CanonSpots.spot_of(id, ground)
	pony.global_position = at + Vector3(0, 0.15, 0)
	# Rainbow streaks off and Pinkie pops away at the end of theirs: popping back up where the
	# scene began would undo the exit, so they have gone on ahead, to the pen yard.
	var popped := Vector3.INF
	if field != Vector3.INF:
		popped = field
		pony.global_position = field + Vector3(0, 0.15, 0)
		# You come out on the town's side of it, looking in.
		var in_from := (at - field) * Vector3(1, 0, 1)
		var p := field + in_from.normalized() * 5.0
		player.global_position = Vector3(p.x, float(ground.call(p.x, p.z)) + 0.1, p.z)
	elif id in GONE_AHEAD and CharGamesScript.has_game(id):
		popped = _pop_up_spot(at, ground)
		if popped != Vector3.INF:
			pony.global_position = popped + Vector3(0, 0.15, 0)
	elif id in GONE_AHEAD and r.has_method("_pen_yard_spot"):
		var yard: Vector3 = r.call("_pen_yard_spot")
		if yard != Vector3.INF:
			pony.global_position = Vector3(yard.x, float(ground.call(yard.x, yard.z)) + 0.15, yard.z)
	pony.visible = true
	(pony as CollisionObject3D).collision_layer = LayersScript.PONY
	pony.process_mode = Node.PROCESS_MODE_INHERIT
	var d := (popped if popped != Vector3.INF else at) - player.global_position
	d.y = 0.0
	var yaw := atan2(-d.x, -d.z) if d.length() > 0.1 else 0.0
	(player as Node3D).rotation = Vector3.ZERO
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
	if popped != Vector3.INF or not (id in GONE_AHEAD):
		pony.call("face", -d)
