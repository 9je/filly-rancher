extends Node3D
## WHO IS IN GHASTLY GORGE, AND WHEN (docs/AREA_GORGE.md; "May the Best Pet Win!", S2E7). Rainbow Dash runs her race again and she
## is one short; you have legs. The gorge does the rest (world/gorge_race.gd). On the slide her wing goes under a rock, the way it did,
## and Tank gets there, the way he does.
##
## Sunny Acres is so kind as to give every runner-up a home. Nopony remarks on it, or on the empty perch the next day.
##
## State is in the story: flags gorge_seen, gorge_met, gorge_done, gorge_nest, gorge_hatched; vars gorge_best (tenths of a second),
## gorge_paid_day, gorge_done_day, gorge_nest_day, gorge_gem_day.

const GameProps := preload("res://world/game_props.gd")
const Pose := preload("res://encounters/smash_pose.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const Bark := preload("res://ui/bark.gd")
const WingScript := preload("res://encounters/wing_open.gd")
const FlyPoseScript := preload("res://encounters/fly_pose.gd")
const CrittersScript := preload("res://encounters/critters.gd")
const EelScript := preload("res://world/gorge_eel.gd")
const MenuStyle := preload("res://ui/menu_style.gd")
const MaudScript := preload("res://world/gorge_maud.gd")

const DASH := &"rainbowdash"
const MAUD := &"maudpie"
const PAY := 150
## (The first day of them all is 0.) The gorge itself is open always; the race is from Day 3.
const FROM_DAY := 2
## Once a day, by medal: gold, silver, bronze, and for having got there.
const PAID: Array[int] = [90, 60, 40, 20]
const GEM := 25
const HATCH_DAYS := 3
## Where each stands on the line, all with a number but the last.
const ROW_Z := 57.2
const ROW: Array[float] = [-7.0, -5.6, -0.9, 0.7, 2.3, 4.6]
const HER_AT := Vector2(1.8, 52.6)
## Where she comes down, and the rock on her wing.
const PINNED := Vector2(-9.4, 254.5)
const ROCK := Vector2(-8.1, 254.9)
const ROCK_YAW := 1.01
const PUSHES := 3
const PODIUM := Vector2(-4.0, 306.0)
const CARRIERS := Vector2(4.6, 309.5)
const BOARD := Vector2(6.2, 52.0)
## The slope that comes down behind you: how fast.
const SLIDE_PACE := 5.9
const GAP := Vector2(262.4, 273.0)
const TANK_TIME := "4:12:06.0"
## Who comes by of her own accord, one a day.
const VISITORS: Array[StringName] = [&"limestonepie", &"lightningdust", &"spitfire", &"soarin", &"marblepie", &"flitter", &"cloudchaser"]

enum { IDLE, RUN, PIN, FLEE, END, DIG }

var gorge: Node3D
var ranch: Node3D
var player: CharacterBody3D
var race: Node3D
var state := IDLE
var her: StageActor
var maud: StageActor
## Her day among the eels (world/gorge_maud.gd).
var dig: Node3D
var _wings: SkeletonModifier3D
var _pose: SkeletonModifier3D
var _busy := false
var _laid := false
var _cues: Node
var _day := -1
var _t := 0.0
var _set: Node3D
## The ponies: their turning is said in the world's own measure, so what they stand under is not turned.
var _ponies: Node3D
var _pets := {}
var _tank: Node3D
var _rock: Node3D
var _pushed := 0
var _tank_m := 0.0
var _said := {}
var _board: Label3D
var _mother: Node3D
var _back_body: StaticBody3D
var _slide: Array[Dictionary] = []
var _slide_m := 0.0
var _slide_hum: AudioStreamPlayer3D
var _tank_on := false
var _dash_m := 0.0
var _gem: Node3D
var _eelet: Node3D
var _visitor: Node3D


func setup(gorge_: Node3D, ranch_: Node3D, player_: CharacterBody3D) -> void:
	name = "GorgeStory"
	gorge = gorge_
	ranch = ranch_
	player = player_
	race = gorge.get("race")
	race.connect("over", _over)
	race.connect("caught", _caught)
	dig = MaudScript.new()
	add_child(dig)
	dig.call("setup", self)


# --- the book -------------------------------------------------------------------------------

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


func sent(id: StringName) -> bool:
	if not ranch.has_method("_delivered_named_ids"):
		return false
	return (ranch.call("_delivered_named_ids") as Array).any(func(i: Variant) -> bool: return StringName(String(i)) == id)


func day() -> int:
	var w: Object = ranch.get("_world")
	return int(w.call("cycle_index")) if w != null else 0


func night() -> bool:
	var w: Object = ranch.get("_world")
	return w != null and int(w.call("phase")) == 3


## Is she to be found on the line? By day, and if nothing else has her.
func she_is_here() -> bool:
	return day() >= FROM_DAY and not sent(DASH) and not night() and (her != null or not StageActor.out_there(get_tree(), DASH))


func tune() -> StringName:
	return &"hush"


## The ranch's round of the stories: nothing here needs it, all of it is done while you are in there (_process).
func tick(_phase: int, _today: int) -> void:
	pass


func lead() -> Node3D:
	return null


# --- laying it out ------------------------------------------------------------------------------

func pieces() -> Array[Callable]:
	return [func() -> void:
		PonyVisuals.order(load("res://data/ponies/%s.tres" % DASH) as PonyData),
		_lay_line, _lay_podium, _lay_carriers, _lay_suns, _lay_nest, _lay_mother, (dig.call("pieces") as Array)[0], func() -> void:
			_laid = true
			if bool(gorge.get("inside")):
				lay()]


func g(x: float, z: float, up := 0.0) -> Vector3:
	return gorge.call("at", x, z, up)


func _root() -> Node3D:
	return gorge.get("root")


func _put(id: StringName, x: float, z: float, yaw := 0.0, s := 1.0, solid := false, up := 0.0) -> Node3D:
	return gorge.call("put", id, x, z, yaw, s, solid, up)


func _write(on: Node3D, text: String, at: Vector3, px: float, yaw := PI, c := Color(0.16, 0.14, 0.22)) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = MenuStyle.title_font()
	l.font_size = 96
	l.pixel_size = px
	l.modulate = c
	l.outline_size = 0
	l.shaded = true
	l.double_sided = false
	on.add_child(l)
	l.position = at
	l.rotation.y = yaw
	return l


func _lay_line() -> void:
	for i in ROW.size():
		var s := _put(&"gg_stake", ROW[i] + 0.62, ROW_Z + 0.5, 0.0)
		if i < 5:
			_write(s, str(i + 1), Vector3(0, 0.825, -0.055), 0.0032)
	_put(&"gg_perch", ROW[0], ROW_Z - 0.4, 0.4, 0.62)
	_put(&"gg_perch", ROW[2], ROW_Z - 0.4, 2.6, 0.55)
	var b := _put(&"chalkboard", BOARD.x, BOARD.y, 0.0, 1.0, true)
	b.rotation.y = -0.5
	_board = Label3D.new()
	_board.font = MenuStyle.title_font()
	_board.font_size = 96
	_board.pixel_size = 0.0026
	_board.outline_size = 0
	_board.shaded = false
	_board.modulate = Color(0.95, 0.96, 0.92)
	_board.position = Vector3(0, 1.95, 0.055)
	b.add_child(_board)
	_board_text()


func _board_text() -> void:
	if _board == null:
		return
	var best := int(get_v("gorge_best", 0))
	_board.text = "Tank  %s\nYou  %s" % [TANK_TIME, race.call("clock_text", best / 10.0) if best > 0 else "--"]


func _lay_podium() -> void:
	_put(&"gg_podium", PODIUM.x, PODIUM.y, 0.0, 1.0, true)


var _carriers: Node3D
func _lay_carriers() -> void:
	_carriers = _put(&"gg_carriers", CARRIERS.x, CARRIERS.y, -0.32, 1.0, true)


func _lay_suns() -> void:
	var c := _carriers
	for i in 5:
		var sun := GameProps.make(&"sun_badge")
		c.add_child(sun)
		sun.position = [Vector3(-2.82, 0.055, -0.51), Vector3(-2.24, 0.08, -0.40), Vector3(-1.52, 0.10, -0.52), Vector3(-0.68, 0.13, -0.41), Vector3(0.42, 0.13, -0.52)][i]
		sun.rotation.y = PI
		sun.scale = Vector3.ONE * [0.04, 0.05, 0.07, 0.09, 0.11][i]
		GameProps.theirs(sun, "gorge")


func _lay_nest() -> void:
	var n: Vector2 = gorge.get("NEST")
	var nest := _put(&"gg_nest", n.x, n.y, 0.0, 1.0, false, 0.02)
	_solid_ring(nest)
	for i in 3:
		var e := GameProps.make(&"gg_egg")
		nest.add_child(e)
		e.name = "Egg%d" % i
		e.position = [Vector3(-0.35, 0.14, 0.15), Vector3(0.36, 0.14, 0.05), Vector3(0.0, 0.14, -0.42)][i]
		e.rotation = Vector3(0.14, i * 2.0, 0.1)
	var sh := GameProps.make(&"gg_shells")
	nest.add_child(sh)
	sh.name = "Shells"
	sh.position = Vector3(0.0, 0.14, -0.42)
	_eelet = GameProps.make(&"gg_eelet")
	nest.add_child(_eelet)
	_eelet.position = Vector3(0.0, 0.2, -0.42)
	_eelet.scale = Vector3.ONE * 0.85
	_gem = GameProps.make(&"gem_round")
	nest.add_child(_gem)
	_gem.position = Vector3(1.75, 0.78, 0.6)


func _solid_ring(nest: Node3D) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = LayersScript.PROPS
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var c := CylinderShape3D.new()
	c.radius = 1.75
	c.height = 0.9
	cs.shape = c
	cs.position.y = 0.3
	body.add_child(cs)
	nest.add_child(body)


## The mother of them, in the gap: nowhere to be seen till it is her turn.
func _lay_mother() -> void:
	_mother = EelScript.new()
	_mother.size = 1.72
	_mother.round_s = 1e6
	_mother.snd = Callable(race, "snd")
	_root().add_child(_mother)
	var s: Vector2 = gorge.get("SPAN")
	var floor_y: float = gorge.call("way_at", s.x, 260.0).z
	_mother.position = Vector3(s.x + 10.2, floor_y - 1.72 * 1.02 + 0.1, s.y)
	_mother.rotation.y = -PI * 0.5
	_mother.asleep = true
	_back_body = StaticBody3D.new()
	_back_body.collision_layer = LayersScript.PROPS
	_back_body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(17.0, 1.2, 4.9)
	cs.shape = b
	_back_body.add_child(cs)
	_root().add_child(_back_body)
	_back_body.position = Vector3(s.x + 1.0, floor_y - 0.56, s.y)
	race.set("mother", _mother)
	_bridge_is(false)


## The bridge as it was, or without its middle and with her in it.
func _bridge_is(broken: bool) -> void:
	var span: Node3D = gorge.get("span")
	if span != null:
		var mid := span.find_child("Span1", true, false) as Node3D
		mid.visible = not broken
		for b: CollisionObject3D in mid.find_children("*", "CollisionObject3D", true, false):
			b.collision_layer = 0 if broken else LayersScript.PROPS
	_back_body.collision_layer = LayersScript.PROPS if broken else 0
	_mother.out = 10.6 if broken else EelScript.GONE
	_mother.jaw = 0.12
	if broken and flag("gorge_done"):
		_mother.call("fold")
	_mother.pose()


## All as the day and the story have it.
func lay() -> void:
	if not _laid:
		return
	_clear()
	_day = day()
	state = IDLE
	race.call("set_day", _day)
	_set = Node3D.new()
	_set.name = "Cast"
	_root().add_child(_set)
	_ponies = Node3D.new()
	_set.add_child(_ponies)
	_ponies.global_transform = Transform3D(Basis.IDENTITY, gorge.get("o"))
	var done := flag("gorge_done")
	_bridge_is(done)
	_board_text()
	_nest_as_it_is()
	# One of them a frame: all at once they were a stop in the middle of the tunnel, and the line is 50 m on from there.
	# The four of them are on the line till it is run. After that there are the perches.
	if not sent(DASH):
		if not done and _day >= FROM_DAY:
			for k: String in ["falcon", "bat", "owl", "butterfly"]:
				_todo.append(_pet.bind(k))
		_todo.append(_stand_tank)
	else:
		_todo.append(_tank_alone)
	_todo.append(_stand_visitors)


## Who is still to be stood there.
var _todo: Array[Callable] = []


## All of them, now: before a film.
func _stand_all() -> void:
	while not _todo.is_empty():
		(_todo.pop_front() as Callable).call()


func _clear() -> void:
	_todo.clear()
	dig.call("clear")
	if _set != null:
		_set.queue_free()
		_set = null
	_pets.clear()
	_tank = null
	_rock = null
	her = null
	maud = null
	_wings = null
	_pose = null
	_tank_on = false
	for s in _slide:
		if is_instance_valid(s.n):
			(s.n as Node3D).queue_free()
	_slide.clear()
	if _slide_hum != null:
		_slide_hum.queue_free()
		_slide_hum = null


func _pet(k: String) -> Node3D:
	var n: Node3D
	var at := Vector3.ZERO
	match k:
		"falcon":
			n = GameProps.make(&"gg_falcon")
			at = Vector3(ROW[0], 1.36, ROW_Z - 0.4)
		"bat":
			# (He hangs, as he was made; here he is the other way up.)
			n = Node3D.new()
			var bat := GameProps.make(&"find_bat")
			n.add_child(bat)
			bat.rotation.z = PI
			bat.position.y = -0.3
			(bat.find_child("Wrap", true, false) as Node3D).visible = false
			at = Vector3(ROW[1], 1.5, ROW_Z)
		"owl":
			n = GameProps.make(&"imp_owl")
			var from := GameProps.make(&"gg_falcon")
			for k2: String in ["WingL", "WingR"]:
				var w := from.find_child(k2, true, false) as Node3D
				w.owner = null
				w.reparent(n, false)
				w.position = Vector3(signf(w.position.x) * 0.2, 0.40, 0.0)
			from.free()
			at = Vector3(ROW[2], 1.2, ROW_Z - 0.4)
		"butterfly":
			n = CrittersScript.butterfly(Color(0.98, 0.66, 0.24))
			n.scale = Vector3.ONE * 1.8
			at = Vector3(ROW[3], 1.1, ROW_Z)
	_set.add_child(n)
	at.y += float(gorge.call("h", at.x, at.z))
	n.position = at
	_pets[k] = n
	return n


func _stand_tank() -> void:
	_tank = GameProps.make(&"find_tank")
	_set.add_child(_tank)
	for k: String in ["Rig", "Rotor", "Goggles"]:
		var p := _tank.find_child(k, true, false) as Node3D
		if p != null:
			p.visible = false
	if flag("gorge_done"):
		_tank.position = Vector3(PODIUM.x, float(gorge.call("h", PODIUM.x, PODIUM.y)) + 0.5, PODIUM.y)
		_tank.rotation.y = PI
	else:
		_tank.position = Vector3(ROW[4], gorge.call("h", ROW[4], ROW_Z), ROW_Z)


## You sent her. He has found the place, and he is pushing.
func _tank_alone() -> void:
	_stand_tank()
	_rock = _put(&"gg_slabrock", ROCK.x, ROCK.y, ROCK_YAW, 1.0, true, 0.5)
	_rock.reparent(_set)
	_tank.position = Vector3(PINNED.x - 0.3, gorge.call("h", PINNED.x - 0.3, PINNED.y - 0.6), PINNED.y - 0.6)
	_tank.rotation.y = 0.9
	var f := GameProps.make(&"lone_feather")
	_set.add_child(f)
	f.position = Vector3(PINNED.x + 0.5, gorge.call("h", PINNED.x + 0.5, PINNED.y - 1.4) + 0.03, PINNED.y - 1.4)


func arrived(on: bool) -> void:
	_said.clear()
	if on:
		lay()
	else:
		_clear()
		_drop_visitor()
		state = IDLE
		if her != null:
			her = null


# --- her ---------------------------------------------------------------------------------------------

func _call_her() -> void:
	if her != null or _busy or state != IDLE or not she_is_here() or not StageActor.may_stand(DASH) or not PonyVisuals.at_hand(_data(DASH)):
		return
	her = StageActor.spawn(_ponies, DASH, g(HER_AT.x, HER_AT.y))
	her.only_one(false)
	her.acting.coat_override = Color(0.47, 0.76, 0.95)
	her.acting.painted_lid = false
	var sk := her.body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_wings = WingScript.attach(sk)
	_pose = FlyPoseScript.attach(sk)
	her.face(g(-1.0, 40.0))


func _air(trail: float) -> void:
	PonyWings.set_spread(her.body, true)
	_wings.influence = 1.0
	_pose.influence = 0.35 + 0.65 * trail
	if her.anim.current_animation != &"idle":
		her.clip(&"idle", 0.1)


func _land(clip := &"idle") -> void:
	PonyWings.set_spread(her.body, false)
	_wings.influence = 0.0
	_pose.influence = 0.0
	her.rotation = Vector3(0, her.rotation.y, 0)
	her.clip(clip, 0.1)


func _her_at(x: float, z: float, look: Vector3, up := 0.0) -> void:
	her.stop()
	her.global_position = g(x, z, up)
	her.rotation = Vector3.ZERO
	her.face(look)
	if up > 0.4:
		_air(0.1)
	else:
		_land()


func bark(key: String, text: String, over: Node3D = null) -> void:
	if _said.has(key):
		return
	_said[key] = true
	var o: Node3D = over
	if o == null and is_instance_valid(her):
		o = her
	if o != null and is_instance_valid(o) and o.is_inside_tree():
		Bark.pop(o, text, 2.6, DASH if o == her else &"")


# --- films -------------------------------------------------------------------------------------------------

func _scene(shots: Array) -> void:
	_busy = true
	player.velocity = Vector3.ZERO
	var mine := Node.new()
	add_child(mine)
	_cues = mine
	await Cinematic.shared(get_tree()).play(shots, {"freeze": [player], "host": ranch})
	mine.queue_free()
	if _cues == mine:
		_cues = null
		_busy = false


func _after(secs: float, f: Callable) -> void:
	var tw := (_cues if _cues != null else self as Node).create_tween()
	tw.tween_interval(secs)
	tw.tween_callback(f)


func _say(text: String, who: StringName = DASH) -> void:
	Cinematic.shared(get_tree()).line(text, who)


func _face(side: float, off: float, fov: float, secs: float, f := Callable()) -> Dictionary:
	return {"time": secs, "fov": fov, "dof": "look", "ease": "hold", "call": f, "setup": func() -> Dictionary:
		var p: Vector3 = her.face_point()
		var b: Basis = her.global_basis.orthonormalized()
		var way: Vector3 = (b.x * side - b.z * off).normalized()
		return {"from": p + way * Vector2(side, off).length() + Vector3(0, 0.08, 0), "look": p + Vector3(0, 0.02, 0)}}


func _snd(id: String, at: Vector3, db := 0.0) -> void:
	race.call("snd", id, at, db)


## The first time out of the cleft: all of it at once, and what lives in it.
func _first_look() -> void:
	var e: Node3D = (race.get("upper") as Array)[4]
	for u: Node3D in race.get("upper"):
		_eel(u, EelScript.GONE, 0.0)
	var bird := CrittersScript.bird(Color(0.32, 0.36, 0.44))
	_set.add_child(bird)
	bird.scale = Vector3.ONE * 1.6
	var ez := e.position.z
	var ey := e.position.y
	var ex := e.position.x
	bird.position = Vector3(ex - 9.0, ey + 1.0, ez - 9.0)
	bird.rotation.y = 0.2
	var end := e.position + Vector3(-7.0, 0.1, 0)
	var stand := player.global_position
	await _scene([
		{"from": stand + Vector3(-3.6, 2.4, 1.4), "to": stand + Vector3(-5.2, 4.6, 2.2), "look": g(0, 44, 8.0), "look_to": g(2, 62, 5.0), "time": 4.6, "fov": 62.0, "with_you": true, "caption": "Ghastly Gorge",
			"call": func() -> void:
				_snd("howl", g(0, 40, 6.0), 2.0)},
		{"from": gorge.call("place", Vector3(ex - 10.5, ey + 0.9, ez + 6.4)), "to": gorge.call("place", Vector3(ex - 10.0, ey + 0.5, ez + 5.8)), "look": gorge.call("place", Vector3(ex - 3.6, ey + 0.3, ez)), "time": 4.4, "fov": 54.0,
			"call": func() -> void:
				var tw := bird.create_tween()
				CrittersScript.flap(bird, 0.7, 7.0, 1.5)
				tw.tween_property(bird, "position", end + Vector3(0.6, 0.1, 0), 1.05)
				tw.tween_callback(func() -> void: bird.visible = false)
				var ew := _cues.create_tween()
				ew.tween_interval(0.35)
				ew.tween_callback(func() -> void: _snd("rumble", e.global_position, 2.0))
				ew.tween_method(func(v: float) -> void: _eel(e, v, 0.2), EelScript.GONE, -0.3, 0.6)
				ew.tween_interval(0.30)
				ew.tween_callback(func() -> void: _snd("lunge_2", e.global_position, 6.0))
				ew.tween_method(func(v: float) -> void: _eel(e, v, 1.0), -0.3, 7.6, 0.20)
				ew.tween_callback(func() -> void: _snd("gulp", e.global_position, 5.0))
				ew.tween_method(func(v: float) -> void: _eel(e, 7.6, v), 1.0, 0.0, 0.08)
				ew.tween_interval(0.75)
				ew.tween_method(func(v: float) -> void: _eel(e, v, 0.08), 7.6, EelScript.GONE, 1.0)},
	])
	if is_instance_valid(bird):
		bird.queue_free()
	# (Once it has been seen: quit in the middle of it, and it never came again.)
	set_flag("gorge_seen")


func _eel(e: Node3D, out: float, jaw: float) -> void:
	e.out = out
	e.jaw = jaw
	e._t += 0.016
	e.pose()


func _meet() -> void:
	_stand_all()
	var line := ROW_Z
	_her_at(-2.6, line - 3.6, g(4.6, line))
	ranch.call("_place_player", g(ROW[5], line - 0.6, 0.05), -PI * 0.5)
	var row := func(i: int, up: float) -> Vector3: return g(ROW[i], line, up)
	await _scene([
		{"from": g(-6.4, line - 6.6, 2.2), "to": g(-5.4, line - 6.2, 1.9), "look": g(-1.6, line, 0.9), "time": 4.2, "fov": 52.0,
			"call": func() -> void: _after(0.4, func() -> void: _say("Falcon. Bat. Owl. Butterfly."))},
		{"from": g(ROW[4] - 0.7, line + 2.6, 0.55), "to": g(ROW[4] - 0.5, line + 2.1, 0.5), "look": row.call(4, 0.26), "time": 3.4, "fov": 38.0,
			"call": func() -> void: _after(0.3, func() -> void: _say("And Tank. He started yesterday."))},
		_face(0.8, 2.5, 34.0, 3.2, func() -> void:
			her.express(&"determined", 0.2)
			_after(0.2, func() -> void: _say("That's five. A race needs six."))),
		{"from": g(ROW[5] + 1.0, line - 3.6, 1.5), "to": g(ROW[5] + 0.7, line - 3.1, 1.4), "look": g(ROW[5], line + 0.6, 0.9), "time": 3.2, "fov": 42.0, "with_you": true,
			"call": func() -> void:
				her.face(player.global_position)
				_after(0.7, func() -> void: _say("...You've got legs."))},
		_face(-0.8, 2.4, 34.0, 4.6, func() -> void:
			her.express(&"grin", 0.15)
			_say("First one over the line with me wins.")
			_after(2.6, func() -> void: _say("Don't wake the walls."))),
	])
	# (Here and after the others: put out of the gorge in the middle of a film, there is nopony left to go on with.)
	if _set == null:
		return
	set_flag("gorge_met")
	_go(true)


# --- the run ------------------------------------------------------------------------------------------------

func _go(others: bool) -> void:
	_stand_all()
	if state != IDLE:
		return
	state = RUN
	var all: Array = []
	if others:
		all = [[_pets["falcon"], 6.6, 3.2, 2.2, 0.0], [_pets["bat"], 6.0, 2.6, -2.0, 150.0], [_pets["owl"], 5.8, 3.0, 0.6, 104.0], [_pets["butterfly"], 5.9, 3.4, -0.8, 214.0]]
	race.call("line_up", all)
	race.call("start")
	if her != null:
		_dash_m = gorge.call("along", Vector2(0, 66.0))


func _over(secs: float) -> void:
	if state == RUN and not bool(race.get("with_others")):
		state = IDLE
		_paid(secs)
		if her != null:
			# Down beside you, and on her hooves.
			var down := g(-6.6, 300.0)
			var tw := her.create_tween()
			tw.tween_property(her, "global_position", down, 0.9).set_trans(Tween.TRANS_SINE)
			tw.tween_callback(func() -> void:
				if state == IDLE:
					_land()
					her.face(player.global_position))


## Against the clock: what it was worth, once a day.
func _paid(secs: float) -> void:
	var medals: Array[float] = race.get("MEDALS")
	var m := 0
	while m < medals.size() and secs > medals[m]:
		m += 1
	var best := int(get_v("gorge_best", 0))
	var now := roundi(secs * 10.0)
	if best == 0 or now < best:
		set_v("gorge_best", now)
	var words := "%s  %s" % [race.call("clock_text", secs), ["Gold!", "Silver!", "Bronze!", ""][m]]
	_snd("cheer", player.global_position, 2.0)
	if int(get_v("gorge_paid_day", -1)) != day():
		set_v("gorge_paid_day", day())
		ranch.get("_economy").call("grant", PAID[m])
		words += "  +%d bits" % PAID[m]
	ranch.call("_toast", words)
	_board_text()


func _caught() -> void:
	if state == RUN and her != null:
		_said.erase("ptoo")
		bark("ptoo", ["You taste slow!", "It gave you back? Rude.", "Shake it off!"][randi() % 3])


## Over your shoulder and a little ahead, all the way, and she can't keep it to herself.
func _fly_with(delta: float) -> void:
	if her == null:
		return
	var q: Vector2 = gorge.call("here")
	var m: float = gorge.call("along", q)
	_dash_m = lerpf(_dash_m, m + 10.0, 1.0 - exp(-2.4 * delta))
	var c: Vector2 = gorge.call("way", _dash_m, 2.4 * sin(_t * 0.7))
	var to: Vector3 = g(c.x, c.y, (3.7 if c.y > 180.0 and c.y < 231.0 else 2.2) + 0.25 * sin(_t * 2.1))
	var d := to - her.global_position
	_air(clampf(d.length() * 0.6, 0.0, 1.0))
	her.global_position = her.global_position.lerp(to, 1.0 - exp(-7.0 * delta))
	var ahead: Vector2 = gorge.call("way", _dash_m + 4.0)
	her.face(g(ahead.x, ahead.y, 3.0) if d.length() > 0.5 or fmod(_t, 5.0) > 1.6 else player.global_position)
	if q.y > 67.0:
		bark("wind", "Wind! Get behind a rock!")
	if q.y > 130.0:
		bark("thorn", "Mind your tail!")
	if q.y > 176.0:
		bark("eyes", "Eyes in a hole? Wait!")
	if q.y > 232.0:
		bark("near", "Almost there! I'm so good!")


# --- her wing --------------------------------------------------------------------------------------------------

func _fall() -> void:
	_stand_all()
	state = PIN
	race.call("stop")
	race.set("on", 0)
	_pushed = 0
	_rock = GameProps.make(&"gg_slabrock")
	_set.add_child(_rock)
	_rock.visible = false
	_rock.rotation.y = ROCK_YAW
	var rest := Vector3(ROCK.x, gorge.call("h", ROCK.x, ROCK.y) + 0.62, ROCK.y)
	var small: Array[Node3D] = []
	for i in 7:
		var b := GameProps.make(&"gg_boulder")
		_set.add_child(b)
		b.scale = Vector3.ONE * (0.25 + 0.07 * i)
		b.visible = false
		small.append(b)
	var floor_y: float = gorge.call("way_at", -10.0, 260.0).z
	var falcon: Node3D = _pets.get("falcon")
	her.global_position = g(-9.0, 253.0, 4.2)
	her.face(g(-9.0, 240.0, 3.0))
	_air(0.2)
	var c := Vector2(-3.0, 243.0)
	ranch.call("_place_player", g(c.x, c.y, 0.05), gorge.call("yaw_to", c, PINNED))
	var pinned := func() -> void:
		_her_at(PINNED.x, PINNED.y, g(-6.0, 249.0))
		her.clip(&"lie" if her.anim.has_animation(&"lie") else &"sit", 0.0)
		PonyWings.set_spread(her.body, true)
		_wings.set("swing", 0.0)
		_wings.set("lift", -0.25)
		_wings.influence = 1.0
		_rock.visible = true
		_rock.position = rest
		gorge.call("_solid", _rock, LayersScript.PROPS)
	var perch := Vector3(PODIUM.x, float(gorge.call("h", PODIUM.x, PODIUM.y)) + 0.55, PODIUM.y)
	var flew := [false]
	await _scene([
		{"from": g(-3.4, 247.4, 1.4), "to": g(-3.8, 248.0, 1.5), "look": g(-9.0, 253.0, 4.4), "time": 3.0, "fov": 46.0,
			"call": func() -> void:
				her.express(&"smug", 0.1)
				_say("And the winner is always me, so--")
				_after(1.7, func() -> void: _snd("crack_1", g(-14, 256, 10.0), 6.0))},
		# Up the wall, and off it.
		{"from": g(-6.0, 249.0, 1.2), "to": g(-6.4, 249.6, 1.3), "look": gorge.call("place", Vector3(-15.0, -2.0, 258.0)), "look_to": g(-10.0, 254.6, 3.6), "time": 2.6, "fov": 56.0, "shake": 0.10, "cuts": true,
			"call": func() -> void:
				her.express(&"oh", 0.05)
				_snd("crack_2", g(-14, 256, 10.0), 7.0)
				for i in small.size():
					var b := small[i]
					b.visible = true
					b.position = Vector3(-15.0 + i * 0.5, 2.0 + i, 255.0 + (i % 3) * 1.6)
					# (Round her, and none before the lens.)
					var q := [Vector2(-12.6, 257.4), Vector2(-11.6, 256.6), Vector2(-10.6, 257.2), Vector2(-12.8, 253.6), Vector2(-8.0, 258.0), Vector2(-7.0, 257.0), Vector2(-12.0, 255.2)][i] as Vector2
					var to := Vector3(q.x, float(gorge.call("h", q.x, q.y)) + 0.3 * b.scale.x, q.y)
					var tw := b.create_tween()
					tw.tween_interval(0.2 + 0.12 * i)
					tw.tween_property(b, "position", to, 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
					tw.parallel().tween_property(b, "rotation", Vector3(5, i, 3), 0.75)},
		{"from": g(-4.6, 250.6, 1.5), "to": g(-5.2, 251.2, 1.35), "look": g(PINNED.x, PINNED.y, 0.7), "time": 3.4, "fov": 44.0, "shake": 0.22, "cuts": true,
			"call": func() -> void:
				pinned.call()
				her.express(&"wince", 0.05)
				_rock.position = rest + Vector3(0, 5.0, 0)
				var tw := _rock.create_tween()
				tw.tween_property(_rock, "position", rest, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				tw.tween_callback(func() -> void: _snd("crack_1", _rock.global_position, 6.0))
				_after(1.5, func() -> void: _say("I'm fine! Go! I'm FINE!"))},
		{"from": g(-7.4, 257.5, 1.7), "to": g(-7.8, 258.4, 2.2), "look": gorge.call("place", Vector3(-10.0, floor_y + 2.6, 268.0)), "look_to": g(-8.0, 290.0, 3.0), "time": 2.8, "fov": 50.0,
			"call": func() -> void:
				if is_instance_valid(falcon):
					flew[0] = true
					falcon.visible = true
					falcon.position = Vector3(-9.6, float(gorge.call("h", -9.6, 258.0)) + 2.6, 259.0)
					falcon.rotation = Vector3.ZERO
					var tw := falcon.create_tween()
					tw.tween_property(falcon, "position", perch, 3.4)},
		_face(0.6, 2.2, 32.0, 3.0, func() -> void:
			her.express(&"worried", 0.2)
			_after(0.7, func() -> void: _say("...I'm not fine."))),
	])
	if _set == null:
		return
	# (Skipped, what the shots after that would have done was never done: she hung in the air over no rock at all.)
	if not _rock.visible:
		pinned.call()
		her.express(&"worried", 0.0)
	if not flew[0] and is_instance_valid(falcon):
		falcon.visible = true
		falcon.position = perch
		falcon.rotation = Vector3.ZERO
	_tank_m = 0.0
	_tank.position = Vector3(-4.6, gorge.call("h", -4.6, 243.5), 243.5)


func _near_rock() -> bool:
	return state == PIN and (gorge.call("here") as Vector2).distance_to(ROCK) < 3.2


func _push() -> void:
	Pose.kick_at(player, _rock.global_position, 1.55)
	_after(Pose.HIT, func() -> void:
		if is_instance_valid(_rock):
			_snd("push", _rock.global_position, 2.0))
	if _tank_m < 1.0:
		_said.erase("push")
		bark("push", ["Harder!", "That is not harder!", "Where's Tank?"][_pushed % 3])
		_pushed += 1
		_shove(0.05, false)
		return
	_pushed += 1
	if _pushed < 10 + PUSHES:
		_shove(0.16, true)
		return
	_run_for_it()


func _shove(up: float, stays: bool) -> void:
	var y := _rock.position.y
	var tw := _rock.create_tween()
	tw.tween_interval(Pose.HIT)
	tw.tween_property(_rock, "position:y", y + up, 0.12)
	tw.parallel().tween_property(_rock, "rotation:z", _rock.rotation.z + (0.10 if stays else 0.03), 0.12)
	if not stays:
		tw.tween_property(_rock, "position:y", y, 0.15)
		tw.parallel().tween_property(_rock, "rotation:z", _rock.rotation.z, 0.15)


## He comes. It takes what it takes.
func _tank_comes(delta: float) -> void:
	if _tank_m >= 1.0 or _tank == null:
		return
	if _pushed > 0 or _tank_m > 0.0:
		_tank_m += delta / 5.5
		bark("tank", "Tank! You came!") if _tank_m > 0.7 else null
	var a := Vector2(-4.6, 243.5)
	var b := ROCK + Vector2(0.5, -1.1)
	var q := a.lerp(b, minf(1.0, _tank_m))
	_tank.position = Vector3(q.x, float(gorge.call("h", q.x, q.y)) + 0.02 * absf(sin(_t * 6.0)), q.y)
	_tank.rotation.y = atan2(b.x - a.x, b.y - a.y)
	var i := 0
	for leg: Node in _tank.find_children("Leg*", "Node3D", true, false):
		(leg as Node3D).rotation.x = 0.45 * sin(_t * 6.0 + PI * (i % 2))
		i += 1
	if _tank_m >= 1.0:
		# His head goes under it.
		_tank.rotation.x = 0.16
		_pushed = 10
		_snd("free", _tank.global_position, -2.0)


# --- all of it comes down ----------------------------------------------------------------------------------------

func _run_for_it() -> void:
	state = FLEE
	var c := Vector2(-10.6, 257.6)
	ranch.call("_place_player", g(c.x, c.y, 0.05), gorge.call("yaw_to", c, Vector2(-10, 270)))
	var floor_y: float = gorge.call("way_at", -10.0, 260.0).z
	var span: Node3D = gorge.get("span")
	var mid := span.find_child("Span1", true, false) as Node3D
	var mid_at := mid.position
	var drops := [null]
	await _scene([
		{"from": g(-5.4, 251.6, 1.4), "to": g(-5.8, 251.9, 1.3), "look": g(-8.8, 254.6, 0.8), "time": 2.6, "fov": 44.0,
			"call": func() -> void:
				_snd("free", _rock.global_position, 3.0)
				var tw := _rock.create_tween()
				tw.tween_property(_rock, "position", _rock.position + Vector3(2.6, 0.5, 1.6), 0.45).set_ease(Tween.EASE_OUT)
				tw.parallel().tween_property(_rock, "rotation:z", _rock.rotation.z - 2.4, 0.45)
				tw.tween_property(_rock, "position:y", _rock.position.y, 0.2)
				_after(0.5, func() -> void:
					_wings.influence = 0.0
					PonyWings.set_spread(her.body, false)
					her.clip(&"idle", 0.2)
					her.express(&"happy", 0.1)
					_say("Ha! Told you I was fine."))},
		# The wall they came along: all of it.
		{"from": g(-7.4, 252.6, 1.2), "to": g(-8.0, 254.6, 1.4), "look": g(-3.6, 238.0, 3.4), "look_to": g(-5.0, 243.0, 2.2), "time": 3.0, "fov": 56.0, "shake": 0.35, "cuts": true,
			"call": func() -> void:
				her.express(&"oh", 0.05)
				_snd("slide", g(0, 236, 4.0), 8.0)
				_begin_slide(-34.0)
				var from_m := _slide_m
				var last := [0.0]
				var sw := _cues.create_tween()
				sw.tween_method(func(v: float) -> void:
					_slide_m = from_m + v
					_t += v - last[0]
					_roll((v - last[0]) * 0.16)
					last[0] = v, 0.0, 22.0, 3.0)
				for e: Node3D in race.get("upper"):
					var tw := _cues.create_tween()
					tw.tween_interval(randf() * 0.6)
					tw.tween_method(func(v: float) -> void: _eel(e, v, 0.7), 0.0, 7.0, 0.3)
					tw.tween_method(func(v: float) -> void: _eel(e, v, 0.2), 7.0, EelScript.GONE, 0.8)},
		{"from": g(-3.6, 259.0, 3.4), "to": g(-3.8, 259.6, 3.1), "look": gorge.call("place", Vector3(-10.0, floor_y, 267.7)), "time": 4.4, "fov": 56.0, "shake": 0.2, "cuts": true,
			"call": func() -> void:
				_her_at(-8.6, 257.8, g(-10.0, 290.0))
				_snd("crack_2", g(-9, 258, 0.0), 6.0)
				var tw := mid.create_tween()
				drops[0] = tw
				tw.tween_interval(0.5)
				tw.tween_property(mid, "position:y", mid_at.y - 26.0, 1.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				tw.parallel().tween_property(mid, "rotation:x", 0.7, 1.3)
				tw.tween_callback(func() -> void:
					mid.position = mid_at
					mid.rotation.x = 0.0
					_bridge_is(true)
					_mother.out = -2.0)
				var mw := _cues.create_tween()
				mw.tween_interval(2.0)
				mw.tween_callback(func() -> void: _snd("mother", _mother.global_position, 9.0))
				mw.tween_method(func(v: float) -> void: _eel(_mother, v, 1.0), -2.0, 10.6, 0.34)
				mw.tween_method(func(v: float) -> void: _eel(_mother, 10.6, v), 1.0, 0.12, 0.3)},
		_face(0.7, 2.4, 36.0, 2.6, func() -> void:
			her.express(&"determined", 0.05)
			_say("Over her! Go, go, GO!")),
	])
	# (Skipped, the bridge would go on falling by itself, and at the end of it take her out of the gap again.)
	if drops[0] != null:
		(drops[0] as Tween).kill()
	_bridge_is(true)
	mid.position = mid_at
	mid.rotation.x = 0.0
	_mother.call("fold")
	if _set == null:
		_bridge_is(flag("gorge_done"))
		return
	_eel(_mother, _mother.out, 0.12)
	for e: Node3D in race.get("upper"):
		_eel(e, EelScript.GONE, 0.2)
	_wings.influence = 0.0
	PonyWings.set_spread(her.body, false)
	_her_at(-8.4, 259.0, g(-10.0, 290.0))
	_dash_m = gorge.call("along", Vector2(-9.0, 260.5))
	_tank_on = true
	_begin_slide(-17.0)


## Rocks that roll in a row across the whole way, and more behind them.
func _begin_slide(from: float) -> void:
	_slide_m = float(gorge.call("along", Vector2(-10.0, 258.0))) + from
	if _slide.is_empty():
		for i in 32:
			var n := GameProps.make(&"gg_boulder" if i % 3 else &"gg_slabrock")
			_set.add_child(n)
			n.scale = Vector3.ONE * (0.7 + 0.75 * fmod(i * 0.618, 1.0))
			var off := -6.4 + 12.8 * fmod(i * 0.381, 1.0)
			var back := 9.0 * fmod(i * 0.73, 1.0)
			if i >= 26:
				# These go by you, along the walls.
				off = (5.6 + 0.2 * i - 5.2) * (1.0 if i % 2 else -1.0)
				back = -4.0 - 2.2 * (i - 25)
				n.scale *= 0.6
			_slide.append({"n": n, "off": off, "back": back, "spin": 3.0 + 3.0 * fmod(i * 0.41, 1.0), "hop": i * 1.7})
	if _slide_hum == null:
		_slide_hum = AudioStreamPlayer3D.new()
		_slide_hum.stream = load("res://assets/audio/scenes/gorge/slide.wav")
		_slide_hum.volume_db = 5.0
		_slide_hum.unit_size = 14.0
		_slide_hum.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
		_set.add_child(_slide_hum)
	_slide_hum.play()
	_roll(0.0)


func _roll(delta: float) -> void:
	for s in _slide:
		var n: Node3D = s.n
		if not is_instance_valid(n):
			continue
		var c: Vector2 = gorge.call("way", _slide_m - float(s.back), s.off)
		var y: float = gorge.call("way_at", c.x, c.y).z + 0.9 * n.scale.x + 0.8 * absf(sin(_t * 4.0 + float(s.hop)))
		# What gets to the gap goes down it.
		var past := maxf(0.0, c.y - GAP.x)
		y -= past * past * 0.9
		n.position = Vector3(c.x, y, c.y)
		n.rotate_object_local(Vector3.RIGHT, float(s.spin) * delta)
	if _slide_hum != null:
		var m: Vector2 = gorge.call("way", _slide_m)
		_slide_hum.position = Vector3(m.x, gorge.call("way_at", m.x, m.y).z + 1.0, m.y)


func _flee(delta: float) -> void:
	var q: Vector2 = gorge.call("here")
	var m: float = gorge.call("along", q)
	_slide_m = minf(_slide_m + SLIDE_PACE * delta, float(gorge.call("along", Vector2(-10.0, 278.0))))
	_roll(delta)
	if m < _slide_m + 0.6 and q.y < 261.5:
		# Caught up with: head over heels, and further on than you were.
		_slide_m -= 7.0
		player.velocity = Vector3(8.0, 4.5, 0)
		player.call("stumble", 1.0)
		_snd("prick", player.global_position, 2.0)
	if _tank_on and _tank != null:
		var v := player.get("visuals") as Node3D
		_tank.global_transform = Transform3D(v.global_basis.orthonormalized() * Basis(Vector3.UP, PI), v.global_position + Vector3(0, 1.02, 0) + v.global_basis.z.normalized() * 0.12)
	if her != null:
		_dash_m = maxf(_dash_m, minf(_dash_m + 8.2 * delta, m + 4.0))
		var c: Vector2 = gorge.call("way", _dash_m, 1.3)
		var up := 0.0
		if c.y > 261.0 and c.y < 274.5:
			up = float(gorge.call("way_at", c.x, c.y).z) + 0.12 - float(gorge.call("h", c.x, c.y))
		var to: Vector3 = g(c.x, c.y, up)
		var step := to - her.global_position
		if step.length() > 0.01:
			her.face(her.global_position + Vector3(step.x, 0, step.z))
			her.clip(&"gallop" if her.anim.has_animation(&"gallop") else &"trot", 0.1)
		else:
			her.clip(&"idle", 0.2)
		her.global_position = to
	if q.y > 276.0:
		bark("line", "The line! The LINE!")
	if q.y > float(gorge.get("FINISH_Z")) - 1.0:
		_win()


## `again`: the game was closed in the middle of it. It is seen once more, and pays nothing.
func _win(again := false) -> void:
	var stood := player.global_position
	_stand_all()
	state = END
	_tank_on = false
	for s in _slide:
		if is_instance_valid(s.n):
			(s.n as Node3D).queue_free()
	_slide.clear()
	if _slide_hum != null:
		_slide_hum.queue_free()
		_slide_hum = null
	set_flag("gorge_done")
	_story().call("scene_begins", "gorge_win")
	if not again:
		_story().call("owe", "gorge", PAY)
		set_v("gorge_done_day", day())
	var pod := func(up: float) -> Vector3: return g(PODIUM.x, PODIUM.y, up)
	var falcon: Node3D = _pets.get("falcon")
	if falcon == null:
		falcon = _pet("falcon")
	falcon.visible = true
	falcon.position = Vector3(PODIUM.x, float(gorge.call("h", PODIUM.x, PODIUM.y)) + 0.52, PODIUM.y)
	falcon.rotation = Vector3(0, PI, 0)
	var ex := CARRIERS.x
	var ez := CARRIERS.y
	_her_at(-5.4, 297.0, g(PODIUM.x, PODIUM.y))
	ranch.call("_place_player", g(-7.4, 296.4, 0.05), gorge.call("yaw_to", Vector2(-7.4, 296.4), PODIUM))
	_tank.rotation = Vector3(0, 0, 0)
	_tank.position = Vector3(-6.4, gorge.call("h", -6.4, 297.4), 297.4)
	await _scene([
		{"from": g(-1.6, 303.6, 1.5), "to": g(-2.2, 302.6, 1.4), "look": g(-6.2, 297.0, 0.9), "time": 3.6, "fov": 48.0, "with_you": true,
			"call": func() -> void:
				_snd("cheer", player.global_position, 4.0)
				_confetti(g(-6.2, 297.4, 4.0))
				her.express(&"happy", 0.05)
				her.clip(&"rear" if her.anim.has_animation(&"rear") else &"idle", 0.1)
				_after(0.4, func() -> void: _say("We have a WINNER!"))},
		{"from": g(PODIUM.x + 1.5, PODIUM.y - 3.4, 1.3), "to": g(PODIUM.x + 1.3, PODIUM.y - 3.0, 1.25), "look": pod.call(0.85), "time": 3.2, "fov": 38.0,
			"call": func() -> void: _after(0.8, func() -> void: _say("Not you."))},
		_face(0.7, 2.4, 34.0, 4.4, func() -> void:
			her.clip(&"idle", 0.1)
			her.express(&"smug", 0.15)
			_say("Whoever crosses it with me. That's the rule.")),
		{"from": g(PODIUM.x - 1.7, PODIUM.y - 3.4, 1.1), "to": g(PODIUM.x - 1.4, PODIUM.y - 3.0, 1.05), "look": pod.call(0.75), "time": 3.4, "fov": 38.0,
			"call": func() -> void:
				falcon.position = Vector3(PODIUM.x + 2.0, gorge.call("h", PODIUM.x + 2.0, PODIUM.y + 0.6), PODIUM.y + 0.6)
				_tank.position = Vector3(PODIUM.x, float(gorge.call("h", PODIUM.x, PODIUM.y)) + 0.5, PODIUM.y)
				_tank.rotation.y = PI
				_confetti(pod.call(3.0))
				_after(0.3, func() -> void: _say("Tank! Again!"))},
		{"from": g(-5.2, 299.9, 1.5), "to": g(-5.4, 299.6, 1.45), "look": g(-6.6, 296.6, 1.0), "time": 4.0, "fov": 42.0, "with_you": true,
			"call": func() -> void:
				her.face(player.global_position)
				her.express(&"shy", 0.2)
				_after(0.4, func() -> void: _say("You pushed, though. I saw that."))},
		# A home for every one of them. In a row, by size.
		{"from": g(ex - 4.6, ez - 3.4, 1.2), "to": g(ex - 1.6, ez - 4.2, 1.3), "look": g(ex - 2.4, ez, 0.4), "look_to": g(ex + 0.2, ez, 0.6), "time": 4.6, "fov": 44.0,
			"call": func() -> void: _after(0.4, func() -> void: _say("Sunny Acres is taking the runners-up. Nice, huh?"))},
		{"from": g(ex + 1.1, ez - 4.4, 1.3), "to": g(ex + 1.6, ez - 3.6, 1.2), "look": g(ex + 1.75, ez, 0.85), "time": 4.4, "fov": 40.0,
			"call": func() -> void: _after(1.4, func() -> void: _say("They sent six."))},
	])
	if _set != null:
		# (Skipped, the wrong one stood on it.)
		falcon.position = Vector3(PODIUM.x + 2.0, gorge.call("h", PODIUM.x + 2.0, PODIUM.y + 0.6), PODIUM.y + 0.6)
		_tank.position = Vector3(PODIUM.x, float(gorge.call("h", PODIUM.x, PODIUM.y)) + 0.5, PODIUM.y)
		_tank.rotation.y = PI
	_story().call("scene_seen", "gorge_win")
	if again:
		ranch.call("_place_player", stood, PI)
	else:
		ranch.get("_economy").call("grant", PAY)
		_story().call("owe", "gorge", 0)
		ranch.call("_toast", "+%d bits" % PAY)
	state = IDLE
	_said.clear()
	if her != null:
		_her_at(-6.6, 300.0, player.global_position)


func _confetti(at: Vector3) -> void:
	for i in 2:
		var p := CPUParticles3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.09, 0.012, 0.06)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = [Color(0.98, 0.82, 0.30), Color(0.96, 0.46, 0.62)][i]
		b.material = m
		p.mesh = b
		p.one_shot = true
		p.explosiveness = 0.7
		p.amount = 50
		p.lifetime = 3.2
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(2.2, 0.3, 2.2)
		p.gravity = Vector3(0, -1.7, 0)
		p.initial_velocity_min = 0.3
		p.initial_velocity_max = 1.4
		p.spread = 180.0
		p.angle_max = 360.0
		p.angular_velocity_max = 300.0
		_set.add_child(p)
		p.global_position = at
		p.emitting = true


# --- the days after --------------------------------------------------------------------------------------------------

## The nest: three eggs; and by and by two, and somepony who looks at you.
func _nest_as_it_is() -> void:
	if flag("gorge_nest") and not flag("gorge_hatched") and day() >= int(get_v("gorge_nest_day", 0)) + HATCH_DAYS:
		set_flag("gorge_hatched")
	var out := flag("gorge_hatched")
	var nest := _eelet.get_parent()
	(nest.get_node(^"Egg2") as Node3D).visible = not out
	(nest.get_node(^"Shells") as Node3D).visible = out
	_eelet.visible = out
	_gem.visible = out and int(get_v("gorge_gem_day", -1)) != day()


func _at_nest() -> bool:
	return (gorge.call("here") as Vector2).distance_to(gorge.get("NEST")) < 4.2


func _drop_visitor() -> void:
	if is_instance_valid(_visitor) and not _visitor.is_in_group(&"penned") and _visitor.global_position.distance_to(player.global_position) > 30.0 and _visitor.global_position.x > 1500.0:
		_visitor.queue_free()
	_visitor = null


## Somepony who suits it, by the finish; and some days Maud, for the slate.
func _stand_visitors() -> void:
	var spawner: Node = ranch.get("spawner")
	if spawner != null and not is_instance_valid(_visitor):
		var id := _today()
		if id != &"":
			_visitor = spawner.call("spawn_guest", _data(id), {}, g(-12.0, 311.0, 0.1), 3.0)


func _data(id: StringName) -> PonyData:
	return load("res://data/ponies/%s.tres" % id) as PonyData


## Whoever it is to be today: put together on the workers, not in the frame she stands there.
func _visitor_ready() -> bool:
	return is_instance_valid(_visitor) or _today() == &"" or PonyVisuals.at_hand(_data(_today()))


func _today() -> StringName:
	# (One of the herd is in the valley already: the next one, then.)
	var standing: Variant = (ranch.get("spawner") as Object).call("_standing_ids") if ranch.get("spawner") != null else []
	for i in VISITORS.size():
		var id := VISITORS[(day() + i) % VISITORS.size()]
		var had: bool = ranch.has_method("_owned_named_ids") and (ranch.call("_owned_named_ids") as Array).any(func(x: Variant) -> bool: return StringName(String(x)) == id)
		if not had and not sent(id) and not StageActor.out_there(get_tree(), id) and not standing.has(id):
			return id
	return &""


func _maud_comes() -> void:
	if maud != null or state != IDLE or day() % 2 == 1 or night() or sent(MAUD) or StageActor.out_there(get_tree(), MAUD) or not StageActor.may_stand(MAUD) or not PonyVisuals.at_hand(_data(MAUD)):
		return
	var works := bool(dig.call("here_today"))
	_maud_at = MaudScript.STANDS if works else Vector2(6.6, 196.0)
	maud = StageActor.spawn(_ponies, MAUD, g(_maud_at.x, _maud_at.y))
	maud.only_one(false)
	maud.face(g(12.0, 196.0))
	if works:
		dig.call("stand", maud)


const MAUD_SAYS: Array[String] = ["This is slate.", "It is very old.", "It is quiet here. I like it.", "Boulder likes it too.", "Something keeps breathing."]
var _maud_t := 3.0
var _maud_at := Vector2(6.6, 196.0)
var _maud_n := 0


# --- every frame ---------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if not _laid or not bool(gorge.get("inside")) or _set == null:
		return
	_t += delta
	if not _todo.is_empty():
		var next: Callable = _todo.pop_front()
		if next.get_method() != &"_stand_visitors" or _visitor_ready():
			next.call()
		else:
			_todo.append(next)
	for k: String in _pets:
		var n: Node3D = _pets[k]
		if not is_instance_valid(n):
			continue
		var beat := sin(_t * (26.0 if k in ["bat", "butterfly"] else 15.0))
		var aloft: bool = state == RUN or k in ["bat", "butterfly"]
		for w: Node in n.find_children("Wing*", "Node3D", true, false):
			# In the air they beat; on the perch they lie along her back.
			(w as Node3D).visible = aloft or k != "owl"
			var side := 1.0 if (w as Node3D).position.x >= 0.0 else -1.0
			(w as Node3D).rotation = Vector3(0, 0, 0.7 * beat * side) if aloft else Vector3(0, 0.35 * side, -1.3 * side)
	if flag("gorge_done") and _mother != null and not _busy:
		# She sleeps.
		_mother._t = _t * 0.12
		_mother.jaw = 0.10 + 0.05 * sin(_t * 1.1)
		_mother.pose()
	if _eelet != null and _eelet.visible:
		_eelet.rotation = Vector3(0.05 * sin(_t * 1.9), lerp_angle(_eelet.rotation.y, _toward_you(_eelet), 0.06), 0.09 * sin(_t * 2.6))
	if _gem != null and _gem.visible:
		_gem.rotation.y = _t
	if Cinematic.is_playing() or _busy or bool(race.call("is_held")):
		return
	var q: Vector2 = gorge.call("here")
	match state:
		RUN:
			_fly_with(delta)
			if bool(race.get("with_others")) and her != null and q.y > 243.0:
				_fall()
		PIN:
			_tank_comes(delta)
			if q.y > 286.0:
				bark("hey", "HEY! Wrong way!")
		FLEE:
			_flee(delta)
		DIG:
			dig.call("step", delta, q)
		IDLE:
			_idle(delta, q)


func _toward_you(n: Node3D) -> float:
	var d: Vector3 = (n.get_parent() as Node3D).global_transform.affine_inverse() * player.global_position - n.position
	return atan2(d.x, d.z)


func _idle(delta: float, q: Vector2) -> void:
	if day() != _day:
		lay()
		return
	if not flag("gorge_seen") and q.y > 7.0 and q.y < 20.0 and player.is_on_floor():
		_first_look()
		return
	if her != null and q.y > 7.0 and player.is_on_floor() and bool(_story().call("is_unseen", "gorge_win")):
		_win(true)
		return
	if her == null:
		_call_her()
	elif q.distance_to(HER_AT) < 9.0:
		her.face(player.global_position)
		bark("hi", "Hey! You! You busy?" if not flag("gorge_met") else "Tank says hi. Slowly.")
	_maud_comes()
	if maud != null and q.distance_to(_maud_at) < 9.0:
		_maud_t -= delta
		if _maud_t <= 0.0:
			_maud_t = 6.5
			Bark.pop(maud, MAUD_SAYS[_maud_n % MAUD_SAYS.size()], 3.0, MAUD)
			_maud_n += 1
	if not flag("gorge_nest") and _at_nest():
		set_flag("gorge_nest")
		set_v("gorge_nest_day", day())
		_snd("egg", _eelet.global_position, 0.0)


# --- what E does here ----------------------------------------------------------------------------------------------------------

func offer(_from: Vector3) -> String:
	if _busy or not _laid or not bool(gorge.get("inside")) or Cinematic.is_playing() or bool(race.call("is_held")):
		return ""
	var q: Vector2 = gorge.call("here")
	match state:
		PIN:
			return "Push" if _near_rock() else ""
		DIG:
			return dig.call("offer", q)
		IDLE:
			var hers := String(dig.call("offer", q))
			if hers != "":
				return hers
			if _at_nest() and _gem != null and _gem.visible:
				return "Take it"
			if her != null and not flag("gorge_done") and q.distance_to(HER_AT) < 3.8:
				return "Talk" if not flag("gorge_met") else "Race"
			if (flag("gorge_done") or sent(DASH)) and q.y > 48.0 and q.y < 59.0 and absf(q.x) < 9.0:
				return "Run it"
	return ""


func use() -> bool:
	var does := offer(player.global_position)
	if does != "" and String(dig.call("offer", gorge.call("here"))) == does:
		dig.call("use")
		return true
	match does:
		"Push":
			_push()
		"Take it":
			set_v("gorge_gem_day", day())
			_gem.visible = false
			_snd("egg", _eelet.global_position, 2.0)
			ranch.get("_economy").call("grant", GEM)
			ranch.call("_toast", "+%d bits" % GEM)
		"Talk":
			_meet()
		"Race":
			_go(true)
		"Run it":
			_go(false)
		_:
			return false
	return true
