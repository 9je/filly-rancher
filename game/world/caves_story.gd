extends Node3D
## WHO IS DOWN THERE (docs/AREA_CAVES.md). From Day 5: Spike runs up with his mouth full and takes you
## to the old mine. Maud is looking at a wall of crystal. Her sister went in for a rock.
##
## In the glass there is somepony who is not in the room. In the Looking Room she is you,
## and she can reach what you can't. When all of it is awake she is in the pillars, and puts on faces.
## At the very end Marble is counting pebbles. The Pies are gray. In the big glass they are not.
##
## State is in the story: flags caves_met (the wall is eaten), caves_found (Marble is); var caves_step
## (world/cave_light.gd), caves_gems, caves_day (the day she was found). All is laid out again from those.

const GameProps := preload("res://world/game_props.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const PonyNavScript := preload("res://world/pony_nav.gd")
const BarkScript := preload("res://ui/bark.gd")
const RecitalScript := preload("res://world/recital.gd")
const WorldStateScript := preload("res://systems/world_state.gd")
const PonyRegistryScript := preload("res://systems/pony_registry.gd")
const DonorTableScript := preload("res://systems/donor_table.gd")
const PonyPaintScript := preload("res://systems/pony_paint.gd")
## The one she gives you back, and the two later visits (docs/AREA_DEPTH.md 4).
const CopyScript := preload("res://world/caves_copy.gd")
const AgainScript := preload("res://world/caves_again.gd")
const RunScript := preload("res://world/caves_run.gd")
const RollScript := preload("res://world/caves_roll.gd")
const EyesScript := preload("res://world/caves_eyes.gd")

const MET := "caves_met"
const FOUND := "caves_found"
const FIRST_DAY := 4
const MAUD := &"maudpie"
const MARBLE := &"marblepie"
const PAY := 120
const STRANGERS: Array = [["f2b8a0", "7a4a8c"], ["a8d8c0", "e8823c"], ["f4e6b0", "4a7ab8"], ["c8a8e0", "f0d060"]]
## What a gray coat would have been.
const MARBLE_WAS := Color(1.0, 0.66, 0.86)
const MAUD_WAS := Color(0.72, 0.60, 1.0)
## How far behind a pane she stands: no lock of hers through it.
const BACK := -1.35
const NOOK := Vector2(0.0, 190.4)
const BIG_GLASS := 195.6  # crystal_caves.gd END_GLASS
const RIDE := Vector2(-3.2, 187.6)
const RIDE_IN := Vector2(4.4, 9.0)

var caves: Node3D
var ranch: Node3D
var player: CharacterBody3D
var light: Node3D
## The score in here: none, but once the heart is awake.
var tune: StringName = &""
var force_open := false

var _day := 0
var _phase := 0
var _busy := false
var _laid := false
var _plug: Node3D
var _plug_body: StaticBody3D
var spike: SpikeActor
var maud: StageActor
var boulder: Node3D
var _road := PackedVector3Array()
var _road_len := 0.0
var _s := 0.0
var _lost := 0.0
var _said := 0.0

## The two in the glass: you, and somepony.
var _me: Node3D
var _her: Node3D
var _her_look: PonyLook
var _marble_in: StageActor
var _safe := Vector3.ZERO
var marble: StageActor
var _doubles: Array = []
var copy: Node3D
var again: Node3D
## The other cart, on any later day (world/caves_run.gd).
var run: Node3D
## The round one behind the heart, on any later day (world/caves_roll.gd).
var roll: Node3D
## Who is still down here (world/caves_eyes.gd).
var eyes: Node3D
## Ponies you sent, as she does them, by which of her faces (0, 2, 3).
var _known := {}


func setup(caves_: Node3D, ranch_: Node3D, player_: CharacterBody3D) -> void:
	name = "CavesStory"
	caves = caves_
	ranch = ranch_
	player = player_
	light = caves.get("light")
	# After she has been drawn between her ticks (player.gd _process): the glass has this frame, not the last.
	process_priority = 50
	light.set("found_one", _gem_found)
	light.set("may_rest", _may_rest)
	light.connect("woke", _woke)
	_shut()
	copy = CopyScript.new()
	add_child(copy)
	copy.call("setup", self)
	again = AgainScript.new()
	add_child(again)
	again.call("setup", self)
	run = RunScript.new()
	add_child(run)
	run.call("setup", self)
	roll = RollScript.new()
	add_child(roll)
	roll.call("setup", self)
	eyes = EyesScript.new()
	add_child(eyes)
	eyes.call("setup", self)


# --- the story ------------------------------------------------------------------------------

func _story() -> Object:
	var gs: Object = ranch.get("_game_state")
	return gs.get("story") if gs != null else null


func _flag(id: String) -> bool:
	return _story() != null and bool(_story().call("has_flag", id))


func met() -> bool:
	return _flag(MET)


func found() -> bool:
	return _flag(FOUND)


## The way in.
func is_open() -> bool:
	return force_open or met()


## May it begin today? Not while somepony else is already leading you somewhere.
func due() -> bool:
	if met() or _day < FIRST_DAY or _no_spike():
		return false
	if _phase == WorldStateScript.Phase.NIGHT:
		return false
	# (Any lead at all used to hold her back, and the ponies you keep have one most days: she came six days late.)
	if ranch.has_method("main_lead") and ranch.call("main_lead") != null:
		return false
	return true


## He leads you there. Once he has gone up himself (world/last_one.gd) nopony does.
func _no_spike() -> bool:
	return ranch.has_method("spike_gone") and bool(ranch.call("spike_gone"))


func sent(id: StringName) -> bool:
	return StageActor.is_gone(ranch, id)


## Coats and manes of those you sent, or strangers'.
func colors() -> Array:
	var ids: Array = ranch.call("_delivered_named_ids") if ranch.has_method("_delivered_named_ids") else []
	var all: Array = RecitalScript.sent_colors(_story(), ids) if _story() != null else []
	all = all.filter(func(c: Variant) -> bool: return c is Array and (c as Array).size() == 2)
	return all if not all.is_empty() else STRANGERS


func tick(phase: int, day: int) -> void:
	_day = day
	_phase = phase
	light.call("new_day", day)
	copy.call("tick", phase, day)
	again.call("tick", phase, day)
	if is_open():
		_part()
	var p := player.global_position
	var foot: Vector3 = caves.get("MOUTH")
	var far := Vector2(p.x - foot.x, p.z - foot.z).length()
	var inside := bool(caves.get("inside"))
	if found():
		if not inside and far > 25.0 and far < 80.0:
			_marble_outside()
		if maud != null and not inside and far > 60.0:
			_send_home()
		return
	if Cinematic.is_playing() or _busy or inside:
		return
	_word_at_the_wall(far)
	# Those at the mouth, while you are about.
	if (due() or met()) and far < 60.0 and _phase != WorldStateScript.Phase.NIGHT:
		_stand_out()
	elif maud != null and far > 72.0:
		_clear_out()
	if due():
		_lost = 0.0 if spike != null and spike.global_position.distance_to(p) < 40.0 else _lost + 0.4
		if spike == null or _lost > 12.0 and _s < -5.0:
			_call_spike()
	elif spike != null and not met():
		_send_home()


# --- at the mouth ---------------------------------------------------------------------------------

func _out(x: float, z: float, up := 0.0) -> Vector3:
	var foot: Vector3 = caves.get("MOUTH")
	var p := Vector3(foot.x + z, 0, foot.z - x)
	p.y = float(ranch.get("rnl_world").call("surface_at", p.x, p.z)) + up
	return p


func _shut() -> void:
	_plug = GameProps.make(&"cv_plug")
	add_child(_plug)
	_plug.global_position = (caves.get("MOUTH") as Vector3) + Vector3(-0.1, 0.0, 0.0)
	_plug.rotation.y = PI * 0.5
	caves.call("dress", _plug)
	_plug_body = StaticBody3D.new()
	_plug_body.collision_layer = LayersScript.PROPS
	_plug_body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(4.6, 4.4, 1.6)
	cs.shape = b
	cs.position = Vector3(0, 2.0, 0)
	_plug_body.add_child(cs)
	_plug.add_child(_plug_body)


var _wall_said := false


## Why the crystal in the mouth does not let you by, once each time you walk up to it. (It stood there without a word;
## one of our own walked against it for four minutes. 2026-12-25.)
func wall_word() -> String:
	if is_open() or _plug == null:
		return ""
	if _phase == WorldStateScript.Phase.NIGHT:
		return "Crystal, right across. Come back by day."
	if _day < FIRST_DAY:
		return "Crystal, right across. Somepony would have to eat it. Not today."
	if not due():
		return "Crystal, right across. See to whoever is waiting for you first."
	return ""


func _word_at_the_wall(far: float) -> void:
	if far > 14.0:
		_wall_said = false
	elif far < 6.5 and not _wall_said and ranch.has_method("_toast"):
		var word := wall_word()
		if word != "":
			_wall_said = true
			ranch.call("_toast", word)


## The wall is gone (he ate it).
func _part() -> void:
	if _plug != null and not _busy:
		_plug.queue_free()
		_plug = null


## `now`: the scene is on, she cannot be waited for.
func _stand_out(now := false) -> void:
	if maud == null and not sent(MAUD):
		if not now and not StageActor.at_hand(MAUD):
			return
		# In front of the wall; once it is eaten, out of the way.
		maud = StageActor.spawn(self, MAUD, _out(-0.5, -4.4) if not met() else _out(-2.2, -4.0))
		maud.face(caves.get("MOUTH"))
		maud.express(&"deadpan", 0.0)
	if boulder == null:
		boulder = GameProps.make(&"pet_rock")
		add_child(boulder)
		boulder.global_position = _out(0.8, -4.0) if not met() else _out(-3.4, -3.6)
		boulder.scale = Vector3.ONE * 1.6
		boulder.rotation.y = PI * 0.5
	if met() and spike == null:
		_spike_at(_out(2.4, -3.4))
		spike.call("_play", &"eat")
	_double(true)


func _clear_out() -> void:
	if maud != null:
		maud.queue_free()
	maud = null
	if boulder != null:
		boulder.queue_free()
	boulder = null
	if met():
		_send_home()


func _send_home() -> void:
	if maud != null:
		maud.queue_free()
		maud = null
	if boulder != null:
		boulder.queue_free()
		boulder = null
	if spike != null:
		spike.queue_free()
		spike = null
	_double(false)
	var home := ranch.get("spike") as Node3D
	if home != null:
		home.visible = not _no_spike()


func _spike_at(p: Vector3) -> void:
	if spike == null:
		spike = SpikeActor.new()
		add_child(spike)
		spike.staged = true
		# A crystal in his fist the whole time.
		var g := GameProps.make(&"gem_long")
		spike.add_child(g)
		g.position = Vector3(0.0, 0.62, 0.42)
		g.scale = Vector3.ONE * 0.9
		g.name = "Snack"
	spike.global_position = p
	# There is one of him.
	var home := ranch.get("spike") as Node3D
	if home != null:
		home.visible = false


## One of her: whoever has her about, not while she is here. And nopony plays at the mouth meanwhile: a
## game under way beside it kept the wall waiting for good.
const QUIET := 26.0
func _double(on: bool) -> void:
	if not on:
		for e: Array in _doubles:
			if is_instance_valid(e[0]):
				StageActor.bring_back(e[0])
		_doubles.clear()
		return
	var foot: Vector3 = caves.get("MOUTH")
	var hunt: Object = ranch.get("hunt")
	var busy: Array = hunt.get("encounters").call("busy_ponies") if hunt != null and hunt.get("encounters") != null else []
	for n: Node in get_tree().get_nodes_in_group(&"pony_body"):
		var p := n as Pony
		if p == null or p.get_data() == null:
			continue
		var hers := StringName(p.get_data().id) in [MAUD, MARBLE] and not p.is_stock()
		if not hers and (met() or _flat(p.global_position, foot) > QUIET or p in busy and not _busy):
			continue
		if _doubles.any(func(e: Array) -> bool: return is_instance_valid(e[0]) and e[0] == p):
			continue
		_doubles.append([p])
		StageActor.put_away(p)


# --- he leads ----------------------------------------------------------------------------------------

func _call_spike() -> void:
	var end := _out(1.6, -4.6)
	var from := player.global_position
	if from.y < -20.0 or absf(from.x) > 200.0:
		return
	if from.distance_to(end) > 14.0:
		if not PonyNavScript.is_ready():
			return
		_road = PonyNavScript.route(from, end)
		if _road.size() < 2:
			return
	else:
		_road = PackedVector3Array([from, end])
	_road_len = 0.0
	for i in _road.size() - 1:
		_road_len += _flat(_road[i], _road[i + 1])
	_s = -maxf(_road_len - 5.5, 0.0)
	_lost = 0.0
	_spike_at(_along(_s))
	_said = 0.6


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## A place on the road, `s` metres from its end (0 or less).
func _along(s: float) -> Vector3:
	var left := -minf(s, 0.0)
	var r := _road[_road.size() - 1]
	for i in range(_road.size() - 1, 0, -1):
		var l := _flat(_road[i], _road[i - 1])
		if left <= l or i == 1:
			r = _road[i].lerp(_road[i - 1], clampf(left / maxf(l, 0.01), 0.0, 1.0))
			break
		left -= l
	r.y = float(ranch.get("rnl_world").call("surface_at", r.x, r.z))
	return r


const CALLS: Array[String] = ["Mmf! C'mon!", "Found a wall. It's delicious.", "I only ate the top part.", "Maud's there. She's staring."]
var _call_n := 0
var _waits := false


func _lead(delta: float) -> void:
	var p := player.global_position
	var here := _along(_s)
	var far := _flat(here, p)
	# (Slack between stopping and going on, or he does both at every step of yours.)
	_waits = far > (5.0 if _waits else 7.5)
	var going := not _waits and _s < 0.0
	if going:
		_s = minf(_s + delta * maxf(4.4, Vector2(player.velocity.x, player.velocity.z).length() * 1.08), 0.0)
	var next := _along(_s)
	spike.global_position = next
	var d := (_along(_s + 0.6) - next) if going else (p - next)
	if Vector2(d.x, d.z).length() > 0.05:
		spike.rotation.y = lerp_angle(spike.rotation.y, atan2(d.x, d.z), clampf(delta * 9.0, 0.0, 1.0))
	var a := spike.animation_player()
	var want: StringName = &"run" if going else (&"wave" if far > 9.0 else &"eat")
	if a != null and a.current_animation != want:
		spike.call("_play", want)
	_said -= delta
	if _said <= 0.0 and far < 30.0:
		_said = 9.0
		BarkScript.pop(spike, CALLS[_call_n % CALLS.size()], 3.2, &"spike")
		_call_n += 1


## His voice for what the caption says, and his mouth.
func _narrate(text: String) -> void:
	var cin := Cinematic.shared(get_tree())
	var path := BarkScript.narrate(cin, &"spike", text)
	if path == "":
		return
	var env := PonyActing.envelope_of(path)
	if is_instance_valid(spike):
		spike.talk(env)
	# The caption goes when he has said it, not with the picture.
	_after(env.size() / PonyActing.ENV_RATE + 0.6, func() -> void:
		if cin.playing and cin._caption.text == text:
			cin.line(""))


# --- the wall ------------------------------------------------------------------------------------------

func _wall() -> void:
	_busy = true
	_stand_out(true)
	var foot: Vector3 = caves.get("MOUTH")
	_spike_at(_out(1.7, -3.6))
	spike.rotation.y = PI * 0.5
	spike.call("_play", &"idle")
	# Behind the lens of every shot but Maud's.
	var you := _out(2.4, -8.4, 0.05)
	ranch.call("_place_player", you, atan2(-(foot.x - you.x), -(foot.z - you.z)))
	var cin := Cinematic.shared(get_tree())
	var at := maud.global_position if maud != null else _out(-0.5, -4.4)
	var blades: Array[Node3D] = []
	for k in 8:
		blades.append(_plug.find_child("Gem%d" % k, true, false) as Node3D)
	var bite := func(k: int) -> void:
		if blades[k] == null:
			return
		_snd("caves/bite_%d" % (1 + k % 3), foot + Vector3(-1.0, 1.0, 0), 0.0)
		var b := blades[k]
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector3(0.9, 0.62, 0.9), 0.05)
		tw.tween_interval(0.12)
		tw.tween_property(b, "scale", Vector3.ONE * 0.01, 0.12)
		tw.tween_callback(func() -> void: b.visible = false)
		_crumbs(b.global_position + Vector3(-0.3, 1.1, 0))
	var lines: Array = []
	if maud != null:
		lines = [
			{"from": at + Vector3(-3.4, 1.7, 2.6), "to": at + Vector3(-2.9, 1.6, 2.2), "look": at + Vector3(1.4, 1.3, -0.2), "time": 3.4, "fov": 46.0,
				"call": func() -> void: _after(0.7, func() -> void: maud.speak("maudpie/caves_rock", "My sister went in for a rock.", cin))},
			{"from": at + Vector3(2.2, 1.5, 0.9), "look": at + Vector3(0, 1.5, 0), "time": 2.6, "fov": 32.0, "dof": "look", "ease": "hold",
				"call": func() -> void: _after(0.9, func() -> void: maud.speak("maudpie/caves_tuesday", "That was Tuesday.", cin))},
			{"from": at + Vector3(-1.6, 1.4, -3.0), "look": _out(1.0, -2.0, 1.0), "time": 4.0, "fov": 44.0, "speaker": &"spike", "caption": "So... is anypony eating that?",
				"call": func() -> void:
					spike.call("_play", &"point")
					_narrate("So... is anypony eating that?")},
		]
	else:
		# Nopony is there. Only what she left.
		boulder.global_position = _out(-1.7, -5.0)
		var r := boulder.global_position
		lines = [
			{"from": _out(-1.9, -6.9, 0.75), "to": _out(-1.85, -6.4, 0.6), "look": r + Vector3(0, 0.3, 0), "time": 3.4, "fov": 34.0},
			{"from": _out(3.8, -5.6, 1.4), "look": _out(1.0, -2.0, 1.0), "time": 3.0, "fov": 44.0, "speaker": &"spike", "caption": "Maud never leaves him.",
				"call": func() -> void:
					spike.call("_play", &"shrug")
					_narrate("Maud never leaves him.")},
		]
	lines.append_array([
		{"from": _out(-2.4, -5.8, 1.5), "to": _out(-2.1, -5.3, 1.5), "look": foot + Vector3(-0.4, 1.5, 0), "time": 3.4, "fov": 50.0, "shake": 0.02,
			"call": func() -> void:
				spike.global_position = _out(0.6, -1.9)
				spike.call("_play", &"eat")
				for k in 8:
					_after(0.25 + 0.34 * k, bite.bind(k))},
		{"from": _out(-1.7, -3.7, 1.1), "look": _out(0.6, -1.9, 0.95), "time": 2.6, "fov": 36.0, "dof": "look", "speaker": &"spike", "caption": "Tastes like somepony.",
			"call": func() -> void:
				_narrate("Tastes like somepony.")
				spike.rotation.y = -PI * 0.5
				spike.call("_play", &"idle")},
		{"from": _out(0.0, -4.6, 1.6), "to": _out(0.0, -3.2, 1.6), "look": foot + Vector3(8.0, 1.5, 0), "time": 2.6, "fov": 46.0,
			"call": func() -> void:
				spike.global_position = _out(2.6, -3.2)
				if maud != null:
					maud.global_position = _out(-2.4, -3.6)
					maud.face(foot)},
	])
	# What you are here for, to your face.
	if maud != null:
		lines.append({"time": 5.6, "fov": 34.0, "dof": "look", "ease": "hold",
			"setup": func() -> Dictionary:
				maud.global_position = _out(-2.2, -4.0)
				maud.face(_out(-0.6, -8.0))
				var f := maud.face_point()
				return {"from": f + (_out(-0.6, -8.0, 1.5) - f).normalized() * 2.2, "look": f},
			"call": func() -> void:
				_after(0.5, func() -> void: maud.speak("maudpie/caves_late", "She's late. It's been a week.", cin))
				_after(3.0, func() -> void: maud.speak("maudpie/caves_worried", "Boulder is worried.", cin))})
	else:
		lines.append({"from": _out(1.2, -5.6, 1.3), "look": _out(2.6, -3.2, 0.9), "time": 3.4, "fov": 38.0, "dof": "look", "speaker": &"spike", "caption": "Somepony's humming down there.",
			"call": func() -> void:
				_narrate("Somepony's humming down there.")
				spike.rotation.y = -PI * 0.5
				spike.call("_play", &"point")})
	await cin.play(lines, {"freeze": [player], "host": ranch})
	for b in blades:
		if b != null:
			b.visible = false
	if _story() != null:
		_story().call("set_flag", MET)
	spike.global_position = _out(2.4, -3.4)
	if maud != null:
		maud.global_position = _out(-2.2, -4.0)
		maud.face(foot)
	boulder.global_position = _out(-3.4, -3.6)
	_busy = false
	_part()
	ranch.call("_place_player", _out(0.0, -3.0, 0.1), -PI * 0.5)
	if ranch.has_method("_toast"):
		ranch.call("_toast", "Find Marble. She's down there somewhere.")


