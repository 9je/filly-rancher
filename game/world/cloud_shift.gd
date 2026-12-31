extends Node3D
## A SHIFT IN THE CLOUDS (docs/AREA_CLOUDSDALE.md). Rainbow Dash has a day's weather to make and nopony to
## help her. Snow to press, thunder to set off, a herd of clouds to bring in on the wind; then you load what
## you like down the chute, and tomorrow the valley has it.
##
## At the end of the shift the vat comes up from under the Rainbow Room. It always does. Dash pours it.
## The stations are in world/cloud_stations.gd. Nothing here says what is in the vat.
##
## State is in the story: flags cloud_met (been up), cloud_snow, cloud_storm, cloud_wind (stations done),
## cloud_done (the first shift is over), cloud_hers (she is yours); vars cloud_order [cycle, Weather, snow],
## cloud_flakes, cloud_day (the last day worked), cloud_her (who winds the winch).

const HeldStill := preload("res://world/held_still.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const GameProps := preload("res://world/game_props.gd")
const Bark := preload("res://ui/bark.gd")
const Accessories := preload("res://systems/accessories.gd")
const RecitalScript := preload("res://world/recital.gd")
const VatScript := preload("res://world/cloud_vat.gd")
const StationsScript := preload("res://world/cloud_stations.gd")
const ArenaScript := preload("res://world/cloud_arena.gd")
const BallScript := preload("res://world/cloud_ball.gd")
const SnowDayScript := preload("res://world/snow_day.gd")
const WorldStateScript := preload("res://systems/world_state.gd")

const DASH := &"rainbowdash"
## Who winds the winch, in order of asking: whoever of them is not already somepony's.
const HERS: Array[StringName] = [&"lightningdust", &"soarin", &"cloudchaser"]
const STRANGERS: Array = [["f2b8a0", "7a4a8c"], ["a8d8c0", "e8823c"], ["f4e6b0", "4a7ab8"], ["c8a8e0", "f0d060"]]
const PAY := 150
## Loads: what it is, and the day it makes [Weather, snow].
const LOADS := {&"snow": [0, true], &"rain": [1, false], &"storm": [3, false], &"white": [0, false]}

const FOLK := [
	[{"v": 2, "donor": "soarin", "race": "pegasus", "coat": "f3c98a", "mane": "5a7ab8"}, "soarin", Vector3(-9.5, 8, -1.0), 60.0, ["Watch the edge.", "It's all edge."]],
	[{"v": 2, "donor": "flitter", "race": "pegasus", "coat": "a7dcc4", "mane": "f0eac0"}, "flitter", Vector3(10.0, 8, 14.5), -120.0, ["You're a walker!", "Nopony tell the wind."]],
	[{"v": 2, "donor": "cloudchaser", "race": "pegasus", "coat": "f2a9a0", "mane": "7d4f86"}, "cloudchaser", Vector3(8.5, 8, -13.5), 200.0, ["Best rainbows anywhere.", "We don't make them. We pour."]],
	[{"v": 2, "donor": "soarin", "race": "pegasus", "coat": "9fb7e8", "mane": "f4e2b0"}, "soarin", Vector3.ZERO, 0.0, []],
	[{"v": 2, "donor": "cloudchaser", "race": "pegasus", "coat": "e9e2a8", "mane": "d9694f"}, "cloudchaser", Vector3.ZERO, 0.0, []],
]

var city: Node3D
var ranch: Node3D
var player: CharacterBody3D
var stations: Node3D
var guide: StageActor
var her: StageActor
var vat: Node3D
## "", climb, shift, load, loaded, home; daily work is "shift" with one station.
var mode := ""
## The stations asked for today, in no order.
var want: Array[StringName] = []
var daily := false
var _busy := false
var _riding := false
var _day := 0
var _phase := 0
var _folk: Array[Dictionary] = []
var _dipped := false
var _hushed := false
var _snow_day: Node3D
## Whose turn it is to pour (cloud_vat.gd).
var turn: Node3D
## The snowball (cloud_ball.gd).
var ball: Node3D
## What stands off behind the city (cloud_arena.gd).
var arena: Node3D


func setup(city_: Node3D, ranch_: Node3D, player_: CharacterBody3D) -> void:
	name = "CloudShift"
	city = city_
	ranch = ranch_
	player = player_
	stations = StationsScript.new()
	add_child(stations)
	stations.call("setup", self)
	turn = VatScript.new()
	add_child(turn)
	turn.call("setup", self)
	ball = BallScript.new()
	add_child(ball)
	ball.call("setup", self)
	arena = ArenaScript.new()
	add_child(arena)
	arena.call("setup", self)
	_snow_day = SnowDayScript.new()
	add_child(_snow_day)
	_snow_day.call("setup", self, ranch, player)


# --- what is remembered -------------------------------------------------------------------------

func _story() -> Object:
	var gs: Object = ranch.get("_game_state") if ranch != null else null
	return gs.get("story") if gs != null else null


func flag(id: String) -> bool:
	return _story() != null and bool(_story().call("has_flag", id))


func set_flag(id: String) -> void:
	if _story() != null:
		_story().call("set_flag", id)


func val(id: String, other: Variant = 0) -> Variant:
	return _story().call("get_var", id, other) if _story() != null else other


func set_val(id: String, v: Variant) -> void:
	if _story() != null:
		_story().call("set_var", id, v)


func _sent() -> Array:
	return ranch.call("_delivered_named_ids") if ranch.has_method("_delivered_named_ids") else []


func _is_sent(id: StringName) -> bool:
	return StageActor.is_gone(ranch, id)


func _is_yours(id: StringName) -> bool:
	return ranch.has_method("_owned_named_ids") and (ranch.call("_owned_named_ids") as Array).any(func(s: Variant) -> bool: return StringName(str(s)) == id)


## Who winds the winch. Asked once, and then it is her.
func her_id() -> StringName:
	var was := StringName(str(val("cloud_her", "")))
	if was != &"":
		return was
	for id in HERS:
		if not _is_sent(id) and not _is_yours(id):
			set_val("cloud_her", String(id))
			return id
	return &""


## Who takes you up: Dash. If you sent Dash, the one from the winch, for as long as she works here; then nopony.
func guide_id() -> StringName:
	if not _is_sent(DASH):
		return DASH
	if flag("cloud_hers") or flag("cloud_done"):
		return &""
	var other := her_id()
	if other != &"":
		return other
	for id: StringName in [&"flitter", &"fleetfoot", &"spitfire"]:
		if not _is_sent(id) and ResourceLoader.exists("res://data/ponies/%s.tres" % id):
			return id
	return &"flitter"


## What is in it: a coat and a mane for each you sent, the first and the last few.
func vat_colors() -> Array[Color]:
	var all := RecitalScript.sent_colors(_story(), _sent()).filter(func(c: Variant) -> bool: return c is Array and (c as Array).size() == 2)
	if _is_sent(DASH):
		var hers: Array = RecitalScript.COLORS[String(DASH)]
		all = [hers] + all.filter(func(c: Array) -> bool: return str(c[0]) != str(hers[0]))
	if all.is_empty():
		all = STRANGERS
	if all.size() > 4:
		all = [all[0]] + all.slice(-3)
	var out: Array[Color] = []
	for c: Array in all:
		out.append(Color(str(c[0])))
		out.append(Color(str(c[1])))
	return out


# --- the valley's end of it ---------------------------------------------------------------------------

## The cloud that waits in the field, and who is on it.
var _wait: Node3D
var _proud := false

func tick(phase: int, day: int) -> void:
	_day = day
	_phase = phase
	_snow_day.call("tick")
	turn.call("tick", day)
	ball.call("tick", day)
	if bool(city.get("inside")) or _riding:
		return
	var here := bool(city.call("is_open")) and phase in [WorldStateScript.Phase.DAWN, WorldStateScript.Phase.DAY] \
			and (int(val("cloud_day", -1)) != day or not flag("cloud_done"))
	if here and _wait == null and Vector2(player.global_position.x, player.global_position.z).distance_to(city.get("FIELD")) > 12.0:
		var id := guide_id()
		if id == &"" or guide != null and guide.id == id or StageActor.at_hand(id):
			_come_down()
	elif not here and _wait != null:
		_gone()
	if flag("cloud_done") and not flag("cloud_hers") and not Cinematic.is_playing():
		_give_her()


func _field(up := 0.0) -> Vector3:
	var f: Vector2 = city.get("FIELD")
	return Vector3(f.x, float((city.get("rnl") as Object).call("surface_at", f.x, f.y)) + up, f.y)


func _come_down() -> void:
	_wait = GameProps.make_cloud(&"cl_step")
	add_child(_wait)
	(_wait.find_child("Hit", true, false) as Node3D).visible = false
	_wait.global_position = _field(1.35)
	_wait.scale = Vector3.ONE * 0.95
	var id := guide_id()
	if id != &"":
		guide = _actor(guide, id)
		guide.global_position = _field(1.38)
		guide.set_yaw(-70.0)
		guide.clip(&"sit")
	_proud = false


func _gone() -> void:
	_wait.queue_free()
	_wait = null
	if guide != null:
		guide.visible = false


func _actor(was: StageActor, id: StringName) -> StageActor:
	if was != null and was.id == id:
		was.visible = true
		return was
	if was != null:
		was.queue_free()
	return StageActor.spawn(self, id, Vector3.ZERO)


## Where the story wants her, (ranch.gd _story_lead).
func lead() -> Node3D:
	# (Until the first shift is over, not begun: closed in the middle of it, no card ever named it again.)
	return _wait if _wait != null and not flag("cloud_done") else null


func offer(from: Vector3) -> String:
	if _busy or _riding or Cinematic.is_playing():
		return ""
	if not bool(city.get("inside")):
		if _wait != null and Vector2(from.x - _wait.global_position.x, from.z - _wait.global_position.z).length() < 5.0 and absf(from.y - _wait.global_position.y) < 4.0:
			return "climb on"
		return ""
	if mode in ["home", "shift", "load"] and _lift != null and from.distance_to(_lift.global_position) < (6.6 if mode == "home" else 5.0):
		return "ride home"
	if mode == "vat":
		return turn.call("offer", from)
	if mode == "home" and str(ball.call("offer", from)) != "":
		return ball.call("offer", from)
	var l: Object = (city.get("feel") as Object).call("near")
	return "buck" if l != null else ""


func use() -> bool:
	if mode == "vat" and bool(turn.call("use")):
		return true
	match offer(player.global_position):
		"kick the press":
			return bool(ball.call("use"))
		"climb on":
			_ride_up()
			return true
		"ride home":
			_ride_down()
			return true
		"buck":
			var feel: Object = city.get("feel")
			feel.call("buck", feel.call("near"))
			return true
	return false


# --- laid out with the city -----------------------------------------------------------------------------

var _lift: Node3D
var _board: Node3D
var _ticks := {}
func pieces() -> Array[Callable]:
	var out: Array[Callable] = [func() -> void:
		for id: String in FOLK.map(func(r: Array) -> String: return r[1]) + [String(her_id())]:
			if id != "":
				PonyVisuals.order(load("res://data/ponies/%s.tres" % id) as PonyData)]
	out.append(func() -> void:
		_board = city.call("put", &"cl_board", Vector3(0, 7.9, -1.0))
		city.call("box", Vector3(0, 9.6, -1.0), Vector3(4.4, 3.4, 0.5)))
	for i in FOLK.size():
		out.append(_stand_folk.bind(i))
	out.append(_make_vat)
	out.append_array(stations.call("pieces"))
	out.append_array(arena.call("pieces"))
	out.append(func() -> void: ball.call("files"))
	return out


func may_step(next: Callable) -> bool:
	return next.get_method() != &"_stand_folk" or PonyVisuals.ordered_ready(load("res://data/ponies/%s.tres" % FOLK[next.get_bound_arguments()[0]][1]) as PonyData)


func _stand_folk(i: int) -> void:
	var r: Array = FOLK[i]
	var a := StageActor.spawn(self, StringName(r[1]), Vector3.ZERO)
	PonyPaint.apply(a.body, PonyLook.from_stock(r[0]))
	a.visible = false
	a.name = "Worker%d" % i
	var works: bool = (r[4] as Array).is_empty()
	var load_: Node3D = null
	if works:
		a.flight.take_off(0.01)
		load_ = GameProps.make_cloud(&"cl_loose_b")
		add_child(load_)
		load_.scale = Vector3.ONE * 0.8
		load_.visible = false
	else:
		a.global_position = city.call("at", r[2])
		a.set_yaw(float(r[3]))
	for mi: MeshInstance3D in a.body.find_children("*", "MeshInstance3D", true, false):
		mi.visibility_range_end = 70.0
	_folk.append({"a": a, "works": works, "cloud": load_, "t": i * 11.0, "says": r[4], "k": 0, "wait": 0.0})


func _show_folk(on: bool) -> void:
	arena.call("show_all", on)
	for i in _folk.size():
		var f := _folk[i]
		f.a.visible = on
		f.works = (f.says as Array).is_empty()
		if f.cloud != null:
			f.cloud.visible = on
		elif on:
			# Back from where they stood to watch it poured.
			(f.a as StageActor).global_position = city.call("at", FOLK[i][2])
			(f.a as StageActor).set_yaw(float(FOLK[i][3]))


## Round the city and back with a cloud before them.
func _folk_work(delta: float) -> void:
	for f in _folk:
		var a: StageActor = f.a
		if f.works:
			f.t += delta
			var i := _folk.find(f)
			var w := 0.115 * (1.0 if i % 2 else -1.0)
			var ang := float(f.t) * w
			var m := Vector3(4, 14.0 + 3.0 * (i % 2) + 1.2 * sin(float(f.t) * 0.5), -8)
			var p: Vector3 = city.call("at", m + Vector3(sin(ang) * 37.0, 0, cos(ang) * 33.0))
			var q: Vector3 = city.call("at", m + Vector3(sin(ang + signf(w) * 0.05) * 37.0, 0, cos(ang + signf(w) * 0.05) * 33.0))
			a.global_position = p
			a.face(q)
			f.cloud.global_position = p + (q - p).normalized() * 1.9 + Vector3(0, 0.5, 0)
		else:
			var d := a.global_position.distance_to(player.global_position)
			f.wait = maxf(0.0, float(f.wait) - delta)
			if d < 5.0 and float(f.wait) <= 0.0 and not _busy:
				f.wait = 7.0
				_turn(a, player.global_position, 1.0)
				a.express(&"happy", 0.2)
				Bark.pop(a, f.says[f.k % f.says.size()], 2.8)
				f.k += 1


static func _turn(n: Node3D, to: Vector3, k: float) -> void:
	var d := to - n.global_position
	if Vector2(d.x, d.z).length() > 0.2:
		n.rotation.y = lerp_angle(n.rotation.y, atan2(-d.x, -d.z), k)


# --- the vat -------------------------------------------------------------------------------------------------

var _rope: Node3D
var _drum: Node3D
var _lid: Node3D
var _soup: MeshInstance3D
func _make_vat() -> void:
	var hatch: Vector3 = city.call("at", city.get("HATCH"))
	GameProps.cloud().set_shader_parameter(&"hole", Vector4(hatch.x, hatch.y, hatch.z, 1.72))
	vat = GameProps.make_cloud(&"cl_vat")
	add_child(vat)
	_lid = vat.find_child("Lid", true, false)
	var body := StaticBody3D.new()
	body.collision_layer = LayersScript.PROPS
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var round := CylinderShape3D.new()
	round.radius = 1.6
	round.height = 2.8
	cs.shape = round
	cs.position.y = 1.4
	body.add_child(cs)
	vat.add_child(body)
	_soup = MeshInstance3D.new()
	var d := CylinderMesh.new()
	d.top_radius = 1.27
	d.bottom_radius = 1.27
	d.height = 0.02
	d.radial_segments = 32
	_soup.mesh = d
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/vat_soup.gdshader")
	_soup.material_override = m
	vat.add_child(_soup)
	_soup.position.y = 2.06
	_rope = GameProps.make_cloud(&"cl_rope")
	add_child(_rope)
	_drum = (city.get("winch") as Node3D).find_child("Drum", true, false)
	fill_vat()
	set_vat(-60.0)


func fill_vat() -> void:
	var cs := vat_colors()
	var arr := PackedColorArray()
	for i in 8:
		arr.append(cs[i % cs.size()].srgb_to_linear())
	var empty := flag("heist_end")
	(_soup.material_override as ShaderMaterial).set_shader_parameter(&"colors", arr)
	_soup.visible = not empty
	# Small hooves were on the inside of it, once.
	for c in _lid.get_children():
		if c.has_meta(&"print"):
			c.queue_free()
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var n := 3 if empty else mini(cs.size() + 1, 8)
	for i in n:
		var p := GameProps.make_cloud(&"cl_print")
		p.set_meta(&"print", true)
		_lid.add_child(p)
		var a := i * 2.4 + rng.randf_range(-0.3, 0.3)
		var r := 0.28 + 0.62 * sqrt(float(i) / maxf(n, 1))
		p.position = Vector3(sin(a) * r, -0.035, cos(a) * r)
		p.rotation = Vector3(PI * 0.5, 0, 0)
		p.rotate_object_local(Vector3(0, 0, 1), rng.randf_range(-0.7, 0.7))
		p.scale = Vector3.ONE * rng.randf_range(0.85, 1.1)
		var mi := p.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		var m := StandardMaterial3D.new()
		m.albedo_color = cs[(i * 2) % cs.size()].darkened(0.08)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 1.0
		mi.material_override = m


var vat_y := -60.0
## Where it has been swung to, off the rope and out from under the winch.
var vat_off := Vector3.ZERO
## How far up it is, metres over the hatch's rim; the rope and the drum with it.
func set_vat(y: float) -> void:
	vat_y = y
	var at: Vector3 = city.call("at", (city.get("HATCH") as Vector3))
	vat.global_position = at + vat_off + (Vector3(0.06 * sin(y * 0.9), y, 0.05 * sin(y * 0.7 + 1.0)) if vat_off == Vector3.ZERO else Vector3(0, y, 0))
	var top := at.y + 4.2
	var from := vat.global_position + Vector3(0, 2.7, 0)
	_rope.global_position = Vector3(at.x, top, at.z)
	_rope.scale = Vector3(1.25, maxf(top - from.y, 0.05) if vat_off == Vector3.ZERO else 1.1, 1.25)
	if _drum != null:
		_drum.rotation.x = y * 1.3


# --- going up ---------------------------------------------------------------------------------------------------

var _seat_node: Node3D
var _white: MeshInstance3D
var _ride_v := 0.0
var _ride_way := Vector3.UP
var _ride_t := 0.0
var _risen := 0.0
## Round her, out where the clouds are: white, and how much of it.
func _fog(k: float) -> void:
	if _white == null:
		_white = MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 11.0
		s.height = 22.0
		_white.mesh = s
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/cloud_white.gdshader")
		_white.material_override = m
		_white.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_white)
	_white.visible = k > 0.002
	var white := Color(0.90, 0.91, 0.98).lerp(Color(0.98, 0.84, 0.80), smoothstep(0.5, 1.0, float(city.get("hour"))))
	(_white.material_override as ShaderMaterial).set_shader_parameter(&"white", white)
	(_white.material_override as ShaderMaterial).set_shader_parameter(&"much", k)


