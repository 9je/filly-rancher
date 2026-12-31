extends "res://systems/watch/rule.gd"
## EVERY PONY'S GAME ON OPEN GROUND (docs/REPEATS.md 6; owner 2026-12-31: "Every minigame spawn on open ground: not inside geometry,
## clear radius, reachable by pathfinding from the player"). The room a game NEEDS (its own arena_size()) and no more: "if a game
## is small require a smaller open area".
##   the ground   no thing on it, solid or drawn; no roof or hill over it; where the game thinks it is; nowhere too steep to walk
##   the ways     from where you stand to her and to each place she has set something out: a walk over a grid of STEP m
##   the view     from its middle, at eye height, out to its rim and to each place
##   herself      not in a house, not in a thing
##   you          at it as play begins, not N m from its ground
## Looked at once as her show begins, and again as she sets out more; a pony new in the valley once, for room near her.
## A little a frame (SPEND). The same Look is put to every pony at every place by scenes/test/spawn_sweep.gd.

const OpenGround := preload("res://world/open_ground.gd")
const Registry := preload("res://char_games/registry.gd")
const Tumble := preload("res://systems/watch/rule_tumble.gd")
const SPEND := 220
## So far in from the rim the ground has to be clear: games lay their things inside it.
const RIM := 0.5
const EYE := 1.3
const STEP := 0.75
## Steeper than this is not walked up (tan 45, the floor of a CharacterBody3D).
const STEEP := 1.0
const PLACE_REACH := 1.7
const HEAD := 2.4
const BALL := 0.35
## A place this far outside her ground is looked for on foot, not from the middle of it.
const VIEW_OUT := 3.0
## How far she may take you to where there is room (char_games/char_game.gd LOOK_REACH).
const WALK := 16.0
## A game's spawner and its own measure go as far as this and no farther (encounters.gd FITS_POOR; what then
## stands on it all the same is found by looking at the ground itself).
const LEAST := 6.5
## Farther from its rim than this you are not at a game (char_game.gd FAR_FROM_IT).
const FAR := 7.0

var _job: Look
var _job_game: Node3D
## game -> [places judged]
var _done := {}
var _known := {}
var _next := 0.0
var _found := {}
var _play := {}


func called() -> String:
	return "spawn"


func look(dt: float) -> void:
	if player == null or not is_instance_valid(player) or Cinematic.is_playing():
		return
	# (What was found wrong stays said as long as that game is there.)
	for g: Variant in _found.keys():
		if not is_instance_valid(g) or not (g as Node).is_inside_tree():
			_found.erase(g)
			continue
		for f: Dictionary in _found[g]:
			watch.bad(self, f.what, f.at, f.more)
	if _job != null:
		if not is_instance_valid(_job_game) or not _job_game.is_inside_tree():
			_job = null
		elif _job.go_on(SPEND):
			if not _job.faults.is_empty():
				_found[_job_game] = (_found.get(_job_game, []) as Array) + _job.faults
			_job = null
		return
	_next -= dt
	if _next > 0.0:
		return
	_next = 0.4
	_begins()
	for k: Variant in _done.keys():
		if not is_instance_valid(k):
			_done.erase(k)
	var g := Tumble.game_on(ranch, player)
	if g != null and not bool(g.get(&"won")):
		_look_at_game(g)
	_newcomer()


## Whose play has begun since: is the ground of it where you are?
func _begins() -> void:
	for k: Variant in _play.keys():
		if not is_instance_valid(k):
			_play.erase(k)
	var hunt: Variant = ranch.get("hunt")
	if not hunt is Object or not is_instance_valid(hunt) or hunt.get("encounters") == null:
		return
	for g: Variant in ((hunt.get("encounters") as Object).get("_games") as Dictionary).values():
		if g == null or not is_instance_valid(g) or _play.has(g) or StringName((g as Node).get(&"phase")) != &"play":
			continue
		_play[g] = true
		for f in far_faults(g, player) + fence_faults(ranch, g, player):
			watch.bad(self, f.what, f.at, f.more)


## Its middle in an area whose gate is shut, and you outside (ranch.gd has the map's answer).
static func fence_faults(ranch_: Node3D, g: Node3D, you: Node3D) -> Array:
	var mid: Vector3 = g.get(&"_arena_c")
	if mid == Vector3.INF or bool(g.get(&"riding")) or not ranch_.has_method("_shut_between") or not bool(ranch_.call("_shut_between", you.global_position, mid)):
		return []
	return [{"what": "a game's ground is past a shut fence", "at": mid,
		"more": {"game": String((g.get_script() as Script).resource_path.get_file().get_basename()), "you": you.global_position.snapped(Vector3.ONE * 0.1)}}]


