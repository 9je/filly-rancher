extends Node3D
## SPIKE'S HICCUPS (for Damon; docs/STORY_SPINE.md). A story you act in, from Day 6: the lawn where
## Spike stands, with Sunny Acres behind him and its stove pipe smoking green.
##
## What a dragon's fire burns comes up again in the dragon (his fire has always sent the post). He
## lit the stove at Sunny Acres for them, and now he has hiccups: a puff from the pipe, and up comes
## a bow, a hat, a lyre, each with a Sunny Acres tag on it. Things of the ponies you sent away.
## CATCH   He tells you about the stove, then up they come. You run under them and stack them on your back.
## PULL    Then something is stuck, and the end of a cord hangs out of him. You take hold of it and
##         back away over the lawn, hoof over hoof (E, when he is full): bows and tags, dozens. Then
##         it stops. And when you pull, something on the other end pulls back.
## Nopony says what. The end comes out by itself, burnt, with a loop in it the size of a hoof.
## AFTER   It is his hoard. He keeps it on the couch that came up with it, the cord wound round, and
##         every day there is more. The pipe still smokes.
##
## State is in the story: flags burp_met, burp_caught, burp_done; burp_got (0 to CATCHES), burp_more
## (bows since) and burp_day. The colors are sent_looks (world/recital.gd), strangers' if there are none.

