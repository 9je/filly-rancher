extends "res://world/kept_story.gd"
## APPLEJACK'S ROPE. Her own story, once she lives with you: the pasture behind the barn.
## Day 1: the pigs are out. Hold E to swing the rope, let go when the ring is on one; let it run while the rope is red,
## reel while it hangs.  They will not go near the stump.
## Day 2: so the stump goes. Two taps of her hoof and heave, together, seven times. There is a well under it that
## nopony dug.
## Day 3: the rope goes down. Something bumps it: let go then. A pail; a bow; and a hat like the one on her head.
## She asks you something. You can nod, or walk away.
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
const SCARE := 4.0
const REACH := Vector2(2.6, 9.0)
const LOOP := 1.15
const HEAVES := 7
const BEAT := 0.62
const CLOSE := 0.3
const DEEP := 14.0
const THINGS: Array[StringName] = [&"aj_pail", &"ribbon_bow", &"aj_hat"]
const PAY := 25

enum { IDLE, SWING, FLY, HELD }

## The probe reads these.
var pigs: Array[Dictionary] = []
var caught := 0
var rope := IDLE
var aim := Vector3.ZERO
var held := -1
var strain := false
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
var _len := 0.0
var _wrong := 0.0
var _call_t := 0.0
var _beat_n := 0
var _heaved := false
var _stump: Node3D
var _next_bump := 0.0
var _hook: Node3D
var _busy := false
var _snorts := 0.0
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


func _run_pig(k: int, delta: float) -> void:
	var p: Dictionary = pigs[k]
	var m: Node3D = p["m"]
	var at := m.global_position
	var to: Vector3 = p["to"]
	var quick := 1.1 if p["got"] else 1.7
	p["wait"] -= delta
	var off := (at - player.global_position) * Vector3(1, 0, 1)
	if k == held:
		# It runs from you as far as the rope lets it, or stands and pants.
		to = at + off.normalized() * 2.0 if strain else at
		quick = 3.6
	elif not p["got"] and off.length() < SCARE and state == PLAY:
		quick = 4.4 if k < PIGS - 1 else 5.4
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
		var home := FIELD + (Vector2(5.0, 1.5) if p["got"] and state == PLAY else Vector2.ZERO)
		p["to"] = _g(home + Vector2(cos(a), sin(a)) * randf() * (2.4 if p["got"] and state == PLAY else 7.5))
		p["wait"] = randf_range(1.0, 4.0)
	if k != held and not p["got"] and state == PLAY and rope in [SWING, FLY]:
		# What is it doing up there?
		quick *= 0.45
	var way := (to - at) * Vector3(1, 0, 1)
	var goes := 0.0
	if way.length() > 0.35:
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
	(m.find_child("Head", true, false) as Node3D).rotation.x = 0.1 * sin(_t * 2.0 + k) - (0.3 if goes > 2.5 else 0.0)
	(m.find_child("Tail", true, false) as Node3D).rotation.z = 0.5 * sin(_t * (12.0 if goes > 2.0 else 3.0) + k)


# --- she --------------------------------------------------------------------------------------------------------------

func _lay() -> void:
	her = StageActor.spawn(_set, HER, _g(place()))
	her.face(_g(place() + Vector2(8, 1)))
	her.express(&"happy", 0.0)
	_call_t = 1.0


func _struck() -> void:
	player.set_physics_process(true)
	rope = IDLE
	held = -1
	asks = false
	_busy = false
	for x: Node in [_loop, _line, _line2, _ring]:
		if x != null and is_instance_valid(x):
			x.queue_free()
	_loop = null
	_line = null
	_line2 = null
	_ring = null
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
				return ["hold to swing", "let go", "", "hold to reel"][rope]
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
			_ring = GroundCue.make(Color(1.0, 0.85, 0.35), LOOP)
			_set.add_child(_ring)
			_ring.visible = false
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
			_lasso(delta, down)
		1:
			_tug(delta)
		2:
			_lower(delta, down)


# --- day one: pigs --------------------------------------------------------------------------------------------------------

func _lasso(delta: float, down: bool) -> void:
	# Where you look, not where you happen to stand.
	var cam := get_viewport().get_camera_3d()
	var ahead := -cam.global_basis.z if cam != null else -player.global_basis.z
	if cam != null and cam.has_meta(&"forward"):
		ahead = cam.get_meta(&"forward")
	ahead = (ahead * Vector3(1, 0, 1)).normalized()
	match rope:
		IDLE:
			_loop.visible = false
			_ring.visible = false
			(_line.mesh as ImmediateMesh).clear_surfaces()
			_len = 0.0
			if down and _wrong <= 0.0:
				rope = SWING
			_wrong = maxf(0.0, _wrong - delta)
		SWING:
			# Out, and back, and out: as long as you hold it.
			_len += delta / 1.25
			aim = player.global_position + ahead * lerpf(REACH.x, REACH.y, pingpong(_len, 1.0))
			aim = _g(Vector2(aim.x, aim.z))
			# It leans to the pig you mean; on one, the ring says so.
			var k := _under(1.9)
			if k >= 0:
				var p := (pigs[k]["m"] as Node3D).global_position
				aim = aim.lerp(p, 0.55)
			GroundCue.set_color(_ring, Color(0.45, 1.0, 0.5) if _under(LOOP) >= 0 else Color(1.0, 0.85, 0.35))
			_ring.visible = true
			_ring.global_position = aim
			var over := player.global_position + Vector3(0, 2.25, 0) + Vector3(cos(_t * 11.0), 0, sin(_t * 11.0)) * 0.28
			_loop.visible = true
			_loop.scale = Vector3.ONE * lerpf(0.7, 1.25, minf(_len, 1.0))
			_loop.global_position = over
			_loop.rotation = Vector3(0.18 * sin(_t * 11.0), 0, 0.18 * cos(_t * 11.0))
			_draw(_line, _mouth(), over + Vector3(cos(_t * 11.0), 0, sin(_t * 11.0)) * 0.7, 0.0)
			_snorts -= delta
			if _snorts <= 0.0:
				_snorts = 0.57
				SceneSound.play(ranch, &"spin_swish", -16.0, 1.3)
			if not down:
				_throw()
		HELD:
			_reel(delta, down)


