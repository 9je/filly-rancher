extends Node3D
## THE NIGHT OF THE URSA (docs/SHOW_MOMENTS.md 1; the show's "Boast Busters"). Day 10.
##
## DUSK     Trixie on her stage, beside a poster: she once vanquished an Ursa Major. Two foals, seen from behind, a
##          short one and a tall one, think she should have one. They set off for the woods.
## NIGHT    The ground thuds. A piece of the sky goes by behind the roofs, and comes round the corner. Then it is
##          yours: run, fetch the milk, rock her (ursa_play.gd). She drinks the town's water tower like a bottle.
##          "That was a baby!" And somepony very much bigger comes for her.
## MORNING  A paw print the size of a cart, and the Mayor measuring it, delighted. A Sunny Acres tag on the fence,
##          with a cord for a neck three metres thick. The line for the name is empty.
## AFTER    The print, the tag and the hugged tank stay; ponies bring it up (actors/pony/home_talk.gd); some nights the
##          two of them go by along the hills.
## If you sent Trixie: her stage is empty, and the poster does it. If you sent Twilight, somepony else says it.
##
## In the story: flags ursa_boast, ursa_done (home and asleep), ursa_seen (the morning); vars ursa_day (its night),
## ursa_calls (nights it called you and you did not come).

const PlayScript := preload("res://world/ursa_play.gd")
const Bear := preload("res://world/ursa_bear.gd")
const ReaderScript := preload("res://systems/reader.gd")
const GameProps := preload("res://world/game_props.gd")
const GroundCue := preload("res://world/ground_cue.gd")
const Calendar := preload("res://systems/story_calendar.gd")
const Talk := preload("res://actors/pony/home_talk.gd")
const BarkScript := preload("res://ui/bark.gd")
const MayorIntroScript := preload("res://encounters/scenes/mayor_intro.gd")
const LayersScript := preload("res://world/collision_layers.gd")
## Snips and Snails, by their pictures on the wiki (2026-12-24): a short round blue-gray one with an orange mane, a long
## gold one with a sea green mane. There are no models of them (docs/MODEL_SOURCES.md).
const FOALS: Array[Dictionary] = [
	{"v": 2, "donor": "pokeypierce", "race": "unicorn", "foal": true, "coat": "93cdd0", "mane": "f08a3c", "mane2": "f08a3c", "tail": "f08a3c", "eyes": "3a2a20"},
	{"v": 2, "donor": "pokeypierce", "race": "unicorn", "foal": true, "coat": "f6b83c", "mane": "52c4ac", "mane2": "52c4ac", "tail": "52c4ac", "eyes": "3a2a20"}]

const ID := &"ursa_night"
const HER := &"trixie"
enum { DAWN, DAY, DUSK, NIGHT }
enum { OFF, BOAST, COMING, FILM, MORNING, RIDGE }

const STAGE := Vector2(-60.6, -32.5)
const STAGE_TOP := 0.54
const POSTER := Vector2(-63.3, -30.9)
## The open corner of the main street: where she sets a paw down, and the print is.
const SQUARE := Vector2(-18.5, -28.0)
const YOU := Vector2(-11.8, -29.2)
const TAG := Vector2(-22.0, -30.6)
const TOWER := PlayScript.TOWER
const TOWER_DAY := 7
const SEE := 26.0
## A night is 420 s: with less than this left of it she does not begin.
const LONG := 190.0
## The two of them, going by: how many nights apart, and their way along the hills.
const EVERY := 3
const HILLS: Array[Vector2] = [Vector2(-98, -76), Vector2(-28, -80)]
const RIDGE_SECS := 48.0
const MOTHER := 3.2
const WATCH: Array[Vector2] = [Vector2(-76.0, -20.0), Vector2(-77.6, -18.2), Vector2(-75.4, -17.4), Vector2(-77.2, -21.8)]
const CROWD: Array[StringName] = [&"twilight", &"applejack", &"rarity", &"lyra", &"bonbon", &"carrottop", &"berrypunch", &"minuette"]

var ranch: Node3D
var player: CharacterBody3D
var ground_fn: Callable
var state := OFF
var play: PlayScript
var trixie: StageActor
var skipped := false

var _phase := -1
var _day := -1
var _town: Node3D
var _tower: Node3D
var _laid := ""
var _stage: Node3D
var _cues: Node3D
var _bear: Bear
var _bear_asked := false
var _bear_file: Resource
var _major_asked := false
var _major_file: Resource
var _mother: Bear
var _tank: Node3D
var _carry := false
var _foals: Array[StageActor] = []
var _crowd: Array[StageActor] = []
var _mayor: Npc
var _lead: Marker3D
var _t := 0.0
var _thud := 0.0
var _dipped := false
var _rode := -9
var _missed := false


func setup(ranch_: Node3D, player_: CharacterBody3D, ground_: Callable) -> void:
	name = "UrsaNight"
	ranch = ranch_
	player = player_
	ground_fn = ground_
	_lead = Marker3D.new()
	add_child(_lead)
	play = PlayScript.new()
	add_child(play)
	play.setup(ranch, player, ground_fn)
	set_process(false)


func _story() -> Object:
	return ranch.call("get_story") if ranch.has_method("get_story") else null


func _flag(id: String) -> bool:
	return _story() != null and bool(_story().call("has_flag", id))


