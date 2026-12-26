extends "res://world/sight_mode.gd"
## INVITED (docs/REVEAL.md): you sent a lot, and the Mayor is proud of you.
##
## By day, a gold ticket comes down on your nose with your name on it, and across the valley Sunny Acres
## opens its doors and rolls out a carpet. A band, confetti, the Mayor on the step. She walks you through
## it all: the pictures, the coats, a hook with your name on it. On the balcony the machine is standing
## still. They have been waiting for you. Somepony you know comes down the slide, so pleased it is you, and
## in front of you is the lever. Pull it (E), or do not, and she will do it for you.
## The band stops when the press does.
## Then a jar with a ribbon on it, and tea (first_sight.gd).
##
## In the story: fs_lever (true if it was you).

const DonorTableScript := preload("res://systems/donor_table.gd")
const CARPET: Array[Vector2] = [Vector2(2.5, 0.0), Vector2(2.5, 8.6), Vector2(4.7, 10.8), Vector2(4.7, 20.2), Vector2(2.5, 22.4), Vector2(1.6, 25.0)]
const LEVER := Vector3(1.6, 2.8, 26.2)
const YOU := Vector3(1.6, 2.85, 24.75)
const HER_SPOT := Vector3(3.75, 2.8, 25.3)
## The arm, leaning away from you, and pulled.
const UP := 0.55
const DOWN := -0.6
## How long she waits for you, and when she says so.
const NUDGE := 9.0
const WAITS := 24.0
const BAND_NEAR := 24.0
## Ponies of the town who cheer, if they are nowhere else.
const CROWD: Array[StringName] = [&"milkyway", &"pokeypierce", &"cheerilee", &"caramel", &"berrypunch", &"cloudchaser", &"flitter", &"nightlight"]

enum { NONE, TOUR, SHOW, YOURS, PULLED, AFTER }

var part := NONE
var pulled := false
var _band: AudioStreamPlayer
var _lever: Node3D
var _cannons: Array[Node3D] = []
var _hop := 0.0
var _t := 0.0
var _nudged := false
var _greeted := false
var _mayor_out: Npc
var _crowd: Array = []
var _last := false


# --- outside ----------------------------------------------------------------------------------------

func tick(phase: int, _day: int) -> void:
	if fs.done():
		_music(false)
		return
	var light := phase == 1 or phase == 2
	if fs.step == fs.WAIT and light and fs.idle() and _ahead():
		if str(fs._var(fs.WAY, "")) == "":
			_ticket()
		else:
			outside(true)
	elif fs.step == fs.AJAR and not light and fs.idle():
		outside(false)
		fs.step = fs.WAIT
	if fs.step == fs.AJAR and _out != null and fs.idle():
		_at_the_door()


func _spot(x: float, z: float, up := 0.0) -> Vector3:
	return ranch.call("_ground_point", fs._door() * Vector3(x, 0, z)) + Vector3(0, up, 0)


## Something falls out of the sky with your name on it.
func _ticket() -> void:
	fs._busy = true
	fs.begin_way(Ways.INVITED)
	outside(true)
	var vis := player.get_node(^"Visuals") as Node3D
	var fwd := -vis.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var side := fwd.cross(Vector3.UP)
	var nose := player.global_position + fwd * 1.2 + Vector3(0, 1.5, 0)
	var t := _ticket_prop()
	add_child(t)
	t.global_position = nose + Vector3(0, 5, 0)
	var facing := atan2(fwd.x, fwd.z)
	var aside := StageActor.clear_set(ranch, player.global_position + fwd * 2.0, 9.0)
	aside.append_array(StageActor.clear_set(ranch, _spot(0, 6), 14.0))
	_mayor_out.visible = true
	var signs := _signs(false)
	var close := nose + fwd * 0.55 + Vector3(0, 0.05, 0)
	var c := cin()
	await c.play([
		{"from": nose + fwd * 3.3 + side * 1.1 + Vector3(0, 0.35, 0), "to": nose + fwd * 2.7 + side * 0.8 + Vector3(0, 0.2, 0), "look": nose + Vector3(0, 0.75, 0), "look_to": nose + Vector3(0, 0.1, 0), "time": 3.4, "fov": 42.0,
			"call": func() -> void:
				snd("sight/ticket.wav", Vector3.INF, -3.0)
				var tw := t.create_tween()
				tw.tween_method(func(k: float) -> void:
					var swing := (1.0 - k) * sin(k * 15.0)
					t.global_position = nose + Vector3(0, 3.4 * (1.0 - k), 0) + side * swing * 0.9
					t.rotation = Vector3(-0.5 * cos(k * 15.0) * (1.0 - k), facing, 0.5 * swing), 0.0, 1.0, 2.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)},
		{"time": 2.9, "fov": 34.0,
			"setup": func() -> Dictionary:
				t.global_position = close
				t.rotation = Vector3(0, facing, 0)
				return {"from": close + fwd * 1.75, "to": close + fwd * 1.5, "look": close}},
		{"from": _spot(-0.9, 15.8, 1.5), "to": _spot(-0.4, 13.6, 1.35), "look": _spot(0.2, 0.0, 2.2), "time": 5.0, "fov": 46.0,
			"call": func() -> void:
				t.visible = false
				_unroll()},
	], {"freeze": [player], "host": ranch})
	t.queue_free()
	_rolled(1.0)
	_signs_back(signs)
	StageActor.restore_set(aside)
	fs._busy = false


