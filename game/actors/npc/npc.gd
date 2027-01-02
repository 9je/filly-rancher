class_name Npc
extends CharacterBody3D
## A STORY CHARACTER IN THE WORLD: her body built from her CharacterDef through the same
## generator and PonyPaint path as every Drifter, a PonyFace on her skeleton, and three
## ways to be: STAND at a spot (turning to face whoever comes close), FOLLOW a target at a
## distance (Tumble), or WALK_TO a point and stand there.
##
## She talks through game/world/people.gd, which owns the conversations; this node only
## acts them out: `act(mood, anim)` sets her face and plays a one-shot or loop clip.

const PonyParts := preload("res://actors/pony/pony_parts.gd")
const BodySpaceScript := preload("res://systems/body_space.gd")
const PonyLodScript := preload("res://actors/pony/pony_lod.gd")
const ToonStylerScript := preload("res://systems/toon_styler.gd")
const PonyPaintScript := preload("res://systems/pony_paint.gd")
const DonorTableScript := preload("res://systems/donor_table.gd")
const GaitScript := preload("res://systems/gait.gd")
const PonyFaceScript := preload("res://actors/pony/pony_face.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const Steps := preload("res://systems/steps.gd")

enum Mode { STAND, FOLLOW, WALK_TO }

## Clips that play once and hand back to standing.
const ONE_SHOTS: Array[StringName] = [&"nod", &"shake", &"rear", &"startle", &"look", &"jump"]
const MOODS := {&"neutral": 0, &"happy": 1, &"sad": 2, &"scared": 3, &"angry": 4, &"blank": 5}

@export var character_id: StringName = &""
@export var face_player_radius := 6.0
@export var follow_distance := 2.6
@export var walk_speed := 1.1
@export var run_speed := 3.4

var def: CharacterDef
var mode: int = Mode.STAND
var follow_target: Node3D
var walk_target := Vector3.ZERO
## A place she will not follow into (OVERHAUL M4: Tumble and the Depot, from Day 4). While
## `shun_radius` > 0, a heel spot inside it is moved to its edge on her side, and she does not
## catch up through it. Nopony says why.
var shun_at := Vector3.ZERO
## THE STARE (OVERHAUL M6, docs/ROT.md): while `staring`, a standing NPC faces `stare_at`
## (the Works) instead of you, unless you come right up to her.
var staring := false
var stare_at := Vector3.ZERO
const STARE_BREAK := 2.5
var shun_radius := 0.0
## Where she stands when STANDing (her spawn point unless moved).
var home := Vector3.ZERO
## Something to look at (the player, usually); null for nothing.
var watch: Node3D
## A clip she holds while standing (sit, sleep, graze, sad): her "pose" for a scene.
var standing_clip: StringName = &"idle"

var _visuals: Node3D
var _anim: AnimationPlayer
var _face: PonyFace
var _one_shot := false
var _yaw := 0.0


func _ready() -> void:
	collision_layer = LayersScript.PONY
	add_to_group(GROUP)
	add_to_group(&"shaded")  # world/character_shade.gd
	BlobShadow.attach(self, 2.0, 1.1)
	collision_mask = LayersScript.PONY_WALKABLE
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.45
	capsule.height = 1.6
	shape.shape = capsule
	shape.position = Vector3(0, 0.8, 0)
	add_child(shape)
	_visuals = Node3D.new()
	_visuals.name = "Visuals"
	add_child(_visuals)
	home = global_position
	# Her facing lives on the body (Visuals), never on this node: a spot's facing arrives as
	# this node's rotation and is moved onto the body, so the watch yaw does not stack on it.
	_yaw = rotation.y
	rotation.y = 0.0
	if character_id != &"":
		setup(load("res://data/characters/%s.tres" % character_id) as CharacterDef)


func setup(d: CharacterDef) -> void:
	def = d
	if def == null or not is_inside_tree():
		return
	for c in _visuals.get_children():
		c.free()
	var c := BootClock.now()
	var look := def.build_look()
	c = BootClock.lap("npc look", c)
	var path := DonorTableScript.model_path(look.donor)
	if not ResourceLoader.exists(path):
		return
	var body := PonyVisuals.plain(path)
	c = BootClock.lap("npc instantiate + hair", c)
	_visuals.add_child(body)
	c = BootClock.lap("npc add body", c)
	# HER HEAD IS PART OF HER (PS8 item 34): the capsule stops at 1.6 m and her head stands
	# higher and forward of it, so a crosshair on her face found nothing. An aim-only box
	# round her head and neck, in her body's own space so it turns and scales with her;
	# nothing that moves her ever queries areas.
	var aim := Area3D.new()
	aim.name = "AimHead"
	aim.collision_layer = LayersScript.PONY
	aim.collision_mask = 0
	aim.monitoring = false
	var box := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.7, 0.85, 0.95)
	box.shape = bs
	box.position = Vector3(0.0, 1.55, -0.55)
	aim.add_child(box)
	body.add_child(aim)
	PonyLodScript.apply(body)
	c = BootClock.lap("npc lod", c)
	PonyPaintScript.apply(body, look)
	BootClock.lap("npc paint", c)
	_visuals.scale = PonyPaintScript.body_shape(look)
	_anim = body.get_node_or_null(^"AnimationPlayer") as AnimationPlayer
	if _anim != null:
		_anim.animation_finished.connect(_on_clip_finished)
	var sks := body.find_children("*", "Skeleton3D", true, false)
	if not sks.is_empty():
		# The body may already wear one (PonyVisuals.build gives every pony a face).
		_face = (sks[0] as Skeleton3D).get_node_or_null(^"Face") as PonyFace
		if _face == null:
			_face = PonyFaceScript.new()
			_face.name = "Face"
			(sks[0] as Skeleton3D).add_child(_face)
		if def.never_blinks:
			_face.blink_interval = Vector2(9999.0, 9999.0)
	_play(&"idle")


## Fix a prop (a hat, goggles, a satchel) to one of her bones, at `offset` in her model's
## space from that bone's rest position. Returns the prop, or null.
func attach_prop(model_path: String, bone_name: String, offset: Vector3,
		rot_deg: Vector3 = Vector3.ZERO, s: float = 1.0) -> Node3D:
	if not ResourceLoader.exists(model_path) or _visuals.get_child_count() == 0:
		return null
	var sks := _visuals.get_child(0).find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return null
	var sk: Skeleton3D = sks[0]
	var bone := sk.find_bone(bone_name)
	if bone < 0:
		return null
	var attach := BoneAttachment3D.new()
	attach.bone_name = sk.get_bone_name(bone)
	attach.bone_idx = bone
	sk.add_child(attach)
	var prop: Node3D = (load(model_path) as PackedScene).instantiate()
	attach.add_child(prop)
	ToonStyler.style(prop, &"prop", {})
	var basis := Basis.from_euler(rot_deg * (PI / 180.0)).scaled(Vector3.ONE * s)
	prop.global_transform = _visuals.global_transform * Transform3D(basis, offset)
	return prop


## Build her from a CharacterDef made in code (a generated Collector or steward).
func setup_generated(d: CharacterDef) -> void:
	setup(d)


func face() -> PonyFace:
	return _face


func get_animation_player() -> AnimationPlayer:
	return _anim


