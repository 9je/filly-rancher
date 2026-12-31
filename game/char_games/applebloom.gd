extends "res://char_games/char_game.gd"
## APPLE BLOOM: her big pink bow blew up onto a branch and she is too little to reach it.
## SHOW: she hops under the branch (not even close), then butts the crate one shove toward it.
##   1. THE CRATE: E by it shoves it a step away from you; get it into the ring under the branch.
##      Shove it off into the long grass and it is fetched back (a soft miss).
##   2. HIGHER: up she goes, gets a hoof to it, and it springs up to the next branch. So she needs
##      another crate. And another. The tower leans: get under the side it is leaning to and it comes
##      back up; stay there and it goes over the other way. Hold her steady and she reaches it. Let
##      it go and down it all comes, and she lands on her head, delighted, and starts again.
##   3. AND NOW, one of two (turn_kind, never the same one twice running):
##      THE CUTIE POX. A mark pops up on her that was not there: a hoop, and it will not stop. Then plates. Run from pole to pole
##      and give each a spin (E) before it falls, while the seeds of truth come up. All it takes is that she tells the truth.
##      GRANNY SAYS AH BOUNCE. Off the branch she goes, and off your back, and up again, higher. Be where she comes down. A hen
##      thinks it looks like fun.
##
## THE WIKI ("The Cutie Pox" and its gallery, "Apple Bloom"; looked at 2026-12-30): a yellow filly with a pink bow and a shining hoop round
## her middle; then plates on sticks, all at once, on her nose; then tap dancing, French, lion taming, one mark after another
## with a pop; Zecora's seeds of truth, which only come up when somepony tells it: it was Heart's Desire in the potion.
## (2026-12-22: it was the one crate and no more. 2026-12-30: the crate and the tower, and nothing after them.)

const LookHere := preload("res://world/look_here.gd")
const CRATE_H := 0.8
## How far over it can lean, and how far is steady enough for her to go on up.
const OVER := 0.6
const STEADY := 0.32
const BOW := Color(0.98, 0.32, 0.5)

var tree := Vector3.INF
var target := Vector3.ZERO
var crate_home := Vector3.ZERO
var crate: Node3D
var bow: Node3D
var ring: Node3D
var snap := 0.8
var shove := 1.1
var cool := 0.0
var _shown := 0
## The tower: how it leans (toward `lean_way`, radians) and how fast; its crates; how long she has
## been steady on it; and what she is at: "" no tower yet, up, stand, fall, got.
var tower: Array[Node3D] = []
var lean := 0.0
var lean_v := 0.0
var lean_way := Vector3.RIGHT
var steady_t := 0.0
var steady_need := 1.8
var tall := 4
var stand: StringName = &""
var stand_t := 0.0
var unruly := 1.0
var _bow_to := Vector3.ZERO
var _pop_t := 9.0


var _set_up := false


static var _last_turn := -1
var turn_kind: StringName = &"pox"
## &"bow", then turn_kind.
var part_now: StringName = &"bow"
const PROPS: Array[StringName] = [&"so_plate", &"flower", &"cc_puff"]


func begin() -> void:
	_last_turn = next_visit(_last_turn)
	turn_kind = [&"pox", &"bounce"][_last_turn]


func arena_size() -> float:
	return 6.0


## Setup waits for the first frame: by then everything is in the tree and positions are real.
func _process_game(delta: float, dist: float) -> void:
	if not _set_up:
		_set_up = true
		_setup()
	super(delta, dist)


func _setup() -> void:
	show_seconds = 7.0
	timeout = 42.0
	shot_fades = false
	# One crate shorter, and less of a wait on each (owner, 2026-12-24: "apple blooms is pretty long").
	# (And one more off it at the top, now that there is something after it. 2026-12-30.)
	tall = by_tier(2, 3, 3)
	unruly = by_tier(0.4, 0.55, 0.7)
	if pony != null:
		pony.set(&"scene_hold", true)
	# A tree of its own, on open ground: in the thick of the orchard there was nowhere to see the
	# tower from (reel 2026-12-22).
	var c := arena(arena_size())
	var to := _flat_dir(player.global_position - c)
	tree = open_spot(c - to * 4.2, 1.6, 4.0)
	plant_tree(tree)
	var side := (c - tree)
	side.y = 0.0
	side = side.normalized() if side.length() > 0.1 else Vector3(-1, 0, 0)
	var across := side.cross(Vector3.UP)
	target = open_spot(tree + side * 2.4, 0.6, 3.0)
	# A leafy low bough reaching out over the ring, her ribbon bow caught in the leaves at its tip.
	var reach := _flat_dir(target - tree)
	var bough_at := on_ground(tree) + Vector3(0, 2.2, 0)
	model(&"bough", bough_at, 1.0, reach)
	# And the next branch up: over the first, a little back.
	var above := bough_at + Vector3(0, CRATE_H * (tall - 1) - 0.15, 0)
	model(&"bough", above, 1.0, reach)
	_bow_to = above + reach * 2.62 + Vector3(0, 0.3, 0)
	lean_way = reach.cross(Vector3.UP)
	bow = model(&"ribbon_bow", bough_at + reach * 2.78 + Vector3(0, 0.3, 0), 1.0, reach)
	tint(bow, BOW, 0.12)
	ring = marker(target, Color(1.0, 0.85, 0.3))
	# The crate starts off to one side, with a clear shove line to the branch.
	crate_home = _crate_spot(side, across)
	crate = model(&"crate", crate_home + Vector3(0, 0.4, 0), 1.0, side)
	GameProps.no_cues(crate)
	# It is the crate she wants moved: light under it, as well as where it goes (N24: standing in
	# the ring by the tree did nothing, and nothing said "the crate").
	# (Pink: the yellow ring is where it goes.)
	var glow := ground_cue(crate_home, Color(1.0, 0.7, 0.8), 1.1)
	glow.reparent(crate)
	pony_to(target, 4.0)