func _var(id: String, d := 0) -> int:
	return int(_story().call("get_var", id, d))


func _sent(id: StringName) -> bool:
	return StageActor.is_gone(ranch, id)


func _g(p: Vector2, up := 0.0) -> Vector3:
	return Vector3(p.x, float(ground_fn.call(p.x, p.y)) + up, p.y)


func _far(p: Vector2) -> float:
	return Vector2(player.global_position.x, player.global_position.z).distance_to(p)


# --- when -------------------------------------------------------------------------------------------------

func done() -> bool:
	return _flag("ursa_done")


## Its day has come (systems/story_calendar.gd), and it is not over.
func _on_now(day: int) -> bool:
	return _story() != null and day >= 0 and not done() and Calendar.is_open(_story(), ID)


## Nopony else's night, and not one with a job of Spike's behind it.
func _mine(day: int) -> bool:
	if _var("heist_job_day", -1) == day:
		return false
	for id: StringName in [&"first_sight", &"heist_board", &"runaway"]:
		var n: Node = ranch.call(id) if ranch.has_method(id) else null
		if n != null and n.has_method("calls_tonight") and bool(n.call("calls_tonight", day)):
			return false
		if n != null and n.has_method("has_the_night") and bool(n.call("has_the_night", day)):
			return false
	return true


## (ranch.gd night_caller: the bed.) Three nights running; after that now and then.
func calls_tonight(day: int) -> bool:
	return _on_now(day) and _mine(day) and (_var("ursa_calls") < 3 or (day - _var("cal_ursa_night")) % EVERY == 0)


## The road and the meadow are wanted: the late cart stays in tonight (ranch.gd).
func has_the_road(phase: int, day: int) -> bool:
	return state in [COMING, FILM] or phase == NIGHT and state != RIDGE and _on_now(day) and not _missed and calls_tonight(day)


## Trixie plays no show of hers this evening (trixie_show.gd).
func has_the_stage(day: int) -> bool:
	return state == BOAST or _on_now(day) and not _flag("ursa_boast")


func _free() -> bool:
	if player == null or Cinematic.is_playing() or not player.is_on_floor():
		return false
	return not ranch.has_method("_free_for_the_end") or bool(ranch.call("_free_for_the_end"))


func _left_of_night() -> float:
	return float(ranch.call("seconds_to_dawn")) if ranch.has_method("seconds_to_dawn") else INF


func lead() -> Node3D:
	return _lead if state in [BOAST, COMING, MORNING] else null


## Beside the star, 26 letters at most.
func card() -> String:
	match state:
		BOAST:
			return "Trixie, on her stage" if not _sent(HER) else "A poster, on the stage"
		COMING:
			return "Something big, in town"
	return "The Mayor, in town"


## The clock's word, a few times a second. `day` is less than 0 while the calendar keeps it.
func tick(phase: int, day: int) -> void:
	_phase = phase
	_day = day
	if _story() == null or player == null or state == FILM:
		return
	Talk.ursa = done()
	_lay()
	if phase != NIGHT:
		_missed = false
	match state:
		OFF:
			_begin()
		BOAST:
			if phase != DUSK:
				_home()
			elif _far(STAGE) < 15.0 and _free() and _boast_ready():
				_boast()
		COMING:
			if phase != NIGHT or _left_of_night() < LONG:
				_missed = true
				_story().call("set_var", "ursa_calls", _var("ursa_calls") + 1)
				_home()
		MORNING:
			if phase in [DUSK, NIGHT]:
				_home()
			elif _far(SQUARE) < 10.0 and _free():
				_morning()
		RIDGE:
			if phase != NIGHT:
				_home()


## Long before she is wanted: read on another thread, once, and kept.
func _read_bear() -> void:
	if _bear_file != null:
		if _major_file != null:
			return
		if not _major_asked:
			_major_asked = ReaderScript.ask(Bear.MAJOR) == OK
		elif ReaderScript.status(Bear.MAJOR) == ResourceLoader.THREAD_LOAD_LOADED:
			_major_file = ReaderScript.take(Bear.MAJOR)
		return
	if not _bear_asked:
		_bear_asked = ReaderScript.ask(Bear.MODEL) == OK
	elif ReaderScript.status(Bear.MODEL) == ResourceLoader.THREAD_LOAD_LOADED:
		_bear_file = ReaderScript.take(Bear.MODEL)


func _begin() -> void:
	if _on_now(_day):
		if _phase in [DAY, DUSK]:
			_read_bear()
		if _phase == DUSK and not _flag("ursa_boast") and _far(STAGE) < 70.0:
			_set_stage()
		elif _phase == NIGHT and not _missed and calls_tonight(_day) and _left_of_night() > LONG and ranch.call("scene_free"):
			state = COMING
			_t = 0.0
			_thud = 0.5
			_new_cues()
			_lead.global_position = _g(SQUARE)
			set_process(true)
	elif done() and not _flag("ursa_seen"):
		if _phase in [DAWN, DAY] and _far(SQUARE) < 90.0:
			_set_morning()
	elif done() and _phase == NIGHT and _rode != _day and _day > _var("ursa_day") + 1 and (_day - _var("ursa_day")) % EVERY == 0 \
			and _far(Vector2(-63, -40)) < 110.0 and bool(ranch.call("scene_free")):
		_ridge()


