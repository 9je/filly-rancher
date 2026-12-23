extends Node3D
## THE FIRST SIGHT OF THE FACTORY (docs/REVEAL.md, "Three ways in"): FOLLOWED.
##
## From Day 6, if you have sent somepony: night falls, and at Sunny Acres' door there she is, tag round
## her neck, as pleased as anything. She goes in. The door does not shut behind her.
## You go in after her. She hangs up what she came with, on the hook with nothing on it, and goes on
## through the strips. From the balcony you see her come down the yellow slide. She sees you, and hops.
## Then the belt takes one step. In the jar room the jar that was empty is not. Upstairs the Mayor is
## at the window. She has poured for two.
##
## THE CHOICE IS WHAT YOU DO: sit down (route "steward"), or walk out (route "heist"). Nothing asks.
##
## In the story: flag first_sight (done), var reveal_route; var fs_her (who she is, once picked).

const GameProps := preload("res://world/game_props.gd")
const RecitalScript := preload("res://world/recital.gd")
const MayorIntroScript := preload("res://encounters/scenes/mayor_intro.gd")
const FluttershyHi := preload("res://encounters/scenes/fluttershy_hi.gd")
const PonyDataScript := preload("res://systems/pony_data.gd")

const DONE := "first_sight"
const ROUTE := "reveal_route"
const FIRST_DAY := 5  # Day 6, counted from 0.
const PAY := 1500
## Where things are in there (rainbow_factory.gd): its blank hook, its empty jar, and her chair.
const HOOK := Vector3(6.9, 2.8 + 1.75, 21.6)
const PLINTH := Vector3(9.0, 1.14, 80.4)
const CHAIR := Vector3(0.0, 8.2, 68.6)
const RAIL := Vector3(0.9, 2.85, 26.3)

enum { WAIT, AJAR, HALL, SEEN, JAR, OFFICE, CHOSEN }

var ranch: Node3D
var player: CharacterBody3D
var works: Node3D
var her: StageActor
var mayor: Npc
var step := WAIT
var who: StringName = &""
## For the probes.
var force := false
var _busy := false
var _day := 0
var _light: Node3D
var _veil: ColorRect
var _hung := false
var _jar: Node3D


func setup(ranch_: Node3D, player_: CharacterBody3D) -> void:
	name = "FirstSight"
	ranch = ranch_
	player = player_
	var layer := CanvasLayer.new()
	layer.layer = 90
	add_child(layer)
	_veil = ColorRect.new()
	_veil.color = Color(0, 0, 0, 0)
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_veil)


func _story() -> Object:
	var gs: Object = ranch.get("_game_state")
	return gs.get("story") if gs != null else null


func _var(id: String, d: Variant) -> Variant:
	return _story().call("get_var", id, d) if _story() != null else d


## The last one with a name that you sent; never the first, who is in the cart behind the house. A
## pony you only know from the road, if you never sent one with a name.
func pick() -> StringName:
	var was := StringName(str(_var("fs_her", "")))
	if was != &"":
		return was
	var recital: Node = ranch.call("recital")
	var sent: Array = recital.call("_sent") if recital != null else []
	var first: Dictionary = _var("first_placed", {})
	var not_her := str((first.get("inst", {}) as Dictionary).get("data_id", ""))
	var got := &"carrottop"
	for id: Variant in sent:
		if str(id) != not_her and ResourceLoader.exists("res://data/ponies/%s.tres" % id):
			got = StringName(str(id))
	return got


func due() -> bool:
	if force:
		return true
	if _story() == null or bool(_story().call("has_flag", DONE)) or _day < FIRST_DAY:
		return false
	return not (_var("sent_looks", []) as Array).is_empty()


func tick(phase: int, day: int) -> void:
	_day = day
	var night := phase == 3 or force
	if step == WAIT and night and due() and not _busy and bool(ranch.call("scene_free")) and not Cinematic.is_playing():
		_doorstep()
	elif step == AJAR and not night:
		# Tonight's door is shut by morning. There is one every night.
		step = WAIT
		_shine(false)


