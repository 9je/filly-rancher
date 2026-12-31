extends Node3D
## THE BRIDGE (docs/AREA_DEPTH.md 1, the turn). Three wolves come over it, at you. You run; they are
## faster than you thought; and they go straight past. When you look round they are standing across the
## path with their backs to you, and beyond them lanterns are coming up out of the trees, and somepony
## friendly is calling. Your hoofprints were easy to follow.
##
## THEN IT IS YOURS TO PLAY. The bridge is 22 m of boards and they are shining their lights along it.
## They see what moves: the wood's own rule, the other way about. When the light is on you, stand still;
## it slows down over you, and has a good look. Move in it and they have seen you, and a wolf takes you
## by the scruff, back to where the boards begin. The wolves go out into the dark one at a time, and a
## light goes up in the air, says something polite, and is out. With every light gone the last ones
## hurry, and turn back when you do not expect it.
##
## Over it: the last light, by itself, calling. Then a yellow hat comes down on the wind.
##
## everfree_story.gd owns it: `tale`. Nothing is kept: come back tomorrow without having found her and it
## happens again.

const GameProps := preload("res://world/game_props.gd")
const GroundCue := preload("res://world/ground_cue.gd")
const BarkScript := preload("res://ui/bark.gd")
const WolfScript := preload("res://world/timber_wolf.gd")

const X := -2.0
## Where the boards begin and end.
const NEAR_END := 109.0
const FAR_END := 133.0
const FROM_Z := 104.2
## The lanterns come up here, out of the trees (x, z), and stop short of the wolves.
const LAMPS: Array[Vector2] = [Vector2(4.6, 84.6), Vector2(-3.0, 86.0), Vector2(7.6, 87.0), Vector2(0.6, 82.6)]
const WARM := Color(1.0, 0.8, 0.36)
const SOUP: Array[String] = ["We have soup!", "It's still warm!", "Nopony's in trouble!", "There's a bed with your name on!",
	"We love bunnies! Come and see!", "Mind the step!"]
## What each of them says as he goes up.
const OFF: Array = [["Oh! Hello, big fella.", "Down, please! Thank you!"], ["Is that a dog? Good d--", "Well, this is quick!"],
	["Somepony's been having tea!", "Oh, I can see my house!"]]
## They go when you have come so far along the boards (the first, a few seconds in, to show you how).
const GOES_AT: Array[float] = [-1.0, 116.0, 124.5]
const FIRST := 4.5
## The light on the ground: how wide, how fast it comes along, how slow it is over something that might
## be somepony, and how long you may move in it.
const POOL := 1.75
const SWEEP: Array[float] = [4.4, 5.2, 6.0]
const LINGERS := 1.5
const SEEN := 0.32
## Stand about on the near side and they get here.
const PATIENCE := 45.0

enum { OFF_, COME, LOOK, CROSS, GRAB, OVER, DONE }

var tale: Node3D
var deep: Node3D
var ranch: Node3D
var player: CharacterBody3D
var state := OFF_
var wolves: Array[Node3D] = []
## The light on the ground (z along the boards), its way (+1, -1), and whether it is on you.
var beams: Array[Dictionary] = []
var lamps: Array[Dictionary] = []
var seen := 0.0
var in_light := false
var caught := 0
var gone := 0
var _t := 0.0
var _say := 2.5
var _said := 0
var _stand_z := 96.0
var _passed := [false, false, false]
## (For the tests.)
var _on_boards := false
var _rng := RandomNumberGenerator.new()


func setup(tale_: Node3D) -> void:
	name = "EverfreeTurn"
	tale = tale_
	deep = tale.get("deep")
	ranch = tale.get("ranch")
	player = tale.get("player")
	_rng.seed = 23


func _at(x: float, z: float, up := 0.0) -> Vector3:
	return deep.call("at", x, z, up)


## On the ground or on the boards.
func _on(x: float, z: float, up := 0.0) -> Vector3:
	var o: Vector3 = deep.get("o")
	return Vector3(o.x + x, float(tale.call("floor_at", o.x + x, o.z + z)) + up, o.z + z)


func _you() -> Vector2:
	var o: Vector3 = deep.get("o")
	return Vector2(player.global_position.x - o.x, player.global_position.z - o.z)


func active() -> bool:
	return state != OFF_ and state != DONE


## Is Angel to be flat on his belly?
func hush() -> bool:
	if state != CROSS:
		return state == LOOK or state == COME
	var a: Node3D = tale.get("angel")
	if a == null:
		return false
	var z: float = a.global_position.z - (deep.get("o") as Vector3).z
	return in_light or beams.any(func(b: Dictionary) -> bool: return absf(float(b.z) - z) < 3.4)


# --- they come ----------------------------------------------------------------------------------------

