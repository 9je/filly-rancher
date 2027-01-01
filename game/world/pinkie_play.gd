extends Node3D
## WHAT YOU DO ABOUT TWO DOZEN PINKIES (docs/SHOW_MOMENTS.md 6; the day round it is pinkie_day.gd). Two parts of one film,
## each a shot with no end of its own (cinematic.gd `until`), your body moved from here:
##   ROUND  the green, seen from above and behind; the tent is at the top of the picture. Run into one and she flies the way
##          you ran, and whoever is in her way flies too. They bounce on the market's stalls till those go over; they pile up
##          into a tower; they find a cart, and a party cannon. Honk, and those who hear it come after you.
##          What still stands at the end is the skill in it.
##   WATCH  the wall is drying, and two dozen of her sit and look at it. Whoever looks at anything else is all air: put the
##          light on her, and up she goes. Nopony can sit still next to somepony who can't.
## Nothing can be lost: in the end they go in by themselves, and in the end nopony can bear a wall.
## No bodies and no physics: a list of them, and one flip book each (pinkie_crowd.gd).

const Steps := preload("res://systems/steps.gd")
const Crowd := preload("res://world/pinkie_crowd.gd")
const GameProps := preload("res://world/game_props.gd")
const GroundCue := preload("res://world/ground_cue.gd")
const SmashScript := preload("res://world/smash.gd")
const InputDeviceScript := preload("res://systems/input_device.gd")
const ReaderScript := preload("res://systems/reader.gd")
const SOUNDS: Array[String] = ["romp", "clock", "boing", "honk", "thump", "crash", "bonk", "clang", "gulp", "pins", "cart", "cannon", "whee", "giggle",
	"ooh", "whistle", "tick", "eep", "inflate", "hush", "fun", "acres", "aww", "drip", "dry", "low", "tie", "pops", "whee_all", "pop"]
const PROPS: Array[String] = ["pk_tent", "pk_stall", "apple_cart", "party_cannon", "heap_apple", "imp_bit_plank", "confetti", "pk_room", "pk_wall", "pk_tin", "pk_brush",
	"pk_bench", "pk_rail", "pk_tag", "note"]
const SND := "res://assets/audio/scenes/pinkies/"

enum { NONE, ROUND, WATCH }
enum { HOP, ON, FLY, PILE, RIDE, IN }

const MANY := 24
# --- the green
const TENT := Vector2(-85.6, -22.4)
const MOUTH := Vector2(-81.9, -22.4)
const FIELD := Rect2(-80.6, -27.0, 20.6, 10.4)
const TOWER := Vector2(-72.5, -26.0)
const TOWER_R := 2.3
## Where the stalls stand, and their cloth.
const STALLS: Array[Array] = [[Vector2(-77.6, -17.2), "8fd3b0"], [Vector2(-71.2, -21.2), "ff8a7a"], [Vector2(-66.6, -25.4), "ffc94d"], [Vector2(-65.6, -18.4), "7fc4f0"]]
const SPEED := 7.6
const PUSH := 9.0
const G := 15.0
const REACH := 1.35
## So much bouncing (Pinkies times seconds) and a stall goes over; so many find room on one.
const STURDY := 27.0
const ROOM := 5
const ROOF := 2.45
## The cart comes, the pile starts, the cannon is found, everypony goes home (seconds).
const CART_AT := 16.0
const PILE_AT := 9.0
const CANNON_AT := 34.0
const TIRED := 62.0
const LAST := 92.0
## With so few left outside, so many come out again.
const SNEEZE: Array[Array] = [[13, 5], [6, 4]]
const CANNON := Vector2(-71.4, -16.6)
const HONK := 9.5
# --- the tent, inside
const ROOM_AT := Vector3(-600, 330, -600)
const ROWS: Array[int] = [7, 8, 9]
const SEAT := 1.32
const HOLD := 5.0

var ranch: Node3D
var player: CharacterBody3D
var ground := Callable()
var mode := NONE
var over := false
## For the probe and the tests.
var left := MANY
var standing := STALLS.size()
var best := 0
var bonks := 0
var picked := 0
var burst := 0
var wrong := 0
var us := 0
var took := 0.0

var crowd: Crowd
var rig: Node3D
var aim: Node3D
var tent: Node3D
var room: Node3D
var paint: ShaderMaterial
var music: AudioStreamPlayer

var _set: Node3D
var _all: Array[Copy] = []
var _stalls: Array[Dictionary] = []
var _cart: Node3D
var _cannon: Node3D
var _smash: SmashScript
var _t := 0.0
var _p := Vector2.ZERO
var _v := Vector2.ZERO
var _up := 0.0
var _vup := 0.0
var _down := 0.0
var _face := Vector2(-1, 0)
var _honk := 0.0
var _hop_all := -1.0
var _chain := 0
var _chain_t := 0.0
var _pile: Array[int] = []
var _pile_p := Vector2(-70, -18)
var _pile_v := Vector2.ZERO
var _pile_h := 0.0
var _ride := -1.0
var _shot := 0.0
var _gulp := 0.0
var _full := 0.0
var _under: Decal
var _sneezes := 0
var _cam := Vector3.ZERO
var _was := Transform3D.IDENTITY
var _held := false
var _told := -1
var _streams := {}
var _voices := 0
var _asked := false
## What the worker read: sounds, props, the herd's picture.
var _kept := {}
## The worker is at it: nothing to be done this turn.
var waits := false

var _at := 0
var _turn := 0.0
var _next := 0.0
var _all_look := 0.0
var _look_way := &"sit_left"
var _fidget := 0.0
var _beam: SpotLight3D
var _mark: Sprite3D
var _fly: Node3D
var _hold_t := 0.0
var _dim := 0.0


class Copy:
	var p := Vector2.ZERO
	var v := Vector2.ZERO
	var h := 0.0
	var vh := 0.0
	var yaw := 0.0
	var spin := 0.0
	var is_ := HOP
	var wait := 0.0
	var stall := -1
	var spot := Vector2.ZERO
	var come := 0.0
	var hops := 0
	var free := 0.0
	var goal := Vector2.ZERO
	# In the tent: where she sits, what she is at, how long she has been.
	var seat := Vector3.ZERO
	var row := 0
	var col := 0
	var pose := &"sit"
	var bad := -1.0
	var air := -1.0
	var sad := 0.0
	var phase := 0.0
	var roof := Vector3.ZERO


func setup(ranch_: Node3D, player_: CharacterBody3D, ground_: Callable) -> void:
	name = "PinkiePlay"
	ranch = ranch_
	player = player_
	ground = ground_
	set_process(false)


func g(p: Vector2, up := 0.0) -> Vector3:
	return Vector3(p.x, (float(ground.call(p.x, p.y)) if ground.is_valid() else 0.0) + up, p.y)


# --- standing it up ------------------------------------------------------------------------------------------

func _new_set() -> void:
	if _set != null:
		return
	_set = Node3D.new()
	_set.name = "PinkieSet"
	add_child(_set)
	rig = Node3D.new()
	aim = Node3D.new()
	_set.add_child(rig)
	_set.add_child(aim)


