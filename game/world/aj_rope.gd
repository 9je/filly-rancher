extends "res://world/kept_story.gd"
## APPLEJACK'S ROPE. Her own story, once she lives with you: the pasture behind the barn.
## Day 1: the pigs are out. An arrow hangs over the next one: get near, press, and it is caught. What the rope then does
## is the joke, another each time (owner 2026-12-26: "too complex for no reward"). They will not go near the stump.
## How it ends is hers: Applejack's "Day" Off (S6E10, looked up on mlp.fandom.com 2026-12-26). She feeds the pigs by
## a routine that opens and shuts the gate, babbles, and does "the chicken dance! To show 'em that if they didn't get
## to eatin' their food, the chickens would." It fixed something once, and nopony has needed it in years.
## Day 2: so the stump goes. Two taps of her hoof and heave, together, seven times. There is a well under it that
## nopony dug.
## Day 3: the rope goes down. Something bumps it: let go then. A pail; a bow; and a hat like the one on her head.
## She asks you something. You can nod, or walk away.
## Each day she pays you in front of you: a bag of bits and a basket of her apples (owner: "and we got nothing"; it
## was 25 bits a pig, in the corner, in the middle of the chase).
## What stays: the stump, then the well with boards over it, the pigs, and a hat on a post.
## flags aj_done, aj_told.

const CallsYou := preload("res://world/calls_you.gd")
const GroundCue := preload("res://world/ground_cue.gd")
const LensScript := preload("res://world/show_cam.gd")

const FIELD := Vector2(-112.0, -26.5)
const STUMP := Vector2(-116.0, -31.5)
const PIGS := 5
## Where they graze while Fluttershy's little ones are about (owner, 2026-12-24: "pigs ... are in way of fluttershy
## bringing bunnies over"). The way from her blanket to the house goes right across this field, and her front door
## is by the stump. Off it by twice a pig's walk, whoever was here first.
const ASIDE := Vector2(-104.5, -23.0)
const ASIDE_R := 1.8
const Strays := preload("res://world/strays.gd")
const NAMES: Array[String] = ["That one's Breakfast.", "Her boy, Lunch.", "Brunch. He's shy.", "Snack! C'mere, Snack!", "Don't ask about Supper."]
## How far the pigs keep from the stump, and from you.
const SHY := 4.2
const SCARE := 6.0
## The rope reaches this far, and never misses what the arrow is on.
const REACH := 5.0
const HEAVES := 7
const BEAT := 0.62
const CLOSE := 0.3
const DEEP := 14.0
const THINGS: Array[StringName] = [&"aj_pail", &"ribbon_bow", &"aj_hat"]
## What she hands over, a day each: as other days of this size pay (rainboom_day.gd, cider_race.gd).
const BITS: Array[int] = [150, 175, 200]
const APPLES: Array[int] = [10, 15, 20]
## Their trough, and where each eats at it.
const TROUGH := Vector2(-105.8, -29.1)

enum { IDLE, FLY, HELD }

## The probe reads these.
var pigs: Array[Dictionary] = []
var caught := 0
var rope := IDLE
## The pig the arrow is on.
var mark := -1
var held := -1
var pulls := 0
var beat_in := 0.0
var depth := 0.0
var bump := false
var things := 0
var asks := false

var _home: Node3D
var _home_for := ""
var _loop: MeshInstance3D
var _line: MeshInstance3D
var _line2: MeshInstance3D
var _ring: Decal
var _arrow: Sprite3D
var _call_t := 0.0
var _beat_n := 0
var _heaved := false
var _stump: Node3D
var _next_bump := 0.0
var _hook: Node3D
var _busy := false
var _snorts := 0.0
## The one that looks up from its supper.
var _stare := -1
## Where you are held while the rope has its joke, which way you look, and how.
var _stood := Vector3.ZERO
var _toward := 0.0
var _pose := &"idle"
var _aside := false


func _init() -> void:
	name = "AjRope"
	HER = &"applejack"
	KEY = "aj"
	card = "Applejack has a rope"


func place() -> Vector2:
	return FIELD + Vector2(4.5, 0.5)


# --- what stands there -----------------------------------------------------------------------------------------------

func _keep() -> void:
	if state == BUSY or state == PLAY:
		return
	var done := int(_var("aj_n", 0))
	var far := _far(_g(FIELD))
	var want := "" if far > 85.0 or done == 0 and not penned() else "%d" % done
	if want == "" and far < 85.0 and _home_for == "0":
		want = "0"
	if want == _home_for:
		return
	if _home != null:
		_home.queue_free()
	_home = null
	_stump = null
	pigs = []
	_home_for = want
	if want == "":
		return
	_home = Node3D.new()
	add_child(_home)
	if done < 2:
		_stump = _prop(_home, &"aj_stump", _g(STUMP))
	else:
		_well(true)
	if done >= 3:
		_prop(_home, &"aj_post", _g(STUMP + Vector2(1.9, 0.9)))
		_prop(_home, &"aj_hat", _g(STUMP + Vector2(1.93, 0.9), 0.93), 0.4).rotation.z = 0.12
	# (Low enough for a pig: made for Appleloosa's buffalo.)
	_prop(_home, &"ap_trough", _g(TROUGH)).scale.y = 0.55
	for i in 9:
		_prop(_home, &"heap_apple", _g(TROUGH + Vector2(-1.0 + 0.25 * i, 0.12 * (i % 3 - 1)), 0.36), i, 1.5)
	for i in PIGS:
		_pig(i, done > 0)


func _well(boards: bool) -> void:
	_prop(_home, &"aj_hole", _g(STUMP))
	if boards:
		_prop(_home, &"aj_boards", _g(STUMP), 0.2).name = "Boards"


## Fluttershy has asked, and hers are on the lawn, on their way or at home.
func _little_ones() -> bool:
	if state in [BUSY, PLAY] or ranch == null or not is_instance_valid(ranch.get("_strays")):
		return false
	return int((ranch.get("_strays") as Node).get("state")) != Strays.CLOSED


