extends "res://world/want_play.gd"
## DRAGONSHY (docs/SHOW_MOMENTS.md 17), what you do in it; the day round it is dragonshy.gd. Five parts, each a shot of the film with
## no end of its own. The mountain is a small place of its own, far behind the valley (O): a way up along a cliff, a ledge, a cave.
##   way     Along the cliff with somepony who would rather not. A gap: hop, skip, jump, with her. Then be quiet: dead leaves
##           come down, and you catch them. It comes down anyhow: run, she is on your back, and stones land where the red is.
##   snore   Into the cave against his breath: he draws it in, you run; he lets it out, you want something to stand behind.
##   ledge   He is up. What he goes for is on the ground in red, with a friend standing in it. Be there first. The last one is yours.
##   climb   He blew you off the ledge, and his tail hangs down it. Up his tail, his back and his neck; jump what runs down him.
##   stare   (With nopony left who could do it.) His face, and yours. Don't blink.
## Nothing can be lost, and every part comes to its end if you do nothing at all.

const Dragon := preload("res://world/dragon.gd")
const Smoke := preload("res://world/dragon_smoke.gd")
const O := Vector3(-900, 60, 2400)
const RISE := 0.10
## The gap: where, how wide.
const GAP := 24.0
const WIDE := 1.3
const LEDGE := 153.3
## How large he is, and his cave with him: his head as long as eight of you, his eye higher than you are.
const S := 2.5
const MID_X := LEDGE + 17.0 * S
## The cave against its model: he only just fits.
const HOLE := Vector3(0.84, 0.80, 1.0)
const RED := Color(1.0, 0.22, 0.12)
const WARM := Color(1.0, 0.80, 0.35)
const GRIT := Color(0.62, 0.66, 0.63)
const D_SOUNDS := {"climb": "dragon/climb.ogg", "rage": "dragon/rage.ogg", "snore": "dragon/snore.ogg", "rocks": "dragon/rocks.ogg", "roar": "dragon/roar.wav", "growl": "dragon/growl.wav", "breath": "dragon/breath.wav",
	"crack": "dragon/crack.wav", "boom": "dragon/boom.wav", "flap": "dragon/flap.wav", "whip": "dragon/whip.wav", "tear": "dragon/tear.wav", "yip": "dragon/yip.wav", "squeak": "dragon/squeak.wav",
	"hop": "dragon/hop.wav", "skip": "dragon/skip.wav", "jump": "dragon/jump.wav", "thump": "pinkies/thump.wav", "boing": "pinkies/boing.wav", "bonk": "pinkies/bonk.wav"}
const D_PROPS: Array[String] = ["dr_wall", "dr_wall_b", "dr_path", "dr_ledge", "dr_mouth", "dr_cave", "dr_gold", "dr_pillow", "dr_scale", "dr_present", "dr_chicken", "dr_map", "dr_stack", "dr_far", "dr_below",
	"gg_boulder", "leaf"]
enum { OFF, WAY, SNORE, LEDGES, CLIMB, STARE }
const DROP := 14.0
const UP_V := 5.2
const DRAW := 1.9
const LETS := 2.3

var part := OFF
## Who goes up with you, and the others: dragonshy.gd puts them here.
var pal: StageActor
var others: Array[StageActor] = []
var him: Node3D
var pillow: Node3D
var lid: MultiMeshInstance3D
var ash: CPUParticles3D
var stage := 0
var leaves := 0
var knocks := 0
var saved := 0
var blown := 0
var slips := 0
var stare := 0.0
var _u := 0.0
var _side := 0.5
var _made := 0
var _d_music: AudioStreamPlayer
var _d_loop: AudioStreamPlayer
var _rocks: Array[Dictionary] = []
var _cover: Array[Node3D] = []
var _leaf: Node3D
var _cue: Decal
var _spots: Array[Decal] = []
var _hurt := 0.0
var _s_t := 0.0
var _beat := 0
var _beat_t := 0.0
var _hopped := 0.0
var _ride_k := 0.0
var _next_rock := 0.0
var _nth := 0
var _dust_t := 0.0
var _leaf_at := Vector2.ZERO
var _tried := 0
var _goes: Array[Dictionary] = []
var _wave := -99.0
var _wave_in := 2.0
var _idle := 0.0
var _pal_p := Vector2.ZERO
var _dice := RandomNumberGenerator.new()


static func high(x: float) -> float:
	return clampf(x, -40.0, LEDGE) * RISE


## A place on the mountain.
static func m(x: float, z: float, up := 0.0) -> Vector3:
	return O + Vector3(x, high(x) + up, z)


## The same on his ledge and in his cave, in his own measure.
static func h(x: float, z: float, up := 0.0) -> Vector3:
	return m(MID_X + x * S, z * S, up * S)


func _hear() -> bool:
	if not _asked:
		_asked = true
		for id: String in D_SOUNDS:
			ReaderScript.ask(SND + D_SOUNDS[id])
		for id in D_PROPS:
			ReaderScript.ask(GameProps.DIR + id + ".glb")
		ReaderScript.ask(Dragon.MODEL)
		return false
	for id in D_PROPS:
		if not _have(GameProps.DIR + id + ".glb", GameProps.DIR + id + ".glb"):
			return false
	if not _have(Dragon.MODEL, Dragon.MODEL):
		return false
	for id: String in D_SOUNDS:
		if not _have(id, SND + D_SOUNDS[id]):
			return false
	return true


func _have(key_: String, path: String) -> bool:
	if _kept.has(key_):
		return true
	match ReaderScript.status(path):
		ResourceLoader.THREAD_LOAD_LOADED:
			_kept[key_] = ReaderScript.take(path)
		ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
		_:
			_kept[key_] = null
	return true


func put(id: StringName, at: Vector3, yaw := 0.0, size := 1.0) -> Node3D:
	var n := GameProps.make(id)
	_set.add_child(n)
	n.global_position = at
	n.rotation.y = yaw
	n.scale = Vector3.ONE * size
	return n


