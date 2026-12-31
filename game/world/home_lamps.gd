extends Node3D
## LAMPS OUT. Our own, from no story but this one. From dusk a lamp hangs at the gate of every pen somepony lives in. E turns it down, and they
## lie down and sleep, one after another. Nothing asks for it and nothing is lost without it: it is what there is to do on the way to bed.
##   What they make of it is another thing each evening, pen by pen:
##   plain   they sleep.
##   night   one says "Night." So does the next. And then the first one again.
##   again   you turn your back, and it is lit. Somepony stands under it. Look round, and she is fast asleep.
##   peek    you walk off, and one head is up. It is down again when you look.
## A PEN YOU HAVE SENT SOMEPONY FROM: that night, and every third one after, the lamp comes on by itself. They are all asleep. Nopony
## stands under it. You can turn it down again. It is lit in the morning.
##
## They are held as in pen_moments.gd (scene_hold, posed) and given back at dawn, or when somepony wants them (let_go).

const Knots := preload("res://world/home_knots.gd")
const BodySpaceScript := preload("res://systems/body_space.gd")
const GameProps := preload("res://world/game_props.gd")
const ReaderScript := preload("res://systems/reader.gd")
const NightLights := preload("res://world/night_lights.gd")
const Bark := preload("res://ui/bark.gd")
const LAMP := "res://assets/models/games/lantern.glb"
const KINDS: Array[StringName] = [&"plain", &"night", &"again", &"peek"]
const REACH := 2.7
const NEAR := 38.0
const WARM := Color(1.0, 0.76, 0.42)
const HAPPY := 0.05
## What she takes to bed: her own thing out of pen_habits.gd OF, if it is small enough to lie beside her.
const PonyTraitsScript := preload("res://systems/pony_traits.gd")
const Habits := preload("res://world/pen_habits.gd")
const TO_BED: Array[StringName] = [&"open_book", &"apple", &"scooter", &"muffin", &"hourglass", &"maud_boulder", &"cmc_hammer", &"sprinkle_jar", &"rr_spool", &"ga_helm", &"pie", &"rock_a",
	&"hf_whistle", &"ribbon_bow", &"milk_bottle", &"carrot", &"basket", &"md_mic"]
## A PLACE OF HER OWN TO SLEEP: [along the fence from the gate's middle, out from the pen's middle, how she is turned from looking out at the gate].
## Eight, for the Grand Pen; every pen is as large (Pen.HALF_EXTENT). Heads to the gate, where you stand. The first four are the front row, and 0-1,
## 2-3, 4-5, 6-7 are side by side: best friends (Habits.PAIRS). The front row leans one way, so that a long tail (Fluttershy's: two meters and a half) falls between
## two of the back row, not on a nose. Nopony touches another, measured lying down (scenes/test/chores_probe.gd, --only=beds).
const PLACES: Array[Vector3] = [Vector3(-2.95, 2.3, 0.3), Vector3(-1.15, 2.2, 0.34), Vector3(0.8, 2.3, 0.32), Vector3(2.6, 2.2, 0.26),
	Vector3(-2.7, -1.6, 0.1), Vector3(-0.95, -1.5, -0.12), Vector3(0.95, -1.6, 0.12), Vector3(2.7, -1.5, -0.1)]
## In the order they are made up: a pen has as many beds as it has room (three, six, eight).
const BEDS: Array[int] = [0, 1, 2, 3, 5, 6, 4, 7]
## Side by side.
const TWOS: Array[Array] = [[0, 1], [2, 3], [5, 6], [1, 2], [4, 5], [6, 7]]
## WHAT THE PEN HAS COST IS SEEN AT NIGHT. From dusk every place has its straw, and whoever is asleep a quilt in her color. The Big Pen has a sheet
## on poles over the back row (when it rains they go there first), the Grand Pen a string of little lights before the front row as well.
const ROOF_FROM := 6
const BULBS_FROM := 8
const ROOF_OUT := -1.95
const BULBS_OUT := 3.55
## With the lamp down there is the moon, so that they can be seen.
const MOON := Color(0.62, 0.74, 1.0)
## How often it is lit again.
const AGAIN := 2

var ranch: Node3D
var player: Node3D
var _phase := 0
var _day := -1
## Pen (instance id) -> {pen, root, halo, lit, k, kind, evening, downs, t, who, sleepers: [[pony, when]], step}
var lamps := {}
var _light: OmniLight3D
var _look := 0.0
## What is left of the lamp when it is down: warm, on whoever lies nearest.
var _ember: OmniLight3D