func _pig(i: int, tame: bool) -> void:
	var a := TAU * i / PIGS + 0.4
	var m := _prop(_home, &"aj_pig", _g(FIELD + Vector2(cos(a), sin(a) * 0.7) * 5.0), a, [1.0, 0.78, 0.9, 0.84, 1.18][i])
	# Out of the shot of anypony else's scene (stage_actor.gd clear_set).
	m.add_to_group(&"loose_animal")
	if _little_ones():
		m.global_position = _g(ASIDE + Vector2.from_angle(TAU * i / PIGS) * ASIDE_R)
	pigs.append({"m": m, "to": m.global_position, "wait": randf() * 2.0, "got": tame, "step": 0.0})


func _at_trough(k: int) -> Vector2:
	return TROUGH + Vector2(-1.2 + 0.6 * k, -1.0)


func _run_pig(k: int, delta: float) -> void:
	var p: Dictionary = pigs[k]
	var m: Node3D = p["m"]
	var at := m.global_position
	var to: Vector3 = p["to"]
	var quick := 1.1 if p["got"] else 1.7
	p["wait"] -= delta
	var off := (at - player.global_position) * Vector3(1, 0, 1)
	var eats: bool = p["got"] and state in [BUSY, PLAY] and n == 0
	if k == held or p.get("led", false):
		to = at
	elif eats:
		to = _g(_at_trough(k))
		quick = 3.4
	elif state == PLAY and n == 0 and k == PIGS - 1 and caught < PIGS - 1:
		# Supper runs from nopony.
		to = at
	elif not p["got"] and off.length() < SCARE and state == PLAY:
		quick = 3.8
		to = at + off.normalized().rotated(Vector3.UP, 0.7 * sin(_t * 1.3 + k)) * 3.0
		p["to"] = to
		p["wait"] = 0.6
	elif _aside and Vector2(to.x, to.z).distance_to(ASIDE) > ASIDE_R + 0.1:
		# At a trot, each to a place of its own.
		p["to"] = _g(ASIDE + Vector2.from_angle(TAU * k / PIGS) * ASIDE_R)
		to = p["to"]
		quick = 2.6
	elif at.distance_to(to) < 0.4 and p["wait"] <= 0.0 and _aside:
		p["to"] = _g(ASIDE + Vector2.from_angle(TAU * k / PIGS + randf_range(-0.5, 0.5)) * ASIDE_R)
		p["wait"] = randf_range(2.0, 6.0)
	elif at.distance_to(to) < 0.4 and p["wait"] <= 0.0:
		var a := randf() * TAU
		p["to"] = _g(FIELD + Vector2(cos(a), sin(a)) * randf() * 7.5)
		p["wait"] = randf_range(1.0, 4.0)
	var way := (to - at) * Vector3(1, 0, 1)
	var goes := 5.0 if k == held or p.get("led", false) else 0.0
	if eats and way.length() <= 0.35:
		m.rotation.y = lerp_angle(m.rotation.y, PI, clampf(delta * 8.0, 0.0, 1.0))
	if way.length() > (0.1 if eats else 0.35):
		var step := way.normalized() * quick * delta
		var next := Vector2(at.x + step.x, at.z + step.z)
		# Never by the stump; never out of the pasture.
		var from := next - STUMP
		if from.length() < SHY:
			next = STUMP + from.normalized() * SHY
			p["to"] = _g(FIELD)
		var mid := next - FIELD
		if mid.length() > 9.0:
			next = FIELD + mid.normalized() * 9.0
			if k != held:
				p["to"] = _g(FIELD - mid.normalized().rotated(0.8) * 4.0)
		goes = Vector2(next.x - at.x, next.y - at.z).length() / maxf(delta, 0.001)
		m.global_position = _g(next)
		m.rotation.y = lerp_angle(m.rotation.y, atan2(-way.x, -way.z), clampf(delta * 8.0, 0.0, 1.0))
	p["step"] += delta * (4.0 + goes * 3.4) if goes > 0.2 else 0.0
	var sw := sin(p["step"]) * clampf(goes * 0.35, 0.0, 0.7)
	for l: Array in [["LegFL", 1.0], ["LegBR", 1.0], ["LegFR", -1.0], ["LegBL", -1.0]]:
		(m.find_child(l[0], true, false) as Node3D).rotation.x = sw * float(l[1])
	(m.find_child("Head", true, false) as Node3D).rotation.x = 0.1 * sin(_t * 2.0 + k) - (0.3 if goes > 2.5 else 0.0) if not eats or goes > 0.2 or _stare == k else 0.32 + 0.16 * sin(_t * 13.0 + k)
	(m.find_child("Tail", true, false) as Node3D).rotation.z = 0.5 * sin(_t * (12.0 if goes > 2.0 else 3.0) + k)


# --- she --------------------------------------------------------------------------------------------------------------

func _lay() -> void:
	her = StageActor.spawn(_set, HER, _g(place()))
	her.face(_g(place() + Vector2(8, 1)))
	her.express(&"happy", 0.0)
	_call_t = 1.0


func _struck() -> void:
	player.set_physics_process(true)
	if rope != IDLE:
		_free()
	rope = IDLE
	held = -1
	asks = false
	_busy = false
	mark = -1
	_stare = -1
	for x: Variant in [_loop, _line, _line2, _ring, _arrow]:
		if x != null and is_instance_valid(x):
			x.queue_free()
	_loop = null
	_line = null
	_line2 = null
	_ring = null
	_arrow = null
	# Laid out again as it now is.
	_home_for = "?"


func offer(_from: Vector3) -> String:
	if Cinematic.is_playing() or her == null or _busy:
		return ""
	if state == WAITS:
		return ["rope pigs with Applejack", "pull the stump", "let the rope down"][n] if _far(her.global_position) < 3.2 else ""
	if state == PLAY:
		if asks:
			return "nod" if _far(her.global_position) < 4.5 else ""
		match n:
			0:
				return "rope it" if rope == IDLE and _near() else ""
			1:
				return "heave"
			2:
				return "hold to let it down"
	return ""


func use() -> bool:
	if offer(player.global_position) == "":
		return false
	if state == WAITS:
		_begin()
	elif asks:
		_told(true)
	elif n == 0:
		_throw()
	elif n == 1:
		_heave()
	return true


