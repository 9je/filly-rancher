extends Node3D
## TOO MANY PINKIES (docs/SHOW_MOMENTS.md 6). A story of our own, from Day 14, on the green by your house.
##
## MORNING  Something pink goes by your window. Then it goes by again, the same way. She only looked in the pool, and it
##          looked back, and then it wanted to have FUN. On the green somepony has put up a tent already: FREE FUN, and a sun.
## ROUND    You knock two dozen of them into it (pinkie_play.gd).
## WATCH    Inside there is a wall, just painted, and they are to watch it dry. Those who can't are nothing but air.
## THE WALL The last that is wet is standing up. She turns her head. Then she is dry. Nopony saw it but you.
## CHOICE   You come out with a bunch of twenty-three on strings. A cart of Sunny Acres' has come by, by chance, with a rail
##          for them, and a tag on it for each. There is one tag too many. Tie them on (a very good price), or let go. And one
##          is under the hem of the tent; you can have seen nothing.
## AFTER    The tent is gone from the green. The wall still stands there. Sold: it is pink now, it never dries, and they are in it, bouncing,
##          and they stop and look out at you. Let go: it is only a wall, and one hangs over your chimney, grinning. The one you
##          did not see goes by your window every morning.
## If you sent Pinkie: they came all the same. Whoever is left says so once: that's not her, none of them is. The one who
## could look at the wall to the end is not her either. She stays there, looking at it.
##
## In the story: flags pk_met, pk_in (they are in the tent), pk_held (you have the strings), pk_done, pk_sold, pk_hid,
## pk_seen (what came of it); vars pk_day, pk_stalls (still standing), pk_colors (whose paint it was).

