class_name NightCarts
extends Node3D
## THE NIGHT CARTS (OVERHAUL M4, docs/STORY_STRUCTURE.md Act Two: "Heavy going up, light
## coming down"). From Day 4, at night, a slow line of soft lights rises from above the Depot's
## rooftops into the Rainbow Factory, each glowing in a coat colour, fading in as it climbs.
## Nothing comes back down that you can see. Nopony says what they are.
## (The first version hung lit boxes on a cable from the crate: the render read as a stub and
## a flat pink box, so the cable went and the lights stayed.)
##
## `running` is set by the ranch (world/ranch.gd _v1_tick); everything else is local.

const CART_COUNT := 8
## Seconds for a light to climb, and the unseen gap before the next rises from it.
const UP_TIME := 70.0
const DOWN_TIME := 10.0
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
			(c["node"] as Node3D).visible = v and float(c["t"]) < 1.0

var _carts: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 4041
	for i in CART_COUNT:
		_carts.append(_make_cart(float(i) / CART_COUNT))
	running = running


func _make_cart(phase: float) -> Dictionary:
	var box := SphereMesh.new()
	box.radius = 1.1
	box.height = 2.2
	box.radial_segments = 12
	box.rings = 6
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = GLOWS[_rng.randi() % GLOWS.size()]
	mat.emission_enabled = true
	mat.emission = mat.albedo_color
	mat.emission_energy_multiplier = 3.0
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
			var g := GLOWS[_rng.randi() % GLOWS.size()]
			mat.emission = g
			mat.albedo_color = g
		var up := t < 1.0
		c["t"] = t
		var node := c["node"] as Node3D
		# Going back down is not shown: the light is simply gone until the next one rises.
		node.visible = up
		if not up:
			continue
		# Fades in over the first stretch above the roofs, and drifts a little as it climbs.
		var a := clampf(t / 0.12, 0.0, 1.0)
		mat.albedo_color.a = a
		node.scale = Vector3.ONE * lerpf(0.3, 1.0, a)
		var p := from.lerp(to, t)
		p.x += sin(t * 25.0 + float(_carts.find(c))) * 0.8
		node.global_position = p


## Where cart `i` is now (for tests and probes).
func cart_position(i: int) -> Vector3:
	return (_carts[i]["node"] as Node3D).global_position


## Whether cart `i` is loaded (climbing, lit).
func cart_loaded(i: int) -> bool:
	return float(_carts[i]["t"]) < 1.0
