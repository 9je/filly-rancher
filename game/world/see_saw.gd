extends Node3D
## THE SEE-SAW (docs/SHOW_MOMENTS.md 9; the show's "Applebuck Season"). Day 7, before Sunny Acres' door. The small one.
##
## MORNING  Rainbow Dash has a plan: a tower, a see-saw, Applejack comes down on the one end, Dash goes up from the other.
##          Applejack has been up for four days, picking apples. She comes down beside it. Flat.
## SHOVE    So you hold the see-saw under her. A mark shows where she is going to land. Four times, and the fourth is a good one.
##          Every miss makes the next one easier.
## AFTER    Up she goes, and round, and down, and into the sun over the door: there is a hole where its eye was. It is dark
##          in there. Something looks out. It blinks. Then there is a plaster on it, from the inside; nobody came out.
## FOR GOOD The sun over that door wears a plaster over its eye.
## Applejack or Dash sent: it never was.
##
## In the story: flags saw_met, saw_done.

const Steps := preload("res://systems/steps.gd")
const GameProps := preload("res://world/game_props.gd")
const GroundCue := preload("res://world/ground_cue.gd")
const SmashScript := preload("res://world/smash.gd")
const ReaderScript := preload("res://systems/reader.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const WorldStateScript := preload("res://systems/world_state.gd")
const PlayScript := preload("res://world/want_play.gd")
const SND := "res://assets/audio/scenes/"
const SOUNDS := {"saw": "zero/saw.ogg", "creak": "zero/creak.wav", "splat": "zero/splat.wav", "launch": "zero/launch.wav", "sun": "zero/sun.wav",
	"inside": "zero/inside.wav", "plaster": "zero/plaster.wav", "dizzy": "zero/dizzy.wav", "thump": "pinkies/thump.wav"}
const PROPS: Array[String] = ["ab_tower", "ab_saw", "ab_hole", "ab_plaster", "imp_bit_chunk"]
const FALLER := &"applejack"
const FLYER := &"rainbowdash"
const FIRST_DAY := 6
const PAY := 80
## The lane: its middle, which way it goes, and which way the lens is from it.
const MID := Vector2(-76.0, -1.5)
const LANE := Vector2(-0.6, 0.8)
const OUT := Vector2(0.8, 0.6)
const LENS := Vector2(-68.2, 11.0)
const TOWER := -5.4
const TOP := 5.72
const ARM := 2.3
const TILT := 0.36
const LEAST := -1.0
const MOST := 3.7
const NEAR := 80.0
const FAR := 105.0
const MEET := 13.0
const SPEED := 4.2
const TELL := 2.1
const FALL := 0.95
const NEED := 4

enum { CLOSED, WAIT, BUSY, HOME }
enum { NONE, AIM, DOWN, FLAT, CLIMB }

var ranch: Node3D
var player: CharacterBody3D
var ground_fn: Callable
var pay := Callable()
var state := CLOSED
var aj: StageActor
var dash: StageActor

## The part you play.
var mode := NONE
var over := false
var hits := 0
var misses := 0
var tries := 0
var target := 0.0
var saw := 1.4
var us := 0

var _day := -1
var _phase := -1
var _root: Node3D
var _cues: Node3D
var _tower: Node3D
var _saw: Node3D
var _plank: Node3D
var _mark: Decal
var _star: Sprite3D
var _smash: SmashScript
var _trail: Node3D
var _music: AudioStreamPlayer
var _kept := {}
var _asked := false
var _bodies: Array[Node] = []
var _t := 0.0
var _v := 0.0
var _you := 0.0
var _tilt := -TILT
var _tilt_v := 0.0
var _up := 0.0
var _up_v := 0.0
var _row := 0
var _from := Vector3.ZERO
var _creak := 0.0
var _dipped := false
var _hooves := false
var _told := ""


func setup(ranch_: Node3D, player_: CharacterBody3D, ground_: Callable) -> void:
	name = "SeeSaw"
	ranch = ranch_
	player = player_
	ground_fn = ground_
	set_process(false)


func _story() -> Object:
	var gs: Object = ranch.get("_game_state")
	return gs.get("story") if gs != null else null


func done() -> bool:
	return _story() != null and bool(_story().call("has_flag", "saw_done"))


## Both of them, or neither.
func sent_off() -> bool:
	var gone: Array = ranch.call("_delivered_named_ids") if ranch.has_method("_delivered_named_ids") else []
	return gone.any(func(s: Variant) -> bool: return StringName(str(s)) in [FALLER, FLYER])


func _g(at: Vector2, up := 0.0) -> Vector3:
	return Vector3(at.x, float(ground_fn.call(at.x, at.y)) + up, at.y)


## A place on the lane.
func on(u: float, up := 0.0, side := 0.0) -> Vector3:
	return _g(MID + LANE * u + OUT * side, up)


func here() -> Vector3:
	return _g(MID)


func _open() -> bool:
	return _day >= FIRST_DAY and _phase == WorldStateScript.Phase.DAY


func _free() -> bool:
	if player == null or Cinematic.is_playing() or not player.is_on_floor():
		return false
	return not ranch.has_method("_free_for_the_end") or bool(ranch.call("_free_for_the_end"))


func _flat(at: Vector2) -> float:
	return Vector2(player.global_position.x, player.global_position.z).distance_to(at)


func _sun() -> Node3D:
	return ranch.get_node_or_null(^"Buildings/Depot/AcresSun") as Node3D


# --- the clock's word --------------------------------------------------------------------------------------------------

func tick(phase: int, day: int) -> void:
	_phase = phase
	_day = day
	if _story() == null or player == null or state == BUSY:
		return
	if done():
		if state != HOME and _patch(true):
			state = HOME
		return
	var far := _flat(MID)
	match state:
		CLOSED:
			if _open() and far < NEAR and not sent_off() and _hear() and StageActor.may_stand(FALLER) and StageActor.may_stand(FLYER):
				_lay()
		WAIT:
			if not _open() or far > FAR:
				_send_home()
			elif not _ready_up():
				return
			elif far < MEET and _free():
				_begin()


func _hear() -> bool:
	if not _asked:
		_asked = true
		for id: String in SOUNDS:
			ReaderScript.ask(SND + SOUNDS[id])
		for id in PROPS:
			ReaderScript.ask(GameProps.DIR + id + ".glb")
		return false
	for id in PROPS:
		var path := GameProps.DIR + id + ".glb"
		if _kept.has(path):
			continue
		match ReaderScript.status(path):
			ResourceLoader.THREAD_LOAD_LOADED:
				_kept[path] = ReaderScript.take(path)
			ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				return false
			_:
				_kept[path] = null
	for id: String in SOUNDS:
		if _kept.has(id):
			continue
		match ReaderScript.status(SND + SOUNDS[id]):
			ResourceLoader.THREAD_LOAD_LOADED:
				_kept[id] = ReaderScript.take(SND + SOUNDS[id])
			ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				return false
			_:
				_kept[id] = null
	return true


func _put(id: StringName, at: Vector3, yaw := 0.0) -> Node3D:
	var n := GameProps.make(id)
	_root.add_child(n)
	n.global_position = at
	n.rotation.y = yaw
	return n


func _lay() -> void:
	state = WAIT
	PlayScript.fair(ranch, _day)
	_root = Node3D.new()
	_root.name = "Set"
	add_child(_root)
	_cues = Node3D.new()
	_root.add_child(_cues)
	_tower = _put(&"ab_tower", on(TOWER), atan2(LANE.x, LANE.y))
	saw = 1.4


## The rest of it, a thing a tick.
func _ready_up() -> bool:
	if _saw == null:
		# (Its -x end is the one with the X, and that is to the tower.)
		_saw = _put(&"ab_saw", on(saw), atan2(-LANE.y, LANE.x))
		_plank = _saw.find_child("Plank", true, false) as Node3D
		_solid(on(TOWER), Vector3(2.6, 5.8, 2.6))
		_solid(on(saw), Vector3(1.2, 1.4, 1.2))
		return false
	if _smash == null:
		_smash = SmashScript.new()
		_root.add_child(_smash)
		_smash.setup(func(x: float, z: float) -> float: return _g(Vector2(x, z)).y)
		_smash.kind(&"gold", &"imp_bit_chunk", Color(1.0, 0.78, 0.25), 24)
		return false
	if _mark == null:
		_mark = GroundCue.make(Color(1.0, 0.32, 0.22), 0.85, 2.4)
		_root.add_child(_mark)
		_mark.visible = false
		_star = Sprite3D.new()
		_star.texture = GroundCue.picture(&"ring")
		_star.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_star.shaded = false
		_star.no_depth_test = true
		_star.pixel_size = 0.008
		_star.modulate = Color(1.0, 0.42, 0.3)
		_star.visible = false
		_root.add_child(_star)
		_make_trail()
		return false
	if aj == null:
		aj = StageActor.spawn(_root, FALLER, _perch())
		aj.only_one()
		aj.face(on(4.0))
		aj.express(&"asleep")
		return false
	if dash == null:
		dash = StageActor.spawn(_root, FLYER, on(saw + ARM))
		dash.only_one()
		_seat()
		return false
	return true


func _solid(at: Vector3, size: Vector3) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = LayersScript.PROPS
	b.collision_mask = 0
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	b.add_child(c)
	_root.add_child(b)
	b.global_position = at + Vector3(0, size.y * 0.5, 0)
	b.rotation.y = atan2(LANE.x, LANE.y)
	_bodies.append(b)


func _perch() -> Vector3:
	return on(TOWER, TOP) + Vector3(LANE.x, 0, LANE.y) * 0.75


## Six ribbons, end to end behind her.
func _make_trail() -> void:
	_trail = Node3D.new()
	_root.add_child(_trail)
	for i in 6:
		var n := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.13, 1.0)
		n.mesh = q
		n.position = Vector3((i - 2.5) * 0.125, 0.5, 0)
		n.material_override = PonyRainbow.of(i)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_trail.add_child(n)
	_trail.visible = false