## Act a line: set her mood and play `anim` (a one-shot returns to standing).
func act(mood: StringName, anim: StringName = &"") -> void:
	if _face != null:
		_face.mood = MOODS.get(mood, 0)
	if anim != &"" and _anim != null and _anim.has_animation(anim):
		_one_shot = anim in ONE_SHOTS
		_anim.play(anim, 0.2)
		_anim.speed_scale = 1.0


## Her mouth says a recorded line (ui/bark.gd), with her real lips if her body has them; then her
## everyday face is back.
func talk(env: PackedFloat32Array) -> void:
	var body := _visuals.get_child(0) if _visuals != null and _visuals.get_child_count() > 0 else null
	if body == null or env.is_empty():
		return
	var act := PonyActing.attach(body)
	if not act.has_face():
		act.drop()
		return
	act.express(&"happy")
	act.say_line(env)
	_talk_until = Time.get_ticks_msec() + int(env.size() * 1000.0 / PonyActing.ENV_RATE) + 500
	# (On the face itself: a scene of hers takes it off, and a timer went on holding on to it. "Lambda capture was freed".)
	act.create_tween().tween_callback(func() -> void:
		if Time.get_ticks_msec() >= _talk_until and not has_meta(&"in_scene"):
			act.drop()).set_delay(env.size() / PonyActing.ENV_RATE + 0.6)


var _talk_until := 0


## Talking: the jaw follows `amount` (0..1) from the babble voice.
func set_talking(on: bool, amount: float = 0.0) -> void:
	if _face != null:
		_face.talking = on
		_face.talk_amount = amount if on else 0.0
	if _anim != null and not _one_shot and velocity.length() < 0.2:
		if on and _anim.has_animation(&"talk"):
			# Stopped to talk: the settle ladder (systems/gait_blend.gd) does not walk over it.
			_gait_blend.reset()
			_play(&"talk")
		elif not on and _anim.current_animation == &"talk":
			_play(standing_clip)


## Every townspony, for the push apart below.
const GROUP := &"townsfolk"
## TWO TOWNSFOLK NEVER SHARE A SPOT (owner playtest 2026-10-25: "the 2 talking ponies are
## stuck inside each other"). They do not collide with one another (PONY_WALKABLE has no
## PONY bit, so a crowd at the Depot cannot jam), so each steps out of any other's
## SEPARATION m with a push that grows as they close.
const SEPARATION := 1.7
const SEPARATION_PUSH := 2.2
## AND OUT OF SOMEONE STANDING IN HER (FS3.3; bot frames 2026-11-05: the player stood half
## inside Old Fennel). Every body wears a narrow upright capsule in the middle of a pony two
## metres long, so they can rest overlapping. A townspony steps out of the player, or a wild
## pony, that has come to rest within STANDING_SPACE, and NEVER out of the way of one that is
## moving: pushed along a walker's heading she was herded into the Market wall and blocked
## the road (two reverted attempts; test_find_market).
const STANDING_SPACE := 1.3
const STILL_SPEED := 0.4


## The push away from every other townspony inside SEPARATION, flat.
func _separation() -> Vector3:
	var push := Vector3.ZERO
	for other: Node in get_tree().get_nodes_in_group(GROUP):
		if other == self or not (other is Node3D) or not (other as Node3D).is_visible_in_tree():
			continue
		var away := global_position - (other as Node3D).global_position
		away.y = 0.0
		var d := away.length()
		if d >= SEPARATION:
			continue
		if d < 0.01:
			# Exactly on top of each other: part along a direction their names decide.
			away = Vector3(1, 0, 0).rotated(Vector3.UP, float(hash(name) % 628) / 100.0)
			d = 0.01
		push += away.normalized() * (1.0 - d / SEPARATION) * SEPARATION_PUSH
	return push


## The room she makes for everyone who is not a townspony: the player or a wild pony at rest
## in her, and (following) BodySpace. Unlike _separation() this never moves her spot for good;
## see _yield. Far from the camera nobody is standing in her, so no shape query is spent.
func _room_push() -> Vector3:
	if not is_inside_tree():
		return Vector3.ZERO
	var push := Vector3.ZERO
	# Standing beside you, she is not shoved off as you step up to talk (N17), short of being
	# walked right into.
	if attended():
		return _player_keep_out(_beside_you()) + _path_push(PATH_CLOSE)
	if not _far:
		push += _space_push()
	# Following (Tumble at her heels): she makes room like a pony does (systems/body_space.gd).
	push += _player_keep_out()
	push += _path_push(PATH_SEE)
	if mode == Mode.FOLLOW:
		push += BodySpaceScript.push_on(self)
	elif BodySpaceScript.has_zone(&"talk"):
		# Standing or walking to a spot she is weightless, so her push is the talk's keep-out
		# zone alone (PS1 item 10): she steps out of a conversation she is not in.
		push += BodySpaceScript.push_on(self)
	return push


## (You stopped beside her, or came out of a door there: her head was in yours for as long as you stood. Soak, 2027-01-01. At
## once as you step up to her she still stays where she is.)
const REST_ROOM := 1.3
const REST_SECONDS := 0.5
var _rest_t := 0.0


func _beside_you() -> float:
	var goes: Variant = watch.get("velocity") if watch != null and is_instance_valid(watch) else null
	_rest_t = _rest_t + get_physics_process_delta_time() if goes is Vector3 and _flat(goes).length() < STILL_SPEED else 0.0
	return REST_ROOM if _rest_t > REST_SECONDS else 0.75


## NEVER INSIDE THE PLAYER (OVERHAUL M2 fresh-eyes review #2: "Marigold is inside the
## player", companions stacked on her). Whatever her mode, within PLAYER_KEEP_OUT of the
## player she is pushed straight out, harder the deeper she is.
const PLAYER_KEEP_OUT := 1.4
const PLAYER_KEEP_OUT_PUSH := 4.0
const IN_YOU := 0.62


func _player_keep_out(keep := PLAYER_KEEP_OUT) -> Vector3:
	if watch == null or not is_instance_valid(watch):
		return Vector3.ZERO
	var away := global_position - watch.global_position
	away.y = 0.0
	var d := away.length()
	if d >= keep:
		return Vector3.ZERO
	if d < 0.01:
		away = Vector3(1, 0, 0).rotated(Vector3.UP, float(hash(name) % 628) / 100.0)
		d = 0.01
	var hard := (1.0 - d / keep) * PLAYER_KEEP_OUT_PUSH
	# Right in you (she caught you up as you stopped, or came down from a jump there): out at once, not at a stroll. It
	# took her two or three seconds, six days out of ten (human_days.gd, 2026-12-25).
	if d < IN_YOU:
		hard = maxf(hard, 3.2)
	return away.normalized() * hard


## OUT OF YOUR WAY (playtest 2026-12-26: "first pony standing in way still"; filmed: Marigold outside Sunny Acres on the
## first morning, and nothing to do but walk round her). All of the above answers somepony who has stopped; whoever
## walked on into her stood against her for as long as he pushed. Now she steps out of the line he is walking, ACROSS
## it, never along it (along it she was herded into the Market's wall), to the side she is on already if there is room
## there. Near enough by then to be talked to, so coming up to her to talk is as it was.
const PATH_SEE := 2.3
const PATH_CLOSE := 1.3
const PATH_HALF := 1.05
const PATH_PUSH := 4.0
var _path_side := 0.0
var _path_t := 0.0


