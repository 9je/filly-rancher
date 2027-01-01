extends "res://char_games/char_game.gd"
## APPLEJACK: APPLEBUCK SEASON, all by herself. She kicks the tree in a steady beat, the apples come down one after
## another in a line that sweeps across the grass, and you gallop along under it with her two baskets on your back.
## 1. CATCH, THEN TIP. The baskets hold only so many. Full, she stops kicking, what is in the air comes down, and the tub
##    calls for them: her dinner bell, light, an arrow, sparks from your back to it, and her pointing. Over it hang as many
##    apples as it wants, dark till they are in. Run up to it and the baskets tip. The brown one with the worm tips HALF
##    of what you carry (soft fail).
## 2. One tub full, and she drops off in the middle of a kick, standing up. The tree is yours: E at the trunk and YOU buck it,
##    and then it is run, for they are your apples coming down. The one that lands on her head wakes her.
## 3. Two tubs full, and one of two things (turn_kind): she kicks the wrong thing, the full tub goes over the moon and all of it
##    comes down again (the tub on her head); or a row of rabbits has been watching that tub for some time.
## 4. THE LAST TREE: she looks at it, it goes quiet, and she gives it all she has. Every leaf and every apple goes up; it rains
##    apples; the heap on your back is a tower, and it leans when you turn. Walk it to her cup. The tree is stone dead.
## ONE THING AT A TIME (owner, 2026-12-26: "lot was happening and ... depoting wasn't clear"; filmed: two tubs and the cup
## stood lit from the start in the same yellow as the rings the apples fall in, and she kicked on over full baskets): the
## second tub comes out when she has dropped off, the cup when there is a tower for it, the gold apple when the line is
## down, and nothing falls while a tub calls.
## By chance: what goes wrong, where the tubs and the cup stand, how the lines run.
## No jump, no timing: running, one button in the middle.
##
## THE SHOW ("Applebuck Season", mlp.fandom.com/wiki/Applebuck_Season/Gallery, looked at 2026-12-25): a wide heart of a tree
## alone on a hill, a ring of low yellow slatted bushel tubs with two hoops under the trunk, some heaped; Applejack with her hind
## hooves on the bark and her eyes shut; asleep on her feet, snoring; the kick that misses, the one that gets the tub, the apple on
## the head; two round woven baskets either side of her, red apples and a few green ones, "How do ya like them apples?"; the last
## tree black and bare as a hand ("you're beating a dead..." "tree"); a gold cup with curling handles she makes faces in; a black
## rabbit who only looks at you, and then all the others; Pinkie with a red and white box of popcorn at the stampede.
## Ours: the tub on her head, what the cup is good for, who has the popcorn.

const LookHere := preload("res://world/look_here.gd")
const BuckPoseScript := preload("res://encounters/buck_pose.gd")
const SmashScript := preload("res://world/smash.gd")
const CrittersScript := preload("res://encounters/critters.gd")
const MenuStyleScript := preload("res://ui/menu_style.gd")
const GOLD := Color(1.0, 0.8, 0.12)
const RED := Color(0.93, 0.13, 0.12)
## An apple that is not in yet.
const DARK := Color(0.24, 0.2, 0.3)
const ROT := Color(0.62, 0.35, 0.72)
## The lines sweep this far to each side of the middle, so the tree stays in front of you.
const WIDE := 3.5
const RIM := 1.62
const DEMO_FLY := 1.25
## Near enough to a tub to tip into it.
const TIP := 1.75
## Where her hooves are from the middle of the trunk.
const STAND := 1.5
const CROWN_Y := 3.3

## row, doze, turn (it goes wrong), last (she winds up), rain, carry
var st: StringName = &"row"
var st_t := 0.0
var beat := 0.62
var flight := 1.6
var reach := 1.0
## All you have caught (her face goes by it: char_game.gd TALLIES).
var got := 0
## In your baskets now, and what they hold.
var load := 0
var hold := 7
var turn_kind: StringName = &"tub"
static var _last_turn := -1
var c := Vector3.ZERO
## From the tree to the middle.
var out := Vector3.FORWARD
var side := Vector3.RIGHT
var tree := Vector3.ZERO
var stand := Vector3.ZERO
var trunk: Node3D
var crown: Node3D
var fruit: Node3D
var basket: Node3D
## Whose back it is on (null while it is in the air).
var wearer: Node3D
var heaps: Array[Node3D] = []
var tower: Array[Node3D] = []
## The three to fill: {"node", "heap", "at", "need", "have", "cup", "out", "body"}
var tubs: Array[Dictionary] = []
## One of them is calling for what you carry: its light and its arrow, and how long it has.
var calling := false
var _call_t := 0.0
var _calls := 0
var _cue: Decal
var _arrow: Sprite3D
var _trail_t := 0.0
## As many apples as the tub of the hour wants, over it.
var _pips: Node3D
var _pips_of := -1
## The baskets on your back tipping over (0 to 1), and toward what.
var _tilt := 0.0
var _tilt_to := Vector3.ZERO
## In the air: {"node", "cue", "from", "to", "t", "secs", "top", "kind", "puff"}
var flying: Array[Dictionary] = []
## Still to be kicked in this line: {"to", "kind"}
var queue: Array[Dictionary] = []
var wave := 0
var wave_got := 0
var wave_of := 0
var beat_t := 0.0
var smash: SmashScript
var _todo: Array[Callable] = []
var _built := false
var _buck: SkeletonModifier3D
var _mine: SkeletonModifier3D
var _demo := 0
var _demo_t := 0.0
var _pour_t := 0.0
var _poured := 0
var _from_demo := 0
var _full_t := 0.0
## Her asleep, and your tree.
var my_kicks := 0
var kicks_to_wake := 2
var buck_at := Vector3.ZERO
var _buck_cue: Node3D
var _kick_wait := 0.0
var _z_t := 0.0
var _woke := false
## The rabbits: {"n", "from", "st": wait | in | out | gone, "has", "apple", "t", "at"}
var rabbits: Array[Dictionary] = []
var _hat_tub := false
var _step := 0
## The tower's lean, and how fast it goes.
var sway := Vector3.ZERO
var _sway_v := Vector3.ZERO
var _was_v := Vector3.ZERO
var _steady := 0.0
var rain_need := 8
var _rain_n := 0
var _shot: Array = []
var _shot_until := 0.0
var _seed := RandomNumberGenerator.new()


func begin() -> void:
	timeout = 80.0
	show_seconds = 7.4
	beat = by_tier(0.64, 0.57, 0.5)
	flight = by_tier(1.7, 1.5, 1.35)
	hold = by_tier(6, 7, 8)
	kicks_to_wake = by_tier(2, 2, 3)
	rain_need = by_tier(8, 10, 12)
	_seed.seed = randi()
	# (Not the same one twice running.)
	var turn := _seed.randi() % 2 if _last_turn < 0 else 1 - _last_turn
	_last_turn = turn
	turn_kind = &"tub" if turn == 0 else &"rabbits"


func arena_size() -> float:
	return 6.0


## (A line ends six metres off, and the tubs are out at the sides.)
func stands_back() -> float:
	return 6.0


func _process_game(delta: float, dist: float) -> void:
	if not _built:
		_built = true
		_lay_out()
	# (One thing stood up a tick.)
	elif not _todo.is_empty():
		(_todo.pop_front() as Callable).call()
	super(delta, show_dist(dist) if _todo.is_empty() else INF)
	_carry(delta)
	_out_of_the_lens(delta)


## Her tree filled the picture when you ran in under it, and her hat did when you came up from behind her (filmed 2026-12-25):
## what is right at your own lens, or stands between it and you, is as good as gone till it is out of the way.
## Each: [how much of it there is, its meshes, those of them that know nothing of fading (her eyes)].
var _gone := {}
var _see_her := 0.0


func _out_of_the_lens(delta: float) -> void:
	if crown == null or _todo.size() > 0:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var from := cam.global_position
	var you := player.global_position + Vector3(0, 0.9, 0)
	# (In a shot of the game's own she is what it is about.)
	var mine := _lens == null and phase == &"play" and not done
	for e: Array in [[trunk, Vector3(0, 3.5, 0), 2.5], [pony, Vector3(0, 1.45, 0), 0.75]]:
		var n: Node3D = e[0]
		if not is_instance_valid(n):
			continue
		var at := n.global_position + (e[1] as Vector3)
		var near := Geometry3D.get_closest_point_to_segment(at, from, you)
		var over := mine and near.distance_to(at) < float(e[2]) and near.distance_to(you) > 0.5
		if n == pony:
			over = over and from.distance_to(at) < from.distance_to(you) - 0.4
			# (Not there and back at every step.)
			_see_her = 0.5 if over else _see_her - delta
			over = mine and _see_her > 0.0
		if not _gone.has(n):
			if not over:
				continue
			var all := n.find_children("*", "GeometryInstance3D", true, false)
			_gone[n] = [1.0, all, all.filter(func(m: Node) -> bool: return m is MeshInstance3D and (String(m.name).begins_with("Base_Eye") or String(m.name).begins_with("Base_Iris")))]
		var g: Array = _gone[n]
		var was := float(g[0])
		var k := move_toward(was, 0.12 if over else 1.0, delta / 0.2)
		if k == was:
			continue
		for m: Variant in g[1]:
			if is_instance_valid(m):
				(m as GeometryInstance3D).set_instance_shader_parameter(&"dither_fade", k)
		for m: Variant in g[2]:
			if is_instance_valid(m):
				(m as GeometryInstance3D).transparency = 1.0 - k
		g[0] = k
		if k >= 1.0:
			_gone.erase(n)


