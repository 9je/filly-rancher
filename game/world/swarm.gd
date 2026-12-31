extends Node3D
## SWARM OF THE CENTURY (docs/SHOW_MOMENTS.md; the show's season 1). A story you act in, from Day 11: the town, and the
## road out of it.
##
## One is adorable. By lunch they are on everything. Pinkie is after a tuba, and nopony listens. Her instruments lie
## about town, each under a cloud of them: take one, and it is on her back and in the tune, and the cloud falls in
## behind. They go exactly the way you went (world/parasprites.gd). Lead them out by the meadow road, and keep it
## moving: stand about, and the last of them drift off to lunch. There is no losing: go by and they fall in again.
## At the end up they go. All but a few. Those turn off to Sunny Acres' back fence, where somepony has hung bunting.
## AFTER  One sleeps in a hat by the town road. Nopony has claimed the hat.
## If you sent Pinkie, her drum lies on the road by itself and goes on your own back.
##
## State is in the story: flags swarm_met, swarm_done.

const Steps := preload("res://systems/steps.gd")
const GameProps := preload("res://world/game_props.gd")
const GroundCue := preload("res://world/ground_cue.gd")
const Parasprites := preload("res://world/parasprites.gd")
const BarkScript := preload("res://ui/bark.gd")
const WorldStateScript := preload("res://systems/world_state.gd")
const LayersScript := preload("res://world/collision_layers.gd")

const HER := &"pinkiepie"
const FIRST_DAY := 10
const SND := "res://assets/audio/scenes/swarm/"
const SPOT := Vector2(-45.0, -20.0)
## What lies where, how many are on it, and where they fly off with it as you come (docs: a walk of about 300 m, round
## the town and out). In the order the light on the grass has them.
const LAID: Array[Dictionary] = [
	{"id": &"accordion", "at": Vector2(-38.0, -6.0), "n": 120, "say": "take the accordion", "flits": [Vector2(-43.5, 0.0)]},
	{"id": &"banjo", "at": Vector2(-9.0, -11.0), "n": 130, "say": "take the banjo", "flits": [Vector2(6.0, -4.0), Vector2(18.0, -10.0)]},
	{"id": &"harmonica", "at": Vector2(-9.0, -32.5), "n": 120, "say": "take the harmonica", "flits": [Vector2(-18.0, -27.0)]},
	{"id": &"tuba", "at": Vector2(-39.0, -35.0), "n": 140, "say": "take the tuba", "flits": [Vector2(-39.5, -43.5), Vector2(-57.0, -28.0)]},
]
## Flown round by here, [instrument, flight]: straight, it went through a house (2026-12-26).
const ROUND := {Vector2i(1, 0): Vector2(3.5, -8.0), Vector2i(1, 1): Vector2(13.5, -4.0), Vector2i(3, 1): Vector2(-43.0, -32.0)}
## The rest of them, at table. They fall in as the band goes by.
const TABLES: Array[Vector2] = [Vector2(-45.5, -12.0), Vector2(-3.0, -5.0), Vector2(-15.0, -29.0), Vector2(-41.0, -30.0), Vector2(-62.0, -24.0)]
const AT_TABLE := 60
## You are this near, and off they go with it; it takes them so long.
const SHY := 6.5
const FLIT := 1.5
const GO_BY := 5.0
const LAYERS: Array[StringName] = [&"drum", &"harmonica", &"banjo", &"accordion", &"tuba"]
## Out of town: the open meadow over the road, north of Sunny Acres.
const OUT := Vector2(-66.0, -44.0)
const OUT_R := 6.0
const CAST_FROM := 70.0
const CAST_TILL := 130.0
const REACH := 2.6
## Slower than this is standing about, and a band that stands about is lunch. (Not "too fast": her plain gallop is 7.8.)
const STILL := 1.0
## Seconds of that before the last cloud lets go.
const LOSE := 4.0
const BEATS := 2.0
const PAY := 140
## Where she comes, behind you, in metres of your way.
const HEEL := 1.9