# --- what stands in town ------------------------------------------------------------------------------------

func _put(on: Node3D, id: StringName, at: Vector3, yaw := 0.0, size := 1.0) -> Node3D:
	var n := GameProps.make(id)
	on.add_child(n)
	n.global_position = at
	n.rotation.y = yaw
	n.scale = Vector3.ONE * size
	return n


func _solid(on: Node3D, at: Vector3, size: Vector3, yaw := 0.0) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = LayersScript.PROPS
	b.collision_mask = 0
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	b.add_child(c)
	on.add_child(b)
	b.global_position = at + Vector3(0, size.y * 0.5, 0)
	b.rotation.y = yaw


## The tower, from Day 8; what she left, once she has been. One of them a tick.
func _lay() -> void:
	var want := "hugged" if done() else "whole"
	# (Not from the first morning any more: for nine days it was only a thing on legs before your own door, with the
	# camera caught between them. It goes up two nights before she comes for it.)
	if _town == null and _day < TOWER_DAY and not done() and not _flag("ursa_boast"):
		return
	if _town == null:
		_town = Node3D.new()
		_town.name = "Town"
		add_child(_town)
		_tower = _put(_town, &"ursa_tower", _g(TOWER))
		var m := _tower.get_node_or_null(^"Milk") as Node3D
		if m != null:
			m.scale.y = 0.03
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				_solid(_town, _g(TOWER + Vector2(sx, sz) * 1.66), Vector3(0.6, 5.0, 0.6))
		_laid = "whole"
		return
	if want == _laid:
		return
	_laid = want
	_tank_back(done())
	if done():
		_put(_town, &"ursa_print", _g(SQUARE, 0.07), 0.12)
		_put(_town, &"ursa_tag", _g(TAG))
		_solid(_town, _g(TAG), Vector3(4.4, 1.5, 0.3))


## The tank on its legs: whole, or as she left it.
func _tank_back(hugged: bool) -> void:
	var old := _tower.get_node_or_null(^"Tank") as Node3D
	if old != null:
		old.visible = not hugged
	for part: String in ["Glass", "Milk"]:
		var n := _tower.get_node_or_null(NodePath(part)) as Node3D
		if n != null:
			n.visible = not hugged
	var new := _tower.get_node_or_null(^"Hugged") as Node3D
	if hugged and new == null:
		new = _put(_tower, &"ursa_tank_hugged", _tower.global_position + Vector3(0, 5.0, 0), 0.25)
		new.name = "Hugged"
	elif not hugged and new != null:
		new.queue_free()


## Everypony and everything that is only here for a while.
func _home() -> void:
	set_process(false)
	state = OFF
	play.strike()
	for n: Variant in [_stage, _cues, _mother, _tank, _mayor]:
		if is_instance_valid(n):
			(n as Node).queue_free()
	for a: Variant in _foals + _crowd:
		if is_instance_valid(a):
			(a as Node).queue_free()
	for n: Variant in _cleared:
		if is_instance_valid(n):
			StageActor.bring_back(n)
	_cleared.clear()
	_foals.clear()
	_crowd.clear()
	_stage = null
	_cues = null
	_mother = null
	_tank = null
	_mayor = null
	_bear = null
	trixie = null
	_carry = false


func _new_cues() -> void:
	if is_instance_valid(_cues):
		_cues.free()
	_cues = Node3D.new()
	_cues.name = "Cues"
	add_child(_cues)


## Later in this scene, and never after it.
func _after(secs: float, f: Callable) -> void:
	var tw := _cues.create_tween()
	tw.tween_interval(secs)
	tw.tween_callback(f)


func _dip(on: bool) -> void:
	if _dipped != on and ranch.has_method("_music_dip"):
		_dipped = on
		ranch.call("_music_dip", on)


func _film(shots: Array, at: Vector3, reach: float, with_you := false) -> bool:
	var hidden := StageActor.clear_set(ranch, at, reach)
	_dip(true)
	var first: Callable = shots[0].get("call", Callable())
	shots[0]["call"] = func() -> void:
		player.visible = with_you
		if first.is_valid():
			first.call()
	var out: bool = await Cinematic.shared(get_tree()).play(shots, {"freeze": [player], "host": ranch})
	player.visible = true
	StageActor.restore_set(hidden)
	_dip(false)
	return out


func _stand_player(at: Vector3, toward: Vector3) -> void:
	player.global_position = at + Vector3(0, 0.05, 0)
	player.velocity = Vector3.ZERO
	var d := toward - at
	var yaw := atan2(-d.x, -d.z)
	var vis := player.get_node_or_null(^"Visuals") as Node3D
	if vis != null:
		vis.rotation = Vector3(0, yaw, 0)
	if player.has_method("reset_tick_blend"):
		player.call("reset_tick_blend")
	var rig := player.get_node_or_null(^"CameraPivot/CameraRig")
	if rig != null and rig.has_method("reset_look"):
		rig.call("reset_look", yaw)


# --- the boast -----------------------------------------------------------------------------------------------

func _set_stage() -> void:
	state = BOAST
	_new_cues()
	_stage = Node3D.new()
	add_child(_stage)
	_put(_stage, &"ursa_poster", _g(POSTER, 1.45), 0.35)
	_lead.global_position = _g(STAGE + Vector2(0, 2.4))