## Where the crate waits: a clear shove to the branch, and room for you behind it (reel 2026-12-22:
## it was set down against an apple tree, on the very side you push from).
func _crate_spot(side: Vector3, across: Vector3) -> Vector3:
	var first := Vector3.INF
	for far: float in [1.0, 0.8, 0.62]:
		for way: Vector3 in [across * 5.0 + side * 2.5, across * -5.0 + side * 2.5, side * 5.5, across * 5.5, across * -5.5]:
			var at := open_spot(target + way * far, 0.7, 2.0)
			if not open_line(at, target) or flat(at, target) < 2.6:
				continue
			if first == Vector3.INF:
				first = at
			if is_open(at + _away(at) * 1.3, 0.55):
				return at
	return first if first != Vector3.INF else open_spot(target + across * 5.0 + side * 2.5, 0.7)


func demo(_d: float, st: float) -> void:
	if _shown == 0 and st >= 2.0:
		_shown = 1
		pony_face(bow.global_position)
		pony_act(&"hop")
		say("Ah cain't reach it!")
	elif _shown == 1 and st >= 3.0:
		_shown = 2
		pony_act(&"hop")
	elif _shown == 2 and st >= 4.0:
		_shown = 3
		pony_act(&"sad")
		# She goes round behind the crate...
		pony_to(crate.global_position + _away(crate.global_position) * 1.1, 4.5)
	elif _shown == 3 and st >= 5.6:
		_shown = 4
		# ...and butts it one step toward the branch.
		pony_face(target)
		_slide(_flat_dir(crate.global_position - pony.global_position))


func start_play() -> void:
	if pony != null:
		pony_to(target + (tree - target).normalized().rotated(Vector3.UP, 1.2) * 2.0, 3.0)
	# (From between it and the ring, a push goes the wrong way: from behind it, then, with both before you. 2026-12-31)
	var push := _flat_dir(target - crate.global_position)
	if part_now == &"bow" and _flat_dir(player.global_position - crate.global_position).dot(push) > -0.6:
		# (The first of these with room: one bush behind it, and you were left on the wrong side.)
		for way: Vector2 in [Vector2(2.0, 0.0), Vector2(1.6, 0.0), Vector2(1.8, 0.45), Vector2(1.8, -0.45), Vector2(1.4, 0.0), Vector2(1.6, 0.8), Vector2(1.6, -0.8)]:
			var behind := on_ground(crate.global_position - push.rotated(Vector3.UP, way.y) * way.x)
			if is_open(behind, 0.4):
				LookHere.stand(self, behind, target)
				break
	LookHere.at(self, crate.global_position.lerp(target, 0.5))


func step(delta: float, _dist: float) -> void:
	cool = maxf(0.0, cool - delta)
	read_ahead(PROPS)
	if pony != null and part_now == &"bow" and stand == &"" and not pony.call("is_dashing"):
		pony_face(crate.global_position)
	if done:
		return
	if part_now != &"bow":
		st_t += delta
		if part_now == &"pox":
			_pox(delta)
		else:
			_bounce(delta)
		return
	if stand != &"":
		_tower(delta)
		return
	make_way()
	var c := on_ground(crate.global_position)
	if flat(c, target) < snap and cool <= 0.0:
		_climb()
	elif flat(c, target) > 9.0 and cool <= 0.0:
		pony_act(&"shake")
		fail()


func can_act() -> bool:
	if not _set_up:
		return false
	if part_now == &"pox":
		return _plate_by_you() >= 0
	return part_now == &"bow" and stand == &"" and cool <= 0.0 and player != null and flat(player.global_position, crate.global_position) < 1.7


func act() -> void:
	if part_now == &"pox":
		_spin(_plate_by_you())
		return
	_slide(_flat_dir(crate.global_position - player.global_position))


func reset_round() -> void:
	if part_now != &"bow" or stand != &"":
		return
	crate.global_position = crate_home + Vector3(0, 0.4, 0)
	cool = 0.3


func make_easier() -> void:
	if part_now != &"bow":
		return  # (`eased`: plates run longer, she hangs in the air longer.)
	snap = 1.5
	shove = 1.6
	ring.scale = Vector3(1.5, 1.0, 1.5)
	unruly *= 0.6


func act_word() -> String:
	return "Spin" if part_now == &"pox" else "Push"


func count() -> String:
	match part_now:
		&"bounce":
			return "%d/%d" % [mini(bounces, bounce_need), bounce_need]
		&"pox":
			return "%d/%d" % [plates.filter(func(q: Dictionary) -> bool: return float(q.k) > 0.3).size(), plates.size()] if st != &"truth" and not plates.is_empty() else ""
	return ""


func task() -> String:
	if part_now == &"pox":
		return "Listen to her" if st == &"truth" else "Spin every plate with E"
	if part_now == &"bounce":
		return "Run under her as she falls"
	return "Push crate into the ring: E" if stand == &"" else "Stand under the leaning side"


func bot(want_win: bool) -> Dictionary:
	if not _set_up:
		return {}
	if part_now == &"pox":
		return _bot_pox(want_win)
	if part_now == &"bounce":
		return _bot_bounce(want_win)
	if stand != &"":
		# Under the side it leans to, and out to the other before it goes that way.
		# (Between, she stands out in front of it, touching nothing.)
		var going := lean + 0.8 * lean_v
		var x := signf(going) if absf(going) > 0.08 else 0.0
		if not want_win:
			x = 5.0
		var out := _flat_dir(target - tree)
		return {"to": target + lean_way * x + out * 1.2, "eyes": target - out * 0.3 + Vector3(0, 1.6, 0)}
	var c := crate.global_position
	var aim := target if want_win else c + (c - target)
	# As a player lines it up: roughly, up to 30 degrees out, not to the hair.
	var off := sin(c.x * 12.9 + c.z * 78.2) * 0.52 if want_win else 0.0
	var behind := on_ground(c - _flat_dir(aim - c).rotated(Vector3.UP, off) * 1.15)
	var there := flat(player.global_position, behind) < 0.35
	return {"to": behind, "act": there and cool <= 0.0 and phase == &"play" and Engine.get_process_frames() % 2 == 0}


