extends Node3D
## THE MAYOR COMES FOR TEA (docs/HEIST.md): any morning after the big night, on your own lawn.
##
## She has brought the cake. She sits at a little table before the farmhouse and looks about her, and
## everywhere she looks there is a hedge she does not remember. Behind them are the ponies you brought
## home. They have not had cake for weeks.
## One by one they creep out for a slice. You keep them out of her sight:
##   shoo her back (E), stand in the way (she can not see through you), or pour the Mayor more tea (E at
##   the table): she looks into her cup while it is hot.
## A pony she looks at stands quite still. "What a lovely statue."
## Five statues are one too many: she takes one home with her, for the hall.
##
## If you came home alone there is nopony behind the hedges. She has brought the cake all the same.
##
## heist_board.gd owns it. In the story: heist_night_day, flag heist_tea, var tea_statues.

const Worn := preload("res://world/worn_tag.gd")
const GameProps := preload("res://world/game_props.gd")
const GroundCue := preload("res://world/ground_cue.gd")
const BarkScript := preload("res://ui/bark.gd")
const MayorIntroScript := preload("res://encounters/scenes/mayor_intro.gd")

const FLAG := "heist_tea"
const DAY := "heist_night_day"
## Where the table may stand, by the farmhouse's own door (x east, z south): the first with room for it all.
const SPOTS: Array[Vector2] = [Vector2(-3.5, 14.5), Vector2(-7.0, 13.5), Vector2(1.5, 15.0), Vector2(8.0, 14.0), Vector2(-3.5, 20.0), Vector2(12.0, 6.0)]
const HIDES := 6
const RING := 7.6
## Where she gets to for her slice.
const CAKE := 1.7
const HALF := 0.42
const LONG := 75.0
const CREEP := 1.15
const HOME_PACE := 5.6
const TURN := 1.0
const CUP := 3.4
const AGAIN := 9.0
const REACH := 2.0
## She looks this long at a statue.
const ADMIRES := 2.4
const TOO_MANY := 5
const PAY := 250

enum { OFF, WAIT, BUSY, TEA, DONE }
enum { HID, OUT, BACK, STATUE }

var board: Node3D
var ranch: Node3D
var player: CharacterBody3D
var state := OFF
var at := Vector3.ZERO
var mayor: Npc
var clock := 0.0
var statues := 0
var slices := 0
## Each: id, node, hide (index), where, on (metres out of her hedge), cake (Node3D), next.
var ponies: Array[Dictionary] = []
var seen_: Array[StringName] = []
## Which way she looks, and to where she is turning.
var look := 0.0
var _to := 0.0
var _hold := 0.0
var cup := 0.0
var _pot := 0.0
var _set: Node3D
var _cone: Decal
var _spot: Marker3D
var _praise := 0
var _next_out := 2.5


func setup(board_: Node3D) -> void:
	name = "TeaMorning"
	board = board_
	ranch = board.get("ranch")
	player = board.get("player")


func _story() -> Object:
	return board.call("_story")


func due(phase: int, day: int) -> bool:
	return state == OFF and phase in [0, 1] and bool(_story().call("has_flag", "heist_night")) and not bool(_story().call("has_flag", FLAG)) \
		and day > int(_story().call("get_var", DAY, 0))


func calling() -> bool:
	return state == WAIT


func spot() -> Vector3:
	return at + Vector3(0, 0, 2.6) if state == WAIT else Vector3.INF


func tick(phase: int, day: int) -> void:
	if due(phase, day):
		_lay()
	elif state == WAIT and phase > 1:
		# She goes home for the night, and is back in the morning.
		_strike()
		state = OFF


static func hide_at(i: int) -> Vector2:
	var a := TAU * (float(i) + 0.5) / HIDES
	return Vector2(sin(a), cos(a)) * RING


## Has she got her eye on it? Seen from above: she is at 0, looking along `yaw`; `you` may be in between.
static func sees(yaw: float, p: Vector2, you: Vector2) -> bool:
	var way := Vector2(-sin(yaw), -cos(yaw))
	if absf(way.angle_to(p)) > HALF:
		return false
	var along := you.dot(p.normalized())
	if along > 0.5 and along < p.length() and absf(you.cross(p.normalized())) < 0.75:
		return false
	return true


## How many of them have their minds on cake at once.
static func bold(t: float, there: int) -> int:
	return mini(there, 1 if t < 18.0 else 2 if t < 48.0 else 3)


func _g(p: Vector2) -> Vector3:
	return ranch.call("_ground_point", at + Vector3(p.x, 0, p.y))


# --- the lawn ----------------------------------------------------------------------------------------