## Which way the player is going, or wants to with something against him (the keys held); ZERO: nowhere.
func _player_way() -> Vector3:
	if watch == null or not is_instance_valid(watch):
		return Vector3.ZERO
	var body := watch as CharacterBody3D
	if body == null:
		return Vector3.ZERO
	var v := _flat(body.velocity)
	if v.length() > 1.5:
		return v.normalized()
	if body.has_method("_movement_basis") and body.is_physics_processing():
		var keys := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		if keys.length() > 0.3:
			var b: Basis = body.call("_movement_basis")
			return _flat(b.x * keys.x + b.z * keys.y).normalized()
	return Vector3.ZERO


func _path_push(see: float) -> Vector3:
	_path_t = maxf(0.0, _path_t - get_physics_process_delta_time())
	if watch == null or not is_instance_valid(watch) or global_position.distance_squared_to(watch.global_position) > see * see + 1.2:
		return Vector3.ZERO
	var way := _player_way()
	var off := _flat(global_position - watch.global_position)
	var along := off.dot(way)
	if way == Vector3.ZERO or along <= 0.0 or along > see:
		return Vector3.ZERO
	var across := way.cross(Vector3.UP).normalized()
	var beside := off.dot(across)
	if absf(beside) >= PATH_HALF:
		return Vector3.ZERO
	if _path_t <= 0.0 or _path_side == 0.0:
		_path_side = 1.0 if beside >= 0.0 else -1.0
		var space := get_world_3d().direct_space_state
		var from := global_position + Vector3.UP * 0.8
		if _ray_room(space, from, across * _path_side, 1.8) < 1.8:
			if _ray_room(space, from, across * -_path_side, 2.6) < 2.6:
				_path_side = 0.0
				return Vector3.ZERO
			_path_side = -_path_side
	_path_t = 0.8
	return across * _path_side * PATH_PUSH


## How far the player or a wild pony has moved her off her spot. It grows while someone stands
## in her and runs back out at YIELD_RETURN m/s once nobody does, so she makes room and then goes
## back (review 2026-11-06: moving `home` itself walked Old Fennel off her talk spot for good).
var _yield := Vector3.ZERO
const YIELD_RETURN := 0.5


func _enter_tree() -> void:
	BodySpaceScript.join(self)


func _exit_tree() -> void:
	BodySpaceScript.leave(self)


## Her footprint for BodySpace: a townspony standing at her spot is a fixed thing ponies walk
## round (weight 0); a companion on the move gives way like anyone (weight 1).
func body_footprint() -> Dictionary:
	if not is_visible_in_tree():
		return {}
	return BodySpaceScript.default_footprint(self, 1.0 if mode == Mode.FOLLOW else 0.0)


## The step out of a player or wild pony at rest inside STANDING_SPACE.
func _space_push() -> Vector3:
	var space := get_world_3d().direct_space_state
	if space == null:
		return Vector3.ZERO
	var q := PhysicsShapeQueryParameters3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = STANDING_SPACE
	q.shape = sphere
	q.transform = Transform3D(Basis(), global_position + Vector3(0, 0.6, 0))
	q.collision_mask = LayersScript.PLAYER | LayersScript.PONY
	q.exclude = [get_rid()]
	var push := Vector3.ZERO
	for hit: Dictionary in space.intersect_shape(q, 8):
		var body := hit.get("collider") as CharacterBody3D
		if body == null or body.is_in_group(GROUP) or not body.is_visible_in_tree():
			continue
		if Vector2(body.velocity.x, body.velocity.z).length() > STILL_SPEED:
			continue
		var away := global_position - body.global_position
		away.y = 0.0
		var d := away.length()
		if d >= STANDING_SPACE:
			continue
		if d < 0.01:
			away = Vector3(1, 0, 0).rotated(Vector3.UP, float(hash(name) % 628) / 100.0)
			d = 0.01
		push += away.normalized() * (1.0 - d / STANDING_SPACE) * SEPARATION_PUSH
	return push


func set_mode_stand(at: Vector3 = Vector3.INF) -> void:
	mode = Mode.STAND
	if at != Vector3.INF:
		home = at
		_yield = Vector3.ZERO


## NOT NOSE TO THE WALL (P9 item 69: two townsponies by a house wall, a Collector into a tree
## trunk, standing there for good). Arrived at her spot, if a wall, fence or trunk is within
## NOSE_ROOM ahead of her she turns to the most open of eight directions instead.
const NOSE_ROOM := 1.1


func _face_open() -> void:
	if not is_inside_tree():
		return
	var space := get_world_3d().direct_space_state
	var from := global_position + Vector3.UP * 0.8
	var ahead := Vector3(-sin(_yaw), 0.0, -cos(_yaw))
	if _ray_room(space, from, ahead, NOSE_ROOM) >= NOSE_ROOM:
		return
	var best := _yaw
	var room := -1.0
	for k in 8:
		var yaw := _yaw + PI + (float(k) - 3.5) * TAU / 8.0
		var r := _ray_room(space, from, Vector3(-sin(yaw), 0.0, -cos(yaw)), 4.0)
		if r > room:
			room = r
			best = yaw
	_yaw = best


func _ray_room(space: PhysicsDirectSpaceState3D, from: Vector3, dir: Vector3, reach: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * reach)
	q.exclude = [get_rid()]
	q.collision_mask = LayersScript.PROPS
	var hit := space.intersect_ray(q)
	return reach if hit.is_empty() else from.distance_to(hit.position)


func set_mode_follow(target: Node3D) -> void:
	mode = Mode.FOLLOW
	follow_target = target


func set_mode_walk_to(at: Vector3) -> void:
	mode = Mode.WALK_TO
	walk_target = at
	walk_route.clear()
	hurry = 0.0


## How fast she goes on this walk, when a stroll will not do (off the ground of a pony's game). The next walk is a stroll again.
var hurry := 0.0


## WALK A ROUTE, ONE POINT AFTER ANOTHER (playtest 2026-11-10 items 9 and 51: Marigold walked
## a straight line at a room past the doorway and stood nose to the wall beside it). The last
## point is where she stands.
var walk_route: Array[Vector3] = []


func set_mode_walk_route(points: Array[Vector3]) -> void:
	if points.is_empty():
		return
	mode = Mode.WALK_TO
	walk_target = points[0]
	walk_route = points.slice(1)
	hurry = 0.0


func is_walking_to() -> bool:
	return mode == Mode.WALK_TO


var _rescue_check := 0.5

## SHE HOLDS STILL WHILE SHE IS TALKED TO (playtest 2026-12-07 item 22: "Tumble moving too
## much while reading it, at one point just spinning around and can't read"). Following, her
## heel spot was placed off the camera, and in a conversation the camera keeps the speaker in
## frame: she moved, the camera reframed, the spot moved, round and round, with her line
## riding on her. Set by People for the length of a talk; she stands and faces the player.
var hold_still := false


const HELD_OFF := 0.35
const HELD_SECONDS := 0.8
const BESIDE := 2.2
const CROWDED_SECONDS := 1.5
var _held_off := 0.0
var _crowded := 0.0

