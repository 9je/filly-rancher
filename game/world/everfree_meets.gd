extends "res://world/valley_place.gd"
## WHO YOU MEET ON THE WAY IN, on any day after she is found (docs/AREA_EVERFREE.md). Nothing here says what it is.
##
## THE MANTICORE. "Friendship is Magic, part 2" (gallery pictures 118 to 163, looked at 2026-12-31): everypony fights it, and Fluttershy
## looks at its paw. Ochre, a red mane like a wheel, bat's wings, a scorpion's tail, one paw held up, a thorn in the pad. It roars in her
## face, and then licks it. Here: it growls at you, and looks at its paw, and at you. E. Ever after it is asleep beside the way with a leaf
## round that paw, and kicks when its ear is scratched. If you sold the animals, there is a thorn in the grass.
## THE POOL. "Too Many Pinkie Pies": the way down to the mirror pool, and the boulder they put on it at the end. Light in the crack. E:
## knock. Somepony knocks back, once more each time you come. If you have sent Pinkie, they do not wait for you to knock.
## THE MIST. The same first story: violet, out of nowhere, over the bridge ahead of you and in at the castle's door. Once a visit.
## In the story: flags wood_thorn; vars wood_knocks, wood_knock_day.

const PiecePace := preload("res://world/piece_pace.gd")
const ReaderScript := preload("res://systems/reader.gd")
const SoundsScript := preload("res://world/wild_sounds.gd")
const MODELS: Array[StringName] = [&"wd_manti", &"wd_manti_nap", &"wd_pool"]
const HEARD := "beach/pat_1 beach/pat_2 beach/pull gorge/wind strays/knock strays/pat strays/pop wild/roar wild/snore"
const PINKIE := &"pinkiepie"
## Where (deep_everfree.gd CLEARINGS), clear of its trunks: his face can be seen from twelve metres before him.
const MANTI := Vector2(-2.2, 83.0)
const MANTI_LOOKS := Vector2(0.6, -0.8)
const POOL := Vector2(9.6, 16.0)
const MIST_Z := 100.0
const NEAR := 4.2
const MOST_KNOCKS := 7

var tale: Node3D
var deep: Node3D
var manti: Node3D
var pool: Node3D
var thorn: Node3D
## In it, this visit: how many have been met (the probe reads it).
var met: Array[StringName] = []
var _asked := false
var _todo: Array[Callable] = []
var _up := false
var _naps := false
var _solid: StaticBody3D
var _parts := {}
var _t := 0.0
var _busy := 0.0
var _look := 0.0
var _kick := 0.0
var _purr := 0.0
var _knocks: Array[float] = []
var _shake := 0.0
var _shown := -1
var _mist := -1.0
var _mist_next := 0.0
var _inside := false
var _sounds := SoundsScript.new()


func setup(tale_: Node3D) -> void:
	name = "EverfreeMeets"
	tale = tale_
	deep = tale.get("deep")
	ranch = tale.get("ranch")
	player = tale.get("player")


func _story() -> Object:
	return tale.call("_story")


func _sold() -> bool:
	return bool((tale.get("after") as Node3D).call("sold"))


# --- laid out ------------------------------------------------------------------------------------------------------

func _pieces() -> Array[Callable]:
	return [_lay_manti, _lay_pool]


func _lay_manti() -> void:
	if manti != null and is_instance_valid(manti):
		manti.queue_free()
	for id: String in ["Body", "Head", "Jaw", "Paw", "Thorn", "Tail", "Cross", "Glad"]:
		_parts.erase(id)
	_naps = bool(tale.call("_flag", "wood_thorn")) or _sold()
	var at: Vector3 = deep.call("at", MANTI.x, MANTI.y, -0.04)
	manti = small(put(&"wd_manti_nap" if _naps else &"wd_manti", at, 0.0, false, 1.12), 95.0)
	manti.rotation.y = atan2(MANTI_LOOKS.x, MANTI_LOOKS.y)
	for id: String in ["Body", "Head", "Jaw", "Paw", "Thorn", "Tail"]:
		var n := manti.find_child(id + "*", true, false) as Node3D
		if n != null:
			_parts[id] = n
			n.set_meta(&"home", n.transform)
	if not _naps:
		for id: String in ["Cross", "Glad"]:
			var eyes := manti.find_child(id + "*", true, false) as Node3D
			eyes.reparent(_parts.Head)
			_parts[id] = eyes
			eyes.visible = id == "Cross"
	if _sold():
		manti.visible = false
		var m := GameProps.make(&"wd_manti")
		thorn = m.find_child("Thorn*", true, false) as Node3D
		thorn.get_parent().remove_child(thorn)
		add_child(thorn)
		m.free()
		thorn.scale = Vector3.ONE * 1.12
		thorn.global_position = at + Vector3(0, 0.10, 0)
		thorn.rotation = Vector3(0.35, 0.6, 1.5)
		return
	var b := StaticBody3D.new()
	b.collision_layer = CollisionLayers.PROPS
	b.collision_mask = 0
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = 1.35
	cy.height = 3.0
	cs.shape = cy
	cs.position = Vector3(0, 1.4, -0.4)
	b.add_child(cs)
	manti.add_child(b)
	_solid = b