## WALKED OFF: so far (metres) from every place it goes by, for so many seconds; or so long with nothing taken and nothing chased.
## Then they go on without you. (It marched till dusk with nopony at its head, and no other story could begin meanwhile; a
## reviewer's find, 2026-12-31.)
const LET_GO := 24.0
const LET_SECS := 5.0
const NO_NEWS := 120.0
## She has not gone home while you can see her; and hello again is for who has been this far off.
const OFF_AGAIN := 14.0

enum { CLOSED, WAIT, MARCH, BUSY, HOME, GOES_ON }

var ranch: Node3D
var player: CharacterBody3D
var ground_fn: Callable
## Pays `n` bits, with the toast (ranch.gd).
var pay := Callable()
var state := CLOSED
var her: StageActor
var crowd: Node3D
## Instruments she has, by their number in LAID.
var has: Array[int] = []
var slips := 0

var _day := -1
var _phase := -1
var _root: Node3D
var _cues: Node3D
var _things: Array[Node3D] = []
var _ring: Decal
var _alone := false
var _music: AudioStreamPlayer
var _t := 0.0
var _hot := 0.0
var _fray := 0.0
var _said_stop := false
## Not before this do those at table fall in again (they have only just sat down).
var _lunch := 0.0
## For each instrument: how many times it has been flown off with, and the seconds left of this flight.
var _flits: Array[int] = []
var _air: Array[float] = []
var _way: Array[Vector3] = []
var _dipped := false


func setup(ranch_: Node3D, player_: CharacterBody3D, ground_: Callable) -> void:
	name = "Swarm"
	ranch = ranch_
	player = player_
	ground_fn = ground_


func _story() -> Object:
	var gs: Object = ranch.get("_game_state")
	return gs.get("story") if gs != null else null


func _flag(id: String) -> bool:
	return _story() != null and bool(_story().call("has_flag", id))


func done() -> bool:
	return _flag("swarm_done")


func sent_off() -> bool:
	var ids: Array = ranch.call("_delivered_named_ids") if ranch.has_method("_delivered_named_ids") else []
	return ids.any(func(id: Variant) -> bool: return StringName(str(id)) == HER)


func _open() -> bool:
	if _day < FIRST_DAY:
		return false
	return _phase == WorldStateScript.Phase.DAY or _phase == WorldStateScript.Phase.DUSK and state == MARCH


func here() -> Vector3:
	return _g(SPOT)


func _g(at: Vector2, up := 0.0) -> Vector3:
	return Vector3(at.x, float(ground_fn.call(at.x, at.y)) + up, at.y)


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _free() -> bool:
	if player == null or Cinematic.is_playing() or not player.is_on_floor():
		return false
	return not ranch.has_method("_free_for_the_end") or bool(ranch.call("_free_for_the_end"))


## The clock's word, a few times a second: the phase and the day (0-based).
func tick(phase: int, day: int) -> void:
	_phase = phase
	_day = day
	if _story() == null or player == null or state == BUSY:
		return
	var far := _flat(player.global_position, here())
	if far > OFF_AGAIN:
		_just_left = false
	if done():
		if state == CLOSED and _open() and far < CAST_FROM:
			_lay_hat()
		elif state == HOME and (far > CAST_TILL or not _open()):
			_send_home()
		return
	if state == CLOSED:
		_alone = sent_off()
		if _open() and far < CAST_FROM + 25.0 and not _alone:
			StageActor.at_hand(HER)
		if _open() and far < CAST_FROM and (_alone or StageActor.may_stand(HER)):
			_lay()
	elif not _open() or state == WAIT and far > CAST_TILL:
		# (Night comes on a line half made: she is there again in the morning, and so are they.)
		_send_home()
	elif state == WAIT and _free() and far < 7.0 and not _just_left:
		_meet()
	elif state == GOES_ON and not _just_left and _free() and her != null and _flat(player.global_position, her.global_position) < 7.0:
		# Caught up with her: from the top, behind the first cut of the hello.
		_send_home()
		_lay()
		_meet()