func _begin() -> void:
	state = BUSY
	her.face(player.global_position)
	await film([_on_her(4.4, 0.6, 2.8, func() -> void:
		her.express([&"grin", &"happy", &"worried"][n], 0.1)
		_after(0.5, func() -> void: _speak(["pigs", "stump", "warm"][n], ["Caught me fair. Now help me catch pigs!", "Pigs won't go near it. Let's see why.", "It blows warm. Wells don't."][n])))], her.global_position)
	if her == null:
		return
	her.clip(&"idle")
	_line = _rope_mesh()
	caught = 0
	pulls = 0
	things = 0
	_t = 0.0
	match n:
		0:
			_line2 = null
			_loop = MeshInstance3D.new()
			var t := TorusMesh.new()
			t.inner_radius = 0.6
			t.outer_radius = 0.66
			t.rings = 28
			t.ring_segments = 8
			_loop.mesh = t
			_loop.material_override = _line.material_override
			_set.add_child(_loop)
			_loop.visible = false
			_ring = GroundCue.make(Color(1.0, 0.8, 0.2), 0.95, 1.6)
			_set.add_child(_ring)
			_arrow = Sprite3D.new()
			_arrow.texture = GroundCue.picture(&"arrow")
			_arrow.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			_arrow.no_depth_test = true
			_arrow.render_priority = 5
			_arrow.modulate = Color(1.0, 0.8, 0.2)
			_arrow.pixel_size = 1.1 / GroundCue.SIZE
			_set.add_child(_arrow)
			for p in pigs:
				p["got"] = false
			her.global_position = _g(FIELD + Vector2(7.6, 1.5))
			her.face(_g(FIELD))
		1:
			_line2 = _rope_mesh()
			_stand_to(STUMP + Vector2(0.9, 3.9), her)
			_stand_player(STUMP + Vector2(-0.9, 3.9))
			_beat_n = 0
			beat_in = 1.6
		2:
			var b := _home.find_child("Boards", true, false) as Node3D
			if b != null:
				b.global_position = _g(STUMP + Vector2(-2.4, -0.6), -0.24)
			_stand_to(STUMP + Vector2(1.5, 1.2), her)
			_stand_player(STUMP + Vector2(-0.5, 1.75))
			depth = 0.0
			_next_bump = 5.0
	state = PLAY


func _stand_to(at: Vector2, who: StageActor) -> void:
	who.global_position = _g(at)
	who.face(_g(STUMP))


func _stand_player(at: Vector2) -> void:
	var to := STUMP - at
	ranch.call("_place_player", _g(at, 0.03), atan2(-to.x, -to.y))
	player.velocity = Vector3.ZERO
	player.set_physics_process(false)


# --- the rope ----------------------------------------------------------------------------------------------------------

func _color(c: Color) -> void:
	(_line.material_override as StandardMaterial3D).albedo_color = c


func _process(delta: float) -> void:
	_t += delta
	if not pigs.is_empty() and _home != null and _far(_g(FIELD)) < 60.0:
		_aside = _little_ones()
		for k in pigs.size():
			_run_pig(k, delta)
	if her == null or Cinematic.is_playing():
		return
	if state == WAITS:
		_call_t -= delta
		if _call_t <= 0.0 and _far(her.global_position) < 20.0 and CallsYou.may(ranch, her):
			_call_t = 11.0
			BarkScript.pop(her, ["My pigs are out!", "Grab an end, sugarcube.", "Brought more rope."][n], 3.2, HER)
	if state != PLAY or _busy:
		return
	if asks:
		if _far(her.global_position) > 7.0:
			_told(false)
		return
	var down := InputMap.has_action(&"interact") and Input.is_action_pressed(&"interact")
	match n:
		0:
			_lasso()
		1:
			_tug(delta)
		2:
			_lower(delta, down)


# --- day one: pigs --------------------------------------------------------------------------------------------------------

## The arrow is on the nearest: gold, and green once the rope reaches. Supper is the last of them.
func _lasso() -> void:
	if rope != IDLE:
		return
	var was := mark
	mark = -1
	var near := INF
	for k in PIGS:
		if pigs[k]["got"] or k == PIGS - 1 and caught < PIGS - 1:
			continue
		# (Not from one to the other and back while two run side by side.)
		var d := _far((pigs[k]["m"] as Node3D).global_position) - (1.5 if k == was else 0.0)
		if d < near:
			near = d
			mark = k
	_arrow.visible = mark >= 0
	_ring.visible = mark >= 0
	if mark < 0:
		return
	var at := (pigs[mark]["m"] as Node3D).global_position
	var c := Color(0.45, 1.0, 0.4) if _near() else Color(1.0, 0.8, 0.2)
	GroundCue.set_color(_ring, c)
	_arrow.modulate = c
	_ring.global_position = at
	_arrow.global_position = at + Vector3(0, 2.0 + 0.22 * absf(sin(_t * 5.0)), 0)


func _near() -> bool:
	return mark >= 0 and _far((pigs[mark]["m"] as Node3D).global_position) < REACH


## `f` gets 0 to 1 over `secs`. False if the story was struck meanwhile.
func _over(secs: float, f: Callable) -> bool:
	var u := 0.0
	while u < 1.0:
		await get_tree().process_frame
		if not is_inside_tree():
			return false
		if get_tree().paused:
			continue
		if state != PLAY or _loop == null or not is_instance_valid(_loop):
			return false
		u = minf(1.0, u + get_process_delta_time() / secs)
		f.call(u)
		player.call("carry_to", _stood, true)
		player.call("carried_facing", _toward, 0.0, _pose)
	return true


## Look at this, past your own shoulder, unless your hand is on the view.
func _show(at: Vector3, secs: float) -> void:
	var rig: Node = ranch.get("_rig")
	if rig != null and rig.has_method("glance"):
		rig.call("glance", at, secs, 0.45)


func _look_on(at: Vector3) -> void:
	var rig: Node = ranch.get("_rig")
	if rig != null and rig.has_method("glance_on"):
		rig.call("glance_on", at)


