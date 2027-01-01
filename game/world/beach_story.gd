extends Node3D
## WHAT WASHES UP (world/tide_beach.gd; docs/AREA_BEACH.md). Everything on this beach has a sun on it.
## Sunset Shimmer lays the name tags in rows on the dry sand, very neatly, and writes the names by the
## water, and the water takes them, and she writes them again. She is glad about every tide that does not
## bring the one she looks for. Nopony says what any of it is.
##
## Six turns of one tide: carry three things in before it comes; take back what the crabs took; be in the
## wreck when it is full, for the case that only floats up then; keep a spring tide off the rows; and on
## the day it goes out farther than it ever has, walk to where it all comes from. Then it comes back.
##
## Her friend's card is there, and its cord is not cut like all the others: it is untied. What you do with it is one of
## three things: lay it in the place kept for it, throw it back, or show her the cord (docs/AREA_DEPTH.md 2).
## The two visits after that are world/beach_after.gd.
##
## State is in the story: flags beach_open, beach_met, beach_done, beach_hers, and one of beach_laid / beach_knot (or
## neither: it went back to the sea); vars beach_step, beach_got (bits), beach_day, beach_who, beach_found (bits),
## beach_found_day. All is laid out again from those.

const GameProps := preload("res://world/game_props.gd")
const HornGlow := preload("res://systems/horn_glow.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const PonyNavScript := preload("res://world/pony_nav.gd")
const Bark := preload("res://ui/bark.gd")
const MenuStyleScript := preload("res://ui/menu_style.gd")
const AfterScript := preload("res://world/beach_after.gd")
const BoatScript := preload("res://world/beach_boat.gd")
const TurtlesScript := preload("res://world/beach_turtles.gd")
const StevenScript := preload("res://world/beach_steven.gd")

const TOLL := 25
## The third day (the first is 0).
const FROM_DAY := 1
enum Step { HELLO, FIRST, CRABS, CASE, BANK, LOWEST, CHOICE, DONE }

const HER := &"sunsetshimmer"
## If you had her before there was a beach.
const OTHER := &"starlightglimmer"
## And after her: never one you have, and never, ever one you sent.
const MORE: Array[StringName] = [&"minuette", &"lyra", &"cheerilee", &"redheart"]
const CAMP := Vector2(-17.0, 17.0)
## The rows, and the place in them that has nothing in it.
const ROWS := Vector2(-17.0, 26.6)
const ROW_N := Vector2i(10, 5)
const EMPTY := Vector2i(6, 2)
const PITCH := Vector2(1.35, 1.25)
const FIRST_AT: Array[Vector2] = [Vector2(-22.0, 70.0), Vector2(11.0, 92.0), Vector2(-20.0, 118.0)]
const CRAB_HOME: Array[Vector2] = [Vector2(-14.0, 60.0), Vector2(18.0, 74.0), Vector2(-28.0, 92.0)]
const NAMED: Array[String] = ["Blossomforth", "Sea Swirl", "Cherry Berry", "Lemon Hearts", "Cloud Kicker", "Merry May", "Rainbowshine", "Daisy", "Sassaflash"]
const HATS: Array[Color] = [Color(0.95, 0.36, 0.42), Color(0.30, 0.66, 0.90), Color(0.98, 0.76, 0.24), Color(0.62, 0.48, 0.90)]
## The bank round them: how many lengths, and which of them are yours to pack.
const BANKS := 11
const GAPS: Array[int] = [1, 4, 6, 9]
const PATS := 3
const KEEP := Vector4(-17.0, 26.6, 9.4, 7.3)
const SPRING := 0.90
const LOWEST_AT := -6.6
const MOON_NAME := Vector2(-16.4, 37.6)
const TAG_AT := Vector2(3.4, 252.3)
## While you make up your mind she stands here: not at the empty place, and not at the sea.
const WAITS := Vector2(-5.2, 31.6)

var beach: Node3D
var ranch: Node3D
var player: CharacterBody3D
var tide: Node3D
var her: StageActor
var step := Step.HELLO
## What she has on her back: {n, kind, id}.
var load_: Array[Dictionary] = []
## Lying on the sand to be dug: {n, at, kind, id}.
var finds: Array[Dictionary] = []
var crabs: Array[Dictionary] = []
var running := false
var outran := false
var _busy := false
var _laid := false
var _day := 0
var _tune: StringName = &"hush"
## The visits after (world/beach_after.gd).
var after: Node3D
## The boat trip, on any later day (world/beach_boat.gd).
var boat: Node3D
## The nest, every other later day (world/beach_turtles.gd).
var turtles: Node3D
## Who is on vacation here, any later day (world/beach_steven.gd).
var steven: Node3D


func setup(beach_: Node3D, ranch_: Node3D, player_: CharacterBody3D) -> void:
	name = "BeachStory"
	beach = beach_
	ranch = ranch_
	player = player_
	tide = beach.get("tide")
	tide.connect("took_her", _taken)
	tide.connect("turned", _turned)
	after = AfterScript.new()
	add_child(after)
	after.call("setup", self)
	boat = BoatScript.new()
	add_child(boat)
	boat.call("setup", self)
	turtles = TurtlesScript.new()
	add_child(turtles)
	turtles.call("setup", self)
	steven = StevenScript.new()
	add_child(steven)
	steven.call("setup", self)
	_gate()


# --- the book ---------------------------------------------------------------------------------------

func _story() -> Object:
	var gs: Object = ranch.get("_game_state")
	return gs.get("story") if gs != null else null


func flag(id: String) -> bool:
	return _story() != null and bool(_story().call("has_flag", id))


func set_flag(id: String) -> void:
	if _story() != null:
		_story().call("set_flag", id)


func get_v(id: String, d: Variant = 0) -> Variant:
	return _story().call("get_var", id, d) if _story() != null else d


func set_v(id: String, v: Variant) -> void:
	if _story() != null:
		_story().call("set_var", id, v)


## The pony on the beach: the one you met here, or the first who is neither yours nor sent.
func who() -> StringName:
	var met := StringName(String(get_v("beach_who", "")))
	if met != &"":
		return met
	if flag("beach_hers"):
		return HER
	var had := StageActor.gone(ranch).map(func(id: Variant) -> StringName: return StringName(str(id)))
	if ranch.has_method("_owned_named_ids"):
		had.append_array((ranch.call("_owned_named_ids") as Array).map(func(id: Variant) -> StringName: return StringName(String(id))))
	for id: StringName in [HER, OTHER] + MORE:
		if not had.has(id):
			return id
	return HER


## Who went to Sunny Acres.
func sent() -> Array:
	if not ranch.has_method("_delivered_named_ids"):
		return []
	return (ranch.call("_delivered_named_ids") as Array).map(func(id: Variant) -> StringName: return StringName(String(id)))


## Whoever it was, you sent her: nothing of her is here again but her name.
func gone() -> bool:
	return flag("beach_met") and StageActor.is_gone(ranch, who())


## The names on the tags: those you sent first.
func names() -> Array[String]:
	var out: Array[String] = []
	for id: Variant in (ranch.call("_delivered_named_ids") if ranch.has_method("_delivered_named_ids") else []):
		var path := "res://data/ponies/%s.tres" % id
		if ResourceLoader.exists(path):
			out.append(String((load(path) as Resource).get("display_name")))
	for n in NAMED:
		if not out.has(n):
			out.append(n)
	return out


func is_open() -> bool:
	return flag("beach_open")


## From the day she could pay: the walk to the box is time enough to put it up a piece at a time.
func may_build() -> bool:
	return is_open() or _day >= FROM_DAY


## Where one of the two visits after wants you: the toll box; once you have been to it, on into the hill behind it
## (human_days.gd, 2026-12-25: she stood at the box, and nothing there was to be done). Or null.
var _past_the_box := false
var _way_in: Node3D


func lead() -> Node3D:
	if after == null or not bool(after.call("calls")):
		_past_the_box = false
		return null
	var p := player.global_position
	if not _past_the_box and Vector2(p.x - box.global_position.x, p.z - box.global_position.z).length() > 7.0:
		return box
	_past_the_box = true
	if _way_in == null:
		_way_in = Node3D.new()
		add_child(_way_in)
	_way_in.global_position = way_in(p, beach.get("MOUTH"), beach.get("TUNNEL"))
	return _way_in


## The next bend of the tunnel ahead of you, from its mouth on.
static func way_in(p: Vector3, mouth: Vector3, tunnel: Array) -> Vector3:
	var at := mouth
	for t: Vector2 in tunnel:
		at = mouth + Vector3(t.y, 0.0, -t.x)
		if at.x > p.x + 2.6:
			break
	return at


func tune() -> StringName:
	return _tune


func tick(phase: int, day: int) -> void:
	_day = day
	if is_open() and _board != null and not _busy:
		# (A save was read after the board went up.)
		_board.queue_free()
		_board = null
	if (not is_open() and day >= FROM_DAY or bool(after.call("gull_wanted"))) and not Cinematic.is_playing():
		_call_her()
	after.call("tick", phase, day)
	if comes_home() and not flag("beach_hers") and not bool(beach.get("inside")) and not Cinematic.is_playing():
		var p := player.global_position
		if p.x < 127.0 and Vector2(p.x - 121.0, p.z + 3.0).length() < 16.0 or knows() and p.x > 90.0 and p.x < 127.0 and absf(p.z + 9.0) < 26.0:
			_give_her()


## She has seen the card.
func knows() -> bool:
	return flag("beach_laid") or flag("beach_knot")


## She will walk back with you now. (If the sea has the card she wants one more low tide first.)
func comes_home() -> bool:
	return flag("beach_done") and _left_off() == "" and (knows() or _day > int(get_v("beach_day", 0)))


## The end of it, if the game was closed in the middle: it is seen before she comes away with you.
func _left_off() -> String:
	for k: String in ["beach_laid", "beach_knot", "beach_let_go"]:
		if bool(_story().call("is_unseen", k)):
			return k
	return ""


func _see_it_out() -> void:
	if _left_off() == "beach_let_go":
		# At the edge of the water, wherever that is now.
		var q := Vector2(2.0, 38.5)
		while q.y < 90.0 and float(tide.call("depth", q.x, q.y + 1.6)) <= 0.0:
			q.y += 0.5
		ranch.call("_place_player", _w(q, 0.05), beach.call("yaw_to", q, q + Vector2(0, 9)))
	_have_moon()
	match _left_off():
		"beach_laid":
			_show_her()
		"beach_knot":
			_show_cord()
		"beach_let_go":
			_let_go()


# --- the toll ---------------------------------------------------------------------------------------

var box: Node3D
var _board: Node3D


func _gate() -> void:
	var m: Vector3 = beach.get("MOUTH")
	box = GameProps.make(&"bch_box")
	add_child(box)
	var at := Vector3(125.6, 0.0, -4.4)
	at.y = float(beach.get("rnl").call("surface_at", at.x, at.z)) - 0.05
	box.global_position = at
	box.rotation.y = PI * 0.5 + 0.25
	beach.call("_solid", box, LayersScript.PROPS)
	if is_open():
		return
	_board = GameProps.make(&"bch_sluice")
	add_child(_board)
	_board.global_position = m + Vector3(0.45, 0.0, 0.0)
	_board.rotation.y = PI * 0.5
	var body := StaticBody3D.new()
	body.collision_layer = LayersScript.PROPS
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(5.2, 4.4, 0.4)
	cs.shape = b
	cs.position.y = 2.2
	body.add_child(cs)
	_board.add_child(body)


## Into the box; the board goes up, and the light that comes down the river is another color.
func pay() -> bool:
	var eco: Object = ranch.get("_economy")
	if eco == null or not bool(eco.call("spend", TOLL)):
		ranch.call("_toast", "%d bits to go through" % TOLL)
		return true
	set_flag("beach_open")
	_snd("coin", box.global_position + Vector3(0, 1.3, 0), 2.0)
	_open_board()
	return true


func _open_board() -> void:
	_busy = true
	var b := _board
	_board = null
	var m: Vector3 = beach.get("MOUTH")
	var ground := func(x: float, z: float, up: float) -> Vector3:
		return Vector3(x, maxf(float(beach.get("rnl").call("surface_at", x, z)), 0.9) + up, z)
	await Cinematic.shared(get_tree()).play([
		{"from": ground.call(118.0, -5.4, 1.5), "to": ground.call(120.0, -7.0, 1.3), "look": m + Vector3(0, 2.6, 0), "time": 4.2, "fov": 48.0,
			"call": func() -> void:
				var tw := b.create_tween()
				tw.tween_interval(0.7)
				tw.tween_callback(_snd.bind("sluice", b.global_position + Vector3(0, 2, 0), 3.0))
				tw.tween_property(b, "position:y", b.position.y + 3.72, 2.3).set_trans(Tween.TRANS_SINE)
				tw.parallel().tween_property(b, "scale:y", 0.24, 2.3).set_trans(Tween.TRANS_SINE)},
	], {"freeze": [player], "host": ranch})
	b.queue_free()
	_busy = false


## A gull with a party hat on (world/gull.gd). It keeps a little ahead of you along the road, low; if you stop it
## wheels, and comes down where you can see it, and calls; and it is up again before you reach it.
const GullScript := preload("res://world/gull.gd")
const AHEAD := 12.0
var _guide: Node3D
var _way := Vector3.INF
var _road := PackedVector3Array()
var _still := 0.0
var _cry := 2.0
var _was_at := Vector3.INF


func _call_her() -> void:
	var p := player.global_position
	if p.x > 200.0 or p.y < -20.0 or not PonyNavScript.is_ready() or int(ranch.get("_world").call("phase")) == 3:
		return
	var end := Vector3(124.0, 1.2, -4.4)
	if p.distance_to(end) < 5.0:
		return
	var road: PackedVector3Array = PonyNavScript.route(p, end)
	if road.size() < 2:
		return
	var left := AHEAD
	var to := end
	for i in road.size() - 1:
		var l := road[i].distance_to(road[i + 1])
		if l >= left:
			to = road[i].lerp(road[i + 1], left / l)
			break
		left -= l
	to.y = _surface(to.x, to.z)
	_way = to
	_road = road
	if _guide == null:
		_guide = GullScript.new()
		add_child(_guide)
		_guide.call("setup", _surface, _snd, 1.55)
		_hat(_guide.call("head"), HATS[0], Vector3(0, 0.196, -0.055), 0.27)
		# In from the side of the road, over your head.
		var side := (to - p).cross(Vector3.UP).normalized()
		var from := p - (to - p).normalized() * 14.0 + side * 9.0 + Vector3(0, 8.0, 0)
		_guide.call("start", from, atan2(from.x - to.x, from.z - to.z))
		_guide.call("call_out", "gull_3", 1.0)


func _surface(x: float, z: float) -> float:
	return float(beach.get("rnl").call("surface_at", x, z))


func _lead(delta: float) -> void:
	if _guide == null:
		return
	var p := player.global_position
	var g := _guide.global_position
	_guide.set("ears", p)
	if is_open() and not bool(after.call("gull_wanted")):
		# Its work is done: over the arch and away.
		_guide.call("go", Vector3(190.0, 16.0, -12.0), 8.5)
		_guide.call("step", delta)
		if g.x > 150.0:
			_guide.queue_free()
			_guide = null
		return
	if _way == Vector3.INF:
		return
	var pace := p.distance_to(_was_at) / maxf(delta, 0.001) if _was_at != Vector3.INF else 0.0
	_was_at = p
	_still = _still + delta if pace < 1.2 else 0.0
	var far := Vector2(_way.x - g.x, _way.z - g.z).length()
	var off := Vector2(p.x - g.x, p.z - g.z).length()
	_cry -= delta
	var high := _way + Vector3(0, 2.9, 0)
	# THERE: it sits on the toll box, and stays.
	if _way.distance_to(Vector3(124.0, _way.y, -4.4)) < 0.6 and box != null:
		var perch := _perch()
		if bool(_guide.call("is_down")):
			_guide.set("look", p)
			if g.distance_to(perch) > 1.0:
				_guide.call("go", perch + Vector3(0, 2.0, 0), 5.5)
		elif int(_guide.get("state")) == GullScript.FLY:
			var near := Vector2(perch.x - g.x, perch.z - g.z).length()
			if near < 6.0:
				_guide.call("land", perch)
			else:
				_guide.call("go", (_along(g, 4.0) if near > 13.0 else perch) + Vector3(0, 1.8, 0), 6.0)
		if _cry <= 0.0 and off < 40.0:
			_cry = randf_range(6.0, 10.0)
			_guide.call("call_out", ["gull_1", "gull_2", "gull_5", "gull_3"][randi() % 4], 1.0)
		_guide.call("step", delta)
		return
	if bool(_guide.call("is_down")):
		_guide.set("look", p)
		if _cry <= 0.0 and off < 40.0:
			_cry = randf_range(5.0, 9.0)
			_guide.call("call_out", ["gull_1", "gull_2", "gull_5", "gull_6", "gull_3"][randi() % 5], 1.0)
		if off < 6.5 or off > 45.0 or far > 9.0 and _still < 0.3:
			_guide.call("go", high, 6.5)
			_cry = 0.0 if _cry < 3.0 else 1.5
	elif int(_guide.get("state")) == GullScript.FLY:
		if _cry <= 0.0:
			_cry = randf_range(6.0, 11.0)
			_guide.call("call_out", ["gull_1", "gull_2", "gull_4", "gull_5"][randi() % 4], -2.0)
		if far < 8.0 and _still > 1.2 and off > 8.0 and far > 2.0 and _room_at(_way):
			_guide.call("land", _way)
			_cry = 2.2
		elif far < 7.0:
			_guide.call("wheel", high, 5.0, 5.6)
		else:
			_guide.call("go", _along(g, 3.2) + Vector3(0, 2.6, 0), clampf(far * 0.6, 5.6, 8.5))
	_guide.call("step", delta)


## This far on from where it is, by the road and no farther than it leads you: not straight over, that is through
## the corner of a house.
func _along(g: Vector3, on: float) -> Vector3:
	var best := INF
	var at := 0.0
	var gone := 0.0
	for i in _road.size() - 1:
		if gone > AHEAD:
			break
		var q := Geometry3D.get_closest_point_to_segment(Vector3(g.x, 0, g.z), _road[i] * Vector3(1, 0, 1), _road[i + 1] * Vector3(1, 0, 1))
		var d := q.distance_to(Vector3(g.x, 0, g.z))
		if d < best:
			best = d
			at = gone + q.distance_to(_road[i] * Vector3(1, 0, 1))
		gone += _road[i].distance_to(_road[i + 1])
	var left := minf(at + on, AHEAD)
	for i in _road.size() - 1:
		var l := _road[i].distance_to(_road[i + 1])
		if l >= left:
			var to := _road[i].lerp(_road[i + 1], left / maxf(l, 0.001))
			return Vector3(to.x, _surface(to.x, to.z), to.z)
		left -= l
	return _way


var _top := Vector3.INF
func _perch() -> Vector3:
	if _top == Vector3.INF:
		var b := AABB()
		for mi: MeshInstance3D in box.find_children("*", "MeshInstance3D", true, false):
			var one := mi.global_transform * mi.get_aabb()
			b = one if b.size == Vector3.ZERO else b.merge(one)
		_top = Vector3(b.get_center().x, b.end.y, b.get_center().z)
	return _top


## Room to stand: dry, and nothing over it.
func _room_at(at: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var b := SphereShape3D.new()
	b.radius = 0.7
	q.shape = b
	q.transform.origin = at + Vector3(0, 1.2, 0)
	q.collision_mask = LayersScript.PROPS
	return not Wade.wet_at(at.x, at.z) and get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


# --- laying it out ----------------------------------------------------------------------------------

var tags: Node3D
var _names: Array[Dictionary] = []
var _set: Node3D
var _hole: Node3D


func pieces() -> Array[Callable]:
	var out: Array[Callable] = [func() -> void:
		PonyVisuals.order(load("res://data/ponies/%s.tres" % who()) as PonyData)
		for id: String in ["bch_tag", "bch_moon_tag", "bch_hat", "bch_crab", "bch_bank", "bch_case", "bch_castle"]:
			GameProps.make(StringName(id)).free(),
		_lay_camp, _lay_things, _lay_rows]
	for i in ROW_N.x * 2:
		out.append(_write_card)
	out.append_array([_lay_hole, _lay_prints, _lay_names, _stand_her])
	out.append_array(steven.call("pieces"))
	out.append_array([func() -> void:
		_laid = true
		lay()])
	return out


func may_step(next: Callable) -> bool:
	return next.get_method() != &"_stand_her" or PonyVisuals.ordered_ready(load("res://data/ponies/%s.tres" % who()) as PonyData)


func _root() -> Node3D:
	return beach.get("root")


func _put(id: StringName, at: Vector2, yaw := 0.0, s := 1.0, up := 0.0, on: Node3D = null) -> Node3D:
	var n := GameProps.make(id)
	(on if on != null else _root()).add_child(n)
	n.position = Vector3(at.x, float(beach.call("h", at.x, at.y)) + up, at.y)
	n.rotation.y = yaw
	n.scale = Vector3.ONE * s
	return n


var hats: Array[Node3D] = []
var cases: Array[Node3D] = []


func _lay_camp() -> void:
	beach.call("_solid", _put(&"bch_camp", CAMP + Vector2(0, -1.5)), LayersScript.PROPS)
	_put(&"bch_castle", Vector2(-9.4, 19.0), 0.6, 1.0)
	_put(&"bch_castle", Vector2(-7.4, 20.6), 2.0, 0.6)
	_put(&"bch_log", Vector2(-13.0, 20.4), 0.2, 0.9)


func _lay_things() -> void:
	# What else has come in, sorted.
	for i in 7:
		hats.append(_put(&"bch_hat", Vector2(-22.2 - 0.62 * (i % 4), 18.6 + 0.62 * (i / 4)), i * 0.8, 0.95))
		GameProps.tint(hats[i], HATS[i % 4])
	for i in 4:
		cases.append(_put(&"bch_case", Vector2(-24.6, 21.4 + 0.75 * i), PI * 0.5 + 0.04 * i, 1.0))
		GameProps.tint(cases[i], [Color(0.86, 0.42, 0.36), Color(0.36, 0.62, 0.70), Color(0.92, 0.74, 0.36), Color(0.56, 0.46, 0.72)][i])


## Somepony walks from the arch to the water and back, over and over.
func _lay_prints() -> void:
	var c := Curve2D.new()
	for q: Vector2 in [Vector2(-3.0, 7.0), Vector2(-5.0, 16.0), Vector2(-6.6, 28.0), Vector2(-9.5, 38.0), Vector2(-13.6, line_at(-14.6, -0.7) - 1.6)]:
		c.add_point(q, Vector2(0.4, -3.0), Vector2(-0.4, 3.0))
	var mm: Array = []
	for side: float in [-0.55, 0.45]:
		var s := 0.0
		while s < c.get_baked_length() - 1.0:
			var a := c.sample_baked(s)
			var d := (c.sample_baked(s + 0.7) - a).normalized() * (1.0 if side > 0.0 else -1.0)
			var q := a + d.orthogonal() * absf(side) + Vector2(sin(s * 1.7), cos(s)) * 0.12
			var up := Vector3(float(beach.call("h", q.x - 0.5, q.y)) - float(beach.call("h", q.x + 0.5, q.y)), 1.0, float(beach.call("h", q.x, q.y - 0.5)) - float(beach.call("h", q.x, q.y + 0.5))).normalized()
			var f := Vector3(d.x, 0, d.y)
			f = (f - up * f.dot(up)).normalized()
			mm.append(Transform3D(Basis(up.cross(f), up, f), Vector3(q.x, float(beach.call("h", q.x, q.y)) + 0.025, q.y)))
			s += 1.45
	# Four prints of a walk, 1.3 long: flat, a shade darker than the sand, each open at the heel.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f: Vector2 in [Vector2(-0.17, -0.45), Vector2(0.17, -0.12), Vector2(-0.16, 0.2), Vector2(0.18, 0.52)]:
		var rim: Array[Vector3] = []
		for i in 13:
			var a := TAU * i / 12.0
			rim.append(Vector3(f.x + sin(a) * 0.088, 0.0, f.y + cos(a) * (0.115 if cos(a) > 0.0 else 0.075)))
		for i in 12:
			for v: Vector3 in [Vector3(f.x, 0.0, f.y - 0.03), rim[i + 1], rim[i]]:
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var dent := StandardMaterial3D.new()
	dent.albedo_color = Color(0.50, 0.27, 0.16, 0.30)
	dent.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dent.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dent.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.set_surface_override_material(0, dent)
	beach.call("_many", mi.mesh, mi, mm, 60.0)
	mi.free()


## Where a tag lies: column, row.
func place_of(c: Vector2i) -> Vector2:
	return ROWS + Vector2((c.x - (ROW_N.x - 1) * 0.5) * PITCH.x, (c.y - (ROW_N.y - 1) * 0.5) * PITCH.y)


## A card on the sand, its face to somepony who comes up from the sea... or down to it.
func _flat_card(id: StringName, at: Vector2, s := 1.9) -> Node3D:
	var n := _put(id, at, 0.0, 1.0, 0.09)
	n.basis = Basis(Vector3(-1, 0, 0), Vector3(0, -0.34, 0.94).normalized(), Vector3(0, 0.94, 0.34).normalized()).scaled(Vector3.ONE * s)
	return n


## Every card in the rows: {at, row}, in the order of the picture they are drawn in; and the names, by row.
var cards: Array[Dictionary] = []
var _cards_mm: MultiMesh
var _card_names: Array[Dictionary] = []


## Nobody keeps them: the sea has them back, a row at a time, the lowest first. This many are left.
func rows_left(n: int) -> void:
	if _cards_mm == null:
		return
	for i in cards.size():
		var on := int(cards[i].row) < n
		_cards_mm.set_instance_transform(i, cards[i].xf if on else Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -40, 0)))
	for l in _card_names:
		(l.n as Node3D).visible = int(l.row) < n
	if _more != null:
		_more.visible = n >= ROW_N.y


