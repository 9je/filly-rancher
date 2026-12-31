extends Node3D
## THE WORK (world/cloud_shift.gd): three yards, each its own use of a cloud (world/cloud_feel.gd).
##
##   Snow     five cushions round a gold frame. Come down on one and it stamps its piece into the flake, six
##            times round; how high you came from is how far out it goes. Five stamps make a flake. The press
##            will not make the same one twice.
##   Storm    dark clouds. Those near enough to each other spark. Buck one and it goes through all of them:
##            three, then five, then seven, and each time the bang throws them apart again.
##   Wind     a cloud to ride on the draught, and a herd of others that would rather not. Through the gate
##            with them.
##
## And the four that wait on their beds to be chosen from.

const HeldStill := preload("res://world/held_still.gd")
const GameProps := preload("res://world/game_props.gd")
const FeelScript := preload("res://world/cloud_feel.gd")

const RADII: Array[float] = [0.62, 1.30, 2.02]
const BANDS: Array[float] = [1.45, 3.0]
const STAMPS := 5
const REACH := 4.3
const GOALS: Array[int] = [3, 5, 7]
const HERD := 8
const HERD_WANT := 6

var shift: Node3D
var city: Node3D
var feel: Node3D
var player: CharacterBody3D
var _wanted: Array[StringName] = []
var _done := {}
var _at: StringName = &""


func setup(shift_: Node3D) -> void:
	name = "CloudStations"
	shift = shift_
	city = shift.get("city")
	player = shift.get("player")


func pieces() -> Array[Callable]:
	return [_build_press, _build_lamps]


func _p(v: Vector3) -> Vector3:
	return city.call("at", v)


func is_done(s: StringName) -> bool:
	return _done.has(s)


## The day's work laid out: which stations are asked for.
func open(which: Array[StringName]) -> void:
	shut()
	feel = city.get("feel")
	if not feel.landed.is_connected(_landed):
		feel.landed.connect(_landed)
		feel.bucked.connect(_bucked)
	feel.set("wind", _wind)
	_wanted = which
	for s in which:
		if not bool(shift.get("daily")) and shift.call("flag", "cloud_" + String(s)):
			_done[s] = true
			shift.call("done", s)
	_new_flake()
	_goal = 2 if shift.get("daily") else 0
	if &"storm" in which and not is_done(&"storm"):
		_lay_storm()
	_light_lamps(0)
	if &"wind" in which and not is_done(&"wind"):
		_lay_herd()


func shut() -> void:
	_done.clear()
	_at = &""
	if feel == null:
		return
	for l: Node3D in (feel.get("loose") as Array).duplicate():
		if l != feel.get("_net"):
			feel.call("drop_loose", l)
	_storm.clear()
	_herd.clear()
	_loads.clear()
	_mounts.clear()
	_home = 0
	for l in _made:
		if is_instance_valid(l):
			l.queue_free()
	_made.clear()


func _finish(s: StringName) -> void:
	_done[s] = true
	shift.call("done", s)


## One frame of the shift.
func run(delta: float) -> void:
	var p: Vector3 = shift.call("here")
	var was := _at
	if p.distance_to(city.get("SNOW")) < 13.5:
		_at = &"snow"
	elif p.distance_to(city.get("THUNDER")) < 17.0:
		_at = &"storm"
	elif feel.get("riding") != null and _mounts.has(feel.get("riding")):
		_at = &"wind"
	else:
		_at = &""
	if _at != was and _at in _wanted and not is_done(_at):
		match _at:
			&"snow":
				shift.call("once", "press", "Bounce on those! It stamps!")
			&"storm":
				shift.call("once", "near", "Push 'em close. Then BUCK one!")
			&"wind":
				shift.call("once", "herd", "Round them up! Gate's behind you!")
	_run_press(delta)
	_run_storm(delta)
	_run_herd(delta)
	_run_loads(delta)


# --- snow ------------------------------------------------------------------------------------------

var _pads: Array[Node3D] = []
var _icons: Array[Node3D] = []
var _rings: Array[MeshInstance3D] = []
var _flake: Node3D
var _stamps: Array = []
## The ones made today, hung up.
var _made: Array[Node3D] = []
var _press_ring: Node3D
var _turning := 0.0
var _resting := 0.0


func _press_at() -> Vector3:
	return (city.get("SNOW") as Vector3) + Vector3(-4.6, 0, 0)