# --- pieces ---------------------------------------------------------------------------

func _flat_dir(v: Vector3) -> Vector3:
	v.y = 0.0
	return v.normalized() if v.length() > 0.01 else Vector3.FORWARD


## The way from the target out past `p` (where to stand to push `p` toward the target).
func _away(p: Vector3) -> Vector3:
	return _flat_dir(p - target)


## A SHOVE THAT MEANS WHAT YOU MEANT (playtest 2026-12-21 N44, "apple bloom impossible???"):
## every shove was the same 1.1 m dead away from you, so near the ring the crate hopped over it
## and back for good. Pushed roughly at the ring (within AIM_HELP) it turns toward it, and it
## never slides past. Pushed any other way it goes where you pushed it.
const AIM_HELP := 0.7


func _slide(dir: Vector3) -> void:
	cool = 0.35
	var from := crate.global_position
	var way := target - from
	way.y = 0.0
	var step_m := shove
	if way.length() > 0.05 and dir.angle_to(way.normalized()) < AIM_HELP:
		dir = dir.slerp(way.normalized(), 0.75).normalized()
		step_m = minf(shove, way.length())
	var to := from + dir * step_m
	to.y = ground(to.x, to.z) + 0.4
	var tw := crate.create_tween()
	tw.tween_property(crate, "global_position", to, 0.25).set_ease(Tween.EASE_OUT)
	sound(&"hoof_wood", crate.global_position)


## The crate is under the branch: up she bounds, a hoof to the bow, and it springs away.
func _climb() -> void:
	crate.global_position = target + Vector3(0, 0.4, 0)
	for d: Node in crate.find_children("*", "Decal", true, false):
		(d as Decal).visible = false
	ring.visible = false
	sound(&"sparkle", target)
	burst(target + Vector3(0, 0.8, 0), Color(1.0, 0.85, 0.3), 8, 0.05)
	tower = [crate]
	stand = &"up"
	stand_t = 0.0
	_jump_from = pony.global_position


var _jump_from := Vector3.ZERO


func _top() -> Vector3:
	return _crate_at(tower.size()) - Vector3(0, CRATE_H * 0.5, 0)


## The middle of crate `i`, the tower bending more the higher it goes.
func _crate_at(i: int) -> Vector3:
	var h := (float(i) + 0.5) * CRATE_H
	return target + lean_way * lean * pow(float(i), 1.25) * 0.62 + Vector3(0, h, 0)


## The whole of the tower and her on it, from far enough back: her head was out of the picture.
func play_shot() -> Array:
	if stand == &"" and part_now == &"bow":
		return LookHere.opening(self, target)
	if part_now != &"bow":
		return []
	var mid := target + Vector3(0, 2.1, 0)
	var pts: Array[Vector3] = [mid]
	for x: float in [-1.7, 1.7]:
		for y: float in [-1.4, 0.2, 1.4]:
			pts.append(mid + lean_way * x + Vector3(0, y, 0))
	var at := seen_from(mid, _flat_dir(target - tree), pts, [7.5, 6.3, 5.4], [0.1], [0.0, 0.3, -0.3, 0.6, -0.6, 0.9, -0.9, PI, 2.6, -2.6])
	return [at, mid] if at != Vector3.INF else []


func _put_tower() -> void:
	for i in tower.size():
		var c := tower[i]
		var squash := 1.0
		if i == tower.size() - 1 and _pop_t < 0.35:
			squash = 1.0 + 0.25 * sin(_pop_t / 0.35 * PI)
		c.global_position = _crate_at(i)
		c.global_basis = Basis(_axis(), lean * (0.25 + 0.2 * i)) * Basis.looking_at(_flat_dir(tree - target), Vector3.UP) * Basis.from_scale(Vector3(squash, 2.0 - squash, squash))


func _axis() -> Vector3:
	return Vector3.UP.cross(lean_way).normalized()


## She is where you put her: on top of it.
func _hold_her(at: Vector3) -> void:
	pony.global_position = at
	if "velocity" in pony:
		pony.set(&"velocity", Vector3.ZERO)


