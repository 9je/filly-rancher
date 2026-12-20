class_name Npc
extends CharacterBody3D
## A STORY CHARACTER IN THE WORLD: her body built from her CharacterDef through the same
## generator and PonyPaint path as every Drifter, a PonyFace on her skeleton, and three
## ways to be: STAND at a spot (turning to face whoever comes close), FOLLOW a target at a
## distance (Tumble), or WALK_TO a point and stand there.
##
## She talks through game/world/people.gd, which owns the conversations; this node only
## acts them out: `act(mood, anim)` sets her face and plays a one-shot or loop clip.

const BodySpaceScript := preload("res://systems/body_space.gd")
const PonyLodScript := preload("res://actors/pony/pony_lod.gd")
const ToonStylerScript := preload("res://systems/toon_styler.gd")
const PonyRigScript := preload("res://scripts/pony_rig.gd")
const PonyPaintScript := preload("res://systems/pony_paint.gd")
const DonorTableScript := preload("res://systems/donor_table.gd")
const GaitScript := preload("res://systems/gait.gd")
const PonyFaceScript := preload("res://actors/pony/pony_face.gd")
const LayersScript := preload("res://world/collision_layers.gd")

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
	var look := def.build_look()
	var path := DonorTableScript.model_path(look.donor)
	if not ResourceLoader.exists(path):
		return
	var body: Node3D = (load(path) as PackedScene).instantiate()
	PonyRigScript.attach_hair_simulation(body)
	_visuals.add_child(body)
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
	PonyPaintScript.apply(body, look)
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
	if not _far:
		push += _space_push()
	# Following (Tumble at her heels): she makes room like a pony does (systems/body_space.gd).
	push += _player_keep_out()
	if mode == Mode.FOLLOW:
		push += BodySpaceScript.push_on(self)
	elif BodySpaceScript.has_zone(&"talk"):
		# Standing or walking to a spot she is weightless, so her push is the talk's keep-out
		# zone alone (PS1 item 10): she steps out of a conversation she is not in.
		push += BodySpaceScript.push_on(self)
	return push


## NEVER INSIDE THE PLAYER (OVERHAUL M2 fresh-eyes review #2: "Marigold is inside the
## player", companions stacked on her). Whatever her mode, within PLAYER_KEEP_OUT of the
## player she is pushed straight out, harder the deeper she is.
const PLAYER_KEEP_OUT := 1.4
const PLAYER_KEEP_OUT_PUSH := 4.0


func _player_keep_out() -> Vector3:
	if watch == null or not is_instance_valid(watch):
		return Vector3.ZERO
	var away := global_position - watch.global_position
	away.y = 0.0
	var d := away.length()
	if d >= PLAYER_KEEP_OUT:
		return Vector3.ZERO
	if d < 0.01:
		away = Vector3(1, 0, 0).rotated(Vector3.UP, float(hash(name) % 628) / 100.0)
		d = 0.01
	return away.normalized() * (1.0 - d / PLAYER_KEEP_OUT) * PLAYER_KEEP_OUT_PUSH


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


func is_walking_to() -> bool:
	return mode == Mode.WALK_TO


var _rescue_check := 0.5

## SHE HOLDS STILL WHILE SHE IS TALKED TO (playtest 2026-12-07 item 22: "Tumble moving too
## much while reading it, at one point just spinning around and can't read"). Following, her
## heel spot is placed off the camera, and in a conversation the camera keeps the speaker in
## frame: she moved, the camera reframed, the spot moved, round and round, with her line
## riding on her. Set by People for the length of a talk; she stands and faces the player.
var hold_still := false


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
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, 80, 0), at + Vector3(0, -120, 0))
	q.exclude = [get_rid()]
	var hit := space.intersect_ray(q)
	var y: float = (hit["position"] as Vector3).y if not hit.is_empty() else at.y
	global_position = Vector3(at.x, y + 0.3, at.z)
	velocity = Vector3.ZERO
	push_warning("NPC_FALL_RESCUE %s -> %s" % [name, global_position])