class PonyRainbow:
	const SIX: Array[String] = ["ee4144", "f37033", "fdf6af", "62bc4d", "1e98d3", "672f89"]
	static var _mats: Array[StandardMaterial3D] = []

	static func of(i: int) -> StandardMaterial3D:
		if _mats.is_empty():
			for c in SIX:
				var m := StandardMaterial3D.new()
				m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				m.cull_mode = BaseMaterial3D.CULL_DISABLED
				m.albedo_color = Color(c)
				_mats.append(m)
		return _mats[i]


## From there to there, flat to the lens.
func _streak(from: Vector3, to: Vector3) -> void:
	var d := to - from
	var cam := get_viewport().get_camera_3d()
	if d.length() < 0.2 or cam == null:
		_trail.visible = false
		return
	var y := d.normalized()
	var x := y.cross(cam.global_position - (from + to) * 0.5).normalized()
	if x.length() < 0.5:
		return
	_trail.visible = true
	_trail.global_transform = Transform3D(Basis(x, d, x.cross(y)), from)


func _send_home() -> void:
	set_process(false)
	_quit()
	state = CLOSED
	if is_instance_valid(_root):
		_root.queue_free()
	_root = null
	_cues = null
	_tower = null
	_saw = null
	_plank = null
	_mark = null
	_star = null
	_smash = null
	_trail = null
	aj = null
	dash = null
	_bodies.clear()
	_asked = false
	_kept.clear()
	_dip(false)


