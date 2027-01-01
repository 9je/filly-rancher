extends Node3D
## THE 4:10 (docs/AREA_APPLELOOSA.md). Braeburn, who has never had a visitor he did not love, shows you
## his town: a pie duel at noon under the clock, and then the pride of it, the 4:10. It goes by every
## day at ten past four. It is never late and it never stops. Small things fall out of it.
##
## You pick them up, running alongside. The last is a scooter, and the hoof that let it go is orange.
## The rest is world/apple_chase.gd: a handcar, and the roofs, and whose car it was.
##
## Nothing here says where the train comes from. The cars are painted SUNNY ACRES.
##
## State is in the story: flags apple_ticket, apple_met, apple_duel, apple_tags (the scooter),
## apple_done (she is out), apple_hers (she is yours). The days after that: world/apple_station.gd.

const HeldStill := preload("res://world/held_still.gd")
const GameProps := preload("res://world/game_props.gd")
const Bark := preload("res://ui/bark.gd")
const ChaseScript := preload("res://world/apple_chase.gd")
const Accessories := preload("res://systems/accessories.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const SaltBarScript := preload("res://world/salt_bar.gd")
const FunScript := preload("res://world/apple_fun.gd")
const DaysScript := preload("res://world/apple_station.gd")
const HerdScript := preload("res://world/apple_herd.gd")
const HayScript := preload("res://world/apple_hay.gd")
const GroundCue := preload("res://world/ground_cue.gd")

const HOST := &"braeburn"
const HER := &"scootaloo"
## A car and the gap after it; how many, and which one is hers.
const PITCH := 10.4
const CARS: Array[StringName] = [&"ap_caboose", &"ap_box", &"ap_flat", &"ap_box", &"ap_tank", &"ap_box", &"ap_box", &"ap_flat", &"ap_tank", &"ap_box", &"ap_box", &"ap_box", &"ap_box", &"ap_tender", &"ap_engine"]
const HERS := 10
const FREIGHT_V := 7.4
## Between the smiling sun and the door.
const HOOF_X := -1.55
## Hours: noon for the duel, ten past four, and the end of the day.
const AFTERNOON := 0.62
const EVENING := 0.92
const FOUR_FIVE := 16.0 + 5.0 / 60.0

const FOLK := [
	[{"v": 2, "donor": "caramel", "race": "earth", "coat": "e8b27a", "mane": "7a4a34"}, "caramel", Vector2(4.4, 0.6), 90.0, &"idle", Color("8f5a3a"), ["It's always nearly noon.", "Mind my crate."]],
	[{"v": 2, "donor": "carrottop", "race": "earth", "coat": "9fd0c4", "mane": "e2763f"}, "carrottop", Vector2(4.8, 10.6), -90.0, &"idle", Color("f0d9a0"), ["Mind the pies.", "They're not all for eating.", "Judges like pie. Everypony does."]],
	[{"v": 2, "donor": "berrypunch", "race": "earth", "coat": "c98bb0", "mane": "f3dfa2"}, "berrypunch", Vector2(-7.4, 22.6), 60.0, &"sit", Color("6f7fb0"), ["You can wave at the 4:10.", "It don't wave back."]],
	[{"v": 2, "donor": "cheerilee", "race": "earth", "coat": "f0cf86", "mane": "a8443c"}, "cheerilee", Vector2(7.4, 26.0), -120.0, &"idle", Color("b5473c"), ["I set my clock by that train.", "I don't look at it."]],
]
## What falls out of it, and where: x along the platform, z out from the rails, seconds apart.
const DROPS := [[&"collar_bow", -40.0, -30.4], [&"sun_tag", -30.0, -31.2], [&"ribbon_bow", -36.0, -29.4], [&"sun_tag", -21.0, -30.2], [&"collar_bow", -11.0, -29.2], [&"ribbon_bow", -2.0, -29.8], [&"sun_tag", 8.0, -29.2]]
const DUEL_YOU := Vector2(0.0, 7.5)
const DUEL_HIM := Vector2(0.0, 16.5)

var town: Node3D
var ranch: Node3D
var player: CharacterBody3D
var chase: Node3D
## The Salt & Cider, and who keeps it (world/salt_bar.gd).
var salt: Node3D
## What the town does to be judged (world/apple_fun.gd).
var fun: Node3D
## The herd, and its dinner bell (world/apple_herd.gd).
var herd: Node3D
## The tower of bales by the corral (world/apple_hay.gd).
var hay: Node3D
## The day of the judge, and the day of the names (world/apple_station.gd).
var days: Node3D
var host: StageActor
var her: StageActor
var freight: Node3D
var cars: Array[Node3D] = []
## "", hello, lead, duel, wait, run, cart, roofs
var mode := ""
var _busy := false
var _day := 0
var _cues: Node3D
var _folk: Array[Dictionary] = []
var _dipped := false
var _seen_shelf := false
## For the bot: what she would see.
var bell_on := false
var falling: Array[Dictionary] = []


func setup(town_: Node3D, ranch_: Node3D, player_: CharacterBody3D) -> void:
	name = "AppleStory"
	town = town_
	ranch = ranch_
	player = player_
	_new_cues()
	chase = ChaseScript.new()
	add_child(chase)
	chase.call("setup", self)
	salt = SaltBarScript.new()
	add_child(salt)
	salt.call("setup", self)
	fun = FunScript.new()
	add_child(fun)
	fun.call("setup", self)
	days = DaysScript.new()
	add_child(days)
	days.call("setup", self)
	herd = HerdScript.new()
	add_child(herd)
	herd.call("setup", self)
	hay = HayScript.new()
	add_child(hay)
	hay.call("setup", self)


func _story() -> Object:
	var gs: Object = ranch.get("_game_state") if ranch != null else null
	return gs.get("story") if gs != null else null


func flag(id: String) -> bool:
	return _story() != null and bool(_story().call("has_flag", id))


func set_flag(id: String) -> void:
	if _story() != null:
		_story().call("set_flag", id)


func owe(key: String, bits: int) -> void:
	if _story() != null:
		_story().call("owe", key, bits)


func tick(_phase: int, day: int) -> void:
	_day = day
	if flag("apple_done") and not flag("apple_hers") and not bool(town.get("inside")) and not Cinematic.is_playing():
		_give(HER, "apple_hers")


# --- laid out with the town ------------------------------------------------------------------

func pieces() -> Array[Callable]:
	var out: Array[Callable] = [func() -> void:
		# Their models are read on another thread while the rest goes up.
		for id: String in FOLK.map(func(r: Array) -> String: return r[1]) + [String(HOST), String(HER)]:
			PonyVisuals.order(load("res://data/ponies/%s.tres" % id) as PonyData)
		freight = Node3D.new()
		freight.name = "Freight"
		add_child(freight)
		freight.visible = false]
	for i in CARS.size():
		out.append(_car.bind(i))
	for i in FOLK.size():
		out.append(_stand_folk.bind(i))
		out.append(_dress_folk.bind(i))
	out.append(_shelf)
	out.append_array(fun.call("pieces"))
	out.append_array(salt.call("pieces"))
	out.append_array(chase.call("pieces"))
	out.append_array(days.call("pieces"))
	out.append_array(herd.call("pieces"))
	return out


## Nopony is stood up before her model has been read.
func may_step(next: Callable) -> bool:
	if next.get_method() == &"_stand_keep":
		return SaltBarScript.may_stand()
	return next.get_method() != &"_stand_folk" or PonyVisuals.ordered_ready(load("res://data/ponies/%s.tres" % FOLK[next.get_bound_arguments()[0]][1]) as PonyData)


static func car_x(i: int) -> float:
	return i * PITCH - (1.7 if i == CARS.size() - 2 else 1.9 if i == CARS.size() - 1 else 0.0)


func _car(i: int) -> void:
	var n := GameProps.make(CARS[i])
	freight.add_child(n)
	n.position.x = car_x(i)
	town.solid(n, LayersScript.PROPS)
	for id: String in ["Door", "Far"]:
		var d := n.find_child(id, true, false) as MeshInstance3D
		if d != null:
			d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		mi.visibility_range_end = 135.0
		# A box throws the shadow of a closed car: six draws less a car.
		if CARS[i] in [&"ap_box", &"ap_tank"] and i != HERS:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if CARS[i] in [&"ap_box", &"ap_tank"] and i != HERS:
		var sh := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(9.6, 3.0, 2.7)
		sh.mesh = bm
		sh.position.y = 2.4
		sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		n.add_child(sh)
	cars.append(n)
	_hard(n, false)


func _hard(n: Node3D, on: bool) -> void:
	for b: StaticBody3D in n.find_children("*", "StaticBody3D", true, false):
		b.collision_layer = LayersScript.PROPS if on else 0


func _stand_folk(i: int) -> void:
	var row: Array = FOLK[i]
	var n := StageActor.spawn(self, StringName(row[1]), on_ground(row[2].x, row[2].y), float(row[3]) + 180.0)
	_folk.append({"n": n, "t": 0.0, "k": 0, "says": row[6]})
	_awake(n, false)


## (In a frame of their own: a body, its colors and its hat in one were 25 ms.)
func _dress_folk(i: int) -> void:
	var row: Array = FOLK[i]
	var n: StageActor = _folk[i].n
	PonyPaint.apply(n.body, PonyLook.from_stock(row[0]))
	_hat(n.body, row[5])
	fun.call("pack", i, n.body)
	n.clip(row[4], 0.0)
	if n.anim != null:
		n.anim.seek(i * 0.7, true)
	town.draw_to(n, 62.0)


## Nopony in a town you are not in has anything to think about.
static func _awake(n: Node3D, on: bool) -> void:
	n.visible = on
	n.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED


## On top of whatever mane she has, in the town's own colors (they were gray, and half inside her hair).
func _hat(body: Node3D, c: Color, id := &"ap_hat") -> void:
	var e := {"id": id, "model": "res://assets/models/games/%s.glb" % id, "bone": "Head", "at": Vector3(0.0, 1.9, -0.42), "rot": Vector3(8, 0, 0), "scale": 0.92, "mane_reach": 0.26, "on_mane": 0.09}
	var h: Node3D = Accessories.put_on(body, e, &"Stetson")
	if h == null:
		return
	for old in h.get_children():
		old.queue_free()
	var own := GameProps.make(id)
	h.add_child(own)
	GameProps.tint(own, c)


## The lost and found: a bow or two, a tag, a very small hat.
var lost: Array[Node3D] = []
func _shelf() -> void:
	var rows := [[&"collar_bow", 1.8, 0.62, 1.0], [&"ribbon_bow", 2.7, 0.75, 0.6], [&"sun_tag", 3.6, 0.72, 0.7], [&"ribbon_bow", 4.6, 0.75, 0.55], [&"sun_tag", 2.1, 1.5, 0.7], [&"collar_bow", 3.0, 1.42, 1.0],
		[&"sun_tag", 4.2, 1.5, 0.7], [&"collar_bow", 1.9, 2.17, 1.0], [&"ribbon_bow", 3.3, 2.28, 0.6], [&"sun_tag", 4.7, 2.25, 0.7]]
	var hues: Array[Color] = [Color("ff8fb8"), Color("ffd35c"), Color("8fd0ff"), Color("b99cf0"), Color("8fe0b0")]
	for i in rows.size():
		var r: Array = rows[i]
		var n := GameProps.make(r[0])
		town.get("_root").add_child(n)
		n.position = Vector3(r[1], 0.9 + float(r[2]), -27.8)
		n.scale = Vector3.ONE * float(r[3])
		n.rotation.y = PI + sin(i * 2.3) * 0.3
		GameProps.tint(n, hues[i % 5])
		lost.append(n)


## The floor in the town: its ground, a porch, the platform.
func on_ground(x: float, z: float, up := 0.0) -> Vector3:
	var p: Vector3 = town.at(x, z)
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 2.4, 0), p - Vector3(0, 0.5, 0), LayersScript.PROPS | LayersScript.TERRAIN)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return (hit.position if not hit.is_empty() else p) + Vector3(0, up, 0)