func _tower(delta: float) -> void:
	stand_t += delta
	_pop_t += delta
	match stand:
		&"up":
			# From the grass onto the top of it.
			var k := clampf(stand_t / 0.45, 0.0, 1.0)
			_hold_her(_jump_from.lerp(_top(), k) + Vector3(0, sin(k * PI) * 0.8, 0))
			if stand_t - delta <= 0.0:
				pony_act(&"hop")
			if k >= 1.0 and bow.global_position.distance_to(_bow_to) > 0.3 and stand_t > 0.6:
				# Got it! ...No.
				pony_act(&"rear")
				sound(&"scoop_pop", bow.global_position)
				burst(bow.global_position, BOW, 8, 0.05)
				var tw := bow.create_tween()
				tw.tween_property(bow, "global_position", _bow_to + Vector3(0, 0.7, 0), 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
				tw.tween_property(bow, "global_position", _bow_to, 0.2)
				say("Higher! Granny says Ah bounce!")
				stand = &"more"
				stand_t = 0.0
			elif k >= 1.0 and stand_t > 0.6:
				stand = &"more"
				stand_t = 0.0
		&"more":
			_put_tower()
			_hold_her(_top())
			if stand_t > 0.7:
				_another()
		&"stand":
			_balance(delta)
		&"fall":
			_falling(delta)
		&"got":
			lean = lerpf(lean, 0.0, 1.0 - exp(-6.0 * delta))
			_put_tower()
			_hold_her(_top())
			if stand_t > 0.7:
				say("Cutie Mark Crusaders, YAY!")
				pony_to(pony.global_position, 1.0)
				pony.global_position = on_ground(target + _flat_dir(target - tree) * 1.6) + Vector3(0, 0.05, 0)
				puff(pony.global_position + Vector3(0, 0.3, 0), 1.6, Color(0.95, 0.9, 0.75, 0.8))
				_what_now()


## Another crate, kicked in under her: up a storey, and it all rocks.
func _another() -> void:
	var c := model(&"crate", _crate_at(tower.size()), 1.0)
	GameProps.no_cues(c)
	tower.append(c)
	_pop_t = 0.0
	lean_v += 0.35 * (1.0 if randf() < 0.5 else -1.0)
	pony_act(&"hop")
	sound(&"hoof_wood", c.global_position)
	puff(c.global_position, 1.3, Color(0.9, 0.8, 0.6, 0.7), 0.3, 0.5)
	stand = &"stand"
	stand_t = 0.0
	steady_t = 0.0
	show_mood(&"grin", 1.5)


func _balance(delta: float) -> void:
	var off := player.global_position - target
	var x := off.dot(lean_way)
	var deep := absf(off.dot(_flat_dir(target - tree)))
	var prop := signf(x) if absf(x) > 0.45 and absf(x) < 2.3 and deep < 2.0 else 0.0
	var h := float(tower.size())
	# It wants to go over; a gust now and then; and your shoulder.
	lean_v += (unruly * (0.3 + 0.22 * h) * lean + 0.22 * sin(t * 1.3) + 0.12 * sin(t * 3.1) - 0.75 * prop) * delta
	lean_v *= exp(-1.5 * delta)
	lean += lean_v * delta
	if prop != 0.0 and signf(lean) == prop and int(t / 0.3) != int((t - delta) / 0.3):
		puff(target + lean_way * prop * 0.6 + Vector3(0, 0.6, 0), 0.6, Color(1.0, 0.95, 0.7, 0.8), 0.3, 0.4)
	_put_tower()
	_hold_her(_top())
	if absf(lean) > OVER:
		_topple()
		return
	show_mood(&"oh" if absf(lean) > STEADY else &"determined", 0.4)
	if absf(lean) < STEADY:
		steady_t += delta
	elif int(t / 0.4) != int((t - delta) / 0.4):
		sound(&"hoof_wood", _top())
	# (The bow shivers when she is nearly there.)
	bow.rotation.z = 0.25 * sin(t * 14.0) * clampf(steady_t / steady_need, 0.0, 1.0)
	if steady_t >= steady_need:
		if tower.size() < tall:
			_another()
		else:
			_got_it()


var _spins: Array[Vector3] = []


func _topple() -> void:
	stand = &"fall"
	stand_t = 0.0
	_jump_from = pony.global_position
	_spins.clear()
	for i in tower.size():
		_spins.append(Vector3(randf_range(-5, 5), randf_range(-3, 3), randf_range(-5, 5)))
	pony_act(&"startle")
	scene_cue(&"fall_whistle", -6.0)


func _falling(delta: float) -> void:
	var way := lean_way * signf(lean)
	var land := on_ground(target + way * 3.0)
	for i in tower.size():
		var c := tower[i]
		var gone := c.global_position + (way * (0.8 + 1.1 * i) - Vector3(0, 9.0 * stand_t, 0)) * delta
		if gone.y > ground(gone.x, gone.z) + 0.35:
			c.global_position = gone
			c.rotation += _spins[i] * delta
	var k := clampf(stand_t / 0.65, 0.0, 1.0)
	_hold_her(_jump_from.lerp(land, k) + Vector3(0, sin(k * PI) * 0.7, 0))
	if k >= 1.0 and stand_t - delta < 0.65:
		puff(land + Vector3(0, 0.3, 0), 2.2, Color(0.85, 0.95, 0.65, 0.9))
		scene_cue(&"rump_thud", -2.0)
		jolt(0.25)
		pony_act(&"laugh")
		fail()
	if stand_t > 1.9:
		# The crates out of the way, and from the bottom again.
		for i in range(1, tower.size()):
			puff(tower[i].global_position, 1.2, Color(0.9, 0.8, 0.6, 0.7), 0.3, 0.5)
			tower[i].queue_free()
		tower = [crate]
		lean = 0.0
		lean_v = 0.0
		_put_tower()
		_jump_from = pony.global_position
		stand = &"up"
		stand_t = 0.0


func _got_it() -> void:
	stand = &"got"
	stand_t = 0.0
	pony_act(&"rear")
	bow.reparent(pony)
	var tw := bow.create_tween()
	tw.tween_property(bow, "position", Vector3(0, 1.75, 0), 0.35)
	tw.parallel().tween_property(bow, "scale", Vector3.ONE * 0.6, 0.35)
	burst(_bow_to, BOW, 14, 0.15)
	sound(&"bloom_fanfare", _bow_to)
	show_mood(&"laugh", 1.5)


func hint_point() -> Vector3:
	return crate.global_position if part_now == &"bow" and stand == &"" and phase == &"play" else Vector3.INF


func _exit_tree() -> void:
	super()
	if is_instance_valid(pony) and _turned:
		var v := pony.get(&"visuals") as Node3D
		if v != null:
			v.rotation.x = 0.0
	if is_instance_valid(bow) and not is_ancestor_of(bow):
		bow.queue_free()


# --- after the bow ----------------------------------------------------------------------------------------

var st: StringName = &""
var st_t := 0.0
## The middle of the open ground before her tree.
var yard := Vector3.ZERO
var front := Vector3.BACK
## Her body has been turned over by us.
var _turned := false


func _go(to: StringName) -> void:
	st = to
	st_t = 0.0


func can_ask() -> bool:
	return part_now == &"bow" and super()


func stands_back() -> float:
	return 0.0 if part_now == &"bow" else (7.0 if part_now == &"pox" else 8.0)


func _what_now() -> void:
	part_now = turn_kind
	stand = &"done"
	front = _flat_dir(target - tree)
	yard = open_spot(target + front * 3.0, 2.0, 3.0)
	for i in tower.size():
		var b := tower[i]
		var tw := b.create_tween()
		tw.tween_interval(0.12 * (tower.size() - i))
		tw.tween_callback(func() -> void: puff(b.global_position, 1.3, Color(0.9, 0.8, 0.6, 0.8), 0.3, 0.5))
		tw.tween_callback(b.hide)
	ring.visible = false
	_go(&"wait")


# --- the cutie pox ----------------------------------------------------------------------------------------

const PINKISH := Color(1.0, 0.45, 0.65)
const POLE_H := 1.75
const BY := 1.35
const WARN_AT := 0.34
## {"at", "n" (plate), "pole", "k" (how much spin is left), "a", "down"}
var plates: Array[Dictionary] = []
var plates_most := 4
var seed_at := Vector3.ZERO
var seed: Node3D
var grown := 0.0
var _next_plate := 1.0
var _hoop: MeshInstance3D
var _pops := 0
var _rattle := 0.0
var _clear_run := true


## A stick, whittled: not a tube.
func _stick(at: Vector3) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	var m := MeshInstance3D.new()
	var st_ := SurfaceTool.new()
	st_.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES := 6
	var rings := [[0.0, 0.07], [0.5, 0.055], [1.1, 0.06], [1.5, 0.04], [POLE_H, 0.022]]
	for i in rings.size() - 1:
		for k in SIDES:
			var a := TAU * k / SIDES
			var b := TAU * (k + 1) / SIDES
			var bend := func(h: float) -> Vector3: return Vector3(0.035 * sin(h * 2.6), h, 0.025 * sin(h * 3.7))
			var p := [Vector3(cos(a), 0, sin(a)) * rings[i][1] + bend.call(rings[i][0]), Vector3(cos(b), 0, sin(b)) * rings[i][1] + bend.call(rings[i][0]),
				Vector3(cos(b), 0, sin(b)) * rings[i + 1][1] + bend.call(rings[i + 1][0]), Vector3(cos(a), 0, sin(a)) * rings[i + 1][1] + bend.call(rings[i + 1][0])]
			for q: int in [0, 2, 1, 0, 3, 2]:
				st_.add_vertex(p[q])
	st_.generate_normals()
	m.mesh = st_.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.86, 0.68, 0.42)
	mat.roughness = 1.0
	m.material_override = mat
	n.add_child(m)
	n.global_position = at
	return n


