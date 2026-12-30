extends Node3D
## THE CAKE (docs/HEIST.md): Pinkie's job. Broad day, on the lawn right in front of Sunny Acres.
##
## The guards have never been asked to a party. So there is going to be one, and it needs a cake too big to
## leave any of. Layers swing over on balloons: let go (E) when one is over the last. What hangs over the
## edge falls off, so the next is only as wide as what stayed. Dead on three times in a row and it grows
## back a slice. Nine layers, and a cherry. How much cake there is decides how many of them come out for it.
##   If you sent Pinkie, her balloons are still tied to the cart. The layers are smaller, and in a hurry.
## Pinkie never forgets sprinkles. There is a jar of them, with a sun on it. She looks at the color, and does.
##
## heist_board.gd owns it. The day after the board goes up, by daylight.

const GameProps := preload("res://world/game_props.gd")
const BarkScript := preload("res://ui/bark.gd")
const Visuals := preload("res://actors/pony/pony_visuals.gd")
const CabinetScript := preload("res://world/vanishing_cabinet.gd")
const RecitalScript := preload("res://world/recital.gd")
const Lantern := preload("res://world/job_lantern.gd")
const WorldStateScript := preload("res://systems/world_state.gd")
const InputDeviceScript := preload("res://systems/input_device.gd")

const HER := &"pinkiepie"
## From the middle of the house: x along its front, z out of its door.
const SPOT := Vector2(8.5, 12.5)
const LAYERS := 9
## Slices: how wide one is, how high a layer, how many in the first, and on the board.
const CUT := 0.2
const TALL := 0.5
const WIDE := 15
const WIDE_ALONE := 11
const BOARD := 18
const BOARD_TOP := 0.8
const SWING := 3.1
## This near is dead on.
const NEAR := 0.17
const STREAK := 3
## Never thinner than this: a bad drop left one slice to aim at, and the game had no end (seen 2026-12-24: 34
## misses running). And so many layers on the grass, and it is as much cake as it is.
const LEAST := 4
const MISSES := 4
const FALL := 0.3
const CAST_FROM := 60.0
const LEFT := 85.0
const FROSTING := ["ff9ecb", "fff3dc", "a5e3f2", "ffd45e", "c9a6f5", "ff8a7a", "a8e6a1", "fff3dc", "ff9ecb"]

enum { OFF, WAIT, BUSY, STACK, DONE }

var board: Node3D
var ranch: Node3D
var player: CharacterBody3D
var state := OFF
var alone := false
## Layers that missed altogether.
var falls := 0
## The top of it: first slice and how many, counted from the middle of the board.
var top_from := -BOARD / 2
var top_wide := BOARD
var layers := 0
var streak := 0
## Every slice that stayed.
var slices := 0

var _set: Node3D
var _tower: Node3D
var _cues: Node3D
var _her: StageActor
var _rig: Node3D
var _aim: Node3D
var _hung: Node3D
var _hung_wide := 0
var _t := 0.0
var _phase := 0.0
var _x := 0.0
var _y := 0.0
var _wait := 0.0
var _over := false
var _hop := 0.0


func setup(board_: Node3D) -> void:
	name = "JobCake"
	board = board_
	ranch = board.get("ranch")
	player = board.get("player")


func due(phase: int) -> bool:
	return phase == WorldStateScript.Phase.DAY and not bool(board.call("done", &"cake"))


func tick(phase: int) -> void:
	if state in [BUSY, STACK, DONE] or _house() == null:
		return
	var far := Lantern._far(player.global_position, spot())
	if state == OFF:
		if due(phase) and far < CAST_FROM and bool(ranch.call("scene_free")) \
				and (bool(board.call("sent", HER)) or StageActor.may_stand(HER)):
			_call()
	elif far > LEFT or not due(phase):
		strike()


func _house() -> Node3D:
	return ranch.get_node_or_null(^"Buildings/Depot") as Node3D


func _p(at: Vector2, up := 0.0) -> Vector3:
	var b := _house()
	var q := b.global_position + b.global_basis.x.normalized() * at.x + b.global_basis.z.normalized() * at.y
	return (ranch.call("_ground_point", q) as Vector3) + Vector3(0, up, 0)