## The green, a thing a call, till it says true.
func ready_green() -> bool:
	_new_set()
	waits = false
	if not Crowd.ready_up(self) or not _hear():
		waits = true
		return false
	if crowd == null:
		crowd = Crowd.new()
		_set.add_child(crowd)
		crowd.global_position = g(FIELD.get_center())
		_deal()
		return false
	if tent == null:
		tent = _put(&"pk_tent", g(TENT), PI * 0.5)
		return false
	if _stalls.size() < STALLS.size():
		var s: Array = STALLS[_stalls.size()]
		var n := _put(&"pk_stall", g(s[0]), 0.25 * (_stalls.size() - 1.5))
		GameProps.tint(n, Color(String(s[1])))
		_stalls.append({"n": n, "p": s[0], "load": 0.0, "on": 0, "down": false, "yaw": n.rotation.y, "fall": Vector2.RIGHT})
		return false
	if _cart == null:
		_cart = _put(&"apple_cart", Vector3(0, -200, 0))
		_cart.visible = false
		return false
	if _cannon == null:
		_cannon = _put(&"party_cannon", g(CANNON), 0.0)
		return false
	if _smash == null:
		_smash = SmashScript.new()
		_set.add_child(_smash)
		_smash.setup(func(x: float, z: float) -> float: return g(Vector2(x, z)).y)
		return false
	# (One a turn: each is a prop stood up only to be taken apart.)
	for k: Array in [[&"fruit", &"heap_apple", Color(0.95, 0.45, 0.35), 48], [&"plank", &"imp_bit_plank", Color(0.85, 0.62, 0.38), 36], [&"paper", &"confetti", Color(1.0, 0.6, 0.8), 40]]:
		if not _smash.has_meta(k[0]):
			_smash.set_meta(k[0], true)
			_smash.kind(k[0], k[1], k[2], k[3])
			return false
	return true


## Every noise of it, read by the worker while you come.
func _hear() -> bool:
	if not _asked:
		_asked = true
		for path in _wanted():
			ReaderScript.ask(path)
		return false
	for path in _wanted():
		if _kept.has(path):
			continue
		match ReaderScript.status(path):
			ResourceLoader.THREAD_LOAD_LOADED:
				_kept[path] = ReaderScript.take(path)
			ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				return false
			_:
				_kept[path] = null
	return true


static func _wanted() -> Array[String]:
	var out: Array[String] = ["res://assets/textures/herd.png"]
	for id in SOUNDS:
		out.append(_path(id))
	for id in PROPS:
		out.append(GameProps.DIR + id + ".glb")
	return out


static func _path(id: String) -> String:
	return SND + id + (".ogg" if id in ["romp", "clock"] else ".wav")


func _put(id: StringName, at: Vector3, yaw := 0.0) -> Node3D:
	var n := GameProps.make(id)
	_set.add_child(n)
	n.global_position = at
	n.rotation.y = yaw
	return n


## Where they are when you come: all over it.
func _deal() -> void:
	_all.clear()
	seed(41)
	for i in MANY:
		var c := Copy.new()
		c.p = Vector2(randf_range(FIELD.position.x + 5.0, FIELD.end.x), randf_range(FIELD.position.y + 2.0, FIELD.end.y - 1.0))
		c.wait = randf() * 0.6
		c.yaw = randf() * TAU
		c.goal = c.p
		c.phase = randf() * TAU
		_all.append(c)
	randomize()


func strike() -> void:
	quit_part()
	if _set != null:
		_set.queue_free()
	_set = null
	crowd = null
	tent = null
	room = null
	paint = null
	_cart = null
	_cannon = null
	_smash = null
	_beam = null
	_mark = null
	_fly = null
	_under = null
	rig = null
	aim = null
	_all.clear()
	_stalls.clear()
	_pile.clear()
	_streams.clear()
	_kept.clear()
	_asked = false


func quit_part() -> void:
	mode = NONE
	set_process(false)
	_hold(false)
	if music != null and is_instance_valid(music):
		music.queue_free()
	music = null


# --- you -------------------------------------------------------------------------------------------------------

func _vis() -> Node3D:
	return player.get_node_or_null(^"Visuals") as Node3D


func _hold(on: bool) -> void:
	if _held == on:
		return
	_held = on
	for m in player.find_children("HoofPlanter", "SkeletonModifier3D", true, false):
		(m as SkeletonModifier3D).active = not on
	var v := _vis()
	if v == null:
		return
	if on:
		_was = v.transform
	else:
		v.transform = _was


func clip(id: StringName, blend := 0.12) -> void:
	var an: AnimationPlayer = player.call("get_animation_player") if player.has_method("get_animation_player") else null
	if an != null and an.has_animation(id) and an.current_animation != id:
		an.play(id, blend)


func you(at: Vector3, way: Vector2, up := 0.0, turn := Vector3.ZERO) -> void:
	player.global_position = at
	player.velocity = Vector3.ZERO
	var v := _vis()
	if v != null:
		v.position = Vector3(0, up, 0)
		v.rotation = Vector3(turn.x, atan2(-way.x, -way.y) + turn.y, turn.z)


static func _axis(a: StringName, b: StringName) -> float:
	return Input.get_axis(a, b) if InputMap.has_action(a) and InputMap.has_action(b) else 0.0


static func _hit_key(a: StringName) -> bool:
	return InputMap.has_action(a) and Input.is_action_just_pressed(a)


static func key(a: StringName) -> String:
	return "" if DisplayServer.get_name() == "headless" else InputDeviceScript.hint(a)


func _line(text: String) -> void:
	Cinematic.shared(get_tree()).line(text)


func _kick(k: float) -> void:
	Cinematic.shared(get_tree()).kick(k)


func _process(delta: float) -> void:
	var c := Time.get_ticks_usec()
	delta = minf(delta, 0.05)
	_t += delta
	match mode:
		NONE:
			_bounce_about(delta)
		ROUND:
			_round(delta)
		WATCH:
			_watch(delta)
	us = Time.get_ticks_usec() - c


# --- before it begins: so many of them, about the place ----------------------------------------------------------

## How many there are to be seen while you come over the grass (pinkie_day.gd): more all the time.
var shown := 0
## Nopony nearer than this to that.
var keep := Vector2.ZERO
var keep_r := 0.0


func clear_round(at: Vector2, r: float) -> void:
	keep = at
	keep_r = r
	for c in _all:
		if c.p.distance_to(at) < r:
			c.p = _out_of(c.p, at, r + randf())
			c.goal = _somewhere()


## All of them stand and look at this.
var stare := Vector3.INF


func about(n: int) -> void:
	shown = n
	mode = NONE
	set_process(true)


