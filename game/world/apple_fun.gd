extends Node3D
## BEST KEPT STATION (docs/AREA_DEPTH.md, 3): what a town does to be judged at ten past four.
##
## Three things on the judge's card, and Braeburn walks you from one to the next. Hats, thrown on to cacti:
## the town is short of citizens. Tumbleweeds, run in for drifting. And a picture of everypony, all of them
## with their eyes open at once. None of it has to be done: walk on, and so does he.
##
## Small things turn up on the way that nopony makes anything of: a hat much too small, with a tag on it;
## a bow in every other weed; a whistle, a long way off, and everypony's face for one second.
##
## Also here: where the townsponies are off to, the number on the sign, and what is behind the bank's door.
## Flags: apple_hats, apple_weeds, apple_photo; var apple_photo_jpg (the picture you took).

const HeldStill := preload("res://world/held_still.gd")
const GameProps := preload("res://world/game_props.gd")
const Bark := preload("res://ui/bark.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const Finder := preload("res://world/apple_finder.gd")

const JOBS: Array[StringName] = [&"hats", &"weeds", &"photo"]
const PAY := 60

## The citizens: where, how big.
const MARK := Vector2(21.4, -9.6)
const CACTI := [[Vector2(26.4, -13.2), 1.0], [Vector2(28.8, -7.4), 1.15], [Vector2(33.4, -11.4), 1.2], [Vector2(36.6, -6.0), 1.1], [Vector2(24.6, -8.6), 0.44]]
const HAT_HUES: Array[Color] = [Color("8f5a3a"), Color("b5473c"), Color("6f7fb0"), Color("f0d9a0"), Color("ff8fb8")]
const NAMES := ["That's Carl.", "That's Carla.", "That's also Carl.", "Doc! You made it!", ""]
const HOWDY := ["He's thinking about it.", "Strong. Silent. Mostly silent.", "He's heard that one.", "Don't hug him.", "Too young to vote."]
const NEAR_THROW := 3.0
const FAR_THROW := 20.0
const LANDS := 1.05

## The jail: its middle, and its open side.
const JAIL := Vector2(-8.4, 19.6)
const MOUTH := Vector2(-6.9, 19.6)
const WEEDS := 5
const CELL_SPOTS := [Vector2(-9.0, 18.9), Vector2(-9.0, 20.2), Vector2(-8.1, 19.2), Vector2(-8.0, 20.3), Vector2(-8.6, 19.6)]
const BOWS_IN: Array[int] = [0, 2, 3]

const CAMERA := Vector2(0.0, 24.6)
const LINE_Z := 32.0
const BANK_DOOR := Vector2(-6.0, -10.5)

var story: Node3D
var town: Node3D
var ranch: Node3D
var player: CharacterBody3D
## "", hats, weeds, photo, bank
var act := ""
var cacti: Array[Node3D] = []
var weeds: Array[Dictionary] = []
var _hats: Array[Node3D] = []
var _bows: Array[Node3D] = []
var _card: Node3D
var _pop: Node3D
var _print: MeshInstance3D
var _cam: Camera3D
var _was_cam: Camera3D
var _howdy := 0
var _asked := 0
var _deposit := false
var _poured: Array[Node3D] = []


func setup(story_: Node3D) -> void:
	name = "AppleFun"
	story = story_
	town = story.get("town")
	ranch = story.get("ranch")
	player = story.get("player")


func flag(id: String) -> bool:
	return bool(story.call("flag", id))


func done(job: StringName) -> bool:
	return flag("apple_%s" % job)


func jobs_done() -> int:
	return JOBS.filter(func(j: StringName) -> bool: return done(j)).size()


## It is always nearly noon, and nearer with each thing done.
func clock() -> float:
	return 11.60 + 0.10 * jobs_done()


func at(p: Vector2, up := 0.0) -> Vector3:
	return town.call("at", p.x, p.y, up)


func xz(n: Node3D) -> Vector2:
	var o: Vector3 = town.get("o")
	return Vector2(n.global_position.x - o.x, n.global_position.z - o.z)


# --- laid out with the town ----------------------------------------------------------------------

func pieces() -> Array[Callable]:
	return [_stand_cacti, _stand_signs, _stand_jail, _stand_camera]


func _stand(id: StringName, p: Vector2, yaw := 0.0, s := 1.0, up := 0.0) -> Node3D:
	return town.call("put", id, p.x, p.y, yaw, s, false, up)


func _stand_cacti() -> void:
	for r: Array in CACTI:
		var n := _stand(&"cactus", r[0], (r[0] as Vector2).x, r[1])
		town.call("_post", r[0], 0.4 * float(r[1]), 2.4 * float(r[1]))
		cacti.append(n)
	if done(&"hats"):
		_hats_on()


## How high its head is.
func _head(n: Node3D) -> Vector3:
	var top := 0.0
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var b := mi.transform * mi.get_aabb()
		top = maxf(top, b.end.y)
	return n.global_position + Vector3(0, top * n.scale.y, 0)


func _hat(i: int) -> Node3D:
	var h := GameProps.make(&"ap_hat")
	GameProps.tint(h, HAT_HUES[i % HAT_HUES.size()])
	h.scale = Vector3.ONE * (0.62 if i == CACTI.size() - 1 else 1.35)
	return h


func _hats_off() -> void:
	for h in _hats:
		if is_instance_valid(h):
			h.queue_free()
	_hats.clear()


func _hats_on() -> void:
	for i in cacti.size():
		var h := _hat(i)
		(town.get("_root") as Node3D).add_child(h)
		h.global_position = _head(cacti[i]) - Vector3(0, 0.12 * cacti[i].scale.y, 0)
		h.rotation = Vector3(0.05, i * 1.9, 0.09 * (1 if i % 2 else -1))
		_hats.append(h)
	_tag_on(_hats[-1])


## In the brim of the smallest: a sunny card on a cord.
func _tag_on(h: Node3D) -> void:
	var t := GameProps.make(&"sun_tag")
	h.add_child(t)
	t.scale = Vector3.ONE * 0.95
	t.position = Vector3(-0.10, -0.26, -0.52)
	t.rotation = Vector3(0.1, PI, 0.12)


## The card, the number, the row of seconds, and a nail for the picture.
func _stand_signs() -> void:
	var yaw := atan2(0.42, -0.9)
	_card = _stand(&"ap_card", Vector2(3.4, -18.6), yaw)
	town.call("solid", _card, LayersScript.PROPS)
	_pop = _stand(&"ap_pop", Vector2(-3.5, -18.4), yaw)
	town.call("solid", _pop, LayersScript.PROPS)
	var root: Node3D = town.get("_root")
	var row := GameProps.make(&"ap_seconds")
	root.add_child(row)
	row.position = Vector3(-0.45, 4.22, -27.72)
	row.rotation.y = PI
	var f := GameProps.make(&"ap_photo")
	root.add_child(f)
	f.name = "Photo"
	f.position = Vector3(-4.75, 2.55, -27.66)
	f.rotation.y = PI
	f.scale = Vector3.ONE * 0.66
	_print = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.68, 1.05)
	_print.mesh = q
	_print.position.z = 0.012
	_print.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.add_child(_print)
	_print.visible = false
	var kept: Variant = _story_var("apple_photo_jpg", "")
	if kept is String and kept != "":
		var img := Image.new()
		if img.load_jpg_from_buffer(Marshalls.base64_to_raw(kept)) == OK:
			_hang(img)
	refresh()