const GameProps := preload("res://world/game_props.gd")
const GroundCue := preload("res://world/ground_cue.gd")
const RecitalScript := preload("res://world/recital.gd")
const BarkScript := preload("res://ui/bark.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const WorldStateScript := preload("res://systems/world_state.gd")
const InputDeviceScript := preload("res://systems/input_device.gd")

const WHO := &"spike"
const FIRST_DAY := 5
const PAY := 90
const CAST_FROM := 46.0
const CAST_TILL := 62.0
const SEE_FROM := 6.5
## The foot of the pipe, in the thatch of the south wing, and its mouth from there.
const PIPE := Vector3(-87.4, 9.1, 5.0)
const PIPE_MOUTH := Vector3(0.42, 5.3, 0.0)
const GREEN := Color(0.55, 0.95, 0.5)
## Catches before he is empty (or so he thinks).
const CATCHES := 6
const CATCH_R := 1.5
const AIR := 2.1
## Where they come down, round him: x east, z south. All open lawn.
const LANDS: Array[Vector2] = [Vector2(-2.4, 4.4), Vector2(1.2, 5.4), Vector2(-5.2, 2.2), Vector2(0.2, 7.4), Vector2(-4.4, 5.8), Vector2(1.6, 8.0), Vector2(-3.0, 3.0), Vector2(-6.2, 4.6), Vector2(0.4, 4.6)]
const COUCH := Vector3(-2.3, 0, 0.5)
const COUCH_YAW := 1.25
## The cord: how long, how far you can back off, and how far apart things are on it.
const LONG := 26.0
const REACH := 11.5
const GAP := 0.6
const HEAVE := 1.7
const SLIP := 0.45
const READY := 0.7
## After so long it comes by itself.
const HELP_AFTER := 32.0
const MOST_MORE := 18
## What she would have had with her: prop, size, how high its middle is, tinted?
const THINGS := {
	"trixie": [&"wizard_hat", 0.5], "lyra": [&"lyre", 0.42], "octavia": [&"music_stand", 0.55], "rarity": [&"cloth_bolt", 0.8], "applejack": [&"back_basket", 0.9],
	"maudpie": [&"pet_rock", 1.9], "pinkiepie": [&"cake", 0.75], "berrypunch": [&"juice_jug", 0.6], "vinylscratch": [&"turntable", 0.85], "scootaloo": [&"scooter", 0.6],
	"derpyhooves": [&"muffin", 2.4], "twilight": [&"telescope", 0.42], "redheart": [&"medicine", 1.2],
}
const STRANGERS: Array = [["f2b8a0", "7a4a8c"], ["a8d8c0", "e8823c"], ["f4e6b0", "4a7ab8"], ["c8a8e0", "f0d060"]]

enum { CLOSED, WAIT, CATCH, GRAB, BUSY, HOME }

var ranch: Node3D
var player: CharacterBody3D
var ground_fn: Callable
var spike: SpikeActor
## Pays `n` bits, with the toast (ranch.gd).
var pay := Callable()
var state := CLOSED
var pulling := false
## Metres of cord out of him.
var out := 0.0
## Times something has pulled back.
var tugs := 0

var _day := -1
var _phase := -1
var _laid := ""
var _root: Node3D
var _cast: Node3D
var _cues: Node3D
var _t := 0.0
var _next := 0.0
var _n := 0
var _air: Array[Dictionary] = []
var _litter: Array[Node3D] = []
var _stack: Array[Node3D] = []
var _lag: Array[Vector3] = []
var _spoke := false
var _dipped := false
var _yaw := 0.0
var _said := 0

var _line: MeshInstance3D
var _on_line: Array[Node3D] = []
var _tight := 0.0
var _free_end := false
var _end_at := Vector3.INF
var _drag := 0.0
var _full := 0.0
var _pull_t := 0.0
var _shown := 0.0
var _stuck_t := -1.0
var _asks := 0
var _over := false
var _step := 0.0
var _rig: Node3D
var _aim: Node3D
var _vis_was := Transform3D.IDENTITY


func setup(ranch_: Node3D, player_: CharacterBody3D, ground_: Callable, spike_: SpikeActor) -> void:
	name = "SpikeHoard"
	ranch = ranch_
	player = player_
	ground_fn = ground_
	spike = spike_
	_yaw = spike.rotation.y


# --- the story ------------------------------------------------------------------------------

func _story() -> Object:
	var gs: Object = ranch.get("_game_state")
	return gs.get("story") if gs != null else null


func _flag(id: String) -> bool:
	return _story() != null and bool(_story().call("has_flag", id))


func _set_flag(id: String) -> void:
	_story().call("set_flag", id)


func _var(id: String) -> int:
	return int(_story().call("get_var", id, 0))


func done() -> bool:
	return _flag("burp_done")


func got() -> int:
	return clampi(_var("burp_got"), 0, CATCHES)


func more() -> int:
	return clampi(_var("burp_more"), 0, MOST_MORE)


func _sent() -> Array:
	return ranch.call("_delivered_named_ids") if ranch.has_method("_delivered_named_ids") else []


## The coats and manes of those you sent, or somepony's.
func colors() -> Array:
	var all := RecitalScript.sent_colors(_story(), _sent()).filter(func(c: Variant) -> bool: return c is Array and (c as Array).size() == 2)
	return all if not all.is_empty() else STRANGERS


## What comes up `i`th: [prop, size, coat, mane]. Her own things first, one each; then bows.
func thing(i: int) -> Array:
	var theirs := _sent().filter(func(id: Variant) -> bool: return THINGS.has(str(id)))
	if i < theirs.size():
		var id := str(theirs[i])
		var c: Array = RecitalScript.COLORS.get(id, STRANGERS[0])
		return [THINGS[id][0], THINGS[id][1], c[0], c[1]]
	var all := colors()
	var c: Array = all[i % all.size()]
	return [&"ribbon_bow", 0.8, c[0], c[1]]


## The pony the `i`th thing belonged to, by name, or "" for a stranger's.
func whose(i: int) -> String:
	var theirs := _sent().filter(func(id: Variant) -> bool: return THINGS.has(str(id)))
	if i >= theirs.size():
		return ""
	var data := load("res://data/ponies/%s.tres" % str(theirs[i])) as PonyData
	return data.display_name if data != null else ""


## The `i`th pair of colors on the cord: those you sent, and then everypony before them.
func on_cord(i: int) -> Array:
	var all := colors()
	if i < all.size():
		return all[i]
	var every: Array = RecitalScript.COLORS.values()
	return every[(i * 7 + 3) % every.size()]


func _open() -> bool:
	if _day < FIRST_DAY:
		return false
	return _phase == WorldStateScript.Phase.DAY or _phase == WorldStateScript.Phase.DUSK and not done()


func _free() -> bool:
	if player == null or Cinematic.is_playing() or not player.is_on_floor():
		return false
	if ranch.has_method("_free_for_the_end") and not bool(ranch.call("_free_for_the_end")):
		return false
	return true


## The clock's word, a few times a second: the phase and the day (0-based).
func tick(phase: int, day: int) -> void:
	_phase = phase
	_day = day
	if _story() == null or player == null or spike == null or state == BUSY:
		return
	if done() and _var("burp_day") < day:
		_story().call("set_var", "burp_day", day)
		_story().call("set_var", "burp_more", mini(more() + 3, MOST_MORE))
	var want := "%s %s %d" % [_flag("burp_caught"), done(), more()]
	if want != _laid or _root == null:
		_lay()
		_laid = want
	var far := _flat(player.global_position, _s(Vector3.ZERO))
	if _open() and far < CAST_FROM:
		if state == CLOSED:
			_call_cast()
	elif state != CLOSED and (far > CAST_TILL or not _open()):
		_send_home()
	if state == WAIT and _free() and far < SEE_FROM:
		_intro()


# --- places ---------------------------------------------------------------------------------

func _g(x: float, z: float, up := 0.0) -> Vector3:
	return Vector3(x, float(ground_fn.call(x, z)) + up, z)


## Round Spike: x east, y up from the grass, z south, away from Sunny Acres.
func _s(at: Vector3) -> Vector3:
	return _g(spike.position.x + at.x, spike.position.z + at.z, at.y)


func here() -> Vector3:
	return _s(Vector3.ZERO)


func pipe_mouth() -> Vector3:
	return PIPE + PIPE_MOUTH


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## A pony's way of facing (-z)...
static func _yaw_to(from: Vector3, to: Vector3) -> float:
	var d := to - from
	return atan2(-d.x, -d.z)


## ...and a dragon's (+z).
func _turn_him(to: Vector3, secs := 0.0) -> void:
	var d := to - spike.global_position
	var yaw := atan2(d.x, d.z)
	if secs <= 0.0:
		spike.rotation.y = yaw
	else:
		spike.create_tween().tween_property(spike, "rotation:y", spike.rotation.y + wrapf(yaw - spike.rotation.y, -PI, PI), secs).set_trans(Tween.TRANS_SINE)


# --- the set --------------------------------------------------------------------------------

func _put(on: Node3D, id: StringName, at: Vector3, size := 1.0, yaw := 0.0) -> Node3D:
	var n := GameProps.make(id)
	on.add_child(n)
	n.global_position = at
	n.rotation.y = yaw
	n.scale = Vector3.ONE * size
	return n


## One of them, with its tag.
func _make(on: Node3D, what: Array) -> Node3D:
	var n := Node3D.new()
	on.add_child(n)
	var p := GameProps.make(what[0])
	n.add_child(p)
	p.scale = Vector3.ONE * float(what[1])
	GameProps.tint(p, Color(str(what[3])))
	var tag := GameProps.make(&"home_tag")
	n.add_child(tag)
	tag.scale = Vector3.ONE * 0.62
	tag.position = Vector3(0.12, -0.02, 0.2) if what[0] == &"ribbon_bow" else Vector3(0.1, 0.16, 0.34)
	tag.rotation = Vector3(-0.1, 0.2, -0.25)
	return n


func _lay() -> void:
	if _root != null:
		_root.queue_free()
	_root = Node3D.new()
	_root.name = "Set"
	add_child(_root)
	# It has always had a stove.
	_put(_root, &"stove_pipe", PIPE, 1.0, 0.0)
	if not _flag("burp_caught") and not done():
		return
	_lay_couch(_root)
	for i in CATCHES:
		_set_down(_make(_root, thing(i)), i)
	if not done():
		return
	# The cord, wound round it all, and what has come up since.
	for i in 16:
		var a := i * 0.62
		var at := _on_couch(Vector3(cos(a) * 0.62, 0.0, sin(a) * 1.35))
		at.y = here().y + 0.1 + 0.3 * absf(sin(i * 1.3))
		_hang(_root, i, at, a * 2.0)
	for i in more():
		var b := _make(_root, [&"ribbon_bow", 0.7, "", on_cord(i + 16)[1]])
		b.global_position = _on_couch(Vector3(0.3 * sin(i * 2.4), 0.62 + 0.075 * i, 0.62 * cos(i * 1.7) * (1.0 - i / 26.0)))
		b.rotation = Vector3(-0.5 + 0.4 * sin(i * 3.1), i * 1.9, 0.3 * sin(i * 1.3))


func _on_couch(at: Vector3) -> Vector3:
	var p := Basis(Vector3.UP, COUCH_YAW) * at
	return _s(COUCH) + p


func _lay_couch(on: Node3D) -> void:
	_put(on, &"chaise", _s(COUCH), 1.0, COUCH_YAW)
	var b := StaticBody3D.new()
	b.collision_layer = LayersScript.PROPS
	b.collision_mask = 0
	var s := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.9, 0.9, 2.1)
	s.shape = box
	b.add_child(s)
	on.add_child(b)
	b.global_position = _s(COUCH) + Vector3(0, 0.45, 0)
	b.rotation.y = COUCH_YAW