## As high as that, whatever it was made.
func _fit(id: StringName, tall: float) -> Node3D:
	var n := put(id, O)
	var box := AABB()
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		box = box.merge(mi.mesh.get_aabb())
	n.scale = Vector3.ONE * tall / maxf(0.1, box.size.y if id != &"leaf" else maxf(box.size.x, box.size.z))
	return n


func _red_ring() -> Decal:
	var c := GroundCue.make(RED, 1.5, 1.8)
	_set.add_child(c)
	c.visible = false
	return c


const COVERS: Array[Vector2] = [Vector2(-4.0, 4.5), Vector2(4.4, -2.5), Vector2(-3.6, -10.5), Vector2(3.8, -18.5), Vector2(-3.0, -26.0)]

## A thing a call, till it says true.
func ready_up() -> bool:
	waits = false
	if _set == null:
		_set = Node3D.new()
		_set.name = "DragonSet"
		add_child(_set)
		rig = Node3D.new()
		aim = Node3D.new()
		_set.add_child(rig)
		_set.add_child(aim)
		_dice.seed = 16
		_made = 0
	if not _hear():
		waits = true
		return false
	var i := _made
	_made += 1
	if i < 19:
		var x := i * 8.0 if i < 3 else GAP + WIDE + (i - 3) * 8.0
		var n := put(&"dr_path", m(x, 0))
		n.rotation.z = atan(RISE)
		n.scale.x = sqrt(1.0 + RISE * RISE)
		return false
	i -= 19
	if i < 11:
		put(&"dr_wall" if i % 2 == 0 else &"dr_wall_b", m(-4.0 + i * 15.6, -3.0, -1.4))
		return false
	i -= 11
	match i:
		0:
			put(&"dr_ledge", h(0, 0), 0, S)
			for x: Array in [[-14.8, 4.0, 0.6], [15.2, -7.0, 1.0], [-15.4, -8.4, 1.1]]:
				put(&"dr_stack", h(x[0], x[1]), x[0], x[2] * S)
		1:
			put(&"dr_mouth", h(0, -12), 0, S).scale = HOLE * S
		2:
			put(&"dr_cave", h(0, -12, -0.02), 0, S).scale = HOLE * S
		3:
			# What he lies on, and in.
			for x: Array in [[HEAP.x, HEAP.y, HEAP_WIDE, HEAP_HIGH], [12.0, -32.0, 0.9, 1.0], [-12.4, -20.5, 0.8, 0.8]]:
				var n := put(&"dr_gold", h(x[0], x[1], -0.05), x[0], x[2] * S)
				n.scale.y = x[3] * S
		4:
			pillow = put(&"dr_pillow", h(0, -19.4), 0, S)
		5:
			him = Dragon.make()
			_set.add_child(him)
			him.scale = Vector3.ONE * S
			him.global_position = h(0, -22.0)
		6:
			lid = Smoke.lid(380.0, 40.0)
			_set.add_child(lid)
			lid.global_position = O + Vector3(130, 96, 30)
		7:
			for x: Array in [[60, 250, 0.2], [190, 290, 1.4], [330, 210, 2.2], [-90, 230, 3.0]]:
				put(&"dr_far", O + Vector3(x[0], -70, x[1]), PI + x[2], 1.9)
			put(&"dr_below", O + Vector3(60, -128, 40))
		8:
			smash = SmashScript.new()
			_set.add_child(smash)
			smash.setup(func(x: float, _z: float) -> float: return m(x - O.x, 0).y)
		9, 10, 11, 12, 13, 14:
			var n := _fit(&"gg_boulder", 1.9 + 0.25 * (i % 3))
			n.visible = false
			_rocks.append({"n": n, "cue": _red_ring(), "t": -1.0, "at": Vector2.ZERO})
		15:
			for c in COVERS:
				var n := _fit(&"gg_boulder", 2.8)
				n.global_position = m(MID_X + c.x, c.y, 1.0)
				_cover.append(n)
		16:
			_leaf = _fit(&"leaf", 0.9)
			GameProps.tint(_leaf, Color(0.62, 0.16, 0.08))
			_leaf.visible = false
			_cue = _red_ring()
			for k in 2:
				_spots.append(_red_ring())
			_under = GroundCue.make(Color(0.7, 0.95, 1.0), 0.8, 0.9)
			_set.add_child(_under)
			_under.visible = false
		17:
			_make_ash()
		_:
			return true
	return false


func _make_ash() -> void:
	ash = CPUParticles3D.new()
	ash.amount = 90
	ash.lifetime = 5.0
	ash.preprocess = 4.0
	ash.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	ash.emission_box_extents = Vector3(13, 6, 9)
	ash.direction = Vector3(0.4, -1, 0)
	ash.spread = 25.0
	ash.gravity = Vector3.ZERO
	ash.initial_velocity_min = 0.5
	ash.initial_velocity_max = 1.1
	ash.angular_velocity_min = -80.0
	ash.angular_velocity_max = 80.0
	ash.scale_amount_min = 0.5
	var q := QuadMesh.new()
	q.size = Vector2(0.075, 0.055)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_color = Color(0.62, 0.63, 0.66)
	q.material = mat
	ash.mesh = q
	ash.emitting = false
	ash.visible = false
	_set.add_child(ash)


func ash_at(at: Vector3) -> void:
	if is_instance_valid(ash):
		ash.global_position = at
		ash.visible = true
		ash.emitting = true


func strike() -> void:
	quit_part()
	if _set != null:
		_set.queue_free()
	_set = null
	smash = null
	rig = null
	aim = null
	him = null
	pillow = null
	lid = null
	ash = null
	pal = null
	_leaf = null
	_cue = null
	_under = null
	for l: Array in [others, _rocks, _cover, _spots, _goes]:
		l.clear()
	_kept.clear()
	_asked = false
	_made = 0


