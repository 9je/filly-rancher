extends GutTest
## Owner, 2026-12-24, of Mane Allgood's game: "it was tough to beat with environment but eventually it glitched out
## somehow and we got stuck in the air i think from the big one". Every way off the wolf's back, and where it carries you
## (char_games/mane_allgood.gd, run here by the real Hunt).
const GameScript := preload("res://char_games/mane_allgood.gd")
const HuntScript := preload("res://actors/player/hunt.gd")
const DT := 1.0 / 60.0


class Her extends CharacterBody3D:
	var to := Vector3.INF
	var speed := 3.0
	var leaving := false
	func get_data() -> PonyData:
		return load("res://data/ponies/mane_allgood.tres")
	func bolt_from(_p: Vector3) -> void:
		pass
	func is_following() -> bool:
		return false
	func is_held() -> bool:
		return false
	func is_leaving() -> bool:
		return leaving
	func dash_to(at: Vector3, v: float) -> void:
		to = at
		speed = v
	func is_dashing() -> bool:
		return to != Vector3.INF
	func face(_d: Vector3) -> void:
		pass
	func _physics_process(_d: float) -> void:
		pass
	func slide() -> void:
		if to == Vector3.INF:
			return
		global_position = global_position.move_toward(Vector3(to.x, 0, to.z), speed * DT)
		if global_position.distance_to(Vector3(to.x, 0, to.z)) < 0.1:
			to = Vector3.INF


## Carried as player.gd is, without its own net under it.
class You extends CharacterBody3D:
	var carried := Vector3.INF
	var hop_blocked := false
	func carry_to(at: Vector3, _still := false) -> void:
		carried = at
		global_position = at
		velocity.y = 0.0
	func let_go() -> void:
		carried = Vector3.INF
	func fall() -> void:
		if carried != Vector3.INF:
			global_position = carried
			return
		velocity.y -= 9.8 * DT
		global_position += velocity * DT
		if global_position.y <= 0.0:
			global_position.y = 0.0
			velocity.y = 0.0


class Meadow extends Node3D:
	func height_at(_x: float, _z: float) -> float:
		return 0.0


class Beam extends Node:
	var room := true
	func has_follow_room() -> bool:
		return room


var hunt: Node
var her: Her
var you: You
var beam: Beam
var world: Node3D


func before_each() -> void:
	seed(4)
	world = Meadow.new()
	add_child_autofree(world)
	her = Her.new()
	you = You.new()
	beam = Beam.new()
	for n: Node in [her, you, beam]:
		world.add_child(n)
	her.global_position = Vector3(0, 0, -4)
	you.global_position = Vector3(0, 0, 1)
	hunt = HuntScript.new()
	hunt.set("player", you)
	hunt.set("beam", beam)
	hunt.set("ponies", func() -> Array: return [her] if is_instance_valid(her) else [])
	world.add_child(hunt)
	hunt.set_physics_process(false)
	hunt.get("encounters").set("world", world)
	hunt.get("encounters").set_physics_process(false)


func _tree(at: Vector3, r := 0.5) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = CollisionLayers.PROPS
	var s := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = r
	cyl.height = 6.0
	s.shape = cyl
	b.add_child(s)
	world.add_child(b)
	b.global_position = at + Vector3(0, 3, 0)


func _game() -> Node3D:
	for g: Variant in (hunt.get("encounters").get("_games") as Dictionary).values():
		if is_instance_valid(g) and not (g as Node).is_queued_for_deletion():
			return g
	return null


func _tick() -> void:
	hunt.get("encounters").call("_physics_process", DT)
	hunt.call("_physics_process", DT)
	if is_instance_valid(her):
		her.slide()
	var g := _game()
	if g != null:
		if g.has_method("_physics_process"):
			g.call("_physics_process", DT)
	you.fall()