static func far_faults(g: Node3D, you: Node3D) -> Array:
	var mid: Vector3 = g.get(&"_arena_c")
	if mid == Vector3.INF or bool(g.get(&"riding")):
		return []
	var off := Tumble.flat(mid, you.global_position)
	var r := float(g.call("arena_size"))
	if off <= r + FAR + 1.0:
		return []
	return [{"what": "a game's ground is far from you as play begins", "at": mid,
		"more": {"off": snappedf(off, 0.1), "needs": r, "game": String((g.get_script() as Script).resource_path.get_file().get_basename()), "you": you.global_position.snapped(Vector3.ONE * 0.1)}}]


func _look_at_game(g: Node3D) -> void:
	var first := not _done.has(g)
	var seen: Array = _done.get(g, [])
	var more: Array[Vector3] = []
	for p in places(g):
		if not seen.any(func(q: Vector3) -> bool: return Tumble.flat(p, q) < 1.5):
			more.append(p)
	if not first and more.is_empty() or seen.size() > 40:
		return
	_done[g] = seen + more
	_job_game = g
	_job = Look.new()
	_job.set_up(g, player, more, first)


## What she has set out for you, on the ground: her props and the marks on the grass.
static func places(g: Node3D) -> Array[Vector3]:
	var out: Array[Vector3] = []
	if not is_instance_valid(g.get(&"pony")):
		return out
	var pony := g.get(&"pony") as Node3D
	for n: Node in g.get_children():
		var n3 := n as Node3D
		if n3 == null or not n3.is_visible_in_tree() or not (n3.has_meta(&"prop") or n3 is Decal):
			continue
		var p := n3.global_position
		var y := float(g.call("ground", p.x, p.z))
		if p.y < y - 1.0 or p.y > y + 1.6 or Tumble.flat(p, pony.global_position) > 32.0:
			continue
		if not out.any(func(q: Vector3) -> bool: return Tumble.flat(p, q) < 1.5):
			out.append(Vector3(p.x, y, p.z))
	if g.has_method("hint_point"):
		var h: Variant = g.call("hint_point")
		if h is Vector3 and h != Vector3.INF and not out.any(func(q: Vector3) -> bool: return Tumble.flat(h, q) < 1.5):
			out.append(h)
	return out


## A pony with a game of her own, new in the valley: is there ground for it a short walk from her, and is she out of doors?
func _newcomer() -> void:
	var sp: Variant = ranch.get("spawner")
	if not sp is Object or not is_instance_valid(sp):
		return
	for p: Variant in (sp as Object).call("get_spawned"):
		if not is_instance_valid(p) or _known.has((p as Node).get_instance_id()) or not (p as Node3D).is_visible_in_tree():
			continue
		var pony := p as Node3D
		_known[pony.get_instance_id()] = true
		# (One of the big finds is met where her scene is, and taken to a field with room for it after: canon_scenes.gd.)
		if pony.has_meta(&"canon_id"):
			_known.erase(pony.get_instance_id())
			continue
		if pony.is_in_group(&"penned") or not pony.has_method("get_data") or pony.call("get_data") == null:
			continue
		for f in newcomer_faults(pony, StringName(pony.call("get_data").id)):
			watch.bad(self, f.what, f.at, f.more)
		return


static func newcomer_faults(pony: Node3D, id: StringName) -> Array:
	var out := []
	var at := pony.global_position
	if at.y < -20.0 or not Registry.has_game(id):
		return out
	if Building.rescue_point(at) != Vector3.INF:
		out.append({"what": "a pony with a game stands in a house", "at": at, "more": {"pony": id}})
	var need := Registry.size_of(id)
	if need > 0.0 and OpenGround.ready():
		var most := 0.0
		for m in OpenGround.middles(at, need, WALK):
			most = maxf(most, OpenGround.room(m.x, m.z))
		if most < minf(need - RIM, LEAST):
			out.append({"what": "no room for her game near her", "at": at, "more": {"pony": id, "needs": need, "has": snappedf(most, 0.1)}})
	return out