func _story_var(id: String, d: Variant) -> Variant:
	var s: Object = story.call("_story")
	return s.call("get_var", id, d) if s != null else d


func _hang(img: Image) -> void:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.albedo_color = Color(0.94, 0.90, 0.84)
	_print.material_override = m
	_print.visible = true


## Who lives here. (Cacti count.)
func population() -> int:
	var n := 6
	if flag("apple_brae"):
		n -= 1
	if done(&"hats"):
		n += CACTI.size()
	if flag("apple_dust"):
		n += 4
	if flag("apple_shine") and flag("apple_names"):
		n -= 1
	return n


static func digits(n: int) -> Array:
	return ["D%d" % (n % 10)] + (["T1"] if n >= 10 else [])


func refresh() -> void:
	if _pop == null:
		return
	var show := digits(population())
	for id: String in ["T1", "D0", "D1", "D2", "D3", "D4", "D5", "D6", "D7", "D8", "D9"]:
		(_pop.find_child(id, true, false) as Node3D).visible = id in show
	for i in JOBS.size():
		(_card.find_child("Done_%d" % i, true, false) as Node3D).visible = done(JOBS[i])


func _stand_jail() -> void:
	var c := _stand(&"ap_cell", JAIL, PI * 0.5)
	town.call("solid", c, LayersScript.PROPS)
	# Its roof too: only the bars were solid, and from beside it the lens stood inside the boards.
	var roof := StaticBody3D.new()
	roof.collision_layer = LayersScript.PROPS
	roof.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.8, 0.4, 2.0)
	cs.shape = box
	roof.add_child(cs)
	c.add_child(roof)
	roof.position = Vector3(0, 2.25, 0)
	var root: Node3D = town.get("_root")
	for i in 2:
		var w := GameProps.make(&"ap_wanted")
		root.add_child(w)
		w.position = Vector3(-8.48, 2.1, 10.9 + i * 0.95)
		w.rotation = Vector3(0, PI * 0.5, 0.05 * (1 if i else -1))
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in WEEDS:
		var n := GameProps.make(&"ap_tumble")
		root.add_child(n)
		town.call("draw_to", n, 62.0)
		var big := 1.25 if i == WEEDS - 1 else 0.95
		n.scale = Vector3.ONE * big
		var w := {"n": n, "p": Vector2(rng.randf_range(-4, 4), 3.0 + i * 5.2), "v": Vector2(0, 1.5), "hop": 0.0, "cool": 0.0, "in": false, "r": 0.55 * big, "seed": i * 2.1}
		if done(&"weeds"):
			w["in"] = true
			w["p"] = CELL_SPOTS[i]
		weeds.append(w)
		_lay_weed(w, 0.0)
	if done(&"weeds"):
		for k in BOWS_IN.size():
			_bow(k)


func _bow(k: int) -> Node3D:
	var b := GameProps.make([&"collar_bow", &"ribbon_bow", &"collar_bow"][k])
	(town.get("_root") as Node3D).add_child(b)
	GameProps.tint(b, [Color("ff8fb8"), Color("8fd0ff"), Color("ffd35c")][k])
	b.scale = Vector3.ONE * (1.25 if k != 1 else 0.9)
	b.position = Vector3(MOUTH.x + 0.30, 0.22, MOUTH.y - 0.9 + 0.9 * k)
	b.rotation = Vector3(-0.5, PI * 0.5 + 0.4 * (k - 1), 0)
	_bows.append(b)
	return b


func _stand_camera() -> void:
	var c := _stand(&"ap_camera", CAMERA)
	town.call("solid", c, LayersScript.PROPS)


# --- where they are off to ------------------------------------------------------------------------

## Per townspony: her round, and how long she stands at each end of it.
const ROUNDS := {
	0: [[Vector2(4.4, 0.6), Vector2(3.2, -5.0), Vector2(-4.2, -8.2), Vector2(3.2, -5.0)], 2.6, 1.9],
	1: [[Vector2(4.8, 10.6), Vector2(-4.4, 3.6)], 4.5, 1.7],
	3: [[Vector2(7.4, 26.0), Vector2(3.4, 33.6)], 9.0, 1.4]}
var _load: Array[Node3D] = []


## Something on her back: a crate that never gets where it is going, a pie that does.
func pack(k: int, body: Node3D) -> void:
	if k > 1:
		return
	var n := GameProps.make(&"crate" if k == 0 else &"pie")
	if k == 1:
		GameProps.tint(n, Color("e0a052"))
	body.add_child(n)
	n.scale = Vector3.ONE * (0.52 if k == 0 else 1.0)
	n.position = Vector3(0, 1.52 if k == 0 else 1.18, 0.34)
	_load.append(n)