func _exit_tree() -> void:
	_dip(false)


func _dip(is_on: bool) -> void:
	if _dipped != is_on and ranch != null and ranch.has_method("_music_dip"):
		_dipped = is_on
		ranch.call("_music_dip", is_on)


# --- what it looks like ------------------------------------------------------------------------------------------------

func snd(id: String, at: Vector3, db := 0.0, pitch := 1.0) -> void:
	var s := _kept.get(id) as AudioStream
	if s == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.volume_db = db
	p.pitch_scale = pitch
	p.unit_size = 14.0
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)
	p.play()


func _seat() -> void:
	_saw.global_position = on(saw)
	_plank.rotation.z = _tilt
	if dash != null and mode != NONE or state == WAIT:
		if dash != null:
			dash.global_position = _plank.to_global(Vector3(ARM, 0.17, 0)) + Vector3(0, _up, 0)
			dash.face(on(TOWER))


## Where the X is.
func _x_at() -> Vector3:
	return _plank.to_global(Vector3(-ARM, 0.17, 0))


func _line(text: String, who: StringName = &"") -> void:
	if _told != text:
		_told = text
		_cin().line(text, who)


func _cin() -> Cinematic:
	return Cinematic.shared(get_tree())


# --- the part you play ---------------------------------------------------------------------------------------------------

func start() -> void:
	over = false
	hits = 0
	misses = 0
	tries = 0
	_row = 0
	_t = 0.0
	_v = 0.0
	saw = 1.4
	_you = saw
	_tilt = -TILT
	_tilt_v = 0.0
	_up = 0.0
	_up_v = 0.0
	_told = ""
	player.visible = true
	_hoof_plant(false)
	aj.visible = true
	dash.visible = true
	dash.clip(&"idle")
	dash.express(&"cocky")
	_music = AudioStreamPlayer.new()
	_music.stream = _kept.get("saw") as AudioStream
	_music.volume_db = -8.0
	_music.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	add_child(_music)
	_music.finished.connect(_music.play)
	_music.play()
	_aim()
	set_process(true)
	_tick(0.0)