func _crumbs(w: Vector3) -> void:
	for k in 5:
		var c := GameProps.make(&"gem_round")
		add_child(c)
		c.scale = Vector3.ONE * randf_range(0.25, 0.5)
		c.global_position = w
		var to := w + Vector3(randf_range(-1.4, -0.3), 0, randf_range(-0.9, 0.9))
		to.y = float(ranch.get("rnl_world").call("surface_at", to.x, to.z)) + 0.08
		var tw := c.create_tween()
		tw.tween_property(c, "global_position", (w + to) * 0.5 + Vector3.UP * 0.6, 0.18).set_ease(Tween.EASE_OUT)
		tw.tween_property(c, "global_position", to, 0.24).set_ease(Tween.EASE_IN)
		tw.tween_interval(2.4)
		tw.tween_property(c, "scale", Vector3.ONE * 0.01, 0.2)
		tw.tween_callback(c.queue_free)


func _after(secs: float, f: Callable) -> void:
	var tw := Cinematic.cue(self)
	tw.tween_interval(secs)
	tw.tween_callback(f)


# --- laid out with the caves -----------------------------------------------------------------------------

func pieces() -> Array[Callable]:
	return [_lay_me, _lay_her, _lay_known.bind(0), _lay_known.bind(2), _lay_known.bind(3), _lay_marble_in, _lay_nook, _lay_rides, func() -> void: eyes.call("lay"), func() -> void:
		_laid = true
		if int(light.call("step")) >= _light_const("PANES_FROM"):
			tune = &"night"
		_seek()]


