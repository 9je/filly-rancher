extends Node3D
## THE SONIC RAINBOOM (docs/SHOW_MOMENTS.md 5; the show's season 1). A story you act in, from Day 17: behind your house, and
## then a long way over it.
##
## It is the Best Young Flyer day and Rainbow Dash will not go up there by herself. You ride on her back. Over Cloudsdale
## Rarity stands against the sun in wings of gossamer and dew; they burn, and down she goes, and the three Wonderbolts who go
## after her are knocked out by her hooves. The dive is yours (world/rainboom_play.gd).
## Then the ring goes out over the valley, and for a minute NOTHING IS GRAY.
## AFTER  Color goes where color goes: over the grass to the pump by Sunny Acres. It has never looked so well.
## STAYS  The flowers where you pulled up are every color, and all of them lean toward the pump. It has pink cheeks and
##        something on its lip. The crown is on Dash's cloud.
## If you sent Dash: there is her rainbow, and you hold on to it, and nopony is in front of you. The crown lies on an empty
## cloud. If you sent Rarity: Sweetie Belle, in her sister's wings.
##
## State is in the story: flags boom_met, boom_done (the ring has gone out), boom_drunk (and it has been drunk).

const GameProps := preload("res://world/game_props.gd")
const GroundCue := preload("res://world/ground_cue.gd")
const PlayScript := preload("res://world/rainboom_play.gd")
const PlacedScript := preload("res://systems/placed.gd")
const WorldStateScript := preload("res://systems/world_state.gd")
const SND := "res://assets/audio/scenes/rainboom/"

const HER := &"rainbowdash"
const FIRST_DAY := 16
const PAY := 180
const CLEAN := 60
## By her cloud (world/rainbow_run.gd), on the side you come from.
const SPOT := Vector2(-86.6, -38.9)
const CAST_FROM := 60.0
const CAST_TILL := 90.0
const REACH := 3.4
## The stands, behind where the dive begins (city's measure).
const RING_R := 24.0
const GLOW := 55.0
## Farther than the valley goes.
const ALL := 420.0

enum { CLOSED, WAIT, BUSY, GLOWS, HOME }

var ranch: Node3D
var player: CharacterBody3D
var ground_fn: Callable
var pay := Callable()
var state := CLOSED
var her: StageActor
var play: Node3D
## x, z of the ring's middle, how far, how much.
var ring := Vector4.ZERO

var _day := -1
var _phase := -1
var _alone := false
var _root: Node3D
var _stand: Node3D
var _stand_steps: Array[Callable] = []
var _shy: StageActor
var _cast := {}
var _met_now := false
var _filming := false
var _up := false
var _glow := 0.0
var _ring_tween: Tween
var _veil: CanvasLayer
var _flowers: Node3D
var _dipped := false
var _lent := false


func setup(ranch_: Node3D, player_: CharacterBody3D, ground_: Callable) -> void:
	name = "RainboomDay"
	ranch = ranch_
	player = player_
	ground_fn = ground_
	play = PlayScript.new()
	add_child(play)
	play.call("setup", self, ranch, player, ground_)
	set_process(false)


# --- what is remembered -------------------------------------------------------------------------------------

func _story() -> Object:
	var gs: Object = ranch.get("_game_state")
	return gs.get("story") if gs != null else null


func _flag(id: String) -> bool:
	return _story() != null and bool(_story().call("has_flag", id))


func _set_flag(id: String) -> void:
	_story().call("set_flag", id)


func done() -> bool:
	return _flag("boom_done")


func _is_sent(id: StringName) -> bool:
	var ids: Array = ranch.call("_delivered_named_ids") if ranch.has_method("_delivered_named_ids") else []
	return ids.any(func(s: Variant) -> bool: return StringName(str(s)) == id)


func sent_off() -> bool:
	return _is_sent(HER)


func _first(of: Array, n := 1) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in of:
		if out.size() < n and not _is_sent(id) and not _cast.values().has(id):
			out.append(id)
	return out


## Who is in it today. Nopony you sent.
func cast() -> Dictionary:
	if _cast.is_empty():
		_cast["dash"] = &"" if sent_off() else HER
		var f := _first([&"rarity", &"sweetiebelle"])
		_cast["faller"] = f[0] if not f.is_empty() else &""
		var s := _first([&"fluttershy"])
		_cast["shy"] = s[0] if not s.is_empty() else &""
		_cast["bolts"] = _first([&"spitfire", &"soarin", &"cloudchaser", &"flitter", &"lightningdust"], 3)
	return _cast


# --- places -----------------------------------------------------------------------------------------------------

func _g(at: Vector2, up := 0.0) -> Vector3:
	return Vector3(at.x, float(ground_fn.call(at.x, at.y)) + up, at.y)


func here() -> Vector3:
	return _g(SPOT)


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _city() -> Node3D:
	return ranch.call("cloudsdale") if ranch.has_method("cloudsdale") else null


## In the city's own measure.
func up_there(p: Vector3) -> Vector3:
	return _city().call("at", p) if _city() != null else Vector3(3600, 400, 0) + p


## The middle of the ring of stands.
func _bowl(up := 0.0) -> Vector3:
	return up_there(PlayScript.START - PlayScript.HEAD * 34.0) + Vector3(0, up, 0)


