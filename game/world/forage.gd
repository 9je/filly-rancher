class_name Forage
extends Node3D
## WILD FOOD (OVERHAUL M5, docs/DEPTH.md; owner 2026-12-14: "what are you supposed to do when
## you fill your pens and have no money, except sleep"). Bushes around the valley's meadows
## ripen at every dawn. Walk through a ripe one and its fruit goes in the pantry: a broke
## rancher can still feed her ponies if she goes and looks.
##
## The ranch places it (`centres`), saves which were picked today, and hears `picked`.

signal picked(index: int, food: StringName, count: int)

const BUSH_MODEL := preload("res://assets/models/bush.glb")
const PER_CENTRE := 3
const RING_MIN := 9.0
const RING_MAX := 17.0
const PICK_RADIUS := 1.7
## What each bush grows, by index, and how many per picking.
const FOODS: Array[StringName] = [&"apple", &"daisy", &"carrot", &"daffodil"]
const COUNT := 2
const BERRY_COLOURS := {&"apple": Color(0.9, 0.2, 0.2), &"daisy": Color(1, 1, 1),
	&"carrot": Color(1.0, 0.55, 0.15), &"daffodil": Color(1.0, 0.9, 0.2)}

## Centres to scatter bushes around (meadow zone origins). Set before adding.
var centres: Array[Vector3] = []
## Ground height at (x, z); the ranch passes its terrain's height_at.
var height_at: Callable
## The node to pick for (the player).
var picker: Node3D

var spots: Array[Vector3] = []
var ripe: Array[bool] = []
var _fruit: Array[Node3D] = []
var _check_t := 0.0


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 51208
	for c in centres:
		for i in PER_CENTRE:
			var a := rng.randf() * TAU
			var r := rng.randf_range(RING_MIN, RING_MAX)
			var p := c + Vector3(cos(a) * r, 0.0, sin(a) * r)
			p.y = float(height_at.call(p.x, p.z)) if height_at.is_valid() else 0.0
			_add_bush(p, spots.size())
			spots.append(p)
			ripe.append(true)


func food_of(i: int) -> StringName:
	return FOODS[i % FOODS.size()]


## A wild bush: the modelled leafy bush (game/assets/models/bush.glb; a green ball before,
## playtest 2026-12-20 G11) with a ring of glossy berries tucked into its crown.
func _add_bush(at: Vector3, i: int) -> void:
	var bush := (BUSH_MODEL.instantiate() as Node3D)
	bush.name = "Bush%d" % i
	add_child(bush)
	bush.global_position = at
	bush.scale = Vector3.ONE * 0.8
	bush.rotation.y = float(i) * 2.1
	ToonStyler.style(bush, &"foliage", {})
	var fruit := Node3D.new()
	fruit.name = "Fruit"
	bush.add_child(fruit)
	var berry := SphereMesh.new()
	berry.radius = 0.11
	berry.height = 0.22
	berry.radial_segments = 16
	berry.rings = 8
	var bm := StandardMaterial3D.new()
	bm.albedo_color = BERRY_COLOURS.get(food_of(i), Color.RED)
	bm.emission_enabled = true
	bm.emission = bm.albedo_color
	bm.emission_energy_multiplier = 0.25
	var berry_mat := ToonStyler.to_toon(bm, ToonStyler.PRESETS[&"prop"])
	# Clusters of three, sat on the crown's surface (the bush's local metres, before the 0.8).
	for k in 6:
		var ang := TAU * k / 6.0 + 0.3
		var c := Vector3(cos(ang) * 0.86, 0.55 + 0.16 * (k % 2), sin(ang) * 0.68)
		for j in 3:
			var b := MeshInstance3D.new()
			b.mesh = berry
			b.material_override = berry_mat
			b.position = c + Vector3(0.09 * cos(j * 2.1), 0.08 * (j % 2), 0.09 * sin(j * 2.1))
			fruit.add_child(b)
	_fruit.append(fruit)


## A new day: every bush is ripe again.
func ripen_all() -> void:
	for i in ripe.size():
		set_ripe(i, true)


func set_ripe(i: int, on: bool) -> void:
	if i < 0 or i >= ripe.size():
		return
	ripe[i] = on
	_fruit[i].visible = on


## The bushes picked today, for the save.
func picked_today() -> Array[int]:
	var out: Array[int] = []
	for i in ripe.size():
		if not ripe[i]:
			out.append(i)
	return out


## Pick bush `i` if it is ripe. Returns how many it gave.
func pick(i: int) -> int:
	if i < 0 or i >= ripe.size() or not ripe[i]:
		return 0
	set_ripe(i, false)
	# A PICKUP IS HEARD (friends build): a leafy rustle and a little pip at the bush.
	if is_inside_tree() and i < spots.size():
		var sound := get_node_or_null(^"/root/Sound")
		if sound != null:
			sound.call("play_at", &"forage_pick", spots[i] + Vector3.UP * 0.6)
	picked.emit(i, food_of(i), COUNT)
	return COUNT


func _process(delta: float) -> void:
	_check_t -= delta
	if _check_t > 0.0 or picker == null or not is_instance_valid(picker):
		return
	_check_t = 0.2
	var at := picker.global_position
	for i in spots.size():
		if ripe[i] and Vector2(spots[i].x - at.x, spots[i].z - at.z).length() < PICK_RADIUS:
			pick(i)