func quit_part() -> void:
	part = OFF
	set_process(false)
	_hold(false)
	for n: Variant in [_d_music, _d_loop]:
		if is_instance_valid(n):
			(n as Node).queue_free()
	_d_music = null
	_d_loop = null
	for k in _rocks:
		if is_instance_valid(k.n):
			(k.n as Node3D).visible = false
			(k.cue as Node3D).visible = false
		k.t = -1.0
	for d: Variant in [_leaf, _cue, _under] + _spots:
		if is_instance_valid(d):
			(d as Node3D).visible = false


func _begin_part(which: int, tune: String, db := -7.0) -> void:
	quit_part()
	over = false
	part = which
	stage = 0
	_t = 0.0
	_s_t = 0.0
	_v = Vector2.ZERO
	_up = 0.0
	_vup = 0.0
	_hurt = 0.0
	_idle = 0.0
	_cam = Vector3.ZERO
	_told = ""
	player.visible = true
	_hold(true)
	if tune != "":
		_d_music = hall(tune, db, true)
	_under.visible = true
	set_process(true)


func _process(delta: float) -> void:
	var c := Time.get_ticks_usec()
	var d := minf(delta, 0.05)
	if part != OFF and is_instance_valid(him):
		_t += d
		_s_t += d
		_told_t += d
		if is_instance_valid(ash):
			ash_at(rig.global_position + (aim.global_position - rig.global_position).normalized() * 8.0)
		match part:
			WAY:
				_way_up(d)
			SNORE:
				_snore(d)
			LEDGES:
				_fight(d)
			CLIMB:
				_climb(d)
			STARE:
				_stare(d)
	us = Time.get_ticks_usec() - c


func _over() -> void:
	took = _t
	over = true
	_line("")
	set_process(false)


func _next() -> void:
	stage += 1
	_s_t = 0.0


func _wants(delta: float) -> Vector2:
	var w := Vector2(_axis(&"move_left", &"move_right"), -_axis(&"move_back", &"move_forward")).limit_length(1.0)
	_idle = 0.0 if w != Vector2.ZERO else _idle + delta
	return w


func _air(delta: float, can := true) -> void:
	if can and _hit_key(&"jump") and _up <= 0.0 and _hurt <= 0.0:
		_vup = UP_V
		snd("boing", player.global_position, -9.0, 1.25)
	if _vup != 0.0 or _up > 0.0:
		_vup -= DROP * delta
		_up = maxf(0.0, _up + _vup * delta)
		if _up <= 0.0:
			_vup = 0.0


## You on the mountain, `push` on top of what you want.
func _run_you(delta: float, fast: float, room: Rect2, push := Vector2.ZERO) -> void:
	_hurt = maxf(0.0, _hurt - delta)
	var want := _wants(delta) if _hurt <= 0.0 else Vector2.ZERO
	_v = _v.lerp(want * fast, 1.0 - exp(-delta * 9.0))
	_p = (_p + (_v + push) * delta).clamp(room.position, room.end)
	_air(delta)
	if _v.length() > 0.7:
		var d := _v.normalized()
		_face = _face.slerp(d, 1.0 - exp(-14.0 * delta)) if _face.dot(d) > -0.98 else d
	if _hurt > 0.25:
		clip(&"lie")
	else:
		clip(&"jump" if _up > 0.05 else (&"gallop" if _v.length() > 4.0 else (&"trot" if _v.length() > 0.8 else &"idle")))
	you(m(_p.x, _p.y), _face, _up)
	_under.global_position = m(_p.x, _p.y)


func _eye(from: Vector3, to: Vector3, delta: float, quick := 3.2) -> void:
	if _cam == Vector3.ZERO:
		_cam = from
		aim.global_position = to
	var k := 1.0 - exp(-quick * delta)
	_cam = _cam.lerp(from, k)
	rig.global_position = _cam
	aim.global_position = aim.global_position.lerp(to, k)


static func stand(a: StageActor, x: float, z: float, up: float, way: Vector2, what: StringName) -> void:
	if not is_instance_valid(a):
		return
	a.global_position = m(x, z, up)
	a.rotation = Vector3(0, atan2(-way.x, -way.y), 0)
	a.clip(what)


func _knock() -> void:
	knocks += 1
	_hurt = 0.75
	_v = Vector2.ZERO
	snd("bonk", player.global_position, -2.0)
	_kick(0.10)


func _line_of(who: StageActor, text: String) -> void:
	if _told != text and is_instance_valid(who):
		_told = text
		who.speak("%s/dragon" % who.id, text, Cinematic.shared(get_tree()))


# --- 1. the way up ----------------------------------------------------------------------------------------------------

const TAKTS: Array[String] = ["hop", "skip", "jump"]
const TAKT := 1.15

func start_way() -> void:
	_begin_part(WAY, "climb", -8.0)
	_p = Vector2(3.0, 0.4)
	_pal_p = Vector2(1.2, -0.6)
	_face = Vector2(1, 0)
	_beat = 0
	_beat_t = 0.0
	_hopped = 0.0
	_ride_k = 0.0
	_nth = 0
	_tried = 0
	leaves = 0
	for i in others.size():
		others[i].visible = true
		stand(others[i], GAP + 7.0 + i * 1.7, -1.7 + 1.3 * (i % 3), 0, Vector2(-1, 0.3), &"idle")
	if is_instance_valid(pal):
		pal.visible = true
		pal.express(&"worried")


func _guide() -> StageActor:
	return others[0] if not others.is_empty() else pal