## Her, and the two who believe all of it.
func _boast_ready() -> bool:
	_clear_the_stage()
	if not _sent(HER) and trixie == null and not StageActor.out_there(get_tree(), HER):
		if not StageActor.may_stand(HER):
			return false
		trixie = StageActor.spawn(_stage, HER, _g(STAGE, STAGE_TOP), 180.0)
		trixie.only_one()
		return false
	if _foals.size() < 2:
		var i := _foals.size()
		if not StageActor.may_stand(&"pokeypierce"):
			return false
		var a := StageActor.spawn(_stage, &"pokeypierce", _g(STAGE + Vector2(-0.75 + 1.4 * i, 4.6)), 0.0)
		PonyPaint.apply(a.body, PonyLook.from_dict(FOALS[i]))
		# A round one and a long one.
		a.scale = Vector3(0.70, 0.56, 0.60) if i == 0 else Vector3(0.52, 0.72, 0.56)
		_foals.append(a)
		return false
	return true


## The same boards are her cabinet's by day (world/vanishing_cabinet.gd): she and her audience are out of the way, or
## there were two of her, one in the other, and somepony's back in front of the lens (2026-12-24).
var _cleared: Array[Node3D] = []
func _clear_the_stage() -> void:
	var cab: Node = ranch.call("vanishing_cabinet") if ranch.has_method("vanishing_cabinet") else null
	if cab == null:
		return
	for n: Variant in [cab.get("her")] + (cab.get("crowd") as Array):
		if is_instance_valid(n) and (n as Node3D).visible:
			StageActor.put_away(n)
			_cleared.append(n)


func _boast() -> void:
	state = FILM
	_clear_the_stage()
	var cin := Cinematic.shared(get_tree())
	var p := _g(POSTER, 1.45)
	var out := Vector3(sin(0.35), 0, cos(0.35))
	var mid := _g(STAGE + Vector2(0, 4.6))
	var woods := [_g(STAGE + Vector2(3.6, 2.6)), _g(STAGE + Vector2(4.4, -3.0)), _g(Vector2(-57.6, -44.0))]
	var shots: Array = [
		{"from": p + out * 1.55, "to": p + out * 2.3 + Vector3(0.25, 0.1, 0), "look": p, "time": 2.4, "fov": 44.0, "ease": "out"}]
	if trixie != null:
		var f := trixie.face_point()
		shots.append({"from": f + Vector3(-0.9, -0.25, 3.5), "to": f + Vector3(-0.7, -0.25, 3.0), "look": f + Vector3(-0.15, 0.1, 0), "time": 3.8, "fov": 36.0, "dof": "look",
			"call": func() -> void:
				trixie.express(&"smug", 0.1)
				_after(0.2, func() -> void: trixie.speak("trixie/ursa_vanquished", "Trixie once vanquished an URSA MAJOR!", cin))
				_after(1.9, func() -> void:
					trixie.clip(&"rear")
					var cab: Node = ranch.call("vanishing_cabinet") if ranch.has_method("vanishing_cabinet") else null
					if cab != null:
						cab.call("rocket", trixie.global_position + Vector3(-1.6, 0.6, -0.8), 9.0)
						cab.call("rocket", trixie.global_position + Vector3(1.6, 0.6, -0.8), 11.0))})
	shots.append_array([
		{"from": mid + Vector3(0.1, 0.55, 2.7), "to": mid + Vector3(0.1, 0.6, 2.3), "look": mid + Vector3(0, 0.95, -2.0), "time": 3.6, "fov": 44.0,
			"call": func() -> void:
				_foals[0].clip(&"idle")
				_foals[1].clip(&"nod")
				cin.line("Whoa. An URSA!")
				_after(1.7, func() -> void:
					_foals[0].face(_foals[1].global_position)
					_foals[1].face(_foals[0].global_position)
					cin.line("Let's go GET her one!"))},
		{"from": mid + Vector3(-3.4, 1.5, 3.0), "to": mid + Vector3(-3.0, 1.9, 2.4), "look": _g(Vector2(-59.0, -36.0), 0.9), "look_to": _g(Vector2(-57.6, -44.0), 1.2),
			"time": 3.4, "fov": 46.0,
			"call": func() -> void:
				cin.line("")
				for i in 2:
					var a := _foals[i]
					a.clip(&"gallop")
					a.face(woods[0])
					a.glide(woods.map(func(v: Vector3) -> Vector3: return v + Vector3(0.9 * i, 0, 0.6 * i)), 3.4 + 0.3 * i)
				_after(0.5, func() -> void:
					for a in _foals:
						if is_instance_valid(a):
							a.face(woods[2]))
				if trixie != null:
					_after(1.4, func() -> void: trixie.express(&"worried", 0.4))}])
	await _film(shots, _g(STAGE), 26.0)
	_story().call("set_flag", "ursa_boast")
	_home()


# --- she comes ------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_t += delta
	match state:
		COMING:
			_coming(delta)
		FILM:
			_filming(delta)
		RIDGE:
			_riding(delta)


