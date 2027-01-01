extends Node3D
## RAINBOW DASH'S PRACTICE (for Ben; docs/STORY_SPINE.md). A story you act in, from Day 5: the long
## grass behind the farmhouse, where a loose end of rainbow flies over the roof like a kite.
##
## She has borrowed a bit of the rainbow for a race track. She is not asleep on that cloud; she is
## training. RACE: three times round it with her, hopping, off the clouds she leaves lying about.
## The second time round there is somepony in the rainbow, running next to you. You stop, she stops,
## and turns her head. Nopony ties with Rainbow Dash. This one did.
## CLIMB   So she kicks clouds into a stair and you bounce up it to see where it came from.
## THE TOP It is full of them. Every stripe, as far as it goes, out of the Works and away, running
##         as hard as they can, and it fades out before it gets to the ground. Then all of them stop.
## AFTER   She will not give her bit back. It stays in the grass with whoever is in it, who will run
##         with you whenever you like, and she naps over it. And from anywhere in the valley you can
##         see it now: the rainbow has a stripe too many, one more for each you send, and it is
##         running.
## If you sent her, the cloud is empty and it is her in the rainbow. Nopony says a word.
##
## State is in the story: flags dash_met, dash_raced, dash_done. Who is in it is sent_looks
## (world/recital.gd), strangers if there are none.

const GameProps := preload("res://world/game_props.gd")
const GroundCue := preload("res://world/ground_cue.gd")
const Herd := preload("res://world/herd.gd")
const RecitalScript := preload("res://world/recital.gd")
const BarkScript := preload("res://ui/bark.gd")
const WingScript := preload("res://encounters/wing_open.gd")
const FlyPoseScript := preload("res://encounters/fly_pose.gd")
const WorldStateScript := preload("res://systems/world_state.gd")
const InputDeviceScript := preload("res://systems/input_device.gd")
const RUN_SHADER := preload("res://shaders/rainbow_run.gdshader")

const HER := &"rainbowdash"
const FIRST_DAY := 4
const PAY := 120
## The track: round a line along the grass, west to east, HALF each way from the middle.
const MID := Vector2(-85.0, -42.5)
const HALF := 16.0
## How far from that line the rainbow stands, and you run, and she flies.
const IN_IT := 1.3
const LANE := 3.7
const HERS := 1.3
## Over the rainbow, that is.
const HIGH := 2.95
const TALL := 2.0
const LAPS := 3
## The line, on the near side, seen from the yard between the barn and the house.
const LINE := Vector2(-87.0, -38.8)
const CAST_FROM := 62.0
const CAST_TILL := 85.0
const SEE_FROM := 7.5
## The clouds to bounce off, round the lane (0 to 4: a side, a turn, a side, a turn).
const PADS: Array[float] = [0.08, 0.9, 1.5, 2.25, 2.62, 2.95, 3.5]
const PAD_R := 1.35
## After so long the lap you are on is the last.
const ENOUGH := 95.0
const STRANGERS: Array = [["f2b8a0", "7a4a8c"], ["a8d8c0", "e8823c"], ["f4e6b0", "4a7ab8"], ["c8a8e0", "f0d060"]]

## The stair of clouds.
const STEPS := 17
const STEP_UP := 4.0
const STEP_BACK := 2.3
const FOOT := Vector2(-87.5, -46.4)
const LAND_R := 1.75
const HOP_T := 1.12
const SPRING := 0.27
## Where on the rainbow she takes you.
const TOP := 0.6

enum { CLOSED, WAIT, RACE, STAIR, BUSY, HOME }

var ranch: Node3D
var player: CharacterBody3D
var ground_fn: Callable
## Pays `n` bits, with the toast (ranch.gd).
var pay := Callable()
var state := CLOSED
var her: StageActor
## Metres of the race behind you, on the lane.
var gone := 0.0
var climbing := false
## The cloud you are on, or going to.
var step := 0
## Times you missed one and were caught.
var saves := 0

## She is somewhere else today, and says so there (world/rainboom_day.gd).
var lent := false

var _day := -1
var _phase := -1
var _laid := ""
var _sky := ""
var _alone := false
var _root: Node3D
var _cast: Node3D
var _cues: Node3D
var _band: MeshInstance3D
var _band_mat: ShaderMaterial
var _band_len := 1.0
var _kite: MeshInstance3D
var _trail: MeshInstance3D
var _trail_at := PackedVector3Array()
var _trail_on := false
var _bed: Node3D
var _wings: SkeletonModifier3D
var _pose: SkeletonModifier3D
var _doubles: Array = []
var _dipped := false
var _t := 0.0
var _hooves: AudioStreamPlayer3D

## Whoever is in it: [metres along, frame, how much of her is here, metres she has run].
var _who: Array = []
var _shown := 0
var _still := 0.0
var _q := 0.0
var _q_was := 0.0
var _started := false
var _race_t := 0.0
var _her_at := 0.0
var _her_v := 0.0
var _nap := 0.0
var _napped := false
var _pads: Array[Dictionary] = []
var _lap := 0
var _laps_left: Array[Node3D] = []
var _barked := {}

var _clouds: Array[Node3D] = []
var _over := false
var _hop := 0.0
var _hop_t := HOP_T
var _hop_h := 2.2
var _from := Vector3.ZERO
var _x := 0.0
var _xv := 0.0
var _pressed := -9.0
var _climb_t := 0.0
var _falling := -1.0
var _caught := false
var _star_at: Node3D
var _rig: Node3D
var _aim: Node3D
var _vis_was := Transform3D.IDENTITY


func setup(ranch_: Node3D, player_: CharacterBody3D, ground_: Callable) -> void:
	name = "RainbowRun"
	ranch = ranch_
	player = player_
	ground_fn = ground_


# --- the story ------------------------------------------------------------------------------

func _story() -> Object:
	var gs: Object = ranch.get("_game_state")
	return gs.get("story") if gs != null else null


func _flag(id: String) -> bool:
	return _story() != null and bool(_story().call("has_flag", id))


func _set_flag(id: String) -> void:
	_story().call("set_flag", id)


func done() -> bool:
	return _flag("dash_done")


## Somepony has rolled it up and put a price on it (world/improve_carpet.gd). There is the grass, and her cloud, and
## she sits on it and looks at you.
func rolled() -> bool:
	return done() and _flag("imp_carpet")


func _sent() -> Array:
	return ranch.call("_delivered_named_ids") if ranch.has_method("_delivered_named_ids") else []


func sent_off() -> bool:
	return _sent().any(func(id: Variant) -> bool: return StringName(str(id)) == HER)


## Who is in it, [coat, mane, row] each, four at most: the first you sent and the last three
## (Rainbow Dash before anypony, if she is one of them), or strangers.
func who() -> Array:
	var all := RecitalScript.sent_colors(_story(), _sent()).filter(func(c: Variant) -> bool: return c is Array and (c as Array).size() == 2)
	if sent_off():
		var hers: Array = RecitalScript.COLORS[String(HER)]
		all = [hers] + all.filter(func(c: Array) -> bool: return str(c[0]) != hers[0])
	if all.is_empty():
		all = STRANGERS
	if all.size() > 4:
		all = [all[0]] + all.slice(-3)
	return all.map(func(c: Array) -> Array: return Herd.look(c))


## The rainbow in the sky, once you have seen it for what it is.
func _paint_sky() -> void:
	var want := "%s %s" % [done(), who() if done() else []]
	if want == _sky:
		return
	_sky = want
	if _frame() != null and done():
		_frame().call("set_herd", who())
		_frame().call("herd_moment", -1.0)


func _frame() -> Node3D:
	var f: Variant = ranch.get("valley_frame")
	return f as Node3D if is_instance_valid(f) and f is Node3D else null


func _open() -> bool:
	if _day < FIRST_DAY:
		return false
	return _phase == WorldStateScript.Phase.DAY or _phase == WorldStateScript.Phase.DUSK


func _free() -> bool:
	if player == null or Cinematic.is_playing() or not player.is_on_floor():
		return false
	if ranch.has_method("_free_for_the_end") and not bool(ranch.call("_free_for_the_end")):
		return false
	return true


## The clock's word, a few times a second: the phase and the day (0-based).
func tick(phase: int, day: int) -> void:
	_phase = phase
	_day = day
	if _story() == null or player == null or state == BUSY:
		return
	_alone = sent_off()
	_paint_sky()
	var want := "%s %s %s %s %s %s" % [_flag("dash_met"), done(), rolled(), _alone or lent, _flag("boom_done"), who()]
	if want != _laid or _root == null:
		_send_home()
		_lay()
		_laid = want
	var far := _flat(player.global_position, here())
	if _open() and far < CAST_FROM:
		# (Her body is put together on a worker first; asked again next time. On the spot it was 87 ms.)
		if state == CLOSED and (_alone or lent or StageActor.may_stand(HER)):
			_call_cast()
	elif state != CLOSED and (far > CAST_TILL or not _open() and (far > 34.0 or _phase == WorldStateScript.Phase.NIGHT and _free())):
		_send_home()
	_double(state != CLOSED and far < 50.0 and not _alone)
	# (Asked each round: it may have come to the station since. Back only where you do not see it come from nowhere.)
	# (Her stair of clouds begins beside the rails: it stood in the way of that too.)
	if state == RACE or state == STAIR:
		_train_out(true)
	elif state == CLOSED or far > 55.0:
		_train_out(false)
	if state == WAIT and _free() and _flat(player.global_position, _g(LINE.x, LINE.y)) < SEE_FROM:
		_intro()
	elif state == STAIR and _free() and _flat(player.global_position, _foot()) < 1.5:
		_climb()


