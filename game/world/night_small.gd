extends Node3D
## FOUR SMALL LIVING THINGS OF THE NIGHT (2026-12-25; docs/SHOW_MOMENTS.md section 11), over the squares that had nothing on offer after dusk
## (scenes/test/human_days.gd DAYQUIET). Each is stood up when you come near at night and gone when you are far or it is day.
##
## THE FIREFLIES  They shy from you, so they can be herded: eight of them in the jar and it pays, once a night. The jar has a label.
## THE OWL        Owlowiscious on a post. He answers everything with the same word.
## THE BIN        It rattles. There is a raccoon in it, and he pays to be left alone.
## THE WINDOW     A shadow play behind a blind, till it notices you.

const GameProps := preload("res://world/game_props.gd")
const WorldStateScript := preload("res://systems/world_state.gd")
const BarkScript := preload("res://ui/bark.gd")
const HaloShader := preload("res://shaders/halo.gdshader")
const Tales := preload("res://world/camp_tales.gd")
const SHEET := preload("res://assets/textures/tale_shadows.png")
const SND := "res://assets/audio/scenes/"

const FLIES := Vector2(-108.0, 2.0)
const OWL := Vector2(-84.0, 14.0)
const BIN := Vector2(-48.0, -13.0)
## The wall it is in, by the market (camp_probe.gd --wall): the middle of the window, and the way it looks out.
const WINDOW := Vector3(-32.6, 4.7, -13.66)
const WINDOW_YAW := -2.64
const NEAR := 46.0
const FAR := 62.0
const FIRST_DAY := 1

const SWARM := 12
const ENOUGH := 8
const SHY := 3.4
const JAR_REACH := 1.3
const JAR_SIZE := 2.6
const JAR_PAYS := 25

## What you say to him, and he says who.
const ASKS: Array[String] = ["Nice night.", "Somepony's behind me?", "Who sends them all away?", "I didn't see anything."]
## What the raccoon has for you.
const GIVES: Array[Array] = [["Here. You saw nothing.", 15], ["Take it. Go.", 10], ["It was like this when I got here.", 12]]
## The play in the window, a picture after another: [picture, seconds].
const PLAY: Array[Array] = [["rarity", 2.6], ["applejack", 2.6], ["bow", 2.2], ["broom", 3.0]]

var ranch: Node3D
var player: CharacterBody3D
var ground_fn: Callable
var up := {}
var us := 0
var _day := -1
var _done := {}
var _asked := 0
var _t := 0.0
var _rattle := 1.0
var _flies: PackedVector3Array = []
var _vel: PackedVector3Array = []
var _in := 0
var _lid_on := Transform3D.IDENTITY
var _mm: MultiMesh
var _glow: MeshInstance3D
var _act := 0
var _act_t := 0.0
var _blind := false


func setup(ranch_: Node3D, player_: CharacterBody3D, ground_: Callable) -> void:
	name = "NightSmall"
	ranch = ranch_
	player = player_
	ground_fn = ground_
	set_process(false)


func g(x: float, z: float, lift := 0.0) -> Vector3:
	return Vector3(x, float(ground_fn.call(x, z)) + lift, z)


func _far(p: Vector2) -> float:
	return Vector2(player.global_position.x, player.global_position.z).distance_to(p)


func _spots() -> Dictionary:
	var s := {&"flies": FLIES, &"owl": OWL, &"bin": BIN}
	if WINDOW != Vector3.ZERO:
		s[&"window"] = Vector2(WINDOW.x, WINDOW.z)
	return s


func _story() -> Object:
	return ranch.call("get_story") if ranch.has_method("get_story") else null


## Done with for tonight, a load in between or not: the raccoon and the jar paid again after one.
const KEPT := "night_small"


func _done_with(id: StringName) -> void:
	_done[id] = true
	var story := _story()
	if story != null:
		story.call("set_var", KEPT, [_day] + _done.keys().map(func(i: StringName) -> String: return String(i)))