## Before you are there: she goes to and fro behind the roofs, and the whole valley feels it.
func _coming(delta: float) -> void:
	if not play.ready_up():
		_bear = play.bear
		play.tower = _tower
		return
	_bear = play.bear
	if not _bear.visible:
		_bear.visible = true
		_bear.picky = false
		_bear.stand_at(_g(Vector2(-34, -45)), PI * 0.5)
	var x := -27.0 + 8.0 * sin(_t * 0.2)
	var at := _g(Vector2(x, -45.0 + 1.5 * sin(_t * 0.31)))
	var way := signf(cos(_t * 0.2))
	_bear.global_position = at
	_bear.rotation.y = lerp_angle(_bear.rotation.y, PI * 0.5 * way, 1.0 - exp(-delta * 1.2))
	if _far(SQUARE) < 130.0:
		_bear.look_to(player.global_position)
		_bear.act(delta)
	_thud -= delta
	if _thud <= 0.0:
		# Heard and felt from the ranch; her own steps are heard near by (ursa_play.gd).
		_thud = 1.5 if fmod(_t, 9.0) < 5.0 else 3.4
		var far := _far(SQUARE)
		if far > 45.0:
			play.hall("far_step", -8.0 - 6.0 * clampf(far / 200.0, 0.0, 1.0))
			if fmod(_t, 9.0) < 2.0:
				play.hall("cups", -16.0)
	if _far(SQUARE) < SEE and _far(SQUARE) > 0.0 and _free():
		_the_night()


## The two or three who watch: somepony you have not sent, one asked for a frame.
func _call_crowd() -> void:
	if _crowd.size() >= WATCH.size():
		return
	for id in CROWD:
		if _crowd.any(func(a: StageActor) -> bool: return is_instance_valid(a) and a.id == id) or _sent(id) or StageActor.out_there(get_tree(), id):
			continue
		if StageActor.at_hand(id):
			var a := StageActor.spawn(self, id, _g(WATCH[_crowd.size()]), 0.0)
			a.only_one()
			a.face(_g(PlayScript.SEAT))
			a.express(&"worried", 0.0)
			_crowd.append(a)
		return


func _filming(delta: float) -> void:
	if Cinematic.is_playing():
		_call_crowd()
	if is_instance_valid(_mother) and _mother.visible:
		_mother.act(delta)
	if not is_instance_valid(_bear):
		return
	if play.mode == PlayScript.NONE and _bear.visible:
		if _carry and is_instance_valid(_mother):
			_bear.rotation = Vector3(0, _mother.rotation.y + 0.5, 0.07 * sin(_t * 1.7))
			_bear.global_position += _mother.mouth() - _bear.scruff()
		_bear.act(delta)
	if is_instance_valid(_tank) and _tank.visible and _tank.get_meta(&"held", false):
		_hold_tank()


## Between her paws, its red cap at her mouth: a baby's bottle.
func _hold_tank() -> void:
	var m := _bear.mouth()
	var up := (m - _bear.grip()).normalized()
	var x := _bear.global_basis.x.normalized()
	x = (x - up * x.dot(up)).normalized()
	var s := 0.86
	_tank.global_transform = Transform3D(Basis(x, up, x.cross(up)).scaled(Vector3.ONE * s), m - up * 4.15 * s)


func _the_night() -> void:
	state = FILM
	_t = 0.0
	_new_cues()
	var shots := _reveal()
	shots.append_array(play.shots_run())
	shots.append(_to_the_tower())
	shots.append_array(play.shots_lure())
	shots.append_array(_bottle())
	shots.append_array(play.shots_rock())
	shots.append_array(_going_home())
	skipped = await _film(shots, _g(Vector2(-42, -26)), 62.0, true)
	play.quit_part()
	_story().call("set_flag", "ursa_boast")
	_story().call("set_flag", "ursa_done")
	_story().call("set_var", "ursa_day", int(ranch.get("_world").call("cycle_index")) if ranch.get("_world") != null else _day)
	Talk.ursa = true
	_home()
	_lay()
	_stand_player(_g(Vector2(-69.5, -17.5)), _g(TOWER))


