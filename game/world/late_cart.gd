extends Node3D
## THE LATE CART (N62 "MORE GAMEPLAY, MORE STORY"; docs/STORY_SPINE.md 6: "its cart leaves
## before dawn"). From Day 2, at night, a covered cart stands outside Sunny Acres with one
## lantern lit. When you are about, it rolls off up the valley, and you can tail it. The one in
## the shafts stops now and then and swings the lantern round behind: be out of its light, or
## behind something. Seen three times and it bolts. Stay with it and at a rut a jar rolls off the
## back, bright, warm, with a number on it. Take it (E) to the gray pony in the wood
## (gray_pony.gd), whose hoofprints take up its color while you have it. No words anywhere.

const GameProps := preload("res://world/game_props.gd")
const GroundCue := preload("res://world/ground_cue.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const HappeningsScript := preload("res://world/happenings.gd")

## Sunny Acres' door, past your fence, up the open ground to the north-west (a nav route of the
## valley, 2026-12-22; scenes/test/late_cart_map.gd).
const ROAD: Array[Vector2] = [Vector2(-77, -2), Vector2(-75, -7), Vector2(-73, -12), Vector2(-70, -19.5),
	Vector2(-67, -28), Vector2(-65, -35), Vector2(-63.5, -42), Vector2(-61.5, -50), Vector2(-60, -56), Vector2(-59.3, -60)]
const FIRST_DAY := 1
const SPEED := 1.7
const BOLT_SPEED := 8.5
## The one in the shafts walks this far ahead of the cart's middle.
const AHEAD := 2.45
## Where along the road it stops to look back, and where the rut is (0..1).
const LOOKS: Array[float] = [0.24, 0.47, 0.66]
const RUT := 0.8
const SEES := 10.0
const HALF := deg_to_rad(30.0)
const STRIKES := 3
## You have to be about for it to set off, and near when it hits the rut.
const ABOUT := 45.0
const WITH_IT := 32.0
const TAKE_RADIUS := 2.2
const JAR_COLOR := Color(1.0, 0.6, 0.4)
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
	if not night or day < FIRST_DAY or _flag("color_jar") or _flag("gray_whole"):
		if state != AWAY and not _busy:
			_clear()
		return
	_night = day
	if state == AWAY and _done_night != day and player != null \
			and player.global_position.distance_to(_on(0.0)) > 14.0:
		_stand()
	elif state == PARKED and _free() and player.global_position.distance_to(_on(0.0)) < ABOUT:
		_set_off()


func _free() -> bool:
	if ranch.has_method("_no_other_menu_open") and not bool(ranch.call("_no_other_menu_open")):
		return false
	return not Cinematic.shared(get_tree()).playing and player != null and player.is_on_floor()


func length() -> float:
	return _curve.get_baked_length()


## The ground `s` metres along the road.
func _on(s: float) -> Vector3:
	var p := _curve.sample_baked(clampf(s, 0.0, length()), true)
	return Vector3(p.x, float(ground_fn.call(p.x, p.z)), p.z)


# --- it ------------------------------------------------------------------------------------

func _stand() -> void:
	_clear()
	state = PARKED
	strikes = 0
	along = 0.0
	_looked = 0
	_spilled = false
	_cart = GameProps.make(&"late_cart")
	add_child(_cart)
	_wheels.clear()
	for i in 4:
		_wheels.append(_cart.get_node("Wheel%d" % i) as Node3D)
	_lantern = GameProps.make(&"lantern")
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
	add_child(_beam)
	_beam.size = Vector3(SEES * 2.0, 6.0, SEES * 2.0)
	_puller = HappeningsScript.collector(self, _on(AHEAD))
	_puller.set_physics_process(false)
	_puller.collision_layer = 0
	_place()


func _clear() -> void:
	for n: Node in [_cart, _lantern, _beam, _puller]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	_cart = null
	_lantern = null
	_beam = null
	_puller = null
	state = AWAY
	if jar != null and is_instance_valid(jar):
		jar.queue_free()
	jar = null
	jar_at = Vector3.INF


func _set_off() -> void:
	state = ROLLING
	if _flag("late_cart_seen"):
		return
	_story().call("set_flag", "late_cart_seen")
	_busy = true
	var at := _on(1.5)
	var way := (_on(4.0) - at).normalized()
	var side := way.cross(Vector3.UP)
	# From your side of the road, low, as it creaks off past the camera.
	if side.dot(player.global_position - at) < 0.0:
		side = -side
	var from := at + side * 6.5 + way * 5.0
	from.y = float(ground_fn.call(from.x, from.z)) + 1.0
	var hidden := StageActor.clear_view(ranch, [from], at + Vector3(0, 1.0, 0), [player, self])
	_dip(true)
	await Cinematic.shared(get_tree()).play([
		{"from": from, "to": from + way * 0.8, "look": at + Vector3(0, 0.9, 0), "look_to": at + way * 5.0 + Vector3(0, 0.9, 0),
			"time": 3.8, "fov": 42.0}], {"freeze": [player], "host": ranch})
	StageActor.restore_set(hidden)
	_dip(false)
	_busy = false


func _dip(on: bool) -> void:
	if ranch.has_method("_music_dip"):
		ranch.call("_music_dip", on)


func _process(delta: float) -> void:
	if state == AWAY or _cart == null or player == null:
		return
	_red = maxf(_red - delta, 0.0)
	_jolt = maxf(_jolt - delta * 2.2, 0.0)
	match state:
		ROLLING:
			_roll(SPEED, delta)
			if _looked < LOOKS.size() and along >= LOOKS[_looked] * length() and not _spilled:
				_looked += 1
				state = LOOKING
				_look_t = 0.0
				_hit = false
				_gait(&"idle")
				_sound(&"gate_latch", _puller.global_position)
			elif not _spilled and along >= RUT * length():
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
	_gait(&"walk" if speed < 4.0 else &"gallop")
	for w in _wheels:
		w.rotate_x(speed * delta / 0.46)
	_step_t -= delta * speed
	if _step_t <= 0.0:
		_step_t = 0.95
		_sound(&"hoof_dirt", _puller.global_position)
		if randf() < 0.3:
			_sound(&"hoof_wood", _cart.global_position)
	if along + AHEAD >= length():
		# Up among the rocks: the lantern goes out, and there is nothing there.
		_done_night = _night
		var kept := jar
		var kept_at := jar_at
		jar = null
		_clear()
		jar = kept
		jar_at = kept_at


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


func _gait(id: StringName) -> void:
	var a := _puller.get_animation_player()
	if a != null and a.has_animation(id) and a.current_animation != id:
		a.play(id, 0.2)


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
