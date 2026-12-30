extends Node3D
## THE CLOUD (docs/HEIST.md): Rainbow Dash's job. Dusk, over the roof of Sunny Acres.
##
## There is a lookout, up in a basket on a balloon, and all he does is look. Nopony ever suspects a cloud.
## So you and Dash are in one, with your legs out of the bottom of it: hold W and it sneaks along the sky.
## He whistles while he is looking somewhere else. When he stops whistling, stop. A cloud that moves when he
## looks is a cloud with something the matter with it, and after three of those he gets out his big fan.
##   If you sent Dash the cloud has two legs fewer, and is slower.
## At the end of the sky there is a vent, and what is warm comes up it, all colors. And a feather.
##
## heist_board.gd owns it. At dusk, once Trixie's key is done.

const GameProps := preload("res://world/game_props.gd")
const BarkScript := preload("res://ui/bark.gd")
const Visuals := preload("res://actors/pony/pony_visuals.gd")
const CabinetScript := preload("res://world/vanishing_cabinet.gd")
const RecitalScript := preload("res://world/recital.gd")
const Lantern := preload("res://world/job_lantern.gd")
const WorldStateScript := preload("res://systems/world_state.gd")
const InputDeviceScript := preload("res://systems/input_device.gd")

const HER := &"rainbowdash"
## In the house's own frame: x along its front, z out of its door.
const SPOT := Vector2(-20.0, 10.0)
## The vent is on the roof here; he hangs beyond it.
const VENT := Vector2(0.0, 0.0)
const BASKET := Vector2(9.5, 1.5)
## The cloud over the vent, and him: so far over the roof.
const OVER := 2.6
const SPEED := 1.7
const SPEED_ALONE := 1.4
## He has your measure after so many.
const LOOKS := 3
## Seconds between his whistle stopping and his looking: long enough to stop.
const WARNING := 0.55
const SETTLE := 0.18
const CAST_FROM := 60.0
const LEFT := 85.0

enum { OFF, WAIT, BUSY, SNEAK, DONE }
enum { WHISTLING, TURNING, LOOKING }

var board: Node3D
var ranch: Node3D
var player: CharacterBody3D
var state := OFF
var alone := false
var falls := 0
## How far along the sky, 0 to 1, and how far you are sure of.
var along := 0.0
var safe := 0.0
var strikes := 0
var guard_is := WHISTLING

var _set: Node3D
var _cues: Node3D
var _cloud: Node3D
var _her: StageActor
var _vent: Node3D
var _basket: Node3D
var _lookout: Node3D
var _rig: Node3D
var _aim: Node3D
var _whistle: AudioStreamPlayer
var _t := 0.0
var _guard_t := 0.0
var _moving := 0.0
var _seen := false
var _over := false
var _hop := 0.0
var _roof := INF
var _steam := 0.0


func setup(board_: Node3D) -> void:
	name = "JobCloud"
	board = board_
	ranch = board.get("ranch")
	player = board.get("player")


func due(phase: int) -> bool:
	return phase == WorldStateScript.Phase.DUSK and bool(board.call("done", &"key")) and not bool(board.call("done", &"cloud"))


func tick(phase: int) -> void:
	if state in [BUSY, SNEAK, DONE] or _house() == null:
		return
	var far := Lantern._far(player.global_position, spot())
	if state == OFF:
		if due(phase) and far < CAST_FROM and bool(ranch.call("scene_free")) \
				and (bool(board.call("sent", HER)) or StageActor.may_stand(HER)):
			_call()
	elif far > LEFT or not due(phase):
		strike()


func _house() -> Node3D:
	return ranch.get_node_or_null(^"Buildings/Depot") as Node3D


func _flat_at(at: Vector2) -> Vector3:
	var b := _house()
	return b.global_position + b.global_basis.x.normalized() * at.x + b.global_basis.z.normalized() * at.y


func _p(at: Vector2, up := 0.0) -> Vector3:
	return (ranch.call("_ground_point", _flat_at(at)) as Vector3) + Vector3(0, up, 0)


func spot() -> Vector3:
	return _p(SPOT) if _house() != null else Vector3.INF