func _way_up(delta: float) -> void:
	var from := Vector3(2.4, 3.2, 11.5)
	var to := Vector3(3.6, 1.5, -0.6)
	match stage:
		0:
			_run_you(delta, 6.2, Rect2(1, -1.9, GAP - 3.0, 3.6), Vector2(2.6, 0) if _idle > 2.5 else Vector2.ZERO)
			_pal_after(delta, 2.2)
			if _p.x > GAP - 4.4:
				_next()
				_line_of(pal, "It's... it's a long way down.")
		1:
			# From over there, and above: how far down it goes, and who has to look at it.
			_pal_to(Vector2(GAP - 0.9, 0.5), delta)
			_to_you(Vector2(GAP - 2.0, -1.25), delta)
			from = Vector3(GAP + 4.0 - _p.x, 4.1, 2.6)
			to = Vector3(GAP - 0.7 - _p.x, 0.1, 0.4)
			if _s_t > 2.8:
				_line("")
				_next()
		2:
			_hopscotch(delta)
			from = Vector3(GAP + 0.2 - _p.x, 2.0, 7.4)
			to = Vector3(GAP + 0.2 - _p.x, 1.1, 0)
		3:
			# One step wide.
			stand(pal, GAP + 0.65, 0.4, 0.06, Vector2(1, 0), &"idle")
			from = Vector3(GAP + 0.6 - _p.x, 1.3, 5.6)
			to = Vector3(GAP + 0.6 - _p.x, 0.8, 0)
			_to_you(Vector2(GAP + 3.2, -0.6), delta)
			if _s_t > 0.5 and _s_t < 2.4:
				_line_of(pal, "I guess I forgot to jump.")
			if _s_t > 2.9:
				_line("")
				_pal_p = Vector2(GAP + 0.65, 0.4)
				_next()
				_s_t = -2.0
		4:
			_hush(delta)
		5:
			_avalanche(delta)
			from = Vector3(5.0, 3.8, 12.5)
			to = Vector3(5.4, 1.6, -0.6)
	var c := m(_p.x, 0)
	_eye(c + from, c + to, delta, 5.0)


func _to_you(to: Vector2, delta: float) -> void:
	var d := to - _p
	_v = Vector2.ZERO
	if d.length() > 0.1:
		_p += d.normalized() * minf(d.length(), 5.0 * delta)
		_face = d.normalized()
		clip(&"trot")
	else:
		_face = Vector2(1, 0.2).normalized()
		clip(&"idle")
	_up = 0.0
	you(m(_p.x, _p.y), _face, 0)
	_under.global_position = m(_p.x, _p.y)


func _pal_to(to: Vector2, delta: float) -> void:
	var d := to - _pal_p
	var fast := clampf(d.length() * 2.6, 0.0, 6.5)
	if d.length() > 0.15:
		_pal_p += d.normalized() * minf(d.length(), fast * delta)
	stand(pal, _pal_p.x, _pal_p.y, 0, Vector2(1, 0.12), &"trot" if fast > 1.2 else &"idle")


func _pal_after(delta: float, behind: float) -> void:
	_pal_to(_p + Vector2(-behind, -0.9), delta)


## Hop, skip, jump: the ring round her closes, and you press when it is shut. (Each one you miss makes the next one easier.)
func _hopscotch(delta: float) -> void:
	_beat_t += delta
	var ok := 0.24 + 0.10 * _tried
	var x := GAP - 0.9
	var pressed := _hit_key(&"jump")
	if _beat < 3:
		_cue.visible = true
		_cue.global_position = m(x, 0.5)
		GroundCue.set_radius(_cue, lerpf(3.4, 0.85, clampf(_beat_t / TAKT, 0.0, 1.0)))
		var near := absf(_beat_t - TAKT) < ok
		GroundCue.set_color(_cue, Color(0.5, 1.0, 0.5) if near else WARM)
		_line("%s  %s" % [key(&"jump"), ["A hop...", "...skip...", "...and JUMP!"][_beat]])
		if near and pressed or _tried >= 3 and _beat_t >= TAKT:
			snd(TAKTS[_beat], m(x, 0.5), 0.0)
			_hopped = 0.42
			_beat += 1
			_beat_t = 0.0
			_tried = 0
		elif _beat_t > TAKT + ok:
			_beat_t = 0.0
			_tried += 1
	else:
		_cue.visible = false
	_hopped = maxf(0.0, _hopped - delta)
	var up := 0.62 * sin(PI * _hopped / 0.42)
	var on := 1.55 * (1.0 - _hopped / 0.42) if _beat >= 3 else 0.0
	stand(pal, x + on, 0.45, up, Vector2(1, 0), &"jump" if up > 0.02 else &"idle")
	clip(&"jump" if up > 0.02 else &"idle")
	you(m(_p.x, _p.y), Vector2(1, 0.4).normalized(), up)
	if _beat >= 3 and _hopped <= 0.0:
		_line("")
		_next()


## Shhh.
func _hush(delta: float) -> void:
	_run_you(delta, 5.2, Rect2(GAP + 2.0, -1.9, 44.0, 3.6))
	_pal_after(delta, 1.9)
	if _s_t < 0.0:
		_line_of(_guide(), "Shhh! Avalanche.")
	for i in others.size():
		var x := others[i].global_position.x - O.x
		stand(others[i], maxf(x, minf(x + 4.0 * delta, _p.x + 5.0 + i * 1.7)), -1.7 + 1.3 * (i % 3), 0, Vector2(1, 0.15), &"walk")
	if _s_t < 0.4:
		return
	if not _leaf.visible:
		_line("Catch the leaves!" if _nth == 0 else "")
		_leaf.visible = true
		_cue.visible = true
		_leaf_at = Vector2(_p.x + [3.6, 3.0, 4.2][_nth % 3], [-1.2, 1.2, -0.6][_nth % 3])
		GroundCue.set_color(_cue, WARM)
		_beat_t = 0.0
	_beat_t += delta
	var k := _beat_t / 2.3
	_cue.global_position = m(_leaf_at.x, _leaf_at.y)
	GroundCue.set_radius(_cue, lerpf(1.9, 0.9, k))
	_leaf.global_position = m(_leaf_at.x + 0.6 * sin(_beat_t * 3.0), _leaf_at.y, 1.2 + 4.4 * (1.0 - k))
	_leaf.rotation = Vector3(0.5 * sin(_beat_t * 3.0), _beat_t, 0.6 * cos(_beat_t * 2.4))
	if k < 1.0:
		return
	var got := _p.distance_to(_leaf_at) < 1.35
	_nth += 1
	_leaf.visible = false
	_cue.visible = false
	if got:
		leaves += 1
		snd("hop", m(_p.x, _p.y, 1), -6.0, 1.0 + 0.12 * _nth)
	if got and _nth < 3:
		return
	# Her fright, or her relief. It is loud, either way.
	_next()
	_line_of(pal if is_instance_valid(pal) else _guide(), "AVALA--!" if not got else "Phew!")
	if is_instance_valid(pal):
		pal.express(&"oh")
	snd("crack", m(_p.x + 4, -3, 12), 2.0)
	_kick(0.22)
	if is_instance_valid(_d_music):
		_d_music.queue_free()
	_d_music = hall("rage", -7.0, true)
	_d_loop = hall("rocks", -5.0, true)
	_next_rock = 0.7


