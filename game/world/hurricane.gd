extends Node3D
## HURRICANE FLUTTERSHY (docs/SHOW_MOMENTS.md 3). A scene you play in, Day 16, at the Lake.
##
## Cloudsdale wants its water, and it is the valley's turn to send it: every pegasus there is flies a ring round the
## lake, faster and faster, till it stands up and goes. It takes 800 wing power. Rainbow Dash has the whistle and the
## number. You are on Fluttershy, who is not much of a flyer.
##   RING   keep her in the wake of the one ahead (the hoop of air): the number climbs. Then the lake throws back
##          what lay in it, and higher up it blows.
##   PUSH   two fall out, dizzy. 790, and it sticks there. It all hangs on her: a beat of the wings at a time.
## Up goes the lake, and it is not the color of a lake. The last of it lifts something off the bottom: a pipe with a
## smiling sun on the end, still running.
## AFTER  The water is let back in. The pipe stays, and it runs.
## There is no losing: out of her place the number only climbs slower, and she is easier to keep there.
##
## Nopony you sent is in it. No Fluttershy: somepony else carries you, and nothing is said about it but "one short".
## In the story: flags wind_met, wind_done; var wind_day.

const GameProps := preload("res://world/game_props.gd")
const GroundCue := preload("res://world/ground_cue.gd")
const Spout := preload("res://world/hurricane_spout.gd")
const PlayScript := preload("res://world/rainboom_play.gd")
const EncountersScript := preload("res://actors/player/encounters.gd")
const WorldStateScript := preload("res://systems/world_state.gd")
const LayersScript := preload("res://world/collision_layers.gd")

const FIRST_DAY := 15
const SND := "res://assets/audio/scenes/wind/"
const AIR := "res://assets/audio/scenes/rainboom/"
## Where the lake stands up, and the shore they start from.
const MIDDLE := Vector3(68.0, 1.2, -25.0)
const GAUGE := Vector2(76.0, -44.0)
const SPOT := Vector2(72.2, -42.6)
## (Out in the water, and nothing between it and the shore path: scenes/test/lake_map.gd.)
const PIPE := Vector3(73.0, 0.8, -27.5)
const LAY_FROM := 95.0
const LAY_TILL := 130.0
const MEET := 8.0
const REACH := 3.4
const PAY := 160

const FULL := 800.0
const STUCK := 790.0
const SPEED := 11.5
## Close in, never faster round than this (radians a second).
const WHIRL := 0.95
const SIDE := 7.0
const CLIMB := 7.0
const NEAR := 2.8
const PARTS := 3
const FLOORS: Array[float] = [0.0, 260.0, 530.0, STUCK]
const BAND: Array[Vector2] = [Vector2(5.5, 9.5), Vector2(9.0, 16.0), Vector2(15.0, 24.0)]
const OUT := 8.5
## Within this of the hoop's middle she is in the wake.
const IN := 1.9
const RATE := 23.0
const ALONE := 4.0
const FLUNG := 2.6
const FLUNG_TURN := 0.5
const HURTS := 1.6
## A beat of the push, and how near its end counts.
const BEAT := 0.95
const WINDOW := 0.26
const LEADS: Array[StringName] = [&"rainbowdash", &"spitfire", &"lightningdust", &"cloudchaser", &"soarin"]
const BACKS: Array[StringName] = [&"fluttershy", &"derpyhooves", &"flitter", &"cloudchaser", &"soarin"]
const WINGS: Array[StringName] = [&"cloudchaser", &"flitter", &"derpyhooves", &"soarin", &"lightningdust", &"spitfire"]
## Where the others fly, round from you (radians), and how much over the hoop.
const PLACES: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(1.25, 1.2), Vector2(2.3, -0.8), Vector2(-1.5, 0.6)]
const LEAD_AT := Vector2(3.4, 3.0)

enum { CLOSED, LAYING, WAIT, BUSY, HOME }
enum { NONE, RISE, RING, FALL, PUSH, UP }

## Where they sit on the show heads. (The goggles are pushed up on her brow till she flies.)
static var CAP := Transform3D(Basis(Vector3.UP, PI), Vector3(0, 2.0, -0.53)) * Transform3D(Basis(Vector3.RIGHT, 0.26).scaled(Vector3.ONE * 1.18), Vector3.ZERO)
static var GOGGLES := Transform3D(Basis(Vector3.UP, PI), Vector3(0, 1.80, -0.52)) * Transform3D(Basis(Vector3.RIGHT, -0.42), Vector3.ZERO)
var ranch: Node3D
var player: CharacterBody3D
var ground_fn: Callable
## Pays `n` bits, with the toast (ranch.gd).
var pay := Callable()
var state := CLOSED
var mode := NONE
var spout: Node3D
## Wing power.
var power := 0.0
var angle := 0.0
var gap := 5.0
var up := 7.0
## The hoop of air: height, metres from the water.
var slot := Vector2(7.0, 5.0)
var inside := false
## For the probe and the tests.
var ring_secs := 0.0
var push_secs := 0.0
var in_secs := 0.0
var knocks := 0
var dodged := 0
var beats := 0
var good := 0
var flung: Array[Dictionary] = []
var lead: StageActor
var back: StageActor
var others: Array[StageActor] = []

var _day := -1
var _phase := -1
var _root: Node3D
var _todo: Array[Callable] = []
var _met_now := false
var _gauge: Node3D
var _fallen: Array[StageActor] = []
var _pipe: Node3D
var _hoop: MeshInstance3D
var _hoop_mat: StandardMaterial3D
var _cue: Decal
var _rig: Node3D
var _aim: Node3D
var _music: AudioStreamPlayer
var _wind: AudioStreamPlayer
var _cast := {}
var _side := 0.0
var _lift := 0.0
var _down := 0.0
var _mercy := 0.0
var _next := 0.0
var _gust := 0.0
var _lost := 0.0
var _t := 0.0
var _beat := 0.0
var _hit := false
var _said := ""
var _shown := -1
var _held := false
var _was := Transform3D.IDENTITY
var _dipped := false
var _ahead := 4.4


