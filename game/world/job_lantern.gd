extends Node3D
## THE LANTERN (docs/HEIST.md): Derpy's job. Night, round and round Sunny Acres.
##
## Six guards walk there in the dark, and nopony knows where. Derpy does: she has never once been able to
## deliver to them. So they are getting mail. You hang from her hooves with a sack of stamps: steer in and
## out (left, right), drop one (E) on each of them. They keep walking, so drop it where he will be. A stamp
## that lands stays on, and where he walks lights up behind him: his round, on the grass.
## Now and then one holds his lantern up and looks. Be over him then and he has seen a bird, and you have
## lost your turn for a moment.
##   If you sent Derpy, her sack is there, and you do it on hoof: up behind each of them, and stick it on.
##   In front of him he sees you, and walks you back to the road, very politely.
## The last of them is not walking. He stands with his ear to the back wall.
##
## heist_board.gd owns it. After Maud's hole: both are behind the same house at night.

const GameProps := preload("res://world/game_props.gd")
const GroundCue := preload("res://world/ground_cue.gd")
const BarkScript := preload("res://ui/bark.gd")
const Visuals := preload("res://actors/pony/pony_visuals.gd")
const CabinetScript := preload("res://world/vanishing_cabinet.gd")
const WorldStateScript := preload("res://systems/world_state.gd")
const InputDeviceScript := preload("res://systems/input_device.gd")

const HER := &"derpyhooves"
## From the middle of the house: x along its front, z out of its door.
const SPOT := Vector2(-15.0, 14.0)
## Where each of them walks, there and back or round, and how fast. The last one stands.
const ROUNDS: Array = [
	{"way": [Vector2(-9, 9), Vector2(9, 9)], "speed": 1.3},
	{"way": [Vector2(12, -7), Vector2(12, 8)], "speed": 1.5},
	{"way": [Vector2(-8, -9), Vector2(8, -9)], "speed": 1.5},
	{"way": [Vector2(-13, -6), Vector2(-10.5, 1), Vector2(-13.5, 7), Vector2(-16, 1)], "ring": true, "speed": 1.7},
	{"way": [Vector2(5, 13), Vector2(13, 14), Vector2(9, 17.5)], "ring": true, "speed": 1.9},
	{"way": [Vector2(-1.8, -4.3)], "speed": 0.0, "hit": 5.0},
]
## They all look the same.
const LOOK := {"v": 2, "donor": "caramel", "race": "earth", "coat": "efe3bd", "mane": "c93a35"}
const HIGH := 12.4
const RX := 14.0
const RZ := 12.2
const WIDE := 5.2
const SPEED := 7.4
const FALL := 1.0
const HIT := 1.7
## After so long the stamps start to find them.
const HELP_AFTER := 80.0
const LOOK_UP := 2.2
## On hoof: how long he stands at the end of his round before he turns.
const TURN := 1.1
## And they stroll: the job says tiptoe, and on tiptoe (player.gd SNEAK_SPEED) you never came up behind one of them.
const STROLL := 0.62
const REACH := 1.45
const SEES := 5.5
const CAST_FROM := 60.0
const LEFT := 85.0
const INK := Color(0.85, 0.35, 1.0)

enum { OFF, WAIT, BUSY, FLY, WALK, DONE }

var board: Node3D
var ranch: Node3D
var player: CharacterBody3D
var state := OFF
var alone := false
var falls := 0
## Each: node, at (along his way, metres), back (bool), up (seconds left looking up), next, stamped, way (Curve3D).
var guards: Array[Dictionary] = []

## Who has his stamp, on hoof (in the story, so in the save): who has it when the morning comes, or you go home, keeps it.
const KEPT := "heist_stamped"
var _set: Node3D
var _cues: Node3D
var _her: StageActor
var _rig: Node3D
var _aim: Node3D
var _mark: Decal
var _t := 0.0
var _a := 0.0
var _off := 0.0
var _off_v := 0.0
var _y := 0.0
var _cool := 0.0
var _over := false
var _vis_was := Transform3D.IDENTITY
var _hop := 0.0
## Who a stamp dropped now would land on, or -1; and whether right is out (1) or in (-1).
var under := -1
var side := 1.0