func setup(ranch_: Node3D, player_: Node3D) -> void:
	name = "HomeLamps"
	ranch = ranch_
	player = player_
	# (Whoever wants a pony calls let_go on this group: pen.gd.)
	add_to_group(&"pen_moments")
	add_to_group(&"home_life")
	_light = OmniLight3D.new()
	_light.light_color = WARM
	_light.omni_range = 6.5
	_light.omni_attenuation = 1.5
	_light.light_energy = 0.0
	_light.shadow_enabled = false
	add_child(_light)
	_ember = OmniLight3D.new()
	_ember.light_color = WARM
	_ember.omni_range = 5.0
	_ember.omni_attenuation = 1.2
	_ember.light_energy = 0.0
	_ember.shadow_enabled = false
	add_child(_ember)


func tick(phase: int, day: int) -> void:
	_phase = phase
	_day = day


## For the probe that watches what goes on at home.
func on() -> String:
	for l: Dictionary in lamps.values():
		if _here(l) and float(l.t) < 12.0 and int(l.downs) > 0:
			return "lamp " + String(l.kind)
	return ""


func evening() -> bool:
	return _phase >= 2


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _here(l: Dictionary) -> bool:
	return is_instance_valid(l.pen) and is_instance_valid(l.root) and _flat((l.root as Node3D).global_position, player.global_position) < NEAR


## Has it been turned down in this pen? (pen_moments.gd leaves them be.)
func dark(pen: Node3D) -> bool:
	var l: Variant = lamps.get(pen.get_instance_id())
	return l != null and int(l.downs) > 0


## Nights on which a lamp comes on by itself.
func by_itself(pen: Node3D) -> bool:
	var s: Object = ranch.call("get_story") if ranch.has_method("get_story") else null
	var all: Variant = s.call("get_var", "pen_sent", {}) if s != null else {}
	var row: Variant = (all as Dictionary).get(String(pen.get("slot_id"))) if all is Dictionary else null
	return row is Dictionary and posmod(_day - int(row.day), 3) == 0


func kind_for(pen: Node3D) -> StringName:
	if by_itself(pen):
		return &"itself"
	var n := (pen.call("ponies") as Array).size()
	# Never the same two evenings running in one pen.
	var k := KINDS[posmod(_day + hash(String(pen.get("slot_id"))), KINDS.size())]
	return &"peek" if k == &"night" and n < 2 else k


func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	_look -= delta
	if _look <= 0.0:
		_look = 0.5
		_hang()
	var best: Dictionary = {}
	for id: int in lamps.keys():
		var l: Dictionary = lamps[id]
		if not is_instance_valid(l.pen) or not is_instance_valid(l.root):
			_give_back(l)
			lamps.erase(id)
			continue
		if not evening():
			_put_away(id)
			continue
		_make_beds(l)
		# (Down is low, not out.)
		l.k = move_toward(float(l.k), 1.0 if l.lit else 0.3, delta * 3.2)
		(l.halo as Node3D).visible = float(l.k) > 0.02
		(l.halo as Node3D).scale = Vector3.ONE * maxf(0.05, float(l.k))
		if _here(l):
			_sleep_on(l, delta)
			if l.lit and (best.is_empty() or _flat(l.root.global_position, player.global_position) < _flat(best.root.global_position, player.global_position)):
				best = l
	_low(delta)
	if best.is_empty():
		_moon(delta)
	else:
		if _light.light_color != WARM:
			_light.light_energy = move_toward(_light.light_energy, 0.0, delta * 8.0)
			if _light.light_energy > 0.0:
				return
			_light.light_color = WARM
			_light.omni_range = 6.5
		# (A good step out from the post: beside it, the post and its rail burned out to flat white.)
		var o := ((best.root as Node3D).global_position - (best.pen as Node3D).global_position) * Vector3(1, 0, 1)
		var at: Vector3 = (best.root as Node3D).global_position + o.normalized() * 1.25 + Vector3(0, -0.2, 0)
		if _light.global_position.distance_to(at) > 0.1:
			_light.light_energy = move_toward(_light.light_energy, 0.0, delta * 8.0)
			if _light.light_energy <= 0.0:
				_light.global_position = at
		else:
			_light.light_energy = move_toward(_light.light_energy, 1.2 * float(best.k), delta * 5.0)


## The same one light, over the nearest pen that is in bed.
func _low(delta: float) -> void:
	var by: Dictionary = {}
	for l: Dictionary in lamps.values():
		if not l.lit and _here(l) and (by.is_empty() or _flat(l.root.global_position, player.global_position) < _flat(by.root.global_position, player.global_position)):
			by = l
	if by.is_empty():
		_ember.light_energy = move_toward(_ember.light_energy, 0.0, delta * 2.0)
		return
	var in_ := ((by.pen as Node3D).global_position - (by.root as Node3D).global_position) * Vector3(1, 0, 1)
	_ember.global_position = (by.root as Node3D).global_position + in_.normalized() * 0.9 + Vector3(0, -0.35, 0)
	_ember.light_energy = move_toward(_ember.light_energy, 0.85, delta * 0.8)


