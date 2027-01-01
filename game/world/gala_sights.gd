extends Node3D
## WHAT GOES ON AT THE GALA WHILE YOU ARE BUSY (world/gala_story.gd). "The Best Night Ever" (S1E26), as its pictures show it:
## Spike by himself outside, who had meant to show them all of Canterlot; Applejack behind her cart in the palace garden,
## among ponies who have eaten; Soarin going about with a pie on his nose, and then without. And fireworks, the first evening.
## Nothing here asks anything of you. Whoever is not coming back is not here either.
## Ours: where the pie comes down.

const GameProps := preload("res://world/game_props.gd")
const Bark := preload("res://ui/bark.gd")
const SpikeScript := preload("res://world/spike_actor.gd")
const Crowd := preload("res://world/gala_crowd.gd")
const LayersScript := preload("res://world/collision_layers.gd")
## In the garden, from its middle: right of where you come out, and off the way the cake goes.
const CART := Vector2(3.4, 16.7)
const SOARIN := Vector2(-0.6, 18.1)
const AJ := &"applejack"
const SO := &"soarin"
const COLORS := ["ff6fb5", "ffd84a", "7fd4ff", "b98cff", "8dfab0"]
## Over the roofs, to either side of the towers.
const UP := [Vector3(-15, 40, -6), Vector3(13, 46, -14), Vector3(-4, 52, -20), Vector3(22, 38, 2), Vector3(-24, 45, -2)]

var story: Node3D
var player: Node3D
var place: Node3D
var spike: Node3D
var aj: StageActor
var so: StageActor
var _cart: Node3D
var _solid: StaticBody3D
var _pie: Node3D
var _was := ""
var _next := 1.0
var _shot := 0
var _bursts: Array[CPUParticles3D] = []
var _told := false
var _pie_t := -1.0
var _pie_from := Vector3.ZERO


func setup(story_: Node3D, player_: Node3D) -> void:
	name = "GalaSights"
	story = story_
	player = player_
	place = story.get("place")


func _at(x: float, z: float, up := 0.0) -> Vector3:
	return place.call("at", x, z, up)


func _gz() -> float:
	return place.get("GZ")


func _ours(id: StringName) -> bool:
	return not StageActor.is_gone(story.get("ranch"), id)


func _process(delta: float) -> void:
	if place == null or not bool(place.get("inside")):
		if _was != "":
			_all_home()
		return
	var mode: String = story.get("mode")
	var dull: bool = story.call("gray")
	if mode != _was:
		_was = mode if mode != "" else "?"
		if mode == "garden":
			_told = false
	var at_court: bool = (place.call("group", &"court") as Node3D).visible and float((place.call("here") as Vector2).y) > 26.0
	if at_court and not dull:
		_fire(delta)
		_by_the_door()
	if spike != null:
		spike.visible = at_court and mode in ["court", "door"]
	if dull:
		return
	var out: bool = (place.call("group", &"garden") as Node3D).visible and mode == "garden"
	# (Her and him: asked for while you are still on your way there.)
	if aj == null and _ours(AJ) and mode in ["hall", "ball", "dance", "garden"] and StageActor.may_stand(AJ):
		aj = StageActor.spawn(self, AJ, _at(5.5, _gz() + 16.9))
		aj.visible = false
	elif so == null and _ours(SO) and mode in ["hall", "ball", "dance", "garden"] and StageActor.may_stand(SO):
		so = StageActor.spawn(self, SO, _at(SOARIN.x, _gz() + SOARIN.y))
		so.visible = false
	elif _cart == null and mode in ["ball", "dance", "garden"]:
		_cart = GameProps.make(&"apple_cart")
		add_child(_cart)
		_cart.global_position = _at(CART.x, _gz() + CART.y)
		_cart.rotation.y = PI
		_solid = StaticBody3D.new()
		_solid.collision_layer = 0
		_solid.collision_mask = 0
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(2.4, 2.4, 1.4)
		cs.shape = bs
		_solid.add_child(cs)
		_cart.add_child(_solid)
		_pie = GameProps.make(&"pie")
		add_child(_pie)
	for n: Node3D in [aj, _cart, so, _pie]:
		if n != null and n.visible != out:
			n.visible = out
			if n == _cart:
				_solid.collision_layer = LayersScript.TERRAIN if out else 0
			if n == aj:
				aj.face(_at(0, _gz() + 23.0))
				aj.clip(&"idle", 0.0)
				aj.express(&"deadpan", 0.0)
			elif n == so:
				so.global_position = _at(SOARIN.x, _gz() + SOARIN.y)
				so.face(_at(-3.0, _gz() + 21.0))
				so.clip(&"idle", 0.0)
				so.express(&"happy", 0.0)
				_pie_t = -1.0
	if out and _pie != null:
		_the_pie(delta)


# --- the pie ----------------------------------------------------------------------------------------------

