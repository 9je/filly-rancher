extends Node3D
## THE PUMP (docs/PUMP.md; owner 2026-12-24: "why is us getting rid of ponies making the town gray doesnt make sense
## unless its that machine sucking stuff but we were unable to interact with the machine"). One cause, in plain sight of the
## road, and you can put your hooves on it.
##
## Sunny Acres' own, between its north wall and the cottage with the order board: a sun with three pipes in the lawn and a glass tank on its head. A pony goes in at
## the front door; her jar comes out of a hatch and down a rail and is poured into it; it swallows, and the color of the
## grass runs over the ground into its pipes. The gray (gray_valley.gd) lies round it, and the tank is as full as the
## valley is gray. It takes one to prime the pump. That is all anypony says.
##
## E, always: the crank (the Mayor's side: a song of gulps, once a day, paid), the plug (either side: some of it comes
## back until the morning, when it has been mended and somepony has thought of something), or an ear to it.
## Who never sat down to tea has the same pump, dry. After the last night it is a fountain.
##
## In the story: var pump_day (it came), flag pump_primed, vars pump_level, pump_sent, pump_jobs (what has been shown), pump_colors
## ([[coat, mane]], who is in it), pump_jars, pump_crank_day, pump_extra, pump_jam_day, pump_jams, pump_dry_day, pump_dry_n.

const GameProps := preload("res://world/game_props.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const GobsScript := preload("res://world/pump_gobs.gd")
const BarkScript := preload("res://ui/bark.gd")
const RecitalScript := preload("res://world/recital.gd")
const InputDeviceScript := preload("res://systems/input_device.gd")
const CalendarScript := preload("res://systems/story_calendar.gd")
const TurnsScript := preload("res://world/kept_turns.gd")
const FillShader := preload("res://shaders/pump_fill.gdshader")
const RunShader := preload("res://shaders/color_run.gdshader")
const SND := "res://assets/audio/scenes/pump/"

const CAME := "pump_day"
const PRIMED := "pump_primed"
const LEVEL := "pump_level"
const SHOWN := "pump_sent"
const COLORS := "pump_colors"
const JARS := "pump_jars"
const JOBS := "pump_jobs"
const CRANK_DAY := "pump_crank_day"
const CRANKED := "pump_extra"
const JAM_DAY := "pump_jam_day"
const JAMS := "pump_jams"

## Where it stands (its face to the road), and the hatch in the house's north wall, up from the lawn.
const AT := Vector3(-89.1, 0.0, -14.35)
const YAW := 0.56
const HATCH := Vector3(-89.1, 4.75, -6.93)
const RAIL := 5.2
## In its own frame: where you crank it, and where its plug is.
const CRANK_AT := Vector3(3.2, 0, 0.1)
const PLUG_AT := Vector3(0, 0, 2.95)
const FEET: Array[Vector3] = [Vector3(-1.61, 0, 1.92), Vector3(1.61, 0, 1.92), Vector3(0, 0, -2.5)]
const REACH := 1.9
const HEAR := 4.4
## Near enough to be shown it.
const SEES := 48.0

## The first day (from 0) it may come, on a morning with nothing else new; and the day it comes anyway.
const FROM_DAY := 5
const ANYHOW := 6
const UNPACKED := 2
## What one good cranking takes, how many of those count; and what a pulled plug leaves of it, for the day.
const EXTRA := 0.012
const MOST := 6
const LEFT_IN := 0.45
## What the day of the Sonic Rainboom left on its face (world/rainboom_day.gd).
const BLUSH := "boom_drunk"
const DAISIES := 5
const KEEPS := 8
const GRAY := Color(0.62, 0.62, 0.66)
const RAINBOW: Array[Color] = [Color("ee4035"), Color("f79533"), Color("ffe14d"), Color("5fc94d"), Color("39a9e0"), Color("8a5fd0"), Color("ff8fbf"), Color("63cfc0")]

enum { NONE, CRATE, DRY, RUNS, FOUNTAIN }

var ranch: Node3D
var player: CharacterBody3D
var stage := NONE
var busy := false
var gobs: MultiMeshInstance3D
var _day := 0
var _phase := 0
var _f := Transform3D.IDENTITY
var _root: Node3D
var _pump: Node3D
var _parts := {}
var _fill: ShaderMaterial
var _drain_at := Vector3.ZERO
var _level := 0.0
var _rail: Node3D
var _runs: MeshInstance3D
var _run_mat: ShaderMaterial
var _run_tween: Tween
var _belly_tween: Tween
var _level_tween: Tween
var _dress: Node3D
var _dressed := -99
var _daisies: Array[Node3D] = []
var _lip: Node3D
var _guard: Node3D
var _water: GPUParticles3D
var _hum: AudioStreamPlayer3D
var _valve: Node3D
var _pool: Array[AudioStreamPlayer3D] = []
var _next := 0
var _rest := 0.0
var _idle := 4.0
var _wished := 0
var _ran := false


func setup(ranch_: Node3D, player_: CharacterBody3D) -> void:
	name = "Pump"
	ranch = ranch_
	player = player_
	_f = Transform3D(Basis(Vector3.UP, YAW), _g(AT))
	for i in 5:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 12.0
		p.max_distance = 110.0
		if AudioServer.get_bus_index(&"Effects") >= 0:
			p.bus = &"Effects"
		add_child(p)
		_pool.append(p)


# --- what the story knows ---------------------------------------------------------------------------------------

func _story() -> Object:
	return ranch.call("get_story")


func _num(k: String, d: int) -> int:
	return int(_story().call("get_var", k, d))


func _set_var(k: String, v: Variant) -> void:
	_story().call("set_var", k, v)


func _has(flag: String) -> bool:
	return bool(_story().call("has_flag", flag))


func _route() -> String:
	return str(_story().call("get_var", "reveal_route", ""))


func _works() -> float:
	var g: Object = ranch.call("gray_valley")
	return float(g.call("drunk")) if g != null else 0.0


## What there is to be seen on a day.
static func stage_for(day: int, came: int, route: String, primed: bool, ended: bool) -> int:
	if ended:
		return FOUNTAIN
	if route != "":
		return RUNS if primed else DRY
	if came < 0:
		return NONE
	return CRATE if day - came < UNPACKED else DRY


## A quiet morning, or it has waited long enough.
static func comes(day: int, new_today: int, route: String) -> bool:
	return route != "" or day >= ANYHOW and new_today < CalendarScript.NEW_IN_A_DAY or day >= FROM_DAY and new_today == 0


## The day it is written down as having come: a save from long after has had it standing there, and it is no news.
static func since(day: int) -> int:
	return day - UNPACKED if day > ANYHOW + 1 else day


static func spilt(jam_day: int, day: int) -> bool:
	return jam_day >= 0 and jam_day == day


## The Mayor has heard about it, today and tomorrow.
static func sulks(jam_day: int, day: int) -> bool:
	return jam_day >= 0 and day - jam_day <= 1


## What an evening at the crank is worth to her. Less for whoever pulls plugs, never nothing.
static func wage(well: float, jams: int) -> int:
	return maxi(50, 100 + int(round(300.0 * clampf(well, 0.0, 1.0) / 50.0)) * 50 - 100 * jams)


## One is coming down the rail (or two colors of nopony you know).
func note(coat_mane: Array) -> void:
	if coat_mane.size() < 2:
		coat_mane = ["ffb13d", "fff3da"]
	var all: Array = (_story().call("get_var", COLORS, []) as Array).duplicate()
	all.append([str(coat_mane[0]), str(coat_mane[1])])
	_set_var(COLORS, all.slice(maxi(0, all.size() - KEEPS)))
	_set_var(JARS, _num(JARS, 0) + 1)


func _who() -> Array[Color]:
	var all: Array = _story().call("get_var", COLORS, [])
	if all.is_empty():
		# A save from before there was a pump: who it knows of.
		all = _story().call("get_var", "sent_looks", [])
	if all.is_empty():
		return [Color("ffb13d"), Color("fff3da")]
	return [Color(str(all[-1][0])), Color(str(all[-1][1]))]


## Something is about to be shown, or is: the gray waits for it (gray_valley.gd).
func shows() -> bool:
	return busy or _due() and (_near() or _hers() or not _has(PRIMED)) or _undone() and _near()


## Somepony has gone in, or some job is done for the Mayor, and it has not been seen to swallow.
func _due() -> bool:
	return _story() != null and _route() == "steward" and _num("gray_sent", 0) > _num(SHOWN, 0)


## TUMBLE'S JAR IS SEEN, WHEREVER YOU ARE (playtest 2026-12-25: "Tumble said that she was going up, but nothing
## happened there"): once, with the tag she drew on it.
const TUMBLES := "pump_tumble"


func _hers() -> bool:
	return _has("tumble_gone") and not _has(TUMBLES)


## Another of Spike's jobs is done, and it has not been seen to give any of it back.
func _undone() -> bool:
	return _story() != null and _route() == "heist" and not _has("heist_end") and _jobs() > _num(JOBS, 0)


func _jobs() -> int:
	return int((load("res://world/gray_valley.gd") as GDScript).call("jobs_done", _story()))


func _near() -> bool:
	return player != null and is_instance_valid(player) and player.global_position.distance_to(_f.origin) < SEES


func tick(phase: int, day: int) -> void:
	_phase = phase
	_day = day
	if _story() == null or busy:
		return
	if _num(CAME, -1) < 0 and comes(day, CalendarScript.new_today(_story(), day, TurnsScript.MORNING + TurnsScript.EVENING), _route()):
		_set_var(CAME, since(day))
	# (Not yet primed: it is dry until you have seen it drink.)
	var primed := _has(PRIMED) or _route() == "heist" and _works() > 0.0
	var want := stage_for(day, _num(CAME, -1), _route(), primed, _has("heist_end"))
	var first := _due() and not _has(PRIMED)
	_find_valve()
	if want != stage and not Cinematic.is_playing() and (stage == NONE and not _ran or first or want == FOUNTAIN or _unseen()):
		_stand(want)
	_ran = true
	if stage >= DRY and _dressed != _dressing() and (_dressed == -99 or _unseen()):
		_dress_it()
	if stage < DRY or stage == FOUNTAIN or Cinematic.is_playing() or not bool(ranch.call("scene_free")):
		return
	if _due():
		# (The first is a scene, wherever you are.)
		if first:
			_first_time()
		elif not _near() and not _hers():
			_from_afar(true)
		else:
			_film(true)
		return
	if _undone():
		if _near():
			_film(false)
		else:
			_from_afar(false)
		return
	var now := _works()
	var was := float(_story().call("get_var", LEVEL, now))
	if _num("gray_sent", 0) < _num(SHOWN, 0):
		_set_var(SHOWN, _num("gray_sent", 0))
	if absf(now - was) > 0.004:
		if now < was:
			_from_afar(false)
		else:
			# Mended, and it has had its breakfast.
			_from_afar(true)
	elif absf(now - _level) > 0.004 and (_level_tween == null or not _level_tween.is_running()):
		_fill_to(now, 2.0)
	_breathe()


## Nopony sees it change.
func _unseen() -> bool:
	if player == null or bool(ranch.get("_sleeping")):
		return true
	if player.global_position.distance_to(_f.origin) > 60.0:
		return true
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	return cam != null and not Cinematic.is_playing() and (-cam.global_basis.z).dot((_f.origin + Vector3(0, 4, 0) - cam.global_position).normalized()) < 0.1


# --- it, standing there -----------------------------------------------------------------------------------------

func _g(p: Vector3) -> Vector3:
	return ranch.call("_ground_point", p)


func _l(p: Vector3) -> Vector3:
	return _f * p


## On the lawn, in its own frame.
func _lawn(x: float, z: float, up := 0.0) -> Vector3:
	return _g(_f * Vector3(x, 0, z)) + Vector3(0, up, 0)


## In it keeps the color it took: everything of theirs does (improve.gd).
static func _keeps(n: Node3D) -> Node3D:
	return (load("res://world/improve.gd") as GDScript).call("bright", n)


func _stand(what: int) -> void:
	stage = what
	_clear()
	if what == NONE:
		return
	_root = Node3D.new()
	add_child(_root)
	gobs = GobsScript.new()
	_root.add_child(gobs)
	gobs.call("setup", func(x: float, z: float) -> float: return _g(Vector3(x, 0, z)).y)
	gobs.global_position = _f.origin
	_pump = _keeps(GameProps.make(&"pump"))
	_root.add_child(_pump)
	_pump.global_transform = _f
	for m: MeshInstance3D in _pump.find_children("*", "MeshInstance3D", true, false):
		_parts[String(m.name)] = m
	_solid()
	var fill := _parts["Fill"] as MeshInstance3D
	_fill = ShaderMaterial.new()
	_fill.shader = FillShader
	fill.material_override = _fill
	fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if what == CRATE:
		_unpacked()
		return
	_drain_at = _l(Vector3(0, 0.84, 1.95))
	# From the hatch to the funnel.
	var to := _f.origin - HATCH
	to.y = 0.0
	var x := to.normalized()
	(_parts["Funnel"] as Node3D).rotation.y = atan2(-x.x, -x.z) - YAW
	_rail = _keeps(GameProps.make(&"pump_rail"))
	_root.add_child(_rail)
	_rail.global_transform = Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), Vector3(HATCH.x, _f.origin.y + HATCH.y, HATCH.z))
	_paint_fill()
	_level = _works() if what == RUNS else 0.0
	if what == RUNS and _due():
		_level = float(_story().call("get_var", LEVEL, 0.0))
	_show_level(_level)
	_lay_runs()
	if what == FOUNTAIN:
		_play_water()
	_dress_it()


