extends "res://char_games/char_game.gd"
## APPLEJACK: applebuck season. She kicks the tree in a steady beat and every kick throws an
## apple; they come down one after another in a line that sweeps across in front of the tree,
## and you gallop along under it with her picking basket on your back, then back the other way.
## Keep the pace and you sweep up the whole line. The big gold one at the end of a line goes sky high and is worth three; the
## brown one with the worm tips two back out of your basket (soft fail). Basket heaped = win.
## SHOW: she throws two and catches them herself, then tosses the basket onto your back.
## No button: running is all there is.

const BuckPoseScript := preload("res://encounters/buck_pose.gd")
const GOLD := Color(1.0, 0.8, 0.12)
const RED := Color(0.93, 0.13, 0.12)
const ROT := Color(0.62, 0.35, 0.72)
## The lines sweep this far to each side of the middle, so the tree stays in front of you.
const WIDE := 3.5
const RIM := 1.62
const DEMO_FLY := 1.25

var need := 14
var beat := 0.62
var flight := 1.6
var reach := 1.0
var got := 0
var c := Vector3.ZERO
var tree := Vector3.ZERO
var stand := Vector3.ZERO
var trunk: Node3D
var planted := false
var basket: Node3D
## Whose back it is on (null while it is in the air).
var wearer: Node3D
var heap: Array[Node3D] = []
## In the air: {"node", "cue", "from", "to", "t", "secs", "top", "kind", "due"}
var flying: Array[Dictionary] = []
## Still to be kicked in this line: {"to", "kind"}
var queue: Array[Dictionary] = []
var wave := 0
var wave_got := 0
var wave_of := 0
var beat_t := 0.0
var _buck: SkeletonModifier3D
var _built := false
var _demo := 0
var _demo_got := 0


func begin() -> void:
	timeout = 44.0
	show_seconds = 5.6
	need = by_tier(17, 21, 25)
	beat = by_tier(0.64, 0.57, 0.5)
	flight = by_tier(1.7, 1.5, 1.35)


func arena_size() -> float:
	return 5.5


func _process_game(delta: float, dist: float) -> void:
	if not _built:
		_built = true
		_build()
	super(delta, show_dist(dist))
	_carry()


func _build() -> void:
	if pony != null:
		pony.set(&"scene_hold", true)
	c = arena(arena_size())
	var away := c - player.global_position
	away.y = 0.0
	away = away.normalized() if away.length() > 0.5 else Vector3.FORWARD
	# A tree of the valley's own if one stands just past the open ground, else one she planted.
	tree = Vector3.INF
	if world != null and world.has_method("tree_near"):
		tree = world.call("tree_near", c + away * 6.5, 3.5)
	if tree == Vector3.INF or flat(tree, c) < 5.0:
		tree = open_spot(c + away * 6.6, 1.6, 4.0)
		trunk = plant_tree(tree)
		planted = true
	var side := c - tree
	side.y = 0.0
	stand = on_ground(tree + side.normalized() * 1.25)
	pony_to(stand, 5.0)
	basket = model(&"back_basket", pony.global_position + Vector3(0, BACK, 0))
	wearer = pony
	var sk := pony.find_children("*", "Skeleton3D", true, false)
	if not sk.is_empty():
		_buck = BuckPoseScript.attach(sk[0]) as SkeletonModifier3D
		_buck.set("hind_kick", deg_to_rad(95.0))


func _exit_tree() -> void:
	if _buck != null and is_instance_valid(_buck):
		_buck.queue_free()
	super()


## The basket rides on the back of whoever wears it.
func _carry() -> void:
	if basket == null or wearer == null or not is_instance_valid(wearer):
		return
	var f := way_of(wearer)
	var v := wearer.get(&"visuals") as Node3D
	var bob := v.position.y if v != null else 0.0
	basket.global_position = wearer.global_position + f * -0.16 + Vector3(0, BACK + 0.02 + bob, 0)
	basket.rotation.y = atan2(f.x, f.z)


# --- apples ---------------------------------------------------------------------------