func _physics_process(delta: float) -> void:
	# Never trapped in a building (PT2): checked twice a second, see Building.rescue_body.
	_rescue_check -= delta
	if _rescue_check <= 0.0:
		_rescue_check = 0.5
		Building.rescue_body(self)
		_fall_rescue()
	# Far from the camera her face and mane springs rest (see _update_far).
	_far_t -= delta
	if _far_t <= 0.0:
		_far_t = 0.5
		_update_far()
	var desired := Vector3.ZERO
	match mode:
		Mode.FOLLOW:
			if follow_target != null and is_instance_valid(follow_target) and _waiting_outside(delta):
				pass
			elif follow_target != null and is_instance_valid(follow_target):
				var heel := _heel_point()
				var shunning := shun_radius > 0.0 and _flat(heel - shun_at).length() < shun_radius
				if shunning:
					heel = shun_edge(global_position, shun_at, shun_radius)
				var to := heel - global_position
				to.y = 0.0
				var d := to.length()
				# At a heel spot she settles on it; following the player herself she keeps off.
				var stop := HEEL_STOP if heel != follow_target.global_position else follow_distance
				if shunning:
					stop = 0.4
				if d > stop:
					var speed := run_speed if d > follow_distance * 3.0 else walk_speed * 1.4
					var cam_back := _heel_back()
					if cam_back != Vector3.ZERO:
						speed = maxf(speed, heel_speed(global_position,
							follow_target.global_position, cam_back, walk_speed, run_speed))
					desired = to.normalized() * minf(speed, (d - stop) * 2.0 + 0.4)
				if not shunning:
					_catch_up(d, delta)
		Mode.WALK_TO:
			var to2 := walk_target - global_position
			to2.y = 0.0
			if to2.length() > 0.3:
				desired = to2.normalized() * walk_speed
			elif not walk_route.is_empty():
				walk_target = walk_route.pop_front()
			else:
				set_mode_stand(walk_target)
				_face_open()
		Mode.STAND:
			var back := home + _yield - global_position
			back.y = 0.0
			if back.length() > 0.6:
				desired = back.normalized() * walk_speed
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
	else:
		_yield = _yield.move_toward(Vector3.ZERO, YIELD_RETURN * delta)
	if not is_on_floor():
		velocity += get_gravity() * delta
	if hold_still:
		# In a conversation: nothing moves her (see hold_still).
		desired = Vector3.ZERO
	var accel := ACCEL
	if mode == Mode.FOLLOW and follow_target != null and is_instance_valid(follow_target):
		var cam_b := _heel_back()
		if cam_b != Vector3.ZERO:
			accel = heel_accel(global_position, follow_target.global_position, cam_b)
	var h := Vector3(velocity.x, 0, velocity.z).move_toward(desired, accel * delta)
	velocity.x = h.x
	velocity.z = h.z
	# Standing at home on solid ground: nothing for move_and_slide to resolve.
	if desired != Vector3.ZERO or velocity.length_squared() > 0.0001 or not is_on_floor() or not _settled:
		move_and_slide()
		_settled = desired == Vector3.ZERO and velocity.length_squared() < 0.0001 and is_on_floor()
	_turn(desired, delta)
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
	if _roofed:
		_best_gap = INF
		_stalled = 0.0
	return _roofed


## FALLEN BEHIND AND GAINING NOTHING, SHE CATCHES UP (PT2; playtest 2026-11-05 item 58: Tumble
## "stuck outside of apple area running into fence"). Her follow is a straight line, and a
## fence across it held her for good. Past CATCH_UP_FAR and not CATCH_UP_GAIN closer in
## CATCH_UP_SECONDS, she is set down CATCH_UP_BEHIND behind the player.
const CATCH_UP_FAR := 6.0
const CATCH_UP_GAIN := 0.6
const CATCH_UP_SECONDS := 2.5
const CATCH_UP_BEHIND := 2.2
var _best_gap := INF
var _stalled := 0.0


func _catch_up(gap: float, delta: float) -> void:
	if gap < CATCH_UP_FAR:
		_best_gap = INF
		_stalled = 0.0
		return
	if gap < _best_gap - CATCH_UP_GAIN:
		_best_gap = gap
		_stalled = 0.0
		return
	_stalled += delta
	if _stalled < CATCH_UP_SECONDS:
		return
	var t := follow_target.global_transform
	var face := follow_target.get_node_or_null(^"Visuals") as Node3D
	var back := (face.global_transform.basis.z if face != null else t.basis.z)
	back.y = 0.0
	back = back.normalized() if back.length_squared() > 1e-6 else Vector3.BACK
	# Behind her if that spot is clear, else beside her, else in front: never inside a prop.
	for turn: float in [0.0, PI * 0.5, -PI * 0.5, PI]:
		var at := t.origin + back.rotated(Vector3.UP, turn) * CATCH_UP_BEHIND + Vector3(0, 0.2, 0)
		if _clear_at(at):
			global_position = at
			velocity = Vector3.ZERO
			break
	_best_gap = INF
	_stalled = 0.0