## The ticket, and on it your name.
func _ticket_prop() -> Node3D:
	var t := GameProps.make(&"sight_ticket")
	var l := Label3D.new()
	l.text = str(ranch.call("_player_name")) if ranch.has_method("_player_name") else ""
	l.font = BarkScript.MenuStyleScript.sign_font()
	l.font_size = 64
	l.outline_size = 0
	l.modulate = Color(0.55, 0.1, 0.2)
	l.pixel_size = 0.36 / maxf(maxf(300.0, 38.0 * l.text.length()), 1.03 * l.font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.font_size).x)
	l.double_sided = false
	t.add_child(l)
	l.position = Vector3(0.19, -0.045, 0.045)
	l.render_priority = 5
	return t


func _signs(on: bool) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for n in ranch.get_children():
		if n is Node3D and String(n.name).begins_with("Sign") and (n as Node3D).visible != on and n.global_position.distance_to(_spot(0, 0)) < 6.0:
			out.append(n)
			n.visible = on
	return out


func _signs_back(were: Array[Node3D]) -> void:
	for n in were:
		n.visible = true


## The door, a carpet, two cannons, the Mayor, and whoever was about.
func outside(on: bool) -> void:
	fs._shine(on)
	if _out != null:
		_out.queue_free()
		_out = null
		_marker = null
		_mayor_out = null
		_crowd.clear()
	if not on:
		_music(false)
		return
	fs.step = fs.AJAR
	_out = Node3D.new()
	add_child(_out)
	_out.global_transform = fs._door()
	var flat := func(x: float, z: float) -> Vector3: return _out.to_local(_spot(x, z))
	for i in 5:
		var c := put(_out, &"sight_carpet", flat.call(0.0, 1.6 + 2.0 * i) + Vector3(0, 0.035, 0))
		c.name = "Carpet%d" % i
		# With the lie of the ground.
		var rise: float = (flat.call(0.0, 2.6 + 2.0 * i) as Vector3).y - (flat.call(0.0, 0.6 + 2.0 * i) as Vector3).y
		c.rotation.x = -atan2(rise, 2.0)
	var roll := put(_out, &"sight_roll", Vector3.ZERO)
	roll.name = "Roll"
	for s: float in [-1.0, 1.0]:
		put(_out, &"sight_banner", Vector3(s * 2.35, 3.75, 0.16), 0.0, 1.0)
		for i in 3:
			put(_out, &"sight_rope", flat.call(s * 1.25, 2.4 + 2.0 * i))
		var k := put(_out, &"party_cannon", flat.call(s * 3.1, 2.6), s * 0.35, 1.15)
		(k.get_node(^"Barrel") as Node3D).rotation.x = -0.85
		k.name = "Cannon%d" % int(s)
	_marker = Marker3D.new()
	_out.add_child(_marker)
	_marker.position = flat.call(0.0, 3.0)
	_mayor_out = townspony(&"mayor", _spot(0.95, 1.7))
	_mayor_out.reparent(_out)
	_own_way(_mayor_out)
	turn(_mayor_out, _spot(0.6, 12.0))
	MayorIntroScript.wear(_mayor_out, &"happy")
	_cheerers()
	_rolled(1.0)