## On his nose till you are near enough to see it. Then back where it came from, which is another two bits.
func _the_pie(delta: float) -> void:
	if so == null or aj == null:
		_pie.global_position = _at(CART.x, _gz() + CART.y + 0.2, 1.32)
		return
	var nose := so.face_point() - so.global_basis.z * 0.32 + Vector3(0, 0.10, 0)
	if _pie_t < 0.0:
		_pie.global_position = nose
		_pie.rotation = Vector3(0.05 * sin(Time.get_ticks_msec() * 0.004), 0, 0.07 * sin(Time.get_ticks_msec() * 0.0031))
		if not _told and not Cinematic.is_playing() and player.global_position.distance_to(so.global_position) < 12.5:
			_told = true
			_pie_t = -0.001
			_pie_from = nose
			get_tree().create_timer(1.6, false).timeout.connect(_goes)
		return
	_pie_t += delta
	var k := clampf(_pie_t / 1.15, 0.0, 1.0)
	_pie.global_position = _pie_from.lerp(_at(CART.x, _gz() + CART.y + 0.2, 1.32), k) + Vector3(0, 2.6 * sin(PI * k), 0)
	_pie.rotation = Vector3(TAU * k, 0, 0)


func _goes() -> void:
	if _was != "garden" or not is_instance_valid(so) or not is_instance_valid(aj):
		return
	_pie_t = 0.0
	_pie_from = _pie.global_position
	so.express(&"oh", 0.05)
	Bark.pop(so, "MY PIE!", 1.6, SO)
	story.call("snd", "wobble", so.global_position, 0.0, 10.0)
	await get_tree().create_timer(1.15, false).timeout
	if not is_instance_valid(aj) or not is_instance_valid(so) or not aj.visible:
		return
	story.call("snd", "plop", _pie.global_position, 0.0, 10.0)
	so.face(_cart.global_position)
	await get_tree().create_timer(0.8, false).timeout
	if not is_instance_valid(aj) or not is_instance_valid(so) or not aj.visible:
		return
	aj.express(&"happy", 0.1)
	Bark.pop(aj, "Two bits. ...Again.", 2.4, AJ)
	so.express(&"sad", 0.3)


# --- the one outside ----------------------------------------------------------------------------------------

func _by_the_door() -> void:
	if spike == null:
		spike = SpikeScript.new()
		add_child(spike)
		spike.global_position = _at(6.0, 32.2)
		spike.rotation.y = 0.0
		spike.set("_yaw", 0.0)
		spike.set("player", player)
		return
	if spike.visible and not spike.has_meta(&"said") and not Cinematic.is_playing() and player.global_position.distance_to(spike.global_position) < 7.5:
		spike.set_meta(&"said", true)
		Bark.pop(spike, "Donut Joe's, after? Anypony?" if story.call("again") else "I had a whole tour planned.", 3.2)


# --- over the roofs -------------------------------------------------------------------------------------------

func _fire(delta: float) -> void:
	_next -= delta
	if _next > 0.0:
		return
	_next = [1.5, 0.45, 2.1, 1.2, 0.35, 2.6][_shot % 6]
	if _bursts.size() < 4:
		_bursts.append(_burst(_bursts.size()))
	var b := _bursts[_shot % _bursts.size()]
	var p: Vector3 = UP[(_shot * 2) % UP.size()]
	b.global_position = _at(p.x, p.z, p.y)
	b.color = Color(COLORS[_shot % COLORS.size()])
	b.restart()
	b.emitting = true
	_shot += 1
	story.call("snd", "pop", b.global_position, 2.0, 40.0, 0.38 + 0.05 * (_shot % 3))


## A ball of stars that hang, and fall a little, and go out small.
func _burst(i: int) -> CPUParticles3D:
	var c := CPUParticles3D.new()
	c.emitting = false
	c.one_shot = true
	c.explosiveness = 1.0
	c.amount = 70
	c.lifetime = 1.9
	c.direction = Vector3.UP
	c.spread = 180.0
	c.initial_velocity_min = 11.0 + i
	c.initial_velocity_max = 12.5 + i
	c.damping_min = 6.5
	c.damping_max = 7.0
	c.gravity = Vector3(0, -2.2, 0)
	var size := Curve.new()
	size.add_point(Vector2(0, 1.0))
	size.add_point(Vector2(0.6, 0.8))
	size.add_point(Vector2(1, 0.0))
	c.scale_amount_curve = size
	var ball := SphereMesh.new()
	ball.radius = 0.24
	ball.height = 0.48
	ball.radial_segments = 6
	ball.rings = 3
	c.mesh = ball
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.disable_fog = true
	c.material_override = m
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(c)
	return c


func _all_home() -> void:
	_was = ""
	_told = false
	_pie_t = -1.0
	for n: Variant in [spike, aj, so, _cart, _pie]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	for b in _bursts:
		if is_instance_valid(b):
			b.queue_free()
	_bursts.clear()
	spike = null
	aj = null
	so = null
	_cart = null
	_pie = null