func _lay_pool() -> void:
	pool = small(put(&"wd_pool", deep.call("at", POOL.x, POOL.y, -0.05), 0.7, true, 1.0), 95.0)
	for id: String in ["Rock", "Glow"]:
		var n := pool.find_child(id + "*", true, false) as Node3D
		n.set_meta(&"home", n.transform)
		_parts[id] = n


## The first of these places for a lens, out from `at` as (aside, up, ahead) of `turn`, from which all of `see` is seen: no trunk
## between, and not her. (The first film of it was a trunk, a heart and one red wing.)
func _lens(at: Vector3, turn: Basis, tries: Array[Vector3], see: Array[Vector3], her: Vector3) -> Vector3:
	var space := get_world_3d().direct_space_state
	var out: Array[RID] = []
	if player is CollisionObject3D:
		out.append((player as CollisionObject3D).get_rid())
	if is_instance_valid(_solid):
		out.append(_solid.get_rid())
	for body in pool.find_children("*", "CollisionObject3D", true, false):
		out.append((body as CollisionObject3D).get_rid())
	for o in tries:
		var from := at + turn * o
		var good := true
		for p in see:
			var ask := PhysicsRayQueryParameters3D.create(from, p, CollisionLayers.PROPS | CollisionLayers.TERRAIN, out)
			var by := Geometry3D.get_closest_points_between_segments(from, p, her, her + Vector3(0, 1.7, 0))
			if not space.intersect_ray(ask).is_empty() or by[0].distance_to(by[1]) < 0.55 and her.distance_to(p) > 0.8:
				good = false
				break
		if good:
			return from
	return at + turn * tries[0]


# --- E -------------------------------------------------------------------------------------------------------------

func _far(n: Node3D) -> float:
	return Vector2(player.global_position.x - n.global_position.x, player.global_position.z - n.global_position.z).length()


func offer(_p: Vector3) -> String:
	if not _up or _busy > 0.0 or Cinematic.is_playing():
		return ""
	if manti.visible and _far(manti) < NEAR + 0.6:
		if not _naps and bool(tale.call("_flag", "wood_thorn")):
			return ""
		return "scratch his ear" if _naps else "look at his paw"
	if _far(pool) < 3.6 and _knocks.is_empty():
		return "knock"
	return ""


func use() -> bool:
	match offer(player.global_position):
		"look at his paw":
			_paw()
		"scratch his ear":
			_scratch()
		"knock":
			_knock()
		_:
			return false
	return true


func _meet(id: StringName) -> void:
	if id not in met:
		met.append(id)


# --- each frame ----------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if player == null or deep == null:
		return
	_sounds.hold()
	var inside: bool = deep.get("inside")
	if inside != _inside:
		_inside = inside
		met.clear()
		_mist = -1.0
		_mist_next = 0.0
		_knocks.clear()
		if _up and inside and _naps != (bool(tale.call("_flag", "wood_thorn")) or _sold()):
			_up = false
			_todo = [_lay_manti]
	if not inside:
		return
	if not _up:
		_come_up()
		return
	_t += delta
	_pool(delta)
	if Cinematic.is_playing():
		return
	# He has the sense not to be there when the hill gets up.
	var up_ := int((tale.get("hydra") as Node3D).get("state")) >= 2
	if not _sold() and manti.visible == up_:
		manti.visible = not up_
		_solid.process_mode = Node.PROCESS_MODE_DISABLED if up_ else Node.PROCESS_MODE_INHERIT
	_busy = maxf(0.0, _busy - delta)
	if manti.visible:
		if _naps:
			_nap(delta)
		else:
			_sulk(delta)
	_drift(delta)


