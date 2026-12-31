extends "res://char_games/char_game.gd"
## RARITY: A DOG AND PONY SHOW. Her horn finds the gems, you dig them up, and the cart is to be full.
## 1. DIG: crystals stand out of the ground where her horn lights them. The small ones come out with one E; the big ones shine
##    gold, are worth three, and take three (and somebody hears you). What you have hangs over your head till you bring it to
##    the cart; every one you dig leaves a HOLE.
## 2. THE HOLES LOOK BACK: yellow eyes, first in one of them. Come by with gems and a paw goes up, waits, and comes down where
##    its ring fills: one gem gone (soft fail). Step out from under it and it is stuck there: E, and you stamp on it, and it
##    lets go of one of its own. So: round them, or bait them?
## 3. Half full, and one of two things (turn_kind): a paw feels about for the big one, has it, and is off with it under the
##    grass; or there is one shining in a BUSH, and it is somebody's: a gray arm feels about for it and
##    claps a hand on it, two eyes open over that, and down he goes, and off under the grass, his arm up out of it with
##    the stone held high.
## 4. Full. Quiet. Three pairs of eyes under the cart, and it is gone, gems and all. She is not whining. She is COMPLAINING.
##    Do they want to hear whining? Up comes the cart, and out of every hole a paw with an armful: take it, take all of it!
## By chance: which turn, where all of it stands, which are big, which holes they pick.
## No jump: running, and E.
##
## THE SHOW ("A Dog and Pony Show", mlp.fandom.com/wiki/A_Dog_and_Pony_Show/Gallery, looked at 2026-12-25): bare gray-green
## hills; her horn blue-white with her head tipped, a faint oval of light on the ground with the gems in it; Spike in a yellow
## hard hat spinning into the ground like a drill, his cheeks full of what he found; a red barrow, later a planked cart, heaped
## with long six-sided crystals, red, blue, green, violet and orange; the amber stone she finds in a dark blue bush, and it
## hangs on a dog's collar; two yellow eyes in a black hole; gray arms with studded cuffs; her lying before the cart in tears
## while they hold their ears; the cart, higher than ever, and her pulling it home. We have no dog, so none is seen: eyes, arms.
## (Until 2026-12-26 the bush itself got up on two feet and ran: "Is the bush creature from the show in rarity game??" It is
## not. In the show the bush is a bush, and a dog is in it.)
## (Before 2026-12-25: five lights on the grass and a magpie. The digging, her lights and the thief who doubles back stay.)

const LookHere := preload("res://world/look_here.gd")
const SmashScript := preload("res://world/smash.gd")
const SpikeScript := preload("res://world/spike_actor.gd")
const CUTS: Array[StringName] = [&"gem_round", &"gem_long", &"gem_heart"]
const COLORS := [Color(0.25, 0.6, 1.0), Color(0.7, 0.36, 1.0), Color(1.0, 0.28, 0.5), Color(0.3, 0.9, 0.65), Color(1.0, 0.5, 0.15)]
const HERS := Color(0.55, 0.85, 1.0)
const GOLD := Color(1.0, 0.82, 0.3)
const SOIL := Color(0.45, 0.29, 0.18)
const PICK := 1.75
const TIP := 2.6
## How far from its hole a paw comes down, and how near you have to be for it to try.
const ARM := 1.45
const TRIES := 2.5
const HIT := 1.1
const HOLES_MOST := 8
const BUSH := Color(0.11, 0.27, 0.43)
const AMBER := Color(1.0, 0.62, 0.1)
## Spike's hard hat on his head bone: brim just over his eyes, tipped back a little, his skull in the middle of it. It goes
## where his head goes. (It sat .5 over the bone, up on the tips of his crest, and stayed level when he nodded.)
const HAT_ON := Transform3D(Vector3(0, 0, -1), Vector3(0.953, 0.3, 0), Vector3(0.3, -0.953, 0), Vector3(0.357, -0.006, 0))

static var _last_turn := -1

var turn_kind: StringName = &"mound"
## dig, bush (it waits for you), run, heist, whine, home
var st: StringName = &"dig"
var st_t := 0.0
var need := 9
## In the cart; and what the dogs have given back.
var got := 0
var given := 0
var give_need := 8
var c := Vector3.ZERO
var out := Vector3.FORWARD
var side := Vector3.RIGHT
var stand := Vector3.ZERO
var cart: Node3D
var cart_at := Vector3.ZERO
var heap: Node3D
var spike: Node3D
var hat: Node3D
var smash: SmashScript
## Lit in the ground: {"at", "node", "cue", "star", "big", "left", "t"}
var spots: Array[Dictionary] = []
## Over your head: {"n", "from", "t"}
var mine: Array[Dictionary] = []
## {"at", "n", "who"}: who is in it
var holes: Array[Dictionary] = []
## {"st": off | eyes | wind | down | stuck | hurt, "t", "hole", "eyes", "paw", "cue", "to"}
var dogs: Array[Dictionary] = []
var dogs_out := 0
## What runs off with it: {"n", "a", "way", "r", "turns", "t", "amber", "free"}
var runner := {}
var bush: Node3D
var bush_eyes: Node3D
var bush_paw: Node3D
var bush_gem: Node3D
var bush_cue: Node3D
## Held up to be taken: {"hole", "arm", "load", "eyes", "cue", "t", "secs"}
var offers: Array[Dictionary] = []
var flags: Array[Node3D] = []
var _todo: Array[Callable] = []
var _built := false
var _turned := false
var _step := 0
var _at_t := 0.0
var _demo := 0
var _dug := 0
var _dig_wait := 0.0
var _tip_t := 0.0
var _glint_t := 0.0
var _whine_t := 0.0
var _offer_t := 0.0
var _color := 0
var _shot: Array = []
var _shot_until := 0.0
var _spike_does: StringName = &"idle"
var _spike_from := Vector3.ZERO
var _home_spike: Node3D
var _head_i := -1
var _sk: Skeleton3D
var _seed := RandomNumberGenerator.new()


func _init() -> void:
	# (Ask her mid-game and her horn shows you what is still in the ground.)
	replayable = false


func begin() -> void:
	timeout = 75.0
	show_seconds = 7.6
	need = by_tier(9, 11, 13)
	give_need = by_tier(6, 7, 8)
	_seed.seed = randi()
	var turn := _seed.randi() % 2 if _last_turn < 0 else 1 - _last_turn
	_last_turn = turn
	turn_kind = &"mound" if turn == 0 else &"bush"


func arena_size() -> float:
	return 6.5


func stands_back() -> float:
	return 6.5


func off_is_a_miss() -> bool:
	return false


func _process_game(delta: float, dist: float) -> void:
	if not _built:
		_built = true
		_lay_out()
	elif not _todo.is_empty():
		(_todo.pop_front() as Callable).call()
	super(delta, show_dist(dist) if _todo.is_empty() else INF)
	_spike_on()
	_over_your_head(delta)
	_twinkle(delta)


func outro_step(delta: float) -> void:
	super(delta)
	_spike_on()
	for f in flags:
		if not is_instance_valid(f):
			continue
		f.rotation.z = 0.28 * sin(t * 7.0 + f.get_index())


func _lay_out() -> void:
	if pony != null:
		pony.set(&"scene_hold", true)
	c = arena(arena_size())
	var away := c - player.global_position
	away.y = 0.0
	away = away.normalized() if away.length() > 0.5 else Vector3.FORWARD
	out = -away
	side = out.cross(Vector3.UP)
	var w := 1.0 if _seed.randf() < 0.5 else -1.0
	cart_at = open_spot(c + away * 5.0 + side * w * 1.4, 1.3, 3.0)
	stand = open_spot(cart_at + out * 0.6 - side * w * 3.0, 0.6, 2.0)
	pony_to(stand, 5.0)
	_todo = [_put_cart, _put_spike, _put_smash, func() -> void: smash.kind(&"soil", &"imp_bit_chunk", SOIL, 64),
		func() -> void: smash.kind(&"gem", &"gem_long", COLORS[0], 14), func() -> void: smash.kind(&"gem2", &"gem_long", COLORS[2], 14)]
	if turn_kind == &"bush":
		_todo.append(_put_bush)
	for i in int(by_tier(1, 2, 3)):
		_todo.append(_put_dog)
	for i in 3:
		_todo.append(_new_spot.bind(i == 1))