func _hoof_plant(is_on: bool) -> void:
	if _hooves == not is_on:
		return
	_hooves = not is_on
	for m in player.find_children("HoofPlanter", "SkeletonModifier3D", true, false):
		(m as SkeletonModifier3D).active = is_on


func _quit() -> void:
	mode = NONE
	set_process(false)
	_hoof_plant(true)
	if is_instance_valid(_music):
		_music.queue_free()
	_music = null
	for n: Variant in [_mark, _star]:
		if is_instance_valid(n):
			(n as Node3D).visible = false


## Up there, swaying: that is where she will go.
func _aim() -> void:
	mode = AIM
	_t = 0.0
	tries += 1
	# Never where it stands already; a little kinder every time she has come down beside it.
	var spots := [-2.7, 1.2, -1.2, 0.8, -3.0, 0.2]
	target = spots[(tries - 1) % spots.size()]
	target = lerpf(target, saw - ARM, clampf(_row * 0.45, 0.0, 0.95))
	aj.stop()
	aj.rotation = Vector3.ZERO
	aj.global_position = _perch()
	aj.face(on(4.0))
	aj.clip(&"idle")
	aj.express(&"asleep")
	_mark.visible = true
	_star.visible = true


func _process(delta: float) -> void:
	var c := Time.get_ticks_usec()
	if mode != NONE:
		_tick(minf(delta, 0.05))
	us = Time.get_ticks_usec() - c


func _tick(delta: float) -> void:
	_t += delta
	# You, and what you have hold of. Right, in the picture, is to the tower.
	var ax := -PlayScript._axis(&"move_left", &"move_right")
	_v = lerpf(_v, ax * SPEED, 1.0 - exp(-7.0 * delta))
	saw = clampf(saw + _v * delta, LEAST, MOST)
	if saw <= LEAST or saw >= MOST:
		_v = 0.0
	_you = saw
	_creak -= delta
	if absf(_v) > 1.5 and _creak <= 0.0:
		_creak = 0.7
		snd("creak", on(saw), -8.0, randf_range(0.9, 1.2))
	var way := LANE * signf(_v) if absf(_v) > 0.5 else -OUT
	player.global_position = on(_you, 0.0, 1.35)
	player.velocity = Vector3.ZERO
	var vis := player.get_node_or_null(^"Visuals") as Node3D
	if vis != null:
		vis.rotation = Vector3(0, lerp_angle(vis.rotation.y, atan2(-way.x, -way.y), 1.0 - exp(-12.0 * delta)), 0)
	var an: AnimationPlayer = player.call("get_animation_player") if player.has_method("get_animation_player") else null
	var id: StringName = Steps.of(self).pick(_v, delta, [[0.8, &"trot"]])
	if an != null and an.has_animation(id) and an.current_animation != id:
		an.play(id, 0.12)
	# The plank, and whoever is on the far end of it.
	if _tilt_v != 0.0:
		_tilt = clampf(_tilt + _tilt_v * delta, -TILT, TILT)
		if _tilt >= TILT and _tilt_v > 0.0 and _up <= 0.0 and _up_v <= 0.0:
			_tilt_v = -0.9
	if _up_v != 0.0 or _up > 0.0:
		_up_v -= 9.0 * delta
		_up += _up_v * delta
		if _up <= 0.0 and _up_v < 0.0:
			_up = 0.0
			_up_v = 0.0
			_tilt = -TILT
			_tilt_v = 0.0
			snd("thump", on(saw + ARM), -4.0, 1.2)
			dash.clip(&"idle")
			dash.express(&"determined")
	_seat()
	match mode:
		AIM:
			var k := clampf(_t / TELL, 0.0, 1.0)
			# It sways as she does, and then it is there.
			var at := target + 1.3 * (1.0 - k) * sin(_t * 4.2)
			_show_mark(at, 1.5 - 0.5 * k)
			aj.rotation.z = 0.16 * sin(_t * 4.2)
			if _t >= TELL:
				mode = DOWN
				_t = 0.0
				_from = _perch()
				aj.clip(&"jump", 0.05)
		DOWN:
			var k := clampf(_t / FALL, 0.0, 1.0)
			_show_mark(target, 1.0)
			var to := on(target, 0.5)
			aj.global_position = Vector3(lerpf(_from.x, to.x, k), lerpf(_from.y, to.y, k * k) + 1.6 * k * (1.0 - k), lerpf(_from.z, to.z, k))
			aj.rotation.x = -0.9 * k
			aj.rotation.z = 0.0
			if k >= 1.0:
				_land()
		FLAT:
			if _t > 1.0:
				_t = 0.0
				if over:
					return
				mode = CLIMB
				aj.rotation = Vector3.ZERO
				var foot := on(TOWER - 1.6)
				aj.clip(&"trot")
				aj.face(on(TOWER - 1.6, 0.0, 1.8))
				aj.glide([on(TOWER, 0.0, 2.1), on(TOWER - 1.6, 0.0, 1.2), foot, on(TOWER - 1.0, TOP), _perch()], 2.1)
		CLIMB:
			if _t > 0.7:
				aj.face(on(4.0))
			if _t > 2.15:
				_aim()