func _light_const(id: String) -> Variant:
	return (light.get_script() as Script).get_script_constant_map()[id]


## A body like the player's, in any colors.
func _body(look: PonyLook) -> Node3D:
	var reg := PonyRegistryScript.new()
	reg.load_all(player.get("pony_dir"))
	var b := PonyVisuals.build(reg.by_id(player.get("pony_id")), DonorTableScript.model_path(look.donor), look.parts.duplicate())
	add_child(b)
	PonyPaintScript.apply(b, look)
	b.scale = PonyPaintScript.body_shape(look)
	b.visible = false
	b.set_meta(&"shape", b.scale)
	if _shade == null:
		_shade = BlobShadow.attach(self, 2.1, 1.1)
		_shade.visible = false
	return b


func _lay_me() -> void:
	var look: PonyLook = player.call("current_look")
	if look != null:
		_me = _body(look)


func _lay_her() -> void:
	var look: PonyLook = player.call("current_look")
	if look == null:
		return
	_her_look = look.copy()
	_her_look.accessory = -1
	_her_look.mark = {}
	_her_look.mark_png = ""
	_her = _body(_paint(0))


func _paint(i: int) -> PonyLook:
	var all := colors()
	var c: Array = all[i % all.size()]
	_her_look.coat = Color(str(c[0]))
	_her_look.mane = Color(str(c[1]))
	_her_look.mane2 = _her_look.mane.lightened(0.25)
	_her_look.tail = _her_look.mane
	return _her_look