## Two heads and a hand's breadth between them; and once she has it she does not creep.
const TALK_APART := 1.85
const TALK_SLACK := 0.12
var _stepping_back := false


func _talk_room() -> Vector3:
	if watch == null or not is_instance_valid(watch):
		return Vector3.ZERO
	var away := _flat(global_position - watch.global_position)
	var short := TALK_APART - away.length()
	_stepping_back = short > (0.02 if _stepping_back else TALK_SLACK) and absf(global_position.y - watch.global_position.y) < 1.5
	if not _stepping_back or away.length() < 0.01:
		return Vector3.ZERO
	# (With a wall at her back, or a drop, along it.)
	var space := get_world_3d().direct_space_state
	for turn: float in [0.0, 0.7, -0.7, 1.4, -1.4]:
		var way := away.normalized().rotated(Vector3.UP, turn)
		var room := 0.6 + short
		if _ray_room(space, global_position + Vector3.UP * 0.8, way, room) >= room and _floor_at(space, global_position + way * (0.3 + short)):
			return way * clampf(short * 4.0, 0.3, 1.2)
	return Vector3.ZERO


## In your talk with somepony else she stood between the lens and you to its end (soak, 2027-01-01: 10 s of one). One way out is looked
## for, all of it free, and that one is kept for the whole talk; with none she stands. (Asked anew each step, in a lane or on a ledge
## she paced from side to side to the end of it: review, the same day.)
enum Shot { NEW, GOING, OUT, STAYS }
const SHOT_CLEAR := 0.95
const SHOT_SECONDS := 2.5
var _shot := Shot.NEW
var _shot_way := Vector3.ZERO
var _shot_left := 0.0
var _shot_t := 0.0


func _out_of_the_shot(delta: float) -> Vector3:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if _shot == Shot.STAYS or mode != Mode.FOLLOW or cam == null or watch == null or not is_instance_valid(watch):
		return Vector3.ZERO
	if _shot == Shot.GOING:
		_shot_left -= maxf(0.0, _flat(velocity).dot(_shot_way)) * delta
		_shot_t += delta
		if _shot_left > 0.0 and _shot_t < SHOT_SECONDS:
			return _shot_way * 1.2
		_shot = Shot.OUT if _shot_left <= 0.0 else Shot.STAYS
		return Vector3.ZERO
	if not FollowScript.blocks(global_position, cam.global_position, watch.global_position):
		return Vector3.ZERO
	var near := FollowScript.aside(global_position, cam.global_position, watch.global_position)
	var off := absf(near.dot(_flat(global_position - watch.global_position)))
	for way: Vector3 in [near, -near]:
		# (The lens has come round after her: on the way she went, or not at all.)
		if _shot == Shot.OUT and way.dot(_shot_way) < 0.3:
			continue
		var far := SHOT_CLEAR - off if way == near else SHOT_CLEAR + off
		if _way_free(way, far):
			_shot = Shot.GOING
			_shot_way = way
			_shot_left = far
			_shot_t = 0.0
			return way * 1.2
	_shot = Shot.STAYS
	return Vector3.ZERO


## Nothing in the way for `far` and her own width, and ground under all of it.
func _way_free(way: Vector3, far: float) -> bool:
	var space := get_world_3d().direct_space_state
	for up: float in [0.35, 0.8]:
		if _ray_room(space, global_position + Vector3.UP * up, way, far + 0.5) < far + 0.5:
			return false
	for k in range(1, ceili((far + 0.3) / 0.3) + 1):
		if not _floor_at(space, global_position + way * minf(k * 0.3, far + 0.3)):
			return false
	return true


func _floor_at(space: PhysicsDirectSpaceState3D, at: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.6, at + Vector3.DOWN * 0.6, collision_mask, [get_rid()])
	return not space.intersect_ray(q).is_empty()


## FELL THROUGH THE WORLD (naive run 2026-12-18, seed 3: a townspony dropped through a gap in
## the valley mesh, and the compass to her read 118 km by the time she was needed). Below this
## she is set back on the ground at her spot (or, following, beside who she follows).
const FALL_RESCUE_Y := -25.0


func _fall_rescue() -> void:
	if global_position.y > FALL_RESCUE_Y or not is_inside_tree():
		return
	var at := home
	if mode == Mode.FOLLOW and follow_target != null and is_instance_valid(follow_target):
		at = (follow_target as Node3D).global_position
	# The factory and the jobs' rooms are built 160 m down: beside you, or in her own place there, she has not fallen.
	# (Tumble followed you into the factory and was put on its roof twice a second. The long gate, 2026-12-25.)
	if global_position.y > at.y - 25.0:
		return
	var space := get_world_3d().direct_space_state
	# (Down there from under the roof, not from above it.)
	var up := 80.0 if at.y > FALL_RESCUE_Y else 1.5
	var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, up, 0), at + Vector3(0, -120, 0))
	q.exclude = [get_rid()]
	var hit := space.intersect_ray(q)
	var y: float = (hit["position"] as Vector3).y if not hit.is_empty() else at.y
	global_position = Vector3(at.x, y + 0.3, at.z)
	velocity = Vector3.ZERO
	push_warning("NPC_FALL_RESCUE %s -> %s" % [name, global_position])


var _settled_at := Vector3.INF


## SOMEBODY ELSE HAD HER (a scene that stops her own steps, set_physics_process(false)): what she was in the middle of is over. A jump
## went on along its old arc when she was let go again, from wherever she had been stood (review, 2027-01-01). The pause menu is no scene.
var _stepped := -1


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		_taken_back()
	elif what == NOTIFICATION_UNPAUSED and _stepped >= 0:
		_stepped = Engine.get_physics_frames()


func _taken_back() -> void:
	if _stepped >= 0 and Engine.get_physics_frames() - _stepped > 2:
		_leap_t = -1.0
		_turn_v = 0.0
		_aside_t = 0.0
		_stepped = -1