func _bounce_about(delta: float) -> void:
	if crowd == null or _all.is_empty():
		return
	for i in _all.size():
		var c := _all[i]
		if stare != Vector3.INF:
			c.h = maxf(0.0, c.h - 7.0 * delta)
			c.yaw = lerp_angle(c.yaw, atan2(c.p.x - stare.x, c.p.y - stare.z), 1.0 - exp(-12.0 * delta))
		else:
			# (Not over your head, and not through you.)
			if player.visible or keep_r > 0.0:
				var from := keep if keep_r > 0.0 else Vector2(player.global_position.x, player.global_position.z)
				var d := c.p - from
				if d.length() < maxf(keep_r, 3.4):
					c.p += (d.normalized() if d.length() > 0.1 else Vector2.LEFT) * delta * 6.0
			_hop(c, delta, 2.4)
	draw_green(shown)


func draw_green(n := MANY) -> void:
	crowd.begin()
	var o := crowd.global_position
	for i in mini(n, _all.size()):
		var c := _all[i]
		if c.is_ == IN:
			continue
		var at := g(c.p, c.h) - o
		var pose := &"up"
		var squash := 0.0
		match c.is_:
			FLY:
				pose = &"fly"
			PILE:
				pose = &"stand"
				squash = 0.06 * sin(_t * 9.0 + i)
			_:
				if stare != Vector3.INF and c.h <= 0.02:
					pose = &"what"
				elif c.h <= 0.02 and c.is_ != RIDE:
					pose = &"down"
					squash = 0.22
				else:
					pose = &"up" if c.vh > -1.0 else &"down"
					squash = -0.10 * clampf(c.vh / 5.0, 0.0, 1.0)
		crowd.put(pose, Crowd.stand(at, c.yaw, squash, c.spin if c.is_ == FLY else 0.0))
	crowd.done()


## One of them in the air or about to be. True on the frame she comes down.
func _hop(c: Copy, delta: float, pace: float) -> bool:
	if c.h > 0.0 or c.vh > 0.0:
		c.vh -= G * delta
		c.h += c.vh * delta
		c.p += c.v * delta
		if c.v.length() > 0.3:
			c.yaw = lerp_angle(c.yaw, atan2(-c.v.x, -c.v.y), 1.0 - exp(-10.0 * delta))
		if c.h > 0.0:
			return false
		c.h = 0.0
		c.vh = 0.0
		c.wait = randf_range(0.05, 0.16)
		return true
	c.wait -= delta
	if c.wait <= 0.0:
		var d := c.goal - c.p
		if d.length() < 1.2 and c.come <= 0.0:
			c.goal = _somewhere()
			d = c.goal - c.p
		c.vh = randf_range(4.2, 5.4)
		c.v = d.normalized() * minf(pace, d.length() / 0.5)
	return false


func _somewhere() -> Vector2:
	for i in 6:
		var q := Vector2(randf_range(FIELD.position.x + 1.5, FIELD.end.x), randf_range(FIELD.position.y, FIELD.end.y))
		if q.distance_to(TOWER) > TOWER_R + 0.8 and _stalls.all(func(s: Dictionary) -> bool: return (s.p as Vector2).distance_to(q) > 1.8):
			return q
	return FIELD.get_center()


# --- ROUND ------------------------------------------------------------------------------------------------------

func start_round() -> void:
	over = false
	mode = ROUND
	keep_r = 0.0
	if _under == null:
		_under = GroundCue.make(Color(1.0, 0.95, 0.75), 1.25, 1.6)
		_set.add_child(_under)
	_under.visible = true
	stare = Vector3.INF
	_t = 0.0
	left = MANY
	standing = STALLS.size()
	best = 0
	bonks = 0
	_ride = -1.0
	_full = 0.0
	_sneezes = 0
	_shot = CANNON_AT
	_told = -1
	player.visible = true
	_hold(true)
	_p = Vector2(-62.0, -21.2)
	_v = Vector2.ZERO
	_face = Vector2(-1, 0)
	_up = 0.0
	_vup = 0.0
	_down = 0.0
	for i in _all.size():
		var c := _all[i]
		if c.p.distance_to(_p) < 4.0:
			c.p.x -= 5.0
		# The first are on their way to the stalls already.
		c.stall = i % STALLS.size() if i < 9 else -1
		c.goal = _stalls[c.stall].p if c.stall >= 0 else _somewhere()
	_cam = Vector3.ZERO
	music = _hall("romp", -7.0, true)
	set_process(true)
	_round(0.0)


func _round(delta: float) -> void:
	_you_run(delta)
	_honk = maxf(0.0, _honk - delta)
	_chain_t -= delta
	if _chain_t <= 0.0:
		_chain = 0
	_carts(delta)
	_piles(delta)
	var late := _t > TIRED
	for i in _all.size():
		var c := _all[i]
		c.free = maxf(0.0, c.free - delta)
		c.come = maxf(0.0, c.come - delta)
		match c.is_:
			HOP:
				if late or c.come > 0.0:
					c.goal = MOUTH if late and c.come <= 0.0 else (MOUTH if _p.distance_to(MOUTH) < 5.0 else _p + (c.p - _p).normalized() * 1.7)
				elif c.stall >= 0:
					c.goal = _stalls[c.stall].p
				var came := _hop(c, delta, 5.4 if c.come > 0.0 else (4.2 if late else 3.0))
				_off_things(c)
				if c.p.distance_to(MOUTH) < (3.0 if late or c.come > 0.0 else 1.5):
					_goes_in(i)
				elif came:
					_think(i)
				_bump(i)
			ON:
				_on_stall(c, delta)
				_bump(i)
			FLY:
				_flies(i, delta)
	for s in _stalls:
		_sway(s, delta)
	_gulp = maxf(0.0, _gulp - delta * 2.6)
	if tent != null:
		var k := sin(_gulp * PI * 3.0) * _gulp * 0.09
		tent.scale = Vector3(1.0 + k, 1.0 - k * 0.7, 1.0 + k)
	_sneeze(delta)
	draw_green()
	_look_down(delta)
	_say_left()
	if left <= 0 and _full <= 0.0 or _t > LAST:
		took = _t
		over = true
		_line("")
		_under.visible = false
		set_process(false)


func _say_left() -> void:
	if _t < 5.0:
		return
	if _told != left:
		_told = left
		_line("%d to go" % left if left > 0 else "")


