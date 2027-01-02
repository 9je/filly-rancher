extends Node3D
## THE DAY OF THE JUDGE, AND THE DAY OF THE NAMES (docs/AREA_DEPTH.md, 3).
##
## Braeburn knows what is on the 4:10 now. The town's pay is on it too, and so is the judge. There is an old
## lever at the west end, for a line that goes nowhere. It is five past four. Pull it, or stand there.
##
## Either way the town keeps it: flags, flowers and first prize, or sand, planks and four strangers at the bar.
## On a later day he reads out the names on the back of the cards he has kept.
##
## Flags: apple_lever (it has been ten past), apple_shine or apple_dust, apple_names, heist_rail (docs/HEIST.md).
## Vars: apple_done_day, apple_lever_day, apple_left (who packed her case).

const HeldStill := preload("res://world/held_still.gd")
const GameProps := preload("res://world/game_props.gd")
const Bark := preload("res://ui/bark.gd")
const LayersScript := preload("res://world/collision_layers.gd")

const LEVER := Vector2(-45.0, -29.4)
## You, hauling: beside it, and a step back for every bit it gives.
const HAUL := Vector2(-43.9, -29.1)
const HIS_PLACE := Vector2(-41.6, -27.2)
## Five minutes, in seconds.
const MINUTES := 75.0
const COMES := 17.0
const V := 14.0
## Where the old line leaves the main one, and how it bends (north, and away).
const SPLIT := -138.0
const BEND := 42.0

const PULL := 0.215
const SLIDE := 0.5
const TELL := 0.55

const JUDGE := &"redheart"
const JUDGE_LOOK := {"v": 2, "donor": "redheart", "race": "earth", "coat": "f7efe0", "mane": "f2c14e"}
## Who is in whose place, if he does not live here any more: she sets her clock by that train.
const STAND_IN := 3
const PAID := 400
const GUESTS := [
	[{"v": 2, "donor": "carrottop", "race": "earth", "coat": "a7b9d6", "mane": "e9d9a8"}, "carrottop"],
	[{"v": 2, "donor": "caramel", "race": "earth", "coat": "c9b0a0", "mane": "4f6a6a"}, "caramel"],
	[{"v": 2, "donor": "berrypunch", "race": "earth", "coat": "e6c3a4", "mane": "8d5a78"}, "berrypunch"],
	[{"v": 2, "donor": "cheerilee", "race": "earth", "coat": "b9d0b0", "mane": "d08a5a"}, "cheerilee"]]
## The bar's stools' end and the table (salt_bar.gd's floor), and which way they look.
const SEATS := [[Vector2(-13.2, 4.5), 90.0], [Vector2(-13.2, 2.9), 90.0], [Vector2(-9.7, -1.9), 90.0], [Vector2(-11.3, -3.4), 180.0]]
const GUEST_SAYS := ["Nice town.", "Is there a back door?", "What time is it?", "Just passing."]
const STRANGERS := ["Peach Crumble.", "Button."]
const LAST_NAME := "Juniper."

var story: Node3D
var town: Node3D
var ranch: Node3D
var player: CharacterBody3D
var fun: Node3D
## "", lever (it is running), pull, film, walk (to the names)
var act := ""
## For the bot: seconds left; how far over; is it kicking.
var left := 0.0
var pull := 0.0
var thrown := false
var kicking := 0.0
var _kick_at := 0.4
var _notch := 0.0
var _lever: Node3D
var _judge: StageActor
var _guests: Array[StageActor] = []
var _dressing: Array[Node3D] = []
var _sun: Node3D
var _front := -400.0
var _rolling := false
var _bent := false
var _warned := false
var _plume := 0.0
var _duck := 0.0
var _duck_t := 25.0
var _guest_t := 0.0
var _guest_k := 0


func setup(story_: Node3D) -> void:
	name = "AppleStation"
	story = story_
	town = story.get("town")
	ranch = story.get("ranch")
	player = story.get("player")
	fun = story.get("fun")


func flag(id: String) -> bool:
	return bool(story.call("flag", id))


func at(p: Vector2, up := 0.0) -> Vector3:
	return town.call("at", p.x, p.y, up)


func _var(id: String, d: Variant) -> Variant:
	var s: Object = story.call("_story")
	return s.call("get_var", id, d) if s != null else d


## Today, for the things that wait for another day.
func note_day(id: String) -> void:
	var s: Object = story.call("_story")
	if s != null:
		s.call("set_var", id, int(town.get("_day")))


## What today is: "" before all this, wait, lever, names, after.
func stage() -> String:
	var day := int(town.get("_day"))
	if not flag("apple_done"):
		return ""
	if not flag("apple_lever"):
		return "lever" if day > int(_var("apple_done_day", -1)) else "wait"
	if not flag("apple_names"):
		return "names" if day > int(_var("apple_lever_day", -1)) else "wait"
	return "after"


# --- laid out with the town ------------------------------------------------------------------------

func pieces() -> Array[Callable]:
	return [_stand_lever, _lay_branch, dress]


func _stand_lever() -> void:
	_lever = town.call("put", &"ap_lever", LEVER.x, LEVER.y)
	_swing(0.0, false)


func _swing(k: float, over: bool) -> void:
	(_lever.find_child("Arm", true, false) as Node3D).rotation.z = lerpf(0.66, -0.66, k)
	(_lever.find_child("Target", true, false) as Node3D).rotation.y = PI * 0.5 if over else 0.0


## `s` metres past the points along the old line (or short of them, on the main one): where, and which way.
static func along(s: float) -> Array:
	var z0 := -38.0
	if s <= 0.0:
		return [Vector2(SPLIT + s, z0), 0.0]
	var a := s / BEND
	if a < PI * 0.5:
		return [Vector2(SPLIT + BEND * sin(a), z0 - BEND * (1.0 - cos(a))), a]
	return [Vector2(SPLIT + BEND, z0 - BEND - (s - BEND * PI * 0.5)), PI * 0.5]


func _lay_branch() -> void:
	var xfs := []
	var s := 3.0
	while s < 300.0:
		var p: Array = along(s)
		xfs.append(Transform3D(Basis(Vector3.UP, p[1]), Vector3((p[0] as Vector2).x, 0.02 if s > 24.0 else -0.02, (p[0] as Vector2).y)))
		s += 5.9
	town.call("many", town.get("_root"), &"ap_track", xfs, 0.0, 200.0)