# --- outside: Sunny Acres' door ----------------------------------------------------------------

func _door() -> Transform3D:
	var b := ranch.get_node(^"Buildings/Depot") as Node3D
	var out := b.global_basis.z.normalized()
	var at := b.global_position + out * (float(b.get("depth")) * 0.5)
	at = ranch.call("_ground_point", at)
	return Transform3D(Basis(Vector3.UP.cross(out).normalized(), Vector3.UP, out), at)


func _shine(on: bool) -> void:
	if _light != null:
		_light.queue_free()
		_light = null
	if not on:
		return
	var d := _door()
	_light = Node3D.new()
	add_child(_light)
	_light.global_transform = d
	var open := GameProps.make(&"sight_door")
	_light.add_child(open)
	open.position.z = 0.06
	(open.find_child("LeafL", true, false) as Node3D).rotation.y = -1.75
	(open.find_child("LeafR", true, false) as Node3D).rotation.y = 1.45
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.82, 0.45)
	l.light_energy = 0.8
	l.omni_range = 5.5
	l.position = Vector3(0, 2.0, 1.6)
	_light.add_child(l)
	var spill := SpotLight3D.new()
	spill.light_color = Color(1.0, 0.86, 0.5)
	spill.light_energy = 1.6
	spill.spot_range = 14.0
	spill.spot_angle = 24.0
	spill.position = Vector3(0, 2.6, 0.2)
	_light.add_child(spill)
	spill.look_at(d * Vector3(0, 0, 6.0), Vector3.UP)


func _doorstep() -> void:
	_busy = true
	who = pick()
	if _story() != null:
		_story().call("set_var", "fs_her", String(who))
	var d := _door()
	var walk := func(x: float, z: float) -> Vector3: return ranch.call("_ground_point", d * Vector3(x, 0, z))
	her = _body(walk.call(2.4, 9.5))
	_tag(her)
	her.face(d.origin)
	her.express(&"happy", 0.0)
	_shine(true)
	var cam := func(x: float, y: float, z: float) -> Vector3: return walk.call(x, z) + Vector3(0, y, 0)
	var aside := StageActor.clear_set(ranch, d * Vector3(0, 0, 6.0), 12.0)
	var signs: Array[Node3D] = []
	for n in ranch.get_children():
		if n is Node3D and String(n.name).begins_with("Sign") and (n as Node3D).visible and n.global_position.distance_to(d.origin) < 5.0:
			signs.append(n)
			n.visible = false
	var shots := [
		{"from": cam.call(5.6, 2.2, 15.0), "to": cam.call(4.6, 1.9, 13.4), "look": cam.call(0.6, 1.9, 3.0), "time": 3.6, "fov": 46.0,
			"call": func() -> void:
				her.clip(&"trot")
				var tw := her.glide([walk.call(0.6, 4.4), walk.call(0.0, 2.6)], 2.9)
				tw.tween_callback(func() -> void: her.clip(&"idle"))
				her.create_tween().tween_property(her, "rotation:y", her.rotation.y, 2.0)},
		# On the step she looks back, and it is you she is looking for.
		{"time": 2.6, "fov": 34.0, "ease": "hold", "dof": "look",
			"setup": func() -> Dictionary:
				her.global_position = walk.call(0.0, 2.6)
				her.face(walk.call(-1.6, 9.0))
				var f := her.face_point()
				return {"from": f + d.basis * Vector3(-0.5, 0.1, 3.0), "look": f},
			"call": func() -> void:
				her.express(&"grin", 0.3)
				_later(1.3, func() -> void: her.clip(&"hop"))},
		{"from": cam.call(-3.0, 1.7, 9.4), "to": cam.call(-2.6, 1.7, 7.8), "look": cam.call(0.0, 1.8, 0.0), "time": 4.0, "fov": 44.0,
			"call": func() -> void:
				her.clip(&"walk")
				her.face(d.origin - d.basis.z * 3.0)
				her.glide([d.origin + d.basis.z * 0.2, d.origin - d.basis.z * 1.4], 1.7).tween_callback(func() -> void: her.visible = false)},
	]
	await Cinematic.shared(get_tree()).play(shots, {"freeze": [player], "host": ranch})
	StageActor.restore_set(aside)
	for n in signs:
		n.visible = true
	her.queue_free()
	her = null
	step = AJAR
	_busy = false