## From where her head is drawn: her body turns inside `player`, which does not.
func _mouth() -> Vector3:
	var v := player.get("visuals") as Node3D
	var yaw := v.global_rotation.y if v != null else player.global_rotation.y
	return player.get_global_transform_interpolated().origin + Basis(Vector3.UP, yaw) * Vector3(0, 0.98, -0.72)


func _on_neck(m: Node3D, taut := true) -> void:
	_loop.scale = Vector3.ONE * 0.52 * m.scale.x
	_loop.global_position = m.global_position + Vector3(0, 0.45, 0) * m.scale.x
	_draw(_line, _mouth(), _loop.global_position, 0.0 if taut else 0.35, 0.05 if taut else 0.0)


func _throw() -> void:
	var k := mark
	var m: Node3D = pigs[k]["m"]
	rope = FLY
	_ring.visible = false
	_arrow.visible = false
	_loop.visible = true
	var off := m.global_position - player.global_position
	_stood = player.global_position
	_toward = atan2(-off.x, -off.z)
	_pose = &"idle"
	player.velocity = Vector3.ZERO
	player.call("face", _toward)
	_show(m.global_position, 6.0)
	SceneSound.play(ranch, &"whoosh_by", -14.0, 1.6)
	var from := _mouth() + Vector3(0, 1.0, 0)
	if not await _over(0.34, func(u: float) -> void:
			_loop.scale = Vector3.ONE * lerpf(1.2, 0.8, u)
			_loop.rotation.y = u * 6.0
			_loop.global_position = from.lerp(m.global_position + Vector3(0, 0.3, 0), u) + Vector3(0, sin(u * PI) * 0.9, 0)
			_draw(_line, _mouth(), _loop.global_position, 0.3)):
		return
	held = k
	rope = HELD
	SceneSound.play(ranch, &"pinkie_squeak", -2.0, 0.7)
	SceneSound.play(ranch, &"rope_twang", -4.0)
	var went: bool
	match caught:
		0:
			went = await _yank([k])
		1:
			went = await _dragged(k)
		2:
			# Two for one.
			var other := -1
			for i in PIGS - 1:
				if i != k and not pigs[i]["got"]:
					other = i
			went = await _yank([k, other])
		_:
			went = await _supper_wont(k)
	if not went:
		return
	held = -1
	_loop.visible = false
	(_line.mesh as ImmediateMesh).clear_surfaces()
	_free()
	rope = IDLE
	if caught == PIGS:
		_busy = true
		get_tree().create_timer(1.6, false).timeout.connect(_supper_time)


func _got(k: int) -> void:
	pigs[k]["got"] = true
	pigs[k]["led"] = false
	caught += 1
	BarkScript.pop(her, NAMES[k], 2.4, HER)
	her.clip(&"nod")


## One tug, and over your head it goes.
func _yank(which: Array) -> bool:
	var ms := which.map(func(k: int) -> Node3D: return pigs[k]["m"])
	for k: int in which:
		pigs[k]["led"] = true
	if which.size() > 1:
		# The other was only standing there.
		var a: Vector3 = ms[1].global_position
		var b := _g(Vector2(ms[0].global_position.x + 0.7, ms[0].global_position.z + 0.2))
		if not await _over(0.35, func(u: float) -> void:
				ms[1].global_position = a.lerp(b, u) + Vector3(0, sin(u * PI) * 0.5, 0)
				_on_neck(ms[0])):
			return false
		SceneSound.play(ranch, &"pinkie_squeak", -2.0, 0.9)
	_pose = &"rear"
	SceneSound.play(ranch, &"fall_whistle", -12.0, 1.5)
	var from := ms.map(func(m: Node3D) -> Vector3: return m.global_position)
	if not await _over(1.05, func(u: float) -> void:
			for i in ms.size():
				var m: Node3D = ms[i]
				m.global_position = (from[i] as Vector3).lerp(_g(_at_trough(which[i])), u) + Vector3(0, sin(u * PI) * (3.4 + 0.7 * i), 0)
				m.rotation = Vector3(-u * TAU, PI, 0)
			_look_on(ms[0].global_position)
			if u < 0.55:
				_on_neck(ms[0])
			else:
				_loop.visible = false
				(_line.mesh as ImmediateMesh).clear_surfaces()):
		return false
	for i in ms.size():
		ms[i].rotation = Vector3(0, PI, 0)
		_dust(ms[i].global_position, 4)
		_got(which[i])
	_pose = &"idle"
	SceneSound.play(ranch, &"pinkie_boing", -4.0)
	SceneSound.play(ranch, &"rump_thud", -10.0, 1.5)
	return await _over(0.5, func(_u: float) -> void: pass)


## This one has you.
func _dragged(k: int) -> bool:
	var m: Node3D = pigs[k]["m"]
	pigs[k]["led"] = true
	var a := m.global_position
	var z := _g(_at_trough(k))
	# Once round the pasture on the way there.
	var mid := _g(FIELD + Vector2(1.0, 6.5))
	_pose = &"sit"
	SceneSound.play(ranch, &"rope_strain", -6.0)
	SceneSound.play(ranch, &"wall_slide", -8.0, 1.3)
	var puffs := [0.0]
	if not await _over(2.4, func(u: float) -> void:
			var p := a.lerp(mid, u).lerp(mid.lerp(z, u), u)
			p = _g(Vector2(p.x, p.z))
			var way := p - m.global_position
			if Vector2(way.x, way.z).length() > 0.005:
				m.rotation.y = atan2(-way.x, -way.z)
			m.global_position = p
			_look_on(p)
			var gap := (p - _stood) * Vector3(1, 0, 1)
			_toward = atan2(-gap.x, -gap.z)
			if gap.length() > 2.4:
				var q := p - gap.normalized() * 2.4
				_stood = _g(Vector2(q.x, q.z), 0.03)
			if u > puffs[0]:
				puffs[0] += 0.09
				_dust(player.global_position, 2)
			_on_neck(m)):
		return false
	SceneSound.play(ranch, &"rump_thud", -4.0)
	_got(k)
	return await _over(0.5, func(_u: float) -> void: pass)