func _physics_process(delta: float) -> void:
	_taken_back()
	_stepped = Engine.get_physics_frames()
	# Never trapped in a building (PT2): checked twice a second, see Building.rescue_body.
	# (Not in the middle of a jump: where that comes down is looked at before it.)
	_rescue_check -= delta
	if _rescue_check <= 0.0 and _leap_t < 0.0:
		_rescue_check = 0.5
		if Building.rescue_body(self) and watch != null and is_instance_valid(watch):
			_not_into_you()
		_fall_rescue()
	# Far from the camera her face and mane springs rest (see _update_far).
	_far_t -= delta
	if _far_t <= 0.0:
		_far_t = 0.5
		_update_far()
	if _leaping(delta):
		return
	var desired := Vector3.ZERO
	var aside_was := _aside_t
	match mode:
		Mode.FOLLOW:
			if elsewhere.is_valid() and bool(elsewhere.call()):
				_was_elsewhere = true
			elif follow_target != null and is_instance_valid(follow_target) and _waiting_outside(delta):
				pass
			elif hold_still:
				# (Held for a talk she cannot go: she took that for a fence and jumped, again and again. Soak, 2027-01-01.)
				_follow_was = Vector3.INF
			elif follow_target != null and is_instance_valid(follow_target):
				desired = _follow_step(delta)
				if _leap_t >= 0.0:
					# (Off she goes: one more line of this, and her standing clip lay over the jump for all of it.)
					return
		Mode.WALK_TO:
			var to2 := walk_target - global_position
			to2.y = 0.0
			if to2.length() > 0.3:
				desired = to2.normalized() * (walk_speed if hurry <= walk_speed else hurry if not walk_route.is_empty() else minf(hurry, walk_speed + to2.length() * 2.0))
			elif not walk_route.is_empty():
				walk_target = walk_route.pop_front()
			else:
				set_mode_stand(walk_target)
				_face_open()
		Mode.STAND:
			var back := home + _yield - global_position
			back.y = 0.0
			# (Back once nobody has been in her for a while, and not a step in for every step out.)
			if back.length() > 0.6 and _crowded <= 0.0:
				desired = back.normalized() * walk_speed
	# (Nobody told her to step aside this time: a game, a walk or a talk has her, and she goes nose first.)
	if _aside_t == aside_was:
		_aside_t = 0.0
	var goal := desired
	_crowded = maxf(0.0, _crowded - delta)
	var apart := _separation()
	if apart.length_squared() > 0.0004:
		desired += apart
		if mode == Mode.STAND:
			# Her spot moves with her, so two who were sent to one place settle side by side.
			home += apart * delta
	var room := _room_push()
	if room.length_squared() > 0.0004:
		desired += room
		if mode == Mode.STAND:
			_yield += room * delta
			_crowded = CROWDED_SECONDS
	else:
		_yield = _yield.move_toward(Vector3.ZERO, YIELD_RETURN * delta)
	# UP TO WHOEVER IS ON HER SPOT IS THERE (rule_body.gd, 2026-12-31: she shook on the spot): what she keeps clear of holds her off
	# as hard as she makes for it, and never lets her there. Then she stands, for good if she was sent, for a while at your heels.
	# (Not while you walk on: at your heels it made a stop and a start of every step past somepony. Nor when she shows you the way,
	# nor with you in her: then she has to get out of it.)
	var you_go := mode == Mode.FOLLOW and (lead_to != Vector3.INF or follow_target != null and is_instance_valid(follow_target) \
			and "velocity" in follow_target and _flat(follow_target.get("velocity")).length() > 0.4)
	var in_her := watch != null and is_instance_valid(watch) and _flat(watch.global_position - global_position).length() < 0.9
	if you_go or in_her:
		_held_off = 0.0
	elif goal != Vector3.ZERO and desired.length() < goal.length() * HELD_OFF:
		_held_off = HELD_SECONDS
		if mode == Mode.WALK_TO and _flat(walk_target - global_position).length() < BESIDE:
			if walk_route.is_empty():
				set_mode_stand(global_position)
				_face_open()
			else:
				walk_target = walk_route.pop_front()
				_held_off = 0.0
	_held_off = maxf(0.0, _held_off - delta)
	if _held_off > 0.0:
		goal = Vector3.ZERO
		desired = Vector3.ZERO
	if not is_on_floor():
		velocity += get_gravity() * delta
	if hold_still:
		# In a conversation: nothing moves her (see hold_still), but for a step back at its start when you came up so close that her
		# head was in yours (rule_overlap.gd, 2026-12-31).
		desired = _talk_room() + _out_of_the_shot(delta)
	else:
		_shot = Shot.NEW
	# Quick off the mark when she is keeping up with somepony fast.
	var accel := maxf(ACCEL, desired.length() * 3.0)
	var h := Vector3(velocity.x, 0, velocity.z)
	# (And off it: with her walk's brakes she was 8 m on from a run behind you before she had slowed, and came at you as you
	# stopped. rule_tumble.gd, 2026-12-31.)
	if mode == Mode.FOLLOW and h.length() > maxf(desired.length(), walk_speed):
		accel = maxf(accel, BRAKES)
	h = h.move_toward(desired, accel * delta)
	velocity.x = h.x
	velocity.z = h.z
	# Standing at home on solid ground: nothing for move_and_slide to resolve.
	# (Set down somewhere else by a scene she is not at rest yet, whatever the last step said: the Mayor hung 13 cm
	# over the grass through her whole welcome.)
	if _settled and global_position.distance_squared_to(_settled_at) > 0.0001:
		_settled = false
	if desired != Vector3.ZERO or velocity.length_squared() > 0.0001 or not is_on_floor() or not _settled:
		move_and_slide()
		_settled = not Steps.off_a_back(self, delta) and desired == Vector3.ZERO and velocity.length_squared() < 0.0001 and is_on_floor()
		_settled_at = global_position
	# (She backs off with her eyes on you.)
	# (Nudged aside she steps aside, and does not turn about for it either.)
	if not hold_still:
		_turn_as_she_goes(goal, desired, delta)
	else:
		_turn_v = 0.0
		_turn(Vector3.ZERO, delta)
	_animate()



## SHE WAITS OUTSIDE (owner playtest 2026-12-20: Tumble "in the way"). A companion with
## `waits_outdoors` does not follow the player in under a roof (a house, a tent, a shop): while
## there is a roof over the player she stands where she is, and picks up following again when
## the player comes back out. Checked a few times a second (a ray straight up from the player
## hitting PROPS; tree crowns are CANOPY, so a tree is not a roof).
var waits_outdoors := false
const ROOF_CHECK_S := 0.3
const ROOF_REACH := 9.0
var _roof_t := 0.0
var _roofed := false


func _waiting_outside(delta: float) -> bool:
	if not waits_outdoors:
		return false
	_roof_t -= delta
	if _roof_t <= 0.0:
		_roof_t = ROOF_CHECK_S
		var at := (follow_target as Node3D).global_position
		var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.0, at + Vector3.UP * ROOF_REACH)
		q.collision_mask = LayersScript.PROPS
		var ex: Array[RID] = [get_rid()]
		if follow_target is CollisionObject3D:
			ex.append((follow_target as CollisionObject3D).get_rid())
		q.exclude = ex
		_roofed = not get_world_3d().direct_space_state.intersect_ray(q).is_empty()
	return _roofed


const FollowScript := preload("res://actors/npc/companion_follow.gd")
var _follow := FollowScript.new()
const ACCEL := 6.0
const BRAKES := 40.0
## A jump over what is in her way (a fence, a kerb): seconds and height of the arc.
const LEAP_SECONDS := 0.55
const LEAP_HEIGHT := 1.5
## Never faster over it than she runs (watch/rule_tumble.gd, 2026-12-31: a jump may be 14 m, and in LEAP_SECONDS that was
## 25 m/s, in plain view: "a teleporting mess").
const LEAP_SPEED := 11.0
const LEAP_BY := 4.5
const LEAP_SPEED_BY := 5.2
var _leap_secs := LEAP_SECONDS
var _leap_t := -1.0
var _leap_from := Vector3.ZERO
var _leap_at := Vector3.ZERO
var _leap_last := Vector3.ZERO
var _follow_was := Vector3.INF
var _lost_t := 0.0
var _lost_best := INF
const LOST_SECONDS := 4.0