func _room_for(c: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.7
	q.shape = ball
	q.exclude = [player.get_rid()]
	var low := INF
	var high := -INF
	for i in HIDES + 1:
		for r: float in ([0.0] if i == HIDES else [RING * 0.5, RING, RING + 1.6]):
			var h := hide_at(i).normalized() * r if i < HIDES else Vector2.ZERO
			var p: Vector3 = ranch.call("_ground_point", c + Vector3(h.x, 0, h.y))
			low = minf(low, p.y)
			high = maxf(high, p.y)
			q.transform = Transform3D(Basis.IDENTITY, p + Vector3(0, 1.0, 0))
			if not space.intersect_shape(q, 1).is_empty():
				return false
	return high - low < 1.2


func _lay() -> void:
	var house := ranch.get_node(^"Buildings/Farmhouse") as Node3D
	var got := false
	for s in SPOTS:
		at = ranch.call("_ground_point", house.global_position + Vector3(s.x, 0, s.y))
		if _room_for(at):
			got = true
			break
	if not got:
		# No room on your lawn: the first place all the same, tomorrow perhaps with more.
		return
	state = WAIT
	statues = 0
	slices = 0
	seen_.clear()
	_set = Node3D.new()
	add_child(_set)
	_put(&"tea_table", Vector2.ZERO)
	_put(&"cake", Vector2(0.35, 0.0), 0.8, 0.9)
	_put(&"tea_chair", Vector2(0, -1.35), 0.0, 1.5)
	mayor = MayorIntroScript.make_mayor(_set, _g(Vector2(0, -1.35)) + Vector3(0, 0.1, 0), null)
	mayor.set_physics_process(false)
	mayor.global_position = _g(Vector2(0, -1.35))
	_mayor_clip(&"sit")
	look = PI
	_face_mayor()
	ponies = []
	var ids: Array = _story().call("get_var", "heist_out", [])
	for i in HIDES:
		var h := _put(&"show_hedge", hide_at(i))
		h.rotation.y = atan2(hide_at(i).x, hide_at(i).y)
		h.position.y += 0.45
		_wall(h)
	_to_come = ids.slice(0, HIDES)
	_bring()


## Behind their hedges one after the other, none before her body is ready: all of them on the spot stopped the morning.
var _to_come: Array = []


func _bring() -> void:
	var on := _set
	while _set == on and not _to_come.is_empty():
		if StageActor.may_stand(StringName(str(_to_come[0]))):
			_one_more()
		else:
			await get_tree().process_frame


func _one_more() -> void:
	var id := str(_to_come.pop_front())
	var i := ponies.size()
	var a := StageActor.spawn(_set, StringName(id), Vector3.ZERO)
	if not _housed(id):
		Worn.put_on(a)
	ponies.append({"id": StringName(id), "node": a, "hide": (i * 2 + i / 3) % HIDES, "where": HID, "on": 0.0, "cake": null, "side": 1.0 if i % 2 == 0 else -1.0})
	_stand(ponies[i])


## Her tag hangs over her own door by now (saved_homes.gd).
func _housed(id: String) -> bool:
	for home: Array in _story().call("get_var", "homes_up", []):
		if home.has(id):
			return true
	return false


func _put(id: StringName, p: Vector2, up := 0.0, s := 1.0) -> Node3D:
	var n := GameProps.make(id)
	_set.add_child(n)
	n.global_position = _g(p) + Vector3(0, up, 0)
	n.scale = Vector3.ONE * s
	return n


func _wall(h: Node3D) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = 1
	b.collision_mask = 0
	var cs := CollisionShape3D.new()
	var x := BoxShape3D.new()
	x.size = Vector3(3.5, 1.6, 0.9)
	cs.shape = x
	b.add_child(cs)
	h.add_child(b)
	b.position.y = 0.4


func _strike() -> void:
	if _set != null:
		_set.queue_free()
	_set = null
	_cone = null
	mayor = null
	ponies = []
	_to_come = []


func _mayor_clip(clip: StringName) -> void:
	var a := mayor.get_animation_player()
	if a != null and a.has_animation(clip):
		a.play(clip, 0.2)


func _face_mayor() -> void:
	var vis := mayor.get_node_or_null(^"Visuals") as Node3D
	mayor.rotation.y = 0.0
	if vis != null:
		vis.rotation.y = look
	mayor.set("_yaw", look)
	if _cone != null:
		_cone.global_rotation = Vector3(0, look, 0)


## Her way: out round the end of her hedge, then straight for the cake.
func path(p: Dictionary, on: float) -> Vector2:
	var h := hide_at(p.hide)
	var out := h.normalized()
	var over: Vector2 = Vector2(out.y, -out.x) * float(p.side)
	var a := h + out * 1.5
	var b := h + out * 0.4 + over * 2.5
	var c := out * CAKE
	var ab := a.distance_to(b)
	if on < ab:
		return a.lerp(b, on / ab)
	return b.lerp(c, clampf((on - ab) / b.distance_to(c), 0.0, 1.0))


func whole(p: Dictionary) -> float:
	var h := hide_at(p.hide)
	var out := h.normalized()
	var b := h + out * 0.4 + Vector2(out.y, -out.x) * float(p.side) * 2.5
	return (h + out * 1.5).distance_to(b) + b.distance_to(out * CAKE)


## So far she is behind her hedge, whoever looks.
const COVER := 2.0


func _stand(p: Dictionary) -> void:
	p.where = HID
	p.on = 0.0
	p.free = false
	var a := p.node as StageActor
	a.global_position = _g(path(p, 0.0))
	a.face(at)
	a.clip(&"idle")
	a.express(&"happy", 0.0)
	if p.cake != null:
		(p.cake as Node3D).queue_free()
		p.cake = null


# --- E ------------------------------------------------------------------------------------------------

func _near_pony(p: Vector3) -> Dictionary:
	for q in ponies:
		if q.where in [OUT, STATUE] and _flat(p).distance_to(_flat(q.node.global_position)) < REACH:
			return q
	return {}


func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x - at.x, p.z - at.z)