const PlayScript := preload("res://world/pinkie_play.gd")
const Crowd := preload("res://world/pinkie_crowd.gd")
const GameProps := preload("res://world/game_props.gd")
const GroundCue := preload("res://world/ground_cue.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const WorldStateScript := preload("res://systems/world_state.gd")
const RecitalScript := preload("res://world/recital.gd")
const Herd := preload("res://world/herd.gd")
const BarkScript := preload("res://ui/bark.gd")
const CartModel := preload("res://assets/models/company_cart.glb")
const MayorIntroScript := preload("res://encounters/scenes/mayor_intro.gd")

const HER := &"pinkiepie"
const FIRST_DAY := 13
## For letting go: so much, and for each stall that still stands.
const PAY := 100
const STALL := 20
const EACH := 60
## The green, where it all is; and your own front window, seen from the lawn.
const SPOT := Vector2(-72.0, -20.0)
const WINDOW := Vector2(-75.9, -28.4)
## Where somepony says something about it, the green behind her.
const STAND := Vector2(-61.0, -21.4)
const NEAR := 95.0
const FAR := 120.0
const MEET := 19.0
## The cart, the rail in front of it, and where you let go.
const CART := Vector2(-74.5, -8.6)
const RAIL := Vector2(-74.6, -11.6)
const LET_GO := Vector2(-66.4, -21.0)
const OUT := Vector2(-79.0, -22.0)
const PEEK := Vector2(-81.3, -18.0)
const REACH := 2.6
const WALL := Vector2(-86.6, -22.4)
const ROOF_AT := Vector3(-79.4, 16.0, -33.0)
const HOSTS: Array[StringName] = [&"twilight", &"applejack", &"rarity", &"lyra", &"bonbon", &"carrottop", &"minuette"]
const LAVENDER := ["a48fd6", "6f55b8"]

enum { CLOSED, WAIT, BUSY, HOLDING, HOME }

var ranch: Node3D
var player: CharacterBody3D
var ground_fn: Callable
var pay := Callable()
var state := CLOSED
var play: PlayScript
var her: StageActor
var host: StageActor
var mayor: Npc

var _day := -1
var _phase := -1
var _alone := false
var _root: Node3D
var _after_root: Node3D
var _cues: Node3D
var _seen_for := 0.0
var _t := 0.0
var _bunch: Array[Vector3] = []
var _strings: MeshInstance3D
var _string_mesh: ImmediateMesh
var _swing := Vector3.ZERO
var _ring: Decal
var _wall_mat: ShaderMaterial
var _in_wall := 0.0
var _roof_one: Crowd
var _passer: Crowd
var _pass_t := -1.0
var _passed := -1
var _dipped := false
var _bodies: Array[Node] = []


func setup(ranch_: Node3D, player_: CharacterBody3D, ground_: Callable) -> void:
	name = "PinkieDay"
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


func _set_flag(id: String) -> void:
	_story().call("set_flag", id)


func done() -> bool:
	return _flag("pk_done")


func _gone() -> Array:
	return ranch.call("_delivered_named_ids") if ranch.has_method("_delivered_named_ids") else []


func _is_sent(id: StringName) -> bool:
	return StageActor.is_gone(ranch, id)


func sent_off() -> bool:
	return _is_sent(HER)


## Whoever keeps her head today. Nopony you sent.
func host_id() -> StringName:
	for id in HOSTS:
		if not _is_sent(id):
			return id
	return &""


## Whose paint: the last pony you sent, or a stranger's.
func paint_of() -> Array:
	var all: Array = RecitalScript.sent_colors(_story(), _gone())
	all = all.filter(func(c: Array) -> bool: return str(c[0]) != "f8b9d4" and str(c[0]) != str(RecitalScript.COLORS["pinkiepie"][0]))
	return all[-1] if not all.is_empty() else LAVENDER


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


func _flat(at: Vector2) -> float:
	return Vector2(player.global_position.x, player.global_position.z).distance_to(at)


# --- the clock's word, a few times a second ---------------------------------------------------------------------------

func tick(phase: int, day: int) -> void:
	_phase = phase
	_day = day
	if _story() == null or player == null or state == BUSY:
		return
	var far := _flat(SPOT)
	if done():
		if int(_story().call("get_var", "pk_day", day)) < _today() or state == HOME:
			_after(far)
		return
	match state:
		CLOSED:
			if not _open() or far > NEAR:
				return
			var c := Time.get_ticks_usec()
			while not play.ready_green():
				if play.waits or Time.get_ticks_usec() - c > 2500:
					return
			_alone = sent_off()
			_lay()
		WAIT:
			if not _open() or far > FAR:
				_send_home()
			elif play.shown >= PlayScript.MANY and far < MEET and _free() and _cast_ready():
				_begin()
		HOLDING:
			# Night, or she has gone off with them: strings slip.
			if phase == WorldStateScript.Phase.NIGHT or far > FAR:
				_let_go(true)
			elif her == null:
				_bring_her()


func _today() -> int:
	var w: Object = ranch.get("_world")
	return int(w.call("cycle_index")) if w != null else _day


func _cast_ready() -> bool:
	if not _alone and not StageActor.may_stand(HER):
		return false
	return host_id() == &"" or StageActor.may_stand(host_id())


func _lay() -> void:
	state = WAIT
	_t = 0.0
	_new_root()
	# The tent is solid, but for its mouth.
	var c := PlayScript.TENT
	for b: Array in [[Vector2(-3.4, 0), Vector3(0.4, 4.0, 7.6)], [Vector2(0, 3.7), Vector3(7.0, 4.0, 0.4)], [Vector2(0, -3.7), Vector3(7.0, 4.0, 0.4)]]:
		_solid(c + (b[0] as Vector2), b[1])
	for s in PlayScript.STALLS:
		_solid(s[0], Vector3(2.2, 2.4, 1.1))
	if _flag("pk_in"):
		# (Put away in the middle: they are all in there still, and it is not over.)
		play.about(0)
		state = HOLDING
		_hold_them()
		return
	play.about(1)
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
	play.shown = 0
	for n: Variant in [_root, _after_root, her, host, mayor]:
		if is_instance_valid(n):
			(n as Node).queue_free()
	_root = null
	_after_root = null
	_cues = null
	_strings = null
	_ring = null
	_wall_mat = null
	_roof_one = null
	_passer = null
	her = null
	host = null
	mayor = null
	_bunch.clear()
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
			# One. Then the same one again. Then it is not one.
			var n := clampi(int(1.0 + _t * 0.7 + _t * _t * 0.12), 1, PlayScript.MANY)
			if n != play.shown:
				play.shown = n
				play.snd("boing", _g(SPOT, 1.0), -6.0, randf_range(0.9, 1.2))
		HOLDING:
			_float(delta)
		HOME:
			_live(delta)


# --- the film ---------------------------------------------------------------------------------------------------------

func _later(secs: float, f: Callable) -> void:
	var tw := _cues.create_tween()
	tw.tween_interval(secs)
	tw.tween_callback(f)


func say(who: Variant, take: String, text: String) -> void:
	if who is StageActor and is_instance_valid(who):
		(who as StageActor).speak("%s/pinkies_%s" % [(who as StageActor).id, take], text, Cinematic.shared(get_tree()))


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


func _begin() -> void:
	state = BUSY
	_set_flag("pk_met")
	set_process(false)
	while not play.ready_room():
		if DisplayServer.get_name() != "headless":
			await get_tree().process_frame
	if not is_instance_valid(_root):
		return
	if not _alone:
		her = StageActor.spawn(_root, HER, _g(SPOT + Vector2(3.0, 1.0)))
		her.only_one()
		her.visible = false
	if host_id() != &"":
		host = StageActor.spawn(_root, host_id(), _g(SPOT + Vector2(5.0, 3.0)))
		host.only_one()
		host.visible = false
	for b in _bodies:
		if is_instance_valid(b):
			b.queue_free()
	_bodies.clear()
	var shots := _morning()
	shots.append(play.shot_round())
	shots.append_array(_going_in())
	shots.append(play.shot_watch())
	shots.append_array(_dry())
	shots.append_array(_outside())
	await _film(shots, here(), 40.0)
	play.quit_part()
	_set_flag("pk_in")
	_story().call("set_var", "pk_stalls", play.standing)
	_stand_player(_g(OUT), _g(CART))
	state = HOLDING
	_hold_them()


## The same picture of your own window three times.
func _morning() -> Array:
	var win := _g(WINDOW, 1.35)
	var eye := win + Vector3(-1.9, 0.3, 6.2)
	var crowd_at := func(n: int, from: float) -> void:
		play.stare = Vector3.INF
		play.shown = 0
		for i in n:
			_by(win, i, from)
	var h := here()
	var lens := _g(Vector2(-58.4, -21.6), 2.5)
	var shots: Array = [
		{"from": eye, "look": win, "time": 2.6, "fov": 40.0, "ease": "hold", "as_framed": true, "dof_amount": 0.0, "call": func() -> void:
			crowd_at.call(1, 0.7)},
		{"holds": true, "from": eye, "look": win, "time": 1.9, "fov": 40.0, "ease": "hold", "as_framed": true, "dof_amount": 0.0, "call": func() -> void:
			crowd_at.call(2, 0.3)},
		{"holds": true, "from": eye, "look": win, "time": 3.0, "fov": 40.0, "ease": "hold", "as_framed": true, "dof_amount": 0.0, "call": func() -> void:
			crowd_at.call(9, 0.1)},
		# All of them. They stop. They look at you.
		{"from": lens + Vector3(1.6, 1.5, 0), "to": lens, "look": h + Vector3(1.0, 0.9, -1.2), "time": 4.4, "fov": 50.0, "sets": false, "as_framed": true, "dof_amount": 0.0,
			"call": func() -> void:
				_clear_by()
				play.about(PlayScript.MANY)
				play.clear_round(Vector2(-58.6, -21.6), 4.6)
				_later(2.0, func() -> void:
					play.stare = lens
					play.hall("hush", -4.0))
				_later(2.7, func() -> void:
					Cinematic.shared(get_tree()).line("FUN?", HER, 1.3)
					play.hall("fun", -3.0))},
	]
	if her != null:
		shots.append({"time": 3.4, "fov": 38.0, "dof": "look", "sets": false, "from": h, "look": h, "setup": func() -> Dictionary:
				her.visible = true
				her.global_position = _g(STAND)
				her.face(her.global_position + Vector3(1.0, 0, -0.3))
				her.clip(&"idle")
				var f := her.face_point()
				return {"from": f + Vector3(1.9, 0.12, -0.62), "to": f + Vector3(1.7, 0.1, -0.55), "look": f + Vector3(0, 0, -0.18)},
			"call": func() -> void:
				Cinematic.shared(get_tree()).line("")
				her.express(&"worried", 0.1)
				say(her, "pool", "I only LOOKED in the pool!")})
	elif host != null:
		shots.append(_host_says(STAND, Vector3(1.9, 0.12, -0.62), "none", "That's not her. None of them is.", &"sad", 3.6))
	var t := _g(PlayScript.MOUTH)
	shots.append({"from": t + Vector3(6.6, 1.3, 2.4), "to": t + Vector3(5.6, 1.7, 1.8), "look": t + Vector3(-1.6, 2.9, 0), "time": 3.0, "fov": 50.0, "sets": false, "as_framed": true, "dof_amount": 0.0,
		"call": func() -> void:
			Cinematic.shared(get_tree()).line("")
			play.stare = Vector3.INF
			play.clear_round(Vector2(-78.6, -21.4), 4.4)
			if her != null:
				her.visible = false
			play.hall("acres", -9.0)})
	return shots


func _host_says(at: Vector2, off: Vector3, take: String, text: String, face: StringName, secs: float) -> Dictionary:
	return {"time": secs, "fov": 38.0, "dof": "look", "sets": false, "from": _g(at), "look": _g(at), "setup": func() -> Dictionary:
			host.visible = true
			host.global_position = _g(at)
			host.face(host.global_position + off * Vector3(1, 0, 1))
			host.clip(&"idle")
			var f := host.face_point()
			return {"from": f + off, "to": f + off * 0.9, "look": f},
		"call": func() -> void:
			Cinematic.shared(get_tree()).line("")
			host.express(face, 0.1)
			say(host, take, text)}


## Past the window, bouncing, left to right (a crowd of their own: they are not on the green yet).
var _goers: Array[Dictionary] = []
var _by_tw: Tween
func _by(win: Vector3, i: int, wait: float) -> void:
	if not is_instance_valid(_passer):
		_passer = Crowd.new()
		_root.add_child(_passer)
		_passer.global_position = win
	if i == 0:
		_goers.clear()
	_goers.append({"wait": wait + 0.23 * i, "z": 1.1 + 0.55 * (i % 3), "up": 0.0, "rung": 0})
	if i > 0:
		return
	# One turn a frame for all of them, as long as the shot.
	if _by_tw != null:
		_by_tw.kill()
	_by_tw = _passer.create_tween()
	_by_tw.tween_method(func(k: float) -> void:
		if _passer == null:
			return
		var now := k * 4.0
		_passer.begin()
		for g: Dictionary in _goers:
			var u: float = (now - float(g.wait)) / 1.55
			if u < 0.0 or u > 1.0:
				continue
			var hop := fposmod(u * 3.0, 1.0)
			if int(u * 3.0) >= int(g.rung):
				g.rung = int(u * 3.0) + 1
				play.snd("boing", win, -3.0, 0.95 + 0.07 * (_goers.find(g) % 5))
			var at := Vector3(lerpf(-5.2, 5.2, u), 0, float(g.z))
			at.y = _g(Vector2(win.x + at.x, win.z + at.z)).y - win.y + 4.0 * 1.25 * hop * (1.0 - hop)
			_passer.put(&"up" if hop < 0.6 else &"down", Crowd.stand(at, -PI * 0.5, 0.2 * (1.0 - smoothstep(0.0, 0.12, hop))))
		_passer.done(), 0.0, 1.0, 4.0)


func _clear_by() -> void:
	_goers.clear()
	if is_instance_valid(_passer):
		_passer.queue_free()
	_passer = null


func _going_in() -> Array:
	var r := PlayScript.ROOM_AT
	var c := paint_of()
	var shots: Array = [
		# From behind them all: two dozen pink heads, and a wall.
		{"from": r + Vector3(0.6, 3.6, 3.95), "to": r + Vector3(0.35, 3.45, 3.6), "look": r + Vector3(0, 1.6, -4.4), "time": 3.4, "fov": 60.0, "sets": false, "as_framed": true, "with_you": true, "dof_amount": 0.0,
			"call": func() -> void:
				play.quit_part()
				Cinematic.shared(get_tree()).line("")
				player.visible = false
				play.paint.set_shader_parameter(&"paint", Color(str(c[0])))
				play.paint.set_shader_parameter(&"wet", 1.0)
				for n in play.room.get_children():
					if String(n.name).begins_with("Tin") or n.name == &"Brush":
						GameProps.tint(n.get_node(^"Paint"), Color(str(c[0])))
				Cinematic.shared(get_tree()).line("")
				play.sit_down(&"up")
				play.mode = PlayScript.NONE
				_later(0.9, func() -> void: play.sit_down(&"sit"))
				_later(0.95, func() -> void: play.hall("hush", -6.0))
				if host != null:
					host.visible = true
					host.global_position = r + Vector3(-3.4, 0.44, -4.4)
					host.face(r + Vector3(0, 0, 4.0))},
	]
	if host != null:
		shots.append({"time": 3.6, "fov": 40.0, "dof": "look", "sets": false, "from": r, "look": r, "setup": func() -> Dictionary:
				var f := host.face_point()
				host.face(f + Vector3(0.9, 0, 2.1))
				f = host.face_point()
				return {"from": f + Vector3(0.95, 0.05, 2.2), "to": f + Vector3(0.85, 0.05, 2.0), "look": f + Vector3(0.35, 0.02, 0)},
			"call": func() -> void:
				host.express(&"smug", 0.1)
				say(host, "test", "Now. Everypony watch it DRY.")})
	# The horror of it.
	shots.append({"from": r + Vector3(0.5, 1.9, -2.9), "to": r + Vector3(0.4, 1.9, -2.5), "look": r + Vector3(0, 1.62, 1.0), "time": 2.4, "fov": 48.0, "sets": false, "as_framed": true, "with_you": true, "dof_amount": 0.0,
		"call": func() -> void:
			if host != null:
				host.visible = false
			Cinematic.shared(get_tree()).line("")
			play.sit_down(&"what")
			play.sit_down(&"sit_tense")
			play.hall("aww", -3.0)})
	# Whose it is. It drips.
	shots.append({"from": r + Vector3(2.0, 0.95, -2.7), "to": r + Vector3(2.3, 0.85, -3.0), "look": r + Vector3(2.75, 0.66, -4.2), "time": 2.3, "fov": 38.0, "sets": false, "as_framed": true, "with_you": true, "dof_amount": 0.0,
		"call": func() -> void:
			play.sit_down(&"sit")
			play.hall("drip", -4.0)})
	return shots


func _show_in_wall(k: float, frame := 8.0) -> void:
	var look: Array = Herd.look(paint_of())
	var w: Array[Vector4] = []
	var a: Array[Vector4] = []
	w.append(Vector4(2.75, 0.18, 2.35, k))
	a.append(Vector4(frame, float(look[2]), 1.0, 0.0))
	play.paint.set_shader_parameter(&"who", w)
	play.paint.set_shader_parameter(&"what", a)
	play.paint.set_shader_parameter(&"many", 1)


func _dry() -> Array:
	var r := PlayScript.ROOM_AT
	var one := r + play.seat_at(0, 3)
	return [
		# The one who could.
		{"from": one + Vector3(0.7, 1.9, -3.4), "to": one + Vector3(0.45, 1.75, -2.5), "look": one + Vector3(0, 1.62, 0), "time": 3.4, "fov": 42.0, "sets": false, "as_framed": true, "with_you": true, "dof_amount": 0.0,
			"call": func() -> void:
				play.quit_part()
				Cinematic.shared(get_tree()).line("")
				if play.last_one() != null:
					for c in play._all:
						if c != play.last_one():
							c.air = maxf(c.air, 3.0)
							if c.roof == Vector3.ZERO:
								c.roof = Vector3(randf_range(-5, 5), 3.6, randf_range(1.5, 5.0))
					play.last_one().pose = &"sit" if her == null else &"sit_tense"
					play.draw_room()
				if her != null:
					_later(1.2, func() -> void:
						Cinematic.shared(get_tree()).line("Can I blink now?", HER)
						BarkScript.narrate(Cinematic.shared(get_tree()), HER, "Can I blink now?"))},
		# What she is looking at.
		{"from": r + Vector3(0.3, 1.9, 0.0), "to": r + Vector3(0.0, 2.0, -1.6), "look": r + Vector3(0, 2.1, -4.9), "time": 6.8, "fov": 46.0, "sets": false, "as_framed": true, "with_you": true, "dof_amount": 0.0,
			"call": func() -> void:
				Cinematic.shared(get_tree()).line("")
				play.hall("dry", -3.0)
				_show_in_wall(1.0)
				var tw := _cues.create_tween()
				tw.tween_method(func(k: float) -> void: play.paint.set_shader_parameter(&"wet", k), 0.5, 0.0, 2.6)
				tw.tween_interval(0.5)
				for k in 3:
					tw.tween_callback(_show_in_wall.bind(1.0, 9.0 + k))
					tw.tween_interval(0.14)
				tw.tween_interval(1.2)
				tw.tween_method(func(k: float) -> void: _show_in_wall(k, 11.0), 1.0, 0.0, 1.0)},
	]


func _outside() -> Array:
	var c := _g(CART)
	var rail := _g(RAIL)
	return [
		{"from": c + Vector3(3.9, 1.5, -7.6), "to": c + Vector3(3.3, 1.7, -6.9), "look": c + Vector3(-0.4, 1.7, 0), "time": 3.4, "fov": 50.0, "sets": false, "as_framed": true, "dof_amount": 0.0,
			"call": func() -> void:
				Cinematic.shared(get_tree()).line("")
				_cart_comes()
				if play._cannon != null:
					play._cannon.visible = false
				play.hall("acres", -7.0)},
		{"time": 3.4, "fov": 38.0, "dof": "look", "sets": false, "from": c, "look": c, "setup": func() -> Dictionary:
				var f := mayor.global_position + Vector3(0, 1.45, 0)
				return {"from": f + Vector3(0.7, 0.05, -2.5), "to": f + Vector3(0.6, 0.05, -2.3), "look": f},
			"call": func() -> void:
				var cin := Cinematic.shared(get_tree())
				MayorIntroScript.wear(mayor, &"happy")
				_later(0.25, func() -> void:
					BarkScript.narrate(cin, &"mayor", "Extras! We are always glad of extras.")
					cin.line("Extras! We are always glad of extras.", &"mayor"))},
		# A tag for each. Then one more.
		{"from": rail + Vector3(-1.5, 1.0, -1.7), "to": rail + Vector3(1.38, 0.97, -1.5), "look": rail + Vector3(-1.4, 0.93, 0), "look_to": rail + Vector3(1.4, 0.93, 0), "time": 5.4, "fov": 25.0, "sets": false,
			"as_framed": true, "dof_amount": 0.0, "call": func() -> void:
				Cinematic.shared(get_tree()).line("")
				_later(3.6, func() -> void: play.hall("low", -9.0))},
	]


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


# --- the strings ----------------------------------------------------------------------------------------------------------

func _put(id: StringName, at: Vector3, yaw := 0.0, size := 1.0) -> Node3D:
	var n := GameProps.make(id)
	_root.add_child(n)
	n.global_position = at
	n.rotation.y = yaw
	n.scale = Vector3.ONE * size
	return n


## Their cart, the rail with its tags, and the Mayor, who was only passing.
var _cart: Node3D
var _rail: Node3D
func _cart_comes() -> void:
	if is_instance_valid(_cart):
		return
	_cart = CartModel.instantiate() as Node3D
	ToonStyler.style(_cart, &"prop", {})
	_root.add_child(_cart)
	_cart.global_position = _g(CART)
	_cart.rotation.y = PI
	_rail = _put(&"pk_rail", _g(RAIL), PI)
	for i in 24:
		var tag := GameProps.make(&"pk_tag")
		_rail.add_child(tag)
		var no := Label3D.new()
		no.text = str(i + 1)
		no.font_size = 48
		no.pixel_size = 0.0021
		no.modulate = Color(0.45, 0.22, 0.12, 0.55 if i == 23 and _alone else 1.0)
		no.outline_size = 0
		tag.add_child(no)
		no.position = Vector3(0, -0.3, 0.032)
		# (Hers is not as new as the rest.)
		var last := i == 23
		GameProps.tint(tag, (Color("e3cdd6") if _alone else Color("ffd3e4")) if last else Color("fff4e0"))
		tag.position = Vector3(1.5 - 0.122 * i - (0.13 if last else 0.0), 1.12, 0.04 + 0.015 * (i % 2))
		tag.rotation = Vector3(0, 0.2 * sin(i * 2.1), 0.1 * sin(i * 1.7))
		tag.scale = Vector3.ONE * 0.64
	mayor = MayorIntroScript.make_mayor(_root, _g(CART + Vector2(2.9, -2.4)), null)
	mayor.set_physics_process(false)
	mayor.set_meta(&"in_scene", true)
	mayor.global_position = _g(CART + Vector2(2.9, -2.4))
	var v := mayor.get_node_or_null(^"Visuals") as Node3D
	if v != null:
		mayor.rotation.y = 0.0
		v.rotation.y = 0.0


## The real one, by the tent while you hold the rest. (After a load her files are still being read:
## the ticks ask again.)
func _bring_her() -> void:
	if her == null and not _alone and StageActor.may_stand(HER):
		her = StageActor.spawn(_root, HER, _g(OUT))
		her.only_one()
	if her != null:
		her.visible = true
		her.global_position = _g(OUT + Vector2(2.2, -2.6))
		her.face(player.global_position)
		her.clip(&"idle")
		her.express(&"happy")


func _hold_them() -> void:
	_cart_comes()
	if not play.ready_green():
		# (A save from the middle of it: the next tick has it.)
		state = CLOSED
		return
	play.quit_part()
	if play.crowd != null:
		play.crowd.begin()
		play.crowd.done()
	if host != null:
		host.queue_free()
		host = null
	_bring_her()
	for c in [PlayScript.TENT]:
		for b: Array in [[Vector2(-3.4, 0), Vector3(0.4, 4.0, 7.6)], [Vector2(0, 3.7), Vector3(7.0, 4.0, 0.4)], [Vector2(0, -3.7), Vector3(7.0, 4.0, 0.4)], [Vector2(3.4, 0), Vector3(0.4, 4.0, 3.6)]]:
			_solid(c + (b[0] as Vector2), b[1])
	_solid(CART, Vector3(3.2, 2.0, 1.8))
	_solid(RAIL, Vector3(3.6, 1.4, 0.3))
	_bunch.clear()
	for i in 23:
		var a := i * 2.39996
		var r := 0.62 * sqrt(float(i))
		_bunch.append(Vector3(cos(a) * r, 3.1 + 1.3 * cos(r * 0.62) + 0.35 * sin(i * 3.1), sin(a) * r))
	_strings = MeshInstance3D.new()
	_string_mesh = ImmediateMesh.new()
	_strings.mesh = _string_mesh
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.99, 0.97, 0.92)
	_strings.material_override = m
	_strings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(_strings)
	_ring = GroundCue.make(Color(0.55, 0.85, 1.0), 1.5, 1.8)
	_root.add_child(_ring)
	_ring.global_position = _g(LET_GO)
	_swing = Vector3.ZERO
	_was_at = player.global_position
	_set_flag("pk_held")
	if not _flag("pk_hid"):
		_hem()
	set_process(true)
	_float(0.0)