## One of them a turn, and none while a story has the night.
func tick(phase: int, day: int) -> void:
	if player == null or not player.is_inside_tree():
		return
	if day != _day:
		_day = day
		_done.clear()
		var story := _story()
		var kept: Array = story.call("get_var", KEPT, []) if story != null else []
		if not kept.is_empty() and int(kept[0]) == day:
			for id: Variant in kept.slice(1):
				_done[StringName(str(id))] = true
	var night := phase == WorldStateScript.Phase.NIGHT and day >= FIRST_DAY
	var spots := _spots()
	for id: StringName in spots:
		var far := _far(spots[id])
		if up.has(id):
			if not night or far > FAR:
				_down(id)
				return
		elif night and far < NEAR and not _done.has(id) and not Cinematic.is_playing() and not bool(ranch.call("mid_story")):
			_stand(id)
			return


func _down(id: StringName) -> void:
	if is_instance_valid(up[id]):
		(up[id] as Node).queue_free()
	up.erase(id)
	if up.is_empty():
		set_process(false)


func _stand(id: StringName) -> void:
	var n := Node3D.new()
	n.name = String(id)
	add_child(n)
	up[id] = n
	var p: Vector2 = _spots()[id]
	n.global_position = g(p.x, p.y)
	match id:
		&"flies":
			_swarm(n)
		&"owl":
			n.add_child(GameProps.make(&"aj_post"))
			var o := GameProps.make(&"imp_owl")
			o.name = "Owl"
			n.add_child(o)
			o.position.y = _top(n)
		&"bin":
			n.add_child(GameProps.make(&"camp_bin"))
			_rattle = 1.0
		&"window":
			_window(n)
	n.add_to_group(&"small_thing")
	set_process(true)


## How high what stands there goes.
static func _top(n: Node3D) -> float:
	var top := 0.0
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var b := n.global_transform.affine_inverse() * m.global_transform * m.get_aabb()
		top = maxf(top, b.end.y)
	return top


# --- E ---------------------------------------------------------------------------------------------------------------------------------

func offer(from: Vector3) -> String:
	var at := Vector2(from.x, from.z)
	if up.has(&"owl") and at.distance_to(OWL) < 2.6:
		return "talk to the owl"
	if up.has(&"bin") and not _done.has(&"bin") and at.distance_to(BIN) < 2.2:
		return "lift the lid"
	return ""


func use() -> bool:
	match offer(player.global_position):
		"talk to the owl":
			_who()
		"lift the lid":
			_coon()
		_:
			return false
	return true


func _snd(file: String, p: Vector3, db := 0.0, tone := 1.0) -> void:
	var a := AudioStreamPlayer3D.new()
	a.stream = load(SND + file) as AudioStream
	a.volume_db = db
	a.pitch_scale = tone
	a.unit_size = 9.0
	a.max_distance = 60.0
	a.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	add_child(a)
	a.global_position = p
	a.finished.connect(a.queue_free)
	a.play()


func _who() -> void:
	var n: Node3D = up[&"owl"]
	var line := ASKS[_asked % ASKS.size()]
	if _asked == 0 and (ranch.call("_not_in_the_wild") as Array).any(func(s: Variant) -> bool: return str(s) == "twilight"):
		line = "Twilight isn't back."
	_asked += 1
	BarkScript.pop(player, line, 1.7)
	var t := n.create_tween()
	t.tween_interval(1.5)
	t.tween_callback(func() -> void:
		if Cinematic.is_playing():
			return
		_snd("camp/who_ask.wav", n.global_position + Vector3(0, 1.6, 0))
		BarkScript.pop(n.get_node(^"Owl") as Node3D, "Who?", 1.8))