func spot() -> Vector3:
	return _p(SPOT) if _house() != null else Vector3.INF


## 0 to 3: how much of a party it is.
func size() -> int:
	return clampi(int(slices / 34.0), 0, 3)


# --- what is there ------------------------------------------------------------------------------------

func _call() -> void:
	alone = board.call("sent", HER)
	state = WAIT
	_set = Node3D.new()
	add_child(_set)
	_set.global_position = spot()
	# Its front to the road, the house behind it.
	_set.global_basis = _house().global_basis.orthonormalized()
	_prop(&"cake_stand", Vector3.ZERO)
	_prop(&"party_cannon", Vector3(-3.4, 0, -0.6), 1.0, 0.6)
	var jar := _prop(&"sprinkle_jar", Vector3(1.8, BOARD_TOP, 0.55), 1.3)
	GameProps.tint(jar, _their_color(), 0.25)
	jar.name = "Sprinkles"
	for i in 4:
		var b := _balloon(Color(FROSTING[i]))
		_set.add_child(b)
		b.position = Vector3(-1.9, 1.9 + 0.35 * (i % 2), -0.5 + 0.3 * i)
	_clear_cake()
	if not alone:
		_her = StageActor.spawn(_set, HER, _set.to_global(Vector3(2.9, 0, 1.0)))
		_her.only_one()
		_turn(_set.to_global(Vector3(-1.0, 0, 3.4)))
		_her.express(&"happy", 0.0)


## (StageActor.face thinks its parent stands straight; this stall does not.)
func _turn(to: Vector3) -> void:
	var d := to - _her.global_position
	_her.global_rotation.y = atan2(-d.x, -d.z)


## The color of the last one you sent: that is what sprinkles are.
func _their_color() -> Color:
	var story: Object = board.call("_story")
	var ids: Array = story.call("get_var", "delivered_ids", [])
	var who := str(ids[-1]) if not ids.is_empty() else str(story.call("get_var", "fs_her", "carrottop"))
	return Color(str((RecitalScript.COLORS.get(who, ["ffb13d", "ffffff"]) as Array)[0]))


func _prop(id: StringName, at: Vector3, size_ := 1.0, yaw := 0.0) -> Node3D:
	var n := GameProps.make(id)
	_set.add_child(n)
	n.position = at
	n.rotation.y = yaw
	n.scale = Vector3.ONE * size_
	return n


func _balloon(c: Color) -> Node3D:
	var b := GameProps.make(&"balloon")
	GameProps.tint(b, c)
	return b


func _clear_cake() -> void:
	if _tower != null:
		_tower.queue_free()
	_tower = Node3D.new()
	_tower.name = "Cake"
	_set.add_child(_tower)
	_tower.position.y = BOARD_TOP
	top_from = -BOARD / 2
	top_wide = BOARD
	layers = 0
	falls = 0
	streak = 0
	slices = 0


func strike() -> void:
	if _set != null:
		_set.queue_free()
	_set = null
	_tower = null
	_hung = null
	_her = null
	if state != DONE:
		state = OFF


## `n` slices side by side, the first at 0.
func _layer(n: int, color: Color) -> Node3D:
	var l := Node3D.new()
	for i in n:
		var s := GameProps.make(&"cake_slab")
		GameProps.tint(s, color)
		l.add_child(s)
		s.position.x = (i + 0.5) * CUT
	return l


# --- the arithmetic of cake -----------------------------------------------------------------------------

## What stays of a layer `wide` slices wide, let go with its middle at `x`: {from, wide, left, right, dead_on}.
## `left` and `right` are how many slices fall off either end.
static func land(x: float, wide: int, on_from: int, on_wide: int) -> Dictionary:
	var mid := (on_from + on_wide * 0.5) * CUT
	var first := on_wide > wide
	var dead := absf(x - mid) < NEAR and not first
	var from := on_from if dead else roundi(x / CUT - wide * 0.5)
	var a := maxi(from, on_from)
	var b := mini(from + wide, on_from + on_wide)
	if b <= a:
		return {"from": from, "wide": 0, "left": wide, "right": 0, "dead_on": false}
	if b - a < LEAST:
		# Pinkie pats it back out, over what is under it.
		var w := mini(LEAST, on_wide)
		a = clampi(a, on_from, on_from + on_wide - w)
		return {"from": a, "wide": w, "left": maxi(a - from, 0), "right": maxi(from + wide - a - w, 0), "dead_on": false}
	return {"from": a, "wide": b - a, "left": a - from, "right": from + wide - b, "dead_on": dead}