# --- coming and going --------------------------------------------------------------------------

func arrived() -> void:
	town.set("clock_at", FOUR_FIVE if flag("apple_duel") else fun.call("clock"))
	town.set("hour", EVENING if flag("apple_done") else AFTERNOON if flag("apple_duel") else 0.0)
	var gone := int(days.call("_var", "apple_left", -1))
	for i in _folk.size():
		_folk[i].erase("off")
		if i == gone:
			_folk[i]["off"] = true
		_awake(_folk[i].n, not _folk[i].has("off"))
	falling.clear()
	_say_t = 0.0
	herd.call("dress")
	hay.call("dress")
	if flag("apple_done"):
		# There is no 4:10 any more, for whoever threw the lever.
		mode = "" if flag("apple_dust") else "wait"
		_wait = 12.0
		var sent_home := flag(HIS_FLAG)
		if bool(days.call("arrived")):
			return
		# He lives with you now: the town minds its own clock.
		if sent_home:
			return
		_host_at(-6.0, -28.6, 180.0)
		if _he_asks():
			host.add_to_group(&"can_win")
			_bark("Mind if I ride back with you?")
		else:
			_bark("Judge comes tomorrow. 4:10!" if days.call("stage") == "wait" and not flag("apple_lever") else "You came back! On time!")
	elif not flag("apple_met"):
		_hello()
	elif not flag("apple_duel"):
		_lead_i = next_stop()
		_host_at(LEAD[_lead_i][0].x, LEAD[_lead_i][0].y, 180.0)
		mode = "lead"
	elif not flag("apple_tags"):
		_host_at(-6.0, -28.6, 180.0)
		mode = "wait"
		_wait = 4.0
	else:
		_ready_cart()


## The score out here (ranch.gd _update_music): the street has the market's tune, the chase its own,
## and from the moment the scooter lands until she is out there is only the wind.
func tune() -> StringName:
	if mode == "lever":
		return &"hush"
	if mode == "herd":
		return &"stealth"
	if mode == "cart" or mode == "roofs" and not bool(chase.get("_pulled")):
		return &"stealth"
	if flag("apple_done"):
		return &"night"
	return &"hush" if flag("apple_tags") or mode == "duel" else &"town"


func may_leave() -> bool:
	return not _busy and mode in ["", "wait", "lead", "ready"]


## Once he has gone home with you (or further) she who sets her clock by the train has his job.
func _host_at(x: float, z: float, yaw: float) -> void:
	if host == null:
		if flag(HIS_FLAG):
			host = _folk[DaysScript.STAND_IN].n
			_folk[DaysScript.STAND_IN]["off"] = true
			host.add_to_group(&"has_his_job")
		else:
			host = StageActor.spawn(self, HOST, Vector3.ZERO)
			if not _has_hat(host.body):
				_hat(host.body, Color("8f5a3a"))
	host.stop()
	host.visible = true
	host.global_position = on_ground(x, z)
	host.set_yaw(yaw)
	host.clip(&"idle")
	host.express(&"happy", 0.0)