func _clear() -> void:
	if is_instance_valid(_root):
		_root.queue_free()
	_root = null
	_parts = {}
	_daisies.clear()
	_dress = null
	_dressed = -99
	_guard = null
	_water = null
	_hum = null
	_runs = null
	_rail = null


func _solid() -> void:
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = LayersScript.PROPS
	body.collision_mask = 0
	_root.add_child(body)
	body.global_transform = _f
	var round_ := func(r: float, high: float, at: Vector3) -> void:
		var c := CollisionShape3D.new()
		var s := CylinderShape3D.new()
		s.radius = r
		s.height = high
		c.shape = s
		c.position = at + Vector3(0, high * 0.5, 0)
		body.add_child(c)
	round_.call(1.55, 3.4, Vector3.ZERO)
	for foot in FEET:
		round_.call(0.5, 1.8, foot)
	if stage == CRATE:
		var c := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(3.6, 2.6, 1.8)
		c.shape = b
		c.position = Vector3(1.3, 1.3, 4.6)
		body.add_child(c)
	var nav: Object = ranch.get("pony_nav")
	if nav != null:
		nav.call("request_rebake")


## The first two days: three pipes in the lawn with a belly on them, and its face still in the crate, looking out.
func _unpacked() -> void:
	for id: String in _parts:
		(_parts[id] as Node3D).visible = id in ["Legs"]
	var crate := _keeps(GameProps.make(&"pump_crate"))
	_root.add_child(crate)
	crate.global_transform = _f * Transform3D(Basis(Vector3.UP, 0.12), Vector3(1.3, 0, 4.6))
	crate.global_position.y = _g(crate.global_position).y
	_parts["Crate"] = crate
	(crate.find_child("Open", true, false) as Node3D).visible = false


## What changes from day to day: who watches it, whose turn it is not, and the daisies.
func _dressing() -> int:
	return _day * 100 + stage * 10 + (5 if spilt(_num(JAM_DAY, -1), _day) else mini(_num(JAMS, 0), 3))


