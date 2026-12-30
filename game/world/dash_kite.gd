extends "res://world/kept_story.gd"
## THE SAFETY LINE. Rainbow Dash's own story, once she lives with you. Too windy to fly, so she has tied herself to you,
## and that makes her a kite. Hold E and she climbs, let go and she sinks, left and right she leans.
## When it gusts, let go, or it takes her: the wind says so half a second before.
## Day 1: rings of cloud. Day 2: things blow out of Sunny Acres' chimney; she catches them. Day 3: her best nap cloud is
## right over it, always warm. She takes a look at what it is made of.
## What stays: her cloud, on the end of the line, over your lawn.

const CallsYou := preload("res://world/calls_you.gd")
const WingScript := preload("res://encounters/wing_open.gd")
const FlyPoseScript := preload("res://encounters/fly_pose.gd")
const GroundCue := preload("res://world/ground_cue.gd")

const STAND := Vector2(-106.0, 3.2)
## How far in front of you she flies, and how far she may go: left and right, low and high.
const OUT := 12.0
const SIDE := 8.0
const LOW := 1.6
const HIGH := 14.0
const LIFT := 11.0
const FALL := 7.5
const LEAN := 11.5
## A gust: how often, how long before it you hear it, how long it blows.
const GUST := 5.2
const HEARD := 0.75
const BLOWS := 1.3
## The rope she has when she starts, and what you pay out a second while you hold.
const ROPE := 6.0
const PAYS := 0.75
const NEAR := 1.35
const COAT := Color(0.47, 0.76, 0.95)
## Left-right, and height.
const RINGS: Array[Vector2] = [Vector2(0, 5.5), Vector2(-3.5, 8.0), Vector2(-6.0, 4.5), Vector2(-1.0, 3.2), Vector2(4.0, 6.0), Vector2(6.5, 10.0), Vector2(1.5, 12.0), Vector2(-3.0, 9.0),
	Vector2(-6.5, 11.5), Vector2(-7.0, 6.0), Vector2(-3.0, 2.6), Vector2(2.0, 4.0), Vector2(3.0, 8.5), Vector2(7.0, 5.0), Vector2(3.5, 2.4), Vector2(0, 7.0)]
const LOOSE: Array = [["letter", Vector2(-3, 6)], ["dove_hat", Vector2(2.5, 8)], ["letter", Vector2(5.5, 4.5)], ["ribbon_bow", Vector2(0, 3.5)], ["sun_tag", Vector2(-5, 7.5)], ["aj_pail", Vector2(-1.5, 11)], ["letter", Vector2(4, 10)], ["ribbon_bow", Vector2(0.5, 5.5)]]
const EVERY := 2.5
const COMES := 3.6
const UP: Array[Vector2] = [Vector2(3.0, 5.0), Vector2(-4.0, 7.0), Vector2(4.5, 9.5), Vector2(-3.0, 12.0), Vector2(3.0, 14.5)]
const PAY := 60

## The probe reads these.
var at := Vector2(0, 4.0)
var goal := Vector2.ZERO
var got := 0
var holding := false
## 0 still, 1 you hear it coming, 2 it blows.
var wind := 0
var rope := 99.0
var spins := 0

var _v := Vector2.ZERO
var _wings: SkeletonModifier3D
var _pose: SkeletonModifier3D
var _line: MeshInstance3D
var _ring: MeshInstance3D
var _things: Array = []
var _clock := 0.0
var _home: Node3D
var _call_t := 0.0
var _spin := 0.0
var _dir := 1.0
var _yell := 0.0
var _basket: Array[StringName] = []


func _init() -> void:
	name = "DashKite"
	HER = &"rainbowdash"
	KEY = "kite"
	card = "Rainbow Dash and a rope"


func place() -> Vector2:
	return STAND


## Over the chimney of Sunny Acres.
func chimney() -> Vector3:
	var stack: Node3D = ranch.find_child("SunnyBack", true, false)
	return stack.to_global(Vector3(-1.5, 15.2, 1.5)) if stack != null else _g(STAND + Vector2(18, -4), 15.0)