## Where the `i`th thing you caught is kept: on the couch and against it.
func _set_down(n: Node3D, i: int) -> void:
	var spots: Array[Vector3] = [Vector3(0.95, 0.02, 0.1), Vector3(0.0, 0.62, 0.5), Vector3(0.85, 0.02, -0.75), Vector3(0.05, 0.62, -0.25), Vector3(0.9, 0.02, 0.95), Vector3(-0.05, 0.62, 0.95), Vector3(1.4, 0.02, -0.3), Vector3(1.45, 0.02, 0.5), Vector3(0.0, 0.62, -0.75)]
	var at := spots[i % spots.size()]
	n.global_position = _on_couch(at) + Vector3(0, 0.22 if (n.get_child(0) as Node3D).name.to_lower().contains("bow") else 0.0, 0)
	n.rotation.y = COUCH_YAW + PI * 0.5 + 0.35 * sin(i * 2.2)


## A bow, or a tag, as they hang on the cord.
func _cord_thing(on: Node3D, i: int) -> Node3D:
	var n := Node3D.new()
	on.add_child(n)
	if i % 2:
		var tag := GameProps.make(&"home_tag")
		n.add_child(tag)
		tag.scale = Vector3.ONE * 0.95
		tag.position.y = -0.27
	else:
		var b := GameProps.make(&"ribbon_bow")
		n.add_child(b)
		b.scale = Vector3.ONE * 0.62
		GameProps.tint(b, Color(str(on_cord(i / 2)[1])))
	return n


func _hang(on: Node3D, i: int, at: Vector3, yaw: float) -> void:
	var n := _cord_thing(on, i)
	n.global_position = at + Vector3(0, 0.24, 0)
	n.rotation = Vector3(-0.35, yaw, 0.2 * sin(i * 2.0))


# --- the cast -------------------------------------------------------------------------------

func _call_cast() -> void:
	_t = 0.0
	_next = 1.5
	_n = 0
	_spoke = false
	_new_cues()
	_cast = Node3D.new()
	_cast.name = "Cast"
	add_child(_cast)
	if done():
		state = HOME
		_next = 6.0
		return
	spike.staged = true
	spike.rotation.y = _yaw
	if _flag("burp_caught"):
		_hang_end()
	elif _flag("burp_met"):
		state = CATCH
		for i in got():
			_pile_on(_make(_cast, thing(i)))
		if got() >= CATCHES:
			state = BUSY
			_after(1.0, _stuck)
	else:
		state = WAIT


func _send_home() -> void:
	state = CLOSED
	pulling = false
	_air.clear()
	_litter.clear()
	_stack.clear()
	_lag.clear()
	_on_line.clear()
	_line = null
	if _cast != null:
		_cast.queue_free()
		_cast = null
	_new_cues()
	_quiet(false)
	spike.staged = false
	spike.express(&"calm")
	spike.swell(0.0)
	spike.gaze(Vector2.ZERO)


# --- every frame ----------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _root == null or player == null or _story() == null:
		return
	if pulling:
		_pull(delta)
	if _line != null and is_instance_valid(_line):
		_draw_line(delta)
	if _cast == null or state == CLOSED:
		return
	if state != BUSY:
		_cast.visible = not Cinematic.is_playing()
		if Cinematic.is_playing():
			return
	_carry(delta)
	if state == BUSY:
		return
	_t += delta
	_next -= delta
	if state == WAIT:
		if _next <= 0.0:
			_next = 4.6
			_hiccup(func() -> void: _up(LANDS[_n % LANDS.size()] * 0.5, false), 0.9)
	elif state == CATCH:
		_catch(delta)
	elif state == GRAB:
		spike.swell(0.45 + 0.2 * sin(_t * 2.4))
	elif state == HOME and _next <= 0.0 and _flat(player.global_position, here()) < 26.0 and not spike.staged:
		_next = 17.0
		_hiccup(func() -> void: _up(Vector2(COUCH.x + 0.3, COUCH.z + 0.8), false), 0.9)
		if not _spoke and _flat(player.global_position, here()) < 8.0:
			_spoke = true
			_after(2.6, func() -> void: _bark(["This is my hoard now.", "Nopony came to get them."][_day % 2]))


## A puff out of the pipe, he fills up, and then `then`.
func _hiccup(then: Callable, lead := 0.9) -> void:
	_puff_pipe()
	var tw := _cues.create_tween()
	tw.tween_method(func(k: float) -> void: spike.swell(k), 0.0, 1.0, lead).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		_burp()
		then.call())


func _burp(db := 0.0) -> void:
	spike.swell(0.0)
	spike.express(&"burp")
	_snd("burp", spike.mouth(), db, 9.0)
	_flame(spike.mouth(), spike.global_basis.z)
	_cues.create_tween().tween_property(spike, "scale", Vector3.ONE, 0.35).from(Vector3(1.12, 0.82, 1.12)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_after(0.5, func() -> void: spike.express(&"calm"))


func _puff_pipe(big := false) -> void:
	_snd("puff", pipe_mouth(), 4.0 if big else 0.0, 26.0)
	for i in (9 if big else 5):
		var s := _star(pipe_mouth() + Vector3(randf_range(-0.2, 0.2), 0.1, randf_range(-0.2, 0.2)), randf_range(1.0, 1.7) * (1.5 if big else 1.0), GREEN.darkened(0.12 * (i % 3)), &"puff", 2.6)
		s.scale = Vector3.ONE * 0.3
		var tw := s.create_tween().set_parallel()
		tw.tween_property(s, "global_position", s.global_position + Vector3(randf_range(-0.2, 1.2), 1.6 + 0.55 * i, randf_range(-0.6, 0.6)), 2.6).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)


## The next thing, up and over and down at `at` (from him: east, south). `yours`: to be caught.
func _up(at: Vector2, yours: bool) -> void:
	var n := _make(_cast, thing(got() + _air.size() if yours else _n + CATCHES))
	_n += 1
	var a := spike.mouth()
	n.global_position = a
	var d := {"node": n, "a": a, "b": _s(Vector3(at.x, 0.12, at.y)), "t": 0.0, "yours": yours, "ring": null, "down": false, "high": 5.2 if yours else 2.4, "air": AIR if yours else 1.1}
	if yours:
		d.ring = GroundCue.make(Color(0.78, 0.12, 1.0), CATCH_R, 2.0)
		_cues.add_child(d.ring)
		(d.ring as Node3D).global_position = d.b
	_air.append(d)