func _dress_it() -> void:
	_dressed = _dressing()
	if is_instance_valid(_dress):
		_dress.queue_free()
	_dress = Node3D.new()
	_root.add_child(_dress)
	_daisies.clear()
	_guard = null
	var out := spilt(_num(JAM_DAY, -1), _day) and stage == RUNS
	_plug(out)
	_face(&"Woozy" if out else [&"Polite", &"Polite", &"Smile" if _has(BLUSH) else &"Polite", &"Smile", &"Bliss"][stage])
	if _has(BLUSH) and stage < FOUNTAIN and not is_instance_valid(_lip):
		_lip = GameProps.make(&"rb_lip")
		(_parts["Belly"] as Node3D).add_child(_lip)
		_lip.position = -(_parts["Belly"] as Node3D).position
	elif stage == FOUNTAIN and is_instance_valid(_lip):
		_lip.queue_free()
	(_parts["Lid"] as Node3D).position = Vector3(-2.7, 0.45, -1.6) if stage == FOUNTAIN else Vector3(0, 8.15, 0)
	(_parts["Lid"] as Node3D).rotation = Vector3(0.5, 0, 0.25) if stage == FOUNTAIN else Vector3.ZERO
	var gone := _num("pump_dry_n", 0) if _num("pump_dry_day", -1) == _day else 0
	for i in DAISIES if stage < FOUNTAIN else 9:
		var a := 0.62 * (i - 2) if stage < FOUNTAIN else TAU * i / 9.0 + 0.2
		var d := GameProps.make(&"pump_daisy")
		_dress.add_child(d)
		var r := 3.5 + 0.35 * (i % 2)
		d.global_position = _lawn(sin(a) * r, cos(a) * r)
		d.rotation.y = 2.1 * i
		d.scale = Vector3.ONE * (1.0 + 0.16 * (i % 3))
		GameProps.tint(d, RAINBOW[i % 6] if stage == FOUNTAIN else (GRAY if stage == RUNS or i < gone else Color.WHITE))
		if stage == RUNS:
			d.rotation.z = 0.5
		_daisies.append(d)
	if stage != RUNS or out or _num(JAMS, 0) <= 0:
		return
	# In the morning somepony has thought of something. It is on top of what they thought of the last time.
	var jams := _num(JAMS, 0)
	var sign_ := GameProps.make(&"pump_sign")
	_dress.add_child(_keeps(sign_))
	sign_.global_transform = Transform3D(_f.basis * Basis(Vector3.UP, 0.25), _lawn(1.9, 3.1))
	sign_.add_child(_words("Please don't."))
	if jams >= 2:
		var lid := _keeps(GameProps.make(&"pump_lid"))
		lid.name = "PumpLid"
		_dress.add_child(lid)
		lid.global_transform = _f * Transform3D(Basis.IDENTITY, Vector3(0, 0.86, 2.02))
	if jams >= 3:
		_guard = (load("res://world/job_lantern.gd") as GDScript).call("guard_body", _dress, 1)
		var lamp := _guard.get_node_or_null(^"Light") as OmniLight3D
		if lamp != null:
			lamp.queue_free()
		_guard.global_transform = Transform3D(_f.basis * Basis(Vector3.UP, 2.5), _lawn(-2.6, 3.7))
		(load("res://world/vanishing_cabinet.gd") as GDScript).call("_act", _guard, &"lie")
		var pillow := _keeps(GameProps.make(&"pump_pillow"))
		_dress.add_child(pillow)
		pillow.global_transform = Transform3D(_guard.global_basis, _guard.global_position - _guard.global_basis.z * 0.95)


static func _words(text: String) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = MenuStyle.sign_font()
	l.font_size = 64
	l.outline_size = 0
	l.modulate = Color(0.36, 0.2, 0.42)
	l.pixel_size = 0.0026
	l.shaded = false
	l.position = Vector3(0, 0.72, 0.055)
	l.rotation.z = deg_to_rad(-2.5)
	l.visibility_range_end = 40.0
	return l


## In its hole, or on the grass. It is a bigger one every time.
func _plug(out: bool) -> void:
	var p := _parts["Plug"] as Node3D
	p.visible = true
	p.scale = Vector3.ONE * (1.0 + 0.16 * mini(_num(JAMS, 0), 5))
	p.transform.origin = _f.affine_inverse() * _lawn(1.0, 4.6, 0.26) if out else Vector3(0, 0.86, 1.78)
	p.rotation = Vector3(-1.2, 0.8, 0) if out else Vector3.ZERO


func _face(which: StringName) -> void:
	for id: StringName in [&"Smile", &"Polite", &"Open", &"Woozy", &"Bliss"]:
		(_parts[String(id)] as Node3D).visible = id == which


func _face_now() -> StringName:
	for id: StringName in [&"Smile", &"Polite", &"Open", &"Woozy", &"Bliss"]:
		if (_parts[String(id)] as Node3D).visible:
			return id
	return &"Polite"


## Who is in it, the first at the bottom.
func _paint_fill() -> void:
	var cols := PackedColorArray()
	if stage == FOUNTAIN:
		cols = PackedColorArray(RAINBOW)
	else:
		var all: Array = _story().call("get_var", COLORS, [])
		if all.is_empty():
			all = [_who().map(func(c: Color) -> String: return c.to_html(false))]
		for row: Array in all.slice(maxi(0, all.size() - KEEPS)):
			cols.append(Color(str(row[0])))
	var n := cols.size()
	while cols.size() < KEEPS:
		cols.append(cols[-1])
	_fill.set_shader_parameter(&"coats", cols)
	_fill.set_shader_parameter(&"count", n)
	_fill.set_shader_parameter(&"all_of_them", 1.0 if stage == FOUNTAIN else 0.0)


func _show_level(k: float) -> void:
	_level = k
	if _fill == null:
		return
	(_parts["Fill"] as Node3D).visible = k > 0.002
	_fill.set_shader_parameter(&"level", clampf(k, 0.035, 1.0))