func _put_cart() -> void:
	cart = model(&"dg_cart", cart_at, 1.15, side)
	heap = part(&"dg_heap", cart, Vector3(0, 0.5, 0), 0.7)
	heap.visible = false
	solid(cart, 0.7)


## He came along to dig. (The one at the mailbox is him: he cannot be in both places.)
func _put_spike() -> void:
	var ranch := get_node_or_null(^"/root/Ranch")
	var home: Variant = ranch.get(&"spike") if ranch != null else null
	if home is Node3D and (home as Node3D).visible and not bool((home as Node3D).get(&"staged")):
		_home_spike = home
		_home_spike.visible = false
	spike = SpikeScript.new()
	spike.set(&"staged", true)
	add_child(spike)
	spike.global_position = on_ground(stand + out * 1.6 + side * 0.4)
	hat = model(&"dg_hat", spike.global_position + Vector3(0, 1.3, 0))
	# His crest is taller than any hat: it is folded away under it, as the show does.
	for mi: MeshInstance3D in spike.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			if m != null and m.resource_name.get_slice(".", 0) == "hair":
				mi.set_surface_override_material(i, _nothing())


## Drawn by nobody, shadow and all.
static func _nothing() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "shader_type spatial;\nrender_mode unshaded;\nvoid fragment() { discard; }\n"
	return m


func _put_smash() -> void:
	smash = SmashScript.new()
	add_child(smash)
	smash.setup(ground)


func _put_bush() -> void:
	var w := -signf((cart_at - c).dot(side))
	bush = model(&"dg_bush", open_spot(c + side * w * 5.6 - out * 2.0, 0.9, 3.0), 1.25, c - (c + side * w * 5.6 - out * 2.0))
	tint(bush, BUSH)
	solid(bush, 0.6)
	bush_gem = part(&"gem_round", bush, Vector3(-0.06, 0.3, 0.6), 0.42)
	tint(bush_gem, AMBER, 0.7)
	bush_paw = part(&"dg_paw", bush, Vector3(-0.12, 0.4, -1.0), 0.7)
	bush_paw.visible = false
	bush_eyes = part(&"dg_eyes", bush, Vector3(-0.14, 0.57, 0.64), 0.7)
	bush_eyes.visible = false


func _put_dog() -> void:
	var eyes := model(&"dg_eyes", c, 1.3)
	var paw := model(&"dg_paw", c, 1.12)
	eyes.visible = false
	paw.visible = false
	dogs.append({"st": &"off", "t": 0.0, "hole": -1, "eyes": eyes, "paw": paw, "cue": null, "to": Vector3.ZERO, "wait": 1.0})


func _exit_tree() -> void:
	if is_instance_valid(_home_spike):
		_home_spike.visible = true
	super()


# --- Spike ---------------------------------------------------------------------------

func _spike_do(clip: StringName) -> void:
	_spike_does = clip
	if spike != null:
		spike.call(&"_play", clip)


func _spike_on() -> void:
	if spike == null or not is_instance_valid(spike):
		return
	var an := spike.call(&"animation_player") as AnimationPlayer
	if an != null and an.current_animation != _spike_does and an.has_animation(_spike_does):
		spike.call(&"_play", _spike_does)
	if hat == null:
		return
	if _sk == null:
		_sk = spike.find_child("Skeleton3D", true, false) as Skeleton3D
		_head_i = _sk.find_bone("Head") if _sk != null else -1
	hat.visible = spike.visible
	if _head_i < 0:
		hat.global_position = spike.global_position + Vector3(0, 1.25, 0)
		return
	var b := _sk.global_transform * _sk.get_bone_global_pose(_head_i)
	hat.global_transform = Transform3D(b.basis.orthonormalized(), b.origin) * HAT_ON


func _spike_face(at: Vector3) -> void:
	var d := at - spike.global_position
	if Vector2(d.x, d.z).length() > 0.05:
		spike.rotation.y = atan2(d.x, d.z)


# --- gems in the ground, and out of it ------------------------------------------------------

func _next_color() -> Color:
	_color += 1
	return COLORS[_color % COLORS.size()]


## Her horn finds another.
func _new_spot(big: bool, at := Vector3.INF) -> void:
	if at == Vector3.INF:
		var from: Array[Vector3] = [cart_at, stand]
		for h in holes:
			from.append(h.at)
		for s in spots:
			from.append(s.at)
		if bush != null and bush.visible:
			from.append(bush.global_position)
		var best := -INF
		# (Where nothing is yet, and never under your nose.)
		for i in 10:
			var a := _seed.randf() * TAU
			var p := c + Vector3(sin(a), 0, cos(a)) * _seed.randf_range(2.2, 5.6)
			var room := minf(3.4, flat(p, player.global_position) * 0.8)
			for f in from:
				room = minf(room, flat(p, f))
			if room > best:
				best = room
				at = p
		at = open_spot(at, 0.7, 2.0)
	var n := model(&"dg_armful", at + Vector3(0, -0.75, 0), 1.35 if big else 0.78)
	n.rotation.y = _seed.randf() * TAU
	n.visible = false
	var cue := ground_cue(at, Color(1.0, 0.85, 0.3), 1.35 if big else 0.95, 2.0)
	cue.visible = false
	spots.append({"at": at, "node": n, "cue": cue, "big": big, "left": 3 if big else 1, "t": -1.0, "of": 3 if big else 1})