func offer(p: Vector3) -> String:
	if state == WAIT and _flat(p).length() < 3.4:
		return "have tea"
	if state != TEA:
		return ""
	if not _near_pony(p).is_empty():
		return "shoo"
	return "more tea" if _pot <= 0.0 and _flat(p).length() < 2.6 else ""


func use() -> bool:
	match offer(player.global_position):
		"have tea":
			_sit_down()
		"shoo":
			var q := _near_pony(player.global_position)
			if q.where == STATUE:
				# Not while she is being admired.
				return true
			_back(q)
		"more tea":
			cup = CUP
			_pot = AGAIN
			_mayor_says("Oh, you are a dear.")
			_steam()
		_:
			return false
	return true


func _mayor_says(text: String) -> void:
	BarkScript.pop(mayor, text, 1.8)


func _steam() -> void:
	for i in 3:
		var s := Sprite3D.new()
		s.texture = GroundCue.picture(&"puff")
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.pixel_size = 0.004
		s.modulate = Color(1, 1, 1, 0.8)
		_set.add_child(s)
		s.global_position = _g(Vector2(0.1 * i - 0.1, -0.6)) + Vector3(0, 1.0, 0)
		var tw := s.create_tween().set_parallel()
		tw.tween_property(s, "position:y", s.position.y + 0.9, 1.6).set_delay(0.3 * i)
		tw.tween_property(s, "modulate:a", 0.0, 1.6).set_delay(0.3 * i)
		tw.chain().tween_callback(s.queue_free)


func _back(q: Dictionary) -> void:
	q.where = BACK
	var a := q.node as StageActor
	a.express(&"oh", 0.1)
	a.clip(&"gallop")


# --- tea ----------------------------------------------------------------------------------------------

func _sit_down() -> void:
	state = BUSY
	var m := mayor.global_position
	var cin := Cinematic.shared(get_tree())
	while not _to_come.is_empty():
		_one_more()
	if ponies.is_empty():
		await _nopony(m, cin)
		return
	var first := _in_the_open()
	var peek: StageActor = first.node
	var h := hide_at(first.hide)
	var end := _g(path(first, 1.9))
	ranch.call("_place_player", _g(Vector2(1.6, 2.4)) + Vector3(0, 0.1, 0), 0.4)
	await cin.play([
		# (Between two hedges, and past the cake on the side it is not.)
		{"from": m + Vector3(-1.7, 2.3, 7.4), "to": m + Vector3(-1.5, 2.0, 6.0), "look": m + Vector3(0.0, 1.0, 0.6), "time": 3.6, "fov": 44.0,
			"call": func() -> void: board.call("_after", 0.7, func() -> void: cin.line("I brought cake!", &"mayor"))},
		{"from": m + Vector3(-1.6, 1.55, 2.6), "look": m + Vector3(0, 1.35, 0), "time": 3.8, "fov": 34.0, "ease": "hold",
			"call": func() -> void:
				MayorIntroScript.wear(mayor, &"happy")
				board.call("_after", 0.5, func() -> void: cin.line("We are a few short this morning.", &"mayor"))},
		# Behind a hedge, somepony has smelled it.
		{"from": _g(h * 0.5 + (path(first, 1.9) - h) * 0.7) + Vector3(0, 1.6, 0), "look": _g(h.lerp(path(first, 1.9), 0.75)) + Vector3(0, 1.15, 0), "time": 3.4, "fov": 40.0,
			"call": func() -> void:
				peek.clip(&"walk")
				peek.glide([end], 2.0).tween_callback(func() -> void:
					peek.face(at)
					peek.clip(&"idle")
					peek.express(&"grin", 0.2))},
	], {"freeze": [player], "host": ranch})
	_stand(first)
	clock = 0.0
	_next_out = 1.5
	_cone = GroundCue.make(Color(1.0, 0.86, 0.4, 0.8), RING + 2.0, 0.9)
	_cone.texture_albedo = GroundCue.beam(HALF)
	_cone.texture_emission = GroundCue.beam(HALF, true)
	_set.add_child(_cone)
	_cone.global_position = _g(Vector2.ZERO)
	state = TEA