func start(pack: Array[Node3D]) -> void:
	if state != OFF_:
		return
	state = COME
	wolves = pack
	tale.set("tune", &"stealth")
	tale.set("_busy", true)
	for w: Node3D in tale.get("wolves"):
		if is_instance_valid(w):
			w.call("settle")
	for i in wolves.size():
		wolves[i].call("reset")
		wolves[i].visible = true
		wolves[i].set_physics_process(false)
		wolves[i].rotation.y = PI
	tale.call("_snd", "everfree/howl", _on(X, 137.0, 2.0), 5.0)
	var tw := create_tween()
	for i in wolves.size():
		tw.parallel().tween_method(func(v: float) -> void:
			wolves[i].set("wake", v)
			wolves[i].call("_pose"), 0.0, 1.0, 1.0).set_delay(0.3 + 0.24 * i)
		tw.parallel().tween_callback(wolves[i]._wood.bind(0.6, 4.0)).set_delay(0.35 + 0.24 * i)
	var q := _you()
	# Along the boards to where they get up, from beside your ear.
	await Cinematic.shared(get_tree()).play([
		{"from": _on(q.x * 0.5 + X * 0.5 + 0.9, 106.6, 1.9), "to": _on(X + 0.35, 109.4, 1.6), "look": _on(X, 136.5, 1.5), "time": 2.4, "fov": 34.0, "fov_to": 26.0}],
		{"freeze": [player], "host": ranch})
	tale.set("_busy", false)
	_t = 0.0
	_passed = [false, false, false]
	tale.call("_teach", 2, "Run!")


func _come(delta: float) -> void:
	_t += delta
	var o: Vector3 = deep.get("o")
	var q := _you()
	if not _passed[0]:
		_stand_z = clampf(q.y - 7.5, 90.5, 97.0)
	var there := 0
	for i in wolves.size():
		var w := wolves[i]
		if _t < 0.18 * i:
			continue
		var p := Vector2(w.global_position.x - o.x, w.global_position.z - o.z)
		var goal := _place(i)
		var to := goal
		if p.y > NEAR_END - 1.0:
			to = Vector2(X + [-0.45, 0.45, 0.0][i], minf(p.y - 2.0, NEAR_END + 0.4) if p.y > NEAR_END + 1.0 else NEAR_END - 2.0)
		# Round you, close, one side and the other.
		var d := q - p
		if d.length() < 4.5 and p.y > q.y - 0.4 and p.y < NEAR_END:
			to = q + Vector2([-1.45, 1.5, 1.9][i], -1.2)
		var left := p.distance_to(goal)
		var v := to - p
		w.call("led", Vector3(v.x, 0, v.y), 0.0 if left < 0.35 else clampf(left * 2.6, 1.5, 10.5), delta)
		if left < 0.6:
			there += 1
			w.rotation.y = lerp_angle(w.rotation.y, PI, clampf(delta * 6.0, 0.0, 1.0))
		if not _passed[i] and p.y < q.y:
			_passed[i] = true
			tale.call("_snd", "everfree/rise", w.global_position, 3.0)
			for k in 3:
				tale.call("_snd", "world/hoof_wood_%d" % (1 + randi() % 4), w.global_position, 3.0)
			if player.is_on_floor() and Vector2(player.velocity.x, player.velocity.z).length() > 1.0:
				player.call("stumble", 0.35)
	if there == wolves.size() or _t > 8.0:
		_see_them()


## Where one of them stands: across the way, between you and whatever is coming.
func _place(i: int) -> Vector2:
	var mid := lerpf(4.6, 1.0, clampf((_stand_z - 90.0) / 8.0, 0.0, 1.0))
	return Vector2(mid + [-2.7, 2.8, 0.1][i], _stand_z + [0.3, 0.5, -0.5][i])


# --- what they were running at ----------------------------------------------------------------------

func _lamp(i: int) -> Dictionary:
	var n := Node3D.new()
	add_child(n)
	n.global_position = _at(LAMPS[i].x, LAMPS[i].y, 0.0)
	var m := GameProps.make(&"lantern")
	n.add_child(m)
	m.scale = Vector3.ONE * 0.9
	m.position.y = 2.1
	var l := OmniLight3D.new()
	l.light_color = WARM
	l.omni_range = 8.0
	l.light_energy = 0.0
	l.shadow_enabled = false
	n.add_child(l)
	l.position = Vector3(0, 1.7, 0.2)
	var halo := MeshInstance3D.new()
	halo.mesh = _halo()
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(halo)
	halo.position = Vector3(0, 1.72, 0)
	halo.scale = Vector3.ONE * 0.01
	n.visible = false
	return {"n": n, "m": m, "l": l, "halo": halo, "on": false, "home": LAMPS[i], "beat": i * 1.7}