func setup(board_: Node3D) -> void:
	name = "JobLantern"
	board = board_
	ranch = board.get("ranch")
	player = board.get("player")


func due(phase: int) -> bool:
	return phase == WorldStateScript.Phase.NIGHT and bool(board.call("done", &"hole")) and not bool(board.call("done", &"lantern"))


func tick(phase: int) -> void:
	if state in [BUSY, FLY, DONE] or _house() == null:
		return
	var far := _far(player.global_position, spot())
	if state == OFF:
		if due(phase) and far < CAST_FROM and bool(ranch.call("scene_free")) \
				and (bool(board.call("sent", HER)) or StageActor.may_stand(HER)):
			_call()
	elif far > LEFT or not due(phase):
		strike()


func stamped() -> int:
	return guards.filter(func(g: Dictionary) -> bool: return g.stamped).size()


func _house() -> Node3D:
	return ranch.get_node_or_null(^"Buildings/Depot") as Node3D


## A place by the house, on the ground.
func _p(at: Vector2, up := 0.0) -> Vector3:
	var b := _house()
	var q := b.global_position + b.global_basis.x.normalized() * at.x + b.global_basis.z.normalized() * at.y
	return (ranch.call("_ground_point", q) as Vector3) + Vector3(0, up, 0)


func spot() -> Vector3:
	return _p(SPOT) if _house() != null else Vector3.INF