## They go up, and come down.
func _fly_things(delta: float) -> void:
	for d: Dictionary in _air.duplicate():
		var n := Alive.or_null(d.node) as Node3D
		if not is_instance_valid(n):
			_air.erase(d)
			continue
		if d.down:
			continue
		d.t = float(d.t) + delta / float(d.air)
		var k: float = d.t
		n.global_position = (d.a as Vector3).lerp(d.b, k) + Vector3(0, float(d.high) * 4.0 * k * (1.0 - k), 0)
		n.rotation = Vector3(k * 5.0, k * 7.0, 0) * (1.0 - smoothstep(0.85, 1.0, k))
		n.scale = Vector3.ONE * clampf(k * 6.0, 0.15, 1.0)
		if k >= 1.0:
			d.down = true
			n.global_position = d.b
			_snd("jingle", d.b, -4.0, 6.0)
			_clear_ring(d)
			if not d.yours:
				_air.erase(d)
				_litter.append(n)
				if _litter.size() > (4 if state == WAIT else 1):
					var old := _litter.pop_front() as Node3D
					var tw := old.create_tween()
					tw.tween_property(old, "scale", Vector3.ONE * 0.02, 0.3)
					tw.tween_callback(old.queue_free)


func _clear_ring(d: Dictionary) -> void:
	if d.ring != null and is_instance_valid(d.ring):
		(d.ring as Node3D).queue_free()
	d.ring = null


# --- catching -------------------------------------------------------------------------------

func _catch(delta: float) -> void:
	if _next <= 0.0 and got() + _air.size() < CATCHES and _flat(player.global_position, here()) < 16.0:
		_next = 2.9
		var at := LANDS[_n % LANDS.size()]
		_hiccup(func() -> void:
			if state == CATCH:
				_turn_him(_s(Vector3(at.x, 0, at.y)))
				_up(at, true), 0.75)
	for d: Dictionary in _air.duplicate():
		var n := Alive.or_null(d.node) as Node3D
		if not d.yours or float(d.t) < 0.62 or not is_instance_valid(n):
			continue
		var near := _flat(player.global_position, n.global_position)
		# Under it as it comes down, or, if it got past you, up off the grass.
		if near < CATCH_R and (d.down or n.global_position.y < player.global_position.y + 2.0):
			_clear_ring(d)
			_air.erase(d)
			_got(n)


func _got(n: Node3D) -> void:
	_story().call("set_var", "burp_got", got() + 1)
	_pile_on(n)
	_snd("jingle", player.global_position, 0.0, 8.0)
	SceneSound.play(_cues, &"okay_sparkle", -8.0, 1.0 + 0.05 * got())
	_twinkle(n.global_position, 7, 0.8, Color(1.0, 0.85, 0.35))
	var name_ := whose(got() - 1)
	if name_ != "":
		_bark("%s's!" % name_)
	elif got() == 4:
		_bark("It keeps coming up!")
	if got() >= CATCHES:
		state = BUSY
		_after(0.9, _stuck)


func _pile_on(n: Node3D) -> void:
	_stack.append(n)
	_lag.append(Vector3.ZERO)
	n.scale = Vector3.ONE * 0.8


## The pile on your back, swaying after you.
func _carry(delta: float) -> void:
	_fly_things(delta)
	if _stack.is_empty():
		return
	var vis := player.get_node_or_null(^"Visuals") as Node3D
	var at := vis.global_transform if vis != null else player.global_transform
	var base := at.origin + at.basis.orthonormalized() * Vector3(0, 1.12, 0.16)
	for i in _stack.size():
		var n := _stack[i]
		if not is_instance_valid(n):
			continue
		var want := base + Vector3(0, 0.3 * i, 0)
		if _lag[i] == Vector3.ZERO or _lag[i].distance_to(want) > 3.0:
			_lag[i] = n.global_position if _lag[i] == Vector3.ZERO else want
		_lag[i] = _lag[i].lerp(want, 1.0 - exp(-(22.0 - 2.2 * i) * delta))
		_lag[i].y = lerpf(_lag[i].y, want.y, 0.5)
		n.global_position = _lag[i]
		n.rotation = Vector3(0.1 * sin(i * 2.0), at.basis.get_euler().y + PI + 0.5 * sin(i * 1.7), 0.12 * sin(i * 2.6 + _t * 2.0))


## What E does here, or "".
func offer(from: Vector3) -> String:
	if Cinematic.is_playing() or state != GRAB:
		return ""
	return "grab on" if _flat(from, _s(Vector3(0, 0, 0.9))) < 2.6 else ""


func use() -> bool:
	if offer(player.global_position) == "":
		return false
	_haul()
	return true


# --- cameras --------------------------------------------------------------------------------

func _quiet(on: bool) -> void:
	if _dipped == on:
		return
	_dipped = on
	if ranch != null and ranch.has_method("_music_dip"):
		ranch.call("_music_dip", on)


## Play `shots` with the set clear; true if it was skipped.
func _film(shots: Array) -> bool:
	var at := _s(Vector3(0, 0, 3.0))
	var cams: Array[Vector3] = []
	for s: Dictionary in shots:
		for k: String in ["from", "to"]:
			if s.get(k) is Vector3 and not s.has("follow"):
				cams.append(s[k])
	var keep: Array = [self, player, spike]
	for path in [^"Buildings/Depot", ^"Buildings/Farmhouse"]:
		if ranch.get_node_or_null(path) != null:
			keep.append(ranch.get_node(path))
	var hidden := StageActor.clear_set(ranch, at, 34.0)
	hidden.append_array(StageActor.clear_view(ranch, cams, at + Vector3(0, 0.8, 0), keep))
	_quiet(true)
	spike.staged = true
	var skipped: bool = await Cinematic.shared(get_tree()).play(shots, {"freeze": [player], "host": ranch})
	_new_cues()
	player.visible = true
	spike.express(&"calm")
	spike.swell(0.0)
	spike.gaze(Vector2.ZERO)
	spike.scale = Vector3.ONE
	spike.play_clip(&"idle")
	StageActor.restore_set(hidden)
	_quiet(false)
	return skipped


func _stand_player(at: Vector3, toward: Vector3) -> void:
	at.y = float(ground_fn.call(at.x, at.z)) + 0.05
	player.global_position = at
	player.velocity = Vector3.ZERO
	var yaw := _yaw_to(at, toward)
	var vis := player.get_node_or_null(^"Visuals") as Node3D
	if vis != null:
		vis.rotation = Vector3(0, yaw, 0)
	if player.has_method("reset_tick_blend"):
		player.call("reset_tick_blend")
	var rig := player.get_node_or_null(^"CameraPivot/CameraRig")
	if rig != null and rig.has_method("reset_look"):
		rig.call("reset_look", yaw)


func _after(secs: float, f: Callable) -> void:
	var tw := _cues.create_tween()
	tw.tween_interval(secs)
	tw.tween_callback(f)


func _new_cues() -> void:
	if _cues != null and is_instance_valid(_cues):
		_cues.free()
	_cues = Node3D.new()
	_cues.name = "Cues"
	add_child(_cues)