## A mark she never had, with a pop.
func _pop_mark(words: String) -> void:
	_pops += 1
	var at := pony.global_position + Vector3(0, 0.8, 0) + front.cross(Vector3.UP) * 0.4
	burst(at, Color.from_hsv(fmod(0.13 * _pops, 1.0), 0.55, 1.0), 9, 0.06)
	scene_cue(&"pop_up", -4.0, 1.0 + 0.1 * _pops)
	pony_act(&"startle" if _pops % 2 == 1 else &"hop")
	if words != "":
		say(words)


func _pox(delta: float) -> void:
	if _hoop != null:
		# Round her middle, and round, and never quite level.
		_hoop.global_position = pony.global_position + Vector3(0, 0.62 + 0.06 * sin(t * 8.0), 0)
		_hoop.global_basis = Basis(Vector3(sin(t * 8.0), 0, cos(t * 8.0)).normalized(), 0.22) * Basis(Vector3.UP, t * 9.0)
		var v := pony.get(&"visuals") as Node3D
		if v != null:
			v.position.x = 0.07 * sin(t * 8.0)
			v.position.z = 0.07 * cos(t * 8.0)
	match st:
		&"wait":
			if st_t > 0.7 and _hoop == null:
				plates_most = by_tier(4, 5, 5)
				pony_to(yard, 4.5)
				_pop_mark("Huh? Where'd THAT come from?")
				_hoop = MeshInstance3D.new()
				var torus := TorusMesh.new()
				torus.inner_radius = 0.72
				torus.outer_radius = 0.79
				torus.rings = 28
				torus.ring_segments = 6
				_hoop.mesh = torus
				var gold := StandardMaterial3D.new()
				gold.albedo_color = Color(1.0, 0.82, 0.3)
				gold.emission_enabled = true
				gold.emission = Color(0.9, 0.6, 0.15)
				gold.emission_energy_multiplier = 0.35
				gold.roughness = 0.35
				_hoop.material_override = gold
				_hoop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(_hoop)
				show_mood(&"oh", 2.0)
			if st_t > 2.2:
				seed_at = on_ground(yard + front * 1.6)
				seed = model(&"flower", seed_at, 0.05)
				_go(&"spin")
				_another_plate()
				say("Ah can't stop! PLATES?!")
		&"spin":
			_spinning(delta)
		&"truth":
			_truth(delta)