static func _has_hat(b: Node3D) -> bool:
	for m: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
		if "hat" in String(m.name).to_lower():
			return true
	return false


func _hello() -> void:
	_busy = true
	mode = "hello"
	_host_at(9.0, -27.6, 90.0)
	var you := on_ground(-3.0, -28.6)
	var him := on_ground(1.6, -28.9)
	ranch.call("_place_player", you, yaw_to(you, him))
	await film([
		{"from": you + Vector3(-2.6, 2.0, -1.6), "to": you + Vector3(-2.2, 1.9, -1.3), "look": you + Vector3(4.0, 1.5, 0.2), "time": 2.4, "fov": 52.0, "call": func() -> void:
			host.clip(&"gallop")
			host.face(him)
			host.glide([him], 1.25)
			after(1.25, func() -> void:
				host.clip(&"rear")
				host.squash(Vector3(1, 0, 0), 0.2)
				snd("skid", him, 0.0))},
		face_shot(host, 0.5, 2.1, 3.0, func() -> void:
			host.face(you)
			host.express(&"grin", 0.1)
			say(host, "hello", "Welcome to Appleloosa!")),
		{"from": town.at(-1.0, -17.0, 5.0), "to": town.at(0.0, -13.0, 3.6), "look": town.at(0, 14.0, 3.4), "time": 3.0, "fov": 58.0, "call": func() -> void:
			say(host, "late", "Nothing here is ever late.")},
		# What they have won. There is a nail left.
		{"from": town.at(0.6, -31.0, 3.5), "to": town.at(-1.5, -30.8, 3.6), "look": town.at(1.2, -27.7, 4.3), "look_to": town.at(-1.9, -27.7, 4.2), "time": 3.4, "fov": 38.0, "call": func() -> void:
			say(host, "second", "Second. Nine years running!")},
		face_shot(host, -0.6, 2.0, 2.8, func() -> void:
			host.clip(&"idle")
			host.express(&"determined", 0.2)
			say(host, "judge", "The judge is on today's 4:10.")),
		{"time": 3.0, "fov": 40.0, "setup": func() -> Dictionary:
			var c: Node3D = fun.get("_card")
			return {"from": c.to_global(Vector3(0.5, 1.8, 3.8)), "to": c.to_global(Vector3(0.2, 1.65, 3.2)), "look": c.to_global(Vector3(0, 1.5, 0))}, "call": func() -> void:
				say(host, "three", "Three things. Then we're first.")},
	])
	set_flag("apple_met")
	host.global_position = on_ground(10.0, -23.0)
	host.set_yaw(180.0)
	ranch.call("_place_player", on_ground(7.4, -28.4), yaw_to(Vector3.ZERO, Vector3(3.0, 0, 5.0)))
	host.clip(&"idle")
	mode = "lead"
	_lead_i = 0
	_busy = false


# --- up the street -------------------------------------------------------------------------------

## His way through the town: where, what he says there, and which of the judge's things is done there.
const LEAD := [[Vector2(10.2, -19.2), "", &""], [Vector2(17.6, -17.4), "", &""], [Vector2(18.2, -12.2), "We're short on citizens.", &"hats"],
	[Vector2(17.6, -17.4), "", &""], [Vector2(6.4, -16.6), "", &""], [Vector2(1.6, -10.0), "The bank. It's mostly hats.", &""], [Vector2(-1.6, 0.6), "Try the salt!", &""],
	[Vector2(-2.4, 16.6), "Loitering. All five of them.", &"weeds"], [Vector2(2.4, 23.0), "And everypony in one picture!", &"photo"], [Vector2(1.0, 15.5), "Now. High noon!", &""]]
var _lead_i := 0


## The first thing not done yet, for whoever comes back halfway.
func next_stop() -> int:
	for i in LEAD.size():
		if LEAD[i][2] != &"" and not bool(fun.call("done", LEAD[i][2])):
			return i
	return LEAD.size() - 1


var _waits := false


func _lead(delta: float) -> void:
	if host == null:
		return
	var last := LEAD.size() - 1
	var stop: Array = LEAD[mini(_lead_i, last)]
	var goal: Vector2 = stop[0]
	var hp: Vector3 = host.global_position - town.get("o")
	var to := goal - Vector2(hp.x, hp.z)
	var gap := host.global_position.distance_to(player.global_position)
	# (He waits at that far, and goes on only when you are nearer again: at one and the same he set off and stopped at each step.)
	_waits = to.length() > 0.3 and not _went_on and gap > ((14.0 if _lead_i == 0 else 10.0) if not _waits else 7.0)
	if to.length() > 0.3 and not _waits:
		var step := minf((8.5 if _went_on else 6.0) * delta, to.length())
		var d := to.normalized() * step
		var at: Vector3 = town.at(hp.x + d.x, hp.z + d.y)
		host.global_position = at
		host.rotation.y = lerp_angle(host.rotation.y, atan2(-to.x, -to.y), 1.0 - exp(-9.0 * delta))
		host.clip(&"gallop" if _went_on else &"trot")
	else:
		# (Only going by, he does not stop for one frame at each.)
		if not _went_on or _lead_i >= last:
			host.clip(&"idle")
			_turn(host, player.global_position, delta)
		var job: StringName = stop[2]
		if to.length() <= 0.3 and gap < 8.0 and _said != _lead_i:
			_said = _lead_i
			_hold = 0.0
			if stop[1] != "" and not (job != &"" and bool(fun.call("done", job))):
				_bark(stop[1])
				_hold = 1.6 if _lead_i != 6 else 3.2
		if to.length() <= 0.3 and _lead_i < last:
			_hold -= delta
			if _went_on or (_said == _lead_i and _hold <= 0.0 and (job == &"" or bool(fun.call("done", job)))):
				_lead_i += 1
	# Not in the mood for it? Walk on, and so does he.
	_far = _far + delta if gap > 17.0 and _nearest_stop() > _lead_i else 0.0
	if _far > 2.5:
		_went_on = true
	elif gap < 9.0 and _went_on:
		_went_on = false
		_lead_i = _nearest_stop()
	var p := here()
	if p.y > 5.5 and p.y < 20.0 and absf(p.x) < 4.6 and _lead_i == last and gap < 13.0 and player.is_on_floor():
		_duel()


## Which stop he is at or on his way to, by where you both are: never one behind you.
func _nearest_stop() -> int:
	var best := _lead_i
	for i in range(_lead_i, LEAD.size()):
		if (LEAD[i][0] as Vector2).distance_to(here()) < (LEAD[best][0] as Vector2).distance_to(here()):
			best = i
	return best


var _far := 0.0
var _went_on := false
var _said := -1
var _hold := 0.0


static func _turn(n: Node3D, to: Vector3, delta: float) -> void:
	var d := to - n.global_position
	if Vector2(d.x, d.z).length() > 0.2:
		n.rotation.y = lerp_angle(n.rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-6.0 * delta))


## Where she is, in the town's measure.
func here() -> Vector2:
	var o: Vector3 = town.get("o")
	return Vector2(player.global_position.x - o.x, player.global_position.z - o.z)