## Her hind hooves hit the trunk: thump, the crown shakes, leaves come off.
func _kick() -> void:
	pony_face(stand + (stand - tree))
	if _buck != null:
		var tw := _buck.create_tween()
		tw.tween_property(_buck, "influence", 1.0, 0.07).set_ease(Tween.EASE_OUT)
		tw.tween_property(_buck, "influence", 0.0, 0.24).set_trans(Tween.TRANS_SINE)
	sound(&"delivery_thud", tree)
	puff(tree + (stand - tree) * 0.4 + Vector3(0, 0.9, 0), 0.7, Color(1.0, 0.95, 0.8, 0.8), 0.2, 0.3)
	if trunk != null:
		var tw2 := trunk.create_tween()
		for k in 3:
			var a := 0.035 * pow(0.5, k)
			tw2.tween_property(trunk, "rotation:z", a, 0.05)
			tw2.tween_property(trunk, "rotation:z", -a, 0.05)
		tw2.tween_property(trunk, "rotation:z", 0.0, 0.05)
	for k in 2:
		var leaf := model(&"leaf", tree + Vector3(randf_range(-1.3, 1.3), 2.7, randf_range(-1.3, 1.3)), 1.1)
		tint(leaf, Color(0.36, 0.66, 0.24))
		leaf.rotation = Vector3(randf_range(1.0, 2.0), randf() * TAU, 0)
		var tw3 := leaf.create_tween()
		tw3.tween_property(leaf, "global_position:y", ground(leaf.global_position.x, leaf.global_position.z) + 0.05, 1.4)
		tw3.parallel().tween_property(leaf, "rotation:y", leaf.rotation.y + 3.0, 1.4)
		tw3.tween_callback(leaf.queue_free)


func _throw(to: Vector3, kind: StringName, secs: float) -> void:
	_kick()
	var from := tree + (to - tree).normalized() * 1.1 + Vector3(0, 3.0, 0)
	from.y = tree.y + 3.0
	var big := 2.1 if kind == &"gold" else 1.55
	var n := model(&"rotten_apple" if kind == &"rotten" else &"apple", from, big)
	var color := RED
	if kind == &"gold":
		color = GOLD
	elif kind == &"rotten":
		color = ROT
	if kind != &"rotten":
		tint(n, color, 0.35 if kind == &"gold" else 0.12)
	flying.append({"node": n, "from": from, "to": on_ground(to), "t": 0.0, "secs": secs, "kind": kind, "puff": 0.0,
		"cue": ground_cue(to, color, 0.5, 1.6),
		"top": 6.4 if kind == &"gold" else 2.6})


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
	# Its light on the grass draws in as it comes down: full and tight is now.
	var cue := a["cue"] as Decal
	GroundCueScript.set_radius(cue, lerpf(1.7, 0.75, k))
	cue.modulate.a = lerpf(0.25, 1.0, k * k)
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
	var n: Node3D = a["node"]
	_drop_flight(a, true)
	var at: Vector3 = a["to"]
	puff(at + Vector3(0, 0.2, 0), 0.8, Color(0.85, 0.8, 0.6, 0.7), 0.2, 0.4)
	var roll := (at - tree)
	roll.y = 0.0
	var end := on_ground(at + roll.normalized() * 0.9) + Vector3(0, 0.2, 0)
	var tw := n.create_tween()
	tw.tween_property(n, "global_position", at.lerp(end, 0.5) + Vector3(0, 0.55, 0), 0.16).set_ease(Tween.EASE_OUT)
	tw.tween_property(n, "global_position", end, 0.16).set_ease(Tween.EASE_IN)
	tw.tween_interval(0.5)
	tw.tween_property(n, "scale", Vector3.ONE * 0.05, 0.3)
	tw.tween_callback(n.queue_free)


## Where the nth apple of the heap lies in the basket.
func _heap_at(i: int) -> Vector3:
	if i < 7:
		return Vector3(cos(i * 0.9) * 0.22, 0.34, sin(i * 0.9) * 0.22)
	if i < 12:
		return Vector3(cos(i * 1.26 + 0.4) * 0.19, 0.52, sin(i * 1.26 + 0.4) * 0.19)
	if i < 16:
		return Vector3(cos(i * 1.57) * 0.12, 0.72, sin(i * 1.57) * 0.12)
	return Vector3(0.0, 0.88 + 0.16 * (i - 16), 0.0)