var _was_at := Vector3.ZERO
## A bunch of her, over your head, a step behind you.
func _float(delta: float) -> void:
	if play.crowd == null or Cinematic.is_playing():
		return
	var at := player.global_position
	var v := (at - _was_at) / maxf(delta, 0.001) if delta > 0.0 else Vector3.ZERO
	_was_at = at
	_swing = _swing.lerp((-v * Vector3(1, 0, 1) * 0.16).limit_length(1.6), 1.0 - exp(-2.4 * delta))
	draw_bunch(at, _hoof(), 1.0)


func _hoof() -> Vector3:
	var vis := player.get_node_or_null(^"Visuals") as Node3D
	var f := -(vis.global_basis.z if vis != null else player.global_basis.z)
	return player.global_position + Vector3(0, 1.3, 0) + f * 0.55


## All twenty-three, about `at`, their strings to `hold` (or loose: Vector3.INF).
func draw_bunch(at: Vector3, hold: Vector3, size: float, fewer := 23) -> void:
	var crowd := play.crowd
	crowd.global_position = at
	crowd.begin()
	_string_mesh.clear_surfaces()
	var right := Vector3.RIGHT
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		right = cam.global_basis.x
	_string_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in fewer:
		var b := _bunch[i]
		var p := b + _swing * (b.y * 0.32) + Vector3(0.10 * sin(_t * 1.1 + i), 0.08 * sin(_t * 1.6 + i * 2.0), 0.10 * cos(_t * 0.9 + i))
		crowd.put(&"round" if i % 3 else &"round_shut", Crowd.stand(p, 0.7 * sin(_t * 0.4 + i) + i, 0.0, 0.0, 0.1 * sin(_t * 1.3 + i), 0.6 * size))
		var top := at + p + Vector3(0, 0.06, 0)
		var foot := hold if hold != Vector3.INF else top - Vector3(0.1 * sin(_t * 3.0 + i), 1.3, 0.1)
		var w := right * 0.013
		for q: Vector3 in [top - w, top + w, foot + w, top - w, foot + w, foot - w]:
			_string_mesh.surface_add_vertex(q)
	_string_mesh.surface_end()
	_strings.global_transform = Transform3D.IDENTITY
	crowd.done()


