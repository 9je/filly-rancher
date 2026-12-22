extends "res://char_games/char_game.gd"
## APPLE BLOOM: her big pink bow blew up onto a branch and she is too little to reach it.
## SHOW: she hops under the branch (not even close), then butts the crate one shove toward it.
##   1. THE CRATE: E by it shoves it a step away from you; get it into the ring under the branch.
##      Shove it off into the long grass and it is fetched back (a soft miss).
##   2. HIGHER: up she goes, gets a hoof to it, and it springs up to the next branch. So she needs
##      another crate. And another. The tower leans: get under the side it is leaning to and it comes
##      back up; stay there and it goes over the other way. Hold her steady and she reaches it. Let
##      it go and down it all comes, and she lands on her head, delighted, and starts again.
## (2026-12-22: it was the one crate and no more.)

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
var steady_need := 3.0
var tall := 4
var stand: StringName = &""
var stand_t := 0.0
var unruly := 1.0
var _bow_to := Vector3.ZERO
var _pop_t := 9.0


var _set_up := false


func begin() -> void:
	pass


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
	tall = by_tier(4, 4, 5)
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


func step(delta: float, _dist: float) -> void:
	cool = maxf(0.0, cool - delta)
	if pony != null and stand == &"" and not pony.call("is_dashing"):
		pony_face(crate.global_position)
	if done:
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
	return stand == &"" and cool <= 0.0 and player != null and flat(player.global_position, crate.global_position) < 1.7


func act() -> void:
	_slide(_flat_dir(crate.global_position - player.global_position))


func reset_round() -> void:
	if stand != &"":
		return
	crate.global_position = crate_home + Vector3(0, 0.4, 0)
	cool = 0.3


func make_easier() -> void:
	snap = 1.5
	shove = 1.6
	ring.scale = Vector3(1.5, 1.0, 1.5)
	unruly *= 0.6


func bot(want_win: bool) -> Dictionary:
	if not _set_up:
		return {}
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
var _view := Vector3.INF


func play_shot() -> Array:
	if stand == &"":
		return []
	var mid := target + Vector3(0, 2.1, 0)
	if _view == Vector3.INF:
		_view = Vector3.ZERO
		var out := _flat_dir(target - tree)
		for far: float in [7.5, 6.3, 5.2]:
			for turn: float in [0.0, 0.3, -0.3, 0.6, -0.6, 0.9, -0.9, PI, 2.6, -2.6]:
				var p := target + out.rotated(Vector3.UP, turn) * far + Vector3(0, 2.2, 0)
				if _view == Vector3.ZERO and _lens_sees(p, mid):
					_view = p
	return [_view, mid] if _view != Vector3.ZERO else []


## Room for the lens there, and nothing standing across any of the picture (an arch it looked
## straight through, reel 2026-12-22).
func _lens_sees(p: Vector3, mid: Vector3) -> bool:
	if under_tree(p, 2.6) or not _lens_room(p, mid):
		return false
	for s: float in [-1.7, 1.7]:
		for y: float in [-1.4, 0.2, 1.4]:
			if not _lens_room(p, mid + lean_way * s + Vector3(0, y, 0)):
				return false
	# (The garden arch has nothing solid in it: what is DRAWN between here and there.)
	for id in RenderingServer.instances_cull_ray(p, mid, get_world_3d().scenario):
		var o := instance_from_id(id) as GeometryInstance3D
		if o == null or is_ancestor_of(o) or player.is_ancestor_of(o) or pony.is_ancestor_of(o):
			continue
		var many := (o as MultiMeshInstance3D).multimesh if o is MultiMeshInstance3D else null
		for i in mini(many.instance_count, 300) if many != null else 1:
			var box := o.global_transform * o.get_aabb()
			if many != null:
				box = o.global_transform * many.get_instance_transform(i) * many.mesh.get_aabb()
			if box.get_longest_axis_size() < 7.0 and box.size.y > 1.2 and box.intersects_segment(p, mid) != null:
				return false
	return true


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
				win()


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
	return crate.global_position if stand == &"" and phase == &"play" else Vector3.INF


func _exit_tree() -> void:
	super()
	if is_instance_valid(bow) and not is_ancestor_of(bow):
		bow.queue_free()