static var _glow: QuadMesh = null
static func _halo() -> QuadMesh:
	if _glow == null:
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(1.0, 0.86, 0.5, 0.85), Color(1.0, 0.72, 0.3, 0.22), Color(1.0, 0.65, 0.2, 0.0)])
		g.offsets = PackedFloat32Array([0.0, 0.32, 1.0])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
		m.disable_fog = true
		m.albedo_texture = t
		_glow = QuadMesh.new()
		_glow.size = Vector2(2.6, 2.6)
		_glow.material = m
	return _glow


func _light_up(i: int) -> void:
	var a := lamps[i]
	a.on = true
	(a.n as Node3D).visible = true
	var tw := (a.n as Node3D).create_tween().set_parallel()
	tw.tween_property(a.l, "light_energy", 1.3, 0.4)
	tw.tween_property(a.halo, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tale.call("_snd", "sight/lamp_on", (a.n as Node3D).global_position + Vector3(0, 1.7, 0), 0.0)


func _see_them() -> void:
	state = LOOK
	tale.set("_busy", true)
	tale.set("tune", &"")
	var o: Vector3 = deep.get("o")
	for i in LAMPS.size():
		lamps.append(_lamp(i))
	var q := _you()
	# Not in among them, whichever way you ran.
	if q.y < _stand_z + 3.2 or q.y > NEAR_END:
		q = Vector2(lerpf(q.x, 0.5, 0.6), clampf(q.y, _stand_z + 4.6, NEAR_END - 1.5))
	ranch.call("_place_player", _on(q.x, q.y, 0.05), 0.0)
	var you := _on(q.x, q.y)
	# By now all three are where they were going.
	for i in wolves.size():
		var w := wolves[i]
		var g := _place(i)
		w.global_position = _on(g.x, g.y)
		w.rotation.y = PI
		w.set("_speed", 0.0)
		w.set("_look", 0.0)
		w.call("led", Vector3(0, 0, -1), 0.0, 0.016, 60.0)
	# Those with you are behind you, out of it.
	for i in (tale.get("_line") as Array).size():
		(tale.get("_line")[i].n as Node3D).global_position = _on(q.x + 0.9 * i - 0.9, q.y + 1.6)
	var mid := (_place(0) + _place(1)) * 0.5
	var beyond := _at((LAMPS[0].x + LAMPS[1].x) * 0.5, 85.0, 1.7)
	var cues := Node.new()
	add_child(cues)
	var after := func(secs: float, f: Callable) -> void:
		var tw := cues.create_tween()
		tw.tween_interval(secs)
		tw.tween_callback(f)
	var cin := Cinematic.shared(get_tree())
	await cin.play([
		# Your face, looking back: they are not looking at you at all.
		{"from": you + Vector3(0.7, 1.35, -2.5), "look": you + Vector3(0, 1.2, 0), "time": 1.6, "fov": 42.0, "dof": "look", "with_you": true},
		# Over their backs, into the trees. One light. Then the rest.
		{"from": _at(mid.x + 1.0, _stand_z + 7.2, 3.3), "to": _at(mid.x + 0.5, _stand_z + 5.8, 3.0), "look": beyond, "time": 6.4, "fov": 46.0,
			"call": func() -> void:
				for w in wolves:
					if is_instance_valid(w):
						w.call("_wood", 0.5, -2.0)
				after.call(0.5, _light_up.bind(0))
				after.call(0.8, func() -> void:
					cin.line("Come out, come out!")
					tale.call("_snd", "sight/acres_tune", beyond, -5.0))
				after.call(1.7, _light_up.bind(1))
				after.call(2.3, _light_up.bind(2))
				after.call(2.9, _light_up.bind(3))
				after.call(3.4, func() -> void: cin.line("We have soup!"))
				after.call(5.4, func() -> void: cin.line(""))},
		# The one that ran you down turns its head, looks at you, and looks back at them.
		{"from": _at(_place(0).x - 2.9, _stand_z + 0.9, 2.0), "look": _at(_place(0).x + 0.2, _stand_z - 0.9, 1.75), "time": 2.6, "fov": 40.0, "dof": "look",
			"call": func() -> void:
				var w := wolves[0]
				var tw := cues.create_tween()
				tw.tween_interval(0.35)
				tw.tween_method(_turn_head.bind(w), 0.0, 1.0, 0.5).set_trans(Tween.TRANS_SINE)
				tw.tween_interval(0.8)
				tw.tween_method(_turn_head.bind(w), 1.0, 0.0, 0.45).set_trans(Tween.TRANS_SINE)},
	], {"freeze": [player], "host": ranch})
	cues.queue_free()
	for i in lamps.size():
		if not bool(lamps[i].on):
			_light_up(i)
	if tale.get("angel") != null:
		tale.set("_s", tale.call("_s_at", maxf(q.y + 2.0, 106.5)))
	_put_beam(0, 127.0, -1.0)
	_put_beam(1, 112.0, 1.0)
	# The way on is behind you now.
	ranch.call("_place_player", _on(q.x, q.y, 0.05), PI)
	state = CROSS
	_t = 0.0
	_say = 2.2
	_said = 0
	gone = 0
	tale.set("_busy", false)


func _turn_head(k: float, w: Node3D) -> void:
	if is_instance_valid(w):
		w.set("_look", 2.2 * k)
		w.call("_pose")


func _put_beam(i: int, z: float, way: float) -> void:
	var pool := GroundCue.make(WARM, POOL, 2.6)
	add_child(pool)
	var spot := SpotLight3D.new()
	spot.light_color = WARM
	spot.light_energy = 7.0
	spot.spot_range = 9.0
	spot.spot_angle = 24.0
	spot.shadow_enabled = false
	add_child(spot)
	var ray := MeshInstance3D.new()
	ray.mesh = _ray_mesh()
	ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ray)
	beams.append({"z": z, "way": way, "pool": pool, "spot": spot, "ray": ray, "from": [0, 1][i], "wait": 0.0, "turn": 3.0, "x": X})