## What E does here, or "".
func offer(from: Vector3) -> String:
	if Cinematic.is_playing():
		return ""
	var p := Vector2(from.x, from.z)
	if state == HOLDING:
		if not _flag("pk_hid") and _under != null and is_instance_valid(_under) and p.distance_to(PEEK) < REACH:
			return "see nothing"
		if p.distance_to(RAIL) < REACH + 0.6:
			return "tie them on, %d bits" % (EACH * 23)
		if p.distance_to(LET_GO) < REACH:
			return "let go"
	return ""


func use() -> bool:
	match offer(player.global_position):
		"":
			return false
		"see nothing":
			_set_flag("pk_hid")
			play.snd("giggle", _g(PEEK, 0.8), 0.0)
			_under.queue_free()
			_under = null
		"let go":
			_let_go(false)
		_:
			_sell()
	return true


var _under: Crowd
func _hem() -> void:
	_under = Crowd.new()
	_root.add_child(_under)
	_under.global_position = _g(PEEK)
	_under.begin()
	_under.put(&"sit_tense", Crowd.stand(Vector3(0, -0.35, 0), -2.2))
	_under.done()


func _over() -> void:
	_set_flag("pk_done")
	_story().call("set_var", "pk_day", _today())
	_story().call("set_var", "pk_colors", paint_of())
	if is_instance_valid(_ring):
		_ring.queue_free()
	set_process(false)