## ONE GAME'S GROUND, looked over a little at a time: set_up(), then go_on() till it is true, then `faults`.
class Look:
	extends RefCounted
	var game: Node3D
	var id := ""
	var you := Vector3.ZERO
	var mid := Vector3.ZERO
	var r := 0.0
	var to: Array[Vector3] = []
	var whole := true
	var _straight := false
	var faults: Array = []
	## How much of the ground was bad, for the table of the sweep.
	var share := {}
	var _space: PhysicsDirectSpaceState3D
	var _own: Array[RID] = []
	var _pts: Array[Vector3] = []
	var _i := 0
	var _stage := 0
	var _bad := {}
	var _ball := PhysicsShapeQueryParameters3D.new()
	# The walk: cell -> [height, may one stand there].
	var _cells := {}
	var _open: Array = []
	var _seen := {}
	var _left: Array = []
	var _walked := 0

	func set_up(g: Node3D, player: Node3D, places_: Array[Vector3], whole_ := true) -> void:
		game = g
		id = (g.get_script() as Script).resource_path.get_file().get_basename()
		var pony := g.get(&"pony") as Node3D
		mid = g.get(&"_arena_c")
		if mid == Vector3.INF:
			mid = pony.global_position
		r = float(g.call("arena_size"))
		you = player.global_position
		to = places_
		whole = whole_
		_space = g.get_world_3d().direct_space_state
		for b: Node in g.find_children("*", "CollisionObject3D", true, false):
			_own.append((b as CollisionObject3D).get_rid())
		var sh := SphereShape3D.new()
		sh.radius = BALL
		_ball.shape = sh
		_ball.collision_mask = CollisionLayers.TERRAIN | CollisionLayers.PROPS | CollisionLayers.PONY
		_ball.exclude = _own
		var lane: Variant = g.get(&"_lane_is")
		if whole and lane is Array and lane.size() == 4:
			# (A straight game needs its lane, and room to walk back beside it, and no round field.)
			_straight = true
			var side := (lane[1] as Vector3).cross(Vector3.UP).normalized()
			var along := -float(lane[2])
			while along <= float(lane[3]):
				for off: float in [-1.0, 0.0, 1.0]:
					_pts.append((lane[0] as Vector3) + (lane[1] as Vector3) * along + side * off)
				along += 1.0
		elif whole:
			var ring := 0.0
			# (A thing is felt BALL round each point, so the last ring is that much further in.)
			while ring <= maxf(r - RIM - BALL, 1.0):
				var n := maxi(1, int(TAU * ring / 1.1))
				for k in n:
					_pts.append(mid + Vector3(cos(TAU * k / n), 0, sin(TAU * k / n)) * ring)
				ring += 1.0
		if whole:
			to = to.duplicate()
			to.push_front(pony.global_position)
			_herself(pony)

	func _ground(x: float, z: float) -> float:
		return float(game.call("ground", x, z))

	func _herself(pony: Node3D) -> void:
		var at := pony.global_position
		if Building.rescue_point(at) != Vector3.INF:
			_say("she stands in a house", at, {})
		elif _thing(Vector3(at.x, _ground(at.x, at.z), at.z)) != "":
			_say("she stands in a thing", at, {"in": _thing(Vector3(at.x, _ground(at.x, at.z), at.z))})

	func _say(what: String, at: Vector3, more: Dictionary) -> void:
		more["game"] = id
		faults.append({"what": what, "at": at, "more": more})

	## What stands at `p` (on the ground), knee to head: its name, or "".
	func _thing(p: Vector3) -> String:
		_ball.transform.origin = p + Vector3(0, 0.85, 0)
		for h: Dictionary in _space.intersect_shape(_ball, 6):
			var n := h.collider as Node
			if n == null or (n as CollisionObject3D).collision_layer & (CollisionLayers.TERRAIN | CollisionLayers.PROPS) == 0 and not n.is_in_group(&"region_wall"):
				continue
			if n is CharacterBody3D:
				continue
			# (By the first name of its own, up from it: "@Node3D@3319" told nobody anything.)
			var named := n
			while String(named.name).begins_with("@") and named.get_parent() is Node3D:
				named = named.get_parent()
			return String(named.name) + ("" if named == n else "/%s at %s" % [n.get_class(), (n as Node3D).global_position.snapped(Vector3.ONE * 0.1)])
		return ""

	func _note(kind: String, p: Vector3, by := "") -> void:
		if not _bad.has(kind):
			_bad[kind] = [0, p, by]
		_bad[kind][0] += 1

	func _one_point(p: Vector3) -> void:
		var y := _ground(p.x, p.z)
		var on := Vector3(p.x, y, p.z)
		var thing := _thing(on)
		if thing != "":
			_note("solid", on, thing)
		elif OpenGround.room(p.x, p.z) < 0.3:
			_note("drawn", on)
		var up := PhysicsRayQueryParameters3D.create(on + Vector3(0, 0.5, 0), on + Vector3(0, 16, 0), CollisionLayers.TERRAIN | CollisionLayers.PROPS, _own)
		up.hit_back_faces = true
		var roof := _space.intersect_ray(up)
		if not roof.is_empty() and thing == "":
			# (A bough, an eave or a sign's arm over one edge of it, over your head, is nothing to a game. A roof over a tenth of it is.)
			_note("roof" if (roof.position as Vector3).y - y < HEAD else "high", on, String((roof.collider as Node).name))
		var down := _space.intersect_ray(PhysicsRayQueryParameters3D.create(on + Vector3(0, 2.0, 0), on - Vector3(0, 3, 0), CollisionLayers.TERRAIN, _own))
		if thing == "" and (down.is_empty() or absf((down.position as Vector3).y - y) > 0.4):
			_note("off", on)
		if maxf(absf(_ground(p.x + 0.5, p.z) - y), absf(_ground(p.x, p.z + 0.5) - y)) > 0.5 * STEEP:
			_note("steep", on)

	func _sees(p: Vector3) -> bool:
		var q := PhysicsRayQueryParameters3D.create(Vector3(mid.x, _ground(mid.x, mid.z) + EYE, mid.z), Vector3(p.x, _ground(p.x, p.z) + EYE, p.z),
			CollisionLayers.TERRAIN | CollisionLayers.PROPS, _own)
		return _space.intersect_ray(q).is_empty()

	func go_on(usec: int) -> bool:
		var stop := Time.get_ticks_usec() + usec
		while _stage < 3:
			match _stage:
				0:
					if _i < _pts.size():
						_one_point(_pts[_i])
						_i += 1
					else:
						_ground_said()
						_i = 0
						_stage = 1
				1:
					_view()
					_stage = 2
					_walk_from()
				2:
					if not _walk_on():
						_stage = 3
			if usec > 0 and Time.get_ticks_usec() > stop:
				return _stage == 3
		return true

	const SAYS := {"solid": "a thing stands on a game's ground", "drawn": "a thing is drawn on a game's ground", "roof": "a game under a roof or a hill", "high": "a game under a roof or a hill",
		"off": "a game's ground is not where it is drawn", "steep": "a game on ground too steep to walk"}

	func _ground_said() -> void:
		for k: String in _bad:
			share[k] = snappedf(float(_bad[k][0]) / _pts.size(), 0.01)
			if k == "high" and share[k] < 0.1:
				continue
			_say(SAYS[k], _bad[k][1], {"share": share[k], "by": _bad[k][2], "needs": r, "mid": mid.snapped(Vector3.ONE * 0.1)})

	func _view() -> void:
		if whole and r > 0.0 and not _straight:
			var shut := 0
			for k in 16:
				shut += 0 if _sees(mid + Vector3(cos(TAU * k / 16.0), 0, sin(TAU * k / 16.0)) * r) else 1
			share["view"] = shut / 16.0
			if shut > 2:
				_say("the view over a game's ground is shut", mid, {"share": snappedf(shut / 16.0, 0.01)})
		for p in to:
			if Tumble.flat(p, mid) > 0.5 and Tumble.flat(p, mid) < r + VIEW_OUT and not _sees(p):
				_say("a place of a game cannot be seen from its middle", p, {"off": snappedf(Tumble.flat(p, mid), 0.1)})

	# --- on foot ---

	func _cell(p: Vector3) -> Vector2i:
		return Vector2i(roundi(p.x / STEP), roundi(p.z / STEP))

	func _walk_from() -> void:
		_left = to.duplicate()
		var c := _cell(you)
		_seen[c] = true
		_open = [[0.0, c]]
		_cells[c] = [_ground(you.x, you.z), true]

	func _stand(c: Vector2i) -> Array:
		if not _cells.has(c):
			var x := c.x * STEP
			var z := c.y * STEP
			var y := _ground(x, z)
			_cells[c] = [y, _thing(Vector3(x, y, z)) == ""]
		return _cells[c]

	func _off(c: Vector2i) -> float:
		var best := INF
		for p: Vector3 in _left:
			best = minf(best, Vector2(c.x * STEP - p.x, c.y * STEP - p.z).length())
		return best

	## One cell more of the walk (the one nearest to a place not got to yet). False: it is over.
	func _walk_on() -> bool:
		_left = _left.filter(func(p: Vector3) -> bool: return Tumble.flat(p, you) > PLACE_REACH)
		if _left.is_empty():
			return false
		if _open.is_empty() or _walked > 5000:
			for p: Vector3 in _left:
				_say("a place of a game cannot be walked to", p, {"from": you.snapped(Vector3.ONE * 0.1), "off": snappedf(Tumble.flat(p, you), 0.1), "steps": _walked})
			return false
		_walked += 1
		var bi := 0
		for i in _open.size():
			if float(_open[i][0]) < float(_open[bi][0]):
				bi = i
		var c: Vector2i = _open[bi][1]
		_open.remove_at(bi)
		var y := float(_stand(c)[0])
		var was := _left.size()
		_left = _left.filter(func(p: Vector3) -> bool: return Vector2(c.x * STEP - p.x, c.y * STEP - p.z).length() > PLACE_REACH)
		if _left.size() < was:
			for e: Array in _open:
				e[0] = _off(e[1])
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := c + d
			if _seen.has(n) or Vector2(n.x * STEP - you.x, n.y * STEP - you.z).length() > 60.0:
				continue
			_seen[n] = true
			var s := _stand(n)
			if bool(s[1]) and absf(float(s[0]) - y) <= STEP * STEEP * 1.15:
				_open.append([_off(n), n])
		return true