## In the sheet of air she flies in. On the third day it leans in over the roof the higher she gets.
func _air(p: Vector2) -> Vector3:
	var flat := _g(STAND)
	var w := flat + Vector3(OUT, p.y, p.x)
	if n == 2:
		w.x = lerpf(w.x, chimney().x - 0.4, smoothstep(9.0, 15.0, p.y))
	return w


static func blowing(t: float) -> int:
	var u := fmod(t, GUST)
	return 2 if u > GUST - BLOWS else 1 if u > GUST - BLOWS - HEARD else 0


static func step(p: Vector2, v: Vector2, up: bool, lean: float, gust: float, dt: float, high: float) -> Array:
	v.y += (LIFT if up else -FALL) * dt
	v.x += (lean * LEAN + gust) * dt
	v *= exp(-1.7 * dt)
	p += v * dt
	if p.y < LOW or p.y > high:
		v.y *= -0.25
	if absf(p.x) > SIDE:
		v.x *= -0.25
	return [Vector2(clampf(p.x, -SIDE, SIDE), clampf(p.y, LOW, high)), v]


# --- what lies there -------------------------------------------------------------------------------------------------------

func _keep() -> void:
	var want := _has("kite_done") and state == OFF and _far(_g(STAND)) < 85.0
	if want and _home == null:
		_home = Node3D.new()
		add_child(_home)
		var foot := _g(STAND + Vector2(1.0, 1.0))
		_prop(_home, &"aj_post", foot)
		var up := foot + Vector3(1.2, 6.4, 0.4)
		_prop(_home, &"nap_cloud", up, 0.6, 1.0)
		var l := _rope_mesh_on(_home)
		_draw(l, foot + Vector3(0, 0.85, 0), up, 0.25, 0.0, 0.03)
	elif not want and _home != null:
		_home.queue_free()
		_home = null


func _rope_mesh_on(on: Node3D) -> MeshInstance3D:
	var l := _rope_mesh_free()
	on.add_child(l)
	l.global_transform = Transform3D.IDENTITY
	return l


func _rope_mesh_free() -> MeshInstance3D:
	var l := MeshInstance3D.new()
	l.mesh = ImmediateMesh.new()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("d8b878")
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	l.material_override = m
	l.custom_aabb = AABB(Vector3(-200, -50, -200), Vector3(400, 200, 400))
	return l


func _lay() -> void:
	her = StageActor.spawn(_set, HER, _g(STAND + Vector2(1.6, 0)))
	her.acting.coat_override = COAT
	her.acting.painted_lid = false
	var sk := her.body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_wings = WingScript.attach(sk)
	_pose = FlyPoseScript.attach(sk)
	_wings.influence = 0.0
	_pose.influence = 0.0
	her.face(_g(STAND + Vector2(-6, 5)))
	her.express(&"grin", 0.0)
	_call_t = 1.0


func _struck() -> void:
	_cam(false)
	_wings = null
	_pose = null
	_line = null
	_ring = null
	_things = []
	if player != null:
		player.set_physics_process(true)


# --- E -----------------------------------------------------------------------------------------------------------------------

func offer(_from: Vector3) -> String:
	if her == null or Cinematic.is_playing():
		return ""
	if state == WAITS:
		return "hold Dash's rope" if _far(her.global_position) < 3.2 else ""
	return "hold to pull her up" if state == PLAY and _clock < 6.0 else ""


func use() -> bool:
	if offer(player.global_position) == "":
		return false
	if state == WAITS:
		_begin()
	return true