static var _ray: CylinderMesh = null
## Light in the air: a long thin cone, brighter at the lamp.
static func _ray_mesh() -> CylinderMesh:
	if _ray == null:
		_ray = CylinderMesh.new()
		_ray.top_radius = POOL * 0.86
		_ray.bottom_radius = 0.1
		_ray.height = 1.0
		_ray.radial_segments = 20
		_ray.rings = 1
		_ray.cap_top = false
		_ray.cap_bottom = false
		var sh := Shader.new()
		sh.code = """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
void fragment() {
	float rim = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.6);
	float along = UV.y * 2.0;
	ALBEDO = vec3(1.0, 0.78, 0.34);
	ALPHA = rim * mix(0.05, 0.2, clamp(along, 0.0, 1.0));
}
"""
		var m := ShaderMaterial.new()
		m.shader = sh
		_ray.material = m
	return _ray


# --- over the boards --------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if state == OFF_ or state == DONE or player == null or not bool(deep.get("inside")):
		return
	for a in lamps:
		_bob(a, delta)
	if state == COME and not Cinematic.is_playing():
		_come(delta)
	elif state == CROSS and not Cinematic.is_playing():
		_cross(delta)


func _bob(a: Dictionary, delta: float) -> void:
	if not bool(a.on) or a.has("carried"):
		return
	a.beat = float(a.beat) + delta
	var n := a.n as Node3D
	var h: Vector2 = a.home
	# A step nearer, now and again.
	var near := minf(float(a.beat) * 0.14, 3.6)
	n.global_position = _at(h.x + sin(float(a.beat) * 0.7) * 0.5, minf(h.y + near, _stand_z - 5.0), absf(sin(float(a.beat) * 2.6)) * 0.12)
	(a.m as Node3D).rotation.z = sin(float(a.beat) * 2.6) * 0.2


func _cross(delta: float) -> void:
	_t += delta
	var q := _you()
	in_light = false
	for i in beams.size():
		_sweep(beams[i], delta, q)
	var moving := Vector2(player.velocity.x, player.velocity.z).length() > 0.5 or not (player.is_on_floor() or _on_boards)
	seen = seen + delta if in_light and moving else maxf(0.0, seen - delta * 0.8)
	if in_light and not moving:
		seen = 0.0
	_talk(delta)
	if gone < GOES_AT.size() and (q.y > GOES_AT[gone] if gone > 0 else _t > FIRST):
		_out(gone)
		gone += 1
	if seen > SEEN or q.y < _stand_z + 1.2 or _t > PATIENCE and q.y < NEAR_END:
		_by_the_scruff()
	elif q.y > FAR_END + 0.7 and absf(q.x - X) < 8.0:
		_over()
	elif q.y < 107.6 and _t > 3.0:
		# (They stand where they stand; only their heads go.)
		for w in wolves:
			if is_instance_valid(w) and w.visible and not w.has_meta(&"away"):
				w.set("_look", sin(_t * 1.4 + w.global_position.x) * 0.35)
				w.call("_pose")