func _lay() -> void:
	_root = Node3D.new()
	_root.name = "Set"
	add_child(_root)
	_cues = Node3D.new()
	_root.add_child(_cues)
	crowd = Parasprites.new()
	_root.add_child(crowd)
	var places: Array[Dictionary] = []
	_things.clear()
	for l in LAID:
		var at := _g(l.at)
		places.append({"at": at, "r": 3.4, "n": l.n})
		var n := GameProps.make(StringName("sw_" + String(l.id)))
		_root.add_child(n)
		n.global_position = at + Vector3(0, 0.55, 0)
		n.rotation = Vector3(-0.35, 0.8, 0.1)
		n.scale = Vector3.ONE * 1.25
		_things.append(n)
	places.append({"at": here() + Vector3(2.2, 0, 1.0), "r": 1.2, "n": 24})
	for t in TABLES:
		places.append({"at": _g(t), "r": 2.4, "n": AT_TABLE})
	_flits.assign(LAID.map(func(_l: Dictionary) -> int: return 0))
	_air.assign(LAID.map(func(_l: Dictionary) -> float: return 0.0))
	crowd.call("set_out", places)
	if _alone:
		var d := GameProps.make(&"sw_drum")
		_root.add_child(d)
		d.global_position = _g(SPOT, 0.42)
		d.set_meta(&"loose", true)
	else:
		her = StageActor.spawn(_root, HER, here())
		her.face(player.global_position)
		her.clip(&"idle")
		her.express(&"happy", 0.0)
		_wear(&"drum")
	state = WAIT


func _send_home() -> void:
	state = CLOSED
	has.clear()
	_way.clear()
	her = null
	crowd = null
	_ring = null
	_quiet(false)
	if _music != null and is_instance_valid(_music):
		_music.queue_free()
	_music = null
	if _root != null and is_instance_valid(_root):
		_root.queue_free()
	_root = null


var _off := 0.0
var _news := 0
var _news_t := 0.0
var _just_left := false
var _head := Vector3.ZERO


## How far you are from the nearest place of the parade.
func _from_it() -> float:
	var p := player.global_position
	var out := minf(_flat(p, here()), _flat(p, _g(OUT)))
	for i in LAID.size():
		out = minf(out, minf(_flat(p, _g(LAID[i].at)), _flat(p, lies(i))))
	for t in TABLES:
		out = minf(out, _flat(p, _g(t)))
	return out


func _walked_off(delta: float) -> bool:
	_off = _off + delta if _from_it() > LET_GO else 0.0
	var news := has.size() * 100
	for n in _flits:
		news += n
	_news_t = _news_t + delta if news == _news else 0.0
	_news = news
	return _off > LET_SECS or _news_t > NO_NEWS


## They go on without you: the band behind her, back to where she stood. Nothing is held up by it any more, and the hello can be
## had again.
func _goes_on() -> void:
	state = GOES_ON
	_t = 0.0
	_head = Vector3.ZERO
	_just_left = true
	_quiet(false)
	if _ring != null and is_instance_valid(_ring):
		_ring.visible = false
	crowd.call("make_way", Vector3.INF)
	crowd.call("fray", 0.0)
	if _music != null and is_instance_valid(_music):
		_music.create_tween().tween_property(_music, "volume_db", -50.0, 2.5)
	if her != null and is_instance_valid(her):
		BarkScript.pop(her, "The parade goes on! Catch up!", 2.4, HER)
	else:
		# (It was on your own back: they fly off, and you put it down.)
		crowd.call("up_and_away", 2.5)
		for p in get_tree().get_nodes_in_group(&"swarm_band"):
			p.create_tween().tween_property(p.get_child(0), "scale", Vector3.ONE * 0.01, 0.4)