# --- E -----------------------------------------------------------------------------------------

func offer(p: Vector3) -> String:
	if _busy or Cinematic.is_playing():
		return ""
	if step == AJAR:
		var d := _door().origin
		return "go in" if Vector2(p.x - d.x, p.z - d.z).length() < 3.6 and absf(p.y - d.y) < 3.0 else ""
	# Out in the valley again there is nothing to go out of (the place itself stays built).
	if step < HALL or step == CHOSEN or works == null or not bool(works.get("inside")):
		return ""
	var q: Vector3 = p - (works.get("ORIGIN") as Vector3)
	if step == JAR and Vector2(q.x - PLINTH.x, q.z - PLINTH.z).length() < 1.9 and q.y < 3.0 and _jar != null:
		return "take her"
	if step == OFFICE and Vector2(q.x - CHAIR.x, q.z - CHAIR.z).length() < 2.3 and q.y > 7.0:
		return "sit down"
	if step != OFFICE and q.z < 1.9 and q.y > 2.0:
		return "go out"
	return ""


func use() -> bool:
	match offer(player.global_position):
		"go in":
			_go_in()
		"go out":
			_go_out(false)
		"take her":
			_take()
		"sit down":
			_sit()
		_:
			return false
	return true


func _dark(on: bool, secs := 0.5) -> void:
	var tw := create_tween()
	tw.tween_property(_veil, "color:a", 1.0 if on else 0.0, secs)
	await tw.finished


func _go_in() -> void:
	_busy = true
	await _dark(true, 0.35)
	_shine(false)
	enter_works()
	await get_tree().create_timer(0.25).timeout
	_dark(false, 0.6)
	_busy = false


## Into the sunny hallway, with her at the far end of the coat room.
func enter_works(where := Vector3(2.5, 2.85, 2.2)) -> void:
	who = pick()
	works = ranch.call("rainbow_factory")
	works.call("enter", where, PI)
	step = HALL
	_set_her()


func _go_out(shut: bool) -> void:
	_busy = true
	await _dark(true, 0.5)
	works.call("leave")
	for n: Node in [her, mayor]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	her = null
	mayor = null
	var d := _door()
	ranch.call("_place_player", ranch.call("_ground_point", d * Vector3(0, 0, 3.0)) + Vector3(0, 0.1, 0), atan2(-d.basis.z.x, -d.basis.z.z))
	step = CHOSEN if shut else AJAR
	_shine(not shut)
	await get_tree().create_timer(0.5).timeout
	await _dark(false, 0.9)
	_busy = false


# --- inside --------------------------------------------------------------------------------------

func _w(x: float, y: float, z: float) -> Vector3:
	return works.call("at", x, y, z)


func _body(at: Vector3) -> StageActor:
	var a := StageActor.spawn(self, who, at)
	if who == &"fluttershy":
		FluttershyHi._trim_lashes(a)
	return a


## The tag you know, on its ribbon.
func _tag(a: StageActor) -> void:
	var tag := GameProps.make(&"home_tag")
	a.add_child(tag)
	tag.position = Vector3(0, 0.82, -0.62)
	tag.rotation.y = PI


func _coat() -> Color:
	var c: Array = RecitalScript.COLORS.get(String(who), [])
	return Color(str(c[0])) if not c.is_empty() else Color(1.0, 0.75, 0.35)


func _her_name() -> String:
	var d := load("res://data/ponies/%s.tres" % who) as PonyDataScript
	return d.display_name if d != null else ""


## She is at the hook when you come through the front.
func _set_her() -> void:
	if her != null:
		her.queue_free()
	her = _body(_w(HOOK.x - 1.5, 2.8, HOOK.z - 0.2))
	her.face(_w(HOOK.x, 2.8, HOOK.z - 0.2))
	her.express(&"happy", 0.0)
	_tag(her)
	_hung = false