## His voice for it: assets/audio/voice/proof/spike/burp_<take>.wav.
func _say(take: String, text: String) -> void:
	var path := "res://assets/audio/voice/proof/spike/burp_%s.wav" % take
	var env := PonyActing.envelope_of(path)
	if env.is_empty():
		env = StageActor._quiet_envelope(text)
	elif ResourceLoader.exists(path):
		var v := AudioStreamPlayer.new()
		v.stream = load(path) as AudioStream
		v.bus = &"Voice"
		_cues.add_child(v)
		v.play()
	spike.talk(env)
	var cin := Cinematic.shared(get_tree())
	cin.line(text, WHO)
	cin.speaking = text
	_after(env.size() / PonyActing.ENV_RATE + 0.35, func() -> void:
		if cin.speaking == text:
			cin.speaking = ""
			if cin.playing:
				cin.line(""))


func _bark(text: String) -> void:
	BarkScript.pop(spike, text, 2.6, WHO)


## His face: `side` east of him, `back` away, whichever way he looks.
func _face_shot(side: float, back: float, secs: float, call: Callable, up := 0.08) -> Dictionary:
	return {"from": _s(Vector3.ZERO) + Vector3(side, 0.88 + up, back), "look": _s(Vector3.ZERO) + Vector3(side * 0.05, 0.86, 0), "time": secs, "fov": 34.0, "dof": "look", "ease": "hold", "call": call}


# --- hello ----------------------------------------------------------------------------------

func _intro() -> void:
	state = BUSY
	_set_flag("burp_met")
	_new_cues()
	var you := _s(Vector3(-2.3, 0, 3.4))
	await _film([
		# WHY, BEFORE ANYTHING FLIES (owner 2026-12-24: "read random and weird"). This came after the catching.
		# He knows where the fire went, if not what it burns.
		{"from": _s(Vector3(1.5, 1.15, 3.2)), "look": _s(Vector3(-2.2, 2.0, -1.4)), "ease": "hold", "time": 3.8, "fov": 54.0, "dof_amount": 0.0,
			"call": func() -> void:
				_stand_player(you, here())
				player.visible = false
				spike.gaze(Vector2.ZERO)
				_turn_him(_s(Vector3(-3.0, 0, -0.6)))
				spike.play_clip(&"point")
				_after(0.5, func() -> void: _say("stove", "I lit their stove for them."))},
		{"from": pipe_mouth() + Vector3(5.0, -5.2, 6.5), "to": pipe_mouth() + Vector3(4.6, -4.8, 6.0), "look": pipe_mouth() + Vector3(0, 0.4, 0), "time": 3.0, "fov": 40.0,
			"call": func() -> void: _after(0.9, _puff_pipe.bind(true))},
		{"from": _s(Vector3(3.6, 1.2, 8.0)), "to": _s(Vector3(3.0, 1.2, 7.2)), "look": _s(Vector3(-2.2, 2.9, 0.0)), "time": 4.4, "fov": 54.0, "dof_amount": 0.0,
			"call": func() -> void:
				_stand_player(you, here())
				player.visible = true
				spike.play_clip(&"idle")
				_turn_him(you)
				_after(0.5, func() -> void: _hiccup(func() -> void: _hit_you(you), 1.1))},
		# Whose it was.
		{"from": you + Vector3(1.25, 0.75, 1.1), "to": you + Vector3(1.0, 0.6, 0.9), "look": you + Vector3(0.55, 0.22, 0.15), "time": 2.6, "fov": 36.0, "dof_amount": 0.0,
			"call": func() -> void:
				player.visible = false
				var n := _make(_cues, thing(0))
				n.global_position = you + Vector3(0.55, 0.05, 0.15)
				n.rotation.y = 0.7
				var name_ := whose(0)
				if name_ != "":
					_after(0.7, func() -> void: _say("whose", "Is that %s's?" % name_))},
		_face_shot(0.7, 2.5, 3.4, func() -> void:
			_turn_him(_s(Vector3(0.5, 0, 4)))
			spike.express(&"oh")
			_after(0.6, func() -> void: _say("burns", "What I burn comes back up."))),
		_face_shot(-0.8, 2.5, 3.0, func() -> void:
			spike.express(&"full")
			_cues.create_tween().tween_method(func(k: float) -> void: spike.swell(k), 0.0, 1.0, 2.8)
			_after(0.4, func() -> void: _say("another", "Here comes another one!"))),
	])
	_send_home()
	_lay()
	_call_cast()
	_next = 0.8
	if ranch != null and ranch.has_method("_toast"):
		ranch.call("_toast", "Catch what Spike burps up")


## The first of them: your problem now.
func _hit_you(you: Vector3) -> void:
	var n := _make(_cues, thing(0))
	var a := spike.mouth()
	var b := you + Vector3(0, 1.75, 0)
	var tw := n.create_tween()
	tw.tween_method(func(k: float) -> void:
		n.global_position = a.lerp(b, k) + Vector3(0, 6.0 * k * (1.0 - k), 0)
		n.scale = Vector3.ONE * clampf(k * 5.0, 0.15, 1.0)
		n.rotation = Vector3(k * TAU, k * 4.0, 0), 0.0, 1.0, 0.95)
	tw.tween_callback(func() -> void:
		_snd("jingle", b, 2.0, 9.0)
		var vis := player.get_node_or_null(^"Visuals") as Node3D
		if vis != null:
			vis.create_tween().tween_property(vis, "scale", vis.scale, 0.35).from(vis.scale * Vector3(1.1, 0.8, 1.1)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))


# --- something is stuck ---------------------------------------------------------------------