## Along the boards and back. Over you it slows down, and looks.
func _sweep(b: Dictionary, delta: float, q: Vector2) -> void:
	var lamp: Dictionary = lamps[int(b.from)]
	if not bool(lamp.on):
		# Somepony else has to do it.
		for i in range(lamps.size() - 1, -1, -1):
			if bool(lamps[i].on) and not beams.any(func(c: Dictionary) -> bool: return c != b and int(c.from) == i):
				b.from = i
				lamp = lamps[i]
				break
	var near := Vector2(q.x - float(b.x), q.y - float(b.z)).length()
	var v := SWEEP[mini(gone, 2)]
	if near < POOL + 0.9 and q.y > NEAR_END - 3.0:
		v = LINGERS
	b.wait = maxf(0.0, float(b.wait) - delta)
	b.turn = float(b.turn) - delta
	if gone >= 2 and float(b.turn) <= 0.0:
		# Back again. It thought it saw something.
		b.turn = _rng.randf_range(1.6, 3.6)
		if near > POOL + 1.0:
			b.way = -float(b.way)
	if float(b.wait) <= 0.0:
		b.z = float(b.z) + float(b.way) * v * delta
	if float(b.z) > FAR_END + 0.6 and float(b.way) > 0.0 or float(b.z) < 105.6 and float(b.way) < 0.0:
		b.way = -float(b.way)
		b.wait = 0.5
	b.x = lerpf(float(b.x), X if float(b.z) > NEAR_END - 1.0 else clampf(q.x, -6.0, 3.0), clampf(delta * 2.0, 0.0, 1.0))
	var at := _on(float(b.x), float(b.z), 0.02)
	(b.pool as Node3D).global_position = at
	var eye := (lamp.n as Node3D).global_position + Vector3(0, 1.72, 0)
	var spot := b.spot as SpotLight3D
	var d := at - eye
	# The light itself stands a little way off, so that it is as strong at the far end as at this one.
	spot.global_position = at - d.normalized() * 4.6 + Vector3(0, 1.4, 0)
	spot.look_at(at + Vector3(0, 0.1, 0), Vector3.UP)
	var ray := b.ray as MeshInstance3D
	var y := d.normalized()
	var x := y.cross(Vector3.UP).normalized()
	ray.global_transform = Transform3D(Basis(x, y * d.length(), x.cross(y)), eye + d * 0.5)
	if near < POOL:
		in_light = true
		tale.call("_teach", 3, "Stand still in the light")


func _talk(delta: float) -> void:
	_say -= delta
	if _say > 0.0:
		return
	_say = _rng.randf_range(4.2, 6.0)
	for i in range(lamps.size() - 1, -1, -1):
		var a: Dictionary = lamps[(i + _said) % lamps.size()]
		if bool(a.on) and not a.has("carried"):
			BarkScript.pop(_voice(a.n), SOUP[_said % SOUP.size()], 2.2)
			_said += 1
			return


## You have your back to them. What they say goes by you, out over the gorge, as their light does.
func _voice(n: Node3D) -> Node3D:
	var cam := get_viewport().get_camera_3d()
	if cam == null or (-cam.global_basis.z).dot(n.global_position - cam.global_position) > 0.0:
		return n
	var v := Node3D.new()
	add_child(v)
	_side = -_side
	v.global_position = player.global_position + Vector3(2.6 * _side, 0.3, 5.5)
	v.create_tween().tween_property(v, "global_position", v.global_position + Vector3(0.5 * _side, 0.5, 3.0), 3.0)
	get_tree().create_timer(3.4, false).timeout.connect(v.queue_free)
	return v


var _side := 1.0