## Plays it (`well`: as the bot does) until `stop` says so.
func _play(stop: Callable, secs := 90.0, well := true) -> bool:
	for i in int(secs / DT):
		if i % 240 == 0:
			await get_tree().process_frame
		var g := _game()
		if g != null:
			if stop.call(g):
				return true
			var b: Dictionary = g.call("bot", well)
			var to: Vector3 = b.get("to", Vector3.INF)
			if g.waiting() and is_instance_valid(her):
				to = her.global_position
			var d := (to - you.global_position) * Vector3(1, 0, 1) if to != Vector3.INF else Vector3.ZERO
			var v := d.normalized() * 5.2 if d.length() > 0.2 else Vector3.ZERO
			if you.global_position.y <= 0.01 or you.carried != Vector3.INF:
				you.velocity = Vector3(v.x, you.velocity.y, v.z)
		_tick()
	return false


func _on_its_back() -> Node3D:
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_true(await _play(func(g: Node3D) -> bool: return g.st == &"ride" and g.st_t > 1.2), "never got on")
	assert_gt(you.global_position.y, 1.0)
	return _game()


## A second and a half on, whatever happens meanwhile, she stands on open ground.
func _down(why: String) -> void:
	for i in 90:
		_tick()
		if i % 30 == 0:
			await get_tree().process_frame
	assert_eq(you.carried, Vector3.INF, why + ": still held")
	assert_almost_eq(you.global_position.y, 0.0, 0.05, why + ": still in the air")


func test_it_can_be_won() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_true(await _play(func(g: Node3D) -> bool: return g.won))
	assert_eq(you.carried, Vector3.INF)


## THE BUG: E beside her asks to be shown it again. From the wolf's back, as it went by her, that put the wolf away with
## you still on it, for good: the ride was never told, and you could not walk to a bush.
func test_e_beside_her_on_its_back() -> void:
	var g := await _on_its_back()
	her.global_position = you.global_position * Vector3(1, 0, 1)
	her.to = Vector3.INF
	assert_false(g.can_ask(), "not from its back")
	g.ask()
	await _down("asked again")
	assert_true(await _play(func(q: Node3D) -> bool: return q.won), "and it can still be won")


func test_a_menu_opens() -> void:
	var g := await _on_its_back()
	you.hop_blocked = true
	await _down("menu")
	assert_eq(g.st, &"hid", "back in its bush")
	assert_eq(g.misses, 0, "not your fault")
	you.hop_blocked = false
	assert_true(await _play(func(q: Node3D) -> bool: return q.won), "and it can still be won")


func test_another_scene_begins() -> void:
	await _on_its_back()
	hunt.get("canon").set("busy", true)
	await _down("scene")


func test_you_are_put_to_bed() -> void:
	var g := await _on_its_back()
	# (ranch.gd _place_player.)
	you.let_go()
	you.global_position = Vector3(9, 0, 9)
	you.velocity = Vector3.ZERO
	await _down("bed")
	assert_lt(you.global_position.distance_to(Vector3(9, 0, 9)), 0.1, "not fetched back")
	assert_eq(g.st, &"hid")


func test_she_leaves_with_the_hour() -> void:
	await _on_its_back()
	her.leaving = true
	await _down("leaving")
	her.queue_free()
	await _down("gone")
	await get_tree().process_frame
	assert_null(_game())


func test_she_is_gone_from_one_tick_to_the_next() -> void:
	await _on_its_back()
	her.free()
	hunt.get("encounters").call("_physics_process", DT)
	await get_tree().process_frame
	await _down("freed")


func test_too_far_from_her() -> void:
	await _on_its_back()
	her.to = Vector3.INF
	her.global_position += Vector3(300, 0, 0)
	await _down("far")
	assert_null(_game())


func test_the_line_is_full() -> void:
	await _on_its_back()
	beam.room = false
	assert_true(await _play(func(g: Node3D) -> bool: return g.st == &"calm" or g.misses > 0), "her game goes on")
	await get_tree().process_frame
	assert_true(await _play(func(g: Node3D) -> bool: return g.won))
	assert_eq(you.carried, Vector3.INF)


func test_thrown_is_never_hung() -> void:
	await _on_its_back()
	assert_true(await _play(func(g: Node3D) -> bool: return g.misses > 0, 30.0, false), "leaned the wrong way and stayed on")
	assert_eq(you.carried, Vector3.INF)