## The big one. You heave; it thinks about it; then it goes, since it was going that way.
func _supper_wont(k: int) -> bool:
	var m: Node3D = pigs[k]["m"]
	SceneSound.play(ranch, &"rope_strain", -4.0)
	_pose = &"struggle"
	if not await _over(1.5, func(_u: float) -> void: _on_neck(m)):
		return false
	SceneSound.play(ranch, &"cluck", -6.0, 0.4)
	_pose = &"idle"
	if not await _over(0.7, func(_u: float) -> void: _on_neck(m, false)):
		return false
	_got(k)
	held = -1
	_loop.visible = false
	(_line.mesh as ImmediateMesh).clear_surfaces()
	return await _over(1.8, func(_u: float) -> void: _look_on(m.global_position))


func _free() -> void:
	player.call("let_go")
	var rig: Node = ranch.get("_rig")
	if rig != null and rig.has_method("glance"):
		rig.call("glance", player.global_position, 0.0)


## The dance (see the top): it is for the pigs, and the pigs have started.
func _supper_time() -> void:
	if state != PLAY:
		return
	state = BUSY
	(_line.mesh as ImmediateMesh).clear_surfaces()
	_loop.visible = false
	_ring.visible = false
	_arrow.visible = false
	for k in PIGS:
		(pigs[k]["m"] as Node3D).global_position = _g(_at_trough(k))
		(pigs[k]["m"] as Node3D).rotation = Vector3(0, PI, 0)
	var t := _g(TROUGH)
	her.global_position = _g(TROUGH + Vector2(0.6, 1.9))
	her.face(t)
	ranch.call("_place_player", _g(TROUGH + Vector2(-2.6, 1.7), 0.03), -PI * 0.3)
	await film([
		{"from": t + Vector3(0.1, 1.8, 6.0), "to": t + Vector3(0.0, 1.65, 5.4), "look": t + Vector3(0.1, 0.6, 0.0), "time": 3.0, "fov": 42.0, "with_you": true,
			"call": func() -> void:
				her.global_position = _g(TROUGH + Vector2(2.2, 0.9))
				her.face(t + Vector3(0.4, 0, 3.5))
				her.express(&"determined", 0.1)
				_after(0.4, func() -> void: _speak("dance", "Pigs won't eat without the dance."))},
		# From behind the pigs: her, and nothing held back.
		{"from": t + Vector3(-0.7, 1.55, -3.5), "to": t + Vector3(-0.5, 1.5, -3.1), "look": t + Vector3(0.3, 0.95, 1.9), "time": 3.8, "fov": 42.0, "with_you": true,
			"call": _chicken},
		{"from": t + Vector3(0.5, 1.5, 2.9), "to": t + Vector3(0.45, 1.4, 2.5), "look": t + Vector3(0.0, 0.45, -0.9), "time": 2.8, "fov": 44.0,
			"call": func() -> void:
				player.visible = false
				her.visible = false
				for i in 3:
					_after(0.2 + 0.4 * i, func() -> void: SceneSound.play(ranch, &"cluck", -8.0, 1.0 + 0.1 * i))
				_after(1.4, func() -> void:
					_stare = PIGS - 1)},
		_on_her(3.6, 0.5, 2.5, func() -> void:
			her.visible = true
			_stare = -1
			her.face(t)
			her.clip(&"idle")
			her.express(&"worried", 0.0)
			_after(0.9, func() -> void: _speak("ate", "...They been eatin' this whole time."))),
		_hand_over(TROUGH + Vector2(0.0, 3.2), "fair", "Fair's fair, partner."),
	], t, [_home])
	_paid()
	if her == null:
		return
	her.visible = true
	_busy = false
	her.clip(&"idle")
	her.express(&"happy", 0.1)
	her.face(_g(STUMP))
	_done()
	BarkScript.pop(her, "They never go by that stump.", 4.0, HER)


func _chicken() -> void:
	her.global_position = _g(TROUGH + Vector2(0.6, 1.9))
	her.face(_g(TROUGH))
	her.express(&"determined", 0.0)
	var yaw := her.rotation.y
	for i in 7:
		_after(0.15 + 0.5 * i, func() -> void:
			SceneSound.play(ranch, &"cluck", 0.0, [1.0, 1.2, 0.9, 1.3, 1.0, 1.25, 1.5][i])
			her.clip(&"hop" if i % 2 == 0 else &"rear", 0.05)
			her.squash(Vector3(0, 0, 1), 0.22, 0.2)
			var from := her.global_position
			var to := _g(TROUGH + Vector2([1.2, 0.2, -0.5, 0.3, 1.0, 0.3, 0.6][i], 1.9))
			var tw := her.create_tween()
			tw.tween_method(func(u: float) -> void:
				her.global_position = from.lerp(to, u) + Vector3(0, sin(u * PI) * 0.35, 0)
				her.rotation.y = yaw + (0.75 if i % 2 == 0 else -0.75) * sin(u * PI) + (TAU * u if i == 6 else 0.0), 0.0, 1.0, 0.4))


# --- what she pays -----------------------------------------------------------------------------------------------------------

## The two of you, and it lands at your hooves: a bag of bits, then a basket of her apples.
func _hand_over(at: Vector2, take: String, words: String) -> Dictionary:
	var c := _g(at)
	return {"from": c + Vector3(0.1, 1.5, 4.3), "to": c + Vector3(-0.2, 1.3, 3.5), "look": c + Vector3(-0.25, 0.75, 0.0), "time": 5.2, "fov": 40.0, "with_you": true,
		"call": func() -> void:
			player.visible = true
			# No pig walks in front of it.
			for k in pigs.size():
				if n > 0:
					(pigs[k]["m"] as Node3D).global_position = _g(ASIDE + Vector2.from_angle(TAU * k / PIGS) * ASIDE_R)
					pigs[k]["to"] = (pigs[k]["m"] as Node3D).global_position
					pigs[k]["wait"] = 8.0
			ranch.call("_place_player", _g(at + Vector2(-1.75, 0.0), 0.03), -PI * 0.5)
			her.visible = true
			her.global_position = _g(at + Vector2(1.6, 0.0))
			her.face(player.global_position)
			her.clip(&"idle")
			her.express(&"happy", 0.2)
			_after(0.3, func() -> void: _speak(take, words))
			_after(1.0, func() -> void: _lands(&"bit_bag", _g(at + Vector2(-0.55, 0.35)), 1.5, "+%d" % BITS[n], Color("ffd34e")))
			_after(2.3, func() -> void: _lands(&"basket", _g(at + Vector2(0.4, 0.75)), 0.8, "+%d" % APPLES[n], Color("ff7a66")))}