func _on_her_way(delta: float) -> void:
	_t += delta
	if her == null or not is_instance_valid(her):
		if _t > 2.6:
			_strip()
			_send_home()
		return
	var at := her.global_position
	var d := (here() - at) * Vector3(1, 0, 1)
	var there := d.length() < 1.0
	_pace = move_toward(_pace, 0.0 if there else 5.4, 8.0 * delta)
	if not there:
		_head = _head.lerp(_open_way(at, d.normalized()), 1.0 - exp(-6.0 * delta)) if _head != Vector3.ZERO else d.normalized()
		at += _head.normalized() * _pace * delta
		at.y = float(ground_fn.call(at.x, at.z))
		her.global_position = at
		her.face(at + _head * 10.0)
	her.clip(Steps.of(her).pick(_pace, delta, [[0.6, &"trot"], [4.0, &"gallop"]]))
	crowd.call("march", at, beat())
	# Put away, and laid out anew by the clock's next word, when nopony is looking.
	var lens := get_viewport().get_camera_3d()
	var far := _flat(at, player.global_position)
	if _t > 4.0 and (far > 60.0 or far > 12.0 and (lens == null or not lens.is_position_in_frustum(at + Vector3(0, 1, 0)) and not lens.is_position_in_frustum(here()))):
		_send_home()


## Toward `way`, or the open side of what stands there.
func _open_way(at: Vector3, way: Vector3) -> Vector3:
	var space := player.get_world_3d().direct_space_state
	for a: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6]:
		var w := way.rotated(Vector3.UP, a * _flank)
		var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.8, 0), at + Vector3(0, 0.8, 0) + w * 2.4, LayersScript.WORLD | LayersScript.PROPS)
		if space.intersect_ray(q).is_empty():
			return w
	return way


func _lay_hat() -> void:
	state = HOME
	_root = Node3D.new()
	add_child(_root)
	_cues = Node3D.new()
	_root.add_child(_cues)
	var at := _g(SPOT + Vector2(3.4, 2.2))
	var hat := GameProps.make(&"ap_hat")
	_root.add_child(hat)
	hat.global_position = at + Vector3(0, 0.3, 0)
	hat.rotation.x = PI
	var s := Parasprites.one(1)
	_root.add_child(s)
	s.global_position = at + Vector3(0, 0.3, 0)
	s.rotation.z = 0.35
	var tw := s.create_tween().set_loops()
	tw.tween_property(s, "scale", Vector3(1.06, 0.92, 1.06), 1.3).set_trans(Tween.TRANS_SINE)
	tw.tween_property(s, "scale", Vector3.ONE, 1.3).set_trans(Tween.TRANS_SINE)


# --- the band -------------------------------------------------------------------------------

## Whose back it is all on.
func _bearer() -> Node3D:
	return player if _alone else her