func _open() -> bool:
	return _day >= FIRST_DAY and _phase == WorldStateScript.Phase.DAY


func _free() -> bool:
	if player == null or Cinematic.is_playing() or not player.is_on_floor():
		return false
	return not ranch.has_method("_free_for_the_end") or bool(ranch.call("_free_for_the_end"))


# --- the clock's word, a few times a second ----------------------------------------------------------------------------

func tick(phase: int, day: int) -> void:
	_phase = phase
	_day = day
	if _story() == null or player == null or state == BUSY or state == GLOWS:
		return
	var far := _flat(player.global_position, here())
	if done():
		# (A game put away while the color was out: it has been drunk by now.)
		if not _flag("boom_drunk"):
			_set_flag("boom_drunk")
		if state == CLOSED and _flat(player.global_position, _g(PlayScript.DOWN)) < 110.0:
			_flowers_up()
			state = HOME
		elif state == HOME and _flat(player.global_position, _g(PlayScript.DOWN)) > 140.0:
			_send_home()
		return
	if state == CLOSED:
		_alone = sent_off()
		if _open() and far < CAST_FROM and _lend(true) and (_alone or StageActor.may_stand(HER)):
			_lay()
	elif not _open() or far > CAST_TILL:
		_send_home()
	elif state == WAIT:
		if far < 40.0:
			set_process(true)
		if not _met_now and far < 7.5 and _free():
			_meet()


## Rainbow Dash asleep over the track is the same pony: that story lets go of her for the day (world/rainbow_run.gd).
func _lend(on: bool) -> bool:
	if _lent == on:
		return true
	_lent = on
	var run: Node3D = ranch.call("rainbow_run") if ranch.has_method("rainbow_run") else null
	if run != null:
		run.set("lent", on)
		return not on
	return true


func _lay() -> void:
	_root = Node3D.new()
	_root.name = "Set"
	add_child(_root)
	if _alone:
		# Her rainbow, by itself, down from an empty cloud to the grass.
		var r := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(5.4, 1.1)
		r.mesh = q
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/rainbow.gdshader")
		r.material_override = m
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_root.add_child(r)
		r.global_position = here() + Vector3(0, 1.7, -1.2)
		r.rotation = Vector3(-0.5, 0.3, 0.72)
	else:
		her = StageActor.spawn(_root, HER, here())
		her.acting.coat_override = Color(0.47, 0.76, 0.95)
		her.acting.painted_lid = false
		her.only_one()
		her.face(player.global_position)
		her.clip(&"cower")
		her.express(&"worried", 0.0)
	state = WAIT


func _send_home() -> void:
	state = CLOSED
	_met_now = false
	her = null
	_cast.clear()
	_lend(false)
	play.call("strike")
	_stand_steps.clear()
	for n: Variant in [_root, _stand, _flowers]:
		if is_instance_valid(n):
			(n as Node).queue_free()
	_root = null
	_stand = null
	_flowers = null
	_shy = null


## Everything the film needs goes up while you come across the yard, a thing a turn.
func _get_ready() -> bool:
	var city := _city()
	if city != null:
		city.call("_begin")
	if _stand == null and city != null:
		_stand = Node3D.new()
		_stand.name = "Cloudiseum"
		(city.get("_root") as Node3D).add_child(_stand)
		_stand.position = PlayScript.START - PlayScript.HEAD * 34.0
		_stand.rotation.y = atan2(PlayScript.HEAD.x, PlayScript.HEAD.z)
		_stand_steps.assign([_stand_ring, _stand_arches, _stand_flags, _stand_crowd.bind(0), _stand_crowd.bind(1), _stand_crowd.bind(2), _stand_crowd.bind(3), _stand_shy])
		return false
	if not _stand_steps.is_empty():
		if _stand_steps.size() == 1 and cast().shy != &"" and not StageActor.may_stand(cast().shy):
			return false
		(_stand_steps.pop_front() as Callable).call()
		return false
	return bool(play.call("ready_up"))


func _many(src: Node3D, xfs: Array) -> void:
	for mi: MeshInstance3D in src.find_children("*", "MeshInstance3D", true, false):
		if mi.name == "Hit":
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		# (Its own look goes with the mesh when it is of more than one.)
		var mesh := mi.mesh.duplicate() as Mesh
		for i in mesh.get_surface_count():
			mesh.surface_set_material(i, mi.get_active_material(i))
		mm.mesh = mesh
		mm.instance_count = xfs.size()
		for i in xfs.size():
			mm.set_instance_transform(i, xfs[i])
		PlacedScript.keep(mm, xfs)
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(_stand if _flowers == null else _flowers).add_child(n)
	src.free()


## Round the bowl: `a` degrees, 0 where the dive goes; facing in.
static func _round(a: float, r: float, up: float, s := 1.0) -> Transform3D:
	var w := deg_to_rad(a)
	return Transform3D(Basis(Vector3.UP, w + PI).scaled(Vector3.ONE * s), Vector3(sin(w) * r, up, cos(w) * r))