func _begin() -> void:
	state = BUSY
	her.face(player.global_position)
	await film([_on_her(4.4, 0.6, 2.7, func() -> void:
		her.express(&"grin", 0.1)
		_after(0.5, func() -> void: _speak(["line", "blow", "nap"][n], ["Safety line! For YOUR safety.", "Stuff keeps blowing out of there.", "My best nap cloud's up there!"][n])))], her.global_position)
	if her == null:
		return
	ranch.call("_place_player", _g(STAND, 0.05), -PI * 0.5)
	player.velocity = Vector3.ZERO
	player.set_physics_process(false)
	at = Vector2(0, 2.4)
	_v = Vector2(0, 4.0)
	got = 0
	_clock = 0.0
	_basket = []
	wind = 0
	spins = 0
	_spin = 0.0
	rope = ROPE if n == 2 else 99.0
	PonyWings.set_spread(her.body, true)
	_wings.influence = 1.0
	_pose.influence = 0.35
	her.clip(&"idle", 0.1)
	_line = _rope_mesh_on(_set)
	_ring = MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.95
	t.outer_radius = 1.45
	t.rings = 20
	t.ring_segments = 10
	_ring.mesh = t
	var src := StandardMaterial3D.new()
	src.albedo_color = Color(1.0, 0.97, 1.0)
	_ring.material_override = ToonStyler.to_toon(src, ToonStyler.PRESETS[&"prop"])
	_ring.rotation.z = PI * 0.5
	_set.add_child(_ring)
	_ring.visible = false
	if n == 1:
		for i in LOOSE.size():
			var g := _prop(_set, StringName(LOOSE[i][0]), chimney(), 0.0, 1.5)
			g.visible = false
			_things.append([g, EVERY * i + 1.5, false])
	state = PLAY
	_cam(true)
	SceneSound.play(ranch, &"whoosh_by", -6.0)


## From behind and below you: the rope goes up, and she is on the end of it.
func _cam(on: bool) -> void:
	var c := get_node_or_null(^"KiteCam") as Camera3D
	if on and c == null:
		c = Camera3D.new()
		c.name = "KiteCam"
		c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(c)
		c.fov = 58.0
		c.look_at_from_position(_g(STAND + Vector2(-4.6, 2.0), 1.35), _g(STAND + Vector2(OUT, 0), 6.6))
	if on:
		c.make_current()
	elif c != null:
		var rig := ranch.get("_rig") as Node
		if rig != null and rig.has_method("get_camera"):
			(rig.call("get_camera") as Camera3D).make_current()
		c.queue_free()


func _process(delta: float) -> void:
	_t += delta
	if her == null or Cinematic.is_playing():
		return
	if state == WAITS:
		_call_t -= delta
		if _call_t <= 0.0 and _far(her.global_position) < 20.0 and CallsYou.may(ranch, her):
			_call_t = 11.0
			BarkScript.pop(her, ["Too windy? No such thing.", "Bet I can catch it all.", "Come on! It's always warm."][n], 3.2, HER)
	elif state == PLAY:
		_fly(delta)


func _fly(delta: float) -> void:
	_clock += delta
	holding = InputMap.has_action(&"interact") and Input.is_action_pressed(&"interact")
	var lean := Input.get_axis(&"move_left", &"move_right")
	var was := wind
	wind = blowing(_clock)
	if wind != was:
		if wind == 1:
			_dir = -_dir
			SceneSound.play(ranch, &"whoosh_by", -5.0, 0.7)
			_streak()
		elif wind == 2 and _yell <= 0.0 and spins == 0:
			_yell = 3.0
			BarkScript.pop(her, "Let go!", 1.2, HER)
	# Held against it, the rope hums and it throws her about.
	if wind == 2 and holding and _spin <= 0.0 and fmod(_clock, GUST) > GUST - BLOWS + 0.35:
		_spin = 1.1
		spins += 1
		_v = Vector2(_dir * 9.0, -9.0)
		SceneSound.play(ranch, &"boing", -4.0, 0.8)
		her.express(&"dazed_goofy" if spins % 2 == 0 else &"gasp", 0.05)
	elif _spin > 0.0:
		_spin -= delta
		if _spin <= 0.0:
			her.express(&"grin", 0.1)
	if n == 2 and holding and _spin <= 0.0:
		rope = minf(rope + PAYS * delta * (1.0 if at.y > rope - 2.5 else 0.0), HIGH + 5.0)
	var gust := 2.2 * sin(_t * 0.9) + (_dir * 6.0 if wind == 2 else 0.0)
	var r := step(at, _v, holding and _spin <= 0.0, lean, gust, minf(delta, 0.05), minf(rope, HIGH + (5.0 if n == 2 else 0.0)))
	at = r[0]
	_v = r[1]
	_set_her(delta)
	_draw(_line, _mouth(), her.global_position + Vector3(0, 0.55, 0), 0.25 if holding else 1.1, 0.06 if holding and wind > 0 else 0.0, 0.03)
	_yell -= delta
	match n:
		1:
			_catch(delta)
		_:
			var way := RINGS if n == 0 else UP
			goal = way[got] if got < way.size() else _over()
			_ring.visible = true
			_ring.global_position = _air(goal) + Vector3(0, 0.12 * sin(_t * 2.0), 0)
			_ring.scale = Vector3.ONE * (1.0 + 0.05 * sin(_t * 5.0))
			if at.distance_to(goal) < NEAR:
				got += 1
				_pop()
				if got >= way.size() + int(n == 2):
					_finish()


