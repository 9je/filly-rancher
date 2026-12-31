extends "res://world/want_it.gd"
## DRAGONSHY (docs/SHOW_MOMENTS.md 17; the show's "Dragonshy", S1E7). Day 17. What it needs to be a day with a film in it is want_it.gd's.
##
## SMOKE    It lies over the whole valley from the morning on, and ash comes down like snow. It stays till he has gone.
## WAITS    Twilight on the town's meadow, with a map: it is a dragon, and it is snoring. Fluttershy would rather not.
## PLAY     Up the mountain, into the cave, the ledge, and up his tail (dragon_play.gd). Between: how each of them fails.
## HOW DARE YOU  Fluttershy, on the end of his nose. (Without her it is you, and you do not blink.)
## OURS     The smoke goes, and everypony cheers. One thin line of it still stands, over Sunny Acres' roof; only Fluttershy looks.
##          And what he slept on up there was new, and soft, and somepony had given it to him: there is a sun on it. (Nopony says so.)
## FOR GOOD One of his scales in the grass, as high as a door; and that line of smoke.
## Whoever was sent is not in it: another goes first, a failure is left out. Nopony of the six left: it only smells of smoke, for a day.
##
## In the story: flags dragon_met, dragon_done; var dragon_first (the day the smoke came).

const DragonPlay := preload("res://world/dragon_play.gd")
const Smoke := preload("res://world/dragon_smoke.gd")
const R_FIRST_DAY := 16
const R_PAY := 180
const SHY: StringName = &"fluttershy"
const CREW: Array[StringName] = [&"twilight", &"applejack", &"rainbowdash", &"rarity", &"pinkiepie"]
const STANDS := Vector2(-70.3, -20.8)
const R_MEET := 12.0
const SCALE := Vector2(-61.4, -13.2)
const RAT: StringName = &"dragon"
const HornGlow := preload("res://systems/horn_glow.gd")
const ReaderScript := preload("res://systems/reader.gd")
const GRAY := Color(0.33, 0.36, 0.40)

var dp: DragonPlay
var _build := 0
var _who := {}
var _list: Array[StringName] = []
var _mark: Node3D
var _map: Node3D
var _lid: MultiMeshInstance3D
var _sun_n: MeshInstance3D
var _line_n: MultiMeshInstance3D
var _line_t := 0.0
var _lit := false
var _sleeps := false
var _sits := false
var _wind := 0.0
var _film_on := false
## How far his face has fallen (0 to 1), in the film.
var _sorry := -1.0
## How far she has turned from his eyes, on his nose.
var _aside := 0.0


func setup(ranch_: Node3D, player_: CharacterBody3D, ground_: Callable) -> void:
	name = "Dragonshy"
	ranch = ranch_
	player = player_
	ground_fn = ground_
	dp = DragonPlay.new()
	play = dp
	add_child(dp)
	dp.setup(ranch, player, ground_fn)
	dp.name = "DragonPlay"
	set_process(false)
	# (After the sky has written itself: it is dimmed from there.)
	process_priority = 100


func done() -> bool:
	return _flag("dragon_done")


func sent_off() -> bool:
	return _left(CREW).is_empty() and _left([SHY] as Array[StringName]).is_empty()


func here() -> Vector3:
	return _g(STANDS)


func lawn() -> Vector2:
	return STANDS


func wants_the_lawn() -> bool:
	return state in [WAIT, BUSY]


func stands_near(at: Vector2) -> bool:
	return state in [WAIT, BUSY] and at.distance_to(STANDS) < 18.0


func _open() -> bool:
	return _day >= R_FIRST_DAY and _phase == WorldStateScript.Phase.DAY


func _taken() -> bool:
	var kept: Variant = ranch.get("_kept_stories")
	if not kept is Array:
		return false
	for k: Variant in kept:
		if is_instance_valid(k) and int(k.get("state")) != 0 and (k.call("place") as Vector2).distance_to(STANDS) < 20.0:
			return true
	return false


# --- the clock's word -----------------------------------------------------------------------------------------------