func _lay_rows() -> void:
	tags = Node3D.new()
	_root().add_child(tags)
	var src := GameProps.make(&"bch_tag")
	var mi := src.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var xfs: Array[Transform3D] = []
	var all := names()
	var k := 0
	for r in ROW_N.y:
		for c in ROW_N.x:
			if Vector2i(c, r) == EMPTY:
				continue
			var at := place_of(Vector2i(c, r))
			var b := Basis(Vector3(-1, 0, 0), Vector3(0, -0.34, 0.94).normalized(), Vector3(0, 0.94, 0.34).normalized())
			cards.append({"at": at, "row": r})
			xfs.append(Transform3D(b.scaled(Vector3.ONE * 1.9), Vector3(at.x, float(beach.call("h", at.x, at.y)) + 0.09, at.y)))
			if r == EMPTY.y or r == EMPTY.y + 1:
				if k < all.size():
					_to_write.append({"row": r, "name": all[k], "at": at})
				k += 1
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mi.mesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
		cards[i]["xf"] = xfs[i]
	_cards_mm = mm
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mi.get_surface_override_material(0)
	tags.add_child(mmi)
	src.free()


## The next of the names in front of the cards. (One a frame: the letters are drawn the first time they are used, and all
## of them in one were 20 ms.)
var _to_write: Array[Dictionary] = []


