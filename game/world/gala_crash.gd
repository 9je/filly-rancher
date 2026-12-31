extends Node3D
## THE GALA COMES DOWN (world/gala_story.gd, the third evening back). There are new columns, and a statue. The prince
## bows to the room once too often, backwards. You have the statue on your back; then he helps.
##
## Three parts, and none of them can end you: HOLD (left and right, what is on your back wants off), COLUMNS (they go one
## after another; a shadow says where, and three guests are too grand to move till they are pushed), RUN (the
## garden's doors burst, and all that lives out there comes through the palace, and out of the front. Fall and it carries you).
##
## Nods to The Best Night Ever (S1E26; docs/SHOW_MOMENTS.md 4 has what its pictures show): the statue on a pony's back,
## the ring of columns, Fluttershy in the doors, everypony tired on a step. The story is ours: whose fault it was, who
## you push clear, and the guest who goes on dancing when there is nopony there. Flag gala_crash.

const GameProps := preload("res://world/game_props.gd")
const Bark := preload("res://ui/bark.gd")
const Folk := preload("res://world/gala_folk.gd")
const Crowd := preload("res://world/gala_crowd.gd")
const Sitting := preload("res://world/gala_sitting.gd")
const Critters := preload("res://encounters/critters.gd")
const DUST := Color("e4dcee")

const STATUE := Vector2(0.0, -36.2)
const HOLD_AT := Vector2(0.0, -33.6)
const COL_X := 11.4
const COL_Z: Array[float] = [-33.4, -27.0, -19.6, -12.0]
## When it is off balance by this much, it is off.
const OFF := 0.60
const HOLD_LONG := 13.0
## From the side she is a shape: the neck, the mane, a wing.
const SIDEWAYS := PI * 0.62
## When, which way: the floor shakes for it first.
const SHOVES := [[1.6, 1.0], [3.7, -1.0], [5.6, -1.0], [7.3, 1.0], [8.9, -1.0], [10.2, 1.0], [11.5, 1.0]]
const WARN := 0.7
## In the order they go: side, row. And the guest that stands under it (its number), or -1.
const FALLS := [[-1, 0, -1], [1, 0, -1], [-1, 1, 6], [1, 1, -1], [1, 2, 8], [-1, 2, -1], [1, 3, 10], [-1, 3, -1]]
const LEAN := 1.9
const LONG := 11.8
const WIDE := 1.25
const DOWN := 1.0
const PAY := 60
## What comes off the ceiling ahead of you in the run: x, z.
const CHUNKS := [[0.6, -17.0], [-1.4, -9.0], [1.9, 2.0], [-1.6, 7.0], [0.8, 12.0], [-0.6, 18.0], [1.4, 32.0]]
const RUN_FROM := -29.0
const RUN_TO := 37.0
const WAVE := 4.7
const HERD := 34

signal over
var story: Node3D
var player: CharacterBody3D
var place: Node3D
## "", hold, fall, run
var part := ""
var t := 0.0
var lean := 0.0
var speed := 0.0
var falls := 0
var saved := 0
var hits := 0
var _set: Node3D
var _cols: Array[Node3D] = []
var _statue: Node3D
var _drum: Node3D
var _shades: Array[Node3D] = []
var _done: Array[int] = []
var _warned: Array[int] = []
var _wait := 0.0
var _stun := 0.0
var _herd: Array[Dictionary] = []
var _wave := 0.0
var _open: Array[StaticBody3D] = []
var _sides: Array[StaticBody3D] = []
var _shy: StageActor
var _shake := 0.0


func setup(story_: Node3D, player_: CharacterBody3D) -> void:
	name = "GalaCrash"
	story = story_
	player = player_
	place = story.get("place")


## Columns from side `s`, row `r`: where its shadow lies.
static func strip(s: int, r: int) -> Rect2:
	var x0 := float(s) * COL_X
	var x1 := x0 - float(s) * LONG
	return Rect2(minf(x0, x1), COL_Z[r] - WIDE, LONG, WIDE * 2.0)


## Seconds after the first at which the `i`th lands: quicker and quicker.
static func lands(i: int) -> float:
	var s := LEAN + 0.5
	for k in i:
		s += lerpf(2.5, 1.5, float(k) / (FALLS.size() - 1))
	return s


