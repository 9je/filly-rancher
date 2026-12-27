class_name Forage
extends Node3D
## WILD FOOD (OVERHAUL M5, docs/DEPTH.md; owner 2026-12-14: "what are you supposed to do when
## you fill your pens and have no money, except sleep"). Bushes around the valley's meadows
## ripen at every dawn. Walk through a ripe one and its fruit goes in the pantry: a broke
## rancher can still feed her ponies if she goes and looks.
##
## The ranch places it (`centres`), saves which were picked today, and hears `picked`.

signal picked(index: int, food: StringName, count: int)

const PER_CENTRE := 3
const RING_MIN := 9.0
const RING_MAX := 17.0
const PICK_RADIUS := 1.7
## What each bush grows, by index, and how many per picking.
const FOODS: Array[StringName] = [&"apple", &"daisy", &"carrot", &"daffodil"]
const COUNT := 2
const GameProps := preload("res://world/game_props.gd")
## How many a ripe one shows, what each food grows on, and how big that is worn.
const FRUIT := 8
const GROWS_ON := {&"apple": &"wild_bush", &"daisy": &"wild_tuft", &"carrot": &"wild_mound", &"daffodil": &"wild_tuft"}
const BUSH_SIZE := {&"apple": 0.85, &"daisy": 1.1, &"carrot": 1.0, &"daffodil": 1.1}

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


## The food as it grows (N39: "it just looks like shit", plain balls on a green lump before): an
## apple bush, daisies or daffodils standing in a clump of blades, carrots shouldering up out of
## a patch of soil. The plant stays when it is picked; what you picked is gone till morning.
func _add_bush(at: Vector3, i: int) -> void:
	var food := food_of(i)
	var bush := GameProps.make(GROWS_ON[food])
	bush.name = "Bush%d" % i
	add_child(bush)
	bush.global_position = at
	bush.scale = Vector3.ONE * float(BUSH_SIZE[food])
	bush.rotation.y = float(i) * 2.1
	var fruit := Node3D.new()
	fruit.name = "Fruit"
	bush.add_child(fruit)
	var rng := RandomNumberGenerator.new()
	rng.seed = i + 7
	for k in FRUIT:
		var n := GameProps.make(food)
		fruit.add_child(n)
		var yaw := TAU * (k + rng.randf_range(-0.2, 0.2)) / float(FRUIT)
		var out := Vector3(sin(yaw), 0, cos(yaw))
		var inner := k % 2 == 1
		match food:
			&"apple":
				# Hung on the crown's skin (the bush is about a flat-bottomed egg 2.1 x 1.25).
				var up := 0.82 if inner else 0.42
				n.position = Vector3(out.x * 1.06, 0, out.z * 0.92) * (0.62 if inner else 0.96) + Vector3(0, up + 0.1, 0)
				n.rotation = Vector3(0.3, yaw, 0)
				n.scale = Vector3.ONE * 0.85
				GameProps.tint(n, Color(0.93, 0.17, 0.14), 0.1)
			&"carrot":
				n.position = out * (0.2 if inner else 0.52) + Vector3(0, -0.04, 0)
				n.rotation = Vector3(0.28 if not inner else 0.1, yaw, 0)
				n.scale = Vector3.ONE * rng.randf_range(0.8, 1.0)
				GameProps.tint(n, Color(1.0, 0.52, 0.12), 0.1)
			_:
				n.position = out * (0.2 if inner else 0.5) + Vector3(0, 0.82 if inner else rng.randf_range(0.55, 0.68), 0)
				n.rotation = Vector3(0.35 if inner else 0.7, yaw, 0)
				n.scale = Vector3.ONE * (1.25 if inner else 1.1)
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
		if ripe[i] and absf(spots[i].y - at.y) < 3.5 and Vector2(spots[i].x - at.x, spots[i].z - at.z).length() < PICK_RADIUS:
			pick(i)