func _coon() -> void:
	_done_with(&"bin")
	var n: Node3D = up[&"bin"]
	var lid := n.find_child("Lid*", true, false) as Node3D
	var give: Array = GIVES[_day % GIVES.size()]
	_snd("camp/bin_3.wav", n.global_position)
	(ranch.call("crusader_camp") as Object).call("past_her", n.global_position + Vector3(0, 0.9, 0))
	var c := GameProps.make(&"camp_coon")
	n.add_child(c)
	c.position = Vector3(0, 0.35, 0)
	var to := player.global_position - n.global_position
	c.rotation.y = atan2(to.x, to.z) - n.rotation.y
	var t := n.create_tween()
	if lid != null:
		t.tween_property(lid, "position", lid.position + Vector3(0.7, 0.1, 0.2), 0.25)
	t.tween_property(c, "position:y", 0.95, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_callback(func() -> void:
		_snd("camp/chitter.wav", c.global_position)
		BarkScript.pop(c, give[0], 2.2))
	t.tween_interval(1.6)
	t.tween_callback(func() -> void:
		var pay: Callable = (ranch.call("crusaders") as Object).get("pay")
		if pay.is_valid():
			pay.call(int(give[1]))
		ranch.call("_toast", "+%d bits" % int(give[1])))
	t.tween_interval(0.7)
	# Off, the way you are not.
	var away := -to.normalized() * 13.0
	t.tween_callback(func() -> void: c.rotation.y += PI)
	t.tween_method(func(k: float) -> void:
		var q := n.global_position + away * k
		c.global_position = g(q.x, q.z, 0.9 * maxf(0.0, 1.0 - k * 6.0) + 0.12 * absf(sin(k * 40.0))), 0.0, 1.0, 2.0)
	t.tween_callback(c.queue_free)


# --- the fireflies -------------------------------------------------------------------------------------------------------------------------

func _swarm(n: Node3D) -> void:
	_in = 0
	_flies.resize(SWARM)
	_vel.resize(SWARM)
	for i in SWARM:
		var a := TAU * i / SWARM
		_flies[i] = Vector3(cos(a) * randf_range(4.0, 8.0), randf_range(0.7, 1.6), sin(a) * randf_range(4.0, 8.0))
		_vel[i] = Vector3.ZERO
	var jar := GameProps.make(&"ga_jar")
	jar.name = "Jar"
	n.add_child(jar)
	# (It stands in the open: as large as a pail, or nopony knows what the light is for.)
	jar.scale = Vector3.ONE * JAR_SIZE
	GameProps.tint(jar, Color(0.62, 0.78, 0.72))
	var lid := jar.find_child("Lid*", true, false) as Node3D
	_lid_on = lid.transform
	lid.transform = Transform3D(Basis(Vector3.RIGHT, 0.0), Vector3(0.36, 0.0, 0.1))
	var q := QuadMesh.new()
	q.size = Vector2(0.75, 0.75)
	var m := ShaderMaterial.new()
	m.shader = HaloShader
	m.set_shader_parameter(&"tint", Color(0.85, 1.0, 0.35))
	m.set_shader_parameter(&"strength", 1.6)
	q.material = m
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.mesh = q
	_mm.instance_count = SWARM
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-14, -2, -14), Vector3(28, 6, 28))
	n.add_child(mi)


func _fly(delta: float) -> void:
	var n: Node3D = up[&"flies"]
	var you := player.global_position - n.global_position
	for i in _flies.size():
		var p := _flies[i]
		if p.x == INF:
			continue
		var off := Vector2(p.x - you.x, p.z - you.z)
		var want := Vector3(sin(_t * 0.7 + i * 1.9), 0.0, cos(_t * 0.6 + i * 2.7)) * 0.5
		if off.length() < SHY:
			var d := off.normalized() * 2.6 * (1.3 - off.length() / SHY)
			want += Vector3(d.x, 0, d.y)
		if Vector2(p.x, p.z).length() > 9.0:
			want -= Vector3(p.x, 0, p.z).normalized() * 1.4
		_vel[i] = _vel[i].lerp(want, 1.0 - exp(-3.0 * delta))
		p += _vel[i] * delta
		p.y = 1.1 + 0.45 * sin(_t * 1.1 + i * 2.1)
		if Vector2(p.x, p.z).length() < JAR_REACH and not _done.has(&"flies"):
			_in += 1
			p.x = INF
			_snd("improve/ding.wav", n.global_position, -8.0, 0.9 + 0.08 * _in)
			GameProps.tint(n.get_node(^"Jar") as Node3D, Color(0.62, 0.78, 0.72).lerp(Color(0.85, 1.0, 0.35), float(_in) / ENOUGH), 1.4 * _in / ENOUGH)
			if _in >= ENOUGH:
				_jarred()
		_flies[i] = p
		var blink := 0.35 + 0.65 * maxf(0.0, sin(_t * 2.3 + i * 1.7))
		# (In the jar they are still lit.)
		var at := Vector3(0.2 * sin(i * 2.0 + _t), 0.5 + 0.16 * sin(_t * 2.0 + i), 0.2 * cos(i * 3.0 + _t)) if p.x == INF else p
		_mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * blink), at))


