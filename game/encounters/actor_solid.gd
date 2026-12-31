extends CharacterBody3D
## YOU DO NOT WALK THROUGH SOMEPONY IN A STORY (docs/REPEATS.md 2). BodySpace keeps the herd out of a StageActor, but you are never slid
## by it, so she needs something you bump into: a capsule like everypony's. She is moved about by scenes, and you with her, so it is there
## only while it can not push you: no film on, you on your own hooves, and clear of her. It goes when she comes to you, and when you
## have leaned on it for a while: nopony hems you in.
const Layers := preload("res://world/collision_layers.gd")
const RADIUS := 0.42
const HIGH := 1.3
## Two of them touching, and a little.
const CLEAR := RADIUS * 2.0 + 0.04
const LOOKS := 4.0
const LEANS := 2.5

var _shape := CollisionShape3D.new()
var _leant := 0.0
var _let := false
static var _you: Node3D = null


func _init() -> void:
	name = "Solid"
	collision_layer = Layers.PONY
	collision_mask = 0
	var c := CapsuleShape3D.new()
	c.radius = RADIUS
	c.height = HIGH
	_shape.shape = c
	_shape.position.y = HIGH * 0.5
	_shape.disabled = true
	add_child(_shape)


func solid() -> bool:
	return not _shape.disabled


func _physics_process(delta: float) -> void:
	var on := _may(delta)
	if on == _shape.disabled:
		_shape.disabled = not on


func _may(delta: float) -> bool:
	if not is_instance_valid(_you) or not _you.is_inside_tree():
		_you = null
		for m: Variant in BodySpace._members:
			if is_instance_valid(m) and (m as Node).has_method(&"get_magic_beam"):
				_you = m
		if _you == null:
			return false
	var her := get_parent() as Node3D
	var d := her.global_position - _you.global_position
	var flat := Vector2(d.x, d.z).length()
	if flat > LOOKS or absf(d.y) > HIGH:
		_let = false
		_leant = 0.0
		return false
	if Cinematic.is_playing() or "carried" in _you and _you.get("carried") != Vector3.INF or (her.call(&"body_footprint") as Dictionary).is_empty():
		return false
	if flat < CLEAR - 0.08:
		return false
	if flat < CLEAR + 0.15 and Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back").length() > 0.4 \
			and _you is CharacterBody3D and (_you as CharacterBody3D).get_real_velocity().length() < 0.3:
		_leant += delta
		_let = _let or _leant > LEANS
	elif flat > CLEAR + 0.4:
		_leant = 0.0
		_let = false
	return not _let and (solid() or flat > CLEAR)