func _wear(id: StringName) -> void:
	var who := _bearer()
	if who == null:
		return
	var sks := who.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return
	var pin := BoneAttachment3D.new()
	pin.bone_name = "Head" if id == &"harmonica" else "Chest2"
	pin.add_to_group(&"swarm_band")
	(sks[0] as Node).add_child(pin)
	var n := GameProps.make(StringName("sw_" + String(id)))
	_root.add_child(n)
	# In her own frame (x to her right, y up, z ahead), then it goes where the bone goes.
	var at: Vector3 = {&"drum": Vector3(0, 1.35, -0.42), &"harmonica": Vector3(0, 1.28, 0.62), &"banjo": Vector3(0.42, 0.95, 0.1),
		&"accordion": Vector3(0, 0.72, 0.62), &"tuba": Vector3(0, 0.85, 0.1)}[id]
	var turn: Vector3 = {&"banjo": Vector3(0, PI * 0.5, 0.5)}.get(id, Vector3.ZERO)
	var body: Node3D = who if who is StageActor else who.get_node_or_null(^"Visuals")
	if body == null:
		body = who
	var fwd := -body.global_basis.z
	var frame := Basis(Vector3.UP, atan2(fwd.x, fwd.z))
	n.global_transform = Transform3D(frame * Basis.from_euler(turn), body.global_position + frame * at)
	n.reparent(pin)
	n.create_tween().tween_property(n, "scale", n.scale, 0.35).from(n.scale * 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _strip() -> void:
	for p in get_tree().get_nodes_in_group(&"swarm_band"):
		p.queue_free()


func _exit_tree() -> void:
	_strip()
	_quiet(false)


## All five lie on each other from the first bar; the ones you have not got are not heard.
func _strike_up() -> void:
	var s := AudioStreamSynchronized.new()
	s.stream_count = LAYERS.size()
	for i in LAYERS.size():
		var o := load(SND + "march_%s.ogg" % LAYERS[i]) as AudioStreamOggVorbis
		if o != null:
			o.loop = true
			s.set_sync_stream(i, o)
		s.set_sync_stream_volume(i, 0.0 if i == 0 else -80.0)
	_music = AudioStreamPlayer.new()
	_music.stream = s
	_music.bus = &"Music" if AudioServer.get_bus_index(&"Music") >= 0 else &"Master"
	_root.add_child(_music)
	_music.play()
	_quiet(true)


func _quiet(on: bool) -> void:
	if _dipped == on:
		return
	_dipped = on
	if ranch != null and ranch.has_method("_music_dip"):
		ranch.call("_music_dip", on)


# --- the story ------------------------------------------------------------------------------

func _meet() -> void:
	state = BUSY
	_story().call("set_flag", "swarm_met")
	if not _alone:
		await _film_her()
		if state != BUSY or not is_instance_valid(crowd):
			return
	else:
		for n in _root.get_children():
			if n.has_meta(&"loose"):
				n.queue_free()
		_wear(&"drum")
	_begin()


func _film_her() -> void:
	her.face(player.global_position)
	var f := her.face_point()
	var b := Basis(Vector3.UP, her.rotation.y + PI)
	var one := here() + Vector3(2.2, 1.0, 1.0)
	# The next thing she needs, and who is on it: the one the light leads to first.
	var theirs := _g(LAID[0].at, 0.9)
	var there := _open_side(theirs, 6.5, 1.9)
	await Cinematic.shared(get_tree()).play([
		{"from": one + Vector3(1.6, 0.6, 3.2), "to": one + Vector3(1.2, 0.4, 2.6), "look": one, "time": 2.2, "fov": 40.0,
			"call": func() -> void: _snd("munch.wav", one)},
		{"from": f + b * Vector3(0.5, 0.05, 1.7), "look": f, "time": 2.8, "fov": 38.0,
			"call": func() -> void:
				her.express(&"gasp", 0.2)
				her.speak("pinkiepie/swarm_tuba", "I need a TUBA!", Cinematic.shared(get_tree()))},
		{"from": there, "to": there.lerp(theirs, 0.2), "look": theirs, "time": 3.0, "fov": 46.0,
			"call": func() -> void: _snd("buzz.ogg", theirs, 4.0)},
	], {"freeze": [player], "host": ranch})
	if is_instance_valid(her):
		her.express(&"happy")


## `far` metres from `at` and `up` over it, on the side with the most air between (a house stood in the shot).
func _open_side(at: Vector3, far: float, up: float) -> Vector3:
	var space := player.get_world_3d().direct_space_state
	var best := at + Vector3(far, up, 0)
	var most := -1.0
	var pref := _flat(here(), at)
	for i in 16:
		var a := TAU * i / 16.0
		var to := at + Vector3(sin(a) * far, up, cos(a) * far)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at, to, LayersScript.WORLD))
		var room := far if hit.is_empty() else at.distance_to(hit.position)
		# Of the open ones, from where she stands.
		room += 0.5 * (pref - _flat(here(), to)) / far
		if room > most:
			most = room
			best = to
	return best