func _write_card() -> void:
	if _to_write.is_empty():
		return
	var c: Dictionary = _to_write.pop_front()
	c["n"] = SandWriting.new()
	_card_names.append(c)
	tags.add_child(c.n)
	card_name(c, c.name)


## The small name in front of a card, lying on the sand as the big ones do, and never into the next card's.
func card_name(c: Dictionary, text: String) -> void:
	c["name"] = text
	var wide := MenuStyleScript.title_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, SandWriting.SIZE).x / 60.0
	(c.n as SandWriting).write(text, minf(0.11, (PITCH.x - 0.18) / maxf(wide, 0.01)), c.at + Vector2(0, -0.54), func(x: float, z: float) -> float: return float(beach.call("h", x, z)))


func _lay_hole() -> void:
	# The one place kept clear: swept, with a ring of small shells.
	_hole = Node3D.new()
	tags.add_child(_hole)
	var e := place_of(EMPTY)
	for i in 9:
		var a := TAU * i / 9.0
		GameProps.tint(_put(&"bch_shell", e + Vector2(cos(a) * 0.56, sin(a) * 0.52), a, 0.42, 0.02, _hole), Color(1.0, 0.93, 0.88))


const SandWriting := preload("res://world/sand_writing.gd")
func _in_sand(text: String, at: Vector2) -> SandWriting:
	var l := SandWriting.new()
	_root().add_child(l)
	l.write(text, 0.62, at, func(x: float, z: float) -> float: return float(beach.call("h", x, z)))
	return l


## How far down the sand it is `y` high, on that line.
func line_at(x: float, y: float) -> float:
	var z := 36.0
	while z < 70.0 and float(beach.call("h", x, z)) > y:
		z += 0.25
	return z


func _lay_names() -> void:
	var all := names()
	for i in 4:
		var x: float = [-9.0, -14.6, -20.4, -26.0][i]
		var z := line_at(x, float(tide.get("HIGH_AT")) - 0.06)
		var l := _in_sand(all[i] if i != 1 or all.size() < 2 else ("Blossomforth" if all.has("Blossomforth") else all[1]), Vector2(x, z))
		var y := float(beach.call("h", x, z))
		_names.append({"n": l, "at": Vector2(x, z), "a": 1.0, "y": y})


func _stand_her() -> void:
	her = StageActor.spawn(self, who(), _w(CAMP + Vector2(1.6, 4.0)))
	her.add_to_group(&"can_win")  # actors/player/catch_mark.gd
	her.face(_w(Vector2(-14.0, 60.0)))
	(tide.get("ringed") as Array).append(her)


func _w(q: Vector2, up := 0.02) -> Vector3:
	return beach.call("at", q.x, q.y, up)


## Everything as the book has it. `put_her`: and she where that turn begins with her (you have just come, or a save was
## read). Not after a scene: she is where it left her, and walks (owner 2026-12-24: "make like where ponies are before
## they and after they enter the cutscene make sense").
func lay(put_her := true) -> void:
	if not _laid:
		return
	step = int(get_v("beach_step", 0)) as Step
	_clear()
	running = false
	tide.set("gentle", false)
	tide.set("dry_z", 39.0)
	_leak(0.0)
	var got := int(get_v("beach_got", 0))
	match step:
		Step.FIRST:
			for i in 3:
				if not got & (1 << i):
					_bury(&"tag" if i != 1 else &"hat", FIRST_AT[i], i)
		Step.CRABS:
			for i in 3:
				if not got & (1 << i):
					_crab(i, CRAB_HOME[i])
		Step.CASE:
			_float_case()
		Step.CHOICE:
			_have_moon()
		Step.DONE:
			_today()
	_extras()
	if step > Step.BANK:
		_raise_bank(true)
	if step >= Step.DONE and flag("beach_laid"):
		_lay_moon()
	(tide.get("drawn_to") as Array).clear()
	for f in finds:
		(tide.get("drawn_to") as Array).append(f.at)
	if her != null:
		her.visible = not flag("beach_hers")
		if not her.visible:
			her.global_position = _w(Vector2(-17, -30))
			her.remove_from_group(&"can_win")
		elif put_her:
			_her_place()
	if flag("beach_knot"):
		for n in _names:
			n.a = 0.0
		_cases_away()
	_packed()


func _clear() -> void:
	for f in finds:
		(f.n as Node3D).queue_free()
	finds.clear()
	for c in crabs:
		(c.n as Node3D).queue_free()
	crabs.clear()
	for l in load_:
		(l.n as Node3D).queue_free()
	load_.clear()
	if _case != null:
		_case.queue_free()
		_case = null


func go_to(s: Step) -> void:
	set_v("beach_step", int(s))
	set_v("beach_got", 0)
	lay(false)


func _got(i: int) -> int:
	var got := int(get_v("beach_got", 0)) | (1 << i)
	set_v("beach_got", got)
	return got


## She has come in, or gone home. Whatever was half done is as the book has it.
func arrived(on: bool) -> void:
	if not _laid:
		return
	_tune = &"hush"
	_bank_on = false
	_out = false
	_breaks = false
	_said_far = false
	if _tag != null:
		_tag.queue_free()
		_tag = null
	beach.set("chill", 0.0)
	tide.set("quiet", 0.0)
	tide.set("wall_h", 0.0)
	tide.call("let_run")
	(beach.get("color") as Node3D).visible = true
	lay()
	if on and step == Step.HELLO:
		_her_at(Vector2(-13.6, _names[1].at.y - 1.6), _names[1].at + Vector2(0, 8))
	after.call("arrived", on)
	boat.call("arrived", on)
	steven.call("new_visit")


# --- every frame ------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if player == null:
		return
	_lead(delta)
	if not _laid or not bool(beach.get("inside")):
		return
	_wash_names(delta)
	_walk(delta)
	_carry(delta)
	if step == Step.CASE:
		_bob_case(delta)
		# Up on the wreck, waiting for it: it does not keep her waiting.
		var up := (beach.call("local", player.global_position) as Vector3) - (beach.get("wreck") as Node3D).position
		_deck_t = _deck_t + delta if load_.is_empty() and up.y > 1.6 and Vector2(up.x, up.z).length() < 7.0 else 0.0
		# (Filmed 2026-12-31: 43 s on the deck with nothing to do. Now about 18: the bell, and it comes in twice as fast.)
		if _deck_t > 1.0:
			tide.call("turn_soon")
		tide.set("hurry", 2.2 if _deck_t > 1.0 else 1.0)
	elif float(tide.get("hurry")) != 1.0:
		tide.set("hurry", 1.0)
	if running:
		_run(delta)
	if _bank_on:
		_hold(delta)
	if _busy or Cinematic.is_playing() or bool(tide.get("carrying")) or bool(after.call("is_on")):
		return
	if her != null and her.visible and _left_off() != "" and player.is_on_floor():
		_see_it_out()
		return
	for c in crabs:
		_scuttle(c, delta)
	var q: Vector2 = beach.call("here")
	var near := her != null and her.visible and _here(her).distance_to(q) < 7.5
	match step:
		Step.HELLO:
			if _here(her).distance_to(q) < 9.5:
				_meet()
		Step.FIRST:
			if finds.is_empty() and load_.is_empty() and near:
				_good_tide()
		Step.CRABS:
			if crabs.is_empty() and load_.is_empty() and near:
				_knock()
		Step.BANK:
			if not _bank_on and near and not bool(tide.call("going")):
				_spring()
		Step.LOWEST:
			if not running and not _out and not _breaks and near and not bool(tide.call("going")):
				_lowest()
	if not load_.is_empty() and step not in [Step.LOWEST, Step.CHOICE] and q.distance_to(ROWS) < 8.6:
		_lay_down()
	_far_word(q)
	_beckon(delta, q)
	_wander(delta, q)


## WHAT YOU ARE DOING, in so many words, and how much of it is done (owner 2026-12-24: "the tag things in the sand,
## it isn't clear what it is when you're doing it").
func job() -> String:
	match step:
		Step.FIRST:
			var have := 3 - finds.size()
			return "Dig up washed-up name tags: %d of 3" % have if have < 3 else "Bring the tags back to her"
		Step.CRABS:
			var got := 3 - crabs.size()
			return "Get the tags back from the crabs: %d of 3" % got if got < 3 else "Bring the tags back to her"
		Step.BANK:
			return "Pack the gaps before the sea gets in" if _bank_on else ""
		Step.LOWEST:
			return "Go on alone: see what lies far out" if _out and not running else ""
		Step.CHOICE:
			return "Her card: the empty place, the sea, or show her its cord"
		Step.DONE:
			return "Take her home: out through the tunnel" if comes_home() and not flag("beach_hers") else ""
	return ""


func _job() -> void:
	var hud := ranch.get_node_or_null(^"HUD")
	if hud != null and hud.has_method("toast_now") and job() != "":
		hud.call("toast_now", job())


## SHE WANTS YOU (owner 2026-12-24: "it's not clear you should talk to her again after 3 items"): whenever the next
## thing begins with her and not with you, she wears the town's gold bubble, she leaves her writing, and she calls.
func waits_for_you() -> bool:
	match step:
		Step.FIRST:
			return finds.is_empty()
		Step.CRABS:
			return crabs.is_empty()
		Step.CASE:
			return not load_.is_empty()
		Step.BANK:
			return not _bank_on and not bool(tide.call("going"))
		Step.LOWEST:
			return not running and not _out and not _breaks and not bool(tide.call("going"))
	return false


var _light: Node3D
var _beckon_t := 0.8
func _beckon(delta: float, q: Vector2) -> void:
	var on := her != null and her.visible and waits_for_you()
	if _light != null and not is_instance_valid(_light):
		_light = null
	if not on:
		if _light != null:
			_light.visible = false
		_beckon_t = 0.8
		return
	if _light == null:
		var people: Object = ranch.get("people")
		if people == null:
			return
		_light = people.call("news_marker")
		add_child(_light)
	_light.visible = true
	# (Bigger with distance: the sand is a hundred metres long.)
	var k := clampf(player.global_position.distance_to(her.global_position) / 12.0, 1.0, 5.0)
	_light.scale = Vector3.ONE * k
	_light.global_position = her.global_position + Vector3(0, 2.6 + 0.3 * k + 0.06 * sin(Time.get_ticks_msec() * 0.004), 0)
	_beckon_t -= delta
	if _beckon_t <= 0.0 and _here(her).distance_to(q) > 7.0:
		_beckon_t = 9.0
		bark("That's all of them! Bring them here!" if not load_.is_empty() else "Over here! Come and see!", 3.4)


func _here(n: Node3D) -> Vector2:
	var l: Vector3 = beach.call("local", n.global_position)
	return Vector2(l.x, l.z)


# --- she walks, and she writes ----------------------------------------------------------------------

var _to := Vector2.INF
var _look := Vector2.INF
var _pace := 2.3
var _clip: StringName = &""


func _her_at(at: Vector2, look: Vector2) -> void:
	if her == null:
		return
	her.global_position = _w(at)
	her.face(_w(look))
	_to = Vector2.INF
	_play(&"idle")


func _play(c: StringName) -> void:
	if _clip != c and her != null:
		_clip = c
		her.clip(c)


func _her_place() -> void:
	match step:
		Step.HELLO:
			_her_at(Vector2(-13.6, _names[1].at.y - 1.6), _names[1].at + Vector2(0, 8))
		Step.CHOICE:
			_her_at(WAITS, Vector2(0, 80))
		_:
			_her_at(Vector2(-10.6, 21.6), ROWS)


func _walk(delta: float) -> void:
	if her == null or not her.visible or _to == Vector2.INF:
		return
	var a := _here(her)
	var d := _to - a
	if d.length() < 0.12:
		_to = Vector2.INF
		_play(&"idle")
		if _look != Vector2.INF:
			her.face(_w(_look))
		return
	var b := a + d.normalized() * minf(d.length(), _pace * delta)
	her.global_position = _w(b)
	var w := _w(b + d) - _w(b)
	her.rotation.y = lerp_angle(her.rotation.y, atan2(-w.x, -w.z), clampf(delta * 7.0, 0.0, 1.0))
	_play(&"walk" if _pace < 3.0 else &"trot")


func _send(to: Vector2, look: Vector2, pace := 2.3) -> void:
	_to = to
	_look = look
	_pace = pace


var _said_home := false
var _home_near := 0.0
var _write_t := 0.0
var _writing_i := -1
## By herself: at low water down to the edge of the dry sand, to write; when it comes, back to the rows.
func _wander(delta: float, q: Vector2) -> void:
	if her == null or not her.visible or step in [Step.HELLO, Step.LOWEST] or _bank_on or _to != Vector2.INF:
		return
	if step == Step.CHOICE or _here(her).distance_to(q) < 5.0 and _writing_i < 0:
		var w := player.global_position - her.global_position
		her.rotation.y = lerp_angle(her.rotation.y, atan2(-w.x, -w.z), clampf(delta * 4.0, 0.0, 1.0))
		return
	if _writing_i >= 0 and waits_for_you():
		_writing_i = -1
	if _writing_i >= 0:
		_write_t -= delta
		var n := _names[_writing_i]
		if float(tide.get("level")) > float(n.y) - 0.10:
			_writing_i = -1
		elif _write_t <= 0.0:
			_write_t = 0.6
			n.a = minf(float(n.a) + 0.25, 1.0)
			HornGlow.cast(her, 0.8)
			_snd("write", her.global_position, 0.0)
			if float(n.a) >= 1.0:
				_writing_i = -1
		return
	if bool(tide.call("is_out")) and not bool(tide.call("turning")) and not waits_for_you() and not comes_home():
		for i in _names.size():
			if float(_names[i].a) < 0.9:
				var at: Vector2 = _names[i].at + Vector2(0.0, -1.5)
				if _here(her).distance_to(at) > 0.4:
					_send(at, _names[i].at + Vector2(0, 2))
				else:
					_writing_i = i
				return
	# "Can I walk back with you?" And so she does (owner 2026-12-24: "you don't catch Sunset Shimmer??").
	if comes_home() and not flag("beach_hers"):
		# (The tunnel's mouth is at 0, 0. The words are up for four seconds, and the sea is the other way: they come
		# again whenever you have gone off from it, and she keeps to the tunnel's side of you: 2026-12-27.)
		if not _said_home or q.length() > _home_near + 14.0:
			_said_home = true
			_home_near = q.length()
			_job()
		_home_near = minf(_home_near, q.length())
		var a := _here(her)
		if a.distance_to(q) > 4.0:
			_send(q - q.normalized() * minf(2.4, q.length()), q, 4.6 if a.distance_to(q) > 9.0 else 2.6)
		return
	var home := Vector2(-10.6, 21.6)
	if _here(her).distance_to(home) > 0.5:
		_send(home, ROWS)