func _avalanche(delta: float) -> void:
	var fast := 9.4
	_run_you(delta, 5.0, Rect2(1, -1.9, LEDGE - 2.0, 3.6), Vector2(4.6 if _hurt <= 0.0 else 1.6, 0))
	if _hurt <= 0.0 and _up <= 0.05:
		_face = _face.lerp(Vector2(1, 0.12), 0.3).normalized()
		clip(&"gallop")
	if _s_t > 1.2:
		_line("RUN!" if _s_t < 2.6 else "")
	# She is on your back: her wings have stopped.
	_ride_k = minf(1.0, _ride_k + delta * 2.2)
	if is_instance_valid(pal):
		var seat := m(_p.x - 0.15, _p.y, 0.92 + _up + 0.05 * sin(_t * 18.0))
		pal.global_position = m(_pal_p.x, _pal_p.y).lerp(seat, _ride_k) + Vector3(0, 1.3 * sin(PI * _ride_k), 0)
		pal.rotation = Vector3(0, -PI * 0.5, 0)
		pal.clip(&"struggle" if _ride_k < 1.0 else &"sit")
	if _s_t > 0.5:
		for i in others.size():
			var x := others[i].global_position.x - O.x
			stand(others[i], minf(LEDGE - 3.0 - i, maxf(x, minf(x + 13.0 * delta, _p.x + 6.0 + i * 1.8))), -1.7 + 1.3 * (i % 3), 0, Vector2(1, 0.1), &"gallop")
	# What comes down.
	_next_rock -= delta
	if _next_rock <= 0.0 and _p.x < LEDGE - 16.0:
		_next_rock = 0.62
		for k in _rocks:
			if k.t >= 0.0:
				continue
			_nth += 1
			k.t = 0.0
			# (Every other one where you are going; the rest beside it.)
			k.at = Vector2(_p.x + fast * 1.25 + 0.8, clampf(_p.y if _nth % 2 == 0 else [-1.4, 1.2, 0.0][_nth % 3], -1.7, 1.5))
			break
	for k in _rocks:
		if k.t < 0.0:
			continue
		var was: float = k.t
		k.t += delta
		var n: Node3D = k.n
		var c: Node3D = k.cue
		var at: Vector2 = k.at
		n.visible = true
		c.visible = k.t < 1.25
		c.global_position = m(at.x, at.y)
		n.rotation += Vector3(2.2, 1.1, -2.6) * delta
		if k.t < 1.25:
			GroundCue.set_radius(c, lerpf(0.4, 1.5, k.t / 1.25))
			var f0: float = 1.0 - pow(k.t / 1.25, 2.0)
			n.global_position = m(at.x, at.y - 2.2 * f0, 0.8 + 21.0 * f0)
			continue
		if was < 1.25:
			snd("boom", m(at.x, at.y), -3.0, _dice.randf_range(0.9, 1.3))
			_kick(0.09)
			smash.dust(m(at.x, at.y, 0.4), 1.6, GRIT)
			if absf(at.x - _p.x) < 1.4 and absf(at.y - _p.y) < 1.15 and _up < 1.0 and _hurt <= 0.0:
				_knock()
		var f: float = k.t - 1.25
		n.global_position = m(at.x + 1.0 * f, at.y + 5.0 * f, 0.8 + 3.0 * f - 9.0 * f * f)
		if f > 1.3:
			k.t = -1.0
			n.visible = false
	# And all the rest of it, behind you.
	_dust_t -= delta
	if _dust_t <= 0.0:
		_dust_t = 0.11
		smash.dust(m(_p.x - _dice.randf_range(5.0, 9.0), _dice.randf_range(-2.4, 2.0), _dice.randf_range(0.4, 3.2)), 2.6, GRIT)
	if _p.x >= LEDGE - 3.2:
		_over()


# --- 2. his breath ----------------------------------------------------------------------------------------------------

func _calm(yaw := 0.0) -> void:
	him.rotation = Vector3(0, yaw, 0)
	him.tail_way.clear()
	him.floor_ = Callable()
	him.look_at_ = Vector3.INF
	him.eyes_at = Vector3.INF
	him.head_off = Vector3.ZERO
	him.head_turn = Vector3.ZERO
	him.hands = [null, null]
	for id: String in ["jaw", "snarl", "brow", "lids", "lows", "ears", "flap"]:
		him.set(id, 0.0)
	him.haste = 2.2


## The heap he lies on (its middle, how wide and how high against the model), and how he lies: his head to you, the rest of him round behind it.
const HEAP := Vector2(-5.0, -31.0)
const HEAP_WIDE := 1.95
const HEAP_HIGH := 1.15
const LIES := 0.42
const REST := Vector2(0, -20.6)