## Sent somewhere for a scene: she goes on her own feet, and stays until let go.
func send(f: Dictionary, to: Vector2, speed := 4.4) -> void:
	f["to"] = to
	f["fast"] = speed
	f["held"] = true


func let_go() -> void:
	for f: Dictionary in story.get("_folk"):
		f.erase("held")
		f.erase("to")


func arrived_all() -> bool:
	return (story.get("_folk") as Array).all(func(f: Dictionary) -> bool: return not f.has("to"))


func _folk_step(delta: float) -> void:
	var folk: Array = story.get("_folk")
	var me: Vector2 = story.call("here")
	for k in folk.size():
		var f: Dictionary = folk[k]
		var n: StageActor = f.n
		if not n.visible:
			continue
		var goal: Variant = f.get("to")
		var speed := float(f.get("fast", 2.0))
		if goal == null:
			if f.has("held") or f.has("off") or not ROUNDS.has(k):
				continue
			var r: Array = ROUNDS[k]
			f["rest"] = float(f.get("rest", 1.0 + k)) - delta
			if float(f.rest) > 0.0:
				continue
			goal = (r[0] as Array)[int(f.get("leg", 0))]
			speed = r[2]
		var p := xz(n)
		var d: Vector2 = (goal as Vector2) - p
		if d.length() < 0.12:
			if f.has("to"):
				f.erase("to")
				n.clip(&"idle")
			else:
				var r: Array = ROUNDS[k]
				f["leg"] = (int(f.get("leg", 0)) + 1) % (r[0] as Array).size()
				# The corner of a street is no place to stop.
				f["rest"] = float(r[1]) if not (k == 0 and int(f.leg) in [2, 0]) else 0.0
				if float(f.rest) > 0.0:
					n.clip(&"idle")
				if k == 1:
					_load[1].visible = int(f.leg) == 1
			continue
		# After you.
		var to_me := me - p
		if not f.has("to") and to_me.length() < 1.5 and to_me.dot(d) > 0.0:
			n.clip(&"idle")
			continue
		var q := p + d.limit_length(speed * delta)
		n.global_position = at(q)
		n.rotation.y = lerp_angle(n.rotation.y, atan2(-d.x, -d.y), 1.0 - exp(-8.0 * delta))
		n.clip(&"gallop" if speed > 5.0 else &"trot" if speed > 2.4 else &"walk")


# --- E -----------------------------------------------------------------------------------------------

func offer() -> String:
	if act != "" or bool(story.get("_busy")) or not String(story.get("mode")) in ["", "wait", "lead"] or Cinematic.is_playing():
		return ""
	var p: Vector2 = story.call("here")
	if player.global_position.y - at(p).y > 1.3:
		return ""
	if p.distance_to(MARK) < 2.4 and not flag("apple_dust"):
		return "pitch hats"
	if p.distance_to(MOUTH + Vector2(0.9, 0)) < 3.3 and not flag("apple_dust"):
		return "visit the jail" if done(&"weeds") else "round them up"
	if p.distance_to(CAMERA) < 2.3 and not done(&"photo"):
		return "take the picture"
	if p.distance_to(BANK_DOOR) < 1.9 and not _deposit:
		return "make a deposit"
	var folk: Array = story.get("_folk")
	if not folk.is_empty() and (folk[0].n as Node3D).visible and p.distance_to(xz(folk[0].n)) < 2.0 and not flag("apple_dust"):
		return "ask about the crate"
	if done(&"hats"):
		for i in cacti.size():
			if p.distance_to(xz(cacti[i])) < 2.0:
				return "say howdy"
	return ""


const CRATE := ["Store to bank. Bank to store.", "Been doing this nine years.", "What's in it? ...Huh."]
const INMATES := ["They say they're innocent.", "Out by spring.", "That one's the ringleader."]


func use() -> bool:
	match offer():
		"pitch hats":
			_pitch()
		"round them up":
			_round_up()
		"take the picture":
			_picture()
		"make a deposit":
			_bank()
		"say howdy":
			_say_howdy()
		"ask about the crate":
			var f: Dictionary = story.get("_folk")[0]
			Bark.pop(f.n, CRATE[_asked % CRATE.size()], 2.6)
			f["rest"] = 2.6
			(f.n as StageActor).clip(&"idle")
			if _asked % CRATE.size() == 2:
				(f.n as StageActor).express(&"oh", 0.1)
				story.call("after", 2.4, func() -> void: (f.n as StageActor).express(&"neutral", 0.3))
			_asked += 1
		"visit the jail":
			for w in weeds:
				w["hop"] = 1.0
				w["shy"] = 0.6
			story.call("snd", "flutter", at(JAIL, 1.0), 2.0, 12.0)
			Bark.pop(weeds[-1].n, INMATES[_asked % INMATES.size()], 2.4)
			_asked += 1
		_:
			return false
	return true


func _say_howdy() -> void:
	var p: Vector2 = story.call("here")
	for i in cacti.size():
		if p.distance_to(xz(cacti[i])) < 2.0:
			Bark.pop(cacti[i], "...", 1.6)
			var h: StageActor = story.get("host")
			story.call("after", 1.3, func() -> void:
				if h != null and h.visible and h.global_position.distance_to(player.global_position) < 16.0:
					Bark.pop(h, HOWDY[i], 2.4))
			return


func _begin(what: String) -> void:
	act = what
	story.set("_busy", true)


func _end() -> void:
	act = ""
	if _cam != null:
		if is_instance_valid(_was_cam):
			_was_cam.current = true
		_cam.queue_free()
		_cam = null
	player.set_physics_process(true)
	player.visible = true
	story.call("your_clip", &"idle")
	story.set("_busy", false)


func _lens(from: Vector3, look: Vector3, fov: float) -> void:
	_was_cam = get_viewport().get_camera_3d()
	_cam = Camera3D.new()
	add_child(_cam)
	_cam.fov = fov
	_cam.far = 900.0
	_cam.global_position = from
	_cam.look_at(look)
	_cam.current = true