func tick(phase: int, day: int) -> void:
	_phase = phase
	_day = day
	if _story() == null or player == null or state == BUSY:
		return
	if day >= R_FIRST_DAY and not done() and int(_story().call("get_var", "dragon_first", -1)) < 0:
		_story().call("set_var", "dragon_first", day)
	_mind_the_smoke()
	if done():
		if state == WAIT:
			_send_home()
		_mind_the_scale()
		return
	var far := _flat(STANDS)
	match state:
		CLOSED:
			if _open() and far < NEAR and not sent_off() and not _taken():
				_lay()
		WAIT:
			if not _open() or far > FAR:
				_send_home()
				return
			var c := Time.get_ticks_usec()
			while not _stand_up():
				if dp.waits or Time.get_ticks_usec() - c > 2500:
					return
			if far < R_MEET and _free():
				_begin()


# --- the smoke over the valley -----------------------------------------------------------------------------------------

## With nopony left to go up there it lies for the one day, and nopony ever says where it went.
func smoky() -> bool:
	if done() or _day < R_FIRST_DAY or _phase != WorldStateScript.Phase.DAY:
		return false
	return not sent_off() or _day <= int(_story().call("get_var", "dragon_first", _day))


func _mind_the_smoke() -> void:
	var on := smoky()
	if bool(_flag("smoke_in_air")) != on:
		_story().call("set_flag", "smoke_in_air", on)  # the town talks of it (data/dialogue_src/act3.txt)
	_smoky = on
	if on and _lid == null:
		_lid = Smoke.lid(430.0, 42.0)
		_lid.there = 0.0
		add_child(_lid)
		_lid.global_position = Vector3(-10, 84, 0)
	set_process(_lid != null or _line_n != null or state == BUSY)


## IT DRIFTS IN AT DAWN AND OFF AT DUSK. (The hour turned and the whole lid was there, and the day dark, in one frame; a reviewer's
## find, 2026-12-31.) How much of it lies there is how dark the day is: one number for both.
const DRIFT := 7.0
var _smoky := false
var _blown := false


func _drift(delta: float) -> void:
	if _lid == null:
		return
	if state == BUSY:
		# (Behind the first cut of the film. When he takes it with him is the film's own affair.)
		if not _blown:
			_lid.there = 1.0
		return
	_lid.there = move_toward(_lid.there, 1.0 if _smoky else 0.0, delta / DRIFT)
	if _lid.there <= 0.0 and not _smoky:
		_lid.queue_free()
		_lid = null
		set_process(_line_n != null)


## The day through it: gray, flat, and the sun does not get down here.
func _dim(k: float) -> void:
	var sky: Object = ranch.get("sky_rig")
	if sky == null or bool(sky.get("_indoors")):
		return
	if k <= 0.01:
		if _lit:
			_lit = false
			sky.call("_write_to_scene")
		return
	_lit = true
	sky.call("_write_to_scene")
	var env: Environment = sky.get("_environment")
	var sun: DirectionalLight3D = sky.get("_sun")
	if env != null:
		env.fog_light_color = env.fog_light_color.lerp(GRAY, 0.75 * k)
		env.fog_density = lerpf(env.fog_density, minf(1.0, env.fog_density + 0.12), k)
		env.ambient_light_energy *= lerpf(1.0, 0.80, k)
	if sun != null:
		sun.light_energy *= lerpf(1.0, 0.50, k)
		sun.light_color = sun.light_color.lerp(Color(1.0, 0.80, 0.62), 0.45 * k)


func _process(delta: float) -> void:
	_drift(delta)
	var up_there := state == BUSY and _film_on
	var valley := player.global_position.length() < 420.0
	_dim(_lid.there if _lid != null and (valley or up_there) else 0.0)
	if state == BUSY and is_instance_valid(dp.him) and dp.part == DragonPlay.OFF:
		_him(delta)
	if _line_n != null:
		_line_t += delta
		if _line_t > Smoke.LINE:
			_line_t = 0.0
			_line_n.thread(_line_n.get_meta(&"at"))


## While nopony plays with him he still breathes, sleeps, sits; and she stands on his nose.
func _him(delta: float) -> void:
	_wind += delta
	if _sleeps:
		dp.breathe(delta, fmod(_wind, DragonPlay.DRAW + DragonPlay.LETS))
	else:
		if _sorry >= 0.0:
			_sorry = minf(1.0, _sorry + delta * 0.16)
			dp.shrinks(_sorry)
		dp.him.act(delta)
	if _sits:
		var on := (dp.him.on_back(3.6, 0.0) as Transform3D).orthonormalized()
		var who := _shy()
		if is_instance_valid(who):
			# (A pony's model looks along -z: toward his eyes.)
			who.global_transform = on * Transform3D(Basis(Vector3.UP, _aside))
			dp.him.eyes_at = who.face_point()