func _you_run(delta: float) -> void:
	var want := Vector2(-_axis(&"move_back", &"move_forward"), -_axis(&"move_left", &"move_right")).limit_length(1.0)
	_down = maxf(0.0, _down - delta)
	if _down > 0.0:
		want = Vector2.ZERO
	_v = _v.lerp(want * SPEED, 1.0 - exp(-delta * (7.0 if want != Vector2.ZERO else 9.0)))
	_p += _v * delta
	_p = _p.clamp(FIELD.position, FIELD.end)
	_p = _out_of(_p, TOWER, TOWER_R)
	for s in _stalls:
		if not s.down:
			var q: Vector2 = s.p
			if _p.distance_to(q) < 2.0 and _v.length() > 3.0:
				_ram(s)
			_p = _out_of(_p, q, 1.45)
	if _hit_key(&"jump") and _up <= 0.0 and _down <= 0.0:
		_vup = 5.2
		_hop_all = 0.22
		_snd("boing", g(_p, 1.0), -4.0, randf_range(0.9, 1.0))
	if _vup != 0.0 or _up > 0.0:
		_vup -= G * delta
		_up += _vup * delta
		if _up <= 0.0:
			_up = 0.0
			_vup = 0.0
	# They do as you do, a moment after.
	if _hop_all >= 0.0:
		_hop_all -= delta
		if _hop_all < 0.0:
			for c in _all:
				if c.is_ == HOP and c.p.distance_to(_p) < 12.0:
					c.vh = 5.6
					c.v *= 0.3
	if (_hit_key(&"interact") or _hit_key(&"beam")) and _honk <= 0.0:
		honk()
	if _v.length() > 0.8:
		_face = _face.slerp(_v.normalized(), 1.0 - exp(-14.0 * delta)) if _face.dot(_v.normalized()) > -0.98 else _v.normalized()
	clip(&"struggle" if _down > 0.25 else (&"jump" if _up > 0.05 else Steps.of(self).pick(_v.length(), delta, Steps.RUNS)))
	you(g(_p), _face, _up)
	_under.global_position = g(_p)


static func _out_of(p: Vector2, q: Vector2, r: float) -> Vector2:
	var d := p - q
	return p if d.length() >= r else q + (d.normalized() if d.length() > 0.01 else Vector2.RIGHT) * r


## Those who hear it want to know what it was.
func honk() -> void:
	_honk = 2.6
	_snd("honk", g(_p, 1.2), 2.0)
	_puff(g(_p, 1.6), Color(1.0, 0.85, 0.4, 0.8), 1.2)
	for i in _all.size():
		var c := _all[i]
		if c.p.distance_to(_p) < HONK and c.is_ in [HOP, ON]:
			_leave(c)
			c.come = 3.2
			c.vh = 4.0
			c.v = (_p - c.p).normalized() * 2.0


func _leave(c: Copy) -> void:
	if c.is_ == ON and c.stall >= 0:
		_stalls[c.stall].on -= 1
	if c.is_ == ON:
		c.is_ = HOP
	c.stall = -1


func _off_things(c: Copy) -> void:
	if c.p.distance_to(TOWER) < TOWER_R:
		c.p = _out_of(c.p, TOWER, TOWER_R)


## She is down again: what now?
func _think(i: int) -> void:
	var c := _all[i]
	if c.come > 0.0 or _t > TIRED:
		return
	if c.stall >= 0:
		var s := _stalls[c.stall]
		if s.down or int(s.on) >= ROOM:
			c.stall = -1
		elif c.p.distance_to(s.p) < 2.3:
			c.is_ = ON
			s.on += 1
			c.spot = Vector2(randf_range(-0.9, 0.9), randf_range(-0.45, 0.35))
			c.vh = 8.6
			_snd("boing", g(c.p, 1.0), -9.0, randf_range(1.1, 1.4))
			return
	if randf() < 0.3:
		var up := _stalls.filter(func(s: Dictionary) -> bool: return not s.down and int(s.on) < ROOM)
		if not up.is_empty():
			up.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a.p as Vector2).distance_to(c.p) < (b.p as Vector2).distance_to(c.p))
			c.stall = _stalls.find(up[0])
			return
	if _t > PILE_AT and _pile.size() < 6 and randf() < 0.22 and c.free <= 0.0 and c.p.distance_to(_pile_p) < 7.0 and _p.distance_to(_pile_p) > 4.0:
		c.is_ = PILE
		_pile.append(i)
		_snd("boing", g(c.p, 1.0), -7.0, 0.9 + 0.12 * _pile.size())
		return
	c.goal = _somewhere()


func _on_stall(c: Copy, delta: float) -> void:
	var s := _stalls[c.stall]
	var way := Basis(Vector3.UP, s.yaw) * Vector3(c.spot.x, 0, c.spot.y)
	c.p = c.p.lerp((s.p as Vector2) + Vector2(way.x, way.z), 1.0 - exp(-6.0 * delta))
	c.vh -= G * delta
	c.h += c.vh * delta
	c.yaw += delta * 1.5
	if c.h < ROOF and c.vh < 0.0:
		c.h = ROOF
		c.vh = randf_range(4.4, 6.0)
		s.load += 0.6
		s.dip = 1.0
		if randf() < 0.4:
			_snd("boing", g(c.p, ROOF), -13.0, randf_range(1.0, 1.35))


func _sway(s: Dictionary, delta: float) -> void:
	var n: Node3D = s.n
	if s.down:
		return
	s.load += int(s.on) * delta * 0.72
	var k := clampf(float(s.load) / STURDY, 0.0, 1.0)
	s.dip = maxf(0.0, float(s.get("dip", 0.0)) - delta * 4.0)
	n.rotation.z = sin(_t * (5.0 + 5.0 * k)) * 0.16 * k * k + 0.02 * k
	n.scale = Vector3(1.0 + 0.03 * float(s.dip), 1.0 - 0.05 * float(s.dip), 1.0 + 0.03 * float(s.dip))
	if k >= 1.0:
		_topple(s)


## Over it goes, and the noise of it sends everypony flying.
func _topple(s: Dictionary) -> void:
	s.down = true
	standing -= 1
	var n: Node3D = s.n
	var at := g(s.p, 1.0)
	n.scale = Vector3.ONE
	var tw := n.create_tween()
	tw.tween_property(n, "rotation:z", 1.45, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		_kick(0.16)
		if is_instance_valid(_smash):
			_smash.burst(&"fruit", at, 16, Vector3(-1.5, 3.0, 0.6), 4.0, 0.8)
			_smash.burst(&"plank", at, 7, Vector3(0, 3.0, 0), 3.4, 0.9)
			_smash.dust(at - Vector3(0, 0.6, 0), 1.2))
	_snd("crash", at, 2.0)
	for c in _all:
		if (c.is_ == ON or c.is_ == HOP) and c.p.distance_to(s.p) < 6.5:
			var out := (c.p - (s.p as Vector2)).normalized()
			_leave(c)
			_launch(c, out.rotated(randf_range(-0.6, 0.6)) * randf_range(3.0, 6.0), 6.0)


## You ran into it: they come off the roof like apples.
func _ram(s: Dictionary) -> void:
	if float(s.get("rung", -9.0)) > _t - 0.8:
		return
	s.rung = _t
	s.load = maxf(0.0, float(s.load) - 5.0)
	_kick(0.05)
	_snd("thump", g(s.p, 1.0), 0.0)
	for c in _all:
		if c.is_ == ON and _stalls[c.stall] == s:
			_leave(c)
			_hit(c, _v.normalized().rotated(randf_range(-0.35, 0.35)), 0.75)


## Did you run into her?
func _bump(i: int) -> void:
	var c := _all[i]
	if c.free > 0.0 or _v.length() < 2.6 or c.is_ == ON:
		return
	var d := c.p - _p
	if d.length() > REACH or absf(c.h - _up) > 1.9 or d.dot(_v) < -0.3 and d.length() > 0.7:
		return
	_hit(c, (_v.normalized() * 0.72 + d.normalized() * 0.28).normalized(), 1.0)
	_v *= 0.86