## Which of the two towns it is: put up once, and again whenever that changes.
func dress() -> void:
	for n in _dressing:
		if is_instance_valid(n):
			n.queue_free()
	_dressing.clear()
	_sun = null
	var root: Node3D = town.get("_root")
	var put := func(id: StringName, p: Vector3, yaw: float, s := 1.0) -> Node3D:
		var n := GameProps.make(id)
		root.add_child(n)
		n.position = p + Vector3(0, float(town.call("h", p.x, p.z)), 0)
		n.rotation.y = yaw
		n.scale = Vector3.ONE * s
		town.call("draw_to", n, 90.0)
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_dressing.append(n)
		return n
	if flag("apple_shine"):
		for z: float in [-14.5, -3.6, 7.0]:
			put.call(&"ap_bunting", Vector3(0, 5.6, z), 0.0)
		for r: Array in [[-5.4, -14.8], [5.4, -14.8], [5.5, -6.6], [5.4, 8.9], [-5.5, 10.6]]:
			put.call(&"flower_tub", Vector3(r[0], 0, r[1]), float(r[1]))
		_sun = put.call(&"ap_prize", Vector3(0, 6.95, -22.7), 0.0)
	elif flag("apple_dust"):
		for r: Array in [[-6.1, -13.0, 1, 1.0], [-6.1, 4.9, 1, 0.9], [-6.1, 11.4, 1, 1.0], [6.1, -12.6, -1, 1.1], [6.1, 3.4, -1, 1.0], [6.2, 15.4, -1, 0.8]]:
			put.call(&"ap_drift", Vector3(r[0], 0, r[1]), PI * 0.5 * float(r[2]), r[3])
		for r: Array in [[0.0, -22.2, 1.4], [-4.2, -22.3, 1.0]]:
			put.call(&"ap_drift", Vector3(r[0], 0, r[1]), 0.0, r[2])
		for r: Array in [[-8.42, 1.95, -10.5, 1], [8.42, 1.95, -10.0, -1], [8.42, 1.95, 1.4, -1]]:
			put.call(&"ap_planks", Vector3(r[0], r[1], r[2]), PI * 0.5 * float(r[3]))
		# Somepony was waving when it went round the bend. (Out by the points, for whoever walks there.)
		put.call(&"ap_boater", Vector3(-47.6, 0.04, -31.6), 2.2).rotation.z = 0.16
		if flag("apple_names"):
			put.call(&"ap_tin", Vector3(0, 6.95, -22.7), 0.0)
		for w: Dictionary in fun.get("weeds"):
			w["in"] = false
	town.call("_light", town.get("_sky"))
	fun.call("refresh")


# --- coming and going -----------------------------------------------------------------------------------

## True if the day has something of its own to say.
func arrived() -> bool:
	act = ""
	if flag("apple_dust"):
		_guests_in()
	match stage():
		"lever":
			_the_judge_comes()
			return true
		"names":
			_walk_with_me()
			return true
	return false


func home() -> void:
	act = ""
	_rolling = false
	_straight()
	if _judge != null:
		_judge.queue_free()
		_judge = null
	for g in _guests:
		if is_instance_valid(g):
			g.queue_free()
	_guests.clear()


func _host() -> StageActor:
	return story.get("host")


# --- five past four ---------------------------------------------------------------------------------------

func _the_judge_comes() -> void:
	story.set("_busy", true)
	story.set("mode", "lever")
	town.set("hour", 0.62)
	town.set("clock_at", 16.0 + 5.0 / 60.0)
	thrown = false
	pull = 0.0
	_notch = 0.0
	_swing(0.0, false)
	story.call("_host_at", 3.2, -29.2, 180.0)
	var host := _host()
	host.express(&"sad", 0.0)
	var you: Vector3 = story.call("on_ground", -1.4, -29.5)
	ranch.call("_place_player", you, story.call("yaw_to", you, host.global_position))
	var pay := GameProps.make(&"bit_bag")
	(story.get("_cues") as Node3D).add_child(pay)
	pay.global_position = _sill()
	pay.scale = Vector3.ONE * 1.15
	var tag := GameProps.make(&"sun_tag")
	pay.add_child(tag)
	tag.position = Vector3(0.05, 0.16, -0.29)
	tag.rotation = Vector3(0.12, PI, 0.1)
	tag.scale = Vector3.ONE * 0.8
	await story.call("film", [
		# At his shelf. It is fuller.
		{"from": town.at(6.8, -31.6, 2.7), "to": town.at(5.9, -31.4, 2.5), "look": town.at(3.0, -28.6, 2.1), "time": 4.0, "fov": 48.0, "call": func() -> void:
			story.call("after", 1.5, func() -> void:
				host.face(you)
				host.express(&"happy", 0.4)
				story.call("say", host, "today", "The judge is on today's 4:10."))},
		# What it throws off every week, with a sunny card on it.
		{"from": _sill() + Vector3(-0.9, 0.75, -2.0), "to": _sill() + Vector3(-0.6, 0.6, -1.5), "look": _sill() + Vector3(0, 0.2, 0), "time": 3.0, "fov": 38.0, "dof": "look", "call": func() -> void:
			story.call("say", host, "pay", "And our pay. Paint. Pies.")},
		story.call("face_shot", host, 0.4, 2.0, 2.6, func() -> void:
			host.express(&"worried", 0.2)
			host.face(at(Vector2(-60, -36)))
			story.call("say", host, "aboard", "And everypony else on it.")),
		{"from": town.at(-37.5, -26.4, 3.3), "to": town.at(-40.0, -26.8, 3.0), "look": town.at(-45.0, -29.4, 1.3), "look_to": town.at(-104.0, -56.0, 1.0), "time": 4.6, "fov": 50.0, "call": func() -> void:
			story.call("say", host, "old", "The old line. Goes nowhere.")},
		story.call("face_shot", host, -0.4, 1.9, 3.0, func() -> void:
			host.face(you)
			host.express(&"sad", 0.1)
			story.call("say", host, "cant", "I've tried all week. I can't.")),
	])
	story.call("_new_cues")
	left = MINUTES
	_front = -400.0
	_rolling = false
	_warned = false
	act = "lever"
	story.set("_busy", false)
	_host_way = [Vector2(-8.0, -28.6), Vector2(-16.4, -28.4), HIS_PLACE]
	story.call("_hint", "The lever, before 4:10. Or not.")


func _sill() -> Vector3:
	return (town.get("o") as Vector3) + Vector3(-0.4, 1.96, -27.86)


var _host_way: Array = []
func _host_goes(delta: float, speed := 4.6) -> void:
	var host := _host()
	if host == null or _host_way.is_empty():
		return
	var p: Vector2 = fun.call("xz", host)
	var d: Vector2 = (_host_way[0] as Vector2) - p
	if d.length() < 0.2:
		_host_way.pop_front()
		if _host_way.is_empty():
			host.clip(&"idle")
		return
	var q := p + d.limit_length(speed * delta)
	host.global_position = story.call("on_ground", q.x, q.y)
	host.rotation.y = lerp_angle(host.rotation.y, atan2(-d.x, -d.y), 1.0 - exp(-9.0 * delta))
	host.clip(&"trot")


## What stands between it and here, in minutes of the town's clock.
func clock() -> float:
	return 16.0 + (5.0 + 5.0 * (1.0 - clampf(left / MINUTES, 0.0, 1.0))) / 60.0


func _tick(delta: float) -> void:
	var was := clock()
	left -= delta
	town.set("clock_at", clock())
	if floori(was * 60.0 + 0.001) != floori(clock() * 60.0 + 0.001):
		story.call("snd", "tick", town.at(0, 38, 7.0), 6.0, 60.0)
		story.call("snd", "tick", player.global_position + Vector3(0, 2, 0), -6.0, 10.0)
	if left < 34.0 and left + delta >= 34.0:
		story.call("snd", "freight_whistle", at(Vector2(-200, -38), 4.0), 6.0, 90.0)
		if act == "lever":
			story.call("_bark", "That's her.")
	if left < COMES:
		if not _rolling:
			_rolling = true
			story.call("_loop", "train_loop", -26.0)
			(story.get("freight") as Node3D).visible = true
			_far_sight(true)
		_front = -left * V
		_lay(_front, false)
		_plume -= delta
		if _plume <= 0.0:
			# You see where it is long before you see it.
			_plume = 0.16
			story.call("puff", at(Vector2(SPLIT + _front - 2.4, -38.0), 5.4), 1.5, Color("fff6e4"), 0.35, 3.2, Vector3(randf_range(-0.5, 0.5), 3.4, 0.6))
		story.call("_loop_at", lerpf(-26.0, -5.0, 1.0 - left / COMES))
	if act == "lever" and _host_way.is_empty():
		_host().face(at(Vector2(-90, -37)))
	if left <= 0.0:
		_ten_past()