## Four of the town along the rope, if they are not about somewhere themselves.
func _cheerers() -> void:
	for id in _who_cheers():
		var i := _crowd.size()
		var s := -1.0 if i % 2 == 0 else 1.0
		var at := _spot(s * 3.0, 4.4 + 2.3 * (i / 2))
		var a := StageActor.spawn(_out, id, at)
		_own_way(a)
		a.face(_spot(0.0, 6.5 + 2.0 * (i / 2)))
		a.express(&"happy", 0.0)
		_crowd.append(a)


## Those who will stand there are put together before the picture starts (all in one frame: a third of a second).
func _ahead() -> bool:
	var ready := PonyVisuals.plain_at_hand(DonorTableScript.model_path((load("res://data/characters/mayor.tres") as CharacterDef).build_look().donor))
	for id in _who_cheers():
		ready = StageActor.may_stand(id) and ready
	return ready


func _who_cheers() -> Array[StringName]:
	var out: Array[StringName] = []
	var taken := {String(fs.who): true}
	for id: Variant in (ranch.call("_delivered_named_ids") if ranch.has_method("_delivered_named_ids") else []):
		taken[str(id)] = true
	for n: Node in get_tree().get_nodes_in_group(&"pony_body"):
		var data: Resource = n.call("get_data") if n.has_method("get_data") else null
		if data != null:
			taken[str(data.get("id"))] = true
	for id in CROWD:
		if out.size() >= 4:
			break
		if taken.has(String(id)) or not ResourceLoader.exists("res://data/ponies/%s.tres" % id):
			continue
		out.append(id)
	return out


## They hang on the door, and the door is turned: facing somewhere came out turned by as much again (owner 2026-12-24:
## "ponies facing wrong way in red carpet rollout"). Theirs is the world's own bearing now.
static func _own_way(n: Node3D) -> void:
	var at := n.global_transform
	n.top_level = true
	n.global_transform = at


## How far the carpet is out, 0 to 1.
func _rolled(k: float) -> void:
	if _out == null:
		return
	var z := lerpf(0.6, 10.6, k)
	for i in 5:
		(_out.get_node(NodePath("Carpet%d" % i)) as Node3D).visible = z > 2.0 + 2.0 * i
	var roll := _out.get_node(^"Roll") as Node3D
	roll.visible = k < 1.0
	var s := lerpf(1.0, 0.35, k)
	roll.scale = Vector3(1, s, s)
	roll.position = _out.to_local(_spot(0, z)) + Vector3(0, 0.17 * s + 0.03, 0)
	roll.rotation.x = z / 0.17


func _unroll() -> void:
	_rolled(0.0)
	snd("sight/carpet.wav", Vector3.INF, 0.0)
	var tw := create_tween()
	tw.tween_method(_rolled, 0.0, 1.0, 1.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func() -> void:
		snd("sight/fanfare.wav", Vector3.INF, -2.0)
		_salute())


## Both cannons, and everypony up on their hooves.
func _salute() -> void:
	if _out == null:
		return
	for s: int in [-1, 1]:
		var k := _out.get_node(NodePath("Cannon%d" % s)) as Node3D
		confetti(_out, k.position + Vector3(0, 1.9, 0.7), Vector3(-0.3 * s, 1.0, 0.55), 160, 11.0)
		snd("pinkie/party_pop.wav", k.global_position, 2.0, 1.0 + 0.08 * s)
	for a: Variant in _crowd:
		if not is_instance_valid(a):
			continue
		a.clip(&"hop")
		a.express(&"laugh")
	later(2.4, func() -> void:
		for a: Variant in _crowd:
			if is_instance_valid(a):
				(a as StageActor).clip(&"idle")
				(a as StageActor).express(&"happy"))