func sleep_him() -> void:
	_calm(LIES)
	# (Where the back of his skull is, that stays.)
	him.global_position = h(REST.x - 0.4 * sin(LIES), REST.y - 0.4 * cos(LIES))
	him.floor_ = func(x: float, z: float) -> float:
		var w: Vector3 = him.to_global(Vector3(x, 0, z))
		var r_ := Vector2((w.x - O.x - MID_X) / S, (w.z - O.z) / S).distance_to(HEAP) / (5.5 * HEAP_WIDE)
		return 2.6 * HEAP_HIGH * (1.0 - pow(r_, 1.5)) if r_ < 1.0 else 0.0
	him.lids = 1.0
	him.stand(&"sleep")
	var f := beak()
	pillow.global_position = h(REST.x + f.x * 2.6, REST.y + f.y * 2.6)
	pillow.rotation.y = LIES


## Which way his beak points, asleep; and a place on the floor by it: so far before it, so far to its side (to you, right of it).
static func beak() -> Vector2:
	return Vector2(sin(LIES), cos(LIES))


static func by_beak(before: float, side: float, up := 0.0) -> Vector3:
	var f := beak()
	var n := Vector2(MID_X, 0) + (REST + f * 5.6) * S + f * before + Vector2(f.y, -f.x) * side
	return m(n.x, n.y, up)


func start_snore() -> void:
	_begin_part(SNORE, "", 0.0)
	_d_loop = hall("snore", 0.0, true)
	sleep_him()
	_p = Vector2(MID_X, 13.5)
	_face = Vector2(0, -1)
	for a: StageActor in others + [pal]:
		if is_instance_valid(a):
			a.visible = false


func _behind() -> bool:
	for c in COVERS:
		var d := _p - Vector2(MID_X, 0) - c
		if d.y > 0.4 and d.y < 4.2 and absf(d.x) < 1.9:
			return true
	return false


## He breathes, wherever you are in it (0 to 4.2 s).
func breathe(delta: float, t: float) -> bool:
	var out := t > DRAW
	him.jaw = 0.28 if out else 0.10
	him.head_off = Vector3(0, 0.35 * sin(PI * minf(t / DRAW, 1.0)) if not out else 0.0, 0)
	if out and t < DRAW + 1.7:
		him.snort(1.0 - (t - DRAW) / 1.9, delta)
	him.act(delta)
	return out


func _snore(delta: float) -> void:
	var t := fmod(_t, DRAW + LETS)
	var out := breathe(delta, t)
	var push := Vector2.ZERO
	var safe := _behind()
	var lazy := _idle > 5.0 or _t > 24.0
	if out:
		push.y = 0.0 if safe else (10.5 * exp(-(t - DRAW) / 1.6) if not lazy else 0.8)
	else:
		push.y = -3.2 if not lazy else -11.0
	_run_you(delta, 7.6, Rect2(MID_X - 9.0, -39.0, 18.0, 53.0), push)
	# (Not through the stones.)
	for c in COVERS:
		var at := Vector2(MID_X, 0) + c
		if _p.distance_to(at) < 1.8:
			_p = at + ((_p - at).normalized() if _p.distance_to(at) > 0.01 else Vector2(1, 0)) * 1.8
	if out and not safe and push.y > 4.0:
		_face = Vector2(0, -1)
		clip(&"struggle" if push.y > 7.0 else &"trot")
	_line("" if _t < 0.4 or _t > 9.0 else ("He breathes in: run!" if not out else "Out: get behind a rock!"))
	var c0 := m(_p.x, _p.y)
	_eye(c0 + Vector3((MID_X - _p.x) * 0.4, 2.9, 7.6), m(MID_X - 2.0, minf(_p.y - 12.0, -40.0), 7.5), delta)
	if _p.y < -36.5:
		_over()


# --- 3. on the ledge --------------------------------------------------------------------------------------------------

const PLACES_: Array[Vector2] = [Vector2(-9.5, 4.0), Vector2(5.0, 1.0), Vector2(-2.5, 4.6), Vector2(11.0, 3.0), Vector2(-13.0, 0.0)]
const WINDUP := 1.75
const EACH := 3.1
const SPOT := 3.6

func up_him() -> void:
	_calm()
	him.global_position = h(0, -7.6)
	him.haste = 4.5
	him.stand(&"up")


func start_fight() -> void:
	_begin_part(LEDGES, "rage", -6.0)
	up_him()
	him.brow = 1.0
	_p = Vector2(MID_X, 9.0)
	_face = Vector2(0, -1)
	saved = 0
	blown = 0
	_goes.clear()
	# (And the last but one is for you, too.)
	for i in 6:
		var who: StageActor = others[i] if i < others.size() else null
		_goes.append({"who": who, "at": Vector2(MID_X, 0) + PLACES_[i % 5], "how": [&"claw", &"blow", &"bite"][i % 3], "safe": false})
		if who != null:
			who.visible = true
			stand(who, MID_X + PLACES_[i].x, PLACES_[i].y, 0, Vector2(0, -1), &"idle")
			who.express(&"worried")
	if is_instance_valid(pal):
		pal.visible = true
		stand(pal, MID_X + 17.5, 11.6, 0, Vector2(-1, -0.4), &"sit")
		pal.express(&"worried")
	# (One of the stones from the cave's floor: what she is behind.)
	_cover[0].global_position = m(MID_X + 16.0, 9.6, 1.0)


func _spot(at: Vector2, k: float, r_: float) -> void:
	var s := _spots[0]
	s.visible = true
	s.global_position = m(at.x, at.y)
	GroundCue.set_radius(s, lerpf(r_ * 0.45, r_, k))