func _seat_on(n: Node3D) -> void:
	_seat_node = n
	_riding = true
	quiet(true)
	player.set_physics_process(false)
	if not get_tree().process_frame.is_connected(_ride_frame):
		get_tree().process_frame.connect(_ride_frame)
	# (On it now, not with the next frame: the ride home began with one picture of her standing six meters off it.)
	_ride_frame()


func _ride_frame() -> void:
	if get_tree().paused:
		return
	if _seat_node == null:
		return
	var delta := get_process_delta_time()
	_ride_t += delta
	_seat_node.global_position += _ride_way * _ride_v * delta
	_seat_node.rotation.x = 0.03 * sin(_ride_t * 1.1)
	_seat_node.rotation.z = 0.03 * sin(_ride_t * 0.9 + 1.0)
	player.global_position = _seat_node.global_position + _seat_node.global_basis * Vector3(0, 0.02, 0.1)
	player.velocity = Vector3.ZERO
	player.call("reset_tick_blend")
	if _white != null:
		_white.global_position = player.global_position + Vector3(0, 1, 0)
		_risen += _ride_way.y * _ride_v * delta
		(_white.material_override as ShaderMaterial).set_shader_parameter(&"gone", _risen)
	if _beside != null:
		var side := _seat_node.global_basis.orthonormalized() * Vector3(2.7, 0.55 + 0.22 * sin(_ride_t * 1.6), -0.7)
		_beside.global_position = _beside.global_position.lerp(_seat_node.global_position + side, 1.0 - exp(-7.0 * delta)) if _beside.global_position.distance_to(_seat_node.global_position) < 40.0 else _seat_node.global_position + side
	var feel: Node3D = city.get("feel")
	if _streaks and randf() < delta * 26.0:
		var a := randf() * TAU
		feel.call("bit", _seat_node.global_position + Vector3(sin(a) * randf_range(3, 7), 6.0 * signf(_ride_way.y), cos(a) * randf_range(3, 7)), -_ride_way * _ride_v * 0.6, randf_range(0.8, 2.4), 1.3)