## The band, louder as you come; and when you set hoof on the carpet, all of it at once.
func _at_the_door() -> void:
	var d := player.global_position.distance_to(_spot(0, 4.0))
	_music(d < BAND_NEAR)
	if _band != null:
		SceneSound.fade(_band, lerpf(-3.0, -20.0, clampf((d - 6.0) / (BAND_NEAR - 6.0), 0.0, 1.0)), 0.4)
	if _mayor_out != null and d < 16.0:
		turn(_mayor_out, player.global_position, 0.3)
	if not _greeted and d < 8.5:
		_greeted = true
		_salute()
		# (What she says hangs right where the Depot's own sign is.)
		later(3.2, _signs_back.bind(_signs(false)))
		say(_mayor_out, "There she is! Our star!", 3.0)
		snd("recital/applause.wav", _spot(0, 5), -6.0)
	elif _greeted and d > 20.0:
		_greeted = false


func _music(on: bool) -> void:
	if on and _band == null:
		_band = SceneSound.music(self, &"parade", 0.0, 0.8)
	elif not on and _band != null:
		SceneSound.stop(_band, 0.8)
		_band = null


# --- the tour ------------------------------------------------------------------------------------------

func entered() -> void:
	part = TOUR
	pulled = false
	_t = 0.0
	_nudged = false
	_greeted = false
	if _out != null:
		_out.queue_free()
		_out = null
		_marker = null
		_mayor_out = null
		_crowd.clear()
	_music(true)
	if _band != null:
		SceneSound.fade(_band, -7.0, 0.5)
	# The machine stands still until you are there to see it start.
	fs.press.slam_in(6.0)
	_dress()
	fs.mayor = townspony(&"mayor", w(3.3, 2.8, 4.9))
	turn(fs.mayor, w(2.5, 2.8, 1.0))
	MayorIntroScript.wear(fs.mayor, &"happy")
	_tour(fs.mayor)


func left() -> void:
	super()
	_lever = null
	_cannons.clear()
	part = NONE
	_music(false)


## The same rooms, with everything put out for you.
func _dress() -> void:
	left_dressing()
	_in = Node3D.new()
	fs.works.add_child(_in)
	# The carpet goes all the way.
	var i := 0
	for k in CARPET.size() - 1:
		var a := CARPET[k]
		var b := CARPET[k + 1]
		var n := ceili(a.distance_to(b) / 2.0)
		for j in n:
			var at := a.lerp(b, (j + 0.5) / n)
			var c := put(_in, &"sight_carpet", Vector3(at.x, 2.812 + 0.012 * (i % 3), at.y), atan2(b.x - a.x, b.y - a.y))
			c.scale.z = a.distance_to(b) / n / 2.0 + 0.03
			i += 1
	for j in 4:
		put(_in, &"sight_rope", Vector3(5.95, 2.8, 11.2 + 2.0 * j))
	for x: float in [-0.6, 5.6]:
		put(_in, &"sight_banner", Vector3(x, 6.95, 21.9), PI, 0.8)
	for z: float in [10.6, 12.9, 16.3, 19.7]:
		for x: float in [-0.5, 5.5]:
			put(_in, &"sight_swag", Vector3(x, 6.85, z))
		put(_in, &"sight_swag", Vector3(2.5, 6.85, z))
	for z: float in [9.5, 13.0, 17.0, 20.6]:
		lamp(_in, Vector3(4.2, 5.4, z), Color(1.0, 0.78, 0.42), 6.5, 0.8)
	# The hook with nothing on it was for you.
	put(_in, &"sight_rosette", fs.HOOK + Vector3(-0.16, -0.2, 0), -PI * 0.5, 1.15)
	fs._card(Transform3D(Basis(Vector3.UP, -PI * 0.5), fs.HOOK + Vector3(-0.1, 0.14, 0)), 0.3, str(ranch.call("_player_name")))
	# The balcony: the lever, and both cannons trained on the machine.
	_lever = put(_in, &"sight_lever", LEVER, PI)
	(_lever.get_node(^"Arm") as Node3D).rotation.x = -UP
	block(_in, Vector3(1.7, 1.3, 1.4), LEVER + Vector3(0, 0.65, 0))
	lamp(_in, LEVER + Vector3(0, 2.9, -1.3), Color(1.0, 0.84, 0.5), 4.5, 1.6)
	for x: float in [-2.3, 6.4]:
		var c := put(_in, &"party_cannon", Vector3(x, 2.8, 26.0), 0.0, 0.95)
		(c.get_node(^"Barrel") as Node3D).rotation.x = -0.75
		_cannons.append(c)
	for x: float in [-1.6, 1.4, 4.4]:
		put(_in, &"sight_swag", Vector3(x, 3.86, 27.36))
	for x: float in [-1.2, 4.4]:
		put(_in, &"sight_banner", Vector3(x, 11.4, 33.4), PI, 2.0)
	var gold := SpotLight3D.new()
	gold.light_color = Color(1.0, 0.86, 0.55)
	gold.light_energy = 2.6
	gold.spot_range = 16.0
	gold.spot_angle = 20.0
	gold.transform = Transform3D(Basis.IDENTITY, Vector3(4.5, 9.5, 25.0)).looking_at(Vector3(0, 1.3, 31.5), Vector3.UP)
	_in.add_child(gold)