## The top of the roof, under the vent.
func roof() -> Vector3:
	if _roof == INF:
		var from := _flat_at(VENT) + Vector3(0, 60, 0)
		var hit: Vector3 = board.call("house_hit", from, Vector3.DOWN)
		_roof = hit.y if hit != from else _flat_at(VENT).y + 17.0
	var p := _flat_at(VENT)
	return Vector3(p.x, _roof, p.z)


## Where the cloud is, `k` of the way: up off the grass, then level over the roof to the vent.
func sky(k: float) -> Vector3:
	var a := _p(SPOT)
	var b := roof() + Vector3(0, OVER, 0)
	var p := a.lerp(b, k)
	p.y = lerpf(a.y + 1.4, b.y, smoothstep(0.0, 0.3, k)) + 0.7 * sin(PI * k)
	return p


# --- what is there --------------------------------------------------------------------------------------------

func _call() -> void:
	alone = board.call("sent", HER)
	state = WAIT
	_set = Node3D.new()
	add_child(_set)
	_cloud = _make_cloud()
	_set.add_child(_cloud)
	_cloud.global_position = spot() + Vector3(0, 0.55, 0)
	_vent = GameProps.make(&"roof_vent")
	_set.add_child(_vent)
	_vent.global_position = roof() - Vector3(0, 0.1, 0)
	_basket = Node3D.new()
	_set.add_child(_basket)
	_basket.global_position = _flat_at(BASKET) * Vector3(1, 0, 1) + Vector3(0, roof().y + OVER - 0.9, 0)
	var w := GameProps.make(&"lookout_basket")
	_basket.add_child(w)
	var b := GameProps.make(&"balloon")
	GameProps.tint(b, Color(1.0, 0.83, 0.3))
	_basket.add_child(b)
	b.scale = Vector3.ONE * 4.2
	b.position.y = 5.2
	_lookout = Node3D.new()
	_basket.add_child(_lookout)
	var look: PonyLook = PonyLook.from_stock(Lantern.LOOK)
	var body := Visuals.build(load("res://data/ponies/%s.tres" % look.donor) as PonyData)
	if body != null:
		_lookout.add_child(body)
		PonyPaint.apply(body, look)
	CabinetScript._act(_lookout, &"idle")
	_lookout.scale = Vector3.ONE * 0.92
	_face_away(1.0)
	if not alone:
		_her = StageActor.spawn(_set, HER, _p(SPOT + Vector2(-1.8, 0.6)))
		_her.only_one()
		_her.face(_p(SPOT + Vector2(-3, 8)))
		_her.express(&"happy", 0.0)


## A heap of cloud you could hide two ponies in: the ones Dash leaves about, three of them.
func _make_cloud() -> Node3D:
	var c := Node3D.new()
	for b: Array in [[Vector3(0, 0.05, 0), 2.1, 0.0], [Vector3(-1.0, -0.15, 0.5), 1.6, 2.0], [Vector3(1.05, -0.1, -0.4), 1.65, 4.0], [Vector3(0.7, -0.2, 0.75), 1.5, 1.0], [Vector3(-0.75, -0.2, -0.75), 1.5, 5.2]]:
		var n := GameProps.make(&"cloud")
		c.add_child(n)
		n.position = b[0]
		n.scale = Vector3.ONE * float(b[1])
		n.rotation.y = b[2]
	return c


func strike() -> void:
	if _set != null:
		_set.queue_free()
	_set = null
	_her = null
	if state != DONE:
		state = OFF


# --- him ------------------------------------------------------------------------------------------------------------

## How long he looks elsewhere, and how long he looks: he gets quicker the nearer you are.
static func whistles_for(k: float, r: float) -> float:
	return lerpf(3.4, 1.7, k) * lerpf(0.65, 1.35, r)


static func looks_for(k: float, r: float) -> float:
	return lerpf(1.3, 1.9, k) * lerpf(0.7, 1.2, r)


func _face_away(k: float) -> void:
	# 0 at you, 1 the other way.
	var to := (sky(along) - _lookout.global_position) * Vector3(1, 0, 1)
	var at := Lantern._face_yaw(to)
	_lookout.global_rotation = Vector3(0, at + PI * 0.92 * k, 0)