## THE TURN: she knows the ponies you sent, and does them very well. Nopony sent: strangers, as _paint has them.
static func known(sent_: Array) -> Array[StringName]:
	var out: Array[StringName] = []
	for i in range(sent_.size() - 1, -1, -1):
		var id := StringName(str(sent_[i]))
		if not id in [MAUD, MARBLE] and ResourceLoader.exists("res://data/ponies/%s.tres" % id):
			out.append(id)
	return out


func _lay_known(face: int) -> void:
	var all := known(ranch.call("_delivered_named_ids") if ranch.has_method("_delivered_named_ids") else [])
	if all.is_empty() or int(light.call("step")) >= (_light_const("STEPS") as Array).size():
		return
	var a := StageActor.spawn(self, all[{0: 0, 2: 1, 3: 2}[face] % all.size()], caves.call("at", 0.0, 100.0))
	a.twin = true
	a.acting.blinks = false
	a.express(&"happy", 0.0)
	a.visible = false
	_known[face] = a


## What she says when she is there, in whosever voice.
func _line(face: int) -> String:
	var a := _known.get(face) as StageActor
	var n := String(CopyScript.called(a.id)) if a != null else ""
	match face:
		0:
			return "It's me! %s!" % n if n != "" else "It's me!"
		1:
			return "Mm-hmm!"
		2:
			return "%s says hi." % n if n != "" else "No? How about now?"
		3:
			return "You remember %s." % n if n != "" else "Who did you send?"
	return ""


func _lay_marble_in() -> void:
	_marble_in = StageActor.spawn(self, MARBLE, caves.call("at", 0.0, 100.0))
	_marble_in.twin = true
	_in_color(_marble_in, MARBLE_WAS)
	_marble_in.visible = false


## Gray, times what it was.
static func _in_color(a: StageActor, c: Color) -> void:
	for mi: MeshInstance3D in a.body.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i) as ShaderMaterial
			var src := mi.mesh.surface_get_material(i)
			var n := (String(src.resource_name) if src != null else "").to_lower()
			if m == null or m.get_shader_parameter(&"albedo") == null or n.contains("eye") or n.contains("pupil") or n.contains("iris") or n.contains("teeth") or n.contains("white"):
				continue
			var own := (preload("res://systems/same_paint.gd")).of(m)
			var was: Color = own.get_shader_parameter(&"albedo")
			own.set_shader_parameter(&"albedo", Color(was.r * c.r * 1.25, was.g * c.g * 1.25, was.b * c.b * 1.25, was.a))
			mi.set_surface_override_material(i, own)


var _pebbles: Node3D
func _lay_nook() -> void:
	_pebbles = caves.call("put", &"cv_pebbles", NOOK.x + 0.4, NOOK.y - 1.2, 0.0, 1.0, false)
	var y := float(caves.call("h", 0.0, BIG_GLASS))
	var g: MeshInstance3D = caves.call("glass", Vector3(0, y + 2.2, BIG_GLASS), Vector2(5.6, 4.8), Color(0.86, 0.86, 1.0), 0.10)
	g.rotation.y = 0.0
	for s: float in [-2.9, 2.9]:
		caves.call("put_at", &"cv_post", Vector3(s, y - 0.4, BIG_GLASS), s, 0.72)
	# Rock to either side of it, and no way round.
	for s: float in [-1.0, 1.0]:
		caves.call("put", &"cv_wall_a", s * 4.7, BIG_GLASS, 0.0 if s > 0.0 else PI, 0.7, true, -0.4)
	copy.call("lay", g)
	if not found():
		marble = StageActor.spawn(self, MARBLE, caves.call("at", NOOK.x, NOOK.y, 0.02))
		# Looking at her row.
		marble.face(caves.call("at", NOOK.x + 0.3, NOOK.y - 3.0))
		marble.express(&"shy", 0.0)


## The mine's own carts, for going home by, and back.
func _lay_rides() -> void:
	for r: Vector2 in [RIDE, RIDE_IN]:
		caves.call("put", &"cv_cart", r.x, r.y, 0.4)
	run.call("lay")


func _process(delta: float) -> void:
	if player == null or bool(run.get("on")):
		return
	if spike != null and due() and not _busy and not Cinematic.is_playing():
		_lead(delta)
	var p := player.global_position
	if not bool(caves.get("inside")):
		if not _busy and due() and not Cinematic.is_playing() and player.is_on_floor() \
				and _flat(p, caves.get("MOUTH")) < 7.5 and p.x < (caves.get("MOUTH") as Vector3).x + 1.0:
			# Somepony's game beside the mouth does not hold this up: she is out of the way for it (_double).
			if ranch.get("happenings") == null or bool(ranch.get("happenings").call("out_and_free")):
				_wall()
		return
	if not _laid:
		return
	var l: Vector3 = caves.call("local", p)
	_glasses(l, delta)
	if _busy or Cinematic.is_playing():
		return
	_fall(l)
	if not found() and l.z > NOOK.y - 5.5 and int(light.call("step")) >= (_light_const("STEPS") as Array).size() and player.is_on_floor():
		_find_her()


# --- the glass ----------------------------------------------------------------------------------------------

## THE ONE IN THE GLASS IS A REFLECTION, bone for bone: her body as it is drawn this frame, turned over
## at the glass (_turned), every bone of it as her own skeleton ended up after hair, hooves and all
## (_pose). A second body playing the same clip was always a little off: late, then in jumps, its feet
## sliding, its mane blowing its own way. (Owner 2026-12-24: "delayed and bugged".)
var _shade: BlobShadow
var _copied: Node3D
var _bones_of: Skeleton3D


## `b` moves as she does (true), or by itself.
func _own(b: Node3D, hers: bool) -> void:
	if b.get_meta(&"hers", false) == hers:
		return
	b.set_meta(&"hers", hers)
	var a := _anim_of(b)
	if a != null:
		a.active = not hers
	for m: Node in b.find_children("*", "SkeletonModifier3D", true, false):
		(m as SkeletonModifier3D).active = not hers


func _herself() -> Node3D:
	var vis := player.get("visuals") as Node3D
	return vis.get_child(0) as Node3D if vis != null and vis.get_child_count() > 0 else null


func _watch() -> void:
	var her := _herself()
	var sk := her.find_child("Skeleton3D", true, false) as Skeleton3D if her != null else null
	if sk == null or is_instance_valid(_bones_of) and sk == _bones_of:
		return
	_bones_of = sk
	sk.skeleton_updated.connect(_pose)