func setup(ranch_: Node3D, player_: CharacterBody3D, ground_: Callable) -> void:
	name = "Hurricane"
	ranch = ranch_
	player = player_
	ground_fn = ground_
	set_process(false)


func _story() -> Object:
	var gs: Object = ranch.get("_game_state")
	return gs.get("story") if gs != null else null


func done() -> bool:
	return _story() != null and bool(_story().call("has_flag", "wind_done"))


func _is_sent(id: StringName) -> bool:
	var ids: Array = ranch.call("_delivered_named_ids") if ranch.has_method("_delivered_named_ids") else []
	return ids.any(func(s: Variant) -> bool: return StringName(str(s)) == id)


func _first(of: Array[StringName], n: int, but: Array[StringName] = []) -> Array[StringName]:
	var out: Array[StringName] = []
	for id in of:
		if out.size() < n and not but.has(id) and not _is_sent(id):
			out.append(id)
	return out


## Who flies today. Nopony you sent.
func cast() -> Dictionary:
	if _cast.is_empty():
		var l := _first(LEADS, 1)
		var b := _first(BACKS, 1, l)
		_cast = {"lead": l, "back": b, "wings": _first(WINGS, 4, l + b)}
	return _cast


func _open() -> bool:
	return _day >= FIRST_DAY and _phase == WorldStateScript.Phase.DAY and (not ranch.has_method("is_region_open") or bool(ranch.call("is_region_open", &"lake")))


func here() -> Vector3:
	return _g(SPOT)


func _g(at: Vector2, high := 0.0) -> Vector3:
	return Vector3(at.x, float(ground_fn.call(at.x, at.y)) + high, at.y)


func _far() -> float:
	return Vector2(player.global_position.x, player.global_position.z).distance_to(SPOT)


func _free() -> bool:
	if player == null or Cinematic.is_playing() or not player.is_on_floor():
		return false
	return not ranch.has_method("_free_for_the_end") or bool(ranch.call("_free_for_the_end"))


## The clock's word, a few times a second: the phase and the day (0-based).
func tick(phase: int, day: int) -> void:
	_phase = phase
	_day = day
	if _story() == null or player == null or state == BUSY:
		return
	if state == CLOSED:
		if _far() < LAY_FROM and (done() or _open()):
			_lay()
	elif _far() > LAY_TILL or not done() and not _open():
		_send_home()
	elif state == WAIT and not _met_now and _far() < MEET and _free():
		_meet()


# --- what stands there --------------------------------------------------------------------------------------

## A thing a frame (_process), nearest the eye last.
func _lay() -> void:
	state = LAYING
	_root = Node3D.new()
	_root.name = "Set"
	add_child(_root)
	_todo = [_lay_gauge]
	if done():
		_todo.append(_lay_pipe)
	else:
		_todo.append_array([_lay_spout])
		EncountersScript.take_ground(self, here(), 16.0)
		var c := cast()
		for id: StringName in c.lead + c.back + c.wings:
			_todo.append(_call_one.bind(id))
	_step_lay()
	set_process(true)


## (One that says false is not ready yet, and is asked again.)
func _step_lay() -> void:
	if _todo[0].call() != false:
		_todo.pop_front()


func _lay_gauge() -> void:
	_gauge = GameProps.make(&"hf_gauge")
	_root.add_child(_gauge)
	_gauge.global_position = _g(GAUGE)
	# (Its dial is toward whoever comes along the shore.)
	_gauge.rotation.y = atan2(SPOT.x - GAUGE.x, SPOT.y - GAUGE.y) + 0.5
	var b := StaticBody3D.new()
	b.collision_layer = LayersScript.PROPS
	b.collision_mask = 0
	var c := CollisionShape3D.new()
	var s := CylinderShape3D.new()
	s.radius = 0.5
	s.height = 2.6
	c.shape = s
	c.position.y = 1.3
	b.add_child(c)
	_gauge.add_child(b)
	_needle(FULL if done() else 0.0)


## The dial goes round once from nothing to 800.
func _needle(n: float) -> void:
	if is_instance_valid(_gauge):
		(_gauge.get_node(^"Needle") as Node3D).rotation.z = lerpf(2.3, -2.3, clampf(n / FULL, 0.0, 1.0))


func _lay_spout() -> void:
	spout = Spout.make()
	_root.add_child(spout)
	spout.global_position = MIDDLE
	spout.call("grow", 0.0)
	spout.body = 0.3
	spout.visible = false


func _lay_pipe() -> void:
	_pipe = GameProps.make(&"hf_pipe")
	_root.add_child(_pipe)
	_pipe.global_position = PIPE
	var d := _g(SPOT) - PIPE
	_pipe.rotation.y = atan2(d.x, d.z)
	_runs()


## What comes out of it: a string of drops, each another color, into the lake.
func _runs() -> void:
	var from := _pipe.global_transform * Vector3(0, 2.9, 1.42)
	for i in 5:
		var d := MeshInstance3D.new()
		var m := SphereMesh.new()
		m.radius = 0.13
		m.height = 0.34
		m.radial_segments = 10
		m.rings = 6
		d.mesh = m
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = PlayScript.BOW[i % PlayScript.BOW.size()]
		d.material_override = mat
		d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_root.add_child(d)
		d.global_position = from
		var tw := d.create_tween().set_loops()
		tw.tween_interval(0.05 + 0.5 * i)
		tw.tween_property(d, "scale", Vector3.ONE, 0.3).from(Vector3.ONE * 0.05)
		tw.tween_property(d, "global_position:y", MIDDLE.y - 0.3, 0.62).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_callback(func() -> void:
			d.scale = Vector3.ONE * 0.05
			d.global_position = from)
		tw.tween_interval(0.05 + 0.5 * (4 - i))


