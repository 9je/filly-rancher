class_name NightCarts
extends Node3D
## THE NIGHT CARTS (OVERHAUL M4, docs/STORY_STRUCTURE.md Act Two: "Heavy going up, light
## coming down"). A cable runs from the Depot up to the Rainbow Factory, there from Day 1 and
## never explained. From Day 4, at night, little lit carts creep up it, slow and glowing in
## coat colours, and come back down fast and dark. Nopony says what is in them.
##
## `running` is set by the ranch (world/ranch.gd _v1_tick); everything else is local.

const CART_COUNT := 5
## Seconds for a cart to climb (loaded) and to drop back (empty).
const UP_TIME := 70.0
const DOWN_TIME := 18.0
const CABLE_RADIUS := 0.12
const CART_SIZE := Vector3(1.3, 0.9, 1.3)
## The colours a loaded cart glows: soft coats, never white.
const GLOWS: Array[Color] = [Color(1.0, 0.55, 0.75), Color(0.55, 0.8, 1.0), Color(1.0, 0.85, 0.4),
	Color(0.7, 1.0, 0.6), Color(0.85, 0.6, 1.0)]

var from := Vector3.ZERO
var to := Vector3(0, 50, -200)
## Carts run while this is true; when it drops they finish nothing and simply go dark.
var running := false:
	set(v):
		running = v
		for c in _carts:
			(c["node"] as Node3D).visible = v

var _carts: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 4041
	_build_cable()
	for i in CART_COUNT:
		_carts.append(_make_cart(float(i) / CART_COUNT))
	running = running


func _build_cable() -> void:
	var length := from.distance_to(to)
	var mesh := CylinderMesh.new()
	mesh.top_radius = CABLE_RADIUS
	mesh.bottom_radius = CABLE_RADIUS
	mesh.height = length
	mesh.radial_segments = 6
	mesh.rings = 1
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.18, 0.16, 0.2)
	mat.roughness = 0.6
	mesh.material = mat
	var cable := MeshInstance3D.new()
	cable.name = "Cable"
	cable.mesh = mesh
	cable.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cable)
	cable.global_position = (from + to) * 0.5
	# A cylinder stands on Y: turn its Y onto the cable's direction.
	var dir := (to - from).normalized()
	var axis := Vector3.UP.cross(dir)
	if axis.length() > 0.0001:
		cable.global_basis = Basis(axis.normalized(), Vector3.UP.angle_to(dir))


func _make_cart(phase: float) -> Dictionary:
	var box := BoxMesh.new()
	box.size = CART_SIZE
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.25, 0.22, 0.28)
	mat.emission_enabled = true
	mat.emission = GLOWS[_rng.randi() % GLOWS.size()]
	mat.emission_energy_multiplier = 2.2
	box.material = mat
	var node := MeshInstance3D.new()
	node.name = "Cart"
	node.mesh = box
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	# Each cart's place on its round trip: 0..1 climbs, 1..2 drops.
	return {"node": node, "mat": mat, "t": phase * 2.0}


func _process(delta: float) -> void:
	if not running:
		return
	for c in _carts:
		var t: float = c["t"]
		t += delta / (UP_TIME if t < 1.0 else DOWN_TIME)
		var mat: StandardMaterial3D = c["mat"]
		if t >= 2.0:
			t -= 2.0
			mat.emission = GLOWS[_rng.randi() % GLOWS.size()]
		var up := t < 1.0
		mat.emission_enabled = up
		c["t"] = t
		var along := t if up else 2.0 - t
		# Hanging just under the cable, swaying a touch while loaded.
		var p := from.lerp(to, along) + Vector3(0, -0.9, 0)
		if up:
			p.x += sin(t * 40.0) * 0.06
		(c["node"] as Node3D).global_position = p


## Where cart `i` is now (for tests and probes).
func cart_position(i: int) -> Vector3:
	return (_carts[i]["node"] as Node3D).global_position


## Whether cart `i` is loaded (climbing, lit).
func cart_loaded(i: int) -> bool:
	return float(_carts[i]["t"]) < 1.0