func _sell() -> void:
	state = BUSY
	set_process(false)
	_set_flag("pk_sold")
	_over()
	var bits := EACH * 23
	_story().call("owe", "pinkie", bits)
	if str(_story().call("get_var", "reveal_route", "")) == "steward":
		_story().call("set_var", "gray_sent", int(_story().call("get_var", "gray_sent", 0)) + 1)
	var c := _g(CART)
	var rail := _g(RAIL)
	var tied := Vector3(rail.x, rail.y, rail.z)
	var shots: Array = [
		{"from": rail + Vector3(5.2, 2.2, -5.4), "to": rail + Vector3(4.4, 2.0, -4.8), "look": rail + Vector3(0, 2.9, 0), "time": 3.0, "fov": 58.0, "sets": false, "as_framed": true, "dof_amount": 0.0,
			"call": func() -> void:
				_swing = Vector3.ZERO
				_drift(3.0, func(k: float) -> void: draw_bunch(tied, rail + Vector3(0, 1.15, 0), 1.0 + 0.0 * k))
				play.snd("tie", rail + Vector3(0, 1, 0), 0.0)
				Cinematic.shared(get_tree()).line("")},
		# Off they go, and not one of them minds. All of them look back.
		{"from": c + Vector3(4.4, 1.5, -5.8), "to": c + Vector3(4.4, 1.9, -5.8), "look": c + Vector3(-1.0, 3.4, 0.0), "look_to": c + Vector3(-9.0, 3.4, 6.0), "time": 5.0, "fov": 48.0, "sets": false, "as_framed": true, "dof_amount": 0.0,
			"call": func() -> void:
				if is_instance_valid(mayor):
					mayor.visible = false
				play.snd("cart", c, -2.0)
				_drift(5.0, func(k: float) -> void:
					var e := k * k
					var way := Vector3(-10.0, 0, 7.0)
					var at := _g(CART + Vector2(way.x, way.z) * e)
					if is_instance_valid(_cart):
						_cart.global_position = at + Vector3(0, 0.03 * sin(k * 60.0), 0)
						_cart.rotation.y = PI + atan2(way.z, -way.x) * smoothstep(0.0, 0.2, k)
					_stare_back(at, k))
				_later(1.6, func() -> void:
					Cinematic.shared(get_tree()).line("FUN?", HER, 1.1)
					play.hall("fun", -8.0))},
		# The back of the house. Nothing happens. Twenty-three times.
		{"from": Vector3(-80.2, c.y + 2.4, 7.0), "to": Vector3(-80.6, c.y + 2.6, 6.6), "look": Vector3(-88.0, c.y + 5.6, -1.0), "time": 6.0, "fov": 48.0, "sets": false, "as_framed": true, "dof_amount": 0.0,
			"call": func() -> void:
				Cinematic.shared(get_tree()).line("")
				play.crowd.begin()
				play.crowd.done()
				_string_mesh.clear_surfaces()
				if is_instance_valid(_cart):
					_cart.visible = false
				play.hall("pops", -5.0)},
	]
	await _film(shots, here(), 40.0)
	if pay.is_valid():
		pay.call(bits)
	_story().call("owe", "pinkie", 0)
	_send_home()


