extends Node3D
## FLUTTERSHY'S STRAYS (N62 "MORE GAMEPLAY, MORE STORY"; docs/STORY_SPINE.md). A story you act in,
## from Day 2, on your own ranch: the lawn west of Sunny Acres, by the barn.
##
## Bunnies are turning up, each with a bell and the sunny tag Sunny Acres ties on every pony it
## places. Three are loose about the ranch, and no two are caught the same way:
##   the shy one      bolts if you run at it. Walk (sneak), or stand still, and it comes to you.
##   the lucky one    came with a balloon, and it is off the ground. Jump.
##   the other one    does not move. It has never moved. It is only nearer when you look back.
## They hop home behind you to Fluttershy's blanket, where their tags go up on a line. All the same
## picture on it: a yellow roof, a purple door, a heart. So they are all from the same home, and
## somepony must miss them so much; every ear goes down. The smallest looks up the lawn, and there
## it stands, the house on the tag. It shows the way, and Fluttershy walks with it.
## THE WALK HOME is yours to do: they stray. One is off to the clover; then a gust takes two; then
## the little one itself, and it is quick. A bunny goes away from you, so get round behind it and
## walk it back to her. Run at it and it darts. Nobody goes on till all of them are back.
## Knock (E). The door opens on daylight. Then the whole front comes down over the two of you, door
## hole and all. It was only a front: behind it is grass, and the two planks that held it up, and on
## its bare back the smiling sun of who made it.
## AFTER  It lies where it fell for the rest of the game and the bunnies live in its windows. The
##        tags hang beside it, and most days there is one more. At dusk she comes to say goodnight.
## If you have sent Fluttershy to Sunny Acres, her blanket is there, and Angel waits on it.
## Nopony says who the houses are for.
##
## State is in the story: stray_got (bits: who is home), stray_day (the day it fell), flags
## stray_met, stray_told, stray_down. Everything here is laid out again from those.