## Behind the rock with her: on her own legs, or not.
func _shelter(go: Dictionary, blown_: bool) -> void:
	var a: StageActor = go.who
	if not is_instance_valid(a):
		return
	var to := m(MID_X + 18.0 + 1.1 * ((saved + blown) % 3), 13.4 - 1.2 * (saved + blown))
	a.face(to)
	a.clip(&"struggle" if blown_ else &"gallop")
	a.express(&"oh" if blown_ else &"determined")
	a.glide([to], 0.8 if blown_ else 1.2)
	if blown_:
		var tw := a.create_tween()
		tw.tween_property(a, "rotation:x", -TAU, 0.8)
		tw.tween_callback(func() -> void:
			a.rotation.x = 0.0
			a.clip(&"idle"))


func _fight(delta: float) -> void:
	_run_you(delta, 9.6, Rect2(MID_X - 18.0, -3.0, 32.0, 18.5))
	if stage >= _goes.size():
		_last_one(delta)
	else:
		_one_go(delta)
	# Low, and he goes up out of it.
	# (The nearer you are to the lens, the more it looks where you are.)
	_eye(m(MID_X + (_p.x - MID_X) * 0.85, _p.y * 0.4 + 15.0, 2.6), m(MID_X + (_p.x - MID_X) * lerpf(0.4, 0.85, clampf(_p.y / 12.0, 0.0, 1.0)), -10.0, 9.0), delta, 3.0)


## This one is for you.
func _last_one(delta: float) -> void:
	him.pose = &"rage" if _s_t < 1.7 else &"low"
	him.jaw = 0.5 if _s_t < 1.7 else 1.0
	him.look_at_ = m(_p.x, _p.y, 1)
	him.eyes_at = him.look_at_
	_spot(_p, clampf(_s_t / 1.7, 0, 1), 6.0)
	_line("...Uh-oh." if _s_t > 0.3 and _s_t < 1.6 else "")
	if _s_t > 1.7:
		if _s_t - delta <= 1.7:
			snd("breath", him.mouth(), 3.0)
			_kick(0.2)
		him.blow(m(_p.x, _p.y, 1), delta)
		_p.y += 18.0 * delta * (_s_t - 1.7)
		_hurt = 0.6
	him.act(delta)
	if _s_t > 2.7:
		_over()


func _one_go(delta: float) -> void:
	var k := clampf(_s_t / WINDUP, 0.0, 1.0)
	var hit := _s_t >= WINDUP and _s_t - delta < WINDUP
	var go := _goes[stage]
	var who: StageActor = go.who
	if not is_instance_valid(who) and _s_t < 1.1:
		go.at = _p
	var at: Vector2 = go.at
	var there := m(at.x, at.y)
	him.look_at_ = there + Vector3(0, 0.8, 0)
	him.eyes_at = him.look_at_
	_line(("Push them out of the red!" if not others.is_empty() else "Out of the red!") if stage == 0 else "")
	if _s_t < WINDUP:
		_spot(at, k, SPOT)
		if _s_t - delta <= 0.0:
			snd("growl", him.mouth(), 0.0, 0.9 + 0.07 * stage)
		if is_instance_valid(who) and not go.safe and _p.distance_to(at) < 2.0:
			go.safe = true
			saved += 1
			snd("whip", there, 0.0)
			snd("hop", there, -4.0, 1.0 + 0.1 * saved)
			_shelter(go, false)
	else:
		_spots[0].visible = false
	var n := 0 if at.x > MID_X else 1
	match go.how:
		&"claw":
			him.pose = &"up" if _s_t < WINDUP - 0.25 else &"low"
			him.jaw = 0.25
			var to_: Vector3 = him.to_local(there + Vector3(0, 20.0 if _s_t < WINDUP - 0.22 else 2.4, 0))
			him.hands[n] = to_ if _s_t < WINDUP + 0.6 else null
		&"blow":
			him.pose = &"rage" if _s_t < WINDUP else &"low"
			him.jaw = 0.35 * k if _s_t < WINDUP else (1.0 if _s_t < WINDUP + 0.75 else 0.1)
			if _s_t >= WINDUP and _s_t < WINDUP + 0.75:
				him.blow(there + Vector3(0, 0.8, 0), delta)
		&"bite":
			var down := _s_t > WINDUP - 0.3
			him.pose = &"low" if down else &"up"
			him.head_off = him.to_local(there + Vector3(0, 4.0, -11.0)) - Vector3(0, 6.2, 1.2) if down and _s_t < WINDUP + 0.55 else Vector3.ZERO
			him.jaw = 0.9 if _s_t < WINDUP else 0.05
	him.haste = 9.0 if absf(_s_t - WINDUP) < 0.5 else 3.4
	him.act(delta)
	if hit:
		_kick(0.18)
		snd("breath" if go.how == &"blow" else "boom", there, 2.0)
		if go.how != &"blow":
			smash.dust(there + Vector3(0, 0.4, 0), 3.4, GRIT)
		if is_instance_valid(who) and not go.safe:
			blown += 1
			_shelter(go, true)
		if _p.distance_to(at) < SPOT - 0.5 and _up < 0.7:
			_knock()
	if _s_t > EACH:
		him.hands = [null, null]
		him.head_off = Vector3.ZERO
		_next()


# --- 4. up him --------------------------------------------------------------------------------------------------------

## He has turned round to the others; his tail hangs over the edge.
func turn_him() -> void:
	_calm(PI)
	him.global_position = h(0, -9.5)
	for p_: Vector3 in [Vector3(0, 1.5, 4.6), Vector3(0, 0.6, 7.4), Vector3(0.2, -3.0, 8.9), Vector3(0.3, -14.0, 9.1), Vector3(0.3, -30.0, 9.1)]:
		him.tail_way.append(him.to_local(h(p_.x, p_.z, p_.y)))
	him.look_at_ = h(0, -24.0, 1)
	him.eyes_at = him.look_at_
	him.brow = 1.0
	him.jaw = 0.2
	him.stand(&"low")