# --- places ---------------------------------------------------------------------------------

func _g(x: float, z: float, up := 0.0) -> Vector3:
	return Vector3(x, float(ground_fn.call(x, z)) + up, z)


func here() -> Vector3:
	return _g(MID.x, MID.y)


func _foot() -> Vector3:
	return _g(FOOT.x, FOOT.y)


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


static func _yaw_to(from: Vector3, to: Vector3) -> float:
	var d := to - from
	return atan2(-d.x, -d.z)


## Round the track, `q` from 0 to 4: the near side (going west), the west turn, the far side, the
## east turn. `off` from the line it goes round. On the grass, `up` over it.
func _at(q: float, off: float, up := 0.0) -> Vector3:
	q = fposmod(q, 4.0)
	var p: Vector2
	if q < 1.0:
		p = MID + Vector2(HALF - 2.0 * HALF * q, off)
	elif q < 2.0:
		var a := PI * (q - 1.0)
		p = MID + Vector2(-HALF - sin(a) * off, cos(a) * off)
	elif q < 3.0:
		p = MID + Vector2(-HALF + 2.0 * HALF * (q - 2.0), -off)
	else:
		var a := PI * (q - 3.0)
		p = MID + Vector2(HALF + sin(a) * off, -cos(a) * off)
	return _g(p.x, p.y, up)


## Which way it goes there.
func _way(q: float, off := LANE) -> Vector3:
	var d := _at(q + 0.02, off) - _at(q - 0.02, off)
	d.y = 0.0
	return d.normalized()


## Metres round from q = 0, `off` out, and back again.
static func _m(q: float, off: float) -> float:
	var turn := PI * off
	var whole := floorf(q / 4.0)
	q -= whole * 4.0
	var side := 2.0 * HALF
	var part := minf(q, 1.0) * side + clampf(q - 1.0, 0.0, 1.0) * turn + clampf(q - 2.0, 0.0, 1.0) * side + clampf(q - 3.0, 0.0, 1.0) * turn
	return whole * _round(off) + part


static func _round(off: float) -> float:
	return 4.0 * HALF + TAU * off


static func _q_of_m(m: float, off: float) -> float:
	var whole := floorf(m / _round(off))
	m -= whole * _round(off)
	var side := 2.0 * HALF
	var turn := PI * off
	var q := 0.0
	for l: float in [side, turn, side, turn]:
		if m <= l:
			return whole * 4.0 + q + m / l
		m -= l
		q += 1.0
	return whole * 4.0 + 4.0


## Where round the track that is.
func _q_at(p: Vector3) -> float:
	var x := p.x - MID.x
	var z := p.z - MID.y
	if x < -HALF:
		return 1.0 + clampf(atan2(-x - HALF, z) / PI, 0.0, 1.0)
	if x > HALF:
		return 3.0 + clampf(atan2(x - HALF, -z) / PI, 0.0, 1.0)
	return (HALF - x) / (2.0 * HALF) if z > 0.0 else 2.0 + (x + HALF) / (2.0 * HALF)


## How far from the lane.
func _aside(p: Vector3) -> float:
	return _flat(p, _at(_q_at(p), LANE))


# --- the rainbow in the grass ----------------------------------------------------------------

func _new_band(on: Node3D) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.mesh = ArrayMesh.new()
	n.top_level = true
	on.add_child(n)
	n.global_transform = Transform3D.IDENTITY
	var m := ShaderMaterial.new()
	m.shader = RUN_SHADER
	m.set_shader_parameter(&"herd", Herd.SHEET)
	m.set_shader_parameter(&"tall", TALL)
	var first: Color = who()[0][0]
	m.set_shader_parameter(&"more", Vector3(first.r, first.g, first.b))
	n.material_override = m
	return n


## A strip along `pts`, its other edge at `tops`. Metres along it.
static func _strip(n: MeshInstance3D, pts: PackedVector3Array, tops: PackedVector3Array) -> float:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	var along := 0.0
	for i in pts.size():
		if i > 0:
			along += pts[i].distance_to(pts[i - 1])
			var a := i * 2 - 2
			ix.append_array([a, a + 1, a + 2, a + 1, a + 3, a + 2])
		v.append(pts[i])
		uv.append(Vector2(along, 1.0))
		v.append(tops[i])
		uv.append(Vector2(along, 0.0))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = ix
	var m := n.mesh as ArrayMesh
	m.clear_surfaces()
	if pts.size() > 1:
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		(n.material_override as ShaderMaterial).set_shader_parameter(&"len", along)
	return along


## The track, as much of it as is laid (0 to 1).
func _lay_band(k: float) -> void:
	var a := PackedVector3Array()
	var b := PackedVector3Array()
	var n := maxi(2, int(120 * k))
	var q0 := _q_at(_g(LINE.x, LINE.y))
	for i in n + 1:
		var q := q0 + 4.0 * k * i / n
		a.append(_at(q, IN_IT, 0.28))
		b.append(a[-1] + Vector3(0, TALL, 0))
	_band_len = _strip(_band, a, b)
	_band_mat.set_shader_parameter(&"ends", 0.0 if k >= 1.0 else 1.0)


## Metres along the rainbow at `q` (it starts at the line).
func _band_m(q: float) -> float:
	return _m(q, IN_IT) - _m(_q_at(_g(LINE.x, LINE.y)), IN_IT)


## Its loose end, over the roof.
func _fly_kite() -> void:
	var a := PackedVector3Array()
	var b := PackedVector3Array()
	var c := _cloud_at()
	for i in 41:
		var k := i / 40.0
		var w := sin(_t * 1.7 - k * 7.0) * k
		var p := c + Vector3(-0.9 - 5.0 * k + 1.3 * w, 0.2 + 17.0 * k * (1.0 - 0.12 * k) - 1.6 * sin(PI * minf(k * 5.0, 1.0)), 0.7 - 1.0 * k + 1.5 * sin(_t * 1.1 - k * 5.0) * k)
		var twist := 0.5 + 0.8 * sin(_t * 0.9 - k * 4.0) * k
		a.append(p)
		b.append(p + Vector3(cos(twist), 0.35, -sin(twist) * 0.6).normalized() * 1.9)
	_strip(_kite, a, b)


func _cloud_at() -> Vector3:
	return _g(LINE.x - 0.4, MID.y, 3.1)


## Tell the rainbow who is where in it.
func _show_who() -> void:
	var r := PackedVector4Array()
	var c := PackedVector4Array()
	var m := PackedVector4Array()
	var looks := who()
	for i in 6:
		if i < _shown:
			var w: Array = _who[i]
			var l: Array = looks[i]
			r.append(Vector4(w[0], w[1], l[2], w[2]))
			c.append(Vector4(l[0].r, l[0].g, l[0].b, 1.0))
			m.append(Vector4(l[1].r, l[1].g, l[1].b, 1.0))
		else:
			r.append(Vector4.ZERO)
			c.append(Vector4.ONE)
			m.append(Vector4.ONE)
	_band_mat.set_shader_parameter(&"runner", r)
	_band_mat.set_shader_parameter(&"coat", c)
	_band_mat.set_shader_parameter(&"mane", m)
	_band_mat.set_shader_parameter(&"runners", _shown)


## They keep up with you: `want` is where round the track the first of them belongs.
func _run_with(delta: float, want_q: float, turn_head := true) -> void:
	var any := false
	for i in _shown:
		var w: Array = _who[i]
		var want := _band_m(want_q) - 2.7 * i
		var d := wrapf(want - float(w[0]), -_band_len * 0.5, _band_len * 0.5)
		var go := clampf(d * 5.0, -16.0, 16.0) * delta
		if absf(d) < 0.05:
			go = d
		w[0] = fposmod(float(w[0]) + go, _band_len)
		w[2] = minf(1.0, float(w[2]) + delta * 1.2)
		var fast := absf(go) / maxf(delta, 0.001)
		if fast > 0.7:
			any = true
			w[3] = float(w[3]) + absf(go)
			w[1] = float(int(float(w[3]) / 2.6 * Herd.RUN) % Herd.RUN)
		elif turn_head:
			w[1] = float(Herd.RUN) + clampf(floorf((_still - 0.7 - 0.25 * i) * 9.0), 0.0, 3.0)
		else:
			w[1] = float(Herd.RUN)
	_still = 0.0 if any else _still + delta
	_show_who()


