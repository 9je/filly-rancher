class_name FollowerLine
extends Node
## SHE FOLLOWS YOU HOME (docs/CORE_LOOP.md, "Bring her home": "She follows you in a line (2
## at first, more with gear) instead of vanishing into a bag. Walking home with your new
## ponies behind you is the reward.").
##
## THE BAG IS STILL THE TRUTH. Every pony in the beam's Storage has exactly one body walking
## behind the player, and this node keeps it that way off Storage.changed: a pony who goes in
## (won over, lifted out of a pen, restored from a save) gets a body, and one who comes out
## (penned, delivered, released) loses hers. So everything that counts carried ponies (the HUD,
## the objective cards, the Depot, the save) keeps reading the Storage, unchanged, and nothing
## can leave a body following the player whose record is somewhere else.
##
## THE LINE WALKS THE PLAYER'S OWN PATH. His position is dropped as a breadcrumb every
## TRAIL_STEP metres, and the n-th follower aims for the point SPACING * n metres back along
## that trail, not a point straight behind him: round a barn corner the line goes round the
## corner too, rather than cutting through the wall.
##
## FAR BEHIND, SHE CATCHES UP: past CATCH_UP_DISTANCE and out of the camera's view she is set
## down at her spot in the line (never in view, so nopony ever pops).