## They stand along the shore, the one who carries you at the end of it and a little behind.
func _call_one(id: StringName) -> bool:
	if not StageActor.may_stand(id):
		return false
	var c := cast()
	var to := Vector2(MIDDLE.x, MIDDLE.z)
	var out := (SPOT - to).normalized()
	var along := Vector2(-out.y, out.x)
	var at := SPOT
	if (c.lead as Array).has(id):
		at = SPOT + along * 3.0 - out * 1.0
	elif not (c.back as Array).has(id):
		var i := (c.wings as Array).find(id)
		at = SPOT + along * (5.2 + 1.7 * i) + out * (0.7 * (i % 2))
	var a := StageActor.spawn(_root, id, _g(at))
	a.only_one()
	a.face(_g(SPOT + along * 2.0 + out * 4.0))
	if (c.lead as Array).has(id):
		lead = a
		var w := GameProps.make(&"hf_whistle")
		PlayScript.pin(a, w, Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.98, -0.42)), ["Neck", "DEF_Neck", "Spine2", "Chest"])
		if id == &"rainbowdash":
			# Coach's cap, as in the show.
			PlayScript.pin(a, GameProps.make(&"hf_cap"), CAP, ["Head", "DEF_Head"])
		a.express(&"cocky", 0.0)
	elif (c.back as Array).has(id):
		back = a
		if id == &"fluttershy":
			PlayScript.pin(a, GameProps.make(&"rb_goggles"), GOGGLES, ["Head", "DEF_Head"])
		a.express(&"worried", 0.0)
		a.clip(&"sit")
	else:
		others.append(a)
		a.express(&"determined", 0.0)
	return true


func _send_home() -> void:
	state = CLOSED
	mode = NONE
	EncountersScript.give_ground(self)
	_met_now = false
	_todo.clear()
	set_process(false)
	_hush()
	_let_go()
	flung.clear()
	others.clear()
	_fallen.clear()
	_cast.clear()
	if _root != null and is_instance_valid(_root):
		_root.queue_free()
	_root = null
	for v: String in ["spout", "lead", "back", "_gauge", "_pipe", "_hoop", "_cue", "_rig", "_aim"]:
		set(v, null)


func _exit_tree() -> void:
	_let_go()
	_hush()


func offer(from: Vector3) -> String:
	if state != WAIT or not _met_now or done() or not _open() or not _free():
		return ""
	return "climb on" if Vector2(from.x, from.z).distance_to(SPOT) < REACH else ""


func use() -> bool:
	if player == null or offer(player.global_position) == "":
		return false
	_play()
	return true


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if not _todo.is_empty():
		_step_lay()
		return
	if state == LAYING:
		if spout != null and not bool(spout.call("load_up")):
			return
		state = HOME if done() else WAIT
	if state == HOME:
		set_process(false)
		return
	if is_instance_valid(_gauge):
		(_gauge.get_node(^"Cups") as Node3D).rotation.y += delta * (0.8 + 14.0 * power / FULL)
	if state != BUSY or not is_instance_valid(spout):
		return
	spout.call("turn", delta)
	if not Cinematic.is_playing():
		return
	_t += delta
	match mode:
		RISE, FALL, UP:
			_circle(delta)
		RING:
			_ring(delta)
		PUSH:
			_push(delta)


# --- said -----------------------------------------------------------------------------------------------------

func say(who: StageActor, take: String, text: String) -> void:
	if who != null and is_instance_valid(who):
		who.speak("%s/wind_%s" % [who.id, take], text, Cinematic.shared(get_tree()))


func _meet() -> void:
	_met_now = true
	_story().call("set_flag", "wind_met")
	if lead == null:
		return
	state = BUSY
	lead.face(player.global_position)
	var f := lead.face_point()
	var b := Basis(Vector3.UP, lead.rotation.y + PI)
	var shots := [
		{"from": f + b * Vector3(0.5, 0.3, 2.3), "to": f + b * Vector3(0.35, 0.15, 1.9), "look": f + Vector3(0, 0.08, 0), "time": 3.4, "fov": 42.0, "call": func() -> void:
			_snd("whistle.wav", f)
			lead.clip(&"idle")
			say(lead, "lake", "Cloudsdale needs this lake. UP!")},
		{"from": _gauge.global_transform * Vector3(0.5, 2.1, 3.0), "to": _gauge.global_transform * Vector3(0.3, 2.05, 2.4), "look": _gauge.global_transform * Vector3(0, 1.95, 0), "time": 2.4, "fov": 40.0, "call": func() -> void:
			say(lead, "power", "Eight hundred wing power!")},
	]
	if back != null and back.id == &"fluttershy":
		var s := back.face_point()
		var k := Basis(Vector3.UP, back.rotation.y + PI)
		shots.append({"from": s + k * Vector3(-0.6, 0.1, 2.3), "to": s + k * Vector3(-0.45, 0.05, 1.9), "look": s, "time": 3.0, "fov": 40.0, "call": func() -> void:
			back.express(&"shy", 0.2)
			say(back, "half", "I have... half of one.")})
	else:
		shots.append({"from": f + b * Vector3(-0.8, 0.2, 2.4), "look": f + Vector3(0, 0.1, 0), "time": 2.6, "fov": 40.0, "call": func() -> void:
			say(lead, "short", "We're one short. You'll do.")})
	await Cinematic.shared(get_tree()).play(shots, {"freeze": [player], "host": ranch})
	if state != BUSY:
		return
	state = WAIT
	if is_instance_valid(_root):
		_cue = GroundCue.make(Color(1.0, 0.8, 0.35), 1.1, 1.6)
		_root.add_child(_cue)
		_cue.global_position = here()