## The room as it is that evening, from the first dance on.
func stand() -> void:
	if _set != null:
		return
	_set = Node3D.new()
	add_child(_set)
	_cols.clear()
	for f: Array in FALLS:
		var c := GameProps.make(&"ga_column")
		_set.add_child(c)
		c.global_position = place.call("at", float(f[0]) * COL_X, COL_Z[f[1]])
		_cols.append(c)
	var d := GameProps.make(&"ga_drum")
	_set.add_child(d)
	d.global_position = place.call("at", STATUE.x, STATUE.y)
	_drum = d
	_statue = Node3D.new()
	_set.add_child(_statue)
	var body := Folk.make("celestia", _statue)
	body.scale *= 1.2
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("eadfc4")
	var stone := ToonStyler.to_toon(m, ToonStyler.PRESETS[&"prop"])
	for mi: MeshInstance3D in _statue.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = stone
	var an := body.get_node_or_null(^"AnimationPlayer") as AnimationPlayer
	if an != null and an.has_animation(&"idle"):
		an.play(&"idle")
		an.seek(0.4, true)
		an.pause()
	_statue.global_position = place.call("at", STATUE.x, STATUE.y, 1.1)
	_statue.rotation.y = SIDEWAYS
	for g: GeometryInstance3D in _set.find_children("*", "GeometryInstance3D", true, false):
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func clear() -> void:
	part = ""
	if has_meta(&"tops"):
		remove_meta(&"tops")
	if _set != null:
		_set.queue_free()
	_set = null
	_cols.clear()
	_shades.clear()
	_statue = null
	for h in _herd:
		(h.node as Node3D).queue_free()
	_herd.clear()
	for b in _open:
		if is_instance_valid(b):
			b.collision_layer = preload("res://world/collision_layers.gd").PROPS
	_open.clear()
	for b in _sides:
		if is_instance_valid(b):
			b.queue_free()
	_sides.clear()
	if _shy != null:
		_shy.queue_free()
	_shy = null
	for id: String in ["hall_ball", "ball_front", "hall_front", "front", "ball_garden"]:
		place.call("open_door", id, 0.0)


# --- the evening -------------------------------------------------------------------------------------

func play() -> void:
	stand()
	if _shy_may():
		StageActor.at_hand(&"fluttershy")
	await _he_bows()
	await _hold()
	await _he_helps()
	await _columns()
	await _then_the_doors()
	await _run()
	await _step()
	clear()
	story.call("set_flag", "gala_crash")
	if saved > 0:
		((story.get("ranch") as Node).get("_economy") as Object).call("grant", PAY * saved)
		story.call("hint", "+%d bits, from ponies you pushed" % (PAY * saved))


func _snd(path: String, at_: Vector3, db := 0.0, reach := 16.0, pitch := 1.0) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = load("res://assets/audio/scenes/%s" % path)
	p.volume_db = db
	p.unit_size = reach
	p.max_distance = reach * 8.0
	p.pitch_scale = pitch
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	add_child(p)
	p.global_position = at_
	p.finished.connect(p.queue_free)
	p.play()


func _at(x: float, z: float, up := 0.0) -> Vector3:
	return place.call("at", x, z, up)


func _guests() -> void:
	var crowd: Node3D = story.get("crowd")
	crowd.call("clear")
	for r: Array in [[0, -6.4, -30.2], [1, 6.2, -30.4], [2, -7.6, -27.0], [3, 7.8, -26.8], [4, -13.0, -30.4], [5, 13.0, -30.0], [7, 12.6, -23.4]]:
		crowd.call("stand", r[0], r[1], r[2], HOLD_AT)
	for f: Array in FALLS:
		if int(f[2]) >= 0:
			crowd.call("stand", f[2], float(f[0]) * 5.6, COL_Z[f[1]], HOLD_AT)
	story.call("_put", story.get("her"), -12.6, -24.1, HOLD_AT.x, HOLD_AT.y, &"sit")
	story.call("_put", story.get("guide"), 4.6, -30.8, HOLD_AT.x, HOLD_AT.y)