func _hit(c: Copy, way: Vector2, hard: float) -> void:
	bonks += 1
	_chain += 1
	_chain_t = 1.4
	best = maxi(best, _chain)
	_leave(c)
	_launch(c, _toward_tent(c.p, way) * (PUSH + _v.length() * 0.45) * hard, 5.6 * sqrt(hard))
	_snd("bonk", g(c.p, 1.0), 0.0, 0.92 + 0.07 * mini(_chain, 8))
	_voice(c.p)
	_kick(0.035)


## A shove that is near enough right is right: the way in draws it round, and more so late.
func _toward_tent(from: Vector2, way: Vector2) -> Vector2:
	var to := (MOUTH + Vector2(-1.0, 0) - from).normalized()
	var off := absf(way.angle_to(to))
	var late := clampf(_t / 45.0, 0.0, 1.0)
	var most := deg_to_rad(62.0 + 38.0 * late)
	if off > most:
		return way
	return way.slerp(to, (0.72 + 0.26 * late) * (1.0 - off / most * 0.45 * (1.0 - late))).normalized()


func _launch(c: Copy, v: Vector2, up: float) -> void:
	c.is_ = FLY
	c.v = v
	c.vh = up
	c.h = maxf(c.h, 0.05)
	c.hops = 0
	c.free = 0.35
	c.come = 0.0
	c.yaw = atan2(-v.x, -v.y)


func _flies(i: int, delta: float) -> void:
	var c := _all[i]
	c.vh -= G * delta
	c.h += c.vh * delta
	c.p += c.v * delta
	c.spin -= delta * 9.0
	var to := MOUTH - c.p
	if c.v.x < 0.0 and to.length() < 6.5 and c.p.x > MOUTH.x - 0.5:
		c.v = c.v.lerp(to.normalized() * maxf(6.0, c.v.length()), 1.0 - exp(-delta * 7.0))
	if c.p.x < MOUTH.x + 0.8 and absf(c.p.y - MOUTH.y) < 2.4:
		_goes_in(i)
		return
	# The water tower rings.
	var d := c.p - TOWER
	if d.length() < TOWER_R:
		c.p = _out_of(c.p, TOWER, TOWER_R)
		c.v = c.v.bounce(d.normalized()) * 0.9
		_snd("clang", g(TOWER, 2.0), -2.0, randf_range(0.95, 1.1))
	# Off the green they lose heart.
	if not FIELD.grow(0.5).has_point(c.p) and c.p.x > MOUTH.x + 0.5 or c.p.x < MOUTH.x + 0.5:
		c.v = c.v.lerp((FIELD.get_center() - c.p).normalized() * 3.0, 1.0 - exp(-delta * 6.0))
	# Whoever is in her way comes too.
	if c.v.length() > 4.5:
		for o in _all:
			if (o.is_ == HOP or o.is_ == PILE) and o.free <= 0.0 and o.h < 2.4 and o.p.distance_squared_to(c.p) < 1.7:
				if o.is_ == PILE:
					_burst_pile(c.v)
				else:
					_hit(o, (c.v.normalized() * 0.8 + (o.p - c.p).normalized() * 0.2).normalized(), 0.85)
				c.v *= 0.92
	if c.h <= 0.0 and c.vh < 0.0:
		c.h = 0.0
		c.hops += 1
		_snd("boing", g(c.p, 0.4), -10.0 - 3.0 * c.hops, randf_range(1.0, 1.2))
		if c.hops >= 3 or c.v.length() < 2.0:
			c.is_ = HOP
			c.vh = 0.0
			c.spin = 0.0
			c.wait = 0.55
			c.v = Vector2.ZERO
			c.goal = _somewhere()
			return
		c.vh = 4.4 - 1.2 * c.hops
		c.v *= 0.80


func _goes_in(i: int) -> void:
	var c := _all[i]
	if c.is_ == IN:
		return
	c.is_ = IN
	left -= 1
	_gulp = 1.0
	_snd("gulp", g(MOUTH, 1.5), 0.0, 0.85 + 0.6 * float(MANY - left) / MANY)
	_puff(g(MOUTH, 1.6), Color(1.0, 0.65, 0.85, 0.8), 1.5)
	if _sneezes < SNEEZE.size() and left <= SNEEZE[_sneezes][0] and _t < TIRED - 6.0:
		_full = 1.1


## Too many in there: it holds its breath, and some of them come out again.
func _sneeze(delta: float) -> void:
	if _full <= 0.0 or tent == null:
		return
	_full -= delta
	tent.scale *= 1.0 + 0.16 * (1.1 - _full)
	if _full > 0.0:
		return
	_gulp = 1.4
	_kick(0.12)
	_snd("cannon", g(MOUTH, 1.5), 3.0, 0.85)
	var n: int = SNEEZE[_sneezes][1]
	_sneezes += 1
	for c in _all:
		if c.is_ == IN and n > 0:
			n -= 1
			left += 1
			c.p = MOUTH + Vector2(1.4, 0)
			_launch(c, Vector2(randf_range(7.0, 11.0), randf_range(-3.4, 5.0)), 7.5)
			c.free = 0.8
			_voice(c.p)


# A tower of them, the show's own: it grows while nopony minds it, and hops along, and wants only one good knock.
func _piles(delta: float) -> void:
	if _pile.is_empty():
		if _t < TIRED and randf() < delta * 0.5:
			_pile_p = _somewhere()
		return
	_pile_h -= delta
	if _pile_h <= -0.5:
		_pile_h = 0.4
		_pile_v = (_somewhere() - _pile_p).normalized() * 1.6
	var up := maxf(0.0, sin(clampf(_pile_h / 0.4, 0.0, 1.0) * PI)) * 0.5
	if _pile_h > 0.0:
		_pile_p = _out_of(_pile_p + _pile_v * delta, TOWER, TOWER_R + 0.4)
	for k in _pile.size():
		var c := _all[_pile[k]]
		var sway := Vector2(sin(_t * 2.6 + k * 0.5), cos(_t * 2.1 + k * 0.5)) * 0.05 * k * k * 0.35
		c.p = c.p.lerp(_pile_p + sway, 1.0 - exp(-9.0 * delta))
		c.h = lerpf(c.h, k * 1.28 + up, 1.0 - exp(-8.0 * delta))
		c.yaw = lerp_angle(c.yaw, PI * 0.5 + k * 0.5 * sin(_t * 0.7), 1.0 - exp(-4.0 * delta))
	if _p.distance_to(_pile_p) < 1.5 and _v.length() > 2.6:
		_burst_pile(_v)
	elif _t > TIRED:
		_burst_pile(Vector2(-6, 0))


func _burst_pile(v: Vector2) -> void:
	if _pile.is_empty():
		return
	_snd("pins", g(_pile_p, 1.5), 2.0)
	_kick(0.08)
	var n := _pile.size()
	for k in n:
		var c := _all[_pile[k]]
		c.is_ = HOP
		_hit(c, v.normalized().rotated(randf_range(-0.22, 0.22)), 0.85 + 0.09 * k)
	_pile.clear()