# --- every frame ----------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _set == null or player == null:
		return
	if state == WAIT and _her != null and not Cinematic.is_playing():
		_hop -= delta
		if _hop <= 0.0 and Lantern._far(player.global_position, spot()) < 26.0:
			_hop = 5.0
			_her.clip(&"hop")
			BarkScript.pop(_her, "I need a cake helper!", 2.4, HER)
	elif state == STACK:
		_stack(delta)


func _stack(delta: float) -> void:
	_t += delta
	var h := BOARD_TOP + layers * TALL
	var look := _set.to_global(Vector3(0, maxf(1.9, h + 0.55), 0))
	_y = lerpf(_y, look.y, clampf(delta * 2.5, 0.0, 1.0))
	look.y = _y
	_aim.global_position = look
	_rig.global_position = look + _set.global_basis.z * 8.6 + Vector3(0, 0.9, 0)
	if _tower != null:
		# The higher, the less it likes it.
		_tower.rotation.z = 0.0035 * layers * sin(_t * 1.7)
	if _hung == null:
		_wait -= delta
		if _wait <= 0.0 and not _over:
			_hang()
		return
	_phase += delta * (1.25 + 0.12 * layers) * (1.25 if alone else 1.0)
	_x = SWING * sin(_phase)
	_hung.position = Vector3(_x, h + 1.15 + 0.06 * sin(_t * 3.0), 0)
	_hung.rotation.z = -0.09 * cos(_phase)
	if _t > 0.6 and InputMap.has_action(&"interact") and Input.is_action_just_pressed(&"interact"):
		_let_go()


func _hang() -> void:
	_hung_wide = (WIDE_ALONE if alone else WIDE) if layers == 0 else top_wide
	_hung = Node3D.new()
	_set.add_child(_hung)
	var l := _layer(_hung_wide, Color(FROSTING[layers % FROSTING.size()]))
	l.name = "Layer"
	l.position.x = -_hung_wide * CUT * 0.5
	_hung.add_child(l)
	for s: float in [-1.0, 1.0]:
		var b := _balloon(Color(FROSTING[(layers + (2 if s > 0 else 4)) % FROSTING.size()]))
		b.name = "BalloonL" if s < 0 else "BalloonR"
		_hung.add_child(b)
		b.position = Vector3(s * maxf(0.25, _hung_wide * CUT * 0.36), 1.25, 0)
	# From one side, then the other.
	_phase = PI * 0.5 if layers % 2 else -PI * 0.5
	_x = SWING * sin(_phase)
	_hung.position = Vector3(_x, BOARD_TOP + layers * TALL + 1.15, 0)