func _fill_to(k: float, secs: float) -> void:
	if _level_tween != null:
		_level_tween.kill()
	_level_tween = create_tween()
	_level_tween.tween_method(_show_level, _level, k, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_rest = maxf(0.0, _rest - delta)
	if _playing:
		_step(minf(delta, 0.05))


## Now and then, with nopony doing anything: it breathes.
func _breathe() -> void:
	_idle -= 0.4
	if _idle > 0.0 or stage == FOUNTAIN or player.global_position.distance_to(_f.origin) > 26.0:
		return
	_idle = randf_range(7.0, 13.0)
	if stage == RUNS:
		var out := spilt(_num(JAM_DAY, -1), _day)
		_gulp(0.4)
		_snd("hiccup" if out else "sip", 2.0, -14.0, 0.8)
		if out:
			_splash(3, 0.6)
		if is_instance_valid(_guard):
			_snd("snore_in", 0.5, -12.0)
			_later(1.35, func() -> void: _snd("snore_out", 0.5, -12.0))


# --- it drinks -----------------------------------------------------------------------------------------------------

func _snd(file: String, up := 2.0, db := 0.0, pitch := 1.0) -> void:
	var p := _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stream = load(SND + file + ".wav")
	p.volume_db = db
	p.pitch_scale = pitch
	p.global_position = _f.origin + Vector3(0, up, 0)
	p.play()


func _later(secs: float, what: Callable) -> void:
	if _root != null:
		_root.create_tween().tween_callback(what).set_delay(secs)


## The belly takes it, and the lid jumps.
func _gulp(hard := 1.0) -> void:
	if stage < DRY or _pump == null:
		return
	if _belly_tween != null:
		_belly_tween.kill()
	var bits: Array[Node3D] = [_parts["Belly"], _parts["Smile"], _parts["Polite"], _parts["Open"], _parts["Woozy"], _parts["Bliss"]]
	_belly_tween = _pump.create_tween()
	_belly_tween.tween_method(func(k: float) -> void:
		# In, out, and it settles.
		var s := sin(k * TAU * 1.5) * exp(-k * 3.2) * 0.17 * hard
		for b in bits:
			b.scale = Vector3(1.0 + s, 1.0 - s * 0.8, 1.0 + s)
		if stage != FOUNTAIN:
			(_parts["Lid"] as Node3D).position.y = 8.15 + maxf(0.0, sin(k * PI * 2.0)) * exp(-k * 2.5) * 0.5 * hard
		_fill.set_shader_parameter(&"slosh", hard * (1.0 - k)), 0.0, 1.0, 1.0 + 0.5 * hard)


## Ribbons from the flowers, the lawn and the house to its three pipes: made once, one draw, not drawn at rest.
func _lay_runs() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var from: Array = [
		# [angle and how far off, in its own frame; color; which pipe]
		[-78.0, 9.5, Color("ffd75e"), 0], [-52.0, 13.0, Color("62b944"), 0], [-30.0, 15.5, Color("ff8fbf"), 0], [-14.0, 12.0, Color("8bcf4f"), 0],
		[14.0, 13.5, Color("7fd0f5"), 1], [32.0, 16.0, Color("62b944"), 1], [52.0, 12.0, Color("ff9a4a"), 1], [74.0, 14.0, Color("8bcf4f"), 1],
		[120.0, 13.0, Color("62b944"), 2], [160.0, 15.0, Color("b596ea"), 2], [196.0, 12.5, Color("8bcf4f"), 2], [236.0, 14.0, Color("e23b3b"), 2]]
	const STEPS := 22
	for i in from.size():
		var r: Array = from[i]
		var a := deg_to_rad(r[0])
		var foot := FEET[int(r[3])]
		var start := foot * 1.12
		var end := Vector3(sin(a), 0, cos(a)) * float(r[1])
		var way := (end - start)
		var side := way.cross(Vector3.UP).normalized()
		var bow := (1.6 if i % 2 == 0 else -1.6) * way.length() / 12.0
		var was: Array[Vector3] = []
		var c: Color = r[2]
		c.a = fposmod(i * 0.37, 1.0)
		for k in STEPS + 1:
			var u := float(k) / STEPS
			var p := start + way * u + side * bow * sin(u * PI) + side * 0.35 * sin(u * 11.0 + i)
			var wide := lerpf(0.2, 0.42, sin(u * PI)) * (1.0 if u < 0.9 else (1.0 - u) * 10.0 + 0.05)
			var both: Array[Vector3] = []
			for s: float in [-1.0, 1.0]:
				var q := p + side * wide * s
				both.append(_lawn(q.x, q.z, 0.11))
			if k > 0:
				var v0 := (k - 1.0) / STEPS
				for t: Array in [[was[0], v0, 0.0], [both[0], u, 0.0], [both[1], u, 1.0], [was[0], v0, 0.0], [both[1], u, 1.0], [was[1], v0, 1.0]]:
					st.set_color(c)
					st.set_uv(Vector2(t[1], t[2]))
					st.add_vertex(t[0])
			was = both
	_run_mat = ShaderMaterial.new()
	_run_mat.shader = RunShader
	_runs = MeshInstance3D.new()
	_runs.name = "Runs"
	_runs.mesh = st.commit()
	_runs.material_override = _run_mat
	_runs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_runs.visible = false
	_root.add_child(_runs)


## The color runs, in to it or out of it, for so long.
func _run(inward: bool, secs: float) -> void:
	if _runs == null:
		return
	if _run_tween != null:
		_run_tween.kill()
	_runs.visible = true
	_run_mat.set_shader_parameter(&"way", 1.0 if inward else -1.0)
	_run_mat.set_shader_parameter(&"amount", 1.0)
	_run_tween = _runs.create_tween()
	_run_tween.tween_method(func(k: float) -> void:
		var head := smoothstep(0.0, 0.5, k) * 1.25
		var end := smoothstep(0.55, 1.0, k) * 1.25
		_run_mat.set_shader_parameter(&"front", 1.1 - head if inward else end - 0.1)
		_run_mat.set_shader_parameter(&"tail", 1.2 - end if inward else head - 0.1), 0.0, 1.0, secs)
	_run_tween.tween_callback(func() -> void: _runs.visible = false)
	_snd("run_in" if inward else "run_out", 0.5, -4.0)


## Out of the drain, over the lawn.
func _splash(n: int, hard := 1.0, cols: Array = []) -> void:
	for i in n:
		var a := randf_range(-0.75, 0.75)
		var v := _f.basis * Vector3(sin(a) * 6.5, randf_range(2.0, 6.5), cos(a) * randf_range(4.0, 9.5)) * hard
		var c: Color = cols[i % cols.size()] if not cols.is_empty() else RAINBOW[i % RAINBOW.size()]
		gobs.call("fly", _drain_at, v, c, randf_range(0.18, 0.4), randf_range(1.6, 2.6))


## What has been seen is written down before it is shown, so that whoever skips it has seen it.
func _mark() -> void:
	_set_var(SHOWN, _num("gray_sent", 0))
	_set_var(LEVEL, _works())
	_set_var(JARS, 0)
	_set_var(JOBS, _jobs())


func _from_afar(drinks: bool) -> void:
	var sent := _due()
	if sent:
		_story().call("set_flag", PRIMED)
	_mark()
	_paint_fill()
	_fill_to(_works(), 3.0)
	_gulp(1.0)
	if drinks:
		_snd("gulp_far" if player.global_position.distance_to(_f.origin) > 20.0 else "gulp", 4.0, 4.0 if sent else -4.0)
	else:
		_snd("burp_far", 4.0, 4.0)
		_run(false, 5.0)


func _spread(secs := -1.0) -> void:
	var g: Object = ranch.call("gray_valley")
	if g != null:
		g.call("go", secs if secs > 0.0 else float(g.get("SPREAD_SECONDS")))


## Down the rail, over and over, and it stands at the end of it. Kept until the scene is over.
func _jar(cols: Array[Color], secs: float, from := 0.0) -> Node3D:
	var j := GameProps.make(&"color_jar")
	GameProps.tint(j, cols[0], 0.5)
	_keeps(j)
	var body := Node3D.new()
	_root.add_child(body)
	body.add_child(j)
	j.position = Vector3(0, -0.23, 0)
	var base := _rail.global_transform
	var put := func(k: float) -> void:
		var x := lerpf(0.1, RAIL - 0.35, k)
		body.global_transform = base * Transform3D(Basis(Vector3.BACK, -x / 0.27) * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3.ONE * 1.7), Vector3(x, 0.3 - 0.35 * x / RAIL, 0))
	put.call(from)
	var tw := body.create_tween()
	tw.tween_method(put, from, 1.0, secs).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	return body


## It tips, and what was in it goes into the funnel, one color and then the other.
func _pour(body: Node3D, cols: Array[Color], secs: float) -> void:
	if not is_instance_valid(body):
		return
	var base := _rail.global_transform
	var stood := base * Transform3D(Basis.from_scale(Vector3.ONE * 1.7), Vector3(RAIL - 0.15, 0.28, 0))
	var tipped := base * Transform3D(Basis(Vector3.BACK, -2.2) * Basis.from_scale(Vector3.ONE * 1.7), Vector3(RAIL + 0.1, 0.45, 0))
	body.global_transform = stood
	body.create_tween().tween_property(body, "global_transform", tipped, 0.3).set_trans(Tween.TRANS_BACK)
	var mouth := base * Vector3(RAIL + 0.42, 0.18, 0)
	var funnel := _f.origin + (base.basis.x * -1.75) + Vector3(0, 3.95, 0)
	for i in 16:
		var off := Vector3(0.05 * sin(i * 2.4), 0, 0.05 * cos(i * 2.4))
		gobs.call("run", PackedVector3Array([mouth + off, mouth.lerp(funnel, 0.4) + off + Vector3(0, 0.04, 0), funnel]), 0.32, cols[0] if i % 8 < 5 else cols[1], 0.26, 0.25 + secs * i / 16.0)
	var swirl := body.find_child("Swirl", true, false) as Node3D
	if swirl != null:
		swirl.create_tween().tween_property(swirl, "scale", Vector3(1, 0.02, 1), secs).set_delay(0.25)
	_snd("pour", 4.0, 0.0, 1.5 / maxf(secs + 0.2, 0.7))