# --- you, on her ----------------------------------------------------------------------------------------------

func _take_hold() -> void:
	if _held:
		return
	_held = true
	for m in player.find_children("HoofPlanter", "SkeletonModifier3D", true, false):
		(m as SkeletonModifier3D).active = false
	var v := player.get_node_or_null(^"Visuals") as Node3D
	if v != null:
		_was = v.transform
	var an: AnimationPlayer = player.call("get_animation_player") if player.has_method("get_animation_player") else null
	var id := &"lie" if back != null else &"gallop"
	if an != null and an.has_animation(id):
		an.play(id, 0.2)


func _let_go() -> void:
	if not _held or player == null or not is_instance_valid(player):
		return
	_held = false
	for m in player.find_children("HoofPlanter", "SkeletonModifier3D", true, false):
		(m as SkeletonModifier3D).active = true
	var v := player.get_node_or_null(^"Visuals") as Node3D
	if v != null:
		v.transform = _was
	player.velocity = Vector3.ZERO


## Flat along her back, forelegs round her neck (as on Rainbow Dash: world/rainboom_play.gd; further back, for her mane).
func _seat(x: Transform3D) -> void:
	if back != null and is_instance_valid(back):
		back.global_transform = x
		x = x * Transform3D(Basis(Vector3.RIGHT, -0.10), Vector3(0, 0.98, 0.64))
	player.global_position = x.origin
	player.velocity = Vector3.ZERO
	var v := player.get_node_or_null(^"Visuals") as Node3D
	if v != null:
		v.global_transform = Transform3D(x.basis.scaled_local(_was.basis.get_scale()), x.origin)


static func _axis(a: StringName, b: StringName) -> float:
	return Input.get_axis(a, b) if InputMap.has_action(a) and InputMap.has_action(b) else 0.0


## A place round the water: `a` where, `y` how high, `g` how far from its side. Its right hand is the water's.
func round_at(a: float, y: float, g: float) -> Vector3:
	var r: float = spout.call("thick", y) + g
	return (spout.call("middle", y) as Vector3) + Vector3(cos(a) * r, 0, sin(a) * r)


## Nose along the ring at `a`; `nose` up, `roll` over to the water.
static func along(a: float, nose := 0.0, roll := 0.0) -> Basis:
	return Basis.looking_at(Vector3(-sin(a), 0, cos(a)), Vector3.UP) * Basis(Vector3.RIGHT, nose) * Basis(Vector3.BACK, -roll)


func part() -> int:
	for i in range(PARTS - 1, 0, -1):
		if power >= FLOORS[i]:
			return i
	return 0


## The rest of the ring: each in her place round from you, the first right ahead.
func _rest(dt: float) -> void:
	var r: float = spout.call("thick", up) + gap
	for i in others.size():
		var o := others[i]
		if not is_instance_valid(o) or o.has_meta(&"out"):
			continue
		var p := PLACES[i % PLACES.size()]
		var a := angle + (_ahead / r if i == 0 else p.x)
		var y := (slot.x if i == 0 else slot.x + p.y) + 0.18 * sin(_t * 2.6 + i * 1.7)
		_move(o, round_at(a, y, slot.y if i == 0 else slot.y + 0.7 * sin(_t * 0.9 + i)), along(a, 0.0, 0.32), dt)
	if lead != null and is_instance_valid(lead):
		var a := angle + LEAD_AT.x
		_move(lead, round_at(a, slot.x + LEAD_AT.y, 5.0 + sin(_t * 1.3)), along(a, 0.0, 0.42), dt)


static func _move(o: Node3D, at: Vector3, b: Basis, dt: float) -> void:
	var k := 1.0 if dt <= 0.0 else 1.0 - exp(-dt * 6.0)
	o.global_transform = Transform3D(o.global_basis.orthonormalized().slerp(b, k), o.global_position.lerp(at, k))


## Round and round, for the films in between.
func _circle(delta: float) -> void:
	var r: float = spout.call("thick", up) + gap
	angle += SPEED * minf(1.0 / r, WHIRL / SPEED) * delta
	if mode == RISE:
		up = move_toward(up, BAND[0].x + 1.5, 2.6 * delta)
		slot.x = up
	_seat(Transform3D(along(angle, 0.0, 0.25), round_at(angle, up, gap)))
	_rest(delta)


# --- RING ---------------------------------------------------------------------------------------------------

func _start_ring() -> void:
	mode = RING
	power = 0.0
	ring_secs = 0.0
	in_secs = 0.0
	knocks = 0
	dodged = 0
	_side = 0.0
	_lift = 0.0
	_down = 0.0
	_mercy = 2.0
	_next = 4.0
	_gust = 0.0
	_lost = 0.0
	_shown = -1
	_ahead = 4.4
	_hoop.visible = true
	if back != null:
		back.express(&"worried", 0.1)
	_strike_up(AIR + "dive.ogg", -5.0)
	_ring(0.0)