## One of the three goes out into the dark. A light goes up in the air, is polite about it, and is gone.
func _out(i: int) -> void:
	var a := lamps[i]
	var w := wolves[i]
	w.set_meta(&"away", true)
	a.carried = true
	_say = 7.0
	var n := a.n as Node3D
	var from := w.global_position
	var to := n.global_position + Vector3(0, 0, 0.9)
	var side := -1.0 if n.global_position.x < from.x else 1.0
	tale.call("_snd", "everfree/rise", from, 2.0)
	var tw := create_tween()
	var last := [0.0]
	tw.tween_method(func(k: float) -> void:
		if not is_instance_valid(w):
			return
		var p := from.lerp(to, k)
		w.call("led", to - from, 9.0, 0.016)
		p.y = float(tale.call("floor_at", p.x, p.z))
		w.global_position = p
		last[0] = k, 0.0, 1.0, maxf(0.5, from.distance_to(to) / 9.5))
	tw.tween_callback(func() -> void:
		BarkScript.pop(_voice(n), OFF[i][0], 1.5)
		tale.call("_snd", "visits/scramble", n.global_position, 2.0))
	tw.tween_interval(0.9)
	# Up by the scruff, and away.
	tw.tween_property(n, "global_position", n.global_position + Vector3(0, 1.5, 0), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(n, "rotation:z", 0.5 * side, 0.3)
	tw.tween_interval(0.35)
	var off := n.global_position + Vector3(side * 9.0, 2.2, -9.0)
	var w0 := [Vector3.INF]
	tw.tween_method(func(k: float) -> void:
		if not is_instance_valid(w) or not is_instance_valid(n):
			return
		if w0[0] == Vector3.INF:
			w0[0] = w.global_position
			BarkScript.pop(_voice(n), OFF[i][1], 1.6)
		var p: Vector3 = (w0[0] as Vector3).lerp(off, k)
		w.call("led", off - (w0[0] as Vector3), 8.0, 0.016)
		p.y = float(tale.call("floor_at", p.x, p.z))
		w.global_position = p
		n.global_position = p + Vector3(0, 1.6 + 0.2 * sin(k * 26.0), 0) + w.global_basis.z * 1.5
		n.rotation.z = 0.5 * sin(k * 24.0), 0.0, 1.0, 1.7)
	tw.tween_callback(func() -> void:
		a.on = false
		w.visible = false
		tale.call("_snd", "sight/lamp_off", n.global_position, 3.0)
		(a.l as OmniLight3D).light_energy = 0.0
		(a.halo as Node3D).visible = false
		(a.m as Node3D).visible = false
		_drop_beam())


## As many lights along the boards as there are ponies left to hold them, less one: he does the talking.
func _drop_beam() -> void:
	var lit := lamps.filter(func(a: Dictionary) -> bool: return bool(a.on)).size()
	while beams.size() > maxi(1, lit - 1):
		var b: Dictionary = beams.pop_back()
		for k: String in ["pool", "spot", "ray"]:
			(b[k] as Node).queue_free()


## Seen. "There you are!" And before they can come and get you, somepony else has.
func _by_the_scruff() -> void:
	state = GRAB
	caught += 1
	seen = 0.0
	tale.set("_busy", true)
	var o: Vector3 = deep.get("o")
	var q := _you()
	player.velocity = Vector3.ZERO
	var w := wolves[0]
	for a: Dictionary in lamps:
		if is_instance_valid(a.n):
			BarkScript.hush(a.n)
	var on := lamps.filter(func(a: Dictionary) -> bool: return bool(a.on) and not a.has("carried"))
	if not on.is_empty():
		BarkScript.pop(on[0].n, "There you are!" if q.y > 100.0 else "Hello there!", 1.4)
	tale.call("_snd", "sight/caught", player.global_position, -4.0)
	player.set_physics_process(false)
	for i in wolves.size():
		if wolves[i].visible and not wolves[i].has_meta(&"away"):
			w = wolves[i]
	var kept := w.global_transform
	var shown := w.visible
	w.visible = true
	# From the dark end, whichever is nearer it; in three bounds, and back the way it came with you in its mouth.
	var from := _on(clampf(q.x, X - 0.5, X + 0.5) if q.y > NEAR_END else q.x + 1.0, q.y - 6.0)
	var by := _on(q.x, q.y - 1.7)
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		var p := from.lerp(by, k)
		p.y = float(tale.call("floor_at", p.x, p.z))
		w.call("led", Vector3(0, 0, 1), 9.0, 0.016, 40.0)
		w.global_position = p, 0.0, 1.0, 0.55)
	tw.tween_callback(func() -> void: tale.call("_snd", "strays/pat", player.global_position, 4.0))
	var back := _on(X, 105.2)
	tw.tween_method(func(k: float) -> void:
		var p := by.lerp(back, k)
		p.y = float(tale.call("floor_at", p.x, p.z))
		w.call("led", Vector3(0, 0, -1), 8.0, 0.016, 16.0)
		w.global_position = p
		player.call("carry_to", p + w.global_basis.z * 1.55 + Vector3(0, 0.75 + 0.12 * sin(k * 20.0), 0), true), 0.0, 1.0, clampf(by.distance_to(back) / 9.0, 0.5, 1.5))
	# From out over the side: from behind you, it was all wolf.
	var side := 1.0 if q.y > NEAR_END else -1.0
	var mid := by.lerp(back, 0.5)
	await Cinematic.shared(get_tree()).play([{"from": mid + Vector3(6.6 * side, 3.0, 1.2), "to": mid + Vector3(6.0 * side, 2.8, 0.0),
		"look_node": player, "look_height": 0.9, "time": 0.55 + clampf(by.distance_to(back) / 9.0, 0.5, 1.5) - 0.25,
		"fov": 46.0, "with_you": true}], {"freeze": [player], "host": ranch, "skippable": false})
	player.set_physics_process(false)
	await ranch.call("_palace_fade_to", 1.0, 0.25)
	tw.kill()
	player.call("let_go")
	w.global_transform = kept
	w.visible = shown
	if shown:
		w.call("led", Vector3(0, 0, -1), 0.0, 0.016, 60.0)
	ranch.call("_place_player", _on(X, 106.6, 0.05), PI)
	tale.get("_trail").clear()
	tale.set("_s", tale.call("_s_at", 109.5))
	for i in beams.size():
		beams[i].z = 128.0 - 9.0 * i
		beams[i].way = 1.0
		beams[i].wait = 0.8
	_t = maxf(FIRST - 1.0, 0.0) if gone == 0 else 8.0
	player.set_physics_process(true)
	state = CROSS
	await ranch.call("_palace_fade_to", 0.0, 0.4)
	tale.set("_busy", false)