## All round her, never two together.
func _another_plate() -> void:
	var i := plates.size()
	var a: float = [0.55, 2.6, 4.2, 1.6, 5.4][i]
	var at := open_spot(yard + front.rotated(Vector3.UP, a) * 3.9, 0.7, 2.0)
	var pole := _stick(at)
	var n := model(&"so_plate", at + Vector3(0, POLE_H + 2.5, 0), 1.35)
	n.create_tween().tween_property(n, "global_position:y", at.y + POLE_H, 0.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	var cue := ground_cue(at, PINKISH, 1.0, 1.4)
	plates.append({"at": at, "n": n, "pole": pole, "k": 1.0, "a": 0.0, "down": -0.4, "cue": cue})
	puff(at + Vector3(0, 0.3, 0), 1.0, Color(1, 1, 1, 0.8))


func _plate_by_you() -> int:
	var best := -1
	var near := BY
	if part_now != &"pox" or st != &"spin":
		return -1
	for i in plates.size():
		var d := flat(player.global_position, plates[i].at)
		if d < near and float(plates[i].k) < 0.8 and float(plates[i].down) <= 0.0:
			near = d
			best = i
	return best


func _spin(i: int) -> void:
	if i < 0:
		return
	plates[i].k = 1.0
	scene_cue(&"spin_swish", -5.0, 1.1 + 0.08 * i)
	glint((plates[i].at as Vector3) + Vector3(0, POLE_H + 0.4, 0), Color(1.0, 0.9, 0.5))
	pony_act(&"hop")
	if player.has_method("play_once"):
		player.call("play_once", &"rear")


func _spinning(delta: float) -> void:
	if not pony.call("is_dashing"):
		if flat(pony.global_position, yard) > 0.6:
			pony_to(yard, 4.0)
		else:
			pony_face(player.global_position)
	_next_plate -= delta
	if _next_plate <= 0.0 and plates.size() < plates_most:
		_next_plate = 3.4
		_another_plate()
		_pop_mark(["", "", "Ooh la la! ...What's that mean?", "Zut alors!", "Why am Ah LION TAMING?"][plates.size() - 1])
	var worst := 1.0
	_rattle -= delta
	for i in plates.size():
		var q := plates[i]
		var at: Vector3 = q.at
		var n: Node3D = q.n
		var cue := q.cue as Decal
		if float(q.down) > 0.0:
			# On the grass, in pieces; and here comes another.
			q.down = float(q.down) - delta
			if float(q.down) <= 0.0:
				n.visible = true
				n.global_position = at + Vector3(0, POLE_H, 0)
				q.k = 0.9
				scene_cue(&"pop_up", -10.0, 1.4)
			continue
		if float(q.down) < 0.0:
			q.down = minf(0.0, float(q.down) + delta)
			continue
		q.k = float(q.k) - delta / (by_tier(10.5, 9.2, 8.0) * (1.4 if eased else 1.0))
		var k := maxf(float(q.k), 0.0)
		worst = minf(worst, k)
		q.a = float(q.a) + delta * (3.0 + 16.0 * k)
		var tip := 0.05 + 0.5 * (1.0 - k) * (1.0 - k)
		var lean := Vector3(sin(float(q.a) * 0.45), 0, cos(float(q.a) * 0.45))
		n.global_basis = (Basis(lean, tip) * Basis(Vector3.UP, float(q.a))).scaled(Vector3.ONE * 1.35)
		n.global_position = at + Vector3(0.12 * (1.0 - k) * sin(t * 9.0), POLE_H, 0)
		(q.pole as Node3D).rotation.z = 0.06 * (1.0 - k) * sin(t * 9.0)
		var bad := k < WARN_AT
		cue.visible = k < 0.8
		GroundCueScript.set_color(cue, Color(1.0, 0.25, 0.25) if bad else Color(1.0, 0.85, 0.35))
		cue.emission_energy = 1.2 + (2.4 * absf(sin(t * 9.0)) if bad else 0.0)
		if bad and _rattle <= 0.0:
			_rattle = 0.5
			scene_cue(&"tw_wiggle", -12.0, 1.5)
			glint(at + Vector3(0, POLE_H + 0.5, 0), Color(1.0, 0.4, 0.4))
		if k <= 0.0:
			_falls(q)
			return
	# The seeds come up while every plate is.
	if plates.size() >= 2:
		grown = minf(1.0, grown + delta / by_tier(19.0, 22.0, 25.0))
	seed.scale = Vector3.ONE * lerpf(0.15, 1.5, grown)
	seed.global_position = seed_at + Vector3(0, 0.6 * seed.scale.x + 0.02, 0)
	seed.rotation.z = 0.1 * sin(t * 2.0)
	if int(grown * 6.0) != int((grown - delta / 25.0) * 6.0):
		glint(seed_at + Vector3(0, 1.0 + grown, 0), Color(0.6, 1.0, 0.6))
	if grown >= 1.0:
		for q in plates:
			(q.cue as Node3D).visible = false
		_go(&"truth")


func _falls(q: Dictionary) -> void:
	var n: Node3D = q.n
	n.visible = false
	q.down = 1.5
	_clear_run = false
	var at: Vector3 = q.at
	for i in 5:
		var bit := model(&"so_plate", at + Vector3(0, 0.5, 0), 0.4)
		var to := on_ground(at + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1))) + Vector3(0, 0.06, 0)
		var tw := bit.create_tween()
		tw.tween_property(bit, "global_position", at.lerp(to, 0.5) + Vector3(0, 0.9, 0), 0.16)
		tw.tween_property(bit, "global_position", to, 0.2)
		tw.tween_interval(0.8)
		tw.tween_property(bit, "scale", Vector3.ZERO, 0.2)
		tw.tween_callback(bit.queue_free)
	scene_cue(&"tw_china", -4.0)
	jolt(0.08)
	grown = maxf(0.0, grown - 0.12)
	if misses < 2:
		say("That was Granny's GOOD plate!")
	fail()


var _told := 0


