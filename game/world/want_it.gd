extends Node3D
## WANT IT, NEED IT (docs/SHOW_MOMENTS.md 8; the show's "Lesson Zero"). Day 4, on the field behind Sunny Acres.
##
## MORNING  Somepony has had a good week, all of them have, and Twilight has no problem left to write a letter about. She
##          has not slept. There is a bird on her head. So she makes a problem: her old doll, and a spell, and whoever
##          sees the doll WANTS her. First three fillies. Then the doll is on your back. Then it is all the town.
## RUN      want_play.gd: they leap, and the fight rolls after you, and it grows. Through her ring with it, twice.
## AFTER    A heap of them, and a rag doll in the grass. Nopony can say what it was about.
##          Then five notes go over the field from the front of the house, and every head turns, and the hearts are back;
##          they go round to the door and stand before the sun in rows, smiling. Twilight did not cast that one. It stops,
##          and they go home. Nopony says anything about it.
## FOR GOOD Smarty Pants was left lying there. From that day on she is a little nearer your door every morning
##          (odd_things.gd). And some evenings two or three stand before the sun over that door, till you come close.
## If you sent Twilight: Starlight, or Trixie, with the doll she left behind. All three gone: it never was.
##
## In the story: flags lz_met, lz_done; var lz_day.

const PlayScript := preload("res://world/want_play.gd")
const GameProps := preload("res://world/game_props.gd")
const GalaFolk := preload("res://world/gala_folk.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const WorldStateScript := preload("res://systems/world_state.gd")

const FIRST_DAY := 3
const PAY := 150
const CASTERS: Array[StringName] = [&"twilight", &"starlightglimmer", &"trixie"]
const FILLIES: Array[StringName] = [&"applebloom", &"sweetiebelle", &"scootaloo"]
const TOWN: Array[StringName] = [&"lyra", &"derpyhooves", &"cheerilee", &"bonbon", &"carrottop", &"berrypunch", &"minuette", &"caramel", &"redheart",
	&"pokeypierce", &"drwhooves", &"vinylscratch", &"flitter", &"cloudchaser", &"cocopommel", &"lotusblossom"]
const MOB := 12
## The bush she is in, and where you come upon them.
const BUSH := Vector2(-106.4, -14.6)
const SPOT := Vector2(-106.4, -10.6)
const PLAYING: Array[Vector2] = [Vector2(-108.7, -10.4), Vector2(-103.4, -10.0), Vector2(-109.4, -7.6)]
const NEAR := 85.0
const FAR := 110.0
const MEET := 17.0
## The front of the house: where they stand, and what they look at.
const ROWS := Vector2(-78.4, -1.0)
const EVENING: Array[Vector2] = [Vector2(-79.6, -2.6), Vector2(-79.2, -0.9), Vector2(-79.7, 0.9)]
const STARTLE := 7.5

enum { CLOSED, WAIT, BUSY, DUSK }

var ranch: Node3D
var player: CharacterBody3D
var ground_fn: Callable
var pay := Callable()
var state := CLOSED
var play: PlayScript
var her: StageActor

var _day := -1
var _phase := -1
var _root: Node3D
var _cues: Node3D
var _t := 0.0
var _bush: Node3D
var _toy: Node3D
var _kids: Array[StageActor] = []
var _bodies: Array[Node] = []
var _stood := -1
var _starers: Array[StageActor] = []
var _dipped := false


func setup(ranch_: Node3D, player_: CharacterBody3D, ground_: Callable) -> void:
	name = "WantIt"
	ranch = ranch_
	player = player_
	ground_fn = ground_
	play = PlayScript.new()
	add_child(play)
	play.setup(ranch, player, ground_fn)
	set_process(false)


# --- what is remembered --------------------------------------------------------------------------------------------

func _story() -> Object:
	var gs: Object = ranch.get("_game_state")
	return gs.get("story") if gs != null else null


func _flag(id: String) -> bool:
	return _story() != null and bool(_story().call("has_flag", id))


func done() -> bool:
	return _flag("lz_done")


func _gone() -> Array:
	return StageActor.gone(ranch)


func _left(of: Array[StringName]) -> Array[StringName]:
	var gone := _gone().map(func(s: Variant) -> StringName: return StringName(str(s)))
	var out: Array[StringName] = []
	for id in of:
		if not gone.has(id):
			out.append(id)
	return out


## Whose spell it is. "": nopony is left who could.
func caster_id() -> StringName:
	var l := _left(CASTERS)
	return l[0] if not l.is_empty() else &""


func sent_off() -> bool:
	return caster_id() == &"" or _left(TOWN).size() < 3


func _g(at: Vector2, up := 0.0) -> Vector3:
	return Vector3(at.x, float(ground_fn.call(at.x, at.y)) + up, at.y)


func here() -> Vector3:
	return _g(SPOT)


func _open() -> bool:
	return _day >= FIRST_DAY and _phase == WorldStateScript.Phase.DAY


func _free() -> bool:
	if player == null or Cinematic.is_playing() or not player.is_on_floor():
		return false
	return not ranch.has_method("_free_for_the_end") or bool(ranch.call("_free_for_the_end"))


## Its carts and barrels stand all over the lawn, from the morning it is laid to its end.
func stands_near(at: Vector2) -> bool:
	return state in [WAIT, BUSY] and at.distance_to(PlayScript.MID) < 24.0


## (Spawner.story_spots.) From its day on, till it has been.
func wants_the_lawn() -> bool:
	return _day >= FIRST_DAY and not done() and not sent_off()


func lawn() -> Vector2:
	return PlayScript.MID


## Somepony who lives with you has her own story out there today.
func _taken() -> bool:
	var kept: Variant = ranch.get("_kept_stories")
	if not kept is Array:
		return false
	for k: Variant in kept:
		if is_instance_valid(k) and int(k.get("state")) != 0 and (k.call("place") as Vector2).distance_to(PlayScript.MID) < 24.0:
			return true
	return false


func _flat(at: Vector2) -> float:
	return Vector2(player.global_position.x, player.global_position.z).distance_to(at)


# --- the clock's word, a few times a second ---------------------------------------------------------------------------

func tick(phase: int, day: int) -> void:
	_phase = phase
	_day = day
	if _story() == null or player == null or state == BUSY:
		return
	if done():
		# (Over by some other way than its own end: they still go home.)
		if state == WAIT:
			_send_home()
		_evening()
		return
	var far := _flat(SPOT)
	match state:
		CLOSED:
			if _open() and far < NEAR and not sent_off() and not _taken():
				_lay()
		WAIT:
			if not _open() or far > FAR:
				_send_home()
				return
			var c := Time.get_ticks_usec()
			while not play.ready_up():
				if play.waits or Time.get_ticks_usec() - c > 2500:
					return
			if _bush == null:
				_bush = _put(&"wild_bush", _g(BUSH), 0.4, 1.0)
				_toy = _put(&"lz_ball", _g(SPOT, 1.4))
				return
			# (Read ahead of time, so that they can come when they are called.)
			for id: StringName in play.cast:
				StageActor.may_stand(id)
			if _kids.size() < play.small.size():
				var id := play.small[_kids.size()]
				if StageActor.may_stand(id):
					var k := StageActor.spawn(_root, id, _g(PLAYING[_kids.size()]))
					k.only_one()
					k.face(_g(SPOT))
					k.express(&"happy")
					_kids.append(k)
				return
			if far < MEET and _free() and StageActor.may_stand(caster_id()):
				_begin()


func _lay() -> void:
	state = WAIT
	PlayScript.fair(ranch, _day)
	_t = 0.0
	_new_root()
	play.small = _left(FILLIES)
	play.cast = _left(TOWN).slice(0, MOB)
	for th: Array in PlayScript.THINGS:
		if th[0] in [&"apple_cart", &"pk_stall"]:
			_solid(th[1], Vector3(1.8, 2.0, 1.4))
	set_process(true)


func _new_root() -> void:
	if is_instance_valid(_root):
		_root.free()
	_root = Node3D.new()
	_root.name = "Set"
	add_child(_root)
	_cues = Node3D.new()
	_root.add_child(_cues)
	_bodies.clear()
	_kids.clear()
	_starers.clear()


func _put(id: StringName, at: Vector3, yaw := 0.0, size := 1.0) -> Node3D:
	var n := GameProps.make(id)
	_root.add_child(n)
	n.global_position = at
	n.rotation.y = yaw
	n.scale = Vector3.ONE * size
	return n


func _solid(at: Vector2, size: Vector3) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = LayersScript.PROPS
	b.collision_mask = 0
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	b.add_child(c)
	_root.add_child(b)
	b.global_position = _g(at, size.y * 0.5)
	_bodies.append(b)


func _send_home() -> void:
	set_process(false)
	state = CLOSED
	play.strike()
	if is_instance_valid(_root):
		_root.queue_free()
	_root = null
	_cues = null
	_bush = null
	_toy = null
	her = null
	_kids.clear()
	_starers.clear()
	_bodies.clear()
	_dip(false)


func _exit_tree() -> void:
	_dip(false)


func _dip(on: bool) -> void:
	if _dipped != on and ranch != null and ranch.has_method("_music_dip"):
		_dipped = on
		ranch.call("_music_dip", on)


func _process(delta: float) -> void:
	_t += delta
	match state:
		WAIT:
			_toss()
		BUSY:
			if her != null and not play.ready_cast():
				return
		DUSK:
			_let_them_stare()


## The ball goes round, filly to filly, a second and a bit each.
func _toss() -> void:
	if not is_instance_valid(_toy):
		return
	var n := maxi(_kids.size(), 1)
	var k := fposmod(_t, 1.25) / 1.25
	var i := int(_t / 1.25) % n
	var a := _g(PLAYING[i], 1.55)
	var b := _g(PLAYING[(i + 1) % n], 1.55) if n > 1 else a
	_toy.global_position = a.lerp(b, k) + Vector3(0, 5.6 * k * (1.0 - k), 0)
	_toy.rotation = Vector3(_t * 3.0, _t, 0)


# --- the film ---------------------------------------------------------------------------------------------------------

func _cin() -> Cinematic:
	return Cinematic.shared(get_tree())


func _later(secs: float, f: Callable) -> void:
	var tw := _cues.create_tween()
	tw.tween_interval(secs)
	tw.tween_callback(f)


func say(who: Variant, take: String, text: String) -> void:
	if is_instance_valid(who) and who is StageActor:
		(who as StageActor).speak("%s/zero_%s" % [(who as StageActor).id, take], text, _cin())


func _film(shots: Array, with_you := false) -> bool:
	var hidden := StageActor.clear_set(ranch, _g(PlayScript.MID), 26.0)
	_dip(true)
	var first: Callable = shots[0].get("call", Callable())
	shots[0]["call"] = func() -> void:
		player.visible = with_you
		if first.is_valid():
			first.call()
	var out: bool = await _cin().play(shots, {"freeze": [player], "host": ranch})
	player.visible = true
	StageActor.restore_set(hidden)
	_dip(false)
	return out


func _begin() -> void:
	state = BUSY
	_story().call("set_flag", "lz_met")
	her = StageActor.spawn(_root, caster_id(), _g(BUSH))
	her.only_one()
	if her.id == &"twilight":
		GalaFolk.put_on(her.body, &"lz_frazzle")
	GalaFolk.put_on(her.body, &"lz_nest")
	her.visible = false
	play.caster = her
	play.kids = _kids.duplicate()
	for b in _bodies:
		if is_instance_valid(b):
			b.queue_free()
	_bodies.clear()
	var shots := _morning()
	shots.append(play.shot())
	shots.append_array(_heap())
	shots.append_array(_five_notes())
	await _film(shots)
	if not is_inside_tree():
		return
	play.quit_part()
	_story().call("set_flag", "lz_done")
	_story().call("set_var", "lz_day", _today())
	# She was left lying in the grass. (odd_things.gd: she sets out.)
	_story().call("set_var", "odd_gnome_day", _today() + 1)
	if pay.is_valid():
		pay.call(PAY)
	_stood = _today()
	_send_home()
	_stand_player(_g(Vector2(-106.4, -6.0)), _g(BUSH))


func _today() -> int:
	var w: Object = ranch.get("_world")
	return int(w.call("cycle_index")) if w != null else _day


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


## A close picture of somepony who is where she is when it begins. `off` from between her eyes to the lens.
func _close(who: Callable, off: Vector3, secs: float, fov: float, on: Callable, up := 0.0) -> Dictionary:
	return {"time": secs, "fov": fov, "dof": "look", "sets": false, "as_framed": true, "from": here(), "look": here(), "setup": func() -> Dictionary:
			var a: StageActor = who.call()
			a.face(a.global_position + off * Vector3(1, 0, 1))
			var f := a.face_point()
			return {"from": f + off, "to": f + off * 0.88, "look": f + Vector3(0, up, 0)},
		"call": on}


func _wide(from: Vector3, to: Vector3, look: Vector3, secs: float, fov: float, on: Callable, more := {}) -> Dictionary:
	var s := {"from": from, "to": to, "look": look, "time": secs, "fov": fov, "sets": false, "as_framed": true, "dof_amount": 0.0, "call": on}
	s.merge(more, true)
	return s


func _morning() -> Array:
	var h := here()
	var bush := _g(BUSH)
	var hers := her.id == &"twilight"
	var me := func() -> StageActor: return her
	var shots: Array = [
		# Three fillies and a ball. Behind them, a bush. There was not a bird on it before.
		_wide(h + Vector3(1.2, 1.5, 8.2), h + Vector3(0.7, 1.5, 6.9), h + Vector3(0, 1.35, -2.0), 4.6, 42.0, func() -> void:
			play.hall("tick", -9.0)
			PlayScript.wild(her)
			her.visible = true
			her.global_position = bush + Vector3(0, -1.75, 0.1)
			her.set_meta(PlayScript.NO_FLOOR, true)
			her.face(h)
			her.express(&"grin", 0.0)
			var tw := her.create_tween()
			tw.tween_interval(1.3)
			tw.tween_property(her, "global_position:y", bush.y - 1.05, 0.8)
			tw.tween_interval(0.7)
			tw.tween_property(her, "global_position:y", bush.y + 0.1, 0.12)
			_later(2.8, func() -> void: say(her, "hi", "Hi, girls!"))
			_later(2.8, func() -> void:
				her.remove_meta(PlayScript.NO_FLOOR)
				play.snd("pop", bush, 2.0)
				_cin().kick(0.04)
				for k in _kids:
					if not is_instance_valid(k):
						continue
					k.face(bush)
					k.express(&"gasp", 0.05)
					k.clip(&"startle", 0.05)
				if is_instance_valid(_toy):
					set_process(true))),
		_close(me, Vector3(0.45, 0.0, 2.7), 3.6, 38.0, func() -> void:
			her.express(&"grin", 0.0)
			say(her, "fine", "I'm FINE. Is anypony else NOT fine?"), 0.18),
		# Her doll. It is only a doll.
		{"time": 4.0, "fov": 42.0, "dof_amount": 0.0, "sets": false, "as_framed": true, "from": h, "look": h, "setup": func() -> Dictionary:
				_cin().line("")
				her.global_position = _g(BUSH + Vector2(0, 1.5))
				her.face(h)
				var p := her.global_position + Vector3(1.2, 0.95, 0.9)
				play.doll.visible = true
				play.doll.scale = Vector3.ONE * 1.5
				play.doll.global_position = p
				play.doll.rotation = Vector3(0, 0.25, 0)
				play.halo(her)
				var tw := play.doll.create_tween().set_loops(4)
				tw.tween_property(play.doll, "position:y", play.doll.position.y + 0.09, 0.5).set_trans(Tween.TRANS_SINE)
				tw.tween_property(play.doll, "position:y", play.doll.position.y, 0.5).set_trans(Tween.TRANS_SINE)
				return {"from": p + Vector3(0.5, 0.75, 3.0), "to": p + Vector3(0.35, 0.65, 2.6), "look": p + Vector3(-0.55, 0.42, 0)},
			"call": func() -> void:
				her.express(&"grin", 0.05)
				say(her, "doll", "This is Smarty Pants. Share her!" if hers else "Twilight left her doll behind. SHARE it!")},
	]
	if not _kids.is_empty():
		var mid := Vector3.ZERO
		for k in _kids:
			if not is_instance_valid(k):
				continue
			mid += k.global_position / _kids.size()
		shots.append({"time": 2.6, "fov": 40.0, "dof_amount": 0.0, "sets": false, "as_framed": true, "from": h, "look": h, "setup": func() -> Dictionary:
				_cin().line("")
				_line_up(false)
				return _at_them(3.6, 3.4),
			"call": func() -> void:
				for k in _kids:
					if not is_instance_valid(k):
						continue
					k.clip(&"idle")
					k.express(&"deadpan", 0.05)
				say(_kids[0], "um", "...She's got a button missin'." if _kids[0].id == &"applebloom" else "...It's got a button missing.")})
	# So she helps it along.
	shots.append(_wide(bush + Vector3(2.5, 1.5, 5.0), bush + Vector3(2.2, 1.6, 4.5), bush + Vector3(0.2, 1.5, 1.5), 2.4, 46.0, func() -> void:
		_cin().line("")
		for k in _kids:
			if is_instance_valid(k):
				k.visible = false
		her.visible = true
		play.doll.visible = true
		play.halo(her)
		her.express(&"determined", 0.05)
		her.clip(&"rear", 0.1)
		play.hall("spell", -2.0)
		for i in 10:
			_later(0.5 + 0.12 * i, func() -> void:
				play.heart(her.face_point() + Vector3(randf_range(-0.7, 0.7), 0.55 + randf_range(-0.2, 0.5), 0.2), randf_range(1.0, 2.0)))))
	if not _kids.is_empty():
		shots.append({"time": 3.2, "fov": 40.0, "dof_amount": 0.0, "sets": false, "as_framed": true, "from": h, "look": h, "setup": func() -> Dictionary:
				_line_up(false)
				return _at_them(3.0, 2.2),
			"call": func() -> void:
				for k in _kids:
					if not is_instance_valid(k):
						continue
					k.express(&"neutral", 0.0)
				_later(0.5, func() -> void:
					for k in _kids:
						if not is_instance_valid(k):
							continue
						PlayScript.smitten(k)
						k.express(&"grin", 0.05)
						play.heart(k.face_point() + Vector3(0, 0.5, 0.2), 1.3)
					play.hall("want", 0.0)
					_cin().line("I want it.", _kids[0].id))
				_later(1.9, func() -> void:
					var last := _kids[-1]
					for k in _kids:
						if not is_instance_valid(k):
							continue
						k.clip(&"hop", 0.05)
					play.hall("want", 2.0)
					_cin().line("I NEED it!", last.id, 1.2))})
	# The dust. And out of it, over their heads, to somepony who was only passing.
	shots.append(_wide(h + Vector3(5.8, 2.1, 7.4), h + Vector3(5.2, 2.0, 6.8), h + Vector3(0.4, 1.5, 0.4), 3.6, 48.0, func() -> void:
		_cin().line("")
		play.brawl_here(SPOT + Vector2(-0.8, -0.6))
		play.halo_off()
		her.visible = true
		player.visible = true
		_stand_player(_g(SPOT + Vector2(4.0, 1.2)), h)
		play.clip(&"idle")
		play.toss_doll(1.5), {"with_you": true}))
	shots.append(_close(me, Vector3(0.9, 0.0, 2.3), 3.4, 38.0, func() -> void:
		player.visible = false
		play.ball_off()
		her.express(&"gasp", 0.0)
		say(her, "you", "It's not working on YOU? Good. RUN!"), 0.15))
	# All of it. All the town.
	var gate := _g(PlayScript.GATE[1])
	shots.append(_wide(gate + Vector3(-6.4, 1.1, 5.2), gate + Vector3(-7.6, 1.3, 6.0), gate + Vector3(0.6, 1.5, -0.6), 3.4, 50.0, func() -> void:
		_cin().line("")
		play.town_comes(3.4)
		_later(0.7, func() -> void: _cin().line("WANT IT!", &"", 1.3))))
	return shots


## In a row before her, all to the lens: the middle one is not in front of anypony.
func _line_up(_hearts: bool) -> void:
	# (The lens is where they were.)
	her.visible = false
	play.doll.visible = false
	play.halo_off()
	for i in _kids.size():
		var k := _kids[i]
		k.visible = true
		k.global_position = _g(SPOT + Vector2((i - (_kids.size() - 1) * 0.5) * 1.15, 0.15 * absf(i - 1)))
		k.face(k.global_position + Vector3(0, 0, -4))
	if is_instance_valid(_toy):
		_toy.global_position = _g(SPOT + Vector2(2.6, 1.6), 0.4)


## From where the doll is, at their faces.
func _at_them(near: float, nearer: float) -> Dictionary:
	var m := Vector3.ZERO
	for k in _kids:
		if not is_instance_valid(k):
			continue
		m += k.face_point() / _kids.size()
	return {"from": m + Vector3(0.15, 0.1, -near), "to": m + Vector3(0.1, 0.1, -nearer), "look": m + Vector3(0, -0.12, 0)}


# --- what is left of it --------------------------------------------------------------------------------------------------

func _heap() -> Array:
	var at := PlayScript.MID
	var c := _g(at)
	var row: Array[StageActor] = []
	return [
		_wide(c + Vector3(4.4, 1.5, 8.8), c + Vector3(3.7, 1.3, 7.6), c + Vector3(0, 1.35, 0), 4.2, 46.0, func() -> void:
			play.quit_part()
			_cin().line("")
			player.visible = false
			play.heap_up(at)
			if is_instance_valid(_toy):
				_toy.visible = false
			play.hall("dizzy", -4.0)),
		# What they were at it for.
		_wide(c + Vector3(0.5, 0.75, 5.7), c + Vector3(0.35, 0.65, 5.0), c + Vector3(0, 0.45, 3.1), 2.8, 40.0, func() -> void:
			play.doll_down(c + Vector3(0, 0, 3.1))),
		{"time": 4.4, "fov": 44.0, "dof_amount": 0.0, "sets": false, "as_framed": true, "from": c, "look": c, "setup": func() -> Dictionary:
				row.assign(play.in_rows(_g(at + Vector2(0, -0.6)), Vector3(0, 0, 1), 5, 1.3))
				play.doll_down(c + Vector3(0, 0, 2.2))
				return {"from": c + Vector3(0.6, 1.75, 6.9), "to": c + Vector3(0.3, 1.7, 6.0), "look": c + Vector3(0, 1.25, 0)},
			"call": func() -> void:
				for i in row.size():
					row[i].clip(&"idle")
					row[i].express([&"sad", &"smug", &"worried", &"shy", &"wince"][i % 5], 0.05)
				_later(0.5, func() -> void:
					if not row.is_empty():
						say(row[mini(2, row.size() - 1)], "that", "I bit my best friend. Over THAT."))},
		_close(func() -> StageActor:
				her.stop()
				her.global_position = _g(at + Vector2(-4.4, 1.6))
				her.visible = true
				her.clip(&"idle")
				return her, Vector3(0.7, 0.0, 1.8), 3.6, 40.0, func() -> void:
			her.express(&"happy", 0.05)
			say(her, "solved", "See? A problem. And I SOLVED it."), 0.1),
	]


## The one beat where the house is in it.
func _five_notes() -> Array:
	var at := PlayScript.MID
	var c := _g(at)
	var sun_n := ranch.get_node_or_null(^"Buildings/Depot/AcresSun") as Node3D
	var sun := sun_n.global_position if sun_n != null else Vector3(-84.8, c.y + 6.45, -1.0)
	var rows := _g(ROWS)
	return [
		# Every head, on the same note.
		_wide(c + Vector3(0.9, 1.7, 5.6), c + Vector3(0.7, 1.7, 5.2), c + Vector3(0.1, 1.3, 0), 4.4, 48.0, func() -> void:
			_cin().line("")
			play.in_rows(c, Vector3(0, 0, 1), 6, 1.25)
			for f in play.fans:
				f.a.express(&"shy", 0.0)
			_later(0.6, func() -> void: SceneSound.play(ranch, &"acres_tune", 1.0))
			_later(2.0, func() -> void:
				play.hall("heads", 0.0)
				for f in play.fans:
					f.a.face(f.a.global_position + Vector3(1.0, 0, 0.55))
					f.a.express(&"happy", 0.0)
					PlayScript.smitten(f.a))),
		_close(func() -> StageActor: return her, Vector3(-0.75, 0.0, 1.7), 3.2, 38.0, func() -> void:
			her.express(&"worried", 0.0)
			say(her, "mine", "...I didn't cast that one."), 0.1),
		# Round at the front. In rows. Nopony pushes.
		_wide(Vector3(rows.x + 9.6, rows.y + 1.9, rows.z + 2.0), Vector3(rows.x + 8.4, rows.y + 1.7, rows.z + 1.6), Vector3(sun.x, rows.y + 3.5, sun.z), 5.0, 50.0, func() -> void:
			_cin().line("")
			her.visible = false
			play.in_rows(rows + Vector3(0.4, 0, 0), Vector3(-1, 0, 0), 5, 1.55)
			for f in play.fans:
				f.a.clip(&"idle")
			SceneSound.play(ranch, &"acres_tune", 2.0)),
		# Their faces.
		_wide(Vector3(rows.x - 3.4, rows.y + 1.75, rows.z + 1.1), Vector3(rows.x - 2.6, rows.y + 1.7, rows.z + 0.7), Vector3(rows.x + 1.0, rows.y + 1.42, rows.z), 5.2, 46.0, func() -> void:
			for f in play.fans:
				f.a.express(&"happy", 0.0)
			# And that is all it does today.
			_later(2.9, func() -> void:
				play.hall("heads", -8.0)
				for f in play.fans:
					PlayScript.smitten(f.a, false)
					f.a.express(&"oh", 0.05))
			_later(4.2, func() -> void:
				if not play.fans.is_empty():
					_cin().line("...Nice sun.", play.fans[mini(4, play.fans.size() - 1)].id))),
		_wide(sun + Vector3(3.6, -0.5, 0.5), sun + Vector3(3.2, -0.4, 0.4), sun, 2.4, 42.0, func() -> void:
			_later(0.9, func() -> void: play.sun_hearts(sun, true))
			_later(1.35, func() -> void: play.sun_hearts(sun, false))),
	]


# --- some evenings ----------------------------------------------------------------------------------------------------------

## Two or three of them before the door, every other evening. Come close, and they were only passing.
func _evening() -> void:
	var far := _flat(ROWS)
	var due := _phase == WorldStateScript.Phase.DUSK and _stood != _today() and (_today() - int(_story().call("get_var", "lz_day", 0))) % 2 == 1
	if state == CLOSED:
		if not due or far > 60.0 or far < 16.0:
			return
		var who := _left(TOWN)
		if who.size() < 3:
			return
		var from := _today() % (who.size() - 2)
		for i in 3:
			if not StageActor.may_stand(who[from + i]):
				return
		_new_root()
		state = DUSK
		play.small = []
		for i in 3:
			_starers.append(null)
		_first = from
		set_process(true)
	elif state == DUSK and (_phase != WorldStateScript.Phase.DUSK or far > 80.0):
		_send_home()


var _first := 0
var _off := -1.0


func _let_them_stare() -> void:
	if Cinematic.is_playing():
		return
	for i in _starers.size():
		if _starers[i] == null:
			# (One a frame.)
			var who := _left(TOWN)
			var a := StageActor.spawn(_root, who[(_first + i) % who.size()], _g(EVENING[i]))
			a.only_one()
			a.face(_g(EVENING[i]) + Vector3(-4, 0, 0))
			a.express(&"happy")
			PlayScript.smitten(a)
			_starers[i] = a
			_off = -1.0
			return
	if _off < 0.0:
		if _flat(EVENING[1]) < STARTLE:
			_off = 0.0
			_stood = _today()
			for a in _starers:
				if not is_instance_valid(a):
					continue
				PlayScript.smitten(a, false)
				a.express(&"oh")
				a.clip(&"startle")
		return
	var was := _off
	_off += get_process_delta_time()
	if was < 1.1 and _off >= 1.1:
		for i in _starers.size():
			var a := _starers[i]
			var to := _g(Vector2(-70.0, 22.0 + 1.6 * i))
			var by := _g(EVENING[i] + Vector2(3.0, 9.0))
			a.express(&"neutral")
			a.clip(&"trot")
			a.face(by)
			var tw := a.glide([by, to], 6.5)
			tw.step_finished.connect(func(_n: int) -> void:
				if is_instance_valid(a):
					a.face(to))
	if _off > 7.6:
		_send_home()