func _swallow() -> void:
	_face(&"Smile")
	_gulp(1.0)
	_snd("gulp", 2.0, 4.0)
	Cinematic.shared(get_tree()).kick(0.07)


## THE FIRST TIME (13 s): she goes in at the front; what comes out at the side; what drinks it; and where the color goes.
func _first_time() -> void:
	busy = true
	var cols := _who()
	var to := _works()
	_level = 0.0
	_show_level(0.0)
	_face(&"Polite")
	var cin := Cinematic.shared(get_tree())
	var o := _f.origin
	var mayor: Npc = (load("res://encounters/scenes/mayor_intro.gd") as GDScript).call("make_mayor", _root, _lawn(3.0, 1.5), null)
	mayor.set_physics_process(false)
	mayor.global_position = _lawn(3.0, 1.5)
	var improve := load("res://world/improve.gd") as GDScript
	improve.call("turn_npc", mayor, _l(Vector3(-3.0, 0, 2.0)))
	(load("res://encounters/scenes/mayor_intro.gd") as GDScript).call("wear", mayor, &"happy")
	ranch.call("_music_dip", true)
	var hold := {"jar": null}
	var flap := _rail.find_child("Flap", true, false) as Node3D
	var last := {}
	await cin.play([
		# The house, a hatch in it, and something in her colors on its way out.
		# (From the lawn to the west: the one side with nothing in front of it.)
		{"from": o + Vector3(-10.0, 3.2, 1.0), "to": o + Vector3(-9.2, 3.6, 0.4), "look": o + Vector3(0.0, 3.7, 5.0), "look_to": o + Vector3(0.0, 3.8, 2.4), "time": 3.1, "fov": 52.0,
			"call": func() -> void:
				player.visible = false
				_later(0.5, func() -> void:
					_snd("squeak", 4.0, -2.0, 1.3)
					flap.create_tween().tween_property(flap, "rotation:z", 1.5, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
				_later(0.8, func() -> void:
					hold.jar = _jar(cols, 2.2)
					_snd("jar_roll", 4.5, 2.0, 0.75))},
		# Up it looks.
		{"from": _l(Vector3(1.3, 2.3, 6.6)), "to": _l(Vector3(1.0, 2.6, 5.9)), "look": _l(Vector3(-0.8, 3.3, 0.7)), "time": 2.7, "fov": 46.0, "with_you": true,
			"call": func() -> void:
				_face(&"Open")
				_snd("clink", 4.4, 0.0)
				if is_instance_valid(hold.jar):
					_pour(hold.jar, cols, 1.5)
				cin.line("It takes one to prime the pump.", &"mayor")
				BarkScript.narrate(cin, &"mayor", "It takes one to prime the pump.")},
		# Down it goes. Nothing else makes a sound.
		{"holds": true, "from": _l(Vector3(0.5, 2.0, 5.4)), "to": _l(Vector3(0.3, 2.1, 4.9)), "look": _l(Vector3(0, 2.3, 1.0)), "time": 1.7, "fov": 40.0, "with_you": true,
			"call": func() -> void:
				_face(&"Polite")
				_later(0.55, _swallow)},
		# And everything goes the same way.
		{"from": _l(Vector3(4.5, 5.5, 14.0)), "to": _l(Vector3(7.0, 10.5, 21.0)), "look": _l(Vector3(0, 2.6, 1.5)), "look_to": _l(Vector3(-0.5, 3.6, 0)), "time": 5.6, "fov": 54.0, "ease": "out",
			"call": func() -> void:
				last.on = true
				_run(true, 5.2)
				_fill_to(to, 5.0)
				_spread()
				_later(2.2, func() -> void: _gulp(0.7); _snd("sip", 2.0, -4.0))
				_later(3.6, func() -> void: _gulp(0.7); _snd("sip", 2.0, -4.0, 1.15))},
	], {"freeze": [player], "host": ranch})
	# Skipped or not. (Told once it has been seen: closed in the middle of it, it never came again.)
	_story().call("set_flag", PRIMED)
	_mark()
	mayor.queue_free()
	if is_instance_valid(hold.jar):
		(hold.jar as Node3D).queue_free()
	if flap != null:
		flap.rotation.z = 0.0
	player.visible = true
	ranch.call("_music_dip", false)
	stage = RUNS
	_paint_fill()
	if not last.has("on"):
		_show_level(to)
		_spread()
	_dress_it()
	busy = false
	if ranch.has_method("save_game"):
		ranch.call("save_game")


## Every other time, under three seconds: a jar in and the color after it, or (a job of Spike's is done) back out.
func _film(drinks: bool) -> void:
	busy = true
	var jar := drinks and _num(JARS, 0) > 0
	var cols := _who()
	var hers := jar and _hers() and _rail != null
	var paper: Node3D = null
	var first: Array = []
	if hers:
		cols = [Color("ffa055"), Color("6ec3ff")]
		# It stands at the hatch a moment, the tag she drew round its neck.
		var base := _rail.global_transform
		paper = GameProps.make(&"color_jar")
		GameProps.tint(paper, Color("e85a00"), 0.0)
		_keeps(paper)
		_root.add_child(paper)
		paper.global_transform = base * Transform3D(Basis.from_scale(Vector3.ONE * 1.7), Vector3(1.1, 0.05, 0))
		# (The side the lens is on: the same as the next picture's.)
		var see := (_l(Vector3(3.6, 0, 14.0)) - paper.global_position) * Vector3(1, 0, 1)
		var z := base.basis.z.normalized()
		z = z if z.dot(see) > 0.0 else -z
		var tag := _keeps(GameProps.make(&"paper_tag"))
		_root.add_child(tag)
		tag.global_transform = Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z).scaled(Vector3.ONE * 0.95), paper.global_position + z * 0.34 + Vector3(0, 0.3, 0))
		tag.reparent(paper)
		var at := paper.global_position + Vector3(0, 0.4, 0)
		var along := base.basis.x.normalized()
		first = [{"from": at + z * 2.9 + along * 0.7 + Vector3(0, 0.25, 0), "to": at + z * 2.3 + along * 0.4 + Vector3(0, 0.2, 0), "look": at, "time": 4.0, "fov": 34.0,
			"call": func() -> void:
				player.visible = false
				ranch.call("_music_dip", true)
				_snd("jar_roll", -4.0)
				SceneSound.play(ranch, &"acres_tune", -8.0, 0.85)}]
	# (Hers comes once: it is told, and marked, when it has been seen.)
	if not hers:
		_mark()
	var to := _works()
	var hold := {"jar": null}
	var done := {}
	var after := func() -> void:
		done.on = true
		_fill_to(to, 1.6 if drinks else 2.2)
		_spread()
	await Cinematic.shared(get_tree()).play(first + [
		{"from": _l(Vector3(3.6, 4.2, 14.0)), "to": _l(Vector3(3.2, 4.4, 13.0)), "look": _l(Vector3(-0.9, 4.1, 0)), "time": 4.2 if hers else 2.6, "fov": 52.0,
			"call": func() -> void:
				player.visible = false
				if is_instance_valid(paper):
					paper.queue_free()
				if not drinks:
					_face(&"Woozy")
					_snd("burp", 2.0, 4.0)
					_gulp(1.0)
					_later(0.7, func() -> void:
						_splash(26)
						_run(false, 2.6)
						after.call())
					return
				_face(&"Open")
				if jar:
					hold.jar = _jar(cols, 0.55, 0.55)
					_snd("jar_roll", 4.5, 0.0, 1.6)
					_later(0.55, func() -> void:
						if is_instance_valid(hold.jar):
							_pour(hold.jar, cols, 0.45))
				_later(1.15 if jar else 0.5, func() -> void:
					_swallow()
					_run(true, 2.8)
					after.call())},
	], {"freeze": [player], "host": ranch})
	if is_instance_valid(hold.jar):
		(hold.jar as Node3D).queue_free()
	if hers:
		_story().call("set_flag", TUMBLES)
		_mark()
		ranch.call("_music_dip", false)
		if is_instance_valid(paper):
			paper.queue_free()
	player.visible = true
	_paint_fill()
	if not done.has("on"):
		_show_level(to)
		_spread()
	_dress_it()
	busy = false