## Her name, on a card that had none.
func _card(at: Transform3D, wide: float) -> void:
	var l := Label3D.new()
	l.text = _her_name()
	l.font_size = 64
	l.outline_size = 0
	l.modulate = Color(0.24, 0.14, 0.2)
	l.pixel_size = wide / maxf(280.0, 34.0 * l.text.length())
	l.double_sided = false
	works.add_child(l)
	l.transform = at


func _process(_delta: float) -> void:
	if step < HALL or step == CHOSEN or _busy or works == null or not bool(works.get("inside")) or Cinematic.is_playing():
		return
	var q: Vector3 = player.global_position - (works.get("ORIGIN") as Vector3)
	if step == HALL:
		if not _hung and q.z > 10.6:
			_hung = true
			_hang_it_up()
		if q.z > 24.6 and q.y > 2.0:
			_from_the_balcony()
	elif step == SEEN and q.z > 69.0 and q.y < 3.0:
		step = JAR
	elif step == JAR and q.y > 7.5 and q.z < 76.4:
		_tea()
	elif step == OFFICE:
		_turn_mayor(player.global_position)
		if q.z > 77.6:
			_walk_out()


## The bow off, on to the hook, a look at it, and through the strips. No camera: you see it or you do not.
func _hang_it_up() -> void:
	var bow := GameProps.make(&"ribbon_bow")
	works.add_child(bow)
	bow.position = HOOK + Vector3(-0.24, -0.22, 0)
	bow.rotation.y = -PI * 0.5
	bow.scale = Vector3.ONE * 0.4
	GameProps.tint(bow, _coat(), 0.0)
	_card(Transform3D(Basis(Vector3.UP, -PI * 0.5), HOOK + Vector3(-0.1, 0.14, 0)), 0.3)
	her.clip(&"rear")
	await get_tree().create_timer(1.1).timeout
	if her == null:
		return
	her.clip(&"idle")
	await get_tree().create_timer(0.5).timeout
	if her == null or step != HALL:
		return
	her.clip(&"trot")
	her.face(_w(2.5, 2.8, 22.0))
	var tw := her.glide([_w(2.5, 2.8, 21.4)], 1.7)
	tw.tween_callback(func() -> void: her.face(_w(2.5, 2.8, 30.0)))
	tw.tween_property(her, "global_position", _w(2.5, 2.8, 24.4), 1.0)
	tw.tween_callback(func() -> void: her.visible = false)


func _later(secs: float, f: Callable) -> void:
	var tw := create_tween()
	tw.tween_interval(secs)
	tw.tween_callback(f)


## So that the first press comes down `secs` from now.
func _slam_in(secs: float) -> void:
	var whole: float = float(works.get("BEAT")) * 5.0
	works.set("_t", whole * 20.0 - secs)
	works.set("_last_beat", int((whole * 20.0 - secs) / float(works.get("BEAT"))))