const PonyScene := preload("res://actors/pony/pony.tscn")
const PonyScript := preload("res://actors/pony/pony.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const PonyInstanceScript := preload("res://systems/pony_instance.gd")

## The first follower's distance behind the player, and the gap between each after her.
const FIRST_GAP := 2.7
const SPACING := 2.5
const TRAIL_STEP := 0.25
const CATCH_UP_DISTANCE := 40.0

var player: Node3D
var storage: Storage
## Where spawned bodies live (the ranch's world root).
var host: Node3D
## Set while the player is somewhere they cannot follow (the Palace hall): they wait.
var waiting := false
## HOME MODE (docs/ENCOUNTERS.md): set to the pen yard, a won-over pony does not trail the
## player; she makes her own way there and waits in a little huddle, and only once the player
## comes within HOME_MEET of it do they all trot over and follow him (to a pen's gate).
var home_at := Vector3.INF
## The gates of the pens with room (ranch.gd): by any of them you are home too. The yard is by the first two; at the gate of the
## third, 22 m from it, you stood and they waited in the yard for good (human_days.gd days 5, 7 and 11, 2026-12-27).
var gates := Callable()
const GATE_MEET := 12.0
const HOME_MEET := 16.0
const HOME_HUDDLE := 1.8
const HOME_SET_DOWN := 30.0

## uid -> Pony body.
var _bodies: Dictionary = {}
## Newest first: player positions.
var _trail: Array[Vector3] = []


func bind(p_player: Node3D, p_storage: Storage, p_host: Node3D) -> void:
	player = p_player
	storage = p_storage
	host = p_host
	if storage != null and not storage.changed.is_connected(sync):
		storage.changed.connect(sync)
	sync()


## A wild pony's own body joins the line (she was won over where she stands). Call BEFORE her
## record goes in the bag, so sync() finds her body already there and does not stand up a
## second one.
func claim(pony: Node3D, instance: PonyInstance) -> void:
	if pony == null or instance == null:
		return
	if pony.has_method("adopt_record"):
		pony.call("adopt_record", instance)
	_bodies[instance.uid] = pony
	pony.call("start_following", player)


## Undo a claim whose store was refused: she is a wild pony again where she stands.
func unclaim(uid: StringName) -> void:
	var pony := body_for(uid)
	_bodies.erase(uid)
	if pony != null:
		pony.call("stop_following")


## The body following the player for this uid, or null.
func body_for(uid: StringName) -> Node3D:
	# (Untyped: a freed one cannot even be put in a typed name.)
	var b: Variant = _bodies.get(uid)
	return b as Node3D if is_instance_valid(b) else null


## Hand back her body, out of the line, for whoever takes her next (a pen's flight starts at
## her). The caller frees it.
func release_body(uid: StringName) -> Node3D:
	var b := body_for(uid)
	_bodies.erase(uid)
	return b


func count() -> int:
	return _bodies.size()


## The followers in line order (oldest catch first, nearest the player).
func bodies() -> Array[Node3D]:
	var out: Array[Node3D] = []
	if storage == null:
		return out
	for inst: PonyInstance in storage.contents():
		var b := body_for(inst.uid)
		if b != null:
			out.append(b)
	return out


## One body per pony in the bag, no more, no fewer.
func sync() -> void:
	if storage == null:
		return
	var wanted := {}
	for inst: PonyInstance in storage.contents():
		wanted[inst.uid] = inst
	for uid in _bodies.keys():
		if wanted.has(uid) and is_instance_valid(_bodies[uid]):
			continue
		# (Asked before it is held: one already freed may not be put in a typed variable.)
		if is_instance_valid(_bodies[uid]):
			(_bodies[uid] as Node3D).queue_free()
		_bodies.erase(uid)
	var index := 0
	for inst: PonyInstance in storage.contents():
		if not _bodies.has(inst.uid):
			var b := _stand_up(inst, index)
			if b != null:
				_bodies[inst.uid] = b
		index += 1


## Build her body from her record, set down at her spot in the line.
func _stand_up(inst: PonyInstance, index: int) -> Node3D:
	if inst == null or inst.data() == null or host == null or player == null \
			or not host.is_inside_tree():
		return null
	var pony: Node3D = PonyScene.instantiate()
	pony.name = "Follower_%s" % String(inst.uid).replace(PonyInstanceScript.UID_SEPARATOR, "_")
	pony.collision_layer = LayersScript.PONY
	pony.collision_mask = LayersScript.PONY_WALKABLE
	var detection := pony.get_node_or_null("DetectionArea") as Area3D
	if detection != null:
		detection.collision_layer = LayersScript.INTERACTION
		detection.collision_mask = LayersScript.PLAYER
	var at := _grounded(_spot(index)) + Vector3(0.0, 0.15, 0.0)
	pony.position = host.to_local(at)
	host.add_child(pony)
	pony.adopt(inst)
	pony.start_following(player)
	return pony


func _physics_process(delta: float) -> void:
	if player == null or not is_instance_valid(player) or _bodies.is_empty():
		if player != null and is_instance_valid(player):
			_drop_crumb()
		return
	_drop_crumb()
	var lead: float = float(player.call("get_ground_speed")) if player.has_method("get_ground_speed") else 0.0
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var is_home := _you_are_home()
	var index := 0
	for b: Node3D in bodies():
		if not b.call("is_following"):
			b.call("start_following", player)
		var spot := _spot(index)
		if home_at != Vector3.INF and not is_home:
			_still.erase(b.get_instance_id())
			spot = home_at + Vector3(cos(index * 2.1), 0.0, sin(index * 2.1)) * HOME_HUDDLE * (1.0 if index > 0 else 0.3)
			# Out of sight and far from home: she is already on her way, set her down there.
			# Only once she has trotted well clear of the player: set down while still beside
			# him, she vanished two seconds after the catch.
			if b.global_position.distance_to(spot) > 25.0 \
					and b.global_position.distance_to(player.global_position) > HOME_SET_DOWN \
					and (cam == null or not cam.is_position_in_frustum(b.global_position)) \
					and (cam == null or not cam.is_position_in_frustum(spot)):
				b.global_position = _grounded(spot) + Vector3(0.0, 0.15, 0.0)
				b.set("velocity", Vector3.ZERO)
			b.call("follow_point", spot, 3.0, true)
			index += 1
			continue
		# WHERE SHE MEANS TO STAND: her place in the row, or the one she has traded it for where you stopped (pony.gd _deal_places). Measured by
		# her own, one who had traded far was called stuck and set down on whoever stood there now.
		var place: Vector3 = b.call("place_in_line", spot) if b.has_method("place_in_line") else spot
		if waiting:
			spot = b.global_position
			place = spot
		elif b.global_position.distance_to(player.global_position) > CATCH_UP_DISTANCE \
				and (cam == null or not cam.is_position_in_frustum(b.global_position)) \
				and (cam == null or not cam.is_position_in_frustum(place)):
			b.global_position = _grounded(place) + Vector3(0.0, 0.15, 0.0)
			b.set("velocity", Vector3.ZERO)
		if _is_stuck(b, place, delta, cam):
			print("LINE_STUCK %s at (%.1f, %.1f, %.1f), %.0f m from her place in the line" % [b.name, b.global_position.x, b.global_position.y, b.global_position.z, b.global_position.distance_to(place)])
			b.global_position = _grounded(place) + Vector3(0.0, 0.15, 0.0)
			b.set("velocity", Vector3.ZERO)
		# (Told her own, always: whose she takes is worked out from everypony's own.)
		b.call("follow_point", spot, lead)
		index += 1


## SHE GETS NOWHERE, AND NOT FAR ENOUGH OFF TO BE FETCHED (CATCH_UP_DISTANCE): two stood 26 m from the gate their player waited in,
## for good, and with a full line nopony's game may begin (human_days.gd day 5, 2026-12-27). Whatever it is that holds her.
const STUCK_GAP := 6.0
const STUCK_MOVED := 1.0
const STUCK_UNSEEN := 3.0
const STUCK_SEEN := 8.0
## {body's instance id: [where she was, for how long]}
var _still := {}


func _is_stuck(b: Node3D, spot: Vector3, delta: float, cam: Camera3D) -> bool:
	var key := b.get_instance_id()
	var at := b.global_position
	var was: Array = _still.get(key, [at, 0.0])
	if waiting or b.process_mode == Node.PROCESS_MODE_DISABLED or Cinematic.is_playing() \
			or Vector2(at.x - spot.x, at.z - spot.z).length() < STUCK_GAP or at.distance_to(was[0]) > STUCK_MOVED:
		_still[key] = [at, 0.0]
		return false
	was[1] += delta
	_still[key] = was
	var seen := cam != null and (cam.is_position_in_frustum(at) or cam.is_position_in_frustum(spot))
	if was[1] < (STUCK_SEEN if seen else STUCK_UNSEEN):
		return false
	_still.erase(key)
	return true


func _you_are_home() -> bool:
	var at := player.global_position
	return at.distance_to(home_at) <= HOME_MEET \
		or gates.is_valid() and (gates.call() as Array).any(func(g: Vector3) -> bool: return Vector2(g.x - at.x, g.z - at.z).length() < GATE_MEET)


func _drop_crumb() -> void:
	var at := player.global_position
	if _trail.is_empty() or Vector2(at.x - _trail[0].x, at.z - _trail[0].z).length() >= TRAIL_STEP:
		_trail.push_front(at)
		var keep := int(ceil((FIRST_GAP + SPACING * 6.0 + 4.0) / TRAIL_STEP))
		if _trail.size() > keep:
			_trail.resize(keep)


## The point `FIRST_GAP + SPACING * index` metres back along the player's trail; straight
## behind him where the trail is too short (a fresh line, or after a teleport).
func _spot(index: int) -> Vector3:
	var want := FIRST_GAP + SPACING * float(index)
	var walked := 0.0
	var prev := player.global_position
	for p: Vector3 in _trail:
		var seg := Vector2(p.x - prev.x, p.z - prev.z).length()
		if walked + seg >= want and seg > 0.0001:
			return prev.lerp(p, (want - walked) / seg)
		walked += seg
		prev = p
	var back := player.global_transform.basis.z
	var vis := player.get_node_or_null(^"Visuals") as Node3D
	if vis != null:
		back = vis.global_transform.basis.z
	back.y = 0.0
	if back.length_squared() < 0.001:
		back = Vector3.BACK
	return prev + back.normalized() * (want - walked)


## `p` dropped onto the terrain under it (or left as it is where there is none).
func _grounded(p: Vector3) -> Vector3:
	if not is_inside_tree():
		return p
	var space := get_viewport().world_3d.direct_space_state if get_viewport() != null else null
	if space == null:
		return p
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0.0, 4.0, 0.0), p + Vector3(0.0, -8.0, 0.0),
		LayersScript.TERRAIN)
	var hit := space.intersect_ray(q)
	return hit["position"] if not hit.is_empty() else p