func _stand_ring() -> void:
	var xfs := []
	for i in 9:
		xfs.append(_round(52.0 + i * 32.0, RING_R, -0.4, 1.0))
	# And one to go from.
	xfs.append(_round(0.0, RING_R + 1.5, -0.4, 0.62))
	_many(GameProps.make_cloud(&"cl_dock"), xfs)
	_many(GameProps.make_cloud(&"cl_bank_a"), [Transform3D(Basis().scaled(Vector3(0.55, 0.4, 0.55)), Vector3(0, -17, -6))])


func _stand_arches() -> void:
	var xfs := []
	for i in 9:
		xfs.append(_round(52.0 + i * 32.0, RING_R + 6.4, -0.3, 1.15))
	_many(GameProps.make_cloud(&"cl_arch"), xfs)


func _stand_flags() -> void:
	var xfs := []
	for i in 8:
		xfs.append(_round(68.0 + i * 32.0, RING_R + 4.0, -0.2, 1.1))
	xfs.append(_round(9.0, RING_R + 3.0, -0.3, 0.9))
	xfs.append(_round(-9.0, RING_R + 3.0, -0.3, 0.9))
	_many(GameProps.make_cloud(&"cl_flag"), xfs)


func _stand_crowd(of: int) -> void:
	var n := GameProps.make(&"rb_fan")
	GameProps.tint(n, [Color("8fc7ee"), Color("f7b6c8"), Color("f5dd8a"), Color("a9e0b6")][of])
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + of
	var xfs := []
	for i in 22:
		var row := i % 3
		xfs.append(_round(44.0 + (i * 4 + of) * 3.1 + rng.randf_range(-0.8, 0.8), RING_R - 4.5 + 2.3 * row, 0.1 + 0.95 * row, rng.randf_range(1.0, 1.25)))
	_many(n, xfs)


func _stand_shy() -> void:
	if cast().shy == &"":
		return
	_shy = StageActor.spawn(_stand, cast().shy, up_there(Vector3.ZERO))
	_shy.global_position = _stand.global_transform * Vector3(3.0, 0.0, RING_R + 0.5)
	_shy.express(&"shy", 0.0)
	_shy.clip(&"sit")


# --- the story -----------------------------------------------------------------------------------------------------

func _meet() -> void:
	_met_now = true
	_set_flag("boom_met")
	if _alone:
		return
	state = BUSY
	her.face(player.global_position)
	var f := her.face_point()
	var b := Basis(Vector3.UP, her.rotation.y + PI)
	await Cinematic.shared(get_tree()).play([
		{"from": f + b * Vector3(0.6, 0.1, 2.3), "to": f + b * Vector3(0.5, 0.05, 1.8), "look": f, "time": 3.4, "fov": 40.0, "call": func() -> void:
			say(her, "today", "Best Young Flyer is TODAY!")},
		{"from": f + b * Vector3(-0.8, 0.35, 2.3), "look": f + Vector3(0, 0.36, 0), "time": 2.6, "fov": 40.0, "call": func() -> void:
			her.clip(&"idle")
			her.express(&"cocky", 0.15)
			say(her, "coming", "You're coming. Get on!")},
	], {"freeze": [player], "host": ranch})
	if is_instance_valid(her):
		her.clip(&"idle")
		her.express(&"determined")
	state = WAIT


## What E does here, or "".
func offer(from: Vector3) -> String:
	if state != WAIT or not _met_now or Cinematic.is_playing() or _flat(from, here()) > REACH or not _open():
		return ""
	return "take hold of it" if _alone else "climb on"


func use() -> bool:
	if offer(player.global_position) == "":
		return false
	_go()
	return true


func say(who: Variant, take: String, text: String) -> void:
	if who is StageActor and is_instance_valid(who):
		(who as StageActor).speak("%s/boom_%s" % [(who as StageActor).id, take], text, Cinematic.shared(get_tree()))


func _go() -> void:
	state = BUSY
	_filming = true
	_quiet(true)
	while not _get_ready():
		# (Behind the picture there is nothing to wait for; with one, a body may still be on its way off another thread.)
		if DisplayServer.get_name() != "headless":
			await get_tree().process_frame
	for a: Variant in [play.get("dash"), play.get("faller"), _shy] + (play.get("bolts") as Array):
		if a is StageActor:
			(a as StageActor).only_one()
	if is_instance_valid(_root):
		_root.queue_free()
	_root = null
	her = null
	play.call("hold_you", true)
	var shots := _before()
	shots.append_array(play.call("shots"))
	shots.append_array(_after())
	var skipped: bool = await Cinematic.shared(get_tree()).play(shots, {"freeze": [player], "host": ranch})
	_finish(skipped)


## [her on the mount, one place to another, over `secs`]
func _fly(from: Transform3D, to: Transform3D, secs: float, trans := Tween.TRANS_SINE, ease_ := Tween.EASE_IN) -> void:
	play.call("fly", from)
	(play.get("mount") as Node3D).create_tween().tween_method(func(k: float) -> void:
		play.call("fly", from.interpolate_with(to, k)), 0.0, 1.0, secs).set_trans(trans).set_ease(ease_)