func outro_step(delta: float) -> void:
	super(delta)
	_carry(delta)


func _lay_out() -> void:
	if pony != null:
		pony.set(&"scene_hold", true)
	c = arena(arena_size())
	var away := c - player.global_position
	away.y = 0.0
	away = away.normalized() if away.length() > 0.5 else Vector3.FORWARD
	tree = open_spot(c + away * 6.4, 1.6, 4.0)
	out = ((c - tree) * Vector3(1, 0, 1)).normalized()
	side = out.cross(Vector3.UP)
	stand = on_ground(tree + out * STAND)
	pony_to(stand, 5.0)
	var sk := pony.find_children("*", "Skeleton3D", true, false)
	if not sk.is_empty():
		_buck = BuckPoseScript.attach(sk[0]) as SkeletonModifier3D
		_buck.set("hind_kick", deg_to_rad(95.0))
	_todo = [_put_tree, _put_basket]
	# Left, right and out in front: which is which is not the same twice.
	var w := 1.0 if _seed.randf() < 0.5 else -1.0
	var places: Array = [
		[side * 4.7 * w - out * 1.0, side * -4.7 * w - out * 1.0, side * -5.2 * w + out * 2.2],
		[side * 4.8 * w - out * 0.4, side * -4.7 * w - out * 1.2, side * 4.6 * w + out * 2.8],
		[side * 4.7 * w - out * 1.2, side * 5.0 * w + out * 1.6, side * -4.7 * w - out * 0.8]][_seed.randi() % 3]
	for i in 3:
		_todo.append(_put_tub.bind(i, c + (places[i] as Vector3)))
	_todo.append(_put_smash)
	_todo.append(func() -> void: smash.kind(&"leaf", &"leaf", Color(0.36, 0.68, 0.24), 60))
	_todo.append(func() -> void: smash.kind(&"apple", &"heap_apple", RED, 48))
	_todo.append(func() -> void: smash.kind(&"chip", &"imp_bit_plank", Color(0.45, 0.28, 0.17), 18))
	for i in 9 if turn_kind == &"rabbits" else 1:
		_todo.append(_put_rabbit.bind(i))


func _put_tree() -> void:
	trunk = model(&"aj_tree", on_ground(tree), 0.94, out)
	crown = trunk.find_child("Crown", true, false) as Node3D
	fruit = trunk.find_child("Apples", true, false) as Node3D
	var body := StaticBody3D.new()
	body.collision_layer = PROPS_MASK
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.42
	cyl.height = 3.0
	cs.shape = cyl
	body.add_child(cs)
	add_child(body)
	body.global_position = tree + Vector3(0, 1.5, 0)
	gives_way(body)


func _put_basket() -> void:
	basket = model(&"aj_baskets", pony.global_position + Vector3(0, BACK, 0))
	wearer = pony
	for s in [-1, 1]:
		var h := part(&"aj_heap", basket, Vector3(0.6 * s, 0, 0), 0.62)
		h.visible = false
		heaps.append(h)
	_show_heap()


func _put_tub(i: int, at: Vector3) -> void:
	var cup := i == 2
	at = open_spot(at, 0.9, 3.0)
	var n := model(&"aj_cup" if cup else &"aj_tub", at, 1.0 if cup else 1.1, player.global_position - at)
	var h := part(&"aj_heap", n, Vector3.ZERO, 0.01)
	h.visible = false
	solid(n, 0.72)
	var body := get_child(-1) as StaticBody3D
	tubs.append({"node": n, "heap": h, "at": at, "need": 1 if cup else int(by_tier(7, 8, 10)), "have": 0, "cup": cup, "out": i == 0, "body": body})
	if i > 0:
		n.visible = false
		body.collision_layer = 0