func _from_the_balcony() -> void:
	_busy = true
	her.stop()
	her.visible = false
	her.global_position = _w(0, 3.0, 26.4)
	her.face(_w(0, 0, 60))
	ranch.call("_place_player", _w(RAIL.x, RAIL.y, RAIL.z), PI)
	var on_belt := _w(0, 1.32, 30.6)
	var under := _w(0, 1.32, 35.4)
	var your_face := func() -> Vector3: return player.global_position + Vector3(0, 1.5, 0.45)
	var red := OmniLight3D.new()
	red.light_color = Color(1.0, 0.12, 0.1)
	red.light_energy = 0.0
	red.omni_range = 7.0
	works.add_child(red)
	red.position = RAIL + Vector3(0, 1.6, 2.6)
	var shots := [
		# All of it, over your shoulder.
		{"from": _w(3.5, 5.9, 23.9), "to": _w(3.1, 5.5, 24.6), "look": _w(0.4, 4.8, 46.0), "time": 4.0, "fov": 64.0},
		# Down the slide.
		{"from": _w(3.2, 2.7, 32.7), "to": _w(3.0, 2.6, 32.6), "look": _w(0, 2.1, 29.2), "time": 3.4, "fov": 52.0,
			"call": func() -> void:
				her.visible = true
				her.clip(&"sit", 0.0)
				her.express(&"laugh", 0.0)
				var tw := her.glide([_w(0, 1.5, 29.4), on_belt], 1.0, Tween.TRANS_QUAD, Tween.EASE_IN)
				tw.tween_callback(func() -> void:
					her.squash(Vector3.UP, 0.25)
					her.clip(&"idle")
					her.express(&"grin", 0.1))
				_later(2.0, func() -> void: _says("Again! Again!"))},
		# And there you are.
		{"from": _w(0.9, 2.5, 33.0), "look": _w(0.6, 3.3, 27.0), "time": 2.6, "fov": 50.0, "ease": "hold",
			"call": func() -> void:
				her.face(_w(RAIL.x, 0, RAIL.z))
				her.express(&"happy", 0.2)
				_later(0.5, func() -> void: her.clip(&"hop"))},
		{"time": 1.7, "fov": 36.0, "dof": "look", "ease": "hold",
			"setup": func() -> Dictionary:
				var f: Vector3 = your_face.call()
				return {"from": f + Vector3(0.5, 0.0, 2.5), "look": f}},
		# The belt takes a step. She is still waving goodbye to you.
		{"from": _w(2.6, 5.0, 27.6), "to": _w(2.4, 4.8, 28.2), "look": _w(0, 1.9, 31.4), "look_to": _w(0, 2.2, 34.0), "time": 3.4, "fov": 46.0,
			"call": func() -> void:
				her.clip(&"idle")
				var tw := her.create_tween()
				tw.tween_property(her, "global_position", _w(0, 1.32, 32.9), 1.1).set_trans(Tween.TRANS_SINE).set_delay(0.4)
				tw.tween_property(her, "global_position", under, 1.1).set_trans(Tween.TRANS_SINE).set_delay(0.4)},
		# Something over her drips.
		{"time": 2.0, "fov": 34.0, "ease": "hold",
			"setup": func() -> Dictionary:
				her.global_position = under
				var f := her.face_point()
				return {"from": f + Vector3(0.5, -0.15, -2.4), "look": f + Vector3(0, 0.12, 0)},
			"call": func() -> void:
				_later(0.7, func() -> void: her.express(&"oh", 0.1))
				_slam_in(3.0)},
		{"from": _w(1.7, 4.5, 26.9), "look": _w(0, 2.7, 35.0), "time": 2.6, "fov": 44.0, "ease": "hold",
			"call": func() -> void:
				_later(1.0, func() -> void:
					her.visible = false
					burst(works, _w(0, 1.7, 34.2))
					Cinematic.shared(get_tree()).kick(0.22))},
		# Nothing. Then the next one.
		{"time": 2.6, "fov": 34.0, "dof": "look", "ease": "hold",
			"setup": func() -> Dictionary:
				var f: Vector3 = your_face.call()
				return {"from": f + Vector3(-0.4, 0.0, 2.2), "look": f},
			"call": func() -> void:
				var tw := red.create_tween()
				tw.tween_property(red, "light_energy", 1.0, 0.3)
				tw.tween_property(red, "light_energy", 0.25, 1.6)},
		# What runs out is red. It is not red for long.
		{"from": _w(8.4, 2.7, 35.0), "to": _w(8.0, 3.0, 58.0), "look": _w(5.0, 0.3, 40.0), "look_to": _w(3.6, 2.6, 66.0), "time": 5.6, "fov": 56.0},
		{"from": _w(2.7, 2.3, 64.6), "to": _w(1.9, 2.1, 64.2), "look": _w(0, 1.65, 62.8), "time": 4.4, "fov": 38.0,
			"call": _comes_out},
	]
	for r: Node3D in works.get("_riders"):
		r.set_meta(&"was", r.scale)
	await Cinematic.shared(get_tree()).play(shots, {"freeze": [player], "host": ranch})
	red.queue_free()
	her.queue_free()
	her = null
	for r: Node3D in works.get("_riders"):
		r.scale = r.get_meta(&"was")
	if _out != null:
		_out.queue_free()
		_out = null
	_fill_jar()
	step = SEEN
	_busy = false