func _stuck() -> void:
	if state != BUSY:
		return
	_set_flag("burp_caught")
	_new_cues()
	var pile: Array[Node3D] = []
	var c := _on_couch(Vector3.ZERO)
	var you := _s(Vector3(-3.0, 0, 3.7))
	await _film([
		{"from": _s(Vector3(3.5, 1.6, 6.3)), "to": _s(Vector3(3.0, 1.5, 5.7)), "look": _s(Vector3(-1.0, 0.65, 1.2)), "time": 3.8, "fov": 46.0,
			"call": func() -> void:
				_stand_player(you, _s(Vector3(-0.2, 0, 0.8)))
				for i in _stack.size():
					var n := _stack[i]
					n.reparent(_cues)
					n.scale = Vector3.ONE
					n.global_position = _s(Vector3(-1.7 + 0.6 * (i % 5), 0.05, 1.5 + 0.65 * (i / 5)))
					if thing(i)[0] == &"ribbon_bow":
						n.global_position.y += 0.22
					n.rotation = Vector3(0, 0.3 * sin(i * 2.0), 0)
					pile.append(n)
				_stack.clear()
				_lag.clear()
				_turn_him(_s(Vector3(-0.6, 0, 2)))
				spike.gaze(Vector2(0, -0.08))
				_after(0.7, func() -> void: _say("miss", "Somepony must miss these."))},
		_face_shot(0.6, 2.5, 2.8, func() -> void:
			_turn_him(_s(Vector3(0.3, 0, 4)))
			spike.play_clip(&"idle")
			spike.express(&"full")
			_cues.create_tween().tween_method(func(k: float) -> void: spike.swell(k), 0.0, 1.0, 2.0)
			_after(0.7, func() -> void: _say("uhoh", "Uh oh. Big one."))),
		{"from": _s(Vector3(4.9, 1.5, 5.6)), "look": _s(Vector3(-0.9, 1.35, 1.0)), "ease": "hold", "time": 3.0, "fov": 54.0,
			"call": func() -> void:
				_stand_player(_s(Vector3(0.6, 0, 5.2)), here())
				player.visible = true
				spike.swell(1.0)
				_after(0.3, func() -> void:
					_burp(4.0)
					var n := _put(_cues, &"chaise", spike.mouth(), 0.1, COUCH_YAW)
					var a := spike.mouth()
					var tw := n.create_tween()
					tw.tween_method(func(k: float) -> void:
						n.global_position = a.lerp(c, k) + Vector3(0, 11.0 * k * (1.0 - k), 0)
						n.scale = Vector3.ONE * clampf(k * 3.0, 0.1, 1.0)
						n.rotation = Vector3(TAU * k, COUCH_YAW, 0), 0.0, 1.0, 1.15)
					tw.tween_callback(func() -> void:
						_snd("couch", c, 4.0, 14.0)
						Cinematic.shared(get_tree()).kick(0.12)
						for i in 7:
							_star(c + Vector3(1.2 * cos(i * 0.9), 0.15, 1.2 * sin(i * 0.9)), 0.8, Color(0.96, 0.95, 0.88, 0.8), &"puff", 0.7)
						for i in pile.size():
							var p := pile[i]
							p.create_tween().tween_property(p, "global_position:y", p.global_position.y, 0.3).from(p.global_position.y + 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)))},
		_face_shot(0.5, 2.3, 3.6, func() -> void:
			player.visible = false
			spike.express(&"full")
			spike.swell(0.5)
			_make_line(_cues)
			out = 0.62
			_shown = out
			_end_at = _s(Vector3(0.3, 0.42, 0.78))
			_free_end = true
			_after(0.7, func() -> void: _say("get", "Can you get that?"))),
	])
	_send_home()
	_lay()
	_laid = "%s %s %d" % [_flag("burp_caught"), done(), more()]
	_stand_player(_s(Vector3(1.2, 0, 3.6)), here())
	_call_cast()


## The end of it, hanging out of him.
func _hang_end() -> void:
	state = GRAB
	spike.rotation.y = 0.0
	spike.express(&"full")
	_make_line(_cast)
	out = 0.62
	_shown = out
	_end_at = _s(Vector3(0.3, 0.42, 0.78))
	_free_end = true
	var ring := GroundCue.make(Color(1.0, 0.8, 0.35), 0.9, 1.1)
	_cast.add_child(ring)
	ring.global_position = _s(Vector3(0, 0, 1.5))


# --- the cord -------------------------------------------------------------------------------

func _make_line(on: Node3D) -> void:
	_on_line.clear()
	_line = MeshInstance3D.new()
	_line.top_level = true
	on.add_child(_line)
	_line.global_transform = Transform3D.IDENTITY
	_line.mesh = ArrayMesh.new()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.95, 0.27, 0.27)
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	_line.material_override = m
	for i in int(LONG / GAP):
		var n := _cord_thing(_line, i)
		n.visible = false
		_on_line.append(n)
	_tight = 0.0
	_drag = 0.0


## In your mouth.
func _your_mouth() -> Vector3:
	var vis := player.get_node_or_null(^"Visuals") as Node3D
	var f := -(vis.global_basis.z if vis != null else player.global_basis.z).normalized()
	for sk: Skeleton3D in player.find_children("*", "Skeleton3D", true, false):
		var b := sk.find_bone("Head")
		if b >= 0:
			return sk.global_transform * sk.get_bone_global_pose(b).origin + f * 0.42 + Vector3(0, -0.06, 0)
	return player.global_position + Vector3(0, 1.3, 0) + f * 0.6


## A point `k` along it, 0 at him.
func _cord_at(a: Vector3, b: Vector3, k: float, sag: float) -> Vector3:
	var p := a.lerp(b, k) - Vector3(0, sag * 4.0 * k * (1.0 - k), 0)
	p.y = maxf(p.y, float(ground_fn.call(p.x, p.z)) + 0.06)
	return p


func _draw_line(delta: float) -> void:
	_shown = lerpf(_shown, out, 1.0 - exp(-9.0 * delta))
	var a := spike.mouth() if not _over_end() else _s(Vector3(0.15, 0.06, 1.25))
	var b := _end_at if _free_end else _your_mouth()
	var span := a.distance_to(b)
	var sag := lerpf(0.09 * span, 0.0, _tight) + maxf(0.0, -_tight) * 2.2
	var shiver := 0.02 * sin(Time.get_ticks_msec() * 0.06) if _tight > 0.9 else 0.0
	var pts := PackedVector3Array()
	var n := 40
	for i in n + 1:
		pts.append(_cord_at(a, b, float(i) / n, sag) + Vector3(0, shiver * sin(PI * i / n), 0))
	_tube(pts, 0.02)
	# Fixed to the cord, from your end: they go where it goes.
	var side := (b - a).cross(Vector3.UP).normalized()
	var yaw := atan2(side.x, side.z) if side.length() > 0.5 else 0.0
	if side.x < 0.0:
		yaw += PI
	for i in _on_line.size():
		var t := _on_line[i]
		var from_him := _shown - ((0.12 if _free_end else 0.35) + GAP * i)
		t.visible = from_him > (1.1 if _over_end() else 0.05)
		if not t.visible:
			continue
		if from_him > span:
			# Paid out past you: a heap at your hooves.
			var h := _heap(i)
			t.global_position = t.global_position.lerp(h, 1.0 - exp(-10.0 * delta))
			t.rotation = Vector3(-0.9 + 0.5 * sin(i * 2.0), i * 1.7, 0.4 * sin(i * 1.1))
			continue
		var p := _cord_at(a, b, from_him / span, sag)
		var lift := maxf(0.0, float(ground_fn.call(p.x, p.z)) + (0.5 if i % 2 else 0.28) - p.y)
		t.global_position = p + Vector3(0, lift * (1.0 if _tight >= 0.0 else 0.4), 0)
		t.rotation = Vector3(-1.1 * maxf(0.0, -_tight), yaw, 0.12 * sin(Time.get_ticks_msec() * 0.003 + i) * (1.0 - absf(_tight)))
		t.scale = Vector3.ONE * clampf(from_him * 3.0, 0.2, 1.0)