func left_dressing() -> void:
	if _in != null:
		_in.queue_free()
		_in = null


## She goes ahead of you and stops where there is something to be proud of.
func _tour(m: Npc) -> void:
	var on := func() -> bool: return is_instance_valid(m) and part == TOUR and is_inside_tree()
	await wait(1.0)
	if not on.call():
		return
	say(m, "Nopony sends like you do, dear.", 3.2)
	await wait(2.6)
	if not on.call():
		return
	await walk(m, [w(3.2, 2.8, 8.4), w(4.9, 2.8, 11.0), w(5.1, 2.8, 14.4)], 2.4).finished
	turn(m, w(6.8, 2.8, 14.6), 0.4)
	await _you_near(m, on)
	if not on.call():
		return
	say(m, "They never come back for these.", 3.2)
	await wait(3.0)
	if not on.call():
		return
	await walk(m, [w(5.1, 2.8, 17.6), w(5.2, 2.8, 20.3)], 2.4).finished
	turn(m, w(3.6, 2.8, 19.6), 0.4)
	await _you_near(m, on)
	if not on.call():
		return
	turn(m, w(6.9, 2.8, 21.6), 0.4)
	say(m, "And we saved you a hook!", 3.2)
	await wait(3.0)
	if not on.call():
		return
	MayorIntroScript.wear(m, &"grin")
	say(m, "Now. The good part.", 2.4)
	walk(m, [w(3.0, 2.8, 21.6), w(3.0, 2.8, 23.4), HER_SPOT + fs.works.get("ORIGIN")], 1.9)


func _you_near(m: Npc, on: Callable) -> void:
	while on.call() and player.global_position.distance_to(m.global_position) > 4.2:
		await get_tree().process_frame
	if on.call():
		turn(m, player.global_position, 0.3)


func frame(delta: float, q: Vector3) -> void:
	if part in [TOUR, SHOW, YOURS]:
		# Held at the top of its stroke.
		fs.works.set("_t", float(fs.works.get("BEAT")) * 100.0 - 1.2)
		fs.works.set("_last_beat", 99)
	if fs._busy or Cinematic.is_playing():
		return
	match part:
		TOUR:
			if q.z > 23.9 and q.y > 2.0:
				_welcome()
		YOURS:
			_yours(delta, q)
		AFTER:
			_after(q)


func offer(p: Vector3) -> String:
	if part != YOURS or fs.works == null:
		return ""
	var q := p - (fs.works.get("ORIGIN") as Vector3)
	return "pull" if Vector2(q.x - LEVER.x, q.z - LEVER.z).length() < 2.4 and q.y > 2.0 else ""


func use(what: String) -> void:
	if what == "pull":
		pulled = true
		_pull()


func _stand_on_the_balcony() -> void:
	ranch.call("_place_player", w(YOU.x, YOU.y, YOU.z), PI)
	var m: Npc = fs.mayor
	halt(m)
	m.global_position = w(HER_SPOT.x, HER_SPOT.y, HER_SPOT.z)
	turn(m, w(LEVER.x, 2.8, LEVER.z))


