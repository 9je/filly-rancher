class_name Wade
extends Node3D
## THE VALLEY'S WATER IS WADED, NOT WALKED ON (2026-12-22). The river, the canal through town and
## the Lake came with the map as one flat mesh, and its collider was the surface: everybody
## trotted over the water, and two wild ponies in sixteen stood on it. The real bed is 2.5 to
## 3 m down between sheer stone walls, so nobody could be let fall to it either. Under the
## surface lies a hidden floor, knee deep (DEPTH), that slopes up (RAMP) to a landing at the
## waterline (LANDING: a body is round, so a slope ending at the wall left her against it) along
## every bank: you can get out anywhere. scenes/test/bake_wade.gd makes both files; run it
## again if the ground, the pads or the water change.
const DEPTH := 0.5
const RAMP := 0.8
const LANDING := 0.6
const STEP := 0.5
const SHAPE := "res://data/wade/floor.res"
const MAP := "res://data/wade/depth.res"
const SURFACE := &"hoof_water"
## The map's two water pieces, by material.
const WATER_MATERIAL := "custom_ponyville_water"

## What has been pumped out (world/improve_water.gd): its floor is still there, nothing splashes on it.
static var dry := Rect2()

static var _map: Image = null
static var _tried := false

var _ring_mesh: TorusMesh
var _drop_mesh: SphereMesh


static func is_water(mi: MeshInstance3D) -> bool:
	for s in mi.mesh.get_surface_count():
		var m := mi.mesh.surface_get_material(s)
		if m != null and WATER_MATERIAL in m.resource_name.to_lower():
			return true
	return false


## The map's value there: 0 dry, WET at the waterline up to 1 at full depth.
const WET := 0.04


static func _value(x: float, z: float) -> float:
	if not _tried:
		_tried = true
		if ResourceLoader.exists(MAP):
			_map = load(MAP) as Image
	if _map == null:
		return 0.0
	var o: Vector2 = RnlLayout.BOUNDS.position
	var i := roundi((x - o.x) / STEP)
	var j := roundi((z - o.y) / STEP)
	if i < 0 or j < 0 or i >= _map.get_width() or j >= _map.get_height():
		return 0.0
	return _map.get_pixel(i, j).r


## Whether (x, z) is water at all, its shallow edge included.
static func wet_at(x: float, z: float) -> bool:
	return _value(x, z) > WET * 0.5


static func value_for(shore: float) -> float:
	return 0.0 if shore <= 0.0 else lerpf(WET, 1.0, clampf((shore - LANDING) / RAMP, 0.0, 1.0))


static func depth_of(value: float) -> float:
	return maxf(0.0, (value - WET) / (1.0 - WET)) * DEPTH


## How far under the waterline the floor is at (x, z); 0 on dry ground.
static func depth_at(x: float, z: float) -> float:
	return depth_of(_value(x, z))


func _ready() -> void:
	if not ResourceLoader.exists(SHAPE):
		push_error("Wade: %s is missing; the valley's water has no floor" % SHAPE)
		return
	var body := StaticBody3D.new()
	body.name = "Floor"
	body.collision_layer = CollisionLayers.TERRAIN
	body.collision_mask = 0
	body.set_meta(&"step_surface", SURFACE)
	var shape := CollisionShape3D.new()
	shape.shape = load(SHAPE)
	body.add_child(shape)
	add_child(body)


## Follow `player`'s hoofsteps: one in the water throws a ring and a few drops.
func watch(player: Node) -> void:
	if player != null and player.has_signal(&"hoofstep"):
		player.connect(&"hoofstep", func(surface: StringName, _rear: bool) -> void:
			if surface == SURFACE:
				splash((player as Node3D).global_position))


func splash(at: Vector3) -> void:
	var deep := depth_at(at.x, at.z)
	if dry.has_point(Vector2(at.x, at.z)) or deep <= 0.02 or DisplayServer.get_name() == "headless":
		return
	if _ring_mesh == null:
		var white := StandardMaterial3D.new()
		white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		white.albedo_color = Color(0.93, 0.98, 1.0)
		_ring_mesh = TorusMesh.new()
		_ring_mesh.inner_radius = 0.93
		_ring_mesh.outer_radius = 1.0
		_ring_mesh.rings = 28
		_ring_mesh.ring_segments = 4
		_ring_mesh.material = white
		_drop_mesh = SphereMesh.new()
		_drop_mesh.radius = 0.045
		_drop_mesh.height = 0.09
		_drop_mesh.radial_segments = 8
		_drop_mesh.rings = 4
		_drop_mesh.material = white
	var top := Vector3(at.x, at.y + deep + 0.02, at.z)
	var ring := MeshInstance3D.new()
	ring.mesh = _ring_mesh
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	ring.global_position = top
	ring.scale = Vector3(0.25, 0.12, 0.25)
	var t := ring.create_tween()
	t.tween_property(ring, "scale", Vector3(0.95, 0.02, 0.95), 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.parallel().tween_property(ring, "transparency", 1.0, 0.6)
	t.tween_callback(ring.queue_free)
	for k in 3:
		var drop := MeshInstance3D.new()
		drop.mesh = _drop_mesh
		drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(drop)
		drop.global_position = top
		var a := randf() * TAU
		var out := Vector3(cos(a), 0, sin(a)) * randf_range(0.25, 0.5)
		var d := drop.create_tween()
		d.tween_property(drop, "global_position", top + out * 0.5 + Vector3(0, randf_range(0.2, 0.4), 0), 0.14).set_ease(Tween.EASE_OUT)
		d.tween_property(drop, "global_position", top + out, 0.17).set_ease(Tween.EASE_IN)
		d.tween_callback(drop.queue_free)