func _show_mark(u: float, size: float) -> void:
	GroundCue.set_radius(_mark, 0.85 * size)
	_mark.global_position = on(u)
	_star.global_position = on(u, 1.75 + 0.12 * sin(_t * 7.0))
	_star.scale = Vector3.ONE * size * 0.7


func reach() -> float:
	return 0.8 + 0.3 * _row


func _land() -> void:
	mode = FLAT
	_t = 0.0
	_mark.visible = false
	_star.visible = false
	aj.clip(&"lie", 0.03)
	aj.rotation.x = 0.0
	var off := absf(target - (saw - ARM))
	if off < reach():
		hits += 1
		_row = _row / 2
		aj.global_position = _x_at() - Vector3(0, 0.9, 0)
		_tilt_v = 9.0
		_smash.dust(_x_at(), 0.7)
		_cin().kick(0.06 + 0.03 * hits)
		if hits >= NEED:
			_done()
			return
		snd("launch" if hits > 1 else "thump", on(saw), -2.0, 0.8 + 0.2 * hits)
		_up = 0.05
		_up_v = 3.0 + 3.4 * hits
		dash.clip(&"startle" if hits == 1 else &"jump", 0.05)
		dash.express(&"gasp")
		_calls(dash, HERS[hits - 1])
	else:
		misses += 1
		_row += 1
		aj.global_position = on(target)
		aj.squash(Vector3(0, 1, 0), 0.45, 0.5)
		snd("splat", on(target), 0.0, randf_range(0.92, 1.1))
		_smash.dust(on(target, 0.2), 0.8)
		_cin().kick(0.05)
		dash.express(&"deadpan")
		_calls(aj, FLATS[(misses - 1) % 3])


func _done() -> void:
	over = true
	mode = NONE
	set_process(false)
	_line("")


func shot() -> Dictionary:
	var lens := _g(LENS, 4.6)
	return {"from": lens, "to": lens, "look": on(0.4, 2.7), "time": 600.0, "fov": 46.0, "ease": "hold", "dof_amount": 0.0, "sets": false,
		"until": func() -> bool: return over, "caption": "Shove it under her!    %s %s" % [PlayScript.key(&"move_left"), PlayScript.key(&"move_right")], "call": start}


# --- the film --------------------------------------------------------------------------------------------------------------

func _later(secs: float, f: Callable) -> void:
	var tw := _cues.create_tween()
	tw.tween_interval(secs)
	tw.tween_callback(f)


## [her take, what is on the screen], while you play: Dash's after each launch, Applejack's after each miss.
const HERS := [["hop", "That's a HOP. I need a LAUNCH!"], ["better", "Better. HARDER!"], ["almost", "ALMOST! AGAIN!"]]
const FLATS := [["get", "Did I get it?"], ["now", "How 'bout now?"], ["morning", "Is it mornin'?"]]

func _calls(who: StageActor, row: Array) -> void:
	_told = row[1]
	say(who, row[0], row[1])


func say(who: StageActor, take: String, text: String) -> void:
	who.speak("%s/saw_%s" % [who.id, take], text, _cin())


func hall(id: String, db := 0.0) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = _kept.get(id) as AudioStream
	p.volume_db = db
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


func _begin() -> void:
	state = BUSY
	_story().call("set_flag", "saw_met")
	for b in _bodies:
		if is_instance_valid(b):
			b.queue_free()
	_bodies.clear()
	var shots := _morning()
	shots.append(shot())
	shots.append_array(_up_and_down())
	var hidden := StageActor.clear_set(ranch, here(), 16.0)
	_dip(true)
	player.visible = false
	await _cin().play(shots, {"freeze": [player], "host": ranch})
	player.visible = true
	StageActor.restore_set(hidden)
	_dip(false)
	if not is_inside_tree():
		return
	_quit()
	_story().call("set_flag", "saw_done")
	if pay.is_valid():
		pay.call(PAY)
	_patch(true)
	_send_home()
	state = HOME
	_stand_player(on(1.0, 0.0, 2.5), _g(Vector2(-84.8, -1.0)))