# --- your hooves on it --------------------------------------------------------------------------------------------

func _off(p: Vector3, local: Vector3) -> float:
	var at := _f * local
	return Vector2(p.x - at.x, p.z - at.z).length()


## The red wheel on the pipes behind the house (sunny_back.gd).
func _find_valve() -> void:
	if not is_instance_valid(_valve):
		var back := ranch.get("_sunny_back") as Node3D
		_valve = back.find_child("Valve", true, false) as Node3D if back != null else null


func _at_valve(p: Vector3) -> bool:
	if not is_instance_valid(_valve):
		return false
	var stood := _valve.global_position + (_valve.get_parent() as Node3D).global_basis.z.normalized() * 2.0
	return Vector2(p.x - stood.x, p.z - stood.z).length() < 1.7


func offer(p: Vector3) -> String:
	if busy or Cinematic.is_playing():
		return ""
	# (Asked every frame: the far side of the valley answers with one subtraction.)
	if absf(p.x + 90.0) > 16.0 or absf(p.z + 6.0) > 18.0:
		return ""
	# (The cider race runs over the same grass: E is for the trees then.)
	var race: Object = ranch.get("_cider_race")
	if race != null and bool(race.call("playing")):
		return ""
	if _at_valve(p):
		return "turn it"
	if stage == NONE or _off(p, Vector3.ZERO) > (8.0 if stage == CRATE else HEAR + 1.0):
		return ""
	if stage == CRATE:
		return "drop a pebble" if _off(p, Vector3.ZERO) < HEAR else ""
	if stage == FOUNTAIN:
		return "make a wish"
	var crank := _off(p, CRANK_AT)
	var plug := _off(p, PLUG_AT)
	if minf(crank, plug) > REACH:
		return "listen" if _off(p, Vector3.ZERO) < HEAR else ""
	if crank < plug:
		return "crank it"
	return "listen" if spilt(_num(JAM_DAY, -1), _day) and stage == RUNS else "pull the plug"


func can_crank() -> bool:
	return stage == RUNS and _route() == "steward" and _num(CRANK_DAY, -1) != _day and not spilt(_num(JAM_DAY, -1), _day)


func use() -> bool:
	var what := offer(player.global_position)
	if what == "":
		return false
	if _rest > 0.0:
		return true
	_rest = 1.4
	match what:
		"turn it":
			_turn_valve()
		"drop a pebble":
			_pebble()
		"make a wish":
			_wish()
		"listen":
			_listen()
		"crank it":
			if can_crank():
				_play(&"crank")
			elif stage == DRY:
				_dry()
			else:
				_creak()
		"pull the plug":
			if stage == RUNS:
				_play(&"plug")
			else:
				_dry_plug()
	return true