func _watch(delta: float) -> void:
	_guard_t -= delta
	match guard_is:
		WHISTLING:
			if _guard_t <= 0.0:
				guard_is = TURNING
				_guard_t = WARNING
				_whistle.stop()
				_mark("!", Color(1.0, 0.85, 0.2))
		TURNING:
			_face_away(smoothstep(0.0, 1.0, _guard_t / WARNING))
			if _guard_t <= 0.0:
				guard_is = LOOKING
				_seen = false
				_guard_t = looks_for(along, randf())
		LOOKING:
			_face_away(0.0)
			if _moving > SETTLE and not _seen:
				_caught()
			if _guard_t <= 0.0:
				guard_is = WHISTLING
				_guard_t = whistles_for(along, randf())
				_whistle.play(randf() * 4.0)
				_lookout.create_tween().tween_method(_face_away, 0.0, 1.0, 0.35)


func _mark(text: String, c: Color) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 220
	l.outline_size = 60
	l.pixel_size = 0.006
	l.modulate = c
	l.outline_modulate = Color(0.25, 0.12, 0.2)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	_basket.add_child(l)
	l.position = Vector3(0, 2.3, 0)
	l.scale = Vector3.ONE * 0.2
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector3.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.5)
	tw.tween_property(l, "scale", Vector3.ONE * 0.01, 0.12)
	tw.tween_callback(l.queue_free)


func _caught() -> void:
	_seen = true
	strikes += 1
	Cinematic.shared(get_tree()).kick(0.06)
	if strikes < LOOKS:
		BarkScript.pop(_lookout, ["Did that cloud move?", "Clouds don't have knees."][strikes - 1], 2.2)
		_guard_t = maxf(_guard_t, 1.4)
		return
	# The fan.
	strikes = 0
	falls += 1
	BarkScript.pop(_lookout, "Shoo! Shoo, weather!", 2.2)
	SceneSound.play(_cues, &"whoosh_by", 0.0)
	_guard_t = 2.0
	var from := along
	_blown = true
	var tw := _cues.create_tween()
	tw.tween_method(func(k: float) -> void: along = lerpf(from, safe, k), 0.0, 1.0, 1.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void: _blown = false)


var _blown := false


# --- every frame -----------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _set == null or player == null:
		return
	if _vent != null and Lantern._far(player.global_position, spot()) < 45.0:
		_breathe(delta)
	if state == WAIT and not Cinematic.is_playing():
		_cloud.global_position = spot() + Vector3(0, 0.55 + 0.08 * sin(Time.get_ticks_msec() * 0.002), 0)
		if _her != null:
			_hop -= delta
			if _hop <= 0.0 and Lantern._far(player.global_position, spot()) < 26.0:
				_hop = 5.5
				_her.clip(&"hop")
				BarkScript.pop(_her, "Psst. Get in the cloud.", 2.6, HER)
	elif state == SNEAK:
		_sneak(delta)


## (Not while you look down it: it would be all there was to see.)
var _held_breath := false


## Warm air comes up the vent, a color at a time.
func _breathe(delta: float) -> void:
	_steam -= delta
	if _steam > 0.0 or _held_breath:
		return
	_steam = 0.28
	var ids: Array = RecitalScript.COLORS.keys()
	var c := Color(str((RecitalScript.COLORS[ids[randi() % ids.size()]] as Array)[0]))
	var s := GameProps.make(&"puff")
	_set.add_child(s)
	s.add_to_group(&"vent_puff")
	GameProps.tint(s, c, 0.5)
	s.global_position = _vent.global_position + Vector3(randf_range(-0.3, 0.3), 1.1, randf_range(-0.3, 0.3))
	s.scale = Vector3.ONE * 0.35
	var tw := s.create_tween()
	tw.tween_property(s, "global_position", s.global_position + Vector3(randf_range(-0.5, 0.5), 2.6, randf_range(-0.5, 0.5)), 2.2)
	tw.parallel().tween_property(s, "scale", Vector3.ONE * 0.9, 1.2)
	tw.tween_property(s, "scale", Vector3.ONE * 0.02, 0.5)
	tw.tween_callback(s.queue_free)