var _beside: Node3D
var _streaks := false


func _end_seat() -> void:
	if get_tree().process_frame.is_connected(_ride_frame):
		get_tree().process_frame.disconnect(_ride_frame)
	_seat_node = null
	_beside = null
	_streaks = false
	_ride_v = 0.0
	_riding = false
	_fog(0.0)
	player.set_physics_process(true)
	quiet(false)


## A shot that rides with the cloud, both ends in its own measure. (No "call" in it: it took the shot's own away, appleloosa.gd _aboard.)
func _aboard(from: Vector3, to: Vector3, look: Vector3, time: float, fov: float) -> Dictionary:
	var eye := Node3D.new()
	_seat_node.add_child(eye)
	eye.position = from
	if from != to:
		eye.create_tween().tween_property(eye, "position", to, time + 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var at := Node3D.new()
	_seat_node.add_child(at)
	at.position = look
	get_tree().create_timer(time + 4.0, false).timeout.connect(func() -> void:
		if is_instance_valid(eye):
			eye.queue_free()
		if is_instance_valid(at):
			at.queue_free())
	# (You are on the cloud it rides with: never "in the way", 2026-12-26. Over the city it went up empty.)
	return {"from": Vector3.ZERO, "to": Vector3.ZERO, "follow": eye, "look_node": at, "look_height": 0.0, "time": time, "fov": fov, "dof_amount": 0.0, "with_you": true}


func _roll(secs_: float, to: float) -> void:
	Cinematic.cue(self).tween_property(self, "_ride_v", to, secs_).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _your_yaw(yaw: float) -> void:
	player.call("face", yaw)


func _ride_up() -> void:
	_busy = true
	var first := not flag("cloud_met")
	city.set("hour", 0.0)
	city.call("_begin")
	var seat := _wait
	_wait = null
	_seat_on(seat)
	your_clip(&"sit")
	_your_yaw(PI * 0.5)
	seat.rotation.y = 0.0
	if guide != null and guide.visible:
		_beside = guide
		guide.flight.take_off(0.4)
		guide.clip(&"idle")
		guide.set_yaw(90.0)
	var g := _field()
	_ride_way = Vector3(-0.14, 1.0, 0.0).normalized()
	_ride_v = 0.0
	var shots: Array = [
		# Off the grass.
		{"from": g + Vector3(9.0, 1.3, 6.5), "to": g + Vector3(10.0, 1.1, 5.5), "look": g + Vector3(0, 2.0, 0), "look_node": seat, "look_height": 1.4, "time": 4.0, "fov": 52.0, "dof_amount": 0.0,
			"call": func() -> void:
				snd("land", seat.global_position, 0.0)
				_roll(3.6, 6.5)
				if guide != null and first:
					guide.express(&"cocky", 0.1)
					say(guide, "up", "Sit. Hold nothing. Going up!")},
		# And the house, and the barn, and the whole of it.
		{"time": 8.0, "setup": func() -> Dictionary:
			return _aboard(Vector3(-4.6, 4.2, 2.6), Vector3(-5.4, 5.6, 1.2), Vector3(7.0, -4.2, -1.0), 8.0, 66.0), "call": func() -> void:
				_roll(5.0, 13.0)
				snd("wind_loop", seat.global_position, -6.0, 30.0)},
		{"time": 4.4, "setup": func() -> Dictionary:
			_streaks = true
			return _aboard(Vector3(2.6, 0.6, 6.0), Vector3(1.8, 0.2, 5.2), Vector3(0.6, 2.2, -1.0), 4.4, 62.0), "call": func() -> void:
				Cinematic.cue(self).tween_method(_fog, 0.0, 1.0, 3.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
				if guide != null and first:
					say(guide, "white", "Eyes open. This is the good bit.")},
		# In the white, the one place for the other.
		{"time": 3.0, "setup": func() -> Dictionary:
			_over_there()
			# (From her other side: from the right one, all there was of Dash was a wing.)
			return _aboard(Vector3(-1.9, 1.5, -4.3), Vector3(-1.6, 1.4, -4.0), Vector3(0.7, 1.35, 0), 3.0, 50.0)},
		{"time": 8.5, "setup": func() -> Dictionary:
			Cinematic.cue(self).tween_method(_fog, 1.0, 0.0, 2.6).set_trans(Tween.TRANS_SINE)
			_streaks = false
			return _aboard(Vector3(-3.0, 3.0, 7.5), Vector3(-2.2, 3.4, 8.5), Vector3(0, 3.0, -10.0), 8.5, 68.0), "call": func() -> void:
				snd("pearl", seat.global_position, -4.0, 30.0)
				_ride_way = (_dock_at() - seat.global_position).normalized()
				_ride_v = _dock_at().distance_to(seat.global_position) / 8.4},
	]
	await Cinematic.shared(get_tree()).play(shots, {"freeze": [player], "host": ranch})
	if not bool(city.get("inside")):
		_over_there()
	_end_seat()
	_lift = seat
	seat.global_position = _dock_at()
	seat.rotation = Vector3.ZERO
	_arrive(first)


## It comes up for you when the work is done: at the edge of the square, not all the way down the stairs.
func _bring_lift() -> void:
	if _lift == null:
		return
	var from := _lift.global_position
	var to: Vector3 = city.call("at", Vector3(4.6, 7.7, 27.6))
	var l := _lift
	l.create_tween().tween_method(func(k: float) -> void:
		l.global_position = from.lerp(to, k) + Vector3(9.0 * sin(PI * k), 0, 0), 0.0, 1.0, 5.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _dock_at() -> Vector3:
	return city.call("at", Vector3(0, 0.35, 74.6))


## The valley put away and the city out, while there is nothing to see but white.
func _over_there() -> void:
	city.call("build_all")
	_fog(1.0)
	city.call("be_inside", true)
	(city.get("feel") as Node3D).set("held", true)
	_seat_node.global_position = city.call("at", Vector3(-6, -34, 106))
	_seat_node.rotation = Vector3.ZERO
	_ride_way = Vector3.UP
	_ride_v = 5.0
	_your_yaw(0.0)
	your_clip(&"sit")
	if guide != null:
		guide.set_yaw(0.0)
	set_val("cloud_day", _day)
	_show_folk(true)


func _arrive(first: bool) -> void:
	var feel: Node3D = city.get("feel")
	feel.set("held", false)
	feel.set("safe", city.call("at", Vector3(0, 0.6, 66)))
	ranch.call("_place_player", city.call("at", Vector3(0, 0.5, 67.5)), 0.0)
	her_id()
	fill_vat()
	set_vat(-60.0)
	_wear_shoes(true)
	daily = flag("cloud_done")
	set_flag("cloud_met")
	if daily and bool(ball.call("wants")):
		_clear_ticks()
		_said.clear()
		ball.call("first")
		return
	if daily:
		_begin_daily()
		return
	want = [&"snow", &"storm", &"wind"]
	if guide != null and guide_id() == DASH and her_id() != &"" and not flag("cloud_hers"):
		her = _actor(her, her_id())
		her.global_position = city.call("at", (city.get("HATCH") as Vector3) + Vector3(3.7, 0, 0.8))
		her.set_yaw(120.0)
		her.clip(&"sit")
		her.express(&"deadpan", 0.0)
		# (A heart over her: she is the one up here who comes home with you. actors/player/catch_mark.gd)
		her.add_to_group(&"can_win")
	if first:
		await _hello()
	mode = "climb"
	_busy = false
	stations.call("open", want)


func _hello() -> void:
	var you: Vector3 = city.call("at", Vector3(0, 0.1, 66.5))
	var at_: Vector3 = city.call("at", Vector3(-1.6, 0.9, 63.6))
	ranch.call("_place_player", you + Vector3(0, 0.2, 0), 0.0)
	guide.global_position = at_
	guide.face(you)
	await film([
		{"from": you + Vector3(-5.0, 2.4, 7.0), "to": you + Vector3(-3.6, 2.2, 5.6), "look": you + Vector3(1.0, 5.0, -22.0), "look_to": you + Vector3(0.6, 4.6, -20.0), "time": 3.6, "fov": 60.0, "call": func() -> void:
			say(guide, "city", _or("Cloudsdale! Best place there is.", "Cloudsdale. Mind the edges."))},
		face_shot(guide, 0.5, 2.0, 3.0, func() -> void:
			guide.express(&"grin", 0.1)
			say(guide, "shoes", _or("Those are loan shoes. Loan.", "Loan shoes. They want them back."))),
		{"from": you + Vector3(1.9, 0.5, 1.7), "to": you + Vector3(1.7, 0.45, 1.5), "look": you + Vector3(0, 0.25, 0), "time": 2.6, "fov": 40.0, "call": func() -> void:
			snd("pearl", you, 0.0)},
		face_shot(guide, -0.6, 2.1, 3.0, func() -> void:
			guide.express(&"cocky", 0.1)
			say(guide, "bounce", _or("It's soft. So use it. Bounce!", "It's soft. Use that. Bounce."))),
	])
	_hint("%s as you land: higher" % key(&"jump"))


## Hers, or the other one's words for it.
func _or(dash: String, other: String) -> String:
	return dash if guide_id() == DASH else other


const HOOVES := ["FL", "FR", "BL", "BR"]
var _shoes: Array[Node3D] = []
## One on each hoof: the four lowest bones of her, one at each corner.
func _wear_shoes(on: bool) -> void:
	for s in _shoes:
		if is_instance_valid(s):
			s.get_parent().queue_free()
	_shoes.clear()
	if not on:
		return
	var body := player.get_node(^"Visuals") as Node3D
	var sks := body.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return
	var sk := sks[0] as Skeleton3D
	var best := {}
	var to_body := body.global_transform.affine_inverse() * sk.global_transform
	for i in sk.get_bone_count():
		var n := sk.get_bone_name(i)
		if n.begins_with("IK") or n.begins_with("CON") or "Pole" in n or "Tail" in n or "tail" in n or "ane" in n:
			continue
		var p := to_body * sk.get_bone_global_rest(i).origin
		if p.y > 0.34 or absf(p.x) < 0.03 or absf(p.x) > 0.5:
			continue
		var k := ("F" if p.z < 0.0 else "B") + ("L" if p.x < 0.0 else "R")
		if not best.has(k) or p.y < (best[k][1] as Vector3).y:
			best[k] = [n, p]
	for k: String in best:
		var p: Vector3 = best[k][1]
		var e := {"id": &"cloud_shoe", "model": "res://assets/models/cloud/cl_shoe.glb", "bone": best[k][0], "at": Vector3(p.x, 0.0, p.z), "rot": Vector3.ZERO, "scale": 0.82}
		var s: Node3D = Accessories.put_on(body, e, StringName("CloudShoe" + k))
		if s != null:
			GameProps.dress(s)
			_shoes.append(s)


# --- the shift ---------------------------------------------------------------------------------------------------------

## Local place of hers, in the city's measure.
func here() -> Vector3:
	return player.global_position - (city.get("o") as Vector3)


## NEVER BETWEEN THE LENS AND YOU (films of 12-31: she hung over the player, the storm cloud and its "Buck"). She keeps to a ring
## round you that is wider than the lens stands off, beyond you and to the right; when you turn about she goes round it, and what
## of it lies behind the lens is behind the lens. Over your head at all times.
const RING := 7.0
## She picks up speed (she stood at the dock, and in the next frame she was going 42 m/s: played, 2026-12-31), and tops out at a
## bit more than you can run.
const PICKS_UP := 26.0
const TOP := 17.0
var _pace := 0.0
const ASIDE := 0.62
static func beside_you(at: Vector3, you: Vector3, lens: Vector3, ahead: Vector3, delta: float) -> Vector3:
	var off := at - you
	var flat := Vector2(off.x, off.z)
	var back := Vector2(lens.x - you.x, lens.z - you.z).length()
	var wide := maxf(RING, back + 2.2)
	var want := atan2(ahead.z, ahead.x) + ASIDE
	var now := flat.angle() if flat.length() > 0.3 else want
	var turned := angle_difference(now, want)
	now += turned * (1.0 - exp(-3.8 * delta))
	var far := lerpf(flat.length(), wide, 1.0 - exp(-3.0 * delta))
	# (Round the side of you or behind, never nearer than the lens is; in front there is room to fall back a little.)
	far = maxf(far, lerpf(4.6, back + 1.6, smoothstep(0.7, 1.3, absf(angle_difference(now, want - ASIDE)))))
	var up := lerpf(off.y, 2.3 + 0.2 * sin(Time.get_ticks_msec() * 0.0013), 1.0 - exp(-2.6 * delta))
	return you + Vector3(cos(now) * far, up, sin(now) * far)


func _flies(to: Vector3, delta: float) -> void:
	if delta <= 0.0:
		return
	var way := to - guide.global_position
	_pace = minf(way.length() / delta, minf(TOP, _pace + PICKS_UP * delta))
	guide.global_position += way.limit_length(_pace * delta)


## Flying along with you, where you can see her.
func _escort(delta: float) -> void:
	if guide == null or not guide.visible:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	if mode != "climb":
		_flies(beside_you(guide.global_position, player.global_position, cam.global_position, -cam.global_basis.z, delta), delta)
		_turn(guide, player.global_position, 1.0 - exp(-5.0 * delta))
		return
	var p := here()
	var i := 0
	var steps: Array = city.get("STEPS")
	while i < steps.size() and p.z < (steps[i] as Vector3).z + 2.4:
		i += 1
	var goal: Vector3 = city.call("at", (steps[i] as Vector3) + Vector3(2.8, 2.0, -1.0) if i < steps.size() else Vector3(2.5, 9.6, 19.0))
	_flies(guide.global_position.lerp(goal, 1.0 - exp(-2.6 * delta)), delta)
	_turn(guide, player.global_position, 1.0 - exp(-5.0 * delta))


var _said := {}
var _say_t := 0.0
## Hers alone, over her head, once each time round.
func bark(k: String, text: String, wait := 0.0) -> void:
	if wait > 0.0 and _say_t > 0.0 or guide == null or not guide.visible:
		return
	_say_t = maxf(wait, 2.0)
	Bark.pop(guide, text, 2.6)
	var path := "res://assets/audio/voice/proof/%s/cloud_%s.wav" % [guide.id, k]
	if ResourceLoader.exists(path):
		var v := AudioStreamPlayer3D.new()
		v.stream = load(path)
		v.bus = &"Voice"
		v.unit_size = 9.0
		guide.add_child(v)
		v.play()
		v.finished.connect(v.queue_free)
		guide.acting.say_line(PonyActing.envelope_of(path))


func once(k: String, text: String) -> void:
	if not _said.has(k):
		_said[k] = true
		bark(k, text)


func _process(delta: float) -> void:
	if player == null:
		return
	_say_t -= delta
	if not bool(city.get("inside")):
		if _wait != null and guide != null and guide.visible and not _riding:
			_field_talk(delta)
		return
	_folk_work(delta)
	if _busy or _riding or Cinematic.is_playing():
		return
	_escort(delta)
	var p := here()
	match mode:
		"climb":
			if p.y > 7.0 and p.z < 23.0 and player.is_on_floor():
				_show_board()
		"shift":
			stations.call("run", delta)
			if want.all(func(s: StringName) -> bool: return bool(stations.call("is_done", s))):
				_time_to_load()
		"load":
			stations.call("run", delta)


## On the cloud in the field: proud of today, or waiting.
func _field_talk(_delta: float) -> void:
	var d := guide.global_position.distance_to(player.global_position)
	if d < 14.0:
		_turn(guide, player.global_position, 0.08)
	if d < 10.0 and not _proud:
		_proud = true
		var o: Array = val("cloud_order", [])
		if o.size() == 3 and int(o[0]) == _day:
			guide.express(&"grin", 0.1)
			if bool(o[2]):
				bark("proud_snow", _or("SNOW! That's us! That's ours!", "Snow. Not bad."))
			elif int(o[1]) == 0:
				bark("proud_sun", _or("Not one cloud. You're welcome.", "Clear. Told you."))
			else:
				bark("proud_rain", _or("Hear that? We made that!", "Loud. Good."))
		elif not flag("cloud_met"):
			bark("field", _or("I need a second pair of hooves!", "Dash didn't clock in. You'll do."))
		else:
			bark("again", _or("Shift's on. Hop up!", "Get on."))


func _show_board() -> void:
	_busy = true
	guide.global_position = city.call("at", Vector3(-3.0, 9.0, 2.4))
	guide.face(player.global_position)
	var b: Vector3 = city.call("at", Vector3(0, 10.0, -1.0))
	await film([
		{"from": b + Vector3(-7.0, 4.6, 15.0), "to": b + Vector3(-1.0, 1.4, 6.4), "look": b + Vector3(0, 1.0, -8.0), "look_to": b, "time": 4.2, "fov": 56.0, "call": func() -> void:
			say(guide, "board", _or("Snow, storm, wind. All of it, today.", "Snow, storm, wind. By tonight."))},
		face_shot(guide, 0.4, 2.0, 3.4, func() -> void:
			guide.express(&"smug", 0.1)
			say(guide, "tomorrow", _or("What we make up here is tomorrow.", "What we make here is their tomorrow."))),
		{"from": city.call("at", Vector3(-11.0, 13.0, 30.0)), "to": city.call("at", Vector3(-13.0, 12.0, 31.0)), "look": city.call("at", Vector3(8.0, -90.0, 20.0)), "time": 3.0, "fov": 56.0},
	])
	mode = "shift"
	_busy = false


## A station is done: its ring on the board gets its tick, and the day gets on.
func done(s: StringName) -> void:
	set_flag("cloud_" + String(s))
	snd("done", player.global_position, -2.0, 20.0)
	if _ticks.has(s) or _board == null:
		return
	var t := GameProps.make_cloud(&"cl_tick")
	_board.add_child(t)
	t.position = Vector3([-1.32, 0.0, 1.32][[&"snow", &"storm", &"wind"].find(s)] + 0.42, 1.78, 0.3)
	_ticks[s] = t
	if not daily:
		var n := want.filter(func(w: StringName) -> bool: return bool(stations.call("is_done", w))).size()
		create_tween().tween_property(city, "hour", [0.0, 0.16, 0.32, 0.48][n], 6.0)


func _clear_ticks() -> void:
	for t: Node3D in _ticks.values():
		t.queue_free()
	_ticks.clear()


# --- one a day, after -------------------------------------------------------------------------------------------------------

func _begin_daily() -> void:
	_clear_ticks()
	_said.clear()
	want = [[&"snow", &"storm", &"wind"][_day % 3]]
	mode = "shift"
	vat_off = OUT
	set_vat(-60.0 if turn.call("hers") else 0.08)
	city.set("hour", 0.12)
	_busy = false
	stations.call("open", want)
	bark("daily", ["Snow today! The press!", "Thunder's low. Get bucking!", "Wind shift. Grab a cloud!"][_day % 3])


# --- down the chute ------------------------------------------------------------------------------------------------------------

func _time_to_load() -> void:
	_busy = true
	mode = "load"
	await secs(1.6)
	stations.call("lay_loads")
	var b: Vector3 = city.call("at", city.get("BAY"))
	if guide != null:
		guide.global_position = b + Vector3(-6.4, 1.2, -6.6)
		guide.face(b + Vector3(-1.0, 0, -4.0))
	var feel: Node3D = city.get("feel")
	feel.call("_drop")
	ranch.call("_place_player", b + Vector3(-4.4, 0.4, -1.2), PI * 0.5)
	if not daily:
		await film([
			{"from": b + Vector3(5.4, 5.0, 0.6), "to": b + Vector3(1.0, 3.6, 0.8), "look": b + Vector3(-12.0, 0.6, 2.2), "time": 4.4, "fov": 58.0, "call": func() -> void:
				if guide != null:
					say(guide, "pick", _or("Now pick! One goes down the chute.", "Pick one. It goes down the chute."))},
			{"from": b + Vector3(-12.0, 5.6, 1.6), "to": b + Vector3(-13.4, 5.8, 1.0), "look": b + Vector3(-21.0, 1.6, 0.0), "look_to": b + Vector3(-23.0, -4.0, 0.0), "time": 3.0, "fov": 60.0, "call": func() -> void:
				if guide != null:
					say(guide, "valley", _or("And the whole valley wakes up to it.", "They wake up to it."))},
		])
	else:
		bark("pick_daily", "Pick one! Any one!")
	_busy = false


## It has gone down: that is tomorrow.
func loaded(kind: StringName) -> void:
	if mode != "load":
		return
	mode = "loaded"
	_busy = true
	order(kind)
	if daily:
		_story().call("owe", "cloud", PAY)
	if not Cinematic.is_playing():
		(ranch.get("_rig") as Object).call("frame_point", city.call("at", city.get("CHUTE")), 2.2)
	var line: Array = {&"snow": ["load_snow", "Snow! Oh, they'll LOVE it."], &"rain": ["load_rain", "Rain. The carrots owe you one."],
		&"storm": ["load_storm", "A STORM! Now that's a day!"], &"white": ["load_sun", "Blue all day. Classy."]}[kind]
	bark(line[0], line[1] if guide != null and guide.id == DASH else "They'll hear about it.")
	await secs(3.0)
	if daily:
		(ranch.get("_economy") as Object).call("grant", PAY)
		_story().call("owe", "cloud", 0)
		_hint("+%d bits" % PAY)
		if turn.call("wants"):
			mode = "vat"
			await turn.call("begin")
			_busy = false
			return
		if turn.call("hers"):
			await _her_own()
		mode = "home"
		_bring_lift()
		_busy = false
		return
	await _evening(kind)


## The vat has been seen to, one way or the other.
func vat_done() -> void:
	mode = "home"
	_bring_lift()
	_busy = false
	_hint("Your cloud is waiting past the arch")


## Nopony sends a vat up any more. She makes one, from rain and sun, and it goes all the way over.
func _her_own() -> void:
	if guide == null or flag("cloud_her_own"):
		return
	set_flag("cloud_her_own")
	var shots := _free_shots(city.call("at", city.get("HATCH")), null, &"rain")
	var first := face_shot(guide, 0.4, 2.0, 3.4, func() -> void:
		guide.express(&"determined", 0.1)
		say(guide, "own", _or("They stopped sending paint. Good.", "No vat came up. Good.")))
	await film([first] + shots.slice(2))


## Tomorrow, made to order: kept in the story, and told to the clock.
func order(kind: StringName) -> void:
	var what: Array = [_day + 1, LOADS[kind][0], LOADS[kind][1]]
	set_val("cloud_order", what)
	var w: Object = ranch.get("_world")
	if w != null:
		w.call("order", what)


# --- the evening -------------------------------------------------------------------------------------------------------------------

## Beside the hatch, on the floor.
const OUT := Vector3(0, 0, 3.9)
func _evening(kind: StringName) -> void:
	var feel: Node3D = city.get("feel")
	feel.set("held", true)
	quiet(true)
	var room: Vector3 = city.call("at", city.get("ROOM"))
	var hatch: Vector3 = city.call("at", city.get("HATCH"))
	var dashing := guide.id == DASH
	var winder := her if dashing else guide
	var free := flag("heist_end")
	var out_ := hatch + OUT
	var you := hatch + Vector3(-4.6, 0.3, 5.6)
	ranch.call("_place_player", you, yaw_to(you, hatch))
	create_tween().tween_property(city, "hour", 0.86, 5.0).set_trans(Tween.TRANS_SINE)
	_gather(hatch)
	guide.global_position = hatch + Vector3(-3.4, 0.9, -3.6)
	guide.face(room + Vector3(0, 0, 6))
	if winder != null and dashing:
		_stand(winder, hatch + Vector3(3.55, 0.02, 0.0), hatch)
	vat_off = Vector3.ZERO
	set_vat(-60.0)
	var shots: Array = [
		{"from": room + Vector3(-15.0, 9.0, 27.0), "to": room + Vector3(-8.0, 4.4, 21.0), "look": room + Vector3(0, 5.0, 0), "time": 5.0, "fov": 56.0, "call": func() -> void:
			say(guide, "room", _or("The Rainbow Room. They're made in there.", "The Rainbow Room. That's the sign, anyway."))},
		face_shot(guide, 0.5, 2.0, 3.4, func() -> void:
			guide.face(you + Vector3(0, 0, 1))
			guide.express(&"happy", 0.2)
			say(guide, "never", _or("Nopony's let in. Not even me!", "Never seen it open."))),
		# The door has no handle.
		{"from": room + Vector3(1.6, 3.0, 11.0), "to": room + Vector3(0.6, 2.8, 9.4), "look": room + Vector3(0, 2.7, 5.9), "time": 2.8, "fov": 42.0, "call": func() -> void:
			hush(true)},
		# The other way in.
		{"from": hatch + Vector3(5.2, 3.0, 5.0), "to": hatch + Vector3(4.6, 2.6, 4.2), "look": hatch + Vector3(0.6, 1.9, 0), "time": 3.2, "fov": 50.0, "call": func() -> void:
			if winder != null:
				winder.express(&"deadpan", 0.1)
				winder.clip(&"walk")
			snd("winch_loop", hatch, -4.0, 14.0)
			after(2.0, func() -> void: snd("winch_loop", hatch, -4.0, 14.0))
			snd("under", hatch, -2.0, 40.0)
			_wind(-46.0, 3.2)},
		# Down it: a rope, and what the rope comes from.
		{"from": hatch + Vector3(0.9, 3.4, 1.1), "to": hatch + Vector3(0.7, 2.2, 0.8), "look": hatch + Vector3(0, -30.0, 0), "time": 6.4, "fov": 50.0, "ease": "linear", "call": func() -> void:
			_wind(-9.0, 6.4)
			snd("winch_loop", hatch, -8.0, 14.0)
			after(2.0, func() -> void: snd("winch_loop", hatch, -7.0, 14.0))
			after(4.0, func() -> void: snd("winch_loop", hatch, -6.0, 14.0))},
		# Up into the light.
		{"from": hatch + Vector3(-3.4, 2.2, 4.4), "to": hatch + Vector3(-2.7, 3.2, 3.3), "look": hatch + Vector3(0, 0.8, 0), "look_to": hatch + Vector3(0, 2.0, 0), "time": 4.4, "fov": 46.0, "call": func() -> void:
			snd("winch_loop", hatch, -4.0, 14.0)
			after(2.0, func() -> void: snd("winch_loop", hatch, -5.0, 14.0))
			_wind(0.4, 3.6)
			after(3.6, func() -> void:
				if winder != null:
					winder.clip(&"idle")
				snd("vat_down", hatch, 0.0, 14.0))},
		# The sun on the lid.
		{"from": out_ + Vector3(1.3, 5.7, 2.5), "to": out_ + Vector3(0.9, 5.0, 1.7), "look": out_ + Vector3(0, 2.8, 0), "time": 3.4, "fov": 40.0, "call": func() -> void:
			_wind_stop()
			vat_off = OUT
			set_vat(0.08)
			if winder != null and dashing:
				_stand(winder, out_ + Vector3(3.7, 0.02, 0.4), out_)},
	]
	if free:
		shots.append_array(_free_shots(hatch, winder, kind))
	else:
		shots.append_array(_pour_shots(hatch, winder, dashing))
	await film(shots)
	_wind_stop()
	vat_off = OUT
	set_vat(0.08)
	_lid_to(0.0)
	hush(false)
	set_flag("cloud_done")
	set_val("cloud_dusk", _day)
	mode = "home"
	_bring_lift()
	feel.set("held", false)
	ranch.call("_place_player", you, yaw_to(you, city.call("at", Vector3(0, 0, 40))))
	quiet(false)
	_busy = false
	_follow_home = winder
	_hint("Your cloud is waiting past the arch")


func _pour_shots(hatch_: Vector3, winder: StageActor, dashing: bool) -> Array:
	var hatch := hatch_ + OUT
	var speaker := winder if winder != null else guide
	var out: Array = [
		face_shot(guide, -0.5, 2.0, 2.8, func() -> void:
			guide.global_position = hatch + Vector3(-2.7, 0.7, 1.3)
			guide.face(hatch + Vector3(1.0, 0, 2.6))
			guide.express(&"grin", 0.1)
			say(guide, "full", _or("Full to the top. Every evening!", "Full. Every evening."))),
	]
	if winder != null and dashing:
		out.append(face_shot(winder, 0.4, 1.9, 2.8, func() -> void:
			# (To you, past the vat: turned to it, she had the lens inside it.)
			winder.face(hatch + Vector3(1.5, 0, 3.2))
			winder.express(&"deadpan", 0.0)
			say(speaker, "pour_it", "We only pour it.")))
	out.append_array([
		# The lid goes up, and it has an inside.
		{"from": hatch + Vector3(-1.9, 3.3, 3.5), "to": hatch + Vector3(-1.5, 3.0, 3.1), "look": hatch + Vector3(0, 3.1, 0), "time": 3.0, "fov": 48.0, "call": func() -> void:
			snd("lid", hatch, 0.0)
			Cinematic.cue(self).tween_method(_lid_to, 0.0, 1.0, 1.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)},
		{"from": hatch + Vector3(-0.35, 3.75, 2.0), "to": hatch + Vector3(-0.2, 3.85, 1.55), "look": hatch + Vector3(0, 3.95, -1.35), "time": 4.4, "fov": 40.0},
	])
	if winder != null:
		out.append(face_shot(winder, -0.3, 1.7, 3.0, func() -> void:
			winder.global_position = hatch + Vector3(4.1, 0.02, 0.4)
			winder.face(hatch + Vector3(0, 0, -1.2))
			winder.express(&"oh", 0.3)
			after(1.4, func() -> void: winder.express(&"worried", 0.4))))
	var edge: Vector3 = city.call("at", Vector3(-14.0, 9.4, -44.0))
	out.append_array([
		face_shot(guide, 0.3, 2.0, 2.6, func() -> void:
			guide.express(&"cocky", 0.1)
			say(guide, "mine", _or("Stand back. This part's mine.", "Fine. I'll pour."))),
		# Off she goes with it, and it goes over the whole valley.
		{"from": hatch + Vector3(-8.6, 3.2, 3.6), "to": hatch + Vector3(-8.0, 3.8, 3.0), "look": hatch + Vector3(0, 2.6, 0), "look_to": hatch + Vector3(-6, 9.0, -8.0), "time": 3.2, "fov": 58.0, "call": func() -> void:
			snd("pour", hatch, 0.0, 40.0)
			_soup.create_tween().tween_property(_soup, "position:y", 0.9, 3.0)
			_pour_from(hatch)
			guide.glide([hatch + Vector3(-1.6, 3.4, -1.0), hatch + Vector3(-8.0, 12.0, -14.0), hatch + Vector3(-20.0, 16.0, -40.0)], 3.0)},
		{"from": city.call("at", Vector3(-34, -78, 118)), "to": city.call("at", Vector3(-14, -92, 96)), "look": city.call("at", Vector3(0, -238, -84)), "time": 8.0, "fov": 58.0, "call": func() -> void:
			snd("pour", edge, 0.0, 60.0)
			_pour_over(edge)},
		face_shot(guide, 0.5, 2.1, 3.4, func() -> void:
			guide.stop()
			guide.global_position = edge + Vector3(1.0, 4.0, 0)
			guide.face(edge + Vector3(-3.0, 0, 4.0))
			guide.express(&"laugh", 0.1)
			say(guide, "tell", _or("Look at that! Look at it!", "There. Done."))),
		# One of them is not all there.
		{"from": _short_of() + Vector3(-34, 58, 84), "to": _short_of() + Vector3(-24, 46, 66), "look": _short_of(), "time": 4.4, "fov": 34.0},
		face_shot(guide, 0.4, 2.0, 2.6, func() -> void:
			guide.express(&"oh", 0.4)
			after(1.2, func() -> void:
				guide.express(&"grin", 0.3)
				say(guide, "does", _or("It does that.", "It does that.")))),
	])
	if winder != null:
		out.append_array([
			{"from": hatch + Vector3(2.4, 2.4, 3.6), "to": hatch + Vector3(2.2, 2.2, 3.2), "look": hatch + Vector3(1.4, 1.6, -0.4), "time": 3.4, "fov": 48.0, "call": func() -> void:
				guide.global_position = hatch + Vector3(-3.0, 1.0, 0.6)
				if dashing:
					winder.global_position = hatch + Vector3(3.3, 0.02, -0.4)
				winder.face(hatch)
				Cinematic.cue(self).tween_method(_lid_to, 1.0, 0.0, 1.8).set_trans(Tween.TRANS_SINE)
				after(1.6, func() -> void: snd("lid", hatch, -6.0, 9.0, 0.7))},
			face_shot(winder, 0.35, 1.9, 3.2, func() -> void:
				winder.global_position = hatch + Vector3(2.5, 0.02, 2.3)
				winder.face(hatch + Vector3(3.4, 0, 8.0))
				winder.express(&"worried", 0.2)
				say(winder, "warm", "It's always warm.")),
			face_shot(winder, -0.45, 1.9, 3.4, func() -> void:
				winder.express(&"determined", 0.3)
				say(winder, "room_for", "Got room at your ranch?")),
		])
	return out


## After the night the ponies got out: it comes up light, and there is nothing in it.
func _free_shots(hatch_: Vector3, winder: StageActor, _kind: StringName) -> Array:
	var hatch := hatch_ + OUT
	var edge: Vector3 = city.call("at", Vector3(-14.0, 9.4, -44.0))
	var out: Array = [
		{"from": hatch + Vector3(-1.9, 4.4, 3.0), "to": hatch + Vector3(-0.8, 5.2, 1.4), "look": hatch + Vector3(0, 2.8, 0), "look_to": hatch + Vector3(0, 1.6, 0), "time": 4.0, "fov": 48.0, "call": func() -> void:
			snd("lid", hatch, 0.0)
			Cinematic.cue(self).tween_method(_lid_to, 0.0, 1.0, 1.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)},
		face_shot(guide, 0.4, 2.0, 3.2, func() -> void:
			guide.global_position = hatch + Vector3(-2.7, 0.7, 1.3)
			guide.face(hatch + Vector3(1.0, 0, 2.6))
			guide.express(&"oh", 0.2)
			say(guide, "empty", _or("It's empty. It's never empty.", "Empty."))),
	]
	if winder != null:
		out.append(face_shot(winder, 0.4, 1.9, 3.0, func() -> void:
			winder.express(&"happy", 0.4)
			say(winder, "good", "Good.")))
	out.append_array([
		face_shot(guide, -0.5, 2.0, 3.0, func() -> void:
			guide.express(&"determined", 0.2)
			say(guide, "make_one", _or("Fine. Then we make one. Rain! Now!", "So we make one. Rain. Sun."))),
		{"from": city.call("at", Vector3(-34, -78, 118)), "to": city.call("at", Vector3(-14, -92, 96)), "look": city.call("at", Vector3(0, -238, -84)), "time": 8.0, "fov": 58.0, "call": func() -> void:
			var feel: Node3D = city.get("feel")
			for i in 3:
				var l: Node3D = feel.call("make_loose", &"rain", city.call("at", Vector3(-34.0 + i * 24.0, -118.0, 20.0 - i * 8.0)), 3.6)
				l.set("busy", true)
				feel.call("pour", l, false, 7.0, 4.0)
			snd("thunder", edge, -6.0, 40.0)
			after(1.6, func() -> void:
				snd("done", edge, 0.0, 60.0)
				_pour_over(edge, true))},
		face_shot(guide, 0.5, 2.1, 3.4, func() -> void:
			guide.global_position = edge + Vector3(1.0, 4.0, 0)
			guide.face(edge + Vector3(-3.0, 0, 4.0))
			guide.express(&"laugh", 0.1)
			say(guide, "ours", _or("Nopony gave us that one!", "That one's ours."))),
	])
	if winder != null:
		out.append(face_shot(winder, -0.45, 1.9, 3.4, func() -> void:
			winder.global_position = hatch + Vector3(2.5, 0.02, 2.3)
			winder.face(hatch + Vector3(3.4, 0, 8.0))
			winder.express(&"happy", 0.3)
			say(winder, "room_for", "Got room at your ranch?")))
	return out


func _stand(a: StageActor, at_: Vector3, to: Vector3) -> void:
	a.stop()
	a.visible = true
	a.global_position = at_
	a.clip(&"idle")
	a.face(to)


## They come down to see it, as they do every evening.
func _gather(hatch: Vector3) -> void:
	var spots: Array[Vector3] = [Vector3(-6.6, 0, 1.0), Vector3(6.8, 0, 3.4), Vector3(7.4, 0, -0.6), Vector3(-7.4, 1.6, -3.0), Vector3(5.6, 1.9, 6.4)]
	for i in _folk.size():
		var f := _folk[i]
		f.works = false
		if f.cloud != null:
			f.cloud.visible = false
		(f.a as StageActor).global_position = hatch + spots[i]
		(f.a as StageActor).face(hatch)
		(f.a as StageActor).express(&"happy", 0.0)


var _winding: Tween
func _wind(to: float, time: float) -> void:
	_wind_stop()
	_winding = create_tween()
	_winding.tween_method(set_vat, vat_y, to, time)


func _wind_stop() -> void:
	if _winding != null and _winding.is_valid():
		_winding.kill()


## 0 on, 1 stood up on its edge behind, its inside to you.
func _lid_to(k: float) -> void:
	_lid.position = Vector3(0, 2.32 + 1.5 * k, -1.35 * k)
	_lid.rotation.x = -PI * 0.5 * k


# --- the pouring ------------------------------------------------------------------------------------------------------------------------

## Out of the vat after her: a ribbon of all its colors.
func _pour_from(hatch: Vector3) -> void:
	var a := hatch + Vector3(0, 2.4, 0)
	var pts: Array[Vector3] = []
	for i in 25:
		var t := i / 24.0
		pts.append(a.lerp(hatch + Vector3(-22.0, 15.0, -44.0), t) + Vector3(0, 7.0 * sin(PI * t * 0.8), 0) * (1.0 - t * 0.5) + Vector3(sin(t * 7.0) * 0.8, 0, 0))
	_ribbon(pts, 2.2, vat_colors(), 2.8, 6.5, 1.0)


## Its two feet in the valley, far under.
func bow_at() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, 0.18), city.call("at", Vector3(0.0, -288.0, -84.0)))


## Where the last color gives up.
func _short_of() -> Vector3:
	var r := 96.0 + (vat_colors().size() - 0.5) * 3.0
	var a := PI * (1.0 - SHORT)
	return bow_at() * Vector3(cos(a) * r, sin(a) * r, 0)


const SHORT := 0.60
## Over the valley, one foot to the other. The last color comes late, and does not get there.
var bow: Node3D
func _pour_over(edge: Vector3, whole := false) -> void:
	if bow != null:
		bow.queue_free()
	bow = Node3D.new()
	add_child(bow)
	bow.global_transform = bow_at()
	# The air clears for it.
	var land := (city.get("_below") as MeshInstance3D).material_override as ShaderMaterial
	create_tween().tween_method(func(k: float) -> void: land.set_shader_parameter(&"haze", k), 0.30, 0.08, 3.0)
	var cs := _true_bow() if whole else vat_colors()
	arc(bow, cs, 96.0, 3.0, 4.2, whole)


static func _true_bow() -> Array[Color]:
	return [Color("ea3340"), Color("ff8424"), Color("ffdc36"), Color("43c553"), Color("2b88ee"), Color("4a3fd0"), Color("9a4ade")]


## An arch of colors that draws itself; [whole] or with the last one short.
static func arc(on: Node3D, colors: Array[Color], R: float, wide: float, time: float, whole := false) -> void:
	const N := 64
	for b in colors.size():
		var late := b == colors.size() - 1 and not whole
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var end := SHORT if late else 1.0
		for i in N:
			for v: Array in [[0, i], [1, i], [0, i + 1], [0, i + 1], [1, i], [1, i + 1]]:
				var u := float(v[1]) / N * end
				var a := PI * (1.0 - u)
				var r := R + (b + float(v[0])) * wide
				var fade := smoothstep(0.0, 0.10, u) * (smoothstep(1.0, 0.90, u) if not late else smoothstep(end, end - 0.05, u))
				st.set_color(Color(colors[b].srgb_to_linear(), 0.86 * fade))
				st.set_uv(Vector2(float(v[1]) / N, 0))
				st.add_vertex(Vector3(cos(a) * r, sin(a) * r, 0))
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/sky_bow.gdshader")
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		on.add_child(mi)
		if time > 0.0:
			m.set_shader_parameter(&"drawn", 0.0)
			var tw := mi.create_tween()
			tw.tween_interval(time * 0.55 if late else 0.0)
			tw.tween_method(func(k: float) -> void: m.set_shader_parameter(&"drawn", k), 0.0, 1.0, time * (1.5 if late else 1.0))


func _ribbon(pts: Array[Vector3], wide: float, colors: Array[Color], time: float, life: float, _a: float) -> void:
	var on := Node3D.new()
	add_child(on)
	for b in colors.size():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in pts.size() - 1:
			for v: Array in [[0, i], [1, i], [0, i + 1], [0, i + 1], [1, i], [1, i + 1]]:
				var j: int = v[1]
				var dir := (pts[mini(j + 1, pts.size() - 1)] - pts[maxi(j - 1, 0)]).normalized()
				var side := dir.cross(Vector3(0.25, 0.4, 1.0).normalized()).normalized()
				var u := float(j) / (pts.size() - 1)
				var w := wide * (0.35 + 0.65 * smoothstep(0.0, 0.3, u))
				st.set_color(Color(colors[b].srgb_to_linear(), 0.92))
				st.set_uv(Vector2(u, 0))
				st.add_vertex(pts[j] + side * w * ((b + float(v[0])) / colors.size() - 0.5))
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/sky_bow.gdshader")
		m.set_shader_parameter(&"drawn", 0.0)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		on.add_child(mi)
		var tw := mi.create_tween()
		tw.tween_method(func(k: float) -> void: m.set_shader_parameter(&"drawn", k), 0.0, 1.0, time)
		if life > time + 1.0:
			tw.tween_interval(maxf(life - time - 1.6, 0.0))
			tw.tween_method(func(k: float) -> void: m.set_shader_parameter(&"faint", k), 0.0, 1.0, minf(1.5, life - time - 0.1))
	on.create_tween().tween_callback(on.queue_free).set_delay(life)


# --- going down -----------------------------------------------------------------------------------------------------------------------------

var _follow_home: StageActor
func _ride_down() -> void:
	_busy = true
	var feel: Node3D = city.get("feel")
	feel.set("held", true)
	feel.call("_leave")
	var seat := _lift
	_lift = null
	_seat_on(seat)
	_your_yaw(PI)
	your_clip(&"sit")
	var after_shift := mode == "home" and not daily
	var with_ := _follow_home if after_shift and _follow_home != null else guide
	if with_ != null:
		_beside = with_
		with_.global_position = seat.global_position + Vector3(3, 1, 0)
		with_.flight.take_off(0.3)
		with_.clip(&"idle")
		with_.set_yaw(180.0)
	if after_shift and guide != null and guide != with_:
		guide.global_position = seat.global_position + Vector3(-5.2, 1.0, 1.0)
		guide.face(seat.global_position)
		guide.express(&"grin", 0.0)
	_ride_way = Vector3(0.62, -0.5, 0.64).normalized()
	var g := _field()
	var shots: Array = [
		{"from": seat.global_position + Vector3(-5.5, 2.9, -10.6), "to": seat.global_position + Vector3(-4.9, 3.1, -9.6), "look": seat.global_position + Vector3(0, 1.2, 0), "look_node": seat, "look_height": 1.0, "time": 4.2, "fov": 56.0, "dof_amount": 0.0, "call": func() -> void:
			_roll(4.0, 7.0)
			if after_shift and guide != null and guide != with_:
				say(guide, "bye", "Same time tomorrow! Keep the shoes!")},
		{"time": 3.4, "setup": func() -> Dictionary:
			_streaks = true
			return _aboard(Vector3(1.8, 2.2, 5.0), Vector3(1.4, 2.0, 4.4), Vector3(0.4, 0.6, -1.0), 3.4, 58.0), "call": func() -> void:
				Cinematic.cue(self).tween_method(_fog, 0.0, 1.0, 2.8).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)},
		{"time": 7.0, "setup": func() -> Dictionary:
			_home_again(after_shift)
			_seat_node.global_position = g + Vector3(-16.0, 74.0, 0)
			_ride_way = (g + Vector3(0, 1.35, 0) - _seat_node.global_position).normalized()
			_ride_v = 10.0
			_streaks = false
			Cinematic.cue(self).tween_method(_fog, 1.0, 0.0, 2.2)
			return _aboard(Vector3(-4.8, 4.0, 2.6), Vector3(-4.2, 3.4, 2.4), Vector3(8.0, -2.6, -2.0), 7.0, 66.0)},
		{"from": g + Vector3(9.0, 3.4, 6.4), "to": g + Vector3(7.4, 2.8, 5.6), "look": g + Vector3(0, 2.0, 0), "look_node": seat, "look_height": 1.2, "time": 3.2, "fov": 54.0, "dof_amount": 0.0, "setup": func() -> Dictionary:
			_seat_node.global_position = g + Vector3(-2.0, 9.0, 0)
			_ride_way = Vector3(2.0, -7.65, 0).normalized()
			_ride_v = 4.6
			Cinematic.cue(self).tween_property(self, "_ride_v", 0.6, 2.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			return {}},
	]
	await Cinematic.shared(get_tree()).play(shots, {"freeze": [player], "host": ranch})
	if bool(city.get("inside")):
		_home_again(after_shift)
	_end_seat()
	mode = ""
	stations.call("shut")
	seat.global_position = g + Vector3(0, 1.35, 0)
	ranch.call("_place_player", g + Vector3(4.0, 0.4, 1.5), -PI * 0.5)
	if with_ != null:
		if with_ == _follow_home:
			with_.visible = false
		else:
			with_.global_position = seat.global_position + Vector3(0, 0.1, 0)
	# It does not stay: up, and white, and gone.
	var tw := seat.create_tween().set_parallel()
	tw.tween_property(seat, "global_position", seat.global_position + Vector3(-6, 60, 0), 8.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).set_delay(1.2)
	if guide != null and with_ == guide and not after_shift:
		var a := guide
		tw.tween_property(a, "global_position", seat.global_position + Vector3(-6, 60.1, 0), 8.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).set_delay(1.2)
	tw.chain().tween_callback(func() -> void:
		seat.queue_free()
		if guide != null and _wait == null:
			guide.visible = false)
	_busy = false
	_follow_home = null
	if after_shift:
		_give_her()


func _home_again(after_shift: bool) -> void:
	city.call("be_inside", false)
	(city.get("feel") as Node3D).set("held", false)
	_wear_shoes(false)
	ball.call("home")
	_show_folk(false)
	if guide != null and (_beside != guide):
		guide.visible = false
	if her != null and _beside != her:
		her.visible = false
	if bow != null:
		bow.queue_free()
		bow = null
	if not after_shift:
		return
	# A shift is a day: it is evening down here, and there is what she poured.
	var w: Object = ranch.get("_world")
	if w != null and not bool(w.call("is_pinned")) and int(w.call("phase")) in [WorldStateScript.Phase.DAWN, WorldStateScript.Phase.DAY]:
		w.call("set_elapsed", float(w.call("cycle_index")) * WorldStateScript.CYCLE_SECONDS + WorldStateScript.PHASE_SECONDS[0] + WorldStateScript.PHASE_SECONDS[1] + 4.0)
	_evening_bow()


## In the valley's own sky till dark, short band and all.
func _evening_bow() -> void:
	var b := Node3D.new()
	add_child(b)
	b.global_position = Vector3(40.0, -14.0, -60.0)
	b.rotation.y = PI * 0.5 - 0.35
	var whole := flag("heist_end") or bool(turn.call("hers"))
	arc(b, _true_bow() if whole else vat_colors(), 92.0, 2.2, 0.0, whole)
	b.create_tween().tween_callback(b.queue_free).set_delay(WorldStateScript.PHASE_SECONDS[2])


## She comes down off the cloud and is yours, as soon as there is room behind you.
func _give_her() -> void:
	var id := her_id()
	if id == &"" or bool(_riding) or bool(city.get("inside")):
		return
	var hunt: Object = ranch.get("hunt")
	var spawner: Object = ranch.get("spawner")
	if hunt == null or spawner == null or not bool((hunt.get("beam") as Object).call("has_follow_room")):
		return
	# (Her body is put together on a worker first; till then she is asked for again.)
	var data := load("res://data/ponies/%s.tres" % id) as PonyData
	if not PonyVisuals.at_hand(data):
		return
	var p := player.global_position + Vector3(1.6, 0.1, 0.6)
	var g: Node3D = spawner.call("spawn_guest", data, {}, p, 4.0)
	if g == null:
		return
	set_flag("cloud_hers")
	if her != null:
		her.queue_free()
		her = null
	if guide != null and guide.id == id:
		guide.queue_free()
		guide = null
	(func() -> void: hunt.call("_win", g)).call_deferred()


## The score up here (ranch.gd _update_music).
func tune() -> StringName:
	return &"hush" if _hushed else &"town"


func hush(on: bool) -> void:
	_hushed = on


# --- the usual tools ------------------------------------------------------------------------------------------------------------------------------

func film(shots: Array) -> void:
	for s: Dictionary in shots:
		if not s.has("dof"):
			s["dof_amount"] = s.get("dof_amount", 0.0)
	quiet(true)
	await Cinematic.shared(get_tree()).play(shots, {"freeze": [player], "host": ranch})
	for t in _timers:
		if t.is_valid():
			t.kill()
	_timers.clear()
	quiet(false)


func face_shot(who: StageActor, side: float, back: float, time: float, call: Callable, fov := 36.0) -> Dictionary:
	var first := [false]
	return {"time": time, "fov": fov, "dof": "look", "ease": "hold", "setup": func() -> Dictionary:
		if not first[0]:
			first[0] = true
			call.call()
		var f := who.face_point()
		var b := Basis(Vector3.UP, who.global_rotation.y + PI)
		# (With her chin over the bar.)
		return {"from": f + b * Vector3(side, 0.04, back), "look": f + b * Vector3(side * -0.06, -0.10, 0)}}


## assets/audio/voice/proof/<id>/cloud_<take>.wav; a caption until there is one.
func say(who: StageActor, take: String, text: String) -> void:
	who.speak("%s/cloud_%s" % [who.id, take], text, Cinematic.shared(get_tree()))


func _hint(text: String) -> void:
	ranch.call("_toast", text)


const InputDeviceScript := preload("res://systems/input_device.gd")
static func key(action: StringName) -> String:
	return "Jump" if DisplayServer.get_name() == "headless" else InputDeviceScript.hint(action)


func secs(s: float) -> void:
	await HeldStill.secs(self, s)


var _timers: Array[Tween] = []
func after(s: float, f: Callable) -> void:
	var tw := Cinematic.cue(self)
	tw.tween_interval(s)
	tw.tween_callback(f)
	_timers.append(tw)


func quiet(on: bool) -> void:
	if _dipped == on:
		return
	_dipped = on
	if ranch.has_method("_music_dip"):
		ranch.call("_music_dip", on)


func your_clip(clip: StringName) -> void:
	var an: AnimationPlayer = player.call("get_animation_player")
	if an != null and an.has_animation(clip):
		an.play(clip, 0.1)


static func yaw_to(a: Vector3, b: Vector3) -> float:
	return atan2(-(b.x - a.x), -(b.z - a.z))


## Kept once heard: read from the disk again for every hoof and bounce it was a file read in the middle of play.
var _heard := {}
func snd(id: String, at: Vector3, db := 0.0, reach := 9.0, pitch := 0.0) -> void:
	var p := AudioStreamPlayer3D.new()
	if not _heard.has(id):
		_heard[id] = load("res://assets/audio/scenes/%s.wav" % (id if "/" in id else "cloud/" + id))
	p.stream = _heard[id]
	p.volume_db = db
	p.unit_size = reach
	p.max_distance = reach * 8.0
	p.pitch_scale = pitch if pitch > 0.0 else randf_range(0.97, 1.03)
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)
	p.play()