func _stand_player(at: Vector3, toward: Vector3) -> void:
	player.global_position = at + Vector3(0, 0.05, 0)
	player.velocity = Vector3.ZERO
	var d := toward - at
	var yaw := atan2(-d.x, -d.z)
	var vis := player.get_node_or_null(^"Visuals") as Node3D
	if vis != null:
		vis.rotation = Vector3(0, yaw, 0)
	if player.has_method("reset_tick_blend"):
		player.call("reset_tick_blend")
	var rig := player.get_node_or_null(^"CameraPivot/CameraRig")
	if rig != null and rig.has_method("reset_look"):
		rig.call("reset_look", yaw)


func _face_shot(a: StageActor, off: Vector3, secs: float, fov: float, call: Callable, up := 0.0) -> Dictionary:
	return {"time": secs, "fov": fov, "dof": "look", "sets": false, "as_framed": true, "from": here(), "look": here(), "setup": func() -> Dictionary:
			var f := a.face_point()
			return {"from": f + off, "to": f + off * 0.9, "look": f + Vector3(0, up, 0)},
		"call": call}


func _morning() -> Array:
	var lens := _g(LENS, 4.6)
	var out := Vector3(OUT.x, 0, OUT.y)
	var lane := Vector3(LANE.x, 0, LANE.y)
	return [
		{"from": lens + Vector3(0.6, -2.6, 0.6), "to": lens + Vector3(0, -1.6, 0), "look": on(-1.0, 2.2), "look_to": on(-1.2, 3.1), "time": 3.6, "fov": 48.0, "sets": false, "as_framed": true, "dof_amount": 0.0,
			"call": func() -> void:
				_tilt = -TILT
				_seat()
				dash.global_position = _plank.to_global(Vector3(ARM, 0.17, 0))
				dash.face(on(TOWER))
				say(dash, "plan", "You jump. I FLY. Got it?")},
		_face_shot(aj, out * 1.6 + lane * 1.5 + Vector3(0, -0.15, 0), 3.5, 40.0, func() -> void:
			_cin().line("")
			aj.express(&"asleep", 0.0)
			say(aj, "four", "Been up four days. Never better.")),
		# The first one goes beside it.
		{"from": lens + Vector3(0, -1.4, 0), "to": lens + Vector3(-0.6, -2.0, -0.9), "look": on(-1.8, 2.4), "look_to": on(-1.8, 0.9), "time": 3.4, "fov": 44.0, "sets": false, "as_framed": true, "dof_amount": 0.0,
			"call": func() -> void:
				_cin().line("")
				_drop_beside()
				_later(1.65, func() -> void: say(aj, "get", "Did I get it?"))},
		_face_shot(dash, -lane * 1.3 + out * 1.2 + Vector3(0, 0.05, 0), 2.8, 40.0, func() -> void:
			dash.express(&"deadpan", 0.0)
			say(dash, "hold", "You. Hold it UNDER her.")),
	]


func _drop_beside() -> void:
	var from := _perch()
	var to := on(-2.7)
	var tw := aj.create_tween()
	aj.clip(&"jump", 0.05)
	tw.tween_method(func(k: float) -> void:
		aj.global_position = Vector3(lerpf(from.x, to.x, k), lerpf(from.y, to.y, k * k) + 1.6 * k * (1.0 - k), lerpf(from.z, to.z, k)), 0.0, 1.0, FALL)
	tw.tween_callback(func() -> void:
		aj.clip(&"lie", 0.03)
		aj.squash(Vector3(0, 1, 0), 0.45, 0.5)
		snd("splat", to, 1.0)
		_smash.dust(to + Vector3(0, 0.2, 0), 0.8)
		_cin().kick(0.07))