func _bring_who(n: int, at_q: float) -> void:
	n = mini(n, who().size())
	while _shown < n:
		_who.append([fposmod(_band_m(at_q) - 2.7 * _shown, _band_len), 0.0, 0.0, 0.9 * _shown])
		_shown += 1
	_show_who()


# --- the set --------------------------------------------------------------------------------

func _put(on: Node3D, id: StringName, at: Vector3, size := 1.0, yaw := 0.0) -> Node3D:
	var n := GameProps.make(id)
	on.add_child(n)
	n.global_position = at
	n.rotation.y = yaw
	n.scale = Vector3.ONE * size
	return n


func _cloud(on: Node3D, at: Vector3, size: float, yaw := 0.0, nap := false) -> Node3D:
	var n := _put(on, &"nap_cloud" if nap else &"cloud", at, size, yaw)
	GameProps.tint(n, Color(0.97, 0.98, 1.0), 0.35)
	return n


func _lay() -> void:
	if _root != null:
		_root.queue_free()
	_root = Node3D.new()
	_root.name = "Set"
	add_child(_root)
	_band = null
	_who.clear()
	_shown = 0
	if not _flag("dash_met"):
		return
	if rolled():
		_cloud(_root, _cloud_at(), 1.0, PI * 0.5, true)
		return
	_band = _new_band(_root)
	_band_mat = _band.material_override
	_lay_band(1.0)
	if done():
		_cloud(_root, _cloud_at(), 1.0, PI * 0.5, true)
		_bring_who(4, _q_at(_g(LINE.x, LINE.y)) + 0.05)


# --- the cast -------------------------------------------------------------------------------

func _call_cast() -> void:
	_t = 0.0
	_new_cues()
	_barked.clear()
	_cast = Node3D.new()
	_cast.name = "Cast"
	add_child(_cast)
	_trail = _new_band(_cast)
	(_trail.material_override as ShaderMaterial).set_shader_parameter(&"eighth", 0.0)
	(_trail.material_override as ShaderMaterial).set_shader_parameter(&"ends", 1.0)
	(_trail.material_override as ShaderMaterial).set_shader_parameter(&"tall", 0.4)
	_trail_at.clear()
	_trail_on = false
	if not _alone and not lent:
		_spawn_her()
	if done():
		state = HOME
		if _flag("boom_done"):
			# Best Young Flyer. She sleeps by it; or it is all there is on the cloud.
			_put(_cast, &"rb_crown", _cloud_at() + Vector3(-0.8, 0.42, 0.45), 1.15, 0.5)
		_sleep_her(_cloud_at())
		if rolled() and her != null:
			her.clip(&"sit")
			her.express(&"sad", 0.0)
			her.acting.blink_interval = Vector2(3.0, 5.0)
	elif _flag("dash_raced"):
		_stair()
	elif _flag("dash_met"):
		_line_up()
	else:
		state = WAIT
		_bed = _cloud(_cast, _cloud_at(), 1.0, PI * 0.5, true)
		_kite = _new_band(_cast)
		(_kite.material_override as ShaderMaterial).set_shader_parameter(&"ends", 1.0)
		_sleep_her(_cloud_at())


func _spawn_her() -> void:
	her = StageActor.spawn(_cast, HER, _cloud_at())
	her.acting.coat_override = Color(0.47, 0.76, 0.95)
	her.acting.painted_lid = false
	var sk := her.body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_wings = WingScript.attach(sk)
	_pose = FlyPoseScript.attach(sk)


## Off the ground, legs `trail`ing (0 hanging, 1 flat out).
func _air_her(trail: float) -> void:
	if her == null:
		return
	PonyWings.set_spread(her.body, true)
	_wings.influence = 1.0
	_pose.influence = 0.35 + 0.65 * trail
	if her.anim.current_animation != &"idle":
		her.clip(&"idle", 0.1)


func _ground_her(clip := &"idle") -> void:
	if her == null:
		return
	PonyWings.set_spread(her.body, false)
	_wings.influence = 0.0
	_pose.influence = 0.0
	her.rotation = Vector3(0, her.rotation.y, 0)
	her.clip(clip, 0.1)


func _sleep_her(on: Vector3) -> void:
	if her == null:
		return
	_ground_her(&"sleep")
	her.global_position = on + Vector3(0, 0.36, 0)
	her.face(her.global_position + Vector3(0, 0, 1))
	her.express(&"asleep", 0.0)
	her.acting.blink_interval = Vector2(60.0, 90.0)


func _wake_her() -> void:
	if her != null:
		her.acting.blink_interval = Vector2(2.0, 4.0)
		her.express(&"grin", 0.1)


func _send_home() -> void:
	state = CLOSED
	climbing = false
	her = null
	_kite = null
	_bed = null
	_trail = null
	_star_at = null
	_hooves = null
	_wings = null
	_pose = null
	_pads.clear()
	_clouds.clear()
	_laps_left.clear()
	if _cast != null:
		_cast.queue_free()
		_cast = null
	_new_cues()
	_quiet(false)
	_double(false)


## One of her: while she is at practice, the one in your pen, on your line or about is away.
func _double(on: bool) -> void:
	if not on:
		for e: Array in _doubles:
			if is_instance_valid(e[0]):
				StageActor.bring_back(e[0])
		_doubles.clear()
		return
	if _doubles.is_empty() and not _free():
		return
	for n: Node in get_tree().get_nodes_in_group(&"pony_body"):
		var p := n as Pony
		if p == null or p.get_data() == null or StringName(p.get_data().id) != HER or p.is_stock():
			continue
		if _doubles.any(func(e: Array) -> bool: return is_instance_valid(e[0]) and e[0] == p):
			continue
		_doubles.append([p])
		StageActor.put_away(p)


# --- every frame ----------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _root == null or player == null or _story() == null or _cast == null:
		return
	_t += delta
	if _kite != null and is_instance_valid(_kite):
		_fly_kite()
	_draw_trail()
	if climbing:
		_bounce(delta)
	if state == BUSY or Cinematic.is_playing():
		return
	if _bed != null and her != null and state == WAIT:
		_bed.scale = Vector3.ONE + Vector3(0.03, -0.03, 0.03) * sin(_t * 2.2)
	if state == RACE:
		_race(delta)
	elif state == STAIR:
		_run_with(delta, _q_at(_foot()))
		_float_clouds()
		if her != null:
			_hover_her(_foot() + Vector3(-2.4, 1.5 + 0.12 * sin(_t * 3.0), 0.6), player.global_position)
	elif state == HOME:
		_every_day(delta)


## Her rainbow, behind her (or behind nopony).
func _draw_trail() -> void:
	if _trail == null or not is_instance_valid(_trail):
		return
	var p := _trail_from()
	if _trail_on and p != Vector3.INF:
		if _trail_at.is_empty() or _trail_at[-1].distance_to(p) > 0.12:
			_trail_at.append(p)
	elif not _trail_at.is_empty():
		_trail_at = _trail_at.slice(2)
	if _trail_at.size() > 46:
		_trail_at = _trail_at.slice(_trail_at.size() - 46)
	var tops := PackedVector3Array()
	for q in _trail_at:
		tops.append(q + Vector3(0, 0.4, 0))
	_trail.visible = _trail_at.size() > 3
	if _trail.visible:
		_strip(_trail, _trail_at, tops)


var _trail_node: Node3D


func _trail_from() -> Vector3:
	if her != null:
		return her.global_position + her.global_basis * Vector3(0, 0.55, 0.55)
	return _trail_node.global_position if _trail_node != null and is_instance_valid(_trail_node) else Vector3.INF


func _hover_her(at: Vector3, look: Vector3) -> void:
	_air_her(0.1)
	her.global_position = her.global_position.lerp(at, 0.08)
	her.rotation.x = 0.0
	her.rotation.z = 0.0
	her.face(look)


# --- the race -------------------------------------------------------------------------------

## You are running it (world/appleloosa.gd: no ticket then).
func racing() -> bool:
	return state == RACE and _started


## The train to Appleloosa is off her course (appleloosa.gd out_on_a_run).
func _train_out(out: bool) -> void:
	var apple := ranch.get("_apple") as Node3D
	if apple != null:
		apple.call("out_on_a_run", out)


## She is at the line, and so is a cloud for every lap.
func _line_up() -> void:
	state = RACE
	_train_out(true)
	gone = 0.0
	_lap = 0
	_started = false
	_race_t = 0.0
	_her_v = 0.0
	_nap = 0.0
	_napped = false
	_who.clear()
	_shown = 0
	_show_who()
	_her_at = _m(_q_at(_g(LINE.x, LINE.y)), HERS) + 1.6
	for q in PADS:
		var p := _at(q, LANE, 0.12)
		var c := _cloud(_cast, p, 1.9)
		c.scale = Vector3(1.9, 1.2, 1.9)
		_pads.append({"node": c, "at": p, "wait": 0.0})
	for i in LAPS:
		_laps_left.append(_cloud(_cast, _g(LINE.x + 1.1 * (i - 1), MID.y, 4.6), 1.1))
	if her != null:
		_air_her(0.2)
		her.global_position = _at(_q_of_m(_her_at, HERS), HERS, HIGH - 0.2)
		her.express(&"cocky", 0.1)