## Round it goes, and round it comes again by itself.
func _turn_valve() -> void:
	_rest = 2.6
	var tw := _valve.create_tween()
	tw.tween_property(_valve, "rotation:y", 3.6, 0.7).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(0.5)
	tw.tween_property(_valve, "rotation:y", 0.0, 1.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	var at := _valve.global_position.y - _f.origin.y
	_snd("squeak", at, 0.0)
	SceneSound.play(ranch, &"tw_under", -6.0)
	_later(1.2, func() -> void: _snd("squeak", 2.0, -2.0, 0.8))
	_later(2.2, func() -> void:
		_gulp(1.0)
		_snd("hiccup", 2.0, 4.0)
		if stage == RUNS:
			_splash(5, 0.7))


func _pebble() -> void:
	_rest = 4.6
	gobs.call("run", PackedVector3Array([player.global_position + Vector3(0, 1.0, 0), _l(Vector3(0, 2.6, 0)), _l(Vector3(0, 1.4, 0))]), 0.5, Color(0.6, 0.58, 0.62), 0.16)
	_snd("pebble", 1.0, 2.0)
	var crate := _parts["Crate"] as Node3D
	_later(3.2, func() -> void: _mouth(crate, true))
	_later(4.0, func() -> void: _mouth(crate, false))


static func _mouth(crate: Node3D, open: bool) -> void:
	(crate.find_child("Open", true, false) as Node3D).visible = open
	(crate.find_child("Smile", true, false) as Node3D).visible = not open


func _spin(round_: float, secs: float) -> void:
	var w := _parts["Wheel"] as Node3D
	w.create_tween().tween_property(w, "rotation:z", w.rotation.z + round_, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## Nopony has primed it. It coughs. But there was a daisy.
func _dry() -> void:
	_rest = 3.0
	var n := _num("pump_dry_n", 0) if _num("pump_dry_day", -1) == _day else 0
	_spin(-TAU, 1.4)
	_snd("crank_1", 1.7, -2.0)
	_later(0.2, func() -> void: _snd("cough", 2.0, 0.0))
	_face(&"Open")
	_gulp(0.6)
	_later(1.55, func() -> void:
		_face(&"Woozy")
		_gulp(0.9))
	_later(2.9, func() -> void: _face(&"Polite"))
	if n >= _daisies.size():
		return
	_set_var("pump_dry_day", _day)
	_set_var("pump_dry_n", n + 1)
	_dressed = _dressing()
	var d := _daisies[n]
	var foot := _l(FEET[0 if n < 2 else 1])
	var way := PackedVector3Array([d.global_position + Vector3(0, 0.45, 0), d.global_position.lerp(foot, 0.4) + Vector3(0, 0.12, 0), foot + Vector3(0, 0.3, 0)])
	for k in 4:
		gobs.call("run", way, 0.7, Color.WHITE if k % 2 else Color("ffe07a"), 0.13, 0.35 + 0.1 * k)
	_later(0.6, func() -> void:
		if is_instance_valid(d):
			GameProps.tint(d, GRAY)
			d.create_tween().tween_property(d, "rotation:z", 0.5, 0.8))
	# One drop. Then not even that.
	_later(1.7, func() -> void:
		_show_level(0.03)
		_snd("clink", 4.0, -4.0, 0.7))
	_later(4.4, func() -> void:
		if stage == DRY:
			_show_level(0.0))


func _dry_plug() -> void:
	_rest = 2.4
	var p := _parts["Plug"] as Node3D
	var out := _f.affine_inverse() * _lawn(0.4, 3.9, 0.24)
	_snd("pop", 0.9, -8.0, 1.3)
	var tw := p.create_tween()
	tw.tween_property(p, "position", out, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		gobs.call("fly", _drain_at, _f.basis * Vector3(0.2, 0.5, 0.7), Color("fff3da"), 0.12, 1.6)
		_snd("clink", 0.5, -8.0, 1.5))
	tw.tween_interval(0.8)
	tw.tween_property(p, "position", Vector3(0, 0.86, 1.78), 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void: _snd("tug_3", 0.9, -8.0))


## It is not the day for it, or not for you: the wheel goes round the other way.
func _creak() -> void:
	_rest = 2.0
	var again := _face_now()
	_spin(TAU * 0.75, 1.1)
	_snd("squeak", 1.7, 0.0, 0.9)
	_later(0.9, func() -> void:
		_face(&"Open")
		_gulp(0.6)
		_snd("hiccup", 2.0, 0.0)
		gobs.call("fly", _l(Vector3(0, 2.0, 2.0)), _f.basis * Vector3(0.4, 3.4, 2.2), _who()[0], 0.3, 1.8))
	_later(1.5, func() -> void: _face(again))


## An ear to it. It is a long way down.
func _listen() -> void:
	_rest = 2.6
	_snd("under", 0.5, 2.0)
	_gulp(0.4)
	if stage == RUNS:
		_later(1.5, func() -> void:
			_gulp(0.8)
			_snd("gulp", 1.0, -8.0, 0.8))


## Everypony it had because of you, one at a time, once round you.
func _wish() -> void:
	_rest = 1.8
	var ids: Array = (ranch.call("_delivered_named_ids") as Array) + (_story().call("get_var", "heist_gone", []) as Array)
	var c := RAINBOW[_wished % 6]
	if not ids.is_empty():
		c = Color(str((RecitalScript.COLORS.get(str(ids[_wished % ids.size()]), ["ffb13d", "ffffff"]) as Array)[0])).lightened(0.2)
	_wished += 1
	var you := player.global_position
	var top := _l(Vector3(0, 8.3, 0))
	var way := PackedVector3Array([top, top.lerp(you, 0.5) + Vector3(0, 3.0, 0)])
	for k in 15:
		var a := k / 14.0 * TAU * 1.25
		way.append(you + Vector3(cos(a) * 1.2, 0.5 + 0.11 * k, sin(a) * 1.2))
	way.append(you.lerp(top, 0.5) + Vector3(0, 4.0, 0))
	way.append(top)
	for k in 12:
		gobs.call("run", way, 3.2, c, 0.2 - 0.013 * k, 0.03 * k)
	_snd("clink", 1.5, -2.0)
	SceneSound.play(ranch, &"okay_sparkle", -8.0)


# --- after the last night -------------------------------------------------------------------------------------------

## (last_night.gd, as every color goes home.)
func free_it() -> void:
	if stage != FOUNTAIN:
		_stand(FOUNTAIN)
		_mark()


## It gives, and it is glad to. One cloud of drops, six colors.
func _play_water() -> void:
	_show_level(1.0)
	var p := GPUParticles3D.new()
	p.name = "Water"
	p.amount = 130
	p.lifetime = 2.3
	p.preprocess = 2.3
	p.visibility_aabb = AABB(Vector3(-7, -10, -7), Vector3(14, 16, 14))
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3.UP
	m.spread = 13.0
	m.initial_velocity_min = 5.5
	m.initial_velocity_max = 7.5
	m.gravity = Vector3(0, -9.0, 0)
	m.scale_min = 0.14
	m.scale_max = 0.32
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	g.offsets = PackedFloat32Array([0.0, 1 / 6.0, 2 / 6.0, 3 / 6.0, 4 / 6.0, 5 / 6.0])
	# (The drops' look takes its colors as sRGB and the particles hand them over linear: undone here, or they are mud.)
	g.colors = PackedColorArray(RAINBOW.slice(0, 6).map(func(c: Color) -> Color: return c.linear_to_srgb()))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_initial_ramp = gt
	p.process_material = m
	var ball := (gobs.get("multimesh") as MultiMesh).mesh.duplicate() as Mesh
	ball.surface_set_material(0, gobs.get("material_override"))
	p.draw_pass_1 = ball
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_range_end = 150.0
	_root.add_child(p)
	p.global_position = _l(Vector3(0, 8.1, 0))
	_water = p
	_hum = AudioStreamPlayer3D.new()
	var s := (load(SND + "fountain.wav") as AudioStreamWAV).duplicate() as AudioStreamWAV
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = int(round(s.get_length() * s.mix_rate))
	_hum.stream = s
	_hum.unit_size = 5.0
	_hum.max_distance = 32.0
	_hum.volume_db = -6.0
	if AudioServer.get_bus_index(&"Effects") >= 0:
		_hum.bus = &"Effects"
	_root.add_child(_hum)
	_hum.global_position = _l(Vector3(0, 3.0, 0))
	_hum.play()


# --- the crank, and the plug: one long shot, and you in it ----------------------------------------------------------

## When a gob reaches its pipe, and which (0 the red one, 1 the blue one). It gets quicker.
const SONG: Array = [[1.8, 0], [2.7, 1], [3.6, 0], [4.5, 1], [5.2, 0], [5.9, 0], [6.6, 1], [7.3, 1], [7.9, 0], [8.5, 1], [9.1, 0], [9.6, 1],
	[10.1, 0], [10.6, 1], [11.0, 0], [11.4, 1], [11.8, 0], [12.2, 1]]
const ROLLS := 1.5
const WELL := 0.13
const FAIR := 0.27
const TUGS := 3
## A snore: in, and out.
const SNORE := 2.6
const IN := 1.35

var _playing := false
var _game := &""
var _t := 0.0
var _due_note := 0
var _hits: Array[int] = []
var _done := false
var _tugs := 0
var _snored := 0.0
var _hush := 0.0


## How well a press `off` seconds from its moment is: 2, 1, or 0 for nothing.
static func judge(off: float) -> int:
	return 2 if absf(off) <= WELL else (1 if absf(off) <= FAIR else 0)


## Is he breathing in? (Of so many seconds of sleep.)
static func breathes_in(t: float) -> bool:
	return fposmod(t, SNORE) < IN


func _key(a: StringName) -> String:
	return "" if DisplayServer.get_name() == "headless" else InputDeviceScript.hint(a)


func _pressed(a: StringName) -> bool:
	return InputMap.has_action(a) and Input.is_action_just_pressed(a)


func guarded() -> bool:
	return is_instance_valid(_guard)


func _lid() -> Node3D:
	return _dress.get_node_or_null(^"PumpLid") as Node3D if is_instance_valid(_dress) else null


func _play(game: StringName) -> void:
	busy = true
	_game = game
	_t = 0.0
	_done = false
	_due_note = 0
	_hits.clear()
	_tugs = 0
	_snored = 0.0
	_hush = 0.0
	var was := player.global_transform
	var at := CRANK_AT if game == &"crank" else PLUG_AT
	ranch.call("_place_player", _lawn(at.x, at.z, 0.05), YAW + (PI * 0.5 if game == &"crank" else 0.0))
	var words := ""
	var shot := {}
	if game == &"crank":
		words = "%s  red    %s  blue" % [_key(&"move_left"), _key(&"move_right")]
		shot = {"from": _l(Vector3(0.6, 5.4, 10.6)), "to": _l(Vector3(0.6, 5.4, 10.6)), "look": _l(Vector3(0.5, 1.7, 1.2)), "fov": 54.0}
	else:
		words = "%s  tug%s" % [_key(&"interact"), ", while he snores" if guarded() else ""]
		shot = {"from": _l(Vector3(2.8, 2.2, 6.9)), "to": _l(Vector3(2.8, 2.2, 6.9)), "look": _l(Vector3(0, 1.4, 2.0)), "fov": 46.0}
	var shots: Array = []
	shot.merge({"time": 600.0, "ease": "linear", "dof_amount": 0.0, "caption": words, "with_you": true,
		"until": func() -> bool:
			if _done and _playing:
				_playing = false
				Cinematic.shared(get_tree()).line("")
				shots.append(_last_look())
			return _done,
		"call": func() -> void: _playing = true})
	shot.to = shot.from
	shots.append(shot)
	if game == &"crank":
		_face(&"Smile")
	await Cinematic.shared(get_tree()).play(shots, {"freeze": [player], "host": ranch})
	_playing = false
	player.visible = true
	if game == &"crank" and _done:
		ranch.call("_toast", "+%d bits" % wage(_well(), _num(JAMS, 0)))
	_show_level(_works())
	_dress_it()
	if not _done:
		# Not today, then.
		player.global_transform = was
	elif not _spread_out:
		_spread(6.0)
	_spread_out = false
	busy = false


var _spread_out := false


func _well() -> float:
	var sum := 0
	for h in _hits:
		sum += h
	return sum / (2.0 * SONG.size())


func _step(dt: float) -> void:
	_t += dt
	if _game == &"crank":
		_step_crank()
	else:
		_step_plug(dt)


func _far(lane: int) -> PackedVector3Array:
	var foot := FEET[lane]
	var s := -1.0 if lane == 0 else 1.0
	var out := PackedVector3Array()
	for k in 9:
		var u := 1.0 - k / 8.0
		# (Between the two houses.)
		var x := foot.x + s * (1.3 * u + 0.35 * sin(u * 7.0))
		var z := foot.z + 0.2 + 4.8 * u
		out.append(_lawn(x, z, 0.24))
	return out


func _step_crank() -> void:
	# On their way, a beat and a half ahead.
	for i in range(_due_note, SONG.size()):
		var at := float(SONG[i][0]) - ROLLS
		if at > _t:
			break
		_due_note = i + 1
		var lane := int(SONG[i][1])
		var way := _far(lane)
		var c: Color = [Color("62d94a"), Color("ff7ab8"), Color("ffd23d"), Color("5cc3f7"), Color("a97cf0")][i % 5]
		for k in 4:
			gobs.call("run", way, ROLLS, c, 0.62 - 0.12 * k, 0.07 * k)
	var lane := 0 if _pressed(&"move_left") else (1 if _pressed(&"move_right") else -1)
	if lane >= 0:
		_turn(lane)
	# Gone by, and nopony turned.
	while _hits.size() < SONG.size() and _t - float(SONG[_hits.size()][0]) > FAIR:
		_hits.append(0)
		_snd("hiccup", 1.0, -4.0, 1.2)
	if _hits.size() >= SONG.size() and _t > float(SONG[-1][0]) + 0.75 and not _done:
		_finish_crank()


func _turn(lane: int) -> void:
	_spin(-0.8, 0.22)
	_snd("crank_%d" % (1 + _hits.size() % 3), 1.7, -2.0)
	_you(&"nod")
	var i := _hits.size()
	if i >= SONG.size() or int(SONG[i][1]) != lane:
		return
	var how := judge(_t - float(SONG[i][0]))
	if how == 0:
		return
	_hits.append(how)
	_face(&"Open")
	_later(0.16, func() -> void:
		if _playing:
			_face(&"Smile"))
	_gulp(0.55 + 0.25 * how)
	_spin(-1.7, 0.3)
	# Up the scale it goes.
	_snd("sip", 2.0, 0.0 if how == 2 else -5.0, pow(2.0, [0, 2, 4, 7, 9, 12][i % 6] / 12.0) * (1.0 if i < 12 else 1.12))
	Cinematic.shared(get_tree()).kick(0.02 * how)
	_show_level(minf(_level + 0.0016 * how, 0.99))
	if how == 2:
		var foot := _l(FEET[lane])
		for k in 5:
			gobs.call("fly", foot + Vector3(0, 0.3, 0), Vector3(randf_range(-1.6, 1.6), randf_range(2.0, 3.6), randf_range(-1.6, 1.6)), RAINBOW[(i + k) % 8], 0.14, 0.9)


## Counted before it is shown.
func _finish_crank() -> void:
	_done = true
	_set_var(CRANK_DAY, _day)
	_set_var(CRANKED, mini(_num(CRANKED, 0) + 1, MOST))
	_set_var(LEVEL, _works())
	(ranch.get("_economy") as Object).call("grant", wage(_well(), _num(JAMS, 0)))


func _step_plug(dt: float) -> void:
	_hush = maxf(0.0, _hush - dt)
	if guarded() and _hush <= 0.0:
		var was := breathes_in(_snored)
		var fresh := _snored == 0.0
		_snored += dt
		var now := breathes_in(_snored)
		if now and (fresh or not was):
			_snd("snore_in", 0.5, 0.0)
			BarkScript.pop(_guard, "Zzz", IN - 0.15)
		elif was and not now:
			_snd("snore_out", 0.5, 0.0)
	if not _pressed(&"interact") or _t < 0.4 or _done:
		return
	var lid := _lid()
	if lid != null and not lid.has_meta(&"off"):
		# First what is on it. Up it goes, bow and all.
		lid.set_meta(&"off", true)
		_snd("clink", 0.9, 2.0, 0.6)
		var to := _lawn(2.6, 5.2, 0.1)
		var from := lid.global_position
		var tw := lid.create_tween()
		tw.tween_method(func(k: float) -> void:
			lid.global_position = from.lerp(to, k) + Vector3(0, 2.4 * 4.0 * k * (1.0 - k), 0)
			lid.rotation.x = -PI * 0.5 * k - TAU * k, 0.0, 1.0, 0.7)
		tw.tween_callback(func() -> void: _snd("clink", 0.2, 0.0, 0.5))
		return
	if guarded() and (_hush > 0.0 or not breathes_in(_snored)):
		# He turns over. Wait for it.
		if _hush <= 0.0:
			_hush = 1.3
			_snored = 0.0
			_snd("mumble", 0.5, 0.0)
			BarkScript.pop(_guard, "Mm?", 1.0)
		return
	_tugs += 1
	_snd("tug_%d" % mini(_tugs, 3), 0.9, 2.0)
	_you(&"rear")
	_face(&"Open")
	_gulp(0.35)
	var p := _parts["Plug"] as Node3D
	var z := 1.78 + 0.07 * _tugs
	var tw := p.create_tween()
	tw.tween_property(p, "position:z", z + 0.16, 0.12)
	tw.tween_property(p, "position:z", z, 0.25).set_trans(Tween.TRANS_BACK)
	Cinematic.shared(get_tree()).kick(0.03 * _tugs)
	if _tugs >= TUGS:
		_out_it_comes()


func _out_it_comes() -> void:
	_done = true
	_set_var(JAM_DAY, _day)
	_set_var(JAMS, _num(JAMS, 0) + 1)
	_set_var(CRANKED, 0)
	_set_var(LEVEL, _works())


## The end of either.
func _last_look() -> Dictionary:
	if _game == &"crank":
		return {"from": _l(Vector3(3.0, 5.0, 14.5)), "to": _l(Vector3(3.4, 5.6, 15.5)), "look": _l(Vector3(0, 4.0, 0)), "time": 2.6, "fov": 52.0, "with_you": true,
			"call": func() -> void:
				_swallow()
				_face(&"Bliss")
				_run(true, 2.6)
				_fill_to(_works(), 1.6)
				_spread(6.0)
				_spread_out = true}
	return {"from": _l(Vector3(0.9, 3.2, 10.4)), "to": _l(Vector3(0.4, 4.4, 12.6)), "look": _l(Vector3(0.4, 2.0, 3.0)), "look_to": _l(Vector3(0.2, 3.2, 1.5)), "time": 4.6, "fov": 56.0, "ease": "out", "with_you": true,
		"call": func() -> void:
			_snd("pop", 0.9, 4.0)
			_face(&"Woozy")
			_gulp(1.4)
			Cinematic.shared(get_tree()).kick(0.16)
			var p := _parts["Plug"] as Node3D
			var from := p.position
			var to := _f.affine_inverse() * _lawn(1.0, 4.6, 0.26)
			p.create_tween().tween_method(func(k: float) -> void:
				p.position = from.lerp(to, k) + Vector3(0, 2.6 * 4.0 * k * (1.0 - k), 0)
				p.rotation = Vector3(-1.2 - TAU * 2.0 * (1.0 - k), 0.8, 0), 0.0, 1.0, 0.8)
			# You had hold of it.
			var you := _lawn(PLUG_AT.x - 0.4, PLUG_AT.z + 2.6, 0.05)
			player.create_tween().tween_property(player, "global_position", you, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			_you(&"sit")
			_snd("spray", 1.0, 3.0)
			for k in 9:
				_later(0.05 + 0.22 * k, _splash.bind(9, 1.1 - 0.06 * k))
			_run(false, 4.2)
			_fill_to(_works(), 3.2)
			_spread(4.0)
			_spread_out = true
			if guarded():
				_later(1.4, func() -> void: BarkScript.pop(_guard, "Five more minutes.", 2.2))
			_later(3.3, func() -> void:
				_snd("cough", 2.0, 0.0)
				_gulp(0.8))}


## One clip of your own.
func _you(clip: StringName) -> void:
	var a := player.get_node_or_null(^"Visuals")
	if a == null:
		return
	for p: AnimationPlayer in a.find_children("*", "AnimationPlayer", true, false):
		if p.has_animation(clip):
			p.play(clip, 0.12)


func _exit_tree() -> void:
	_playing = false