func _says(text: String) -> void:
	her.speak("%s/works_again" % who, text, Cinematic.shared(get_tree()))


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


var _out: Node3D
## The end of the belt: a jar in her color, and the tag still on it.
func _comes_out() -> void:
	for r: Node3D in works.get("_riders"):
		r.scale = Vector3.ONE * 0.001
	_out = _her_jar(1.9)
	works.add_child(_out)
	_out.position = Vector3(0, 1.31, 60.4)
	_out.create_tween().tween_property(_out, "position:z", 62.8, 1.6).set_trans(Tween.TRANS_SINE).set_delay(0.3)


func _her_jar(s: float) -> Node3D:
	var n := Node3D.new()
	var j := GameProps.make(&"color_jar")
	GameProps.tint(j, _coat(), 0.9)
	j.scale = Vector3.ONE * s
	n.add_child(j)
	var tag := GameProps.make(&"home_tag")
	n.add_child(tag)
	tag.position = Vector3(0.22, 0.2 * s, 0.2 * s + 0.02)
	tag.scale = Vector3.ONE * 0.8
	tag.rotation.y = 0.35
	return n


func _fill_jar() -> void:
	_jar = _her_jar(1.45)
	works.add_child(_jar)
	_jar.position = PLINTH
	_jar.rotation.y = PI
	_card(Transform3D(Basis(Vector3.UP, PI), PLINTH + Vector3(0, 0.225, -0.275)), 0.24)
	var l := OmniLight3D.new()
	l.light_color = _coat()
	l.light_energy = 1.4
	l.omni_range = 4.0
	_jar.add_child(l)
	l.position.y = 0.6


func _take() -> void:
	_jar.queue_free()
	_jar = null
	if _story() != null:
		_story().call("set_var", "her_jar", String(who))
	ranch.call("_toast", "Warm. It hums.")


# --- the Mayor ------------------------------------------------------------------------------------

func _tea() -> void:
	_busy = true
	mayor = MayorIntroScript.make_mayor(self, _w(1.2, 8.25, 70.3), null)
	# A pony of the town stands on the valley's ground, wherever she is: here she is only placed.
	mayor.set_physics_process(false)
	mayor.global_position = _w(1.2, 8.2, 70.3)
	_turn_mayor(_w(1.0, 8.2, 60.0))
	var turn := _turn_mayor
	turn.call(_w(1.0, 8.2, 60.0))
	var spot := _w(4.0, 8.25, 74.4)
	ranch.call("_place_player", spot, atan2(-(1.2 - 4.0), -(70.3 - 74.4)))
	var head := func() -> Vector3: return mayor.global_position + Vector3(0, 1.62, 0) - _mayor_body().global_basis.z * 0.35
	var cin := Cinematic.shared(get_tree())
	var say := func(delay: float, text: String, secs: float) -> void:
		_later(delay, func() -> void:
			if not cin.playing:
				return
			cin.line(text, &"mayor")
			mayor.set_talking(true, 0.55)
			_later(secs, func() -> void:
				if is_instance_valid(mayor):
					mayor.set_talking(false)))
	var shots := [
		{"from": _w(-1.6, 10.2, 75.0), "to": _w(-1.0, 10.0, 73.8), "look": _w(1.2, 9.5, 67.6), "time": 4.6, "fov": 52.0,
			"call": func() -> void: say.call(1.4, "Isn't it the loveliest red?", 1.8)},
		{"time": 4.4, "fov": 34.0, "dof": "look",
			"setup": func() -> Dictionary:
				turn.call(spot)
				var h: Vector3 = head.call()
				return {"from": h + (spot - mayor.global_position).normalized() * 3.0 + Vector3(0.7, 0, 0), "to": h + (spot - mayor.global_position).normalized() * 2.5 + Vector3(0.5, 0, 0), "look": h},
			"call": func() -> void:
				MayorIntroScript.wear(mayor, &"happy")
				say.call(0.6, "Oh, don't look like that, dear.", 2.0)},
		{"from": _w(-0.6, 10.5, 67.7), "to": _w(-0.2, 10.4, 67.2), "look": _w(2.6, 3.2, 52.0), "time": 4.4, "fov": 54.0,
			"call": func() -> void: say.call(0.4, "Everypony loves a rainbow.", 1.8)},
		{"time": 4.6, "fov": 30.0, "dof": "look", "ease": "hold",
			"setup": func() -> Dictionary:
				var h: Vector3 = head.call()
				return {"from": h + (spot - mayor.global_position).normalized() * 2.4, "look": h},
			"call": func() -> void:
				MayorIntroScript.wear(mayor, &"grin")
				say.call(0.5, "You brought most of this one in.", 2.2)},
		{"from": _w(-2.0, 9.7, 66.9), "look": _w(0.15, 8.95, 68.75), "time": 3.4, "fov": 38.0, "ease": "hold",
			"call": func() -> void: say.call(0.3, "Sit. It's getting cold.", 1.6)},
	]
	await cin.play(shots, {"freeze": [player], "host": ranch})
	step = OFFICE
	_busy = false