func _over_end() -> bool:
	return _tight <= -0.99


func _heap(i: int) -> Vector3:
	var at := player.global_position
	return _g(at.x - 0.9 + 0.55 * sin(i * 2.3), at.z - 0.25 + 0.6 * cos(i * 1.9), 0.18 + 0.05 * (i % 5))


func _tube(pts: PackedVector3Array, r: float) -> void:
	var v := PackedVector3Array()
	var nm := PackedVector3Array()
	var ix := PackedInt32Array()
	const SIDES := 6
	for i in pts.size():
		var f := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var x := f.cross(Vector3.UP if absf(f.y) < 0.95 else Vector3.RIGHT).normalized()
		var y := x.cross(f)
		for j in SIDES:
			var a := TAU * j / SIDES
			var d := x * cos(a) + y * sin(a)
			nm.append(d)
			v.append(pts[i] + d * r)
			if i > 0:
				var p := (i - 1) * SIDES + j
				var q := (i - 1) * SIDES + (j + 1) % SIDES
				ix.append_array([p, q, p + SIDES, q, q + SIDES, p + SIDES])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nm
	arr[Mesh.ARRAY_INDEX] = ix
	var m := _line.mesh as ArrayMesh
	m.clear_surfaces()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	(_line.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED


# --- pulling --------------------------------------------------------------------------------

static func _key_of(action: StringName) -> String:
	return "" if DisplayServer.get_name() == "headless" else InputDeviceScript.hint(action)


func _haul() -> void:
	state = BUSY
	_new_cues()
	if _cast != null:
		_cast.queue_free()
	_cast = Node3D.new()
	add_child(_cast)
	_make_line(_cast)
	out = 0.9
	_shown = out
	_free_end = false
	_full = 0.0
	_pull_t = 0.0
	_stuck_t = -1.0
	_asks = 0
	tugs = 0
	_over = false
	_step = 0.0
	_said = 0
	_rig = Node3D.new()
	_aim = Node3D.new()
	_cues.add_child(_rig)
	_cues.add_child(_aim)
	var vis := player.get_node_or_null(^"Visuals") as Node3D
	if vis != null:
		_vis_was = vis.transform
	var end := {"node": null}
	await _film([
		{"follow": _rig, "from": Vector3.ZERO, "to": Vector3.ZERO, "look_node": _aim, "look_height": 0.0, "time": 600.0, "fov": 52.0, "dof_amount": 0.0,
			"until": func() -> bool: return _over, "caption": "%s  pull" % _key_of(&"interact"),
			"call": func() -> void:
				player.visible = true
				spike.rotation.y = 0.0
				spike.express(&"full")
				pulling = true
				_pull(0.0)},
		# He looks down at it.
		_face_shot(0.95, 2.2, 5.4, func() -> void:
			pulling = false
			_tight = 1.0
			spike.swell(0.2)
			spike.express(&"oh")
			_after(0.5, func() -> void: spike.gaze(Vector2(-0.12, -0.2)))
			_after(1.3, _tug)
			_after(2.5, func() -> void: spike.gaze(Vector2(0.05, 0.0)))
			_after(2.9, func() -> void: _say("wasnt", "That was not me."))),
		# You go with it.
		{"from": _s(Vector3(4.6, 1.0, REACH - 3.6)), "look": _s(Vector3(0, 0.98, REACH - 1.5)), "ease": "hold", "time": 3.4, "fov": 44.0,
			"call": func() -> void:
				spike.gaze(Vector2.ZERO)
				_after(0.9, func() -> void:
					_hall("creak", -2.0)
					_cues.create_tween().tween_method(func(k: float) -> void:
						_drag = k
						_place_you(), _drag, _drag + 1.1, 1.7).set_trans(Tween.TRANS_SINE)
					_cues.create_tween().tween_property(self, "out", out - 1.8, 1.7))},
		# And then it does not.
		{"from": pipe_mouth() + Vector3(5.0, -5.2, 6.5), "look": pipe_mouth() + Vector3(0, 0.4, 0), "ease": "hold", "time": 2.8, "fov": 40.0,
			"call": func() -> void: _after(0.8, _puff_pipe.bind(true))},
		{"from": _s(Vector3(7.6, 1.8, 7.8)), "look": _s(Vector3(0, 0.75, 5.2)), "ease": "hold", "time": 2.6, "fov": 54.0,
			"call": func() -> void:
				spike.express(&"full")
				_after(0.5, func() -> void:
					_burp(-3.0)
					_tight = -1.0
					_snd("slack", _s(Vector3(0, 0, 3)), 3.0, 12.0)
					_snd("jingle", _s(Vector3(0, 0, 5)), 0.0, 12.0))
				end.node = _put(_cues, &"cord_loop", _s(Vector3(0.15, 0.03, 1.25)), 1.3, 0.0)
				(end.node as Node3D).visible = false
				_after(0.55, func() -> void: (end.node as Node3D).visible = true)},
		# What was on the other end.
		{"from": _s(Vector3(1.1, 1.5, 2.6)), "to": _s(Vector3(0.75, 1.0, 1.95)), "look": _s(Vector3(0.14, 0.02, 0.98)), "time": 5.0, "fov": 34.0,
			"call": func() -> void:
				_tight = -1.0
				spike.visible = false
				(end.node as Node3D).visible = true
				for i in 6:
					_after(0.4 + 0.7 * i, func() -> void:
						var s := _star(_s(Vector3(0.42, 0.1, 1.45)), 0.16, GREEN, &"puff", 1.4)
						s.create_tween().tween_property(s, "global_position", s.global_position + Vector3(0.05, 0.6, 0), 1.4))},
		_face_shot(0.6, 2.5, 3.4, func() -> void:
			spike.visible = true
			player.visible = false
			spike.express(&"grin")
			_after(0.6, func() -> void: _say("better", "All better!"))),
		# Behind him, it smokes.
		{"from": _s(Vector3(3.6, 1.0, 5.4)), "to": _s(Vector3(3.3, 1.0, 5.0)), "look": _s(Vector3(-2.6, 2.95, 0)), "time": 5.4, "fov": 54.0, "dof_amount": 0.0,
			"call": func() -> void:
				spike.express(&"calm")
				_after(1.0, _puff_pipe.bind(true))
				_after(2.0, func() -> void:
					spike.express(&"full")
					spike.swell(1.0)
					_snd("burp", spike.mouth(), -14.0, 6.0))
				# He swallows it.
				_after(3.1, func() -> void:
					spike.swell(0.0)
					spike.express(&"smirk")
					spike.gaze(Vector2(0.1, 0.02)))},
	])
	pulling = false
	spike.visible = true
	if vis != null:
		vis.transform = _vis_was
	_plant_you(true)
	_set_flag("burp_done")
	_story().call("set_var", "burp_day", _day)
	_send_home()
	_lay()
	_laid = "%s %s %d" % [_flag("burp_caught"), done(), more()]
	_stand_player(_s(Vector3(1.0, 0, 4.4)), here())
	if pay.is_valid():
		pay.call(PAY)
	_call_cast()


func _plant_you(on: bool) -> void:
	for m in player.find_children("HoofPlanter", "SkeletonModifier3D", true, false):
		(m as SkeletonModifier3D).active = on


## You, as far back as the cord lets you, looking at him.
func _place_you() -> void:
	var d := clampf(_shown + 0.75, 1.6, REACH) - _drag
	var at := _s(Vector3(0.0, 0, d))
	var moved := at.distance_to(player.global_position)
	player.global_position = at + Vector3(0, 0.02, 0)
	var vis := player.get_node_or_null(^"Visuals") as Node3D
	if vis != null:
		# Haunches down, against it.
		vis.rotation = Vector3(0.1 * maxf(_tight, 0.0), _yaw_to(at, here()), 0)
	var an: AnimationPlayer = player.call("get_animation_player") if player.has_method("get_animation_player") else null
	if an != null and an.has_animation(&"walk"):
		if an.current_animation != &"walk":
			an.play(&"walk", 0.1, 0.0)
		_step = fposmod(_step - (moved / Gait.WALK_CLIP_SPEED if _drag <= 0.0 else 0.0), an.get_animation(&"walk").length)
		an.seek(_step, true)


func _pull(delta: float) -> void:
	_pull_t += delta
	_place_you()
	var far := clampf((_shown - 1.0) / (REACH - 1.0), 0.0, 1.0)
	var cam := Vector3(lerpf(4.4, 8.8, far), lerpf(1.35, 2.7, far), lerpf(2.6, 8.4, far))
	_rig.global_position = _s(cam)
	_aim.global_position = _s(Vector3(0, lerpf(0.85, 1.45, far), lerpf(1.0, 6.1, far)))
	var pressed := InputMap.has_action(&"interact") and Input.is_action_just_pressed(&"interact") and _pull_t > 0.5
	if _stuck_t >= 0.0:
		_against(delta, pressed)
		return
	_full = minf(1.0, _full + delta / 0.95)
	spike.swell(_full)
	_tight = lerpf(_tight, 0.35 + 0.4 * _full, clampf(delta * 6.0, 0.0, 1.0))
	if pressed or _full >= 1.0 and _pull_t > HELP_AFTER:
		_heave()


func _heave() -> void:
	var good := _full >= READY
	out = minf(LONG, out + (HEAVE if good else SLIP))
	_full = 0.0 if good else _full * 0.6
	_tight = 1.0
	_snd("jingle", _s(Vector3(0, 1, 2)), -2.0, 12.0)
	if good:
		_burp(-5.0)
		_after(0.52, func() -> void: spike.express(&"full"))
	var lines: Array = [[0.14, "going", "Keep going!"], [0.38, "tickles", "It tickles!"], [0.62, "long", "How long is this thing?"], [0.88, "all", "Is that all of it?"]]
	if _said < lines.size() and out >= LONG * float(lines[_said][0]):
		_say(lines[_said][1], lines[_said][2])
		_said += 1
	if out >= LONG:
		_stuck_t = 0.0


## It will not come. And it has noticed you.
func _against(delta: float, pressed: bool) -> void:
	_stuck_t += delta
	spike.swell(lerpf(0.2, 0.0, clampf(_stuck_t, 0.0, 1.0)))
	_tight = lerpf(_tight, 1.0, clampf(delta * 5.0, 0.0, 1.0))
	if _stuck_t > 1.0 and (pressed or _stuck_t > 5.0) and _asks < 2:
		_asks += 1
		_stuck_t = 0.0
		_hall("creak", -3.0)
		_drag = minf(_drag, 0.0) - 0.25
		_cues.create_tween().tween_property(self, "_drag", 0.0, 0.35)
		# One for one. Two for two.
		_after(1.15, _tug)
		if _asks == 2:
			_after(1.6, _tug)
			_after(3.4, func() -> void: _over = true)


## Something has hold of the other end.
func _tug() -> void:
	tugs += 1
	_hall("tug", 2.0)
	Cinematic.shared(get_tree()).kick(0.05)
	spike.express(&"oh")
	out -= 0.45
	var tw := _cues.create_tween()
	tw.tween_method(func(k: float) -> void:
		_drag = k
		_place_you(), _drag, _drag + 0.4, 0.16).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	_cues.create_tween().tween_property(spike, "scale", Vector3.ONE, 0.3).from(Vector3(0.94, 1.06, 0.94))


# --- sounds, fire, sparkle ------------------------------------------------------------------

func _stream(id: String) -> AudioStream:
	return load("res://assets/audio/scenes/spike/%s.wav" % id) as AudioStream


func _snd(id: String, at: Vector3, db := 0.0, reach := 8.0) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = _stream(id)
	p.volume_db = db
	p.unit_size = reach
	p.max_distance = 90.0
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	_cues.add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)
	p.play()