func _race(delta: float) -> void:
	var p := player.global_position
	var q := _q_at(p)
	if not _started:
		_hover_her(_at(_q_of_m(_her_at, HERS), HERS, HIGH - 0.2 + 0.1 * sin(_t * 3.0)), p) if her != null else null
		_q_was = q
		var from_line := wrapf(_m(q, LANE) - _m(_q_at(_g(LINE.x, LINE.y)), LANE), -_round(LANE) * 0.5, _round(LANE) * 0.5)
		if from_line > 0.8 and from_line < 9.0 and _aside(p) < 3.5 and Vector2(player.velocity.x, player.velocity.z).length() > 2.0:
			_started = true
			gone = from_line
			_wake_her()
			_trail_on = true
			SceneSound.play(_cues, &"whoosh_by")
			SceneSound.music(_cues, &"derpy_theme", -4.0)
		return
	_race_t += delta
	var dq := wrapf(q - _q_was, -2.0, 2.0)
	_q_was = q
	if _aside(p) < 6.0 and absf(dq) < 0.5:
		gone += _m(q, LANE) - _m(q - dq, LANE)
	var one := _round(LANE)
	if gone > one * (_lap + 1) and _lap < LAPS:
		_lap += 1
		var c := _laps_left.pop_back() as Node3D
		if c != null:
			_burst(c)
		if _lap == 1:
			_bark("Not bad. For a walker.")
		elif _lap == 2:
			_bark("Last lap! Go go go!")
	_bounce_pads(delta, p)
	_lead(delta, one)
	# Somepony has been behind you for a while.
	if gone > one * 1.12 and _shown == 0:
		_bring_who(1, q - 0.35)
		_hoofbeats(true)
	if gone > one * 2.1 and _shown == 1:
		_bring_who(4, q - 0.4)
	_run_with(delta, q + 0.035)
	if _hooves != null:
		_hooves.global_position = _at(q, IN_IT, 1.0)
		_hooves.volume_db = lerpf(_hooves.volume_db, -4.0 if _still <= 0.0 else -60.0, clampf(delta * 6.0, 0.0, 1.0))
	if _lap >= LAPS or _race_t > ENOUGH and gone > one * 1.6 and wrapf(q - _q_at(_g(LINE.x, LINE.y)), -2.0, 2.0) * wrapf(q - dq - _q_at(_g(LINE.x, LINE.y)), -2.0, 2.0) < 0.0 and absf(dq) < 0.5:
		_photo()


## She is always just ahead, or, if you are not coming, asleep.
func _lead(delta: float, one: float) -> void:
	if her == null:
		return
	var start := _m(_q_at(_g(LINE.x, LINE.y)), HERS)
	var you := gone * _round(HERS) / one
	var ahead := _her_at - start - you
	if _nap > 0.0:
		_nap += delta
		if ahead < 5.0 or _nap > 14.0:
			_nap = 0.0
			_burst(_bed)
			_bed = null
			_wake_her()
			_trail_on = true
			SceneSound.play(_cues, &"whoosh_by")
		return
	var home := smoothstep(one * (LAPS - 0.35), one * LAPS, gone)
	var want := lerpf(4.6 + 1.4 * sin(_race_t * 0.9), 0.6, home)
	var slow := Vector2(player.velocity.x, player.velocity.z).length() < 2.2
	if slow and ahead < 11.0:
		want = 12.0
	_her_v = lerpf(_her_v, clampf((want - ahead) * 2.2 + (0.0 if slow else 7.0), 0.0, 17.0), clampf(delta * 4.0, 0.0, 1.0))
	_her_at += _her_v * delta
	var q := _q_of_m(_her_at, HERS)
	var f := _way(q, HERS)
	var turn := f.cross(_way(q + 0.08, HERS)).y
	_air_her(1.0)
	var at := _at(q, HERS, HIGH + 0.22 * sin(_race_t * 2.1))
	her.global_position = her.global_position.lerp(at, 1.0 - exp(-18.0 * delta))
	her.rotation = Vector3(0, lerp_angle(her.rotation.y, atan2(-f.x, -f.z), clampf(delta * 10.0, 0.0, 1.0)), lerpf(her.rotation.z, clampf(turn * 2.4, -0.7, 0.7), clampf(delta * 6.0, 0.0, 1.0)))
	if slow and ahead > 9.0 and _race_t > 4.0:
		_nap = 0.01
		_trail_on = false
		_bed = _cloud(_cast, her.global_position + Vector3(0, 0.1, 0), 1.0, her.rotation.y + PI * 0.5, true)
		_ground_her(&"sleep")
		her.global_position = _bed.global_position + Vector3(0, 0.36, 0)
		her.rotation.y = _bed.rotation.y
		her.express(&"asleep", 0.0)
		if not _napped:
			_napped = true
			_bark("Wake me when you get here.")


func _bounce_pads(delta: float, p: Vector3) -> void:
	for d in _pads:
		d.wait = maxf(0.0, float(d.wait) - delta)
		var c := d.node as Node3D
		if d.wait > 0.0 or _flat(p, d.at) > PAD_R or p.y > (d.at as Vector3).y + 1.0:
			continue
		d.wait = 0.9
		var f := _way(_q_at(p) + 0.1)
		var v := Vector3(player.velocity.x, 0, player.velocity.z)
		var fast := clampf(v.length() + 2.2, 8.4, 11.5)
		v = (v.normalized() * 0.5 + f).normalized() * fast
		player.velocity = Vector3(v.x, 5.0, v.z)
		_snd("boing", d.at, 0.0, 9.0)
		c.create_tween().tween_property(c, "scale", Vector3(1.9, 1.2, 1.9), 0.5).from(Vector3(2.6, 0.5, 2.6)).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		_puffs(d.at, 5)


# --- cameras --------------------------------------------------------------------------------

func _quiet(on: bool) -> void:
	if _dipped == on:
		return
	_dipped = on
	if ranch != null and ranch.has_method("_music_dip"):
		ranch.call("_music_dip", on)


## Play `shots` with the set clear; true if it was skipped. Shots marked `hers` are only for when
## she is here, `alone` for when she is not.
func _film(shots: Array) -> bool:
	shots = shots.filter(func(s: Dictionary) -> bool: return not (s.has("hers") and _alone) and not (s.has("alone") and not _alone))
	var at := here()
	var cams: Array[Vector3] = []
	for s: Dictionary in shots:
		for k: String in ["from", "to"]:
			if s.get(k) is Vector3 and not s.has("follow") and not s.has("high"):
				cams.append(s[k])
	var hidden := StageActor.clear_set(ranch, at, 40.0)
	var keep: Array = [self, player]
	for path in [^"Buildings/Farmhouse", ^"Buildings/Barn", ^"Buildings/Depot"]:
		if ranch.get_node_or_null(path) != null:
			keep.append(ranch.get_node(path))
	if not cams.is_empty():
		hidden.append_array(StageActor.clear_view(ranch, cams, at + Vector3(0, 1.0, 0), keep))
	_quiet(true)
	var skipped: bool = await Cinematic.shared(get_tree()).play(shots, {"freeze": [player], "host": ranch})
	_new_cues()
	player.visible = true
	StageActor.restore_set(hidden)
	_quiet(false)
	return skipped


func _stand_player(at: Vector3, toward: Vector3) -> void:
	at.y = float(ground_fn.call(at.x, at.z)) + 0.05
	player.global_position = at
	player.velocity = Vector3.ZERO
	_turn_you(_yaw_to(at, toward))
	if player.has_method("reset_tick_blend"):
		player.call("reset_tick_blend")
	var rig := player.get_node_or_null(^"CameraPivot/CameraRig")
	if rig != null and rig.has_method("reset_look"):
		rig.call("reset_look", _yaw_to(at, toward))


func _turn_you(yaw: float) -> void:
	var vis := player.get_node_or_null(^"Visuals") as Node3D
	if vis != null:
		vis.rotation = Vector3(0, yaw, 0)


func _your_clip(clip: StringName, at := -1.0) -> void:
	var an: AnimationPlayer = player.call("get_animation_player") if player.has_method("get_animation_player") else null
	if an == null or not an.has_animation(clip):
		return
	if an.current_animation != clip:
		an.play(clip, 0.0 if Cinematic.is_playing() else 0.1, 0.0 if at >= 0.0 else 1.0)
	if at < 0.0 and Cinematic.is_playing():
		an.seek(0.0, true)
	if at >= 0.0:
		an.seek(fposmod(at, an.get_animation(clip).length), true)