## Her bones, when all that moves them has.
func _pose() -> void:
	if not is_instance_valid(_copied) or not _copied.visible or not bool(_copied.get_meta(&"hers", false)) or not is_instance_valid(_bones_of):
		return
	var to := _copied.find_child("Skeleton3D", true, false) as Skeleton3D
	if to == null or to.get_bone_count() != _bones_of.get_bone_count():
		return
	# (Where she is, too, a second time: now and then her body was moved on after _turned, and the glass was one frame behind.)
	var her := _herself()
	if her != null:
		_over(_copied, her)
	for i in to.get_bone_count():
		to.set_bone_pose(i, _bones_of.get_bone_pose(i))
	for m: MeshInstance3D in _bones_of.find_children("*", "MeshInstance3D", true, false):
		if m.get_blend_shape_count() == 0:
			continue
		var t := to.get_node_or_null(_bones_of.get_path_to(m)) as MeshInstance3D
		if t != null and t.get_blend_shape_count() == m.get_blend_shape_count():
			for k in m.get_blend_shape_count():
				t.set_blend_shape_value(k, m.get_blend_shape_value(k))


static func _anim_of(b: Node3D) -> AnimationPlayer:
	var all := b.find_children("*", "AnimationPlayer", true, false)
	return all[0] as AnimationPlayer if not all.is_empty() else null


static func _now_in(b: Node3D) -> float:
	var a := _anim_of(b)
	return a.current_animation_position if a != null and a.current_animation != &"" else 0.0


func _wear(b: Node3D, clip: StringName, pos: float) -> void:
	var a := _anim_of(b)
	if a == null or not a.has_animation(clip):
		return
	if a.current_animation != clip:
		a.play(clip, 0.12)
	elif absf(a.current_animation_position - pos) > 0.02:
		a.seek(pos)


var _glass_z := 0.0


func _over(b: Node3D, her: Node3D) -> void:
	b.global_transform = Transform3D(Basis.from_scale(Vector3(1, 1, -1)), Vector3(0, 0, 2.0 * _glass_z)) * her.global_transform


## In the glass whose plane is x, doing what she does.
func _turned(b: Node3D, plane: float) -> void:
	var her := _herself()
	if her == null:
		return
	_watch()
	_own(b, true)
	_copied = b
	b.visible = her.is_visible_in_tree()
	var z := (caves.call("place", Vector3(plane, 0, 0)) as Vector3).z
	_glass_z = z
	_over(b, her)
	var under := player.global_position
	under.z = 2.0 * z - under.z
	_shade_under(b, under, PI - (player.get("visuals") as Node3D).global_rotation.y)


## One that stands there by herself. `turned`: still the other way round, as the glass had her.
func _stand(b: Node3D, at: Vector3, yaw: float, turned := false) -> void:
	_own(b, false)
	var s: Vector3 = b.get_meta(&"shape", Vector3.ONE)
	b.global_transform = Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(-s.x if turned else s.x, s.y, s.z)), at)
	_shade_under(b, at, yaw)


func _shade_under(b: Node3D, at: Vector3, yaw: float) -> void:
	if _shade == null:
		return
	_shade.visible = b.visible
	_shade.global_transform = Transform3D(Basis(Vector3.UP, yaw), at + Vector3.UP * 0.2)


static func _toward(from: Vector3, to: Vector3) -> float:
	return atan2(from.x - to.x, from.z - to.z)


var _stayed := false
## Where she stopped following, and which way she looks (INF: where she waits on other days).
var _stay_at := Vector3.INF
var _yaw := 0.0
func _glasses(l: Vector3, delta: float) -> void:
	if _me == null or _her == null or bool(again.call("holds_glass")) or _busy and not _showing:
		return
	if _shade != null:
		_shade.visible = false
	var step := int(light.call("step"))
	# The pane by the rails: you.
	if l.z > 9.0 and l.z < 29.0:
		_turned(_me, -8.5)
		_her.visible = false
	# The long glass: somepony. She runs when you run.
	elif l.z > 58.0 and l.z < 92.0:
		_turned(_her, 11.0)
		_me.visible = false
	elif l.z > 97.0 and l.z < 134.0:
		_her.visible = false
		# She does not come out of the room with you.
		if step >= 8 and (l.z > 124.0 or _stayed):
			if not _stayed and _me.visible:
				# Where the glass had her when you went on.
				_stay_at = _me.global_position
				_yaw = PI - (player.get("visuals") as Node3D).global_rotation.y
			_stayed = true
			_me.visible = true
			var at := _stay_at
			if at == Vector3.INF:
				var days := maxi(_day - int(_story().call("get_var", "caves_day", _day)), 0) if _story() != null else 0
				at = caves.call("at", 8.0 + maxf(1.0, 3.6 - 0.6 * days), 121.0, 0.0)
			var look := _toward(at, player.global_position)
			_yaw = lerp_angle(_yaw, look, 1.0 - exp(-4.0 * delta)) if _stay_at != Vector3.INF else look
			_stand(_me, at, _yaw, true)
			_wear(_me, &"idle", _now_in(_me))
		else:
			_turned(_me, 8.0)
	elif l.z > 134.0 and l.z < 183.0:
		_faces()
	else:
		_me.visible = false
		_her.visible = false
	if l.z < 90.0:
		_stayed = step >= 8
		_stay_at = Vector3.INF


# --- the one in the pillars -------------------------------------------------------------------------------------

var _face := -1
var _said_face := -1
var _dodged := 0
var _hop_t := 0.0
## She is on her way to the next pane.
var _going := false
var _hiding: Node3D


## Which pane she is in now: one that is still dull, not the one she was in.
func _seek() -> void:
	var step := int(light.call("step"))
	var from: int = _light_const("PANES_FROM")
	_hide_face()
	if step < from or step >= (_light_const("STEPS") as Array).size():
		light.set("pane", -1)
		return
	_face = step - from
	var was := int(light.get("pane"))
	var panes: Array = light.get("_panes")
	var free: Array[int] = []
	for i in panes.size():
		if float(panes[i].wake) < 1.0 and i != was:
			free.append(i)
	for i in panes.size():
		if i == was and free.is_empty() and float(panes[i].wake) < 1.0:
			free.append(i)
	if free.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 31 * step + 7 * _dodged + 3
	light.set("pane", free[rng.randi() % free.size()])
	_hop_t = 0.25
	_show_face()
	var to := int(light.get("pane"))
	_going = bool(caves.get("inside")) and _laid and was >= 0
	if _going:
		# Which way she went: a spark of her own color out of the one glass and into the other.
		light.call("send", panes[was].at, panes[to].at, _color_now(), _there.bind(to), 19.0)
	else:
		_there(to)


func _color_now() -> Color:
	if _hiding is StageActor and _hiding != _marble_in:
		return Color(str((RecitalScript.COLORS.get(String((_hiding as StageActor).id), ["f2b8a0", ""]) as Array)[0]))
	return _her_look.coat if _hiding == _her else (MARBLE_WAS if _hiding == _marble_in else (player.call("current_look") as PonyLook).coat)


## She is in it: it flares, and rings.
func _there(i: int) -> void:
	_going = false
	if int(light.get("pane")) != i:
		return
	var p: Dictionary = (light.get("_panes") as Array)[i]
	p.flash = 1.0
	if bool(caves.get("inside")) and _laid:
		_snd("caves/glass", (p.n as Node3D).global_position + Vector3.UP * 2.0, 3.0)
		var says := _line(_face)
		if says != "" and _hiding != null and _said_face != _face:
			_said_face = _face
			var who := _hiding
			_after(0.5, func() -> void:
				if who == _hiding and is_instance_valid(who):
					who.visible = true
					BarkScript.pop(who, says, 3.4))


func _all_faces() -> Array:
	return ([_me, _her, _marble_in] + _known.values()).filter(func(b: Variant) -> bool: return is_instance_valid(b))


func _hide_face() -> void:
	for b: Variant in _all_faces():
		if is_instance_valid(b):
			(b as Node3D).visible = false
	_hiding = null
	if _shade != null:
		_shade.visible = false