func offer(_from: Vector3) -> String:
	if _busy and mode != "duel" and mode != "roofs":
		return ""
	match mode:
		"duel":
			return "throw" if _can_throw else ""
		"roofs":
			return "pull the pin" if bool(chase.call("at_pin")) else ""
		"ready":
			var c: Node3D = chase.get("handcar")
			return "get on" if c != null and c.global_position.distance_to(player.global_position) < 4.2 else ""
	var p := here()
	var pull: String = days.call("offer")
	if pull != "":
		return pull
	var dinner: String = herd.call("offer")
	if dinner != "":
		return dinner
	var game: String = fun.call("offer")
	if game != "":
		return game
	var at_bar: String = salt.call("offer")
	if at_bar != "":
		return at_bar
	if p.distance_to(Vector2(3.2, -29.0)) < 2.6 and mode in ["wait", "lead"]:
		return "look"
	return ""


func use() -> bool:
	match offer(player.global_position):
		"throw":
			return true
		"pull the pin":
			chase.call("pull_pin")
			return true
		"get on":
			chase.call("begin")
			return true
		"lick the salt", "take on the barkeep":
			return bool(salt.call("use"))
		"look":
			_bark("Nopony ever comes for them.")
			return true
		"":
			return false
		_:
			return bool(days.call("use")) or bool(herd.call("use")) or bool(fun.call("use"))
	return false


# --- high noon --------------------------------------------------------------------------------------

var _can_throw := false
var you_won := 0
var he_won := 0
var _pies: Array[Node3D] = []


func _duel() -> void:
	_busy = true
	mode = "duel"
	var you := on_ground(DUEL_YOU.x, DUEL_YOU.y)
	var him := on_ground(DUEL_HIM.x, DUEL_HIM.y)
	host.stop()
	for r: Array in [[you, 1.9], [him, -1.9]]:
		var t := GameProps.make(&"ap_table")
		_cues.add_child(t)
		t.global_position = town.at(DUEL_YOU.x + float(r[1]), (r[0] as Vector3).z - (town.get("o") as Vector3).z)
		t.rotation.y = PI * 0.5
		for k in 3:
			var p := _pie()
			_cues.add_child(p)
			p.scale = Vector3.ONE * 1.25
			p.global_position = t.global_position + Vector3(0, 1.01, -0.68 + 0.68 * k)
			_pies.append(p)
	var stand := func() -> void:
		host.global_position = him
		host.face(you)
		host.clip(&"idle")
		ranch.call("_place_player", you, yaw_to(you, him))
	stand.call()
	await film([
		{"from": you + Vector3(-5.5, 1.0, 5.5), "to": you + Vector3(-4.6, 0.9, 5.5), "look": you + Vector3(0.0, 2.0, 5.5), "time": 3.2, "fov": 62.0, "call": func() -> void:
			_weed(you.lerp(him, 0.5))},
		face_shot(host, 0.25, 1.5, 2.6, func() -> void:
			host.express(&"cocky", 0.1)
			say(host, "bell", "First pie after the bell.")),
		{"from": town.at(-2.4, 26.0, 3.0), "to": town.at(-2.0, 27.0, 3.6), "look": town.at(0, 39.0, 7.0), "time": 2.2, "fov": 40.0, "call": func() -> void:
			for k in 3:
				after(0.3 + 0.6 * k, func() -> void: snd("tick", town.at(0, 38, 7.0), 4.0, 20.0))},
	])
	stand.call()
	player.set_physics_process(false)
	# Over your shoulder, both of you in it: the follow camera had him behind your ears.
	var was := get_viewport().get_camera_3d()
	var cam := Camera3D.new()
	_cues.add_child(cam)
	cam.fov = 50.0
	cam.far = 900.0
	cam.global_position = you + Vector3(-1.75, 1.95, -3.3)
	cam.look_at(you.lerp(him, 0.6) + Vector3(0.1, 1.0, 0))
	cam.current = true
	_can_throw = true
	you_won = 0
	he_won = 0
	var round_ := 0
	_hint("%s: throw, after the bell" % key(&"interact"))
	while you_won < 2 and he_won < 2:
		var r: String = await _round(round_)
		if r == "you":
			you_won += 1
		else:
			he_won += 1
		round_ += 1
		await secs(0.6)
		if you_won < 2 and he_won < 2:
			_bark(["One to you!", "One each!", "One to me!"][0 if you_won > he_won else 1 if you_won == he_won else 2])
			await secs(1.7)
			_wipe()
	_can_throw = false
	was.current = true
	await _four_o_clock(you_won > he_won)


## One pie each. "you" or "him", by who was hit.
func _round(n: int) -> String:
	bell_on = false
	var wait := randf_range(2.2, 3.4) + 0.9 * n
	var fake := randf_range(1.0, 1.5)
	var faked := false
	var t := 0.0
	var ticked := 0.0
	while t < wait:
		await HeldStill.frame(self)
		var d := get_process_delta_time()
		t += d
		ticked -= d
		if ticked <= 0.0:
			ticked = 0.5
			snd("tick", town.at(0, 38, 7.0), 2.0, 26.0)
		if not faked and t > fake and n > 0:
			faked = true
			if n == 1:
				# Not the bell.
				snd("dinner_bell", (_folk[1].n as Node3D).global_position, 4.0, 30.0)
				Bark.pop(_folk[1].n, "Dinner!", 1.4)
				wait += 0.8
			else:
				_bark("Ah-- choo!")
				host.express(&"wince", 0.05)
				host.squash(Vector3(0, 0, 1), 0.25)
				snd("pop", host.global_position, 2.0, 14.0)
				wait += 0.9
		if Input.is_action_just_pressed(&"interact"):
			# Too soon: it goes straight up.
			_bark("Not yet!")
			await _up_and_down()
			return "him"
	town.ring_bell(8.0)
	bell_on = true
	var his: float = [0.85, 0.72, 0.62][mini(n, 2)]
	t = 0.0
	while t < his:
		await HeldStill.frame(self)
		t += get_process_delta_time()
		if Input.is_action_just_pressed(&"interact"):
			bell_on = false
			await _throw(player, host)
			return "you"
	bell_on = false
	await _throw(host, player)
	return "him"


func _hands(n: Node3D) -> Vector3:
	return n.global_position + Vector3(0, 1.5, 0) - n.global_basis.z * 0.9 if n != player else n.global_position + Vector3(0, 1.5, 0.9)


func _throw(from: Node3D, at: Node3D) -> void:
	var p: Node3D = _pies.pop_back() if not _pies.is_empty() else _pie()
	if p.get_parent() == null:
		_cues.add_child(p)
	var a := _hands(from)
	var b := face_of(at)
	if from == host:
		host.clip(&"rear", 0.05)
	else:
		your_clip(&"rear")
	snd("pie_fly", a, 3.0, 20.0)
	var tw := p.create_tween()
	tw.tween_method(func(k: float) -> void:
		p.global_position = a.lerp(b, k) + Vector3(0, 1.1 * sin(PI * k), 0)
		p.rotation = Vector3(k * PI * 0.5 * signf(b.z - a.z), 0, k * 4.0), 0.0, 1.0, 0.42)
	await tw.finished
	p.queue_free()
	_splat(at)
	if at == host:
		host.clip(&"startle", 0.05)
		host.express(&"dazed", 0.05)
		host.squash(Vector3(0, 0, 1), 0.3)
	else:
		your_clip(&"startle")
	await secs(0.5)
	host.clip(&"idle")
	your_clip(&"idle")