func _reveal() -> Array:
	var you := _g(YOU)
	var sq := _g(SQUARE)
	return [
		# Your street, asleep. Over the roofs, a bit of the sky is going the wrong way.
		{"from": you + Vector3(3.6, 0.9, 1.3), "to": you + Vector3(3.0, 0.8, 1.2), "look": _g(Vector2(-24, -38), 6.2), "time": 4.2, "fov": 58.0, "with_you": true, "sets": false,
			"as_framed": true, "dof_amount": 0.0,
			"call": func() -> void:
				play.clip(&"idle")
				play.you(you, (sq - you).normalized())
				_bear.picky = false
				# (On her toes: nopony sees her feet, and over the roofs she has to be seen.)
				_bear.stand_at(_g(Vector2(-36, -42.5), 3.6), PI * 0.5)
				_bear.create_tween().tween_property(_bear, "global_position", _g(Vector2(-19.5, -43.5), 3.6), 4.2)
				for i in 3:
					_after(0.5 + 1.25 * i, func() -> void:
						play.hall("far_step", -3.0 + 2.0 * i)
						play.hall("cups", -14.0 + 2.0 * i)
						Cinematic.shared(get_tree()).kick(0.03 + 0.02 * i))
				_after(2.9, func() -> void: play.clip(&"startle"))},
		# Round the corner, over the roofs on both sides, and a paw comes down in the square.
		{"from": _g(Vector2(-15.0, -21.6), 0.5), "to": _g(Vector2(-14.6, -21.2), 0.7), "look": _g(Vector2(-19.0, -34.0), 5.0), "look_to": _g(Vector2(-19.0, -34.0), 5.8),
			"time": 4.4, "fov": 72.0, "with_you": true, "sets": false, "as_framed": true, "dof_amount": 0.0,
			"call": func() -> void:
				_bear.stand_at(_g(Vector2(-19.2, -47.0)), 0.0)
				_bear.jaw = 0.1
				_bear.look = Vector2(0.3, 0.2)
				_bear.create_tween().tween_property(_bear, "global_position", _g(Vector2(-19.2, -35.6)), 2.9)
				_after(1.75, func() -> void: _bear.slam(0, sq, 1.25, 2.2))
				_after(3.1, func() -> void:
					_bear.jaw = 0.9
					play.snd("roar", _bear.mouth(), 4.0, 24.0))},
		# Nose to nose.
		{"from": you + Vector3(1.6, 1.0, -3.4), "to": you + Vector3(1.3, 0.9, -3.0), "look": you + Vector3(-2.6, 2.1, -0.7), "time": 3.4, "fov": 66.0, "with_you": true,
			"as_framed": true, "dof_amount": 0.0,
			"call": func() -> void:
				var at := _g(Vector2(-22.4, -32.2))
				_bear.stand_at(at, atan2(you.x - at.x, you.z - at.z), &"nose")
				_bear.jaw = 0.0
				_bear.look_to(you + Vector3(0, 5.0, 0))
				play.clip(&"cower")
				_after(0.4, func() -> void: play.snd("sniff", _bear.mouth(), 2.0, 14.0))
				_after(1.7, func() -> void:
					play.snd("huff", _bear.mouth(), 4.0, 14.0)
					play.dust(you, 5, 0.9)
					play.clip(&"startle"))
				_after(2.3, func() -> void:
					_bear.jaw = 1.0
					play.snd("wail", _bear.mouth(), 2.0, 22.0))},
	]


func _to_the_tower() -> Dictionary:
	return {"from": _g(Vector2(-66.6, -12.8), 1.3), "to": _g(Vector2(-67.4, -13.2), 1.6), "look": _g(Vector2(-67.6, -18.6), 1.0), "look_to": _g(TOWER, 7.6), "time": 2.6, "fov": 56.0,
		"with_you": true, "sets": false, "as_framed": true, "dof_amount": 0.0,
		"call": func() -> void:
			play.quit_part()
			play.tower = _tower
			play.you(_g(Vector2(-60.0, -16.0)), Vector3(-1, 0, 0))
			play.gauge(0.0)
			_bear.stand_at(_g(Vector2(-49.0, -21.0)), -PI * 0.5)
			play.snd("wail", _bear.mouth(), -4.0, 22.0)}


func _bottle() -> Array:
	var valve := _g(PlayScript.VALVE, 1.3)
	var seat := _g(PlayScript.SEAT)
	return [
		{"from": valve + Vector3(2.7, 0.1, 3.3), "to": valve + Vector3(2.4, 0.2, 2.9), "look": valve + Vector3(0.1, -0.2, 0.4), "time": 1.7, "fov": 48.0, "with_you": true, "sets": false,
			"as_framed": true,
			"call": func() -> void:
				play.quit_part()
				_bear.stand_at(_g(Vector2(-61.5, -21.5)), -PI * 0.5)
				_bear.look_to(valve)
				play.you(_g(PlayScript.VALVE + Vector2(0, 1.25)), Vector3(0, 0, 1))
				play.clip(&"idle", 0.05)
				_after(0.1, func() -> void: play.player.call("play_once", &"buck"))
				_after(0.35, func() -> void:
					play.snd("valve", valve, 2.0, 10.0)
					Cinematic.shared(get_tree()).kick(0.05)
					var w := _tower.get_node_or_null(^"Valve") as Node3D
					if w != null:
						w.create_tween().tween_property(w, "rotation:z", -TAU * 2.0, 1.2).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT))
				_after(0.7, func() -> void:
					play.snd("glug", valve, 0.0, 12.0)
					_bear.pose = &"sniff")},
		# The town's water tower, like a baby's bottle.
		{"from": Vector3(-74.4, seat.y + 4.2, -7.4), "to": Vector3(-73.0, seat.y + 5.2, -8.6), "look": seat + Vector3(-1.6, 6.2, 1.0), "look_to": seat + Vector3(-1.4, 7.4, 1.0),
			"time": 5.4, "fov": 56.0, "with_you": true, "sets": false, "as_framed": true, "dof_amount": 0.0,
			"call": func() -> void:
				play.clip(&"idle")
				play.you(_g(PlayScript.SIDE), (seat - _g(PlayScript.SIDE)).normalized())
				_take_tank()
				_bear.haste = 2.4
				_bear.stand_at(seat, 0.0, &"sit")
				_bear.pose = &"bottle"
				_bear.look = Vector2.ZERO
				_bear.jaw = 0.4
				_after(0.7, func() -> void: _bear.drinking = true)
				for i in 4:
					_after(1.0 + 1.05 * i, func() -> void: play.snd("gulp", _bear.mouth(), 2.0, 16.0, 0.94 + 0.04 * i))}]