## Tied to the cart, facing whoever stands behind.
func _stare_back(at: Vector3, k: float) -> void:
	var crowd := play.crowd
	draw_bunch(at, at + Vector3(0, 1.2, 0), 1.0)
	crowd.begin()
	var cam := get_viewport().get_camera_3d()
	for i in 23:
		var b := _bunch[i] + Vector3(0.08 * sin(_t + i), 0.06 * sin(k * 20.0 + i), 0)
		var d := (cam.global_position if cam != null else at + Vector3(5, 0, -5)) - (at + b)
		var turn := smoothstep(0.18, 0.3, k)
		crowd.put(&"round", Crowd.stand(b, lerp_angle(float(i), atan2(-d.x, -d.z), turn), 0.0, 0.0, 0.0, 0.6))
	crowd.done()


func _drift(secs: float, f: Callable) -> void:
	_cues.create_tween().tween_method(func(k: float) -> void:
		_t += get_process_delta_time()
		f.call(k), 0.0, 1.0, secs)


## `quiet`: the night did it, or the distance; nopony makes a film of it.
func _let_go(quiet: bool) -> void:
	state = BUSY
	set_process(false)
	_over()
	if not quiet:
		var kept := PAY + STALL * int(_story().call("get_var", "pk_stalls", 0))
		_story().call("owe", "pinkie", kept)
		var at := _g(LET_GO)
		var popped := {}
		var shots: Array = [
			{"from": at + Vector3(4.6, 0.8, 4.4), "to": at + Vector3(5.4, 0.7, 5.2), "look": at + Vector3(0, 4.2, 0), "look_to": at + Vector3(-2.0, 13.0, -2.0), "time": 5.2, "fov": 60.0, "sets": false, "as_framed": true, "dof_amount": 0.0,
				"with_you": true, "call": func() -> void:
					_stand_player(at, at + Vector3(4, 0, 4))
					# (Nothing over the lens but sky.)
					for s in play._stalls:
						(s.n as Node3D).visible = false
					play.hall("whee_all", -3.0)
					_drift(9.0, func(k: float) -> void: _rise(at, k * 9.0, popped))},
			{"from": at + Vector3(-3.4, 1.2, 2.2), "to": at + Vector3(-3.7, 1.3, 2.4), "look": at + Vector3(-1.0, 13.5, -5.0), "time": 3.8, "fov": 60.0, "sets": false, "as_framed": true, "dof_amount": 0.0},
		]
		if her != null:
			shots.append({"time": 3.0, "fov": 40.0, "dof": "look", "sets": false, "from": at, "look": at, "setup": func() -> Dictionary:
					her.global_position = _g(LET_GO + Vector2(-2.2, 1.4))
					her.face(her.global_position + Vector3(1.4, 0, 2.0))
					var f := her.face_point()
					return {"from": f + Vector3(1.3, -0.15, 1.9), "look": f + Vector3(0, 0.08, 0)},
				"call": func() -> void:
					her.express(&"happy", 0.1)
					say(her, "bye", "Bye, me!")})
		await _film(shots, here(), 40.0, true)
		if pay.is_valid():
			pay.call(kept)
		_story().call("owe", "pinkie", 0)
	_send_home()