# --- who stands there -----------------------------------------------------------------------------------------------------

func _lay() -> void:
	state = WAIT
	PlayScript.fair(ranch, _day)
	_t = 0.0
	_build = 0
	_who = {}
	_new_root()
	_list = _left(CREW)
	_list.append_array(_left([SHY] as Array[StringName]))


func guide() -> StageActor:
	return _who.get(_list[0]) as StageActor if not _list.is_empty() else null


func _shy() -> StageActor:
	return _who.get(SHY) as StageActor


static func _place(i: int) -> Vector2:
	return STANDS + [Vector2(0, 0), Vector2(-2.6, -1.0), Vector2(2.5, -1.4), Vector2(-1.4, -2.6), Vector2(1.2, -3.0), Vector2(4.2, 0.4)][i % 6]


func _stand_up() -> bool:
	if _who.size() < _list.size():
		var id := _list[_who.size()]
		dp.waits = false
		if not StageActor.may_stand(id):
			dp.waits = true
			return false
		var a := StageActor.spawn(_root, id, _g(_place(_who.size())))
		a.only_one()
		a.face(_g(STANDS + Vector2(0, 5)))
		a.express(&"worried")
		_who[id] = a
		return false
	match _build:
		0:
			if not dp.ready_up():
				return false
			dp.pal = _shy()
			dp.others.clear()
			for id in _list:
				if id != SHY:
					dp.others.append(_who[id])
			if dp.pal == null:
				# (Somepony else walks with you, then. Nobody says who used to.)
				dp.pal = dp.others.pop_back()
		1:
			# (It leans on a tuft before them; Twilight lifts it when she speaks.)
			_map = _put(&"dr_map", _g(STANDS + Vector2(0.95, 0.75), 0.36), 0.25)
			_map.rotation.x = -0.45
		2:
			_sun_n = MeshInstance3D.new()
			var disc := CylinderMesh.new()
			disc.top_radius = 9.0
			disc.bottom_radius = 9.0
			disc.height = 0.2
			disc.radial_segments = 40
			_sun_n.mesh = disc
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.disable_fog = true
			mat.albedo_color = Color(0.86, 0.60, 0.44)
			_sun_n.material_override = mat
			_sun_n.visible = false
			_root.add_child(_sun_n)
		_:
			return true
	_build += 1
	return false


func _send_home() -> void:
	super()
	_who = {}
	_list = []
	_map = null
	_mark = null
	_line_n = null
	_sun_n = null
	_sleeps = false
	_sits = false
	_sorry = -1.0
	_aside = 0.0
	_mind_the_smoke()


# --- for good ----------------------------------------------------------------------------------------------------------

func _mind_the_scale() -> void:
	var far := _flat(SCALE)
	if state == CLOSED and far < 110.0 and _mark == null:
		# (Read on a worker first: he was struck, and all that had been read for him with it.)
		var path := GameProps.DIR + "dr_scale.glb"
		if _scale_file == null:
			if not _asked:
				_asked = true
				ReaderScript.ask(path)
			if ReaderScript.status(path) == ReaderScript.NEXT:
				return
			_scale_file = ReaderScript.take(path)
		_new_root()
		_mark = _put(&"dr_scale", _g(SCALE), 0.5)
		_solid(SCALE, Vector3(1.6, 2.4, 0.6))
		thin_smoke()
	elif _mark != null and far > 130.0:
		_root.queue_free()
		_root = null
		_mark = null
		_line_n = null


## Kept: one of these files, and where the pipe is. Neither ever changes.
var _scale_file: Resource
var _asked := false
var _roof := Vector3.INF


func roof() -> Vector3:
	if not _roof.is_finite():
		_roof = _find_roof()
	return _roof


func _find_roof() -> Vector3:
	var back := ranch.get("_sunny_back") as Node3D if ranch != null else null
	if back == null:
		return _g(Vector2(-86, 8), 6.0)
	# (The stovepipe over the door with the sun.)
	for n: MeshInstance3D in ranch.find_children("Pipe", "MeshInstance3D", true, false):
		var box := n.global_transform * n.get_aabb()
		if box.get_center().distance_to(back.global_position) < 16.0:
			return Vector3(box.get_center().x, box.end.y + 0.2, box.get_center().z)
	var p := back.global_transform * Vector3(3.4, 0, 4.1)
	return Vector3(p.x, _g(Vector2(p.x, p.z)).y + 8.2, p.z)