func _wash_names(delta: float) -> void:
	var lv: float = tide.get("level")
	for n in _names:
		if lv > float(n.y) + 0.03 and float(n.a) > 0.0:
			n.a = maxf(float(n.a) - delta * 0.8, 0.0)
		(n.n as SandWriting).modulate.a = 0.85 * float(n.a)


func say(key: String, text: String) -> void:
	her.speak("sunsetshimmer/beach_" + key, text, Cinematic.shared(get_tree()))


func bark(text: String, secs := 2.8) -> void:
	if her != null and her.visible:
		Bark.pop(her, text, secs, HER)


## A scene of hers: shots with their own small timers.
func _scene(shots: Array) -> void:
	_busy = true
	player.velocity = Vector3.ZERO
	var mine := Node.new()
	add_child(mine)
	_cues = mine
	await Cinematic.shared(get_tree()).play(shots, {"freeze": [player], "host": ranch})
	# Skipped: what was still to be said is not said afterwards.
	mine.queue_free()
	# (One scene may have handed on to the next by now: that one's are its own.)
	if _cues == mine:
		_cues = null
		_busy = false


var _cues: Node
func _after(secs: float, f: Callable) -> void:
	var tw := (_cues if _cues != null else self as Node).create_tween()
	tw.tween_interval(secs)
	tw.tween_callback(f)


## A lens on her face, a little to one side of straight on; further round if the player stands in it.
func _close(side := 0.7, off := 2.6, fov := 34.0, secs := 3.0, f := Callable()) -> Dictionary:
	return {"time": secs, "fov": fov, "dof": "look", "ease": "hold", "call": f, "setup": func() -> Dictionary:
		var p: Vector3 = her.face_point()
		var b: Basis = her.global_basis.orthonormalized()
		var way: Vector3 = (b.x * side - b.z * off).normalized()
		var reach := Vector2(side, off).length()
		for turn: float in [0.0, 0.2, 0.4, 0.6, -0.55, -0.75, -0.95, 0.8]:
			var d: Vector3 = way.rotated(Vector3.UP, turn * signf(side))
			if turn == 0.8 or _in_view(p, p + d * reach):
				way = d
				break
		return {"from": p + way * reach + Vector3(0, 0.08, 0), "look": p + Vector3(0, 0.02, 0)}}


## Nothing of the player's between a face and a lens, nor beside the lens.
func _in_view(face: Vector3, lens: Vector3) -> bool:
	if not player.visible:
		return true
	var a := Vector2(face.x, face.z)
	var c := Vector2(lens.x, lens.z)
	var on: Vector3 = -(player.get("visuals") as Node3D).global_basis.z.normalized()
	for s: float in [0.65, 0.3, 0.0, -0.4, -0.8]:
		var q := Vector2(player.global_position.x + on.x * s, player.global_position.z + on.z * s)
		if q.distance_to(Geometry2D.get_closest_point_to_segment(q, a, c)) < 0.62:
			return false
	return true


# --- 0: hello ---------------------------------------------------------------------------------------

func _meet() -> void:
	var n1: Vector2 = _names[1].at
	var stand := n1 + Vector2(0.9, -1.7)
	_her_at(stand, n1 + Vector2(0.4, 2.0))
	var you := n1 + Vector2(-0.4, 0.5)
	for n in _names:
		n.a = 1.0
	ranch.call("_place_player", _w(you, 0.05), beach.call("yaw_to", you, stand))
	tide.call("go", float(tide.get("HIGH_AT")) - 0.30, 0.6)
	var wide := _w(Vector2(-6.5, n1.y - 5.5), 2.2)
	await _scene([
		# Names, all along the edge of the sea, and somepony at the end of them with a stick.
		{"from": _w(Vector2(-25.0, n1.y - 3.6), 1.9), "to": _w(Vector2(-20.0, n1.y - 4.6), 1.8), "look": _w(Vector2(-13.0, n1.y + 0.6), 0.4), "time": 4.0, "fov": 48.0,
			"call": func() -> void: _snd("write", her.global_position, 2.0)},
		_close(0.7, 2.5, 34.0, 3.4, func() -> void:
			her.face(player.global_position)
			her.express(&"oh", 0.1)
			_after(0.4, func() -> void: say("careful", "Careful. You're on Blossomforth."))),
		{"from": _w(you + Vector2(-0.2, -3.4), 2.6), "look": _w(you + Vector2(0, 0.4), 0.2), "time": 2.6, "fov": 42.0},
		# And here it comes, over all of them.
		{"from": _w(Vector2(-22.5, n1.y - 2.6), 1.0), "to": _w(Vector2(-20.0, n1.y - 3.0), 1.1), "look": _w(Vector2(-13.0, n1.y + 1.2), 0.1), "time": 4.2, "fov": 50.0,
			"call": func() -> void:
				tide.call("go", float(tide.get("HIGH_AT")) + 0.16, 2.0)
				_snd("ride", _w(n1), -4.0)},
		# (WHOSE they are, in so many words: owner 2026-12-24 P35 and 12-31, "the tags in the sand ... that part was confusing".)
		_close(-0.7, 2.7, 34.0, 6.4, func() -> void:
			her.express(&"happy", 0.3)
			_after(0.2, func() -> void: say("names", "I write down everypony who went to Sunny Acres."))
			_after(3.6, func() -> void: say("takes", "The sea takes them."))),
		{"from": wide + Vector3(0, 0.6, 0), "to": _w(Vector2(-7.0, 20.6), 3.0), "look": _w(ROWS, 0.2), "time": 4.0, "fov": 52.0,
			"call": func() -> void: _after(0.3, func() -> void: say("tidy", "Then their name tags wash up. I line them up."))},
		# THE WANT (docs/AREA_DEPTH.md 2): whose the empty one is, and that she hopes it stays so.
		{"from": _w(place_of(EMPTY) + Vector2(1.3, -2.6), 2.1), "to": _w(place_of(EMPTY) + Vector2(0.7, -1.9), 1.7), "look": _w(place_of(EMPTY), 0.05), "time": 3.4, "fov": 40.0,
			"call": func() -> void: _after(0.3, func() -> void: say("place", "That place is for my friend. She went too."))},
		_close(-0.65, 2.4, 33.0, 6.2, func() -> void:
			her.express(&"shy", 0.3)
			_after(0.2, func() -> void: say("amoon", "Her tag has a moon on it."))
			_after(2.9, func() -> void: her.express(&"worried", 0.4))
			_after(3.1, func() -> void: say("hope", "I hope hers never washes up."))),
		_close(0.75, 2.6, 34.0, 5.6, func() -> void:
			her.express(&"happy", 0.2)
			say("low", "Low tide! There are three more out there.")
			_after(2.9, func() -> void: say("help", "Dig them up for me?"))),
	])
	set_v("beach_who", String(who()))
	set_flag("beach_met")
	tide.call("let_run")
	go_to(Step.FIRST)
	_job()


# --- 1: three things --------------------------------------------------------------------------------

func _bury(kind: StringName, at: Vector2, id: int, up := 0.0) -> void:
	var n := Node3D.new()
	_root().add_child(n)
	n.position = Vector3(at.x, float(beach.call("h", at.x, at.y)) + up, at.y)
	var heap := GameProps.make(&"bch_frond")
	n.add_child(heap)
	heap.scale = Vector3.ONE * 0.9
	var it := _thing(kind, id)
	n.add_child(it)
	it.name = "It"
	it.position = Vector3(0, 0.30, 0)
	it.rotation = Vector3(-0.5, 0.6 + id, 0.35)
	finds.append({"n": n, "at": at, "kind": kind, "id": id, "dug": 0})


func _thing(kind: StringName, id: int) -> Node3D:
	var n: Node3D
	match kind:
		&"tag":
			n = GameProps.make(&"bch_tag")
			n.scale = Vector3.ONE * 1.9
		&"moon":
			n = GameProps.make(&"bch_moon_tag")
			n.scale = Vector3.ONE * 1.9
		&"case":
			n = moon_case()
		&"hat":
			n = GameProps.make(&"bch_hat")
			GameProps.tint(n, HATS[id % 4])
			n.scale = Vector3.ONE * 1.4
		_:
			n = GameProps.make(StringName("bch_" + kind))
			GameProps.tint(n, (beach.get("SHELLS") as Array)[id % 5])
			n.scale = Vector3.ONE * 1.3
	return n


func _hat(on: Node3D, c: Color, at: Vector3, s: float) -> Node3D:
	var h := GameProps.make(&"bch_hat")
	on.add_child(h)
	GameProps.tint(h, c)
	h.position = at
	h.scale = Vector3.ONE * s
	h.rotation.z = 0.15
	return h