## The same tea, and nothing moves.
func _nopony(m: Vector3, cin: Cinematic) -> void:
	ranch.call("_place_player", _g(Vector2(1.6, 2.4)) + Vector3(0, 0.1, 0), 0.4)
	await cin.play([
		{"from": m + Vector3(3.4, 1.9, 7.4), "to": m + Vector3(2.6, 1.7, 6.2), "look": m + Vector3(0.2, 1.0, 0.6), "time": 3.6, "fov": 44.0,
			"call": func() -> void: board.call("_after", 0.7, func() -> void: cin.line("I brought cake!", &"mayor"))},
		{"from": _g(hide_at(0) * 0.45) + Vector3(0, 1.5, 0), "to": _g(hide_at(0) * 0.55) + Vector3(0, 1.4, 0), "look": _g(hide_at(0)) + Vector3(0, 1.0, 0), "time": 3.4, "fov": 40.0, "ease": "linear"},
	], {"freeze": [player], "host": ranch})
	_leaves()


## The one with the most open ground beside her hedge: Lyra peeked out between hers and a house wall, one eye of her.
func _in_the_open() -> Dictionary:
	var best: Dictionary = ponies[0]
	var least := 99
	var space := get_world_3d().direct_space_state
	for p in ponies:
		var out := _g(path(p, 1.9)) + Vector3(0, 1.0, 0)
		var shut := 0
		for k in 12:
			var ray := PhysicsRayQueryParameters3D.create(out, out + Vector3(3.0, 0, 0).rotated(Vector3.UP, TAU * k / 12.0))
			shut += int(not space.intersect_ray(ray).is_empty())
		if shut < least:
			least = shut
			best = p
	return best


func _physics_process(delta: float) -> void:
	if state != TEA:
		return
	clock += delta
	_pot -= delta
	_look_about(delta)
	var you := _flat(player.global_position)
	var out := 0
	for p in ponies:
		out += int(p.where != HID)
		_go(p, delta, you)
	_next_out -= delta
	if clock < LONG - 6.0 and out < bold(clock, ponies.size()) and _next_out <= 0.0:
		var idle := ponies.filter(func(p: Dictionary) -> bool: return p.where == HID)
		if not idle.is_empty():
			# Behind her back, if there is one there.
			idle.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _off(a) > _off(b))
			var p: Dictionary = idle[randi() % mini(2, idle.size())]
			p.where = OUT
			(p.node as StageActor).clip(&"walk")
			_next_out = 1.6
	if clock >= LONG and out == 0:
		_leaves()


func _off(p: Dictionary) -> float:
	return absf(Vector2(-sin(look), -cos(look)).angle_to(hide_at(p.hide)))


func _look_about(delta: float) -> void:
	if cup > 0.0:
		cup -= delta
		_cone.visible = cup <= 0.0
		return
	_cone.visible = true
	if _hold > 0.0:
		_hold -= delta
		if _hold <= 0.0:
			# Somewhere else, and not next to it.
			_to = wrapf(look + (1.0 if randf() < 0.5 else -1.0) * randf_range(1.0, 2.7), -PI, PI)
	else:
		look = rotate_toward(look, _to, TURN * (1.0 + 0.35 * clock / LONG) * delta)
		if absf(angle_difference(look, _to)) < 0.01:
			_hold = randf_range(0.7, 1.7)
	_face_mayor()