func _come_up() -> void:
	if not bool(tale.get("_laid")) or not bool(tale.call("found")) or not PiecePace.may() or Cinematic.is_playing():
		return
	if not _asked:
		_asked = true
		for id in MODELS:
			ReaderScript.ask("res://assets/models/games/%s.glb" % id)
		_sounds.ask(HEARD)
		_todo = _pieces()
		return
	if MODELS.any(func(id: StringName) -> bool: return ReaderScript.status("res://assets/models/games/%s.glb" % id) == ResourceLoader.THREAD_LOAD_IN_PROGRESS):
		return
	var from := Time.get_ticks_usec()
	var next: Callable = _todo.pop_front()
	next.call()
	PiecePace.took(from, next)
	_up = _todo.is_empty()


func _turned(id: String, by: Vector3, k: float) -> void:
	if not is_instance_valid(_parts.get(id)):
		return
	var n: Node3D = _parts[id]
	var home: Transform3D = n.get_meta(&"home")
	n.quaternion = n.quaternion.slerp(home.basis.get_rotation_quaternion() * Quaternion.from_euler(by), clampf(k, 0.0, 1.0))


## Awake: its eyes on you; then on its paw; then on you. That is all it has to say.
func _sulk(delta: float) -> void:
	var far_ := _far(manti)
	var l := manti.to_local(player.global_position + Vector3(0, 1.0, 0))
	var near_ := far_ < 15.0
	if near_ and &"manticore" not in met:
		_meet(&"manticore")
		snd("wild/roar", manti.global_position + Vector3(0, 3, 0), -3.0, 1.45)
		_look = -1.1
		_roaring(0.9)
	_look += delta
	var at_paw := near_ and fposmod(_look, 3.4) > 1.9
	var to := Vector3(0.05 * sin(_t * 1.3), 0.12 * sin(_t * 0.7), 0)
	if near_:
		to = Vector3(0.42, 0.42, 0.08) if at_paw else Vector3(clampf((2.6 - l.y) / maxf(l.z, 2.0), -0.3, 0.5), clampf(atan2(l.x, maxf(l.z, 0.3)), -0.9, 0.9), 0)
	_turned("Head", to, delta * 5.0)
	_turned("Jaw", to + Vector3(0.35 if _busy > 0.0 else 0.0, 0, 0), delta * 5.0)
	# It shakes it, as you would.
	_turned("Paw", Vector3(-0.10 + 0.05 * sin(_t * 2.0), 0, 0.10 * sin(_t * 21.0) * (1.0 if at_paw and fposmod(_look, 3.4) < 2.7 else 0.0)), delta * 14.0)
	_turned("Tail", Vector3(0, 0.22 * sin(_t * (3.2 if near_ else 1.1)), 0), delta * 4.0)


func _roaring(secs: float) -> void:
	var p := player.global_position
	var from := manti.global_position + Vector3(0, 2.9, 0)
	var way := (p + Vector3(0, 1, 0) - from).normalized()
	_busy = secs
	for i in 5:
		burst(&"puff", from + way * (1.4 + 0.5 * i), Color(0.85, 0.9, 0.85), 1, 0.4 + 0.2 * i, 0.2, 0.5, 0.35)


func _nap(delta: float) -> void:
	_kick = maxf(0.0, _kick - delta)
	var breath := sin(_t * 1.5)
	var b := _parts.Body as Node3D
	b.scale = Vector3(1.0 + 0.015 * breath, 1.0 + 0.03 * breath, 1.0)
	_turned("Head", Vector3(-0.03 * breath, 0.12 * minf(_kick, 1.0) * sin(_t * 6.0), 0.10 * minf(_kick, 1.0)), delta * 6.0)
	# (A dog's leg. He is a lion, mostly, but nopony has told the leg.)
	var dreams := 1.0 if _kick > 0.0 else maxf(0.0, sin(_t * 0.45) - 0.93) * 6.0
	_turned("Paw", Vector3(-0.32 * dreams * absf(sin(_t * 15.0)), 0, 0), delta * 20.0)
	_turned("Tail", Vector3(0, 0.14 * sin(_t * (5.0 if _kick > 0.0 else 0.8)), 0), delta * 5.0)
	var far_ := _far(manti)
	if far_ < 11.0:
		_meet(&"manticore")
	_purr -= delta
	if _purr <= 0.0 and far_ < 22.0:
		_purr = 4.2
		snd("wild/snore", manti.global_position + Vector3(0, 1, 0), -5.0, 1.25)