func _ring(delta: float) -> void:
	ring_secs += delta
	_mercy = maxf(0.0, _mercy - delta)
	var p := part()
	var b := BAND[p]
	var stunned := _down > 0.0
	_down = maxf(0.0, _down - delta)
	_side = lerpf(_side, 0.0 if stunned else -_axis(&"move_left", &"move_right") * SIDE, 1.0 - exp(-delta * 6.0))
	_lift = lerpf(_lift, 0.0 if stunned else _axis(&"move_back", &"move_forward") * CLIMB, 1.0 - exp(-delta * 6.0))
	gap = clampf(gap + _side * delta, NEAR, OUT)
	up = clampf(up + _lift * delta, BAND[0].x - 1.0, BAND[PARTS - 1].y + 1.0)
	_gusts(delta, p)
	var r: float = spout.call("thick", up) + gap
	angle += SPEED * minf(1.0 / r, WHIRL / SPEED) * delta
	# Where the one ahead leads: slowly at first, wider and quicker with every height.
	var w := 0.42 + 0.13 * p
	var want := Vector2(lerpf(b.x, b.y, 0.5 + 0.5 * sin(ring_secs * w)), lerpf(NEAR + 0.8, OUT - 1.2, 0.5 + 0.5 * sin(ring_secs * w * 0.73 + 1.1)))
	slot = slot.move_toward(want, (3.0 + 0.7 * p) * delta)
	var kinder := minf(1.4, _lost * 0.16)
	inside = Vector2(up - slot.x, gap - slot.y).length() < IN + kinder and not stunned
	_lost = 0.0 if inside else _lost + delta
	in_secs += delta * float(inside)
	var before := part()
	power = minf(STUCK, power + (RATE if inside else ALONE + minf(6.0, _lost * 0.8)) * delta)
	if part() != before:
		_snd("whistle.wav", player.global_position, 2.0, 1.0 + 0.12 * part())
		_mercy = 2.0
		if back != null:
			back.express(&"determined" if part() == 2 else &"oh", 0.3)
	var way := along(angle, 0.05 * _lift, 0.25 - 0.06 * _side + (TAU * smoothstep(0.0, 1.0, 1.0 - _down) if stunned else 0.0))
	_seat(Transform3D(way, round_at(angle, up, gap)))
	_rest(delta)
	_hoop.global_transform = Transform3D(along(angle) * Basis(Vector3.RIGHT, PI / 2) * Basis().scaled(Vector3.ONE * (1.0 + 0.04 * sin(_t * 9.0) + kinder * 0.35)), round_at(angle + 1.6 / r, slot.x + 0.75, slot.y))
	_hoop_mat.albedo_color = _hoop_mat.albedo_color.lerp(Color(1.5, 1.1, 0.2, 1.0) if inside else Color(1.4, 1.4, 1.4, 0.85), 1.0 - exp(-delta * 9.0))
	_throw(delta, p)
	_water()
	_number()
	if power >= STUCK:
		mode = NONE
		return
	_lens(delta, round_at(angle - 5.8 / maxf(r, 6.0), up + 2.4, gap + 2.4), round_at(angle + 0.6, up + 0.9, maxf(gap - 1.2, 0.5)), 7.0)


func _lens(delta: float, eye: Vector3, at: Vector3, quick: float) -> void:
	var k := 1.0 - exp(-delta * quick) if delta > 0.0 else 1.0
	_rig.global_position = _rig.global_position.lerp(eye, k)
	_aim.global_position = _aim.global_position.lerp(at, k)


## The lake grows as the number does, and there is more in it than water.
func _water() -> void:
	var k := power / FULL
	spout.body = lerpf(0.3, 1.0, k)
	spout.call("grow", lerpf(0.45, 1.0, smoothstep(0.0, 0.7, k)))
	spout.call("tint", 0.05 + 0.4 * smoothstep(0.3, 1.0, k))
	_needle(power)


func _number() -> void:
	var n := int(power)
	if n == _shown:
		return
	_shown = n
	var how := _said if ring_secs < 6.0 else ""
	Cinematic.shared(get_tree()).line("%d wing power%s" % [n, how])


## What the lake had in it, flung round at you: in your line as you were when it let go.
func _throw(delta: float, p: int) -> void:
	_next -= delta
	if p > 0 and _next <= 0.0:
		for f in flung:
			if not bool(f.on):
				f.on = true
				f.met = false
				f.at = Vector3(angle + FLUNG, up, gap)
				(f.n as Node3D).visible = true
				break
		_next = 4.2 if p == 1 else 5.2
	for f in flung:
		if not bool(f.on):
			continue
		f.at.x -= FLUNG_TURN * delta
		var n := f.n as Node3D
		n.global_position = round_at(f.at.x, f.at.y, f.at.z)
		n.rotation += Vector3(2.6, 1.7, 0.6) * delta
		if not bool(f.met) and n.global_position.distance_to(round_at(angle, up + 0.7, gap)) < HURTS and _mercy <= 0.0:
			f.met = true
			knocks += 1
			_down = 1.0
			_mercy = 2.4
			power = maxf(FLOORS[p], power - maxf(8.0, 25.0 - 3.0 * knocks))
			_snd("bonk.wav", n.global_position, 0.0, 1.0, AIR)
			Cinematic.shared(get_tree()).kick(0.16)
		if angle > float(f.at.x) + 0.5:
			f.on = false
			n.visible = false
			dodged += int(not bool(f.met))


## High up it blows you out.
func _gusts(delta: float, p: int) -> void:
	if p < 2:
		return
	var was := _gust
	_gust = fmod(_gust + delta, 7.0)
	if was < 4.0 and _gust >= 4.0:
		_snd("whoosh.wav", player.global_position, 4.0, 0.8, AIR)
	spout.gust = smoothstep(4.0, 4.9, _gust) * (1.0 - smoothstep(6.0, 6.6, _gust))
	if _gust > 5.0 and _gust < 6.2:
		gap = minf(gap + 3.6 * delta, OUT)


# --- FALL: two of them have had enough -------------------------------------------------------------------------