func _sneak(delta: float) -> void:
	_t += delta
	_watch(delta)
	var go := InputMap.has_action(&"move_forward") and Input.is_action_pressed(&"move_forward") and not _blown
	_moving = _moving + delta if go else 0.0
	if go:
		along = minf(1.0, along + (SPEED_ALONE if alone else SPEED) * delta / sky(0.0).distance_to(sky(1.0)))
		# A third, and two thirds: as far back as he can blow you.
		for k: float in [0.34, 0.67]:
			if along >= k and safe < k:
				safe = k
	if along >= 1.0:
		_over = true
	var p := sky(along)
	_cloud.global_position = p + Vector3(0, 0.1 * sin(_t * 2.0) + (0.12 * absf(sin(_t * 7.0)) if go else 0.0), 0)
	_cloud.rotation.z = 0.05 * sin(_t * 7.0) if go else lerpf(_cloud.rotation.z, 0.0, clampf(delta * 10.0, 0.0, 1.0))
	var f := (sky(minf(along + 0.03, 1.0)) - sky(maxf(along - 0.03, 0.0))) * Vector3(1, 0, 1)
	f = f.normalized()
	var right := f.cross(Vector3.UP)
	# In it to the shoulders, legs out of the bottom.
	player.global_position = _cloud.global_position - Vector3(0, 1.05, 0) + right * 0.55
	var vis := player.get_node_or_null(^"Visuals") as Node3D
	if vis != null:
		vis.rotation = Vector3(0, Lantern._face_yaw(f), 0)
	_trot(player.call("get_animation_player") if player.has_method("get_animation_player") else null, go)
	if _her != null:
		_her.global_position = _cloud.global_position - Vector3(0, 1.0, 0) - right * 0.55
		_her.rotation = Vector3(0, Lantern._face_yaw(f), 0)
		_trot(_her.anim, go)
	_rig.global_position = p - f * 7.5 + right * 3.4 + Vector3(0, 2.4, 0)
	_aim.global_position = p.lerp(_basket.global_position + Vector3(0, 1.2, 0), 0.38)


static func _trot(a: AnimationPlayer, go: bool) -> void:
	if a == null:
		return
	var clip := &"walk" if go else &"idle"
	if a.has_animation(clip) and a.current_animation != clip:
		a.play(clip, 0.1)


# --- E ----------------------------------------------------------------------------------------------------------------

func offer(p: Vector3) -> String:
	return "get in the cloud" if state == WAIT and Lantern._far(p, spot()) < 2.8 else ""


func use() -> bool:
	if offer(player.global_position) == "":
		return false
	_go()
	return true


func _go() -> void:
	state = BUSY
	var cin := Cinematic.shared(get_tree())
	_cues = Node3D.new()
	add_child(_cues)
	_rig = Node3D.new()
	_aim = Node3D.new()
	_cues.add_child(_rig)
	_cues.add_child(_aim)
	_whistle = AudioStreamPlayer.new()
	var tune := (load("res://assets/audio/scenes/heist/whistle.wav") as AudioStreamWAV).duplicate() as AudioStreamWAV
	tune.loop_mode = AudioStreamWAV.LOOP_FORWARD
	tune.loop_end = int(tune.get_length() * tune.mix_rate)
	_whistle.stream = tune
	_whistle.volume_db = -8.0
	_cues.add_child(_whistle)
	along = 0.0
	safe = 0.0
	strikes = 0
	_over = false
	_blown = false
	_t = 0.0
	guard_is = WHISTLING
	_guard_t = 3.5
	board.call("_quiet", true)
	var planters := player.find_children("HoofPlanter", "SkeletonModifier3D", true, false)
	for m in planters:
		(m as SkeletonModifier3D).active = false
	var key := "" if DisplayServer.get_name() == "headless" else InputDeviceScript.hint(&"move_forward")
	var shots: Array = []
	if not alone:
		shots.append({"time": 3.4, "fov": 33.0, "ease": "hold", "dof": "look",
			"setup": func() -> Dictionary:
				player.visible = false
				var f := _her.face_point()
				var o := -_her.global_basis.z.normalized()
				return {"from": f + o * 3.0 + Vector3(0.2, 0.1, 0), "look": f},
			"call": func() -> void:
				_her.express(&"smug")
				board.call("_after", 0.4, func() -> void: _her.speak("rainbowdash/cloud_nopony", "Nopony suspects a cloud.", cin))})
	shots.append({"follow": _rig, "from": Vector3.ZERO, "to": Vector3.ZERO, "look_node": _aim, "look_height": 0.0, "time": 600.0, "fov": 52.0, "dof_amount": 0.0,
		"until": func() -> bool: return _over,
		"caption": "%s  sneak      let go when he stops whistling" % key,
		"call": func() -> void:
			player.visible = true
			state = SNEAK
			_whistle.play()
			_sneak(0.0)})
	await cin.play(shots, {"freeze": [player], "host": ranch})
	_whistle.stop()
	if _over:
		state = BUSY
		await _look_down()
	for m in planters:
		if is_instance_valid(m):
			(m as SkeletonModifier3D).active = true
	board.call("_quiet", false)
	if is_instance_valid(_cues):
		_cues.queue_free()
	_cues = null
	player.visible = true
	var vis := player.get_node_or_null(^"Visuals") as Node3D
	if vis != null:
		vis.rotation = Vector3.ZERO
	ranch.call("_place_player", _p(SPOT + Vector2(1.0, 2.2), 0.1), 0.0)
	if not _over:
		if _her != null:
			_her.global_position = _p(SPOT + Vector2(-1.8, 0.6))
			_her.face(_p(SPOT + Vector2(-3, 8)))
		state = WAIT
		return
	board.call("finish", &"cloud")
	state = DONE
	strike()