static func _far(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# --- the guards --------------------------------------------------------------------------------------

func _call() -> void:
	alone = board.call("sent", HER)
	state = WAIT
	_set = Node3D.new()
	add_child(_set)
	guards.clear()
	for i in ROUNDS.size():
		guards.append(_guard(i))
		if alone:
			guards[i].speed *= STROLL
	for i in kept(board.call("_story").call("get_var", KEPT, [])) if alone else []:
		guards[i].stamped = true
		_stick(guards[i])
		_draw_round(guards[i])
	var sack := GameProps.make(&"mail_sack")
	_set.add_child(sack)
	sack.global_position = _p(SPOT + Vector2(-1.5, 0.4))
	for i in 5:
		var s := GameProps.make(&"big_stamp")
		_set.add_child(s)
		s.global_position = _p(SPOT + Vector2(-0.7 + 0.55 * (i % 3), 0.9 + 0.5 * (i / 3)), 0.03)
		s.rotation.y = i * 1.3
		GameProps.tint(s, INK, 0.5)
	if not alone:
		_her = StageActor.spawn(_set, HER, spot())
		_her.only_one()
		_her.express(&"happy", 0.0)
		_her.face(_p(SPOT + Vector2(-2, 6)))


## Which of them have theirs, as the save has it. Never all: the last one is what ends the job.
static func kept(saved: Variant) -> Array[int]:
	var out: Array[int] = []
	for v: Variant in saved if saved is Array else []:
		if int(v) >= 0 and int(v) < ROUNDS.size() and not out.has(int(v)) and out.size() < ROUNDS.size() - 1:
			out.append(int(v))
	return out


## His way as a curve, on the ground.
func _way(i: int) -> Curve3D:
	var r: Dictionary = ROUNDS[i]
	var c := Curve3D.new()
	c.bake_interval = 0.5
	var pts: Array = r.way
	var n := pts.size()
	var ring: bool = r.get("ring", false)
	for k in (n + 1 if ring else n):
		var t := Vector3.ZERO
		if ring:
			t = (_p(pts[(k + 1) % n]) - _p(pts[(k - 1 + n) % n])) / 6.0
		c.add_point(_p(pts[k % n]), -t, t)
	return c


## One of them, lantern and all. The pens have them too (night_pens.gd).
static func guard_body(on: Node3D, i: int) -> Node3D:
	var n := Node3D.new()
	n.name = "Guard%d" % i
	on.add_child(n)
	var look: PonyLook = PonyLook.from_stock(LOOK)
	var body := Visuals.build(load("res://data/ponies/%s.tres" % look.donor) as PonyData)
	if body != null:
		n.add_child(body)
		PonyPaint.apply(body, look)
	var lamp := GameProps.make(&"ef_lantern")
	n.add_child(lamp)
	lamp.name = "Lamp"
	lamp.position = Vector3(0, 0.62, -0.95)
	lamp.scale = Vector3.ONE * 0.45
	var l := OmniLight3D.new()
	l.name = "Light"
	l.light_color = Color(1.0, 0.78, 0.4)
	l.light_energy = 1.1
	l.omni_range = 4.2
	l.position = Vector3(0, 1.0, -1.0)
	n.add_child(l)
	return n


func _guard(i: int) -> Dictionary:
	var n := guard_body(_set, i)
	var g := {"node": n, "at": float(i) * 3.1, "back": false, "up": 0.0, "next": 4.0 + 2.3 * i, "stamped": false, "way": _way(i), "ring": ROUNDS[i].get("ring", false), "speed": ROUNDS[i].speed, "hit": ROUNDS[i].get("hit", HIT)}
	CabinetScript._act(n, &"walk" if g.speed > 0.0 else &"idle")
	_pace(g, 0.0)
	return g


## Where he will be in `secs`, if nothing stops him.
func ahead(g: Dictionary, secs: float) -> Vector3:
	var len_: float = (g.way as Curve3D).get_baked_length()
	if len_ < 0.1:
		return (g.way as Curve3D).get_point_position(0)
	if float(g.up) > secs:
		secs = 0.0
	var s: float = g.at + (-1.0 if g.back else 1.0) * g.speed * secs
	if g.ring:
		s = fposmod(s, len_)
	elif s > len_:
		s = 2.0 * len_ - s
	elif s < 0.0:
		s = -s
	return (g.way as Curve3D).sample_baked(clampf(s, 0.0, len_), true)


func _pace(g: Dictionary, delta: float) -> void:
	var n := g.node as Node3D
	var len_: float = (g.way as Curve3D).get_baked_length()
	if len_ < 0.1:
		# Ear to the wall.
		n.global_position = (g.way as Curve3D).get_point_position(0)
		n.rotation.y = _face_yaw(_house().global_basis.z.normalized())
		return
	if float(g.up) > 0.0:
		g.up = float(g.up) - delta
		if g.up <= 0.0:
			CabinetScript._act(n, &"walk")
			_lift(n, false)
			g.next = randf_range(5.0, 9.0)
		return
	g.next = float(g.next) - delta
	if g.next <= 0.0 and not g.stamped:
		g.up = LOOK_UP
		CabinetScript._act(n, &"idle")
		_lift(n, true)
		return
	var was := n.global_position
	g.at = float(g.at) + (-1.0 if g.back else 1.0) * float(g.speed) * delta
	if g.ring:
		g.at = fposmod(g.at, len_)
	elif g.at >= len_ or g.at <= 0.0:
		if alone and not g.stamped and float(g.get("end", 0.0)) < TURN:
			# You are on tiptoe behind him: he stands a moment at the end of his round before he turns about.
			if float(g.get("end", 0.0)) <= 0.0:
				CabinetScript._act(n, &"idle")
			g.end = float(g.get("end", 0.0)) + delta
			g.at = clampf(g.at, 0.0, len_)
			return
		if float(g.get("end", 0.0)) > 0.0:
			CabinetScript._act(n, &"walk")
		g.end = 0.0
		g.back = g.at >= len_
		g.at = clampf(g.at, 0.0, len_)
	n.global_position = (g.way as Curve3D).sample_baked(g.at, true)
	var d := n.global_position - was
	if delta > 0.0 and Vector2(d.x, d.z).length() > 0.001:
		n.rotation.y = lerp_angle(n.rotation.y, _face_yaw(d), 1.0 - exp(-delta * 7.0))


static func _face_yaw(d: Vector3) -> float:
	return atan2(-d.x, -d.z)


## His lantern, up over his head and bright, or down again.
func _lift(n: Node3D, up: bool) -> void:
	var tw := n.create_tween().set_parallel()
	tw.tween_property(n.get_node(^"Lamp"), "position", Vector3(0, 1.75, -0.6) if up else Vector3(0, 0.62, -0.95), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(n.get_node(^"Light"), "light_energy", 3.2 if up else 1.1, 0.3)
	tw.tween_property(n.get_node(^"Light"), "position:y", 2.1 if up else 1.0, 0.3)


func _stamp(g: Dictionary) -> void:
	if g.stamped:
		return
	g.stamped = true
	if alone:
		board.call("_story").call("set_var", KEPT, range(guards.size()).filter(func(i: int) -> bool: return guards[i].stamped))
	var n := g.node as Node3D
	board.call("_snd", "jar_down", n.global_position, 2.0)
	_stick(g)
	if float(g.up) > 0.0:
		g.up = 0.01
	BarkScript.pop(n, ["Mail?", "Oh! For me?", "Who is it from?", "It has a heart on it.", "Huh.", "Nopony writes to me."][guards.find(g) % 6], 2.4)
	_draw_round(g)


func _stick(g: Dictionary) -> void:
	var n := g.node as Node3D
	var s := GameProps.make(&"big_stamp")
	n.add_child(s)
	GameProps.tint(s, INK, 1.1)
	s.position = Vector3(0, 1.08, 0.18)
	s.rotation.y = 0.3
	s.scale = Vector3(1, 1, 1) * 0.2
	s.create_tween().tween_property(s, "scale", Vector3.ONE * 1.15, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## His round on the grass, a hoof at a time, from where he is.
func _draw_round(g: Dictionary, wide := 0.13) -> void:
	var c := g.way as Curve3D
	var len_ := c.get_baked_length()
	var n := maxi(1, int(len_ / 0.8))
	var q := CylinderMesh.new()
	q.top_radius = wide
	q.bottom_radius = wide
	q.height = 0.03
	q.radial_segments = 10
	q.rings = 1
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = INK
	q.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = q
	mm.instance_count = n
	for i in n:
		# Out from him, both ways.
		var s := float(g.at) + (0.8 * ((i + 1) / 2) * (1.0 if i % 2 else -1.0))
		s = fposmod(s, maxf(len_, 0.1))
		var p := c.sample_baked(s, true) if len_ > 0.1 else c.get_point_position(0)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, ranch.call("_ground_point", p) + Vector3(0, 0.05, 0)))
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# (Small things are not drawn from afar, render_budget.gd: from over the roof there was not a dot of them to see.)
	mi.visibility_range_end = 200.0
	_set.add_child(mi)
	mi.create_tween().tween_property(mm, "visible_instance_count", n, 1.6)


func strike() -> void:
	if _set != null:
		_set.queue_free()
	_set = null
	_her = null
	guards.clear()
	if state != DONE:
		state = OFF


# --- every frame ------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _set == null or player == null or state == DONE:
		return
	if state != BUSY:
		for g in guards:
			_pace(g, delta)
	if state == WAIT and _her != null and not Cinematic.is_playing():
		_hop -= delta
		if _hop <= 0.0 and _far(player.global_position, spot()) < 26.0:
			_hop = 5.0
			_her.clip(&"hop")
			BarkScript.pop(_her, "Special delivery!", 2.4, HER)
	elif state == FLY:
		_fly(delta)
	elif state == WALK:
		_sneak()


# --- by air --------------------------------------------------------------------------------------------------

func offer(p: Vector3) -> String:
	if state == WAIT:
		return ("take the stamps" if alone else "hold on") if _far(p, spot()) < 2.4 else ""
	if state == WALK:
		return "stick it on" if _behind(p) >= 0 else ""
	return ""


func use() -> bool:
	match offer(player.global_position):
		"hold on":
			_round()
		"take the stamps":
			state = WALK
			board.call("_snd", "trickle", spot(), -4.0)
			BarkScript.pop(player, "Tiptoe: hold %s" % InputDeviceScript.hint(&"sneak") if DisplayServer.get_name() != "headless" else "Tiptoe", 3.0)
		"stick it on":
			_stamp(guards[_behind(player.global_position)])
			if stamped() == guards.size():
				_end()
		_:
			return false
	return true


## Where she is `t` along her ring round the house, `off` further out, and which way she is going.
func _ring_at(a: float, off: float) -> Array:
	var at := Vector2(cos(a) * (RX + off), sin(a) * (RZ + off))
	var next := Vector2(cos(a + 0.04) * (RX + off), sin(a + 0.04) * (RZ + off))
	var b := _house()
	var x := b.global_basis.x.normalized()
	var z := b.global_basis.z.normalized()
	var d := next - at
	return [b.global_position + x * at.x + z * at.y, (x * d.x + z * d.y).normalized()]


## How far in she can go there: close along the back and the front, wide of the two ends.
static func inmost(a: float) -> float:
	return lerpf(-2.6, -7.2, sin(a) * sin(a))


func _round() -> void:
	state = BUSY
	var cin := Cinematic.shared(get_tree())
	_cues = Node3D.new()
	add_child(_cues)
	_rig = Node3D.new()
	_aim = Node3D.new()
	_cues.add_child(_rig)
	_cues.add_child(_aim)
	_mark = GroundCue.make(Color(1, 1, 1), HIT * 0.7, 2.6)
	_cues.add_child(_mark)
	_t = 0.0
	_a = atan2(SPOT.y / RZ, SPOT.x / RX)
	_off = 3.0
	_off_v = 0.0
	_cool = 1.0
	_over = false
	_y = spot().y
	var vis := player.get_node_or_null(^"Visuals") as Node3D
	if vis != null:
		_vis_was = vis.transform
	for m in player.find_children("HoofPlanter", "SkeletonModifier3D", true, false):
		(m as SkeletonModifier3D).active = false
	var keys := func(a: StringName) -> String: return "" if DisplayServer.get_name() == "headless" else InputDeviceScript.hint(a)
	var shots: Array = [
		{"time": 3.0, "fov": 34.0, "ease": "hold", "dof": "look",
			"setup": func() -> Dictionary:
				player.visible = false
				var f := _her.face_point()
				var out := (_p(SPOT + Vector2(-2, 6)) - spot()).normalized()
				return {"from": f + out * 3.1 + Vector3(0.3, 0.1, 0), "look": f},
			"call": func() -> void:
				_her.express(&"happy")
				board.call("_after", 0.3, func() -> void: _her.speak("derpyhooves/lantern_nomail", "They never get any mail.", cin))},
		{"follow": _rig, "from": Vector3.ZERO, "to": Vector3.ZERO, "look_node": _aim, "look_height": 0.0, "time": 600.0, "fov": 60.0, "dof_amount": 0.0,
			"until": func() -> bool: return _over,
			"caption": "%s  %s  steer      %s  drop" % [keys.call(&"move_left"), keys.call(&"move_right"), keys.call(&"interact")],
			"call": func() -> void:
				player.visible = true
				state = FLY
				if _her.flight != null:
					_her.flight.take_off(0.3)
				_her.express(&"grin")
				_fly(0.0)
				SceneSound.bed(_cues, &"wing_flaps", 0.0, 0.3)
				SceneSound.music(_cues, &"derpy_theme", -4.0)}]
	await cin.play(shots, {"freeze": [player], "host": ranch})
	var finished := stamped() == guards.size()
	if vis != null:
		vis.transform = _vis_was
	for m in player.find_children("HoofPlanter", "SkeletonModifier3D", true, false):
		(m as SkeletonModifier3D).active = true
	if is_instance_valid(_cues):
		_cues.queue_free()
	_cues = null
	_her.rotation = Vector3.ZERO
	_her.global_position = spot()
	if _her.flight != null:
		_her.flight.land(0.01)
	_her.clip(&"idle")
	player.visible = true
	ranch.call("_place_player", _p(SPOT + Vector2(1.6, 1.6), 0.1), 0.0)
	if finished:
		_end()
	else:
		# Let go of the bag (Esc): those who have theirs keep it.
		state = WAIT


func _fly(delta: float) -> void:
	_t += delta
	var steer := Input.get_axis(&"move_left", &"move_right") if InputMap.has_action(&"move_left") else 0.0
	var up := smoothstep(0.0, 2.2, _t)
	_a += SPEED * delta * smoothstep(0.0, 1.4, _t) / (0.5 * (RX + RZ) + _off)
	var r := _ring_at(_a, _off)
	var f: Vector3 = r[1]
	# Right is out, or in, by which way round she is going.
	var outward := ((r[0] as Vector3) - _house().global_position) * Vector3(1, 0, 1)
	side = signf(f.cross(Vector3.UP).dot(outward))
	_off_v = lerpf(_off_v, steer * side * 6.4, clampf(delta * 4.5, 0.0, 1.0))
	_off = clampf(_off + _off_v * delta, inmost(_a), WIDE)
	var p: Vector3 = r[0]
	var floor_: float = (ranch.call("_ground_point", p) as Vector3).y
	_y = lerpf(_y, floor_, clampf(delta * 1.2, 0.0, 1.0))
	p.y = _y + lerpf(1.75, HIGH, up) + 0.25 * sin(_t * 2.1)
	p = (spot() + Vector3(0, 1.75, 0)).lerp(p, smoothstep(0.0, 1.6, _t))
	var bank := clampf(-_off_v * side * 0.06, -0.4, 0.4)
	_her.global_position = p
	_her.rotation = Vector3(0, _face_yaw(f), bank)
	player.global_position = p + Vector3(0, -1.72, 0) - f * 0.12
	var vis := player.get_node_or_null(^"Visuals") as Node3D
	if vis != null:
		vis.rotation = Vector3(0.1 + 0.16 * sin(_t * 2.7), _face_yaw(f), bank + 0.1 * sin(_t * 1.9))
		vis.position = Vector3(0, 1.75, 0) - vis.basis.orthonormalized() * Vector3(0, 1.75, 0)
	_rig.global_position = p - f * 6.4 + Vector3(0, 4.6, 0)
	_aim.global_position = p + f * 5.0 - Vector3(0, 6.0, 0)
	var m: Vector3 = ranch.call("_ground_point", _ring_at(_a + SPEED * FALL / (0.5 * (RX + RZ) + _off), _off)[0])
	_mark.global_position = m
	_cool -= delta
	under = -1
	for i in guards.size():
		if not guards[i].stamped and _far(ahead(guards[i], FALL), m) < guards[i].hit:
			under = i
	GroundCue.set_color(_mark, Color(0.5, 1.0, 0.45) if under >= 0 else Color(1, 1, 1))
	# He looked up, and there you were.
	for g in guards:
		if float(g.up) > 0.0 and float(g.up) < LOOK_UP - 0.5 and _cool < 1.0 and _far((g.node as Node3D).global_position, p) < 3.2:
			_cool = 2.6
			falls += 1
			BarkScript.pop(g.node, "Big bird.", 2.0)
			_her.express(&"gasp")
			board.call("_after", 1.2, func() -> void:
				if _her != null:
					_her.express(&"grin"))
	if up < 0.7 or _cool > 0.0:
		return
	var help := _t > HELP_AFTER and under >= 0
	if help or InputMap.has_action(&"interact") and Input.is_action_just_pressed(&"interact"):
		_cool = 0.45
		_drop(p, m, under)


## Meant for somepony, it finds him; else it lies where it fell.
func _drop(from: Vector3, to: Vector3, whose: int) -> void:
	var s := GameProps.make(&"big_stamp")
	_cues.add_child(s)
	GameProps.tint(s, INK, 0.9)
	s.scale = Vector3.ONE * 1.6
	var a := from - Vector3(0, 1.4, 0)
	SceneSound.play(_cues, &"letters_flutter", -6.0)
	var tw := s.create_tween()
	tw.tween_method(func(k: float) -> void:
		var end := to if whose < 0 else to.lerp((guards[whose].node as Node3D).global_position + Vector3(0, 1.0, 0), k * k)
		s.global_position = Vector3(lerpf(a.x, end.x, k), lerpf(a.y, end.y, k * k), lerpf(a.z, end.z, k))
		s.rotation = Vector3(0.7 * sin(k * 9.0) * (1.0 - k), k * 5.0, 0.6 * cos(k * 8.0) * (1.0 - k)), 0.0, 1.0, FALL)
	tw.tween_callback(func() -> void:
		if whose < 0:
			return
		s.queue_free()
		_stamp(guards[whose])
		if stamped() == guards.size():
			board.call("_after", 1.8, func() -> void: _over = true))


# --- on hoof ---------------------------------------------------------------------------------------------------

## The guard whose back is within reach, or -1.
func _behind(p: Vector3) -> int:
	for i in guards.size():
		var n := guards[i].node as Node3D
		if not guards[i].stamped and _far(p, n.global_position) < REACH and not _in_front(n, p):
			return i
	return -1


static func _in_front(n: Node3D, p: Vector3) -> bool:
	var d := (p - n.global_position) * Vector3(1, 0, 1)
	return d.length() > 0.05 and d.normalized().dot(-n.global_basis.z.normalized()) > 0.45


## Does he see her there? Loud is as good as seen, close by.
func sees(g: Dictionary, p: Vector3, loud: bool) -> bool:
	var n := g.node as Node3D
	var d := _far(p, n.global_position)
	if g.stamped or d > SEES or float(g.speed) <= 0.0:
		return false
	return _in_front(n, p) or loud and d < 3.4


func _sneak() -> void:
	if Cinematic.is_playing():
		return
	var loud := Vector2(player.velocity.x, player.velocity.z).length() > 4.2
	for g in guards:
		if sees(g, player.global_position, loud):
			_shown_out(g)
			return


func _shown_out(g: Dictionary) -> void:
	state = BUSY
	falls += 1
	var n := g.node as Node3D
	n.rotation.y = _face_yaw(player.global_position - n.global_position)
	CabinetScript._act(n, &"idle")
	BarkScript.pop(n, "Lost? Road's this way.", 2.4)
	await get_tree().create_timer(1.6, false).timeout
	if _set == null:
		return
	ranch.call("_place_player", _p(SPOT + Vector2(0.5, 1.6), 0.1), 0.0)
	if float(g.speed) > 0.0:
		CabinetScript._act(n, &"walk")
	state = WALK


# --- six rounds --------------------------------------------------------------------------------------------------

func _end() -> void:
	state = BUSY
	var cin := Cinematic.shared(get_tree())
	player.visible = false
	var last := guards[-1].node as Node3D
	var out := -_house().global_basis.z.normalized()
	# (Between the pipes and the post there is only the shutter's width: the lens stays in it.)
	var side := _house().global_basis.x.normalized()
	var over := _house().global_position + Vector3(0, 40, 0)
	var shots: Array = [
		# All of it, from up where only she goes.
		{"from": over + out * 6.0, "to": over + out * 2.0 + Vector3(0, 5, 0), "look": _house().global_position, "time": 5.6, "fov": 58.0,
			"call": func() -> void:
				for i in guards.size():
					board.call("_after", 0.5 + 0.55 * i, func() -> void:
						if i < guards.size():
							board.call("_snd", "jar_down", _house().global_position + Vector3(0, 30, 0), -4.0)
							_draw_round(guards[i], 0.36))},
		# The one at the wall has read his. He listens again.
		{"from": last.global_position + out * 4.4 + side * 1.2 + Vector3(0, 1.3, 0), "to": last.global_position + out * 3.7 + side * 1.0 + Vector3(0, 1.2, 0), "look": last.global_position + Vector3(0, 1.05, 0), "time": 4.4, "fov": 36.0,
			"call": func() -> void: board.call("_after", 1.8, func() -> void: board.call("_snd", "knock_1", last.global_position - out * 1.2, -2.0))}]
	if not alone:
		shots.append({"time": 3.6, "fov": 32.0, "ease": "hold", "dof": "look",
			"setup": func() -> Dictionary:
				_her.face(_p(SPOT + Vector2(-2, 6)))
				var f := _her.face_point()
				var o := (_p(SPOT + Vector2(-2, 6)) - spot()).normalized()
				return {"from": f + o * 2.8 + Vector3(-0.3, 0.05, 0), "look": f},
			"call": func() -> void:
				_her.express(&"happy")
				board.call("_after", 0.5, func() -> void: _her.speak("derpyhooves/lantern_muffin", "It looks like a muffin.", cin))})
	await cin.play(shots, {"freeze": [player], "host": ranch})
	player.visible = true
	board.call("finish", &"lantern")
	state = DONE
	strike()
