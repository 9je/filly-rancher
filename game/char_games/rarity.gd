extends "res://char_games/char_game.gd"
## RARITY: she finds gems with her horn, and has lost three in the grass ("the WORST. POSSIBLE.
## THING."). Each glints, harder the nearer you are (hot and cold). Pick them up (E) and bring
## them back to her (E). Wander off and they tumble back where they were.

const NEED := 3
const PICK := 1.7
const GIVE := 2.6
const WANDER := 24.0

var gems: Array = []
var homes: Array = []
var carried: Array = []
var given := 0
var _set := false



func _init() -> void:
	# Her show can run again when you ask her (E beside her mid-game; char_game.gd G1).
	replayable = true

func _process_game(delta: float, dist: float) -> void:
	if not _set:
		_set = true
		_setup()
	super(delta, dist)


func _setup() -> void:
	timeout = 30.0
	show_seconds = 2.5
	# Her cutie mark's blue diamond, an amethyst, a fire ruby.
	var colors := [Color(0.2, 0.55, 1.0), Color(0.66, 0.32, 0.95), Color(1.0, 0.2, 0.42)]
	var cuts: Array[StringName] = [&"gem_round", &"gem_long", &"gem_heart"]
	var c := arena(9.0)
	pony_to(c, 3.5)
	var base := randf() * TAU
	for k in NEED:
		var a := base + TAU * float(k) / float(NEED) + randf_range(-0.3, 0.3)
		var at := open_spot(c + Vector3(cos(a), 0, sin(a)) * randf_range(6.0, 9.0), 0.7, 3.0)
		var g := model(cuts[k % 3], at + Vector3(0, 0.3, 0), 1.0, player.global_position - at)
		tint(g, colors[k % 3], 0.3)
		gems.append(g)
		homes.append(g.global_position)


func demo(_d: float, st: float) -> void:
	if st < 0.05:
		pony_act(&"sad")
		say("The WORST. POSSIBLE. THING!")
	# Her horn sweeps the grass: the gems wink once each, so you know what to look for.
	for k in gems.size():
		var g := gems[k] as Node3D
		g.scale = Vector3.ONE * (1.8 if absf(st - 0.6 - 0.5 * k) < 0.25 else 1.0)


func step(_delta: float, dist: float) -> void:
	var now := Time.get_ticks_msec() * 0.001
	for k in gems.size():
		var g := gems[k] as Node3D
		if carried.has(g) or not g.visible:
			continue
		# Hot and cold: the nearer you are, the bigger and faster she glints.
		var heat := clampf(1.0 - flat(g.global_position, player.global_position) / (22.0 if eased else 14.0), 0.0, 1.0)
		var pulse := 0.5 + 0.5 * sin(now * (3.0 + heat * 12.0) + k)
		g.scale = Vector3.ONE * (1.0 + heat * (0.6 + 0.8 * pulse) + (0.8 if eased else 0.0))
	# Yours ride in a row over your head, clear of your mane and horn.
	var f := way_of(player)
	var side := Vector3(-f.z, 0, f.x)
	for i in carried.size():
		var g := carried[i] as Node3D
		var off := float(i) - 0.5 * float(carried.size() - 1)
		g.scale = Vector3.ONE * 0.8
		g.global_position = player.global_position + side * 0.5 * off + Vector3(0, 2.35 + 0.05 * sin(now * 3.0 + i), 0)
	if dist > WANDER and not carried.is_empty():
		if misses < 2:
			say("Don't run off with them!")
		fail()


func can_act() -> bool:
	if not carried.is_empty() and flat(player.global_position, pony.global_position) <= GIVE:
		return true
	return _near_gem() != null


## Tumble sniffs at a lost gem you have not picked up yet (tumble_helper.gd).
func hint_point() -> Vector3:
	if not carried.is_empty():
		return Vector3.INF
	for g: Node3D in gems:
		if g.visible and not carried.has(g):
			return g.global_position
	return Vector3.INF


func _near_gem() -> Node3D:
	for g: Node3D in gems:
		if g.visible and not carried.has(g) and flat(player.global_position, g.global_position) <= PICK:
			return g
	return null


func act() -> void:
	if not carried.is_empty() and flat(player.global_position, pony.global_position) <= GIVE:
		for g: Node3D in carried:
			g.visible = false
			given += 1
		carried.clear()
		sound(&"sparkle")
		pony_face(player.global_position)
		if given >= NEED:
			say("My gems! Oh, you DARLING!")
			win()
		else:
			pony_act(&"nod")
		return
	var g := _near_gem()
	if g != null:
		carried.append(g)
		g.scale = Vector3.ONE
		sound(&"forage_pick", player.global_position)


func reset_round() -> void:
	for g: Node3D in carried:
		g.global_position = homes[gems.find(g)]
	carried.clear()


func make_easier() -> void:
	pass  # `eased`: the gems glint bigger, from further off.


func bot(want_win: bool) -> Dictionary:
	if not _set:
		return {}
	if not want_win:
		var g := _near_gem()
		if g == null and carried.is_empty():
			var best: Node3D = null
			for x: Node3D in gems:
				if x.visible:
					best = x
					break
			return {"to": best.global_position, "act": false}
		if g != null:
			return {"to": g.global_position, "act": true}
		return {"to": pony.global_position + (player.global_position - pony.global_position).normalized() * 40.0}
	var left := 0
	var best2: Node3D = null
	for x: Node3D in gems:
		if x.visible and not carried.has(x):
			left += 1
			if best2 == null or flat(x.global_position, player.global_position) < flat(best2.global_position, player.global_position):
				best2 = x
	if best2 != null:
		return {"to": best2.global_position, "act": can_act(), "look": best2.global_position}
	return {"to": pony.global_position, "act": can_act()}