func _begin() -> void:
	state = MARCH
	has.clear()
	_off = 0.0
	_news = 0
	_news_t = 0.0
	_hot = 0.0
	_t = 0.0
	_lunch = 0.0
	_strike_up()
	crowd.call("march", player.global_position, 0.0)
	# The few by the road are first in line, so that you see at once what it is they do.
	crowd.call("join", LAID.size())
	_point()


## The light on the grass: the next one still lying, or the way out.
func next_at() -> Vector3:
	for i in LAID.size():
		if not has.has(i):
			return lies(i)
	return _g(OUT)


## Where instrument `i` is by now (or is being flown to).
func lies(i: int) -> Vector3:
	var n: int = _flits[i]
	return _g(LAID[i].at if n == 0 else LAID[i].flits[n - 1])


## They will not have it taken from under them: off they go with it, low over the street, where you can see it.
func _shy(delta: float) -> void:
	for i in LAID.size():
		if has.has(i):
			continue
		if _air[i] > 0.0:
			_air[i] -= delta
			continue
		var more: Array = LAID[i].flits
		if _flits[i] >= more.size() or _flat(player.global_position, lies(i)) > SHY:
			continue
		var from := _things[i].global_position
		_flits[i] += 1
		_air[i] = FLIT
		var to := lies(i) + Vector3(0, 0.55, 0)
		var by := flown_by(i, _flits[i] - 1, from, to)
		var n := _things[i]
		n.create_tween().tween_method(func(k: float) -> void:
			n.global_position = Parasprites.on_way(from, by, to, k) + Vector3(0, sin(k * PI) * 3.4, 0), 0.0, 1.0, FLIT).set_trans(Tween.TRANS_SINE)
		n.create_tween().tween_property(n, "rotation:y", n.rotation.y + TAU, FLIT)
		crowd.call("fly", i, from, by, to, FLIT)
		_snd("buzz.ogg", from)
		if her != null and _flits[i] == 1 and i == 0:
			BarkScript.pop(her, "Hey! That's my accordion!", 2.4, HER)
		_point()


static func flown_by(i: int, n: int, from: Vector3, to: Vector3) -> Vector3:
	var by: Variant = ROUND.get(Vector2i(i, n))
	return Vector3(by.x, (from.y + to.y) * 0.5, by.y) if by != null else (from + to) * 0.5


func _point() -> void:
	if _ring == null or not is_instance_valid(_ring):
		_ring = GroundCue.make(Color(1.0, 0.8, 0.35), 0.9, 1.6)
		_root.add_child(_ring)
	_ring.global_position = next_at()
	_ring.scale = Vector3.ONE * (3.0 if has.size() == LAID.size() else 1.0)


func _physics_process(delta: float) -> void:
	if state not in [MARCH, GOES_ON] or player == null or crowd == null or not is_instance_valid(crowd):
		return
	if Cinematic.is_playing():
		return
	if state == GOES_ON:
		_on_her_way(delta)
		return
	if _walked_off(delta):
		_goes_on()
		return
	_t += delta
	var at := player.global_position
	at.y = float(ground_fn.call(at.x, at.z)) if player.is_on_floor() else at.y
	crowd.call("march", at, beat())
	crowd.call("make_way", at + Vector3(0, 1.0, 0))
	_follow(delta)
	_keep_step(delta)
	_shy(delta)
	if has.size() == LAID.size() and _flat(at, _g(OUT)) < OUT_R:
		_finish()


## What beat it is, by what you hear.
func beat() -> float:
	if _music != null and is_instance_valid(_music) and _music.playing and _music.get_playback_position() > 0.0:
		return (_music.get_playback_position() + AudioServer.get_time_since_last_mix()) * BEATS
	return _t * BEATS


## At your side, half a step back: behind you she would be in the lens (seen 2026-12-24: a screen of pink mane). Only
## where the street has no room for two does she fall in behind.
const BESIDE := 1.75
var _flank := 1.0