## The moon.
func _moon(delta: float) -> void:
	var over: Dictionary = {}
	for l: Dictionary in lamps.values():
		if int(l.downs) > 0 and _here(l) and (over.is_empty() or _flat(l.root.global_position, player.global_position) < _flat(over.root.global_position, player.global_position)):
			over = l
	var at: Vector3 = (over.pen as Node3D).global_position + Vector3(0, 5.5, 0) if not over.is_empty() else Vector3.INF
	if over.is_empty() or _light.light_color != MOON or _light.global_position.distance_to(at) > 0.1:
		_light.light_energy = move_toward(_light.light_energy, 0.0, delta * 4.0)
		if _light.light_energy <= 0.0 and not over.is_empty():
			_light.light_color = MOON
			_light.omni_range = 11.0
			_light.global_position = at
	else:
		_light.light_energy = move_toward(_light.light_energy, 1.5, delta * 0.8)


## One lamp at most is hung in a turn, and none before its file has been read.
func _hang() -> void:
	if not evening():
		return
	for slot: Node in ranch.call("_plot_slots"):
		var pen := slot.call("get_built") as Node3D
		if pen == null or not pen.has_method("gate_point") or (pen.call("ponies") as Array).is_empty() or lamps.has(pen.get_instance_id()) \
				or _flat(pen.global_position, player.global_position) > NEAR:
			continue
		if not ResourceLoader.has_cached(LAMP):
			ReaderScript.ask(LAMP)
			if ReaderScript.status(LAMP) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				return
		var root := Node3D.new()
		add_child(root)
		root.global_position = hook(pen)
		var body := GameProps.make(&"lantern")
		root.add_child(body)
		var halo := NightLights.halo(WARM, 0.95, 0.5)
		root.add_child(halo)
		halo.position = Vector3(0, -0.42, 0)
		lamps[pen.get_instance_id()] = {"pen": pen, "root": root, "halo": halo, "lit": true, "k": 0.0, "kind": kind_for(pen), "downs": 0, "t": 0.0,
			"sleepers": [], "who": null, "step": 0, "turned": 0.0}
		return


## On the gatepost, on the outside, where a hoof gets at it.
func hook(pen: Node3D) -> Vector3:
	var gate: Vector3 = pen.call("gate_point")
	var out := (gate - pen.global_position) * Vector3(1, 0, 1)
	out = out.normalized() if out.length() > 0.1 else Vector3.BACK
	var at := gate + Vector3(-out.z, 0, out.x) * 1.62 + out * 0.24
	var g: Variant = pen.get("ground_sampler")
	at.y = (float(pen.call("_ground", at.x, at.z)) if g is Callable and (g as Callable).is_valid() else pen.global_position.y) + 1.95
	return at


func _put_away(id: int) -> void:
	var l: Dictionary = lamps[id]
	_give_back(l)
	(l.root as Node3D).queue_free()
	lamps.erase(id)


func _at(at: Vector3) -> Dictionary:
	for l: Dictionary in lamps.values():
		if is_instance_valid(l.root) and l.lit and _flat(l.root.global_position, at) < REACH:
			return l
	return {}


## THE LAST THING OF AN EVENING, not the first: whoever did at dusk what the lamp offered had put the pen to bed, and nothing more came of the
## evening (home_days.gd, 2026-12-31). It is hers to turn down once something has been on at that pen (stirred), or from LATE s into the night on.
const LATE := 60.0
## Pen (instance id) -> the day something was last on there that she sat in.
var _stirred := {}


func stirred(pen: Node3D) -> void:
	_stirred[pen.get_instance_id()] = _day


func _was_on(pen: Node3D) -> bool:
	return int(_stirred.get(pen.get_instance_id(), -1)) == _day


func _bedtime(l: Dictionary) -> bool:
	if int(l.downs) > 0 or _was_on(l.pen):
		return true
	var party: Node = ranch.call("home_slumber") if ranch.has_method("home_slumber") else null
	if _phase < 3 or party != null and bool(party.call("has", l.pen)):
		return false
	var w: Variant = ranch.get("_world")
	return w == null or float((w as Object).call("phase_progress")) * 420.0 >= LATE


func offer(at: Vector3) -> String:
	if not evening():
		return ""
	var l := _at(at)
	return "turn it down" if not l.is_empty() and _bedtime(l) else ""