func _welcome() -> void:
	fs._busy = true
	part = SHOW
	BarkScript.hush(fs.mayor)
	_stand_on_the_balcony()
	fs._set_her()
	var her: StageActor = fs.her
	fs.press.begin(YOU + Vector3(0, 1.6, 1.8))
	var m: Npc = fs.mayor
	var c := cin()
	await c.play([
		# All of it, still, and lit up. It has been waiting for you.
		{"from": w(5.6, 6.3, 23.75), "to": w(4.4, 5.8, 24.2), "look": w(0.8, 4.4, 44.0), "time": 4.4, "fov": 64.0,
			"call": func() -> void:
				snd("sight/fanfare.wav", Vector3.INF, -3.0)
				turn(m, w(2.0, 2.8, 40.0))
				later(1.5, func() -> void: _line("Isn't she a beauty?", 1.6))},
		fs.press.slide("works_you", "It's you! Watch this!"),
		# (From over the swag and the rail: lower down, they filled the whole picture.)
		{"from": w(1.2, 4.6, 33.2), "look": w(1.9, 3.9, 26.0), "time": 2.4, "fov": 48.0, "ease": "hold",
			"call": func() -> void:
				her.face(w(YOU.x, 0, YOU.z))
				her.express(&"happy", 0.2)
				MayorIntroScript.wear(m, &"grin")
				later(0.4, func() -> void: her.clip(&"hop"))},
		{"from": w(0.05, 4.5, 29.6), "to": w(0.25, 4.45, 29.2), "look": w(2.55, 4.15, 25.2), "time": 3.6, "fov": 42.0,
			"call": func() -> void:
				turn(m, w(YOU.x, 2.8, YOU.z))
				her.clip(&"idle")
				later(0.7, func() -> void: _line("Would you do the honors?", 1.8))},
	], {"freeze": [player], "host": ranch})
	if her != null and is_instance_valid(her):
		her.stop()
		her.visible = true
		her.global_position = w(0, 1.32, 30.6)
		her.clip(&"idle")
		her.express(&"happy")
		her.face(w(YOU.x, 0, YOU.z))
	turn(m, w(YOU.x, 2.8, YOU.z))
	part = YOURS
	_t = 0.0
	_hop = 1.0
	fs._busy = false


## A line of the Mayor's over a scene.
func _line(text: String, secs: float) -> void:
	if not cin().playing:
		return
	cin().line(text, &"mayor")
	BarkScript.narrate(cin(), &"mayor", text)
	fs.mayor.set_talking(true, 0.55)
	later(secs, func() -> void:
		if is_instance_valid(fs.mayor):
			fs.mayor.set_talking(false))


## Everypony is looking at you.
func _yours(delta: float, q: Vector3) -> void:
	_t += delta
	_hop -= delta
	var her: StageActor = fs.her
	if _hop <= 0.0 and her != null:
		_hop = 4.2
		her.clip(&"hop")
		later(1.6, func() -> void:
			if is_instance_valid(her):
				her.clip(&"idle"))
	if not _nudged and _t > NUDGE:
		_nudged = true
		say(fs.mayor, "Don't be shy, dear.", 2.6)
	# Turn your back on it and it happens all the same.
	if _t > WAITS or q.z > 28.2 or q.z < 23.0:
		_pull()