## The first few of it are seen from further off than the rest ever has to be.
func _far_sight(on: bool) -> void:
	var cars: Array = story.get("cars")
	for i in range(cars.size() - 5, cars.size()):
		for mi: MeshInstance3D in (cars[i] as Node3D).find_children("*", "MeshInstance3D", true, false):
			mi.visibility_range_end = 330.0 if on else 135.0


## The engine's front is `s` metres past the points: all of it, on one line or bending off on to the other.
func _lay(s: float, bent: bool) -> void:
	var fr: Node3D = story.get("freight")
	var cars: Array = story.get("cars")
	var o: Vector3 = town.get("o")
	var nose: float = story.call("car_x", cars.size() - 1) + 4.4
	fr.global_position = o + Vector3(SPLIT + s - nose, 0, -38.0)
	_bent = bent
	if not bent:
		return
	for i in cars.size():
		var p: Array = along(s - nose + float(story.call("car_x", i)))
		(cars[i] as Node3D).global_transform = Transform3D(Basis(Vector3.UP, p[1]), o + Vector3((p[0] as Vector2).x, 0.02, (p[0] as Vector2).y))


func _straight() -> void:
	var cars: Array = story.get("cars")
	for i in cars.size():
		(cars[i] as Node3D).transform = Transform3D(Basis(), Vector3(story.call("car_x", i), 0, 0))
	_bent = false
	if not cars.is_empty():
		_far_sight(false)


# --- the lever ----------------------------------------------------------------------------------------------

func offer() -> String:
	if story.get("mode") != "lever" or act != "lever" or left < 0.6 or Cinematic.is_playing():
		return ""
	if (story.call("here") as Vector2).distance_to(LEVER) < 2.7:
		return "put it back" if thrown else "pull the lever"
	return ""


func use() -> bool:
	if offer() == "":
		return false
	_haul()
	return true


## Where in this bite it will kick: never at once, never at the very end of it.
func _new_kick() -> void:
	_kick_at = _notch + randf_range(0.10, 0.22)


func _haul() -> void:
	act = "pull"
	story.set("_busy", true)
	pull = 0.0
	_notch = 0.0
	kicking = 0.0
	_new_kick()
	player.set_physics_process(false)
	ranch.call("_place_player", _haul_at(), PI * 0.5)
	var was := get_viewport().get_camera_3d()
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 52.0
	cam.far = 900.0
	cam.global_position = at(Vector2(-38.0, -32.2), 2.9)
	cam.look_at(at(Vector2(-58.0, -28.7), 1.0))
	cam.current = true
	story.call("_hint", "Hold %s. Let go when it kicks.   %s: walk away" % [story.call("key", &"interact"), story.call("key", &"move_back")])
	var host := _host()
	_host_way.clear()
	host.global_position = at(Vector2(-47.0, -26.2))
	host.face(at(LEVER))
	host.clip(&"idle")
	host.express(&"worried", 0.1)
	var let := false
	var loose := 0.0
	while pull < 1.0 and left > 0.0 and act == "pull":
		await HeldStill.frame(self)
		if not is_inside_tree() or not bool(town.get("inside")):
			break
		var d := get_process_delta_time()
		var on := Input.is_action_pressed(&"interact")
		let = let or not on
		if HeldStill.walked_away():
			break
		if kicking > 0.0:
			kicking -= d
			if kicking <= 0.0:
				if on:
					_thrown_off()
				_new_kick()
				_kick_at = maxf(_kick_at, pull + 0.4) if not on else _kick_at
			elif not on and kicking < TELL - 0.12:
				# Let go in time: it has had its kick.
				kicking = 0.0
				_kick_at = 9.0
		elif on:
			pull = minf(1.0, pull + PULL * d)
			loose = 0.0
			if pull >= _kick_at:
				kicking = TELL
				story.call("snd", "creak", at(LEVER, 1.0), 4.0, 12.0, 1.5)
				if not _warned:
					_warned = true
					Bark.pop(host, "Ease off!", 1.0)
			var n := floorf(pull * 3.0 + 0.0001) / 3.0
			if n > _notch and pull < 1.0:
				_notch = n
				story.call("snd", "clunk", at(LEVER, 1.0), 2.0, 14.0, 0.8 + 0.3 * n)
				_new_kick()
		else:
			loose += d
			if loose > 0.35:
				pull = maxf(_notch, pull - SLIDE * d)
				if pull <= _notch and _kick_at > 5.0:
					_new_kick()
		var shake := 0.05 * sin(Time.get_ticks_msec() * 0.07) if kicking > 0.0 else 0.0
		_swing((1.0 - pull if thrown else pull) + shake, thrown)
		if kicking > 0.0 and Engine.get_process_frames() % 5 == 0:
			story.call("puff", at(LEVER, 0.6), 0.16, Color("e6a672"), 0.5, 0.4, Vector3(randf_range(-1, 1), 0.3, randf_range(-1, 1)))
		player.global_position = _haul_at()
		var vis := player.get_node(^"Visuals") as Node3D
		vis.rotation = Vector3(-0.16 if on and kicking <= 0.0 else 0.0, PI * 0.5, shake)
		story.call("your_clip", &"walk" if on and kicking <= 0.0 else &"idle")
	(player.get_node(^"Visuals") as Node3D).rotation = Vector3(0, PI * 0.5, 0)
	if pull >= 1.0:
		thrown = not thrown
		pull = 0.0
		_swing(1.0 if thrown else 0.0, thrown)
		story.call("snd", "clunk", at(LEVER, 1.0), 9.0, 20.0, 0.62)
		get_tree().call_group(CameraRig.LENS_GROUP, &"add_trauma", 0.5)
		for k in 6:
			story.call("puff", at(LEVER, 0.5), 0.35, Color("e6a672"), 0.7, 0.7, Vector3(randf_range(-2, 2), 0.4, randf_range(-2, 2)))
		host.express(&"oh" if thrown else &"sad", 0.1)
		if left > 1.2:
			await story.call("secs", 0.8)
	else:
		pull = 0.0
		_swing(1.0 if thrown else 0.0, thrown)
	if is_instance_valid(was):
		was.current = true
	cam.queue_free()
	player.set_physics_process(true)
	story.call("your_clip", &"idle")
	story.set("_busy", false)
	if act == "pull":
		act = "lever"


func _haul_at() -> Vector3:
	var k := 1.0 - pull if thrown else pull
	return at(HAUL + Vector2(0.95 * k - 0.25, 0.0), 0.02)


## It kicks, and she was still on it.
func _thrown_off() -> void:
	pull = _notch
	story.call("snd", "bonk", at(LEVER, 1.2), 3.0, 12.0)
	story.call("your_clip", &"startle")
	get_tree().call_group(CameraRig.LENS_GROUP, &"add_trauma", 0.5)
	for k in 4:
		story.call("puff", player.global_position + Vector3(0, 1.4, 0), 0.14, Color("ffe27a"), 0.7, 0.5, Vector3(randf_range(-2, 2), 1, randf_range(-2, 2)))


# --- ten past four --------------------------------------------------------------------------------------------

func _ten_past() -> void:
	act = "film"
	# (Whoever was still at it lets go this frame.)
	while bool(story.get("_busy")):
		await HeldStill.frame(self)
	if not bool(town.get("inside")):
		return
	story.set("_busy", true)
	_host_way.clear()
	town.set("clock_at", 16.0 + 10.0 / 60.0)
	story.call("set_flag", "apple_lever")
	story.call("set_flag", "apple_dust" if thrown else "apple_shine")
	note_day("apple_lever_day")
	if not thrown:
		story.call("owe", "apple_first", PAID)
	var host := _host()
	var near := (story.call("here") as Vector2).distance_to(LEVER) < 16.0
	if near:
		host.global_position = at(HIS_PLACE)
		host.face(at(Vector2(-90, -37)))
	if thrown:
		await _nowhere(near)
	else:
		await _first_prize(near)
	_rolling = false
	_straight()
	(story.get("freight") as Node3D).visible = false
	story.call("_loop", "", 0.0)
	fun.call("let_go")
	act = ""
	story.set("mode", "")
	story.set("_busy", false)