func _let_go() -> void:
	var got := land(_x, _hung_wide, top_from, top_wide)
	var color := Color(FROSTING[layers % FROSTING.size()])
	for n: String in ["BalloonL", "BalloonR"]:
		var b := _hung.get_node(NodePath(n)) as Node3D
		b.reparent(_set)
		var up := b.create_tween()
		up.tween_property(b, "position:y", b.position.y + 9.0, 1.6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		up.tween_callback(b.queue_free)
	var fell := _hung
	_hung = null
	_wait = FALL + 0.35
	var h := layers * TALL
	var tw := fell.create_tween()
	if int(got.wide) == 0:
		falls += 1
		streak = 0
		_wait = 1.1
		tw.tween_property(fell, "position:y", -0.1, 0.55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.parallel().tween_property(fell, "rotation:z", 0.7 * signf(_x), 0.55)
		tw.tween_callback(func() -> void:
			SceneSound.play(_cues, &"pinkie_boing", -4.0)
			_bits(fell.position + Vector3(0, 0.3, 0), color, 12)
			fell.queue_free()
			if falls >= MISSES:
				_cherry(layers * TALL)
			if _her != null:
				_her.express(&"oh"))
		return
	var from_x := (int(got.from) - int(got.left)) * CUT + _hung_wide * CUT * 0.5
	tw.tween_property(fell, "position", Vector3(from_x, BOARD_TOP + h, 0), FALL).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(fell, "rotation:z", 0.0, FALL)
	tw.tween_callback(_landed.bind(fell, got, color, h))
	layers += 1
	top_from = got.from
	top_wide = got.wide
	streak = streak + 1 if got.dead_on else 0
	if streak >= STREAK:
		streak = 0
		top_wide = mini(top_wide + 1, WIDE)
	slices += top_wide


func _landed(fell: Node3D, got: Dictionary, color: Color, h: float) -> void:
	fell.queue_free()
	if _tower == null:
		return
	var l := _layer(top_wide, color)
	_tower.add_child(l)
	l.position = Vector3(top_from * CUT, h, 0)
	l.scale = Vector3(1.0, 0.72, 1.0)
	l.create_tween().tween_property(l, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	SceneSound.play(_cues, &"party_pop" if got.dead_on else &"pinkie_squeak", -4.0)
	if got.dead_on:
		_bits(Vector3((top_from + top_wide * 0.5) * CUT, BOARD_TOP + h + 0.5, 0.4), Color(1.0, 0.85, 0.3), 10)
		if _her != null:
			_her.clip(&"hop")
	for side_: Array in [[int(got.left), -1.0], [int(got.right), 1.0]]:
		if side_[0] > 0:
			_topple(side_[0], side_[1], color, h)
	if layers >= LAYERS:
		_cherry(h + TALL)


func _cherry(top: float) -> void:
	_over = true
	if _tower == null:
		return
	var c := GameProps.make(&"cake_cherry")
	_tower.add_child(c)
	c.position = Vector3((top_from + top_wide * 0.5) * CUT, top + 4.0, 0)
	var drop := c.create_tween()
	drop.tween_property(c, "position:y", top, 0.7).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


## The slices that hung over: off they go, end over end.
func _topple(n: int, side_: float, color: Color, h: float) -> void:
	var l := _layer(n, color)
	var hold := Node3D.new()
	_set.add_child(hold)
	hold.add_child(l)
	l.position = Vector3(-n * CUT * 0.5, -TALL * 0.5, 0)
	var edge := (top_from if side_ < 0.0 else top_from + top_wide) * CUT
	var at := Vector3(edge + side_ * n * CUT * 0.5, BOARD_TOP + h + TALL * 0.5, 0)
	hold.position = at
	var secs := 0.45 + 0.07 * layers
	var tw := hold.create_tween()
	tw.tween_method(func(k: float) -> void:
		hold.position = at + Vector3(side_ * 1.1 * k, 0.5 * k - (at.y + 0.3) * k * k, 0.7 * k)
		hold.rotation.z = -side_ * 3.4 * k, 0.0, 1.0, secs)
	tw.tween_callback(func() -> void:
		_bits(hold.position + Vector3(0, 0.3, 0), color, 6)
		hold.queue_free())


func _bits(at: Vector3, c: Color, n: int) -> void:
	for i in n:
		var a := TAU * i / n
		var s := GameProps.make(&"star")
		_set.add_child(s)
		GameProps.tint(s, c, 0.4)
		s.position = at
		s.scale = Vector3.ONE * 0.5
		var tw := s.create_tween().set_parallel()
		tw.tween_property(s, "position", at + Vector3(cos(a), absf(sin(a)) + 0.2, 0.3) * 0.9, 0.5).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		tw.tween_property(s, "scale", Vector3.ONE * 0.01, 0.3).set_delay(0.35)
		tw.chain().tween_callback(s.queue_free)


# --- E -----------------------------------------------------------------------------------------------------------

func offer(p: Vector3) -> String:
	return "stack a cake" if state == WAIT and Lantern._far(p, spot()) < 3.6 else ""


func use() -> bool:
	if offer(player.global_position) == "":
		return false
	_bake()
	return true


func _bake() -> void:
	state = BUSY
	var cin := Cinematic.shared(get_tree())
	_cues = Node3D.new()
	add_child(_cues)
	_rig = Node3D.new()
	_aim = Node3D.new()
	_cues.add_child(_rig)
	_cues.add_child(_aim)
	_clear_cake()
	_t = 0.0
	_wait = 0.5
	_over = false
	_y = _set.global_position.y + 1.9
	ranch.call("_place_player", _set.to_global(Vector3(-2.9, 0.1, 1.0)), 0.0)
	var key := "" if DisplayServer.get_name() == "headless" else InputDeviceScript.hint(&"interact")
	var shots: Array = []
	if not alone:
		shots.append({"time": 3.0, "fov": 34.0, "ease": "hold", "dof": "look", "setup": _on_her.bind(3.0),
			"call": func() -> void:
				_her.express(&"grin")
				board.call("_after", 0.3, func() -> void: _her.speak("pinkiepie/cake_never", "They've never had a party. EVER.", cin))})
	shots.append({"follow": _rig, "from": Vector3.ZERO, "to": Vector3.ZERO, "look_node": _aim, "look_height": 0.0, "time": 600.0, "fov": 44.0, "dof_amount": 0.0,
		"until": func() -> bool: return _over and _t > 0.0 and _done_for() > 1.6,
		"caption": "%s  let go" % key,
		"call": func() -> void:
			state = STACK
			_stack(0.0)
			SceneSound.music(_cues, &"pinkie_tag", -6.0)})
	await cin.play(shots, {"freeze": [player], "host": ranch})
	if _hung != null:
		_hung.queue_free()
		_hung = null
	if is_instance_valid(_cues):
		_cues.queue_free()
	_cues = null
	if _over:
		_party()
	else:
		_clear_cake()
		state = WAIT


var _over_at := -1.0


## Seconds since the cherry.
func _done_for() -> float:
	if _over_at < 0.0:
		_over_at = _t
	return _t - _over_at


func _on_her(back: float) -> Dictionary:
	var f := _her.face_point()
	return {"from": f + _set.global_basis.z * back + _set.global_basis.x * -0.4 + Vector3(0, 0.1, 0), "look": f}


# --- the party ------------------------------------------------------------------------------------------------------

## Behind a cut: whoever is still on his way is there.
static func _there(g: Node3D) -> void:
	for what: StringName in [&"walk", &"turn"]:
		if g.has_meta(what):
			(g.get_meta(what) as Tween).kill()
	g.transform = g.get_meta(&"mark")
	g.visible = true
	CabinetScript._act(g, &"idle")


const GUEST_PACE := 1.6
## What the walk clip covers in a second.
const WALKS := 1.08


## One of them, on his way to cake.
func _guest(i: int, n: int) -> Node3D:
	var g := Node3D.new()
	_set.add_child(g)
	var look: PonyLook = PonyLook.from_stock(Lantern.LOOK)
	var body := Visuals.build(load("res://data/ponies/%s.tres" % look.donor) as PonyData)
	if body != null:
		g.add_child(body)
		PonyPaint.apply(body, look)
	# Out of the door one after another and along behind the cake to stand on both sides of it, where they are seen: the
	# near side fills first. (They all started inside each other, and stood in a heap behind the cake and you.)
	var left := n - n / 2
	var right := i >= left
	var k := (n - 1 - i) if right else i
	var to := Vector3((2.9 + 1.15 * k) * (1.0 if right else -1.0), 0, -2.0)
	var from := _set.to_local(_p(Vector2(0.0, 5.4)))
	from.y = 0.0
	g.position = from
	g.visible = false
	var by := Vector3(clampf(from.x, -6.0, 6.0), 0, -3.4)
	var tw := g.create_tween()
	tw.tween_interval(0.95 * i)
	tw.tween_callback(func() -> void:
		g.visible = true)
	var at := from
	var last := 0.0
	for mark: Vector3 in ([by, Vector3(to.x, 0, -3.4), to] if right else [to]):
		var d := mark - at
		if d.length() < 0.3:
			continue
		var yaw := atan2(-d.x, -d.z)
		last = yaw
		tw.tween_callback(func() -> void:
			CabinetScript._act(g, &"walk")
			var clip := g.find_child("AnimationPlayer", true, false) as AnimationPlayer
			if clip != null:
				clip.speed_scale = GUEST_PACE / WALKS
			var turn := g.create_tween()
			turn.tween_property(g, "rotation:y", g.rotation.y + wrapf(yaw - g.rotation.y, -PI, PI), 0.35)
			g.set_meta(&"turn", turn))
		tw.tween_property(g, "position", mark, d.length() / GUEST_PACE)
		at = mark
	g.set_meta(&"mark", Transform3D(Basis(Vector3.UP, atan2(to.x * 0.08, -3.0)), to))
	g.set_meta(&"walk", tw)
	tw.tween_callback(func() -> void: CabinetScript._act(g, &"idle"))
	tw.tween_property(g, "rotation:y", last + wrapf(atan2(to.x * 0.08, -3.0) - last, -PI, PI), 0.4)
	return g


func _party() -> void:
	state = BUSY
	var cin := Cinematic.shared(get_tree())
	var jar := _set.get_node(^"Sprinkles") as Node3D
	var top := BOARD_TOP + LAYERS * TALL
	var guests: Array[Node3D] = []
	var many := 2 + size() * 2
	var shots: Array = []
	# The jar. That color.
	var near := jar.global_position + Vector3(0, 0.2, 0)
	shots.append({"from": near + _set.global_basis.z * 1.5 + Vector3(0, 0.15, 0), "to": near + _set.global_basis.z * 1.15 + Vector3(0, 0.1, 0), "look": near, "time": 2.4, "fov": 30.0, "dof": "look",
		"call": func() -> void: player.visible = false})
	if not alone:
		shots.append({"time": 4.2, "fov": 32.0, "ease": "hold", "dof": "look", "setup": _on_her.bind(2.8),
			"call": func() -> void:
				_turn(jar.global_position)
				_her.express(&"sad", 0.8)
				board.call("_after", 1.5, func() -> void: _her.speak("pinkiepie/cake_sprinkles", "No sprinkles today.", cin))})
	shots.append({"from": _set.to_global(Vector3(-4.5, 2.2, 11.0)), "to": _set.to_global(Vector3(-2.5, 2.8, 9.4)), "look": _set.to_global(Vector3(0, top * 0.42, -0.5)), "time": 7.5, "fov": 46.0,
		"call": func() -> void:
			jar.visible = false
			player.visible = true
			if _her != null:
				_turn(_set.to_global(Vector3(0, 0, -3)))
				_her.express(&"happy")
				_her.clip(&"hop")
			board.call("_snd", "keys", _p(Vector2(0, 4)), 0.0)
			for i in many:
				guests.append(_guest(i, many))
			SceneSound.play(self, &"party_horn", -2.0)
			board.call("_after", 4.6, func() -> void:
				var asks := guests[mini(1, guests.size() / 2 - 1)] if not guests.is_empty() else null
				if is_instance_valid(asks):
					BarkScript.pop(asks, "Whose birthday is it?", 2.6))})
	shots.append({"time": 4.4, "fov": 32.0, "ease": "hold", "dof": "look",
		"setup": func() -> Dictionary:
			# The one at the end of the row, clear of the cake, over nopony's shoulder.
			for g in guests:
				_there(g)
			var f := guests[many - many / 2].global_position + Vector3(0, 1.15, 0)
			return {"from": f + _set.global_basis.z * 4.0 + _set.global_basis.x * 0.5 + Vector3(0, 0.2, 0), "look": f + Vector3(0, 0.2, 0)},
		"call": func() -> void:
			player.visible = false
			# (As a caption: over his head it was over the picture too, and nopony ever read it.)
			board.call("_after", 0.9, func() -> void: cin.line("Nopony ever made us a cake."))})
	await cin.play(shots, {"freeze": [player], "host": ranch})
	player.visible = true
	(board.call("_story") as Object).call("set_var", "heist_party", size())
	board.call("finish", &"cake")
	state = DONE
	# They stay as long as there is any.
	var left := get_tree().create_timer(40.0, false)
	left.timeout.connect(strike)