func _up_and_down() -> Array:
	var sun := _sun()
	var at := sun.global_position if sun != null else Vector3(-84.8, here().y + 6.45, -1.0)
	var lens := _g(LENS, 2.2)
	var eye := _eye_at(at)
	return [
		{"from": lens, "to": lens + Vector3(0, -0.5, 0), "look": on(1.5, 3.2), "look_to": on(3.0, 13.0), "time": 2.6, "fov": 56.0, "sets": false, "as_framed": true, "dof_amount": 0.0,
			"call": func() -> void:
				_quit()
				_cin().line("")
				player.visible = false
				_tilt = TILT
				_plank.rotation.z = TILT
				_saw.global_position = on(saw)
				aj.stop()
				aj.rotation = Vector3.ZERO
				aj.global_position = _x_at() - Vector3(0, 0.0, 0)
				aj.face(on(6.0))
				aj.clip(&"lie", 0.0)
				hall("launch", 2.0)
				_cin().kick(0.12)
				var from := _plank.to_global(Vector3(ARM, 0.2, 0))
				_shoot(from, from + Vector3(LANE.x * 9.0, 46.0, LANE.y * 9.0), 2.0)
				_later(0.5, func() -> void:
					dash.speak("rainbowdash/saw_applejack", "APPLEJAAAACK!")
					_cin().line("APPLEJAAAACK!", FLYER, 1.3))},
		{"time": 2.8, "fov": 40.0, "dof": "look", "sets": false, "as_framed": true, "from": here(), "look": here(), "setup": func() -> Dictionary:
				_trail.visible = false
				var f := aj.face_point()
				return {"from": f + Vector3(OUT.x * 1.7, 0.2, OUT.y * 1.7) + Vector3(LANE.x, 0, LANE.y) * 0.9, "look": f + Vector3(0, 0.05, 0)},
			"call": func() -> void:
				aj.express(&"asleep", 0.0)
				say(aj, "welcome", "Yer welcome.")},
		# Down again. It is right over the door.
		{"from": at + Vector3(8.6, -2.4, 3.4), "to": at + Vector3(7.6, -2.0, 3.0), "look": at + Vector3(0, 0.6, 0), "time": 4.4, "fov": 46.0, "sets": false, "as_framed": true, "dof_amount": 0.0,
			"call": func() -> void:
				_cin().line("")
				aj.visible = false
				# (Out of the sky, behind the lens.)
				_shoot(at + Vector3(26.0, 17.0, 5.0), eye + Vector3(0.75, -0.1, 0), 0.55)
				_later(0.55, func() -> void: _hit(at, eye))},
		# Where its eye was.
		{"from": eye + Vector3(2.7, 0.12, 0.35), "to": eye + Vector3(1.5, 0.06, 0.2), "look": eye, "time": 5.4, "fov": 36.0, "sets": false, "as_framed": true, "dof_amount": 0.0,
			"call": func() -> void:
				dash.visible = false
				_trail.visible = false
				hall("inside", 0.0)
				_looks_out(eye)},
		{"from": at + Vector3(6.2, -1.6, 1.4), "to": at + Vector3(5.6, -1.5, 1.2), "look": at + Vector3(0, -0.1, 0), "time": 3.0, "fov": 42.0, "sets": false, "as_framed": true, "dof_amount": 0.0,
			"call": func() -> void:
				if is_instance_valid(_looker):
					_looker.visible = false
				_later(0.5, func() -> void:
					hall("plaster", 0.0)
					var p := _patch(true)
					if p != null:
						p.scale = Vector3.ONE * 0.02
						p.create_tween().tween_property(p, "scale", Vector3.ONE * PATCH, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
						_cin().kick(0.02))},
		{"time": 3.8, "fov": 42.0, "dof": "look", "sets": false, "as_framed": true, "from": here(), "look": here(), "setup": func() -> Dictionary:
				dash.stop()
				dash.visible = true
				dash.rotation = Vector3.ZERO
				dash.global_position = _g(Vector2(-79.6, 0.6))
				dash.clip(&"idle", 0.0)
				dash.face(dash.global_position + Vector3(2.0, 0, 1.0))
				var f := dash.face_point()
				return {"from": f + Vector3(1.9, -0.05, 0.95), "to": f + Vector3(1.7, -0.05, 0.85), "look": f + Vector3(0, 0.05, 0)},
			"call": func() -> void:
				dash.express(&"dazed", 0.0)
				hall("dizzy", -8.0)
				_later(0.9, func() -> void: dash.express(&"worried", 0.1))
				_later(0.9, func() -> void: say(dash, "blink", "...It BLINKED."))},
	]


## Head first, and her colors behind her.
func _shoot(from: Vector3, to: Vector3, secs: float) -> void:
	dash.stop()
	dash.visible = true
	dash.express(&"gasp", 0.0)
	dash.clip(&"struggle", 0.0)
	var y := (to - from).normalized()
	var tw := dash.create_tween()
	tw.tween_method(func(k: float) -> void:
		var at := from.lerp(to, k)
		# (She is drawn standing, her nose to -z: it goes first.)
		dash.global_transform = Transform3D(Basis.looking_at(y, Vector3.RIGHT if absf(y.y) > 0.9 else Vector3.UP), at - y * 0.6)
		_streak(from.lerp(at, 0.0 if from.distance_to(at) < 14.0 else 1.0 - 14.0 / from.distance_to(at)), at - y * 0.8), 0.0, 1.0, secs)


func _hit(at: Vector3, eye: Vector3) -> void:
	hall("sun", 2.0)
	_cin().kick(0.22)
	_trail.visible = false
	_patch(false)
	_smash.burst(&"gold", eye + Vector3(0.3, 0, 0), 14, Vector3(4.0, 3.0, 0), 3.5, 1.0)
	var sun := _sun()
	if sun != null:
		var was := sun.rotation.z
		var tw := sun.create_tween()
		tw.tween_method(func(k: float) -> void: sun.rotation.z = was + 0.16 * sin(k * 26.0) * (1.0 - k), 0.0, 1.0, 1.6)
	# In to the shoulders; then she comes out of it.
	dash.global_transform = Transform3D(Basis.looking_at(Vector3(-1, 0, 0), Vector3.UP), eye + Vector3(0.52, -1.42, 0))
	_later(1.9, func() -> void:
		var from := dash.global_position
		dash.create_tween().tween_method(func(k: float) -> void:
			dash.global_position = from + Vector3(1.4 * k, 1.2 * k - 9.0 * k * k, 0.3 * k), 0.0, 1.0, 0.8))


# --- the sun's eye ------------------------------------------------------------------------------------------------------------

const PATCH := 1.0
## On the sun as it is made (props_apple.py sunface): its left eye, seen from before it.
const EYE := Vector3(-0.22, 0.14, 0.085)

func _eye_at(at: Vector3) -> Vector3:
	var sun := _sun()
	return sun.to_global(EYE) if sun != null else at


## The hole, and `shut`: the plaster over it. It hangs there for good.
func _patch(shut: bool) -> Node3D:
	var sun := _sun()
	if sun == null:
		return null
	var hole := sun.get_node_or_null(^"Hole") as Node3D
	if hole == null:
		hole = GameProps.make(&"ab_hole")
		hole.name = "Hole"
		sun.add_child(hole)
		hole.position = EYE
	var p := sun.get_node_or_null(^"Plaster") as Node3D
	if shut and p == null:
		p = GameProps.make(&"ab_plaster")
		p.name = "Plaster"
		sun.add_child(p)
		p.position = EYE + Vector3(0, 0, 0.05)
		p.scale = Vector3.ONE * PATCH
	return p


var _looker: Node3D

## An eye, from the dark. It looks here, it looks there, it looks at you.
func _looks_out(eye: Vector3) -> void:
	_looker = Node3D.new()
	_root.add_child(_looker)
	_looker.global_position = eye + Vector3(0.075, 0, 0)
	_looker.rotation.y = PI * 0.5
	var parts: Array[Node3D] = []
	for row: Array in [[0.19, Color("f3ead6"), 0.0], [0.105, Color("7d8f86"), 0.004], [0.055, Color("14101a"), 0.008], [0.022, Color("ffffff"), 0.012]]:
		var m := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = row[0]
		c.bottom_radius = row[0]
		c.height = 0.004
		c.radial_segments = 28
		m.mesh = c
		m.rotation.x = PI * 0.5
		m.position.z = row[2]
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = row[1]
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_looker.add_child(m)
		parts.append(m)
	_looker.scale = Vector3(1, 0.01, 1)
	_looker.visible = false
	var tw := _looker.create_tween()
	var look := func(x: float, y: float) -> void:
		parts[1].position = Vector3(x, y, 0.004)
		parts[2].position = Vector3(x * 1.1, y * 1.1, 0.008)
		parts[3].position = Vector3(x * 1.1 + 0.03, y * 1.1 + 0.035, 0.012)
	tw.tween_interval(1.3)
	tw.tween_callback(func() -> void:
		_looker.visible = true
		look.call(-0.06, 0.02))
	tw.tween_property(_looker, "scale:y", 1.0, 0.16)
	tw.tween_interval(0.8)
	tw.tween_callback(func() -> void: look.call(0.065, -0.01))
	tw.tween_interval(0.8)
	tw.tween_callback(func() -> void: look.call(0.0, 0.0))
	tw.tween_interval(0.9)
	tw.tween_property(_looker, "scale:y", 0.02, 0.07)
	tw.tween_property(_looker, "scale:y", 1.0, 0.09)
	tw.tween_interval(0.5)
	tw.tween_property(_looker, "scale:y", 0.02, 0.1)
	tw.tween_callback(func() -> void: _looker.visible = false)