## The same wherever the camera is.
func _hall(id: String, db := 0.0) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = _stream(id)
	p.volume_db = db
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	_cues.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


func _flame(at: Vector3, way: Vector3) -> void:
	for i in 7:
		var s := _star(at, 0.42 - 0.03 * i, GREEN.lightened(0.1 * (i % 4)), &"puff", 0.55)
		s.create_tween().tween_property(s, "global_position", at + way * (0.25 + 0.16 * i) + Vector3(randf_range(-0.15, 0.15), 0.1 * i, randf_range(-0.15, 0.15)), 0.5).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)


func _star(at: Vector3, size: float, c: Color, kind: StringName, secs: float) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = GroundCue.picture(kind)
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	s.transparent = true
	s.modulate = c
	s.pixel_size = size / float(GroundCue.SIZE)
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cues.add_child(s)
	s.global_position = at
	var tw := s.create_tween()
	tw.tween_property(s, "scale", Vector3.ONE, secs * 0.3)
	tw.tween_interval(secs * 0.3)
	tw.tween_property(s, "scale", Vector3.ONE * 0.05, secs * 0.4)
	tw.tween_callback(s.queue_free)
	return s


func _twinkle(at: Vector3, n: int, reach: float, c: Color) -> void:
	for i in n:
		var a := TAU * i / n
		var s := _star(at, 0.36, c.lightened(0.35 if i % 2 else 0.0), &"star", 0.6)
		s.create_tween().tween_property(s, "global_position", at + Vector3(cos(a), sin(a) * 0.8 + 0.25, sin(a * 2.0) * 0.4) * reach, 0.5) \
			.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