func _truth(delta: float) -> void:
	for q in plates:
		if float(q.down) > 0.0:
			continue
		q.a = float(q.a) + delta * 12.0
		if _told < 3:
			(q.n as Node3D).global_basis = Basis(Vector3.UP, float(q.a)).scaled(Vector3.ONE * 1.35)
	if _told == 0:
		_told = 1
		pony_face(player.global_position)
		show_mood(&"shy", 2.0)
		say("Okay! It was the POTION!")
	elif _told == 1 and st_t > 1.5:
		_told = 2
		# Up it comes, all at once.
		scene_cue(&"g3_bless", -2.0, 1.2)
		burst(seed_at + Vector3(0, 1.4, 0), Color(0.7, 1.0, 0.7), 16, 0.12)
		seed.create_tween().tween_property(seed, "scale", Vector3.ONE * 2.2, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	elif _told == 2 and st_t > 2.3:
		_told = 3
		_hoop.queue_free()
		_hoop = null
		_still()
		show_mood(&"happy", 3.0)
		for i in _pops:
			puff(pony.global_position + Vector3(randf_range(-0.5, 0.5), 0.8, randf_range(-0.5, 0.5)), 0.7, Color.from_hsv(fmod(0.13 * i, 1.0), 0.5, 1.0, 0.9))
		seed.visible = false
		# And the plates? If you never lost one they come down in a stack. If you did, they are in a mood.
		for i in plates.size():
			var n: Node3D = plates[i].n
			n.visible = true
			n.basis = Basis.from_scale(Vector3.ONE * 1.35)
			var to := on_ground(yard - front * 1.2) + Vector3(0, 0.05 + 0.1 * i, 0)
			var tw := n.create_tween()
			tw.tween_interval(0.16 * i)
			if _clear_run:
				tw.tween_property(n, "global_position", n.global_position.lerp(to, 0.5) + Vector3(0, 1.2, 0), 0.2)
				tw.tween_property(n, "global_position", to, 0.2)
				tw.tween_callback(func() -> void: sound(StringName("dig_gem_%d" % (i + 3)), to))
			else:
				tw.tween_property(n, "global_position:y", (plates[i].at as Vector3).y + 0.05, 0.25).set_ease(Tween.EASE_IN)
				tw.tween_callback(func() -> void:
					scene_cue(&"tw_china", -7.0, 1.0 + 0.08 * i)
					n.hide())
	elif _told == 3 and st_t > 3.7:
		_told = 4
		say("Not ONE broke! Granny'll faint!" if _clear_run else "...Ah'll get the broom.")
		pony_act(&"hop" if _clear_run else &"sad")
	elif _told == 4 and st_t > 5.2:
		win()


func _still() -> void:
	var v := pony.get(&"visuals") as Node3D
	if v != null:
		v.position.x = 0.0
		v.position.z = 0.0


func _bot_pox(want_win: bool) -> Dictionary:
	if st != &"spin":
		return {"to": Vector3.INF}
	if not want_win:
		return {"to": yard + front * 6.0}
	var best := -1
	var least := 0.8
	for i in plates.size():
		if float(plates[i].down) <= 0.0 and float(plates[i].k) < least:
			least = plates[i].k
			best = i
	if best < 0:
		return {"to": Vector3.INF}
	var at: Vector3 = plates[best].at
	var on := at + _flat_dir(player.global_position - at) * 0.8
	return {"to": on, "act": _plate_by_you() == best and Engine.get_process_frames() % 2 == 0, "eyes": at + Vector3(0, POLE_H, 0)}


# --- granny says ah bounce --------------------------------------------------------------------------------

const BACK_UP := 1.25
const HIT := 1.3
var bounces := 0
var bounce_need := 8
var _b_from := Vector3.ZERO
var _b_to := Vector3.ZERO
var _b_secs := 1.6
var _b_h := 3.0
var _b_cue: Node3D
var _hen: Node3D
var _hen_t := 0.0
var _hen_from := Vector3.ZERO
var _hen_to := Vector3.ZERO
var _loot: Array[Node3D] = []


func _bounce(delta: float) -> void:
	_hen_too(delta)
	for i in _loot.size():
		_loot[i].rotation.y += delta * 2.0
	match st:
		&"wait":
			if st_t > 0.6 and _b_cue == null:
				bounce_need = by_tier(7, 8, 9)
				# Back up on the bough, and off it.
				var up := on_ground(tree) + front * 1.9 + Vector3(0, 2.6, 0)
				puff(pony.global_position + Vector3(0, 0.6, 0), 1.5, Color(1, 1, 1, 0.8))
				_b_from = up
				_hold_her(up)
				pony_act(&"hop")
				say("Granny's right! Ah DO bounce!")
				_b_cue = drop_cue(yard, true, HIT)
				_b_cue.visible = false
			if _b_cue != null:
				_hold_her(_b_from)
				pony_face(player.global_position)
			if st_t > 2.2:
				say("Catch me on your back!")
				_b_to = yard
				_leap(by_tier(2.3, 2.1, 1.9), 1.0)
		&"air":
			var k := clampf(st_t / _b_secs, 0.0, 1.0)
			var arc := 4.0 * k * (1.0 - k) * _b_h
			_hold_her(_b_from.lerp(_b_to + Vector3(0, BACK_UP, 0), k) + Vector3(0, arc, 0))
			_turn_over(TAU * k * (1.0 if bounces % 3 != 2 else 2.0))
			drop_fill(_b_cue, k)
			if k >= 1.0:
				_comes_down()
		&"flop":
			_turn_over(0.0)
			if st_t > 1.4:
				# On to your back again, if you are there; else from the grass.
				_b_from = pony.global_position
				var away := _flat_dir(player.global_position - yard)
				_b_to = on_ground(yard + away * minf(flat(player.global_position, yard), 2.0))
				_leap(by_tier(1.9, 1.75, 1.6), 1.6)
		&"last":
			_last_one()


func _turn_over(a: float) -> void:
	var v := pony.get(&"visuals") as Node3D
	if v != null:
		v.rotation.x = a
		_turned = true


func _leap(secs: float, high: float) -> void:
	_b_secs = secs * (1.2 if eased else 1.0)
	_b_h = high
	_b_cue.visible = true
	_b_cue.global_position = on_ground(_b_to)
	drop_fill(_b_cue, 0.0)
	_go(&"air")


func _comes_down() -> void:
	var here := on_ground(_b_to)
	if flat(player.global_position, here) > HIT or up_by() > 1.0:
		_hold_her(here)
		_turn_over(0.0)
		_b_cue.visible = false
		scene_cue(&"rump_thud", -2.0)
		puff(here + Vector3(0, 0.3, 0), 2.0, Color(0.85, 0.95, 0.65, 0.9))
		jolt(0.15)
		pony_act(&"laugh")
		bounces = maxi(0, bounces - 1)
		if misses < 2:
			say("Ha! Missed me! Again!")
		_go(&"flop")
		fail()
		return
	bounces += 1
	scene_cue(&"pinkie_boing", -4.0, 0.9 + 0.05 * bounces)
	sound(StringName("dig_gem_%d" % clampi(bounces, 1, 9)), here)
	jolt(0.05)
	if player.has_method("play_once"):
		player.call("play_once", &"cower")
	puff(player.global_position + Vector3(0, BACK_UP, 0), 0.9, Color(1, 1, 1, 0.8), 0.2, 0.3)
	_pick_apple()
	_b_from = here + Vector3(0, BACK_UP, 0)
	if bounces >= bounce_need:
		# The big one. She is gone for a while.
		_b_to = on_ground(yard)
		_b_cue.visible = false
		_turn_over(0.0)
		pony_act(&"startle")
		scene_cue(&"fall_whistle", -6.0, 1.6)
		sound(&"boom_launch", here)
		_go(&"last")
		return
	if bounces == 3:
		_hen_joins()
	var secs: float = by_tier(1.95, 1.75, 1.58)
	var far := randf_range(1.9, 2.5 + 0.12 * bounces)
	var way := front.rotated(Vector3.UP, randf() * TAU)
	var to := here + way * far
	if flat(to, yard) > 3.4:
		to = here + _flat_dir(yard - here).rotated(Vector3.UP, randf_range(-0.7, 0.7)) * far
	_b_to = open_spot(to, 0.6, 1.5)
	if bounces == 1:
		say("YEEHAW!")
	_leap(secs + 0.5 * turn_secs(_b_to), 2.2 + 0.18 * bounces)


## Each time, she comes down with one more apple than she went up with.
func _pick_apple() -> void:
	var i := _loot.size()
	var a := model(&"apple", pony.global_position + Vector3(0, 1.0, 0), 0.9)
	tint(a, Color(0.93, 0.16, 0.13))
	var row := on_ground(yard - front * 3.2 + front.cross(Vector3.UP) * (0.45 * (i - bounce_need * 0.5))) + Vector3(0, 0.2, 0)
	var tw := a.create_tween()
	tw.tween_property(a, "global_position", a.global_position.lerp(row, 0.5) + Vector3(0, 1.6, 0), 0.25).set_ease(Tween.EASE_OUT)
	tw.tween_property(a, "global_position", row, 0.25).set_ease(Tween.EASE_IN)
	_loot.append(a)


func _hen_joins() -> void:
	_hen = (load("res://encounters/critters.gd") as GDScript).call("chicken")
	add_child(_hen)
	_hen.scale = Vector3.ONE * 1.2
	_hen_from = on_ground(yard - front * 4.0)
	_hen_to = _hen_from
	_hen_t = 1.0
	scene_cue(&"cluck", -4.0)


## She does it off the ground, half a beat behind, and is much better at it.
func _hen_too(delta: float) -> void:
	if _hen == null:
		return
	_hen_t += delta / 0.8
	if _hen_t >= 1.0:
		_hen_t = 0.0
		_hen_from = _hen_to
		var behind := player.global_position + _flat_dir(yard - player.global_position).rotated(Vector3.UP, 1.1) * 1.5
		_hen_to = on_ground(_hen_from.move_toward(behind, 2.4))
		_hen.look_at(_hen.global_position + _flat_dir(_hen_to - _hen_from + front * 0.01), Vector3.UP)
	_hen.global_position = _hen_from.lerp(_hen_to, _hen_t) + Vector3(0, sin(_hen_t * PI) * (1.1 + 0.1 * bounces), 0)


## Up out of the picture; the shadow; and there she is, and not alone.
func _last_one() -> void:
	const UP := 0.9
	const GONE := 2.4
	if st_t < UP:
		_hold_her(_b_from + Vector3(0, 26.0 * pow(st_t / UP, 1.3), 0))
		_turn_over(0.0)
		return
	if _told == 0:
		_told = 1
		_b_cue.visible = true
		_b_cue.global_position = on_ground(_b_to)
	drop_fill(_b_cue, clampf((st_t - UP) / GONE, 0.0, 1.0))
	if st_t < UP + GONE - 0.7:
		_hold_her(_b_from + Vector3(0, 26.0, 0))
		return
	var k := clampf((st_t - UP - GONE + 0.7) / 0.7, 0.0, 1.0)
	var you := player.global_position
	var there := flat(you, _b_to) < HIT * 1.15
	var on := (you if there and k > 0.5 else _b_to) + Vector3(0, BACK_UP, 0)
	if k < 1.0:
		_hold_her(on + Vector3(0, 22.0 * (1.0 - k), 0))
		return
	if _told == 1:
		_b_cue.visible = false
		if not there:
			_told = 0
			_hold_her(on_ground(_b_to))
			scene_cue(&"rump_thud", 0.0)
			puff(_b_to + Vector3(0, 0.3, 0), 2.4, Color(0.85, 0.95, 0.65, 0.9))
			jolt(0.25)
			pony_act(&"laugh")
			say("...Ah saw Cloudsdale!")
			bounces -= 1
			_go(&"flop")
			fail()
			return
		_told = 2
		scene_cue(&"cc_poomf", -2.0)
		jolt(0.2)
		pony_act(&"hop")
		burst(on, Color(1.0, 0.9, 0.5), 14, 0.0)
		for a in _loot:
			if not is_instance_valid(a):
				continue
			var y := a.global_position.y
			var tw := a.create_tween()
			tw.tween_property(a, "global_position:y", y + 0.9, 0.2).set_ease(Tween.EASE_OUT)
			tw.tween_property(a, "global_position:y", y, 0.2).set_ease(Tween.EASE_IN)
		# A cloud has come down with her. It stays a moment.
		var cl := model(&"cc_puff", on + Vector3(0, 0.1, 0), 1.6)
		var ct := cl.create_tween()
		ct.tween_interval(1.4)
		ct.tween_property(cl, "scale", Vector3.ZERO, 0.4)
		ct.tween_callback(cl.queue_free)
	# On your back she stays, wherever you go.
	_hold_her(you + Vector3(0, BACK_UP, 0))
	if _told == 2 and st_t > UP + GONE + 0.8:
		_told = 3
		say("Ah brung you a cloud!" if misses < 2 else "Ouch. AGAIN! AGAIN!")
	if _told == 3 and st_t > UP + GONE + 2.3:
		_told = 4
		_hold_her(on_ground(you + front * 1.4))
		win()


func _bot_bounce(want_win: bool) -> Dictionary:
	if st == &"air" or st == &"last" and _told < 2:
		return {"to": _b_to if want_win else yard + front * 7.0, "eyes": pony.global_position}
	return {"to": Vector3.INF}
