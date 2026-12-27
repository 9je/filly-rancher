extends Node3D
## One of Lyra's HANDS (lyra.gd): light, five fingers and a cuff (assets/models/games/ly_hand.glb). Its wrist is the origin, its
## fingers +y, its palm +z. It floats, points, wags, runs on its fingertips, and holds itself up to be slapped.

const GameProps := preload("res://world/game_props.gd")
const LIGHT := Color(1.0, 0.86, 0.35)

var fingers: Array[Node3D] = []
var thumb: Node3D
var side := 1.0
var body: Node3D
## Each finger's bend, radians, toward the palm; the thumb's last.
var bend: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var want: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var _wag := 0.0
var _back := Vector3.ZERO


func build(side_: float) -> void:
	side = side_
	body = GameProps.make(&"ly_hand")
	add_child(body)
	# (A left one is a right one in the mirror.)
	body.scale = Vector3(side, 1, 1)
	GameProps.tint(body, LIGHT, 0.22)
	for i in 4:
		fingers.append(body.find_child("F%d*" % i, true, false) as Node3D)
	thumb = body.find_child("Thumb*", true, false) as Node3D
	visible = false


func pose(what: StringName) -> void:
	_wag = 0.0
	match what:
		&"spread":
			want = [0.0, 0.0, 0.0, 0.0, 0.0]
		&"thumb":
			want = [1.9, 1.9, 1.9, 1.9, -0.25]
		&"wag":
			want = [0.0, 1.9, 1.9, 1.9, 0.9]
			_wag = 1.1


func _bend(delta: float) -> void:
	for i in 5:
		bend[i] = lerpf(bend[i], want[i], 1.0 - exp(-14.0 * delta))
		var f := thumb if i == 4 else fingers[i]
		if f != null:
			f.rotation.x = bend[i]


## Its palm toward `palm`, its fingers toward `up`; k: how far it gets there.
func turn_to(palm: Vector3, up: Vector3, k: float) -> void:
	var z := palm.normalized()
	var x := up.cross(z).normalized()
	var b := Basis(x, z.cross(x), z)
	var s := scale
	basis = Basis(basis.orthonormalized().get_rotation_quaternion().slerp(b.get_rotation_quaternion(), clampf(k, 0.0, 1.0))).scaled_local(s)


## About `at`, waving a little, each finger on its own.
func float_by(at: Vector3, palm: Vector3, t: float, delta: float) -> void:
	var k := 1.0 - exp(-7.0 * delta)
	global_position = global_position.lerp(at + Vector3(0, 0.08 * sin(t * 3.0 + side), 0), k)
	turn_to(palm, Vector3.UP.rotated(palm.normalized(), 0.25 * side + 0.2 * sin(t * 4.0 + side)), k)
	for i in 5:
		want[i] = 0.35 + 0.35 * sin(t * 6.0 + i * 0.9)
	_bend(delta)


## On its fingertips, wrist up, running along `way` (run 1) or drumming where it stands (0). at: the grass under it.
func stand_on(at: Vector3, way: Vector3, run: float, t: float, delta: float) -> void:
	var k := 1.0 - exp(-12.0 * delta)
	var high := 0.86 * scale.x + 0.05 * absf(sin(t * 15.0)) * run
	global_position = global_position.lerp(at + Vector3(0, high, 0), maxf(k, 0.35))
	if _wag > 0.0:
		_wag -= delta
		turn_to(-way, Vector3.UP.rotated(way, 0.5 * sin(t * 16.0)), k)
		global_position.y = at.y + 0.5
		_bend(delta)
		return
	# Its back to where it goes, fingers down.
	turn_to(-way, Vector3.DOWN + way * 0.25, k)
	for i in 4:
		want[i] = (0.55 * sin(t * 19.0 + i * PI * 0.62)) if run > 0.5 else 0.12 + 0.4 * maxf(0.0, sin(t * 9.0 - i * 0.7))
	want[4] = 0.5
	for i in 4:
		bend[i] = want[i]
	_bend(delta)


## As tall as you, its palm out to you.
func stand_up(at: Vector3, palm: Vector3, size: float, delta: float) -> void:
	var k := 1.0 - exp(-9.0 * delta)
	scale = scale.lerp(Vector3.ONE * size, k)
	global_position = global_position.lerp(at, k)
	turn_to(palm, Vector3.UP, k)
	_bend(delta)


## Slapped: over backwards, and up again.
func smack(way: Vector3) -> void:
	var tw := create_tween()
	tw.tween_property(self, "global_position", global_position + way * 0.7, 0.09)
	tw.tween_property(self, "scale", Vector3.ONE * 1.25, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