const Steps := preload("res://systems/steps.gd")
const GameProps := preload("res://world/game_props.gd")
const GroundCue := preload("res://world/ground_cue.gd")
const Critters := preload("res://encounters/critters.gd")
const Bunnies := preload("res://encounters/visits/fluttershy_bunnies.gd")
const Kit := preload("res://encounters/visits/visit_kit.gd")
const BarkScript := preload("res://ui/bark.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const CanonSpots := preload("res://encounters/canon_spots.gd")
const WorldStateScript := preload("res://systems/world_state.gd")

const HER := &"fluttershy"
## Level, empty lawn at the foot of the west hill (scenes/test/site_look.gd).
const CAMP := Vector2(-109.5, -9.0)
const HOUSE := Vector2(-112.5, -34.5)
## The front looks down the lawn at the camp and the ranch yard.
const HOUSE_YAW := 0.3
const FIRST_DAY := 1
## Met or not, she is there from here.
const ANYHOW_DAY := 2
const CAST_FROM := 60.0
const CAST_TILL := 80.0
const SEE_FROM := 9.0
const HOME_R := 6.5
const OUT_FROM := 70.0
const PAY := 60

const BIG := 1.5
const SMALL := 1.15
## Fur, size, and where each is loose.
const SHY := 0
const LUCKY := 1
const OTHER := 2
const LOOSE: Array = [[Color(0.98, 0.96, 0.93), SMALL, Vector2(-72.0, 3.5)], [Color(0.86, 0.66, 0.46), BIG, Vector2(-86.0, -17.0)],
	[Color(0.72, 0.6, 0.56), BIG, Vector2(-73.0, 18.0)]]
## The one that was here before you.
const FIRST_FUR := Color(0.9, 0.74, 0.5)
## The shy one's bolt holes, round where it began.
const BOLTS: Array[Vector2] = [Vector2(0, 0), Vector2(-5.0, 1.0), Vector2(-3.5, -4.0), Vector2(1.5, -4.5)]
const BLANKET: Array[Vector2] = [Vector2(-0.25, 0.85), Vector2(0.8, 0.75), Vector2(0.28, 0.95), Vector2(-0.8, 0.0)]
const CALM := 1.1
const RUNS := 2.6
const FLOAT_UP := 1.55
const TAG_LINE := Vector2(-2.6, -1.6)
## Where the bunnies live after, in the house's own frame.
const HOLES: Array[Vector3] = [Vector3(-2.32, 0.0, 2.0), Vector3(-0.35, 0.0, 1.2), Vector3(2.32, 0.0, 2.0), Vector3(0.45, 0.0, 2.1),
	Vector3(3.9, 0.0, 4.4), Vector3(-4.2, 0.0, 3.1), Vector3(1.6, 0.0, 6.7), Vector3(-1.9, 0.0, 6.9)]
const MOST := 8
const PLASTER := Color(0.95, 0.87, 0.72)
const FALL := 1.05
## The walk home: how far along it they stray, and to where (along the way, and to the side of it).
const STOPS: Array = [[5.0, [Vector2(1.5, 6.6)]], [11.5, [Vector2(3.0, -6.2), Vector2(-1.0, 6.8)]], [18.0, [Vector2(-3.0, -7.0)]]]
## It minds you from this near, darts if you run at it from this near, and is back this near to her.
const MINDS := 3.6
const DARTS := 2.2
const BACK := 2.3
## As far as one will go.
const ASTRAY := 9.0
## What came off it, and where that lies: [part, place, turn].
const LANDS: Array = [["WinL", Vector3(-4.9, 0.05, 0.6), 0.5], ["WinR", Vector3(4.7, 0.05, 2.0), -0.8], ["Door", Vector3(3.6, 0.09, 8.0), 0.55]]

enum { CLOSED, READY, BUSY, LEAD, DOOR, HOME }
enum { WILD, COMING, FOLLOW, IN, AWAY }


class Stray:
	var i := 0
	var node: Node3D
	var tag: Node3D
	var balloon: Node3D
	var mode := WILD
	var at := Vector3.ZERO
	var home := Vector3.ZERO
	var goal := Vector3.INF
	var size := 1.0
	var beat := 0.0
	var calm := 0.0
	var bolts := 0
	var near := 0.0
	var ring := 0.0
	var bell := 0.0


var ranch: Node3D
var player: CharacterBody3D
var ground_fn: Callable
## Pays `n` bits, with the toast (ranch.gd).
var pay := Callable()
var state := CLOSED
var her: StageActor
var angel: Node3D
## The loose ones and the ones behind you, by number.
var strays: Dictionary = {}
var line: Array[Stray] = []
## Those at the camp, or living in the house.
var homed: Array[Node3D] = []

var _day := -1
var _phase := -1
var _laid := ""
var _root: Node3D
var _camp: Node3D
var _house: Node3D
var _front: Node3D
var _ring: Decal
var _birds: Array[Node3D] = []
var _queue: Array[StringName] = []
var _wait := 0.0
var _trail: Array[Vector3] = []
var _doubles: Array = []
var _alone := false
var _lead: Stray
var _angel_s: Stray
var _lead_s := 0.0
var _stop := 0
var _astray: Array[Stray] = []
var _clover: Array[Node3D] = []
var _tried := 0.0
var _last: Node3D
var _said_wait := 0.0
var _told_t := -1.0
var _still := 0.0
var _pop_t := 2.0


func setup(ranch_: Node3D, player_: CharacterBody3D, ground_: Callable) -> void:
	name = "Strays"
	ranch = ranch_
	player = player_
	ground_fn = ground_


# --- the story ------------------------------------------------------------------------------

func _story() -> Object:
	var gs: Object = ranch.get("_game_state")
	return gs.get("story") if gs != null else null


func _var(id: String, d: int) -> int:
	return int(_story().call("get_var", id, d))


func _flag(id: String) -> bool:
	return _story() != null and bool(_story().call("has_flag", id))


func _set_flag(id: String) -> void:
	_story().call("set_flag", id)


func got() -> int:
	return _var("stray_got", 0) & 7


func has_home(i: int) -> bool:
	return got() & (1 << i) != 0


func all_home() -> bool:
	return got() == 7


func down() -> bool:
	return _flag("stray_down")


## The Steward has improved it (world/improve_ball.gd): a heap, and they sit where their windows were.
func ruined() -> bool:
	return down() and _flag("imp_ball")


## You have sent Fluttershy to Sunny Acres.
func sent_off() -> bool:
	if not ranch.has_method("_delivered_named_ids"):
		return false
	for id: Variant in ranch.call("_delivered_named_ids"):
		if StringName(str(id)) == HER:
			return true
	return false


func _met() -> bool:
	return sent_off() or _flag(CanonSpots.flag(HER)) or _day >= ANYHOW_DAY


## By daylight, and at dusk.
func _open() -> bool:
	if _day < FIRST_DAY or not _met():
		return false
	if down():
		return _phase == WorldStateScript.Phase.DUSK and not sent_off()
	return _phase == WorldStateScript.Phase.DAY or _phase == WorldStateScript.Phase.DUSK


## How many live in the house now: the four, and one more each day after.
func residents() -> int:
	return clampi(4 + _day - _var("stray_day", _day), 4, MOST)


## (Spawner.story_spots.) As long as she waits on her blanket for them.
func wants_the_lawn() -> bool:
	return _story() != null and _day >= FIRST_DAY and _met() and not down()


func lawn() -> Vector2:
	return CAMP


func _free() -> bool:
	if player == null or Cinematic.is_playing() or not player.is_on_floor():
		return false
	if ranch.has_method("_free_for_the_end") and not bool(ranch.call("_free_for_the_end")):
		return false
	# Not over somepony else's story.
	if ranch.has_method("mid_story") and bool(ranch.call("mid_story")):
		return false
	return true


## The clock's word, a few times a second: the phase and the day (0-based).
func tick(phase: int, day: int) -> void:
	_phase = phase
	_day = day
	if _story() == null or player == null or state == BUSY:
		return
	if day < FIRST_DAY:
		if _root != null:
			_strike()
		return
	_alone = sent_off()
	var want := "%s %s %s %d" % [down(), ruined(), _alone, residents() if down() else 0]
	if want != _laid or _root == null:
		_send_home()
		_lay()
		_laid = want
	var far := _flat(player.global_position, _spot())
	if _open() and far < (CAST_FROM if not down() else 30.0):
		if state == CLOSED:
			_call_cast()
	elif state != CLOSED and (far > CAST_TILL or not _open() and (far > 34.0 or _phase == WorldStateScript.Phase.NIGHT)):
		_send_home()
	_let_out(_open() and not down() and not _flag("stray_told"))
	_double(state != CLOSED and far < 40.0 and her != null)
	if state != READY or not _queue.is_empty() or not _open() or not _free():
		return
	if down():
		state = HOME
	elif not _flag("stray_met"):
		if far < SEE_FROM:
			_intro()
	elif _flag("stray_told"):
		if far < 11.0:
			_set_out()


## Where the thing to do is now.
func _spot() -> Vector3:
	return house_at() if down() or state in [LEAD, DOOR] else camp_at()


## Where the trail goes. She asks for them, and it went on pointing at HER: days_film.gd, who follows it like anypony,
## stood on her blanket till night (2026-12-24). The nearest loose one, until they are all behind you; then her.
func guide_at() -> Vector3:
	if down() or not _flag("stray_met"):
		return _spot()
	var best := Vector3.INF
	if state == LEAD:
		for s: Stray in _astray:
			if best == Vector3.INF or _flat(player.global_position, s.at) < _flat(player.global_position, best):
				best = s.at
	elif state == READY:
		for s: Stray in strays.values():
			if s.mode == WILD and is_instance_valid(s.node) and (best == Vector3.INF or _flat(player.global_position, s.at) < _flat(player.global_position, best)):
				best = s.at
	return best if best != Vector3.INF else _spot()


## The step in words, once she has asked.
func card() -> String:
	if down() or not _flag("stray_met"):
		return ""
	if state == READY:
		return "Bring Fluttershy the bunnies" if not _alone else "Bring the bunnies back"
	return "Follow the small one" if state == LEAD else ""


# --- places ---------------------------------------------------------------------------------

func _g(x: float, z: float, up := 0.0) -> Vector3:
	return Vector3(x, float(ground_fn.call(x, z)) + up, z)


func _c(at: Vector2, up := 0.0) -> Vector3:
	return _g(CAMP.x + at.x, CAMP.y + at.y, up)


func camp_at() -> Vector3:
	return _c(Vector2.ZERO)


func house_at() -> Vector3:
	return _g(HOUSE.x, HOUSE.y)


## A point in the house's frame (x right of the door as it faces you, z out of the door).
func _h(at: Vector3) -> Vector3:
	var p := Basis(Vector3.UP, HOUSE_YAW) * at
	return _g(HOUSE.x + p.x, HOUSE.y + p.z, at.y)


## Where you stand to knock, and where she does.
func door_mark() -> Vector3:
	return _h(Vector3(0.5, 0, 1.45))


func _her_mark() -> Vector3:
	return _h(Vector3(-0.5, 0, 1.4))


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# --- the set --------------------------------------------------------------------------------

func _strike() -> void:
	_send_home()
	if _root != null:
		_root.queue_free()
	_root = null
	_camp = null
	_house = null
	_front = null
	_laid = ""


func _put(on: Node3D, id: StringName, at: Vector3, size := 1.0, yaw := 0.0) -> Node3D:
	var n := GameProps.make(id)
	on.add_child(n)
	n.global_position = at
	n.rotation.y = yaw
	n.scale = Vector3.ONE * size
	return n


func _solid(on: Node3D, at: Vector3, size: Vector3, yaw := 0.0) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = LayersScript.PROPS
	b.collision_mask = 0
	var s := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	s.shape = box
	b.add_child(s)
	on.add_child(b)
	b.global_position = at + Vector3(0, size.y * 0.5, 0)
	b.rotation.y = yaw
	return b


func _lay() -> void:
	if _root != null:
		_root.queue_free()
	homed.clear()
	_root = Node3D.new()
	_root.name = "Set"
	add_child(_root)
	if ruined():
		_move_in()
		return
	_build_house()
	if down():
		_flatten()
		_move_in()
		return
	_camp = Node3D.new()
	_root.add_child(_camp)
	_put(_camp, &"picnic_blanket", camp_at(), 1.15, 0.2)
	_put(_camp, &"basket", _c(Vector2(1.35, -0.95)), 0.62, 0.5)
	_tag_line(_camp, _c(TAG_LINE), 0.35, 1 + _home_count(), 4)


func _home_count() -> int:
	var n := 0
	for i in 3:
		n += 1 if has_home(i) else 0
	return n


## The line, and `n` tags on it, with room for `room`.
func _tag_line(on: Node3D, at: Vector3, yaw: float, n: int, room: int) -> void:
	var l := _put(on, &"tag_line", at, 1.0, yaw)
	l.name = "TagLine"
	l.set_meta(&"room", room)
	for k in n:
		_hang(l, k)


## Its picture faces you, as big as there is room for.
func _hang(l: Node3D, k: int) -> Node3D:
	var t := GameProps.make(&"house_tag")
	l.add_child(t)
	t.name = "Tag%d" % k
	var few := int(l.get_meta(&"room", 4)) <= 4
	var size := 1.0 if few else 0.78
	t.scale = Vector3.ONE * size
	var x := -1.2 + 0.8 * k if few else -1.47 + 0.42 * k
	var y := 1.5 + 0.25 * (x / 1.71) ** 2
	t.position = Vector3(x, y - 0.385 * size, 0.03)
	t.rotation = Vector3(0, 0.07 * sin(k * 2.3), 0.05 * sin(k * 1.7 + 1.0))
	return t


func _tags_there() -> Node3D:
	return (_camp if _camp != null else _root).find_child("TagLine", true, false) as Node3D


func _build_house() -> void:
	_house = GameProps.make(&"home_front")
	_root.add_child(_house)
	_house.global_transform = Transform3D(Basis(Vector3.UP, HOUSE_YAW), house_at())
	GameProps.tint(_house, PLASTER)
	_front = _house.get_node(^"Front") as Node3D
	for n: String in ["Door", "WinL", "WinR"]:
		(_house.get_node(n) as Node3D).reparent(_front)
	# WHOSE IT IS (owner 2026-12-24: "the smiley face ... didn't resonate"): a stencil of a house was one more mark
	# to learn. It is their sun, on Day 2, as on their door.
	var sun := GameProps.make(&"acres_sun")
	_front.add_child(sun)
	sun.name = "TheirSun"
	sun.position = Vector3(0, 4.42, -0.2)
	sun.rotation.y = PI
	sun.scale = Vector3.ONE * 1.34
	# What holds it up, and goes on standing there.
	for x: float in [-2.45, 2.45]:
		_solid(_root, _h(Vector3(x, 0, -1.7)), Vector3(0.2, 1.6, 1.4), HOUSE_YAW)
	if not down():
		_solid(_root, house_at(), Vector3(7.4, 4.0, 0.5), HOUSE_YAW).name = "FrontSolid"
		for s: float in [-1.0, 1.0]:
			_put(_root, &"flower_tub", _h(Vector3(1.75 * s, 0, 0.75)), 0.8).name = "Tub%d" % int(s)
		_house_there(_flag("stray_told"))


## NOT THERE TILL THEY LOOK AT IT (owner 2026-12-24: "we ran into the fake house before the scene so it kinda
## ruined the surprise"). It stood on the lawn from the first day.
func _house_there(on: bool) -> void:
	if _root == null or _house == null or down():
		return
	_house.visible = on
	for c: Node in _root.get_children():
		if c is StaticBody3D:
			(c as StaticBody3D).process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
		elif String(c.name).begins_with("Tub"):
			(c as Node3D).visible = on
			for b: Node in c.find_children("*", "StaticBody3D", true, false):
				b.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED


## How it lies for the rest of the game: on its face.
func _flatten() -> void:
	var old := _root.get_node_or_null(^"FrontSolid")
	if old != null:
		old.free()
	_front.position = Vector3(0, 0.02, 0)
	_front.rotation = Vector3(PI * 0.5, 0, 0)
	# The painted panes, where they landed.
	for e: Array in LANDS:
		var w := _front.get_node(e[0] as String) as Node3D
		w.global_transform = Transform3D(Basis(Vector3.UP, HOUSE_YAW + float(e[2])) * Basis(Vector3.RIGHT, -PI * 0.5), _h(e[1]))
	_solid(_root, _h(Vector3(0, -0.4, 2.45)), Vector3(7.0, 0.5, 4.9), HOUSE_YAW).name = "BoardSolid"
	for i in 3:
		var at: Vector3 = [Vector3(2.32, 0, 1.95), Vector3(-2.32, 0, 1.95), Vector3(0, 0, 1.4)][i]
		var d := GroundCue.make(Color(0.3, 0.2, 0.13, 0.95), 0.85 if i < 2 else 1.3, 0.0)
		d.texture_albedo = GroundCue.picture(&"puff")
		d.texture_emission = null
		d.size.y = 0.3
		_root.add_child(d)
		d.global_position = _h(at)
		d.rotation.y = HOUSE_YAW


## The bunnies' house.
func _move_in() -> void:
	if ruined():
		_sit_there()
		return
	var kinds: Array[StringName] = [&"daisy", &"flower", &"daffodil", &"flower", &"daisy", &"flower"]
	var tints: Array[Color] = [Color.WHITE, Color(1.0, 0.5, 0.7), Color.WHITE, Color(0.65, 0.5, 1.0), Color.WHITE, Color(1.0, 0.6, 0.3)]
	for i in kinds.size():
		var at: Vector3 = [Vector3(-3.9, 0.5, 0.3), Vector3(3.85, 0.5, 0.8), Vector3(-3.8, 0.5, 5.0), Vector3(5.4, 0.5, 6.0), Vector3(0.2, 0.5, 7.2), Vector3(-3.3, 0.5, 6.2)][i]
		var f := _put(_root, kinds[i], _h(at), 0.85, i * 1.3)
		if kinds[i] == &"flower":
			GameProps.tint(f, tints[i], 0.1)
	_tag_line(_root, _h(Vector3(-5.6, 0, 4.6)), HOUSE_YAW + 0.75, residents(), MOST)
	_put(_root, &"basket", _h(Vector3(-4.4, 0, 5.9)), 0.62, 0.5)
	for i in residents():
		var fur: Color = FIRST_FUR if i == 3 else (LOOSE[i][0] if i < 3 else LOOSE[i % 3][0])
		var size := SMALL if i == 0 else (BIG if i < 4 else 1.25)
		var at := HOLES[i]
		var b := _bunny(fur, size)
		_root.add_child(b)
		b.global_position = _h(at) + Vector3(0, 0.0 if i < 4 else 0.0, 0)
		b.rotation.y = HOUSE_YAW + PI + 0.5 * sin(i * 2.1)
		homed.append(b)
	# The newest has only just come.
	if residents() > 4:
		_wear_tag(homed[-1])


## In front of the heap, in the old order, with the gaps where the wall was between them.
func _sit_there() -> void:
	const Ball := preload("res://world/improve_ball.gd")
	var home := Ball.home_at()
	home.origin = _g(home.origin.x, home.origin.z)
	_put(_root, &"imp_heap_home", home.origin, 1.15, 3.4)
	_solid(_root, home.origin, Vector3(2.4, 0.55, 2.4), 0.5)
	_tag_line(_root, _h(Vector3(-5.6, 0, 4.6)), HOUSE_YAW + 0.75, residents(), MOST)
	for i in residents():
		var b := _bunny(FIRST_FUR if i == 3 else LOOSE[i % 3][0], SMALL if i == 0 else (BIG if i < 4 else 1.25))
		_root.add_child(b)
		var at := Ball.seat(home, i)
		b.global_position = _g(at.x, at.z)
		b.global_rotation = Vector3(0, PI * 1.5, 0)
		homed.append(b)


static func _bunny(fur: Color, size: float) -> Node3D:
	var b := Critters._model(Critters.BUNNY, "Bunny", &"bunny", {"fur": fur})
	b.scale = Vector3.ONE * size
	b.set_meta(&"size", size)
	# Somepony tied a bow on every one.
	var r := GameProps.make(&"bunny_ribbon")
	b.add_child(r)
	r.name = "Ribbon"
	return b


## The tag, on its ribbon.
static func _wear_tag(b: Node3D) -> Node3D:
	var t := GameProps.make(&"house_tag")
	b.add_child(t)
	t.name = "Tag"
	t.scale = Vector3.ONE * 0.36
	t.position = Vector3(0, 0.1, -0.165)
	t.rotation = Vector3(0.14, PI, 0)
	return t


# --- the loose ones -------------------------------------------------------------------------

func _let_out(on: bool) -> void:
	for i in 3:
		var out := strays.has(i)
		var s: Stray = strays.get(i)
		if on and not has_home(i) and not out:
			var h: Vector2 = LOOSE[i][2]
			if _flat(player.global_position, _g(h.x, h.y)) < OUT_FROM:
				_loose(i)
		elif out and not on and s.mode != IN:
			s.node.queue_free()
			line.erase(s)
			strays.erase(i)


func _loose(i: int) -> Stray:
	var s := Stray.new()
	s.i = i
	s.size = LOOSE[i][1]
	s.node = _bunny(LOOSE[i][0], s.size)
	add_child(s.node)
	s.tag = _wear_tag(s.node)
	var h: Vector2 = LOOSE[i][2]
	s.home = _g(h.x, h.y)
	s.at = s.home
	s.bell = 1.0 + i
	strays[i] = s
	if i == LUCKY:
		s.balloon = GameProps.make(&"balloon")
		add_child(s.balloon)
		GameProps.tint(s.balloon, Color(1.0, 0.8, 0.2))
		var st := GameProps.make(&"balloon_string")
		s.balloon.add_child(st)
		st.position.y = -0.52
		s.balloon.scale = Vector3.ONE * 1.35
	s.node.global_position = s.at
	return s


func _speed() -> float:
	return Vector2(player.velocity.x, player.velocity.z).length()


## It hops. True once it is there.
func _hop(s: Stray, to: Vector3, speed: float, delta: float, high := 0.24) -> bool:
	var d := to - s.at
	d.y = 0.0
	var there := d.length() < 0.12
	if not there or fposmod(s.beat, 1.0) > 0.08:
		var was := floorf(s.beat)
		s.beat += delta * clampf(speed / 1.1, 2.2, 4.6)
		if there and floorf(s.beat) > was:
			s.beat = floorf(s.beat)
		if floorf(s.beat) > was:
			_pat(s.node.global_position)
	if not there:
		var step := minf(speed * delta, d.length())
		s.at += d.normalized() * step
		var yaw := atan2(-d.x, -d.z)
		s.node.rotation.y = lerp_angle(s.node.rotation.y, yaw, clampf(delta * 12.0, 0.0, 1.0))
	s.at.y = float(ground_fn.call(s.at.x, s.at.z))
	var k := fposmod(s.beat, 1.0)
	s.node.global_position = s.at + Vector3(0, sin(PI * k) * high * s.size, 0)
	var q := 1.0 + 0.13 * sin(PI * k) - 0.12 * maxf(0.0, 1.0 - absf(k - 0.02) * 9.0)
	s.node.scale = Vector3(s.size / sqrt(q), s.size * q, s.size / sqrt(q))
	return there and k < 0.09


func _turn(n: Node3D, to: Vector3, delta: float, rate := 7.0) -> void:
	var d := to - n.global_position
	n.rotation.y = lerp_angle(n.rotation.y, atan2(-d.x, -d.z), clampf(delta * rate, 0.0, 1.0))


static func _ears(b: Node3D, back: float, secs := 0.2) -> void:
	if is_instance_valid(b) and b.has_node(^"EarL"):
		Bunnies._ears(b, back, secs)


## Two small feet, down on the grass.
func _pat(at: Vector3) -> void:
	if at.distance_squared_to(player.global_position) < 400.0 or Cinematic.is_playing():
		_snd(&"pat", at, -13.0, 4.0)


## Along `points` in hops, a pat for each.
func _hop_to(tw: Tween, b: Node3D, points: Array, step: float, secs: float, high: float, wait := 0.0) -> void:
	var n := Kit.hop_path(tw, b, points, step, secs, high)
	var pats := b.create_tween()
	if wait > 0.0:
		pats.tween_interval(wait)
	for k in n:
		pats.tween_interval(secs)
		pats.tween_callback(func() -> void: _pat(b.global_position))


func _bell(s: Stray, db := -2.0) -> void:
	_snd(&"jingle", s.node.global_position + Vector3(0, 0.4, 0), db, 9.0)


func _wild(s: Stray, delta: float) -> void:
	var far := _flat(player.global_position, s.at)
	s.bell -= delta
	if s.bell <= 0.0 and far < 45.0:
		s.bell = randf_range(4.0, 6.5)
		if s.i != OTHER:
			_bell(s)
			if s.goal == Vector3.INF and s.i == SHY and far > 8.0:
				s.beat = floorf(s.beat) + 0.1
	match s.i:
		SHY:
			_wild_shy(s, far, delta)
		LUCKY:
			_wild_lucky(s, far, delta)
		OTHER:
			_wild_other(s, far, delta)


func _wild_shy(s: Stray, far: float, delta: float) -> void:
	if s.goal != Vector3.INF:
		if _hop(s, s.goal, 6.4, delta, 0.34):
			s.goal = Vector3.INF
			_ears(s.node, 0.0)
		return
	_hop(s, s.at, 2.0, delta)
	if far < 9.0:
		_turn(s.node, player.global_position, delta)
	# Five times is enough for anybunny.
	if far < 5.5 and _speed() > RUNS and s.bolts < 5:
		s.bolts += 1
		s.calm = 0.0
		var best := s.home
		var most := -INF
		for b in BOLTS:
			var p := s.home + Vector3(b.x, 0, b.y)
			var v := _flat(p, player.global_position) - (6.0 if _flat(p, s.at) < 1.0 else 0.0)
			if v > most:
				most = v
				best = p
		s.goal = _g(best.x, best.z)
		_ears(s.node, 75.0, 0.12)
		_bell(s, 0.0)
		_star(s.node.global_position + Vector3(0, 1.2, 0), 0.4, Color(1.0, 0.95, 0.7))
		return
	if far < 5.5:
		s.calm += delta * (1.0 if _speed() < 0.4 else 0.75)
		if s.calm > 0.35 and far > 1.5:
			# It comes to you.
			_hop(s, player.global_position, 1.5, delta, 0.16)
		if s.calm > CALM and far < 2.4 or s.calm > 6.0:
			_join(s)
	else:
		s.calm = maxf(s.calm - delta, 0.0)


func _wild_lucky(s: Stray, far: float, delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	var up := FLOAT_UP + 0.16 * sin(t * 1.4)
	var p := s.home + Vector3(sin(t * 0.35) * 1.0, 0, cos(t * 0.27) * 0.8)
	s.at = _g(p.x, p.z)
	s.node.global_position = s.at + Vector3(0, up, 0)
	s.node.rotation.y += delta * 0.35
	# It hangs from the back of its collar, paddling.
	s.node.rotation.x = -0.12
	s.node.rotation.z = 0.12 * sin(t * 2.2)
	_place_balloon(s)
	if far < 1.5 and not player.is_on_floor():
		s.balloon.queue_free()
		s.balloon = null
		SceneSound.play(self, &"party_pop", -6.0)
		_twinkle(s.node.global_position + Vector3(0, 1.6, 0), 9, 0.9, Color(1.0, 0.85, 0.3))
		s.node.rotation = Vector3(0, s.node.rotation.y, 0)
		var from := up
		s.mode = COMING
		s.node.create_tween().tween_method(func(k: float) -> void:
			s.node.global_position = s.at + Vector3(0, from * (1.0 - k * k), 0), 0.0, 1.0, 0.45)
		get_tree().create_timer(0.5, false).timeout.connect(func() -> void:
			if is_instance_valid(s.node) and s.mode == COMING:
				_join(s))


func _place_balloon(s: Stray) -> void:
	s.balloon.global_position = s.node.global_position + Vector3(0, 0.38 * s.size + 1.98, 0)
	s.balloon.rotation.z = -s.node.rotation.z * 0.5


## Are you looking at it?
func _seen(p: Vector3) -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return false
	var d := p + Vector3(0, 0.5, 0) - cam.global_position
	return -cam.global_basis.z.dot(d.normalized()) > cos(deg_to_rad(cam.fov * 0.5 * 1.45))


func _wild_other(s: Stray, far: float, delta: float) -> void:
	if far > 24.0:
		s.near = 0.0
		return
	var seen := _seen(s.at)
	# Not until you have noticed it, standing there.
	if s.bolts == 0:
		if (not seen or far > 16.0) and far > 6.0:
			return
		s.bolts = 1
	s.near += delta
	# This near, the camera at your tail always has it in view: you turn round and there it is.
	if far < 4.4 and s.near > 0.6:
		_join(s)
		return
	if seen and s.near < 45.0:
		# Mid-hop, one ear up. It has always been here.
		if s.ring > 0.4:
			_ears(s.node, 0.0, 0.05)
		s.ring = 0.0
		return
	s.ring += delta
	if s.ring < 0.25:
		return
	if s.ring - delta < 0.25 and far < 14.0:
		_bell(s, -4.0)
	_hop(s, player.global_position, 4.6, delta, 0.2)


## It is yours to take home.
func _join(s: Stray) -> void:
	s.mode = FOLLOW
	s.beat = ceilf(s.beat)
	line.append(s)
	_ears(s.node, 0.0)
	_bell(s, 0.0)
	var h := _star(s.node.global_position + Vector3(0, 1.3, 0), 0.5, Color(1.0, 0.45, 0.6), &"heart", 1.3)
	h.create_tween().tween_property(h, "global_position:y", h.global_position.y + 0.7, 1.2)


func _follow(delta: float) -> void:
	var p := player.global_position
	if _trail.is_empty() or _flat(_trail[0], p) > 0.3:
		_trail.push_front(p)
		if _trail.size() > 60:
			_trail.pop_back()
	_still = _still + delta if _speed() < 0.3 else 0.0
	var way := camp_at() - p
	way.y = 0.0
	way = way.normalized() if way.length() > 0.1 else Vector3.FORWARD
	for k in line.size():
		var s := line[k]
		var back := 1.7 + 1.0 * k
		var goal := _trail[mini(int(back / 0.3), _trail.size() - 1)]
		if _still > 0.7:
			# While you stand, it waits on the side home is on, looking that way, then at you.
			var side := way.cross(Vector3.UP) * (0.55 if k % 2 else -0.55) * k
			goal = p + way * (1.7 + 0.35 * k) + side
		var gap := _flat(s.at, goal)
		if gap > 26.0:
			s.at = _g(goal.x, goal.z)
		if _hop(s, goal if gap > 0.45 else s.at, clampf(gap * 2.2, 1.6, 7.5), delta) and _still > 0.7:
			_turn(s.node, camp_at() if fmod(_still, 4.0) < 2.4 else p, delta)


# --- the cast -------------------------------------------------------------------------------

func _call_cast() -> void:
	state = READY
	_queue = [&"angel", &"first"]
	if not _alone:
		_queue.append(HER)
	if down():
		_queue = [HER]
	else:
		for i in 3:
			if has_home(i):
				_queue.append(StringName("home%d" % i))
		_queue.append(&"birds")
	_wait = 0.0


func _build_one() -> void:
	var who: StringName = _queue.pop_front()
	match who:
		HER:
			her = StageActor.spawn(self, HER, _h(Vector3(-2.3, 0, 7.8)) if down() else _c(Vector2(0.1, -1.5)))
			her.face(house_at() if down() else _c(Vector2(1.2, 6.0)))
			her.express(&"happy" if down() else &"worried", 0.0)
			if not down():
				her.clip(&"lie")
		&"angel":
			angel = Bunnies._angel()
			add_child(angel)
			angel.scale = Vector3.ONE * 1.15
			angel.set_meta(&"size", 1.15)
			angel.global_position = _c(Vector2(-1.75, 0.5) if not _alone else Vector2(0.1, -0.7))
			# His back to all of it. Or, if she has gone, his face to the road she went by.
			angel.rotation.y = 0.9 if not _alone else _yaw_to(angel.global_position, Vector3(-89, 0, -1))
		&"birds":
			for i in 5:
				var b := Critters.bird([Color(0.35, 0.62, 0.95), Color(0.98, 0.82, 0.25), Color(0.95, 0.45, 0.5)][i % 3])
				add_child(b)
				b.scale = Vector3.ONE * 2.0
				Critters.flap(b, 0.9, 3.2, 600.0)
				_birds.append(b)
		&"first":
			_sit_home(3, FIRST_FUR, BIG)
		_:
			var i := int(String(who).right(1))
			_sit_home(i, LOOSE[i][0], LOOSE[i][1])


static func _yaw_to(from: Vector3, to: Vector3) -> float:
	var d := to - from
	return atan2(-d.x, -d.z)


func _sit_home(i: int, fur: Color, size: float) -> void:
	var b := _bunny(fur, size)
	add_child(b)
	b.name = "Home%d" % i
	b.global_position = _c(BLANKET[i], 0.05)
	b.rotation.y = _yaw_to(b.global_position, _c(Vector2(0.4, 5.0)))
	homed.append(b)


func _send_home() -> void:
	state = CLOSED
	_queue.clear()
	_told_t = -1.0
	_lead = null
	_angel_s = null
	for s: Stray in strays.values():
		if is_instance_valid(s.node):
			s.node.queue_free()
		if s.balloon != null and is_instance_valid(s.balloon):
			s.balloon.queue_free()
	strays.clear()
	line.clear()
	_astray.clear()
	for c in _clover:
		if is_instance_valid(c):
			c.queue_free()
	_clover.clear()
	_trail.clear()
	if _ring != null:
		_ring.queue_free()
		_ring = null
	for n: Variant in [her, angel]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	her = null
	angel = null
	for b in _birds:
		b.queue_free()
	_birds.clear()
	if not down():
		for n in homed:
			if is_instance_valid(n):
				n.queue_free()
		homed.clear()
	_double(false)


## One of her: while she is out here, the one in your pen, on your line or at her spot is away.
func _double(on: bool) -> void:
	if not on:
		for e: Array in _doubles:
			if is_instance_valid(e[0]):
				StageActor.bring_back(e[0])
		_doubles.clear()
		return
	for n: Node in get_tree().get_nodes_in_group(&"pony_body"):
		var p := n as Pony
		if p == null or p.get_data() == null or StringName(p.get_data().id) != HER or p.is_stock():
			continue
		if _doubles.any(func(e: Array) -> bool: return is_instance_valid(e[0]) and e[0] == p):
			continue
		_doubles.append([p])
		StageActor.put_away(p)


# --- every frame ----------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _root == null or player == null:
		return
	if not _queue.is_empty():
		_wait -= delta
		if _wait <= 0.0 and not Cinematic.is_playing() and (_queue[0] != HER or StageActor.at_hand(HER)):
			_wait = 0.12
			_build_one()
	# Somepony else's scene: she is not in the back of it.
	var out := not Cinematic.is_playing() or state == BUSY
	if her != null and her.visible != out and state != BUSY:
		her.visible = out
	_circle()
	if Cinematic.is_playing():
		return
	if _story() == null:
		return
	for s: Stray in strays.values():
		if s.mode == WILD:
			_wild(s, delta)
	if not line.is_empty():
		_follow(delta)
		if state == READY and _queue.is_empty() and _flag("stray_met") and _flat(player.global_position, camp_at()) < HOME_R:
			_bring_in()
	if _told_t >= 0.0 and state == READY:
		_told_t += delta
		if _told_t > 3.0 and _free():
			_told()
	if state == LEAD:
		_leading(delta)
	elif state == HOME or down():
		_pottering(delta)


## Over the blanket, so you can see it from your door.
func _circle() -> void:
	var t := Time.get_ticks_msec() * 0.001
	for i in _birds.size():
		var a := t * 0.55 + TAU * i / _birds.size()
		var r := 2.6 + 0.5 * sin(t * 0.7 + i * 2.0)
		var c := camp_at() + Vector3(0, 6.2 + 0.7 * sin(t * 0.9 + i * 1.7), 0)
		_birds[i].global_position = c + Vector3(cos(a) * r, 0, sin(a) * r)
		_birds[i].rotation.y = -a + PI
		_birds[i].rotation.z = -0.25


# --- home -----------------------------------------------------------------------------------

## Each to its place on the blanket; its tag to the line.
func _bring_in() -> void:
	var came := line.duplicate()
	line.clear()
	_last = null
	for k in came.size():
		var s: Stray = came[k]
		s.mode = IN
		var n := 1 + _home_count()
		_story().call("set_var", "stray_got", got() | (1 << s.i))
		strays.erase(s.i)
		homed.append(s.node)
		s.node.name = "Home%d" % s.i
		s.node.set_meta(&"size", s.size)
		var tw := s.node.create_tween()
		tw.tween_interval(0.3 * k)
		_hop_to(tw, s.node, [_c(BLANKET[s.i], 0.05)], 0.8, 0.2, 0.25, 0.3 * k)
		tw.tween_callback(func() -> void:
			s.node.rotation.y = _yaw_to(s.node.global_position, _c(Vector2(0.4, 5.0)))
			if s.node != _last:
				_untie(s.node, n))
	# The last one's comes off where you can see it (_told).
	if all_home() and not came.is_empty():
		_last = (came[-1] as Stray).node
	if her != null:
		her.clip(&"idle")
		her.express(&"happy")
		her.face(_c(BLANKET[2]))
		BarkScript.pop(her, "Oh, thank you!" if not all_home() else "There, there. All safe.")
	if all_home():
		_told_t = 0.0


## Off its neck, over in the air, and onto the line with the others.
func _untie(b: Node3D, n: int) -> void:
	var t := b.get_node_or_null(^"Tag") as Node3D
	var l := _tags_there()
	if l == null:
		return
	var up := _hang(l, n)
	if t == null:
		return
	var from := t.global_position
	t.queue_free()
	var to := up.global_position
	var size := up.scale
	up.global_position = from
	_snd(&"jingle", from, -4.0, 9.0)
	var tw := up.create_tween()
	tw.tween_method(func(k: float) -> void:
		up.global_position = from.lerp(to, k) + Vector3(0, sin(PI * k) * 0.9, 0)
		up.scale = size * lerpf(0.9, 1.0, k), 0.0, 1.0, 0.8).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void: _snd(&"jingle", to, -8.0, 9.0))


# --- cameras --------------------------------------------------------------------------------

func _dip(on: bool) -> void:
	if ranch.has_method("_music_dip"):
		ranch.call("_music_dip", on)


## Play `shots` with the set clear; true if it was skipped. `with_you`: you are in it.
func _film(shots: Array, at: Vector3, with_you := false) -> bool:
	var cams: Array[Vector3] = []
	for s: Dictionary in shots:
		for k: String in ["from", "to"]:
			if s.get(k) is Vector3:
				cams.append(s[k])
	var hidden := StageActor.clear_set(ranch, at, 24.0)
	hidden.append_array(StageActor.clear_view(ranch, cams, at + Vector3(0, 0.8, 0), [self, player]))
	_dip(true)
	var first: Callable = shots[0].get("call", Callable())
	shots[0]["call"] = func() -> void:
		player.visible = with_you
		if first.is_valid():
			first.call()
	var skipped: bool = await Cinematic.shared(get_tree()).play(shots, {"freeze": [player], "host": ranch})
	_new_cues()
	player.visible = true
	StageActor.restore_set(hidden)
	_dip(false)
	return skipped


func _stand_player(at: Vector3, toward: Vector3) -> void:
	at.y = float(ground_fn.call(at.x, at.z)) + 0.05
	player.global_position = at
	player.velocity = Vector3.ZERO
	var yaw := _yaw_to(at, toward)
	var vis := player.get_node_or_null(^"Visuals") as Node3D
	if vis != null:
		vis.rotation.y = yaw
	if player.has_method("reset_tick_blend"):
		player.call("reset_tick_blend")
	var rig := player.get_node_or_null(^"CameraPivot/CameraRig")
	if rig != null and rig.has_method("reset_look"):
		rig.call("reset_look", yaw)


## On something of the set, so a scene that is over takes its cues with it.
func _after(secs: float, f: Callable) -> void:
	var tw := _cues.create_tween()
	tw.tween_interval(secs)
	tw.tween_callback(f)


var _cues: Node


func _new_cues() -> void:
	if _cues != null and is_instance_valid(_cues):
		_cues.free()
	_cues = Node.new()
	add_child(_cues)


## Her voice for it: assets/audio/voice/proof/fluttershy/stray_<take>.wav.
func _line(take: String, text: String) -> void:
	if her != null:
		her.speak("fluttershy/stray_" + take, text, Cinematic.shared(get_tree()))


# --- hello ----------------------------------------------------------------------------------

func _intro() -> void:
	state = BUSY
	_set_flag("stray_met")
	_new_cues()
	var first := homed[0] if not homed.is_empty() else null
	var tag: Node3D = _wear_tag(first) if first != null else null
	var sits := _c(BLANKET[3])
	var shots: Array = [
		{"from": _c(Vector2(2.6, 7.4), 2.2), "to": _c(Vector2(2.1, 6.2), 1.8), "look": _c(Vector2(-0.2, -0.6), 1.0), "time": 3.0, "fov": 46.0}]
	if her != null:
		var face := her.global_position + Vector3(0, 1.0, 0)
		shots.append({"time": 3.6, "fov": 34.0, "dof": "look", "ease": "hold",
			"setup": func() -> Dictionary:
				face = her.face_point()
				return {"from": face + Vector3(1.0, 0.1, 2.9), "look": face + Vector3(-0.05, 0.12, 0)},
			"call": func() -> void:
				her.express(&"worried", 0.1)
				_after(0.4, func() -> void: _line("keep", "Oh! Um... they keep turning up."))})
	shots.append({"from": sits + Vector3(1.9, 0.7, 1.45), "to": sits + Vector3(1.55, 0.6, 1.2), "look": sits + Vector3(0, 0.52, 0), "time": 3.1, "fov": 36.0, "dof": "look",
		"call": func() -> void:
			if her != null:
				her.visible = false
			if first != null:
				first.rotation.y = _yaw_to(first.global_position, first.global_position + Vector3(1.55, 0, 1.2))
				_after(0.5, func() -> void: _snd(&"jingle", first.global_position, 0.0, 9.0))})
	if strays.has(LUCKY):
		var s: Stray = strays[LUCKY]
		var b := s.node.global_position
		var back := (camp_at() - b) * Vector3(1, 0, 1)
		shots.append({"from": b + back.normalized() * 6.5 + Vector3(0, 0.6, 0), "to": b + back.normalized() * 5.2 + Vector3(0, 0.3, 0), "look": b + Vector3(0, 1.1, 0), "time": 3.0, "fov": 42.0,
			"call": func() -> void: _bell(s, 2.0)})
	if her != null:
		shots.append({"time": 3.4, "fov": 34.0, "dof": "look", "ease": "hold",
			"setup": func() -> Dictionary:
				var face := her.face_point()
				return {"from": face + Vector3(1.5, 0.05, 2.3), "look": face + Vector3(0.0, 0.1, 0)},
			"call": func() -> void:
				her.visible = true
				her.express(&"shy", 0.2)
				_after(0.3, func() -> void: _line("softly", "Could you bring them? Softly?"))})
	else:
		shots.append({"from": _c(Vector2(-0.9, 2.2), 0.75), "to": _c(Vector2(-0.8, 1.7), 0.7), "look": angel.global_position + Vector3(0, 0.6, 0), "time": 3.4, "fov": 38.0, "dof": "look",
			"call": func() -> void:
				_after(1.2, func() -> void: _angel_to(player.global_position))})
	await _film(shots, camp_at())
	if tag != null and is_instance_valid(tag):
		tag.queue_free()
	if her != null:
		her.visible = true
		her.express(&"shy")
	state = READY


func _angel_to(at: Vector3) -> void:
	if angel != null and is_instance_valid(angel):
		var to := _yaw_to(angel.global_position, at)
		var from := angel.rotation.y
		angel.create_tween().tween_method(func(k: float) -> void: angel.rotation.y = lerp_angle(from, to, k), 0.0, 1.0, 0.3)


# --- all the same tag -----------------------------------------------------------------------

func _told() -> void:
	state = BUSY
	_told_t = -1.0
	_set_flag("stray_told")
	_new_cues()
	var l := _tags_there()
	var mid := l.global_position + Vector3(0, 1.3, 0)
	var out := l.global_basis.z
	var along := l.global_basis.x
	var seat := _c(Vector2(0.15, 0.4), 0.5)
	var shots: Array = []
	# One still has his on. It comes off his neck and goes up with the others.
	var mine := _last if _last != null and is_instance_valid(_last) else null
	var slot := along * 1.2
	var sat := l.global_position + along * 1.05 + out * 0.5
	sat.y = float(ground_fn.call(sat.x, sat.z))
	var worn: Node3D = null
	var hung: Node3D = null
	if mine != null:
		var was := l.get_node_or_null(^"Tag3") as Node3D
		if was != null:
			was.free()
		worn = mine.get_node_or_null(^"Tag") as Node3D
		if worn == null:
			worn = _wear_tag(mine)
		hung = _hang(l, 3)
		hung.visible = false
		var mark := sat + along * 1.35 + out * 0.1
		shots.append({"from": sat + out * 3.9 - along * 0.35 + Vector3(0, 1.15, 0), "to": sat + out * 3.4 - along * 0.25 + Vector3(0, 1.1, 0), "look": sat + Vector3(0, 0.92, 0) + along * 0.3, "time": 4.8, "fov": 44.0, "ease": "linear",
			"call": func() -> void:
				# Just the two of them.
				for b: Node3D in homed + [angel]:
					if b != null and is_instance_valid(b):
						b.visible = b == mine
				mine.global_position = sat
				mine.rotation.y = _yaw_to(sat, sat + out * 3.0 - along * 0.6)
				if her != null:
					her.stop()
					her.global_position = Vector3(mark.x, float(ground_fn.call(mark.x, mark.z)), mark.z)
					her.face(sat)
					her.clip(&"graze", 0.5)
					her.express(&"happy", 0.0)
				_after(1.5, func() -> void: _take_off(worn, hung)),
			})
	# Four, in a row: the same little house on every one. The bells, and no other sound.
	shots.append({"told_over": true, "from": mid - along * 1.2 + out * 1.75 - Vector3(0, 0.1, 0), "to": mid + along * 0.55 + out * 1.75 - Vector3(0, 0.1, 0), "look": mid - along * 1.2 - Vector3(0, 0.2, 0), "look_to": mid + along * 0.55 - Vector3(0, 0.2, 0), "time": 4.6, "fov": 40.0, "ease": "linear", "dof_amount": 0.0,
		"call": func() -> void:
			if hung != null:
				hung.visible = true
			if mine != null:
				mine.visible = false
			if her != null:
				her.visible = false
			for k in 4:
				_after(0.4 + 0.9 * k, func() -> void: _snd(&"jingle", mid, -9.0, 9.0))
			_after(1.2, func() -> void: _line("same", "They're all from the same home."))})
	if her != null:
		# Beside the last of them, looking at him.
		shots.append({"time": 3.6, "fov": 36.0, "dof": "look", "ease": "hold",
			"setup": func() -> Dictionary:
				her.visible = true
				if angel != null:
					angel.visible = true
				if mine != null:
					mine.visible = true
				her.stop()
				var on := l.global_position + along * 1.95 + out * 0.75
				her.global_position = Vector3(on.x, float(ground_fn.call(on.x, on.z)), on.z)
				her.clip(&"idle", 0.0)
				her.anim.seek(0.0, true)
				her.face(on + out * 3.0 - along * 1.6)
				var face := her.face_point()
				return {"from": face + out * 2.7 + along * 0.75 + Vector3(0, 0.05, 0), "look": face - along * 0.42 + Vector3(0, 0.02, 0)},
			"call": func() -> void:
				her.express(&"happy", 0.1)
				_after(0.4, func() -> void: _line("miss", "Somepony must miss them so much."))
				_after(2.6, func() -> void: her.express(&"worried", 0.5))})
	# Every ear goes down.
	shots.append({"from": seat + Vector3(0.6, 0.7, 4.7), "to": seat + Vector3(0.5, 0.6, 4.2), "look": seat + Vector3(0, 0.45, 0), "time": 3.4, "fov": 40.0, "ease": "linear",
		"call": func() -> void:
			_sit_down()
			for b in homed:
				if is_instance_valid(b):
					b.rotation.y = _yaw_to(b.global_position, _c(Vector2(0.4, 5.0)))
			_after(1.1, func() -> void:
				for b in homed:
					_ears(b, 80.0, 0.25)
				Kit.sfx(self, "wobble", -10.0, 0.7))})
	# And the smallest one looks up the lawn. (It is there from the wide of them looking; before that, nothing is.)
	var small := _small()
	var h := house_at()
	if small != null:
		var from := small.global_position
		var way := ((h - from) * Vector3(1, 0, 1)).normalized()
		var side := way.cross(Vector3.UP)
		shots.append({"from": from - way * 3.4 + side * 0.5 + Vector3(0, 1.25, 0), "to": from - way * 2.8 + side * 0.4 + Vector3(0, 1.15, 0), "look": from + way * 6.0 + Vector3(0, 0.2, 0), "time": 4.0, "fov": 40.0,
			"call": func() -> void:
				_house_there(true)
				if her != null:
					her.visible = false
				if angel != null:
					angel.visible = false
				_after(0.8, func() -> void:
					small.rotation.y = _yaw_to(from, h)
					_snd(&"jingle", from, -4.0, 9.0))
				# Then all of them.
				_after(1.9, func() -> void:
					for b in homed:
						if is_instance_valid(b):
							b.rotation.y = _yaw_to(b.global_position, h))})
	# There it is: the picture on the tag.
	shots.append({"from": _h(Vector3(0, 2.5, 16.0)), "to": _h(Vector3(0, 2.6, 14.0)), "look": _h(Vector3(0, 3.1, 0)), "time": 3.4, "fov": 38.0, "ease": "linear", "dof_amount": 0.0,
		"call": func() -> void:
			_house_there(true)
			_after(0.4, func() -> void: _snd(&"jingle", house_at(), 2.0, 14.0))})
	await _film(shots, camp_at())
	_house_there(true)
	# However it ended: everybunny on the blanket, and four tags on the line.
	if worn != null and is_instance_valid(worn):
		worn.queue_free()
	if hung != null and is_instance_valid(hung):
		hung.visible = true
	_last = null
	_sit_down()
	if her != null:
		her.visible = true
	if angel != null:
		angel.visible = true
	state = READY


## Each in its place on the blanket.
func _sit_down() -> void:
	for b in homed:
		if is_instance_valid(b):
			b.visible = true
			b.global_position = _c(BLANKET[int(String(b.name).right(1))], 0.05)
	if her != null:
		var at := _c(Vector2(0.1, -1.5))
		her.global_position = at
		her.clip(&"idle")
		her.face(_c(Vector2(0.9, 5.0)))


## She has it by the loop: off his neck, up as she lifts her head, and over the line.
func _take_off(worn: Node3D, hung: Node3D) -> void:
	if not is_instance_valid(worn) or not is_instance_valid(hung):
		return
	var from := worn.global_transform
	var to := hung.global_transform
	worn.queue_free()
	hung.visible = true
	hung.global_transform = from
	_snd(&"jingle", from.origin, -2.0, 9.0)
	if her != null:
		her.clip(&"idle", 0.7)
	var held := her
	hung.create_tween().tween_method(func(k: float) -> void:
		var x := from.interpolate_with(to, smoothstep(0.0, 1.0, k))
		if held != null and is_instance_valid(held):
			# By her lips for the middle of it.
			var lips := held.face_point() - held.global_basis.z * 0.3 - Vector3(0, 0.45, 0)
			x.origin = x.origin.lerp(lips, 0.75 * sin(PI * k))
		else:
			x.origin.y += 0.5 * sin(PI * k)
		hung.global_transform = x, 0.0, 1.0, 1.5)
	_after(1.55, func() -> void:
		_snd(&"jingle", to.origin, -5.0, 9.0)
		if her != null:
			her.express(&"happy", 0.2))


func _small() -> Node3D:
	for b in homed:
		if is_instance_valid(b) and b.name == &"Home0":
			return b
	return null


# --- the way there --------------------------------------------------------------------------

func _path(s: float) -> Vector3:
	var a := camp_at()
	var b := _h(Vector3(-3.0, 0, 1.9))
	return a.lerp(b, clampf(s / _flat(a, b), 0.0, 1.0))


func _set_out() -> void:
	var small := _small()
	if small == null:
		return
	state = LEAD
	_lead = Stray.new()
	_lead.node = small
	_lead.i = SHY
	_lead.size = SMALL
	_lead.at = small.global_position
	_lead_s = 1.5
	_stop = 0
	_new_cues()
	_said_wait = 0.0
	strays.clear()
	for b in homed:
		_ears(b, 0.0)
		if b == small:
			continue
		var s := Stray.new()
		s.node = b
		s.size = float(b.get_meta(&"size", 1.0))
		s.at = b.global_position
		s.mode = IN
		strays[10 + strays.size()] = s
	if her != null:
		her.clip(&"idle")
		her.express(&"happy")
		BarkScript.pop(her, "Lead the way, little one.")


## The smallest hops ahead and looks back for you. She walks with it, the others after her.
func _leading(delta: float) -> void:
	var a := camp_at()
	var b := _h(Vector3(-3.0, 0, 1.9))
	var whole := _flat(a, b)
	var way := ((b - a) * Vector3(1, 0, 1)).normalized()
	var side := way.cross(Vector3.UP)
	var gap := _flat(player.global_position, _lead.at)
	var mine := (player.global_position - a).dot(way)
	if _astray.is_empty() and _stop < STOPS.size() and _lead_s >= float(STOPS[_stop][0]):
		_stray_off(way, side)
	if not _astray.is_empty():
		_herding(delta)
	elif gap < 9.0 or mine > _lead_s - 3.0:
		_lead_s = minf(_lead_s + delta * 3.3, whole)
		_said_wait = 0.0
	else:
		_said_wait += delta
	var there := _lead.mode != AWAY and _hop(_lead, _path(_lead_s), 4.4, delta)
	if there and _lead_s < whole:
		_turn(_lead.node, player.global_position, delta)
		if _said_wait > 3.0 and gap < 40.0 and _astray.is_empty():
			_said_wait = -6.0
			_bell(_lead, 0.0)
	var k := 0
	for s: Stray in strays.values():
		if s.mode != IN:
			continue
		var at := _path(_lead_s - 3.4 - 0.8 * k) + side * (0.9 - 0.8 * k)
		if _lead_s >= whole:
			at = _h(Vector3(-3.7 - 0.7 * k, 0, 2.6 + 0.5 * k))
		if _hop(s, at, clampf(_flat(s.at, at) * 2.0, 1.5, 5.0), delta) and _lead_s >= whole:
			_turn(s.node, house_at(), delta)
		k += 1
	if angel != null:
		if _angel_s == null:
			_angel_s = Stray.new()
			_angel_s.node = angel
			_angel_s.size = 1.7
			_angel_s.at = angel.global_position
		var s := _angel_s
		var at := _path(_lead_s - 1.6) - side * 1.5 if _lead_s < whole else _h(Vector3(-4.0, 0, 4.7))
		if _hop(s, at, clampf(_flat(s.at, at) * 2.0, 1.5, 5.0), delta):
			_turn(angel, house_at(), delta)
	var walked := true
	if her != null:
		var to := _path(_lead_s - 2.0) + side * 1.1
		if _lead_s >= whole:
			to = _h(Vector3(-1.75, 0, 2.5))
		walked = _walk(her, to, delta)
	if _lead_s >= whole and there and walked:
		_arrive()


## Off they go: to the clover, or wherever the wind takes them, or just off.
func _stray_off(way: Vector3, side: Vector3) -> void:
	var to: Array = STOPS[_stop][1]
	_stop += 1
	_tried = 0.0
	var who: Array[Stray] = []
	if _stop == STOPS.size():
		who = [_lead]
	else:
		var rest := strays.values()
		for k in to.size():
			who.append(rest[(_stop - 1 + k) % rest.size()])
	for k in who.size():
		var s := who[k]
		var off: Vector2 = to[k]
		var at := _path(_lead_s) + way * off.x + side * off.y
		s.home = _g(at.x, at.z)
		s.goal = s.home
		s.mode = AWAY
		s.calm = 0.0
		s.bolts = 0
		_astray.append(s)
		_ears(s.node, 60.0, 0.12)
		_bell(s, 0.0)
		_star(s.node.global_position + Vector3(0, 1.3, 0), 0.5, Color(1.0, 0.95, 0.7))
		_clover.append(_put(_camp, &"clover_patch", s.home, 1.0, k * 1.3 + _stop))
	if _stop == 2:
		_gust(way, side)
	if her != null:
		her.express(&"gasp", 0.1)
		_after(1.6, func() -> void:
			if her != null:
				her.express(&"worried", 0.3))
		BarkScript.pop(her, ["Oh! Get behind it. Softly!", "Oh my, that wind! Both of them!", "Little one! Not that way!"][_stop - 1])
	if _ring == null:
		_ring = GroundCue.make(Color(1.0, 0.8, 0.35), BACK, 0.8)
		_camp.add_child(_ring)
	_ring.global_position = _fold()


## A gust across the lawn, white and quick.
func _gust(way: Vector3, side: Vector3) -> void:
	_breeze()
	for k in 14:
		var from := _path(_lead_s - 5.0 + 0.9 * k) - side * (5.0 + (k % 4)) + Vector3(0, 0.4 + 0.35 * (k % 5), 0)
		_after(0.05 * k, func() -> void: _dust(from, side * 8.0 + way * 1.5, k))


## Where they are to come back to: her, or where she would be.
func _fold() -> Vector3:
	if her != null:
		return her.global_position
	var p := _path(_lead_s - 1.0)
	return _g(p.x, p.z)


## A bunny goes away from you. So get behind it, and walk it home; run at it and it darts.
func _herding(delta: float) -> void:
	var fold := _fold()
	var you := player.global_position
	var fast := _speed()
	if _ring != null:
		_ring.global_position = fold
	# Trying counts: the longer you have been at it, the nearer is near enough. Standing does not.
	if fast > 0.5 and _astray.any(func(s: Stray) -> bool: return _flat(s.at, you) < 7.0):
		_tried += delta
	var near := BACK + clampf((_tried - 25.0) * 0.12, 0.0, 3.2)
	for s: Stray in _astray.duplicate():
		s.calm -= delta
		s.bell -= delta
		if s.bell <= 0.0:
			s.bell = randf_range(3.0, 5.0)
			_bell(s, -5.0)
		if s.goal != Vector3.INF:
			if _hop(s, s.goal, 6.0, delta, 0.32):
				s.goal = Vector3.INF
				_ears(s.node, 0.0)
			continue
		if _flat(s.at, fold) < near:
			_came_back(s)
			continue
		var from := (s.at - you) * Vector3(1, 0, 1)
		var far := from.length()
		if far > MINDS:
			# Nobody is minding it: back to the clover, and its head down in it.
			if far > MINDS + 1.0 and s.calm < -1.5:
				_hop(s, s.home, 1.4, delta, 0.14)
			else:
				_hop(s, s.at, 1.4, delta)
			continue
		s.calm = maxf(s.calm, 0.0)
		var away := from.normalized() if far > 0.05 else Vector3.RIGHT
		var quick := 1.25 if s == _lead else 1.0
		if far < DARTS and fast > RUNS and s.bolts < 6 and s.near <= 0.0:
			# Off to whichever side is further from home.
			s.bolts += 1
			s.near = 1.6
			var a := away.rotated(Vector3.UP, 1.2)
			var b := away.rotated(Vector3.UP, -1.2)
			var go := a if _flat(s.at + a, fold) > _flat(s.at + b, fold) else b
			s.goal = _keep(s.at + go * 3.4 * quick, fold)
			_ears(s.node, 75.0, 0.12)
			_bell(s, 0.0)
			continue
		s.near -= delta
		# It does not go quite straight, and the little one less than the others.
		away = away.rotated(Vector3.UP, sin(s.beat * 0.9 + s.size * 9.0) * (0.55 if s == _lead else 0.3))
		_hop(s, _keep(s.at + away * 1.4, fold), lerpf(3.7, 1.3, far / MINDS) * quick, delta, 0.2)


## Never further than this: along the edge of it, then.
func _keep(p: Vector3, fold: Vector3) -> Vector3:
	var d := (p - fold) * Vector3(1, 0, 1)
	if d.length() > ASTRAY:
		p = fold + d.normalized() * ASTRAY
	return _g(p.x, p.z)


func _came_back(s: Stray) -> void:
	_astray.erase(s)
	s.mode = IN
	s.goal = Vector3.INF
	_ears(s.node, 0.0)
	_bell(s, 0.0)
	var h := _star(s.node.global_position + Vector3(0, 1.3, 0), 0.5, Color(1.0, 0.45, 0.6), &"heart", 1.3)
	h.create_tween().tween_property(h, "global_position:y", h.global_position.y + 0.7, 1.2)
	if _astray.is_empty() and _ring != null:
		_ring.queue_free()
		_ring = null
	if her != null:
		her.express(&"happy", 0.2)
		BarkScript.pop(her, "That's it. Good bunny." if not _astray.is_empty() or _stop < 2 else "All here. On we go.")


## Her own legs. True once she is there.
func _walk(a: StageActor, to: Vector3, delta: float) -> bool:
	var d := to - a.global_position
	d.y = 0.0
	if d.length() < 0.2:
		if a.anim != null and a.anim.current_animation != &"idle":
			a.clip(&"idle", 0.25)
		_turn(a, house_at() if _lead_s > 12.0 else player.global_position, delta, 5.0)
		return true
	var v := clampf(d.length() * 1.6, 0.9, 3.9)
	var p := a.global_position + d.normalized() * minf(v * delta, d.length())
	a.global_position = Vector3(p.x, float(ground_fn.call(p.x, p.z)), p.z)
	a.rotation.y = lerp_angle(a.rotation.y, atan2(-d.x, -d.z), clampf(delta * 7.0, 0.0, 1.0))
	var c: StringName = Steps.of(a).pick(v, delta, [[0.3, &"walk"], [2.0, &"trot"]])
	if a.anim != null and a.anim.current_animation != c:
		a.clip(c, 0.2)
	return false


func _arrive() -> void:
	state = DOOR
	_ears(_lead.node, 70.0, 0.3)
	if her != null:
		her.express(&"happy")
		BarkScript.pop(her, "Oh, what a lovely home!")
	_ring = GroundCue.make(Color(1.0, 0.8, 0.35), 0.9, 1.1)
	_root.add_child(_ring)
	_ring.global_position = door_mark()


## What E does here: "knock", or "".
func offer(from: Vector3) -> String:
	if state != DOOR or Cinematic.is_playing():
		return ""
	return "knock" if _flat(from, _h(Vector3(0, 0, 1.3))) < 2.7 else ""


func use() -> bool:
	if offer(player.global_position) == "":
		return false
	_knock()
	return true


# --- nopony's home --------------------------------------------------------------------------

func _knock() -> void:
	state = BUSY
	_set_flag("stray_down")
	_story().call("owe", "strays", PAY)
	_story().call("set_var", "stray_day", _day)
	_new_cues()
	if _ring != null:
		_ring.queue_free()
		_ring = null
	var solid := _root.get_node_or_null(^"FrontSolid")
	if solid != null:
		solid.queue_free()
	_stand_player(door_mark(), _h(Vector3(0.5, 0, 0)))
	if her != null:
		her.stop()
		her.global_position = _her_mark()
		her.face(_h(Vector3(-0.5, 0, 0)))
		her.clip(&"idle")
		her.express(&"happy", 0.0)
	var door := _front.get_node(^"Door") as Node3D
	var up := Vector3.UP
	var small := _lead.node
	small.global_position = _h(Vector3(-4.2, 0, 1.4))
	small.rotation.y = _yaw_to(small.global_position, house_at())
	var tubs: Array[Node] = [_root.get_node_or_null(^"Tub-1"), _root.get_node_or_null(^"Tub1")]
	var shots: Array = [
		# The two of you on the step.
		{"from": _h(Vector3(2.6, 1.7, 7.2)), "to": _h(Vector3(2.2, 1.6, 6.2)), "look": _h(Vector3(0, 1.75, 0)), "time": 4.4, "fov": 46.0,
			"call": func() -> void:
				_after(0.5, func() -> void:
					_snd(&"knock", door_mark() + up, 3.0, 9.0)
					_tremble(1.0, 0.004))
				_after(1.9, func() -> void: _line("hello", "Um... hello? We found your bunnies."))},
		# It opens. There is no room behind it: there is the lawn.
		{"from": _h(Vector3(0.35, 2.35, 4.4)), "to": _h(Vector3(0.2, 2.15, 3.5)), "look": _h(Vector3(0.05, 1.6, -1.0)), "time": 4.4, "fov": 44.0,
			"call": func() -> void:
				_snd(&"creak", house_at() + up, 0.0, 9.0)
				door.create_tween().tween_property(door, "rotation:y", 1.75, 1.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				_after(2.7, func() -> void: _snd(&"groan", house_at() + up * 3.0, 0.0, 12.0))
				_after(2.9, func() -> void: _tremble(1.3, 0.012))},
		# From the side, where it is one board thick.
		{"from": _h(Vector3(10.6, 2.0, 3.4)), "to": _h(Vector3(10.0, 1.9, 3.2)), "look": _h(Vector3(0, 2.5, 1.3)), "look_to": _h(Vector3(0, 1.3, 1.6)), "time": 5.0, "fov": 44.0,
			"call": func() -> void:
				if her != null:
					her.express(&"oh", 0.2)
				_after(0.7, func() -> void: _come_down(tubs))},
	]
	if her != null:
		shots.append({"time": 3.0, "fov": 36.0, "dof": "look", "ease": "hold",
			"setup": func() -> Dictionary:
				var face := her.face_point()
				return {"from": face + Basis(Vector3.UP, HOUSE_YAW) * Vector3(-1.5, 0.15, -2.5), "look": face + Basis(Vector3.UP, HOUSE_YAW) * Vector3(0.35, 0.1, 0)},
			"call": func() -> void:
				her.clip(&"idle")
				her.express(&"oh", 0.0)
				her.acting.blinks = false
				_after(1.5, func() -> void: her.acting.blink())
				_after(2.0, func() -> void: her.express(&"worried", 0.4))})
	# What was behind it. All of them stand on the back of it and look at where the rest should be.
	shots.append({"from": _h(Vector3(0.0, 4.9, 11.0)), "to": _h(Vector3(0.0, 4.6, 10.2)), "look": _h(Vector3(0, 0.5, -0.6)), "time": 4.0, "fov": 48.0, "ease": "linear", "dof_amount": 0.0,
		"call": func() -> void:
			_look_at_it()
			_breeze()
			_after(2.2, func() -> void:
				for b in homed:
					_ears(b, 80.0, 0.5))})
	# And from where the rest of it should be: two planks, bare grass, and all of them looking at it.
	shots.append({"from": _h(Vector3(0.0, 2.0, -8.6)), "to": _h(Vector3(0.0, 1.9, -7.4)), "look": _h(Vector3(0, 1.0, 0.5)), "time": 5.4, "fov": 48.0, "ease": "linear", "dof_amount": 0.0,
		"call": func() -> void:
			if her != null:
				her.express(&"worried", 0.0)
				_after(1.8, func() -> void: _line("nopony", "...Nopony's home."))})
	# Who made it: their sun on the back, their five notes, and the smallest beside it.
	shots.append({"from": _h(Vector3(0.25, 4.3, 2.2)), "to": _h(Vector3(0.2, 4.0, 2.35)), "look": _h(Vector3(0.0, 0.1, 4.4)), "time": 3.8, "fov": 42.0, "ease": "linear", "dof_amount": 0.0,
		"call": func() -> void:
			_after(0.3, func() -> void: SceneSound.play(ranch, &"acres_tune", -9.0, 0.8))
			_after(0.5, func() -> void:
				if is_instance_valid(small):
					small.rotation.y = _yaw_to(small.global_position, _h(Vector3(0, 0, 4.3)))
					_snd(&"jingle", small.global_position, -6.0, 9.0))})
	# And one of them moves in.
	var hole := _h(HOLES[0])
	shots.append({"from": hole + Basis(Vector3.UP, HOUSE_YAW) * Vector3(-1.2, 0.75, 2.9), "to": hole + Basis(Vector3.UP, HOUSE_YAW) * Vector3(-1.0, 0.7, 2.5), "look": hole + Vector3(0, 0.35, 0), "time": 2.8, "fov": 38.0, "dof": "look",
		"call": func() -> void:
			small.rotation.y = HOUSE_YAW + PI + 0.4
			small.global_position = hole - up * 1.0
			_ears(small, 80.0, 0.0)
			var tw := small.create_tween()
			tw.tween_interval(0.7)
			tw.tween_callback(func() -> void: _snd(&"pop", hole, 0.0, 9.0))
			tw.tween_property(small, "global_position", hole, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_interval(0.35)
			tw.tween_callback(func() -> void:
				_ears(small, 0.0, 0.2)
				_snd(&"jingle", hole, -2.0, 9.0))})
	if her != null:
		shots.append({"time": 4.2, "fov": 36.0, "dof": "look", "ease": "hold",
			"setup": func() -> Dictionary:
				her.face(_h(Vector3(-3.0, 0, 3.2)))
				var face := her.face_point()
				var f := -her.global_basis.z
				return {"from": face + f * 2.6 + f.cross(up) * -0.7 + up * 0.1, "look": face + up * 0.08},
			"call": func() -> void:
				her.acting.blinks = true
				her.express(&"shy", 0.1)
				_after(0.5, func() -> void: _line("somebunny", "Well... somebunny is, now."))
				_after(1.6, func() -> void: her.express(&"happy", 0.5))})
	else:
		# He looks behind it.
		shots.append({"from": _h(Vector3(-2.2, 0.9, 3.6)), "to": _h(Vector3(-1.9, 0.85, 3.0)), "look": _h(Vector3(-0.5, 0.75, 0.2)), "time": 5.0, "fov": 40.0, "dof": "look",
			"call": func() -> void:
				player.visible = false
				if angel == null:
					return
				angel.global_position = _h(Vector3(-1.4, 0.12, 0.9))
				var tw := angel.create_tween()
				_hop_to(tw, angel, [_h(Vector3(-0.4, 0, -0.9))], 0.7, 0.24, 0.25)
				tw.tween_interval(0.7)
				tw.tween_callback(func() -> void:
					_ears(angel, 80.0, 0.5)
					_angel_to(_h(Vector3(-1.9, 0, 3.0))))})
	await _film(shots, _h(Vector3(0, 0, 1.0)), true)
	_settle()


## The four of them on the bare boards, two each side of the mark, their backs to you.
func _look_at_it() -> void:
	var k := 0
	for b in homed:
		if is_instance_valid(b):
			b.global_position = _h(Vector3([-1.3, 1.35, -2.0, 2.0][k % 4], 0.14, [4.55, 4.4, 4.2, 4.5][k % 4]))
			b.rotation.y = _yaw_to(b.global_position, _h(Vector3(0, 0, -6.0)))
			k += 1


## The front lets go, slowly and then all at once.
func _come_down(tubs: Array[Node]) -> void:
	# In step with the fall: it cracks, comes down in FALL seconds and hits (tools/synth/house_fall.py). Its pitch
	# is left alone, or it would miss.
	_snd(&"house_fall", _h(Vector3(0, 0.5, 3.0)), 3.0, 20.0, false)
	var tw := _front.create_tween()
	tw.tween_property(_front, "rotation:x", PI * 0.5, FALL).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN)
	for n: String in ["StrutL", "StrutR"]:
		var s := _house.get_node(n) as Node3D
		var st := s.create_tween()
		# They rock, and stand there holding nothing.
		st.tween_interval(0.35)
		st.tween_property(s, "rotation:x", deg_to_rad(-7.0), 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		st.tween_property(s, "rotation:x", 0.0, 0.7).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		var cin := Cinematic.shared(get_tree())
		if cin.has_method("kick"):
			cin.call("kick", 0.22)
		_front.position.y = 0.02
		for t: Node in tubs:
			if t != null and is_instance_valid(t):
				t.queue_free()
		var b := Basis(Vector3.UP, HOUSE_YAW)
		for k in 14:
			var a := (k - 6.5) * 0.6
			_dust(_h(Vector3(a, 0.3, 5.6 - absf(a) * 0.35)), b * Vector3(a * 0.25, 0.25, 1.6), k)
		for s: float in [-1.0, 1.0]:
			for k in 8:
				_dust(_h(Vector3(3.5 * s, 0.3, 0.4 + 0.55 * k)), b * Vector3(1.7 * s, 0.25, 0.1), k + 3)
		# The painted windows jump out of their holes, the door off its hinges.
		for e: Array in LANDS:
			var w := _front.get_node(e[0] as String) as Node3D
			var a := w.global_transform
			var to := Transform3D(Basis(Vector3.UP, HOUSE_YAW + float(e[2])) * Basis(Vector3.RIGHT, -PI * 0.5), _h(e[1]))
			var wt := w.create_tween()
			wt.tween_method(func(k: float) -> void:
				var x := a.interpolate_with(to, k)
				x.origin.y += sin(PI * k) * 1.5
				w.global_transform = x, 0.0, 1.0, 0.7)
			wt.tween_callback(func() -> void: _sound(&"hoof_wood", to.origin))
		if her != null:
			her.express(&"wince", 0.05)
			_after(0.8, func() -> void: her.express(&"oh", 0.2)))


## Dust, out from under it: soft lumps that swell as they go, and thin.
func _dust(at: Vector3, way: Vector3, k: int) -> void:
	var secs := 0.9 + 0.25 * absf(sin(k * 1.9))
	var c := Color(0.93, 0.89, 0.76, 0.85) if k % 2 else Color(0.84, 0.8, 0.66, 0.85)
	var s := _star(at, 1.1 + 0.5 * absf(sin(k * 2.7)), c, &"puff", 9.0)
	s.scale = Vector3.ONE * 0.35
	var tw := s.create_tween().set_parallel()
	tw.tween_property(s, "global_position", at + way, secs).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.tween_property(s, "scale", Vector3.ONE * 1.25, secs).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.tween_property(s, "modulate:a", 0.0, secs * 0.6).set_delay(secs * 0.4)
	tw.chain().tween_callback(s.queue_free)


func _tremble(secs: float, much: float) -> void:
	var tw := _front.create_tween()
	tw.tween_method(func(k: float) -> void:
		_front.rotation.x = much * sin(k * secs * 34.0) * sin(PI * k), 0.0, 1.0, secs)


func _breeze() -> void:
	var b := SceneSound.bed(self, &"breeze", 2.0, 0.6)
	if b != null:
		_after(4.6, func() -> void:
			if is_instance_valid(b):
				SceneSound.stop(b, 1.2))
		var w: WeakRef = weakref(b)
		get_tree().create_timer(9.0, false).timeout.connect(func() -> void:
			var still: Node = w.get_ref()
			if still != null:
				SceneSound.stop(still, 0.2))


## However it ended: laid out as it will be from now on, and you are clear of it.
func _settle() -> void:
	_send_home()
	_lay()
	_laid = "%s %s %d" % [down(), _alone, residents()]
	_stand_player(_h(Vector3(0.6, 0, 8.4)), house_at())
	if pay.is_valid():
		pay.call(PAY)
	_story().call("owe", "strays", 0)
	if not _alone:
		_build_her_after()
		state = HOME


func _build_her_after() -> void:
	_queue = [HER]


# --- every day after ------------------------------------------------------------------------

## They live here: heads up and down in the windows.
func _pottering(delta: float) -> void:
	_pop_t -= delta
	if _pop_t > 0.0 or homed.is_empty() or _flat(player.global_position, house_at()) > 30.0:
		return
	_pop_t = randf_range(2.2, 4.5)
	var i := randi() % homed.size()
	var b := homed[i]
	if not is_instance_valid(b) or b.has_meta(&"busy"):
		return
	b.set_meta(&"busy", true)
	var y := b.global_position.y
	var tw := b.create_tween()
	if i < 4:
		tw.tween_property(b, "global_position:y", y - 0.95, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_interval(randf_range(0.5, 1.6))
		tw.tween_callback(func() -> void:
			b.rotation.y += randf_range(-0.8, 0.8)
			_snd(&"pop", b.global_position, -12.0, 5.0))
		tw.tween_property(b, "global_position:y", y, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		tw.tween_property(b, "global_position:y", y + 0.4, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(b, "global_position:y", y, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		if b.has_node(^"Tag"):
			_snd(&"jingle", b.global_position, -8.0, 6.0)
	tw.tween_callback(func() -> void: b.remove_meta(&"busy"))


# --- sounds, sparkle ------------------------------------------------------------------------

func _snd(id: StringName, at: Vector3, db := 0.0, reach := 8.0, vary := true) -> void:
	var path := "res://assets/audio/scenes/strays/%s.wav" % id
	var s := load(path) as AudioStream if ResourceLoader.exists(path) else null
	if s == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.volume_db = db
	p.unit_size = reach
	p.max_distance = 90.0
	p.pitch_scale = randf_range(0.95, 1.06) if vary else 1.0
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)
	p.play()


func _sound(id: StringName, at: Vector3) -> void:
	var s := get_node_or_null(^"/root/Sound")
	if s != null and s.has_method("play_at"):
		s.call("play_at", id, at)


func _star(at: Vector3, size: float, c: Color, kind := &"star", secs := 0.6) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = GroundCue.picture(kind)
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	s.transparent = true
	s.modulate = c
	s.pixel_size = size / float(GroundCue.SIZE)
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(s)
	s.global_position = at
	var tw := s.create_tween()
	tw.tween_interval(secs * 0.6)
	tw.tween_property(s, "scale", Vector3.ONE * 0.05, secs * 0.4)
	tw.tween_callback(s.queue_free)
	return s


func _twinkle(at: Vector3, n: int, reach: float, c: Color) -> void:
	for i in n:
		var a := TAU * i / n
		var s := _star(at, 0.32, c.lightened(0.35 if i % 2 else 0.0))
		s.create_tween().tween_property(s, "global_position", at + Vector3(cos(a), sin(a) * 0.8 + 0.25, sin(a * 2.0) * 0.4) * reach, 0.5) \
			.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