## Off its legs and into her arms.
func _take_tank() -> void:
	for part: String in ["Tank", "Glass", "Milk"]:
		var n := _tower.get_node_or_null(NodePath(part)) as Node3D
		if n != null:
			n.visible = false
	if not is_instance_valid(_tank):
		_tank = _put(self, &"ursa_tank", _bear.global_position)
	_tank.set_meta(&"held", true)


func _going_home() -> Array:
	var seat := _g(PlayScript.SEAT)
	var sayer: Array[StageActor] = []
	return [
		# Out like a light, and nopony breathes.
		{"from": Vector3(-72.5, seat.y + 1.6, -11.0), "to": Vector3(-71.2, seat.y + 1.5, -12.2), "look": seat + Vector3(-0.5, 2.6, 2.0), "time": 4.4, "fov": 54.0, "with_you": true,
			"sets": false, "as_framed": true, "dof_amount": 0.0,
			"call": func() -> void:
				play.quit_part()
				play.clip(&"idle")
				play.you(_g(PlayScript.SIDE), (seat - _g(PlayScript.SIDE)).normalized())
				_bear.roll = 0.0
				_bear.drinking = false
				_bear.jaw = 0.0
				_bear.lids = 1.0
				_bear.look = Vector2.ZERO
				_bear.stand_at(seat, 0.0, &"sleep")
				_take_tank()
				_tank.set_meta(&"held", false)
				_tank.queue_free()
				_tank = _put(self, &"ursa_tank_hugged", _g(PlayScript.SEAT + Vector2(6.2, 4.6), 1.5), 0.7, 0.86)
				_tank.rotation = Vector3(PI * 0.5, 0.9, 0)
				play.snd("snore", _bear.mouth(), 2.0, 18.0)},
		# Then the ground thuds again. Slower.
		{"from": Vector3(-74.8, seat.y + 1.1, -12.2), "to": Vector3(-74.8, seat.y + 1.3, -12.0), "look": Vector3(-66.0, seat.y + 5.0, -24.0), "look_to": Vector3(-65.0, seat.y + 19.0, -44.0),
			"time": 5.6, "fov": 66.0, "with_you": true, "sets": false, "as_framed": true, "dof_amount": 0.0,
			"call": func() -> void:
				_mother_comes()
				for i in 3:
					_after(0.4 + 1.5 * i, func() -> void:
						play.hall("far_step", 2.0)
						Cinematic.shared(get_tree()).kick(0.10 + 0.05 * i))
				_after(3.0, func() -> void: play.hall("mother", -2.0))},
		# Whoever knows about bears.
		{"time": 3.0, "fov": 36.0, "ease": "hold", "dof": "look", "sets": false, "as_framed": true, "from": seat, "look": seat + Vector3(0, 1, 0),
			"setup": func() -> Dictionary:
				_mother.visible = false
				var all := _crowd.filter(func(a: StageActor) -> bool: return is_instance_valid(a))
				if all.is_empty():
					return {"from": Vector3(-74.0, seat.y + 1.1, -8.5), "look": seat + Vector3(0, 3.0, 0)}
				var a: StageActor = all[0]
				sayer.append(a)
				var f := a.face_point()
				return {"from": f + Vector3(1.9, 0.15, -1.5), "look": f + Vector3(0, 0.03, 0)},
			"call": func() -> void:
				var cin := Cinematic.shared(get_tree())
				if sayer.is_empty():
					cin.line("That was a baby!")
					return
				sayer[0].face(sayer[0].face_point() + Vector3(1.9, 0, -1.5))
				sayer[0].express(&"gasp", 0.1)
				sayer[0].speak("%s/ursa_baby" % sayer[0].id, "That was a BABY!", cin)},
		# Home, by the scruff, through the stars.
		{"from": Vector3(-66.0, seat.y + 1.5, -14.6), "to": Vector3(-66.0, seat.y + 2.4, -13.6), "look": Vector3(-68.0, seat.y + 14.0, -62.0), "look_to": Vector3(-44.0, seat.y + 26.0, -66.0),
			"time": 8.4, "fov": 62.0, "with_you": true, "sets": false, "as_framed": true, "dof_amount": 0.0,
			"call": func() -> void:
				Cinematic.shared(get_tree()).line("")
				play.hall("homeward", -4.0)
				play.hall("stars", -8.0)
				_mother.visible = true
				_mother.stand_at(_g(Vector2(-84, -62)), PI * 0.5 + 0.12)
				_bear.picky = false
				_bear.haste = 6.0
				_bear.stand_at(_mother.mouth(), _mother.rotation.y, &"hang")
				_carry = true
				var tw := _mother.create_tween()
				tw.tween_property(_mother, "global_position", _g(Vector2(-42, -67)) + Vector3(0, 7.0, 0), 8.4)
				var fade := _mother.create_tween()
				fade.tween_interval(4.6)
				fade.tween_method(func(k: float) -> void:
					_mother.mat.set_shader_parameter(&"here", k)
					if is_instance_valid(_bear):
						_bear.mat.set_shader_parameter(&"here", k), 1.0, 0.0, 3.4)
				fade.tween_callback(func() -> void:
					_mother.visible = false
					if is_instance_valid(_bear):
						_bear.visible = false)},
	]