func _go(p: Dictionary, delta: float, you: Vector2) -> void:
	var a := p.node as StageActor
	if p.where == HID:
		return
	if p.where == STATUE:
		p.still = float(p.still) - delta
		if p.still <= 0.0:
			# Seen once is seen: the Mayor is looking at something else already.
			p.free = true
			_back(p)
			_to = wrapf(look + (1.0 if randf() < 0.5 else -1.0) * randf_range(1.4, 2.7), -PI, PI)
			_hold = 0.0
		return
	var was := path(p, p.on)
	if p.where == OUT:
		p.on = float(p.on) + CREEP * delta
		if p.on >= whole(p):
			slices += 1
			var c := GameProps.make(&"cake")
			a.add_child(c)
			c.position = Vector3(0, 1.1, 0.1)
			c.scale = Vector3.ONE * 0.45
			p.cake = c
			_back(p)
			a.express(&"grin", 0.1)
	else:
		p.on = float(p.on) - HOME_PACE * delta
		if p.on <= 0.0:
			_stand(p)
			return
	var here := path(p, p.on)
	a.global_position = _g(here)
	if here.distance_to(was) > 0.0005:
		a.rotation.y = lerp_angle(a.rotation.y, atan2(-(here.x - was.x), -(here.y - was.y)), 1.0 - exp(-delta * 9.0))
	if float(p.on) > COVER and not bool(p.get("free", false)) and cup <= 0.0 and sees(look, here, you):
		_statue(p)


func _statue(p: Dictionary) -> void:
	p.where = STATUE
	p.still = ADMIRES
	statues += 1
	seen_.append(p.id)
	var a := p.node as StageActor
	a.clip(&"idle", 0.0)
	if a.anim != null:
		a.anim.speed_scale = 0.0
		a.create_tween().tween_callback(func() -> void: a.anim.speed_scale = 1.0).set_delay(ADMIRES)
	a.express(&"oh", 0.0)
	_to = atan2(-path(p, p.on).x, -path(p, p.on).y)
	look = _to
	_hold = ADMIRES
	_mayor_says(["What a lovely statue.", "Another one! How lifelike.", "Was that one always there?", "You do collect them, dear."][mini(_praise, 3)])
	_praise += 1


func _leaves() -> void:
	state = BUSY
	if _cone != null:
		_cone.visible = false
	var took: StringName = &""
	if statues >= TOO_MANY:
		took = seen_[-1]
	var cin := Cinematic.shared(get_tree())
	var m := mayor.global_position
	var shots: Array = [
		{"from": m + Vector3(-1.7, 1.55, 2.75), "look": m + Vector3(0, 1.35, 0), "time": 4.0, "fov": 34.0, "ease": "hold",
			"call": func() -> void:
				look = PI
				_face_mayor()
				MayorIntroScript.wear(mayor, &"happy")
				board.call("_after", 0.6, func() -> void: cin.line("I'll take one, for the hall." if took != &"" else "Do say if you see them, dear.", &"mayor"))}]
	var a: StageActor
	if took != &"":
		for p in ponies:
			if p.id == took:
				a = p.node
		# On the lawn, still as anything, looking at you.
		shots.append({"time": 4.4, "fov": 34.0, "dof": "look", "ease": "hold",
			"setup": func() -> Dictionary:
				a.global_position = _g(Vector2(3.0, 1.0))
				a.face(player.global_position)
				a.express(&"oh", 0.0)
				var f := a.face_point()
				return {"from": f + (player.global_position - a.global_position).normalized() * 2.5 + Vector3(0.2, 0.1, 0), "look": f}})
		# And then the lawn without her. (She stood beside you afterwards, and walked off home.)
		shots.append({"time": 2.2, "fov": 34.0, "ease": "hold",
			"setup": func() -> Dictionary:
				var f := a.face_point()
				var from := f + (player.global_position - a.global_position).normalized() * 2.5 + Vector3(0.2, 0.1, 0)
				a.visible = false
				mayor.visible = false
				return {"from": from, "look": f}})
	await cin.play(shots, {"freeze": [player], "host": ranch})
	if a != null and is_instance_valid(a):
		a.visible = false
	var s := _story()
	if took != &"":
		var out: Array = s.call("get_var", "heist_out", []).duplicate()
		var gone: Array = s.call("get_var", "heist_gone", []).duplicate()
		out.erase(String(took))
		gone.append(String(took))
		s.call("set_var", "heist_out", out)
		s.call("set_var", "heist_gone", gone)
	else:
		(ranch.get("_economy") as Object).call("grant", PAY)
		ranch.call("_toast", "+%d bits, for the tea" % PAY)
	s.call("set_var", "tea_statues", statues)
	s.call("set_flag", FLAG)
	s.call("set_var", "heist_tea_day", int((ranch.get("_world") as Object).call("cycle_index")))
	state = DONE
	_strike()
	board.call("tea_over")