func thin_smoke() -> void:
	if _line_n != null:
		return
	_line_n = Smoke.breath()
	_root.add_child(_line_n)
	_line_n.set_meta(&"at", roof())
	set_process(true)


# --- the film -----------------------------------------------------------------------------------------------------------

func line(who: Variant, text: String) -> void:
	if is_instance_valid(who):
		(who as StageActor).speak("%s/dragon" % (who as StageActor).id, text, _cin())


func he_says(text: String) -> void:
	_cin().line(text, RAT)


func _film(shots: Array, _with_you := false) -> bool:
	var hidden := StageActor.clear_set(ranch, _g(STANDS), 21.0)
	_dip(true)
	_film_on = true
	var out: bool = await _cin().play(shots, {"freeze": [player], "host": ranch})
	_film_on = false
	player.visible = true
	StageActor.restore_set(hidden)
	_dip(false)
	return out


func _begin() -> void:
	state = BUSY
	set_process(true)
	_story().call("set_flag", "dragon_met")
	var shots := _morning_film()
	shots.append(dp.shot_of(dp.start_way, 48.0))
	shots.append_array(_before_the_cave())
	shots.append(dp.shot_of(dp.start_snore, 56.0))
	shots.append_array(_they_try())
	shots.append(dp.shot_of(dp.start_fight, 66.0))
	shots.append_array(_over_the_edge())
	shots.append(dp.shot_of(dp.start_climb, 62.0))
	shots.append_array(_how_dare_you())
	shots.append_array(_he_goes())
	await _film(shots)
	if not is_inside_tree():
		return
	dp.quit_part()
	_story().call("set_flag", "dragon_done")
	if pay.is_valid():
		pay.call(R_PAY)
	_dim(0.0)
	_send_home()
	_stand_player(_g(STANDS + Vector2(3.5, 5.0)), _g(SCALE))


func _hide_all() -> void:
	for id: StringName in _who:
		if is_instance_valid(_who[id]):
			var a := _who[id] as StageActor
			a.stop()
			a.visible = false
	if is_instance_valid(_map):
		_map.visible = false
	player.visible = false


func _pose(who: Variant, at: Vector3, to: Vector3, face_ := &"neutral", clip_ := &"idle") -> void:
	if not is_instance_valid(who):
		return
	var a := who as StageActor
	a.visible = true
	a.stop()
	a.rotation = Vector3.ZERO
	a.global_position = at
	for sp_: Node in a.find_children("*", "SpringBoneSimulator3D", true, false):
		sp_.call("reset")
	a.face(to)
	a.clip(clip_, 0.0)
	a.express(face_, 0.0)


func _morning_film() -> Array:
	var lead := guide()
	var shy := _shy()
	var up := _g(STANDS)
	var shots: Array = [
		# The town, and what lies over it.
		_wide(up + Vector3(4.2, 1.5, 8.6), up + Vector3(3.6, 1.7, 7.6), up + Vector3(-5, 13.0, -30), 3.6, 62.0, func() -> void:
			player.visible = false
			dp.ash_at(up + Vector3(2, 4, 1))
			_sun_n.visible = true
			_sun_n.global_position = up + Vector3(-58, 66, -120)
			_sun_n.rotation = Vector3(PI * 0.5, 0, 0)
			dp.hall("snore", -8.0)),
		_wide(up + Vector3(1.7, 1.5, 4.6), up + Vector3(1.5, 1.5, 3.9), up + Vector3(0.4, 1.25, 0), 3.4, 42.0, func() -> void:
			dp.ash_at(up + Vector3(0, 3, 1.5))
			lead.express(&"determined", 0.0)
			if lead.id == &"twilight":
				_map.global_position = _g(STANDS + Vector2(0.95, 0.75), 1.15)
				_map.rotation.x = -0.2
				HornGlow.cast(lead, 3.2, [_map])
			line(lead, "It's a dragon. It's SNORING.")),
	]
	if shy != null and shy != lead:
		shots.append(_close(func() -> StageActor: return shy, Vector3(0.5, 0.05, 2.1), 3.6, 38.0, func() -> void:
			shy.express(&"shy", 0.0)
			line(shy, "I'll stay and... guard the grass."), 0.0))
	return shots


## A cut to another part of it, clean.
func _cut() -> void:
	_cin().call("_bars", 1.0)
	dp.quit_part()
	_cin().line("")
	_hide_all()