func _he_bows() -> void:
	var prince := story.get("prince") as StageActor
	var lay := func() -> void:
		stand()
		_guests()
		story.call("_put", prince, 0.4, -33.2, 0.0, -24.0)
		story.call("_you", -2.6, -31.8, 0.4, -33.2)
	await story.call("film", [
		{"time": 4.4, "setup": func() -> Dictionary:
			lay.call()
			return {"from": _at(4.2, -26.4, 1.5), "to": _at(3.0, -27.2, 1.6), "look": _at(0.2, -34.6, 2.0), "fov": 52.0}, "call": func() -> void:
				prince.express(&"smug", 0.0)
				story.call("snd", "claps", _at(0.0, -28.0), 1.0, 20.0)
				story.call("say", prince, "bow", "Yes. Thank you. Yes. And to the back."),
		},
		{"time": 2.6, "fov": 40.0, "setup": func() -> Dictionary:
			var tw := prince.create_tween()
			tw.tween_property(prince, "global_position", _at(0.3, -34.5), 1.5)
			tw.tween_callback(func() -> void:
				prince.clip(&"idle")
				_snd("improve/stamp_1.wav", _statue.global_position, 0.0)
				prince.express(&"oh", 0.05))
			tw.tween_property(_statue, "rotation:x", -0.20, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			prince.clip(&"walk")
			return {"from": _at(-6.2, -33.2, 1.3), "to": _at(-5.6, -33.2, 1.5), "look": _at(0.0, -35.4, 2.1)}},
		{"time": 1.5, "fov": 40.0, "ease": "hold", "setup": func() -> Dictionary:
			story.call("_wear_face", &"oh")
			story.call("_you", -1.5, -33.2, 0.0, -36.0)
			var tw := _statue.create_tween()
			tw.tween_property(_statue, "rotation:x", -0.62, 1.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			_snd("improve/crack_2.wav", _statue.global_position, 0.0, 16.0, 0.6)
			return {"from": _at(3.9, -32.2, 0.9), "look": _at(-0.3, -35.0, 2.0)}},
	], true)
	if prince.global_position.distance_to(_at(3.0, -35.0)) > 0.1:
		story.call("_put", prince, 2.7, -34.4, HOLD_AT.x, HOLD_AT.y)
		prince.express(&"oh", 0.0)


# --- on your back ------------------------------------------------------------------------------------

func _hold() -> void:
	story.call("_put", story.get("guide"), -3.5, -32.8, HOLD_AT.x, HOLD_AT.y)
	story.call("_you", HOLD_AT.x, HOLD_AT.y, HOLD_AT.x, HOLD_AT.y + 8.0)
	story.call("_hold_you", true)
	story.call("your_clip", &"idle")
	story.call("_lens", _at(0.8, HOLD_AT.y + 6.8, 1.5), _at(0.0, HOLD_AT.y, 2.0), 50.0)
	_snd("improve/stamp_2.wav", _at(HOLD_AT.x, HOLD_AT.y), 2.0)
	_puff(_at(HOLD_AT.x, HOLD_AT.y), 5, 0.3)
	story.call("hint", "Left and right: hold it up")
	Bark.pop(story.get("guide"), "You've got it! DON'T move. No, DO move!", 3.0)
	falls = 0
	_start_hold(0.0)
	part = "hold"
	story.set("mode", "crash")
	story.set("_busy", false)
	await over
	part = ""
	story.set("_busy", true)


func _start_hold(from: float) -> void:
	t = from
	lean = 0.0
	speed = 0.0
	_wait = 0.9
	_done.clear()
	_warned.clear()
	for i in SHOVES.size():
		if float(SHOVES[i][0]) < from + 0.5:
			_done.append(i)
			_warned.append(i)
	_show_statue()


func _show_statue() -> void:
	if _statue == null:
		return
	# (Seen from in front, right is right.)
	_statue.global_transform = Transform3D(Basis(Vector3(0, 0, 1), -lean) * Basis(Vector3.UP, SIDEWAYS), _at(HOLD_AT.x, HOLD_AT.y, 1.12))
	var v := player.get_node(^"Visuals") as Node3D
	v.rotation.z = lean * 0.22


func _holding(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		_show_statue()
		return
	t += delta
	for i in SHOVES.size():
		var g: Array = SHOVES[i]
		if not i in _warned and t > float(g[0]) - WARN:
			_warned.append(i)
			_snd("improve/crack_%d.wav" % (1 + i % 4), _statue.global_position, -4.0, 14.0, 0.7)
			var who: Node3D = [story.get("prince"), story.get("guide"), (story.get("crowd").get("who") as Array)[2]][i % 3]
			if i % 2 == 0:
				Bark.pop(who, ["Mind the wing. It's OLD.", "Left! My left!", "Is it part of the dance?", "I'd help, but these are new."][i / 2 % 4], 1.7)
		if not i in _done and t > float(g[0]):
			_done.append(i)
			# Kinder every time it has been down.
			speed += float(g[1]) * 0.62 * pow(0.75, falls)
	var push := Input.get_action_strength(&"move_right") - Input.get_action_strength(&"move_left")
	var s := Sitting.step(lean, speed, push, delta)
	lean = s.x
	speed = s.y
	_show_statue()
	if absf(lean) > OFF:
		falls += 1
		_snd("improve/stamp_3.wav", player.global_position, 2.0)
		_puff(_at(HOLD_AT.x + signf(lean) * 1.0, HOLD_AT.y), 6, 0.3)
		story.call("_wear_face", &"oh")
		Bark.pop(story.get("guide"), ["Up! Up! Nopony saw!", "Again! With your KNEES!", "Third time's lovely!"][mini(falls - 1, 2)], 1.8)
		_start_hold(minf(floorf(t / 4.4) * 4.4, HOLD_LONG - 3.0))
		_wait = 1.3
	elif t >= HOLD_LONG:
		over.emit()


## He would like it noticed that he helped.
func _he_helps() -> void:
	var prince := story.get("prince") as StageActor
	lean = 0.0
	_show_statue()
	(player.get_node(^"Visuals") as Node3D).rotation.z = 0.0
	var first := _cols[0]
	await story.call("film", [
		{"time": 2.8, "fov": 42.0, "setup": func() -> Dictionary:
			story.call("_put", prince, 2.0, HOLD_AT.y + 0.4, 0.0, HOLD_AT.y)
			prince.express(&"smug", 0.0)
			return {"from": _at(2.6, HOLD_AT.y + 5.4, 1.5), "to": _at(2.3, HOLD_AT.y + 5.0, 1.5), "look": _at(0.6, HOLD_AT.y, 1.6)}, "call": func() -> void:
				story.call("say", prince, "allow", "There. Allow me.")},
		{"time": 2.5, "fov": 54.0, "ease": "hold", "setup": func() -> Dictionary:
			prince.glide([_at(1.0, HOLD_AT.y + 0.1)], 0.25)
			var from := _statue.global_transform
			var tw := _statue.create_tween()
			tw.tween_interval(0.25)
			tw.tween_callback(func() -> void: _snd("improve/stamp_1.wav", _at(0.0, HOLD_AT.y), 2.0))
			tw.tween_method(func(k: float) -> void:
				var p := from.origin.lerp(_at(-COL_X + 1.1, COL_Z[0], 0.6), k) + Vector3(0, 1.7 * sin(PI * k), 0)
				_statue.global_transform = Transform3D(Basis(Vector3(0, 0, 1), k * 1.9) * from.basis, p), 0.0, 1.0, 0.9)
			tw.tween_callback(func() -> void:
				_snd("improve/crash.wav", first.global_position, 4.0, 22.0)
				_puff(first.global_position, 9, 0.5)
				_statue.visible = false
				_rubble(first.global_position + Vector3(0.6, 0, 0)))
			tw.tween_property(first, "rotation:z", -0.10, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			return {"from": _at(3.8, HOLD_AT.y + 6.4, 2.0), "look": _at(-5.6, HOLD_AT.y, 2.6)}},
		story.call("face_shot", prince, 0.4, 2.0, 2.6, func() -> void:
			story.call("_you", -4.4, -30.0, -COL_X, COL_Z[0])
			prince.express(&"oh", 0.0)
			_snd("improve/crack_1.wav", first.global_position, 2.0, 22.0, 0.5)
			story.call("say", prince, "wasthat", "Was that holding anything up?")),
	], true)
	_statue.visible = false


# --- one after another -------------------------------------------------------------------------------

func _columns() -> void:
	var crowd: Node3D = story.get("crowd")
	(story.get("prince") as Node3D).visible = false
	_guests()
	for i in [0, 1, 2, 3]:
		((crowd.get("who") as Array)[i] as Node3D).visible = false
	story.call("_put", story.get("guide"), 0.0, -7.4, 0.0, -20.0)
	story.call("_hold_you", false)
	story.call("_you", 2.6, -38.0, 0.0, -14.0)
	story.call("_no_lens")
	story.call("quiet", true)
	(story.get("_music") as AudioStreamPlayer).stop()
	for f: Array in FALLS:
		var sh := _shade(strip(f[0], f[1]))
		_shades.append(sh)
		# Where somepony stands you see it from the first moment.
		(sh.get_child(1) as Node3D).scale.z = 0.02
		sh.visible = int(f[2]) >= 0
	saved = 0
	hits = 0
	_stun = 0.0
	_done.clear()
	_warned.clear()
	t = 0.0
	part = "fall"
	story.call("hint", "Push them clear!")
	story.set("_busy", false)
	await over
	part = ""
	story.set("_busy", true)
	_free()


## Dark on the floor, and it fills as it comes.
func _shade(r: Rect2) -> Node3D:
	var n := Node3D.new()
	_set.add_child(n)
	n.global_position = _at(r.get_center().x, r.get_center().y, 0.03)
	for k in 2:
		var mi := MeshInstance3D.new()
		var q := PlaneMesh.new()
		q.size = r.size
		mi.mesh = q
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(0.20, 0.06, 0.34, 0.42) if k == 0 else Color(0.42, 0.05, 0.36, 0.50)
		m.render_priority = k
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(mi)
		mi.position.y = 0.01 * k
	n.visible = false
	return n


func _falling(delta: float) -> void:
	t += delta
	_dizzy(delta)
	var me: Vector2 = place.call("here")
	var crowd: Node3D = story.get("crowd")
	for i in FALLS.size():
		var f: Array = FALLS[i]
		var to := lands(i)
		var k := (t - (to - LEAN)) / LEAN
		if k < 0.0 or i in _done:
			continue
		if not i in _warned:
			_warned.append(i)
			_snd("improve/crack_%d.wav" % (1 + i % 4), _cols[i].global_position, 3.0, 24.0, 0.6)
			_shades[i].visible = true
		(_shades[i].get_child(1) as Node3D).scale.z = clampf(k, 0.02, 1.0)
		# Slow to go, and then not.
		_cols[i].rotation.z = float(f[0]) * (0.10 + (PI * 0.5 - 0.10) * pow(clampf(k, 0.0, 1.0), 3.0))
		if int(f[2]) >= 0 and not (-1 - i) in _done:
			var g: Node3D = (crowd.get("who") as Array)[f[2]]
			if player.global_position.distance_to(g.global_position) < 1.9 and _stun <= 0.0:
				_done.append(-1 - i)
				saved += 1
				_push(int(f[2]), float(f[1]))
		if k >= 1.0:
			_done.append(i)
			_land(i, me)
	if _done.has(FALLS.size() - 1) and t > lands(FALLS.size() - 1) + 1.2:
		over.emit()


func _push(i: int, _row: float) -> void:
	var crowd: Node3D = story.get("crowd")
	var g: Node3D = (crowd.get("who") as Array)[i]
	story.call("snd", "pop", g.global_position, 0.0, 12.0)
	Bark.pop(g, ["How DARE you. Oh.", "My GLASS! Oh. My life.", "Was I in the way?"][saved % 3], 2.0)
	# To the wall, not in front of you.
	var to := g.global_position + Vector3(signf(place.call("here").x) * 3.0, 0, 2.6)
	g.rotation.y = atan2(-(to.x - g.global_position.x), -(to.z - g.global_position.z))
	(crowd.get("rest") as Array)[i] = g.rotation.y
	Crowd.clip(g, &"gallop" if Crowd.anim(g) != null and Crowd.anim(g).has_animation(&"gallop") else &"trot", 0.05)
	var tw := g.create_tween()
	tw.tween_property(g, "global_position", to, 0.6)
	tw.tween_callback(func() -> void: Crowd.clip(g, &"idle"))


func _land(i: int, me: Vector2) -> void:
	var f: Array = FALLS[i]
	var s := float(f[0])
	var z := COL_Z[f[1]]
	_shades[i].visible = false
	_cols[i].visible = false
	_shake = 0.5
	_snd("improve/crash.wav", _at(s * 6.0, z), 5.0, 24.0, 0.85 + 0.05 * (i % 4))
	for k in 4:
		_puff(_at(s * (10.6 - 3.0 * k), z), 4, 0.30, i * 4 + k)
	# What is left: a stump of it by the wall, and chips where you walk.
	for k in 2:
		var g := GameProps.make(&"ga_colseg")
		_set.add_child(g)
		g.global_position = _at(s * (11.6 - 2.5 * k), z + 0.35 * (k * 2 - 1))
		g.rotation.y = 0.35 * (k * 2 - 1) + 0.2 * i
	for k in 3:
		_rubble(_at(s * (6.6 - 2.8 * k), z), 0.9 * (i + k))
	if int(f[2]) >= 0 and not (-1 - i) in _done:
		# Not a scratch. It is a different color, is all.
		var crowd: Node3D = story.get("crowd")
		var g: Node3D = (crowd.get("who") as Array)[f[2]]
		Folk.gone(g.get_child(0), Folk.GUESTS[f[2]][0])
		Crowd.clip(g, &"sit", 0.05)
		get_tree().create_timer(1.0, false).timeout.connect(func() -> void:
			if is_instance_valid(g) and g.visible:
				Bark.pop(g, ["I'm fine. Is it on me?", "Lovely. Just lovely.", "Who turned the color off?"][i % 3], 2.6))
	if strip(f[0], f[1]).has_point(me):
		_hit()


func _hit() -> void:
	hits += 1
	_stun = DOWN
	player.set_physics_process(false)
	player.velocity = Vector3.ZERO
	story.call("_wear_face", &"dazed")
	story.call("your_clip", &"lie")
	_puff(player.global_position, 6, 0.35, hits)
	_snd("rainboom/bonk.wav", player.global_position, 0.0)


func _dizzy(delta: float) -> void:
	if _stun <= 0.0:
		return
	_stun -= delta
	if _stun <= 0.0:
		_free()


func _free() -> void:
	_stun = 0.0
	player.set_physics_process(true)


func _puff(at_: Vector3, n: int, size: float, seed_ := 1) -> void:
	Critters.smoke(self, at_ + Vector3(0, 0.15, 0), n, minf(size, 0.42), DUST, Vector3.UP * 0.35, 0.9, seed_ + 1)


func _rubble(at_: Vector3, yaw := 0.0) -> void:
	var n := GameProps.make(&"ga_rubble")
	_set.add_child(n)
	n.global_position = at_
	n.rotation.y = yaw


# --- it was quiet -------------------------------------------------------------------------------------

func _shy_may() -> bool:
	if story.call("gray"):
		return false
	var ids: Array = (story.get("ranch") as Node).call("_delivered_named_ids")
	return not (&"fluttershy" in ids or "fluttershy" in ids)


func _then_the_doors() -> void:
	var guide := story.get("guide") as StageActor
	var celestia := story.get("celestia") as StageActor
	var her := story.get("her") as StageActor
	var crowd: Node3D = story.get("crowd")
	# Whose they are, if she is still here to have them.
	if _shy_may():
		_shy = StageActor.spawn(self, &"fluttershy", _at(0.0, -40.0))
		_shy.only_one()
		_shy.visible = false
	var back := _at(0.0, -40.4)
	await story.call("film", [
		{"time": 4.2, "fov": 60.0, "setup": func() -> Dictionary:
			story.call("_you", 0.0, -22.0, 0.0, -6.0)
			return {"from": _at(8.0, -35.0, 8.4), "to": _at(6.0, -34.0, 7.2), "look": _at(-0.6, -20.0, 0.4)}},
		story.call("face_shot", her, 0.6, 2.2, 3.0, func() -> void:
			her.express(&"deadpan", 0.0)
			story.call("say", her, "statue", "I liked the statue.")),
		{"time": 4.4, "fov": 44.0, "setup": func() -> Dictionary:
			for id: String in ["ball_front", "hall_ball"]:
				place.call("open_door", id, 1.0)
			(place.call("group", &"hall_in") as Node3D).visible = true
			(place.call("group", &"hall") as Node3D).visible = true
			story.call("_put", celestia, 0.0, -5.6, 0.0, -20.0)
			story.call("_put", guide, 2.6, -8.4, 0.0, -5.6)
			return {"from": _at(-2.6, -13.4, 1.4), "to": _at(-2.2, -12.6, 1.5), "look": _at(0.2, -5.6, 2.2)}, "call": func() -> void:
				celestia.express(&"deadpan", 0.0)
				story.call("say", celestia, "roof", "Well. We still have a roof.")
				story.call("after", 2.6, func() -> void:
					var c := _chunk(Vector2(-1.5, -8.8))
					_drop(c, _at(-1.5, -8.8), 0.5))},
		# The other doors.
		{"time": 1.6, "fov": 50.0, "ease": "hold", "setup": func() -> Dictionary:
			var tw := Cinematic.cue(self)
			tw.tween_interval(0.5)
			tw.tween_callback(func() -> void:
				_snd("improve/crash.wav", back, 4.0, 24.0, 1.2)
				_shake = 0.4
				_puff(back, 9, 0.6, 9)
				_drum_goes()
				if _shy != null:
					_shy.visible = true
					_shy.face(_at(0.0, -20.0)))
			tw.tween_method(func(k: float) -> void: place.call("open_door", "ball_garden", -k), 0.0, 1.0, 0.16)
			return {"from": _at(0.0, -31.0, 1.2), "look": _at(0.0, -41.0, 1.9)}},
		_her_line(),
		{"time": 2.2, "fov": 56.0, "ease": "hold", "setup": func() -> Dictionary:
			_loose(-41.0)
			for h in _herd:
				(h.node as Node3D).global_position = _at(h.x, -39.0 - float(h.back) * 0.5)
				var tw := (h.node as Node3D).create_tween()
				tw.tween_property(h.node, "global_position", _at(float(h.x) * 1.6, -26.0 - float(h.back) * 0.5), 2.4)
			_snd("rainboom/falling.wav", back, -4.0)
			return {"from": _at(1.0, -28.0, 0.7), "look": _at(0.0, -40.0, 1.3)}},
		story.call("face_shot", guide, 0.5, 2.0, 1.7, func() -> void:
			guide.face(_at(0.0, -30.0))
			guide.express(&"oh", 0.0)
			story.call("say", guide, "out", "Out. Out out OUT!")),
	], true)
	for g: Node3D in crowd.get("who"):
		g.visible = false
	for a: Node3D in [celestia, her, guide]:
		a.visible = false


## It is in the way of the doors, so it is not for long.
func _drum_goes() -> void:
	if _drum == null:
		return
	var from := _drum.global_transform
	var tw := _drum.create_tween()
	tw.tween_method(func(k: float) -> void:
		_drum.global_transform = Transform3D(Basis(Vector3(0, 0, 1), -k * 7.6) * from.basis, from.origin.lerp(_at(12.4, -34.6, 0.9), k) + Vector3(0, 1.4 * sin(PI * minf(k * 2.0, 1.0)), 0)), 0.0, 1.0, 0.9)


func _her_line() -> Dictionary:
	if _shy == null:
		# Nopony has the garden now.
		return {"time": 2.4, "fov": 38.0, "ease": "hold", "setup": func() -> Dictionary:
			var b := Critters.bunny()
			_set.add_child(b)
			b.global_position = _at(0.0, -39.0)
			b.rotation.y = PI
			b.create_tween().tween_callback(b.queue_free).set_delay(2.3)
			return {"from": _at(0.3, -36.4, 0.5), "look": _at(0.0, -39.0, 0.4)}, "call": func() -> void:
				story.call("say", story.get("guide"), "whose", "Who's minding the garden?")}
	return story.call("face_shot", _shy, 0.15, 1.5, 3.2, func() -> void:
		_shy.express(&"grin", 0.0)
		story.call("say", _shy, "love", "You're going to LOVE me!")
		for i in 5:
			story.call("after", 0.5 + 0.5 * i, func() -> void: _shy.express(&"grin" if i % 2 else &"oh", 0.03)))


# --- out ----------------------------------------------------------------------------------------------

func _loose(z: float) -> void:
	if not _herd.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 26
	var coats := [Color("e8c06a"), Color("7fb7e6"), Color("e88a8a"), Color("9ad08a")]
	for i in HERD:
		var bird := i % 4 == 3
		var hen := i % 5 == 1 and not bird
		var n: Node3D = Critters.bird(coats[i % 4]) if bird else Critters.chicken() if hen else Critters.bunny()
		add_child(n)
		for g: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false):
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.rotation.y = PI
		n.scale = Vector3.ONE * (1.9 if bird else 1.35)
		var h := {"node": n, "bird": bird, "x": rng.randf_range(-1.0, 1.0) * 3.0, "back": 9.0 * i / HERD, "first": bird or i % 3 == 0, "ph": rng.randf() * TAU, "hop": rng.randf_range(2.2, 3.4)}
		_herd.append(h)
		if bird:
			Critters.flap(n, 0.9, 7.0, 90.0)
		n.global_position = _at(h.x, z - float(h.back))


func _chunk(p: Vector2) -> Node3D:
	var c := GameProps.make(&"ga_chunk")
	_set.add_child(c)
	c.global_position = _at(p.x, p.y, 11.6)
	c.visible = false
	return c


func _drop(c: Node3D, to: Vector3, secs: float) -> void:
	c.visible = true
	var tw := c.create_tween()
	tw.tween_property(c, "global_position", to, secs).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(c, "rotation:y", 1.4, secs)
	tw.tween_callback(func() -> void:
		_shake = 0.3
		_snd("improve/stamp_%d.wav" % (1 + randi() % 3), to, 3.0, 18.0)
		_puff(to, 5, 0.4, 3))


## Doors that are only pictures of doors, out of the way while you go through them.
func _gates() -> void:
	for b in (place.get("_root") as Node).get_children():
		if b is StaticBody3D and b.collision_layer != 0 and b.get_child_count() == 1:
			var bs := (b.get_child(0) as CollisionShape3D).shape as BoxShape3D
			if bs != null and bs.size.x > 15.0 and bs.size.z < 3.0 and absf(b.position.x) < 0.1 and b.position.z > -6.0 and b.position.z < 28.0:
				b.collision_layer = 0
				_open.append(b)
				# The wall stays; the door in it is a door. (With all of it gone you could run off the mountain.)
				var w := bs.size.x * 0.5
				for s: float in [-1.0, 1.0]:
					_sides.append(place.call("wall", minf(s * 1.9, s * w), maxf(s * 1.9, s * w), b.position.z - bs.size.z * 0.5, b.position.z + bs.size.z * 0.5))


func _run() -> void:
	place.call("go", &"hall")
	for id: StringName in [&"ball", &"ball_back", &"court", &"front", &"sky", &"roofs"]:
		(place.call("group", id) as Node3D).visible = true
	for id: String in ["ball_front", "hall_ball", "hall_front", "front"]:
		place.call("open_door", id, 1.0)
	place.call("open_door", "ball_garden", -1.0)
	if _shy != null:
		_shy.visible = false
	_gates()
	for z: Array in [[-5.4, -3.8], [25.8, 28.4]]:
		var sill := MeshInstance3D.new()
		var q := PlaneMesh.new()
		q.size = Vector2(5.0, float(z[1]) - float(z[0]))
		sill.mesh = q
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("efe9f7")
		sill.material_override = ToonStyler.to_toon(m, ToonStyler.PRESETS[&"prop"])
		sill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_set.add_child(sill)
		sill.global_position = _at(0.0, (float(z[0]) + float(z[1])) * 0.5, 0.012)
	_loose(RUN_FROM - 9.0)
	for s in _shades:
		if is_instance_valid(s):
			s.visible = false
	_shades.clear()
	var tops: Array[Node3D] = []
	for c: Array in CHUNKS:
		_shades.append(_shade(Rect2(float(c[0]) - 1.1, float(c[1]) - 1.1, 2.2, 2.2)))
		tops.append(_chunk(Vector2(c[0], c[1])))
	set_meta(&"tops", tops)
	story.call("_you", 0.0, RUN_FROM + 6.0, 0.0, 20.0)
	story.call("_no_lens")
	_wave = RUN_FROM - 5.0
	_stun = 0.0
	_done.clear()
	_warned.clear()
	t = 0.0
	part = "run"
	story.call("hint", "RUN!")
	_snd("rainboom/whoosh.wav", player.global_position)
	story.set("_busy", false)
	await over
	part = ""
	story.set("_busy", true)
	_free()


func _running(delta: float) -> void:
	t += delta
	var me: Vector2 = place.call("here")
	# It never falls far behind, and it never waits.
	_wave = maxf(_wave + WAVE * delta, me.y - 6.0)
	var carried := _wave > me.y - 0.4
	if carried:
		# On top of them, and going where they go.
		if _stun <= 0.0:
			hits += 1
			story.call("_wear_face", &"oh")
			player.set_physics_process(false)
			story.call("your_clip", &"lie")
			_snd("rainboom/bonk.wav", player.global_position, 0.0)
		_stun = 0.9
	if _stun > 0.0:
		_stun -= delta
		var p := player.global_position
		if hits > 0 and _wave > me.y - 3.0:
			# (Through the doors, whoever is on top of them.)
			p += Vector3((_at(0, 0).x - p.x) * 1.6 * delta, 0, (WAVE + 1.8) * delta)
			p.y = _at(0, 0).y + 0.55 + 0.18 * sin(t * 13.0)
			player.global_position = p
		if _stun <= 0.0:
			player.global_position.y = _at(0, 0).y + 0.05
			_free()
	var tops: Array = get_meta(&"tops")
	for i in CHUNKS.size():
		var c := Vector2(CHUNKS[i][0], CHUNKS[i][1])
		if not i in _warned and me.y > c.y - 8.5:
			_warned.append(i)
			_shades[i].visible = true
			_snd("improve/crack_%d.wav" % (1 + i % 4), _at(c.x, c.y, 6.0), 0.0, 18.0, 0.8)
			var tw := create_tween()
			tw.tween_interval(0.75)
			tw.tween_callback(func() -> void:
				if part == "run":
					_drop(tops[i], _at(c.x, c.y), 0.45))
			tw.tween_interval(0.45)
			tw.tween_callback(func() -> void:
				if part != "run":
					return
				_shades[i].visible = false
				var now: Vector2 = place.call("here")
				if absf(now.x - c.x) < 1.1 and absf(now.y - c.y) < 1.1 and _stun <= 0.0:
					_hit())
	for h in _herd:
		var n: Node3D = h.node
		var z := _wave - float(h.back) + 1.2 * sin(t * 1.7 + float(h.ph))
		var x0: float = h.x
		if h.first:
			# The quick ones go by you on both sides.
			z = minf(_wave + 7.0 + float(h.back) * 0.9, me.y + 9.0) - 9.0 * maxf(0.0, 1.0 - t * 0.7) + 1.4 * sin(t * 1.3 + float(h.ph))
			x0 = signf(x0 + 0.01) * (1.7 + absf(x0) * 0.55)
		var squeeze := 1.0 if minf(absf(z + 4.6), absf(z - 26.6)) > 3.0 else 0.45
		var x := (x0 + 0.5 * sin(t * 2.3 + float(h.ph))) * squeeze
		n.global_position = _at(x, z, 1.7 + 0.5 * sin(t * 3.0 + float(h.ph)) if h.bird else 0.32 * absf(sin(t * float(h.hop) * PI + float(h.ph))))
	if me.y > RUN_TO:
		over.emit()


# --- after -----------------------------------------------------------------------------------------------

func _step() -> void:
	var guide := story.get("guide") as StageActor
	var her := story.get("her") as StageActor
	var prince := story.get("prince") as StageActor
	var dame := story.get("dame") as StageActor
	var crowd: Node3D = story.get("crowd")
	var one: Node3D = (crowd.get("who") as Array)[9]
	for h in _herd:
		(h.node as Node3D).visible = false
	await story.call("film", [
		# Who is still in there.
		{"time": 6.0, "fov": 46.0, "setup": func() -> Dictionary:
			place.call("go", &"ball")
			for c in get_meta(&"tops"):
				(c as Node3D).visible = false
			story.call("_nopony")
			story.call("_play", "waltz_far", -9.0)
			crowd.call("stand", 9, 0.0, -21.0, Vector2(0.0, -10.0))
			Crowd.face(one, &"happy")
			Crowd.clip(one, &"walk", 0.0)
			var tw := one.create_tween()
			tw.tween_method(func(k: float) -> void:
				one.global_position = _at(cos(k * 2.4) * 1.5, -21.0 + sin(k * 2.4) * 1.5)
				(crowd.get("rest") as Array)[9] = -k * 2.4 + PI
				one.rotation.y = -k * 2.4 + PI, 0.0, 1.0, 6.0)
			return {"from": _at(4.4, -11.4, 1.7), "to": _at(3.0, -13.2, 1.5), "look": _at(0.0, -21.0, 1.1)}, "call": func() -> void:
				story.call("after", 3.2, func() -> void: Bark.pop(one, "Such a lovely evening.", 2.6))},
		{"time": 6.4, "fov": 44.0, "setup": func() -> Dictionary:
			for id: String in ["hall_front", "front"]:
				place.call("open_door", id, 0.0)
			place.call("go", &"court")
			_sit_down()
			return {"from": _at(0.6, 38.6, 1.5), "to": _at(0.4, 37.0, 1.3), "look": _at(0.0, 31.4, 0.9)}, "call": func() -> void:
				story.call("after", 0.8, func() -> void: story.call("say", prince, "mine", "I would like it noted that I helped."))
				story.call("after", 3.6, func() -> void: story.call("say", her, "best", "Best one I've been to."))},
	], true)
	place.call("go", &"court")
	_sit_down()
	story.call("_you", 1.2, 34.0, 0.0, 31.0)
	story.call("_put", guide, -1.0, 33.2, 1.2, 34.0)
	guide.express(&"happy", 0.0)
	dame.express(&"deadpan", 0.0)


## All in a row, tired.
func _sit_down() -> void:
	story.call("_nopony")
	var i := 0
	for who: String in ["dame", "prince", "her", "guide"]:
		var a := story.get(who) as StageActor
		story.call("_put", a, -2.7 + 1.35 * i, 31.6, -2.7 + 1.35 * i, 40.0, &"sit")
		a.express([&"deadpan", &"oh", &"happy", &"happy"][i], 0.0)
		i += 1
	story.call("_you", 2.7, 31.6, 2.7, 40.0)
	story.call("your_clip", &"sit")


# --- every frame -----------------------------------------------------------------------------------------

func run(delta: float) -> void:
	delta = minf(delta, 0.05)
	match part:
		"hold":
			_holding(delta)
		"fall":
			_falling(delta)
		"run":
			_running(delta)


func _process(delta: float) -> void:
	if _shake <= 0.0:
		return
	_shake = maxf(_shake - delta, 0.0)
	var c := get_viewport().get_camera_3d()
	if c != null:
		c.h_offset = sin(_shake * 61.0) * 0.12 * _shake
		c.v_offset = cos(_shake * 53.0) * 0.12 * _shake if _shake > 0.0 else 0.0