## Where a lens can stand and see her go from `h` to `to`: her own house stood in front of it (2026-12-24).
## (The farmhouse is east and south of the spot: scenes/test/lens_room.gd.)
const WEST := Vector3(-3.4, 0.9, -5.4)
func _clear_spot(h: Vector3, to: Vector3) -> Vector3:
	var space := get_viewport().find_world_3d().direct_space_state
	for a: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.2, -2.2, PI]:
		var off := WEST.rotated(Vector3.UP, a)
		var seen := true
		for p: Vector3 in [h + Vector3(0, 1.2, 0), h.lerp(to, 0.3), h.lerp(to, 0.6), to]:
			var q := PhysicsRayQueryParameters3D.create(p, h + off, 0xffffffff, [player.get_rid()])
			q.hit_from_inside = true
			if not space.intersect_ray(q).is_empty():
				seen = false
				break
		if seen:
			return off
	return WEST


## Toward the sun, as it stands today, but never so high that she is only seen from under.
func _sunward() -> Vector3:
	var sun := ranch.get_node_or_null(^"Sun") as DirectionalLight3D
	var s := sun.global_basis.z if sun != null else Vector3(0.6, 0.5, 0.4)
	var flat := Vector3(s.x, 0, s.z).normalized() if Vector2(s.x, s.z).length() > 0.01 else Vector3(0, 0, 1)
	var up := clampf(asin(clampf(s.normalized().y, -1.0, 1.0)), deg_to_rad(16.0), deg_to_rad(30.0))
	return flat * cos(up) + Vector3.UP * sin(up)