func _mayor_body() -> Node3D:
	var v := mayor.get_node_or_null(^"Visuals") as Node3D
	return v if v != null else mayor


func _turn_mayor(to: Vector3) -> void:
	var d := to - mayor.global_position
	mayor.rotation.y = 0.0
	_mayor_body().rotation.y = atan2(-d.x, -d.z)
	mayor.set("_yaw", _mayor_body().rotation.y)


func _sit() -> void:
	_busy = true
	ranch.call("_place_player", _w(CHAIR.x - 0.5, CHAIR.y + 0.05, CHAIR.z), -PI * 0.5)
	mayor.global_position = _w(3.3, 8.2, 68.6)
	_turn_mayor(_w(0, 8.2, 68.6))
	MayorIntroScript.wear(mayor, &"grin")
	var cin := Cinematic.shared(get_tree())
	var coins := _pile()
	await cin.play([
		{"from": _w(1.4, 9.9, 73.6), "to": _w(1.4, 9.8, 72.8), "look": _w(1.4, 9.4, 66.0), "time": 4.4, "fov": 46.0,
			"call": func() -> void: _later(0.8, func() -> void: cin.line("I knew you had it in you.", &"mayor"))},
		{"from": _w(1.9, 10.1, 71.4), "to": _w(1.7, 9.9, 71.1), "look": _w(1.4, 9.15, 69.0), "time": 3.0, "fov": 34.0,
			"call": func() -> void:
				coins.visible = true
				SceneSound.play(ranch, &"bonk", -10.0)},
	], {"freeze": [player], "host": ranch})
	(ranch.get("_economy") as Object).call("grant", PAY)
	ranch.call("_toast", "+%d bits" % PAY)
	coins.queue_free()
	_done("steward")
	await _go_out(true)


func _pile() -> Node3D:
	var n := GameProps.make(&"bit_bag")
	works.add_child(n)
	n.position = Vector3(1.4, 8.95, 69.1)
	n.visible = false
	return n


## You turned round. She does not stop you.
func _walk_out() -> void:
	_busy = true
	_done("heist")
	var cin := Cinematic.shared(get_tree())
	await cin.play([
		{"from": _w(4.8, 10.1, 78.8), "to": _w(4.9, 10.0, 79.6), "look": _w(1.4, 9.5, 70.0), "time": 4.0, "fov": 40.0,
			"call": func() -> void: _later(0.6, func() -> void: cin.line("Same time tomorrow, dear!", &"mayor"))},
	], {"freeze": [player], "host": ranch})
	await _go_out(true)


func _done(route: String) -> void:
	if _story() == null:
		return
	_story().call("set_flag", DONE)
	_story().call("set_var", ROUTE, route)