# --- over -------------------------------------------------------------------------------------------

func _over() -> void:
	state = OVER
	tale.set("_busy", true)
	for b in beams:
		for k: String in ["pool", "spot", "ray"]:
			(b[k] as Node).queue_free()
	beams.clear()
	tale.call("_have_angel")
	var angel: Node3D = tale.get("angel")
	# The last of them, by himself, at the other end of the boards.
	var lone := lamps[3]
	for i in 3:
		lamps[i].on = false
		(lamps[i].n as Node3D).visible = false
	if not bool(lone.on):
		_light_up(3)
	lone.carried = true
	var n := lone.n as Node3D
	n.global_position = _on(X + 0.2, 104.0)
	n.rotation = Vector3.ZERO
	var o: Vector3 = deep.get("o")
	var you := _on(X + 0.7, 136.0)
	ranch.call("_place_player", you + Vector3(0, 0.05, 0), 0.0)
	tale.call("_stand_line")
	angel.global_position = _on(X - 0.75, 135.3)
	angel.rotation.y = 0.0
	for i in 3:
		var w := wolves[i]
		w.remove_meta(&"away")
		w.visible = true
		w.global_position = _on(X + [-3.4, 3.4, 0.6][i], [98.6, 99.0, 96.4][i])
		w.rotation.y = 0.0
		w.set("_speed", 0.0)
		w.set("_look", 0.0)
		w.call("led", Vector3(0, 0, 1), 0.0, 0.016, 60.0)
	for a in lamps:
		BarkScript.hush(a.n)
	var hat := GameProps.make(&"ef_yhat")
	add_child(hat)
	hat.scale = Vector3.ONE * 1.15
	hat.visible = false
	var lies := _on(X, 133.9, 0.03)
	var cues := Node.new()
	add_child(cues)
	var after := func(secs: float, f: Callable) -> void:
		var tw := cues.create_tween()
		tw.tween_interval(secs)
		tw.tween_callback(f)
	var cin := Cinematic.shared(get_tree())
	var far := _on(X, 104.0, 1.7)
	var walk := {"k": 0.0}
	var shots: Array = [
		# Back over the gorge, past your shoulder: one light.
		{"from": you + Vector3(1.5, 1.95, 2.9), "to": you + Vector3(1.3, 1.9, 2.4), "look": far + Vector3(0, 0.2, 0), "time": 3.0, "fov": 34.0, "with_you": true,
			"call": func() -> void:
				after.call(0.7, func() -> void: cin.line("Hello?"))
				after.call(1.7, func() -> void: cin.line("Where did everypony go?"))},
		# He is quite alone. Behind him, he is not.
		{"from": _on(X + 1.1, 111.6, 1.5), "to": _on(X + 0.8, 110.6, 1.6), "look": _on(X, 100.0, 1.8), "time": 3.6, "fov": 40.0,
			"call": func() -> void:
				(lone.l as OmniLight3D).omni_range = 5.0
				after.call(0.5, func() -> void: cin.line("..."))
				after.call(1.5, func() -> void:
					cin.line("Oh! There you all a--")
					tale.call("_snd", "everfree/rise", n.global_position, 4.0))
				after.call(2.3, func() -> void:
					tale.call("_snd", "sight/lamp_off", n.global_position, 4.0)
					cin.line("")
					(lone.l as OmniLight3D).light_energy = 0.0
					(lone.halo as Node3D).visible = false
					n.visible = false)},
		# Nothing. Then something comes down on the wind.
		{"from": lies + Vector3(1.9, 1.15, 3.1), "to": lies + Vector3(1.35, 0.75, 2.3), "look": lies + Vector3(0, 2.4, -2.0), "look_to": lies + Vector3(0, 0.25, 0), "time": 4.6, "fov": 44.0, "fov_to": 32.0,
			"call": func() -> void:
				tale.call("_snd", "cloud/gust", lies, -2.0)
				after.call(0.7, func() -> void:
					hat.visible = true
					var tw := cues.create_tween()
					tw.tween_method(func(k: float) -> void:
						var a := (1.0 - k) * 5.5
						hat.global_position = lies + Vector3(sin(a * 1.3) * 1.5 * (1.0 - k), 4.6 * pow(1.0 - k, 1.4), -5.0 * (1.0 - k))
						hat.rotation = Vector3(sin(a * 2.0) * 0.5 * (1.0 - k), 0.35 - a * 1.1, cos(a * 1.7) * 0.45 * (1.0 - k)), 0.0, 1.0, 2.5)
					tw.tween_callback(func() -> void: tale.call("_snd", "strays/pat", lies, 0.0))
					tw.tween_interval(0.1)
					tw.tween_callback(func() -> void: tale.call("_snd", "sight/acres_low", lies, -4.0)))},
		# You look at it. He looks at you.
		{"from": lies + Vector3(-1.5, 0.7, -2.0), "to": lies + Vector3(-1.3, 0.75, -1.7), "look": you + Vector3(-0.5, 0.75, 0), "time": 2.6, "fov": 48.0, "with_you": true,
			"call": func() -> void:
				after.call(1.0, func() -> void: _hop_to(angel, lies + Vector3(-0.15, 0, 0.62), 0.5))},
		# And then he does what he thinks of it.
		{"from": lies + Vector3(-3.2, 1.2, 0.9), "look": lies + Vector3(0, 0.4, -0.8), "time": 2.7, "fov": 44.0,
			"call": func() -> void:
				after.call(0.75, func() -> void:
					_hop_to(angel, lies + Vector3(-0.1, 0, 0.35), 0.2)
					tale.call("_snd", "strays/pat", lies, 5.0)
					var tw := cues.create_tween()
					tw.tween_method(func(k: float) -> void:
						hat.global_position = lies + Vector3(1.9 * k, 2.2 * k - 9.0 * k * k, -2.6 * k - 1.0 * k * k)
						hat.rotation = Vector3(k * 7.0, 0.35 + k * 3.0, k * 4.0), 0.0, 1.0, 1.3))},
		# They come home over the bridge, no hurry, and by you, one on each side, and one of them has the time to look.
		{"from": you + Vector3(2.5, 1.5, 3.7), "to": you + Vector3(2.0, 1.6, 4.6), "look": you + Vector3(-0.2, 1.1, -3.0), "time": 5.6, "fov": 50.0, "with_you": true,
			"call": func() -> void:
				hat.visible = false
				angel.global_position = _on(X - 0.75, 135.3)
				ranch.call("_place_player", you + Vector3(0, 0.05, 0), 0.0)
				var missing: Array = tale.call("missing")
				var tw := cues.create_tween()
				tw.tween_method(func(t: float) -> void:
					var dt := clampf(t - float(walk.k), 0.0, 0.1)
					walk.k = t
					for i in 3:
						var w := wolves[i]
						var z := 122.5 - 2.7 * i + 2.7 * t
						var u := clampf((z - 131.5) / 3.5, 0.0, 1.0)
						var x := X + lerpf([-0.4, 0.4, 0.0][i], [-1.9, 2.75, -2.5][i], u)
						var p := _on(x, z)
						w.call("led", p - w.global_position, 2.7, dt)
						w.global_position = p
						if i == 1:
							w.set("_look", -0.9 * smoothstep(0.0, 1.0, 1.0 - absf(z - 134.6) / 2.6))
							w.call("_pose")
						# What you could not find, they had already.
						if i < missing.size():
							(missing[i] as Node3D).global_position = p + w.global_basis.z * 1.75 + Vector3(0, 0.75, 0)
							(missing[i] as Node3D).rotation.y = w.rotation.y + PI * 0.5, 0.0, 5.6, 5.6)},
	]
	await cin.play(shots, {"freeze": [player], "host": ranch})
	cues.queue_free()
	hat.queue_free()
	for a in lamps:
		(a.n as Node).queue_free()
	lamps.clear()
	tale.call("they_have_them")
	_to_the_gate()
	ranch.call("_place_player", _on(X + 0.7, 136.0, 0.05), PI)
	tale.get("_trail").clear()
	tale.set("_s", tale.call("_s_at", 139.5))
	state = DONE
	tale.set("_run", 2)
	tale.set("_busy", false)


func _hop_to(n: Node3D, to: Vector3, secs: float) -> void:
	var from := n.global_position
	var d := to - from
	n.rotation.y = atan2(-d.x, -d.z)
	n.create_tween().tween_method(func(k: float) -> void:
		n.global_position = from.lerp(to, k) + Vector3(0, absf(sin(PI * k * maxf(1.0, roundf(from.distance_to(to) / 0.7)))) * 0.3, 0), 0.0, 1.0, secs)


## They lie down where they always have: two by the gate, and one by the step in the hall.
const GATE: Array[Vector2] = [Vector2(-6.6, 139.8), Vector2(2.9, 140.0), Vector2(0.9, 165.3)]
func _to_the_gate() -> void:
	lie_at_the_gate(wolves)


func lie_at_the_gate(pack: Array[Node3D]) -> void:
	for i in pack.size():
		var w := pack[i]
		w.set("hears", false)
		w.set("home", _on(GATE[i].x, GATE[i].y))
		w.call("reset")
		w.call("doze", [PI + 0.5, PI - 0.5, PI + 0.55][i])
		w.visible = true
		w.set_physics_process(true)