func _show_face() -> void:
	match _face:
		1:
			_hiding = _marble_in
		4:
			_hiding = _me
		_:
			if _known.has(_face):
				_hiding = _known[_face]
				return
			_hiding = _her
			PonyPaintScript.apply(_her, _paint(_face / 2 + (1 if _face == 3 else 0)))


func _faces() -> void:
	var pane := int(light.get("pane"))
	if pane < 0 or _hiding == null:
		_hide_face()
		return
	_hop_t = maxf(_hop_t - get_process_delta_time(), 0.0)
	for b: Variant in _all_faces():
		if is_instance_valid(b):
			(b as Node3D).visible = b == _hiding and not _going
	if _going:
		return
	var n: Node3D = (light.get("_panes") as Array)[pane].n
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	# In the middle of her glass from wherever you look: not cut off by its side, nor there at all
	# from behind.
	var eye := n.global_transform.affine_inverse() * cam.global_position
	if eye.z < 0.4 or absf(eye.x) > eye.z * 2.4:
		_hiding.visible = false
		return
	var at := n.global_transform * Vector3(clampf(BACK * eye.x / eye.z, -0.55, 0.55), 0.16, BACK)
	_stand(_hiding, at, _toward(at, player.global_position), _hiding == _me)
	if not _hiding is StageActor and _tap_t <= 0.0:
		_wear(_hiding, &"idle", _now_in(_hiding))
	_tap_t -= get_process_delta_time()


## A hoof on the glass from inside: look here.
var _tap_t := 0.0
func _tap() -> void:
	if _hiding == null:
		return
	var a := _anim_of(_hiding)
	if a != null and a.has_animation(&"rear"):
		a.play(&"rear", 0.15)
		_tap_t = a.get_animation(&"rear").length
	var p: Dictionary = (light.get("_panes") as Array)[int(light.get("pane"))]
	for k in 2:
		_after(0.55 + 0.3 * k, func() -> void:
			p.flash = 0.8
			_snd("caves/tick", (p.n as Node3D).global_position + Vector3.UP * 1.5, 5.0))


## The light is on her. The second, third and fourth time she is quicker than it, once.
func _may_rest(step: int) -> bool:
	var from: int = _light_const("PANES_FROM")
	if step < from:
		return true
	if _hop_t > 0.0 or _going or _busy:
		return false
	var k := step - from
	if k in [1, 2, 3] and _dodged < k and float(light.get("_rest")) > 0.3:
		_dodged = k
		var panes: Array = light.get("_panes")
		var i := int(light.get("pane"))
		panes[i].wake = 0.0
		_snd("caves/tick", panes[i].n.global_position + Vector3.UP * 2.0, 3.0)
		light.set("_rest", 0.0)
		_seek()
		return false
	return true


func _woke(s: int) -> void:
	var from: int = _light_const("PANES_FROM")
	if s == int(_light_const("HEART_STEP")):
		_all_of_it()
	elif s >= from:
		_snd("caves/tick", player.global_position, -6.0)
		if s == (_light_const("STEPS") as Array).size() - 1:
			_let_out()
		else:
			_seek()


## THE VIEW. Color runs up it and over the roof, and then something else is in there.
func _all_of_it() -> void:
	_busy = true
	light.call("let_go")
	_snd("caves/heart", caves.call("at", 0.0, 160.0, 6.0), 4.0)
	tune = &"night"
	var at := func(x: float, z: float, y: float) -> Vector3: return caves.call("place", Vector3(x, y, z))
	await Cinematic.shared(get_tree()).play([
		{"from": at.call(-6.0, 143.5, 1.6), "to": at.call(-7.5, 144.5, 2.4), "look": at.call(0.0, 163.0, 1.0), "look_to": at.call(0.0, 163.0, 9.0), "time": 4.6, "fov": 58.0},
		{"from": at.call(-15.5, 158.0, 4.0), "to": at.call(-13.0, 151.5, 8.0), "look": at.call(1.0, 164.0, 9.0), "time": 4.6, "fov": 64.0}], {"freeze": [player], "host": ranch})
	_seek()
	var i := int(light.get("pane"))
	var n: Node3D = (light.get("_panes") as Array)[i].n
	var f := n.global_transform
	if _hiding != null:
		# What woke runs on to one dull pane, and there is somepony in it.
		_going = true
		light.call("send", (_light_const("HEART_AT") as Vector3) + Vector3(0, 2, 0), (light.get("_panes") as Array)[i].at, _light_const("LIGHT"), _there.bind(i), 11.0)
		_showing = true
		await Cinematic.shared(get_tree()).play([
			{"from": f * Vector3(-3.4, 2.6, 9.6), "to": f * Vector3(-2.2, 2.2, 7.6), "look": f * Vector3(0, 1.9, 0), "time": 2.4, "fov": 50.0},
			{"from": f * Vector3(-1.2, 1.7, 5.4), "to": f * Vector3(-0.7, 1.6, 4.2), "look": f * Vector3(0, 1.6, 0), "time": 3.0, "fov": 44.0, "call": _tap}], {"freeze": [player], "host": ranch})
		_showing = false
	_busy = false
	light.call("tell", 2, "Somepony's in there. Light her up.")


## The first look at her: she moves though the rest of it waits.
var _showing := false


## The last face is yours. It looks at you, and at the way out, and there is one.
func _let_out() -> void:
	_busy = true
	light.call("let_go")
	var i := int(light.get("pane"))
	var n: Node3D = (light.get("_panes") as Array)[i].n
	var f := n.global_transform
	_me.visible = true
	var at := f * Vector3(0, 0.16, BACK)
	var cam := f * Vector3(0.5, 1.7, 3.6)
	var yaw := _toward(at, cam)
	_stand(_me, at, yaw, true)
	_wear(_me, &"idle", 0.0)
	var gate: Vector3 = caves.call("at", 0.0, 183.5, 1.7)
	await Cinematic.shared(get_tree()).play([
		{"from": cam, "to": f * Vector3(0.35, 1.7, 2.9), "look": f * Vector3(0, 1.6, 0), "time": 2.6, "fov": 38.0,
			"call": func() -> void:
				_after(1.2, func() -> void:
					var g := gate - _me.global_position
					_me.create_tween().tween_method(func(y: float) -> void: _stand(_me, at, y, true), yaw, yaw + angle_difference(yaw, atan2(-g.x, -g.z)), 0.5))
				_after(2.2, func() -> void:
					_me.visible = false
					_shade.visible = false
					_snd("caves/tick", n.global_position, 3.0))},
		{"from": caves.call("at", 3.0, 172.5, 3.0), "to": caves.call("at", 1.4, 174.5, 2.4), "look": gate, "time": 3.0, "fov": 46.0}], {"freeze": [player], "host": ranch})
	light.set("pane", -1)
	_hide_face()
	_busy = false


# --- falling -----------------------------------------------------------------------------------------------------

func _fall(l: Vector3) -> void:
	if player.is_on_floor() and absf(l.y - float(caves.call("h", l.x, l.z))) < 0.6:
		var firm := true
		for d: Vector2 in [Vector2(1.6, 0), Vector2(-1.6, 0), Vector2(0, 1.6), Vector2(0, -1.6)]:
			firm = firm and float(caves.call("gap", l.x + d.x, l.z + d.y)) < 0.02
		if firm and (caves.get_script() as Script).call("way_at", l.x, l.z).x < -1.0:
			_safe = l
	if l.y > -2.6 or l.z > 140.0:
		return
	_busy = true
	light.call("let_go")
	player.set_physics_process(false)
	_snd("caves/fall", player.global_position, 0.0)
	await ranch.call("_palace_fade_to", 1.0, 0.2)
	player.velocity = Vector3.ZERO
	var to: Vector3 = caves.call("at", _safe.x, _safe.z, 0.1)
	ranch.call("_place_player", to, -PI * 0.5)
	await get_tree().create_timer(0.25, false).timeout
	player.set_physics_process(true)
	await ranch.call("_palace_fade_to", 0.0, 0.4)
	_busy = false