## 2026-12-25: the sign of it was wrong, and leaning away from the fall threw you off the quicker.
func test_you_lean_the_other_way() -> void:
	var g := await _on_its_back()
	for tips: float in [1.0, -1.0]:
		var got: Array[float] = []
		var lit := false
		for lean_to: float in [1.0, -1.0]:
			g.lean = 0.4 * tips
			g._lean_v = 0.0
			for i in 12:
				var left := Vector3(cos(g._yaw), 0, -sin(g._yaw))
				you.velocity = left * 5.2 * lean_to * tips
				_tick()
				lit = lit or g._this_way.visible
			got.append(absf(g.lean))
		assert_lt(got[1], got[0] - 0.05, "tipping %s: away from it rights you" % tips)
		assert_true(lit, "and there is a light to say so")


## A grove on every side: it goes round in the clearing, never into a trunk, and nor do its prints.
func test_it_keeps_to_the_clearing() -> void:
	var trees: Array[Vector3] = []
	for i in range(-9, 10):
		for j in range(-9, 10):
			var p := Vector3(i * 3.0 + 0.9 * sin(i * 5.0 + j), 0, j * 3.0 - 2.0 + 0.9 * sin(j * 7.0 + i))
			if p.distance_to(Vector3(0, 0, -4)) > 6.0 + 0.8 * sin(i + j * 2.0):
				trees.append(p)
				_tree(p)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var near := [INF, INF]
	var ring := [0.0]
	var watch := func(g: Node3D) -> bool:
		if g.st == &"ride" or g.st == &"calm":
			ring[0] = g.ring
			for p in trees:
				near[0] = minf(near[0], Vector2(p.x - g._at.x, p.z - g._at.z).length())
			assert_almost_eq(g._at.y, 0.0, 0.001)
		for d in get_tree().get_nodes_in_group(&"wolf_prints"):
			for p in trees:
				near[1] = minf(near[1], Vector2(p.x - d.global_position.x, p.z - d.global_position.z).length())
		return g.won
	assert_true(await _play(watch, 120.0), "won among the trees")
	assert_gt(ring[0], 0.0, "round, not on the spot")
	gut.p("wolf to a trunk's middle %.2f, a print %.2f, ring %.1f" % [near[0], near[1], ring[0]])
	assert_between(near[0], 1.4, 6.0)
	assert_between(near[1], 0.6, 6.0)


## Something has come to stand in its way since: about turn.
func test_the_way_is_blocked_under_way() -> void:
	var g := await _on_its_back()
	g.hold_for = 8.0
	g.tip = 0.05
	var off: Vector3 = (g._at - g.c) * Vector3(1, 0, 1)
	var p: Vector3 = g.c + off.normalized().rotated(Vector3.UP, g._way_round * 2.0) * g.ring
	_tree(p)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var near := [INF]
	assert_true(await _play(func(q: Node3D) -> bool:
		near[0] = minf(near[0], Vector2(p.x - q._at.x, p.z - q._at.z).length())
		return q.st == &"calm", 20.0))
	assert_gt(near[0], 1.2)


## No room at all: it bucks on the spot, and it can be won.
func test_a_tight_corner() -> void:
	for k in 14:
		var a := TAU * k / 14.0
		for q in [2.6, 5.2, 8.0, 11.0, 15.0, 19.0, 24.0]:
			_tree(Vector3(cos(a + q), 0, sin(a + q)) * q + Vector3(0, 0, -4), 0.4)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var on := [false, Vector3.ZERO, 0.0]
	assert_true(await _play(func(g: Node3D) -> bool:
		if g.st == &"ride":
			if not on[0]:
				on[1] = g._at
			on[0] = true
			on[2] = maxf(on[2], g._at.distance_to(on[1])) if g.ring == 0.0 else 0.0
		return g.won, 150.0), "won in a corner")
	assert_almost_eq(on[2], 0.0, 0.01)


func test_nobody_puts_her_somewhere_while_she_is_held() -> void:
	var src := FileAccess.get_file_as_string("res://world/ranch.gd")
	var at := src.find("func _place_player(")
	assert_true(src.substr(at, 260).contains("let_go"), "or she would be back on its back on the next tick")