func _build_press() -> void:
	var c := _press_at()
	var n: Node3D = city.call("put", &"cl_press", c - Vector3(0, 0.1, 0), PI * 0.5)
	_press_ring = n.find_child("Ring", true, false)
	city.call("box", c + Vector3(0, 0.8, 0), Vector3(1.7, 1.8, 4.8))
	city.call("box", c + Vector3(0, 4.0, 0), Vector3(0.5, 6.0, 6.0))
	for i in 5:
		var a := deg_to_rad(-62.0 + 31.0 * i)
		var p := c + Vector3(cos(a) * 6.8, 0.85, sin(a) * 6.8)
		var pad: Node3D = city.call("ground_of", &"cl_step", p, a)
		pad.scale = Vector3(0.58, 0.58, 0.58)
		pad.set_meta(&"piece", i)
		_pads.append(pad)
		var icon := GameProps.make_cloud(StringName("cl_piece_%d" % i))
		city.get("_root").add_child(icon)
		icon.position = p + Vector3(-cos(a) * 1.5, 1.5, -sin(a) * 1.5)
		icon.rotation.y = PI * 0.5 - a
		icon.scale = Vector3.ONE * 1.9
		_icons.append(icon)
	# Three faint rings: the one lit is where a stamp would go from as high as you are.
	for r in RADII:
		var t := TorusMesh.new()
		t.inner_radius = r - 0.022
		t.outer_radius = r + 0.022
		t.rings = 48
		t.ring_segments = 6
		var mi := MeshInstance3D.new()
		mi.mesh = t
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(0.55, 0.80, 1.0, 0.5)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		city.get("_root").add_child(mi)
		mi.position = _ring_mid()
		mi.rotation.z = PI * 0.5
		_rings.append(mi)


func _ring_mid() -> Vector3:
	return _press_at() + Vector3(0.18, 3.8, 0)


func _new_flake() -> void:
	if _flake != null and is_instance_valid(_flake):
		_flake.queue_free()
	_stamps = []
	_flake = Node3D.new()
	city.get("_root").add_child(_flake)
	_flake.position = _ring_mid()
	_flake.rotation.y = PI * 0.5
	var core := GameProps.make_cloud(&"cl_core")
	_flake.add_child(core)
	core.scale = Vector3.ONE * 0.9


static func band_of(height: float) -> int:
	return 0 if height < BANDS[0] else 1 if height < BANDS[1] else 2


func _landed(on: Node3D, height: float) -> void:
	if on == null or not on.has_meta(&"piece") or _resting > 0.0 or _flake == null or height < 0.5 or bool(shift.get("_busy")):
		return
	if not (&"snow" in _wanted):
		return
	var k := int(on.get_meta(&"piece"))
	var b := band_of(height)
	_stamp(k, b, on)