# --- what there is to do besides -------------------------------------------------------------------------------------

func offer(from: Vector3) -> String:
	if Cinematic.is_playing() or _busy:
		return ""
	var word := String(copy.call("offer", from))
	if word != "" or not bool(caves.get("inside")) or int(again.get("state")) != 0:
		return word
	var l: Vector3 = caves.call("local", from)
	if int(roll.get("state")) != 0:
		return ""
	if found() and _laid:
		var push: String = roll.call("offer", l)
		if push != "":
			return push
		if Vector2(l.x, l.z).distance_to(RIDE) < 3.0:
			return "ride out"
		if Vector2(l.x, l.z).distance_to(RIDE_IN) < 3.0:
			return "ride in"
		var down: String = run.call("offer", l)
		if down != "":
			return down
	var lean: String = light.call("offer", from)
	return lean if lean != "" else String(eyes.call("offer", from))


func use() -> bool:
	if String(copy.call("offer", player.global_position)) != "" and not _busy:
		return bool(copy.call("use"))
	match offer(player.global_position):
		"":
			return false
		"ride out":
			_ride(false)
		"ride in":
			_ride(true)
		"the long way down":
			run.call("go")
		"give it a push":
			roll.call("go")
		"throw the bouquet":
			return bool(eyes.call("use"))
		_:
			return bool(light.call("use"))
	return true


func _ride(far_in: bool) -> void:
	_busy = true
	player.set_physics_process(false)
	_snd("caves/cart", player.global_position, 2.0)
	await ranch.call("_palace_fade_to", 1.0, 0.35)
	if far_in:
		ranch.call("_place_player", caves.call("at", 0.0, float(again.call("stop")), 0.1), -PI * 0.5)
	else:
		caves.call("step_in", false)
		ranch.call("_place_player", _out(0.0, -3.0, 0.1), PI * 0.5)
	await get_tree().create_timer(0.6, false).timeout
	player.set_physics_process(true)
	await ranch.call("_palace_fade_to", 0.0, 0.5)
	_busy = false


func _gem_found(i: int) -> void:
	var gs: Object = ranch.get("_game_state")
	if gs != null and gs.get("gems") != null:
		gs.get("gems").call("add", 1 if i % 4 == 1 else 0, 1)
	if ranch.has_method("_toast"):
		ranch.call("_toast", "A gem. It was gray before you.")


## She sits by the mine mouth now: here, and nowhere else.
func _marble_outside() -> void:
	var sp: Object = ranch.get("spawner")
	if sp == null or not sp.has_method("spawn_guest") or _out_day == _day or again.call("today") == &"dark" or _phase == WorldStateScript.Phase.NIGHT:
		return
	var data := load("res://data/ponies/marblepie.tres") as PonyData
	if not PonyVisuals.at_hand(data):
		return
	_out_day = _day
	sp.call("spawn_guest", data, {}, _out(-4.6, -5.4, 0.1), 5.0)


var _out_day := -1


# --- the end of it ---------------------------------------------------------------------------------------------------------

func _find_her() -> void:
	_busy = true
	tune = &""
	light.call("let_go")
	_hide_face()
	var cin := Cinematic.shared(get_tree())
	var at := func(x: float, z: float, up := 0.0) -> Vector3: return caves.call("at", x, z, up)
	var here: Vector3 = at.call(NOOK.x, NOOK.y, 0.02)
	var you: Vector3 = at.call(2.6, NOOK.y - 3.0, 0.05)
	ranch.call("_place_player", you, -PI * 0.5)
	var gone := sent(MAUD)
	if not gone:
		if maud == null:
			maud = StageActor.spawn(self, MAUD, here)
		maud.global_position = at.call(-1.5, NOOK.y - 6.0, 0.02)
		maud.visible = false
	_spike_at(at.call(-2.3, NOOK.y - 4.4))
	spike.visible = false
	# In the glass.
	var in_m := StageActor.spawn(self, MARBLE, at.call(0.0, 2.0 * BIG_GLASS - NOOK.y))
	in_m.global_position.y = here.y
	in_m.face(at.call(0.0, 100.0))
	_in_color(in_m, MARBLE_WAS)
	var in_d := StageActor.spawn(self, MAUD, at.call(-1.7, 2.0 * BIG_GLASS - NOOK.y - 0.4))
	in_d.global_position.y = here.y
	in_m.twin = true
	in_d.twin = true
	in_d.face(at.call(-1.7, 100.0))
	in_d.express(&"deadpan" if not gone else &"sad", 0.0)
	_in_color(in_d, MAUD_WAS)
	in_m.express(&"sad", 0.0)
	in_m.visible = false
	in_d.visible = false
	var back := func() -> void:
		in_m.visible = true
		in_d.visible = true
	var hm := func(to: StringName, secs := 0.3) -> void:
		_after(secs, func() -> void:
			marble.express(to, 0.2)
			marble.speak("marblepie/mmhmm", "Mm-hmm.", cin))
	var fm := func() -> Vector3: return marble.face_point()
	var shots: Array = [
		# A small gray pony and nine pebbles.
		{"from": at.call(-0.5, NOOK.y - 6.4, 2.3), "to": at.call(-0.2, NOOK.y - 5.0, 2.0), "look": here + Vector3(-0.6, 0.7, 0), "time": 3.6, "fov": 46.0},
		{"time": 2.6, "fov": 34.0, "dof": "look", "ease": "hold",
			"setup": func() -> Dictionary:
				var f: Vector3 = fm.call()
				return {"from": f + Vector3(-2.3, 0.05, 0.7), "look": f},
			"call": func() -> void: hm.call(&"shy", 0.7)},
	]
	if not gone:
		shots.append_array([
			{"from": at.call(0.6, NOOK.y - 1.6, 1.5), "look": at.call(-1.5, NOOK.y - 4.6, 1.2), "time": 3.6, "fov": 44.0,
				"call": func() -> void:
					maud.visible = true
					maud.express(&"deadpan", 0.0)
					maud.face(here)
					maud.clip(&"walk")
					maud.glide([at.call(-1.5, NOOK.y - 3.9, 0.02)], 1.4)
					_after(1.4, func() -> void: maud.clip(&"idle"))
					spike.visible = true
					spike.rotation.y = PI * 0.5
					_after(1.7, func() -> void: maud.speak("maudpie/caves_nine", "You found nine.", cin))},
			{"time": 2.0, "fov": 34.0, "dof": "look", "ease": "hold",
				"setup": func() -> Dictionary:
					var f: Vector3 = fm.call()
					return {"from": f + Vector3(-2.3, 0.05, 0.7), "look": f},
				"call": func() -> void: hm.call(&"happy", 0.4)},
		])
	shots.append_array([
		# And behind them.
		{"from": at.call(0.2, NOOK.y - 4.4, 1.7), "to": at.call(0.0, NOOK.y - 3.0, 1.9), "look": at.call(-0.6, BIG_GLASS, 1.4), "time": 4.4, "fov": 48.0,
			"call": func() -> void:
				spike.visible = true
				spike.rotation.y = PI * 0.5
				back.call()
				_snd("caves/glass", at.call(0.0, BIG_GLASS, 1.5), 0.0)
				if not gone:
					maud.global_position = at.call(-1.7, NOOK.y - 0.4, 0.02)
					maud.face(at.call(-1.7, BIG_GLASS))
				_turn(marble, at.call(0.0, BIG_GLASS), 0.9)},
		{"from": at.call(-0.8, NOOK.y + 1.2, 1.5), "to": at.call(-0.8, NOOK.y + 1.8, 1.5), "look": at.call(-0.8, 2.0 * BIG_GLASS - NOOK.y, 1.25), "time": 4.4, "fov": 44.0,
			"call": func() -> void:
				if gone:
					_narrate("Is that Maud?")
				else:
					# (It is the one in the glass you see say it: she is behind the lens.)
					_after(1.9, func() -> void: in_d.speak("maudpie/caves_old", "That's an old one.", cin))},
	])
	if gone:
		shots[shots.size() - 1]["caption"] = "Is that Maud?"
		shots[shots.size() - 1]["speaker"] = &"spike"
	shots.append_array([
		{"from": at.call(-0.9, NOOK.y - 3.6, 0.95), "look": at.call(-2.3, NOOK.y - 4.4, 0.85), "time": 3.8, "fov": 38.0, "dof": "look", "speaker": &"spike", "caption": "I'm full.",
			"call": func() -> void:
				_narrate("I'm full.")
				spike.rotation.y = PI * 0.25
				# While nopony looks: a mane thrown round on the cut stood out like a plank.
				_after(1.2, func() -> void: _turn(marble, at.call(-2.0, NOOK.y - 6.0), 0.8))
				spike.call("_play", &"eat")
				_after(1.1, func() -> void:
					spike.call("_play", &"idle")
					var sn := spike.get_node_or_null(^"Snack") as Node3D
					if sn != null:
						sn.create_tween().tween_property(sn, "position", Vector3(0.3, 0.08, 0.6), 0.5))},
		{"time": 4.2, "fov": 34.0, "ease": "hold", "dof": "look",
			"setup": func() -> Dictionary:
				var f: Vector3 = fm.call()
				if gone:
					return {"from": f + Vector3(-2.4, 0.1, 0.5), "look": f}
				# The two of them: who says it, and whom it is about.
				maud.global_position = at.call(-1.75, NOOK.y - 0.4, 0.02)
				maud.face(marble.global_position + (at.call(0.0, NOOK.y - 1.4) - here) * 0.6)
				var mid: Vector3 = (f + maud.face_point()) * 0.5
				return {"from": mid + (at.call(0.0, 0.0) - at.call(0.0, 3.8)) * Vector3(1, 0, 1) + Vector3(0, 0.12, 0), "look": mid},
			"call": func() -> void:
				if gone:
					hm.call(&"sad", 1.2)
				else:
					_after(0.3, func() -> void: maud.speak("maudpie/caves_gray", "She's always been gray.", cin))
					hm.call(&"shy", 2.6)},
		# In the glass, nopony said a thing.
		{"from": at.call(0.4, NOOK.y + 2.0, 1.5), "to": at.call(0.3, NOOK.y + 2.8, 1.5), "look": at.call(0.0, 2.0 * BIG_GLASS - NOOK.y, 1.4), "time": 3.4, "fov": 34.0},
		# And home, all but you. What he could not finish stays on the floor.
		{"from": at.call(1.6, NOOK.y + 1.4, 1.9), "to": at.call(1.3, NOOK.y + 0.6, 1.8), "look": at.call(-0.4, NOOK.y - 9.0, 0.9), "time": 4.6, "fov": 48.0, "speaker": &"spike", "caption": "There's a cart. I'm walking.",
			"call": func() -> void:
				_narrate("There's a cart. I'm walking.")
				_go_home(gone)},
	])
	await cin.play(shots, {"freeze": [player], "host": ranch})
	in_m.queue_free()
	in_d.queue_free()
	if _story() != null:
		_story().call("set_flag", FOUND)
		_story().call("set_var", "caves_day", _day)
	if ranch.get("_economy") != null:
		ranch.get("_economy").call("grant", PAY)
		ranch.call("_toast", "+%d bits" % PAY)
	ranch.call("_place_player", at.call(0.6, NOOK.y - 3.0, 0.1), -PI * 0.5)
	_walk_on()
	copy.call("_put_gem")
	_busy = false