## A pen built where you both stood put both of you out at the same place by its wall (soak, 2027-01-01): she comes out a little further on.
func _not_into_you() -> void:
	var you := watch.global_position
	var off := _flat(global_position - you)
	if off.length() >= REST_ROOM or absf(global_position.y - you.y) > 2.0:
		return
	var way := off.normalized() if off.length() > 0.1 else Vector3.BACK
	var space := get_world_3d().direct_space_state
	for turn: float in [0.0, 0.8, -0.8, 1.6, -1.6, 2.4, -2.4, PI]:
		var at := you + way.rotated(Vector3.UP, turn) * FollowScript.LAND_OFF
		at.y = global_position.y
		# (Over a fence she would be shut in there, or out.)
		var open := [0.35, 0.8, 1.6].all(func(up: float) -> bool:
			return _ray_room(space, Vector3(you.x, at.y + up, you.z), (at - you).slide(Vector3.UP).normalized(), FollowScript.LAND_OFF + 0.4) >= FollowScript.LAND_OFF + 0.4)
		if open and _clear_at(at) and _floor_at(space, at):
			global_position = at
			return


## Is somepony trying to look at or talk to her: near, not rushing, and she is on the screen.
func attended() -> bool:
	if mode != Mode.FOLLOW or follow_target == null or not is_instance_valid(follow_target):
		return false
	var gap := _flat(follow_target.global_position - global_position).length()
	# (In a door she is in the way, settled or not.)
	return _follow.settled and gap < FollowScript.START and not BodySpaceScript.in_a_door(global_position)


## "FOLLOW ME!" (2026-12-22: Tumble called it and then stood still). While `lead_to` is set she
## runs LEAD_AHEAD in front of the player toward it, and waits there, hopping, until he comes.
## Left behind (LEAD_LOST) she comes back for him first; blocked, she follows like always for a bit.
var lead_to := Vector3.INF
const LEAD_AHEAD := 5.5
const LEAD_BACK := 4.5
const LEAD_LOST := 11.0
const LEAD_NEAR := 5.0
const LEAD_HOP_SECONDS := 3.5
var _lead_back := false
var _lead_off := 0.0
var _lead_stall := 0.0
var _lead_hop := 0.0
## BESIDE THE LINE, NOT ON IT (playtest 2026-12-26, "first pony standing in way still"; filmed: she led you to the first
## pony and stood between you and her, hiding all of it). One side till it is walled off.
const LEAD_LANE := 2.0
var _lead_side := 1.0
var _lane_t := 0.0


## The side with room for her, `at` the player's and `dir` the way they go.
func _pick_lane(at: Vector3, dir: Vector3, delta: float) -> void:
	_lane_t -= delta
	if _lane_t > 0.0:
		return
	_lane_t = 0.5
	var space := get_world_3d().direct_space_state
	var from := at + dir * 3.0 + Vector3.UP * 0.8
	var across := dir.cross(Vector3.UP)
	if _ray_room(space, from, across * _lead_side, LEAD_LANE + 0.8) < LEAD_LANE + 0.8 \
			and _ray_room(space, from, across * -_lead_side, LEAD_LANE + 0.8) >= LEAD_LANE + 0.8:
		_lead_side = -_lead_side


## Where she leads from here: ahead of a player at `at` and to one side, or INF (he is as good as there).
func lead_spot(at: Vector3) -> Vector3:
	if lead_to == Vector3.INF:
		return Vector3.INF
	var to := _flat(lead_to - at)
	var stop := 1.5
	if shun_radius > 0.0 and _flat(lead_to - shun_at).length() < shun_radius:
		stop = shun_radius + 1.0
	if to.length() < maxf(LEAD_NEAR, stop + 1.5):
		return Vector3.INF
	var dir := to.normalized()
	return at + dir * minf(LEAD_AHEAD, to.length() - stop) + dir.cross(Vector3.UP) * LEAD_LANE * _lead_side


func _lead_step(me: Vector3, at: Vector3, vel: Vector3, delta: float) -> Vector3:
	_lead_off -= delta
	if lead_to != Vector3.INF and is_inside_tree():
		_pick_lane(at, _flat(lead_to - at).normalized(), delta)
	var spot := lead_spot(at)
	if spot == Vector3.INF or _lead_off > 0.0:
		return Vector3.INF
	var gap := _flat(at - me).length()
	# (Back is where she pulls up at your heels, 3.4 m: at 3.0 she was only since she ran on past it.)
	_lead_back = gap > LEAD_LOST or (_lead_back and gap > LEAD_BACK)
	if _lead_back:
		return Vector3.INF
	var to := _flat(spot - me)
	if to.length() < 0.6 or (vel.length() < 0.5 and to.length() < 1.2):
		_lead_stall = 0.0
		_lead_hop -= delta
		if _lead_hop <= 0.0:
			_lead_hop = LEAD_HOP_SECONDS
			act(&"happy", &"jump")
		return Vector3.ZERO
	_lead_hop = minf(_lead_hop, 1.0)
	var speed := minf(clampf(vel.length() + 1.4, 3.0, FollowScript.TOP), to.length() * 3.0)
	_lead_stall = _lead_stall + delta if _flat(velocity).length() < speed * 0.25 else 0.0
	if _lead_stall > 1.2:
		_lead_stall = 0.0
		_lead_off = 4.0
	return to.normalized() * speed


## HE IS IN ANOTHER PLACE (the deep Everfree, the caves: ranch.gd in_another_place()). She used to run
## at him all the while, up against the hill, and came at him full tilt as he walked out (owner
## 2026-12-24). Now she waits; when he is back she is near by, to one side, and trots over.
var elsewhere := Callable()
var _was_elsewhere := false
var _easy_t := 0.0
const EASY_SECONDS := 5.0
const EASY_PACE := 3.4


func come_back(at: Vector3) -> void:
	_follow = FollowScript.new()
	_follow_was = Vector3.INF
	_lost_t = 0.0
	_lost_best = INF
	_leap_t = -1.0
	_easy_t = EASY_SECONDS
	velocity = Vector3.ZERO
	# (Near by already: she stays where she is, unless that is on top of him.)
	var off := _flat(at - global_position).length()
	if off < 7.0 and off > FollowScript.LAND_OFF:
		return
	for r: float in [8.0, 10.0, 13.0]:
		for k in 12:
			var p := at + Vector3(cos(k * TAU / 12.0), 0, sin(k * TAU / 12.0)) * r
			var down := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 3.0, p + Vector3.DOWN * 3.0, LayersScript.TERRAIN)
			var hit := get_world_3d().direct_space_state.intersect_ray(down)
			if hit.is_empty():
				continue
			p.y = (hit.position as Vector3).y
			if absf(p.y - at.y) < 1.6 and not _seen(p) and _clear_at(p + Vector3(0, 0.1, 0)):
				global_position = p + Vector3(0, 0.1, 0)
				return