func _before_the_cave() -> Array:
	return [
		# How large the hole is, and who stands before it.
		_wide(DragonPlay.m(DragonPlay.MID_X + 6, 22, 0.9), DragonPlay.m(DragonPlay.MID_X + 4, 18.5, 1.0), DragonPlay.h(0, -14, 5.2), 3.2, 66.0, func() -> void:
			_cut()
			dp.sleep_him()
			_sleeps = true
			_wind = 0.6
			dp.hall("snore", 0.0)
			var i := 0
			for id: StringName in _who:
				_pose(_who[id], DragonPlay.m(DragonPlay.MID_X - 4 + 1.6 * i, 14.0 + 0.8 * (i % 2)), DragonPlay.h(0, -12), &"worried")
				i += 1
			player.visible = true
			_stand_player(DragonPlay.m(DragonPlay.MID_X, 11.5), DragonPlay.h(0, -12))),
	]


## Quick, and each in her own way. Whoever is not here any more is not in it.
func _they_try() -> Array:
	var X := DragonPlay.MID_X
	var at := DragonPlay.by_beak
	var nose := at.call(0.0, 0.0, 6.0) as Vector3
	var shots: Array = []
	var asleep := func(lid_: float) -> void:
		_cut()
		dp.sleep_him()
		dp.him.lids = lid_
		dp.him.stand(&"sleep")
		_sleeps = lid_ >= 1.0
	var tw := _who.get(&"twilight") as StageActor
	if tw != null:
		# He lets it out.
		shots.append(_wide(at.call(3.5, 10.5, 1.9), at.call(3.2, 9.6, 1.8), at.call(0.2, 0.0, 3.1), 3.4, 54.0, func() -> void:
			asleep.call(1.0)
			_pose(tw, at.call(4.2, 1.0), nose, &"determined")
			_wind = 0.3
			line(tw, "Excuse me? Mr. Dragon?")
			_later(1.7, func() -> void:
				_cin().line("")
				tw.express(&"wince", 0.05)
				tw.clip(&"struggle")
				tw.glide([at.call(8.0, 2.0)], 1.4))))
	# By his cheek: his eye is as large as her head.
	var ra := _who.get(&"rarity") as StageActor
	if ra != null:
		shots.append(_wide(at.call(-6.2, 15.4, 1.7), at.call(-6.6, 14.6, 1.7), at.call(-8.2, 3.0, 3.6), 3.0, 46.0, func() -> void:
			asleep.call(0.55)
			_pose(ra, at.call(-6.6, 9.4), at.call(-3.0, 16.0), &"coy")
			dp.him.eyes_at = ra.face_point()
			line(ra, "What handsome SCALES!")
			_later(1.9, func() -> void:
				_cin().line("")
				dp.him.lids = 1.0
				ra.express(&"deadpan", 0.05))))
	var pk := _who.get(&"pinkiepie") as StageActor
	if pk != null:
		shots.append(_wide(at.call(-7.4, 14.6, 1.6), at.call(-7.5, 13.9, 1.6), at.call(-8.4, 3.0, 3.4), 3.0, 44.0, func() -> void:
			asleep.call(0.72)
			_pose(pk, at.call(-7.0, 9.2), at.call(-6.0, 16.0), &"grin")
			dp.him.eyes_at = pk.face_point()
			_dress(pk)
			for k in 3:
				_later(0.35 + 0.45 * k, func() -> void:
					dp.snd("squeak", pk.global_position, 2.0, 1.0 + 0.1 * k)
					pk.squash())
			_later(2.2, func() -> void: pk.express(&"deadpan", 0.05))))
	# And that was one too many.
	var da := _who.get(&"rainbowdash") as StageActor
	shots.append(_wide(at.call(-1.0, 15.0, 3.4), at.call(-1.4, 14.2, 3.6), at.call(-4.0, 0.0, 5.0), 3.0, 52.0, func() -> void:
		asleep.call(0.98)
		for n in get_tree().get_nodes_in_group(&"dragon_worn"):
			n.queue_free()
		var hits := func() -> void:
			dp.snd("bonk", nose, 4.0)
			_cin().kick(0.16)
			dp.him.head_off = Vector3(0, 0.5, -0.7)
			dp.him.haste = 12.0
		if da != null:
			_pose(da, at.call(15.0, 4.0, 9.0), nose, &"angry", &"gallop")
			line(da, "Get! OUT!")
			da.glide([at.call(0.6, 0.3, 5.2)], 0.95)
			_later(1.0, func() -> void: da.glide([at.call(3.6, 1.6, 4.4)], 0.4))
		else:
			player.visible = true
			_stand_player(at.call(1.6, 0.0), nose)
		_later(0.95, hits)
		_later(1.5, func() -> void:
			_cin().line("")
			dp.him.lids = 0.0
			dp.him.brow = 1.0
			dp.him.eyes_at = at.call(4.0, 1.6, 4.6)
			dp.him.snarl = 0.7
			dp.snd("growl", nose, 3.0, 0.8))))
	if da != null:
		shots.append(_close(func() -> StageActor: return da, Vector3(0.9, 0.0, 2.0), 1.7, 38.0, func() -> void:
			da.stop()
			da.clip(&"idle")
			da.express(&"grin", 0.0)
			line(da, "Heh. Sorry."), 0.0))
	# Up, and up.
	shots.append(_wide(DragonPlay.m(X + 5, 12.0, 1.2), DragonPlay.m(X + 4, 15.0, 1.0), DragonPlay.h(0, -9.0, 9.6), 3.2, 74.0, func() -> void:
		_cut()
		_sleeps = false
		player.visible = true
		_stand_player(DragonPlay.m(X + 1.0, 5.0), DragonPlay.h(0, -9))
		dp.up_him()
		dp.him.brow = 1.0
		dp.him.look_at_ = DragonPlay.m(X, 14, 3)
		dp.him.eyes_at = DragonPlay.m(X, 9, 1)
		dp.him.stand(&"low")
		dp.him.haste = 2.4
		dp.him.pose = &"rage"
		_later(1.0, func() -> void:
			dp.him.jaw = 1.0
			dp.snd("roar", dp.him.mouth(), 6.0)
			_cin().kick(0.30))
		_later(2.7, func() -> void: dp.him.jaw = 0.2)))
	return shots