# --- the vent ------------------------------------------------------------------------------------------------------------

## What is warm comes up it. Then something that is not warm air.
func _look_down() -> void:
	var cin := Cinematic.shared(get_tree())
	_held_breath = true
	for s: Node in get_tree().get_nodes_in_group(&"vent_puff"):
		s.queue_free()
	var top := _vent.global_position + Vector3(0, 1.3, 0)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.7, 0.85)
	glow.light_energy = 2.5
	glow.omni_range = 5.0
	_set.add_child(glow)
	glow.global_position = top
	var side := _house().global_basis.z.normalized()
	var across := _house().global_basis.x.normalized()
	var feather := GameProps.make(&"lone_feather")
	_set.add_child(feather)
	GameProps.tint(feather, Color(str((RecitalScript.COLORS.get(String(HER), ["8fd3f4", "ffffff"]) as Array)[0])) if alone else Color("f4d35e"))
	feather.visible = false
	var shots: Array = [
		{"from": top + side * 3.2 + Vector3(0, 2.2, 0), "to": top + side * 1.7 + Vector3(0, 2.4, 0), "look": top, "time": 4.6, "fov": 42.0,
			"call": func() -> void:
				_cloud.global_position = top - side * 0.4 + Vector3(0, 3.4, 0)
				player.visible = false
				if _her != null:
					_her.visible = false
				SceneSound.play(_cues, &"hush", -2.0)},
		# Up it comes, over and over, and hangs there.
		{"from": top + side * 2.6 + across * 1.0 + Vector3(0, 0.9, 0), "to": top + side * 2.2 + across * 0.8 + Vector3(0, 1.1, 0), "look": top + Vector3(0, 0.9, 0), "time": 5.0, "fov": 34.0, "dof": "look",
			"call": func() -> void:
				feather.visible = true
				var tw := feather.create_tween()
				tw.tween_method(func(k: float) -> void:
					feather.global_position = top + Vector3(0.25 * sin(k * 7.0), lerpf(-0.5, 0.95, k), 0.25 * cos(k * 6.0))
					feather.rotation = Vector3(0.6 * sin(k * 5.0), k * 5.0, 0.5 * cos(k * 6.0)), 0.0, 1.0, 4.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)}]
	if _her != null:
		shots.append({"time": 5.4, "fov": 32.0, "ease": "hold", "dof": "look",
			"setup": func() -> Dictionary:
				_her.visible = true
				_her.stop()
				_her.global_position = top - side * 1.2 + Vector3(0, 0.3, 0)
				_her.face(top + side * 6.0)
				if _her.flight != null:
					_her.flight.take_off(0.01)
				feather.global_position = _her.face_point() + side * 0.7 - Vector3(0, 0.45, 0)
				feather.rotation = Vector3(0.5, 0.4, 0.3)
				var f := _her.face_point()
				return {"from": f + side * 3.0 + across * 0.5 + Vector3(0, 0.1, 0), "look": f - Vector3(0, 0.12, 0)},
			"call": func() -> void:
				_her.express(&"gasp")
				board.call("_after", 1.8, func() -> void:
					_her.express(&"sad", 0.8)
					_her.speak("rainbowdash/cloud_feather", "That's not mine.", cin))})
	await cin.play(shots, {"freeze": [player], "host": ranch})