func use() -> bool:
	var l := _at(player.global_position)
	if not evening() or l.is_empty() or not _bedtime(l):
		return false
	# (She never came to sit with them: they ask once.)
	if int(l.downs) == 0 and not _was_on(l.pen) and not l.get("begged", false) and (l.pen.call("ponies") as Array).size() > 1:
		l["begged"] = true
		l.k = 0.25
		var near: Variant = l.pen.call("nearest_resident", player.global_position)
		var p: Variant = l.pen.call("body_for", near.uid) if near != null else null
		if is_instance_valid(p):
			Bark.pop(p, ["One more! Just ONE more!", "Not YET. One more.", "Five minutes? Four?"][posmod(_day, 3)], 2.0)
			p.call("play_action", &"hop")
			return true
	l.lit = false
	l.t = 0.0
	l.step = 0
	l.turned = 0.0
	l.downs += 1
	_sound(&"gate_latch", l.root.global_position)
	if l.downs == 1:
		for inst: Variant in l.pen.call("ponies"):
			inst.happiness = minf(1.0, float(inst.happiness) + HAPPY)
		_to_bed(l)
	return true


## One thing in a turn, once its file has been read: the straw, bed by bed, then the sheet, then the lights.
func _make_beds(l: Dictionary) -> void:
	var made: int = l.get("made", 0)
	var room := mini(int(l.pen.get("capacity")), BEDS.size())
	var all := room + int(room >= ROOF_FROM) + int(room >= BULBS_FROM)
	if made >= all or not _here(l):
		return
	var id: StringName = &"sl_straw" if made < room else &"sl_roof" if made == room else &"sl_bulbs"
	if not _read(id):
		return
	l["made"] = made + 1
	var n := GameProps.make(id)
	(l.root as Node3D).add_child(n)
	if made < room:
		n.global_position = place(l.pen, BEDS[made])
		n.rotation.y = place_yaw(l.pen, BEDS[made])
	else:
		var o := _out_of(l.pen)
		var at: Vector3 = (l.pen as Node3D).global_position + o * (ROOF_OUT if made == room else BULBS_OUT)
		at.y = _ground(l.pen, at)
		n.global_position = at
		n.rotation.y = atan2(o.x, o.z)
	n.scale = Vector3.ONE * 0.05
	n.create_tween().tween_property(n, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _read(id: StringName) -> bool:
	var path := GameProps.DIR + String(id) + ".glb"
	if ResourceLoader.has_cached(path):
		return true
	ReaderScript.ask(path)
	return ReaderScript.status(path) != ResourceLoader.THREAD_LOAD_IN_PROGRESS


static func _ground(pen: Node3D, at: Vector3) -> float:
	var g: Variant = pen.get("ground_sampler")
	return float(pen.call("_ground", at.x, at.z)) if g is Callable and (g as Callable).is_valid() else pen.global_position.y


## A quilt over whoever is asleep, and off her when she is up.
func _quilt(l: Dictionary, s: Dictionary) -> void:
	var q: Variant = s.get("quilt")
	if s.pose != &"sleep" or s.place < 0:
		if is_instance_valid(q):
			(q as Node).queue_free()
			s.erase("quilt")
		return
	var vis := s.p.get(&"visuals") as Node3D
	if is_instance_valid(q):
		# (She breathes.)
		(q as Node3D).scale.y = move_toward((q as Node3D).scale.y, float(s.size) * (1.0 + 0.018 * sin(float(s.t) * 1.7)), 0.06)
		return
	if vis == null or float(s.t) < float(s.at) + 2.0 or not _read(&"sl_blanket"):
		return
	var n := GameProps.make(&"sl_blanket")
	(l.root as Node3D).add_child(n)
	n.global_position = (s.p as Node3D).global_position
	n.rotation.y = vis.global_rotation.y
	# (By how high her hips are as she lies: a filly's quilt is a small one.)
	var hip := 0.4
	var sk := vis.find_children("*", "Skeleton3D", true, false)
	for bone: String in ["Pelvis", "DEF_Hip"]:
		if not sk.is_empty() and (sk[0] as Skeleton3D).find_bone(bone) >= 0:
			hip = ((sk[0] as Skeleton3D).global_transform * (sk[0] as Skeleton3D).get_bone_global_pose((sk[0] as Skeleton3D).find_bone(bone))).origin.y - n.global_position.y
	s["size"] = clampf(hip / 0.4, 0.7, 1.3)
	n.scale = Vector3(s.size, 0.1, s.size)
	GameProps.tint(n, s.color)
	s["quilt"] = n


## ASLEEP IS ASLEEP: lids shut. (Whoever a scene holds is not asked how she feels, pony.gd, so nopony told her eyes.)
func _lids(s: Dictionary, delta: float) -> void:
	s["lid_t"] = float(s.get("lid_t", 0.0)) - delta
	var shut: bool = s.pose == &"sleep"
	if float(s.lid_t) > 0.0 and shut == bool(s.get("shut", false)):
		return
	s["lid_t"] = 0.3
	if shut or s.get("shut", false):
		shut_eyes(s.p, shut)
	s["shut"] = shut


## Her own lids when you are near (Pony wears them only then), the painted ones when you are not.
static func shut_eyes(p: Node3D, shut: bool) -> void:
	var f := p.call("_face_ref") as PonyFace if p.has_method("_face_ref") else null
	if f == null:
		return
	if f.eyes_closed != shut:
		f.eyes_closed = shut
		if not f.active:
			f.settle()
	if shut:
		p.call("show_face", &"asleep", 0.6)


## Is somepony asleep in a pen you stand at? (Then nopony who stands about behind you has E: ranch.gd.)
func sleeps_by(at: Vector3) -> bool:
	for l: Dictionary in lamps.values():
		if is_instance_valid(l.pen) and _flat(l.pen.global_position, at) < 9.0 and (l.sleepers as Array).any(func(s: Dictionary) -> bool: return s.pose == &"sleep"):
			return true
	return false


func _bare(s: Dictionary) -> void:
	if is_instance_valid(s.get("p")) and s.get("shut", false):
		s["shut"] = false
		shut_eyes(s.p, false)
	for k: String in ["quilt", "has"]:
		if is_instance_valid(s.get(k)):
			(s[k] as Node).queue_free()
		s.erase(k)


## Is there a sheet over the back row of this pen, and rain on it?
func _dry(pen: Node3D) -> bool:
	var w: Variant = ranch.get("_world")
	return int(pen.get("capacity")) >= ROOF_FROM and w != null and int((w as Object).call("weather")) in [1, 3]


## Where in the pen a place is, and which way she looks there.
static func place(pen: Node3D, k: int) -> Vector3:
	var o := _out_of(pen)
	var at := pen.global_position + Vector3(-o.z, 0, o.x) * PLACES[k].x + o * PLACES[k].y
	var g: Variant = pen.get("ground_sampler")
	at.y = float(pen.call("_ground", at.x, at.z)) if g is Callable and (g as Callable).is_valid() else pen.global_position.y
	return at


static func place_yaw(pen: Node3D, k: int) -> float:
	var way := _out_of(pen).rotated(Vector3.UP, PLACES[k].z)
	return atan2(-way.x, -way.z)


static func _out_of(pen: Node3D) -> Vector3:
	var o := ((pen.call("gate_point") as Vector3) - pen.global_position) * Vector3(1, 0, 1)
	return o.normalized() if o.length() > 0.1 else Vector3.BACK


## Who sleeps where: best friends beside each other, a loner at the end of the back row, and everypony else at the nearest that is free.
static func share(pen: Node3D, who: Array, wet := false) -> Array[int]:
	var out: Array[int] = []
	out.resize(who.size())
	out.fill(-1)
	var free: Array = BEDS.slice(0, clampi(maxi(int(pen.get("capacity")), who.size()), 0, BEDS.size()))
	var ids := who.map(func(s: Dictionary) -> StringName: return s.id)
	var far := func(i: int, k: int) -> float: return _flat((who[i].p as Node3D).global_position, place(pen, k)) + (0.0 if (k < 4) != wet else 1.2 if not wet else 20.0)
	for i in who.size():
		if out[i] >= 0:
			continue
		for f: StringName in Habits.friend_of(ids[i]):
			var j := ids.find(f)
			if j < 0 or out[j] >= 0:
				continue
			var best: Array = []
			for two: Array in TWOS:
				if free.has(two[0]) and free.has(two[1]) and (best.is_empty() or far.call(i, two[0]) < far.call(i, best[0])):
					best = two
			if not best.is_empty():
				var turn: int = 0 if far.call(i, best[0]) + far.call(j, best[1]) <= far.call(j, best[0]) + far.call(i, best[1]) else 1
				out[i] = best[turn]
				out[j] = best[1 - turn]
				free.erase(best[0])
				free.erase(best[1])
			break
	for alone: bool in [true, false]:
		for i in who.size():
			if out[i] >= 0 or alone and who[i].like != &"loner" or free.is_empty():
				continue
			var best: int = free[0]
			for k: int in free:
				if alone and k in [4, 7] and not best in [4, 7] or (not alone or (k in [4, 7]) == (best in [4, 7])) and far.call(i, k) < far.call(i, best):
					best = k
			out[i] = best
			free.erase(best)
	return out


## Her way there. True once she stands on it, looking out.
func _goes(l: Dictionary, s: Dictionary, delta: float) -> bool:
	var p: Node3D = s.p
	var vis := p.get(&"visuals") as Node3D
	var at := p.global_position
	var goal := place(l.pen, s.place)
	var to := (goal - at) * Vector3(1, 0, 1)
	s["way"] = float(s.get("way", 0.0)) + delta
	var yaw := place_yaw(l.pen, s.place)
	var there := to.length() < 0.06
	var v := 0.0
	if not there:
		v = minf(1.9, maxf(0.4, to.length() * 3.0))
		at += to.normalized() * minf(to.length(), v * delta)
		# (Round the others, but not when she is nearly there: nopony is pushed out of her own bed.)
		if p is CharacterBody3D and to.length() > 0.9 and float(s.way) < 7.0:
			at += (BodySpaceScript.push_on(p) * Vector3(1, 0, 1)).limit_length(1.0) * delta
		if to.length() > 0.35:
			yaw = atan2(-to.x, -to.z)
		at.y = lerpf(p.global_position.y, goal.y, minf(1.0, delta * 6.0))
		p.global_position = at
	var turned := true
	if vis != null:
		vis.rotation.y = lerp_angle(vis.rotation.y, yaw, 1.0 - exp(-8.0 * delta))
		p.set(&"_visual_yaw", vis.rotation.y)
		turned = absf(angle_difference(vis.rotation.y, yaw)) < 0.06
	p.set(&"velocity", Vector3.ZERO)
	p.set(&"scene_pose", &"")
	if p.has_method("_update_animation"):
		p.call("_update_animation", v, delta, 0.0 if there else -1.0)
	return there and turned


## All who are free go to their places and lie down.
func _to_bed(l: Dictionary) -> void:
	var m: Node3D = ranch.call("pen_moments") if ranch.has_method("pen_moments") else null
	if m != null and not (m.get("now") as Dictionary).is_empty() and m.get("now").pen == l.pen:
		m.call("stop")
	var wait := 0.7
	for inst: Variant in l.pen.call("ponies"):
		var p: Variant = l.pen.call("body_for", inst.uid)
		if not is_instance_valid(p):
			continue
		# (Vinyl at her desk and Twilight in her book stayed up all night: whatever she was at is over.)
		for other: Node in get_tree().get_nodes_in_group(&"pen_moments"):
			if other != self and other.has_method("let_go"):
				other.call("let_go", p)
		if _can(p):
			l.sleepers.append(_row(p, inst, wait))
			wait += randf_range(0.2, 0.7)
	var places := share(l.pen, l.sleepers, _dry(l.pen))
	for i in places.size():
		l.sleepers[i].place = places[i]
		l.sleepers[i].there = places[i] < 0
	(l.pen as Node3D).set_meta(&"in_bed", true)


func _can(p: Variant) -> bool:
	return is_instance_valid(p) and p.is_inside_tree() and p.is_visible_in_tree() and not bool(p.get(&"scene_hold")) and not bool(p.call("is_held")) and not bool(p.call("is_leaving"))


## Whoever was out, or held by something, when the lamp went down: to a place that is free, as soon as she can.
func _late_ones(l: Dictionary) -> void:
	for inst: Variant in l.pen.call("ponies"):
		var p: Variant = l.pen.call("body_for", inst.uid)
		if not _can(p) or (l.sleepers as Array).any(func(s: Dictionary) -> bool: return is_same(s.p, p)):
			continue
		var s := _row(p, inst, 0.2)
		# (Where there is straw: Scootaloo lay on the grass beside an empty nest.)
		for k: int in BEDS.slice(0, clampi(maxi(int(l.pen.get("capacity")), (l.sleepers as Array).size() + 1), 0, BEDS.size())):
			if (l.sleepers as Array).all(func(o: Dictionary) -> bool: return o.place != k) and (s.place < 0 \
					or _flat(p.global_position, place(l.pen, k)) < _flat(p.global_position, place(l.pen, s.place))):
				s.place = k
		s.there = s.place < 0
		l.sleepers.append(s)
		return


func _row(p: Node3D, inst: Variant, wait: float) -> Dictionary:
	p.set(&"scene_hold", true)
	p.set(&"posed", true)
	p.set(&"scene_pose", &"")
	# HER OWN WAY TO BED, by what she is like (pony_traits.gd).
	var like := PonyTraitsScript.quirk_of(inst)
	var d: Variant = p.call("get_data")
	var s := {"p": p, "at": wait, "pose": &"", "t": 0.0, "like": like, "sits": 0.0, "id": StringName(d.id) if d != null else &"", "place": -1, "there": false, "color": Knots.color_of(inst), "size": 1.0}
	match like:
		&"sleepy":
			s.at = 0.15
		&"night_owl":
			# (Sits up a good while in the dark.)
			s.sits = 13.0
		&"skittish":
			s.sits = 4.5
		&"loner":
			s.at = wait + 2.5
		&"showoff":
			p.call("play_action", &"hop")
			s.at = wait + 1.0
		&"glutton":
			p.call("play_action", &"nod")
	if float(s.sits) > 0.0:
		s.at = wait + float(s.sits)
	return s


func _sleep_on(l: Dictionary, delta: float) -> void:
	l.t += delta
	if int(l.downs) == 0:
		return
	l["looked"] = float(l.get("looked", 0.0)) + delta
	if float(l.looked) > 1.0:
		l.looked = 0.0
		_late_ones(l)
	var here := (l.sleepers as Array).filter(func(s: Dictionary) -> bool:
		return is_instance_valid(s.p) and s.p.is_inside_tree() and not bool(s.p.call("is_held")) and not bool(s.p.call("is_leaving")))
	if here.size() != (l.sleepers as Array).size():
		for s: Dictionary in l.sleepers:
			if not here.has(s):
				_bare(s)
			if not here.has(s) and is_instance_valid(s.p):
				_free(s.p)
		l.sleepers = here
	for s: Dictionary in here:
		if not s.there:
			s.there = _goes(l, s, delta)
			continue
		s.t += delta
		if s.pose == &"" and s != l.who and float(s.get("sits", 0.0)) > 0.0 and s.t > float(s.at) - float(s.sits):
			s.pose = &"sit"
			s.sits = 0.0
			if s.like == &"skittish":
				_eyes(s.p, player.global_position + Vector3(0, 1.2, 0))
		elif s.pose in [&"", &"sit"] and s != l.who and s.t > float(s.at):
			s.pose = &"lie"
			_beside(l, s)
		elif s.pose == &"lie" and s != l.who and s.t > float(s.at) + 1.6:
			s.pose = &"sleep"
		_quilt(l, s)
		_lids(s, delta)
		if s.has("thing") and s.pose != &"" and ResourceLoader.has_cached("res://assets/models/games/%s.glb" % s.thing[0]):
			_beside(l, s)
		var p: Node3D = s.p
		p.set(&"velocity", Vector3.ZERO)
		p.set(&"scene_pose", s.pose)
		if p.has_method("_update_animation"):
			p.call("_update_animation", 0.0, delta, 0.0)
	if here.is_empty() and l.kind != &"itself":
		return
	call(StringName("_do_" + String(l.kind)), l, here, delta)


func _beside(l: Dictionary, s: Dictionary) -> void:
	var d: Variant = s.p.call("get_data")
	var row: Array = Habits.OF.get(StringName(d.id), []) if d != null else []
	if row.is_empty() or not row[0] in TO_BED:
		return
	var path := "res://assets/models/games/%s.glb" % row[0]
	if not ResourceLoader.has_cached(path):
		ReaderScript.ask(path)
		s["thing"] = row
		return
	s.erase("thing")
	var vis: Node3D = s.p.get(&"visuals")
	var n := GameProps.make(row[0])
	(l.root as Node3D).add_child(n)
	# (Before her nose, a little to one side: beside her it lay under her neighbor, or behind her.)
	var at: Vector3 = (s.p as Node3D).global_position + (vis.global_basis.x * 0.42 - vis.global_basis.z * 1.2 if vis != null else Vector3.RIGHT * 0.85)
	var g: Variant = l.pen.get("ground_sampler")
	at.y = float(l.pen.call("_ground", at.x, at.z)) if g is Callable and (g as Callable).is_valid() else (s.p as Node3D).global_position.y
	n.scale = Vector3.ONE * float(row[2]) * 0.8
	n.global_position = at
	if vis != null:
		n.global_rotation.y = vis.global_rotation.y + deg_to_rad(float(row[6]))
	if Habits.COLORS.has(s.id):
		GameProps.tint(n, Habits.COLORS[s.id])
	# (On the grass, wherever its own middle is.)
	var low := INF
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		low = minf(low, (mi.global_transform * mi.get_aabb()).position.y)
	if low < INF:
		n.global_position.y += at.y - low
	s["has"] = n


## You have gone a little way, and are not looking.
func _back_turned(l: Dictionary) -> bool:
	return _flat(l.root.global_position, player.global_position) > 4.5 and not _seen(l)


func _seen(l: Dictionary) -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return false
	var to := ((l.root as Node3D).global_position - cam.global_position) * Vector3(1, 0, 1)
	return (-cam.global_basis.z * Vector3(1, 0, 1)).normalized().dot(to.normalized()) > 0.45


func _asleep(here: Array) -> bool:
	return here.all(func(s: Dictionary) -> bool: return s.pose == &"sleep")


func _do_plain(_l: Dictionary, _here: Array, _delta: float) -> void:
	pass


func _do_night(l: Dictionary, here: Array, _delta: float) -> void:
	if l.downs > 1 or here.size() < 2:
		return
	var says := [[2.4, 0, "Night."], [4.2, 1, "Night."], [5.8, 2 % here.size(), "Night!"], [9.6, 0, "...Night."]]
	if l.step < says.size() and l.t > float(says[l.step][0]):
		Bark.pop(here[says[l.step][1]].p, says[l.step][2], 1.6)
		l.step += 1


func _do_again(l: Dictionary, here: Array, delta: float) -> void:
	if l.who == null:
		if l.lit or l.downs > AGAIN or not _asleep(here):
			return
		l.turned = float(l.turned) + delta if _back_turned(l) else 0.0
		if l.turned < 1.6:
			return
		here.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _flat(a.p.global_position, l.root.global_position) < _flat(b.p.global_position, l.root.global_position))
		l.who = here[0]
		l.who.pose = &""
		l.lit = true
		l.turned = 0.0
		_sound(&"gate_latch", l.root.global_position)
	elif not here.has(l.who):
		l.who = null
	elif _seen(l) and _flat(l.root.global_position, player.global_position) < 24.0:
		# A moment of the two of you looking at each other.
		_eyes(l.who.p, player.global_position + Vector3(0, 1.2, 0))
		l.turned = float(l.turned) + delta
		if l.turned > 0.7:
			_eyes(l.who.p, Vector3.INF)
			l.who.pose = &"sleep"
			l.who = null
			l.turned = 0.0
	else:
		_eyes(l.who.p, l.root.global_position)