## An apple cart with nopony in it, and later the party cannon.
func _carts(delta: float) -> void:
	if _t > CART_AT and _ride < 0.0:
		_ride = 0.0
		_cart.visible = true
		_snd("cart", g(Vector2(-58, -18), 1.0), 2.0)
		var n := 0
		for c in _all:
			if c.is_ == HOP and n < 3 and c.p.distance_to(_p) > 3.0:
				_leave(c)
				c.is_ = RIDE
				c.stall = -2 - n
				n += 1
	if _ride >= 0.0 and _ride < 1.0:
		_ride += delta / 3.4
		var a := Vector2(-57.5, -18.4)
		var b := Vector2(-79.4, -24.6)
		var at := a.lerp(b, _ride)
		var way := (b - a).normalized()
		_cart.global_position = g(at, 0.12 * absf(sin(_t * 17.0)))
		_cart.rotation = Vector3(0, atan2(-way.y, way.x), 0.05 * sin(_t * 21.0))
		for c in _all:
			if c.is_ == RIDE:
				var k := -2 - c.stall
				c.p = at + way * (0.55 - 0.55 * k)
				c.vh = 3.0 * cos(_t * 12.0 + k)
				c.h = 1.15 + 0.35 * absf(sin(_t * 6.0 + k))
				c.yaw = atan2(-way.x, -way.y)
			elif c.is_ == HOP and c.free <= 0.0 and c.p.distance_to(at) < 1.7:
				_hit(c, way.rotated(randf_range(-0.5, 0.5)), 0.8)
		if _p.distance_to(at) < 1.6 and _down <= 0.0 and _up < 0.7:
			_down = 0.7
			_v = way.orthogonal() * 7.0
			_vup = 4.0
			_up = 0.05
			_kick(0.12)
			_snd("thump", g(_p, 1.0), 3.0)
		if _ride >= 1.0:
			_snd("crash", g(b, 1.0), 2.0)
			_kick(0.14)
			_cart.rotation.z = 1.35
			_cart.global_position = g(b, 0.5)
			_smash.burst(&"fruit", g(b, 1.0), 22, Vector3(1.5, 4.0, 1.0), 4.5, 0.8)
			_smash.dust(g(b, 0.4), 1.3)
			for c in _all:
				if c.is_ == RIDE:
					c.stall = -1
					_launch(c, Vector2(randf_range(2.0, 6.0), randf_range(1.0, 6.0)), 7.0)
	# Hers, and they have found it. Somepony is always in it.
	if _t > _shot and _t < TIRED + 6.0:
		_shot = _t + 5.5
		var who: Copy = null
		for c in _all:
			if c.is_ == HOP and c.free <= 0.0 and (who == null or c.p.distance_to(CANNON) < who.p.distance_to(CANNON)):
				who = c
		_snd("cannon", g(CANNON, 1.2), 3.0)
		_kick(0.07)
		_cannon.create_tween().tween_property(_cannon, "scale", Vector3.ONE, 0.5).from(Vector3(1.25, 0.8, 1.25)).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		_smash.burst(&"paper", g(CANNON, 1.5), 14, Vector3(0, 7.0, -7.0), 2.5, 1.0)
		if who != null:
			_leave(who)
			who.p = CANNON + Vector2(0, -0.8)
			_launch(who, Vector2(randf_range(-6.0, 3.0), -7.0), 9.5)
			who.h = 1.4


func _look_down(delta: float) -> void:
	var at := g(_p)
	# (Between the houses: further to the south there is a roof in the way.)
	var ahead := Vector2(clampf(_p.x, FIELD.position.x + 4.0, FIELD.end.x), clampf(lerpf(_p.y, MOUTH.y, 0.35), -25.0, -20.8))
	var want := Vector3(minf(ahead.x + 12.4, -50.5), at.y + 10.2, ahead.y)
	if _cam == Vector3.ZERO:
		_cam = want
	_cam = _cam.lerp(want, 1.0 - exp(-3.2 * delta))
	rig.global_position = _cam
	aim.global_position = Vector3(_cam.x - 17.4, at.y + 0.4, _cam.z)


# --- WATCH ------------------------------------------------------------------------------------------------------

## The inside of it, a thing a call, till it says true.
func ready_room() -> bool:
	_new_set()
	if not Crowd.ready_up(self):
		return false
	if crowd == null:
		crowd = Crowd.new()
		_set.add_child(crowd)
	if room == null:
		room = Node3D.new()
		_set.add_child(room)
		room.global_position = ROOM_AT
		var n := GameProps.make(&"pk_room")
		room.add_child(n)
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return false
	if paint == null:
		var w := GameProps.make(&"pk_wall")
		room.add_child(w)
		w.position = Vector3(0, 0.44, -5.0)
		paint = sheet(w)
		for i in 4:
			var tin := GameProps.make(&"pk_tin")
			tin.name = "Tin%d" % i
			room.add_child(tin)
			tin.position = Vector3(2.2 + 0.5 * i, 0.44, -4.25 + 0.16 * (i % 2))
			tin.rotation.y = 0.3 - 0.35 * i
		var brush := GameProps.make(&"pk_brush")
		brush.name = "Brush"
		room.add_child(brush)
		brush.position = Vector3(1.6, 0.44, -4.0)
		return false
	if not room.has_meta(&"seats"):
		room.set_meta(&"seats", true)
		_seats()
		return false
	if _beam == null:
		_beam = SpotLight3D.new()
		_beam.light_color = Color(1.0, 0.95, 0.8)
		_beam.light_energy = 1.7
		_beam.spot_range = 22.0
		_beam.spot_angle = 5.4
		_beam.spot_attenuation = 0.3
		_beam.position = Vector3(0, 4.6, -5.4)
		room.add_child(_beam)
		_mark = Sprite3D.new()
		_mark.texture = GroundCue.picture(&"ring")
		_mark.render_priority = 20
		_mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_mark.shaded = false
		_mark.transparent = true
		_mark.no_depth_test = true
		_mark.modulate = Color(0.34, 0.12, 0.62)
		_mark.pixel_size = 2.3 / float(GroundCue.SIZE)
		room.add_child(_mark)
		_mark.visible = false
		_beam.visible = false
		return false
	return true


## The paint on such a wall.
static func sheet(w: Node3D) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/drying_paint.gdshader")
	m.set_shader_parameter(&"herd", load("res://assets/textures/herd.png"))
	var q := QuadMesh.new()
	q.size = Vector2(5.1, 2.8)
	var n := MeshInstance3D.new()
	n.name = "Paint"
	n.mesh = q
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.add_child(n)
	n.position = Vector3(0, 1.72, 0.07)
	return m


func seat_at(row: int, col: int) -> Vector3:
	return Vector3((col - (ROWS[row] - 1) * 0.5) * SEAT, 0.62 * row, 0.7 + 2.0 * row)