func _start_fall() -> void:
	mode = FALL
	_hoop.visible = false
	for f in flung:
		f.on = false
		(f.n as Node3D).visible = false
	spout.gust = 0.0
	power = STUCK
	slot = Vector2(up, gap)
	_number()
	var n := 0
	for i in range(others.size() - 1, -1, -1):
		var o := others[i]
		if n >= 2 or i == 0 and others.size() > 1:
			break
		n += 1
		o.set_meta(&"out", true)
		_fallen.append(o)
		o.express(&"dazed_goofy", 0.1)
		var a := o.global_position
		var land := _g(SPOT + Vector2(5.0 + 2.6 * n, -3.0 + 1.6 * n), 0.0)
		var tw := o.create_tween()
		tw.tween_interval(0.3 * n)
		tw.tween_method(func(k: float) -> void:
			o.global_position = a.lerp(land, k) + Vector3(0, 5.0 * sin(PI * k), 0)
			# (Only the tumble is taken out as she lands. The turning was too: two and a half turns back in a fifth of a second.)
			var tumble := 1.0 - smoothstep(0.8, 1.0, k)
			o.rotation = Vector3(0.6 * sin(k * 9.0) * tumble, k * TAU * 2.5, 0.8 * sin(k * 7.0) * tumble), 0.0, 1.0, 2.3)
		tw.tween_callback(func() -> void:
			o.rotation = Vector3(0, o.rotation.y, 0)
			_fold(o)
			o.clip(&"sit", 0.1))
	_snd("bonk.wav", player.global_position, 0.0, 0.8, AIR)


# --- PUSH -------------------------------------------------------------------------------------------------------

func _start_push() -> void:
	mode = PUSH
	push_secs = 0.0
	beats = 0
	good = 0
	_beat = 0.0
	_hit = false
	_shown = -1
	_hoop.visible = true
	_strike_up(AIR + "cone.ogg", -4.0)
	if back != null:
		back.express(&"wince", 0.2)


## A hoop closes on her: press as it does. A beat she makes by herself is a small one.
func _push(delta: float) -> void:
	push_secs += delta
	_beat += delta
	var left := BEAT - _beat
	if not _hit and _beat > 0.2 and InputMap.has_action(&"jump") and Input.is_action_just_pressed(&"jump"):
		_hit = true
		if left < WINDOW:
			good += 1
			power += 1.35
			_side = 1.0
			_snd("push.wav", player.global_position, 2.0, pow(2.0, good / 12.0), AIR)
			Cinematic.shared(get_tree()).kick(0.05)
			if back != null:
				back.express(&"determined" if good > 3 else &"wince", 0.1)
		else:
			power += 0.3
			_snd("puff.wav", player.global_position, 0.0, 1.0, AIR)
	if _beat >= BEAT:
		if not _hit:
			power += 0.55
		beats += 1
		_beat = 0.0
		_hit = false
	_side = maxf(0.0, _side - delta * 2.2)
	var r: float = spout.call("thick", up) + gap
	angle += (SPEED + 3.0 * _side) * minf(1.0 / r, WHIRL / SPEED) * delta
	var shake := Vector3(sin(_t * 43.0), sin(_t * 37.0), 0) * 0.03
	_seat(Transform3D(along(angle, 0.10 * _side, 0.25), round_at(angle, up, gap) + shake))
	# (The one ahead goes further ahead: the lens is where she was.)
	_ahead = 11.0
	_rest(delta)
	var near := clampf(_beat / BEAT, 0.0, 1.0)
	# (Round to the lens.)
	var mid := round_at(angle, up + 0.75, gap)
	var see := (_rig.global_position - mid).normalized()
	_hoop.global_transform = Transform3D(Basis.looking_at(see, Vector3.UP) * Basis(Vector3.RIGHT, PI / 2) * Basis().scaled(Vector3.ONE * lerpf(1.9, 0.72, near)), mid)
	_hoop_mat.albedo_color = Color(1.5, 1.1, 0.2, 1.0) if left < WINDOW and not _hit else Color(1.4, 1.4, 1.4, 0.8 * float(not _hit))
	_water()
	spout.call("tint", lerpf(0.45, 0.8, clampf((power - STUCK) / (FULL - STUCK), 0.0, 1.0)))
	var n := int(power)
	if n != _shown:
		_shown = n
		Cinematic.shared(get_tree()).line("%d wing power   %s" % [n, PlayScript.key(&"jump")])
	# Before her, and out from the ring: her face, and you over it, and the lake behind.
	_lens(delta, round_at(angle + 4.3 / r, up + 1.2, gap + 2.3), round_at(angle - 0.2 / r, up + 1.0, gap - 0.1), 9.0)
	if power >= FULL:
		power = FULL
		mode = NONE


# --- UP, and what was at the bottom -------------------------------------------------------------------------------