## AT HER HEEL, NOT IN THE SHOT (PT4; playtest 2026-11-05 item 18: "tumble gets in the way
## when i catch ponies"). Following, she makes for a spot level with the player and well to one
## side (2 m: at 1.5 m and a metre behind she filled a corner of the screen; render 2026-11-07),
## as the camera sees it, so she is never between the lens and what the player aims at. The
## side is whichever she is already on. With no camera (a test) it is the player herself.
const HEEL_BACK := 0.3
const HEEL_SIDE := 2.0
const HEEL_STOP := 0.6


## Where a companion at `x` makes for, following the player at `at`, with the camera's ground
## `back` (player toward camera). Behind the player, her heel spot behind and to her side; but
## AHEAD of the player (the camera has just swung round, as it does when aiming at a pony;
## PS8 item 18) she first scoots out of the shot to her own side, wide of the edge of the
## view, mostly sideways and drifting back, and only then comes in to the heel: the straight line to the heel
## went right across what the player was aiming at.
static func heel_route(x: Vector3, at: Vector3, back: Vector3) -> Vector3:
	var side := back.cross(Vector3.UP)
	if (x - at).dot(side) < 0.0:
		side = -side
	var along := (x - at).dot(-back)
	if along > HEEL_AHEAD:
		# Past the view's edge at her depth (the camera sits about HEEL_CAM_BACK behind).
		var clear := (along + HEEL_CAM_BACK) * 0.5 + 0.6
		# Mostly sideways, the quickest way out of the view, drifting back as she goes.
		return at + side * maxf(clear, HEEL_SIDE + 0.9) - back * (along - 1.2)
	return at + back * HEEL_BACK + side * HEEL_SIDE


## How fast she goes: a filly's dash while she is ahead of the player, else her follow pace.
static func heel_speed(x: Vector3, at: Vector3, back: Vector3, walk: float, run: float) -> float:
	return run * 1.3 if (x - at).dot(-back) > HEEL_AHEAD else walk * 1.4


## How quickly she gets going: a dart while she is ahead of the player (a second matters:
## at the usual 6 she spent most of it just getting up to speed), else her usual pick-up.
static func heel_accel(x: Vector3, at: Vector3, back: Vector3) -> float:
	return HEEL_DART_ACCEL if (x - at).dot(-back) > HEEL_AHEAD else ACCEL


const ACCEL := 6.0
const HEEL_DART_ACCEL := 14.0


## Ahead of the player by more than this, she is in the shot.
const HEEL_AHEAD := 0.3
## About where the camera sits behind the player (camera_rig.gd's arm at its usual length).
const HEEL_CAM_BACK := 4.5


func _heel_point() -> Vector3:
	var back := _heel_back()
	if back == Vector3.ZERO:
		return follow_target.global_position
	return heel_route(global_position, follow_target.global_position, back)


## The camera's ground direction toward itself from ahead (its basis z, flat), or ZERO with no
## camera (a test, headless), when she simply follows the player.
func _heel_back() -> Vector3:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null or DisplayServer.get_name() == "headless":
		return Vector3.ZERO
	var back := cam.global_transform.basis.z
	back.y = 0.0
	return back.normalized() if back.length_squared() > 1e-6 else Vector3.ZERO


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


var _far := false
var _settled := false
var _far_t := 0.0
var _far_accum := 0.0


func _update_far() -> void:
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	var cam := get_viewport().get_camera_3d()
	var d := cam.global_position.distance_to(global_position) if cam != null else 0.0
	# PAST A DOZEN METRES SHE DRAWS LIKE A PONY THERE: no outline pass, no shadow (pony.gd's MID
	# tier). Each of the six was about fifty draws a frame wherever she stood, 360 of the
	# 60-pony check's 2,400 (scenes/test/perf.gd exp=groups). Two metres of hysteresis.
	var mid := d > (14.0 if not _mid else 10.0)
	if mid != _mid:
		_mid = mid
		var meshes := _visuals.find_children("*", "MeshInstance3D", true, false)
		ToonStylerScript.wear_outline(meshes, not mid, _worn_bare)
		for m in meshes:
			var gi := m as GeometryInstance3D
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
	# Her legs settle down through the gaits when she stops (FS4.2, systems/gait_blend.gd).
	var speed := _gait_blend.shown_speed(Vector3(velocity.x, 0, velocity.z).length(),
		get_physics_process_delta_time())
	var clip := _gait_blend.clip(speed, _anim.has_animation(&"trot"))
	if clip != &"idle":
		_play(clip)
		_anim.speed_scale = GaitScript.playback_scale_for_clip(clip, speed)
	elif _anim.current_animation != &"talk":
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