## Its time has come: there it stands.
func _bring_out(i: int) -> void:
	var tb := tubs[i]
	if tb.out:
		return
	tb.out = true
	var n: Node3D = tb.node
	var s := n.scale
	n.visible = true
	n.scale = s * 0.1
	var tw := n.create_tween()
	tw.tween_property(n, "scale", s, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	sound(&"delivery_thud", tb.at)
	puff((tb.at as Vector3) + Vector3(0, 0.4, 0), 2.0, Color(0.95, 0.9, 0.75, 0.9), 0.3, 0.6)


func _put_smash() -> void:
	smash = SmashScript.new()
	add_child(smash)
	smash.setup(ground)


func _exit_tree() -> void:
	for m: Variant in _gone[pony][1] if _gone.has(pony) else []:
		if is_instance_valid(m):
			(m as GeometryInstance3D).set_instance_shader_parameter(&"dither_fade", 1.0)
			(m as GeometryInstance3D).transparency = 0.0
	for b in [_buck, _mine]:
		if b != null and is_instance_valid(b):
			b.queue_free()
	super()


# --- the baskets ----------------------------------------------------------------------

## They ride on the back of whoever wears them; what is heaped over the rims leans.
func _carry(delta: float) -> void:
	if basket == null or wearer == null or not is_instance_valid(wearer):
		return
	# (You are seen through while the lens is on her: they are part of you.)
	basket.visible = wearer != player or _shot_fade < 0.5
	var f := way_of(wearer)
	var v := wearer.get(&"visuals") as Node3D
	var bob := v.position.y if v != null else 0.0
	basket.global_position = wearer.global_position + f * -0.12 + Vector3(0, BACK - 0.02 + bob, 0)
	basket.rotation.y = atan2(f.x, f.z)
	if done:
		_tilt = move_toward(_tilt, 0.0, delta / 0.2)
	if _tilt > 0.0 and wearer == player:
		# Up, over toward the tub, and out.
		var to := ((_tilt_to - basket.global_position) * Vector3(1, 0, 1)).normalized()
		var size := basket.scale
		basket.rotation = (Basis(Vector3.UP.cross(to).normalized(), 1.0 * _tilt) * Basis(Vector3.UP, atan2(f.x, f.z))).get_euler()
		basket.scale = size
		basket.global_position += (to * 0.35 + Vector3(0, 0.35, 0)) * _tilt
	if tower.is_empty() or delta <= 0.0:
		return
	var body := wearer as CharacterBody3D
	var vel := (body.velocity if body != null else Vector3.ZERO) * Vector3(1, 0, 1)
	var push := vel - _was_v
	_was_v = vel
	_sway_v -= push * 0.55
	_sway_v += (-sway * 20.0 - _sway_v * 1.5) * delta
	sway += _sway_v * delta
	# (Of a run of one along a stack of n: the top goes farthest.)
	var lean := basket.global_basis.orthonormalized().inverse() * sway
	for i in tower.size():
		var k := float(i + 1) / tower.size()
		var row := i / 3 if i < 9 else i - 6
		var y := 0.2 + (row * 0.19 if i < 9 else 0.38 + (i - 8) * 0.2)
		var around := Vector3(sin(i * 2.09), 0, cos(i * 2.09)) * (0.17 if i < 9 else 0.015)
		tower[i].position = around + Vector3(lean.x * k * k * 1.15, y - absf(lean.length()) * k * k * 0.25, lean.z * k * k * 1.15)
		tower[i].rotation = Vector3(lean.z * k * 0.7, i * 1.7, -lean.x * k * 0.7)


func _tower_n() -> int:
	return clampi(load - 6, 0, 20) if st in [&"rain", &"carry"] else 0


func _show_heap(squash := false) -> void:
	var k := clampf(load / float(hold), 0.0, 1.0)
	for h in heaps:
		if not is_instance_valid(h):
			continue
		h.visible = load > 0
		# (Full is a heap over the rim, red from behind her as well.)
		h.scale = Vector3.ONE * lerpf(0.42, 0.76, k)
		h.position.y = lerpf(-0.3, 0.13, k)
	var want := _tower_n()
	while tower.size() < want:
		var i := tower.size()
		var n := part(&"apple", basket, Vector3(0, 0.3, 0), 0.72)
		tint(n, GOLD if i % 7 == 6 else RED, 0.08)
		tower.append(n)
	while tower.size() > want:
		_shed(tower.pop_back())
	if squash:
		var tw := basket.create_tween()
		tw.tween_property(basket, "scale", Vector3(1.1, 0.8, 1.1), 0.06)
		tw.tween_property(basket, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Out over the side, and away over the grass.
func _shed(n: Node3D) -> void:
	var at := n.global_position
	n.queue_free()
	if smash != null:
		smash.burst(&"apple", at, 1, _sway_v.limit_length(3.0) + Vector3(0, 2.5, 0), 1.6, 1.5, 0.05)


## `n` out of the baskets.
func _spill(n: int) -> void:
	n = mini(n, load)
	load -= n
	var at := basket.global_position + Vector3(0, 0.3, 0)
	smash.burst(&"apple", at, clampi(n * 2, 3, 14), Vector3(0, 3.6, 0), 2.6, 1.5, 0.4)
	_show_heap(true)


## By a tub that wants them: the baskets tip, and in they go, one after another. True while they do.
func _tip_out(delta: float) -> bool:
	var tb := _wants(player.global_position, TIP + (0.35 if st == &"carry" else 0.0)) if load > 0 and wearer == player else {}
	_tilt = move_toward(_tilt, 0.0 if tb.is_empty() else 1.0, delta / 0.16)
	if tb.is_empty():
		if _poured > 0:
			_poured = 0
			sound(&"hoof_wood", player.global_position)
			_show_heap(true)
		return false
	_tilt_to = tb.at
	if _tilt < 0.7:
		return true
	_pour_t -= delta
	if _pour_t <= 0.0:
		_pour_t = 0.075
		load -= 1
		_poured += 1
		_show_heap()
		scene_cue(&"pop_up", -14.0, 0.75 + 0.07 * minf(_poured, 12.0))
		_put_in(tb, basket.global_position + (_tilt_to - basket.global_position).normalized() * 0.5 + Vector3(0, 0.35 + 0.1 * tower.size(), 0))
	return true


## Which of them is to be filled now, or -1: one at a time.
func _tub_now() -> int:
	if st == &"carry":
		return 2 if tubs[2].out else -1
	if st in [&"row", &"doze", &"turn"]:
		for i in 2:
			if tubs[i].out and not _is_full(i):
				return -1 if _hat_tub and i == 1 else i
	return -1


## The tub of the hour, if it is near `p`, or {}.
func _wants(p: Vector3, within: float) -> Dictionary:
	var i := _tub_now()
	return tubs[i] if i >= 0 and int(tubs[i].have) < int(tubs[i].need) and flat(p, tubs[i].at) < within else {}


## Nothing more goes in the baskets, or there is enough in them to fill it: over to the tub.
func _laden() -> bool:
	var i := _tub_now()
	return i >= 0 and load > 0 and wearer == player and (load >= hold or st == &"carry" or load + int(tubs[i].have) >= int(tubs[i].need))


## THE TUB CALLS, once nothing is in the air: you cannot take it for anything else.
func _call_tub(delta: float) -> void:
	var i := _tub_now()
	var on := _laden() and flying.is_empty() and (st != &"turn" or turn_kind == &"tub" and _step >= 5) and (st != &"doze" or _step >= 3) or calling and load > 0 and i >= 0
	_show_pips(i if i < 2 and wearer == player else -1)
	if on != calling:
		calling = on
		_call_t = 0.0
		if on:
			_calls += 1
			_cue = ground_cue(tubs[i].at, GOLD, 1.9, 2.4)
			_arrow = glow_sprite(&"arrow", tubs[i].at, 1.25, GOLD)
			_arrow.no_depth_test = true
			_arrow.render_priority = 5
			scene_cue(&"cart_bell", -7.0)
			if st == &"row":
				pony_face(tubs[i].at)
				pony_act(&"rear" if _calls == 1 else &"nod")
				if _calls == 1:
					say("Tip 'em in the tub!")
		else:
			_cue.queue_free()
			_arrow.queue_free()
			beat = maxf(beat * 0.96, 0.42)
		if _buck_cue != null:
			_buck_cue.visible = not on
	if not calling:
		return
	var tb := tubs[i]
	_call_t += delta
	# (She says it again to one who stands about.)
	if st == &"row" and fmod(_call_t, 6.0) < delta and _call_t > 1.0:
		say("Tip 'em in the tub!")
		scene_cue(&"cart_bell", -9.0)
	var at: Vector3 = tb.at
	var hop := absf(sin(_call_t * 4.2))
	_cue.global_position.x = at.x
	_cue.global_position.z = at.z
	_cue.modulate.a = 0.7 + 0.3 * sin(_call_t * 8.4)
	_arrow.global_position = at + Vector3(0, (3.0 if tb.cup else 2.45) + 0.5 * hop, 0)
	if _tilt <= 0.0 and fmod(_call_t, 0.75) < delta:
		var n: Node3D = tb.node
		var s := 1.0 if tb.cup else 1.1
		var tw := n.create_tween()
		tw.tween_property(n, "scale", Vector3(0.94, 1.1, 0.94) * s, 0.1)
		tw.tween_property(n, "scale", Vector3.ONE * s, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# Sparks off your back, over to it, wherever you look.
	_trail_t -= delta
	if _trail_t <= 0.0 and _tilt <= 0.0:
		_trail_t = 0.16
		var from := basket.global_position + Vector3(0, 0.4, 0)
		var to := at + Vector3(0, 1.5 if tb.cup else 0.8, 0)
		var s := glow_sprite(&"star", from, 0.55, Color(1.0, 0.88, 0.35))
		var tw := s.create_tween()
		tw.tween_method(func(k: float) -> void: s.global_position = from.lerp(to, k) + Vector3(0, 3.0 * k * (1.0 - k), 0), 0.0, 1.0, 0.8)
		tw.tween_callback(s.queue_free)


## An apple for each it wants, in a row over it: red once it is in, dark while it is not.
func _show_pips(i: int) -> void:
	if i != _pips_of:
		_pips_of = i
		if _pips != null:
			_pips.queue_free()
			_pips = null
		if i >= 0:
			_pips = Node3D.new()
			add_child(_pips)
			_pips.global_position = (tubs[i].at as Vector3) + Vector3(0, 1.55, 0)
			for k in int(tubs[i].need):
				tint(part(&"apple", _pips, Vector3.ZERO, 0.62), DARK)
	if _pips == null:
		return
	var tb := tubs[i]
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		var d := cam.global_position - _pips.global_position
		_pips.rotation.y = atan2(d.x, d.z)
	var have := int(tb.get("shown", 0))
	for k in _pips.get_child_count():
		var n := _pips.get_child(k) as Node3D
		var a := (k - (_pips.get_child_count() - 1) * 0.5)
		n.position = Vector3(a * 0.29, -0.012 * a * a, 0)
		if (k < have) != n.has_meta(&"in"):
			if k < have:
				n.set_meta(&"in", true)
				var tw := n.create_tween()
				tw.tween_property(n, "scale", Vector3.ONE * 0.95, 0.07)
				tw.tween_property(n, "scale", Vector3.ONE * 0.62, 0.2)
			else:
				n.remove_meta(&"in")
			tint(n, RED if k < have else DARK, 0.25 if k < have else 0.0)


## One apple over from `from` into it.
func _put_in(tb: Dictionary, from: Vector3) -> void:
	tb.have += 1
	var n := model(&"heap_apple", from, 1.7)
	var top := (tb.at as Vector3) + Vector3(0, 1.45 if tb.cup else 0.62, 0)
	var tw := n.create_tween()
	tw.tween_method(func(k: float) -> void:
		n.global_position = from.lerp(top, k) + Vector3(0, 3.2 * k * (1.0 - k), 0), 0.0, 1.0, 0.3)
	tw.tween_callback(func() -> void:
		n.queue_free()
		_fill(tb)
		sound(&"scoop_pop", top)
		if not tb.cup and int(tb.have) == int(tb.need):
			_tub_full(tb))


func _fill(tb: Dictionary) -> void:
	var h: Node3D = tb.heap
	tb["shown"] = int(tb.have)
	var k := clampf(float(tb.have) / float(tb.need), 0.0, 1.0)
	h.visible = int(tb.have) > 0
	if tb.cup:
		h.scale = Vector3(0.86, 1.1, 0.86) * lerpf(0.75, 1.0, k)
		h.position.y = lerpf(1.02, 1.36, k)
	else:
		h.scale = Vector3(1.0, 1.0 + 0.25 * k, 1.0) * lerpf(0.86, 1.12, k)
		h.position.y = lerpf(0.02, 0.5, k)
	var n: Node3D = tb.node
	var s := 1.0 if tb.cup else 1.1
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector3(1.05, 0.93, 1.05) * s, 0.05)
	tw.tween_property(n, "scale", Vector3.ONE * s, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _tub_full(tb: Dictionary) -> void:
	var at := (tb.at as Vector3) + Vector3(0, 1.0, 0)
	burst(at, GOLD, 8, 0.05)
	sound(&"sparkle", at)
	pony_act(&"nod")


# --- apples ---------------------------------------------------------------------------

## Hind hooves on the bark: thump, the crown shakes, leaves come off.
func _kick(who: SkeletonModifier3D, from: Vector3, hard := 1.0) -> void:
	if who != null:
		var tw := who.create_tween()
		tw.tween_property(who, "influence", 1.0, 0.07).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.05 * hard)
		tw.tween_property(who, "influence", 0.0, 0.24).set_trans(Tween.TRANS_SINE)
	sound(&"delivery_thud", tree)
	var hit := tree + ((from - tree) * Vector3(1, 0, 1)).normalized() * 0.42 + Vector3(0, 0.95, 0)
	burst(hit, Color(1.0, 0.93, 0.7), 5, 0.05 * hard)
	smash.burst(&"chip", hit, 3, ((from - tree) * Vector3(1, 0, 1)).normalized() * 2.0, 1.4, 0.35, 0.1)
	_shake(hard)
	if crown.visible:
		smash.burst(&"leaf", tree + Vector3(0, CROWN_Y, 0), 4, Vector3(0, 1.0, 0), 2.4, 0.9, 1.4)


func _shake(hard: float) -> void:
	var tw := trunk.create_tween()
	for k in 3:
		var a := 0.03 * hard * pow(0.5, k)
		tw.tween_property(trunk, "rotation:x", a, 0.05)
		tw.parallel().tween_property(crown, "scale", Vector3(1.05, 0.95, 1.05), 0.05)
		tw.tween_property(trunk, "rotation:x", -a, 0.05)
		tw.parallel().tween_property(crown, "scale", Vector3(0.98, 1.03, 0.98), 0.05)
	tw.tween_property(trunk, "rotation:x", 0.0, 0.05)
	tw.parallel().tween_property(crown, "scale", Vector3.ONE, 0.08)


func _throw(to: Vector3, kind: StringName, secs: float, from := Vector3.INF, top := 0.0) -> Dictionary:
	if from == Vector3.INF:
		from = tree + (to - tree).normalized() * 1.2
		from.y = tree.y + CROWN_Y
	var n := model(&"rotten_apple" if kind == &"rotten" else &"apple", from, 2.1 if kind == &"gold" else 1.55)
	if kind != &"rotten":
		tint(n, GOLD if kind == &"gold" else RED, 0.35 if kind == &"gold" else 0.12)
	var cue := drop_cue(to, kind != &"rotten", 1.15 if kind == &"gold" else 0.95)
	if top <= 0.0:
		top = 6.4 if kind == &"gold" else 2.6
	var a := {"node": n, "from": from, "to": on_ground(to), "t": 0.0, "secs": secs, "kind": kind, "puff": 0.0, "cue": cue, "top": top}
	flying.append(a)
	return a


## Moves one; true once it is on the ground.
func _fly(a: Dictionary, delta: float) -> bool:
	a["t"] = float(a["t"]) + delta
	var k := clampf(float(a["t"]) / float(a["secs"]), 0.0, 1.0)
	var from: Vector3 = a["from"]
	var to: Vector3 = a["to"]
	var n: Node3D = a["node"]
	var at := from.lerp(to + Vector3(0, 0.2, 0), k)
	at.y += 4.0 * float(a["top"]) * k * (1.0 - k)
	n.global_position = at
	n.rotation = Vector3(k * 7.0, k * 4.0, 0.0)
	# Its light on the grass fills as it comes down: full is now.
	# (One that is up there for long gets its light when it is on its way down.)
	var left := float(a["secs"]) - float(a["t"])
	var lit := minf(float(a["secs"]), 2.2)
	(a["cue"] as Node3D).visible = left <= lit
	drop_fill(a["cue"], clampf(1.0 - left / lit, 0.0, 1.0))
	a["puff"] = float(a["puff"]) - delta
	if a["kind"] != &"red" and float(a["puff"]) <= 0.0:
		a["puff"] = 0.08
		if a["kind"] == &"gold":
			var s := glow_sprite(&"star", at, 0.5, Color(1.0, 0.9, 0.4))
			var tw := s.create_tween()
			tw.tween_property(s, "scale", Vector3.ONE * 0.05, 0.5)
			tw.tween_callback(s.queue_free)
		else:
			puff(at, 0.55, Color(0.55, 0.7, 0.2, 0.75), 0.3, 0.6)
	return k >= 1.0


func _drop_flight(a: Dictionary, keep_apple := false) -> void:
	flying.erase(a)
	(a["cue"] as Node).queue_free()
	if not keep_apple:
		(a["node"] as Node).queue_free()


## Down on the grass, uncaught: a bounce, and it rolls to a stop and is gone.
func _splat(a: Dictionary) -> void:
	var at: Vector3 = a["to"]
	puff(at + Vector3(0, 0.2, 0), 0.8, Color(0.85, 0.8, 0.6, 0.7), 0.2, 0.4)
	_bounce(a, at, ((at - tree) * Vector3(1, 0, 1)).normalized())


## Off it hops, `way`, and lies there a moment.
func _bounce(a: Dictionary, at: Vector3, way: Vector3) -> void:
	var n: Node3D = a["node"]
	_drop_flight(a, true)
	var end := on_ground(at + way * 1.1) + Vector3(0, 0.25, 0)
	var tw := n.create_tween()
	tw.tween_property(n, "global_position", at.lerp(end, 0.5) + Vector3(0, 0.6, 0), 0.16).set_ease(Tween.EASE_OUT)
	tw.tween_property(n, "global_position", end, 0.2).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(n, "rotation:x", n.rotation.x + 4.0, 0.36)
	tw.tween_interval(0.5)
	tw.tween_property(n, "scale", Vector3.ONE * 0.05, 0.3)
	tw.tween_callback(n.queue_free)


func _into_basket(a: Dictionary) -> void:
	var gold: bool = a["kind"] == &"gold"
	var at := basket.global_position + Vector3(0, 0.45, 0)
	if load >= hold and st in [&"row", &"doze", &"turn"] and not gold:
		# Full to the rims: it hops off the heap, and the tub is what you want.
		_bounce(a, a["node"].global_position, Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized())
		sound(&"ui_denied", at)
		_show_heap(true)
		_full_t = 1.2
		return
	_drop_flight(a)
	var n := 3 if gold else 1
	got += n
	load += n
	_show_heap(true)
	sound(&"scoop_pop" if not gold else &"sparkle", at)
	burst(at, Color(1.0, 0.9, 0.45) if gold else Color(1.0, 0.75, 0.6), 8 if gold else 4, 0.0)


# --- show -----------------------------------------------------------------------------

func demo_focus() -> Vector3:
	if tubs.size() < 3 or not _todo.is_empty():
		return Vector3.INF
	var at := c.lerp(tree, 0.5) + Vector3(0, 1.5, 0)
	return at.lerp((tubs[0].at as Vector3) + Vector3(0, 1.0, 0), 0.4 if _demo >= 4 else 0.12)


func _demo_spot() -> Vector3:
	return on_ground(tree.lerp(tubs[0].at, 0.55) + out * 1.5)


## Two apples off the tree, under them, over to the tub with them; then the baskets are yours.
func demo(delta: float, s: float) -> void:
	if _demo == 0 and (flat(pony.global_position, stand) < 0.9 or s > 1.4):
		_demo = 1
		_demo_t = s
		pony.global_position = stand + Vector3(0, 0.05, 0)
		pony_face(stand + out)
		say("Applebuck season!")
	var d := s - _demo_t
	if _demo == 1 and d >= 0.45:
		_demo = 2
		_kick(_buck, stand)
		_throw(_demo_spot(), &"red", DEMO_FLY)
	elif _demo == 2 and d >= 0.95:
		_demo = 3
		_kick(_buck, stand)
		_throw(_demo_spot() + side * 0.3, &"red", DEMO_FLY)
		pony_to(_demo_spot(), 5.6)
	for a: Dictionary in flying.duplicate():
		var down := _fly(a, delta)
		var n: Node3D = a["node"]
		# She is under it: it drops in her basket.
		if float(a["t"]) > float(a["secs"]) * 0.7 and n.global_position.y < pony.global_position.y + RIM + 0.15 \
				and flat(n.global_position, pony.global_position) < 1.8:
			_into_basket(a)
			got = 0
		elif down:
			_splat(a)
	if _demo == 3 and flying.is_empty():
		_demo = 4
		var t0: Vector3 = tubs[0].at
		pony_to(on_ground(t0 + ((pony.global_position - t0) * Vector3(1, 0, 1)).normalized() * 1.35), 5.6)
	if _demo == 4 and (flat(pony.global_position, tubs[0].at) < TIP or d > 4.6):
		_pour_t -= delta
		if load > 0 and _pour_t <= 0.0:
			_pour_t = 0.28
			load -= 1
			_show_heap()
			_put_in(tubs[0], basket.global_position + Vector3(0, 0.4, 0))
		elif load <= 0 and _pour_t <= -0.35:
			_demo = 5
			_toss()


## Off her back, over, and onto yours.
func _toss() -> void:
	if wearer == player:
		return
	pony_face(player.global_position)
	pony_act(&"hop")
	say("Your turn, sugarcube!")
	wearer = null
	var from := basket.global_position
	var tw := basket.create_tween()
	tw.tween_method(func(k: float) -> void:
		var to := player.global_position + Vector3(0, BACK, 0)
		basket.global_position = from.lerp(to, k) + Vector3(0, 5.0 * k * (1.0 - k), 0)
		basket.rotation.y = k * TAU, 0.0, 1.0, 0.8)
	tw.tween_callback(func() -> void:
		wearer = player
		sound(&"gate_latch", player.global_position))


# --- play -----------------------------------------------------------------------------

func start_play() -> void:
	got = 0
	for a: Dictionary in flying.duplicate():
		_drop_flight(a)
	load = 0
	_show_heap()
	if wearer == pony:
		_toss()
	pony_to(stand, 5.5)
	beat_t = 1.3
	var sk := player.find_children("*", "Skeleton3D", true, false)
	if not sk.is_empty():
		_mine = BuckPoseScript.attach(sk[0]) as SkeletonModifier3D
		_mine.set("hind_kick", deg_to_rad(95.0))
	LookHere.at(self, c)


## Here, and not a step farther (a dash she stops dead slides on: into the tree).
func _plant(at: Vector3) -> void:
	pony.global_position = Vector3(at.x, maxf(pony.global_position.y, at.y), at.z)
	pony.set(&"velocity", Vector3.ZERO)
	pony.set(&"_dash_point", at)


func _go(to: StringName) -> void:
	st = to
	st_t = 0.0
	_step = 0


## The lens for `secs`: from `at`, on `to`.
func _look(at: Vector3, to: Vector3, secs: float) -> void:
	_shot = [at, to]
	_shot_until = t + secs


func play_shot() -> Array:
	return _shot if t < _shot_until else []


## (Not while the lens is off with something else: E hung there in the sky.)
func can_ask() -> bool:
	return play_shot().is_empty() and super()


## Lays the next line: from the side you are on, across to the other, wandering nearer the tree
## and farther out as it goes.
func _line() -> void:
	wave += 1
	wave_got = 0
	var p := player.global_position - c
	var from := 1.0 if p.dot(side) > 0.0 else -1.0
	var count := mini(4 + wave, 6)
	# Which one is bad: never the first, which would teach you to stand still.
	var bad := randi_range(2, count - 2) if wave >= 2 else -1
	var bad2 := count - 1 if tier >= 2 and wave >= 3 else -1
	var lean := randf_range(-1.0, 1.0)
	wave_of = 0
	for i in count:
		var k := float(i) / (count - 1)
		var deep := lean * lerpf(1.0, -1.0, k) + 0.7 * sin(k * PI * 2.0 + wave)
		var to := _clear_of_you(c + side * from * lerpf(WIDE * 0.75, -WIDE, k) + out * deep)
		var kind: StringName = &"rotten" if i == bad or i == bad2 else &"red"
		queue.append({"to": to, "kind": kind})
		if kind == &"red":
			wave_of += 1
	if wave >= 2:
		# Back toward the middle and farther out, with time to get under it.
		queue.append({"to": _clear_of_you(c + side * from * -0.8 + out * 2.2), "kind": &"gold"})
		wave_of += 1


## An open landing place, never where you already are: standing still catches nothing.
func _clear_of_you(to: Vector3) -> Vector3:
	var p := player.global_position
	if flat(to, p) < 2.0:
		to = Vector3(to.x, 0, to.z) + out * (2.0 if (to - p).dot(out) >= 0.0 else -2.0)
	for tb in tubs:
		if tb.out and flat(to, tb.at) < 1.6:
			to = tb.at + ((c - (tb.at as Vector3)) * Vector3(1, 0, 1)).normalized() * 1.7
	return open_spot(to, 0.6, 2.0)


func step(delta: float, _dist: float) -> void:
	st_t += delta
	_full_t -= delta
	if wearer == null:
		return
	_tip_out(delta)
	_call_tub(delta)
	for tb in tubs:
		# (Never set down on you.)
		if tb.out and (tb.body as StaticBody3D).collision_layer == 0 and flat(player.global_position, tb.at) > 1.5:
			(tb.body as StaticBody3D).collision_layer = PROPS_MASK
	_watch_you()
	match st:
		&"row":
			_row(delta)
		&"doze":
			_doze(delta)
		&"turn":
			_turn(delta)
		&"last":
			_last(delta)
		&"rain":
			_rain(delta)
		&"carry":
			_balance(delta)
	if not done:
		_catch(delta)


func _row(delta: float) -> void:
	beat_t -= delta
	# (Gone off somewhere: she waits.)
	if beat_t > 0.0 or flat(player.global_position, c) > 13.0:
		return
	if _due():
		# (No more of this line: what is up comes down first.)
		queue.clear()
		_next_part()
		return
	if _laden() or load > 0 and _tilt > 0.0:
		# Full: she stops. What is up comes down, and then it is the tub's turn.
		queue.clear()
		wave_of = 0
		beat_t = 0.5
		return
	if not queue.is_empty() and queue[0]["kind"] == &"gold" and not flying.is_empty():
		beat_t = 0.1
		return
	if queue.is_empty():
		if flying.size() > 1:
			beat_t = 0.1
			return
		if wave > 0 and wave_got * 3 < wave_of:
			# Hardly any of that line: she shakes her head and it counts as a miss.
			pony_act(&"shake")
			misses += 1
		_line()
	var q: Dictionary = queue.pop_front()
	pony_face(stand + out)
	_kick(_buck, stand)
	_throw(q["to"], q["kind"], flight + (0.75 if q["kind"] == &"gold" else 0.0))
	beat_t = beat


func _is_full(i: int) -> bool:
	return int(tubs[i].have) >= int(tubs[i].need)


## A tub has been filled since: something comes of it.
func _due() -> bool:
	return (_is_full(0) or _is_full(1)) and _step_done < 1 or _is_full(0) and _is_full(1)


func _next_part() -> void:
	if not flying.is_empty():
		return
	if _step_done < 1:
		_step_done = 1
		_go(&"doze")
	elif _step_done < 2:
		_step_done = 2
		_go(&"turn")
	else:
		_go(&"last")


var _step_done := 0


## What is in the air, whoever kicked it.
func _catch(delta: float) -> void:
	for a: Dictionary in flying.duplicate():
		if not flying.has(a):
			continue
		var down := _fly(a, delta)
		if a["kind"] == &"hers":
			if down:
				_on_her_head(a)
			continue
		var n: Node3D = a["node"]
		var up := n.global_position.y - player.global_position.y
		var late := float(a["t"]) > float(a["secs"]) * 0.6
		# (What is bad has to go IN the basket, as drawn; what is good may brush it.)
		var r := reach * (0.6 if a["kind"] == &"rotten" else 1.0)
		if late and up < RIM and flat(n.global_position, player.global_position) < r:
			if a["kind"] == &"rotten":
				_drop_flight(a)
				puff(basket.global_position + Vector3(0, 0.6, 0), 1.5, Color(0.5, 0.65, 0.2, 0.9), 0.6, 0.7)
				fail()
			else:
				wave_got += 1
				_into_basket(a)
		elif down:
			_splat(a)


# --- she drops off ---------------------------------------------------------------------

func _doze(delta: float) -> void:
	_kick_wait -= delta
	if _step == 0:
		# One that hits nothing but air, and round she goes with it.
		_step = 1
		queue.clear()
		pony_face(stand + out)
		_look(stand + out * 5.4 + side * 3.4 + Vector3(0, 1.7, 0), stand + out * 0.4 + Vector3(0, 1.3, 0), 3.0)
		show_mood(&"asleep", 0.6)
		pony_act(&"sad")
	elif _step == 1 and st_t > 0.9:
		_step = 2
		show_mood(&"oh", 0.7)
		if _buck != null:
			var tw := _buck.create_tween()
			tw.tween_property(_buck, "influence", 1.0, 0.08)
			tw.tween_property(_buck, "influence", 0.0, 0.3)
		scene_cue(&"spin_swish", -6.0)
		pony_to(stand + out * 0.7 + side * 0.4, 2.0)
	elif _step == 2 and st_t > 1.7:
		_step = 3
		pony_face(stand + out)
		my_kicks = 0
		# Yours is round the side of it, clear of her.
		buck_at = open_spot(tree + (out + side * (1.0 if (player.global_position - tree).dot(side) > 0.0 else -1.0) * 1.7).normalized() * STAND, 0.5, 1.5)
		if flat(buck_at, tree) > 2.6:
			buck_at = on_ground(tree + (out + side * 1.7).normalized() * STAND)
		_buck_cue = marker(buck_at)
		_buck_cue.visible = not calling
		_bring_out(1)
	if _step >= 3 and not _woke:
		_snore(delta)
		# (She will not sleep for ever, if nobody touches the tree.)
		if st_t > 18.0 and my_kicks < kicks_to_wake and flying.is_empty():
			my_kicks = kicks_to_wake
			_shake(1.0)
			_drop_on_her()
	if _woke and flying.is_empty() and st_t > _woke_t + 1.6:
		beat = maxf(beat * 0.94, 0.46)
		pony_to(stand, 5.5)
		_go(&"row")
		beat_t = 0.9


var _woke_t := 0.0


func _snore(delta: float) -> void:
	show_mood(&"asleep", 0.5)
	_z_t -= delta
	if _z_t <= 0.0:
		_z_t = 0.75
		var z := Label3D.new()
		z.text = "z"
		z.font = MenuStyleScript.title_font()
		z.font_size = 96
		z.outline_size = 22
		z.pixel_size = 0.004
		z.modulate = Color(1, 1, 1)
		z.outline_modulate = Color(0.35, 0.3, 0.55)
		z.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		z.shaded = false
		add_child(z)
		var from := pony.global_position + way_of(pony) * 0.7 + Vector3(0, 2.0, 0)
		z.global_position = from
		z.scale = Vector3.ONE * 0.5
		var tw := z.create_tween().set_parallel()
		tw.tween_property(z, "global_position", from + Vector3(0.35, 1.1, 0), 1.5)
		tw.tween_property(z, "scale", Vector3.ONE * 1.25, 1.5)
		tw.tween_property(z, "modulate:a", 0.0, 1.5).set_ease(Tween.EASE_IN)
		tw.tween_property(z, "outline_modulate:a", 0.0, 1.5).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(z.queue_free)


func can_act() -> bool:
	return phase == &"play" and st == &"doze" and _step >= 3 and not _woke and my_kicks < kicks_to_wake and _kick_wait <= 0.0 and not calling \
		and flat(player.global_position, buck_at) < 1.7


## YOU kick it. Three come down round you, and it is up to you to be under them.
func act() -> void:
	my_kicks += 1
	_kick_wait = 2.3
	var from := buck_at - tree
	if player.has_method("face"):
		player.call("face", atan2(-from.x, -from.z))
	_kick(_mine, player.global_position, 1.3)
	var a0 := randf_range(-0.3, 0.3)
	for i in 3:
		var way := out.rotated(Vector3.UP, a0 + (i - 1) * 0.62 * (1.0 if my_kicks % 2 == 1 else -1.0))
		_throw(open_spot(tree + way * [4.0, 5.2, 4.3][i], 0.6, 1.5), &"red", flight + 0.25 + 0.42 * i, Vector3.INF, 3.2 + i * 0.5)
	if my_kicks >= kicks_to_wake:
		if _buck_cue != null:
			_buck_cue.queue_free()
			_buck_cue = null
		_drop_on_her()


func _drop_on_her() -> void:
	var a := _throw(pony.global_position, &"red", 1.5, Vector3.INF, 1.6)
	a["kind"] = &"hers"
	a["to"] = pony.global_position + way_of(pony) * 0.35 + Vector3(0, 1.95, 0)


func _on_her_head(a: Dictionary) -> void:
	var at: Vector3 = a["to"]
	scene_cue(&"bonk", -2.0)
	burst(at, Color(1.0, 0.85, 0.35), 7, 0.1)
	_bounce(a, at, way_of(pony))
	_woke = true
	_woke_t = st_t
	if _buck_cue != null:
		_buck_cue.queue_free()
		_buck_cue = null
	show_mood(&"oh", 1.4)
	pony_act(&"startle")
	say("Ah'm awake! Ah'm awake!")


# --- it goes wrong ----------------------------------------------------------------------

func _turn(delta: float) -> void:
	if turn_kind == &"tub":
		_wrong_tub()
	else:
		_rabbits(delta)


## Round she turns, half asleep, and gives it a good one: only it is not the tree.
func _wrong_tub() -> void:
	var tb := tubs[1]
	var at: Vector3 = tb.at
	var from := ((c - at) * Vector3(1, 0, 1)).normalized()
	var spot := on_ground(at + from * 1.45)
	match _step:
		0:
			_step = 1
			queue.clear()
			pony_to(spot, 5.5)
			show_mood(&"deadpan", 2.0)
		1:
			if flat(pony.global_position, spot) < 0.5 or st_t > 3.0:
				_step = 2
				_at_t = st_t
				_plant(spot)
				pony_face(spot + from)
				# (From the side: her, the tub, and what she is about to do to it.)
				_look(at + from * 0.9 + from.cross(Vector3.UP) * 5.4 + Vector3(0, 1.6, 0), at + from * 0.6 + Vector3(0, 1.3, 0), 1.7)
		2:
			_plant(spot)
			show_mood(&"asleep", 0.5)
			if st_t > _at_t + 0.85:
				_step = 3
				_at_t = st_t
				_boot_the_tub(tb)
		3:
			# Up it goes, and for a moment there is nothing at all.
			var n: Node3D = tb.node
			var k := (st_t - _at_t) / 2.5
			n.global_position = at.lerp(pony.global_position + Vector3(0, 2.15, 0), k) + Vector3(0, 4.0 * 7.5 * k * (1.0 - k), 0)
			n.rotation.z = k * PI * 5.0
			if k < 0.4 and t < _shot_until:
				_shot[1] = (_shot[1] as Vector3).lerp(n.global_position, 0.12)
			if k >= 1.0:
				_step = 4
				_at_t = st_t
				scene_cue(&"bonk")
				jolt(0.15)
				puff(n.global_position, 1.2, Color(1, 0.95, 0.8, 0.8), 0.2, 0.5)
				pony_act(&"shake")
				say("Who put the lights out?")
		4:
			# She wears it, and wanders.
			var n: Node3D = tb.node
			n.global_position = pony.global_position + way_of(pony) * 0.34 + Vector3(0, 2.18, 0)
			n.rotation = Vector3(0.18, atan2(way_of(pony).x, way_of(pony).z), PI)
			if not pony.call("is_dashing") and st_t < _at_t + 2.2:
				pony_to(on_ground(spot + from.rotated(Vector3.UP, randf_range(-1.4, 1.4)) * 1.6), 2.4)
			if st_t > _at_t + 2.6:
				_step = 5
				pony_to(pony.global_position, 1.0)
				var a := n.global_position
				var tw := n.create_tween()
				tw.tween_method(func(q: float) -> void:
					n.global_position = a.lerp(at, q) + Vector3(0, 5.0 * q * (1.0 - q), 0)
					n.rotation.z = PI * (1.0 - q), 0.0, 1.0, 0.55)
				tw.tween_callback(func() -> void:
					n.rotation.x = 0.0
					_hat_tub = false
					sound(&"delivery_thud", at)
					puff(at + Vector3(0, 0.2, 0), 1.6, Color(0.9, 0.85, 0.7, 0.8), 0.2, 0.5))
				pony_act(&"hop")
				show_mood(&"oh", 1.5)
		5:
			if not _hat_tub and flying.size() <= 1:
				pony_to(stand, 5.5)
				_go(&"row")
				beat_t = 1.6


var _at_t := 0.0


func _boot_the_tub(tb: Dictionary) -> void:
	var at: Vector3 = tb.at
	if _buck != null:
		var tw := _buck.create_tween()
		tw.tween_property(_buck, "influence", 1.0, 0.06)
		tw.tween_interval(0.12)
		tw.tween_property(_buck, "influence", 0.0, 0.3)
	sound(&"delivery_thud", at)
	scene_cue(&"fall_whistle", -8.0)
	burst(at + Vector3(0, 0.6, 0), Color(1.0, 0.9, 0.6), 10, 0.3)
	smash.dust(at + Vector3(0, 0.3, 0), 0.6, Color(0.66, 0.59, 0.44))
	show_mood(&"oh", 2.0)
	_hat_tub = true
	var n := int(tb.have)
	tb.have = 0
	tb["shown"] = 0
	(tb.heap as Node3D).visible = false
	smash.burst(&"apple", at + Vector3(0, 0.8, 0), 10, Vector3(0, 11.0, 0), 2.0, 1.4, 0.3)
	# All of it comes down again, one after another, round about the middle: a second chance at every one.
	var a0 := randf() * TAU
	for i in n:
		var a := a0 + i * 2.2
		var to := _clear_of_you(c + Vector3(cos(a), 0, sin(a)) * (1.2 + 2.4 * absf(sin(i * 1.7))))
		# (Once she has it on her head and has had her say.)
		_throw(to, &"red", 4.6 + 0.55 * i, at + Vector3(0, 0.9, 0), 14.0 + i * 0.6)


## They have been sitting there since she fell asleep. First one, then the row of them.
func _put_rabbit(i: int) -> void:
	var fur: Color = [Color(0.2, 0.2, 0.23), Color(0.96, 0.94, 0.9), Color(0.62, 0.44, 0.3), Color(0.9, 0.82, 0.6), Color(0.6, 0.6, 0.64)][0 if i == 0 else 1 + i % 4]
	var n: Node3D = CrittersScript._model(CrittersScript.BUNNY, "Bunny", &"bunny", {"fur": fur})
	add_child(n)
	n.scale = Vector3.ONE * (1.5 if i == 0 else 1.25)
	n.visible = false
	var hop := part(&"apple", n, Vector3(0, 0.72, 0), 1.0 / n.scale.x * 1.1)
	tint(hop, RED, 0.1)
	hop.visible = false
	rabbits.append({"n": n, "apple": hop, "st": &"wait", "t": 0.0, "to": Vector3.ZERO, "from": Vector3.ZERO, "wait": 0.0})


func _face_rabbit(r: Dictionary, at: Vector3) -> void:
	var n: Node3D = r.n
	var d := (at - n.global_position) * Vector3(1, 0, 1)
	if d.length() > 0.05:
		n.rotation.y = atan2(-d.x, -d.z)


## The black one watches from beside the tub it means to have.
func _watch_you() -> void:
	if rabbits.is_empty() or st == &"turn":
		return
	var r := rabbits[0]
	var n: Node3D = r.n
	if not n.visible and _step_done >= 1:
		n.visible = true
		var tb := tubs[1] if turn_kind == &"rabbits" else tubs[2]
		n.global_position = open_spot((tb.at as Vector3) + ((tb.at as Vector3) - c).normalized() * 1.5 + side * 0.4, 0.3, 1.5)
		if turn_kind != &"rabbits":
			# (Nothing to be had here: it has brought something.)
			var box := model(&"aj_popcorn", n.global_position, 1.2)
			box.global_position = n.global_position + ((player.global_position - n.global_position) * Vector3(1, 0, 1)).normalized() * 0.42
	if n.visible and r.st == &"wait":
		_face_rabbit(r, player.global_position)


func _rabbits(delta: float) -> void:
	var tb := tubs[1]
	var at: Vector3 = tb.at
	var first := rabbits[0]
	match _step:
		0:
			_step = 1
			queue.clear()
			pony_face(at)
			var n: Node3D = first.n
			_face_rabbit(first, player.global_position)
			var f := -n.global_basis.z.normalized()
			_look(n.global_position + f * 2.7 + Vector3(0, 1.15, 0), n.global_position - f * 0.6 + Vector3(0, 0.6, 0), 2.6)
			# The rest come up out of the grass behind it, where the lens can see them.
			for i in range(1, rabbits.size()):
				var row := 1 + (i - 1) / 4
				var r := rabbits[i]
				var p := on_ground(n.global_position - f * 0.95 * row + f.cross(Vector3.UP) * (((i - 1) % 4) - 1.5 + 0.25 * row) * 0.95)
				r.n.global_position = p
				_face_rabbit(r, player.global_position)
		1:
			for i in range(1, rabbits.size()):
				var r := rabbits[i]
				if not r.n.visible and st_t > 0.75 + 0.12 * i:
					r.n.visible = true
					var foot: Vector3 = r.n.global_position
					r.n.global_position = foot - Vector3(0, 0.7, 0)
					var tw: Tween = r.n.create_tween()
					tw.tween_property(r.n, "global_position:y", foot.y + 0.2, 0.12)
					tw.tween_property(r.n, "global_position:y", foot.y, 0.08)
					scene_cue(&"pop_up", -12.0, 1.0 + 0.05 * i)
			if st_t > 2.5:
				_step = 2
				show_mood(&"angry", 2.5)
				pony_act(&"rear")
				say("Not mah apples!")
				sound(&"race_gallop", at)
				for i in rabbits.size():
					rabbits[i].st = &"in"
					rabbits[i].wait = 0.3 * i
		2:
			var busy := false
			for r in rabbits:
				_hop_rabbit(r, tb, delta)
				busy = busy or r.st in [&"in", &"out"]
			if not busy:
				_go(&"row")
				beat_t = 0.8
				pony_to(stand, 5.5)
				pony_face(stand + out)


## To the tub, an apple on its head, and off across the meadow with it; run at it and it drops it into your lap.
func _hop_rabbit(r: Dictionary, tb: Dictionary, delta: float) -> void:
	if r.st == &"wait" or r.st == &"gone":
		return
	r.wait -= delta
	if r.wait > 0.0:
		return
	var n: Node3D = r.n
	r.t += delta
	var to: Vector3 = tb.at if r.st == &"in" else r.to
	var speed := float(by_tier(3.4, 3.8, 4.2)) * (1.25 if r.st == &"out" and not r.apple.visible else 1.0)
	var way := (to - n.global_position) * Vector3(1, 0, 1)
	var p := n.global_position + way.normalized() * minf(speed * delta, way.length())
	var hop := absf(sin(r.t * 9.0))
	n.global_position = on_ground(p) + Vector3(0, hop * 0.42, 0)
	n.rotation.x = 0.25 * cos(r.t * 9.0)
	_face_rabbit(r, to)
	if hop < 0.12 and r.t > float(r.get("dust", 0.0)):
		r["dust"] = r.t + 0.3
		puff(n.global_position + Vector3(0, 0.1, 0), 0.5, Color(0.92, 0.88, 0.7, 0.6), 0.15, 0.35)
	var near := flat(n.global_position, player.global_position)
	if r.st == &"in" and way.length() < 0.95:
		r.st = &"out"
		if int(tb.have) > 0:
			tb.have -= 1
			_fill(tb)
			r.apple.visible = true
			sound(&"forage_pick", n.global_position)
		# Out past you, over the middle, whichever side it takes.
		var i := rabbits.find(r)
		r.to = on_ground(c + ((c - (tb.at as Vector3)) * Vector3(1, 0, 1)).normalized().rotated(Vector3.UP, (i - 4) * 0.2) * 13.0)
	elif r.st == &"out":
		if near < 1.5 and r.apple.visible:
			r.apple.visible = false
			got += 1
			load += 1
			_show_heap(true)
			sound(&"scoop_pop", n.global_position)
			burst(n.global_position + Vector3(0, 1.0, 0), Color(1.0, 0.8, 0.6), 6, 0.04)
			# Head over heels, and away.
			r.to = on_ground(n.global_position + ((n.global_position - player.global_position) * Vector3(1, 0, 1)).normalized() * 9.0)
		if way.length() < 0.6:
			r.st = &"gone"
			puff(n.global_position + Vector3(0, 0.4, 0), 1.0, Color(0.6, 0.8, 0.4, 0.8), 0.3, 0.5)
			n.visible = false


# --- the last tree ----------------------------------------------------------------------

func _last(_delta: float) -> void:
	var far := on_ground(tree + out * 6.6 + side * 0.8)
	match _step:
		0:
			# Back, and back. She looks at it. It gets quiet.
			_step = 1
			queue.clear()
			pony_to(far, 5.0)
			show_mood(&"determined", 6.0)
			scene_cue(&"hush", -2.0)
			_look(tree + out * 8.6 + side * 3.4 + Vector3(0, 1.0, 0), tree + out * 2.0 + Vector3(0, 2.3, 0), 6.4)
		1:
			if flat(pony.global_position, far) < 0.7 or st_t > 2.4:
				_step = 2
				_at_t = st_t
				pony_face(tree)
				say("One last tree.")
		2:
			if st_t > _at_t + 1.15:
				_step = 3
				sound(&"race_gallop", pony.global_position)
				pony_to(stand, 9.0)
				pony.set(&"_dash_speed", 9.0)
		3:
			_shot[1] = (_shot[1] as Vector3).lerp(tree + out * 1.0 + Vector3(0, 2.6, 0), 0.06)
			if int(st_t * 12.0) % 2 == 0:
				puff(pony.global_position + Vector3(0, 0.2, 0), 0.7, Color(0.9, 0.85, 0.7, 0.6), 0.2, 0.4)
			if flat(pony.global_position, stand) < 0.6 or st_t > _at_t + 3.0:
				_step = 4
				_at_t = st_t
				_plant(stand)
				pony_face(stand + out)
		4:
			_plant(stand)
			if st_t > _at_t + 0.22:
				_step = 5
				_at_t = st_t
				_the_big_one()
		5:
			_plant(stand)
			var k := clampf((st_t - _at_t) / 0.6, 0.0, 1.0)
			_shot[1] = (_shot[1] as Vector3).lerp(tree + Vector3(0, 4.6, 0), 0.1 * k)
			if st_t > _at_t + 1.7:
				_go(&"rain")
				_rain_n = 0
				beat_t = 0.0


## Every leaf and every apple it has.
func _the_big_one() -> void:
	_kick(_buck, stand, 3.0)
	sound(&"boom_big", tree)
	jolt(0.55)
	burst(tree + out * 0.4 + Vector3(0, 1.0, 0), Color(1.0, 0.95, 0.7), 16, 0.0)
	smash.dust(tree + Vector3(0, 0.4, 0), 0.8, Color(0.66, 0.59, 0.44))
	for i in 5:
		puff(tree + Vector3(randf_range(-1.4, 1.4), 3.0 + i * 0.4, randf_range(-1.0, 1.0)), 3.0, Color(0.5, 0.8, 0.35, 0.85), 0.8, 0.8)
	crown.visible = false
	fruit.visible = false
	for y: float in [2.6, 3.4, 4.2]:
		smash.burst(&"leaf", tree + Vector3(0, y, 0), 20, Vector3(0, 6.5, 0), 5.0, 2.4, 1.3)
		smash.burst(&"apple", tree + Vector3(0, y, 0), 15, Vector3(0, 15.0, 0), 4.5, 1.6, 1.2)


func _rain(delta: float) -> void:
	beat_t -= delta
	var many := int(by_tier(15, 18, 21))
	if beat_t <= 0.0 and (_rain_n < many or load < rain_need) and flying.size() < 6:
		beat_t = by_tier(0.34, 0.3, 0.27) if _rain_n < many else 0.6
		_rain_n += 1
		# Round and round the middle, so that there is a way to run it; the odd one is gold.
		var a := _rain_n * 0.62 + _seed.seed % 7
		var to := _clear_of_you(c + Vector3(cos(a), 0, sin(a)) * (2.6 + 0.8 * sin(_rain_n * 1.3)))
		_throw(to, &"gold" if _rain_n % 9 == 0 else &"red", flight + 0.35, to + Vector3(0, 11.0, 0) - out * 1.5, 0.3)
	if _rain_n == 6 and _step == 0:
		_step = 1
		pony_act(&"nod")
		say("How d'ya like them apples?")
	if _rain_n >= many and load >= rain_need and flying.is_empty():
		_go(&"carry")
		var cup := tubs[2]
		cup.need = load
		var at: Vector3 = cup.at
		var from := ((player.global_position - at) * Vector3(1, 0, 1)).normalized()
		_look(at + from * 4.6 + Vector3(0, 2.2, 0), at + Vector3(0, 1.4, 0), 1.6)
		_bring_out(2)
		sound(&"sparkle", at)


## A tower of them on your back. It leans the way you came from, and too far is too far.
func _balance(delta: float) -> void:
	_steady -= delta
	if sway.length() > 0.62 and _steady <= 0.0 and load > 4:
		_steady = 1.6
		_spill(load / 2)
		tubs[2].need = maxi(1, load + int(tubs[2].have))
		sway *= 0.2
		_sway_v = Vector3.ZERO
		scene_cue(&"fall_whistle", -12.0, 1.3)
		fail()
	# (Back where nothing grows, she gives it another. And then one more, to be sure.)
	if _step == 0 and st_t > 1.4:
		_step = 1
		pony_face(stand + out)
		if _buck != null:
			_kick(_buck, stand, 0.6)
		smash.burst(&"leaf", tree + Vector3(0, 4.6, 0), 1, Vector3.ZERO, 0.4, 1.2, 0.1)
	elif _step == 1 and st_t > 3.0:
		_step = 2
		pony_face(tree)
		show_mood(&"dazed", 2.0)
	if load <= 0 and int(tubs[2].have) > 0 and st_t > 0.6:
		_heaped()


func _heaped() -> void:
	if calling:
		calling = false
		_cue.queue_free()
		_arrow.queue_free()
	var at := (tubs[2].at as Vector3) + Vector3(0, 1.9, 0)
	burst(at, GOLD, 16, 0.2)
	scene_cue(&"fanfare", -8.0)
	smash.burst(&"apple", at, 7, Vector3(0, 3.0, 0), 1.8, 1.4, 0.3)
	win()


# --- how it ends -------------------------------------------------------------------------

## She had something to say. She is asleep before she gets to it.
func ending(s: float, d: float) -> void:
	if _on_beat(0, s, 0.2):
		pony_act(&"nod")
		hearts(2)
	if s > 1.3:
		_snore(d)
	if _on_beat(1, s, 1.35):
		hearts(1)


# --- soft fails, and the bots -------------------------------------------------------------

## The worm's doing: half of what you carry, over the side.
func reset_round() -> void:
	if st == &"row" or st == &"doze" or st == &"turn":
		_spill(int(ceil(load * 0.5)))
	pony_act(&"shake")


func make_easier() -> void:
	reach = 1.4
	flight += 0.35
	beat += 0.1


func act_word() -> String:
	return "Kick"


func count() -> String:
	if phase != &"play":
		return ""
	if st == &"doze" and _step >= 3 and not _woke and my_kicks < kicks_to_wake:
		return "%d/%d" % [my_kicks, kicks_to_wake]
	var i := _tub_now()
	return "%d/%d" % [mini(int(tubs[i].have) + load, int(tubs[i].need)), int(tubs[i].need)] if i >= 0 and i < 2 else ""


func task() -> String:
	if st == &"carry":
		return "Walk slowly to the gold cup"
	if calling:
		return "Take them to the glowing tub"
	if st == &"doze" and _step >= 3 and not _woke and my_kicks < kicks_to_wake:
		return "Kick the tree with E"
	if st == &"turn" and turn_kind == &"rabbits" and _step == 2:
		return "Chase the apple thieves"
	return "Catch apples in your baskets"


func bot(want_win: bool) -> Dictionary:
	if not _built or not _todo.is_empty() or phase != &"play" or wearer != player:
		return {"to": c if _built and not _show_live else Vector3.INF}
	var p := player.global_position
	if st == &"carry":
		if want_win:
			return {"to": _way_round(p, tubs[2].at)}
		# Hither and thither with it.
		return {"to": c + side * (4.0 if fmod(t, 0.9) < 0.45 else -4.0)}
	if want_win and st == &"doze" and _step >= 3 and not _woke and my_kicks < kicks_to_wake and flying.is_empty() and not calling:
		return {"to": buck_at if flat(p, buck_at) > 0.4 else Vector3.INF, "act": can_act()}
	if want_win and st == &"turn" and turn_kind == &"rabbits" and _step == 2:
		var best := Vector3.INF
		for r in rabbits:
			if r.st == &"out" and r.apple.visible and (best == Vector3.INF or flat(r.n.global_position, p) < flat(best, p)):
				best = r.n.global_position
		if best != Vector3.INF:
			return {"to": best}
	var first := {}
	for a: Dictionary in flying:
		if (a["kind"] == &"rotten") == want_win or a["kind"] == &"hers":
			continue
		var left := float(a["secs"]) - float(a["t"])
		if flat(a["to"], p) > left * 5.2 + reach:
			continue
		if first.is_empty() or left < float(first["secs"]) - float(first["t"]):
			first = a
	if want_win and calling:
		var at: Vector3 = tubs[_tub_now()].at
		return {"to": _way_round(p, at + ((p - at) * Vector3(1, 0, 1)).normalized() * 1.2)}
	if first.is_empty():
		return {"to": c + (p - c).limit_length(WIDE) if want_win else Vector3.INF}
	var to: Vector3 = first["to"]
	if want_win:
		# Round the bad one.
		for a: Dictionary in flying:
			if a["kind"] == &"rotten" and flat(a["to"], p) < 1.5 and float(a["secs"]) - float(a["t"]) < 0.7:
				var off: Vector3 = p - (a["to"] as Vector3)
				off.y = 0.0
				to = p + off.normalized() * 1.5 + (to - p).normalized() * 0.8
	return {"to": to if flat(to, p) > 0.3 else Vector3.INF}


## Straight there, or by the middle if the tree or she is on the line.
func _way_round(p: Vector3, to: Vector3) -> Vector3:
	for o: Array in [[tree, 1.3], [pony.global_position, 1.0]]:
		var near := Geometry3D.get_closest_point_to_segment((o[0] as Vector3) * Vector3(1, 0, 1), p * Vector3(1, 0, 1), to * Vector3(1, 0, 1))
		if flat(near, o[0]) < float(o[1]) and flat(p, c) > 1.0:
			return c
	return to