func _dig(f: Dictionary) -> void:
	f.dug = int(f.dug) + 1
	var at: Vector3 = (f.n as Node3D).global_position
	_snd("dig_%d" % (1 + randi() % 3), at, 2.0)
	_sand_up(at, 9)
	var it := (f.n as Node3D).get_node(^"It") as Node3D
	var tw := it.create_tween()
	tw.tween_property(it, "position:y", 0.30 + 0.16 * int(f.dug), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if int(f.dug) < 3:
		return
	_snd("pull", at, 3.0)
	it.reparent(self)
	finds.erase(f)
	(tide.get("drawn_to") as Array).erase(f.at)
	(f.n as Node3D).queue_free()
	if step == Step.DONE and f.kind != &"moon":
		_worth(f, it)
	else:
		_take(it, f.kind, int(f.id))


func _take(n: Node3D, kind: StringName, id: int) -> void:
	load_.append({"n": n, "kind": kind, "id": id, "t": 0.0, "from": n.global_position})
	if kind in [&"tag", &"hat"]:
		_job()


## On her back, one on another.
func _carry(delta: float) -> void:
	if load_.is_empty():
		return
	var vis := player.get_node_or_null(^"Visuals") as Node3D
	var b := (vis if vis != null else player as Node3D).global_basis.orthonormalized()
	var p := (vis if vis != null else player as Node3D).global_position
	for i in load_.size():
		var l := load_[i]
		l.t = minf(float(l.t) + delta * 3.0, 1.0)
		var to := p + Vector3(0, 1.28 + 0.24 * i, 0) + b.z * (0.42 - 0.05 * i)
		var n: Node3D = l.n
		n.global_position = (l.from as Vector3).lerp(to, l.t) + Vector3(0, sin(PI * float(l.t)) * 0.7, 0)
		var s := n.scale
		n.global_basis = (b * (Basis(Vector3.UP, 0.12 - 0.25 * i) * Basis(Vector3.RIGHT, -0.42) if l.kind in [&"tag", &"moon"] else Basis(Vector3.UP, PI + 0.3 * i))).scaled(s)


## At the rows: down they go, and she has a word for each.
func _lay_down() -> void:
	var had := load_.duplicate()
	load_.clear()
	for l in had:
		var n: Node3D = l.n
		_snd("tag", n.global_position, 0.0)
		var q := place_of(EMPTY) if l.kind == &"moon" else extra_at(int(l.id) + 3 * int(step == Step.CRABS))
		var to := _w(q, 0.1)
		var tw := n.create_tween()
		tw.tween_property(n, "global_position", to + Vector3(0, 0.7, 0), 0.3)
		tw.tween_property(n, "global_position", to, 0.18).set_ease(Tween.EASE_IN)
		tw.tween_callback(n.queue_free)
		tw.tween_callback(_extras)
		if l.kind == &"moon":
			set_flag("beach_laid")
			_lay_moon()
			continue
		if step in [Step.FIRST, Step.CRABS]:
			var got := _got(int(l.id))
			var left := 3 - (got & 1) - (got >> 1 & 1) - (got >> 2 & 1)
			if l.kind == &"hat":
				bark("Somepony had a party.")
			elif left > 0:
				var nm := names()[int(l.id) % 3 + (3 if step == Step.CRABS else 0)]
				bark("%s." % nm if step == Step.FIRST else "There you are, %s." % nm.get_slice(" ", 0))
	if had.any(func(l: Dictionary) -> bool: return l.kind == &"case"):
		_the_case()


## What you have brought her, laid down after her own: six cards (one of them a hat), and a case.
var _more: Node3D
static func extra_at(i: int) -> Vector2:
	return ROWS + Vector2(-4.0 + PITCH.x * i, PITCH.y * 3.0)


func _extras() -> void:
	if _more != null:
		_more.queue_free()
	_more = Node3D.new()
	_root().add_child(_more)
	var got := int(get_v("beach_got", 0))
	for i in 6:
		var of := Step.FIRST if i < 3 else Step.CRABS
		if step > of or step == of and got & (1 << (i % 3)):
			if i == 1:
				GameProps.tint(_put(&"bch_hat", extra_at(i), 0.3, 1.2, 0.0, _more), HATS[1])
			else:
				_flat_card(&"bch_tag", extra_at(i)).reparent(_more)
	if step > Step.CASE:
		var c := moon_case()
		_more.add_child(c)
		c.position = Vector3(-24.6, float(beach.call("h", -24.6, 24.6)), 24.6)
		c.rotation.y = PI * 0.5


## The sea has her: what she was carrying goes back where it was.
func _taken() -> void:
	if running:
		outran = false
		return
	if load_.is_empty():
		return
	var had := load_.duplicate()
	load_.clear()
	for l in had:
		(l.n as Node3D).queue_free()
	match step:
		Step.FIRST:
			for l in had:
				_bury(l.kind, FIRST_AT[int(l.id)], int(l.id))
				(tide.get("drawn_to") as Array).append(FIRST_AT[int(l.id)])
		Step.CRABS:
			for l in had:
				_crab(int(l.id), CRAB_HOME[int(l.id)])
		Step.CASE:
			_float_case()
		Step.DONE:
			_today()


func _good_tide() -> void:
	_busy = true
	await get_tree().create_timer(0.8, false).timeout
	_her_at(Vector2(-10.2, 23.4), ROWS)
	var you := Vector2(-7.9, 22.9)
	ranch.call("_place_player", _w(you, 0.05), beach.call("yaw_to", you, ROWS))
	var c1 := ROWS + Vector2(1.0, -1.0)
	var trio: Array[Node3D] = []
	for i in 3:
		var c := GameProps.make(&"bch_crab")
		_root().add_child(c)
		c.scale = Vector3.ONE * 1.3
		_hat(c, HATS[i + 1], Vector3(0, 0.40, -0.02), 0.62)
		var q := ROWS + Vector2(1.9 - 2.4 * i, 4.2)
		c.position = Vector3(q.x, float(beach.call("h", q.x, q.y)), q.y)
		c.rotation.y = PI
		c.visible = false
		trio.append(c)
	await _scene([
		{"from": _w(Vector2(-6.6, 27.6), 1.9), "to": _w(Vector2(-7.2, 26.0), 1.7), "look": her.global_position + Vector3(0, 0.9, 0), "time": 2.8, "fov": 44.0,
			"call": func() -> void:
				her.clip(&"look")
				_after(0.3, func() -> void: say("none", "None of them hers."))},
		# (So that the one that is not cut is something you can see for yourself.)
		{"from": _w(place_of(Vector2i(7, 4)) + Vector2(0.5, 1.9), 0.95), "to": _w(place_of(Vector2i(5, 4)) + Vector2(0.1, 1.9), 0.9), "look": _w(place_of(Vector2i(7, 4)) + Vector2(0.0, 0.3), 0.1), "look_to": _w(place_of(Vector2i(5, 4)) + Vector2(-0.3, 0.3), 0.1), "time": 3.4, "fov": 36.0,
			"call": func() -> void: _after(0.4, func() -> void: say("cut", "They always cut the cord."))},
		_close(0.7, 2.5, 34.0, 2.8, func() -> void:
			her.express(&"happy", 0.3)
			_after(0.2, func() -> void: say("good", "Good tide."))),
		# Three hats go along behind the rows.
		{"from": _w(ROWS + Vector2(0.4, 0.2), 0.8), "to": _w(ROWS + Vector2(-0.2, 0.6), 0.8), "look": _w(ROWS + Vector2(-0.4, 4.6), 0.35), "time": 3.4, "fov": 48.0,
			"call": func() -> void:
				for i in 3:
					var c := trio[i]
					c.visible = true
					var y := c.position.y
					c.position.y = y - 0.55
					var tw := c.create_tween()
					tw.tween_interval(0.35 * i + 0.3)
					tw.tween_property(c, "position:y", y, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
					tw.tween_callback(_snd.bind("snip", c.global_position, 4.0))
					tw.tween_interval(0.5)
					tw.tween_callback(func() -> void:
						var t := _thing(&"tag", 0)
						c.add_child(t)
						t.scale = Vector3.ONE * 1.3
						t.position = Vector3(0, 0.62, 0.3)
						t.rotation.x = -1.2)},
		{"from": _w(Vector2(-12.0, 24.0), 1.8), "look": _w(Vector2(-15.0, 40.0), 0.0), "time": 2.6, "fov": 50.0,
			"call": func() -> void:
				her.express(&"oh", 0.1)
				say("crabs", "Hey! Those are in order!")
				for i in 3:
					var c := trio[i]
					var to := _root().global_transform * Vector3(-24.0 + 9.0 * i, float(beach.call("h", -24.0 + 9.0 * i, 52.0)), 52.0)
					_snd("scuttle", c.global_position, 3.0)
					c.rotation.y = PI * 0.5
					c.create_tween().tween_property(c, "global_position", to, 2.4)},
	])
	for c in trio:
		c.queue_free()
	her.express(&"neutral", 0.3)
	go_to(Step.CRABS)
	if float(tide.get("level")) > -2.0:
		return
	# Time to chase them in.
	tide.call("let_run", true)


# --- 2: crabs ---------------------------------------------------------------------------------------

func _crab(i: int, at: Vector2) -> void:
	var n := GameProps.make(&"bch_crab")
	_root().add_child(n)
	n.scale = Vector3.ONE * 1.3
	var hat := _hat(n, HATS[i + 1], Vector3(0, 0.40, -0.02), 0.62)
	var t := _thing(&"tag", i)
	n.add_child(t)
	t.scale = Vector3.ONE * 1.3
	t.position = Vector3(0, 0.64, 0.30)
	t.rotation.x = -1.2
	n.position = Vector3(at.x, float(beach.call("h", at.x, at.y)), at.y)
	crabs.append({"n": n, "at": at, "id": i, "hat": hat, "tag": t, "dash": 0.0, "rest": 0.0, "dir": Vector2.ZERO, "t": i * 1.1, "snd": 0.0})


static func nearest_knoll(q: Vector2, knolls: Array) -> Vector3:
	var best: Vector3 = knolls[0]
	for k: Vector3 in knolls:
		if q.distance_to(Vector2(k.x, k.y)) < q.distance_to(Vector2(best.x, best.y)):
			best = k
	return best


## It sees you coming, and goes sideways, fast, for as long as it has breath. When the sea is in it is up on
## a hump of sand like anypony else, and there is nowhere to go.
func _scuttle(c: Dictionary, delta: float) -> void:
	var at: Vector2 = c.at
	var q: Vector2 = beach.call("here")
	var d := at - q
	var n: Node3D = c.n
	c.t = float(c.t) + delta
	if d.length() < 1.45 and absf(player.global_position.y - n.global_position.y) < 1.6:
		_snap_up(c)
		return
	var wet := not bool(tide.call("is_out")) or bool(tide.call("turning"))
	var k := nearest_knoll(at, beach.get("KNOLLS"))
	var home := Vector2(k.x, k.y)
	var v := Vector2.ZERO
	c.dash = float(c.dash) - delta
	c.rest = float(c.rest) - delta
	if wet and at.distance_to(home) > 2.6:
		v = (home - at).normalized() * 5.0
	elif float(c.dash) > 0.0:
		v = c.dir * 6.3
	elif d.length() < 6.5 and float(c.rest) <= 0.0:
		c.dash = 0.85
		c.rest = 1.75
		c.dir = d.normalized().rotated((1.0 if int(float(c.t) * 1.7) % 2 == 0 else -1.0) * 0.75)
		_snd("scuttle", n.global_position, 2.0)
	if v != Vector2.ZERO:
		var to := at + v * delta
		if wet and at.distance_to(home) <= 2.6 and to.distance_to(home) > 2.6:
			to = home + (to - home).limit_length(2.6)
		to.x = clampf(to.x, -38.0, 38.0)
		to.y = clampf(to.y, 50.0, 126.0)
		at = to
		c.at = to
		# Sideways: that is how they go.
		n.rotation.y = lerp_angle(n.rotation.y, atan2(v.x, v.y) + PI * 0.5, clampf(delta * 12.0, 0.0, 1.0))
	else:
		n.rotation.y = lerp_angle(n.rotation.y, atan2(-d.x, -d.y), clampf(delta * 6.0, 0.0, 1.0))
	n.position = Vector3(at.x, maxf(float(beach.call("h", at.x, at.y)), float(tide.get("level")) - 0.35) + (0.06 * absf(sin(float(c.t) * 22.0)) if v != Vector2.ZERO else 0.0), at.y)
	var snip := maxf(0.0, sin(float(c.t) * 5.0)) * 0.5
	for id: String in ["ClawL", "ClawR"]:
		(n.find_child(id, true, false) as Node3D).rotation.x = -0.5 * snip - (0.4 if v == Vector2.ZERO and d.length() < 9.0 else 0.0)
	for id: String in ["LegsL", "LegsR"]:
		(n.find_child(id, true, false) as Node3D).rotation.y = (0.35 * sin(float(c.t) * 34.0 + (PI if id == "LegsR" else 0.0))) if v != Vector2.ZERO else 0.0


func _snap_up(c: Dictionary) -> void:
	crabs.erase(c)
	var n: Node3D = c.n
	var t: Node3D = c.tag
	t.reparent(self)
	t.scale = Vector3.ONE * 1.9
	_snd("pull", n.global_position, 0.0)
	_snd("snip", n.global_position, 3.0)
	_take(t, &"tag", int(c.id))
	# It keeps the hat. Down it goes into the sand, and the hat goes last.
	var tw := n.create_tween()
	tw.tween_property(n, "position:y", n.position.y + 0.5, 0.14).set_ease(Tween.EASE_OUT)
	tw.tween_property(n, "position:y", n.position.y, 0.12).set_ease(Tween.EASE_IN)
	tw.tween_property(n, "position:y", n.position.y - 1.1, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(n.queue_free)
	_after(0.4, func() -> void: _sand_up(player.global_position, 8))


# --- 3: the wreck -----------------------------------------------------------------------------------

var _case: Node3D
var _knock_t := 0.0


static func moon_case() -> Node3D:
	var n := GameProps.make(&"bch_case")
	GameProps.tint(n, Color(0.42, 0.40, 0.66))
	var m := GameProps.make(&"bch_moon")
	n.add_child(m)
	m.position = Vector3(0.0, 0.2, -0.13)
	m.rotation.y = PI
	m.scale = Vector3.ONE * 1.4
	n.scale = Vector3.ONE * 1.5
	return n


func _knock() -> void:
	_busy = true
	await get_tree().create_timer(0.8, false).timeout
	_her_at(Vector2(-10.6, 23.4), ROWS)
	var wr: Vector3 = beach.get("WRECK")
	await _scene([
		_close(0.7, 2.6, 34.0, 3.2, func() -> void:
			her.express(&"happy", 0.2)
			_after(0.2, func() -> void: say("again", "All in order again."))),
		{"from": _w(Vector2(12.0, 70.0), 2.8), "to": _w(Vector2(15.0, 74.0), 2.8), "look": _w(Vector2(wr.x, wr.y), 2.2), "time": 5.0, "fov": 48.0,
			"call": func() -> void:
				say("knock", "Something knocks in the wreck.")
				for i in 3:
					_after(0.9 + 0.45 * i, func() -> void: _snd("pat_1", _w(Vector2(17.0, 78.0), 2.0), 10.0))
				_after(2.9, func() -> void: say("high", "Only at high water."))},
	])
	go_to(Step.CASE)


func _float_case() -> void:
	if _case != null:
		_case.queue_free()
	_case = moon_case()
	(beach.get("wreck") as Node3D).add_child(_case)
	_case.scale = Vector3.ONE * 1.5


## Down among her ribs, under two beams, till the sea lifts it to the edge of the deck.
var _deck_t := 0.0
func _bob_case(delta: float) -> void:
	if _case == null:
		return
	var w: Node3D = beach.get("wreck")
	var t := Time.get_ticks_msec() * 0.001
	var y := maxf(float(tide.get("level")) - w.position.y - 0.18, 0.62)
	var up := smoothstep(0.7, 1.4, y)
	_case.position = Vector3(0.5 + 0.35 * sin(t * 0.7) * up, y + 0.05 * sin(t * 1.9) * up, -2.1 + 0.25 * sin(t * 0.5) * up)
	_case.rotation = Vector3(-0.35 * (1.0 - up) + 0.12 * sin(t * 1.4) * up, 2.4 + 0.5 * sin(t * 0.35) * up, 0.10 * sin(t * 1.7) * up)
	_knock_t -= delta
	if up > 0.4 and _knock_t <= 0.0:
		_knock_t = 1.7
		_snd("pat_%d" % (1 + randi() % 3), _case.global_position, 3.0)


func _case_near() -> bool:
	return _case != null and bool(tide.call("is_in")) and _case.global_position.distance_to(player.global_position) < 3.3


func _the_case() -> void:
	_busy = true
	await get_tree().create_timer(0.5, false).timeout
	var at := Vector2(-9.8, 24.6)
	_her_at(at + Vector2(0.0, -1.3), at + Vector2(0, 1.0))
	var c := moon_case()
	_root().add_child(c)
	c.position = Vector3(at.x, float(beach.call("h", at.x, at.y)) + 0.02, at.y)
	c.rotation.y = PI
	var you := at + Vector2(2.4, 1.4)
	ranch.call("_place_player", _w(you, 0.05), beach.call("yaw_to", you, at))
	await _scene([
		{"from": _w(at + Vector2(-2.8, 2.6), 1.6), "to": _w(at + Vector2(-2.2, 2.4), 1.5), "look": her.global_position + Vector3(0, 0.8, 0), "time": 3.0, "fov": 44.0,
			"call": func() -> void:
				her.express(&"happy", 0.0)
				_after(0.4, func() -> void: say("case", "She packed so carefully."))},
		# She turns it round.
		{"from": _w(at + Vector2(0.0, -1.9), 1.35), "look": c.global_position + Vector3(0, 0.3, 0), "time": 3.4, "fov": 40.0,
			"call": func() -> void:
				her.visible = false
				_snd("tag", c.global_position, 0.0)
				c.create_tween().tween_property(c, "rotation:y", PI * 2.0 - 0.15, 0.9).set_trans(Tween.TRANS_SINE)},
		_close(0.65, 2.3, 32.0, 4.2, func() -> void:
			her.visible = true
			her.express(&"oh", 0.1)
			_after(1.6, func() -> void: her.express(&"worried", 0.5))),
		_close(-0.65, 2.5, 33.0, 4.6, func() -> void:
			her.express(&"shy", 0.4)
			say("moons", "Lots of ponies like moons.")
			_after(2.6, func() -> void: say("isnt", "It isn't hers."))),
	])
	c.queue_free()
	her.visible = true
	her.express(&"neutral", 0.3)
	go_to(Step.BANK)
	_her_at(Vector2(-10.6, 21.6), ROWS)
	_send(Vector2(-13.0, 21.4), ROWS)


# --- 4: the spring tide -----------------------------------------------------------------------------

var banks: Array[Dictionary] = []
var _bank_on := false
var _leaked := 0.0
var _slump_t := 0.0
var _held := 0.0


static func bank_at(i: int) -> Vector2:
	var a := deg_to_rad(-14.0 + 208.0 * i / float(BANKS - 1))
	return Vector2(KEEP.x + KEEP.z * cos(a), KEEP.y + KEEP.w * sin(a))


func _raise_bank(whole: bool) -> void:
	if not banks.is_empty():
		for b in banks:
			b.pats = PATS if whole or not GAPS.has(int(b.i)) else 0
			_show_bank(b)
		return
	for i in BANKS:
		var a := deg_to_rad(-14.0 + 208.0 * i / float(BANKS - 1))
		var at := bank_at(i)
		var n := _put(&"bch_bank", at, atan2(-KEEP.w * cos(a), -KEEP.z * sin(a)), 1.12, -0.06)
		var b := {"n": n, "i": i, "at": at, "pats": PATS if whole or not GAPS.has(i) else 0, "y": n.position.y}
		banks.append(b)
		_show_bank(b)


func _show_bank(b: Dictionary) -> void:
	var n: Node3D = b.n
	var k := float(b.pats) / PATS
	n.scale = Vector3(1.12, 1.12 * maxf(0.12 + 0.88 * k, 0.12), 1.12 * (0.7 + 0.3 * k))


func _leak(v: float) -> void:
	_leaked = v
	var m: ShaderMaterial = beach.get("sea_mat")
	m.set_shader_parameter(&"keep", KEEP)
	m.set_shader_parameter(&"leak", v)
	if tags != null:
		tags.position.y = 0.0


func _spring() -> void:
	_her_at(Vector2(-12.6, 22.6), Vector2(-14.0, 60.0))
	_raise_bank(false)
	var you := Vector2(-16.2, 23.4)
	ranch.call("_place_player", _w(you, 0.05), beach.call("yaw_to", you, Vector2(-16.0, 60.0)))
	await _scene([
		{"from": _w(Vector2(-19.4, 20.4), 2.3), "to": _w(Vector2(-19.0, 21.0), 2.2), "look": _w(Vector2(-12.0, 40.0), 0.6), "time": 3.6, "fov": 50.0,
			"call": func() -> void:
				her.express(&"worried", 0.3)
				tide.call("go", float(tide.get("HIGH_AT")) + 0.35, 5.0)
				_after(0.4, func() -> void: say("big", "It's going to be a big one."))},
		{"from": _w(Vector2(-7.0, 38.6), 3.4), "to": _w(Vector2(-9.0, 38.0), 3.0), "look": _w(ROWS, 0.4), "time": 3.4, "fov": 50.0,
			"call": func() -> void: _after(0.2, func() -> void: say("gaps", "Quick! Fill the gaps!"))},
	])
	her.express(&"determined", 0.2)
	tide.set("dry_z", 19.0)
	tide.call("go", SPRING, 25.0)
	_bank_on = true
	_job()
	_slump_t = 3.0
	_held = 0.0
	_leak(0.0)


func holes() -> int:
	var n := 0
	for b in banks:
		if int(b.pats) < PATS:
			n += 1
	return n


func _hold(delta: float) -> void:
	if Cinematic.is_playing():
		return
	var lv: float = tide.get("level")
	var up := lv > 0.42
	_leak(clampf(_leaked + delta * (0.05 * holes() if up and holes() > 0 else -0.05), 0.0, 1.0))
	if up:
		# It feels along the bank for the soft places.
		_slump_t -= delta
		if _slump_t <= 0.0 and holes() < 2:
			_slump_t = 4.2
			var b: Dictionary = banks[1 + randi() % (BANKS - 2)]
			b.pats = 1
			_show_bank(b)
			_snd("slump", (b.n as Node3D).global_position, 4.0)
			_sand_up((b.n as Node3D).global_position + Vector3(0, 0.4, 0), 12)
	_her_share(delta)
	if _leaked >= 1.0:
		_bank_on = false
		_washed()
	elif lv >= SPRING - 0.01:
		_held += delta
		if _held > 13.0 and holes() == 0:
			_bank_on = false
			_kept()


## SHE PACKS THE EAST END HERSELF: trots to a soft length, stands to it, pats it with a hoof till it is whole, and
## goes to the next. One thing at a time (owner 2026-12-24: "her animation was bugged": she took a tiny step to
## the side after each pat, and so stopped and started every other frame).
const HER_PAT := 0.95
const REAR_PACE := 1.45
const LANDS := 1.1 / REAR_PACE
var _hers: Dictionary = {}
var _hers_t := 0.0
func _her_share(delta: float) -> void:
	if her == null or _to != Vector2.INF:
		return
	var q: Vector2 = beach.call("here")
	if not _hers.is_empty() and (int(_hers.pats) >= PATS or keep_in(_hers.at).distance_to(q) < 1.6):
		_hers = {}
		_play(&"idle")
	if _hers.is_empty():
		for b in banks:
			if int(b.i) > 7 and int(b.pats) < PATS and keep_in(b.at).distance_to(q) > 2.6:
				_hers = b
				_hers_t = 0.35
				break
		if _hers.is_empty():
			# Nothing to do: out from under your hooves, and she watches the sea.
			var rest := Vector2(KEEP.x + 5.0, KEEP.y - 1.0)
			if _here(her).distance_to(q) < 1.8 and rest.distance_to(q) > 3.0:
				_send(rest, Vector2(KEEP.x, KEEP.y + 12.0), 3.6)
			return
	var at: Vector2 = keep_in(_hers.at)
	if _here(her).distance_to(at) > 0.4:
		_send(at, _hers.at, 3.6)
		return
	_hers_t -= delta
	if _hers_t <= 0.0:
		_hers_t = HER_PAT
		_clip = &"rear"
		# (Up, and down on it: 1.25 s, and begun anew each 0.85 it was cut off with her hooves 0.6 m in the air. They never
		# came down. At this pace it is over before the next, and they land after LANDS.)
		her.anim.stop()
		her.anim.play(&"rear", -1, REAR_PACE)
		her.anim.queue(&"idle")
		var b := _hers
		_after(LANDS, func() -> void:
			if _bank_on:
				_pat(b))


static func keep_in(at: Vector2) -> Vector2:
	return at.lerp(Vector2(KEEP.x, KEEP.y), 0.17)


func _pat(b: Dictionary) -> void:
	b.pats = mini(int(b.pats) + 1, PATS)
	_show_bank(b)
	_snd("pat_%d" % (1 + randi() % 3), (b.n as Node3D).global_position, 3.0)
	_sand_up((b.n as Node3D).global_position + Vector3(0, 0.3, 0), 6)


## It got in. She is not cross with it; she never is. And again.
func _washed() -> void:
	bark("It's all right. It's only water.")
	tide.call("go", float(tide.get("HIGH_AT")) - 0.4, 6.0)
	var tw := create_tween()
	tw.tween_method(_leak, 1.0, 0.0, 6.0)
	tw.tween_interval(1.5)
	tw.tween_callback(func() -> void:
		for b in banks:
			if GAPS.has(int(b.i)):
				b.pats = 0
				_show_bank(b))


func _kept() -> void:
	tide.call("go", float(tide.get("HIGH_AT")), 9.0)
	_her_at(Vector2(-14.6, 23.0), Vector2(-14.0, 60.0))
	var you := Vector2(-17.0, 23.2)
	ranch.call("_place_player", _w(you, 0.05), beach.call("yaw_to", you, Vector2(-15.0, 60.0)))
	await _scene([
		{"from": _w(Vector2(-16.0, 41.0), 2.6), "to": _w(Vector2(-16.0, 39.0), 3.4), "look": _w(Vector2(-16.0, 24.0), 0.8), "time": 3.6, "fov": 50.0,
			"call": func() -> void: _snd("bell", _w(Vector2(-10, 60), 2.0), 4.0)},
		_close(0.7, 2.6, 34.0, 3.4, func() -> void:
			her.express(&"laugh", 0.1)
			_after(0.2, func() -> void: say("all", "All of them! We kept them all!"))),
		_close(-0.6, 2.4, 33.0, 4.6, func() -> void:
			her.express(&"happy", 0.4)
			_after(0.5, func() -> void: say("after", "Big in, big out."))
			_after(2.4, func() -> void: her.express(&"oh", 0.3))),
	])
	tide.set("dry_z", 39.0)
	her.express(&"neutral", 0.3)
	go_to(Step.LOWEST)


# --- 5: the lowest tide -----------------------------------------------------------------------------

var _out := false
## The wave is coming down on the sand behind you: the step is not over yet. (Nothing said so, and the scene of the
## sea going out began again on top of it: the wave was gone in a blink, filmed 2026-12-27.)
var _breaks := false
var _tag: Node3D


func _lowest() -> void:
	var k: Vector3 = (beach.get("KNOLLS") as Array)[0]
	_her_at(Vector2(-10.0, 34.0), Vector2(0.0, 160.0))
	var you := Vector2(-7.6, 34.4)
	ranch.call("_place_player", _w(you, 0.05), beach.call("yaw_to", you, Vector2(0.0, 160.0)))
	_hang_tag()
	await _scene([
		{"from": _w(Vector2(-9.4, 29.2), 2.2), "to": _w(Vector2(-9.0, 30.2), 2.4), "look": _w(Vector2(-2.0, 90.0), 1.0), "time": 6.4, "fov": 52.0,
			"call": func() -> void:
				tide.call("go", LOWEST_AT, 13.0)
				_snd("ride", _w(Vector2(-6, 60)), 2.0)
				Cinematic.cue(self).tween_property(tide, "quiet", 0.86, 9.0)
				Cinematic.cue(self).tween_property(beach, "chill", 0.55, 9.0)},
		_close(0.75, 2.6, 34.0, 3.6, func() -> void:
			her.express(&"oh", 0.2)
			_after(0.4, func() -> void: say("never", "It's never gone out that far."))),
		{"from": _w(Vector2(-26.0, 166.0), 7.0), "to": _w(Vector2(-14.0, 176.0), 6.0), "look": _w(Vector2(-2.0, 206.0), 3.0), "look_to": _w(Vector2(6.0, 253.0), 5.0), "time": 7.0, "fov": 50.0},
	])
	_out = true
	her.express(&"worried", 0.3)
	_send(Vector2(k.x - 1.6, k.y), Vector2(6.0, 250.0), 4.4)
	_tune = &"hush"


func _hang_tag() -> void:
	if _tag != null:
		_tag.queue_free()
	_tag = _thing(&"moon", 0)
	_root().add_child(_tag)
	_tag.position = Vector3(TAG_AT.x, -5.75 + 1.72, TAG_AT.y)
	_tag.rotation.y = PI


var _said_far := false
func _far_word(q: Vector2) -> void:
	# She stops here, and says so wherever you are by then (owner 2026-12-24: "she also didn't follow all the way out").
	if _out and not _said_far and her != null and _to == Vector2.INF and (_here(her).distance_to(q) < 9.0 or q.y > _here(her).y):
		_said_far = true
		her.face(player.global_position)
		bark("I don't go past here. You go on!", 4.2)
		_job()
		_after(5.4, func() -> void: bark("If it's empty, that's good.", 3.2))


func _pull() -> void:
	_busy = true
	var o := Vector2(6.0, 246.0)
	var tagp := _tag.global_position
	ranch.call("_place_player", _w(TAG_AT + Vector2(0.3, -1.5), 0.05), beach.call("yaw_to", TAG_AT + Vector2(0.3, -1.5), TAG_AT))
	var flow: MeshInstance3D = beach.get("color")
	await _scene([
		{"from": tagp + (_w(Vector2(-1.4, 0)) - _w(Vector2(0, 0))) * Vector3(1, 0, 1) + Vector3(-1.5, 0.15, 0), "look": tagp + Vector3(0, 0.45, 0), "look_to": tagp + Vector3(0, 0.2, 0), "time": 4.2, "fov": 40.0, "dof": "look",
			"call": func() -> void: _snd("tag", tagp, 0.0)},
		{"from": _w(Vector2(0.0, 247.0), 1.9), "to": _w(Vector2(0.6, 247.6), 1.8), "look": _w(Vector2(4.6, 252.0), 1.6), "time": 2.6, "fov": 46.0,
			"call": func() -> void:
				_after(0.7, func() -> void:
					_snd("pull", tagp, 6.0)
					_tag.visible = false)},
		# It stops. All of it, all at once, and it is very quiet.
		{"from": _w(Vector2(6.0, 236.0), 3.0), "to": _w(Vector2(6.0, 238.0), 3.2), "look": _w(Vector2(6.0, 253.0), 5.4), "time": 3.8, "fov": 50.0,
			"call": func() -> void:
				_snd("gulp", _w(Vector2(6.0, 253.0), 3.0), 8.0)
				tide.set("quiet", 1.0)
				_after(0.5, func() -> void: flow.visible = false)},
		# Out there, a white line, from one side of the world to the other.
		{"from": _w(Vector2(-13.0, 246.0), 2.2), "to": _w(Vector2(-13.0, 247.0), 2.0), "look": _w(Vector2(-22.0, 330.0), 6.0), "time": 3.6, "fov": 40.0, "fov_to": 32.0,
			"call": func() -> void:
				tide.set("wall_h", 3.2)
				tide.set("wall_z", 420.0)
				tide.set("quiet", 0.0)
				Cinematic.cue(self).tween_property(tide, "wall_z", 330.0, 3.6)
				_after(0.6, func() -> void: _snd("bell", _w(Vector2(-2.0, 200.0), 2.0), 8.0))},
		{"from": _w(Vector2(8.6, 240.5), 1.5), "look": _w(Vector2(3.8, 251.0), 1.3), "time": 1.6, "fov": 38.0, "shake": 0.10,
			"call": func() -> void: _snd("burst", _w(Vector2(6.0, 250.0), 2.0), 6.0)},
	])
	_tag.queue_free()
	_tag = null
	ranch.call("_place_player", _w(o + Vector2(-2.0, -1.0), 0.05), beach.call("yaw_to", o, Vector2(0.0, 60.0)))
	tide.set("wall_z", 283.0)
	tide.set("wall_h", 3.0)
	tide.set("wall_level", -0.45)
	_have_moon()
	running = true
	outran = true
	_out = false
	_tune = &"stealth"
	_her_at(Vector2(-10.0, 35.5), Vector2(0, 100))
	her.express(&"oh", 0.0)


## All the way back, and all of the sea behind her.
func _run(delta: float) -> void:
	if Cinematic.is_playing():
		return
	var z: float = (beach.call("here") as Vector2).y
	var w: float = tide.get("wall_z")
	var gap := w - z
	var v := 5.0 if gap < 9.0 else lerpf(5.6, 10.0, clampf((gap - 9.0) / 16.0, 0.0, 1.0))
	if not outran:
		v = 34.0
	w -= v * delta
	tide.set("wall_z", w)
	if w < 45.0:
		running = false
		_ashore()


func _ashore() -> void:
	_breaks = true
	_tune = &"hush"
	# IT BREAKS (owner 2026-12-24: "it looked like it was crashing down then it disappeared"): the lip goes over and
	# comes down on the last of the sand, and what it was runs up the beach as white water, and stops.
	_snd("burst", player.global_position, 4.0)
	var fall := create_tween().set_parallel()
	fall.tween_property(tide, "wall_h", 0.05, 1.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(tide, "wall_z", 36.0, 1.15).set_ease(Tween.EASE_OUT)
	await fall.finished
	_snd("splash", player.global_position, 6.0)
	for i in 9:
		_foam(_w(Vector2(-26.0 + 6.0 * i, 40.5 + 1.2 * sin(i * 2.1)), 0.3))
	tide.set("level", tide.get("wall_level"))
	tide.set("wall_h", 0.0)
	tide.set("wall_z", 1000.0)
	tide.call("go", float(tide.get("HIGH_AT")), 2.6)
	(beach.get("color") as Node3D).visible = true
	create_tween().tween_property(beach, "chill", 0.0, 4.0)
	_said_far = false
	while bool(tide.get("carrying")):
		await get_tree().process_frame
	var made_it := outran
	go_to(Step.CHOICE)
	_breaks = false
	_ask(made_it)


# --- 6: was there one -------------------------------------------------------------------------------

func _ask(made_it := true) -> void:
	_busy = true
	await get_tree().create_timer(0.9, false).timeout
	var you := Vector2(-6.7, 36.9)
	ranch.call("_place_player", _w(you, 0.05), beach.call("yaw_to", you, Vector2(-11.0, 34.0)))
	_her_at(Vector2(-10.4, 34.4), you)
	await _scene([
		_close(0.7, 2.6, 34.0, 3.2, func() -> void:
			her.express(&"laugh" if made_it else &"happy", 0.1)
			_after(0.2, func() -> void: say("ran" if made_it else "likes", "You outran the sea!" if made_it else "It likes you."))),
		{"from": _w(you + Vector2(2.4, 0.6), 1.9), "to": _w(you + Vector2(2.1, 0.4), 1.8), "look": _w(you + Vector2(-2.6, -1.6), 1.1), "time": 2.6, "fov": 42.0,
			"call": func() -> void: her.express(&"shy", 0.5)},
		_close(-0.6, 2.3, 32.0, 5.6, func() -> void:
			say("moon", "Was there one with a moon on it?")
			_after(2.4, func() -> void: her.express(&"worried", 0.5))),
		# What you have, and she has not seen; and how long its cord is.
		{"time": 3.6, "fov": 42.0, "dof": "look", "ease": "hold", "with_you": true, "setup": func() -> Dictionary:
			var at := _on_back()
			return {"from": at + _back_way() * 2.0 + Vector3(0, 0.95, 0), "look": at + Vector3(0, 0.15, 0)}},
		{"from": _w(place_of(EMPTY) + Vector2(2.6, 3.6), 1.7), "to": _w(place_of(EMPTY) + Vector2(2.0, 2.8), 1.5), "look": _w(place_of(EMPTY), 0.05), "time": 2.6, "fov": 40.0},
	])
	# It is yours to say. She goes and stands a little way off.
	_send(WAITS, Vector2(0, 80), 2.0)
	_job()


func _on_back() -> Vector3:
	return (load_[0].n as Node3D).global_position if not load_.is_empty() else player.global_position + Vector3(0, 1.2, 0)


## Out behind her, over her tail.
func _back_way() -> Vector3:
	var vis := player.get_node_or_null(^"Visuals") as Node3D
	return (vis if vis != null else player as Node3D).global_basis.z.normalized()


func _have_moon() -> void:
	var t := _thing(&"moon", 0)
	add_child(t)
	_take(t, &"moon", 0)
	load_[0].t = 1.0


func _lay_moon() -> void:
	# (An answer came: world/beach_after.gd; or the two of them have met: world/gala_story.gd. The place is empty again.)
	if _moon_down != null or flag("beach_answer") or flag("gala_sunset"):
		return
	_moon_down = _flat_card(&"bch_moon_tag", place_of(EMPTY))
	_moon_name = _in_sand("Moondancer", MOON_NAME)


var _moon_down: Node3D
var _moon_name: SandWriting


func _ends(how: String) -> void:
	if not flag("beach_done"):
		set_v("beach_day", _day)
	set_flag("beach_done")
	_story().call("scene_begins", how)


## Into the place that was kept for it.
func _show_her() -> void:
	_busy = true
	var e := place_of(EMPTY)
	for l in load_:
		(l.n as Node3D).queue_free()
	load_.clear()
	set_flag("beach_laid")
	_ends("beach_laid")
	set_v("beach_step", int(Step.DONE))
	step = Step.DONE
	_lay_moon()
	_moon_name.modulate.a = 0.0
	_her_at(e + Vector2(0.15, 1.75), e)
	var you := e + Vector2(2.3, 0.5)
	ranch.call("_place_player", _w(you, 0.05), beach.call("yaw_to", you, e))
	var nm := MOON_NAME
	await _scene([
		{"from": _w(e + Vector2(0.5, -1.7), 1.9), "to": _w(e + Vector2(0.4, -1.4), 1.7), "look": _w(e, 0.05), "time": 3.8, "fov": 40.0,
			"call": func() -> void: _snd("tag", _w(e), 3.0)},
		_close(0.6, 2.3, 32.0, 4.6, func() -> void:
			her.express(&"oh", 0.0)
			_after(1.2, func() -> void: her.express(&"sad", 0.8))),
		_close(-0.6, 2.4, 32.0, 4.6, func() -> void:
			say("lovely", "I told her it was lovely there.")),
		# She writes it where the water does not come.
		{"from": _w(nm + Vector2(4.4, -4.4), 2.2), "to": _w(nm + Vector2(2.6, -4.2), 2.3), "look": _w(nm, 0.1), "time": 6.0, "fov": 46.0,
			"call": func() -> void:
				_her_at(nm + Vector2(-3.3, -0.7), nm + Vector2(0.0, 0.2))
				HornGlow.cast(her, 3.8)
				for i in 5:
					_after(0.3 + 0.7 * i, func() -> void: _snd("write", her.global_position, 5.0))
				_moon_name.create_tween().tween_property(_moon_name, "modulate:a", 0.9, 3.8)},
		_close(0.65, 2.4, 33.0, 4.0, func() -> void:
			her.express(&"shy", 0.5)
			_after(0.4, func() -> void: say("stays", "That one stays."))),
		{"from": _w(nm + Vector2(-3.2, -8.0), 2.0), "to": _w(nm + Vector2(-3.4, -8.8), 2.4), "look": _w(nm + Vector2(1.0, 20.0), 2.2), "time": 5.0, "fov": 46.0,
			"call": func() -> void:
				her.face(_w(Vector2(0, 90)))
				_after(1.2, func() -> void: say("walk", "Can I walk back with you?"))},
	])
	tide.call("let_run")
	_story().call("scene_seen", "beach_laid")
	_moon_name.modulate.a = 0.9
	her.express(&"neutral", 0.4)
	lay(false)


## THE CORD (docs/AREA_DEPTH.md 2): the third way. She has looked at hundreds of these. She stops writing, and packs.
func _show_cord() -> void:
	_busy = true
	set_flag("beach_knot")
	_ends("beach_knot")
	set_v("beach_step", int(Step.DONE))
	step = Step.DONE
	var a := WAITS
	var you := a + Vector2(1.9, 1.5)
	# Your back to her, for that is where it is.
	ranch.call("_place_player", _w(you, 0.05), beach.call("yaw_to", a, you))
	_her_at(a, you)
	var card: Node3D = load_[0].n if not load_.is_empty() else null
	var stick := GameProps.make(&"bch_log")
	stick.scale = Vector3(0.16, 0.16, 0.34)
	_root().add_child(stick)
	var by := Vector2(_names[1].at.x + 1.6, _names[1].at.y - 0.6)
	stick.position = Vector3(by.x, float(beach.call("h", by.x, by.y)) + 0.02, by.y)
	stick.rotation.y = 1.1
	for n in _names:
		n.a = 1.0
	await _scene([
		{"from": _w((a + you) * 0.5 + Vector2(3.0, -2.4), 1.9), "to": _w((a + you) * 0.5 + Vector2(2.6, -2.0), 1.7), "look": _w((a + you) * 0.5, 1.0), "time": 3.0, "fov": 44.0, "with_you": true,
			"call": func() -> void: her.express(&"worried", 0.3)},
		# All of its cord, to the two gold ends.
		{"time": 3.8, "fov": 40.0, "dof": "look", "with_you": true, "setup": func() -> Dictionary:
			var at := _on_back()
			var side := _back_way().cross(Vector3.UP)
			return {"from": at + _back_way() * 1.5 - side * 0.3 + Vector3(0, 0.95, 0), "to": at + _back_way() * 1.35 - side * 0.5 + Vector3(0, 0.85, 0), "look": at + _back_way() * 0.1 + Vector3(0, 0.04, 0)},
			"call": func() -> void: _snd("tag", _w(you, 1.2), 0.0)},
		_close(0.6, 2.2, 32.0, 4.2, func() -> void:
			her.express(&"oh", 0.1)
			_after(0.9, func() -> void: say("notcut", "This one isn't cut."))),
		_close(-0.6, 2.3, 32.0, 4.8, func() -> void:
			_after(0.3, func() -> void: say("untied", "She untied it."))
			_after(2.3, func() -> void: her.express(&"laugh", 0.2))
			_after(2.4, func() -> void: say("herself", "She took it off herself!"))),
		# The names go, and nopony writes them again.
		{"from": _w(by + Vector2(2.6, -3.0), 1.3), "to": _w(by + Vector2(2.2, -2.7), 1.2), "look": _w(by + Vector2(-0.9, 0.5), 0.05), "time": 4.4, "fov": 44.0,
			"call": func() -> void:
				tide.set("gentle", true)
				tide.call("go", float(tide.get("HIGH_AT")) + 0.14, 1.8)
				_snd("ride", _w(by), -6.0)},
		{"from": _w(PACK + Vector2(5.4, 3.4), 1.9), "to": _w(PACK + Vector2(4.4, 2.8), 1.7), "look": _w(PACK + Vector2(0.9, 0.2), 0.9), "time": 4.4, "fov": 46.0,
			"call": func() -> void:
				_cases_away()
				if card != null and is_instance_valid(card):
					card.visible = false
				_packed()
				_her_at(PACK + Vector2(1.9, 0.5), PACK + Vector2(0.2, 0.2))
				_snd("tag", _w(PACK), 4.0)
				_after(0.5, func() -> void: say("packed", "There. That's everything."))
				_after(2.6, func() -> void: her.face(_w(Vector2(-8.0, 24.0))))},
		_close(0.65, 2.4, 33.0, 3.8, func() -> void:
			her.face(_w(Vector2(-8.0, 24.0)))
			her.express(&"happy", 0.2)
			_after(0.4, func() -> void: say("walk", "Can I walk back with you?"))),
	])
	_story().call("scene_seen", "beach_knot")
	stick.queue_free()
	for l in load_:
		if is_instance_valid(l.n):
			(l.n as Node3D).queue_free()
	load_.clear()
	_her_at(PACK + Vector2(1.9, 0.5), Vector2(-8.0, 24.0))
	tide.set("gentle", false)
	tide.call("let_run")
	her.express(&"happy", 0.4)
	lay(false)


## All she has, on one heap: four cases and the one with a moon, a hat on top. By her camp until she comes with you;
## then it is by your mailbox (world/beach_after.gd).
const PACK := Vector2(-21.6, 21.6)
var _heap: Node3D


func _packed() -> void:
	var on := flag("beach_knot") and not flag("beach_hers")
	if not on and _heap != null:
		_heap.queue_free()
		_heap = null
	elif on and _heap == null:
		_heap = heap_of_cases()
		_root().add_child(_heap)
		_heap.position = Vector3(PACK.x, float(beach.call("h", PACK.x, PACK.y)), PACK.y)
		_heap.rotation.y = 0.5


func _cases_away() -> void:
	for c in cases:
		if is_instance_valid(c):
			c.visible = false


static func heap_of_cases() -> Node3D:
	var n := Node3D.new()
	var tones: Array[Color] = [Color(0.86, 0.42, 0.36), Color(0.36, 0.62, 0.70), Color(0.92, 0.74, 0.36), Color(0.56, 0.46, 0.72)]
	# Lying down, the big ones under.
	for i in 4:
		var c := GameProps.make(&"bch_case")
		n.add_child(c)
		GameProps.tint(c, tones[i])
		c.scale = Vector3.ONE * (1.75 - 0.17 * i)
		c.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
		c.basis = Basis(Vector3.UP, [0.05, -0.16, 0.2, -0.08][i]) * c.basis
		c.position = Vector3(0.0, [0.21, 0.61, 0.97, 1.29][i], 0.0) + Basis(Vector3.UP, [0.05, -0.16, 0.2, -0.08][i]) * Vector3(0, 0, 0.36 - 0.03 * i)
	var m := moon_case()
	n.add_child(m)
	m.scale = Vector3.ONE * 1.25
	m.position = Vector3(0.92, 0.0, 0.25)
	m.rotation = Vector3(-0.14, 0.25, 0.0)
	var h := GameProps.make(&"bch_hat")
	n.add_child(h)
	GameProps.tint(h, HATS[0])
	h.position = Vector3(0.05, 1.43, 0.05)
	h.rotation.z = -0.12
	return n


## Or back to the sea with it, and she never knows. She is so glad.
func _let_go() -> void:
	_busy = true
	var q: Vector2 = beach.call("here")
	var t: Node3D = load_[0].n
	load_.clear()
	_ends("beach_let_go")
	set_v("beach_step", int(Step.DONE))
	step = Step.DONE
	var out := _w(q + Vector2(0.4, 7.0))
	out.y = (beach.get("o") as Vector3).y + float(tide.get("level")) + 0.04
	tide.set("gentle", true)
	tide.set("hold", clampf(inverse_lerp(float(tide.get("LOW_AT")), float(tide.get("HIGH_AT")), float(tide.get("level"))), 0.0, 1.0))
	await _scene([
		{"from": _w(q + Vector2(1.8, -2.8), 2.0), "to": _w(q + Vector2(1.4, -2.4), 1.9), "look": _w(q + Vector2(0, 3.0), 0.6), "time": 3.4, "fov": 46.0,
			"call": func() -> void:
				var a := t.global_position
				var tw := t.create_tween()
				tw.tween_method(func(k: float) -> void:
					t.global_position = a.lerp(out, k) + Vector3(0, sin(PI * k) * 1.8, 0)
					t.rotation = Vector3(-0.95 - TAU * (1.0 - k), 0.4, 0.0), 0.0, 1.0, 0.8)
				tw.tween_callback(func() -> void: _snd("splash", out, -6.0))
				tw.tween_property(t, "global_position", out + Vector3(9.0, 0, 1.0), 9.0)},
		{"from": out + Vector3(-1.6, 0.7, 0.5), "to": out + Vector3(-1.0, 0.7, 0.4), "look": out + Vector3(1.6, 0.05, 0.1), "look_to": out + Vector3(4.0, 0.05, 0.3), "time": 3.8, "fov": 40.0,
			# (She has come up behind before the next lens looks for her face.)
			"call": func() -> void:
				var by := q + Vector2(2.2, -2.2)
				ranch.call("_place_player", _w(q, 0.05), beach.call("yaw_to", q, by))
				_her_at(by, q)},
		_close(0.7, 2.6, 34.0, 4.8, func() -> void:
			her.express(&"worried", 0.0)
			_after(0.4, func() -> void: say("nothing", "Nothing?"))
			_after(2.0, func() -> void: her.express(&"neutral", 0.3))),
		_close(-0.6, 2.3, 32.0, 6.4, func() -> void:
			her.express(&"happy", 0.4)
			say("good2", "Good.")
			_after(1.9, func() -> void: say("still", "Then she's still having fun."))),
		{"from": _w(q + Vector2(2.4, -6.4), 2.0), "to": _w(q + Vector2(2.6, -7.2), 2.3), "look": _w(q + Vector2(0.8, 24.0), 2.2), "time": 4.2, "fov": 46.0,
			"call": func() -> void: her.face(_w(q + Vector2(0, 60)))},
	])
	_story().call("scene_seen", "beach_let_go")
	t.queue_free()
	tide.set("hold", NAN)
	tide.set("gentle", false)
	tide.call("let_run")
	her.express(&"happy", 0.4)
	lay(false)


# --- after ------------------------------------------------------------------------------------------

const FINDS: Array[StringName] = [&"shell", &"conch", &"starfish", &"hat"]
## Every day the sea has left four things. If the moon went back to it, one of them is that, until it is
## laid where it belongs.
func _today() -> void:
	if int(get_v("beach_found_day", -1)) != _day:
		set_v("beach_found_day", _day)
		set_v("beach_found", 0)
	var got := int(get_v("beach_found", 0))
	for i in 4:
		if got & (1 << i):
			continue
		var at := spot(_day, i)
		var moon := i == 3 and not knows() and _day > int(get_v("beach_day", 0))
		_bury(&"moon" if moon else FINDS[(_day + i) % 4], at, i)


## Where the sea leaves one, that day: clear of the wreck and the humps.
static func spot(day: int, i: int) -> Vector2:
	var r := RandomNumberGenerator.new()
	r.seed = hash(day * 7 + i * 131)
	return Vector2(r.randf_range(-30.0, 12.0), 60.0 + 17.0 * i + r.randf_range(-5.0, 5.0))


func _worth(f: Dictionary, it: Node3D) -> void:
	var n := 8 + 3 * int(f.id)
	set_v("beach_found", int(get_v("beach_found", 0)) | (1 << int(f.id)))
	ranch.get("_economy").call("grant", n)
	ranch.call("_toast", "+%d bits" % n)
	var tw := it.create_tween()
	tw.tween_property(it, "global_position", it.global_position + Vector3(0, 1.7, 0), 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(it, "rotation:y", it.rotation.y + TAU, 0.9)
	tw.tween_property(it, "scale", Vector3.ONE * 0.01, 0.2)
	tw.tween_callback(it.queue_free)


## By the arch, on the valley's side of it: she is yours as soon as there is room behind you.
var _said_full := false
func _give_her() -> void:
	var hunt: Object = ranch.get("hunt")
	var spawner: Object = ranch.get("spawner")
	if hunt == null or spawner == null:
		return
	if not bool((hunt.get("beam") as Object).call("has_follow_room")):
		if not _said_full:
			_said_full = true
			ranch.call("_toast", "She'll come when there's room: put a pony in a pen")
		return
	# (Her body is put together on a worker first; till then she is asked for again.)
	var data := load("res://data/ponies/%s.tres" % who()) as PonyData
	if not PonyVisuals.at_hand(data):
		return
	var guest: Node3D = spawner.call("spawn_guest", data, {}, _beside_you(), 4.0)
	if guest == null:
		return
	set_flag("beach_hers")
	if her != null:
		her.visible = false
	Bark.pop(guest, "Which way is Canterlot?" if flag("beach_knot") else ("I can hear it from here." if flag("beach_laid") else "I'll look again tomorrow."), 3.4, who())
	(func() -> void: hunt.call("_win", guest)).call_deferred()


## At the edge of your picture, level with you, and never between you and the lens (she filled it as she came, 2026-12-27).
func _beside_you() -> Vector3:
	var cam := get_viewport().get_camera_3d()
	var side := (cam.global_basis.x if cam != null else Vector3.RIGHT) * Vector3(1, 0, 1)
	side = side.normalized() if side.length() > 0.1 else Vector3.RIGHT
	var p := player.global_position
	var terrain := ranch.get("terrain") as Node
	for out: float in [4.6, -4.6, 3.2, -3.2, 2.2, -2.2]:
		var q := p + side * out
		var y := float(terrain.call("height_at", q.x, q.z)) if terrain != null else p.y
		if y - p.y < 1.2 and load("res://world/open_ground.gd").room(q.x, q.z) != INF:
			return Vector3(q.x, maxf(y, p.y) + 0.1, q.z)
	return p + side * 2.2 + Vector3(0, 0.1, 0)


func _turned(coming_in: bool) -> void:
	if coming_in and step in [Step.FIRST, Step.CRABS] and not _busy and not flag("beach_heard"):
		set_flag("beach_heard")
		if her != null:
			Bark.pop(player, "That's the bell! Get up high!", 3.0, HER)


# --- E ----------------------------------------------------------------------------------------------

func _dig_near() -> Dictionary:
	var q: Vector2 = beach.call("here")
	for f in finds:
		if (f.at as Vector2).distance_to(q) < 2.1:
			return f
	return {}


func _gap_near() -> Dictionary:
	var q: Vector2 = beach.call("here")
	var best := {}
	var far := 2.7
	for b in banks:
		var d: float = (b.at as Vector2).distance_to(q)
		if int(b.pats) < PATS and d < far:
			far = d
			best = b
	return best


func offer(from: Vector3) -> String:
	if _busy or Cinematic.is_playing():
		return ""
	if bool(after.call("is_on")):
		return after.call("offer")
	if not bool(beach.get("inside")):
		if not is_open() and _day >= FROM_DAY and box != null and Vector2(from.x - box.global_position.x, from.z - box.global_position.z).length() < 3.6:
			return "Pay %d bits" % TOLL
		return ""
	if not _laid or bool(tide.get("carrying")):
		return ""
	if not _dig_near().is_empty():
		return "Dig it up" if step == Step.FIRST else "Dig"
	var q: Vector2 = beach.call("here")
	match step:
		Step.CASE:
			if _case_near():
				return "Grab it"
		Step.BANK:
			if _bank_on and not _gap_near().is_empty():
				return "Pack sand"
		Step.LOWEST:
			if _out and _tag != null and q.distance_to(TAG_AT) < 3.0:
				return "Pull it out"
		Step.CHOICE:
			if q.distance_to(place_of(EMPTY)) < 3.2:
				return "Lay it here"
			if her != null and _to == Vector2.INF and _here(her).distance_to(q) < 3.4:
				return "Show her the cord"
			if q.y > 38.0 and float(tide.call("depth", q.x, q.y + 1.6)) > 0.0:
				return "Give it to the sea"
	if int(turtles.get("state")) != 0:
		return ""
	var egg: String = turtles.call("offers", q)
	if egg == "":
		egg = boat.call("offers", q)
	return egg if egg != "" else String(steven.call("offer", from))


func use() -> bool:
	if offer(player.global_position) != "" and bool(after.call("is_on")):
		return after.call("use")
	match offer(player.global_position):
		"":
			return false
		"Dig", "Dig it up":
			_dig(_dig_near())
		"Grab it":
			var c := _case
			_case = null
			c.reparent(self)
			_snd("pull", c.global_position, 3.0)
			_take(c, &"case", 0)
		"Pack sand":
			_pat(_gap_near())
		"Pull it out":
			_pull()
		"Lay it here":
			_show_her()
		"Show her the cord":
			_show_cord()
		"Give it to the sea":
			_let_go()
		"the boat trip":
			boat.call("go")
		"tap on an egg":
			turtles.call("begin")
		"say hello", "eat the cucumber", "eat the other one":
			return bool(steven.call("use"))
		_:
			return pay()
	return true


func _snd(id: String, at: Vector3, db := 0.0) -> void:
	tide.call("snd", id, at, db)


## White water thrown up where the wave comes down.
func _foam(at: Vector3) -> void:
	var p := CPUParticles3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.22
	ball.height = 0.44
	ball.radial_segments = 8
	ball.rings = 4
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.94, 0.99, 1.0)
	ball.material = m
	p.mesh = ball
	p.one_shot = true
	p.explosiveness = 0.85
	p.amount = 26
	p.lifetime = 1.1
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(3.0, 0.2, 0.8)
	p.direction = Vector3(0, 1, -0.7)
	p.spread = 28.0
	p.initial_velocity_min = 2.5
	p.initial_velocity_max = 6.5
	p.gravity = Vector3(0, -11.0, 0)
	var c := Curve.new()
	c.add_point(Vector2(0, 0.5))
	c.add_point(Vector2(0.3, 1.0))
	c.add_point(Vector2(1, 0.0))
	p.scale_amount_curve = c
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.5
	add_child(p)
	p.global_position = at
	p.emitting = true
	p.finished.connect(p.queue_free)


var _grain: BoxMesh
func _sand_up(at: Vector3, n: int) -> void:
	if _grain == null:
		_grain = BoxMesh.new()
		_grain.size = Vector3.ONE * 0.09
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(0.93, 0.74, 0.50)
		_grain.material = m
	var p := CPUParticles3D.new()
	p.mesh = _grain
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = n
	p.lifetime = 0.6
	p.direction = Vector3.UP
	p.spread = 40.0
	p.initial_velocity_min = 1.6
	p.initial_velocity_max = 3.4
	p.gravity = Vector3(0, -10.0, 0)
	p.scale_amount_min = 0.5
	p.angular_velocity_max = 400.0
	add_child(p)
	p.global_position = at
	p.emitting = true
	get_tree().create_timer(1.2, false).timeout.connect(p.queue_free)