func start_climb() -> void:
	_begin_part(CLIMB, "rage", -8.0)
	turn_him()
	_u = -30.5
	_side = 0.4
	_wave = -99.0
	_wave_in = 1.6
	slips = 0
	for i in others.size():
		others[i].stop()
		stand(others[i], MID_X - 4.0 + 1.7 * i, -52.0, 0, Vector2(0, 1), &"idle")
		others[i].express(&"worried")
	if is_instance_valid(pal):
		pal.visible = false


func _climb(delta: float) -> void:
	_hurt = maxf(0.0, _hurt - delta)
	him.head_off = Vector3(0.5 * sin(_t * 0.9), 0.3 * sin(_t * 1.3), 0)
	him.jaw = 0.15 + 0.2 * maxf(0.0, sin(_t * 1.7))
	him.act(delta)
	var w := _wants(delta)
	var want := 2.9 * maxf(0.0, -w.y) if _hurt <= 0.0 else 0.0
	if _idle > 1.5 or _t > 22.0:
		want = maxf(want, 2.4)
	_v.y = lerpf(_v.y, want, 1.0 - exp(-8.0 * delta))
	_u += _v.y * delta
	# (His thorns are down the middle: a side of them is yours.)
	if absf(w.x) > 0.5 and signf(w.x) == signf(_side):
		_side = -_side
		snd("whip", player.global_position, -10.0, 1.4)
	_air(delta)
	# What runs down him when he shrugs.
	_wave_in -= delta
	if _wave_in <= 0.0 and _u < -5.0:
		_wave_in = 2.7
		_wave = minf(-1.0, _u + 10.0)
		snd("growl", him.on_line(_wave).origin, -4.0, 1.2)
	var cue := _spots[0]
	cue.visible = _wave > _u - 3.0 and _wave > -31.0
	if cue.visible:
		var was := _wave
		_wave -= 5.0 * delta
		cue.global_transform = (him.on_back(_wave, 0.0) as Transform3D).orthonormalized()
		GroundCue.set_radius(cue, (0.6 + him.girth(_wave).x) * S)
		if was > _u and _wave <= _u:
			if _up < 0.28 and _hurt <= 0.0:
				slips += 1
				_hurt = 0.6
				_u = maxf(-31.0, _u - 2.0)
				_kick(0.12)
				snd("bonk", player.global_position, -2.0)
			else:
				snd("hop", player.global_position, -5.0, 1.1)
	var at := (him.on_back(_u, signf(_side) * (0.10 + 0.42 * him.girth(_u).x)) as Transform3D).orthonormalized()
	var c := (him.on_line(_u) as Transform3D).orthonormalized()
	clip(&"jump" if _up > 0.05 else (&"struggle" if _hurt > 0.0 else (&"gallop" if _v.y > 1.0 else &"idle")))
	player.global_position = at.origin
	player.velocity = Vector3.ZERO
	var v := _vis()
	if v != null:
		v.global_transform = Transform3D(Basis(-at.basis.x, at.basis.y, -at.basis.z), at.origin + at.basis.y * _up)
	_under.visible = false
	_line("Up his tail! %s: jump the red" % key(&"jump") if _t < 5.0 else "")
	_eye(at.origin + c.basis.y * 4.6 - c.basis.z * 7.0 + Vector3(1.8, 2.0, 0.0), at.origin + c.basis.z * 7.0 + c.basis.y * 1.4, delta, 3.6)
	if _u >= -1.3:
		_over()


# --- 5. eye to eye ----------------------------------------------------------------------------------------------------

## Where she (or you) stands before his face: on the end of his snout there is room for that too.
const BEFORE := Vector2(MID_X, 9.0)

## His head low over the ledge, and somepony before it. `on_his_nose`: how high it is held.
func face_him(up := 0.0) -> void:
	_calm()
	him.global_position = h(0, -7.6)
	him.brow = 1.0
	him.snarl = 1.0
	him.look_at_ = m(BEFORE.x, BEFORE.y + 24.0, 7.0)
	him.eyes_at = m(BEFORE.x, BEFORE.y, 1.2)
	him.head_off = Vector3(0, -3.4 + up, -1.6)
	him.stand(&"low")


## 0 furious, 1 sorry: what her eyes do to him.
func shrinks(k: float) -> void:
	him.brow = lerpf(1.0, -1.0, smoothstep(0.35, 0.95, k))
	him.snarl = 1.0 - smoothstep(0.2, 0.6, k)
	him.ears = smoothstep(0.5, 1.0, k)
	him.head_off = Vector3(0, -3.4 + 0.5 * k, -1.6 - 1.4 * k)


func start_stare() -> void:
	_begin_part(STARE, "", 0.0)
	_d_loop = hall("rocks", -14.0, true)
	face_him()
	_p = BEFORE
	_face = Vector2(0, -1)
	stare = 0.0


func _stare(delta: float) -> void:
	stare = minf(1.0, stare + delta * (0.21 if Input.is_action_pressed(&"interact") else 0.085))
	shrinks(stare)
	if fmod(_t, 1.6) > 0.8 and stare < 0.6:
		him.snort(0.3, delta)
	him.act(delta)
	clip(&"idle")
	you(m(_p.x, _p.y), _face)
	_line("hold %s  Don't blink." % key(&"interact") if stare < 0.9 else "")
	_eye(m(MID_X + 3.0, BEFORE.y + 6.0 - 1.2 * stare, 1.7), m(MID_X, -4.0, 5.0), delta)
	if stare >= 1.0:
		_over()


# --- as shots ---------------------------------------------------------------------------------------------------------

func shot_of(begin: Callable, fov: float) -> Dictionary:
	return {"follow": rig, "from": Vector3.ZERO, "to": Vector3.ZERO, "look_node": aim, "look_height": 0.0, "time": 600.0, "fov": fov, "dof_amount": 0.0, "sets": false,
		"until": func() -> bool: return over, "caption": "", "call": func() -> void:
			Cinematic.shared(get_tree()).call("_bars", 0.0)
			begin.call()}