func _jarred() -> void:
	_done_with(&"flies")
	var lid := (up[&"flies"] as Node3D).find_child("Lid*", true, false) as Node3D
	lid.create_tween().tween_property(lid, "transform", _lid_on, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_snd("camp/bin_1.wav", lid.global_position, -6.0, 1.6)
	var pay: Callable = (ranch.call("crusaders") as Object).get("pay")
	if pay.is_valid():
		pay.call(JAR_PAYS)
	ranch.call("_toast", "A jar of light. +%d bits" % JAR_PAYS)


# --- the window -----------------------------------------------------------------------------------------------------------------------------

func _window(n: Node3D) -> void:
	n.global_position = WINDOW
	n.rotation.y = WINDOW_YAW
	var q := QuadMesh.new()
	q.size = Vector2(1.5, 1.3)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/camp_canvas.gdshader")
	m.set_shader_parameter(&"shadows", SHEET)
	m.set_shader_parameter(&"size", q.size)
	m.set_shader_parameter(&"cloth", Color(0.85, 0.68, 0.42))
	m.set_shader_parameter(&"jumps", 0.2)
	m.set_shader_parameter(&"lit", 1.0)
	q.material = m
	_glow = MeshInstance3D.new()
	_glow.mesh = q
	_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(_glow)
	_act = -1
	_act_t = 0.0
	_blind = false


func _show(delta: float) -> void:
	if _blind:
		return
	var m := (_glow.mesh as QuadMesh).material as ShaderMaterial
	if _far(Vector2(WINDOW.x, WINDOW.z)) < 3.6:
		# It has noticed you.
		_blind = true
		_done_with(&"window")
		m.set_shader_parameter(&"show", Vector4.ZERO)
		_snd("camp/light.wav", WINDOW)
		_glow.create_tween().tween_method(func(v: float) -> void: 
			m.set_shader_parameter(&"cloth", Color(0.85, 0.68, 0.42).lerp(Color(0.07, 0.07, 0.14), 1.0 - v))
			m.set_shader_parameter(&"lit", v), 1.0, 0.0, 0.18).set_delay(0.5)
		return
	_act_t -= delta
	if _act_t <= 0.0:
		_act = (_act + 1) % PLAY.size()
		_act_t = PLAY[_act][1]
		m.set_shader_parameter(&"pic_a", Vector4(Tales.cell(PLAY[_act][0]), 0.5, 0.02, 0.86))
	var k := clampf(minf(float(PLAY[_act][1]) - _act_t, _act_t) / 0.4, 0.0, 1.0)
	m.set_shader_parameter(&"show", Vector4(k, 0, 0, 0))


func _process(delta: float) -> void:
	var c := Time.get_ticks_usec()
	_t += delta
	if not is_instance_valid(player):
		return
	if up.has(&"flies") and _far(FLIES) < 40.0:
		_fly(minf(delta, 0.05))
	if up.has(&"window"):
		_show(delta)
	if up.has(&"bin") and not _done.has(&"bin"):
		_rattle -= delta
		if _rattle <= 0.0 and _far(BIN) < 28.0:
			_rattle = randf_range(3.0, 6.0)
			var n: Node3D = up[&"bin"]
			_snd("camp/bin_%d.wav" % randi_range(1, 2), n.global_position)
			var t := n.create_tween()
			for i in 5:
				t.tween_property(n, "rotation:z", 0.07 if i % 2 == 0 else -0.07, 0.06)
			t.tween_property(n, "rotation:z", 0.0, 0.06)
	us = Time.get_ticks_usec() - c