func _up_and_down() -> void:
	var p: Node3D = _pies.pop_back() if not _pies.is_empty() else _pie()
	if p.get_parent() == null:
		_cues.add_child(p)
	var a := face_of(player)
	snd("pie_fly", a, 0.0, 20.0)
	var tw := p.create_tween()
	tw.tween_property(p, "global_position", a + Vector3(0, 3.4, 0.2), 0.5).from(a + Vector3(0, 0.3, 0.4)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(p, "rotation:x", PI, 0.9)
	tw.tween_property(p, "global_position", a + Vector3(0, 0.3, 0), 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	p.queue_free()
	_splat(player)
	host.clip(&"laugh")
	host.express(&"laugh", 0.1)
	await secs(1.0)
	host.clip(&"idle")
	host.express(&"cocky", 0.1)


var _splats: Array[Node3D] = []
## A pie on somepony's face, for as long as it is funny.
func _splat(on: Node3D) -> void:
	var s := GameProps.make(&"ap_splat")
	add_child(s)
	s.set_meta(&"on", on)
	_splats.append(s)
	_wear_splats()
	snd("splat", s.global_position, 5.0, 24.0)
	s.create_tween().tween_property(s, "scale", Vector3.ONE * 0.95, 0.25).from(Vector3(1.7, 1.7, 0.4)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for k in 6:
		puff(s.global_position + Vector3(randf_range(-0.4, 0.4), randf_range(-0.3, 0.4), 0), 0.13, Color("fff4dc"), -0.6, 0.6, Vector3(randf_range(-1.4, 1.4), 1.5, randf_range(-1, 1)))


func _wear_splats() -> void:
	for s in _splats:
		var on: Node3D = Alive.or_null(s.get_meta(&"on"))
		if on == null:
			continue
		var vis := (on.get_node(^"Visuals") as Node3D) if on == player else on
		var ahead := -vis.global_basis.z.normalized()
		s.global_position = face_of(on) + ahead * 0.30 - Vector3(0, 0.03, 0)
		s.rotation.y = atan2(ahead.x, ahead.z)


func _wipe(who: Node3D = null) -> void:
	for s in _splats.duplicate():
		if who == null or s.get_meta(&"on") == who:
			_splats.erase(s)
			var tw := (s as Node3D).create_tween()
			tw.tween_property(s, "scale", Vector3.ONE * 0.01, 0.25)
			tw.tween_callback(s.queue_free)


## Everypony laughs; then the hands go round to five past four, and the sun with them.
func _four_o_clock(won: bool) -> void:
	var you := player.global_position
	var him := host.global_position
	var loser: Node3D = host if won else player
	set_flag("apple_duel")
	await film([
		{"from": you.lerp(him, 0.5) + Vector3(-4.6, 1.4, 0), "to": you.lerp(him, 0.5) + Vector3(-4.0, 1.5, 0), "look": loser.global_position + Vector3(0, 1.3, 0), "time": 2.4, "fov": 46.0, "call": func() -> void:
			host.express(&"laugh" if not won else &"grin", 0.1)
			host.clip(&"laugh")
			say(host, "won" if won else "lost", "That's how you say hello!" if won else "You wear it well!")},
		{"from": town.at(-1.8, 29.0, 2.6), "to": town.at(-1.2, 30.5, 3.4), "look": town.at(0, 39.0, 7.6), "time": 4.4, "fov": 42.0, "call": func() -> void:
			var tw := _cues.create_tween().set_parallel()
			tw.tween_property(town, "clock_at", FOUR_FIVE, 3.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			tw.tween_property(town, "hour", AFTERNOON, 3.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			for k in 14:
				after(0.2 + 0.22 * k, func() -> void: snd("tick", town.at(0, 38, 7.0), 4.0, 20.0))},
		face_shot(host, 0.5, 2.0, 3.2, func() -> void:
			host.clip(&"startle")
			_wipe()
			host.express(&"gasp", 0.05)
			after(0.6, func() -> void:
				host.express(&"grin", 0.1)
				say(host, "410", "The 4:10! You'll love her."))),
	])
	town.set("clock_at", FOUR_FIVE)
	town.set("hour", AFTERNOON)
	_wipe()
	player.set_physics_process(true)
	mode = "wait"
	_wait = 0.0
	_host_run = [Vector2(2.6, 6.0), Vector2(1.5, -14.0), Vector2(9.5, -21.5), Vector2(9.5, -27.0), Vector2(3.0, -29.0)]
	_busy = false
	_clear_table()


func _pie() -> Node3D:
	var p := GameProps.make(&"pie")
	GameProps.tint(p, Color("e0a052"))
	return p


func _clear_table() -> void:
	_new_cues()
	_pies.clear()


## A tumbleweed goes by, as it must.
func _weed(p: Vector3) -> void:
	var w := GameProps.make(&"ap_tumble")
	_cues.add_child(w)
	w.create_tween().tween_method(func(k: float) -> void:
		w.global_position = p + Vector3(lerpf(11.0, -11.0, k), 0.55 + 0.7 * absf(sin(k * 9.0)), 0.6 * sin(k * 4.0))
		w.rotation.z = k * 20.0, 0.0, 1.0, 5.5)


# --- the 4:10 ------------------------------------------------------------------------------------------

var _wait := 0.0
var _host_run: Array = []
var _t := 0.0
var _dropped := 0
var got := 0
var _film_done := false
var _wall: StaticBody3D


func _waiting(delta: float) -> void:
	if host != null and not _host_run.is_empty():
		var g: Vector2 = _host_run[0]
		var o: Vector3 = town.get("o")
		var to := g - Vector2(host.global_position.x - o.x, host.global_position.z - o.z)
		var step := minf(8.0 * delta, to.length())
		var at: Vector2 = Vector2(host.global_position.x - o.x, host.global_position.z - o.z) + to.normalized() * step
		host.global_position = on_ground(at.x, at.y)
		host.rotation.y = lerp_angle(host.rotation.y, atan2(-to.x, -to.y), 1.0 - exp(-10.0 * delta))
		host.clip(&"gallop")
		if to.length() < 0.4:
			_host_run.pop_front()
			if _host_run.is_empty():
				host.clip(&"idle")
				host.face(town.at(-20, -38))
				_bark("Never late. Never stops.")
		return
	_wait -= delta
	if here().y < -14.0 and _wait <= 0.0 and not Cinematic.is_playing() and not bool(town.get("_riding")):
		_freight_comes()


func _freight_comes() -> void:
	mode = "run"
	_t = 0.0
	_dropped = 0
	got = 0
	_film_done = false
	for f in falling:
		if f.n != null:
			(f.n as Node3D).queue_free()
	falling.clear()
	freight.visible = true
	freight.global_position = (town.get("o") as Vector3) + Vector3(-62.0 - CARS.size() * PITCH, 0, town.get("MAIN_Z"))
	# Not in front of it.
	_wall = StaticBody3D.new()
	_wall.collision_layer = LayersScript.PROPS
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(140, 6, 0.4)
	cs.shape = b
	_wall.add_child(cs)
	add_child(_wall)
	_wall.global_position = (town.get("o") as Vector3) + Vector3(0, 3, -35.9)
	if here().y < -34.8:
		player.global_position.z = (town.get("o") as Vector3).z - 34.0
	snd("freight_whistle", town.at(-40, -38, 3.0), 8.0, 60.0)
	_loop("train_loop", 0.0)
	if not flag("apple_tags"):
		_hint("Things fall off it. Catch them.")
	_bark("There she is! Goes up full.")


func _run(delta: float) -> void:
	var o: Vector3 = town.get("o")
	freight.global_position.x += FREIGHT_V * delta
	var x := freight.global_position.x - o.x
	_smoke(delta, FREIGHT_V)
	_loop_at(clampf(-26.0 + 30.0 * (1.0 - absf(here().x - clampf(here().x, x, x + CARS.size() * PITCH)) / 60.0), -40.0, 3.0))
	var daily := flag("apple_tags")
	# One thing at a time, from the car that is passing.
	_t -= delta
	if _dropped < (4 if daily else DROPS.size()):
		var d: Array = DROPS[_dropped]
		if _t <= 0.0 and x + (HERS + 2) * PITCH > float(d[1]) - 6.0:
			_drop(d)
			_dropped += 1
			_t = 1.55
	_fall(delta)
	if not daily and not _film_done and x + HERS * PITCH > 5.0 and _dropped >= DROPS.size() and falling.all(func(f: Dictionary) -> bool: return f.k >= 1.0 or f.n == null) and _t < -0.6:
		_film_done = true
		_scooter()
	if x > 74.0:
		_freight_gone()


func _freight_gone() -> void:
	freight.visible = false
	_loop("", 0.0)
	if _wall != null:
		_wall.queue_free()
		_wall = null
	if mode == "run":
		mode = "" if flag("apple_done") else "wait" if not flag("apple_tags") else "ready"


func _drop(d: Array) -> void:
	var n := GameProps.make(d[0])
	add_child(n)
	GameProps.tint(n, [Color("ff8fb8"), Color("ffd35c"), Color("8fd0ff"), Color("b99cf0")][_dropped % 4])
	n.scale = Vector3.ONE * 1.7
	var to := on_ground(d[1], d[2], 0.45)
	var from := Vector3(to.x - 5.0, (town.get("o") as Vector3).y + 3.0, (town.get("o") as Vector3).z - 36.4)
	n.global_position = from
	# Where it will come down.
	var mark := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.62
	cy.bottom_radius = 0.62
	cy.height = 0.03
	mark.mesh = cy
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1.0, 0.96, 0.75, 0.6)
	mark.material_override = m
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mark)
	mark.top_level = true
	mark.global_position = to - Vector3(0, 0.42, 0)
	mark.scale = Vector3.ONE
	falling.append({"n": n, "from": from, "to": to, "k": 0.0, "id": d[0]})
	snd("flutter", from, 4.0, 18.0)


func _fall(delta: float) -> void:
	for f in falling:
		if f.n == null:
			continue
		var n: Node3D = f.n
		f.k = minf(1.0, f.k + delta / 2.3)
		var k: float = f.k
		n.global_position = (f.from as Vector3).lerp(f.to, k) + Vector3(sin(k * 14.0) * 0.5 * (1.0 - k), 1.8 * sin(PI * pow(k, 0.7)), 0)
		n.rotation = Vector3(sin(k * 11.0) * 0.6 * (1.0 - k), n.rotation.y + delta * 2.4, sin(k * 9.0) * 0.5 * (1.0 - k))
		var d := n.global_position - player.global_position
		if Vector2(d.x, d.z).length() < 1.5 and d.y < 2.6:
			f.n = null
			got += 1
			var caught := k < 1.0
			snd("jingle", n.global_position, 3.0 if caught else -2.0, 16.0)
			for i in 5 if caught else 2:
				puff(n.global_position, 0.12, Color("ffe27a"), 0.4, 0.5, Vector3(randf_range(-2, 2), randf_range(0.5, 2.5), randf_range(-2, 2)))
			var tw := n.create_tween()
			tw.tween_property(n, "scale", Vector3.ONE * 0.05, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			tw.tween_callback(n.queue_free)
			if flag("apple_tags"):
				var eco: Object = ranch.get("_economy")
				if eco != null:
					eco.call("grant", 15)


## Her car, going by. Something orange lets go of something bigger.
func _scooter() -> void:
	_busy = true
	var o: Vector3 = town.get("o")
	var spot := on_ground(4.0, -29.4)
	var you := on_ground(-0.4, -29.2)
	var gate := func() -> Vector3: return freight.global_position + Vector3(HERS * PITCH + HOOF_X, 2.35, 1.55)
	var hoof := _hoof()
	hoof.visible = false
	var scoot := GameProps.make(&"scooter")
	_cues.add_child(scoot)
	scoot.visible = false
	var put_train := func(x: float) -> void: freight.global_position.x = o.x + x - (HERS * PITCH + HOOF_X)
	_host_at(6.6, -28.4, 180.0)
	host.face(o + Vector3(6.6, 0, -38))
	ranch.call("_place_player", you, yaw_to(you, spot))
	await film([
		{"from": Vector3(1.5, 0.5, 3.6), "to": Vector3(0.7, 0.3, 2.5), "follow": hoof, "look_node": hoof, "look_height": 0.0, "time": 3.4, "fov": 44.0, "call": func() -> void:
			put_train.call(-15.0)
			hoof.visible = true
			after(2.0, func() -> void:
				scoot.visible = true
				var a: Vector3 = gate.call() + Vector3(0, 0.3, 0.6)
				snd("jingle", a, -4.0, 10.0)
				scoot.create_tween().tween_method(func(k: float) -> void:
					scoot.global_position = a.lerp(spot, k) + Vector3(0, 1.4 * sin(PI * k), 0)
					scoot.rotation = Vector3(0, 1.2 + k, (1.0 - k) * 5.0), 0.0, 1.0, 0.95))},
		{"from": spot + Vector3(1.9, 0.7, 1.5), "to": spot + Vector3(1.6, 0.6, 1.2), "look": spot + Vector3(0, 0.5, 0), "time": 2.4, "fov": 42.0, "dof": "look", "call": func() -> void:
			scoot.global_position = spot
			snd("slam", spot, -4.0, 14.0)
			scoot.create_tween().tween_property(scoot, "rotation", Vector3(0, 2.2, 1.35), 0.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)},
		# And a small hoof, out as far as it goes, going away.
		{"from": o + Vector3(1.4, 2.7, -34.0), "to": o + Vector3(2.0, 2.7, -34.0), "look_node": hoof, "look_height": 0.0, "time": 3.4, "fov": 40.0, "fov_to": 26.0, "call": func() -> void:
			put_train.call(3.0)
			hoof.rotation.x = 0.0
			# (Their sun smiles beside it, and that is whose train this is.)
			SceneSound.play(ranch, &"acres_tune", -7.0)
			var tw := hoof.create_tween().set_loops(5)
			tw.tween_property(hoof, "rotation:z", 0.35, 0.3)
			tw.tween_property(hoof, "rotation:z", -0.25, 0.3)},
		face_shot(host, 0.5, 2.0, 3.6, func() -> void:
			host.express(&"grin", 0.0)
			host.clip(&"idle")
			say(host, "punctual", "Four-ten on the dot!")
			after(2.0, func() -> void: host.express(&"happy", 0.4))),
		face_shot(host, -0.3, 1.7, 3.4, func() -> void:
			host.express(&"neutral", 0.5)
			say(host, "empty", "Funny. She comes back empty.")),
	])
	hoof.queue_free()
	set_flag("apple_tags")
	_busy = false
	_freight_gone()
	_new_cues()
	_ready_cart()


## Scootaloo's own hoof is her coat's color; between the slats it is all there is of her.
func _hoof() -> Node3D:
	var h := Node3D.new()
	cars[HERS].add_child(h)
	h.position = Vector3(HOOF_X, 2.297, 1.35)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("f08c3a")
	var toon := ToonStyler.to_toon(m, ToonStyler.PRESETS[&"pony"] if ToonStyler.PRESETS.has(&"pony") else ToonStyler.PRESETS[&"prop"])
	var leg := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.115
	c.bottom_radius = 0.10
	c.height = 0.62
	c.rings = 1
	leg.mesh = c
	leg.material_override = toon
	leg.rotation.x = PI * 0.5
	leg.position.z = 0.25
	h.add_child(leg)
	var tip := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.122
	s.height = 0.2
	tip.mesh = s
	tip.material_override = toon
	tip.rotation.x = PI * 0.5
	tip.position.z = 0.56
	h.add_child(tip)
	return h


## The handcar by the platform, and him on it already.
func _ready_cart() -> void:
	mode = "ready"
	chase.call("stand_cart")
	_host_at(-18.0, -31.2, 0.0)
	host.express(&"worried", 0.2)
	_bark("That's not lost. That's thrown.")


# --- home -----------------------------------------------------------------------------------------------

## HE CAN COME HOME WITH YOU (owner 2026-12-24: "no catch braeburn?"). He used to turn up wild in the Orchard once
## the train's story was over, and went on standing here as well. Now he asks, once he has read the names (world/apple_station.gd).
const HIS_FLAG := "apple_brae"
func _he_asks() -> bool:
	if not flag("apple_names") or not flag("apple_hers") or flag(HIS_FLAG) or (ranch.call("_owned_named_ids") as Array).has(HOST):
		return false
	var hunt: Object = ranch.get("hunt")
	return hunt != null and bool((hunt.get("beam") as Object).call("has_follow_room"))


## Who sits by you on the way back.
var _rider: StringName = HER
func guest_aboard() -> Node3D:
	_rider = HER
	if flag("apple_done") and _he_asks():
		_rider = HOST
		if host != null:
			host.visible = false
		if her == null:
			her = StageActor.spawn(self, HOST, player.global_position)
			if not _has_hat(her.body):
				_hat(her.body, Color("8f5a3a"))
		her.visible = true
		take_seat(her)
		her.express(&"grin", 0.1)
		return her
	if flag("apple_done") and not flag("apple_hers"):
		if her == null:
			her = StageActor.spawn(self, HER, player.global_position)
		her.visible = true
		take_seat(her)
		her.express(&"happy", 0.1)
		return her
	return null


## ON A BENCH, AS ONE SITS ON A BENCH (owner 2026-12-25: "Scootaloo sits funny on train"): the "sit" clip is for the
## grass, all four hooves on one level, and it put her half into the bench's back. appleloosa.gd _sit() says where.
const ChairSit := preload("res://world/chair_sit.gd")
const BENCH_UP := 0.55
func take_seat(who: StageActor) -> void:
	who.clip(&"sit", 0.0)
	if who.get_meta(&"seated", false):
		return
	who.set_meta(&"seated", ChairSit.sit(who, BENCH_UP) != null)


func ride_talk() -> void:
	if town.get("guest") == null:
		return
	if _rider == HOST:
		after(1.4, func() -> void: say(her, "count", "I counted the bows."))
		after(4.4, func() -> void: say(her, "stopped", "I stopped counting."))
		return
	after(1.4, func() -> void: say(her, "ramp", "Does your house have a ramp?"))
	after(4.4, func() -> void: say(her, "build", "I can build a ramp."))


func home() -> void:
	mode = ""
	for p in _pools:
		p.visible = false
	for f in _folk:
		_awake(f.n, false)
	fun.call("leave")
	days.call("home")
	herd.call("home")
	hay.call("home")
	if host != null:
		host.visible = false
		if host.is_in_group(&"has_his_job"):
			host = null
	if her != null:
		her.queue_free()
		her = null
	if flag("apple_done") and not flag("apple_hers"):
		_give(HER, "apple_hers")
	elif _rider == HOST and flag("apple_done"):
		_give(HOST, HIS_FLAG)
	_rider = HER


## She gets down on the platform and is yours, as soon as there is room behind you.
var _guest: Node3D
func _give(who: StringName, done: String) -> void:
	var hunt: Object = ranch.get("hunt")
	var spawner: Object = ranch.get("spawner")
	if hunt == null or spawner == null or not bool((hunt.get("beam") as Object).call("has_follow_room")):
		return
	# (Her body is put together on a worker first; till then HER is asked for again.)
	var data := load("res://data/ponies/%s.tres" % who) as PonyData
	if who == HER and not PonyVisuals.at_hand(data):
		return
	var p := player.global_position + Vector3(1.6, 0.1, 0.6)
	_guest = spawner.call("spawn_guest", data, {}, p, 4.0)
	if _guest == null:
		return
	set_flag(done)
	(func() -> void: hunt.call("_win", _guest)).call_deferred()


# --- every frame -------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if player == null or not bool(town.get("inside")):
		return
	if not _splats.is_empty():
		_wear_splats()
	if mode == "run" and not Cinematic.is_playing():
		_run(delta)
	elif mode == "run":
		freight.global_position.x += FREIGHT_V * delta
	_light_pools(delta)
	if _busy or Cinematic.is_playing():
		return
	match mode:
		"lead":
			_lead(delta)
		"wait":
			_waiting(delta)
		"ready":
			_turn(host, player.global_position, delta)
	if mode in ["", "wait", "lead", "ready"]:
		_chatter(delta)
	if flag("apple_done"):
		chase.call("walk_her", delta)


var _say_t := 0.0
func _chatter(delta: float) -> void:
	_say_t -= delta
	if _say_t > 0.0:
		return
	for f in _folk:
		if f.n != host and (f.n as Node3D).visible and (f.n as Node3D).global_position.distance_to(player.global_position) < 4.6:
			Bark.pop(f.n, f.says[f.k % f.says.size()], 2.6)
			f.k += 1
			_say_t = 6.0
			return


# --- what there is to do -----------------------------------------------------------------------------------

## A POOL OF GOLD LIGHT AT EVERYTHING HERE YOU HAVE NOT DONE (owner 2026-12-24: "idk if there's more to do in the applaoza place"):
## the judge's three things, the barkeep, the dinner bell; the handcar when it waits; and when it is all done, the train home.
const TO_CAR := Vector2(-17.2, -29.6)
const TO_BAR := Vector2(-13.5, 0.36)
const TO_NOON := Vector2(1.0, 12.0)
const TO_TRAIN := Vector2(26.0, -31.4)


static func to_do(at_: String, has: Callable) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if at_ == "ready":
		return [TO_CAR] as Array[Vector2]
	if at_ not in ["", "wait", "lead"]:
		return out
	if not has.call("apple_dust"):
		for job: Array in [["apple_hats", FunScript.MARK], ["apple_weeds", FunScript.MOUTH + Vector2(0.9, 0)], ["apple_photo", FunScript.CAMERA]]:
			if not has.call(job[0]):
				out.append(job[1])
	if out.is_empty() and at_ == "lead":
		out.append(TO_NOON)
	if not has.call("apple_salt"):
		out.append(TO_BAR)
	if has.call("apple_done") and not has.call("herd_done"):
		out.append(HerdScript.BELL)
	if out.is_empty() and has.call("apple_done"):
		out.append(TO_TRAIN)
	return out


var _pools: Array[Decal] = []
var _pools_t := 0.0
func _light_pools(delta: float) -> void:
	_pools_t -= delta
	if _pools_t > 0.0:
		return
	_pools_t = 0.4
	var on := not _busy and not Cinematic.is_playing() and String(fun.get("act")) == "" and String(days.get("act")) == ""
	var all: Array[Vector2] = []
	if on:
		all = to_do(mode, flag)
	while _pools.size() < all.size():
		var p := GroundCue.make(Color(1.0, 0.82, 0.32), 1.15, 1.5)
		add_child(p)
		_pools.append(p)
	for i in _pools.size():
		_pools[i].visible = i < all.size()
		if i < all.size():
			# (In the saloon on its floor, not on the ground under it.)
			_pools[i].global_position = salt.call("_floor", all[i]) if all[i] == TO_BAR else on_ground(all[i].x, all[i].y)


# --- shared with the chase -------------------------------------------------------------------------------------

func film(shots: Array) -> void:
	quiet(true)
	await Cinematic.shared(get_tree()).play(shots, {"freeze": [player], "host": ranch})
	_new_cues_keep()
	player.visible = true
	quiet(false)


func face_shot(who: StageActor, side: float, back: float, time: float, call: Callable, fov := 36.0) -> Dictionary:
	return {"time": time, "fov": fov, "dof": "look", "ease": "hold", "setup": func() -> Dictionary:
		var f := who.face_point()
		var b := Basis(Vector3.UP, who.global_rotation.y + PI)
		return {"from": f + b * Vector3(side, 0.06, back), "look": f + b * Vector3(side * -0.06, 0.05, 0)}, "call": call}


## assets/audio/voice/proof/<braeburn|scootaloo>/apple_<take>.wav; a caption until there is one.
func say(who: StageActor, take: String, text: String) -> void:
	who.speak("%s/apple_%s" % [who.id, take], text, Cinematic.shared(get_tree()))


func _bark(text: String) -> void:
	if host != null and host.visible:
		Bark.pop(host, text, 2.6, HOST)


func _hint(text: String) -> void:
	ranch.call("_toast", text)


const InputDeviceScript := preload("res://systems/input_device.gd")
static func key(action: StringName) -> String:
	return "" if DisplayServer.get_name() == "headless" else InputDeviceScript.hint(action)


func secs(s: float) -> void:
	await HeldStill.secs(self, s)


## Cues are tweens on one node: a skipped scene takes its unplayed ones with it.
var _timers: Array[Tween] = []
func after(s: float, f: Callable) -> void:
	var tw := Cinematic.cue(self)
	tw.tween_interval(s)
	tw.tween_callback(f)
	_timers.append(tw)


func _new_cues_keep() -> void:
	for t in _timers:
		if t.is_valid():
			t.kill()
	_timers.clear()


func _new_cues() -> void:
	_new_cues_keep()
	if _cues != null:
		_cues.queue_free()
	_cues = Node3D.new()
	add_child(_cues)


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


## Between somepony's eyes.
func face_of(n: Node3D) -> Vector3:
	if n is StageActor:
		return (n as StageActor).face_point()
	var vis := n.get_node(^"Visuals") as Node3D
	for sk: Skeleton3D in vis.find_children("*", "Skeleton3D", true, false):
		var sum := Vector3.ZERO
		var c := 0
		for b: String in ["LeftEye", "RightEye", "CON_UpperEyelid.L", "CON_LowerEyelid.L", "CON_UpperEyelid.R", "CON_LowerEyelid.R"]:
			var i := sk.find_bone(b)
			if i >= 0:
				sum += (sk.global_transform * sk.get_bone_global_pose(i)).origin
				c += 1
		if c > 0:
			return sum / c
	return n.global_position + Vector3(0, 1.5, 0) - vis.global_basis.z * 0.66


const SOUNDS := {"skid": "strays/pat", "pop": "strays/pop", "jingle": "strays/jingle", "slam": "strays/slam", "knock": "strays/knock", "creak": "strays/creak",
	"lick": "strays/pat", "bonk": "derpy/bonk", "thud": "derpy/rump_thud", "tada": "cabinet/tada", "groan": "strays/groan",
	"house_fall": "strays/house_fall", "gorge/cheer": "gorge/cheer", "ursa/roar": "ursa/roar", "ursa/huff": "ursa/huff", "ursa/gulp": "ursa/gulp", "ursa/hay": "ursa/hay",
	"ursa/crash": "ursa/crash", "ursa/far_step": "ursa/far_step", "ursa/sniff": "ursa/sniff"}


## Kept once heard: read from the disk again for every hoof and bounce it was a file read in the middle of play.
var _heard := {}
func snd(id: String, at: Vector3, db := 0.0, reach := 9.0, pitch := 0.0) -> void:
	var path := "res://assets/audio/scenes/%s.wav" % SOUNDS.get(id, "apple/" + id)
	if not ResourceLoader.exists(path):
		push_warning("apple_story: no sound %s" % path)
		return
	var p := AudioStreamPlayer3D.new()
	if not _heard.has(path):
		_heard[path] = load(path)
	p.stream = _heard[path]
	p.volume_db = db
	p.unit_size = reach
	p.max_distance = reach * 8.0
	p.pitch_scale = pitch if pitch > 0.0 else randf_range(0.96, 1.05)
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)
	p.play()


var _bed: AudioStreamPlayer
func _loop(id: String, db: float) -> void:
	if _bed != null:
		_bed.queue_free()
		_bed = null
	if id == "":
		return
	var s := (load("res://assets/audio/scenes/apple/%s.wav" % id) as AudioStreamWAV).duplicate() as AudioStreamWAV
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = int(s.get_length() * s.mix_rate)
	_bed = AudioStreamPlayer.new()
	_bed.stream = s
	_bed.volume_db = db
	_bed.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	add_child(_bed)
	_bed.play()


func _loop_at(db: float) -> void:
	if _bed != null:
		_bed.volume_db = db


static var _puff_mats := {}
static var _ball: SphereMesh
## A round toon puff: swells, drifts, is gone.
func puff(at: Vector3, size: float, c: Color, rise: float, life: float, drift := Vector3.ZERO) -> void:
	if _ball == null:
		_ball = SphereMesh.new()
		_ball.radial_segments = 14
		_ball.rings = 8
	if not _puff_mats.has(c):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		_puff_mats[c] = ToonStyler.to_toon(m, ToonStyler.PRESETS[&"prop"])
	var n := MeshInstance3D.new()
	n.mesh = _ball
	n.material_override = _puff_mats[c]
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	n.global_position = at
	n.scale = Vector3.ONE * size * 0.4
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector3.ONE * size * 1.5, life * 0.6).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(n, "global_position", at + (Vector3(0, rise, 0) + drift) * 0.6, life * 0.6)
	tw.tween_property(n, "scale", Vector3.ONE * 0.02, life * 0.4).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(n, "global_position", at + Vector3(0, rise, 0) + drift, life * 0.4)
	tw.tween_callback(n.queue_free)


var _puff_t := 0.0
func _smoke(delta: float, v: float, wind := 0.0) -> void:
	_puff_t -= delta
	if _puff_t > 0.0 or cars.size() < CARS.size():
		return
	_puff_t = 1.5 / maxf(v, 1.0)
	puff(cars[-1].global_position + Vector3(2.55, 4.7, 0), 1.15, Color("f3e6dc"), 2.2, 1.8, Vector3(-wind * 1.4, 0, 0))