func _stamp(k: int, b: int, pad: Node3D) -> void:
	# The same piece in the same place goes between.
	var same := _stamps.filter(func(s: Array) -> bool: return int(s[1]) == b).size()
	var turn := deg_to_rad(30.0) * (same % 2)
	_stamps.append([k, b])
	var r := RADII[b] * (1.0 if same < 2 else 0.84 if same < 4 else 1.12)
	for i in 6:
		var a := TAU * i / 6.0 + turn
		var n := GameProps.make_cloud(StringName("cl_piece_%d" % k))
		_flake.add_child(n)
		n.global_position = pad.global_position + Vector3(0, 0.8, 0)
		n.rotation.z = -a
		n.scale = Vector3.ONE * 0.3
		var s: float = [0.82, 1.05, 1.3][b]
		var tw := n.create_tween()
		tw.tween_interval(0.03 * i)
		tw.tween_property(n, "position", Vector3(sin(a) * r, cos(a) * r, 0.05 * same), 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(n, "scale", Vector3.ONE * s, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	shift.call("snd", "stamp", _p(_ring_mid()), 0.0, 16.0, [1.0, 1.189, 1.498][b])
	_turning += 1.05
	feel.call("ring", pad.global_position, 1.2 + b, Color(0.7, 0.92, 1.0))
	if _stamps.size() == 2:
		shift.call("once", "higher", "Higher goes further out!")
	if _stamps.size() >= STAMPS:
		_flake_over()


## Which one it is, however it was stamped.
static func name_of(stamps: Array) -> String:
	var s: Array[String] = []
	for v: Array in stamps:
		s.append("%d%d" % [int(v[0]), int(v[1])])
	s.sort()
	return "-".join(s)


func _flake_over() -> void:
	_resting = 2.6
	var known: Array = shift.call("val", "cloud_flakes", [])
	var id := name_of(_stamps)
	var f := _flake
	_flake = null
	var tw := f.create_tween()
	tw.tween_interval(0.55)
	if known.has(id):
		tw.tween_callback(func() -> void:
			shift.call("snd", "again", f.global_position, 0.0, 16.0)
			shift.call("bark", "same", "Made that one already."))
		tw.tween_property(f, "scale", Vector3.ONE * 0.01, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.tween_callback(f.queue_free)
		return
	known = known.duplicate()
	known.append(id)
	if known.size() > 12:
		known = known.slice(-12)
	shift.call("set_val", "cloud_flakes", known)
	var slot := _made.size()
	_made.append(f)
	var hang := _press_at() + Vector3(0.5, 8.6 - 0.25 * absf(slot - 1.0), -2.9 + 2.9 * (slot % 3))
	tw.tween_callback(func() -> void:
		shift.call("snd", "flake", f.global_position, 0.0, 20.0)
		var burst := Node3D.new()
		city.get("_root").add_child(burst)
		burst.position = _ring_mid()
		feel.call("pour", burst, true, 1.2, 1.6)
		burst.create_tween().tween_callback(burst.queue_free).set_delay(6.0))
	tw.tween_property(f, "scale", Vector3.ONE * 1.18, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(f, "rotation:z", TAU / 3.0, 1.1).set_trans(Tween.TRANS_SINE)
	tw.tween_property(f, "position", hang, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(f, "scale", Vector3.ONE * 0.42, 0.6)
	var need := 1 if shift.get("daily") else 3
	if _made.size() >= need and not is_done(&"snow"):
		tw.tween_callback(func() -> void:
			_finish(&"snow")
			shift.call("bark", "snow_done", "Nopony's EVER made those!"))
	elif _made.size() == 1:
		shift.call("once", "two_more", "Nice! No two the same, okay?")


func _run_press(delta: float) -> void:
	if _press_ring == null:
		return
	if _resting > 0.0:
		_resting -= delta
		if _resting <= 0.0 and (not is_done(&"snow") or _made.size() < 3):
			_new_flake()
	var step := _turning * (1.0 - exp(-4.0 * delta))
	_turning -= step
	_press_ring.rotate_object_local(Vector3(0, 0, 1), -step)
	var t := Time.get_ticks_msec() * 0.001
	for i in _icons.size():
		_icons[i].position.y = 0.85 + 8.0 + 1.55 + 0.1 * sin(t * 1.6 + i)
		_icons[i].rotation.z = 0.12 * sin(t * 1.1 + i * 2.0)
	# As high as she will have come from.
	var h := player.global_position.y - _p(_press_at()).y - 0.9
	var on := _at == &"snow" and not player.is_on_floor()
	for i in 3:
		var hot := on and band_of(maxf(h, _top)) == i
		var m := _rings[i].material_override as StandardMaterial3D
		m.albedo_color = m.albedo_color.lerp(Color(1.0, 0.84, 0.35, 1.0) if hot else Color(0.55, 0.80, 1.0, 0.45), 1.0 - exp(-14.0 * delta))
	_top = maxf(_top, h) if on else 0.0


var _top := 0.0


# --- storm ---------------------------------------------------------------------------------------------

var _storm: Array[Node3D] = []
var _goal := 0
var _spark_t := 0.0
var _lamps: Array[Node3D] = []
var _striking := false


## Seven bolts on a rail: how many it wants, and how many it got.
func _build_lamps() -> void:
	var c: Vector3 = city.get("THUNDER")
	for i in 7:
		var n: Node3D = city.call("put", &"cl_bolt", c + Vector3(15.2 * cos((i - 3) * 0.17), 3.4, 15.2 * sin((i - 3) * 0.17)), -PI * 0.5 - (i - 3) * 0.17, 0.8, false)
		_lamps.append(n)
	_light_lamps(0)


func _light_lamps(n: int) -> void:
	for i in _lamps.size():
		_lamps[i].visible = i < GOALS[mini(_goal, 2)]
		(_lamps[i].find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).material_override = null if i < n else _unlit()


var _off_mat: Material
func _unlit() -> Material:
	if _off_mat == null:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.52, 0.52, 0.74)
		_off_mat = ToonStyler.to_toon(m, ToonStyler.PRESETS[&"prop"])
	return _off_mat


func _lay_storm() -> void:
	var c: Vector3 = city.get("THUNDER")
	var n: int = [4, 6, 8][_goal]
	while _storm.size() < n:
		var a := _storm.size() * 2.4 + 0.6
		var r := 4.5 + 7.0 * fposmod(_storm.size() * 0.618, 1.0)
		var from := c + Vector3(cos(a) * 21.0, 6.0, sin(a) * 21.0)
		var l: Node3D = feel.call("make_loose", &"storm", _p(from), 1.0)
		l.set("tag", {"mine": "storm", "home": c})
		var to := _p(c + Vector3(cos(a) * r, 0.8, sin(a) * r))
		l.set("busy", true)
		var tw := l.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		tw.tween_property(l, "global_position", to, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func() -> void:
			l.set("hang", to.y)
			l.set("busy", false))
		_storm.append(l)


static func linked(at: Array[Vector3], from: int, reach: float) -> Array[int]:
	var out: Array[int] = [from]
	var i := 0
	while i < out.size():
		for j in at.size():
			if not out.has(j) and at[j].distance_to(at[out[i]]) < reach:
				out.append(j)
		i += 1
	return out


func _live() -> Array[Vector3]:
	var at: Array[Vector3] = []
	for l in _storm:
		at.append(l.global_position if is_instance_valid(l) and StringName(l.get("kind")) == &"storm" and not bool(l.get("busy")) else Vector3(0, -9999.0 * (at.size() + 1), 0))
	return at


func _run_storm(delta: float) -> void:
	if _storm.is_empty() or _striking:
		return
	_spark_t -= delta
	if _spark_t > 0.0 or player.global_position.distance_to(_p(city.get("THUNDER"))) > 40.0:
		return
	_spark_t = 0.13
	var at := _live()
	var most := 0
	for i in at.size():
		if at[i].y > -999.0:
			most = maxi(most, linked(at, i, REACH).size())
		for j in range(i + 1, at.size()):
			if at[i].distance_to(at[j]) < REACH and randf() < 0.55:
				feel.call("zap", at[i] + Vector3(0, 0.1, 0), at[j] + Vector3(0, 0.1, 0), 0.045, 0.11)
	_light_lamps(most)
	if randf() < 0.12 and most > 1:
		shift.call("snd", "spark", at[randi() % at.size()] if at[0].y > -999.0 else player.global_position, -10.0, 8.0)


func _bucked(l: Node3D, _way: Vector3) -> void:
	match String((l.get("tag") as Dictionary).get("mine", "")):
		"storm":
			_chain(l)
		"load":
			_down_the_chute(l)


func _chain(first: Node3D) -> void:
	if _striking or StringName(first.get("kind")) != &"storm":
		return
	_striking = true
	var order := linked(_live(), _storm.find(first), REACH)
	var n := 0
	for i in order:
		var l := _storm[i]
		n += 1
		feel.call("strike", l, Vector3.INF, false)
		shift.call("snd", "thunder", l.global_position, -3.0 + n, 22.0, 1.25 - 0.06 * n)
		feel.call("_kick", 0.12 + 0.05 * n)
		_light_lamps(n)
		if n < order.size():
			feel.call("zap", l.global_position, _storm[order[n]].global_position, 0.14, 0.34)
		await HeldStill.secs(self, 0.17)
		if not is_instance_valid(l):
			_striking = false
			return
	var won := n >= GOALS[_goal]
	if won and is_instance_valid(first):
		shift.call("snd", "thunder_big", first.global_position, 2.0, 40.0)
		feel.call("_kick", 0.6)
	# The bang throws them every way.
	var mid := Vector3.ZERO
	for i in order:
		mid += _storm[i].global_position / order.size()
	for i in order:
		var l := _storm[i]
		var d := l.global_position - mid
		d.y = 0.0
		d = d.normalized() if d.length() > 0.3 else Vector3(cos(i * 2.4), 0, sin(i * 2.4))
		l.set("vel", d * (13.0 if won else 3.0) + Vector3(0, 2.0, 0))
		l.set("press_v", 5.0)
		l.call("dress", &"spent")
	shift.call("snd", "gust", mid, 0.0, 20.0)
	await HeldStill.secs(self, 1.5)
	for i in order:
		if i < _storm.size() and is_instance_valid(_storm[i]):
			_storm[i].call("dress", &"storm")
	_striking = false
	if not won:
		shift.call("bark", "closer", "Closer together!", 5.0)
		return
	if _goal < 2:
		_goal += 1
		_light_lamps(0)
		_lay_storm()
		shift.call("bark", "bigger_%d" % _goal, ["Ha! Again! More of them!", "They felt THAT down there!"][_goal - 1])
	elif not is_done(&"storm"):
		_finish(&"storm")
		shift.call("bark", "storm_done", "My ears! AGAIN! No. Later.")


# --- wind ---------------------------------------------------------------------------------------------------

var _herd: Array[Node3D] = []
var _mounts: Array[Node3D] = []
var _home := 0
var _wisp_t := 0.0
var _empty_t := 0.0


func _lay_herd() -> void:
	var m: Vector3 = city.get("SKY")
	var g: Vector3 = city.get("GATE")
	for i in 2:
		var l: Node3D = feel.call("make_loose", &"ride", _p(g + Vector3(3.6, -0.05, -2.6 + 5.2 * i)), 1.15)
		l.set("tag", {"mount": l.global_position, "quiet": true})
		_mounts.append(l)
	for i in HERD:
		var a := TAU * i / HERD + 0.4
		var r := 9.0 + 9.0 * fposmod(i * 0.618, 1.0)
		var l: Node3D = feel.call("make_loose", &"white", _p(m + Vector3(cos(a) * r, 0, sin(a) * r)), 0.95 + 0.25 * fposmod(i * 0.37, 1.0))
		l.set("tag", {"herd": true, "quiet": true, "no_ride": true})
		_herd.append(l)


## What moves a loose one up here besides you: the draught, going round and round past the gate; the edges
## of things; and, for the herd, not caring to be near you.
func _wind(l: Node3D) -> Vector3:
	var tag: Dictionary = l.get("tag")
	if tag.has("home"):
		var d: Vector3 = l.global_position - _p(tag.home)
		d.y = 0.0
		return -d.normalized() * maxf(0.0, d.length() - 12.6) * 7.0
	if not tag.has("herd") and not tag.has("mount"):
		return Vector3.ZERO
	var m := _p(city.get("SKY"))
	var d := l.global_position - m
	d.y = 0.0
	var r := d.length()
	var R := float(city.get("SKY_R"))
	var out := Vector3.ZERO
	var gate := _p(city.get("GATE"))
	var ride: Node3D = feel.get("riding")
	var by_gate := ride != null and absf(l.global_position.z - gate.z) < 5.4 and l.global_position.x < m.x
	if r > 1.0:
		# Counter to the sun, and stronger further out.
		var round := Vector3(d.z, 0, -d.x) / r
		out += round * (2.6 if tag.has("herd") else 3.4) * smoothstep(4.0, 17.0, r)
		if r > R and not by_gate:
			out -= d / r * (r - R) * 5.0
	if tag.has("herd"):
		if ride != null:
			var a := l.global_position - ride.global_position
			a.y = 0.0
			if a.length() < 8.0:
				out += a.normalized() * (8.0 - a.length()) * 3.4
		# In front of the gate it is all downhill.
		if by_gate and l.global_position.x < gate.x + 9.0:
			out += Vector3(-6.0, 0, (gate.z - l.global_position.z) * 0.8)
	return out


func _run_herd(delta: float) -> void:
	if _mounts.is_empty():
		return
	var ride: Node3D = feel.get("riding")
	for l in _mounts:
		if is_instance_valid(l) and l != ride:
			var back: Vector3 = (l.get("tag") as Dictionary).mount
			var off := back - l.global_position
			if off.length() > 0.6:
				_empty_t += delta
				if _empty_t > 3.5:
					l.set("busy", true)
					l.global_position = l.global_position.lerp(back, 1.0 - exp(-2.0 * delta))
			else:
				l.set("busy", false)
				l.set("hang", back.y)
				l.set("vel", Vector3.ZERO)
		else:
			_empty_t = 0.0
	feel.call("_loop", "wind_loop", -13.0 if ride != null else -80.0)
	# The draught, to be seen: scraps going round on it.
	_wisp_t -= delta
	if _wisp_t <= 0.0 and player.global_position.distance_to(_p(city.get("SKY"))) < 60.0:
		_wisp_t = 0.09
		var a := randf() * TAU
		var r := randf_range(12.0, 25.0)
		var d := Vector3(cos(a), 0, sin(a))
		feel.call("bit", _p(city.get("SKY")) + d * r + Vector3(0, randf_range(-1.5, 2.5), 0), Vector3(d.z, 0, -d.x) * 11.0, randf_range(0.35, 0.8), 1.6)
	var gate := _p(city.get("GATE"))
	for l in _herd.duplicate():
		if is_instance_valid(l) and l.global_position.x < gate.x + 0.6 and absf(l.global_position.z - gate.z) < 6.2:
			_herd.erase(l)
			_brought_in(l)
	if _home >= (4 if shift.get("daily") else HERD_WANT) and not is_done(&"wind"):
		_finish(&"wind")
		shift.call("bark", "wind_done", "Look at you! You HERDED that!")


func _brought_in(l: Node3D) -> void:
	_home += 1
	l.set("busy", true)
	shift.call("snd", "bell", l.global_position, 0.0, 24.0, pow(2.0, [0, 2, 4, 7, 9, 12, 14, 16][_home - 1] / 12.0))
	feel.call("puffs", l.global_position, 9, 3.0)
	if _home == 1:
		shift.call("once", "one_in", "That's one! Get behind them!")
	var b: Vector3 = city.get("BAY")
	var k := _home - 1
	var to := _p(b + Vector3(11.5 - 1.9 * (k % 4), 1.0 + 1.35 * int(k / 4.0), 11.0 - 0.4 * (k % 4)))
	var tw := l.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_property(l, "global_position", l.global_position + Vector3(-5.0, 1.6, 0), 0.9)
	tw.tween_property(l, "global_position", to, 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(l.get("skin").get_parent(), "scale", Vector3.ONE * 0.62, 1.8)


# --- the four to choose from -----------------------------------------------------------------------------------

var _loads: Array[Node3D] = []
const LOADS: Array[StringName] = [&"snow", &"rain", &"storm", &"white"]

func lay_loads() -> void:
	# The yards are put away: only these can be bucked now.
	for l: Node3D in _storm + _herd + _mounts:
		(l.get("tag") as Dictionary)["quiet"] = true
	var b: Vector3 = city.get("BAY")
	for i in 4:
		var at := b + Vector3(-9.6, 0, -4.4 + 4.4 * i)
		var bed: Node3D = city.call("put", &"cl_bed", at)
		_made.append(bed)
		var l: Node3D = feel.call("make_loose", LOADS[i], _p(at + Vector3(0, 7.0, 0)), 1.0)
		l.set("tag", {"mine": "load", "no_ride": true})
		l.set("busy", true)
		var tw := l.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		tw.tween_interval(0.25 * i)
		tw.tween_property(l, "global_position", _p(at + Vector3(0, 1.35, 0)), 1.1).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func() -> void: l.set("press_v", 4.0))
		_loads.append(l)
		if LOADS[i] == &"white":
			var sun := GameProps.make(&"gold_sun")
			l.add_child(sun)
			sun.position = Vector3(0, 1.05, 0)
			sun.scale = Vector3.ONE * 0.8
			sun.rotation.y = PI * 0.5


var _show_t := 0.0
func _run_loads(delta: float) -> void:
	if _loads.is_empty():
		return
	_show_t -= delta
	if _show_t > 0.0:
		return
	_show_t = 2.2
	# Each does what it does, a little, so you can see what you are choosing.
	for l in _loads:
		if not is_instance_valid(l):
			continue
		match StringName(l.get("kind")):
			&"snow":
				feel.call("pour", l, true, 1.6, 0.8)
			&"rain":
				feel.call("pour", l, false, 1.9, 0.8)
			&"storm":
				feel.call("strike", l, l.global_position - Vector3(0, 1.1, 0), false)
				shift.call("snd", "spark", l.global_position, -8.0, 7.0)


## Over the edge with it, in one arc.
func _down_the_chute(l: Node3D) -> void:
	if _loads.is_empty():
		return
	_loads.clear()
	var from := l.global_position
	var to := _p(city.get("CHUTE"))
	var feel_ := feel
	shift.call("snd", "gust", from, 0.0, 20.0)
	var tw := l.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_method(func(k: float) -> void:
		l.global_position = from.lerp(to, k) + Vector3(0, 5.0 * sin(PI * k), 0)
		l.rotation.x = k * TAU, 0.0, 1.0, 1.0)
	tw.tween_callback(func() -> void:
		shift.call("snd", "bell", to, 2.0, 24.0, 0.5)
		feel_.call("puffs", to, 18, 6.0)
		feel_.call("do_it", l)
		shift.call("loaded", l.get("kind")))
	tw.tween_property(l, "global_position", to - Vector3(0, 90.0, 0), 3.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void: feel_.call("drop_loose", l))
