extends Node
## IN THE SHADE AS A WHOLE (docs/MAP_AUDIT.md round 4). At dusk the white and pale ponies, the
## townsfolk and the wild ones, stayed full bright while the ground round them lay in a long
## building or tree shadow: a pony takes no cast shadow from the sun's shadow map (toon_styler.gd
## "pony" cast_shadow 0, because the map stair-stepped across her own neck). So every character
## in the `shaded` group gets one ray toward the sun from her chest, a few times a second, and
## her toon materials' `world_shade` (toon.gdshader) eases to 1 in the shade and 0 in the sun.
## The same rule for everyone, at every hour: the sun's share of her light is the ground's.

const LayersScript := preload("res://world/collision_layers.gd")
const GROUP := &"shaded"
## Rays per second per character, and how far a sun ray looks.
const POLL_SECONDS := 0.2
const RAY_LENGTH := 90.0
## Characters further than this from the camera are left as they are.
const NEAR := 90.0
## From the hooves: the ray starts this high, the height of her back.
const CHEST := 1.0
## Shade per second: a walk into a shadow takes a third of a second, not a snap.
const EASE := 3.0
const MESH_REFRESH := 2.0
## The foam line's height for a character out of the water, and how deep she must stand to wear one.
const DRY := -1000.0
const WET_DEPTH := 0.06

var _sun: DirectionalLight3D
var _poll := 0.0
var _refresh := 0.0
## character -> [target, current, meshes, water line]
var _state := {}
## The rim hills' lens stop (valley_frame.gd) is left out: it casts no shadow into the valley
## worth the name, and a low dusk sun behind it put every pony in the shade on lit grass.
var _skip: Array[RID] = []


func _ready() -> void:
	process_priority = 10


func _find_sun() -> void:
	var sky: Node = get_parent().get("sky_rig") if get_parent() != null else null
	if sky != null:
		_sun = sky.get("_sun") as DirectionalLight3D
	if _sun == null:
		var found := get_parent().find_children("*", "DirectionalLight3D", true, false)
		if not found.is_empty():
			_sun = found[0] as DirectionalLight3D


func _process(delta: float) -> void:
	if _sun == null or not is_instance_valid(_sun):
		_find_sun()
		if _sun == null:
			return
	_poll -= delta
	_refresh -= delta
	if _poll <= 0.0:
		_poll = POLL_SECONDS
		_cast(_refresh <= 0.0)
		if _refresh <= 0.0:
			_refresh = MESH_REFRESH
	for c: Variant in _state.keys():
		if not is_instance_valid(c):
			_state.erase(c)
			continue
		var s: Array = _state[c]
		if is_equal_approx(float(s[0]), float(s[1])):
			continue
		s[1] = move_toward(float(s[1]), float(s[0]), delta * EASE)
		_apply(s)


## Snap every character to her shade now (renders and tests).
func settle() -> void:
	if _sun == null:
		_find_sun()
	if _sun == null:
		return
	_cast(true)
	for c: Variant in _state.keys():
		if not is_instance_valid(c):
			_state.erase(c)
			continue
		var s: Array = _state[c]
		s[1] = s[0]
		_apply(s)


func _cast(refresh: bool) -> void:
	var cam := get_viewport().get_camera_3d()
	var space := get_viewport().world_3d.direct_space_state if get_viewport().world_3d != null else null
	if space == null:
		return
	if refresh and _skip.is_empty():
		var vf: Node = get_parent().get("valley_frame") if get_parent() != null else null
		if vf != null:
			for b in vf.find_children("RimLensStop", "CollisionObject3D", true, false):
				_skip.append((b as CollisionObject3D).get_rid())
	var to_sun := _sun.global_basis.z.normalized()
	# Not the terrain: the hills cast no shadow (rnl_world.gd build).
	var mask := LayersScript.PROPS | LayersScript.CANOPY
	var q := PhysicsRayQueryParameters3D.new()
	q.collision_mask = mask
	q.hit_back_faces = false
	for n: Node in get_tree().get_nodes_in_group(GROUP):
		var c := n as Node3D
		if c == null or not c.is_visible_in_tree():
			continue
		if cam != null and cam.global_position.distance_squared_to(c.global_position) > NEAR * NEAR:
			continue
		if not _state.has(c):
			_state[c] = [0.0, 0.0, [], DRY, -1.0]
			refresh = true
		var s: Array = _state[c]
		if refresh or (s[2] as Array).is_empty():
			s[2] = c.find_children("*", "GeometryInstance3D", true, false)
			if float(s[3]) != DRY:
				_wear_water(s)
		var line := _water_at(c)
		if absf(line - float(s[3])) > 0.01:
			s[3] = line
			_wear_water(s)
		var from := c.global_position + Vector3.UP * CHEST
		q.from = from
		q.to = from + to_sun * RAY_LENGTH
		var ex: Array[RID] = _skip.duplicate()
		if c is CollisionObject3D:
			ex.append((c as CollisionObject3D).get_rid())
		q.exclude = ex
		# TWO LOOKS IN A ROW HAVE TO AGREE (2026-12-25): a mare walking under a tree met leaf, gap, leaf, and went dark
		# and bright again with each.
		var now := 0.0 if space.intersect_ray(q).is_empty() else 1.0
		if now == float(s[4]) or float(s[4]) < 0.0:
			s[0] = now
		s[4] = now


func _apply(s: Array) -> void:
	for g: Variant in s[2]:
		if is_instance_valid(g):
			(g as GeometryInstance3D).set_instance_shader_parameter(&"world_shade", float(s[1]))


## The water's surface where she stands, if it is over her hooves (world/wade.gd); DRY otherwise.
func _water_at(c: Node3D) -> float:
	var rnl: Object = get_parent().get("rnl_world") if get_parent() != null else null
	if rnl == null:
		return DRY
	var p := c.global_position
	if Wade.depth_at(p.x, p.z) < WET_DEPTH:
		return DRY
	var top := float(rnl.call("surface_at", p.x, p.z))
	return top if p.y < top - WET_DEPTH * 0.5 and p.y > top - 1.0 else DRY


func _wear_water(s: Array) -> void:
	for g: Variant in s[2]:
		if is_instance_valid(g):
			(g as GeometryInstance3D).set_instance_shader_parameter(&"water_line", float(s[3]))