## The pig nearest to where the ring is, no further off than that.
func _under(near: float) -> int:
	var best := -1
	for k in pigs.size():
		var d := (pigs[k]["m"] as Node3D).global_position.distance_to(aim)
		if not pigs[k]["got"] and d < near:
			near = d
			best = k
	return best


func _throw() -> void:
	var best := _under(LOOP)
	rope = FLY
	_ring.visible = false
	SceneSound.play(ranch, &"whoosh_by", -14.0, 1.6)
	var from := _loop.global_position
	var to := aim + Vector3(0, 0.12, 0)
	var u := 0.0
	while u < 1.0:
		await get_tree().process_frame
		if state != PLAY or _loop == null:
			return
		u = minf(1.0, u + get_process_delta_time() / 0.34)
		if best >= 0:
			to = (pigs[best]["m"] as Node3D).global_position + Vector3(0, 0.12, 0)
		_loop.global_position = from.lerp(to, u) + Vector3(0, sin(u * PI) * 0.9, 0)
		_loop.rotation = Vector3.ZERO
		_draw(_line, _mouth(), _loop.global_position, 0.3)
	if best < 0:
		SceneSound.play(ranch, &"rump_thud", -18.0, 1.6)
		await get_tree().create_timer(0.35, false).timeout
		if state == PLAY:
			rope = IDLE
		return
	held = best
	_len = _far((pigs[best]["m"] as Node3D).global_position)
	strain = true
	_wrong = 0.0
	_call_t = 1.0
	SceneSound.play(ranch, &"pinkie_squeak", -4.0, 0.7)
	rope = HELD


## Red and humming, it runs: let it. Slack, it pants: reel.
func _reel(delta: float, down: bool) -> void:
	var m: Node3D = pigs[held]["m"]
	_call_t -= delta
	if _call_t <= 0.0:
		strain = not strain
		_call_t = randf_range(0.8, 1.2) if strain else randf_range(1.0, 1.4)
		_wrong = 0.0
	if strain:
		_len = minf(_len + delta * 1.6, 10.0)
		_wrong = _wrong + delta if down else 0.0
	elif down:
		_len -= delta * 4.6
	var way := (m.global_position - player.global_position) * Vector3(1, 0, 1)
	if way.length() > _len:
		var p := player.global_position + way.normalized() * maxf(_len, 1.0)
		m.global_position = _g(Vector2(p.x, p.z))
	_color(Color("e2543c") if strain else Color("e9c98a"))
	_loop.visible = true
	_loop.scale = Vector3.ONE * 0.52
	_loop.global_position = m.global_position + Vector3(0, 0.45, 0)
	_draw(_line, _mouth(), _loop.global_position, 0.0 if strain or down else 0.35, 0.05 if strain else 0.0)
	if _wrong > 0.42:
		BarkScript.pop(her, "Easy! Let 'er run!", 1.8, HER)
		SceneSound.play(ranch, &"pinkie_boing", -8.0, 1.4)
		held = -1
		_color(Color("e9c98a"))
		_wrong = 0.6
		rope = IDLE
		return
	if _len < 1.9:
		var k := held
		held = -1
		pigs[k]["got"] = true
		pigs[k]["to"] = _g(FIELD + Vector2(5.0, 1.5))
		caught += 1
		_pay(PAY)
		SceneSound.play(ranch, &"okay_sparkle", -6.0)
		_color(Color("e9c98a"))
		_wrong = 0.5
		rope = IDLE
		BarkScript.pop(her, NAMES[k], 2.8, HER)
		her.clip(&"nod")
		if caught == PIGS:
			_busy = true
			get_tree().create_timer(3.2, false).timeout.connect(_pigs_in)


func _pigs_in() -> void:
	if state != PLAY:
		return
	_busy = false
	(_line.mesh as ImmediateMesh).clear_surfaces()
	_loop.visible = false
	her.express(&"happy", 0.1)
	her.face(_g(STUMP))
	_done()
	BarkScript.pop(her, "They never go by that stump.", 4.0, HER)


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
	]
	await film(shots, s, [_home])
	player.set_physics_process(true)
	if her == null:
		return
	_busy = false
	_pay(PAY * 3)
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
	_pay(PAY * 4)
	her.express(&"happy" if yes else &"worried", 0.4)
	her.clip(&"idle")
	if yes:
		_flag("aj_ready")
	_done()
	BarkScript.pop(her, "When you go down there, I'm in." if yes else "Right. Supper, then.", 4.0, HER)