func _do_peek(l: Dictionary, here: Array, _delta: float) -> void:
	if l.who == null:
		if _asleep(here) and l.downs > 0 and _back_turned(l) and l.step == 0:
			l.step = 1
			l.who = here[randi() % here.size()]
			l.who.pose = &"lie"
	elif not here.has(l.who):
		l.who = null
	elif _seen(l) and _flat(l.root.global_position, player.global_position) < 14.0:
		_eyes(l.who.p, Vector3.INF)
		l.who.pose = &"sleep"
		l.who = null
		l.step = 0
	else:
		_eyes(l.who.p, player.global_position + Vector3(0, 1.2, 0))


## (Nopony. As often as you like.)
func _do_itself(l: Dictionary, here: Array, delta: float) -> void:
	if l.lit or not _asleep(here):
		return
	l.turned = float(l.turned) + delta if _flat(l.root.global_position, player.global_position) > 4.5 else 0.0
	if l.turned > 3.4:
		l.lit = true
		l.turned = 0.0


func _eyes(p: Node3D, at: Vector3) -> void:
	var m: Node3D = ranch.call("pen_moments") if ranch.has_method("pen_moments") else null
	if m != null:
		m.call("_turn_head", p, at, 0.08 if at != Vector3.INF else 1.0)


func _free(p: Node3D) -> void:
	p.set(&"scene_hold", false)
	p.set(&"posed", false)
	p.set(&"scene_pose", &"")
	_eyes(p, Vector3.INF)
	if not bool(p.call("is_held")):
		p.set(&"_action", &"")
		p.set(&"_stood_still", false)


func let_go(p: Node3D) -> void:
	for l: Dictionary in lamps.values():
		for s: Dictionary in (l.sleepers as Array).duplicate():
			if is_same(s.p, p):
				_bare(s)
				l.sleepers.erase(s)
				if is_same(l.who, s):
					l.who = null
				_free(p)


func _give_back(l: Dictionary) -> void:
	if is_instance_valid(l.pen):
		(l.pen as Node3D).remove_meta(&"in_bed")
	for s: Dictionary in l.sleepers:
		_bare(s)
		if is_instance_valid(s.p):
			_free(s.p)
	l.sleepers = []


func end_all() -> void:
	for id: int in lamps.keys():
		_put_away(id)


func _sound(id: StringName, at: Vector3) -> void:
	var so := get_node_or_null(^"/root/Sound")
	if so != null and so.has_method("play_at"):
		so.call("play_at", id, at, -6.0)
