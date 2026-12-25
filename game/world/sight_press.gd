extends Node
## WHAT THE MACHINE DOES TO HER (docs/REVEAL.md): the shots every way into the factory ends on. She comes
## down the yellow slide, the belt takes a step, something over her drips, and at the other end there is a
## jar in her color with the tag still on it. first_sight.gd and its other two ways string them together;
## each shot is a dictionary for systems/cinematic.gd.

const GameProps := preload("res://world/game_props.gd")
const ON_BELT := Vector3(0, 1.32, 30.6)
const UNDER := Vector3(0, 1.32, 35.4)

## first_sight.gd: who she is, and the place.
var fs: Node3D
var _red: OmniLight3D
var _out: Node3D


func w(p: Vector3) -> Vector3:
	return fs.works.call("at", p.x, p.y, p.z)


func _says(take: String, text: String) -> void:
	fs.her.speak("%s/%s" % [fs.who, take], text, Cinematic.shared(get_tree()))


## Before the first of them: she waits behind the mouth of the slide; `facing` is who she looks for.
func begin(glow_at: Vector3) -> void:
	var her: StageActor = fs.her
	her.stop()
	her.visible = false
	her.global_position = w(Vector3(0, 3.0, 26.4))
	her.face(w(Vector3(0, 0, 60)))
	_red = OmniLight3D.new()
	_red.light_color = Color(1.0, 0.12, 0.1)
	_red.light_energy = 0.0
	_red.omni_range = 7.0
	fs.works.add_child(_red)
	_red.position = glow_at
	fs.works.call("hold_belt", true)
	for r: Node3D in fs.works.get("_riders"):
		r.set_meta(&"was", r.scale)


## After the last (or a skip).
func end() -> void:
	fs.works.call("hold_belt", false)
	if _red != null:
		_red.queue_free()
		_red = null
	if fs.her != null:
		fs.her.queue_free()
		fs.her = null
	for r: Node3D in fs.works.get("_riders"):
		if r.has_meta(&"was"):
			r.scale = r.get_meta(&"was")
	if _out != null:
		_out.queue_free()
		_out = null


## Down the slide.
func slide(take: String, text: String) -> Dictionary:
	return {"from": w(Vector3(3.2, 2.7, 32.7)), "to": w(Vector3(3.0, 2.6, 32.6)), "look": w(Vector3(0, 2.1, 29.2)), "time": 3.4, "fov": 52.0,
		"call": func() -> void:
			var her: StageActor = fs.her
			her.visible = true
			her.clip(&"sit", 0.0)
			her.express(&"laugh", 0.0)
			var tw := her.glide([w(Vector3(0, 1.5, 29.4)), w(ON_BELT)], 1.0, Tween.TRANS_QUAD, Tween.EASE_IN)
			tw.tween_callback(func() -> void:
				her.squash(Vector3.UP, 0.25)
				her.clip(&"idle")
				her.express(&"grin", 0.1))
			fs._later(2.0, func() -> void: _says(take, text))}


## The belt takes a step. She is still waving goodbye to you.
func belt() -> Dictionary:
	# (Behind her, so that she is in it all the way.)
	return {"from": w(Vector3(3.4, 5.0, 25.6)), "to": w(Vector3(3.2, 4.8, 26.2)), "look": w(Vector3(0, 1.9, 31.0)), "look_to": w(Vector3(0, 2.1, 33.0)), "time": 3.4, "fov": 46.0,
		"call": func() -> void: step_on()}


func step_on() -> void:
	var her: StageActor = fs.her
	her.clip(&"idle")
	_ride(her, ON_BELT, 3.3)


## `n` stands on the belt from `at`, and goes where it goes, for so long.
func _ride(n: Node3D, at: Vector3, secs: float) -> void:
	var works: Node3D = fs.works
	works.call("on_the_beat")
	works.call("hold_belt", false)
	var was := float(works.call("belt_now"))
	n.global_position = w(at)
	n.create_tween().tween_method(func(_k: float) -> void:
		n.global_position = w(at + Vector3(0, 0, float(works.call("belt_now")) - was)), 0.0, 1.0, secs)


## Something over her drips.
func drip() -> Dictionary:
	return {"time": 2.0, "fov": 34.0, "ease": "hold",
		"setup": func() -> Dictionary:
			var her: StageActor = fs.her
			fs.works.call("hold_belt", true)
			her.global_position = w(UNDER)
			var f := her.face_point()
			return {"from": f + Vector3(0.5, -0.15, -2.4), "look": f + Vector3(0, 0.12, 0)},
		"call": func() -> void:
			fs._later(0.7, func() -> void: fs.her.express(&"oh", 0.1))
			slam_in(3.0)}