func _seats() -> void:
	var xfs := []
	var i := 0
	if _all.size() < MANY:
		_deal()
	for r in ROWS.size():
		for c in ROWS[r]:
			var s := _all[i]
			s.row = r
			s.col = c
			s.seat = seat_at(r, c)
			xfs.append(Transform3D(Basis(), s.seat))
			i += 1
	var src := GameProps.make(&"pk_bench")
	var mi := src.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mi.mesh.duplicate()
	mm.mesh.surface_set_material(0, mi.get_active_material(0))
	var steps := []
	for x: Transform3D in xfs:
		# Behind the first row they sit on steps, as wide as the row.
		if x.origin.y > 0.0:
			for k in ceili(x.origin.y / 0.34):
				steps.append(Transform3D(Basis.from_scale(Vector3(1.16, 1.0, 3.2)), Vector3(x.origin.x, x.origin.y - 0.34 * (k + 1), x.origin.z)))
	mm.instance_count = steps.size()
	for k in steps.size():
		mm.set_instance_transform(k, steps[k])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	room.add_child(n)
	src.free()


## Which of them stays to the end: in the middle, where the lens is.
func last_one() -> Copy:
	for c in _all:
		if c.row == 0 and c.col == 3:
			return c
	return null


## In their seats, all looking at it. `n` poses for a shot: "sit", or whatever it is.
func sit_down(pose := &"sit") -> void:
	crowd.global_position = ROOM_AT
	for c in _all:
		c.is_ = IN
		c.pose = pose
		c.bad = -1.0
		c.air = -1.0
		c.sad = 0.0
	draw_room()


func draw_room() -> void:
	crowd.begin()
	for c in _all:
		if c.air >= 0.0:
			var k := smoothstep(0.0, 1.0, minf(c.air / 0.5, 1.0))
			var up := smoothstep(0.35, 2.2, c.air)
			var at := c.seat.lerp(c.roof, up) + Vector3(0.10 * sin(_t * 0.9 + c.phase), 0.07 * sin(_t * 1.3 + c.phase), 0) * up
			var size := lerpf(1.0, 0.62, up) * (0.75 + 0.25 * k + 0.25 * sin(k * PI))
			crowd.put(&"round" if c.phase > 2.0 else &"round_shut", Crowd.stand(at, PI * up * 0.0 + 0.5 * sin(_t * 0.5 + c.phase) * up, 0.0, 0.0, 0.0, size), false)
			continue
		var pose := c.pose
		var squash := 0.0
		if pose == &"sit_giggle":
			squash = 0.05 * sin(_t * 26.0)
		elif pose in [&"sit_left", &"sit_right", &"sit_up"]:
			squash = 0.03 * sin(_t * 9.0 + c.phase)
		elif pose == &"up":
			pass
		else:
			squash = 0.008 * sin(_t * 2.0 + c.phase)
		var at := c.seat
		var roll := 0.0
		if c.sad > 0.0:
			at.x += 0.03 * sin(_t * 40.0)
		if c.bad > 3.4:
			roll = 0.05 * sin(_t * 30.0)
		if pose == &"up":
			at.y += absf(sin(_t * 6.0)) * 0.55
		crowd.put(pose, Crowd.stand(at, 0.0, squash, 0.0, roll), false)
	crowd.done()


func start_watch() -> void:
	over = false
	mode = WATCH
	_t = 0.0
	picked = 0
	burst = 0
	wrong = 0
	_at = 10
	_turn = 0.0
	_next = 2.4
	_all_look = 0.0
	_fidget = 0.0
	_told = -1
	sit_down()
	_beam.visible = true
	music = _hall("clock", -10.0, true)
	set_process(true)
	_watch(0.0)


func _left_in() -> int:
	return _all.filter(func(c: Copy) -> bool: return c.air < 0.0).size()


func _watch(delta: float) -> void:
	_aim_light(delta)
	_next -= delta
	_fidget = maxf(0.0, _fidget - delta)
	var bad := 0
	for c in _all:
		bad += int(c.bad >= 0.0)
	var n := _left_in()
	var gone := MANY - n
	# One at first, then two, then three at a time.
	var most := 1 + int(gone >= 3) + int(gone >= 9) + int(gone >= 16)
	if _next <= 0.0 and bad < most and n > 1:
		_next = lerpf(2.1, 0.8, clampf(gone / 14.0, 0.0, 1.0))
		_one_breaks(&"")
	# Something goes by. Everypony looks. Nearly everypony stops.
	if _all_look > 0.0:
		_all_look -= delta
		if _all_look <= 0.0:
			for c in _all:
				if c.bad < 0.0 and c.air < 0.0:
					c.pose = &"sit"
	elif gone in [4, 11, 18] and _told != gone:
		_told = gone
		_goes_by()
	for c in _all:
		c.sad = maxf(0.0, c.sad - delta)
		if c.sad > 0.0:
			c.pose = &"sit_tense"
		elif c.pose == &"sit_tense" and c.bad < 0.0:
			c.pose = &"sit"
		if c.air >= 0.0:
			c.air += delta
		elif c.bad >= 0.0:
			c.bad += delta
			if c.bad > HOLD:
				# She could not hold it, and it is loud: whoever is next to her is lost as well.
				burst += 1
				_pop(c, true)
				_one_breaks(&"", c)
	if n == 2:
		last_one().pose = &"sit_tense" if last_one().bad < 0.0 else last_one().pose
	draw_room()
	if paint != null:
		paint.set_shader_parameter(&"wet", lerpf(1.0, 0.34, clampf(gone / 23.0, 0.0, 1.0)))
	_told_room()
	if n <= 1:
		_hold_t += delta
		_beam.visible = _hold_t < 0.6
		_mark.visible = false
		if _hold_t > 1.6:
			took = _t
			over = true
			_hold_t = 0.0
			set_process(false)


var _hint := false
func _told_room() -> void:
	if not _hint and _t > 6.0:
		_hint = true
		_line("")


## Somepony who is still good stops being it.
func _one_breaks(kind: StringName, near: Copy = null) -> void:
	var who: Array[Copy] = []
	for c in _all:
		if c.air < 0.0 and c.bad < 0.0 and c != last_one():
			if near == null or c.seat.distance_to(near.seat) < 2.6:
				who.append(c)
	if who.is_empty():
		return
	var c: Copy = who.pick_random()
	c.bad = 0.0
	c.sad = 0.0
	c.pose = kind if kind != &"" else [&"sit_left", &"sit_right", &"sit_giggle", &"sit_up", &"up"].pick_random()
	_snd({&"sit_giggle": "giggle", &"up": "boing"}.get(c.pose, "ooh"), ROOM_AT + c.seat + Vector3(0, 1.5, 0), -5.0, randf_range(0.95, 1.15))