func _scratch() -> void:
	_busy = 2.4
	_kick = 2.6
	player.call("play_once", &"nod")
	for i in 5:
		get_tree().create_timer(0.24 * i + 0.2, false).timeout.connect(func() -> void:
			snd("beach/pat_%d" % (1 + i % 2), manti.global_position, -4.0, 0.7))
	burst(&"heart", manti.to_global(Vector3(0, 2.3, 1.1)), Color(1.0, 0.55, 0.62), 4, 0.8, 1.0, 1.2, 0.4)


## She takes it out with her teeth. It says so; and then it says the other thing.
func _paw() -> void:
	var paw := _parts.Paw as Node3D
	var th := _parts.Thorn as Node3D
	var pad := th.global_position
	var fwd := manti.global_basis.z.normalized()
	var side := manti.global_basis.x.normalized()
	var up := Vector3.UP
	var stand := manti.global_position + fwd * 3.5 + side * 2.0
	stand.y = (deep.call("at", stand.x - (deep.get("o") as Vector3).x, stand.z - (deep.get("o") as Vector3).z) as Vector3).y + 0.03
	var face_ := manti.global_position + up * 3.35 + fwd * 1.3
	var base := manti.global_position
	var turn := Basis(side, up, fwd)
	var wide := _lens(base, turn, [Vector3(-1.9, 2.1, 6.4), Vector3(-3.4, 2.3, 5.4), Vector3(-0.4, 2.5, 7.2), Vector3(4.6, 2.6, 5.6)], [face_, pad, stand + up], stand)
	var roars := _lens(base, turn, [Vector3(0.4, 1.9, 6.6), Vector3(-1.6, 1.9, 6.0), Vector3(4.0, 2.1, 6.4), Vector3(-3.2, 2.2, 5.0)], [face_, face_ + up * 0.8], stand)
	# (Right under his chin for the last of it.)
	var close_ := base + fwd * 2.75 - side * 0.35
	close_.y = stand.y
	var licks := _lens(base, turn, [Vector3(-4.4, 1.9, 4.4), Vector3(-3.4, 2.2, 5.8), Vector3(4.8, 2.2, 4.8), Vector3(-1.2, 2.4, 7.0)], [face_, close_ + up * 1.3], close_)
	var out := func() -> void:
		snd("beach/pull", pad, 4.0, 1.3)
		snd("strays/pop", pad, 5.0, 1.2)
		var at := th.global_transform
		th.top_level = true
		th.global_transform = at
		var tw := Cinematic.cue(self)
		tw.tween_property(th, "global_position", pad + fwd * 1.1 + up * 0.7, 0.22)
		tw.tween_property(th, "global_position", Vector3(pad.x, stand.y + 0.05, pad.z) + fwd * 1.5 - side * 0.8, 0.36).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(th, "rotation", Vector3(0.4, 2.0, 1.5), 0.36)
	var head := _parts.Head as Node3D
	var jaw := _parts.Jaw as Node3D
	var h0 := (head.get_meta(&"home") as Transform3D).basis.get_euler()
	var shots: Array = [
		{"from": wide, "to": wide.lerp(pad, 0.16), "look": pad.lerp(face_, 0.5), "time": 2.8, "fov": 42.0,
			"call": func() -> void:
				head.rotation = h0 + Vector3(0.36, 0.36, 0)
				jaw.rotation = head.rotation
				paw.quaternion = (paw.get_meta(&"home") as Transform3D).basis.get_rotation_quaternion()
				player.call("play_once", &"nod")
				var tw := Cinematic.cue(self)
				tw.tween_interval(1.7)
				tw.tween_callback(out)},
		{"from": roars, "look": face_ - up * 0.55, "time": 2.3, "fov": 46.0,
			"call": func() -> void:
				var tw := Cinematic.cue(self)
				tw.tween_interval(0.55)
				tw.tween_callback(func() -> void:
					snd("wild/roar", face_, 9.0, 1.15)
					if rig() != null:
						rig().call("add_trauma", 0.5)
					for i in 7:
						burst(&"puff", face_ + fwd * (0.6 + 0.35 * i) - up * 0.2 * i, Color(0.9, 0.95, 0.9), 2, 0.6, 0.3, 0.5, 0.3))
				tw.tween_property(head, "rotation", h0 + Vector3(0.34, 0.12, 0), 0.14)
				tw.parallel().tween_property(jaw, "rotation", h0 + Vector3(0.95, 0.12, 0), 0.14)
				tw.tween_interval(0.95)
				tw.tween_property(jaw, "rotation", h0 + Vector3(0.34, 0.12, 0), 0.25)},
		{"from": licks, "look": close_ + up * 1.75 - fwd * 0.5, "time": 3.4, "fov": 48.0,
			"call": func() -> void:
				ranch.call("_place_player", close_, atan2(fwd.x, fwd.z))
				(_parts.Cross as Node3D).visible = false
				(_parts.Glad as Node3D).visible = true
				var tw := Cinematic.cue(self)
				tw.tween_property(manti, "rotation:x", 0.24, 0.45).set_trans(Tween.TRANS_SINE)
				for i in 3:
					tw.tween_property(head, "rotation", h0 + Vector3(0.80, -0.10, 0.12), 0.22)
					tw.parallel().tween_property(jaw, "rotation", h0 + Vector3(1.05, -0.10, 0.12), 0.22)
					tw.tween_callback(func() -> void:
						snd("beach/pat_1", close_, 4.0, 0.62 + 0.05 * i)
						burst(&"heart", close_ + up * 2.2, Color(1.0, 0.55, 0.62), 2, 0.6, 0.9, 1.1, 0.35))
					tw.tween_property(head, "rotation", h0 + Vector3(0.42, -0.10, -0.08), 0.28)
					tw.parallel().tween_property(jaw, "rotation", h0 + Vector3(0.55, -0.10, -0.08), 0.28)
				tw.tween_property(manti, "rotation:x", 0.0, 0.4)},
	]
	tale.set("_busy", true)
	ranch.call("_place_player", stand, atan2(stand.x - pad.x, stand.z - pad.z))
	await Cinematic.shared(get_tree()).play(shots, {"freeze": [player], "host": ranch})
	tale.set("_busy", false)
	if not is_instance_valid(manti):
		return
	# (Back where there is room behind her for the lens.)
	var back := base + fwd * 4.0 - side * 0.5
	back.y = stand.y
	ranch.call("_place_player", back, atan2(fwd.x, fwd.z))
	(_parts.Cross as Node3D).visible = false
	(_parts.Glad as Node3D).visible = true
	manti.rotation.x = 0.0
	th.visible = false
	_story().call("set_flag", "wood_thorn")
	# He sits a while with it on the ground, for once. When you come again he is asleep.
	_busy = 1.0
	_look = -1000.0
	paw.set_meta(&"home", (paw.get_meta(&"home") as Transform3D) * Transform3D(Basis.from_euler(Vector3(0.75, 0, 0)), Vector3.ZERO))
	_todo = [_lay_manti]
	_await_away()