func _after(secs: float, f: Callable) -> void:
	var tw := _cues.create_tween()
	tw.tween_interval(secs)
	tw.tween_callback(f)


func _new_cues() -> void:
	if _cues != null and is_instance_valid(_cues):
		_cues.free()
	_cues = Node3D.new()
	_cues.name = "Cues"
	add_child(_cues)
	_hooves = null


## Her voice for it: assets/audio/voice/proof/rainbowdash/run_<take>.wav.
func _line(take: String, text: String) -> void:
	if her != null:
		her.speak("rainbowdash/run_" + take, text, Cinematic.shared(get_tree()))


func _bark(text: String) -> void:
	if her != null and not _barked.has(text):
		_barked[text] = true
		BarkScript.pop(her, text, 2.4, HER)


## Her face: `side` to the right of her as you look at her, `back` away. `place` puts her there first.
func _face_shot(side: float, back: float, secs: float, call: Callable, place: Callable, up := 0.05, fov := 34.0) -> Dictionary:
	return {"hers": true, "time": secs, "fov": fov, "dof": "look", "ease": "hold",
		"setup": func() -> Dictionary:
			place.call()
			var f := her.face_point()
			var b := Basis(Vector3.UP, her.rotation.y + PI)
			return {"from": f + b * Vector3(side, up, back), "look": f + b * Vector3(side * -0.06, 0.02, 0)},
		"call": call}


func _place_her(at: Vector3, toward: Vector3, air := 0.1) -> void:
	if her == null:
		return
	her.stop()
	her.global_position = at
	her.rotation = Vector3.ZERO
	her.face(toward)
	if air > 0.0:
		_air_her(air)
	else:
		_ground_her()
	_pose_now(&"idle")


## In the pose this instant, so the camera is worked out from where her face will be.
func _pose_now(clip: StringName) -> void:
	her.anim.play(clip, 0.0)
	her.anim.seek(0.0, true)


# --- hello ----------------------------------------------------------------------------------

func _intro() -> void:
	state = BUSY
	_set_flag("dash_met")
	_new_cues()
	var line := _g(LINE.x, LINE.y)
	var you := line + Vector3(1.6, 0, 1.0)
	var c := _cloud_at()
	var hover := line + Vector3(-1.5, 0.75, -0.3)
	var lay := func(k: float) -> void:
		_lay_band(maxf(k, 0.02))
		if her != null:
			var q := _q_at(line) + 4.0 * k
			var f := _way(q, IN_IT)
			her.global_position = _at(q, IN_IT, 1.0)
			her.rotation = Vector3(0, atan2(-f.x, -f.z), 0.0)
	await _film([
		# A cloud, a tail hanging off it, and a loose end of rainbow going up over the house.
		{"from": line + Vector3(3.8, 0.7, 5.6), "to": line + Vector3(3.3, 0.8, 4.8), "look": c + Vector3(-1.4, 1.7, 0), "time": 4.4, "fov": 58.0, "dof_amount": 0.0,
			"call": func() -> void:
				_stand_player(you, c)
				_after(2.6, func() -> void: _bump())},
		_face_shot(0.5, 2.3, 3.6, func() -> void:
			player.visible = false
			_wake_her()
			her.express(&"angry", 0.0)
			_after(0.5, func() -> void: _line("training", "I'm not asleep. I'm training."))
			_after(2.6, func() -> void: her.express(&"cocky", 0.2)),
			func() -> void:
				_ground_her(&"lie")
				_pose_now(&"lie")
				her.global_position = c + Vector3(0, 0.36, 0)
				her.face(c + Vector3(0.4, 0, 2))),
		_face_shot(-0.6, 2.7, 3.6, func() -> void:
			_burst(_bed)
			_bed = null
			her.express(&"grin", 0.1)
			_after(0.5, func() -> void: _line("borrowed", "I borrowed some rainbow.")),
			_place_her.bind(hover, you)),
		# She takes hold of it and goes.
		{"from": _g(MID.x + 7.0, MID.y - 11.0, 3.4), "to": _g(MID.x + 5.0, MID.y - 10.5, 3.2), "look": _g(MID.x - 3.0, MID.y, 0.8), "time": 4.2, "fov": 66.0, "dof_amount": 0.0,
			"call": func() -> void:
				player.visible = true
				if _bed != null:
					_burst(_bed)
					_bed = null
				if _kite != null:
					_kite.queue_free()
					_kite = null
				_band = _new_band(_root)
				_band_mat = _band.material_override
				lay.call(0.02)
				if her != null:
					_air_her(1.0)
				SceneSound.play(_cues, &"whoosh_by")
				_after(1.8, func() -> void: SceneSound.play(_cues, &"whoosh_by"))
				_cues.create_tween().tween_method(lay, 0.02, 1.0, 3.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)},
		_face_shot(0.5, 2.5, 3.6, func() -> void:
			_lay_band(1.0)
			player.visible = false
			her.express(&"cocky", 0.1)
			_after(0.5, func() -> void: _line("laps", "Three laps. Try to see me.")),
			_place_her.bind(hover, you)),
		{"alone": true, "from": line + Vector3(2.0, 1.4, 4.4), "to": line + Vector3(1.0, 1.3, 3.6), "look": _at(_q_at(line) + 0.02, IN_IT, 1.2), "time": 5.0, "fov": 46.0,
			"call": func() -> void:
				_lay_band(1.0)
				player.visible = false
				_bring_who(1, _q_at(line) + 0.02)
				_who[0][1] = float(Herd.RUN)
				_cues.create_tween().tween_method(func(k: float) -> void:
					_who[0][2] = k
					_show_who(), 0.0, 1.0, 1.4)
				_heads(2.2)
				_after(3.6, func() -> void: _dash_off(1.4))},
	])
	_send_home()
	_lay()
	_laid = "%s %s %s %s" % [_flag("dash_met"), done(), _alone, who()]
	_stand_player(_g(LINE.x + 1.5, LINE.y), _g(LINE.x - 10.0, LINE.y))
	_call_cast()


func _bump() -> void:
	if _bed == null:
		return
	_snd("boing", _cloud_at(), -6.0, 9.0)
	for n: Node3D in [_bed, her]:
		if n != null:
			var y := n.global_position.y
			n.create_tween().tween_property(n, "global_position:y", y, 0.5).from(y + 0.16).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


## Whoever is in it turns to look, `after` seconds from now.
func _heads(after: float, n := 1) -> void:
	for i in n:
		for k in 3:
			_after(after + 0.11 * k + 0.2 * i, func() -> void:
				if i < _shown:
					_who[i][1] = float(Herd.RUN + 1 + k)
					_show_who())


## And is gone, along the rainbow.
func _dash_off(secs: float) -> void:
	var from: Array = _who.slice(0, _shown).map(func(w: Array) -> float: return w[0])
	_cues.create_tween().tween_method(func(k: float) -> void:
		for i in _shown:
			_who[i][0] = fposmod(from[i] + 18.0 * k, _band_len)
			_who[i][1] = float(int(18.0 * k / 2.6 * Herd.RUN) % Herd.RUN)
		_show_who(), 0.0, 1.0, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)


# --- a tie ----------------------------------------------------------------------------------