## Up, and apart, and one after another they are only a pop and some paper.
func _rise(at: Vector3, secs: float, popped: Dictionary) -> void:
	var crowd := play.crowd
	if crowd == null or not is_instance_valid(crowd):
		return
	crowd.global_position = at
	crowd.begin()
	_string_mesh.clear_surfaces()
	for i in 23:
		var ends := 3.4 + 0.22 * i
		var b := _bunch[i]
		var up := 0.5 * secs * secs * 0.42 + 0.6 * secs
		var p := Vector3(b.x * (1.0 + secs * 0.24), b.y + up * (0.8 + 0.4 * fposmod(i * 0.37, 1.0)), b.z * (1.0 + secs * 0.24)) + Vector3(-0.4, 0, -0.5) * secs
		if secs > ends:
			if not popped.has(i):
				popped[i] = true
				play.snd("pop", at + p, 2.0, 0.9 + 0.02 * i)
				if play._smash != null and is_instance_valid(play._smash):
					play._smash.burst(&"paper", at + p, 5, Vector3(0, 1.5, 0), 3.0, 1.2, 0.3)
			continue
		crowd.put(&"round_shut" if i % 2 else &"round", Crowd.stand(p, i + secs * 0.6, 0.0, 0.3 * sin(secs * 2.0 + i), 0.0, 0.6 + 0.12 * smoothstep(ends - 0.3, ends, secs)), false)
	crowd.done()


# --- what came of it --------------------------------------------------------------------------------------------------------

func _after(far: float) -> void:
	var by_wall := _flat(WALL)
	if state == CLOSED:
		if minf(far, by_wall) < NEAR and _phase != WorldStateScript.Phase.NIGHT and Crowd.ready_up(self) and play._hear():
			_lay_after()
	elif state == HOME:
		if minf(far, by_wall) > FAR:
			_send_home()
			return
		if _flag("pk_hid") and _passed != _today() and _phase in [WorldStateScript.Phase.DAWN, WorldStateScript.Phase.DAY] and _flat(WINDOW) < 24.0 and _free():
			_passed = _today()
			_pass_t = 0.0
		if not _flag("pk_seen") and _pass_t < 0.0 and by_wall < 9.5 and (sent_off() or StageActor.may_stand(HER)) and _phase != WorldStateScript.Phase.NIGHT and _free():
			_see()