func _pull() -> void:
	fs._busy = true
	part = PULLED
	if fs._story() != null:
		fs._story().call("set_var", "fs_lever", pulled)
	_stand_on_the_balcony()
	var m: Npc = fs.mayor
	if not pulled:
		ranch.call("_place_player", w(HER_SPOT.x, 2.85, HER_SPOT.z), PI)
		m.global_position = w(YOU.x, 2.8, YOU.z)
		turn(m, w(LEVER.x, 2.8, LEVER.z))
	var arm := _lever.get_node(^"Arm") as Node3D
	var her: StageActor = fs.her
	var face := func() -> Vector3: return player.global_position + Vector3(0, 1.5, 0.45)
	var c := cin()
	await c.play([
		{"from": w(-1.0, 4.3, 23.9), "to": w(-0.8, 4.2, 24.0), "look": w(1.55, 4.15, 25.6), "time": 2.7, "fov": 52.0,
			"call": func() -> void:
				if not pulled:
					_line("Shy! I'll get it.", 1.2)
				later(0.35 if pulled else 0.9, func() -> void:
					snd("sight/lever.wav", Vector3.INF, 0.0)
					if pulled:
						player.call("play_once", &"rear")
					else:
						clip(m, &"rear")
					var tw := arm.create_tween()
					tw.tween_property(arm, "rotation:x", -UP - 0.08, 0.2)
					tw.tween_property(arm, "rotation:x", -DOWN, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
					# (With it, a step back: it comes down where her head was.)
					var who: Node3D = player if pulled else m
					arm.create_tween().tween_property(who, "global_position", who.global_position - Vector3(0, 0, 0.8), 0.6).set_delay(0.15)
					tw.tween_callback(func() -> void: c.kick(0.08)))},
		_with(fs.press.belt(), func() -> void: part = PULLED),
		fs.press.drip(),
		fs.press.slam(_hooray),
		# The paper is still coming down.
		{"time": 3.4, "fov": 36.0, "dof": "look",
			"setup": func() -> Dictionary:
				var f: Vector3 = face.call()
				var off := Vector3(-2.0, 0.05, 1.9) if pulled else Vector3(1.0, 0.05, 2.4)
				return {"from": f + off, "to": f + off * 0.86, "look": f},
			"call": func() -> void:
				fs.press.glow()
				confetti(fs.works, (face.call() as Vector3) - fs.works.get("ORIGIN") + Vector3(0, 2.4, 0.4), Vector3.DOWN, 90, 1.0, true)},
		# Hooves, one pony's.
		{"time": 3.2, "fov": 34.0, "dof": "look",
			"setup": func() -> Dictionary:
				turn(m, player.global_position)
				var h := m.global_position + Vector3(0, 1.62, 0)
				var d := ((player.global_position - m.global_position) * Vector3(1, 0, 1)).normalized()
				# (Her head is out in front of her: without this it was half a face at the picture's edge.)
				h += d * 0.42
				return {"from": h + d * 1.7 + Vector3(0, 0, 2.4), "to": h + d * 1.5 + Vector3(0, 0, 2.1), "look": h},
			"call": func() -> void:
				MayorIntroScript.wear(m, &"laugh")
				later(0.9, func() -> void:
					MayorIntroScript.wear(m, &"grin")
					_line("Beautiful. First try!" if pulled else "See? Nothing to it.", 1.6))},
		fs.press.run_on(),
		fs.press.out(),
	], {"freeze": [player], "host": ranch})
	arm.rotation.x = -DOWN
	her = null
	fs.press.end()
	_music(false)
	fs._fill_jar()
	put(fs._jar, &"sight_rosette", Vector3(-0.2, 0.34, 0.26), 0.0, 0.62)
	# She has gone on ahead, to see it on its shelf.
	halt(m)
	m.global_position = w(10.6, 0, 79.9)
	turn(m, w(9.0, 0, 70.0))
	MayorIntroScript.wear(m, &"happy")
	fs.step = fs.SEEN
	part = AFTER
	_t = 0.0
	_last = false
	fs._busy = false


func _with(shot: Dictionary, also: Callable) -> Dictionary:
	var first: Callable = shot["call"]
	shot["call"] = func() -> void:
		also.call()
		first.call()
	return shot


## Both cannons go off by themselves, on the stroke, and the band does not play the next note.
func _hooray() -> void:
	if _band != null:
		SceneSound.stop(_band, 0.0)
		_band = null
	for c in _cannons:
		confetti(fs.works, c.position + Vector3(0, 1.6, 0.8), Vector3(-signf(c.position.x - 2.0) * 0.35, 0.8, 1.0), 220, 13.0)
		snd("pinkie/party_pop.wav", c.global_position, 0.0)


func _after(q: Vector3) -> void:
	var m: Npc = fs.mayor
	if fs.step == fs.SEEN and q.z > 69.0 and q.y < 3.0:
		fs.step = fs.JAR
		_t = 0.0
		if m != null:
			turn(m, player.global_position, 0.4)
			say(m, "Doesn't she look happy?", 3.0)
	if fs.step != fs.JAR or m == null or not is_instance_valid(m):
		return
	_t += get_process_delta_time()
	if not _last and (fs._jar == null or _t > 9.0):
		_last = true
		say(m, "Everypony keeps their first." if fs._jar == null else "Tea, dear?", 2.8)
		var tw := walk(m, [w(9.0, 0, 82.2), w(5.6, 0, 83.0), w(5.6, 0, 85.4), w(8.0, 1.2, 85.4)], 1.9)
		tw.tween_callback(gone.bind(m))


func tea(words: Array) -> Array:
	words[0] = "You were born for this." if pulled else "You'll get the hang of it."
	return words