## Where the smoke comes out, in her sheet of air.
func _over() -> Vector2:
	var c := chimney()
	return Vector2(clampf(c.z - _g(STAND).z, -SIDE, SIDE), c.y - _g(STAND).y + 1.7)


func _set_her(delta: float) -> void:
	her.global_position = _air(at)
	# She looks back at you, and leans the way she goes.
	her.face(player.global_position)
	her.rotation.z = lerpf(her.rotation.z, clampf(_v.x * 0.09, -0.7, 0.7), clampf(delta * 8.0, 0.0, 1.0))
	if _spin > 0.0:
		her.rotation.y += _spin * 14.0
	her.rotation.x = lerpf(her.rotation.x, clampf(_v.y * 0.07, -0.5, 0.5), clampf(delta * 8.0, 0.0, 1.0))


## What the wind looks like: white strokes across the lawn, the way it will blow.
func _streak() -> void:
	for i in 9:
		var s := MeshInstance3D.new()
		var b := CapsuleMesh.new()
		b.radius = 0.045
		b.height = 3.4
		s.mesh = b
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(1, 1, 1, 0.0)
		s.material_override = m
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_set.add_child(s)
		var from := _air(Vector2(-_dir * 13.0, 1.5 + 1.5 * i)) + Vector3(randf_range(-3.0, 2.0), randf_range(-0.5, 0.5), 0)
		s.global_position = from
		s.rotation.x = PI * 0.5
		var wait := 0.12 * (i * 5 % 9)
		var tw := s.create_tween().set_parallel()
		tw.tween_property(m, "albedo_color:a", 0.65, 0.2).set_delay(wait)
		tw.tween_property(s, "global_position:z", from.z + _dir * 26.0, 0.95).set_delay(wait)
		tw.tween_property(m, "albedo_color:a", 0.0, 0.25).set_delay(wait + 0.7)
		tw.chain().tween_callback(s.queue_free)