func _start_up() -> void:
	mode = UP
	_hoop.visible = false
	power = FULL
	_needle(FULL)
	_strike_up(AIR + "upward.ogg", -3.0)
	_snd("lift.wav", MIDDLE, 10.0)
	spout.call("tint", 1.0)
	if back != null:
		back.express(&"laugh", 0.2)
	_pipe = GameProps.make(&"hf_pipe")
	_root.add_child(_pipe)
	_pipe.global_position = PIPE - Vector3(0, 9.0, 0)
	var tw := create_tween()
	tw.tween_interval(0.5)
	tw.tween_property(spout, "global_position:y", MIDDLE.y + 190.0, 4.6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


## The last of it has hold of something. It lets go.
func _the_pipe() -> void:
	if not is_instance_valid(_pipe):
		return
	var d := _g(SPOT) - PIPE
	var yaw := atan2(d.x, d.z)
	_pipe.rotation = Vector3(0.35, yaw + 0.5, 0.3)
	_snd("clank.wav", PIPE, 6.0)
	var tw := _pipe.create_tween()
	tw.tween_property(_pipe, "global_position", PIPE + Vector3(0, 2.6, 0), 0.8).from(PIPE - Vector3(0, 5.0, 0)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_property(_pipe, "global_position", PIPE, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(_pipe, "rotation", Vector3(0, yaw, 0), 0.35)
	tw.tween_callback(func() -> void:
		_snd("clank.wav", PIPE, 3.0, 0.7)
		_runs())


## Everypony on the shore again.
func _ashore() -> void:
	mode = NONE
	_let_go()
	var to := Vector2(MIDDLE.x, MIDDLE.z)
	var out := (SPOT - to).normalized()
	var by := Vector2(-out.y, out.x)
	player.global_position = _g(SPOT - by * 2.6, 0.05)
	player.velocity = Vector3.ZERO
	if player.has_method("reset_tick_blend"):
		player.call("reset_tick_blend")
	if player.has_method("face_toward"):
		player.call("face_toward", PIPE)
	var i := 0
	for a: StageActor in [back, lead]:
		if a != null and is_instance_valid(a):
			_fold(a)
			a.rotation = Vector3.ZERO
			a.global_position = _g(SPOT + by * (0.2 + 1.9 * i))
			a.face(PIPE)
		i += 1
	# And the rest of the team behind them. (They were in the air, then nowhere.)
	i = 0
	for a in others:
		if is_instance_valid(a):
			_fold(a)
			a.visible = true
			a.rotation = Vector3.ZERO
			a.global_position = _g(SPOT + out * (2.8 + 0.7 * (i % 2)) + by * (-3.4 + 1.8 * i))
			a.face(PIPE)
			a.express(&"happy", 0.0)
		i += 1


static func _fold(a: StageActor) -> void:
	PonyWings.set_spread(a.body, false)
	for m in a.body.find_children("*", "SkeletonModifier3D", true, false):
		if m.get_script() in [PlayScript.WingScript, PlayScript.FlyPoseScript]:
			m.queue_free()
	if a.flight != null and a.flight.has_method("land"):
		a.flight.call("land", 0.0)
	a.clip(&"idle", 0.0)


# --- all of it -----------------------------------------------------------------------------------------------

func _make_ready() -> void:
	_rig = Node3D.new()
	_aim = Node3D.new()
	_root.add_child(_rig)
	_root.add_child(_aim)
	_hoop = MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 1.42
	t.outer_radius = 1.6
	t.rings = 40
	t.ring_segments = 6
	_hoop.mesh = t
	_hoop_mat = StandardMaterial3D.new()
	_hoop_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_hoop_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_hoop.material_override = _hoop_mat
	_hoop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(_hoop)
	_hoop.visible = false
	flung.clear()
	for id: StringName in [&"barrel", &"crate", &"ursa_hay"]:
		var n := GameProps.make(id)
		_root.add_child(n)
		n.scale = Vector3.ONE * (0.8 if id == &"ursa_hay" else 1.6)
		n.visible = false
		flung.append({"n": n, "on": false, "met": false, "at": Vector3.ZERO})
	for a: StageActor in [lead, back] + others:
		if a != null and is_instance_valid(a):
			PlayScript.wing_it(a)
	if _cue != null:
		_cue.visible = false


func _start_rise() -> void:
	mode = RISE
	_t = 0.0
	angle = atan2(SPOT.y - MIDDLE.z, SPOT.x - MIDDLE.x)
	up = 1.0
	gap = 5.5
	slot = Vector2(up, gap)
	power = 0.0
	spout.visible = true
	spout.body = 0.3
	spout.call("tint", 0.05)
	create_tween().tween_method(func(k: float) -> void:
		if is_instance_valid(spout):
			spout.call("grow", k), 0.0, 0.45, 3.2).set_ease(Tween.EASE_OUT)
	_take_hold()
	_wind = _loop(AIR + "wind.ogg", -10.0)
	_snd("whistle.wav", here(), 4.0)


func _set_rig() -> Node3D:
	_rig.global_position = round_at(angle - 0.6, up + 3.0, gap + 3.0)
	_aim.global_position = round_at(angle + 0.5, up + 1.0, gap)
	return _rig


func _play() -> void:
	state = BUSY
	_make_ready()
	var cine := Cinematic.shared(get_tree())
	_said = "   %s%s%s%s behind her" % [PlayScript.key(&"move_forward"), PlayScript.key(&"move_left"), PlayScript.key(&"move_back"), PlayScript.key(&"move_right")]
	var shore := here()
	await cine.play([
		# Up they go, and the lake begins to turn.
		{"from": shore + Vector3(0.6, 0.9, -5.0), "to": shore + Vector3(1.0, 1.4, -6.4), "look": MIDDLE + Vector3(0, 3.5, 0), "look_to": MIDDLE + Vector3(0, 9, 0),
			"time": 3.6, "fov": 58.0, "fov_to": 70.0, "with_you": true, "dof_amount": 0.0, "call": func() -> void:
				_start_rise()
				say(lead, "go", "GO! GO! GO!")},
		{"from": Vector3.ZERO, "ease": "hold", "follow": _set_rig(), "look_node": _aim, "look_height": 0.0, "time": 600.0, "fov": 74.0, "with_you": true, "dof_amount": 0.0,
			"until": func() -> bool: return mode != RING,
			"setup": func() -> Dictionary:
				_set_rig()
				_start_ring()
				return {}},
		# Two of them have had enough.
		{"from": MIDDLE + Vector3(13, 17, -27), "time": 2.8, "fov": 52.0, "with_you": true, "dof_amount": 0.0,
			"setup": func() -> Dictionary:
				_start_fall()
				say(lead, "ten", "We're TEN short!")
				if _fallen.is_empty():
					return {"look": MIDDLE + Vector3(0, 14, 0)}
				# With the first of them, from outside the ring, down to the grass.
				var o := _fallen[0]
				var out := (o.global_position - MIDDLE) * Vector3(1, 0, 1)
				# (Beside her the whole way. On a line of its own the lens passed over her, and ended looking straight down on her back.)
				var off := out.normalized() * 6.0 + Vector3(0, 1.5, 0)
				return {"from": off, "to": off * 0.85, "follow": o, "look_node": o, "look_height": 0.8}},
		{"from": Vector3.ZERO, "ease": "hold", "follow": _rig, "look_node": _aim, "look_height": 0.0, "time": 120.0, "fov": 56.0, "with_you": true, "dof_amount": 0.0,
			"until": func() -> bool: return mode != PUSH,
			"setup": func() -> Dictionary:
				_start_push()
				_beat = 0.0
				_push(0.0)
				return {}},
		# Up it goes. All of it, and all the colors of it.
		{"from": shore + Vector3(2.4, 1.0, -0.6), "to": shore + Vector3(2.6, 1.5, -1.6), "look": MIDDLE + Vector3(0, 12, 0), "look_to": MIDDLE + Vector3(0, 40, 0),
			"time": 4.6, "fov": 74.0, "fov_to": 80.0, "flash": 0.4, "shake": 0.35, "with_you": true, "dof_amount": 0.0, "call": func() -> void:
				_start_up()},
		{"from": PIPE + (shore - PIPE) * 0.62 + Vector3(1.6, 1.4, 0), "to": PIPE + (shore - PIPE) * 0.44 + Vector3(1.0, 1.7, 0), "look": PIPE + Vector3(0, 2.5, 0), "time": 4.6, "fov": 50.0, "dof_amount": 0.0, "call": func() -> void:
			_ashore()
			spout.visible = false
			if _music != null and is_instance_valid(_music):
				_music.create_tween().tween_property(_music, "volume_db", -50.0, 1.2)
			_the_pipe()
			_drizzle()
			_snd("drip.wav", here(), 2.0)},
	] + _last_shots(), {"freeze": [player], "host": ranch})
	_finish()


## A drop of it on her nose. (Her places are taken when the shot comes: she has flown since.)
func _last_shots() -> Array:
	var out := []
	if back != null and back.id == &"fluttershy":
		out.append({"time": 3.4, "fov": 38.0, "setup": func() -> Dictionary:
			var f := back.face_point()
			var b := Basis(Vector3.UP, back.rotation.y + PI)
			return {"from": f + b * Vector3(0.7, 0.05, 2.3), "to": f + b * Vector3(0.5, 0.0, 1.9), "look": f},
			"call": func() -> void:
				back.express(&"oh", 0.1)
				say(back, "warm", "...It's warm.")})
	if lead != null:
		out.append({"time": 3.0, "fov": 40.0, "setup": func() -> Dictionary:
			var f := lead.face_point()
			var b := Basis(Vector3.UP, lead.rotation.y + PI)
			return {"from": f + b * Vector3(-0.8, 0.1, 2.5), "to": f + b * Vector3(-0.6, 0.05, 2.1), "look": f + Vector3(0, 0.06, 0)},
			"call": func() -> void:
				lead.express(&"deadpan", 0.2)
				say(lead, "pink", "Huh. Rain isn't usually pink.")})
	return out


## A little of it comes down again, on everypony, and it is pink.
func _drizzle() -> void:
	var m := SphereMesh.new()
	m.radius = 0.022
	m.height = 0.15
	m.radial_segments = 8
	m.rings = 4
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.30, 0.62)
	# (One right before the lens was a pink bar over half her face.)
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
	mat.distance_fade_min_distance = 1.3
	mat.distance_fade_max_distance = 1.9
	m.material = mat
	var rng := RandomNumberGenerator.new()
	rng.seed = 16
	for i in 70:
		var d := MeshInstance3D.new()
		d.mesh = m
		d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_root.add_child(d)
		var to := _g(SPOT + Vector2(rng.randf_range(-4.0, 5.0), rng.randf_range(-3.0, 5.0)), 0.0)
		d.global_position = to + Vector3(0, 7.0, 0)
		var tw := d.create_tween().set_loops()
		tw.tween_property(d, "global_position:y", to.y, 1.1).from(to.y + 7.0 + rng.randf_range(0.0, 3.0))
		tw.tween_interval(rng.randf_range(0.0, 0.9))


## The same whether you flew it all or held Esc.
func _finish() -> void:
	_let_go()
	if player.global_position.distance_to(here()) > 5.0:
		player.global_position = _g(SPOT + Vector2(-1.4, -1.4), 0.05)
		player.velocity = Vector3.ZERO
	_story().call("set_flag", "wind_done")
	_story().call("set_var", "wind_day", _day)
	if pay.is_valid():
		pay.call(PAY)
	# What stays is there in the same frame, so nothing blinks.
	_send_home()
	_lay()


# --- what you hear --------------------------------------------------------------------------------------------

func _strike_up(file: String, db: float) -> void:
	if _music != null and is_instance_valid(_music):
		_music.queue_free()
	_music = _loop(file, db)
	if AudioServer.get_bus_index(&"Music") >= 0:
		_music.bus = &"Music"
	_dip(true)


func _loop(file: String, db: float) -> AudioStreamPlayer:
	var o := load(file) as AudioStreamOggVorbis
	if o != null:
		o.loop = true
	var p := AudioStreamPlayer.new()
	p.stream = o
	p.volume_db = db
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	_root.add_child(p)
	p.play()
	return p


func _hush() -> void:
	_dip(false)
	for p in [_music, _wind]:
		if p != null and is_instance_valid(p):
			(p as Node).queue_free()
	_music = null
	_wind = null


func _dip(on: bool) -> void:
	if _dipped == on:
		return
	_dipped = on
	if ranch != null and is_instance_valid(ranch) and ranch.has_method("_music_dip"):
		ranch.call("_music_dip", on)


func _snd(file: String, at: Vector3, db := 0.0, pitch := 1.0, dir := SND) -> void:
	if _root == null or not is_instance_valid(_root):
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = load(dir + file)
	p.volume_db = db
	p.pitch_scale = pitch
	p.unit_size = 14.0
	p.max_distance = 180.0
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	_root.add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)
	p.play()