func _dress(pk: StageActor) -> void:
	for x: Array in [[&"dr_present", Vector3(0, 0.62, 0.0), 1.0], [&"dr_chicken", Vector3(0.42, 1.05, 0.55), 0.8]]:
		var n := GameProps.make(x[0])
		pk.add_child(n)
		n.position = x[1]
		n.scale = Vector3.ONE * float(x[2])
		n.add_to_group(&"dragon_worn")


func _over_the_edge() -> Array:
	var X := DragonPlay.MID_X
	return [
		_wide(DragonPlay.m(X + 9.0, 38, -3.0), DragonPlay.m(X + 8.0, 36, -8.0), DragonPlay.h(0, 8.4, 0.5), 2.2, 60.0, func() -> void:
			_cut()
			dp.turn_him()
			player.visible = true
			var vis := player.get_node_or_null(^"Visuals") as Node3D
			player.global_position = DragonPlay.m(X, 15.0, 3.0)
			var tw := _root.create_tween()
			tw.tween_property(player, "global_position", DragonPlay.m(X + 0.6, 25.5, 2.0), 0.55)
			tw.tween_property(player, "global_position", DragonPlay.m(X + 0.6, 24.6, -26.0), 1.25).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			if vis != null:
				var t2 := _root.create_tween()
				t2.tween_property(vis, "rotation:x", TAU * 2.0, 1.8)
				t2.tween_callback(func() -> void: vis.rotation.x = 0.0)
			dp.snd("whip", player.global_position, 2.0, 0.6)),
	]


# --- how dare you ----------------------------------------------------------------------------------------------------------

## A place by his head, in his own measure.
func _by(p: Vector3) -> Vector3:
	return dp.him.head_now() * p


func _face_shot(from: Vector3, to: Vector3, look: Vector3, secs: float, fov: float, on: Callable) -> Dictionary:
	return {"time": secs, "fov": fov, "sets": false, "as_framed": true, "dof_amount": 0.0, "from": DragonPlay.h(0, 0), "look": DragonPlay.h(0, 0), "setup": func() -> Dictionary:
			return {"from": _by(from), "to": _by(to), "look": _by(look)},
		"call": on}