func _here() -> bool:
	return is_inside_tree() and bool(town.get("inside"))


## One more on the card: the stamp comes down on it, wherever you are standing.
func _finish(job: StringName, shots: Array) -> void:
	var first := not done(job)
	var i := JOBS.find(job)
	if first:
		var mark := _card.find_child("Done_%d" % i, true, false) as Node3D
		var c := _card.global_position
		var b := _card.global_basis
		shots.append({"from": c + b * Vector3(0.35, 1.75, 3.3), "to": c + b * Vector3(0.2, 1.65, 2.9), "look": c + Vector3(0, 1.5, 0), "time": 2.3, "fov": 46.0, "call": func() -> void:
			story.call("after", 0.55, func() -> void:
				mark.visible = true
				mark.create_tween().tween_property(mark, "scale", Vector3.ONE, 0.16).from(Vector3(1.0, 1.0, 9.0)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				story.call("snd", "thud", mark.global_position + b * Vector3(0, 1.3, 0), 4.0, 14.0, 1.4))})
		story.call("set_flag", "apple_%s" % job)
		story.call("owe", "apple_%s" % job, PAY)
	if not shots.is_empty():
		await story.call("film", shots)
	if first:
		var eco: Object = ranch.get("_economy")
		if eco != null:
			eco.call("grant", PAY)
		story.call("owe", "apple_%s" % job, 0)
		story.call("_hint", "+%d bits" % PAY)
		if not flag("apple_duel"):
			town.create_tween().tween_property(town, "clock_at", clock(), 1.5)
	refresh()


# --- hats ------------------------------------------------------------------------------------------------

## For the bot: which way, how far, and what the wind will do to it.
var aim := 0.0
var power := 0.0
var wind := 0.0
var bare: Array[int] = []


static func reach(p: float) -> float:
	return lerpf(NEAR_THROW, FAR_THROW, p)


func _aim_at(a: float, p: float) -> Vector2:
	return MARK + Vector2(cos(a), sin(a)) * reach(p)


## The wind leans on a long throw more than on a short one.
static func blown(gust: float, p: float) -> float:
	return gust * (0.25 + 0.75 * p)


## MISSED AND MISSED: the wind drops and the cacti stand still for it. (It blows a hat up to two meters off a cactus one wide:
## somebody who never thinks of the wind could throw all day and never dress the last three.) How much wind is left, and how wide a cactus is, after so many misses in a row.
static func luck(misses: int) -> Vector2:
	var k := clampf((misses - 1) / 5.0, 0.0, 1.0)
	return Vector2(1.0 - 0.85 * k, 1.0 + 0.45 * k)


var _missed := 0


## What blows now: the one wind there is, for the hat and for the dust that shows it. (The hat's dropped and the dust's did not:
## whoever aimed by the dust missed more with every miss; a reviewer's find, 2026-12-31.)
func blows() -> float:
	return wind * luck(_missed).x


## Where a hat thrown so comes down.
func _comes_down(a: float, p: float) -> Vector2:
	return _aim_at(a, p) + Vector2(0, blown(blows(), p))


## Which way it blows, and how hard.
func _dust() -> void:
	var w := blows()
	var s := signf(w)
	story.call("puff", at(Vector2(randf_range(23, 36), -9.5 - s * randf_range(5, 9)), randf_range(0.2, 1.6)), 0.13, Color("f0c090"), 0.1, 1.5, Vector3(0, 0, s * (5.0 + 3.0 * absf(w))))


func _pitch() -> void:
	_begin("hats")
	_missed = 0
	_hats_off()
	ranch.call("_place_player", at(MARK, 0.1), -PI * 0.5)
	player.set_physics_process(false)
	var host: StageActor = story.get("host")
	if host != null and host.visible and xz(host).distance_to(MARK) < 14.0:
		host.global_position = at(MARK + Vector2(0.5, -2.7))
		host.face(at(Vector2(30, -9)))
		host.clip(&"idle")
	_lens(at(MARK + Vector2(-4.5, 1.7), 3.3), at(Vector2(30.0, -9.6), 0.6), 50.0)
	story.call("_hint", "%s %s: aim   hold %s: throw   %s: walk away" % [story.call("key", &"move_left"), story.call("key", &"move_right"), story.call("key", &"interact"), story.call("key", &"move_back")])
	var ring := _ring()
	add_child(ring)
	bare = [0, 1, 2, 3, 4]
	aim = 0.0
	wind = 0.0
	var next: Node3D = null
	var charging := false
	var way := 1.0
	var let := not Input.is_action_pressed(&"interact")
	var quit := false
	var gust_t := 0.0
	var said := false
	while not bare.is_empty() and not quit:
		if next == null:
			# The last one in the box is the little one, whoever is left to wear it.
			next = _hat(CACTI.size() - 1 if bare.size() == 1 else CACTI.size() - bare.size())
			add_child(next)
			next.global_position = _held()
			if bare.size() == 1 and host != null and host.visible:
				Bark.pop(host, "Huh. That's a small one.", 2.4)
			if bare.size() <= 3:
				wind = randf_range(1.3, 2.3) * (-1.0 if wind > 0.0 else 1.0)
				if not said and host != null and host.visible:
					said = true
					Bark.pop(host, "Wind's up. Mind the dust.", 2.4)
		if await HeldStill.frame(self):
			# (What she was drawing back she holds again: let go of in the menu, it flew.)
			let = false
			charging = false
		if not _here():
			quit = true
			break
		var d := get_process_delta_time()
		aim = clampf(aim + Input.get_axis(&"move_left", &"move_right") * 0.75 * d, -0.74, 0.74)
		if HeldStill.walked_away():
			quit = true
		var on := Input.is_action_pressed(&"interact")
		let = let or not on
		if let and on and not charging:
			charging = true
			power = 0.0
			way = 1.0
		if charging and on:
			power += way * d * 0.62
			if power >= 1.0 or power <= 0.0:
				way = -way
				power = clampf(power, 0.0, 1.0)
		next.global_position = _held() - Vector3(0.25 * power if charging else 0.0, 0, 0)
		next.rotation.y += d * 0.6
		_put_ring(ring, _aim_at(aim, power if charging else 0.0), charging)
		(player.get_node(^"Visuals") as Node3D).rotation.y = -PI * 0.5 - aim
		# Which way it blows, in dust.
		gust_t -= d
		if wind != 0.0 and gust_t <= 0.0:
			gust_t = 0.16
			_dust()
		if charging and not on:
			charging = false
			ring.visible = false
			var to := _comes_down(aim, power)
			var were := bare.size()
			await _toss(next, to)
			next = null
			_missed = _missed + 1 if bare.size() == were else 0
			ring.visible = true
	ring.queue_free()
	if next != null:
		next.queue_free()
	if quit:
		_hats_off()
		if done(&"hats"):
			_hats_on()
		_end()
		return
	_tag_on(_hats[-1])
	var small := cacti[4].global_position
	var c := at(Vector2(31, -9.5))
	await _finish(&"hats", [
		{"from": c + Vector3(-9.5, 2.6, 7.5), "to": c + Vector3(-5.5, 2.3, 8.0), "look": c + Vector3(-1, 1.6, 0), "time": 3.4, "fov": 52.0, "call": func() -> void:
			if host != null and host.visible:
				host.express(&"grin", 0.1)
				story.call("after", 0.6, func() -> void: story.call("say", host, "citizens", "Look at them. Citizens!"))},
		{"from": small + Vector3(-1.7, 1.15, 1.3), "to": small + Vector3(-1.4, 1.1, 1.05), "look": small + Vector3(0, 0.95, 0), "time": 2.8, "fov": 40.0, "dof": "look"},
	])
	_end()


func _held() -> Vector3:
	return at(MARK, 2.25) + Vector3(cos(aim) * 0.75, 0, sin(aim) * 0.75)


func _toss(h: Node3D, to: Vector2) -> void:
	var a := h.global_position
	var hit := -1
	var over := false
	for i in bare:
		if to.distance_to(xz(cacti[i])) < LANDS * (0.85 if i == 4 else 1.0) * luck(_missed).y:
			hit = i
	if hit == 4 and bare.size() > 1:
		# A grown one's hat goes right down over it.
		over = true
		hit = -1
	var b := at(to, 0.1) if hit < 0 else _head(cacti[hit]) - Vector3(0, 0.12 * cacti[hit].scale.y, 0)
	story.call("your_clip", &"rear")
	story.call("snd", "pie_fly", a, 0.0, 20.0, 1.3)
	var t := 0.55 + 0.45 * a.distance_to(b) / FAR_THROW
	var tw := h.create_tween()
	tw.tween_method(func(k: float) -> void:
		h.global_position = a.lerp(b, k) + Vector3(0, (1.6 + 1.6 * t) * sin(PI * k), 0)
		h.rotation = Vector3(0.25 * sin(k * 9.0) * (1.0 - k), k * 16.0, 0.2 * sin(k * 7.0) * (1.0 - k)), 0.0, 1.0, t)
	await tw.finished
	story.call("your_clip", &"idle")
	if over and story.get("host") != null:
		Bark.pop(story.get("host"), "Too big. Poor fella.", 1.9)
		await story.call("secs", 0.4)
	if hit < 0:
		story.call("snd", "skid", b, -2.0, 14.0)
		# It goes off home by itself.
		var off := h.create_tween()
		off.tween_property(h, "global_position", b + Vector3(3.0, 0.3, 6.0 * (signf(wind) if wind != 0.0 else 1.0)), 1.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		off.parallel().tween_property(h, "rotation", Vector3(PI * 0.5, 14.0, 0), 1.3)
		off.tween_property(h, "scale", Vector3.ONE * 0.01, 0.2)
		off.tween_callback(h.queue_free)
		return
	bare.erase(hit)
	_hats.append(h)
	story.call("snd", "jingle", b, 2.0, 24.0, 0.9 + 0.08 * (CACTI.size() - bare.size()))
	h.create_tween().tween_property(h, "rotation", Vector3(0.05, h.rotation.y, 0.09), 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var c := cacti[hit]
	c.create_tween().tween_property(c, "scale", c.scale, 0.5).from(c.scale * Vector3(1.12, 0.86, 1.12)).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var host: StageActor = story.get("host")
	var said: String = NAMES[CACTI.size() - 1 - bare.size()]
	if said != "" and host != null and host.visible:
		Bark.pop(host, said, 1.9)
	await story.call("secs", 0.25)


func _ring() -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = LANDS - 0.14
	t.outer_radius = LANDS
	t.rings = 40
	t.ring_segments = 6
	n.mesh = t
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color("fff4c8")
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.scale = Vector3(1, 0.3, 1)
	return n


func _put_ring(ring: MeshInstance3D, p: Vector2, hot: bool) -> void:
	ring.global_position = at(p, 0.12)
	(ring.material_override as StandardMaterial3D).albedo_color = Color("ff5f8f") if hot else Color("fff4c8")


# --- weeds -------------------------------------------------------------------------------------------------

func loose() -> int:
	return weeds.filter(func(w: Dictionary) -> bool: return not bool(w["in"])).size()


func _round_up() -> void:
	_begin("weeds")
	story.call("_hint", "Run at them. Into the jail.")
	var far := 0.0
	_dodged = 0.0
	while loose() > 0:
		await HeldStill.frame(self)
		if not _here():
			_end()
			return
		# Walked off: they are still there tomorrow.
		var p: Vector2 = story.call("here")
		far = far + get_process_delta_time() if p.distance_to(Vector2(0, 16)) > 27.0 else 0.0
		if far > 2.0:
			_end()
			return
	var j := at(JAIL)
	var host: StageActor = story.get("host")
	var on := host != null and host.visible and xz(host).distance_to(JAIL) < 22.0
	if on:
		host.global_position = at(Vector2(-3.9, 21.6))
		host.face(at(MOUTH))
		host.clip(&"idle")
	ranch.call("_place_player", at(Vector2(-3.7, 18.0), 0.1), PI * 0.5)
	await _finish(&"weeds", [
		{"from": j + Vector3(5.6, 1.5, -2.4), "to": j + Vector3(4.9, 1.4, -1.6), "look": j + Vector3(0, 0.9, 0), "time": 2.8, "fov": 46.0, "call": func() -> void:
			story.call("snd", "slam", j, 0.0, 14.0)
			for w in weeds:
				w["hop"] = 1.0},
		{"from": at(MOUTH, 0.9) + Vector3(2.1, 0, 1.5), "to": at(MOUTH, 0.75) + Vector3(1.7, 0, 1.0), "look": at(MOUTH, 0.2) + Vector3(0.3, 0, 0), "time": 2.6, "fov": 42.0, "dof": "look"},
	] + ([story.call("face_shot", host, 0.4, 2.1, 2.8, func() -> void:
			host.express(&"happy", 0.0)
			story.call("say", host, "bows", "There's always one in there.")
			story.call("after", 1.7, func() -> void: host.express(&"neutral", 0.5)))] if on else []))
	_end()


## How long the last one goes on getting out of your way, in seconds of it.
const DODGES := 12.0
var _dodged := 0.0


## Where a loose one may roll: the street, and in at the jail.
static func keep_in(p: Vector2, r: float) -> Vector2:
	var low := -5.2
	if absf(p.y - MOUTH.y) < 1.35:
		low = -9.0
	return Vector2(clampf(p.x, low + r, 5.2 - r), clampf(p.y, 1.5, 29.0))


func _lay_weed(w: Dictionary, delta: float) -> void:
	var n: Node3D = w.n
	var v: Vector2 = w.v
	n.global_position = at(w.p, float(w.r) + 0.75 * sin(PI * float(w.hop)) + (0.12 if w["in"] else 0.0))
	if v.length() > 0.05 and delta > 0.0:
		n.global_rotate(Vector3(v.y, 0, -v.x).normalized(), v.length() / float(w.r) * delta)


func _weeds_step(delta: float) -> void:
	var me: Vector2 = story.call("here")
	var run := Vector2(player.velocity.x, player.velocity.z)
	var t := Time.get_ticks_msec() * 0.001
	var dueling: bool = story.get("mode") == "duel"
	for i in weeds.size():
		var w := weeds[i]
		w["hop"] = maxf(0.0, float(w.hop) - delta * 2.4)
		w["cool"] = maxf(0.0, float(w.cool) - delta)
		if w["in"]:
			var spot: Vector2 = CELL_SPOTS[i]
			w["v"] = (spot - (w.p as Vector2)) * 4.0
			w["p"] = (w.p as Vector2) + (w.v as Vector2) * delta
			if (w.v as Vector2).length() > 0.05 or float(w.hop) > 0.0:
				_lay_weed(w, delta)
			continue
		var p: Vector2 = w.p
		var boss := i == WEEDS - 1
		# The wind takes it up the street and down again.
		var want := Vector2(sin(t * 0.7 + float(w.seed)) * 1.3, sin(t * 0.23 + float(w.seed)) * (3.0 if boss else 2.0))
		if act == "weeds":
			# They know they are wanted: round and round before the jail, not off to the station.
			want.y += clampf((19.0 - p.y) * 0.45, -3.5, 3.5) if absf(p.y - 19.0) > 7.0 else 0.0
		if dueling:
			want.x = (4.2 * (1.0 if i % 2 else -1.0) - p.x) * 1.5
		if act == "photo" or story.get("mode") == "walk":
			# Not in front of the camera.
			want = Vector2(sin(t) * 0.6, clampf((13.0 - p.y) * 1.5, -5.0, 1.0))
		var off := p - me
		if act == "weeds":
			if boss and off.length() < 4.2 and off.length() > 1.4 and p.distance_to(MOUTH) > 3.0:
				# It has done this before. (And gets tired of it: the last one kept a player who knew what to do at it for a minute.)
				_dodged += delta
				want = off.normalized().rotated(0.7 if fmod(t, 5.0) < 2.5 else -0.7) * lerpf(5.2, 1.6, minf(1.0, _dodged / DODGES))
			if off.length() < 0.95 + float(w.r) and float(w.cool) <= 0.0:
				# (Pushed more or less at the jail, it goes at the jail.)
				var way := off.normalized()
				var home := (MOUTH - p).normalized()
				if way.dot(home) > 0.35:
					way = way.lerp(home, 0.6).normalized()
				w["v"] = way * (4.6 + 0.45 * run.length()) + run * 0.35
				w["cool"] = 0.35
				w["hop"] = 1.0
				story.call("snd", "skid", (w.n as Node3D).global_position, 1.0, 14.0, randf_range(1.1, 1.4))
				for k in 3:
					story.call("puff", (w.n as Node3D).global_position, 0.22, Color("e6a672"), 0.5, 0.5, Vector3(randf_range(-1, 1), 0.4, randf_range(-1, 1)))
			# In at the door, if it is near and going that way.
			if p.distance_to(MOUTH) < 3.8 and (w.v as Vector2).x < -0.5:
				w["v"] = Vector2((w.v as Vector2).x, lerpf((w.v as Vector2).y, (MOUTH.y - p.y) * 3.5, 1.0 - exp(-6.0 * delta)))
		w["v"] = (w.v as Vector2).lerp(want, 1.0 - exp(-(1.1 if act == "weeds" else 2.0) * delta))
		var q := p + (w.v as Vector2) * delta
		var k := keep_in(q, w.r)
		if absf(k.x - q.x) > 0.0001:
			w["v"] = Vector2(-(w.v as Vector2).x * 0.6, (w.v as Vector2).y)
		if absf(k.y - q.y) > 0.0001:
			w["v"] = Vector2((w.v as Vector2).x, -(w.v as Vector2).y * 0.6)
		w["p"] = k
		_lay_weed(w, delta)
		if act == "weeds" and k.x < MOUTH.x - 0.1:
			_jail(i)


func _jail(i: int) -> void:
	weeds[i]["in"] = true
	weeds[i]["hop"] = 1.0
	var n := WEEDS - loose()
	story.call("snd", "clunk", at(MOUTH, 1.0), 3.0, 16.0, 0.9 + 0.08 * n)
	if n - 1 in BOWS_IN:
		var b := _bow(BOWS_IN.find(n - 1))
		var to := b.position
		story.call("snd", "jingle", b.global_position, -4.0, 10.0)
		b.create_tween().tween_method(func(k: float) -> void:
			b.position = Vector3(-8.0, 0.9, 19.6).lerp(to, k) + Vector3(0, 1.1 * sin(PI * k), 0), 0.0, 1.0, 0.55)
	var folk: Array = story.get("_folk")
	if n == 2:
		Bark.pop(folk[2].n, "Told you they were trouble.", 2.4)
	elif n == WEEDS - 1:
		Bark.pop(folk[1].n, "The big one's the brains.", 2.4)


# --- everypony, please ------------------------------------------------------------------------------------------

## For the bot: is anypony spoiling it?
var spoilt: Array[int] = []
var ready_for_it := false
const LOOKS: Array[StringName] = [&"nap", &"sneeze", &"turn", &"yawn"]
## Between two good moments; and how long a good one lasts.
const MESS := Vector2(2.6, 4.0)
const STILL := 1.05


func _who() -> Array[StageActor]:
	var out: Array[StageActor] = []
	for f: Dictionary in story.get("_folk"):
		out.append(f.n)
	var host: StageActor = story.get("host")
	if host != null:
		out.insert(2, host)
	return out


func _picture() -> void:
	_begin("photo")
	var host: StageActor = story.get("host")
	var folk: Array = story.get("_folk")
	ranch.call("_place_player", at(CAMERA + Vector2(0, -1.3), 0.1), PI)
	player.set_physics_process(false)
	# They come from wherever they were.
	var spots := [-3.0, -1.5, 1.5, 3.0]
	for k in folk.size():
		send(folk[k], Vector2(spots[k], LINE_Z + (0.35 if k in [0, 3] else 0.0)), 5.4)
		(folk[k].n as StageActor).acting.express(&"happy", 0.2)
	if host != null:
		host.visible = true
		_walk_host = Vector2(0.0, LINE_Z - 0.2)
	Bark.pop(host, "Picture! Everypony! Picture!", 2.2)
	_lens(at(CAMERA + Vector2(3.4, -3.2), 3.0), at(Vector2(0, LINE_Z), 1.0), 52.0)
	var t := 0.0
	while t < 7.0 and (t < 1.6 or not arrived_all() or _walk_host != Vector2.INF):
		await HeldStill.frame(self)
		t += get_process_delta_time()
	_walk_host = Vector2.INF
	for k in folk.size():
		(folk[k].n as Node3D).global_position = at(Vector2(spots[k], LINE_Z + (0.35 if k in [0, 3] else 0.0)))
	host.global_position = at(Vector2(0, LINE_Z - 0.2))
	var who := _who()
	for a in who:
		a.stop()
		a.clip(&"idle")
		a.set_yaw(0.0)
	player.visible = false
	_cam.global_position = at(CAMERA + Vector2(0, 0.9), 1.75)
	_cam.look_at(at(Vector2(0, LINE_Z), 1.35))
	_cam.fov = 40.0
	var box := Finder.new()
	add_child(box)
	box.call("open", story.call("key", &"interact"), story.call("key", &"move_back"))
	var good := false
	var quit := false
	var plan: Array = []
	var clock_ := 0.0
	var span := 0.0
	var let := false
	ready_for_it = true
	while not good and not quit:
		await HeldStill.frame(self)
		if not _here():
			quit = true
			break
		clock_ += get_process_delta_time()
		if clock_ >= span:
			plan = mess(randf_range(MESS.x, MESS.y), who.size(), RandomNumberGenerator.new())
			span = float(plan[0]) + STILL
			clock_ = 0.0
		_play_mess(who, plan, clock_)
		if HeldStill.walked_away():
			quit = true
		if not Input.is_action_pressed(&"interact"):
			let = true
		elif let and Input.is_action_just_pressed(&"interact"):
			var bad := spoilt.duplicate()
			good = bad.is_empty()
			await _shoot(box, who, bad)
			let = false
			clock_ = span
	ready_for_it = false
	for a in who:
		a.express(&"happy", 0.2)
		a.set_yaw(0.0)
	box.queue_free()
	if good:
		var c := at(Vector2(0, LINE_Z))
		await _finish(&"photo", [
			# And then, a long way off, something is heard; and for one second nopony is having their picture taken.
			{"from": c + Vector3(-3.4, 1.5, -5.4), "to": c + Vector3(-2.6, 1.45, -4.6), "look": c + Vector3(0.4, 1.3, 0), "time": 4.4, "fov": 44.0, "call": func() -> void:
				story.call("after", 0.8, func() -> void: story.call("snd", "freight_whistle", at(Vector2(-60, -38), 3.0), 1.0, 60.0, 0.94))
				story.call("after", 1.25, func() -> void:
					for a in who:
						a.express(&"worried" if a != host else &"neutral", 0.12)
						a.clip(&"idle"))
				story.call("after", 2.7, func() -> void:
					for a in who:
						a.express(&"happy", 0.25)
					story.call("say", host, "carries", "Sound carries out here."))},
		])
	let_go()
	_end()


## One stretch of nopony keeping still, then a moment when they all do: [how long, [who, from, to, how], ...].
## Somepony is always at it until the very end of it.
static func mess(secs: float, many: int, rng: RandomNumberGenerator) -> Array:
	rng.randomize()
	var out: Array = [secs]
	var a := rng.randi() % many
	var b := (a + 1 + rng.randi() % (many - 1)) % many
	var c := (b + 1 + rng.randi() % (many - 1)) % many
	var cut := secs * rng.randf_range(0.4, 0.6)
	out.append([a, 0.0, cut + 0.25, LOOKS[rng.randi() % LOOKS.size()]])
	out.append([b, cut, secs, LOOKS[rng.randi() % LOOKS.size()]])
	if c != a and c != b:
		out.append([c, secs * 0.2, secs * 0.75, LOOKS[rng.randi() % LOOKS.size()]])
	return out


var _doing := {}
func _play_mess(who: Array[StageActor], plan: Array, t: float) -> void:
	spoilt.clear()
	var now := {}
	for r: Array in plan.slice(1):
		if t >= float(r[1]) and t < float(r[2]):
			now[int(r[0])] = r[3]
			# (A hair before the end counts as looking.)
			if t < float(r[2]) - 0.10:
				spoilt.append(int(r[0]))
	for i in who.size():
		var how: StringName = now.get(i, &"")
		if how == StringName(_doing.get(i, &"-")):
			continue
		_doing[i] = how
		var a := who[i]
		a.create_tween().tween_property(a, "rotation:y", 0.0 if how != &"turn" else (1.25 if i % 2 else -1.25), 0.22)
		match how:
			&"nap":
				a.express(&"asleep", 0.15)
			&"sneeze":
				a.express(&"wince", 0.05)
				a.squash(Vector3(0, 0, 1), 0.3)
				story.call("snd", "pop", a.global_position, 0.0, 14.0)
			&"yawn":
				a.express(&"oh", 0.15)
			&"turn":
				a.express(&"neutral", 0.1)
			_:
				a.express(&"happy" if i % 2 else &"grin", 0.12)


func _shoot(box: Node, who: Array[StageActor], bad: Array) -> void:
	box.call("clear", true)
	story.call("snd", "clunk", at(CAMERA, 1.4), 4.0, 14.0, 1.7)
	# What is on the plate is what was in front of it.
	var img: Image = null
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		img = get_viewport().get_texture().get_image()
	var marks: Array[Vector2] = []
	var size := get_viewport().get_visible_rect().size
	for i: int in bad:
		marks.append(_cam.unproject_position(who[i].face_point()) / size)
	if img != null:
		var w := img.get_width()
		var h := img.get_height()
		img = img.get_region(Rect2i(int(w * 0.1), int(h * 0.1), int(w * 0.8), int(h * 0.8)))
		img.resize(480, 300, Image.INTERPOLATE_LANCZOS)
		if bad.is_empty():
			_hang(img)
			var s: Object = story.call("_story")
			if s != null:
				s.call("set_var", "apple_photo_jpg", Marshalls.raw_to_base64(img.save_jpg_to_buffer(0.8)))
	box.call("develop", img, marks)
	if not bad.is_empty():
		story.call("after", 0.5, func() -> void: Bark.pop(story.get("host"), ["Again!", "One more!", "So close!"][randi() % 3], 1.6))
	await story.call("secs", 1.9)
	box.call("clear", false)


# --- the bank ------------------------------------------------------------------------------------------------------

## "It's mostly hats."
func _bank() -> void:
	_deposit = true
	_begin("bank")
	var d := Vector3(-8.2, 0, -10.5)
	story.call("snd", "knock", at(Vector2(d.x, d.z), 1.4), 0.0, 12.0)
	await story.call("secs", 0.7)
	story.call("snd", "creak", at(Vector2(d.x, d.z), 1.4), 4.0, 12.0)
	await story.call("secs", 0.6)
	var rng := RandomNumberGenerator.new()
	for i in 22:
		var h := _hat(i % 4)
		h.scale = Vector3.ONE * rng.randf_range(0.9, 1.25)
		(town.get("_root") as Node3D).add_child(h)
		town.call("draw_to", h, 40.0)
		_poured.append(h)
		var a := at(Vector2(-8.3, -10.5 + rng.randf_range(-0.5, 0.5)), rng.randf_range(0.8, 2.2))
		var q := Vector2(BANK_DOOR.x + rng.randf_range(-1.0, 1.7), BANK_DOOR.y + rng.randf_range(-1.7, 1.7))
		var on: Vector3 = story.call("on_ground", q.x, q.y)
		on.y += 0.05 + 0.12 * float(i / 8)
		var spin := Vector3(rng.randf_range(-0.4, 0.4), rng.randf_range(-9, 9), rng.randf_range(-0.4, 0.4))
		h.global_position = a
		h.create_tween().tween_method(func(k: float) -> void:
			h.global_position = a.lerp(on, k) + Vector3(0, 1.5 * sin(PI * k), 0)
			h.rotation = spin * k, 0.0, 1.0, rng.randf_range(0.45, 0.8))
		if i % 3 == 0:
			story.call("snd", "skid", a, 0.0, 12.0, rng.randf_range(0.9, 1.5))
		await story.call("secs", 0.045)
	player.call("stumble", 1.0)
	# One stays on.
	var mine := _hat(1)
	mine.scale = Vector3.ONE * 0.86
	var vis := player.get_node(^"Visuals") as Node3D
	vis.add_child(mine)
	mine.global_position = story.call("face_of", player) + Vector3(0, 0.55, 0) + vis.global_basis.z * 0.25
	_poured.append(mine)
	await story.call("secs", 0.5)
	_end()
	story.call("_bark", "Told you. Mostly hats.")


func leave() -> void:
	for h in _poured:
		if is_instance_valid(h):
			h.queue_free()
	_poured.clear()
	_deposit = false


# --- every frame ------------------------------------------------------------------------------------------------------

var _walk_host := Vector2.INF
func _process(delta: float) -> void:
	if town == null or not bool(town.get("inside")) or weeds.is_empty() or String(story.get("mode")) in ["cart", "roofs"]:
		return
	_folk_step(delta)
	_weeds_step(delta)
	if _walk_host != Vector2.INF:
		var host: StageActor = story.get("host")
		var d := _walk_host - xz(host)
		if d.length() < 0.1:
			_walk_host = Vector2.INF
			host.clip(&"idle")
		else:
			host.global_position = at(xz(host) + d.limit_length(6.5 * delta))
			host.rotation.y = lerp_angle(host.rotation.y, atan2(-d.x, -d.y), 1.0 - exp(-9.0 * delta))
			host.clip(&"gallop")