## While nopony is looking he lies down.
func _await_away() -> void:
	while is_inside_tree() and _inside and _far(manti) < 34.0:
		await get_tree().create_timer(0.5, false).timeout
	if is_inside_tree() and _inside and not _naps:
		_up = false


# --- the pool ------------------------------------------------------------------------------------------------------

func _knock() -> void:
	_meet(&"pool")
	_busy = 1.0
	var her := player.global_position
	var in_ := pool.global_position - her
	in_.y = 0.0
	in_ = in_.normalized()
	var at := pool.global_position + Vector3(0, 1, 0)
	for i in 3:
		get_tree().create_timer(0.22 * i + 0.1, false).timeout.connect(func() -> void: snd("strays/knock", at, 2.0, 1.15))
	var today := int(tale.get("_day"))
	var n := int(_story().call("get_var", "wood_knocks", 0))
	if int(_story().call("get_var", "wood_knock_day", -1)) != today:
		n = mini(n + 1, MOST_KNOCKS)
		_story().call("set_var", "wood_knocks", n)
		_story().call("set_var", "wood_knock_day", today)
	_answer(n, 2.0)
	player.call("play_once", &"nod")
	if _shown == today:
		return
	# Once a day she stands and watches it.
	_shown = today
	var turn := Basis(in_.cross(Vector3.UP), Vector3.UP, in_)
	var rock := pool.global_position + Vector3(0, 1.1, 0)
	var from := _lens(her, turn, [Vector3(4.0, 2.0, -0.6), Vector3(-4.0, 2.0, -0.6), Vector3(3.0, 2.3, -2.2), Vector3(-3.0, 2.3, -2.2), Vector3(1.6, 2.6, -3.4)], [rock, rock + Vector3(0, 0.6, 0), her + Vector3(0, 1.3, 0)], her)
	ranch.call("_place_player", her, atan2(-in_.x, -in_.z))
	await Cinematic.shared(get_tree()).play([{"from": from, "to": from.lerp(rock, 0.12), "look": rock.lerp(her + Vector3(0, 1.1, 0), 0.3), "time": 3.2 + 0.42 * n, "fov": 48.0}], {"freeze": [player], "host": ranch})