func _how_dare_you() -> Array:
	var shy := _shy()
	var X := DragonPlay.MID_X
	var B := DragonPlay.BEFORE
	var shots: Array = [
		# You, on the end of his nose. He has to squint to see you.
		_wide(DragonPlay.m(X + 7.0, 11.0, 9.6), DragonPlay.m(X + 6.0, 10.0, 9.4), DragonPlay.m(X, -7.0, 8.2), 2.4, 52.0, func() -> void:
			_cut()
			dp.face_him()
			player.visible = true
			var on := (dp.him.on_back(4.4, 0.0) as Transform3D).orthonormalized()
			_stand_player(on.origin, _by(Vector3.ZERO))
			dp.him.eyes_at = on.origin + Vector3(0, 0.8, 0)
			_later(1.0, func() -> void:
				dp.him.jaw = 0.85
				dp.snd("growl", dp.him.mouth(), 4.0, 0.7))),
	]
	if shy == null:
		shots.append(dp.shot_of(dp.start_stare, 52.0))
	else:
		shots.append_array([
			_close(func() -> StageActor:
					_pose(shy, DragonPlay.m(B.x + 6.0, B.y + 3.0), DragonPlay.h(0, -4, 3), &"scared")
					player.visible = false
					return shy, Vector3(0.6, 0.05, 1.9), 2.2, 36.0, func() -> void:
				_later(0.9, func() -> void: shy.express(&"angry", 0.05)), 0.0),
			# All of his face, and her before his eye.
			_face_shot(Vector3(2.2, 1.5, 8.6), Vector3(1.9, 1.4, 7.6), Vector3(0.1, 0.55, 2.2), 2.6, 50.0, func() -> void:
				dp.him.jaw = 0.0
				_sits = true
				shy.stop()
				shy.clip(&"idle", 0.0)
				shy.express(&"angry", 0.0)
				dp.snd("whip", _by(Vector3(0, 1, 4)), 0.0)
				line(shy, "How DARE you!")),
			_face_shot(Vector3(4.1, 1.05, 5.0), Vector3(3.6, 1.0, 4.7), Vector3(0.42, 0.78, 2.75), 3.2, 44.0, func() -> void:
				_aside = -0.75
				line(shy, "Big is no reason to be a BULLY!")
				_cin().kick(0.04)),
			_face_shot(Vector3(2.9, 1.5, 6.4), Vector3(2.4, 1.3, 5.8), Vector3(0, 0.62, 2.0), 3.2, 46.0, func() -> void:
				_sorry = 0.25
				line(shy, "You do NOT! HURT! MY! FRIENDS!")
				for k in 3:
					_later(0.5 + 0.55 * k, func() -> void: _cin().kick(0.07))),
			_face_shot(Vector3(-2.2, 0.6, 7.4), Vector3(-1.9, 0.6, 6.9), Vector3(0, 0.45, 2.0), 3.2, 48.0, func() -> void:
				_sorry = 0.80
				_aside = 0.6
				shy.express(&"determined", 0.1)
				dp.snd("yip", dp.him.mouth(), 0.0, 0.6)
				he_says("But that rainbow one KICKED me." if _who.has(&"rainbowdash") else "But that one KICKED me.")),
			_face_shot(Vector3(-2.3, 1.5, 4.9), Vector3(-2.0, 1.45, 4.6), Vector3(0, 1.2, 3.5), 2.6, 36.0, func() -> void:
				_aside = 1.0
				shy.express(&"neutral", 0.2)
				line(shy, "And I'm very sorry about that.")),
		])
	# One tear, as large as she is.
	shots.append(_face_shot(Vector3(2.6, 0.5, 4.6), Vector3(2.4, 0.4, 4.2), Vector3(0.75, 0.25, 1.9), 3.4, 44.0, func() -> void:
		_cin().call("_bars", 1.0)
		dp.quit_part()
		_cin().line("")
		player.visible = false
		_sorry = 1.0
		dp.him.lows = 0.7
		_tear()
		if shy != null:
			_later(1.5, func() -> void: line(shy, "There, there."))))
	return shots


func _tear() -> void:
	var n := MeshInstance3D.new()
	n.mesh = Smoke.ball()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.55, 0.88, 1.0)
	n.material_override = mat
	_root.add_child(n)
	n.scale = Vector3.ONE * 0.10
	var a := _by(Vector3(1.06, 0.02, 2.36))
	n.global_position = a
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector3(0.50, 0.66, 0.50), 1.4)
	tw.tween_property(n, "global_position", a + Vector3(0.2, -8.0, 0.4), 1.1).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func() -> void:
		dp.snd("tear", a, 0.0)
		n.visible = false)


# --- he goes, and what is left ---------------------------------------------------------------------------------------------