## It comes down. `also` happens in the same instant.
func slam(also := Callable()) -> Dictionary:
	return {"from": w(Vector3(1.7, 4.5, 26.9)), "look": w(Vector3(0, 2.7, 35.0)), "time": 2.6, "fov": 44.0, "ease": "hold",
		"call": func() -> void: fs._later(1.0, func() -> void: crush(also))}


func crush(also := Callable()) -> void:
	fs.her.visible = false
	fs.works.call("hold_belt", false)
	burst(fs.works, w(Vector3(0, 1.7, 34.2)))
	Cinematic.shared(get_tree()).kick(0.22)
	if also.is_valid():
		also.call()


## The light it throws on whoever is watching.
func glow() -> void:
	if _red == null:
		return
	var tw := _red.create_tween()
	tw.tween_property(_red, "light_energy", 1.0, 0.3)
	tw.tween_property(_red, "light_energy", 0.25, 1.6)


## What runs out is red. It is not red for long.
func run_on() -> Dictionary:
	return {"from": w(Vector3(8.4, 2.7, 35.0)), "to": w(Vector3(8.0, 3.0, 58.0)), "look": w(Vector3(5.0, 0.3, 40.0)), "look_to": w(Vector3(3.6, 2.6, 66.0)), "time": 5.6, "fov": 56.0}


## The end of the belt: a jar in her color, and the tag still on it.
func out() -> Dictionary:
	return {"from": w(Vector3(2.7, 2.3, 64.6)), "to": w(Vector3(1.9, 2.1, 64.2)), "look": w(Vector3(0, 1.65, 62.8)), "time": 4.4, "fov": 38.0,
		"call": func() -> void:
			# The tune off the front door, slower.
			SceneSound.play(fs.ranch, &"acres_low")
			for r: Node3D in fs.works.get("_riders"):
				r.scale = Vector3.ONE * 0.001
			_out = her_jar(1.9)
			fs.works.add_child(_out)
			# Two steps of the belt, and it stops before you.
			_ride(_out, Vector3(0, 1.31, 60.0), 2.95)
			fs._later(2.95, func() -> void:
				if _out != null and is_instance_valid(_out):
					fs.works.call("hold_belt", true))}


## So that the first press comes down `secs` from now.
func slam_in(secs: float) -> void:
	var beat := float(fs.works.get("BEAT"))
	fs.works.set("_t", beat * 100.0 - secs)
	fs.works.set("_last_beat", int((beat * 100.0 - secs) / beat))


func her_jar(s: float) -> Node3D:
	var n := Node3D.new()
	var j := GameProps.make(&"color_jar")
	GameProps.tint(j, fs._coat(), 0.45)
	j.scale = Vector3.ONE * s
	n.add_child(j)
	# Tied round its neck, hanging down the front. (Hers has two cords made for a pony's neck: on the jar they stuck
	# out into nothing beside it.)
	var tag := GameProps.make(&"jar_tag")
	n.add_child(tag)
	tag.scale = Vector3.ONE * s
	return n


## Cartoon, and no less for it.
static func burst(on: Node3D, at: Vector3, way := Vector3(0, 0.5, -1)) -> void:
	var p := GPUParticles3D.new()
	var m := ParticleProcessMaterial.new()
	m.direction = way
	m.spread = 65.0
	m.initial_velocity_min = 3.0
	m.initial_velocity_max = 9.0
	m.gravity = Vector3(0, -14, 0)
	m.scale_min = 0.4
	m.scale_max = 1.6
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(1.0, 0.1, 0.5)
	p.process_material = m
	var ball := SphereMesh.new()
	ball.radius = 0.09
	ball.height = 0.22
	ball.radial_segments = 8
	ball.rings = 5
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.62, 0.02, 0.07)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ball.material = mat
	p.draw_pass_1 = ball
	p.amount = 130
	p.lifetime = 1.3
	p.one_shot = true
	p.explosiveness = 0.97
	p.visibility_aabb = AABB(Vector3(-9, -5, -9), Vector3(18, 14, 18))
	on.add_child(p)
	p.global_position = at
	p.emitting = true
	p.finished.connect(p.queue_free)