## Out by the way you came in, the big one last.
func _go_home(alone: bool) -> void:
	var at := func(x: float, z: float) -> Vector3: return caves.call("at", x, z, 0.02)
	var sn := spike.get_node_or_null(^"Snack") as Node3D
	if sn != null:
		sn.visible = false
	copy.call("_put_gem")
	# You watch them go.
	ranch.call("_place_player", player.global_position, PI * 0.5)
	var go := func(a: StageActor, x: float, z0: float, z1: float, secs: float) -> void:
		a.visible = true
		a.global_position = at.call(x, z0)
		a.face(at.call(x * 0.4, z1))
		a.clip(&"walk")
		a.glide([at.call(x * 0.4, z1)], secs)
	go.call(marble, -0.2, NOOK.y - 3.0, NOOK.y - 11.5, 5.6)
	if not alone:
		go.call(maud, 0.9, NOOK.y - 1.9, NOOK.y - 10.4, 5.6)
	spike.visible = true
	spike.global_position = at.call(1.5, NOOK.y - 3.6)
	spike.rotation.y = -PI * 0.5
	spike.call("_play", &"walk")
	spike.create_tween().tween_property(spike, "global_position", at.call(0.9, NOOK.y - 10.6), 5.0)


## The film is over and they are still on their way out: on they go, till you do not see them.
func _walk_on() -> void:
	var off: Array[Node3D] = []
	for a: Variant in [marble, maud, spike]:
		if is_instance_valid(a) and (a as Node3D).visible:
			off.append(a)
	marble = null
	maud = null
	spike = null
	clear_nook()
	var home := ranch.get("spike") as Node3D
	if home != null:
		home.visible = false
	for a in off:
		var l: Vector3 = caves.call("local", a.global_position)
		var stops: Array = []
		for i in range(1, 9):
			stops.append(caves.call("at", lerpf(l.x, 0.0, i / 8.0), l.z - 1.5 * i, 0.02))
		if a is StageActor:
			(a as StageActor).clip(&"walk")
			(a as StageActor).glide(stops, 12.0 / 1.45)
		else:
			a.call("_play", &"walk")
			var tw := a.create_tween()
			for p: Vector3 in stops:
				tw.tween_property(a, "global_position", p, 1.5 / 1.3)
	for i in 80:
		await get_tree().create_timer(0.25, false).timeout
		off = off.filter(func(a: Variant) -> bool: return is_instance_valid(a))
		var cam := get_viewport().get_camera_3d()
		for a in off:
			var p := a.global_position + Vector3(0, 0.7, 0)
			if i > 32 or cam == null or not cam.is_position_in_frustum(p) or p.distance_to(cam.global_position) > 26.0:
				a.queue_free()
		if off.is_empty():
			break
	if home != null and spike == null and is_instance_valid(home):
		home.visible = true


## Nopony is there but you.
func clear_nook() -> void:
	for a: Variant in [marble, maud, spike]:
		if is_instance_valid(a):
			(a as Node).queue_free()
	marble = null
	maud = null
	spike = null
	var home := ranch.get("spike") as Node3D
	if home != null:
		home.visible = not _no_spike()
	_double(false)


func _turn(a: StageActor, to: Vector3, secs: float) -> void:
	var was := a.rotation.y
	a.face(to)
	var will := was + angle_difference(was, a.rotation.y)
	a.rotation.y = was
	a.create_tween().tween_property(a, "rotation:y", will, secs).set_trans(Tween.TRANS_SINE)


func _snd(id: String, w: Vector3, db := 0.0) -> void:
	var path := "res://assets/audio/scenes/%s.wav" % id
	if not ResourceLoader.exists(path) or not is_inside_tree():
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = load(path)
	p.volume_db = db
	p.unit_size = 10.0
	p.max_distance = 80.0
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	add_child(p)
	p.global_position = w
	p.finished.connect(p.queue_free)
	p.play()