func _he_goes() -> Array:
	var up := _g(STANDS)
	var lead := guide()
	var shy := _shy()
	var bed := DragonPlay.h(0, -19.4, 1.4)
	var top := roof()
	return [
		# Nopony is in the cave now. He had been comfortable.
		_wide(bed + Vector3(3.0, 11.0, 24.0), bed + Vector3(1.0, 10.0, 15.0), bed + Vector3(0, -0.5, 0), 3.8, 46.0, func() -> void:
			_cut()
			_sits = false
			_sorry = -1.0
			dp.him.visible = false
			dp.snd("flap", DragonPlay.h(0, 0, 6), 2.0)
			_later(0.7, func() -> void: dp.snd("flap", DragonPlay.h(0, 6, 9), -2.0))
			_later(1.0, func() -> void: SceneSound.play(ranch, &"acres_tune", -9.0))),
		# From below: all of him, over all of the town.
		_wide(up + Vector3(2.2, 1.4, 7.7), up + Vector3(2.1, 1.5, 7.1), up + Vector3(-4, 13.0, -14), 5.4, 74.0, func() -> void:
			_crowd(up + Vector3(0, 0, 9))
			_flies(up)),
		_wide(up + Vector3(1.0, 1.5, 5.6), up + Vector3(0.7, 1.45, 4.7), up + Vector3(0, 1.15, 0), 3.2, 46.0, func() -> void:
			dp.him.visible = false
			_all_round()
			line(lead, "You DID it!" if shy != null else "He's GONE!")),
		# One line of it still stands. She is the only one who looks that way.
		{"time": 4.8, "fov": 48.0, "sets": false, "as_framed": true, "dof_amount": 0.0, "from": up, "look": up, "setup": func() -> Dictionary:
				thin_smoke()
				_line_n.stood(top)
				var way := ((top - up) * Vector3(1, 0, 1)).normalized()
				var side := way.cross(Vector3.UP)
				var at := _g(Vector2(up.x + way.x * 6.0, up.z + way.z * 6.0))
				# (The rest of them are behind the lens; they are still at it.)
				if shy != null:
					_pose(shy, at + side * 0.9, at + way * 9.0, &"worried")
				else:
					player.visible = true
					_stand_player(at + side * 0.9, at + way * 9.0)
				var from := at - way * 5.6 + side * 0.2 + Vector3(0, 1.0, 0)
				return {"from": from, "to": from + way * 1.1, "look": Vector3(top.x, top.y - 0.6, top.z) + side * 1.0},
			"call": func() -> void: _cin().line("")},
	]


## Everypony on the meadow, looking up at where he was.
func _crowd(to: Vector3) -> void:
	var i := 0
	for id: StringName in _who:
		var p := STANDS + Vector2(-3.6 + 1.7 * i, 0.9 * (i % 2))
		_pose(_who[id], _g(p), to + Vector3(-3.0 + 1.7 * i, 0, 0), &"oh")
		i += 1


## All of them round her, as near as they get, and one off her feet for joy. (Round you, if she is not here.)
func _all_round() -> void:
	var shy := _shy()
	var up := _g(STANDS)
	if shy != null:
		_pose(shy, up, up + Vector3(0.5, 0, 5), &"coy")
	else:
		player.visible = true
		_stand_player(up, up + Vector3(0.5, 0, 5))
	var i := 0
	for id: StringName in _who:
		if id == SHY:
			continue
		var p: Vector2 = [Vector2(-0.95, 0.25), Vector2(1.0, 0.2), Vector2(-0.75, -0.95), Vector2(0.8, -1.0), Vector2(1.85, -0.5)][i % 5]
		_pose(_who[id], _g(STANDS + p), up + Vector3(0, 0, 0.35), &"happy", &"rear" if id == &"pinkiepie" else &"idle")
		i += 1


func _flies(up: Vector3) -> void:
	var him: Node3D = dp.him
	him.visible = true
	dp._calm(PI + 0.22)
	him.flap = 1.0
	him.brow = -0.6
	him.global_position = up + Vector3(16, 34, 66)
	him.stand(&"fly")
	var tw := _root.create_tween()
	tw.tween_property(him, "global_position", up + Vector3(-34, 62, -190), 5.4)
	for k in 4:
		_later(0.3 + 1.1 * k, func() -> void: dp.snd("flap", him.global_position, 3.0 - k))
	_blown = true
	if _lid != null:
		var t2 := _lid.create_tween()
		t2.tween_property(_lid, "there", 0.0, 6.0)
	_sun_n.visible = false
	if is_instance_valid(dp.ash):
		dp.ash.visible = false