func _beside(p: Vector3, back: Vector3) -> Vector3:
	var way := (p - back) * Vector3(1, 0, 1)
	if way.length() < 0.2:
		return back
	way = way.normalized()
	var space := player.get_world_3d().direct_space_state
	for s: float in [_flank, -_flank]:
		var to := p + Vector3(way.z, 0, -way.x) * s * BESIDE - way * 0.5
		var up := Vector3(0, 0.8, 0)
		var q := PhysicsRayQueryParameters3D.create(p + up, to + up + (to - p).normalized() * 0.5, LayersScript.WORLD | LayersScript.PROPS)
		if space.intersect_ray(q).is_empty():
			_flank = s
			return to
	return back


var _pace := 0.0
var _gait: StringName = &"idle"
const PACE_TURN := 16.0


## She goes with you, on the way you went.
func _follow(delta: float) -> void:
	if her == null or not is_instance_valid(her):
		return
	var p := player.global_position
	if _way.is_empty() or _way[-1].distance_to(p) > 0.25:
		_way.append(p)
	var left := HEEL
	var to := p
	for i in range(_way.size() - 1, -1, -1):
		var step := to.distance_to(_way[i])
		if step >= left:
			to = to.lerp(_way[i], left / step)
			if i > 8:
				_way = _way.slice(i - 8)
			break
		left -= step
		to = _way[i]
	to = _beside(p, to)
	to.y = float(ground_fn.call(to.x, to.z))
	var was := her.global_position
	# (She picks up and slows down like somepony with legs: eased by the distance alone she went through five gaits in half a
	# second each time you stood still, 2026-12-31.)
	_pace = move_toward(_pace, was.distance_to(to) * 6.0, PACE_TURN * delta)
	her.global_position = was.move_toward(to, _pace * delta)
	var v := _pace
	if v > 0.4:
		her.face(her.global_position + (to - was) * Vector3(1, 0, 1) * 10.0)
	if v > 5.0 or v < 3.0:
		_gait = &"gallop" if v > 5.0 else &"trot" if v > (0.5 if _gait == &"trot" else 1.4) else &"idle"
	her.clip(_gait)


func _keep_step(delta: float) -> void:
	var idle := Vector2(player.velocity.x, player.velocity.z).length() < STILL
	_hot = _hot + delta if idle else maxf(0.0, _hot - delta * 1.5)
	_fray = move_toward(_fray, clampf(_hot / LOSE, 0.0, 1.0), delta * 2.0)
	crowd.call("fray", _fray)
	if idle and _hot > 1.6 and not _said_stop and her != null:
		_said_stop = true
		BarkScript.pop(her, "Don't stop! They'll eat the BAND!", 2.4, HER)
	if _hot < LOSE:
		return
	_hot = 0.0
	# The last cloud goes home. Its instrument stays yours, so it will come at the sight of you.
	var i: int = crowd.call("last")
	if i >= 0 and i != LAID.size():
		_lunch = _t + 3.0
		slips += 1
		crowd.call("leave", i)
		_snd("shaken.wav", player.global_position)


func _process(_delta: float) -> void:
	if state != MARCH or crowd == null or not is_instance_valid(crowd):
		return
	# The ones at table fall in as you go by; so does a cloud that let go.
	for i in has:
		if not bool(crowd.call("has_joined", i)) and _flat(player.global_position, lies(i)) < GO_BY:
			_fall_in(i)
	for i in TABLES.size():
		var id := LAID.size() + 1 + i
		if not bool(crowd.call("has_joined", id)) and _flat(player.global_position, _g(TABLES[i])) < GO_BY and _t > _lunch:
			_fall_in(id)


func _fall_in(id: int) -> void:
	crowd.call("join", id)
	_snd("hum.wav", player.global_position)


## What E does here, or "".
func offer(from: Vector3) -> String:
	var i := _by(from)
	return LAID[i].say if i >= 0 else ""


func _by(from: Vector3) -> int:
	if state != MARCH or Cinematic.is_playing():
		return -1
	for i in LAID.size():
		if not has.has(i) and _air[i] <= 0.0 and _flits[i] >= (LAID[i].flits as Array).size() and _flat(from, lies(i)) < REACH:
			return i
	return -1