func _seat_judge(on: bool) -> StageActor:
	if _judge == null:
		_judge = StageActor.spawn(self, JUDGE, Vector3.ZERO)
		PonyPaint.apply(_judge.body, PonyLook.from_stock(JUDGE_LOOK))
		story.call("_hat", _judge.body, Color.WHITE, &"ap_boater")
	_judge.visible = on
	_judge.express(&"grin", 0.0)
	_judge.clip(&"idle", 0.0)
	return _judge


## It rolls: from `a` metres past the points, for as long as somepony is looking.
var _roll: Tween
func _run_from(a: float, secs: float, bent: bool, v := V) -> void:
	if _roll != null:
		_roll.kill()
	_front = a
	_lay(a, bent)
	_roll = create_tween()
	_roll.tween_method(func(k: float) -> void:
		_front = a + v * secs * k
		_lay(_front, bent), 0.0, 1.0, secs)


## Off it goes, sun and all, to somewhere else.
func _nowhere(near: bool) -> void:
	var host := _host()
	var judge := _seat_judge(true)
	var cars: Array = story.get("cars")
	var o: Vector3 = town.get("o")
	var folk: Array = story.get("_folk")
	var clock_from: Vector3 = town.at(-1.8, 29.0, 2.6)
	var you := player.global_position
	var him := host.global_position
	var mid := (you + him) * 0.5 if near else him
	await story.call("film", [
		# It comes, and does not come here.
		{"from": at(Vector2(-117.0, -30.0), 2.0), "to": at(Vector2(-118.0, -30.5), 2.4), "look": at(Vector2(-150.0, -38.0), 2.6), "look_to": at(Vector2(-112.0, -54.0), 2.6), "time": 3.8, "fov": 54.0, "call": func() -> void:
			_run_from(-16.0, 3.8, true)
			story.call("snd", "rail_clack", at(Vector2(-138, -38)), 6.0, 40.0)
			story.call("snd", "freight_whistle", at(Vector2(-120, -40), 3.0), 4.0, 60.0)},
		{"from": mid + Vector3(4.6, 2.7, 2.6), "to": mid + Vector3(4.2, 3.1, 2.8), "look": at(Vector2(-104.0, -54.0), 1.5), "time": 4.6, "fov": 44.0, "with_you": true, "call": func() -> void:
			_run_from(52.0, 4.6, true)},
		# Somepony had been looking forward to it.
		{"time": 3.6, "fov": 42.0, "setup": func() -> Dictionary:
			_run_from(118.0, 3.6, true, 11.0)
			var car: Node3D = cars[0]
			judge.reparent(car, false)
			judge.position = Vector3(-3.7, 1.16, 0.35)
			judge.rotation = Vector3(0, PI * 0.5, 0)
			return {"follow": car, "from": Vector3(-8.6, 2.7, 2.6), "to": Vector3(-9.6, 2.9, 3.0), "look_node": judge, "look_height": 1.2}, "call": func() -> void:
				judge.clip(&"nod")
				story.call("after", 1.9, func() -> void:
					judge.clip(&"idle")
					judge.express(&"oh", 0.3))},
		# The hand goes on past it. Nothing else does.
		{"from": clock_from, "to": clock_from + Vector3(0.3, 0.5, 1.0), "look": town.at(0, 39.0, 7.6), "time": 3.8, "fov": 36.0, "call": func() -> void:
			story.call("_loop", "", 0.0)
			judge.visible = false
			(story.get("freight") as Node3D).visible = false
			for k in 3:
				story.call("after", 0.5 + k, func() -> void: story.call("snd", "tick", town.at(0, 38, 7.0), 5.0, 20.0))
			story.call("after", 1.5, func() -> void:
				var tw := _hold_tween()
				tw.tween_property(town, "clock_at", 16.0 + 11.0 / 60.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))},
		{"time": 2.6, "fov": 40.0, "dof": "look", "setup": func() -> Dictionary:
			var a: StageActor = folk[1 if folk[STAND_IN].has("off") else STAND_IN].n
			fun.call("send", folk[STAND_IN], fun.call("xz", a))
			a.face(town.at(0, 39.0))
			a.clip(&"idle")
			a.express(&"oh", 0.2)
			var f := a.face_point()
			var b := Basis(Vector3.UP, a.global_rotation.y + PI)
			return {"from": f + b * Vector3(0.9, 0.0, 2.1), "to": f + b * Vector3(0.7, 0.0, 1.9), "look": f}},
		story.call("face_shot", host, 0.45, 2.1, 5.0, func() -> void:
			host.clip(&"idle")
			host.express(&"neutral", 0.0)
			story.call("after", 1.0, func() -> void: story.call("say", host, "huh", "Huh."))
			story.call("after", 2.6, func() -> void:
				host.express(&"happy", 0.6)
				story.call("say", host, "slate", "She's late."))),
		# No pay, no prize, and a great deal of sky.
		{"from": mid + Vector3(9.0, 3.4, 6.5), "to": mid + Vector3(12.0, 5.2, 8.5), "look": mid + Vector3(-6.0, 1.2, -4.0), "time": 4.4, "fov": 54.0, "with_you": true, "call": func() -> void:
			_wind(mid)},
	])
	judge.visible = false
	town.set("clock_at", 16.0 + 11.0 / 60.0)
	_judge.queue_free()
	_judge = null


func _hold_tween() -> Tween:
	return (story.get("_cues") as Node3D).create_tween()


func _wind(p: Vector3) -> void:
	story.call("_weed", p + Vector3(-4, 0, -7.5))
	for k in 10:
		story.call("after", 0.3 * k, func() -> void: story.call("puff", p + Vector3(randf_range(4, 9), randf_range(0.3, 2.0), randf_range(-9, 1)), 0.25, Color("f0c090"), 0.2, 1.8, Vector3(-7, 0, 1)))