func _lands(id: StringName, to: Vector3, size: float, words: String, color: Color) -> void:
	var from := her.face_point()
	var m := _prop(_cues, id, from, 0.3, size)
	if id == &"basket":
		_prop(m, &"aj_heap", from + Vector3(0, 0.42 * size, 0), 0.0, 0.85)
	her.clip(&"nod")
	SceneSound.play(ranch, &"whoosh_by", -14.0, 1.4)
	var tw := m.create_tween()
	tw.tween_method(func(u: float) -> void:
		m.global_position = from.lerp(to, u) + Vector3(0, sin(u * PI) * 0.7, 0), 0.0, 1.0, 0.45)
	tw.tween_callback(func() -> void:
		SceneSound.play(ranch, &"rump_thud", -8.0, 1.3)
		var snd: Node = get_node_or_null(^"/root/Sound")
		if id == &"bit_bag" and snd != null:
			snd.call("play", &"coins_grant")
		for i in 8:
			_spills(id, to, size, TAU * i / 8.0 + 0.3)
		_says_much(words, to + Vector3(0, 0.62 + 0.3 * size, 0), color))
	tw.tween_property(m, "scale", Vector3(1.18, 0.8, 1.18) * size, 0.07)
	tw.tween_property(m, "scale", Vector3.ONE * size, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _spills(id: StringName, at: Vector3, size: float, a: float) -> void:
	var c: Node3D
	if id == &"bit_bag":
		c = MeshInstance3D.new()
		var disc := CylinderMesh.new()
		disc.top_radius = 0.07
		disc.bottom_radius = 0.07
		disc.height = 0.025
		(c as MeshInstance3D).mesh = disc
		var gold := StandardMaterial3D.new()
		gold.albedo_color = Color("ffcf3a")
		gold.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		(c as MeshInstance3D).material_override = gold
		_cues.add_child(c)
	else:
		c = _prop(_cues, &"heap_apple", at, a)
	var top := at + Vector3(0, 0.45 * size, 0)
	var far := 0.55 + 0.25 * absf(sin(a * 3.0))
	var to := at + Vector3(cos(a) * far, 0.05, sin(a) * far)
	c.global_position = top
	c.create_tween().tween_method(func(u: float) -> void:
		c.global_position = top.lerp(to, u) + Vector3(0, sin(u * PI) * 0.6, 0)
		c.rotation = Vector3(u * TAU, a, 0), 0.0, 1.0, 0.5)


func _says_much(words: String, at: Vector3, color: Color) -> void:
	var l := Label3D.new()
	l.text = words
	l.font = BarkScript.MenuStyleScript.title_font()
	l.font_size = 120
	l.outline_size = 40
	l.pixel_size = 0.0034
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.render_priority = 20
	l.outline_render_priority = 19
	l.modulate = color
	l.outline_modulate = Color(0.25, 0.12, 0.3)
	_cues.add_child(l)
	l.global_position = at
	l.scale = Vector3.ONE * 0.2
	var tw := l.create_tween().set_parallel()
	tw.tween_property(l, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "global_position", at + Vector3(0, 0.2, 0), 0.4)


## Into the purse and the pantry, once the picture is yours again (and if you skipped it).
func _paid() -> void:
	_pay(BITS[n])
	((ranch.get("_game_state") as Object).get("inventory") as Object).call("add", &"apple", APPLES[n])
	ranch.call("_toast", "+%d apples" % APPLES[n])


# --- day two: the stump ------------------------------------------------------------------------------------------------------

## Tap, tap, heave.
func _tug(delta: float) -> void:
	beat_in -= delta
	var k := 2 if beat_in > BEAT else 1 if beat_in > 0.0 else 0
	if beat_in < BEAT * 2.0 and _beat_n < 1:
		_beat_n = 1
		_tap()
	if beat_in < BEAT and _beat_n < 2:
		_beat_n = 2
		_tap()
	if beat_in <= 0.0 and _beat_n < 3:
		_beat_n = 3
		her.clip(&"rear", 0.05)
		SceneSound.play(ranch, &"boulder_plonk", -12.0, 1.4)
		BarkScript.pop(her, "Heave!", 0.8)
	if beat_in < -CLOSE and _beat_n < 4:
		_beat_n = 4
		if not _heaved:
			_slip()
	if beat_in < -0.75:
		beat_in = BEAT * 2.0 + maxf(0.15, 0.7 - 0.08 * pulls)
		_beat_n = 0
		_heaved = false
		her.clip(&"idle", 0.1)
	var tight := beat_in < 0.1
	var end := _g(STUMP, 0.5)
	var lean := 0.04 if tight else 0.0
	_draw(_line, _mouth(), end + Vector3(-0.5, 0, 0.35), 0.0 if tight else 0.16, lean)
	_draw(_line2, her.face_point() - Vector3(0, 0.12, 0), end + Vector3(0.5, 0, 0.35), 0.0 if tight else 0.16, lean)
	var up := float(pulls) / HEAVES
	_stump.rotation.x = lerpf(_stump.rotation.x, up * 0.5 + (0.05 if tight and _heaved else 0.0), clampf(delta * 9.0, 0.0, 1.0))
	_stump.global_position.y = lerpf(_stump.global_position.y, _g(STUMP).y + up * 0.24, clampf(delta * 9.0, 0.0, 1.0))


func _tap() -> void:
	SceneSound.play(ranch, &"rock_plonk", -9.0, 1.2)
	her.squash(Vector3(0, 0, 1), 0.1, 0.12)


func _heave() -> void:
	if _heaved or _beat_n == 4:
		return
	if absf(beat_in) > CLOSE:
		# Too soon.
		if beat_in < BEAT * 2.0:
			_heaved = true
			_slip()
		return
	_heaved = true
	pulls += 1
	SceneSound.play(ranch, &"wall_slide", -12.0, 0.7 + 0.05 * pulls)
	_dust(_g(STUMP), 5)
	var at := player.global_position
	var back := player.global_basis.z * 0.09
	player.global_position = at + back
	her.global_position += (her.global_position - _g(STUMP)).normalized() * Vector3(1, 0, 1) * 0.09
	if pulls >= HEAVES:
		_busy = true
		_out()


func _slip() -> void:
	pulls = maxi(0, pulls - 1) if pulls > 1 else pulls
	SceneSound.play(ranch, &"pinkie_boing", -14.0, 0.8)
	her.express(&"worried", 0.1)
	if randf() < 0.5:
		BarkScript.pop(her, "On the third, partner.", 1.6, HER)


func _dust(at: Vector3, many: int) -> void:
	for i in many:
		var b := GameProps.make(&"puff")
		_set.add_child(b)
		GameProps.tint(b, Color("c9a277"), 0.2)
		var a := TAU * i / many + randf()
		b.global_position = at + Vector3(cos(a) * 0.7, 0.15, sin(a) * 0.7)
		b.scale = Vector3.ONE * 0.5
		var tw := b.create_tween().set_parallel()
		tw.tween_property(b, "global_position", b.global_position + Vector3(cos(a) * 0.9, 0.5, sin(a) * 0.9), 0.6).set_ease(Tween.EASE_OUT)
		tw.tween_property(b, "scale", Vector3.ONE * 0.02, 0.6).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(b.queue_free)


func _out() -> void:
	state = BUSY
	var s := _g(STUMP)
	(_line.mesh as ImmediateMesh).clear_surfaces()
	(_line2.mesh as ImmediateMesh).clear_surfaces()
	_well(false)
	var shots: Array = [
		{"from": s + Vector3(-5.6, 1.7, 3.4), "to": s + Vector3(-5.0, 1.5, 3.2), "look": s + Vector3(0, 0.9, 1.4), "time": 2.6, "fov": 46.0,
			"call": func() -> void:
				SceneSound.play(ranch, &"boulder_plonk", 0.0, 0.8)
				_dust(s, 9)
				var tw := _stump.create_tween()
				tw.tween_method(func(u: float) -> void:
					_stump.global_position = s + Vector3(-2.6 * u, sin(u * PI) * 2.6, -3.0 * u)
					_stump.rotation = Vector3(0.5 - u * 2.4, 0, u * 0.8), 0.0, 1.0, 0.95)
				tw.tween_callback(func() -> void: SceneSound.play(ranch, &"rump_thud", -2.0, 0.7))},
		# What it stood on.
		{"from": s + Vector3(1.9, 2.3, 2.6), "to": s + Vector3(1.1, 2.6, 1.7), "look": s, "time": 5.0, "fov": 44.0,
			"call": func() -> void:
				player.visible = false
				her.global_position = _g(STUMP + Vector2(-1.7, 0.4))
				her.face(s)
				her.clip(&"look")
				SceneSound.play(_cues, &"hush", -4.0)},
		_on_her(5.2, 0.7, 2.7, func() -> void:
			her.express(&"worried", 0.2)
			_after(0.7, func() -> void: _speak("well", "That ain't our well."))
			_after(3.0, func() -> void: SceneSound.play(ranch, &"tw_under", -8.0, 0.9))),
		_hand_over(STUMP + Vector2(0.6, 4.6), "earned", "You pulled your weight."),
	]
	await film(shots, s, [_home])
	player.set_physics_process(true)
	_paid()
	if her == null:
		return
	_busy = false
	_prop(_home, &"aj_boards", s, 0.2).name = "Boards"
	her.clip(&"idle")
	_done()
	BarkScript.pop(her, "Don't let the pigs near it.", 3.4, HER)


# --- day three: down ----------------------------------------------------------------------------------------------------------

func _lower(delta: float, down: bool) -> void:
	var s := _g(STUMP)
	var was := bump
	if down:
		depth += delta * 2.6
		_snorts -= delta
		if _snorts <= 0.0:
			_snorts = 0.8
			SceneSound.play(ranch, &"spin_swish", -22.0, 0.6)
	elif depth > 0.05:
		if bump:
			_hooked()
			return
		depth = maxf(0.0, depth - delta * 7.0)
		if depth < 0.05:
			_next_bump = _where()
	# It bumps something: a moment to let go.
	bump = depth > _next_bump and depth < _next_bump + 2.0
	if bump and not was and down:
		SceneSound.play(ranch, &"rock_plonk", -4.0, 0.7)
		if things == 0:
			BarkScript.pop(her, "Felt that? Let go!", 1.4, HER)
	if depth > _next_bump + 2.0 and was:
		BarkScript.pop(her, "Went right by it.", 1.8, HER)
	if depth > DEEP + 4.0:
		depth = DEEP + 4.0
	var top := s + Vector3(0, 1.15, 0.1)
	_draw(_line, _mouth(), top, 0.05)
	var sway := Vector3(sin(_t * 1.7) * 0.05, 0, cos(_t * 1.3) * 0.05)
	if bump:
		sway += Vector3(sin(_t * 43.0), 0, cos(_t * 37.0)) * 0.09
	if _line2 == null:
		_line2 = _rope_mesh()
	_draw(_line2, top, s + Vector3(0, 1.15 - minf(1.9, 0.4 + depth), 0) + sway, 0.0)
	_color(Color("e2543c") if bump else Color("e9c98a"))


func _where() -> float:
	return [5.0, 8.5, 12.0][mini(things, 2)] + randf_range(-1.2, 1.2)


func _hooked() -> void:
	_busy = true
	bump = false
	_color(Color("e9c98a"))
	var id := THINGS[things]
	var s := _g(STUMP)
	_hook = _prop(_set, id, s + Vector3(0, -0.8, 0), 0.6, 1.0 if id != &"ribbon_bow" else 1.5)
	if id == &"ribbon_bow":
		GameProps.tint(_hook, Color("ffd34e"))
	SceneSound.play(ranch, &"wall_slide", -14.0, 1.3)
	if things == 2:
		_the_hat()
		return
	var tw := _hook.create_tween()
	tw.tween_method(func(u: float) -> void:
		_hook.global_position = s + Vector3(0, lerpf(-0.8, 0.75, u), 0)
		_hook.rotation.y = u * 5.0
		_draw(_line2, s + Vector3(0, 1.15, 0.1), _hook.global_position + Vector3(0, 0.4, 0), 0.0), 0.0, 1.0, 1.5)
	tw.tween_callback(func() -> void:
		her.express(&"worried" if things == 1 else &"happy", 0.2)
		BarkScript.pop(her, ["Sunny Acres' pail. Huh.", "Somepony'll want that back."][things], 3.2, HER))
	tw.tween_interval(2.6)
	tw.tween_method(func(u: float) -> void: _hook.global_position = s + Vector3(2.0 * u + 0.4 * things * u, 0.75 + sin(u * PI) * 0.6 - 0.62 * u, 0.2 * u - 0.6 * things * u), 0.0, 1.0, 0.6)
	tw.tween_callback(func() -> void:
		things += 1
		depth = 0.0
		_next_bump = _where()
		_busy = false)


func _the_hat() -> void:
	state = BUSY
	var s := _g(STUMP)
	things = 3
	(_line.mesh as ImmediateMesh).clear_surfaces()
	var hat := _hook
	_stand_to(STUMP + Vector2(1.6, 0.2), her)
	her.clip(&"idle")
	var shots: Array = [
		{"from": s + Vector3(-1.0, 1.25, 3.0), "to": s + Vector3(-0.7, 1.15, 2.5), "look": s + Vector3(0.2, 0.7, 0), "time": 5.2, "fov": 36.0,
			"call": func() -> void:
				player.visible = false
				SceneSound.play(_cues, &"hush", -4.0)
				var tw := hat.create_tween()
				tw.tween_method(func(u: float) -> void:
					hat.global_position = s + Vector3(0, lerpf(-0.7, 0.72, u), 0)
					hat.rotation = Vector3(0.25 * (1.0 - u), u * 4.2, 0.2 * (1.0 - u))
					_draw(_line2, s + Vector3(0, 2.4, 0.1), hat.global_position + Vector3(0, 0.24, 0), 0.0), 0.0, 1.0, 3.6).set_trans(Tween.TRANS_SINE)},
		_on_her(6.4, 0.75, 2.7, func() -> void:
			# The rope would be a pole across her face.
			(_line2.mesh as ImmediateMesh).clear_surfaces()
			her.express(&"happy", 0.1)
			_after(0.5, func() -> void: _speak("hat", "Hey! That's my hat."))
			_after(3.6, func() -> void:
				her.express(&"worried", 0.5)
				_speak("on", "...Mine's on my head."))),
		# The two of them.
		{"from": s + Vector3(-1.9, 1.45, 1.9), "to": s + Vector3(-1.5, 1.4, 1.5), "look": s + Vector3(0.95, 1.0, 0.1), "time": 6.6, "fov": 38.0,
			"call": func() -> void:
				hat.global_position = s + Vector3(0, 0.95, 0)
				_draw(_line2, s + Vector3(0, 2.6, 0.1), hat.global_position + Vector3(0, 0.24, 0), 0.0)
				her.express(&"sad", 1.2)
				_after(1.8, func() -> void: _speak("spare", "Pa always had a spare."))},
	]
	await film(shots, s, [_home])
	if her == null:
		return
	hat.global_position = _g(STUMP + Vector2(0.9, 1.9), 0.0)
	hat.rotation = Vector3(0, 0.5, 0)
	(_line2.mesh as ImmediateMesh).clear_surfaces()
	player.set_physics_process(true)
	ranch.call("_place_player", _g(STUMP + Vector2(1.4, 3.6), 0.05), 0.0)
	her.global_position = _g(STUMP + Vector2(1.6, 0.9))
	her.face(player.global_position)
	await film([_on_her(4.6, -0.5, 2.6, func() -> void: _after(0.6, func() -> void: _speak("tell", "You'd tell me. If you knew.")))], s, [_home])
	if her == null:
		return
	her.clip(&"idle")
	_busy = false
	state = PLAY
	asks = true


## You nod, or you go.
func _told(yes: bool) -> void:
	asks = false
	state = BUSY
	if yes:
		_flag("aj_told")
		her.face(player.global_position)
		var a: AnimationPlayer = player.call("get_animation_player") if player.has_method("get_animation_player") else null
		var p := player.global_position
		var b := player.global_basis
		await film([
			{"from": p + b * Vector3(1.5, 1.3, -2.5), "look": p + Vector3(0, 1.0, 0), "time": 2.6, "fov": 34.0,
				"call": func() -> void:
					# She is where the camera would look through.
					her.visible = false
					if a != null and a.has_animation(&"nod"):
						a.play(&"nod", 0.15)},
			_on_her(5.4, 0.6, 2.7, func() -> void:
				her.visible = true
				her.express(&"sad", 0.6)
				_after(1.6, func() -> void: _speak("knew", "Figured it wasn't the fishin'.")))], her.global_position, [_home])
	await film([_hand_over(STUMP + Vector2(0.6, 4.6), "pa_paid", "Pa paid his help. So do I.")], _g(STUMP), [_home])
	_paid()
	if her == null:
		return
	her.visible = true
	_hook.queue_free()
	var post := _g(STUMP + Vector2(1.9, 0.9))
	her.global_position = _g(STUMP + Vector2(3.4, 1.4))
	her.face(post)
	_prop(_home, &"aj_post", post)
	_prop(_home, &"aj_hat", post + Vector3(0.03, 0.93, 0), 0.4).rotation.z = 0.12
	var boards := _home.find_child("Boards", true, false) as Node3D
	if boards != null:
		boards.global_position = _g(STUMP)
	her.express(&"happy" if yes else &"worried", 0.4)
	her.clip(&"idle")
	if yes:
		_flag("aj_ready")
	_done()
	BarkScript.pop(her, "When you go down there, I'm in." if yes else "Right. Supper, then.", 4.0, HER)