func _pop() -> void:
	SceneSound.play(ranch, &"pop_up", -8.0, 1.0 + 0.06 * got)
	var where := _ring.global_position
	for i in 10:
		var a := TAU * i / 10.0
		var p := _prop(_set, &"cloud", where + Vector3(0, sin(a), cos(a)) * 1.1, a, 0.22)
		var tw := p.create_tween().set_parallel()
		tw.tween_property(p, "global_position", where + Vector3(-0.6, sin(a) * 2.4, cos(a) * 2.4), 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(p, "scale", Vector3.ONE * 0.01, 0.5)
		tw.chain().tween_callback(p.queue_free)
	if _yell <= 0.0:
		_yell = 4.0
		BarkScript.pop(her, ["Woo-hoo!", "Did you see that?", "More rope!", "Again!"][got % 4], 1.4, HER)


## Out of the chimney, over the lawn, and past her or not.
func _catch(_delta: float) -> void:
	var next := -1
	for i in _things.size():
		var g: Node3D = _things[i][0]
		var u: float = (_clock - _things[i][1]) / COMES
		if _things[i][2] or u < 0.0:
			continue
		var there := _air(LOOSE[i][1])
		g.visible = u < 1.5
		if u <= 1.0:
			g.global_position = chimney().lerp(there, u) + Vector3(0, sin(PI * u) * 2.5, 0)
			if next < 0:
				next = i
		else:
			g.global_position = there + Vector3(-9.0 * (u - 1.0), -8.0 * (u - 1.0) * u, 0)
		g.rotation = Vector3(_t * 2.0 + i, _t * 3.0, 0)
		if u > 0.86 and u < 1.2 and at.distance_to(LOOSE[i][1]) < NEAR + 0.35:
			_things[i][2] = true
			g.visible = false
			got += 1
			_basket.append(StringName(LOOSE[i][0]))
			SceneSound.play(ranch, &"pop_up", -8.0, 1.0 + 0.06 * got)
			if _yell <= 0.0:
				_yell = 4.0
				BarkScript.pop(her, ["Got it!", "Mine!", "Too easy!"][got % 3], 1.4, HER)
	goal = LOOSE[next][1] if next >= 0 else at
	# Where it will come by.
	_ring.visible = next >= 0
	if next >= 0:
		_ring.global_position = _air(goal)
		_ring.scale = Vector3.ONE * lerpf(1.5, 0.8, clampf((_clock - _things[next][1]) / COMES, 0.0, 1.0))
	if _clock > EVERY * (_things.size() - 1) + 1.5 + COMES * 1.4:
		_finish()


# --- the end of a day --------------------------------------------------------------------------------------------------------

func _finish() -> void:
	state = BUSY
	_cam(false)
	_ring.visible = false
	(_line.mesh as ImmediateMesh).clear_surfaces()
	var shots: Array = []
	if n == 2:
		_stack_smoke(false)
		shots = _look_down()
	else:
		_land()
		if n == 1:
			for i in _basket.size() + 1:
				var id: StringName = _basket[i] if i < _basket.size() else &"ribbon_bow"
				_prop(_set, id, _g(STAND + Vector2(2.4 + 0.55 * (i % 3), -0.9 + 0.5 * (i / 3))), i * 1.3, 1.0)
		shots = [_on_her(5.2, 0.6, 2.6, func() -> void:
			her.express(&"grin" if n == 0 else &"oh", 0.1)
			_after(0.5, func() -> void: _speak(["best", "warm"][n], ["Best kite ever. Me, I mean.", "Huh. This one's still warm."][n]))
			if n == 1:
				_after(3.0, func() -> void: her.express(&"worried", 0.8)))]
	await film(shots, her.global_position)
	_stack_smoke(true)
	if her == null:
		return
	player.set_physics_process(true)
	if n == 2:
		_land()
		her.acting.coat_override = COAT
		await film([_on_her(7.0, 0.6, 2.5, func() -> void:
			her.express(&"worried", 0.0)
			_after(0.9, func() -> void: _speak("cloud", "That's not a cloud."))
			_after(3.2, func() -> void: her.express(&"sad", 1.0))
			_after(4.0, func() -> void: _speak("every", "I nap in it every day.")))], her.global_position)
		if her == null:
			return
	_pay(PAY + (10 * got if n == 1 else 0) + 30 * n)
	her.clip(&"idle")
	her.face(player.global_position)
	_done()
	BarkScript.pop(her, ["Same wind tomorrow!", "Who throws out a good bow?", "Can I nap at your place?"][n], 4.0, HER)


func _land() -> void:
	PonyWings.set_spread(her.body, false)
	_wings.influence = 0.0
	_pose.influence = 0.0
	her.global_position = _g(STAND + Vector2(1.9, 0.2))
	her.rotation = Vector3.ZERO
	her.face(_g(STAND + Vector2(-6, 3)))
	her.clip(&"idle")


## Over the mouth of it. It breathes out, and what it breathes out stays on her.
func _look_down() -> Array:
	var c := chimney()
	her.global_position = c + Vector3(-1.5, 1.35, 0.2)
	her.rotation = Vector3.ZERO
	her.face(c + Vector3(3, 1.2, 0))
	return [
		{"from": c + Vector3(-1.2, 2.0, 5.4), "to": c + Vector3(-0.8, 2.2, 4.4), "look": c + Vector3(-0.7, 1.9, 0), "time": 4.6, "fov": 46.0,
			"call": func() -> void:
				player.visible = false
				SceneSound.play(_cues, &"hush", -4.0)
				her.express(&"happy", 0.0)
				_glow(c)
				_after(1.4, func() -> void:
					her.express(&"oh", 0.3)
					her.create_tween().tween_property(her, "rotation:x", -0.45, 0.8).set_trans(Tween.TRANS_SINE))
				_after(2.6, func() -> void: _smoke(c, 0))},
		# What she sees.
		{"from": c + Vector3(-0.7, 3.4, 0.1), "to": c + Vector3(-0.3, 2.3, 0.0), "look": c + Vector3(0.05, 0, 0), "time": 4.2, "fov": 50.0,
			"call": func() -> void:
				her.visible = false
				SceneSound.play(_cues, &"tw_under", 0.0, 0.8)
				for k in 3:
					_after(0.9 + 1.0 * k, func() -> void: _smoke(c, k, 1.1))},
		{"time": 5.6, "fov": 34.0, "ease": "hold", "dof": "look",
			"setup": func() -> Dictionary:
				her.visible = true
				her.rotation = Vector3.ZERO
				her.face(c + Vector3(-1.5, 1.3, 9.0))
				var f := her.face_point()
				return {"from": f + Vector3(0.5, 0.1, 2.8), "look": f},
			"call": func() -> void:
				her.express(&"worried", 0.1)
				# It comes up on both sides of her.
				for k in 5:
					_after(0.1 + 0.8 * k, func() -> void: _smoke(c + Vector3(-1.5 + (1.0 if k % 2 else -1.0), 0.5, 0.0), k, 1.7))}]


## Down in it, something is on.
func _glow(c: Vector3) -> void:
	var d := MeshInstance3D.new()
	var m := CylinderMesh.new()
	m.top_radius = 0.42
	m.bottom_radius = 0.42
	m.height = 0.04
	d.mesh = m
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.5, 0.16)
	d.material_override = mat
	_cues.add_child(d)
	d.global_position = c + Vector3(0, 0.03, 0)
	var o := OmniLight3D.new()
	o.light_color = Color(1.0, 0.55, 0.25)
	o.light_energy = 3.0
	o.omni_range = 3.5
	_cues.add_child(o)
	o.global_position = c + Vector3(0, 0.5, 0)
	var tw := d.create_tween().set_loops(8)
	tw.tween_property(o, "light_energy", 1.2, 0.8).set_trans(Tween.TRANS_SINE)
	tw.tween_property(o, "light_energy", 3.4, 0.8).set_trans(Tween.TRANS_SINE)