## One tick of following (actors/npc/companion_follow.gd has the rules). Returns her velocity.
func _follow_step(delta: float) -> Vector3:
	var at := follow_target.global_position
	if _was_elsewhere:
		_was_elsewhere = false
		come_back(at)
	_easy_t = maxf(_easy_t - delta, 0.0)
	var body := follow_target as CharacterBody3D
	var vel := _flat(body.velocity) if body != null else Vector3.ZERO
	if body == null or body.is_on_floor():
		_follow.land(at)
	else:
		_follow.mark_air(at)
	var me := global_position
	var gap := _flat(at - me).length()
	if shun_radius > 0.0 and _flat(at - shun_at).length() < shun_radius + 1.0:
		var edge := shun_edge(me, shun_at, shun_radius)
		var out := _flat(edge - me)
		return out.normalized() * minf(walk_speed * 1.4, out.length() * 2.0) if out.length() > 0.4 else Vector3.ZERO
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	# Lost: far behind, or some way behind and no nearer for a while.
	if gap < _lost_best - 1.0 or gap < 10.0:
		_lost_best = gap
		_lost_t = 0.0
	if gap > 12.0:
		_lost_t += delta
		if _lost_t > (0.5 if gap > FollowScript.FAR else LOST_SECONDS) and not _seen(me):
			var on := _follow.rejoin(at, _seen)
			if on != Vector3.INF and _clear_at(on):
				global_position = on + Vector3(0, 0.1, 0)
				_lost_t = 0.0
				_lost_best = INF
				_follow_was = Vector3.INF
	var lead := _lead_step(me, at, vel, delta)
	if lead != Vector3.INF:
		return lead
	var aim := _follow.aim(me, at, _steady_way(vel, delta))
	if aim == Vector3.INF:
		_follow_was = Vector3.INF
		return _aside(me, cam, at, delta)
	_aside_t = 0.0
	var to := _flat(aim - me)
	var speed := FollowScript.pace(gap, vel.length())
	if _easy_t > 0.0:
		speed = minf(speed, maxf(EASY_PACE, vel.length()))
	if gap < FollowScript.START:
		speed = minf(speed, to.length() * 3.0)
	var moved := _flat(me - _follow_was).length() / maxf(delta, 0.0001) if _follow_was != Vector3.INF else speed
	_follow_was = me
	if _follow.stalled(to.length(), moved, speed, delta):
		var land := _follow.leap_to(me, at, func(p: Vector3) -> bool: return _clear_at(p + Vector3(0, 0.1, 0)))
		if land != Vector3.INF:
			_start_leap(land)
	# (You push at a wall: she is in her place beside you, and stays in it till it is a step away. On its very point she went on and
	# off every frame, toward it and round to you.)
	# (And only then: as you dawdled on or turned about, her place went with you, and she stood and set off again after it. By where you
	# are, not by how your legs go.)
	var went := _flat(at - _you_were).length() / maxf(delta, 0.0001) if _you_were != Vector3.INF else 0.0
	_you_were = at
	_you_went = lerpf(_you_went, minf(went, 20.0), 1.0 - exp(-delta / 0.15))
	_in_place = _you_went < 0.3 and gap < FollowScript.START and to.length() < (IN_PLACE_OUT if _in_place else IN_PLACE)
	if _in_place:
		return Vector3.ZERO
	# (Beside you she goes along with you, and mends her place as she goes. By the place alone she stopped whenever a turn of yours
	# brought it to her, and set off after it again.)
	var along := Vector3.ZERO
	if gap < FollowScript.START and vel.length() > 0.6:
		var way := _your_way.normalized()
		along = way * minf(vel.length(), _you_went) * ALONG
		# (Nor back for it, as you turn to her side: you are on your way past her.)
		var back := -to.dot(way)
		if back > 0.0 and back < BACK_FOR_IT and _you_went > 0.3:
			to += way * back
	var go := to.normalized() * speed if to.length() > 0.05 else Vector3.ZERO
	return (go + along).limit_length(maxf(speed, along.length()))


const ALONG := 0.6
const BACK_FOR_IT := 1.4


const IN_PLACE := 0.15
const IN_PLACE_OUT := 0.5
var _in_place := false
var _you_were := Vector3.INF
var _you_went := 0.0


## YOUR WAY WITHOUT THE WIGGLE: her place is beside where you are heading, two meters out, so every turn of yours threw it about and her
## after it (soak, 2027-01-01: goal 65 degrees round from one frame to the next, her body 8 to 14). As fast as you go, where you have gone
## this last third of a second; at a stroll, where a wiggle of hers would show more, two thirds.
const WAY_SECONDS := 0.35
var _your_way := Vector3.ZERO


func _steady_way(vel: Vector3, delta: float) -> Vector3:
	var going := vel.length()
	if going > 0.6:
		_your_way = _your_way.lerp(vel / going, 1.0 - exp(-delta / (WAY_SECONDS * clampf(3.0 / going, 1.0, 2.0)))) if _your_way.length() > 0.1 else vel / going
	return _your_way.normalized() * going if _your_way.length() > 0.1 else vel


## Settled, and right between the lens and you: a step to one side, and to that side till she is out of it, with her eyes on you. (The
## lens going round by her, she was told left and right in turn and spun between them, 10 degrees in a frame: soak, 2027-01-01.)
const IN_SHOT_SECONDS := 0.2
var _aside_t := 0.0
var _aside_way := Vector3.ZERO


func _aside(me: Vector3, cam: Camera3D, at: Vector3, delta: float) -> Vector3:
	if cam == null or not FollowScript.blocks(me, cam.global_position, at):
		_aside_t = 0.0
		return Vector3.ZERO
	_aside_t += delta
	var way := FollowScript.aside(me, cam.global_position, at)
	if _aside_t <= IN_SHOT_SECONDS:
		_aside_way = way
		return Vector3.ZERO
	_aside_way = way if way.dot(_aside_way) >= 0.0 else -way
	return _aside_way * walk_speed * 1.6


## Is `p` in the camera's view (her whole height)?
func _seen(p: Vector3) -> bool:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	return cam != null and (cam.is_position_in_frustum(p + Vector3(0, 0.3, 0))
		or cam.is_position_in_frustum(p + Vector3(0, 1.5, 0)))


func _start_leap(to: Vector3) -> void:
	if _flat(to - global_position).length() < 0.5 or not _clear_at(to + Vector3(0, 0.1, 0)):
		return
	# (Down on the ground: where she makes for is your way, and you may have been in the air there.)
	var down := PhysicsRayQueryParameters3D.create(to + Vector3.UP * 0.6, to + Vector3.DOWN * 4.0, collision_mask, [get_rid()])
	var ground := get_world_3d().direct_space_state.intersect_ray(down)
	if not ground.is_empty() and _clear_at(Vector3(to.x, (ground.position as Vector3).y + 0.1, to.z)):
		to.y = (ground.position as Vector3).y
	_leap_from = global_position
	_leap_at = to + Vector3(0, 0.05, 0)
	_leap_t = 0.0
	# (Where it ends beside whoever she follows, at an easy lope: a hop of 3.4 m came down by him at 6 m/s.)
	var by_him := follow_target != null and is_instance_valid(follow_target) and _flat(_leap_at - follow_target.global_position).length() < LEAP_BY
	_leap_secs = maxf(LEAP_SECONDS, _flat(_leap_at - _leap_from).length() / (LEAP_SPEED_BY if by_him else LEAP_SPEED))
	_draw_leap()


func _draw_leap() -> void:
	if _anim != null and _anim.has_animation(&"jump"):
		_one_shot = false
		_anim.play(&"jump", 0.08)
		_anim.speed_scale = 1.0