func _photo() -> void:
	state = BUSY
	_trail_on = false
	_hoofbeats(false)
	_new_cues()
	var line := _g(LINE.x, LINE.y)
	var ql := _q_at(line)
	var you := line + Vector3(1.5, 0, 0.2)
	var hers := line + Vector3(-0.5, 0.6, -0.5)
	if _bed != null:
		_burst(_bed)
		_bed = null
	_who.clear()
	_shown = 0
	_bring_who(1, ql)
	_who[0][2] = 1.0
	var stop := _band_m(ql) - 0.4
	var place := func(m: float, frame: float) -> void:
		_who[0][0] = fposmod(m, _band_len)
		_who[0][1] = frame
		_show_who()
	await _film([
		# Over the line, all three.
		{"from": line + Vector3(0.9, 1.3, 5.6), "to": line + Vector3(0.6, 1.25, 5.0), "look": line + Vector3(-0.3, 1.2, -1.5), "time": 4.4, "fov": 58.0, "dof_amount": 0.0,
			"call": func() -> void:
				_stand_player(you, you + Vector3(-3, 0, 0))
				_place_her(hers, hers + Vector3(-3, 0, 0), 1.0)
				SceneSound.play(_cues, &"whoosh_by")
				_cues.create_tween().tween_method(func(k: float) -> void:
					player.global_position = _g(you.x + 9.0 * (1.0 - k), you.z)
					_your_clip(&"sprint", 9.0 * k / Gait.SPRINT_CLIP_SPEED)
					if her != null:
						her.global_position = hers + Vector3(9.0 * (1.0 - k), 0, 0)
					place.call(stop + 2.9 - 9.0 * (1.0 - k), float(int(9.0 * k / 2.6 * Herd.RUN) % Herd.RUN)), 0.0, 1.0, 1.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				_after(0.95, func() -> void: _puffs(you, 5))
				_after(1.16, func() -> void:
					_your_clip(&"idle")
					place.call(stop + 2.9, float(Herd.RUN))
					if her != null:
						_air_her(0.1)
						her.face(you))
				_after(1.7, func() -> void: _line("tie", "Ha! Nopony ties with me."))},
		# It was not you.
		_face_shot(0.6, 2.4, 3.6, func() -> void:
			player.visible = false
			place.call(stop, float(Herd.RUN))
			her.express(&"cocky", 0.0)
			_after(0.7, func() -> void: her.express(&"oh", 0.2))
			_after(1.0, func() -> void: _line("huh", "Hold on. Who's that?")),
			_place_her.bind(hers, hers + Vector3(0.6, 0, 2))),
		# Two steps that way. Two steps back.
		{"from": line + Vector3(0.2, 1.4, 4.4), "to": line + Vector3(0.0, 1.35, 3.8), "look": line + Vector3(-0.3, 1.2, -2.4), "time": 5.8, "fov": 50.0, "dof_amount": 0.0,
			"call": func() -> void:
				if her != null:
					_place_her(line + Vector3(1.7, 0.35, -0.7), line + Vector3(-4, 0, -0.7))
				var slide := func(from: float, to: float, at: float) -> void:
					_after(at, func() -> void:
						_cues.create_tween().tween_method(func(k: float) -> void:
							var d := lerpf(from, to, k)
							if her != null:
								her.global_position.x = line.x + 1.7 - d
								her.rotation.y = PI * 0.5 * (1.0 if to > from else -1.0)
							place.call(stop + 1.7 + d, float(int(absf(d - from) / 2.0 * Herd.RUN) % Herd.RUN)), 0.0, 1.0, 0.7).set_trans(Tween.TRANS_SINE)
						_after(0.72, func() -> void: place.call(stop + 1.7 + to, float(Herd.RUN))))
				place.call(stop + 1.7, float(Herd.RUN))
				slide.call(0.0, 1.7, 0.7)
				slide.call(1.7, 0.4, 2.3)
				_after(3.6, func() -> void:
					if her != null:
						her.face(line + Vector3(-0.8, 0, -4)))
				_heads(4.1)
				_after(4.1, func() -> void: _hall("hush", -8.0))},
		# Close.
		{"from": _at(ql + 0.03, 5.4, 1.6), "to": _at(ql + 0.03, 4.6, 1.6), "look": _at(ql + 0.03, IN_IT, 1.45), "time": 4.2, "fov": 44.0, "dof_amount": 0.0,
			"call": func() -> void:
				place.call(_band_m(ql), float(Herd.CELLS - 1))
				if her != null:
					_place_her(_at(ql + 0.085, IN_IT + 0.62, 0.12), _at(ql + 0.01, IN_IT + 0.1))
					her.express(&"happy", 0.0)
				_after(0.8, func() -> void:
					_hall("touch", -2.0)
					_twinkle(_at(ql + 0.045, IN_IT + 0.2, 1.6), 8, 0.7, (who()[0][0] as Color).linear_to_srgb()))
				_after(1.5, func() -> void: _line("warm", "Whoa. It's warm."))},
		# Where it came from.
		{"from": line + Vector3(0.3, 0.9, 5.2), "look": _at(ql, IN_IT, 1.5), "look_to": line + Vector3(3.0, 11.0, -20.0), "time": 5.0, "fov": 58.0, "dof_amount": 0.0,
			"call": func() -> void:
				player.visible = true
				_stand_player(line + Vector3(1.9, 0, 0.2), line + Vector3(1.6, 0, -6))
				if her != null:
					_place_her(line + Vector3(-1.7, 0.7, -0.3), line + Vector3(-0.5, 0, -9))
				_after(1.6, func() -> void: _line("more", "Are there more of you?"))},
		_face_shot(-0.6, 2.5, 3.6, func() -> void:
			player.visible = false
			her.express(&"determined", 0.1)
			_after(0.4, func() -> void: _line("climb", "I'll kick clouds. You climb.")),
			_place_her.bind(line + Vector3(-1.5, 0.75, -0.3), line + Vector3(1.6, 0, 1.0))),
	])
	_set_flag("dash_raced")
	_send_home()
	_lay()
	_laid = "%s %s %s %s" % [_flag("dash_met"), done(), _alone, who()]
	_stand_player(_at(1.72, LANE), _foot())
	_call_cast()


# --- up -------------------------------------------------------------------------------------

func _step_at(i: int) -> Vector3:
	var side := 3.4 * sin(i * 2.1) if i > 0 else 0.0
	return _foot() + Vector3(side, 0.35 + STEP_UP * i, -STEP_BACK * i)


## Where cloud `i` is just now: the high ones drift.
func _step_now(i: int) -> Vector3:
	return _step_at(i) + Vector3(minf(i * 0.12, 1.5) * sin(_t * 0.9 + i * 1.9), 0, 0)


func _stair() -> void:
	state = STAIR
	_who.clear()
	_shown = 0
	_bring_who(1, _q_at(_foot()))
	for i in STEPS:
		var c := _cloud(_cast, _step_at(i), 2.7, i * 1.3)
		_clouds.append(c)
	var ring := GroundCue.make(Color(1.0, 0.8, 0.35), 1.5, 1.4)
	_cast.add_child(ring)
	ring.global_position = _foot()
	if her != null:
		her.global_position = _foot() + Vector3(-2.4, 1.5, 0.6)
		her.express(&"grin", 0.0)


func _float_clouds() -> void:
	for i in _clouds.size():
		if is_instance_valid(_clouds[i]):
			_clouds[i].global_position = _step_now(i)


static func _key_of(action: StringName) -> String:
	return "" if DisplayServer.get_name() == "headless" else InputDeviceScript.hint(action)


func _climb() -> void:
	state = BUSY
	_new_cues()
	step = 0
	saves = 0
	_over = false
	_climb_t = 0.0
	_x = _foot().x
	_xv = 0.0
	_pressed = -9.0
	_falling = -1.0
	_rig = Node3D.new()
	_aim = Node3D.new()
	_cues.add_child(_rig)
	_cues.add_child(_aim)
	_star_at = _put(_cues, &"star", _step_at(1), 2.6)
	GameProps.tint(_star_at, Color(1.0, 0.8, 0.2), 0.7)
	var vis := player.get_node_or_null(^"Visuals") as Node3D
	if vis != null:
		_vis_was = vis.transform
	for m in player.find_children("HoofPlanter", "SkeletonModifier3D", true, false):
		(m as SkeletonModifier3D).active = false
	_leave(player.global_position, 1)
	_rig.global_position = player.global_position + Vector3(0, 2.4, 7.6)
	_aim.global_position = player.global_position + Vector3(0, 3.0, -2.0)
	await _film([
		{"follow": _rig, "from": Vector3.ZERO, "to": Vector3.ZERO, "look_node": _aim, "look_height": 0.0, "time": 600.0, "fov": 62.0, "dof_amount": 0.0,
			"until": func() -> bool: return _over,
			"caption": "%s  %s  steer      %s  spring" % [_key_of(&"move_left"), _key_of(&"move_right"), _key_of(&"jump")],
			"call": func() -> void:
				climbing = true
				_trail_on = true
				if her == null:
					_trail_node = _aim
				SceneSound.bed(_cues, &"breeze", -6.0, 1.0)}] + _top())
	climbing = false
	_trail_node = null
	if vis != null:
		vis.transform = _vis_was
	for m in player.find_children("HoofPlanter", "SkeletonModifier3D", true, false):
		(m as SkeletonModifier3D).active = true
	_set_flag("dash_done")
	_send_home()
	_sky = ""
	_paint_sky()
	_lay()
	_laid = "%s %s %s %s" % [_flag("dash_met"), done(), _alone, who()]
	_stand_player(_g(LINE.x + 0.5, LINE.y + 0.6), _g(LINE.x - 2.0, MID.y))
	if pay.is_valid():
		pay.call(PAY)
	_call_cast()


## Up off one cloud, to cloud `to`.
func _leave(from: Vector3, to: int) -> void:
	_from = from
	_hop = 0.0
	var far := to - step
	step = mini(to, STEPS)
	_hop_t = HOP_T * (1.0 if far < 2 else 1.32)
	_hop_h = 2.0 if far < 2 else 3.3


## A frame of it: over, up, and down on the next.
func _bounce(delta: float) -> void:
	_climb_t += delta
	_float_clouds()
	var steer := Input.get_axis(&"move_left", &"move_right") if InputMap.has_action(&"move_left") else 0.0
	if InputMap.has_action(&"jump") and Input.is_action_just_pressed(&"jump"):
		_pressed = _climb_t
	var goal := _step_now(mini(step, STEPS - 1)) if step < STEPS else _step_at(STEPS)
	var at: Vector3
	if _falling >= 0.0:
		at = _fall(delta, goal)
	else:
		_hop += delta / _hop_t
		_xv = lerpf(_xv, 0.0 if _caught else steer * 6.6, clampf(delta * 7.0, 0.0, 1.0))
		_x += _xv * delta
		if _caught:
			_x = lerpf(_x, goal.x, clampf(delta * 5.0, 0.0, 1.0))
		var k := minf(_hop, 1.0)
		at = Vector3(_x, lerpf(_from.y, goal.y + 0.7, k) + 4.0 * _hop_h * k * (1.0 - k), lerpf(_from.z, goal.z, k))
		if _hop >= 1.0:
			if step >= STEPS - 1:
				_over = true
				climbing = false
			elif _caught or absf(_x - goal.x) < LAND_R + 0.35 * saves or _climb_t > 70.0:
				_land(goal)
			else:
				_falling = 0.0
				_from = at
	player.global_position = at
	var vis := player.get_node_or_null(^"Visuals") as Node3D
	if vis != null:
		vis.rotation = Vector3(0.5 * cos(PI * minf(_hop, 1.0)) if _falling < 0.0 else -0.5, -_xv * 0.05, -_xv * 0.05)
	_your_clip(&"jump", 0.18 + 0.4 * minf(_hop, 1.0))
	_rig.global_position = _rig.global_position.lerp(Vector3(lerpf(_foot().x, at.x, 0.55), at.y + 1.7, at.z + 7.4), 1.0 - exp(-5.0 * delta))
	_aim.global_position = _aim.global_position.lerp(Vector3(lerpf(_foot().x, goal.x, 0.45), at.y + 2.4, at.z - 2.5), 1.0 - exp(-5.0 * delta))
	if _star_at != null:
		_star_at.global_position = goal + Vector3(0, 1.9 + 0.15 * sin(_t * 4.0), 0)
		_star_at.rotation.y = _t * 2.4
		_star_at.visible = step < STEPS and _falling < 0.0
	if her != null and _falling < 0.0 and (not _caught or _hop > 0.35):
		# Round and round you, because she can.
		var a := _climb_t * 2.3
		var to := at + Vector3(4.2 * cos(a), 2.6 + 0.9 * sin(a * 0.7), -2.6 + 3.0 * sin(a))
		_steer_her(to, delta, 6.0)


func _steer_her(to: Vector3, delta: float, quick: float) -> void:
	var was := her.global_position
	her.global_position = was.lerp(to, 1.0 - exp(-quick * delta))
	var d := her.global_position - was
	_air_her(1.0)
	if d.length() > 0.01:
		her.global_basis = her.global_basis.orthonormalized().slerp(Basis.looking_at(d.normalized(), Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.BACK), clampf(delta * 8.0, 0.0, 1.0))


func _land(goal: Vector3) -> void:
	_caught = false
	var spring := _climb_t - _pressed < SPRING and step + 2 < STEPS
	_pressed = -9.0
	var c := _clouds[step]
	_snd("boing", goal, 0.0, 16.0)
	_puffs(goal, 7 if spring else 4)
	c.create_tween().tween_property(c, "scale", Vector3.ONE * 2.7, 0.6).from(Vector3(3.7, 1.2, 3.7)).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if spring:
		_twinkle(goal + Vector3(0, 0.4, 0), 9, 1.5, Color(1.0, 0.85, 0.35))
		SceneSound.play(_cues, &"okay_sparkle", -8.0, 1.0 + 0.03 * step)
	_leave(Vector3(_x, goal.y + 0.7, goal.z), step + (2 if spring else 1))


## You missed. She does not.
func _fall(delta: float, goal: Vector3) -> Vector3:
	_falling += delta
	var at := _from + Vector3(0, -9.0 * _falling * _falling, 0)
	if her != null:
		_steer_her(at + Vector3(0, -0.9, 0), delta, 9.0)
	elif _trail_node != null:
		_trail_node = _star_at
		_star_at.global_position = at + Vector3(2.0 - 4.0 * _falling, -0.8, 0)
	if _falling > 0.75:
		_falling = -1.0
		_caught = true
		saves += 1
		_trail_node = _aim if her == null else null
		SceneSound.play(_cues, &"whoosh_by", -4.0)
		_snd("boing", at, 0.0, 16.0)
		var cin := Cinematic.shared(get_tree())
		if her != null and saves == 1:
			_line("got", "Got you. Keep going.")
		elif her != null and saves == 2:
			_line("always", "I've always got you.")
		if cin != null and cin.playing and saves > 2:
			_twinkle(at, 6, 1.0, Color(0.6, 0.85, 1.0))
		_from = at
		_hop = 0.0
		_hop_t = HOP_T * 1.15
		_hop_h = 2.0
		step = mini(step, STEPS - 1)
	return at


# --- the top --------------------------------------------------------------------------------

func _top() -> Array:
	var f := _frame()
	var a := here() + Vector3(0, 100, -60)
	var a2 := a + Vector3(-1, -0.5, 0.5)
	var works := a + Vector3(100, 0, -60)
	if f != null and f.has_method("on_arc"):
		a = f.call("on_arc", TOP)
		a2 = f.call("on_arc", TOP + 0.01)
		works = f.call("on_arc", 0.2)
	var along := (a2 - a).normalized()
	var out := Vector3(-along.z, 0, along.x).normalized()
	if out.dot(here() - a) < 0.0:
		out = -out
	var up := along.cross(out).normalized()
	if up.y < 0.0:
		up = -up
	# The cloud, out in front of the upper stripes (the new ones are on the top).
	var k := a + out * 15.0 + up * 8.0
	var you := k + Vector3(0, 0.5, 0) - along * 1.0
	var hers := k + Vector3(0, 1.05, 0) + along * 1.3
	var clock := {"t": 0.0, "on": false}
	var run := func(from: float, secs: float, fast := 1.0) -> void:
		_cues.create_tween().tween_method(func(t: float) -> void:
			clock.t = t
			f.call("herd_moment", t), from, from + secs * fast, secs)
	var stand := func(up_front := false) -> void:
		player.visible = true
		player.global_position = you
		_turn_you(_yaw_to(you, a))
		_your_clip(&"idle")
		if her != null:
			_place_her(hers, a if not up_front else hers + out * 3.0)
	var set_up := func() -> void:
		climbing = false
		_trail_on = false
		_trail_at.clear()
		_cloud(_cues, k, 1.5, atan2(-along.z, along.x), true)
		if f != null:
			f.call("set_herd", who())
	var shots: Array = [
		# Up through it, and the whole valley under you.
		{"high": true, "from": k + out * -6.5 + up * 2.9 + along * 3.2, "look": k + Vector3(0, 0.4, 0) + out * 4.0, "ease": "hold", "time": 4.0, "fov": 62.0, "dof_amount": 0.0,
			"call": func() -> void:
				set_up.call()
				if f != null:
					run.call(0.0, 4.0)
				stand.call()
				_turn_you(_yaw_to(you, k + out * 9.0))
				if her != null:
					her.face(k + out * 9.0)
				SceneSound.bed(_cues, &"breeze", 0.0, 0.3)
				_cues.create_tween().tween_method(func(t: float) -> void:
					player.global_position = you + Vector3(0, -5.0 * (1.0 - t) + 4.0 * t * (1.0 - t), 0), 0.0, 1.0, 0.9)
				_after(0.9, func() -> void:
					_snd("boing", you, 0.0, 20.0)
					_puffs(you, 8))},
		# Then you turn round.
		{"high": true, "from": k + out * 8.5 + up * 0.6 + along * 1.0, "to": k + out * 6.5 + up * 0.4 + along * 0.6, "look": k + up * 1.4, "look_to": k + up * 2.6 - out * 4.0, "time": 6.0, "fov": 64.0, "dof_amount": 0.0,
			"call": func() -> void:
				if f != null:
					run.call(4.0, 6.0)
				stand.call()
				_hoofbeats(true, true)
				_quiet(true)},
	]
	if f != null:
		var low := a + out * 7.0 + up * 14.0
		shots.append_array([
			# Next to one of yours.
			{"high": true, "from": low - along * 9.0 + up * 0.5, "to": low + along * 6.0 + up * 0.5, "look": a + up * 14.5 - along * 6.5, "look_to": a + up * 14.5 + along * 8.5, "ease": "linear", "time": 4.6, "fov": 58.0, "dof_amount": 0.0,
				"call": func() -> void: run.call(10.0, 4.6)},
			_face_shot(0.6, 2.5, 3.8, func() -> void:
				run.call(14.6, 3.8)
				player.visible = false
				her.express(&"oh", 0.0)
				_after(0.7, func() -> void: _line("where", "Where are they all going?")),
				_place_her.bind(hers, hers + out * 3.0 + along * 1.0)),
			# Down to where it ends. It does not get there.
			{"high": true, "from": a + out * 34.0 + up * 14.0, "look": f.call("on_arc", 0.72), "look_to": f.call("on_arc", 0.78), "time": 4.6, "fov": 52.0, "dof_amount": 0.0,
				"call": func() -> void:
					run.call(18.4, 4.6)
					_after(1.4, func() -> void: _line("end", "It doesn't go anywhere."))},
			# And then they stop.
			{"high": true, "from": a + out * 12.5 + up * 11.5, "to": a + out * 11.0 + up * 11.7, "look": a + up * 12.0, "time": 6.0, "fov": 62.0, "dof_amount": 0.0,
				"call": func() -> void:
					run.call(23.0, 1.5)
					_after(1.52, func() -> void:
						_hoofbeats(false)
						_hall("hush", 2.0)
						f.call("herd_moment", 24.5, true, 8.0))
					for i in 3:
						_after(3.0 + 0.12 * i, func() -> void: f.call("herd_moment", 24.5, true, 9.0 + i))},
			{"high": true, "from": k - out * 6.8 + up * 1.9 - along * 0.2, "to": k - out * 6.0 + up * 1.9 - along * 0.2, "look": k + up * 1.5, "time": 3.0, "fov": 44.0, "dof_amount": 0.0,
				"call": func() -> void:
					stand.call()
					if her != null:
						her.express(&"worried", 0.0)},
			# Out of the Works, and on.
			{"high": true, "from": a + out * 44.0 + up * 16.0 + along * 14.0, "look": works, "ease": "hold", "time": 4.6, "fov": 50.0, "dof_amount": 0.0,
				"call": func() -> void:
					_hall("pulse", 0.0)
					_after(1.1, func() -> void:
						_hoofbeats(true, true)
						run.call(24.5, 3.5, 1.7))
					var b := 1.0
					if ranch.get("_game_state") != null:
						b = float(f.get_script().call("brightness_for", int(_story().get("deliveries"))))
					_cues.create_tween().tween_method(func(t: float) -> void: f.call("set_brightness", b * (1.0 + 0.7 * sin(PI * t))), 0.0, 1.0, 2.6)
					_after(2.7, func() -> void: f.call("set_brightness", b))},
		])
	shots.append_array(_keep_it())
	return shots


## Back in the grass. She was only borrowing it.
func _keep_it() -> Array:
	var line := _g(LINE.x, LINE.y)
	var ql := _q_at(line)
	var c := _cloud_at()
	var home := func() -> void:
		if _frame() != null:
			_frame().call("herd_moment", -1.0)
		_hoofbeats(false)
		for n in _clouds:
			if is_instance_valid(n):
				n.visible = false
		if _star_at != null:
			_star_at.visible = false
		player.visible = false
		_who.clear()
		_shown = 0
		_bring_who(1, ql)
		_who[0][1] = float(Herd.CELLS - 1)
		_who[0][2] = 1.0
		_show_who()
	return [
		_face_shot(0.5, 2.6, 3.8, func() -> void:
			her.express(&"determined", 0.0)
			_after(0.6, func() -> void: _line("keep", "I'm not giving it back.")),
			func() -> void:
				home.call()
				_place_her(line + Vector3(-0.6, 0, -0.5), line + Vector3(-0.1, 0, 3), 0.0)),
		{"from": line + Vector3(1.0, 1.3, 3.6), "to": line + Vector3(0.7, 1.3, 3.0), "look": line + Vector3(-0.5, 1.2, -2.0), "time": 4.6, "fov": 48.0, "dof_amount": 0.0,
			"call": func() -> void:
				home.call()
				if her != null:
					_place_her(_at(ql + 0.075, IN_IT + 0.8), _at(ql, IN_IT), 0.0)
					her.express(&"happy", 0.0)
				_after(0.7, func() -> void: _line("team", "You're on my team now."))},
		# Up over the roof, to the other one.
		{"from": line + Vector3(0.5, 1.0, 5.2), "look": line + Vector3(-0.4, 2.2, -3.0), "look_to": line + Vector3(-4.0, 14.5, -20.0), "time": 8.0, "fov": 60.0, "fov_to": 44.0, "dof_amount": 0.0,
			"call": func() -> void:
				home.call()
				_bring_who(4, ql + 0.05)
				_cloud(_cues, c, 1.0, PI * 0.5, true)
				_sleep_her(c)},
	]


# --- every day ------------------------------------------------------------------------------

## They will run with you whenever you like.
func _every_day(delta: float) -> void:
	var p := player.global_position
	if _flat(p, here()) > 45.0:
		return
	if rolled():
		if her != null and _flat(p, her.global_position) < 22.0:
			her.rotation.y = lerp_angle(her.rotation.y, _yaw_to(her.global_position, p), clampf(delta * 1.5, 0.0, 1.0))
		return
	var q := _q_at(p)
	var by := _aside(p) < 7.0 and _flat(p, _at(q, IN_IT)) < 9.0
	if by:
		_run_with(delta, q + 0.035)
	else:
		_run_with(delta, _q_at(_g(LINE.x, LINE.y)) + 0.05, _flat(p, here()) < 26.0)
	var dq := wrapf(q - _q_was, -2.0, 2.0)
	_q_was = q
	gone = gone + absf(_m(q, LANE) - _m(q - dq, LANE)) if by and absf(dq) < 0.5 else 0.0
	if gone > 0.0 and _hooves == null:
		_hoofbeats(true)
	if _hooves != null:
		_hooves.global_position = _at(q, IN_IT, 1.0)
		_hooves.volume_db = lerpf(_hooves.volume_db, -6.0 if by and _still <= 0.0 else -60.0, clampf(delta * 6.0, 0.0, 1.0))
	if her != null and by and _t > 3.0:
		_bark(["They never get tired.", "I let them win. Once."][_day % 2])


# --- sounds, puffs, sparkle ------------------------------------------------------------------

func _stream(id: String) -> AudioStream:
	return load("res://assets/audio/scenes/rainbow/%s.wav" % id) as AudioStream


func _snd(id: String, at: Vector3, db := 0.0, reach := 8.0) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = _stream(id)
	p.volume_db = db
	p.unit_size = reach
	p.max_distance = 90.0
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	_cues.add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)
	p.play()
	return p