## Soft lumps out of the stack in its three colors. They rise `rise` and are gone: never into the lens.
func _smoke(at_: Vector3, k: int, rise := 2.4) -> void:
	if _cues == null or not is_instance_valid(_cues):
		return
	for i in 5:
		var p := GameProps.make(&"puff")
		_cues.add_child(p)
		GameProps.tint(p, [Color("e8527f"), Color("eebb2e"), Color("4a9be0")][(k + i) % 3])
		p.global_position = at_ + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3))
		p.rotation = Vector3(randf() * TAU, randf() * TAU, 0)
		p.scale = Vector3.ONE * 0.12
		var tw := p.create_tween().set_parallel()
		tw.tween_property(p, "global_position", p.global_position + Vector3(randf_range(-0.6, 0.6), rise * randf_range(0.8, 1.0), randf_range(-0.4, 0.2)), 1.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
		tw.tween_property(p, "scale", Vector3.ONE * randf_range(0.45, 0.75), 0.6)
		tw.tween_property(p, "scale", Vector3.ONE * 0.02, 0.8).set_delay(1.0)
		tw.chain().tween_callback(p.queue_free)


## The stack's own thread of smoke, there all day, stands down for the look into it: it filled the lens.
func _stack_smoke(on: bool) -> void:
	var stack: Node3D = ranch.find_child("SunnyBack", true, false)
	var s := stack.get_node_or_null(^"Smoke") as Node3D if stack != null else null
	if s != null:
		s.visible = on