## Lights one: the ground glows, the tips come through.
func _light(s: Dictionary) -> void:
	if float(s.t) >= 0.0:
		return
	s.t = 0.0
	(s.node as Node3D).visible = true
	(s.cue as Node3D).visible = true
	var at: Vector3 = s.at
	var up: float = -0.05 if s.big else -0.02
	var tw := (s.node as Node3D).create_tween()
	tw.tween_property(s.node, "global_position:y", at.y + up, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	burst(at + Vector3(0, 0.4, 0), GOLD if s.big else HERS, 6, 0.0)
	smash.burst(&"soil", at + Vector3(0, 0.1, 0), 4, Vector3(0, 1.5, 0), 1.2, 0.35, 0.2)
	sound(StringName("dig_gem_%d" % clampi(2 + spots.find(s) * 2, 1, 9)), at)


func _drop_spot(s: Dictionary) -> void:
	spots.erase(s)
	(s.node as Node).queue_free()
	(s.cue as Node).queue_free()


func _twinkle(delta: float) -> void:
	_glint_t -= delta
	if _glint_t > 0.0:
		return
	_glint_t = 0.22
	var lit := spots.filter(func(s: Dictionary) -> bool: return float(s.t) >= 0.0)
	if not lit.is_empty():
		var s: Dictionary = lit[randi() % lit.size()]
		var st2 := glow_sprite(&"star", (s.at as Vector3) + Vector3(randf_range(-0.4, 0.4), randf_range(0.4, 0.9), randf_range(-0.4, 0.4)), 0.42 if s.big else 0.3,
			Color(1.0, 0.95, 0.7) if s.big else Color(0.85, 0.97, 1.0))
		var tw := st2.create_tween()
		tw.tween_property(st2, "global_position:y", st2.global_position.y + (1.1 if s.big else 0.7), 0.7)
		tw.parallel().tween_property(st2, "scale", Vector3.ONE * 0.05, 0.7).set_ease(Tween.EASE_IN)
		tw.tween_callback(st2.queue_free)


## A hole where it was dug (the oldest nobody is in goes, past HOLES_MOST).
func _hole(at: Vector3, size := 1.0) -> int:
	if holes.size() >= HOLES_MOST:
		for i in holes.size():
			if holes[i].who == null:
				var h := holes[i]
				h.at = at
				(h.n as Node3D).global_position = at
				_open(h.n, size)
				return i
	var n := model(&"dg_hole", at, 0.1)
	n.rotation.y = randf() * TAU
	_open(n, size)
	holes.append({"at": at, "n": n, "who": null})
	return holes.size() - 1


func _open(n: Node3D, size: float) -> void:
	n.scale = Vector3.ONE * 0.1
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector3.ONE * size, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _dirt(at: Vector3, much := 1.0) -> void:
	smash.burst(&"soil", at + Vector3(0, 0.15, 0), int(9 * much), Vector3(0, 3.4 * sqrt(much), 0), 2.0, 0.55, 0.3)
	puff(at + Vector3(0, 0.25, 0), 1.2 * much, Color(0.62, 0.47, 0.32, 0.85), 0.6, 0.6)


## `k` of them out of `from`, and over your head.
func _yours(from: Vector3, k: int, amber := false) -> void:
	for i in k:
		var n := model(CUTS[_color % 3], from + Vector3(0, 0.4, 0), 0.62)
		tint(n, COLORS[4] if amber else _next_color(), 0.45)
		mine.append({"n": n, "from": from + Vector3(0, 0.4, 0), "t": -0.13 * i})
	sound(StringName("dig_gem_%d" % clampi(mine.size() + 2, 1, 9)), from)


## A string of them, along over your head and a little behind: life size and circling, they hid you.
func _over_your_head(delta: float) -> void:
	var k := mine.size()
	if k == 0:
		return
	var f := way_of(player)
	var s := f.cross(Vector3.UP).normalized()
	var you := player.global_position
	for i in k:
		var g := mine[i]
		g.t = float(g.t) + delta
		var n: Node3D = g.n
		var row := i / 5
		var in_row := mini(5, k - row * 5)
		var want := you + s * ((i % 5) - (in_row - 1) * 0.5) * 0.52 + Vector3(0, 2.3 + 0.45 * row + 0.07 * sin(t * 3.0 + i), 0)
		var u := clampf(float(g.t) / 0.5, 0.0, 1.0)
		if u < 1.0:
			n.global_position = (g.from as Vector3).lerp(want, u) + Vector3(0, 6.0 * u * (1.0 - u), 0)
		else:
			n.global_position = n.global_position.lerp(want, 1.0 - exp(-11.0 * delta))
		n.rotation.y += delta * (12.0 if u < 1.0 else 2.5)
		n.visible = float(g.t) >= 0.0 and _shot_fade < 0.5


## By the cart: in they go.
func _tip_out(delta: float) -> void:
	_tip_t -= delta
	if mine.is_empty() or _tip_t > 0.0 or not cart.visible or flat(player.global_position, cart_at) > TIP:
		return
	_tip_t = 0.1
	var g: Dictionary = mine.pop_back()
	_into_cart(g.n, 0.4)
	got += 1
	if _spike_does == &"idle":
		_spike_do(&"cheer")
		get_tree().create_timer(1.4, false).timeout.connect(func() -> void:
			if is_instance_valid(self) and _spike_does == &"cheer":
				_spike_do(&"idle"))


func _into_cart(n: Node3D, secs: float) -> void:
	var from := n.global_position
	var top := cart_at + Vector3(0, 1.7, 0)
	var tw := n.create_tween()
	tw.tween_method(func(k: float) -> void:
		n.global_position = from.lerp(top, k) + Vector3(0, 4.6 * k * (1.0 - k), 0)
		n.rotation.y = k * 9.0, 0.0, 1.0, secs)
	tw.tween_callback(func() -> void:
		n.queue_free()
		sound(StringName("dig_gem_%d" % randi_range(3, 9)), top)
		burst(top, _next_color(), 4, 0.0)
		_heap_up())


## How full it is; it gives a little each time.
func _heap_up() -> void:
	var k := clampf(got / float(need), 0.0, 1.0) if st != &"whine" and st != &"home" else clampf(given / float(give_need), 0.0, 1.0) * 1.35
	heap.visible = k > 0.0
	heap.position.y = lerpf(0.42, 0.98, minf(k, 1.0))
	heap.scale = Vector3(lerpf(0.66, 0.95, minf(k, 1.0)), lerpf(0.6, 1.0, k) * (1.0 if k <= 1.0 else 1.25), lerpf(0.7, 0.98, minf(k, 1.0)))
	var tw := cart.create_tween()
	tw.tween_property(cart, "scale", Vector3(1.22, 1.06, 1.22), 0.05)
	tw.tween_property(cart, "scale", Vector3.ONE * 1.15, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# --- show ------------------------------------------------------------------------------------

func demo_focus() -> Vector3:
	if not _todo.is_empty() or cart == null:
		return Vector3.INF
	return cart_at.lerp(stand, 0.5) + out * 1.0 + Vector3(0, 0.9, 0)


## She finds, he digs. One for the cart, and one for him: so you had better do it.
func demo(delta: float, s: float) -> void:
	if spike == null or not _todo.is_empty():
		return
	var dig := _demo_at()
	match _demo:
		0:
			_demo = 1
			pony_face(dig)
			magic(1.6)
			say("Dig right there, Spikey-Wikey!")
			_spike_from = spike.global_position
		1:
			if s > 0.9:
				_demo = 2
				ground_cue(dig, Color(1.0, 0.85, 0.3), 1.0, 2.2).set_meta(&"demo", true)
				glint(dig + Vector3(0, 0.8, 0), HERS)
				_spike_face(dig)
				_spike_do(&"run")
				scene_cue(&"spin_swish", -8.0)
		2:
			var k := clampf((s - 0.9) / 0.5, 0.0, 1.0)
			spike.global_position = on_ground(_spike_from.lerp(dig, k))
			if k >= 1.0:
				_demo = 3
				_at_t = s
				_spike_do(&"idle")
				scene_cue(&"spin_swish", -3.0)
		3:
			# Round and round, and down, like a drill.
			var k := clampf((s - _at_t) / 0.8, 0.0, 1.0)
			spike.rotation.y += delta * 34.0
			spike.global_position = on_ground(dig) - Vector3(0, 1.75 * k * k, 0)
			if int(s / 0.09) != int((s - delta) / 0.09):
				_dirt(dig, 0.7)
			if k >= 1.0:
				_demo = 4
				_at_t = s
				for ch in get_children():
					if ch.has_meta(&"demo"):
						ch.queue_free()
				_hole(dig)
				sound(&"dig_tile", dig)
				var n := model(&"gem_round", dig, 0.75)
				tint(n, COLORS[0], 0.5)
				_into_cart(n, 0.8)
				got = 1
		4:
			# Up he pops with another. It is a good one. It is gone.
			var k := clampf((s - _at_t - 0.35) / 0.25, 0.0, 1.0)
			spike.global_position = on_ground(dig) + Vector3(0, lerpf(-1.75, 0.12, k), 0)
			_spike_face(player.global_position)
			if k >= 1.0:
				_demo = 5
				_at_t = s
				_dirt(dig, 0.6)
				_spike_do(&"eat")
				scene_cue(&"pop_up", -6.0)
				var n := model(&"gem_heart", spike.global_position + Vector3(0, 0.95, 0) + spike.global_basis.z * 0.4, 0.5)
				tint(n, COLORS[2], 0.6)
				var tw := n.create_tween()
				tw.tween_interval(0.55)
				tw.tween_property(n, "scale", Vector3.ONE * 0.02, 0.12)
				tw.tween_callback(func() -> void:
					sound(&"forage_pick", n.global_position)
					n.queue_free())
		5:
			if s > _at_t + 1.0:
				_demo = 6
				pony_face(spike.global_position)
				show_mood(&"deadpan", 1.8)
				say("Not if you eat them all, Spike.")
				_spike_do(&"shrug")
		6:
			if s > _at_t + 2.2:
				_demo = 7
				_spike_do(&"idle")
				_spike_from = spike.global_position
				pony_face(player.global_position)
				magic(1.6)
				for i in spots.size():
					get_tree().create_timer(0.25 * i, false).timeout.connect(_light_i.bind(i))
		7:
			var k := clampf((s - _at_t - 2.2) / 0.5, 0.0, 1.0)
			spike.global_position = on_ground(_spike_from.lerp(_spike_spot(), k)) + Vector3(0, 0.5 * sin(k * PI), 0)


func _light_i(i: int) -> void:
	if is_instance_valid(self) and i < spots.size() and is_inside_tree():
		_light(spots[i])


func _demo_at() -> Vector3:
	return on_ground(stand + out * 2.7 + side * signf((cart_at - stand).dot(side)) * 0.9)


## Where he looks on from: by the wheel, out of your way.
func _spike_spot() -> Vector3:
	return on_ground(cart_at + side * signf((cart_at - stand).dot(side)) * 2.1 + out * 0.2)


# --- play ------------------------------------------------------------------------------------

## In the cart before you began: she showed you with it.
var _hers := 0


func start_play() -> void:
	if holes.is_empty():
		_hole(_demo_at())
	got = maxi(got, 1)
	_hers = got
	_heap_up()
	for s in spots:
		_light(s)
	if spike != null:
		_spike_do(&"idle")
		spike.global_position = _spike_spot()
		_spike_face(c)
	pony_to(stand, 3.0)
	LookHere.at(self, cart_at.lerp(_nearest_spot(player.global_position).get("at", c), 0.6))


func _go(to: StringName) -> void:
	st = to
	st_t = 0.0
	_step = 0
	_at_t = 0.0


func _look(at: Vector3, to: Vector3, secs: float) -> void:
	_shot = [at, to]
	_shot_until = t + secs


func play_shot() -> Array:
	return _shot if t < _shot_until else []


func can_ask() -> bool:
	return play_shot().is_empty() and super()


func step(delta: float, _dist: float) -> void:
	st_t += delta
	_dig_wait -= delta
	if st in [&"dig", &"bush", &"run"]:
		_tip_out(delta)
		_dogs(delta)
	match st:
		&"dig":
			_digging()
		&"bush":
			_at_the_bush()
		&"run":
			_run_off(delta)
		&"heist":
			_heist(delta)
		&"whine":
			_whine(delta)
		&"home":
			_home()


func _digging() -> void:
	# (Half of it, then what goes wrong, then the other half: never so much at once that the middle is skipped.)
	var goal := need if _turned else int(ceil(need * 0.5))
	if _turned and got >= need and mine.is_empty() and _quiet():
		_go(&"heist")
		return
	if not _turned and got >= goal and mine.is_empty() and _quiet():
		_turned = true
		_go(&"bush" if turn_kind == &"bush" else &"run")
		return
	# (Never more than three alight, and no more than the cart still wants.)
	var wanted := goal - got - mine.size()
	for s in spots:
		wanted -= int(s.of)
	if spots.size() < 3 and wanted > 0:
		_dug += 1
		var big := wanted >= 3 and _dug % 3 != 0
		_new_spot(big)
		var s: Dictionary = spots.back()
		pony_face(s.at)
		magic(0.9)
		_light(s)


## No paw is up: nobody is cut off in the middle of anything.
func _quiet() -> bool:
	return dogs.all(func(d: Dictionary) -> bool: return d.st in [&"off", &"eyes"])


func _near_spot() -> Dictionary:
	for s in spots:
		if float(s.t) >= 0.0 and flat(player.global_position, s.at) <= PICK:
			return s
	return {}


func _stuck_paw() -> Dictionary:
	for d in dogs:
		if d.st == &"stuck" and flat(player.global_position, d.to) < 1.7:
			return d
	return {}


func can_act() -> bool:
	if phase != &"play" or _dig_wait > 0.0:
		return false
	if st == &"bush":
		return _step == 0 and flat(player.global_position, bush.global_position) < 2.3
	if st != &"dig":
		return false
	return not _stuck_paw().is_empty() or not _near_spot().is_empty()


func act() -> void:
	if st == &"bush":
		_step = 1
		_at_t = st_t
		return
	var d := _stuck_paw()
	if not d.is_empty():
		_stamp(d)
		return
	var s := _near_spot()
	if s.is_empty():
		return
	_dig_wait = 0.32
	s.left = int(s.left) - 1
	var at: Vector3 = s.at
	if player.has_method("face"):
		player.call("face", atan2(-(at - player.global_position).x, -(at - player.global_position).z))
	_dirt(at, 1.0 if int(s.left) > 0 else 1.5)
	sound(&"dig_tile", at)
	jolt(0.12)
	if int(s.left) > 0:
		# It gives, a bit at a time; and somebody hears that.
		var n: Node3D = s.node
		var tw := n.create_tween()
		tw.tween_property(n, "global_position:y", n.global_position.y + 0.16, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(n, "rotation:z", 0.16 * (1.0 if int(s.left) % 2 == 0 else -1.0), 0.12)
		_heard()
		return
	var k: int = s.of
	_drop_spot(s)
	_hole(at)
	burst(at + Vector3(0, 0.7, 0), GOLD if k > 1 else HERS, 12 if k > 1 else 7, 0.1)
	if k > 1:
		sound(&"sparkle", at)
	_yours(at, k)
	if dogs_out == 0:
		dogs_out = dogs.size()


# --- the holes look back ------------------------------------------------------------------------

## Digging at a big one brings them.
func _heard() -> void:
	for d in dogs:
		if d.st == &"off":
			d.t = minf(d.t, 0.2)
			d.wait = 0.0


func _dogs(delta: float) -> void:
	if dogs_out == 0:
		return
	var you := player.global_position
	for i in dogs.size():
		var d := dogs[i]
		d.t = float(d.t) + delta
		var eyes: Node3D = d.eyes
		var paw: Node3D = d.paw
		match d.st:
			&"off":
				if d.t > float(d.wait) and st == &"dig":
					_into_hole(d)
			&"eyes":
				var h := holes[int(d.hole)]
				var k := clampf(float(d.t) / 0.25, 0.0, 1.0)
				var f := ((you - (h.at as Vector3)) * Vector3(1, 0, 1)).normalized()
				eyes.global_position = (h.at as Vector3) + f * 0.12 + Vector3(0, lerpf(-0.25, 0.42, k), 0)
				eyes.rotation.y = atan2(f.x, f.z)
				# (A blink, now and then.)
				eyes.scale = Vector3(1.3, 0.12 if fmod(float(d.t) + i * 0.7, 2.6) < 0.12 else 1.3, 1.3)
				var far := flat(you, h.at)
				if not mine.is_empty() and far < TRIES and d.t > 0.45 and st == &"dig" and play_shot().is_empty():
					d.st = &"wind"
					d.t = 0.0
					# (At where you will be, going on as you are.)
					var on: Vector3 = player.get(&"velocity") * 0.4
					var g := ((you + on.limit_length(2.2) - (h.at as Vector3)) * Vector3(1, 0, 1))
					f = g.normalized() if g.length() > 0.8 else f
					d.to = on_ground((h.at as Vector3) + f * ARM)
					d.cue = drop_cue(d.to, false, HIT)
					paw.visible = true
					paw.rotation = Vector3(-0.35, atan2(f.x, f.z), 0)
					_dirt(h.at, 0.7)
					scene_cue(&"pop_up", -6.0, 0.7)
				elif d.t > 4.5 and far > 4.0:
					_leave(d, 0.5)
			&"wind":
				var h := holes[int(d.hole)]
				var all: float = by_tier(0.9, 0.74, 0.62) + (0.3 if eased else 0.0)
				var k := clampf(float(d.t) / all, 0.0, 1.0)
				paw.global_position = (h.at as Vector3) + Vector3(0, lerpf(-1.3, 0.1, clampf(k * 4.0, 0.0, 1.0)), 0)
				paw.rotation.x = -0.35 - 0.25 * k + 0.05 * sin(t * 50.0) * k
				drop_fill(d.cue, k)
				if k >= 1.0:
					d.st = &"down"
					d.t = 0.0
			&"down":
				var k := clampf(float(d.t) / 0.09, 0.0, 1.0)
				paw.rotation.x = lerpf(-0.6, 1.12, k)
				if k >= 1.0:
					(d.cue as Node).queue_free()
					d.cue = null
					_slap(d)
			&"stuck":
				paw.rotation.x = 1.12 + 0.05 * maxf(0.0, sin(float(d.t) * 26.0))
				paw.rotation.z = 0.06 * sin(float(d.t) * 19.0)
				if d.t > 1.7:
					_leave(d, 1.0)
			&"hurt":
				# Flat as a pancake, straight up, and down the hole with it.
				var h := holes[int(d.hole)]
				paw.rotation.x = lerpf(1.12, 0.0, clampf(float(d.t) / 0.12, 0.0, 1.0))
				paw.rotation.z = 0.35 * sin(float(d.t) * 40.0)
				var sq := 1.0 + 0.5 * exp(-4.0 * float(d.t)) * absf(sin(float(d.t) * 22.0))
				paw.scale = Vector3(1.12 * sq, 1.12 / sq, 1.12 * sq)
				paw.global_position = (h.at as Vector3) + Vector3(0, 0.1 - 6.0 * maxf(0.0, float(d.t) - 0.6), 0)
				if d.t > 0.9:
					paw.scale = Vector3.ONE * 1.12
					_leave(d, by_tier(8.0, 6.5, 5.0))


## Which hole: between you and the cart if you have something, else the nearest that is not under your hooves.
func _into_hole(d: Dictionary) -> void:
	var you := player.global_position
	var best := -1
	var score := INF
	for i in holes.size():
		var h := holes[i]
		if h.who != null or flat(h.at, you) < 2.9:
			continue
		var k := flat(h.at, you) + (flat(h.at, cart_at) if not mine.is_empty() else 0.0) + randf() * 1.5
		if k < score:
			score = k
			best = i
	if best < 0:
		d.t = 0.0
		d.wait = 0.4
		return
	d.hole = best
	d.st = &"eyes"
	d.t = 0.0
	holes[best].who = d
	(d.eyes as Node3D).visible = true
	(d.eyes as Node3D).global_position = (holes[best].at as Vector3) - Vector3(0, 0.3, 0)
	if not _met:
		# The first time: so that is what a hole is.
		_met = true
		scene_cue(&"hush", -8.0)
		var h: Vector3 = holes[best].at
		var f := ((you - h) * Vector3(1, 0, 1)).normalized()
		_look(h + f * 2.6 + f.cross(Vector3.UP) * 0.7 + Vector3(0, 1.25, 0), h + Vector3(0, 0.3, 0), 1.5)
		_spike_do(&"cower")


var _met := false


func _leave(d: Dictionary, wait: float) -> void:
	if int(d.hole) >= 0:
		holes[int(d.hole)].who = null
	d.hole = -1
	d.st = &"off"
	d.t = 0.0
	d.wait = wait
	(d.eyes as Node3D).visible = false
	(d.paw as Node3D).visible = false
	if d.cue != null:
		(d.cue as Node).queue_free()
		d.cue = null
	if _spike_does == &"cower" and st == &"dig":
		_spike_do(&"idle")


func _slap(d: Dictionary) -> void:
	d.t = 0.0
	var at: Vector3 = d.to
	smash.dust(at + Vector3(0, 0.2, 0), 0.5, Color(0.66, 0.61, 0.49))
	smash.burst(&"soil", at, 6, Vector3(0, 2.0, 0), 1.8, 0.4, 0.3)
	jolt(0.25)
	if flat(player.global_position, at) < HIT and not mine.is_empty():
		# Got you: one of them goes down the hole.
		var g: Dictionary = mine.pop_back()
		var n: Node3D = g.n
		var hole: Vector3 = holes[int(d.hole)].at
		var from := n.global_position
		var tw := n.create_tween()
		tw.tween_method(func(k: float) -> void: n.global_position = from.lerp(hole, k) + Vector3(0, 3.0 * k * (1.0 - k), 0), 0.0, 1.0, 0.35)
		tw.tween_callback(n.queue_free)
		scene_cue(&"bonk", -3.0)
		burst(player.global_position + Vector3(0, 1.8, 0), Color(1.0, 0.6, 0.5), 6, 0.1)
		_leave(d, 2.2)
		if misses < 2:
			say("Unhand those gems, you ruffian!")
		fail()
	else:
		# In to the wrist, and stuck.
		d.st = &"stuck"
		sound(&"delivery_thud", at)
		if misses < 3:
			glint(at + Vector3(0, 1.0, 0), GOLD)


func _stamp(d: Dictionary) -> void:
	_dig_wait = 0.4
	d.st = &"hurt"
	d.t = 0.0
	var at: Vector3 = d.to
	scene_cue(&"bonk", 0.0, 1.25)
	sound(&"boom_big", at)
	burst(at + Vector3(0, 0.4, 0), Color(1.0, 0.95, 0.6), 12, 0.3)
	smash.dust(at, 0.6, Color(0.66, 0.61, 0.49))
	_yours(at, 1)
	pony_act(&"hop")
	if not _stamped:
		_stamped = true
		say("Ha! Do mind your manners!")


var _stamped := false


# --- one of them is off with it ---------------------------------------------------------------------

## Something shines in the bush. She has never found one in a bush before.
func _at_the_bush() -> void:
	var at := bush.global_position
	if _step == 0:
		if bush_cue == null:
			_clear_dogs()
			pony_face(at)
			magic(1.4)
			say("Oh! There's one in that bush.")
			bush_cue = ground_cue(at + ((c - at) * Vector3(1, 0, 1)).normalized() * 1.9, GOLD, 1.0, 2.4)
			var f0 := ((c - at) * Vector3(1, 0, 1)).normalized()
			_look(at + f0 * 4.2 + f0.cross(Vector3.UP) * 1.4 + Vector3(0, 1.6, 0), at + Vector3(0, 0.8, 0), 1.5)
		if int(st_t / 0.3) != int((st_t - 0.0167) / 0.3):
			glint(at + ((c - at) * Vector3(1, 0, 1)).normalized() * 0.7 + Vector3(0, 1.2, 0), GOLD)
		return
	var s := st_t - _at_t
	var f := bush.global_basis.z.normalized()
	if _step == 1:
		_step = 2
		bush_cue.queue_free()
		# (From whichever side you are not: seen through, you still lay over all of it in dots.)
		_bush_off = f.cross(Vector3.UP) * (-1.0 if (player.global_position - at).dot(f.cross(Vector3.UP)) > 0.0 else 1.0)
		_look(at + f * 3.0 + _bush_off * 1.4 + Vector3(0, 1.05, 0), at + f * 0.6 + _bush_off * 0.4 + Vector3(0, 0.6, 0), 3.1)
		bush_eyes.rotation.y = 0.3 * signf(_bush_off.dot(bush.global_basis.x))
		scene_cue(&"hush", -4.0)
	if _step == 2 and s > 0.7:
		# Out of the dark comes an arm, and feels about for it.
		_step = 3
		bush_paw.visible = true
		bush_paw.rotation.x = 1.2
		var tw := bush_paw.create_tween()
		tw.tween_property(bush_paw, "position:z", 0.3, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		for a: float in [0.45, -0.45, 0.0]:
			tw.tween_property(bush_paw, "rotation:y", a, 0.13)
		# HIS, it is.
		tw.tween_property(bush_paw, "position:z", 0.1, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(bush_paw, "rotation:x", 1.62, 0.12)
		tw.tween_callback(func() -> void:
			sound(&"scoop_pop", at)
			glint(at + f * 0.9 + Vector3(0, 0.6, 0), GOLD))
		_leaves(at + f * 0.5, 6)
		scene_cue(&"pop_up", -2.0, 0.8)
	if _step == 3 and s > 1.55:
		# And now the eyes. (Not before the hand is on it: two yellow eyes over a yellow stone made a crow of the bush.)
		_step = 4
		bush_eyes.visible = true
		bush_eyes.scale = Vector3(0.7, 0.05, 0.7)
		var tw := bush_eyes.create_tween()
		tw.tween_property(bush_eyes, "scale:y", 0.7, 0.1)
		tw.tween_interval(0.45)
		tw.tween_property(bush_eyes, "scale:y", 0.05, 0.06)
		tw.tween_property(bush_eyes, "scale:y", 0.7, 0.06)
	if _step == 4 and s > 1.8:
		_step = 5
		say("You're not a gem!")
		show_mood(&"oh", 2.0)
	if _step == 5 and s > 2.5:
		# Down, with all of it. The bush stays where it is: it is a bush.
		_step = 6
		for n: Node3D in [bush_gem, bush_eyes, bush_paw]:
			var tw := n.create_tween()
			tw.tween_property(n, "position", n.position + Vector3(0, -1.2, -0.5), 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			tw.tween_callback(n.hide)
		var tw := bush.create_tween()
		tw.tween_property(bush, "scale", Vector3(1.34, 1.12, 1.34), 0.12).set_delay(0.12)
		tw.tween_property(bush, "scale", Vector3.ONE * 1.25, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		_leaves(at, 12)
	if _step == 6 and s > 2.85:
		# (On the side you are not, and away: it came up between your hooves and was caught before it had gone.)
		var up := on_ground(at + _bush_off * 1.8 + f * 0.5)
		_dirt(up, 1.6)
		show_mood(&"angry", 2.0)
		var m := model(&"dg_mound", up, 1.15)
		var arm := part(&"dg_offer", m, Vector3(0, -0.1, 0), 0.8)
		tint(part(&"gem_round", arm, Vector3(0, 1.28, 0), 0.75), AMBER, 0.6)
		_start_run(m, true)
		var you := player.global_position - c
		runner.way = 1.0 if angle_difference(atan2(you.x, you.z), float(runner.a)) > 0.0 else -1.0


var _bush_off := Vector3.ZERO


func _leaves(at: Vector3, n: int) -> void:
	for i in n:
		var l := model(&"leaf", at + Vector3(randf_range(-0.5, 0.5), randf_range(0.7, 1.4), randf_range(-0.5, 0.5)), 1.1)
		tint(l, BUSH)
		var tw := l.create_tween().set_parallel()
		tw.tween_property(l, "global_position", l.global_position + Vector3(randf_range(-1.2, 1.2), randf_range(-0.9, 0.3), randf_range(-1.2, 1.2)), 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw.tween_property(l, "rotation", Vector3(randf(), randf(), randf()) * 7.0, 0.7)
		tw.chain().tween_callback(l.queue_free)


func _clear_dogs() -> void:
	for d in dogs:
		if d.st != &"off":
			_leave(d, 1.0)


func _start_run(n: Node3D, amber := false) -> void:
	var p := n.global_position - c
	runner = {"n": n, "a": atan2(p.x, p.z), "way": 1.0 if randf() < 0.5 else -1.0, "r": flat(n.global_position, c),
		"turns": 0 if eased else int(by_tier(2, 3, 4)), "t": 0.0, "amber": amber,
		# (Out of the bush he is right beside you: he gets one turn away before you can have him.)
		"free": 0.85 if amber else 0.4}
	_go(&"run")
	_step = 3
	sound(&"race_gallop", n.global_position)
	say("After it!")


func _run_off(delta: float) -> void:
	match _step:
		0:
			# The best one yet, right out in the open. A paw has thought so too.
			_step = 1
			_clear_dogs()
			for s in spots.duplicate():
				_drop_spot(s)
			_new_spot(true, open_spot(c + side * -signf((cart_at - c).dot(side)) * 3.4 - out * 1.2, 0.8, 2.5))
			var s: Dictionary = spots.back()
			pony_face(s.at)
			magic(1.4)
			say("Ooh! That one is DIVINE!")
			_light(s)
			var at: Vector3 = s.at
			_look(at + out * 4.6 + side * 1.4 + Vector3(0, 1.9, 0), at - out * 0.5 + Vector3(0, 0.7, 0), 3.4)
			runner = {"n": null}
		1:
			var s: Dictionary = spots[0]
			var at: Vector3 = s.at
			var d := dogs[0]
			var paw: Node3D = d.paw
			var from := at - out * 1.35
			if st_t > 0.9 and not paw.visible:
				paw.visible = true
				_hole(from)
				_dirt(from, 0.8)
				scene_cue(&"pop_up", -5.0, 0.7)
				paw.rotation = Vector3(0, atan2(out.x, out.z), 0)
			if paw.visible:
				# Pat: not there. Pat: not there. Pat.
				var u := st_t - 0.9
				paw.global_position = from + Vector3(0, lerpf(-1.4, 0.1, clampf(u / 0.2, 0.0, 1.0)), 0)
				var pat := clampf((u - 0.35) / 0.35, 0.0, 3.0)
				var i := mini(int(pat), 2)
				paw.rotation.y = lerp_angle(paw.rotation.y, atan2(out.x, out.z) + [0.75, -0.7, 0.0][i], 1.0 - exp(-14.0 * delta))
				paw.rotation.x = 0.35 + 0.8 * absf(sin(pat * PI)) if pat < 3.0 else 1.05
				if int(pat) != _pats and pat > 0.0:
					_pats = int(pat)
					sound(&"scoop_pop", at)
					puff(paw.global_position + out * 1.3, 0.6, Color(0.7, 0.6, 0.45, 0.7), 0.2, 0.4)
				if u > 1.75:
					_step = 2
					_at_t = st_t
					scene_cue(&"bonk", -8.0, 0.8)
		2:
			# Has it. Down.
			var s: Dictionary = spots[0]
			var paw: Node3D = dogs[0].paw
			var k := clampf((st_t - _at_t) / 0.4, 0.0, 1.0)
			(s.node as Node3D).global_position = (s.at as Vector3) + Vector3(0, 0.5 * sin(k * PI) - 1.3 * k * k, 0)
			paw.global_position.y = (s.at as Vector3).y + 0.1 - 1.6 * k * k
			if k >= 1.0:
				paw.visible = false
				var at: Vector3 = s.at
				_drop_spot(s)
				_dirt(at, 1.6)
				show_mood(&"angry", 2.0)
				var m := model(&"dg_mound", at, 1.15)
				# (What it has stands out of the top of it.)
				part(&"dg_armful", m, Vector3(0, 0.16, 0), 0.62)
				_start_run(m)
		3:
			_chase(delta)


var _pats := -1


## Round the meadow, and it does not care to be cut off: it doubles back.
func _chase(delta: float) -> void:
	var n: Node3D = runner.n
	var you := player.global_position
	var was := n.global_position
	runner.t = float(runner.t) + delta
	runner.r = lerpf(runner.r, 4.3 + 0.8 * sin(float(runner.t) * 1.3), 1.0 - exp(-2.0 * delta))
	# (Standing there waiting for it to come round does not do: it goes about you.)
	if player_speed() < 1.0 and flat(you, was) < 2.8:
		_shy = minf(_shy + delta * 7.0, 2.6)
	else:
		_shy = maxf(_shy - delta * 2.0, 0.0)
	var r: float = float(runner.r) + _shy * (1.0 if flat(you, c) < float(runner.r) else -1.0)
	var speed: float = by_tier(4.5, 5.0, 5.4) * (0.72 if eased else 1.0) * clampf(float(runner.t) / 0.4, 0.2, 1.0)
	runner.a = float(runner.a) + float(runner.way) * speed / maxf(r, 2.0) * delta
	var p := on_ground(c + Vector3(sin(runner.a), 0, cos(runner.a)) * r)
	# (Round the cart, not through it.)
	var off := (p - cart_at) * Vector3(1, 0, 1)
	if off.length() < 2.0:
		p = on_ground(cart_at + off.normalized() * 2.0)
	if bush != null:
		off = (p - bush.global_position) * Vector3(1, 0, 1)
		if off.length() < 1.7:
			p = on_ground(bush.global_position + off.normalized() * 1.7)
	var at := was.lerp(p, 1.0 - exp(-9.0 * delta))
	n.global_position = Vector3(at.x, ground(at.x, at.z) + 0.05 * sin(float(runner.t) * 30.0), at.z)
	var way := (n.global_position - was) * Vector3(1, 0, 1)
	if way.length() > 0.002:
		n.rotation.y = lerp_angle(n.rotation.y, atan2(way.x, way.z), 1.0 - exp(-10.0 * delta))
	n.rotation.z = 0.12 * sin(float(runner.t) * 22.0)
	if int(float(runner.t) / 0.13) != int((float(runner.t) - delta) / 0.13):
		smash.burst(&"soil", was + Vector3(0, 0.15, 0), 3, way.normalized() * -2.0 + Vector3(0, 2.0, 0), 1.0, 0.45, 0.25)
		puff(was + Vector3(0, 0.15, 0), 0.8, Color(0.62, 0.47, 0.32, 0.7), 0.3, 0.5)
		glint(n.global_position + Vector3(0, 1.0, 0), GOLD)
	var near := flat(you, n.global_position)
	if int(runner.turns) > 0 and near < 2.3 and runner.t > 0.8 and player_speed() >= 1.0:
		runner.turns = int(runner.turns) - 1
		runner.way = -float(runner.way)
		runner.t = 0.35
		runner.free = 0.4
		runner.a = float(runner.a) + float(runner.way) * 0.4
		_dirt(n.global_position, 1.0)
		scene_cue(&"spin_swish", -6.0, 1.3)
	elif near < 1.45 and player_speed() >= 1.0 and runner.t > float(runner.free):
		_have_it(n)


var _shy := 0.0


func _have_it(n: Node3D) -> void:
	var at := on_ground(n.global_position)
	scene_cue(&"bonk", 0.0)
	jolt(0.3)
	burst(at + Vector3(0, 0.9, 0), GOLD, 16, 0.0)
	_dirt(at, 2.0)
	n.queue_free()
	var amber: bool = runner.amber
	runner = {}
	_hole(at)
	_yours(at, 3, amber)
	pony_act(&"hop")
	say("MINE! I mean... well done!")
	for d in dogs:
		d.t = 0.0
		d.wait = 1.5
	_go(&"dig")


# --- the cart -----------------------------------------------------------------------------------

func _heist(_delta: float) -> void:
	var s := st_t
	match _step:
		0:
			_step = 1
			_clear_dogs()
			for q in spots.duplicate():
				_drop_spot(q)
			pony_face(cart_at)
			pony_act(&"hop")
			say("Perfect! Every last one!")
			sound(&"sparkle", cart_at)
			burst(cart_at + Vector3(0, 2.0, 0), GOLD, 10, 0.0)
			_spike_do(&"dance")
		1:
			if s > 1.5:
				_step = 2
				scene_cue(&"hush", 0.0)
				_spike_do(&"idle")
				var you := ((player.global_position - cart_at) * Vector3(1, 0, 1)).normalized()
				# (From the front of it, and not through you.)
				var way := out.rotated(Vector3.UP, -0.65 if out.cross(you).y > 0.0 else 0.65)
				_look(cart_at + way * 4.6 + Vector3(0, 1.0, 0), cart_at + Vector3(0, 0.8, 0), 3.6)
				# Under it, between the wheels.
				for i in 3:
					var e := model(&"dg_eyes", cart_at + way * 0.3 + side * (i - 1) * 0.52 + Vector3(0, 0.22, 0), [0.7, 0.85, 0.62][i], way)
					e.visible = false
					_under.append(e)
		2:
			for i in _under.size():
				var e := _under[i]
				var at := 2.0 + 0.3 * i
				e.visible = s > at
				e.scale.y = 0.05 if fmod(s + i * 0.4, 1.1) < 0.1 else [0.7, 0.85, 0.62][i]
			# (They look at one another. They look at you.)
			if s > 3.55:
				_step = 3
				_at_t = s
				for e in _under:
					if is_instance_valid(e):
						e.queue_free()
				_under.clear()
				scene_cue(&"fall_whistle", -4.0)
				_hole(cart_at, 2.0)
				_dirt(cart_at, 2.5)
				smash.dust(cart_at + Vector3(0, 0.3, 0), 0.7, Color(0.46, 0.34, 0.22))
				_spike_do(&"cower")
				show_mood(&"oh", 2.0)
		3:
			var k := clampf((s - _at_t) / 0.45, 0.0, 1.0)
			cart.global_position.y = cart_at.y - 3.2 * k * k
			cart.rotation.z = 0.25 * k
			if k >= 1.0:
				_step = 4
				_at_t = s
				cart.visible = false
				scene_cue(&"boulder_plonk", 0.0)
				got = 0
				heap.visible = false
				jolt(0.4)
		4:
			if s > _at_t + 0.9:
				_step = 5
				_at_t = s
				pony_face(player.global_position)
				var f := ((player.global_position - pony.global_position) * Vector3(1, 0, 1)).normalized()
				var head := pony.global_position + Vector3(0, 1.45, 0)
				_look(head + f * 3.0 + f.cross(Vector3.UP) * 0.8 + Vector3(0, 0.1, 0), head, 4.3)
				show_mood(&"deadpan", 1.6)
				say("I am NOT whining.")
		5:
			if s > _at_t + 1.6:
				_step = 6
				show_mood(&"angry", 1.4)
				say("I am COMPLAINING!")
		6:
			if s > _at_t + 3.0:
				_step = 7
				show_mood(&"sad", 6.0)
				pony_act(&"sad")
				say("Do you want to hear WHINING?")
		7:
			if s > _at_t + 4.2:
				_go(&"whine")
				while holes.size() < 6:
					_hole(_hole_place())


var _under: Array[Node3D] = []


func _hole_place() -> Vector3:
	var best := c
	var room := -INF
	for i in 8:
		var a := randf() * TAU
		var p := c + Vector3(sin(a), 0, cos(a)) * randf_range(2.5, 5.2)
		var r := minf(flat(p, cart_at), flat(p, stand))
		for h in holes:
			r = minf(r, flat(p, h.at))
		if r > room:
			room = r
			best = p
	return open_spot(best, 0.6, 1.5)


## Make it stop! Anything! Here, have it! All of it!
func _whine(delta: float) -> void:
	_whine_t -= delta
	if _whine_t <= 0.0:
		_whine_t = 0.85
		_wail()
	if _step == 0 and st_t > 0.5:
		_step = 1
		cart.visible = true
		cart.rotation.z = 0.0
		sound(&"boom_big", cart_at)
		_dirt(cart_at, 3.0)
		_look(cart_at + out * 6.4 + side * 1.2 + Vector3(0, 2.0, 0), cart_at + Vector3(0, 1.5, 0), 1.5)
		var tw := cart.create_tween()
		tw.tween_property(cart, "global_position:y", cart_at.y + 2.4, 0.3).from(cart_at.y - 1.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(cart, "global_position:y", cart_at.y, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func() -> void:
			sound(&"delivery_thud", cart_at)
			jolt(0.35)
			for h in holes:
				if flat(h.at, cart_at) < 0.5:
					(h.n as Node3D).scale = Vector3.ONE * 0.05
			smash.dust(cart_at + Vector3(0, 0.2, 0), 0.6, Color(0.46, 0.34, 0.22)))
	if _step == 1 and st_t > 1.7:
		_step = 2
		_offer_t = 0.0
	if _step < 2:
		return
	_offer_t -= delta
	if _offer_t <= 0.0 and offers.size() < by_tier(2, 2, 3) and given + offers.size() < give_need:
		_offer_t = 0.55
		_offer()
	for o in offers.duplicate():
		_hold_out(o, delta)
	if given >= give_need and offers.is_empty():
		_go(&"home")


## She lets them have it: it goes out from her in rings, and everything jumps.
func _wail() -> void:
	pony_act(&"sad")
	show_mood(&"wince" if randf() < 0.5 else &"sad", 1.0)
	scene_cue(&"sniffle", -2.0, 1.25)
	jolt(0.12)
	var from := pony.global_position + Vector3(0, 1.6, 0)
	for i in 3:
		var r := glow_sprite(&"ring", from, 1.0, Color(0.8, 0.9, 1.0, 0.8))
		r.scale = Vector3.ONE * 0.3
		var tw := r.create_tween().set_parallel()
		tw.tween_property(r, "scale", Vector3.ONE * 8.0, 0.8).set_delay(0.12 * i)
		tw.tween_property(r, "modulate:a", 0.0, 0.8).set_delay(0.12 * i)
		tw.chain().tween_callback(r.queue_free)
	# Her tears, both sides, as they do.
	var s := way_of(pony).cross(Vector3.UP)
	for i in 6:
		var d := model(&"drop", from + s * (0.25 if i % 2 == 0 else -0.25), 0.8)
		tint(d, Color(0.55, 0.85, 1.0), 0.4)
		var to := pony.global_position + s * (1.0 if i % 2 == 0 else -1.0) * randf_range(0.8, 1.8) + way_of(pony) * randf_range(-0.2, 0.8)
		var tw := d.create_tween()
		tw.tween_method(func(k: float) -> void: d.global_position = from.lerp(to, k) + Vector3(0, 2.4 * k * (1.0 - k), 0), 0.0, 1.0, 0.6 + 0.05 * i)
		tw.tween_callback(d.queue_free)
	for h in holes:
		smash.burst(&"soil", (h.at as Vector3) + Vector3(0, 0.2, 0), 2, Vector3(0, 2.2, 0), 1.0, 0.4, 0.4)


func _offer() -> void:
	var you := player.global_position
	var pick: Array[int] = []
	for i in holes.size():
		if holes[i].who == null and flat(holes[i].at, you) > 2.4 and flat(holes[i].at, cart_at) > 1.5:
			pick.append(i)
	if pick.is_empty():
		return
	var i := pick[randi() % pick.size()]
	var h := holes[i]
	var at: Vector3 = h.at
	var arm := model(&"dg_offer", at - Vector3(0, 1.5, 0), 1.15)
	arm.rotation.y = randf() * TAU
	part(&"dg_armful", arm, Vector3(0, 1.1, 0), 0.95)
	var o := {"hole": i, "arm": arm, "cue": drop_cue(at, true, 1.5), "t": 0.0, "secs": float(by_tier(4.4, 3.8, 3.3)) + (1.0 if eased else 0.0)}
	h.who = o
	offers.append(o)
	_dirt(at, 1.0)
	scene_cue(&"pop_up", -5.0, randf_range(0.7, 0.95))


func _hold_out(o: Dictionary, delta: float) -> void:
	o.t = float(o.t) + delta
	var h := holes[int(o.hole)]
	var at: Vector3 = h.at
	var arm: Node3D = o.arm
	var k := float(o.t) / float(o.secs)
	arm.global_position = at + Vector3(0, lerpf(-1.5, 0.12, clampf(float(o.t) / 0.22, 0.0, 1.0)) + 0.05 * sin(float(o.t) * 24.0), 0)
	arm.rotation.z = 0.09 * sin(float(o.t) * 17.0)
	drop_fill(o.cue, clampf(k, 0.0, 1.0))
	var have: bool = float(o.t) > 0.2 and flat(player.global_position, at) < 1.6
	if not have and k < 1.0:
		return
	offers.erase(o)
	h.who = null
	(o.cue as Node).queue_free()
	if have:
		given += 1
		var load := arm.get_child(arm.get_child_count() - 1) as Node3D
		var from := load.global_position
		arm.remove_child(load)
		add_child(load)
		load.global_position = from
		load.scale = Vector3.ONE * 1.05
		_into_cart(load, 0.55)
		burst(from, _next_color(), 9, 0.08)
		smash.burst(&"gem" if given % 2 == 0 else &"gem2", from, 3, Vector3(0, 3.0, 0), 1.6, 0.4, 0.2)
		sound(StringName("dig_gem_%d" % clampi(given + 1, 1, 9)), from)
	var tw := arm.create_tween()
	tw.tween_property(arm, "global_position:y", at.y - 1.7, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(arm.queue_free)


## A white flag. Then another. And him on top of the lot.
func _home() -> void:
	match _step:
		0:
			_step = 1
			_look(cart_at + out * 6.6 - side * signf((cart_at - stand).dot(side)) * 1.4 + Vector3(0, 2.3, 0), cart_at + Vector3(0, 1.4, 0), 2.9)
			pony_act(&"nod")
			show_mood(&"smug", 3.0)
			pony_face(cart_at + out * 3.0)
			if spike != null:
				spike.global_position = cart_at + Vector3(0, 2.05, 0)
				spike.rotation.y = atan2(out.x, out.z)
				_spike_do(&"dance")
			burst(cart_at + Vector3(0, 2.6, 0), GOLD, 14, 0.1)
			scene_cue(&"fanfare", -8.0)
		1:
			if st_t > 0.7:
				_step = 2
				var near := holes.filter(func(h: Dictionary) -> bool: return flat(h.at, cart_at) > 1.5)
				near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return flat(a.at, cart_at) < flat(b.at, cart_at))
				for i in mini(3, near.size()):
					var at: Vector3 = near[i].at
					var f := model(&"dg_flag", at - Vector3(0, 1.3, 0), 1.3, out)
					flags.append(f)
					var tw := f.create_tween()
					tw.tween_interval(0.25 * i)
					tw.tween_callback(func() -> void: scene_cue(&"pop_up", -6.0, 1.1))
					tw.tween_property(f, "global_position:y", at.y + 0.2, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		2:
			for f in flags:
				if not is_instance_valid(f):
					continue
				f.rotation.z = 0.28 * sin(t * 7.0 + f.get_index())
			if st_t > 2.5:
				say("A lady is never helpless.")
				win()


# --- soft fails, and the bots ---------------------------------------------------------------------

## (What it took lies somewhere in the ground again: _digging finds it.)
func reset_round() -> void:
	pass


func make_easier() -> void:
	pass


func hint_point() -> Vector3:
	return spots[0].at if not spots.is_empty() else Vector3.INF


func act_word() -> String:
	if st == &"bush":
		return "Reach in"
	return "Dig" if _stuck_paw().is_empty() else "Stomp"


func count() -> String:
	if phase != &"play" or st in [&"heist", &"home", &"bush", &"run"]:
		return ""
	return "%d/%d" % [mini(given, give_need), give_need] if st == &"whine" else "%d/%d" % [clampi(got + mine.size() - _hers, 0, need - _hers), need - _hers]


func task() -> String:
	if phase == &"show":
		return "Dig up glowing gems with E"
	match st:
		&"bush":
			return "Reach into the bush with E"
		&"run":
			return "Catch the gem thief"
		&"whine":
			return "Take the gems from the paws"
		&"heist", &"home":
			return "Watch the cart"
	if not _stuck_paw().is_empty():
		return "Stomp the paw with E"
	return "Dig up glowing gems with E" if mine.is_empty() else "Take your gems to the cart"


func bot(want_win: bool) -> Dictionary:
	if not _built or not _todo.is_empty() or phase != &"play":
		return {}
	var p := player.global_position
	if not want_win:
		# With one in hand, in the way of every paw.
		if mine.is_empty():
			var s0 := _nearest_spot(p)
			return {"to": s0.at, "act": can_act()} if not s0.is_empty() else {}
		for d in dogs:
			if d.st == &"wind" or d.st == &"down":
				return {"to": d.to}
			if d.st == &"eyes":
				return {"to": holes[int(d.hole)].at + ((p - holes[int(d.hole)].at) * Vector3(1, 0, 1)).normalized() * 1.5}
		return {"to": c}
	match st:
		&"bush":
			if _step == 0:
				var f := bush.global_basis.z.normalized()
				return {"to": bush.global_position + f * 1.8, "act": can_act()}
			return {}
		&"run":
			if _step == 3 and not runner.is_empty() and runner.n != null:
				var a: float = float(runner.a) + float(runner.way) * 0.25
				return {"to": on_ground(c + Vector3(sin(a), 0, cos(a)) * float(runner.r))}
			return {}
		&"whine":
			var best := {}
			for o in offers:
				if best.is_empty() or flat(holes[int(o.hole)].at, p) < flat(holes[int(best.hole)].at, p):
					best = o
			return {"to": holes[int(best.hole)].at} if not best.is_empty() else {"to": c}
		&"dig":
			for d in dogs:
				if d.st in [&"wind", &"down"] and flat(p, d.to) < HIT + 0.5:
					var way := ((p - (d.to as Vector3)) * Vector3(1, 0, 1)).normalized()
					return {"to": p + (way if way.length() > 0.5 else side) * 2.0}
			var d := _stuck_paw()
			if not d.is_empty():
				return {"to": p, "act": can_act()}
			var s := _nearest_spot(p)
			if not mine.is_empty() and (mine.size() >= 4 or s.is_empty() or got + mine.size() >= need):
				return {"to": _round_her(p, cart_at + ((p - cart_at) * Vector3(1, 0, 1)).normalized() * 2.0)}
			if not s.is_empty():
				return {"to": s.at, "act": can_act()}
	return {}


## (Now and then she stands right on the bot's way to the cart, and it leaned on her till the time was up.)
func _round_her(p: Vector3, to: Vector3) -> Vector3:
	var d := (to - p) * Vector3(1, 0, 1)
	var her := (pony.global_position - p) * Vector3(1, 0, 1)
	var on := her.dot(d.normalized())
	var by := her - d.normalized() * on
	if on < 0.0 or on > d.length() or by.length() > 1.0:
		return to
	return pony.global_position - (by.normalized() if by.length() > 0.05 else d.normalized().cross(Vector3.UP)) * 1.6


func _nearest_spot(p: Vector3) -> Dictionary:
	var best := {}
	for s in spots:
		if float(s.t) >= 0.0 and (best.is_empty() or flat(s.at, p) < flat(best.at, p)):
			best = s
	return best