## The same wherever the camera is.
func _hall(id: String, db := 0.0) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = _stream(id)
	p.volume_db = db
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	_cues.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
	return p


var _far_hooves: AudioStreamPlayer


## Hooves, in the rainbow: beside you, or (`all`) everywhere.
func _hoofbeats(on: bool, all := false) -> void:
	for p: Variant in [_hooves, _far_hooves]:
		if p != null and is_instance_valid(p):
			p.queue_free()
	_hooves = null
	_far_hooves = null
	if not on:
		return
	var s := _stream("herd").duplicate() as AudioStreamWAV
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = int(s.get_length() * s.mix_rate)
	if all:
		_far_hooves = AudioStreamPlayer.new()
		_far_hooves.stream = s
		_far_hooves.volume_db = 2.0
		_far_hooves.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
		_cues.add_child(_far_hooves)
		_far_hooves.play()
		return
	_hooves = AudioStreamPlayer3D.new()
	_hooves.stream = s
	_hooves.volume_db = -40.0
	_hooves.unit_size = 6.0
	_hooves.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	_cues.add_child(_hooves)
	_hooves.play()


## A cloud, kicked.
func _burst(c: Node3D) -> void:
	if c == null or not is_instance_valid(c):
		return
	_snd("pop", c.global_position, 0.0, 9.0)
	_puffs(c.global_position, 9)
	c.queue_free()