## Carry her along the arc; true while she is in the air.
func _leaping(delta: float) -> bool:
	if _leap_t < 0.0:
		return false
	# (Somebody has put her elsewhere since: there she is.)
	if _leap_t > 0.0 and global_position.distance_squared_to(_leap_last) > 0.0025:
		_leap_t = -1.0
		return false
	_turn_v = 0.0
	_leap_t += delta / _leap_secs
	var u := clampf(_leap_t, 0.0, 1.0)
	global_position = _leap_from.lerp(_leap_at, u) + Vector3(0, LEAP_HEIGHT * 4.0 * u * (1.0 - u), 0)
	_leap_last = global_position
	_turn(_flat(_leap_at - _leap_from), delta)
	if u >= 1.0:
		_leap_t = -1.0
		velocity = _flat(_leap_at - _leap_from).normalized() * 3.0
		_follow_was = Vector3.INF
	return true


## Over whatever is in the way of a walk (WALK_TO goes straight): a hop to the first clear ground past it.
func hop_past() -> bool:
	var way := _flat(walk_target - global_position)
	if mode != Mode.WALK_TO or _leap_t >= 0.0 or way.length() < 0.5:
		return false
	for r: float in [1.8, 2.6, 3.6, 5.0]:
		for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0]:
			var at := global_position + way.normalized().rotated(Vector3.UP, turn) * minf(r, way.length() + 0.4)
			if _clear_at(at):
				_leap_from = global_position
				_leap_at = at + Vector3(0, 0.15, 0)
				_leap_t = 0.0
				_leap_secs = LEAP_SECONDS
				_draw_leap()
				return true
	return false


func _clear_at(at: Vector3) -> bool:
	if Building.rescue_point(at) != Vector3.INF or not is_inside_tree():
		return false
	var q := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.5
	q.shape = ball
	q.transform = Transform3D(Basis(), at + Vector3(0, 0.7, 0))
	# TERRAIN too: the factory's rooms are plain bodies on the default layer (checkpoint review).
	q.collision_mask = LayersScript.PROPS | LayersScript.TERRAIN
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


const DetailSettings := preload("res://systems/settings.gd")
var _far := false
var _settled := false
var _far_t := 0.0
var _far_accum := 0.0


func _update_far() -> void:
	if preload("res://systems/reader.gd").no_picture or not is_inside_tree():
		return
	var cam := get_viewport().get_camera_3d()
	var d := cam.global_position.distance_to(global_position) if cam != null else 0.0
	# PAST THE PRESET'S FULL DETAIL SHE DRAWS LIKE A PONY THERE: no outline pass, no shadow (pony.gd's MID
	# tier). Each of the six was about fifty draws a frame wherever she stood, 360 of the
	# 60-pony check's 2,400 (scenes/test/perf.gd exp=groups). Two metres of hysteresis.
	var mid := d > DetailSettings.full_detail_at + (2.0 if not _mid else -2.0)
	if mid != _mid:
		_mid = mid
		var meshes := _visuals.find_children("*", "MeshInstance3D", true, false)
		ToonStylerScript.wear_outline(meshes, not mid, _worn_bare)
		for m in meshes:
			var gi := m as GeometryInstance3D
			if gi.name == PonyParts.SHADE:
				continue
			if mid:
				gi.set_meta(&"near_shadow", gi.cast_shadow)
				gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			elif gi.has_meta(&"near_shadow"):
				gi.cast_shadow = gi.get_meta(&"near_shadow")
	var far := d > 30.0
	if far == _far:
		return
	_far = far
	for m in _visuals.find_children("*", "SkeletonModifier3D", true, false):
		(m as SkeletonModifier3D).active = not far


var _mid := false
var _worn_bare: Dictionary = {}


## She faces the way her hooves take her, not the way she would like to go, and comes round to it smoothly: to and fro
## in what she wants does not show in her (soak, 2027-01-01).
const TURN_GAIN := 6.0
const TURN_EASE := 24.0
const GOING := 0.6
## Out of your way with nowhere to go herself she steps aside and looks at you, up to this fast.
const NUDGED_FAR := 2.2
var _turn_v := 0.0
var _yaw_left := 0.0


func _turn_as_she_goes(goal: Vector3, desired: Vector3, delta: float) -> void:
	var was := _yaw
	# (Turned by somebody else since, a scene or _face_open: the turn she was in is over.)
	if absf(angle_difference(_yaw_left, _yaw)) > 0.001:
		_turn_v = 0.0
	var v := _flat(velocity)
	var to := Vector3.ZERO
	if _aside_t > 0.0:
		pass
	elif v.length() > GOING and (goal != Vector3.ZERO or v.length() > NUDGED_FAR):
		to = v
	elif goal != Vector3.ZERO:
		to = desired
	_turn(to, delta)
	# (_turn says where to, by how far it would have gone.)
	var want := angle_difference(was, _yaw) / (1.0 - exp(-5.0 * delta)) if delta > 0.0 else 0.0
	_turn_v = lerpf(_turn_v, want * TURN_GAIN, 1.0 - exp(-TURN_EASE * delta))
	_yaw = was + _turn_v * delta
	_yaw_left = _yaw
	_visuals.rotation.y = _yaw


func _turn(desired: Vector3, delta: float) -> void:
	var want := _yaw
	var close := watch != null and is_instance_valid(watch) \
			and _flat(watch.global_position - global_position).length() < STARE_BREAK
	if desired.length() > 0.1:
		want = atan2(-desired.x, -desired.z)
	elif staring and not close:
		var up := stare_at - global_position
		want = atan2(-up.x, -up.z)
		if _face != null:
			_face.look_target = stare_at
			_face.look_weight = 1.0
		_yaw = lerp_angle(_yaw, want, 1.0 - exp(-2.0 * delta))
		_visuals.rotation.y = _yaw
		return
	elif watch != null and is_instance_valid(watch):
		var to := watch.global_position - global_position
		to.y = 0.0
		if to.length() < face_player_radius and to.length() > 0.2:
			want = atan2(-to.x, -to.z)
	_yaw = lerp_angle(_yaw, want, 1.0 - exp(-5.0 * delta))
	_visuals.rotation.y = _yaw
	if _face != null:
		if watch != null and is_instance_valid(watch) \
				and global_position.distance_to(watch.global_position) < face_player_radius:
			_face.look_target = watch.global_position + Vector3(0, 1.3, 0)
			_face.look_weight = 1.0
		else:
			_face.look_weight = 0.0


const GaitBlendScript := preload("res://systems/gait_blend.gd")
var _gait_blend: GaitBlend = GaitBlendScript.new()


func _animate() -> void:
	if _anim == null or _one_shot:
		return
	var clip := _gait_blend.drive(_anim, Vector3(velocity.x, 0, velocity.z).length(), get_physics_process_delta_time())
	if clip == &"idle" and _anim.current_animation != &"talk":
		_play(standing_clip)
		_anim.speed_scale = 1.0


func _play(clip: StringName) -> void:
	if _anim == null or _anim.current_animation == clip or not _anim.has_animation(clip):
		return
	_anim.play(clip, 0.25)


func _on_clip_finished(_name: StringName) -> void:
	if _one_shot:
		_one_shot = false
		_play(standing_clip)


## Where a pony at `pos` waits when her heel spot is inside the shunned circle: on its edge,
## on her own side of it.
static func shun_edge(pos: Vector3, at: Vector3, radius: float) -> Vector3:
	var out := pos - at
	out.y = 0.0
	if out.length() < 0.01:
		out = Vector3.BACK
	var edge := at + out.normalized() * radius
	edge.y = pos.y
	return edge


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)