func _heap_scale(count: int) -> int:
	return int(ceil(17.0 * count / maxf(1.0, need)))


func _into_basket(a: Dictionary) -> void:
	var gold: bool = a["kind"] == &"gold"
	_drop_flight(a)
	got += 3 if gold else 1
	_show_heap(gold)
	var at := basket.global_position + Vector3(0, 0.55, 0)
	sound(&"scoop_pop" if not gold else &"sparkle", at)
	for k in (9 if gold else 4):
		var s := glow_sprite(&"star", at, 0.42 if gold else 0.3, Color(1.0, 0.9, 0.45) if gold else Color(1.0, 0.75, 0.6))
		var tw := s.create_tween()
		var ang := TAU * k / (9.0 if gold else 4.0)
		tw.tween_property(s, "global_position", at + Vector3(cos(ang), 0.6, sin(ang)) * (1.2 if gold else 0.7), 0.35).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(s, "scale", Vector3.ONE * 0.05, 0.35)
		tw.tween_callback(s.queue_free)
	var tw2 := basket.create_tween()
	tw2.tween_property(basket, "scale", Vector3(1.22, 0.74, 1.22), 0.06)
	tw2.tween_property(basket, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _show_heap(gold := false) -> void:
	var want := mini(_heap_scale(got), 18)
	while heap.size() < want:
		var i := heap.size()
		var n := part(&"apple", basket, _heap_at(i), 0.86)
		n.rotation = Vector3(i * 0.7, i * 1.9, 0.4)
		tint(n, GOLD if gold else RED, 0.2 if gold else 0.05)
		heap.append(n)
	while heap.size() > want:
		# Out over the side.
		var n: Node3D = heap.pop_back()
		var at := n.global_position
		n.reparent(self)
		var out := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * 1.1
		var tw := n.create_tween()
		tw.tween_property(n, "global_position", at + out * 0.5 + Vector3(0, 0.5, 0), 0.16).set_ease(Tween.EASE_OUT)
		tw.tween_property(n, "global_position", on_ground(at + out) + Vector3(0, 0.15, 0), 0.28).set_ease(Tween.EASE_IN)
		tw.tween_interval(0.4)
		tw.tween_property(n, "scale", Vector3.ONE * 0.05, 0.25)
		tw.tween_callback(n.queue_free)


# --- show -----------------------------------------------------------------------------

func demo_focus() -> Vector3:
	return c.lerp(tree, 0.45) + Vector3(0, 1.5, 0) if _built else Vector3.INF


func _demo_spot(i: int) -> Vector3:
	var out := (c - tree).normalized()
	return on_ground(tree + out * (3.6 + 1.9 * i) + out.cross(Vector3.UP) * (0.5 * i))


func demo(delta: float, st: float) -> void:
	if _demo == 0 and (flat(pony.global_position, stand) < 0.9 or st > 1.4):
		_demo = 1
		pony.global_position = stand + Vector3(0, 0.05, 0)
		pony_face(stand + (stand - tree))
		say("Applebuck season!")
		set_meta(&"at", st)
	var s := st - float(get_meta(&"at", 99.0))
	if _demo == 1 and s >= 0.4:
		_demo = 2
		_throw(_demo_spot(0), &"red", DEMO_FLY)
	elif _demo == 2 and s >= 0.85:
		_demo = 3
		_throw(_demo_spot(1), &"red", DEMO_FLY + 0.2)
	elif _demo == 3 and s >= 1.15:
		_demo = 4
		pony_to(_demo_spot(1) + (c - tree).normalized() * 0.4, 5.6)
	for a: Dictionary in flying.duplicate():
		var down := _fly(a, delta)
		var n: Node3D = a["node"]
		# She is under it: it drops in her basket.
		if float(a["t"]) > float(a["secs"]) * 0.7 and n.global_position.y < pony.global_position.y + RIM + 0.15 \
				and flat(n.global_position, pony.global_position) < 1.5:
			_into_basket(a)
			got = 0
			_demo_got += 1
		elif down:
			_splat(a)
	if _demo == 4 and st >= 4.0:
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
	if wearer == pony:
		_toss()
	for a: Dictionary in flying.duplicate():
		_drop_flight(a)
	_show_heap()
	pony_to(stand, 5.5)
	beat_t = 1.3


## Lays the next line: from the side you are on, across to the other, wandering nearer the tree
## and farther out as it goes.
func _line() -> void:
	wave += 1
	wave_got = 0
	var out := c - tree
	out.y = 0.0
	out = out.normalized()
	var side := out.cross(Vector3.UP)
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
		var to := _clear_of_you(c + side * from * lerpf(WIDE * 0.75, -WIDE, k) + out * deep, side)
		var kind: StringName = &"rotten" if i == bad or i == bad2 else &"red"
		queue.append({"to": to, "kind": kind})
		if kind == &"red":
			wave_of += 1
	if wave >= 2:
		# Back toward the middle and farther out, with time to get under it.
		queue.append({"to": _clear_of_you(c + side * from * -0.8 + out * 2.2, side), "kind": &"gold"})
		wave_of += 1


## An open landing place, never where you already are: standing still catches nothing.
func _clear_of_you(to: Vector3, side: Vector3) -> Vector3:
	var p := player.global_position
	if flat(to, p) < 2.0:
		var off := (to - p).dot(side.cross(Vector3.UP))
		to = Vector3(to.x, 0, to.z) + side.cross(Vector3.UP) * (2.0 if off >= 0.0 else -2.0)
	return open_spot(to, 0.6, 2.0)


func step(delta: float, _dist: float) -> void:
	if wearer == null:
		return
	beat_t -= delta
	if beat_t <= 0.0:
		if queue.is_empty():
			if flying.size() <= 1:
				if wave > 0 and wave_got * 3 < wave_of:
					# Hardly any of that line: she shakes her head and it counts as a miss.
					pony_act(&"shake")
					misses += 1
				_line()
			else:
				beat_t = 0.1
		if not queue.is_empty():
			var q: Dictionary = queue.pop_front()
			_throw(q["to"], q["kind"], flight + (0.75 if q["kind"] == &"gold" else 0.0))
			beat_t = beat
	for a: Dictionary in flying.duplicate():
		var down := _fly(a, delta)
		var n: Node3D = a["node"]
		var up := n.global_position.y - player.global_position.y
		var late := float(a["t"]) > float(a["secs"]) * 0.6
		# (What is bad has to go IN the basket, as drawn; what is good may brush it. And its light is as bright as theirs:
		# it was half as bright, the one thing you have to keep off. 2026-12-24.)
		var r := reach * (0.6 if a["kind"] == &"rotten" else 1.0)
		if late and up < RIM and flat(n.global_position, player.global_position) < r:
			if a["kind"] == &"rotten":
				_drop_flight(a)
				puff(basket.global_position + Vector3(0, 0.6, 0), 1.5, Color(0.5, 0.65, 0.2, 0.9), 0.6, 0.7)
				fail()
			else:
				wave_got += 1
				_into_basket(a)
				if got >= need:
					_heaped()
					return
		elif down:
			_splat(a)


func _heaped() -> void:
	for a: Dictionary in flying.duplicate():
		_splat(a)
	queue.clear()
	say("Now that's how it's done!")
	win()


## The worm's doing: two back out.
func reset_round() -> void:
	got = maxi(0, got - 2)
	_show_heap()
	pony_act(&"shake")


func make_easier() -> void:
	reach = 1.4
	flight += 0.35
	beat += 0.1


func bot(want_win: bool) -> Dictionary:
	if not _built or phase != &"play" or wearer != player:
		return {"to": c if _built and not _show_live else Vector3.INF}
	var p := player.global_position
	var first := {}
	for a: Dictionary in flying:
		if (a["kind"] == &"rotten") == want_win:
			continue
		var left := float(a["secs"]) - float(a["t"])
		if flat(a["to"], p) > left * 5.2 + reach:
			continue
		if first.is_empty() or left < float(first["secs"]) - float(first["t"]):
			first = a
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