func _mother_comes() -> void:
	if not is_instance_valid(_mother):
		_mother = Bear.make(110.0, true)
		_mother.ground = ground_fn
		add_child(_mother)
		_mother.scale = Vector3.ONE * MOTHER
	_mother.picky = false
	_mother.visible = true
	_mother.stand_at(_g(Vector2(-63, -78)), 0.0)
	_mother.look = Vector2(0, 0.55)
	_mother.create_tween().tween_property(_mother, "global_position", _g(Vector2(-63.5, -58)), 5.0)


# --- the morning --------------------------------------------------------------------------------------------------

func _set_morning() -> void:
	state = MORNING
	_new_cues()
	_stage = Node3D.new()
	add_child(_stage)
	_put(_stage, &"ursa_tape", _g(SQUARE + Vector2(0.2, 0.4), 0.2), PI * 0.5 + 0.12)
	var at := _g(SQUARE + Vector2(1.0, 3.0))
	_mayor = MayorIntroScript.make_mayor(_stage, at, null)
	_mayor.set_physics_process(false)
	# (Or the film sends her off the set with everypony else.)
	_mayor.set_meta(&"in_scene", true)
	_mayor.global_position = at
	_turn_mayor(_g(SQUARE))
	MayorIntroScript.wear(_mayor, &"happy")
	_lead.global_position = _g(SQUARE)


func _turn_mayor(to: Vector3) -> void:
	var d := to - _mayor.global_position
	var v := _mayor.get_node_or_null(^"Visuals") as Node3D
	if v != null:
		_mayor.rotation.y = 0.0
		v.rotation.y = atan2(-d.x, -d.z)


func _morning() -> void:
	state = FILM
	var sq := _g(SQUARE)
	var tag := _g(TAG)
	var m := _mayor.global_position
	var shots: Array = [
		{"from": sq + Vector3(3.4, 7.4, 6.2), "to": sq + Vector3(2.6, 5.4, 5.6), "look": sq + Vector3(0, 0, 0.2), "time": 3.4, "fov": 52.0, "dof_amount": 0.0},
		{"from": m + Vector3(-1.6, 1.25, -3.3), "to": m + Vector3(-1.4, 1.3, -2.9), "look": m + Vector3(0, 1.3, 0), "time": 3.6, "fov": 42.0, "dof": "look",
			"call": func() -> void:
				var cin := Cinematic.shared(get_tree())
				_after(0.3, func() -> void:
					BarkScript.narrate(cin, &"mayor", "Fourteen hooves long! Wonderful!")
					cin.line("Fourteen hooves long! Wonderful!", &"mayor"))},
		# Nopony says anything about this.
		{"from": tag + Vector3(1.1, 1.15, 4.4), "to": tag + Vector3(0.45, 1.0, 2.5), "look": tag + Vector3(0.3, 0.95, 0), "time": 4.2, "fov": 42.0, "dof_amount": 0.0,
			"call": func() -> void:
				Cinematic.shared(get_tree()).line("")
				_after(1.2, func() -> void: SceneSound.play(_cues, &"acres_low", -12.0))}]
	await _film(shots, sq, 16.0)
	_story().call("set_flag", "ursa_seen")
	# She goes on measuring till you have gone.
	state = OFF
	_leave_mayor()


## She stays at it, with nothing more to say; tidied away when the day is (or you are far).
func _leave_mayor() -> void:
	var stage := _stage
	_stage = null
	_mayor = null
	var t := Timer.new()
	t.wait_time = 2.0
	t.autostart = true
	stage.add_child(t)
	t.timeout.connect(func() -> void:
		if _far(SQUARE) > 45.0 or _phase in [DUSK, NIGHT]:
			stage.queue_free())


# --- some nights after ----------------------------------------------------------------------------------------------

func _ridge() -> void:
	_rode = _day
	state = RIDGE
	_t = 0.0
	_new_cues()
	set_process(true)


## The two of them along the hills, far off. Nopony points at it.
func _riding(delta: float) -> void:
	if not is_instance_valid(_mother):
		_mother = Bear.make(110.0, true)
		_mother.ground = ground_fn
		_mother.picky = false
		add_child(_mother)
		_mother.scale = Vector3.ONE * MOTHER
		_mother.stand_at(_g(HILLS[0]), PI * 0.5)
		return
	if not is_instance_valid(_bear):
		_bear = Bear.make(80.0)
		_bear.ground = ground_fn
		_bear.picky = false
		_cues.add_child(_bear)
		_bear.stand_at(_g(HILLS[0] + Vector2(-14, 7)), PI * 0.5)
		return
	if Cinematic.is_playing():
		_t = RIDGE_SECS
	var u := _t / RIDGE_SECS
	if u >= 1.0:
		_home()
		return
	var a := HILLS[0].lerp(HILLS[1], u)
	_mother.global_position = _g(a)
	_bear.global_position = _g(a + Vector2(-15.0 + 2.0 * sin(_t), 7.0))
	var k := smoothstep(0.0, 0.08, u) * (1.0 - smoothstep(0.9, 1.0, u))
	for b: Bear in [_mother, _bear]:
		b.mat.set_shader_parameter(&"here", k)
		b.act(delta)
	_mother.look = Vector2(-0.5 if fmod(_t, 14.0) > 11.0 else 0.0, 0.1)