func _before() -> Array:
	var h := here()
	var west := Basis.looking_at(Vector3(-0.75, 0.62, 0.25), Vector3.UP)
	var bolts: Array = play.get("bolts")
	var faller: StageActor = play.get("faller")
	var wings: Node3D = play.get("wings")
	var dash: StageActor = play.get("dash")
	var who: Node3D = faller if faller != null else wings
	var s := _sunward()
	var high := _bowl(15.0)
	var edge := _stand_at(Vector3(0, 0.05, RING_R + 3.5))
	var ahead := Basis.looking_at(PlayScript.HEAD, Vector3.UP)
	var side := PlayScript.HEAD.cross(Vector3.UP)
	var up := _clear_spot(h, h + Vector3(-15, 17, 5))
	return [
		{"from": h + up, "to": h + up * Vector3(0.94, 0.8, 0.94), "look": h + Vector3(0, 1.2, 0), "look_to": h + Vector3(-7.0, 9.0, 2.4), "time": 2.4, "fov": 58.0, "with_you": true, "call": func() -> void:
			if dash != null:
				dash.visible = true
				dash.express(&"grin", 0.0)
			_fly(Transform3D(Basis.looking_at(Vector3(-0.95, 0, 0.3), Vector3.UP), h), Transform3D(west, h + Vector3(-15, 17, 5)), 2.4)
			hall("whoosh", -2.0)
			create_tween().tween_method(whiten, 0.0, 1.0, 0.7).set_delay(1.6)},
		# THE CLOUDISEUM, and Cloudsdale under it.
		{"from": _bowl(17.0) - PlayScript.HEAD * 55.0 + side * 9.0, "to": _bowl(12.0) - PlayScript.HEAD * 47.0 + side * 4.0, "look": _bowl(1.0) + PlayScript.HEAD * 12.0, "time": 3.4, "fov": 62.0, "with_you": true, "dof_amount": 0.0, "call": func() -> void:
			_go_up()
			_fly(Transform3D(ahead, edge), Transform3D(ahead, edge), 0.1)
			create_tween().tween_method(whiten, 1.0, 0.0, 0.8)
			hall("cheer", -2.0)},
	] + ([] if _shy == null else [
		{"time": 2.4, "fov": 34.0, "dof_amount": 0.0, "setup": func() -> Dictionary:
			var f := _shy.face_point()
			var b := Basis(Vector3.UP, _shy.global_rotation.y + PI)
			return {"from": f + b * Vector3(0.35, 0.05, 1.6), "look": f}, "call": func() -> void:
				say(_shy, "yay", "...yay.")},
	]) + [
		# HER, against the sun.
		{"from": high - s * 7.2 + Vector3(0, -0.6, 0), "to": high - s * 5.8 + Vector3(0, -0.2, 0), "look": high + Vector3(0, 0.6, 0), "look_to": high + Vector3(0, 1.15, 0), "time": 4.8, "fov": 46.0, "dof_amount": 0.0, "sets": false, "call": func() -> void:
			who.visible = true
			play.call("burn", 0.0)
			_disc(high + s * 46.0 + Vector3(0, 5.0, 0))
			# (Stood there first: turned from where she had been, she was side on, and her wings a line.)
			who.global_position = high - Vector3(0, 5.0, 0)
			_turn_to(who, high - s * 7.0)
			who.create_tween().tween_property(who, "global_position", high, 3.4).from(high - Vector3(0, 5.0, 0)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			if faller != null:
				faller.clip(&"rear")
				faller.express(&"grin", 0.0)
				if faller.id == &"rarity":
					say(faller, "look", "Look upon me, Equestria, for I am RARITY!")
				else:
					say(faller, "look", "Look at me! I'm just like Rarity!")
			hall("gossamer", -3.0)},
		{"from": high - s.rotated(Vector3.UP, 0.7) * 3.6 + Vector3(0, 1.2, 0), "to": high - s.rotated(Vector3.UP, 0.7) * 3.1 + Vector3(0, 1.3, 0), "look": high + Vector3(0, 1.45, 0), "time": 2.2, "fov": 48.0, "dof_amount": 0.0, "sets": false, "call": func() -> void:
			create_tween().tween_method(func(k: float) -> void: play.call("burn", k), 0.0, 0.62, 2.0)
			if faller != null:
				faller.clip(&"idle")
				faller.express(&"gasp", 0.5)
			hall("burn", 0.0)
			hall("gasp", -3.0)},
		# Down, and three after her.
		{"from": high + Vector3(0, 5.5, 0) - s * 3.5, "look": high, "look_to": high + PlayScript.HEAD * 8.0 - Vector3(0, 34, 0), "time": 1.9, "ease": "out", "fov": 66.0, "dof_amount": 0.0, "sets": false, "call": func() -> void:
			if faller != null:
				faller.clip(&"struggle", 0.05)
			who.create_tween().tween_property(who, "global_position", high + PlayScript.HEAD * 10.0 - Vector3(0, 46, 0), 1.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			for i in bolts.size():
				var b: StageActor = bolts[i]
				b.visible = true
				PlayScript.wing_it(b)
				b.express(&"determined", 0.0)
				var from := high + Vector3([-5.0, 5.0, 0.5][i], 3.0 + i, [2.0, 1.0, -5.0][i])
				b.create_tween().tween_property(b, "global_transform", Transform3D(PlayScript.frame_of(1.3), high + PlayScript.HEAD * 8.0 + Vector3([-2.4, 2.4, 0.0][i], -38.0 + i, 0)), 1.5).from(Transform3D(PlayScript.frame_of(1.0), from)).set_delay(0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			hall("falling", -5.0)
			hall("whoosh", -5.0)},
		{"time": 2.3, "fov": 56.0, "dof_amount": 0.0, "sets": false, "setup": func() -> Dictionary:
			# In the sky a little way off, everything of it hanging still about her: only the air goes by.
			var m := _bowl(-30.0) + PlayScript.HEAD * 20.0
			return {"from": m + side * 8.0 + Vector3(0, 1.5, 0), "to": m + side * 7.0 + Vector3(0, 0.8, 0), "look": m + Vector3(0, 0.8, 0)}, "call": _bonk.bind(who, bolts, side)},
		# And who is left.
		{"time": 2.3, "fov": 50.0, "dof_amount": 0.0, "with_you": true, "sets": false, "setup": func() -> Dictionary:
			var f := edge + Vector3(0, 1.4, 0)
			return {"from": f + PlayScript.HEAD * 3.6 + side * 1.5 + Vector3(0, 0.1, 0), "to": f + PlayScript.HEAD * 3.2 + side * 1.7 - Vector3(0, 0.5, 0), "look": f, "look_to": f + Vector3(0, 0.2, 0)}, "call": func() -> void:
				_fly(Transform3D(ahead, edge), Transform3D(PlayScript.frame_of(0.7), edge + PlayScript.HEAD * 7.0 + Vector3(0, 0.5, 0)), 2.3, Tween.TRANS_EXPO)
				if dash != null:
					dash.express(&"gasp", 0.0)
					dash.create_tween().tween_callback(dash.express.bind(&"determined", 0.12)).set_delay(0.6)
					say(dash, "hold", "Hold on! I'm coming!")},
	]


func _stand_at(p: Vector3) -> Vector3:
	return _stand.global_transform * p if is_instance_valid(_stand) else up_there(PlayScript.START)


static func _turn_to(n: Node3D, p: Vector3) -> void:
	var d := (p - n.global_position) * Vector3(1, 0, 1)
	n.global_basis = Basis(Vector3.UP, atan2(-d.x, -d.z)) if d.length() > 0.01 else Basis.IDENTITY


## The sun behind her, as big as the show has it: a round gold disc and its light all over the sky.
func _disc(at: Vector3) -> void:
	for l: Array in [[78.0, 0.30, Color(1.5, 1.1, 0.5, 0.8)], [40.0, 0.95, Color(1.9, 1.5, 0.5, 1.0)]]:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, l[1], 1.0])
		g.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.width = 256
		t.height = 256
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		# (A mesh of its own: a sprite's color stops at white, and white is gray here.)
		var d := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE * float(l[0])
		d.mesh = q
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.disable_fog = true
		m.albedo_texture = t
		m.albedo_color = l[2]
		m.render_priority = -2 if float(l[0]) > 50.0 else -1
		d.material_override = m
		d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(play.get("fall") as Node3D).get_parent().add_child(d)
		d.global_position = at
		d.create_tween().tween_callback(d.queue_free).set_delay(9.0)


## Her hooves go every way at once, and each of the three comes near one.
func _bonk(who: Node3D, bolts: Array, side: Vector3) -> void:
	var m := _bowl(-30.0) + PlayScript.HEAD * 20.0
	who.create_tween().tween_method(func(k: float) -> void:
		who.global_transform = Transform3D(Basis.from_euler(Vector3(0.9 + 0.5 * sin(k * 9.0), k * 5.0, 0.6 * sin(k * 13.0))), m + Vector3(0, 0.4 * sin(k * 6.0), 0)), 0.0, 1.0, 2.3)
	for i in bolts.size():
		var b: StageActor = bolts[i]
		var w: Vector3 = [Vector3(-0.4, 0.5, 1.0), Vector3(0.3, 0.7, -1.0), Vector3(0.1, 1.2, 0.2)][i % 3]
		var way := (side * w.x + PlayScript.HEAD * w.z + Vector3(0, w.y, 0)).normalized()
		var hit := 0.42 + 0.45 * i
		b.create_tween().tween_method(func(k: float) -> void:
			var t := k * 2.3
			var near := m + way * 1.35
			if t < hit:
				b.global_transform = Transform3D(Basis.looking_at(-way, Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT), near + way * 9.0 * (1.0 - t / hit))
			else:
				var u := t - hit
				b.global_transform = Transform3D(Basis.from_euler(Vector3(u * 5.0, u * 3.0, u * 4.0)), near + way * 3.2 * u + Vector3(0, -1.2 * u * u, 0)), 0.0, 1.0, 2.3)
		b.create_tween().tween_callback(func() -> void:
			b.clip(&"sleep", 0.1)
			b.express(&"dazed", 0.0)
			play.call("_burst", m + way * 1.4, true)
			hall("bonk", -2.0, false, &"", 0.92 + 0.1 * i)).set_delay(hit)


func _after() -> Array:
	var e := _g(PlayScript.UP)
	var way := Vector3(PlayScript.UP.x - PlayScript.DOWN.x, 0, PlayScript.UP.y - PlayScript.DOWN.y).normalized()
	var faller: StageActor = play.get("faller")
	var dash: StageActor = play.get("dash")
	var shots: Array = [
		# The ring, over everything there is.
		{"from": e + Vector3(-14, 30, 26), "to": e + Vector3(-18, 40, 34), "look": e + Vector3(18, 0, -26), "look_to": e + Vector3(40, 0, -30), "time": 4.6, "fov": 66.0, "dof_amount": 0.0, "sets": false, "as_framed": true, "call": _land},
	]
	if faller != null:
		shots.append({"time": 3.0, "fov": 44.0, "with_you": true, "setup": func() -> Dictionary:
			var f := faller.face_point()
			return {"from": f + way * 2.5 + Vector3(0.5, 0.1, 0), "to": f + way * 2.1 + Vector3(0.4, 0.05, 0), "look": f}, "call": func() -> void:
				say(faller, "saved", "Rainbow Dash, you saved my life!" if dash != null else "You saved my life!")})
	if dash != null:
		shots.append({"time": 3.4, "fov": 46.0, "with_you": true, "setup": func() -> Dictionary:
			var f := dash.face_point()
			return {"from": f + way * 2.4 - Vector3(0.4, 0.2, 0), "to": f + way * 2.9 - Vector3(0.6, 0.3, 0), "look": f}, "call": func() -> void:
				dash.express(&"laugh", 0.2)
				dash.clip(&"rear")
				say(dash, "best", "Best! Day! EVER!")})
	else:
		# Nopony to put it on.
		shots.append({"time": 3.0, "fov": 40.0, "from": _crown_at() + Vector3(1.7, 0.75, 2.3), "to": _crown_at() + Vector3(1.4, 0.6, 1.8), "look": _crown_at() + Vector3(0, -0.05, 0), "call": func() -> void:
			var c := GameProps.make(&"rb_crown")
			play.get("fall").get_parent().add_child(c)
			c.global_position = _crown_at()})
	return shots


func _crown_at() -> Vector3:
	return _g(Vector2(-87.4, -42.5), 3.1 + 0.42)


## On the grass, all of them, where she came to a stop.
func _land() -> void:
	play.call("rest")
	var e := _g(PlayScript.UP)
	var way := Vector3(PlayScript.UP.x - PlayScript.DOWN.x, 0, PlayScript.UP.y - PlayScript.DOWN.y).normalized()
	var b := Basis.looking_at(way, Vector3.UP)
	var dash: StageActor = play.get("dash")
	var faller: StageActor = play.get("faller")
	var wings: Node3D = play.get("wings")
	wings.visible = false
	play.call("hold_you", false)
	var put := func(a: StageActor, off: Vector3, clip: StringName, face: StringName) -> void:
		var p := e + b * off
		a.global_transform = Transform3D(b, _g(Vector2(p.x, p.z)))
		a.clip(clip, 0.0)
		a.express(face, 0.0)
	if dash != null:
		_wings_in(dash)
		put.call(dash, Vector3(0, 0, 0), &"idle", &"gasp")
	if faller != null:
		put.call(faller, Vector3(1.25, 0, -0.3), &"idle", &"happy")
	var bolts: Array = play.get("bolts")
	for i in bolts.size():
		_wings_in(bolts[i])
		put.call(bolts[i], Vector3(-2.6 + 1.6 * i, 0, 2.6), &"sit", &"dazed_goofy")
	var you := e + b * Vector3(-1.5, 0, 0.1)
	if ranch.has_method("_place_player"):
		ranch.call("_place_player", _g(Vector2(you.x, you.z), 0.05), atan2(-way.x, -way.z))
	else:
		player.global_position = _g(Vector2(you.x, you.z), 0.05)
	play.call("clip", &"idle", 0.0)


static func _wings_in(a: StageActor) -> void:
	PonyWings.set_spread(a.body, false)
	for m in a.body.find_children("*", "SkeletonModifier3D", true, false):
		if m.name == "WingOpen" or m.name == "FlyPose":
			(m as SkeletonModifier3D).influence = 0.0
	if a.flight != null and a.flight.amount > 0.0:
		a.flight.land(0.0)


# --- up, and back down ----------------------------------------------------------------------------------------------------

func _go_up() -> void:
	var city := _city()
	_up = true
	if city == null:
		return
	city.call("build_all")
	city.call("be_inside", true)
	(city.get("feel") as Node3D).set("held", true)


## The valley again, while there is nothing to see but white.
func back_down() -> void:
	if not _up:
		return
	_up = false
	var city := _city()
	if city == null:
		return
	city.call("be_inside", false)
	(city.get("feel") as Node3D).set("held", false)
	if is_instance_valid(_stand):
		_stand.queue_free()
	_stand = null
	_shy = null


## White over the picture and under the words (0 none, 1 nothing else).
func whiten(k: float) -> void:
	if not _filming:
		k = 0.0
	if _veil == null:
		if k <= 0.0:
			return
		_veil = CanvasLayer.new()
		_veil.layer = 80
		var r := ColorRect.new()
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_veil.add_child(r)
		add_child(_veil)
	_veil.visible = k > 0.001
	(_veil.get_child(0) as ColorRect).color = Color(0.96, 0.97, 1.0, k)


## THE RING, from there, over all of it.
func ring_out(from: Vector2) -> void:
	if _ring_tween != null:
		_ring_tween.kill()
	hall("color_out", -4.0)
	_ring_tween = create_tween()
	_ring_tween.tween_method(func(k: float) -> void: _show_ring(Vector4(from.x, from.y, k, 1.0)), 2.0, ALL, 8.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _show_ring(r: Vector4) -> void:
	ring = r
	var gray: Node = ranch.call("gray_valley") if ranch.has_method("gray_valley") else null
	if gray != null:
		gray.call("color_ring", r)
	else:
		RenderingServer.global_shader_parameter_set(&"color_back", r)


## However it was left, this is how it is.
func _finish(skipped: bool) -> void:
	_filming = false
	whiten(0.0)
	var clean: bool = bool(play.get("clean")) and not skipped
	back_down()
	play.call("strike")
	_quiet(false)
	var e := _g(PlayScript.UP)
	if _flat(player.global_position, e) > 6.0 or absf(player.global_position.y - e.y) > 3.0:
		if ranch.has_method("_place_player"):
			ranch.call("_place_player", e + Vector3(0, 0.05, 0), PI)
		else:
			player.global_position = e
	if _ring_tween == null or not _ring_tween.is_valid() or ring.w <= 0.0:
		if _ring_tween != null:
			_ring_tween.kill()
		_show_ring(Vector4(PlayScript.DOWN.x, PlayScript.DOWN.y, ALL, 1.0))
	_set_flag("boom_done")
	_cast.clear()
	_lend(false)
	if pay.is_valid():
		pay.call(PAY + (CLEAN if clean else 0))
	_flowers_up()
	state = GLOWS
	_glow = 0.0
	set_process(true)


func _process(delta: float) -> void:
	if state == WAIT:
		# What the film needs, a thing every third frame.
		if Engine.get_process_frames() % 3 == 0 and _get_ready():
			set_process(false)
		return
	if state != GLOWS:
		set_process(false)
		return
	_glow += delta
	if _glow < GLOW:
		return
	# Somewhere else, or asleep: it is gone when you look again.
	if _glow > GLOW + 60.0 or _phase == WorldStateScript.Phase.NIGHT:
		_let_go(5.0)
	elif not Cinematic.is_playing() and player.is_on_floor() and (not ranch.has_method("scene_free") or bool(ranch.call("scene_free"))):
		var pump: Node3D = ranch.call("pump") if ranch.has_method("pump") else null
		if pump == null or int(pump.get("stage")) < int(pump.get("DRY")) or int(pump.get("stage")) == int(pump.get("FOUNTAIN")) or bool(pump.get("busy")):
			_let_go(8.0)
		else:
			_drink(pump)


## No pump, or not that one any more: the day is over, that is all.
func _let_go(secs: float) -> void:
	state = HOME
	_set_flag("boom_drunk")
	var from := ring
	if _ring_tween != null:
		_ring_tween.kill()
	_ring_tween = create_tween()
	_ring_tween.tween_method(func(k: float) -> void: _show_ring(Vector4(from.x, from.y, ALL, k)), 1.0, 0.0, secs)
	_ring_tween.tween_callback(func() -> void: _show_ring(Vector4.ZERO))


## COLOR GOES WHERE COLOR GOES.
func _drink(pump: Node3D) -> void:
	state = BUSY
	pump.set("busy", true)
	var at: Vector3 = pump.get("AT")
	at.y = float(ground_fn.call(at.x, at.z))
	var l := func(p: Vector3) -> Vector3: return pump.call("_l", p)
	var cols: Array = pump.get("RAINBOW")
	var level: float = pump.get("_level")
	if _ring_tween != null:
		_ring_tween.kill()
	_show_ring(Vector4(at.x, at.z, 300.0, 1.0))
	await Cinematic.shared(get_tree()).play([
		{"from": l.call(Vector3(6, 25, 30)), "to": l.call(Vector3(4, 13, 21)), "look": l.call(Vector3(0, 1.0, 5.0)), "look_to": l.call(Vector3(0, 3.0, 0)), "time": 5.0, "fov": 64.0, "dof_amount": 0.0, "sets": false, "call": func() -> void:
			pump.call("_face", &"Open")
			hall("drink", -10.0, false, &"", 0.7)
			_ring_tween = create_tween()
			_ring_tween.tween_method(func(k: float) -> void: _show_ring(Vector4(at.x, at.z, k, 1.0)), 120.0, 1.0, 5.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			for i in 42:
				var a := TAU * i / 42.0 * 5.0
				var r := 16.0 + 5.0 * (i % 3)
				var way := PackedVector3Array()
				for k in 7:
					var u := k / 6.0
					way.append(pump.call("_lawn", sin(a + u * 0.5) * lerpf(r, 0.0, u), lerpf(cos(a + u * 0.5) * r, 2.6, u), 0.22))
				way.append(l.call(Vector3(0, 0.95, 1.9)))
				(pump.get("gobs") as Node).call("run", way, 2.2, cols[i % 6], 0.42, 0.085 * i)},
		{"from": l.call(Vector3(1.6, 2.6, 7.6)), "to": l.call(Vector3(1.0, 2.5, 6.4)), "look": l.call(Vector3(0, 2.4, 0.8)), "time": 3.4, "fov": 46.0, "dof_amount": 0.0, "sets": false, "call": func() -> void:
			pump.call("_gulp", 1.0)
			hall("drink", 0.0)
			pump.call("_fill_to", minf(1.0, level + 0.22), 2.6)
			for k in 3:
				pump.call("_later", 0.6 + 0.55 * k, func() -> void: pump.call("_gulp", 1.1 + 0.15 * k))},
		# It has never looked so well.
		{"from": l.call(Vector3(-0.5, 2.7, 5.0)), "to": l.call(Vector3(-0.3, 2.6, 4.2)), "look": l.call(Vector3(0, 2.3, 1.4)), "time": 3.0, "fov": 42.0, "dof_amount": 0.0, "sets": false, "call": func() -> void:
			_show_ring(Vector4.ZERO)
			_set_flag("boom_drunk")
			pump.call("_dress_it")
			pump.call("_face", &"Bliss")
			pump.call("_later", 1.7, func() -> void: pump.call("_face", &"Smile"))},
	], {"freeze": [player], "host": ranch})
	if _ring_tween != null:
		_ring_tween.kill()
	_show_ring(Vector4.ZERO)
	_set_flag("boom_drunk")
	if is_instance_valid(pump):
		pump.set("busy", false)
		pump.call("_dress_it")
	state = HOME


## Where you pulled up: a strip of them, every color, and every one leans the same way.
func _flowers_up() -> void:
	if is_instance_valid(_flowers):
		return
	_flowers = Node3D.new()
	_flowers.name = "BoomFlowers"
	add_child(_flowers)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var to := Vector2(-89.1, -14.35)
	var d := (PlayScript.UP - PlayScript.DOWN).normalized()
	for c in 6:
		var xfs := []
		for i in 11:
			# Her own six stripes, side by side.
			var p := PlayScript.DOWN + d * (3.0 + 2.9 * i + rng.randf_range(-1.1, 1.1)) + d.orthogonal() * ((c - 2.5) * 0.42 + rng.randf_range(-0.16, 0.16))
			var lean := to - p
			xfs.append(Transform3D(Basis(Vector3.UP, atan2(lean.x, lean.y)).scaled(Vector3.ONE * rng.randf_range(0.9, 1.35)), _g(p)))
		var f := GameProps.make(&"rb_flower")
		GameProps.tint(f, PlayScript.BOW[c])
		_many(f, xfs)
	for n: GeometryInstance3D in _flowers.get_children():
		n.visibility_range_end = 95.0


# --- small things -----------------------------------------------------------------------------------------------------------------

func _quiet(on: bool) -> void:
	if _dipped == on:
		return
	_dipped = on
	if ranch != null and ranch.has_method("_music_dip"):
		ranch.call("_music_dip", on)


## A sound that is the same wherever the lens is.
func hall(id: String, db := 0.0, loops := false, bus := &"", pitch := 1.0) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	for ext: String in [".ogg", ".wav"]:
		if ResourceLoader.exists(SND + id + ext):
			p.stream = load(SND + id + ext)
			break
	if p.stream is AudioStreamOggVorbis:
		(p.stream as AudioStreamOggVorbis).loop = loops
	p.volume_db = db
	p.pitch_scale = pitch
	var on: StringName = bus if bus != &"" else &"Effects"
	p.bus = on if AudioServer.get_bus_index(on) >= 0 else &"Master"
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
	return p


func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set(&"color_back", Vector4.ZERO)
	if _up:
		back_down()