func _answer(n: int, wait: float) -> void:
	for i in n:
		_knocks.append(wait + 0.42 * i)


func _pool(delta: float) -> void:
	var far_ := _far(pool)
	if far_ < 9.0 and &"pool" not in met:
		_meet(&"pool")
		if sent(PINKIE):
			_answer(maxi(1, int(_story().call("get_var", "wood_knocks", 0))), 0.6)
	for i in range(_knocks.size() - 1, -1, -1):
		_knocks[i] -= delta
		if _knocks[i] <= 0.0:
			_knocks.remove_at(i)
			_shake = 1.0
			snd("strays/knock", pool.global_position, 1.0, 0.72)
			for a in 3:
				var way := TAU * (a / 3.0 + 0.13 * i) + _t
				burst(&"star", pool.global_position + Vector3(1.4 * cos(way), 0.35, 1.4 * sin(way)), Color(0.45, 1.0, 0.95), 1, 0.5, 0.9, 0.7, 0.32)
	_shake = maxf(0.0, _shake - delta * 4.0)
	var rock := _parts.Rock as Node3D
	var home: Transform3D = rock.get_meta(&"home")
	rock.transform = home.translated(Vector3(0, 0.36 * _shake, 0))
	rock.rotation.z = 0.05 * _shake * sin(_t * 50.0)
	(_parts.Glow as Node3D).scale = Vector3.ONE * (0.93 + 0.04 * sin(_t * 1.7) + 0.10 * _shake)


# --- the mist ------------------------------------------------------------------------------------------------------

func _drift(delta: float) -> void:
	var o: Vector3 = deep.get("o")
	var z := player.global_position.z - o.z
	if _mist < 0.0:
		if &"mist" in met or z < MIST_Z or z > 128.0 or int((tale.get("hydra") as Node3D).get("state")) != 0:
			return
		_meet(&"mist")
		_mist = 0.0
		snd("gorge/wind", player.global_position + Vector3(0, 2, 8), -2.0, 1.3)
	if _mist > 6.5:
		return
	_mist += delta
	_mist_next -= delta
	if _mist_next > 0.0:
		return
	_mist_next = 0.09
	# In over the bank, along the boards, faster and faster, and through the gate.
	var u := _mist / 6.5
	var zz := lerpf(107.0, 146.0, u * u * 0.6 + u * 0.4)
	var x := -2.0 + 7.0 * (1.0 - smoothstep(0.0, 0.3, u)) + 0.8 * sin(_mist * 3.0)
	var at: Vector3 = o + Vector3(x, 0, zz)
	var board: float = deep.call("board", -2.0, zz)
	at.y = o.y + (board if not is_nan(board) else (deep.call("at", x, zz) as Vector3).y - o.y) + 0.9 + 0.5 * sin(_mist * 4.3)
	burst(&"puff", at, Color(0.60, 0.36, 1.0), 3, 1.1, 0.3, 1.6, 1.7)
	burst(&"star", at, Color(0.78, 0.72, 1.0), 2, 1.3, 0.4, 1.2, 0.4)