## On the dot. The pay, the judge, and what she makes of it all.
func _first_prize(near: bool) -> void:
	var host := _host()
	var judge := _seat_judge(true)
	var cars: Array = story.get("cars")
	var folk: Array = story.get("_folk")
	var o: Vector3 = town.get("o")
	var you: Vector3 = story.call("on_ground", -2.6, -28.9)
	var him: Vector3 = story.call("on_ground", -0.2, -28.5)
	var lands: Vector3 = story.call("on_ground", -1.5, -29.9)
	var steps: Vector3 = story.call("on_ground", 3.6, -29.4)
	var bag := GameProps.make(&"bit_bag")
	(story.get("_cues") as Node3D).add_child(bag)
	bag.scale = Vector3.ONE * 1.6
	bag.visible = false
	var tag := GameProps.make(&"sun_tag")
	bag.add_child(tag)
	tag.position = Vector3(0.05, 0.16, -0.29)
	tag.rotation = Vector3(0.12, PI, 0.1)
	tag.scale = Vector3.ONE * 0.8
	var shots: Array = []
	if near:
		var mid := (player.global_position + host.global_position) * 0.5
		shots.append({"from": mid + Vector3(5.4, 2.4, 3.6), "to": mid + Vector3(5.0, 2.2, 3.2), "look": mid + Vector3(-5.0, 1.6, -6.0), "look_to": mid + Vector3(-1.0, 1.6, -7.0), "time": 3.4, "fov": 56.0, "with_you": true, "call": func() -> void:
			_run_from(66.0, 3.4, false)
			host.express(&"sad", 0.2)})
	shots.append_array([
		# Down the length of it, to the platform: the two of you as well.
		{"from": town.at(-13.0, -26.8, 3.2), "to": town.at(-10.5, -26.6, 2.9), "look": town.at(-20.0, -34.0, 2.2), "look_to": town.at(-3.0, -32.0, 1.6), "time": 3.6, "fov": 56.0, "with_you": true, "call": func() -> void:
			_run_from(128.0, 3.6, false)
			ranch.call("_place_player", story.call("on_ground", -15.6, -28.4), -PI * 0.5)
			story.call("your_clip", &"gallop")
			var a := player.global_position
			_hold_tween().tween_method(func(k: float) -> void:
				var p := a.lerp(you, k)
				player.global_position = story.call("on_ground", p.x - o.x, p.z - o.z), 0.0, 1.0, 2.0).finished.connect(func() -> void: story.call("your_clip", &"idle"))
			host.global_position = story.call("on_ground", -17.4, -27.6)
			host.face(him)
			host.clip(&"gallop")
			var b := host.global_position
			_hold_tween().tween_method(func(k: float) -> void:
				var p := b.lerp(him, k)
				host.global_position = story.call("on_ground", p.x - o.x, p.z - o.z), 0.0, 1.0, 2.3).finished.connect(func() -> void:
					host.clip(&"idle")
					host.face(o + Vector3(0, 0, -38)))},
		# The pay.
		{"from": lands + Vector3(3.3, 1.5, -1.6), "to": lands + Vector3(2.9, 1.3, -1.4), "look": lands + Vector3(-0.2, 0.6, 0.2), "time": 2.6, "fov": 36.0, "call": func() -> void:
			_run_from(172.0, 2.4, false)
			ranch.call("_place_player", you, story.call("yaw_to", you, lands))
			bag.visible = true
			bag.create_tween().tween_method(func(k: float) -> void:
				bag.global_position = (lands + Vector3(-5.0, 2.4, -6.0)).lerp(lands, k) + Vector3(0, 1.2 * sin(PI * k), 0)
				bag.rotation = Vector3((1.0 - k) * 5.0, -1.12, 0), 0.0, 1.0, 0.7)
			story.call("after", 0.7, func() -> void:
				story.call("snd", "thud", lands, 3.0, 14.0)
				story.call("snd", "jingle", lands, 5.0, 16.0))},
		# And her, off the last step of it, without a hair out of place.
		{"time": 4.0, "fov": 46.0, "from": town.at(8.2, -30.4, 2.7), "to": town.at(7.4, -30.0, 2.4), "look": town.at(-0.5, -35.0, 2.0), "look_to": steps + Vector3(0, 1.1, 0), "setup": func() -> Dictionary:
			# The caboose is just short of the platform's middle.
			_run_from(SPLIT * -1.0 - 6.0 + 150.0 - 6.0, 4.0, false, 9.0)
			judge.reparent(cars[0], false)
			judge.position = Vector3(-3.7, 1.16, 1.0)
			judge.rotation = Vector3(0, PI, 0)
			return {}, "call": func() -> void:
				host.face(steps)
				story.call("after", 0.85, func() -> void:
					judge.reparent(self, true)
					judge.set_yaw(-90.0)
					var a := judge.global_position
					judge.clip(&"walk")
					Cinematic.cue(judge).tween_method(func(k: float) -> void:
						judge.global_position = a.lerp(steps, 1.0 - pow(1.0 - k, 2.2)) + Vector3(0, 0.7 * sin(PI * minf(1.0, k * 2.4)), 0), 0.0, 1.0, 1.5).finished.connect(func() -> void:
							judge.clip(&"idle")
							judge.face(him)))},
		story.call("face_shot", judge, 0.3, 2.5, 2.8, func() -> void:
			judge.global_position = steps
			judge.face(him)
			judge.express(&"grin", 0.0)
			story.call("say", judge, "dot", "On the dot! I do like that.")),
		story.call("face_shot", host, -0.3, 1.9, 2.6, func() -> void:
			host.global_position = him
			host.face(steps)
			host.express(&"happy", 0.0)
			story.call("say", host, "welcome2", "Welcome to Appleloosa.")),
	])
	shots.append_array(_looks_round(judge, host))
	var top := Vector3(0, 6.95 + float(town.call("h", 0.0, -22.7)), -22.7)
	shots.append_array([
		# First.
		{"from": town.at(3.6, -9.5, 1.7), "to": town.at(2.6, -11.0, 1.8), "look": town.at(0, -20.0, 2.0), "look_to": town.at(0, -22.7, 6.6), "time": 5.4, "fov": 50.0, "call": func() -> void:
			dress()
			_sun.position = Vector3(0, 0.5, -21.6)
			var spots := [Vector2(-3.4, -14.8), Vector2(-1.5, -15.6), Vector2(1.2, -15.8), Vector2(3.6, -15.0)]
			for k in folk.size():
				(folk[k].n as StageActor).global_position = at(spots[k])
				(folk[k].n as StageActor).face(town.at(0, -23.0))
				folk[k]["held"] = true
				folk[k].erase("to")
				(folk[k].n as StageActor).clip(&"idle")
			host.global_position = at(Vector2(-0.6, -18.6))
			host.face(town.at(0, -23.0))
			judge.global_position = at(Vector2(1.7, -18.9))
			judge.face(host.global_position)
			_sun.create_tween().tween_property(_sun, "position", top, 3.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			story.call("snd", "creak", town.at(0, -22, 3), 0.0, 14.0)
			story.call("after", 2.9, func() -> void:
				SceneSound.play(ranch, &"acres_tune", 0.0)
				story.call("snd", "tada", town.at(0, -20, 3), -2.0, 14.0)
				for f: Dictionary in folk:
					(f.n as StageActor).clip(&"rear")
					(f.n as StageActor).express(&"laugh", 0.1))},
		{"from": town.at(0.6, -20.0, 5.6), "to": town.at(0.3, -20.4, 6.4), "look": town.at(0, -22.7, 7.1), "time": 2.6, "fov": 46.0},
		# He has wanted it for nine years.
		{"time": 6.0, "fov": 38.0, "fov_to": 24.0, "dof": "look", "setup": func() -> Dictionary:
			var f := host.face_point()
			var b := Basis(Vector3.UP, host.global_rotation.y + PI)
			return {"from": f + b * Vector3(0.35, 0.02, 2.0), "to": f + b * Vector3(0.2, 0.0, 1.8), "look": f}, "call": func() -> void:
				host.express(&"grin", 0.0)
				story.call("after", 0.9, func() -> void: story.call("say", host, "first", "First. Well. How about that."))
				story.call("after", 3.0, func() -> void: host.express(&"happy", 0.8))
				story.call("after", 4.2, func() -> void: host.express(&"sad", 1.2))},
	])
	await story.call("film", shots)
	var eco: Object = ranch.get("_economy")
	if eco != null:
		eco.call("grant", PAID)
	story.call("owe", "apple_first", 0)
	story.call("_hint", "+%d bits" % PAID)
	bag.queue_free()
	if _judge.get_parent() != self:
		_judge.reparent(self, true)
	dress()
	_clear_shelf()
	host.global_position = at(Vector2(-0.6, -18.6))
	host.express(&"happy", 0.2)
	ranch.call("_place_player", at(Vector2(-0.1, -13.0), 0.1), 0.0)
	judge.stop()
	judge.global_position = at(Vector2(4.6, -20.6))
	judge.face(town.at(0, -23.0))
	judge.clip(&"idle")
	Bark.pop(judge, "Keep smiling!", 2.6)


## One picture for each thing the town has done for her; and the shelf, tidied.
func _looks_round(judge: StageActor, host: StageActor) -> Array:
	var out := []
	var some := false
	if bool(fun.call("done", &"hats")):
		some = true
		out.append({"time": 3.2, "fov": 46.0, "from": at(Vector2(24.0, -4.6), 2.0), "to": at(Vector2(24.8, -5.2), 1.9), "look": at(Vector2(29.6, -9.0), 1.3), "call": func() -> void:
			judge.global_position = at(Vector2(27.2, -8.6))
			judge.face(at(Vector2(28.8, -7.4)))
			judge.clip(&"nod")
			story.call("say", judge, "quiet", "Such quiet citizens.")})
	if bool(fun.call("done", &"weeds")):
		some = true
		out.append({"time": 3.0, "fov": 46.0, "from": at(Vector2(-3.2, 16.4), 1.9), "to": at(Vector2(-3.6, 16.8), 1.8), "look": at(Vector2(-7.4, 19.6), 1.1), "call": func() -> void:
			judge.global_position = at(Vector2(-5.6, 20.6))
			judge.face(at(Vector2(-8.4, 19.6)))
			judge.clip(&"idle")
			story.call("say", judge, "bars", "I like a town with bars on it.")})
	if bool(fun.call("done", &"photo")):
		some = true
		var p := (town.get("o") as Vector3) + Vector3(-4.75, 2.55, -27.66)
		out.append({"time": 3.2, "fov": 42.0, "from": p + Vector3(1.6, 0.5, -2.9), "to": p + Vector3(1.2, 0.35, -2.4), "look": p + Vector3(0.1, -0.15, -0.2), "call": func() -> void:
			judge.global_position = story.call("on_ground", -5.7, -28.8)
			judge.face(p)
			judge.clip(&"idle")
			story.call("say", judge, "colors", "What lovely colors you all are.")})
	if not some:
		out.append({"time": 3.0, "fov": 44.0, "from": at(Vector2(-0.4, -22.6), 1.9), "to": at(Vector2(-0.8, -22.2), 1.8), "look": at(Vector2(-3.2, -18.8), 1.3), "call": func() -> void:
			judge.global_position = at(Vector2(-1.9, -20.6))
			judge.face(at(Vector2(-3.5, -18.4)))
			judge.clip(&"idle")
			story.call("say", judge, "six", "Only six of you? We'll see.")})
	# Lost property.
	out.append({"time": 4.4, "fov": 44.0, "from": town.at(6.4, -31.0, 2.6), "to": town.at(5.6, -30.8, 2.4), "look": town.at(3.2, -28.2, 2.0), "call": func() -> void:
		judge.global_position = story.call("on_ground", 3.6, -28.9)
		judge.set_yaw(180.0)
		judge.clip(&"idle")
		host.global_position = story.call("on_ground", 1.0, -29.3)
		host.face(judge.global_position)
		host.express(&"worried", 0.0)
		var k := 0
		for n: Node3D in story.get("lost"):
			if not is_instance_valid(n):
				continue
			var to := judge.global_position + Vector3(0.7, 0.9, 0.2)
			story.call("after", 0.5 + 0.22 * k, func() -> void:
				if is_instance_valid(n):
					story.call("snd", "pop", n.global_position, -6.0, 8.0, 0.9 + 0.04 * k)
					var tw := n.create_tween()
					tw.tween_property(n, "global_position", to, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
					tw.parallel().tween_property(n, "scale", Vector3.ONE * 0.05, 0.3)
					tw.tween_callback(n.hide))
			k += 1
		story.call("after", 2.7, func() -> void: story.call("say", judge, "tidy", "There. No lost property."))})
	return out


func _clear_shelf() -> void:
	for n: Variant in story.get("lost"):
		if is_instance_valid(n):
			(n as Node3D).visible = false


# --- at the bar ---------------------------------------------------------------------------------------------------

func _guests_in() -> void:
	if not _guests.is_empty():
		return
	var salt: Node3D = story.get("salt")
	for i in GUESTS.size():
		var a := StageActor.spawn(self, StringName(GUESTS[i][1]), salt.call("_floor", SEATS[i][0]), SEATS[i][1])
		PonyPaint.apply(a.body, PonyLook.from_stock(GUESTS[i][0]))
		a.express(&"neutral", 0.0)
		town.call("draw_to", a, 40.0)
		_guests.append(a)
	if flag("apple_names"):
		_at_the_window()


## The one who answered has the ticket window now.
func _at_the_window() -> void:
	var a := _guests[0]
	a.stop()
	a.global_position = story.call("on_ground", -0.6, -28.9)
	a.set_yaw(0.0)
	a.clip(&"idle")
	a.express(&"happy", 0.2)


## They are all right until the clock strikes.
func _guests_step(delta: float) -> void:
	if _guests.is_empty() or act == "film":
		return
	var salt: Node3D = story.get("salt")
	var me := player.global_position
	var near := me.distance_to(_guests[1].global_position)
	if near < 11.0 and not bool(story.get("_busy")):
		_duck_t -= delta
		if _duck_t <= 0.0:
			_duck_t = 38.0
			_duck = 4.2
			town.call("ring_bell", 0.0)
	if _duck > 0.0:
		_duck -= delta
		for i in _guests.size():
			if i == 0 and flag("apple_names"):
				continue
			_guests[i].clip(&"lie" if _duck > 0.6 else &"idle")
			_guests[i].express(&"worried" if _duck > 0.0 else &"neutral", 0.1)
		return
	_guest_t -= delta
	if _guest_t > 0.0 or bool(story.get("_busy")):
		return
	for i in _guests.size():
		if me.distance_to(_guests[i].global_position) < 3.0:
			_guest_t = 5.5
			if i == 0 and flag("apple_names"):
				Bark.pop(_guests[i], ["Next train? There isn't one.", "One way only. Away."][_guest_k % 2], 2.6)
			else:
				Bark.pop(_guests[i], GUEST_SAYS[(_guest_k + i) % GUEST_SAYS.size()], 2.4)
			_guest_k += 1
			return
	if near < 6.0 and salt.get("keep") != null and _guest_k == 0:
		_guest_k = 1
		_guest_t = 3.0
		Bark.pop(salt.get("keep"), "They don't say. I don't ask.", 2.6)


# --- the names -------------------------------------------------------------------------------------------------------

const WAY: Array[Vector2] = [Vector2(-9.4, -27.6), Vector2(-9.4, -21.6), Vector2(-2.0, -15.0), Vector2(-1.6, 1.0), Vector2(-1.4, 18.0), Vector2(0.0, 33.4)]
var _way_i := 0


func _walk_with_me() -> void:
	town.set("hour", 0.92)
	town.set("clock_at", 18.4)
	story.call("_host_at", -6.0, -28.6, 180.0)
	story.set("mode", "walk")
	act = "walk"
	_way_i = 0
	_host().express(&"sad", 0.0)
	story.set("_busy", true)
	var host := _host()
	var dust := flag("apple_dust")
	var you := player.global_position
	host.face(you)
	await story.call("film", [
		{"from": town.at(5.0, -19.5, 4.4), "to": town.at(2.0, -17.5, 3.4), "look": town.at(-1.0, 4.0, 1.6), "time": 4.2, "fov": 56.0, "call": func() -> void:
			if dust:
				_wind(town.at(0, -4))},
		story.call("face_shot", host, 0.4, 2.1, 3.4, func() -> void:
			host.express(&"neutral", 0.0)
			story.call("say", host, "walked" if dust else "shelf", "Four came in. On hoof." if dust else "She tidied my shelf.")),
		story.call("face_shot", host, -0.35, 1.9, 3.0, func() -> void:
			host.express(&"determined", 0.2)
			story.call("say", host, "kept", "I kept the cards. Walk with me." if dust else "Not all of it. Walk with me.")),
	])
	story.set("_busy", false)


var _waits := false


func _walk(delta: float) -> void:
	var host := _host()
	var p: Vector2 = fun.call("xz", host)
	var gap := host.global_position.distance_to(player.global_position)
	var d := WAY[mini(_way_i, WAY.size() - 1)] - p
	# (Slack between stopping and going on, or he does both at every step of yours.)
	_waits = gap > (8.0 if _waits else 11.0)
	if d.length() < 0.25:
		if _way_i < WAY.size() - 1:
			_way_i += 1
			if _way_i == 4 and flag("apple_dust"):
				Bark.pop(host, "They don't say where from.", 2.4)
			if _way_i == 4:
				_gather()
		else:
			host.clip(&"idle")
			host.rotation.y = lerp_angle(host.rotation.y, 0.0, 1.0 - exp(-6.0 * delta))
	elif not _waits or _way_i == WAY.size() - 1 or (story.call("here") as Vector2).y > p.y + 2.0:
		# He waits for whoever is behind him, and hurries after whoever is not.
		var q := p + d.limit_length((8.0 if gap > 9.0 else 5.4) * delta)
		host.global_position = story.call("on_ground", q.x, q.y)
		host.rotation.y = lerp_angle(host.rotation.y, atan2(-d.x, -d.y), 1.0 - exp(-9.0 * delta))
		host.clip(&"trot")
	else:
		host.clip(&"idle")
		StoryTurn.turn(host, player.global_position, delta)
	var me: Vector2 = story.call("here")
	if _way_i == WAY.size() - 1 and d.length() < 0.3 and me.distance_to(WAY[-1]) < 12.0 and me.y < 33.0 and player.is_on_floor():
		_read_out()


class StoryTurn:
	static func turn(n: Node3D, to: Vector3, delta: float) -> void:
		var d := to - n.global_position
		if Vector2(d.x, d.z).length() > 0.2:
			n.rotation.y = lerp_angle(n.rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-6.0 * delta))


const CROWD: Array[Vector2] = [Vector2(-3.8, 28.4), Vector2(3.9, 28.8), Vector2(-2.6, 26.6), Vector2(2.7, 26.8)]
const YOURS := Vector2(-0.9, 28.2)


## Everypony comes. (They have heard the bell.)
func _gather() -> void:
	town.call("ring_bell", 3.0)
	var folk: Array = story.get("_folk")
	for k in folk.size():
		fun.call("send", folk[k], CROWD[k], 4.0)


## The names on the cards: two nopony here knew, yours, and the last one.
func names() -> Array:
	var out: Array = STRANGERS.duplicate()
	var sent: Array = ranch.call("_delivered_named_ids") if ranch.has_method("_delivered_named_ids") else []
	var mine := []
	for id: Variant in sent:
		var p := "res://data/ponies/%s.tres" % id
		if String(id) != "braeburn" and ResourceLoader.exists(p):
			mine.append(String((load(p) as PonyData).display_name) + ".")
	out.append_array(mine.slice(-3))
	if sent.any(func(id: Variant) -> bool: return String(id) == "braeburn"):
		out.append("Braeburn.")
	return out + [LAST_NAME]


func _read_out() -> void:
	act = "film"
	story.set("_busy", true)
	var host := _host()
	var folk: Array = story.get("_folk")
	var dust := flag("apple_dust")
	host.global_position = at(WAY[-1])
	host.set_yaw(0.0)
	var up := host.global_position
	var t := 0.0
	while t < 6.0 and not bool(fun.call("arrived_all")):
		await HeldStill.frame(self)
		t += get_process_delta_time()
	for k in folk.size():
		(folk[k].n as StageActor).face(up)
		(folk[k].n as StageActor).clip(&"idle")
		(folk[k].n as StageActor).express(&"neutral", 0.3)
	ranch.call("_place_player", at(YOURS, 0.05), story.call("yaw_to", at(YOURS), up))
	var card := GameProps.make(&"sun_tag")
	(story.get("_cues") as Node3D).add_child(card)
	card.scale = Vector3.ONE * 0.66
	var show_card := func() -> void:
		var f := host.face_point()
		card.visible = true
		# Its back is to the lens, and its sun to him.
		card.global_position = f + Vector3(0.16, -0.56, -0.5)
		card.rotation = Vector3(0.1, 0.0, 0.05)
		card.create_tween().tween_property(card, "rotation:z", -0.05, 0.6).set_trans(Tween.TRANS_SINE)
	var bell := func(s: float) -> void: story.call("after", s, func() -> void: story.call("snd", "clock_bell", town.at(0, 38, 9.0), -9.0, 30.0, 0.8))
	var all := names()
	var strangers := STRANGERS.size()
	var shots: Array = [
		{"from": at(Vector2(-6.4, 22.0), 2.9), "to": at(Vector2(-5.4, 22.8), 2.6), "look": at(Vector2(0.2, 31.0), 1.4), "time": 4.4, "fov": 48.0, "with_you": true, "call": func() -> void:
			show_card.call()
			host.express(&"neutral", 0.0)
			story.call("after", 1.2, func() -> void: story.call("say", host, "backs", "There's names on the backs."))},
		story.call("face_shot", host, 0.3, 2.8, 3.0, func() -> void:
			show_card.call()
			story.call("after", 0.6, func() -> void: story.call("say", host, "name_0", all[0]))
			bell.call(1.6)),
		# Over the crowd: nopony looks at anypony.
		{"from": at(Vector2(5.8, 30.6), 1.6), "to": at(Vector2(5.4, 30.4), 1.6), "look": at(Vector2(-1.0, 27.4), 1.2), "time": 3.2, "fov": 44.0, "with_you": true, "call": func() -> void:
			story.call("after", 0.5, func() -> void: story.call("say", host, "name_1", all[1]))
			bell.call(1.6)
			for k in folk.size():
				story.call("after", 1.4 + 0.2 * k, func() -> void: (folk[k].n as StageActor).express(&"sad", 0.4))}]
	var mine := all.slice(strangers, all.size() - 1)
	for i in mine.size():
		shots.append(story.call("face_shot", host, 0.25 if i % 2 else -0.3, 2.7, 2.7, func() -> void:
			show_card.call()
			host.express(&"sad", 0.2)
			story.call("after", 0.5, func() -> void: story.call("say", host, "mine_%d" % i, mine[i]))
			bell.call(1.5)))
		if i == mine.size() - 1:
			# Yours. Nopony turns round.
			shots.append({"from": at(YOURS + Vector2(0.5, 2.6), 1.5), "to": at(YOURS + Vector2(0.35, 2.1), 1.5), "look": at(YOURS, 1.42), "time": 3.4, "fov": 48.0, "dof": "look", "with_you": true})
	shots.append(story.call("face_shot", host, 0.35, 2.6, 4.2, func() -> void:
		show_card.call()
		story.call("after", 0.8, func() -> void: story.call("say", host, "last", LAST_NAME))
		bell.call(1.8)))
	if dust:
		shots.append_array(_she_is_here(card))
	else:
		shots.append_array(_nopony_is(card))
	# The way in.
	var pass_ := GameProps.make(&"sight_ticket")
	(story.get("_cues") as Node3D).add_child(pass_)
	pass_.visible = false
	var giver: StageActor = _guests[0] if dust else host
	shots.append({"time": 4.0, "fov": 42.0, "dof": "look", "setup": func() -> Dictionary:
		card.visible = false
		giver.stop()
		giver.global_position = at(YOURS + Vector2(2.7, 0.1))
		giver.face(at(YOURS))
		giver.clip(&"idle")
		player.global_position = at(YOURS, 0.05)
		(player.get_node(^"Visuals") as Node3D).rotation = Vector3(0, story.call("yaw_to", at(YOURS), giver.global_position), 0)
		pass_.visible = true
		pass_.global_position = at(YOURS + Vector2(1.32, -0.05), 1.22)
		pass_.rotation = Vector3(-0.1, PI, 0.06)
		pass_.scale = Vector3.ONE * 0.9
		return {"from": at(YOURS + Vector2(1.6, -3.6), 1.7), "to": at(YOURS + Vector2(1.45, -3.0), 1.6), "look": at(YOURS + Vector2(1.35, 0.05), 1.3)}, "with_you": true, "call": func() -> void:
			story.call("after", 0.6, func() -> void: story.call("say", giver, "pass", "The back door's on the track." if dust else "She left me this. One way."))})
	if dust:
		shots.append({"from": town.at(3.0, -12.0, 2.2), "to": town.at(1.6, -14.4, 3.2), "look": town.at(0, -22.7, 6.4), "time": 4.4, "fov": 46.0, "call": func() -> void:
			story.call("set_flag", "apple_names")
			dress()
			for k in 3:
				story.call("after", 0.4 + 0.5 * k, func() -> void: story.call("snd", "knock", town.at(0, -22, 6.5), 4.0, 16.0))})
	await story.call("film", shots)
	story.call("set_flag", "apple_names")
	story.call("set_flag", "heist_rail")
	story.call("_new_cues")
	if not dust:
		_she_leaves()
	else:
		_guests_home()
	dress()
	fun.call("let_go")
	ranch.call("_place_player", at(YOURS, 0.05), PI)
	host.global_position = at(Vector2(1.9, 30.6))
	host.face(at(YOURS))
	host.clip(&"idle")
	host.express(&"happy", 0.4)
	story.set("mode", "")
	act = ""
	story.set("_busy", false)
	if bool(story.call("_he_asks")):
		host.add_to_group(&"can_win")
		story.call("after", 1.0, func() -> void: story.call("_bark", "Got room for one more?"))


## In the dusty town: the door, the four of them at the edge of the light, and one word.
func _she_is_here(card: Node3D) -> Array:
	var host := _host()
	var edge := [Vector2(1.1, 21.6), Vector2(-0.6, 20.6), Vector2(2.6, 20.4), Vector2(-2.4, 21.2)]
	var she := _guests[0]
	return [
		{"from": at(Vector2(3.6, 25.8), 1.7), "to": at(Vector2(3.0, 25.2), 1.6), "look": at(Vector2(0.4, 20.8), 1.2), "time": 4.4, "fov": 42.0, "call": func() -> void:
			card.visible = false
			for i in _guests.size():
				var g := _guests[i]
				g.stop()
				g.global_position = at(edge[i] + Vector2(-1.0, -3.4))
				g.face(at(edge[i] + Vector2(0.2, 6)))
				g.clip(&"walk")
				g.express(&"worried", 0.0)
				g.glide([at(edge[i])], 2.0)
				story.call("after", 2.0, func() -> void: g.clip(&"idle"))
			story.call("after", 3.0, func() -> void: she.express(&"oh", 0.2))},
		story.call("face_shot", she, 0.3, 1.9, 3.0, func() -> void:
			she.global_position = at(edge[0])
			she.clip(&"idle", 0.0)
			story.call("after", 0.9, func() -> void: story.call("say", she, "here", "...Here."))),
		story.call("face_shot", host, -0.3, 1.8, 3.4, func() -> void:
			host.express(&"oh", 0.0)
			story.call("after", 1.2, func() -> void: host.express(&"happy", 0.7))),
		{"from": at(Vector2(4.2, 23.0), 4.2), "to": at(Vector2(3.4, 23.6), 3.8), "look": at(Vector2(0.5, 29.6), 1.1), "time": 4.6, "fov": 48.0, "with_you": true, "call": func() -> void:
			var folk: Array = story.get("_folk")
			she.face(at(Vector2(0.7, 31.0)))
			she.clip(&"trot")
			she.express(&"happy", 0.5)
			she.glide([at(Vector2(0.9, 26.0)), at(Vector2(0.7, 31.2))], 3.0)
			story.call("after", 3.0, func() -> void: she.clip(&"idle"))
			for f: Dictionary in folk:
				(f.n as StageActor).face(at(Vector2(0.9, 24.0)))
				(f.n as StageActor).express(&"happy", 0.8)},
	]


## In the shining one: the street, and a sun at the end of it.
func _nopony_is(card: Node3D) -> Array:
	var host := _host()
	var folk: Array = story.get("_folk")
	return [
		{"from": at(Vector2(0.5, 35.4), 3.0), "to": at(Vector2(0.3, 34.8), 3.2), "look": at(Vector2(0.0, 0.0), 3.0), "time": 5.0, "fov": 40.0, "fov_to": 26.0, "with_you": true, "call": func() -> void:
			story.call("after", 2.6, func() -> void: SceneSound.play(ranch, &"acres_tune", -14.0))},
		story.call("face_shot", host, -0.35, 1.9, 4.0, func() -> void:
			host.express(&"sad", 0.0)
			story.call("after", 2.0, func() -> void:
				card.create_tween().tween_property(card, "scale", Vector3.ONE * 0.02, 0.4))),
		{"from": at(Vector2(-5.8, 24.0), 2.1), "to": at(Vector2(-5.4, 24.6), 2.0), "look": at(Vector2(1.2, 27.0), 1.2), "time": 3.6, "fov": 48.0, "with_you": true, "call": func() -> void:
			var a: StageActor = folk[_goes()].n
			# Packed already, by the look of it.
			var bag := GameProps.make(&"ap_case")
			GameProps.tint(bag, Color("8a5a44"))
			a.body.add_child(bag)
			bag.scale = Vector3.ONE * 1.15
			bag.position = Vector3(0, 1.18, 0.34)
			a.face(at(Vector2(4.6, 18.0)))
			a.clip(&"walk")
			a.glide([at(Vector2(4.4, 22.0))], 3.6)},
	]


## Who has had enough of it: her who does not look at the train; or, if she has his job, the one with the pies.
func _goes() -> int:
	return STAND_IN if not (story.get("_folk")[STAND_IN] as Dictionary).has("off") else 1


func _she_leaves() -> void:
	var who := _goes()
	var f: Dictionary = story.get("_folk")[who]
	(story.call("_story") as Object).call("set_var", "apple_left", who)
	f["off"] = true
	(f.n as StageActor).stop()
	(f.n as StageActor).visible = false


func _guests_home() -> void:
	for i in _guests.size():
		_guests[i].stop()
		_guests[i].global_position = (story.get("salt") as Node3D).call("_floor", SEATS[i][0])
		_guests[i].set_yaw(SEATS[i][1])
		_guests[i].clip(&"idle")
		_guests[i].express(&"neutral", 0.0)
	_at_the_window()


# --- every frame -------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if town == null or not bool(town.get("inside")) or _lever == null:
		return
	if Cinematic.is_playing():
		return
	match act:
		"lever", "pull":
			_tick(delta)
			if act == "lever":
				_host_goes(delta)
		"walk":
			if not bool(story.get("_busy")):
				_walk(delta)
	if flag("apple_dust"):
		_guests_step(delta)