func _lay_after() -> void:
	state = HOME
	_t = 0.0
	_new_root()
	var sold := _flag("pk_sold")
	var c: Array = _story().call("get_var", "pk_colors", LAVENDER)
	var w := _put(&"pk_wall", _g(WALL), PI * 0.5)
	_solid(WALL, Vector3(0.6, 3.3, 5.7))
	_wall_mat = PlayScript.sheet(w)
	_wall_mat.set_shader_parameter(&"paint", Color("f58ab8") if sold else Color(str(c[0])))
	_wall_mat.set_shader_parameter(&"wet", 0.0)
	_wall_mat.set_shader_parameter(&"own", 0.6 if sold else 0.25)
	for i in 3 if sold else 1:
		var tin := _put(&"pk_tin", _g(WALL + Vector2(0.9 + 0.1 * i, 1.6 + 0.5 * i)), PI * 0.5 + 0.3 * (i - 1), 1.1)
		GameProps.tint(tin.get_node(^"Paint"), Color("f58ab8") if sold else Color(str(c[0])))
	if not sold:
		# One came down where you would see it.
		_roof_one = Crowd.new()
		_root.add_child(_roof_one)
		_roof_one.global_position = ROOF_AT
	if sent_off():
		# She is still looking at it.
		var s := Crowd.new()
		_root.add_child(s)
		s.global_position = _g(WALL + Vector2(3.4, -0.2))
		s.begin()
		s.put(&"sit", Crowd.stand(Vector3.ZERO, PI * 0.5))
		s.done()
	set_process(true)


## Near the wall something is; and over your roof; and past your window.
func _live(delta: float) -> void:
	if is_instance_valid(_roof_one):
		_roof_one.begin()
		_roof_one.put(&"round", Crowd.stand(Vector3(0.25 * sin(_t * 0.6), 0.12 * sin(_t * 1.1), 0), PI + 0.5 * sin(_t * 0.3), 0.0, -0.15, 0.08 * sin(_t * 0.8), 0.8))
		_roof_one.done()
	if _pass_t >= 0.0:
		_go_past(delta)
	if _wall_mat == null or not _flag("pk_sold"):
		return
	var near := _flat(WALL)
	if near > 26.0:
		if _in_wall > 0.0:
			_in_wall = 0.0
			_wall_mat.set_shader_parameter(&"many", 0)
		return
	_in_wall += delta * (1.0 if near > 6.0 or _looked > 2.2 else 0.0)
	# From close by they stop, and turn their heads. Then they have had enough of you.
	_looked = _looked + delta if near < 6.0 else 0.0
	var who: Array[Vector4] = []
	var what: Array[Vector4] = []
	for i in 5:
		var x := fposmod(_in_wall * 1.5 + i * 1.37, 6.8) - 0.85
		var hop := absf(sin(_in_wall * 5.0 + i))
		var still := near < 6.0 and _looked < 2.2
		var f := 8.0 + clampf(floorf((_looked - 0.4) * 8.0), 0.0, 3.0) if still else float(int(_in_wall * 11.0 + i) % 8)
		who.append(Vector4(x, 0.12 + (0.0 if still else 0.35 * hop), 1.45, smoothstep(0.0, 1.0, _in_wall + 0.2)))
		what.append(Vector4(f, 26.0, 1.0, 0.0))
	_wall_mat.set_shader_parameter(&"who", who)
	_wall_mat.set_shader_parameter(&"what", what)
	_wall_mat.set_shader_parameter(&"many", 5)


var _looked := 0.0


## One of her, past your window, every morning.
func _go_past(delta: float) -> void:
	if not is_instance_valid(_passer):
		_passer = Crowd.new()
		_root.add_child(_passer)
		_passer.global_position = _g(WINDOW)
	var was := _pass_t
	_pass_t += delta
	var u := _pass_t / 3.6
	_passer.begin()
	if u < 1.0:
		var hop := fposmod(u * 7.0, 1.0)
		if int(u * 7.0) != int(was / 3.6 * 7.0) or was == 0.0:
			play.snd("boing", _g(WINDOW, 1.0), 2.0, 1.1)
		var at := Vector2(lerpf(-9.0, 13.0, u), 1.6)
		_passer.put(&"up" if hop < 0.6 else &"down", Crowd.stand(_g(WINDOW + at, 4.4 * hop * (1.0 - hop)) - _passer.global_position, -PI * 0.5, 0.2 * (1.0 - smoothstep(0.0, 0.12, hop))))
	else:
		_pass_t = -1.0
	_passer.done()


func _see() -> void:
	state = BUSY
	var w := _g(WALL)
	var sold := _flag("pk_sold")
	var cast := not sent_off() and StageActor.may_stand(HER)
	if cast:
		her = StageActor.spawn(_root, HER, _g(WALL + Vector2(3.2, 2.4)))
		her.only_one()
		her.face(w)
	_looked = 0.0
	var shots: Array = [
		{"from": w + Vector3(8.4, 1.9, 3.6), "to": w + Vector3(7.0, 1.8, 2.6), "look": w + Vector3(0, 1.6, 0), "time": 4.2, "fov": 48.0, "sets": false, "as_framed": true, "dof_amount": 0.0, "call": func() -> void:
			play.hall("low" if sold else "hush", -8.0)}]
	if cast:
		shots.append({"time": 3.4, "fov": 38.0, "dof": "look", "sets": false, "from": w, "look": w, "setup": func() -> Dictionary:
				her.face(her.global_position + Vector3(2.0, 0, 0.9))
				var f := her.face_point()
				return {"from": f + Vector3(2.2, 0.08, 0.7), "look": f + Vector3(0, 0.02, -0.25)},
			"call": func() -> void:
				her.express(&"worried" if sold else &"happy", 0.1)
				say(her, "pink" if sold else "up", "That is a REALLY good pink." if sold else "One of me is stuck on your roof!")})
	if not sold:
		shots.append({"from": ROOF_AT + Vector3(3.6, -1.2, 7.4), "to": ROOF_AT + Vector3(3.0, -1.0, 6.4), "look": ROOF_AT + Vector3(0, 0.7, 0), "time": 3.0, "fov": 46.0, "sets": false, "as_framed": true, "dof_amount": 0.0})
	set_process(true)
	state = HOME
	await _film(shots, w, 14.0)
	_set_flag("pk_seen")
	if is_instance_valid(her):
		her.queue_free()
	her = null