func use() -> bool:
	var i := _by(player.global_position)
	if i < 0:
		return false
	has.append(i)
	_things[i].queue_free()
	_wear(LAID[i].id)
	(_music.stream as AudioStreamSynchronized).set_sync_stream_volume(LAYERS.find(LAID[i].id), 0.0)
	crowd.call("join", i)
	_snd("honk.wav" if LAID[i].id == &"tuba" else "boom.wav", player.global_position)
	if her != null and has.size() == LAID.size():
		BarkScript.pop(her, "That's all of it! Everypony OUT!", 2.6, HER)
	_point()
	return true


func _finish() -> void:
	state = BUSY
	crowd.call("make_way", Vector3.INF)
	# All of them, the ones that slipped too: nopony is sent back for a bug.
	for i in LAID.size() + 1 + TABLES.size():
		crowd.call("join", i)
	var at := player.global_position
	if _ring != null:
		_ring.visible = false
	var show_her := func(on: bool) -> void:
		if her != null and is_instance_valid(her):
			her.visible = on
	var fence := Vector2(-76.0, -39.5)
	var gate := GameProps.make(&"sw_gate")
	_root.add_child(gate)
	gate.global_position = _g(fence)
	gate.rotation.y = PI * 0.5
	for e: Array in [[^"LeafL", -1.9], [^"LeafR", 1.9]]:
		var leaf := gate.get_node_or_null(e[0]) as Node3D
		if leaf != null:
			leaf.rotation.y = e[1]
	var last: Array[Node3D] = []
	for i in 5:
		var s := Parasprites.one(i)
		_root.add_child(s)
		s.global_position = at + Vector3(-1.0 + 0.5 * i, 1.0 + 0.2 * (i % 2), -1.0)
		s.visible = false
		last.append(s)
	await Cinematic.shared(get_tree()).play([
		{"from": at + Vector3(9, 5.5, 9), "to": at + Vector3(12, 8.5, 12), "look": at + Vector3(0, 2.0, 0), "time": 3.6, "fov": 62.0,
			"call": func() -> void:
				crowd.call("up_and_away", 3.4)
				_snd("boom.wav", at)},
		{"from": at + Vector3(1.5, 1.9, 3.0), "look": _g(fence, 1.4), "time": 4.2, "fov": 46.0,
			"call": func() -> void:
				# (She and her tuba stand right where the lens does.)
				show_her.call(false)
				_music.create_tween().tween_property(_music, "volume_db", -40.0, 1.2)
				for i in last.size():
					last[i].visible = true
					var tw := last[i].create_tween()
					tw.tween_interval(0.25 * i)
					tw.tween_property(last[i], "global_position", _g(fence, 1.0) + Vector3(-1.5, 0, 0.3 * (i - 2)), 2.6).set_trans(Tween.TRANS_SINE)
					tw.tween_callback(last[i].hide)},
		{"from": _g(fence, 1.5) + Vector3(4.2, 0.2, 0), "look": _g(fence, 1.2), "time": 2.6, "fov": 40.0,
			"call": func() -> void:
				for e: NodePath in [^"LeafL", ^"LeafR"]:
					var leaf := gate.get_node_or_null(e) as Node3D
					if leaf != null:
						leaf.create_tween().tween_property(leaf, "rotation:y", 0.0, 0.7).set_ease(Tween.EASE_IN)
				_snd("gate.wav", _g(fence))},
	], {"freeze": [player], "host": ranch})
	show_her.call(true)
	_story().call("set_flag", "swarm_done")
	_strip()
	if pay.is_valid():
		pay.call(PAY)
	_send_home()


func _snd(file: String, at: Vector3, db := 0.0) -> void:
	if _cues == null or not is_instance_valid(_cues):
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = load(SND + file)
	p.volume_db = db
	p.unit_size = 9.0
	p.max_distance = 90.0
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	_cues.add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)
	p.play()
