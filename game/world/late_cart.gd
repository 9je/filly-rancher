extends Node3D
## THE LATE CART (N62 "MORE GAMEPLAY, MORE STORY"; docs/STORY_SPINE.md 6: "its cart leaves
## before dawn"). From Day 2, at night, a covered cart stands outside Sunny Acres with one
## lantern lit. When you are about, it rolls off up the valley, and you can tail it. The one in
## the shafts stops now and then and swings the lantern round behind: be out of its light, or
## behind something. It has jars of color on its tail, and it does not like to be seen with them:
## walk up on it and it turns its lantern on you and hurries off. Seen three times and it bolts. Stay with it and at a rut a jar rolls off the
## back, bright, warm, with a number on it. Take it (E) to the gray pony in the wood
## (gray_pony.gd), whose hoofprints take up its color while you have it. No words anywhere.

const GameProps := preload("res://world/game_props.gd")
const GroundCue := preload("res://world/ground_cue.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const HappeningsScript := preload("res://world/happenings.gd")

## Sunny Acres' door, past your fence, up the open ground to the north-west (a nav route of the
## valley, 2026-12-22; scenes/test/late_cart_map.gd).
const ROAD: Array[Vector2] = [Vector2(-77, -2), Vector2(-75, -7), Vector2(-73, -12), Vector2(-70, -19.5),
	Vector2(-67, -28), Vector2(-65, -35), Vector2(-63.5, -42), Vector2(-61.5, -50), Vector2(-60, -56),
	# Round behind the grove and away up the green lane at the back of town. It used to stop dead at the foot
	# of the hill and be gone (playtest 2026-12-24: "off through a mountain"). scenes/test/late_cart_exit.gd
	Vector2(-58.3, -60.8), Vector2(-55, -63.4), Vector2(-50, -64.2), Vector2(-44, -64), Vector2(-39.5, -63.9),
	Vector2(-34.8, -65.6), Vector2(-31.8, -70), Vector2(-31, -76), Vector2(-31.5, -84)]
const FIRST_DAY := 1
const ThinOut := preload("res://systems/thin_out.gd")
const WAKES_EVERY := 3
const SPEED := 1.7
const BOLT_SPEED := 8.5
## Off from under your nose.
const HURRY := 2.6
## The one in the shafts walks this far ahead of the cart's middle.
const AHEAD := 2.45
## Where along the road it stops to look back, and where the rut is (metres).
const LOOKS: Array[float] = [14.6, 28.6, 40.1]
const RUT := 48.6
## From here (the bend behind the grove) it is gone the moment you do not see it; if you never look away, its
## light goes out and it fades into the dark over the last of the road.
const HIDES := 66.0
const FADES := 9.0
const SEES := 10.0
const HALF := deg_to_rad(30.0)
const STRIKES := 3
## You have to be about for it to set off, and near when it hits the rut.
const ABOUT := 45.0
## The first time, it is you walking up on it that sends it off.
const WALKED_UP := 20.0
const WITH_IT := 32.0
const TAKE_RADIUS := 2.2
const JAR_COLOR := Color(1.0, 0.6, 0.4)
const JARS: Array[Color] = [Color(0.45, 0.8, 1.0), JAR_COLOR, Color(1.0, 0.5, 0.85)]
## The tail board, over the ground.
const TAIL_UP := 0.78
const LIGHT := Color(1.0, 0.8, 0.42)
const CAUGHT := Color(1.0, 0.3, 0.2)

enum { AWAY, PARKED, ROLLING, LOOKING, BOLTING }

var ranch: Node3D
var player: CharacterBody3D
var ground_fn: Callable
var state := AWAY
var strikes := 0
var jar: Node3D
var jar_at := Vector3.INF
## Metres along the road, of the cart's middle.
var along := 0.0

var _curve := Curve3D.new()
var _cart: Node3D
var _wheels: Array[Node3D] = []
var _puller: Npc
var _lantern: Node3D
var _lamp: OmniLight3D
var _beam: Decal
var _beam_yaw := 0.0
var _beam_glow := 1.0
var _looked := 0
var _look_t := 0.0
var _hit := false
var _spilled := false
var _night := -1
var _done_night := -1
var _step_t := 0.0
var _jolt := 0.0
var _red := 0.0
var _busy := false
var _jars: Array[Node3D] = []


func setup(ranch_: Node3D, player_: CharacterBody3D, ground_: Callable) -> void:
	name = "LateCart"
	ranch = ranch_
	player = player_
	ground_fn = ground_
	_curve.bake_interval = 0.5
	for i in ROAD.size():
		var a := ROAD[maxi(i - 1, 0)]
		var b := ROAD[mini(i + 1, ROAD.size() - 1)]
		var t := (b - a) * 0.16
		_curve.add_point(Vector3(ROAD[i].x, 0, ROAD[i].y), Vector3(-t.x, 0, -t.y), Vector3(t.x, 0, t.y))


func _story() -> Object:
	var gs: Object = ranch.get("_game_state")
	return gs.get("story") if gs != null else null


func _flag(id: String) -> bool:
	return _story() != null and bool(_story().call("has_flag", id))


## The clock's word, a few times a second: is it night, and of which day (0-based).
func tick(night: bool, day: int) -> void:
	if not night or day < FIRST_DAY or _flag("color_jar") or _flag("gray_whole") or _flag("heist_end"):
		if (state != AWAY or not _steps.is_empty()) and not _busy:
			_clear()
		return
	_night = day
	if state == AWAY and _steps.is_empty() and _done_night != day and player != null \
			and player.global_position.distance_to(_on(0.0)) > 14.0:
		if HappeningsScript.collector_at_hand():
			_stand()
	elif state == PARKED and not _busy and _free() and _room() \
			and player.global_position.distance_to(_on(0.0)) < (ABOUT if _flag("late_cart_seen") else WALKED_UP):
		_set_off()


## (ranch.gd night_caller: the bed.) Every night till you have followed it once; after that it only wakes you
## now and then, for as long as its jar is still on it.
func calls_tonight(day: int) -> bool:
	return day >= FIRST_DAY and not _flag("color_jar") and not _flag("gray_whole") and not _flag("heist_end") and _done_night != day \
		and (not _flag("late_cart_seen") or day - int(_story().call("get_var", "cart_woke", -9)) >= WAKES_EVERY)


func _free() -> bool:
	# (Sat down at the Crusaders' fire: it goes when you have got up.)
	var camp: Variant = ranch.get("_camp")
	if camp is Node and bool((camp as Node).get("busy")):
		return false
	if ranch.has_method("at_a_game") and bool(ranch.call("at_a_game")):
		return false
	if ranch.has_method("_no_other_menu_open") and not bool(ranch.call("_no_other_menu_open")):
		return false
	# (On the guards' rounds with a hoof full of stamps, it set off over all of that.)
	if ranch.has_method("mid_story") and bool(ranch.call("mid_story")):
		return false
	return not Cinematic.shared(get_tree()).playing and player != null and player.is_on_floor()


## Time to yourself since the last thing (ranch.gd scene_free): it set off 7 s after Derpy's first night at the wall (day 9, 2026-12-29).
func _room() -> bool:
	return not ranch.has_method("scene_free") or bool(ranch.call("scene_free"))


func length() -> float:
	return _curve.get_baked_length()


## Where the story is while it is on: the cart on its way, or what fell off it. (ranch.gd _story_ground: you follow it past Twilight's
## telescope, and her show began by itself over the spill, human_days.gd days 2 and 9, 2026-12-29.)
func here() -> Vector3:
	if jar != null and is_instance_valid(jar):
		return jar_at
	return _on(along) if state in [ROLLING, LOOKING, BOLTING] else Vector3.INF


## The ground `s` metres along the road.
func _on(s: float) -> Vector3:
	var p := _curve.sample_baked(clampf(s, 0.0, length()), true)
	return Vector3(p.x, float(ground_fn.call(p.x, p.z)), p.z)


# --- it ------------------------------------------------------------------------------------

## Put up in parts, a frame each (_process): all of it in one was 60 ms. With no picture, at once.
var _steps: Array[Callable] = []


func _stand() -> void:
	_clear()
	_steps.assign([_stand_cart, _stand_lantern, _stand_puller])
	for i in 3:
		_steps.insert(1 + i, _stand_jar.bind(i))
	while preload("res://systems/reader.gd").no_picture and not _steps.is_empty():
		(_steps.pop_front() as Callable).call()


func _stand_cart() -> void:
	strikes = 0
	along = 0.0
	_looked = 0
	_spilled = false
	_cart = GameProps.make(&"late_cart")
	# (Not seen till all of it is there.)
	_cart.visible = false
	add_child(_cart)
	_wheels.clear()
	for i in 4:
		_wheels.append(_cart.get_node("Wheel%d" % i) as Node3D)
	_jars.clear()


# What it carries, on the tail for anypony to see.
func _stand_jar(i: int) -> void:
	var j := make_jar(JARS[i])
	_cart.add_child(j)
	j.position = Vector3(-0.42 + 0.42 * i, TAIL_UP, -1.24)
	(j.get_child(j.get_child_count() - 1) as OmniLight3D).light_energy = 0.7
	_jars.append(j)


func _stand_lantern() -> void:
	_lantern = GameProps.make(&"lantern")
	_lantern.visible = false
	add_child(_lantern)
	_lantern.scale = Vector3.ONE * 0.8
	_lamp = OmniLight3D.new()
	_lamp.light_color = LIGHT
	_lamp.light_energy = 1.6
	_lamp.omni_range = 6.0
	_lamp.shadow_enabled = false
	_lantern.add_child(_lamp)
	_beam = GroundCue.make(LIGHT, SEES, 0.55)
	_beam.texture_albedo = GroundCue.beam(HALF)
	_beam.texture_emission = GroundCue.beam(HALF, true)
	_beam.visible = false
	add_child(_beam)
	_beam.size = Vector3(SEES * 2.0, 6.0, SEES * 2.0)
	_beam_glow = _beam.emission_energy


func _stand_puller() -> void:
	_puller = HappeningsScript.collector(self, _on(AHEAD))
	_puller.set_physics_process(false)
	_puller.collision_layer = 0
	for n: Node3D in [_cart, _lantern, _beam]:
		n.visible = true
	state = PARKED
	_place()


func _clear() -> void:
	_steps.clear()
	for n: Variant in [_cart, _lantern, _beam, _puller]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	_cart = null
	_jars.clear()
	_beam_yaw = 0.0
	_lantern = null
	_beam = null
	_puller = null
	state = AWAY
	if jar != null and is_instance_valid(jar):
		jar.queue_free()
	jar = null
	jar_at = Vector3.INF


## Not tonight any more (the_fall.gd: it stood before the house as that fell in, and the tags rained down behind it).
func off_tonight(day: int) -> void:
	_done_night = day
	_clear()


func _set_off() -> void:
	if _flag("late_cart_seen"):
		state = ROLLING
		return
	_busy = true
	var at := _on(1.5)
	var way := (_on(4.0) - at).normalized()
	var side := way.cross(Vector3.UP)
	# Beside it, on your side of the road, low: who pulls it, and then, as it hurries by, what is on its tail.
	if side.dot(player.global_position - at) < 0.0:
		side = -side
	var from := at + side * 5.4 + way * 0.4
	from.y = float(ground_fn.call(from.x, from.z)) + 1.0
	# First over your shoulder: you have walked up on it, and its lantern comes round and finds you.
	var you := player.global_position
	var off := ((you - at) * Vector3(1, 0, 1)).normalized()
	# (Over the shoulder that is nearer its front: over the other there was a cart and nopony.)
	var round := off.cross(Vector3.UP)
	var back := you + off * 4.4 + round * (2.0 if round.dot(way) >= 0.0 else -2.0)
	back.y = maxf(float(ground_fn.call(back.x, back.z)), you.y - 0.3) + 1.9
	var turn := _way(AHEAD).signed_angle_to(((you - _on(AHEAD)) * Vector3(1, 0, 1)).normalized(), Vector3.UP)
	var hidden := StageActor.clear_view(ranch, [from], at + Vector3(0, 1.0, 0), [player, self])
	# (Wider over your shoulder: PALACE, a signpost said, all over the first picture of it.)
	hidden.append_array(StageActor.clear_view(ranch, [back], at + Vector3(0, 1.0, 0), [player, self], 1.2, 12.0))
	_dip(true)
	await Cinematic.shared(get_tree()).play([
		{"from": back, "to": back - off * 0.5, "look": at + Vector3(0, 0.9, 0), "time": 2.6, "fov": 32.0,
			"call": func() -> void:
				var tw := Cinematic.cue(self)
				tw.tween_interval(0.7)
				tw.tween_callback(func() -> void: _sound(&"gate_latch", _puller.global_position))
				tw.tween_property(self, "_beam_yaw", turn, 0.55).set_trans(Tween.TRANS_SINE)
				tw.tween_callback(func() -> void:
					_red = 1.6
					_sound(&"ui_denied", _puller.global_position))},
		{"call": func() -> void:
			_step_aside()
			state = ROLLING
			Cinematic.cue(self).tween_property(self, "_beam_yaw", 0.0, 0.5),
			"from": from, "to": from - way * 0.5, "look": at + way * 1.2 + Vector3(0, 0.9, 0), "look_to": at + way * 8.0 + Vector3(0, 0.9, 0),
			"time": 3.8, "fov": 42.0}], {"freeze": [player], "host": ranch})
	_story().call("set_flag", "late_cart_seen")
	StageActor.restore_set(hidden)
	_dip(false)
	_busy = false
	# Skipped, the lantern was still on its way round, and you stood where it drives.
	_beam_yaw = 0.0
	if state == PARKED:
		_step_aside()
		state = ROLLING


## It does not drive through you: stood in its way, you are at the side of it.
func _step_aside() -> void:
	var s := _curve.get_closest_offset(Vector3(player.global_position.x, 0, player.global_position.z))
	var d := (player.global_position - _on(s)) * Vector3(1, 0, 1)
	if s > 18.0 or d.length() > 2.6 or not ranch.has_method("_place_player"):
		return
	var side := _way(s).cross(Vector3.UP)
	var to := _on(s) + side * (3.4 if d.dot(side) >= 0.0 else -3.4)
	to.y = float(ground_fn.call(to.x, to.z)) + 0.05
	ranch.call("_place_player", to, player.rotation.y)


func _dip(on: bool) -> void:
	if ranch.has_method("_music_dip"):
		ranch.call("_music_dip", on)


func _process(delta: float) -> void:
	if not _steps.is_empty():
		(_steps.pop_front() as Callable).call()
		return
	if state == AWAY or _cart == null or player == null:
		return
	_red = maxf(_red - delta, 0.0)
	_jolt = maxf(_jolt - delta * 2.2, 0.0)
	match state:
		ROLLING:
			_roll(HURRY if _busy and not _spilled else SPEED, delta)
			if _looked < LOOKS.size() and along >= LOOKS[_looked] and not _spilled:
				_looked += 1
				state = LOOKING
				_look_t = 0.0
				_hit = false
				_gait(&"idle")
				_sound(&"gate_latch", _puller.global_position)
			elif not _spilled and along >= RUT:
				_spill()
		LOOKING:
			_look(delta)
		BOLTING:
			_roll(BOLT_SPEED, delta)
	if _cart != null:
		_place()
		if not _busy and state in [ROLLING, LOOKING] \
				and player.global_position.distance_to(_puller.global_position) < 2.2 and _red <= 0.0:
			_seen()


func _roll(speed: float, delta: float) -> void:
	along += speed * delta
	var gait := Gait.clip_for_speed(speed, speed > 4.0)
	_gait(gait, Gait.playback_scale_for_clip(gait, speed))
	for w in _wheels:
		w.rotate_x(speed * delta / 0.46)
	_step_t -= delta * speed
	if _step_t <= 0.0:
		_step_t = 0.95
		_sound(&"hoof_dirt", _puller.global_position)
		if randf() < 0.3:
			_sound(&"hoof_wood", _cart.global_position)
	var left := length() - along - AHEAD
	if left < FADES:
		_fade(clampf(left / FADES, 0.0, 1.0))
	if left <= 0.0 or along > HIDES and _unseen():
		_done_night = _night
		var kept := jar
		var kept_at := jar_at
		jar = null
		_clear()
		jar = kept
		jar_at = kept_at


func _fade(k: float) -> void:
	_lamp.light_energy = 1.6 * k
	_beam.albedo_mix = k
	_beam.emission_energy = _beam_glow * k
	for n: Node in [_cart, _lantern, _puller]:
		ThinOut.to(n.find_children("*", "GeometryInstance3D", true, false), k)
		for l: OmniLight3D in n.find_children("*", "OmniLight3D", true, false):
			if l != _lamp:
				l.light_energy = 0.7 * k


## Behind you, or behind something.
func _unseen() -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return true
	for n: Node3D in [_cart, _puller]:
		var p := n.global_position + Vector3(0, 1.2, 0)
		if not cam.is_position_in_frustum(p) and cam.global_position.distance_to(p) > 12.0:
			continue
		var q := PhysicsRayQueryParameters3D.create(cam.global_position, p, LayersScript.PROPS | LayersScript.TERRAIN)
		q.exclude = [player.get_rid()]
		if get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			return false
	return true


## Stops, a beat (the latch, the light trembling), then the light swings round behind, stays
## there, and comes back.
func _look(delta: float) -> void:
	_look_t += delta
	var t := _look_t
	var k := 0.0
	if t < 0.9:
		k = 0.03 * sin(t * 20.0)
	elif t < 2.1:
		k = smoothstep(0.9, 2.1, t)
	elif t < 3.9:
		k = 1.0 + 0.12 * sin((t - 2.1) * 3.4)
	elif t < 4.9:
		k = 1.0 - smoothstep(3.9, 4.9, t)
	else:
		state = ROLLING
	_beam_yaw = PI * k * (1.0 if _looked % 2 == 0 else -1.0)
	if not _hit and _sees(player.global_position):
		_hit = true
		_seen()
		_look_t = minf(_look_t, 2.6)


func _seen() -> void:
	strikes += 1
	_red = 1.6
	_sound(&"ui_denied", _puller.global_position)
	if strikes >= STRIKES:
		state = BOLTING
		_beam_yaw = 0.0
		_sound(&"hoof_wood", _cart.global_position)


func _beam_dir() -> Vector3:
	return _way(along + AHEAD).rotated(Vector3.UP, _beam_yaw)


func _way(s: float) -> Vector3:
	var a := _on(s - 0.8)
	var b := _on(s + 0.8)
	var d := b - a
	d.y = 0.0
	return d.normalized() if d.length() > 0.05 else Vector3.FORWARD


func _sees(p: Vector3) -> bool:
	var from := _puller.global_position
	var d := p - from
	d.y = 0.0
	if d.length() > SEES or _beam_dir().angle_to(d.normalized()) > HALF:
		return false
	var q := PhysicsRayQueryParameters3D.create(from + Vector3(0, 1.3, 0), p + Vector3(0, 0.9, 0),
		LayersScript.PROPS | LayersScript.TERRAIN)
	q.exclude = [player.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _place() -> void:
	var at := _on(along)
	var way := _way(along)
	# It sits on both axles: nose and tail each on their own ground.
	var nose := at + way * 0.82
	var tail := at - way * 0.82
	nose.y = float(ground_fn.call(nose.x, nose.z))
	tail.y = float(ground_fn.call(tail.x, tail.z))
	var fwd := (nose - tail).normalized()
	_cart.global_transform = Transform3D(Basis.looking_at(-fwd, Vector3.UP), (nose + tail) * 0.5)
	if _jolt > 0.0:
		_cart.rotate_object_local(Vector3.BACK, sin(_jolt * 16.0) * 0.12 * _jolt)
		_cart.global_position.y += absf(sin(_jolt * 9.0)) * 0.16 * _jolt
	var p := _on(along + AHEAD)
	var pw := _way(along + AHEAD)
	_puller.global_position = p
	_puller.rotation.y = atan2(-pw.x, -pw.z)
	var side := pw.cross(Vector3.UP)
	var swing := sin(Time.get_ticks_msec() * 0.004) * (0.14 if state != PARKED else 0.04)
	var turn := _beam_dir()
	_lantern.global_position = p + side * 0.62 + turn * 0.25 + Vector3(0, 0.95, 0)
	_lantern.rotation = Vector3(0, 0, swing)
	_beam.global_position = p
	_beam.rotation.y = atan2(-turn.x, -turn.z)
	_beam.modulate = CAUGHT if _red > 0.0 else LIGHT
	_lamp.light_color = CAUGHT if _red > 0.0 else LIGHT


func _gait(id: StringName, pace := 1.0) -> void:
	var a := _puller.get_animation_player()
	if a != null and a.has_animation(id) and (a.current_animation != id or not is_equal_approx(a.speed_scale, pace)):
		a.play(id, 0.2)
		a.speed_scale = pace


# --- the jar -------------------------------------------------------------------------------

## The rut. If you have kept with it, something comes off the back.
func _spill() -> void:
	_spilled = true
	_jolt = 1.0
	_sound(&"delivery_thud", _cart.global_position)
	if player.global_position.distance_to(_cart.global_position) > WITH_IT:
		return
	var way := _way(along)
	var side := way.cross(Vector3.UP)
	var drop := _cart.global_position - way * 1.45 + Vector3(0, 1.0, 0)
	var rest := _on(along) - way * 3.6 + side * 1.5
	rest.y = float(ground_fn.call(rest.x, rest.z))
	# The one off the tail.
	if _jars.size() > 1:
		_jars[1].visible = false
	jar = make_jar()
	add_child(jar)
	jar.global_position = drop
	jar_at = rest
	var tw := jar.create_tween()
	var mid := drop.lerp(rest, 0.45)
	mid.y = float(ground_fn.call(mid.x, mid.z)) + 0.16
	tw.tween_property(jar, "global_position", mid, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(jar, "rotation", Vector3(0, atan2(side.x, side.z), PI * 0.5), 0.3)
	tw.tween_callback(func() -> void: _sound(&"chip_clink", jar.global_position))
	tw.tween_property(jar, "global_position", rest + Vector3(0, 0.16, 0), 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(jar, "rotation:x", TAU * 1.5, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void: _sound(&"sparkle", jar.global_position))
	if not _free():
		return
	_busy = true
	# On the far side of where it lands, clear of its fall (it flew through the lens).
	var low := rest - way * 2.0 + side * 2.0
	low.y = float(ground_fn.call(low.x, low.z)) + 0.5
	var hidden := StageActor.clear_view(ranch, [low], rest + Vector3(0, 0.3, 0), [player, self])
	_dip(true)
	# Low in the grass: it rolls to a stop, shining; the lantern goes on away behind it.
	await Cinematic.shared(get_tree()).play([
		{"from": low, "to": low + way * 0.35, "look": mid + Vector3(0, 0.5, 0), "look_to": rest + Vector3(0, 0.25, 0), "time": 2.4, "fov": 44.0},
		{"from": low + way * 0.35, "to": low + way * 0.6, "look": rest + Vector3(0, 0.25, 0), "time": 1.8, "fov": 38.0, "ease": "linear"},
	], {"freeze": [player], "host": ranch})
	StageActor.restore_set(hidden)
	_dip(false)
	_busy = false


static func make_jar(color := JAR_COLOR) -> Node3D:
	var j := GameProps.make(&"color_jar")
	GameProps.tint(j, color, 0.8)
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = 1.3
	l.omni_range = 3.4
	l.position.y = 0.3
	l.shadow_enabled = false
	j.add_child(l)
	return j


func can_take(from: Vector3) -> bool:
	return jar != null and not _busy and from.distance_to(jar_at) < TAKE_RADIUS


func take() -> bool:
	if not can_take(player.global_position):
		return false
	_story().call("set_flag", "color_jar")
	_sound(&"scoop_pop", jar.global_position)
	var j := jar
	jar = null
	jar_at = Vector3.INF
	var tw := j.create_tween()
	tw.tween_property(j, "global_position", player.global_position + Vector3(0, 1.2, 0), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(j, "scale", Vector3.ONE * 0.1, 0.3)
	tw.tween_callback(j.queue_free)
	return true


func _sound(id: StringName, at: Vector3) -> void:
	var s := get_node_or_null(^"/root/Sound")
	if s != null and s.has_method("play_at"):
		s.call("play_at", id, at)