func _puffs(at: Vector3, n: int) -> void:
	for i in n:
		var a := TAU * i / n
		var s := _star(at, randf_range(0.7, 1.2), Color(1, 1, 1, 0.9), &"puff", 0.8)
		s.create_tween().tween_property(s, "global_position", at + Vector3(cos(a), 0.35 + 0.3 * sin(a * 2.0), sin(a)) * 1.2, 0.7).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)


func _star(at: Vector3, size: float, c: Color, kind: StringName, secs: float) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = GroundCue.picture(kind)
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	s.transparent = true
	s.modulate = c
	s.pixel_size = size / float(GroundCue.SIZE)
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cues.add_child(s)
	s.global_position = at
	var tw := s.create_tween()
	tw.tween_property(s, "scale", Vector3.ONE, secs * 0.3).from(Vector3.ONE * 0.3)
	tw.tween_interval(secs * 0.2)
	tw.tween_property(s, "scale", Vector3.ONE * 0.05, secs * 0.5)
	tw.tween_callback(s.queue_free)
	return s


func _twinkle(at: Vector3, n: int, reach: float, c: Color) -> void:
	for i in n:
		var a := TAU * i / n
		var s := _star(at, 0.36, c.lightened(0.35 if i % 2 else 0.0), &"star", 0.6)
		s.create_tween().tween_property(s, "global_position", at + Vector3(cos(a), sin(a) * 0.8 + 0.25, sin(a * 2.0) * 0.4) * reach, 0.5) \
			.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