func _goes_by() -> void:
	_look_way = &"sit_left" if randf() < 0.5 else &"sit_right"
	if _fly == null:
		_fly = GameProps.make(&"note")
		GameProps.tint(_fly, Color(0.45, 0.8, 1.0), 0.3)
		room.add_child(_fly)
	var from := -8.0 if _look_way == &"sit_left" else 8.0
	_fly.visible = true
	_fly.scale = Vector3.ONE * 2.0
	_fly.position = Vector3(from, 3.0, -0.6)
	var tw := _fly.create_tween()
	tw.tween_method(func(k: float) -> void:
		_fly.position = Vector3(lerpf(from, -from, k), 3.0 + 0.5 * sin(k * 19.0), -0.6)
		_fly.rotation.z = 0.5 * sin(k * 24.0), 0.0, 1.0, 1.7)
	tw.tween_callback(_fly.hide)
	_snd("whistle", ROOM_AT + Vector3(0, 3, 0), -2.0)
	_all_look = 1.25
	for c in _all:
		if c.air < 0.0 and c.bad < 0.0 and c != last_one():
			c.pose = _look_way
	for i in 2:
		_one_breaks(_look_way)


func _aim_light(delta: float) -> void:
	var way := Vector2(_axis(&"move_left", &"move_right"), _axis(&"move_back", &"move_forward"))
	_turn = maxf(0.0, _turn - delta)
	if way.length() < 0.4:
		_turn = 0.0
	elif _turn <= 0.0:
		var to := _next_seat(way)
		if to >= 0:
			_at = to
			_snd("tick", ROOM_AT + _all[_at].seat + Vector3(0, 2, 0), -12.0)
		_turn = 0.17
	var c := _all[_at]
	if _all[_at].air > 0.4:
		# (Her seat is empty: to whoever sits nearest.)
		var near := -1
		for i in _all.size():
			if _all[i].air < 0.0 and (near < 0 or _all[i].seat.distance_to(c.seat) < _all[near].seat.distance_to(c.seat)):
				near = i
		if near >= 0:
			_at = near
			c = _all[_at]
	var head := c.seat + Vector3(0, 1.55, -0.2)
	_beam.look_at(_beam.global_position.lerp(ROOM_AT + head, 1.0), Vector3.UP)
	_mark.position = head + Vector3(0, 0.12, 0)
	_mark.scale = Vector3.ONE * (1.0 + 0.05 * sin(_t * 6.0))
	_mark.visible = true
	if (_hit_key(&"interact") or _hit_key(&"jump") or _hit_key(&"beam")) and _dim <= 0.0:
		point()
	_dim = maxf(0.0, _dim - delta)


## The camera looks at them from the wall: the picture's right is the room's -x.
func _next_seat(way: Vector2) -> int:
	var from := _all[_at].seat
	var best_i := -1
	var best_d := INF
	for i in _all.size():
		var c := _all[i]
		if i == _at or c.air >= 0.0:
			continue
		var d := Vector2(-(c.seat.x - from.x), (c.row - _all[_at].row) * 1.6)
		var along := d.dot(way.normalized())
		if along < 0.35:
			continue
		var off := absf(d.cross(way.normalized()))
		if off > along * 1.15:
			continue
		var score := along + off * 1.6
		if score < best_d:
			best_d = score
			best_i = i
	return best_i


func point() -> void:
	var c := _all[_at]
	if c.air >= 0.0:
		return
	if c.bad >= 0.0:
		picked += 1
		_pop(c, false)
		return
	# She WAS looking. Now nopony is quite sure.
	wrong += 1
	c.sad = 1.1
	_dim = 0.5
	_kick(0.02)
	_snd("eep", ROOM_AT + c.seat + Vector3(0, 1.5, 0), 0.0)
	_one_breaks(&"sit_giggle", c)


## All air, and up.
func _pop(c: Copy, loud: bool) -> void:
	c.air = 0.0
	c.bad = -1.0
	var n := MANY - _left_in()
	c.roof = Vector3(-5.2 + 1.5 * ((n * 3) % 8), 3.35 + 0.22 * (n % 3), 1.4 + 1.05 * (n % 4))
	_snd("inflate", ROOM_AT + c.seat + Vector3(0, 1.5, 0), 0.0, randf_range(0.92, 1.12))
	if loud:
		_snd("bonk", ROOM_AT + c.seat + Vector3(0, 1.5, 0), 2.0)
		_kick(0.05)


# --- sound, puffs -------------------------------------------------------------------------------------------------

func stream(id: String) -> AudioStream:
	if not _streams.has(id):
		_streams[id] = _kept.get(_path(id))
	return _streams.get(id)


func _snd(id: String, at: Vector3, db := 0.0, pitch := 1.0) -> void:
	var s := stream(id)
	# (Two dozen of them at once is a lot of springs: never more than a dozen heard.)
	if s == null or _voices > 12:
		return
	_voices += 1
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.volume_db = db
	p.pitch_scale = pitch
	p.unit_size = 14.0
	p.max_distance = 160.0
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)
	p.tree_exited.connect(func() -> void: _voices -= 1)
	p.play()


func snd(id: String, at: Vector3, db := 0.0, pitch := 1.0) -> void:
	_snd(id, at, db, pitch)


func _voice(at: Vector2) -> void:
	if randf() < 0.55:
		_snd("whee", g(at, 1.0), -4.0, randf_range(0.9, 1.25))


func _hall(id: String, db := 0.0, loops := false) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream(id)
	p.volume_db = db
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	add_child(p)
	p.finished.connect(p.play if loops else p.queue_free)
	p.play()
	return p


func hall(id: String, db := 0.0) -> AudioStreamPlayer:
	return _hall(id, db)


func _puff(at: Vector3, c: Color, size: float) -> void:
	for i in 5:
		var s := Sprite3D.new()
		s.texture = GroundCue.picture(&"puff")
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.shaded = false
		s.transparent = true
		s.modulate = c
		s.pixel_size = size / float(GroundCue.SIZE)
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(s)
		s.global_position = at
		var a := TAU * i / 5.0
		var tw := s.create_tween()
		tw.tween_property(s, "global_position", at + Vector3(0.3, cos(a), sin(a)) * 1.8 * size, 0.6).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(s, "modulate:a", 0.0, 0.35).set_delay(0.25)
		tw.tween_callback(s.queue_free)


# --- the shots ----------------------------------------------------------------------------------------------------

func shot_round() -> Dictionary:
	return {"follow": rig, "from": Vector3.ZERO, "to": Vector3.ZERO, "look_node": aim, "look_height": 0.0, "time": 600.0, "fov": 52.0, "dof_amount": 0.0,
		"until": func() -> bool: return over, "caption": "Knock them in!    %s  honk" % key(&"interact"), "call": start_round}


func shot_watch() -> Dictionary:
	return {"from": ROOM_AT + Vector3(0, 2.75, -4.3), "to": ROOM_AT + Vector3(0, 2.75, -4.3), "look": ROOM_AT + Vector3(0, 1.95, 2.6), "time": 600.0, "fov": 58.0, "dof_amount": 0.0,
		"until": func() -> bool: return over, "caption": "Who is NOT looking at the wall?    %s" % key(&"interact"), "call": start_watch}
