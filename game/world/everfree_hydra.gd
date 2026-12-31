extends "res://world/valley_place.gd"
## THE BOG HAS SOMEPONY IN IT (docs/AREA_EVERFREE.md): what happens half way through the wood on a later visit.
##
## "Feeling Pinkie Keen" (mlp.fandom.com gallery, pictures 115 to 139, looked at 2026-12-30). A mud colored bog, stones and reeds, a
## cart of frogs that Fluttershy is moving. A brown hill with a fly on it, which is a foot. Four necks as thick as trees go up out of the
## picture; four flat heads with a black scowl over green eyes and red frills; they roar, all but the smallest, which is late. It runs
## after them out of the bog and up a hill; then a cliff of blue slate, and columns of rock with grass on top to hop across, that go over
## one after another. The last of them is missed, and it is a bubble of mud that throws her the rest of the way.
##
## YOU TAKE THE BOX (E). Eight frogs on your back; run over a cap in the bog and one gets off. The hill among the caps wants one too.
## IT IS NOT A HILL. Then you run: past the fire, through the clearing, to the gorge. A shadow on the ground is a head on its way
## down: be somewhere else. One of the four has the bridge in its mouth, so it is the columns. They do not stand for long.
## The bubble throws you on. What had you, or what you missed, costs bits, never the run.
## WHAT IS DIFFERENT, by how often you have been:
##   PLAIN  as above.
##   COLD   it has caught one. Every so often all four stop to sneeze, and what comes out lies on the way, and holds.
##   AWAKE  it is up already and saw you come. The small one takes the frogs off your back, one at a time, very gently; the others
##          want them. Then you run, with a small head on your side: it knocks the others' heads off their mark, now and then.
## Nopony there if you have sent them: the box stands alone with a note on it, and the frogs are still in it.
## The valley's animals sold (everfree_after.gd): there are no frogs.
## In the story: wood_hydra_n (days you have been), wood_hydra_day, wood_hydra_best (a time, in tenths), wood_hydra_paid.

const DayPay := preload("res://systems/day_pay.gd")
const PiecePace := preload("res://world/piece_pace.gd")
const ReaderScript := preload("res://systems/reader.gd")
const SoundsScript := preload("res://world/wild_sounds.gd")
const HEARD := "gorge/cheer gorge/crack_1 gorge/crack_2 gorge/rumble gorge/snap_1 gorge/snap_2 gorge/snap_3 gorge/spit strays/creak strays/knock strays/pat strays/pop strays/slam wild/blub wild/boing wild/croak_1 wild/croak_2 wild/croak_3 wild/hiss wild/roar wild/sneeze wild/snore wild/squeak"
const TuningScript := preload("res://systems/tuning.gd")
const MODELS: Array[StringName] = [&"hy_head", &"hy_neck", &"hy_body", &"hy_pillar", &"hy_frog", &"hy_crate", &"back_basket", &"bubble"]

const BOX := Vector2(4.4, 65.4)
const HOST := Vector2(2.7, 64.6)
## The big caps and the two the kits sat on (deep_everfree.gd _jars, everfree_story.gd KITS); and the hill, last.
const CAPS: Array[Vector2] = [Vector2(6.2, 68.6), Vector2(8.6, 71.6), Vector2(11.8, 73.9), Vector2(10.4, 77.6), Vector2(7.6, 80.6), Vector2(5.2, 73.6), Vector2(15.2, 75.6)]
const HILL := Vector2(15.2, 81.0)
const NEAR := 1.5
## Where it throws you: the wrong side of it, so the way on is past it. And where it stops: it will not come out from under the trees.
## (Not in the lee of the trunk at (0, 69): it had half the picture as she was told to run.)
const SHORE := Vector2(3.2, 67.2)
const HALF_WAY := Vector2(4.2, 88.0)
const EDGE := 104.5
const PILLARS: Array[Vector2] = [Vector2(3.4, 114.6), Vector2(5.2, 118.8), Vector2(3.0, 122.9), Vector2(4.8, 127.0)]
const PILLAR_R := 1.25
const OVER := 132.9
const SWAYS := 1.15
const PAY_FROG := 4
const PAY_RUN := 48
const COSTS := 8
const LEAST := 12
const AGAIN := 6
const SEGS := 11
const NECKS := 4
const HEAD_S: Array[float] = [1.12, 1.0, 1.08, 0.72]
const SMALL := 3
const BASES: Array[Vector3] = [Vector3(-1.25, 5.5, 0.5), Vector3(-0.35, 5.9, 0.2), Vector3(1.25, 5.5, 0.5), Vector3(0.5, 5.8, 0.75)]
const RESTS: Array[Vector3] = [Vector3(-3.3, 10.8, 2.6), Vector3(-1.0, 12.4, 1.9), Vector3(3.4, 11.0, 2.4), Vector3(1.3, 9.0, 3.4)]
const STRIKE := 0.95
const BITE := 1.55
const HOSTS: Array[StringName] = [&"fluttershy", &"pinkiepie"]

enum { OFF, FROGS, UP, CHASE }
enum { PLAIN, COLD, AWAKE }

var tale: Node3D
var deep: Node3D
var state := OFF
var twist := PLAIN
var box: Node3D
var host: StageActor
var body: Node3D
var heads: Array[Dictionary] = []
var pillars: Array[Dictionary] = []
var on_you := 0
var hits := 0
var t_run := 0.0
var _laid := 0
var _asked := false
var _caps: Array[Dictionary] = []
var _hill_solid: StaticBody3D
var _necks: MultiMeshInstance3D
var _pack: Node3D
var _packed: Array[Node3D] = []
var _hat: Node3D
var _gate: StaticBody3D
var _mark: Array[MeshInstance3D] = []
var _at := Vector3.ZERO
var _yaw := PI
var _sunk := 1.0
var _to_sunk := 1.0
var _step := 0.0
var _s := 0.0
var _next := 0.0
var _turn := 0
var _sneeze := 0.0
var _gobs: Array[Dictionary] = []
var _tossed := 0.0
var _toss_from := Vector3.ZERO
var _toss_to := Vector3.ZERO
var _toss_long := 1.0
var _toss_high := 6.0
var _safe_for := 0.0
var _day_of := 0
var _said := {}
var _bubble := 0.0
var _held_back := 0.0
var _t := 0.0


func setup(tale_: Node3D) -> void:
	name = "EverfreeHydra"
	tale = tale_
	deep = tale.get("deep")
	ranch = tale.get("ranch")
	player = tale.get("player")
	ground_fn = tale.floor_at


func _val(id: String, or_else: Variant) -> Variant:
	var s: Object = tale.call("_story")
	return s.call("get_var", id, or_else) if s != null else or_else


func _keep(id: String, v: Variant) -> void:
	(tale.call("_story") as Object).call("set_var", id, v)


func _today() -> int:
	return int(tale.get("_day"))


## From the second day after she is found; not while the apples are on, nor on top of what Angel has come for.
func open() -> bool:
	var after: Node3D = tale.get("after")
	return bool(tale.call("found")) and int(after.call("_since")) >= 2 and not bool(after.call("sold")) and String(after.call("calls")) == "" \
			and int(after.get("state")) == 0 and int((tale.get("zap") as Node3D).get("state")) == 0


static func kind(n: int, last_day: int, day_: int) -> int:
	return posmod(n - 1 if last_day == day_ and n > 0 else n, 3)


func today_is() -> int:
	return kind(int(_val("wood_hydra_n", 0)), int(_val("wood_hydra_day", -1)), _today())


static func worth(frogs: int, hits_: int, over_: bool) -> int:
	return frogs * PAY_FROG + (maxi(LEAST, PAY_RUN - COSTS * hits_) if over_ else 0)


func _p(q: Vector2, up := 0.0) -> Vector3:
	return deep.call("at", q.x, q.y, up)


## On the water's face, in the bog.
func _w(q: Vector2, up := 0.0) -> Vector3:
	var o: Vector3 = deep.get("o")
	return Vector3(o.x + q.x, o.y + float(deep.get("BOG_WATER")) + up, o.z + q.y)


func _q() -> Vector2:
	var o: Vector3 = deep.get("o")
	return Vector2(player.global_position.x - o.x, player.global_position.z - o.z)


func _far(p: Vector3) -> float:
	return Vector2(player.global_position.x - p.x, player.global_position.z - p.z).length()


func _kick(amount: float) -> void:
	var r: Object = ranch.get("_rig")
	if r != null and r.has_method("add_trauma"):
		r.call("add_trauma", amount)


# --- laid out ------------------------------------------------------------------------------------------------------

func pieces() -> Array[Callable]:
	var out: Array[Callable] = [_lay_box, _lay_caps, _lay_body, _s_z.bind(0.0), _lay_necks]
	for i in NECKS:
		out.append(_lay_head.bind(i))
	for i in PILLARS.size():
		out.append(_lay_pillar.bind(i))
	return out


var _todo: Array[Callable] = []
func done_laying() -> bool:
	return _asked and _todo.is_empty()


func _lay_box() -> void:
	box = small(put(&"hy_crate", _p(BOX), -0.5, true, 1.15), 60.0)
	for k in 5:
		var f := small(GameProps.make(&"hy_frog"), 40.0)
		box.add_child(f)
		f.position = Vector3(0.3 * (k % 3 - 1), 0.32 + 0.1 * (k % 2), 0.16 * (k / 3 * 2 - 1))
		f.rotation.y = k * 1.7
		f.add_to_group(&"hydra_box_frog")


func _lay_caps() -> void:
	for i in CAPS.size() + 1:
		var hill := i == CAPS.size()
		var at := _w(HILL, 1.15) if hill else _w(CAPS[i], 0.32)
		var f := small(GameProps.make(&"hy_frog"), 60.0)
		add_child(f)
		f.global_position = at
		f.scale = Vector3.ONE * 1.5
		f.visible = false
		_caps.append({"at": at, "frog": f, "in": false, "t": float(i)})
	for i in NECKS:
		# What is coming down: a dark round on the ground, that closes.
		var m := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(1, 1)
		q.orientation = PlaneMesh.FACE_Y
		m.mesh = q
		m.material_override = _shade()
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = false
		add_child(m)
		_mark.append(m)


static var _shade_mat: StandardMaterial3D
static func _shade() -> StandardMaterial3D:
	if _shade_mat == null:
		_shade_mat = StandardMaterial3D.new()
		_shade_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_shade_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_shade_mat.albedo_texture = GroundCueScript.picture(&"puff")
		_shade_mat.albedo_color = Color(0.02, 0.02, 0.05, 0.8)
		_shade_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _shade_mat


func _lay_body() -> void:
	body = GameProps.make(&"hy_body")
	add_child(body)
	for k in 2:
		_feet[k] = body.find_child(["FootL*", "FootR*"][k], true, false) as Node3D
	_tail = body.find_child("Tail*", true, false) as Node3D
	_at = _w(HILL)
	_hill_solid = StaticBody3D.new()
	_hill_solid.collision_layer = CollisionLayers.TERRAIN
	_hill_solid.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 3.2
	cs.shape = sp
	_hill_solid.add_child(cs)
	add_child(_hill_solid)
	_hill_solid.global_position = _w(HILL, 1.0 - 3.2)
	_place_body()


func _lay_necks() -> void:
	var src := GameProps.make(&"hy_neck")
	var mi := src.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mi.mesh
	mm.instance_count = SEGS * NECKS
	_necks = MultiMeshInstance3D.new()
	_necks.multimesh = mm
	_necks.material_override = mi.material_override if mi.material_override != null else mi.get_active_material(0)
	# (It moves out of the box it was made in: its own is as wide as all of the chase.)
	_necks.custom_aabb = AABB(Vector3(-40, -30, -60), Vector3(80, 60, 140))
	add_child(_necks)
	_necks.global_transform = Transform3D(Basis.IDENTITY, _w(HILL))
	_necks.visible = false
	src.free()


func _lay_head(i: int) -> void:
	var n := GameProps.make(&"hy_head")
	add_child(n)
	n.scale = Vector3.ONE * HEAD_S[i]
	n.visible = false
	heads.append({"n": n, "jaw": n.find_child("Jaw*", true, false), "lids": n.find_child("Lids*", true, false), "brow": n.find_child("Brow*", true, false),
		"p": _at + RESTS[i], "to": _at + RESTS[i], "look": Vector3.ZERO, "open": 0.0, "to_open": 0.0, "shut": true, "s": 0, "t": 0.0, "aim": Vector3.ZERO, "quick": 3.0})


func _lay_pillar(i: int) -> void:
	var o: Vector3 = deep.get("o")
	var at := Vector3(o.x + PILLARS[i].x, o.y + float(deep.call("h", -2.0, 109.0)) + 0.1, o.z + PILLARS[i].y)
	var n := put(&"hy_pillar", at, i * 1.3, false)
	var b := StaticBody3D.new()
	b.collision_layer = CollisionLayers.TERRAIN
	b.collision_mask = 0
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = PILLAR_R
	cy.height = 6.0
	cs.shape = cy
	cs.position.y = -3.0
	b.add_child(cs)
	add_child(b)
	b.global_position = at
	pillars.append({"n": n, "b": b, "at": at, "t": -1.0, "down": 0.0, "way": -1.0 if i % 2 == 0 else 1.0})


# --- how it stands -------------------------------------------------------------------------------------------------

func _place_body() -> void:
	# Sunk to its shoulders it is a hill with a few reeds.
	var y := lerpf(0.0, -5.35, smoothstep(0.0, 1.0, _sunk))
	body.global_position = _at + Vector3(0, y, 0)
	body.rotation = Vector3(0.05 * sin(_step * TAU), _yaw, 0.04 * sin(_step * PI)) if _sunk < 0.5 else Vector3(0, _yaw, 0)
	var walks := _sunk < 0.3
	for k in 2:
		var f := _feet[k]
		if f == null:
			continue
		if not f.has_meta(&"home"):
			f.set_meta(&"home", f.position)
		var u := fposmod(_step + 0.5 * k, 1.0)
		var home: Vector3 = f.get_meta(&"home")
		f.position = home + (Vector3(0, maxf(0.0, sin(TAU * u)) * 0.9, cos(TAU * u) * 0.75) if walks else Vector3.ZERO)
	if _tail != null:
		_tail.rotation.y = 0.35 * sin(_t * 2.1)


## How far along the way this z is (everfree_story.gd _s_at, which walks it from the mouth every time it is asked).
var _zs := PackedFloat32Array()
func _s_z(z: float) -> float:
	var oz: float = (deep.get("o") as Vector3).z
	if _zs.is_empty():
		var long_ := float(tale.get("_len"))
		var s := 0.0
		while s < long_:
			_zs.append((tale.call("along", s) as Vector3).z - oz)
			s += 1.0
	var a := 0
	var b := _zs.size() - 1
	while a < b:
		var m := (a + b) / 2
		if _zs[m] < z:
			a = m + 1
		else:
			b = m
	if a == 0:
		return 0.0
	return a - 1.0 + clampf((z - _zs[a - 1]) / maxf(_zs[a] - _zs[a - 1], 0.01), 0.0, 1.0)


var _feet: Array[Node3D] = [null, null]
var _tail: Node3D
func _base(i: int) -> Vector3:
	return body.global_transform * BASES[i]


func _draw_necks() -> void:
	var mm := _necks.multimesh
	var inv := _necks.global_transform.affine_inverse()
	for i in heads.size():
		var h := heads[i]
		var a := _base(i)
		var n: Node3D = h.n
		var b: Vector3 = h.p
		var back := -n.global_basis.z.normalized()
		var long_ := a.distance_to(b)
		# Up out of the body, over, and into the back of its head.
		var c1 := a + Vector3(0, 1, 0) * long_ * 0.42 + (b - a) * 0.08
		var c2 := b + back * minf(3.0, long_ * 0.34) + Vector3(0, minf(1.6, long_ * 0.16), 0)
		# Down on you from over your head, the neck in a hoop: straight from the hill to the ground before you it went through the lens.
		h.arch = move_toward(float(h.get("arch", 0.0)), 1.0 if state == CHASE and i != SMALL and int(h.s) in [1, 2, 4] else 0.0, get_process_delta_time() * 2.5)
		var arch := smoothstep(0.0, 1.0, float(h.arch))
		if arch > 0.0:
			c1.y += 5.0 * arch
			c2 = c2.lerp(b + Vector3(0, 7.5, 0) + (a - b).normalized() * 1.0, arch)
		var was := a
		for k in SEGS:
			var u := float(k + 1) / SEGS
			var v := 1.0 - u
			var q := a * v * v * v + c1 * 3.0 * v * v * u + c2 * 3.0 * v * u * u + b * u * u * u
			var up := q - was
			var len_ := maxf(0.02, up.length())
			up /= len_
			var side := up.cross(-back)
			side = side.normalized() if side.length() > 0.05 else n.global_basis.x.normalized()
			var fat := lerpf(1.55, 1.12, u) * HEAD_S[i]
			mm.set_instance_transform(i * SEGS + k, inv * Transform3D(Basis(side * fat, up * len_, side.cross(up) * fat), was))
			was = q


## One frame of every head: to where it is going, looking where it looks.
func _move_heads(delta: float) -> void:
	for i in heads.size():
		var h := heads[i]
		var n: Node3D = h.n
		h.p = (h.p as Vector3).lerp(h.to, 1.0 - exp(-delta * float(h.quick)))
		h.open = move_toward(float(h.open), float(h.to_open), delta * 7.0)
		var d: Vector3 = (h.look as Vector3) - (h.p as Vector3)
		if d.length() > 0.2:
			var yaw := atan2(d.x, d.z)
			var tip := -atan2(d.y, Vector2(d.x, d.z).length())
			var k := 1.0 - exp(-delta * 9.0)
			n.rotation = Vector3(lerp_angle(n.rotation.x, clampf(tip, -0.9, 1.2), k), lerp_angle(n.rotation.y, yaw, k), 0.10 * sin(_t * 1.3 + i * 2.0))
		n.global_position = h.p
		if h.jaw != null:
			(h.jaw as Node3D).rotation.x = 0.75 * float(h.open)
		if h.lids != null:
			(h.lids as Node3D).visible = bool(h.shut)
		if h.brow != null:
			(h.brow as Node3D).position.y = (0.62 if not h.has("brow_y") else float(h.brow_y)) + 0.10 * float(h.open)


func _rest(i: int) -> Vector3:
	var r := RESTS[i] + Vector3(0.5 * sin(_t * 0.9 + i * 1.7), 0.35 * sin(_t * 1.4 + i), 0.4 * cos(_t * 0.7 + i * 2.2))
	return body.global_transform * r


# --- E -------------------------------------------------------------------------------------------------------------

func offer(p: Vector3) -> String:
	if not done_laying() or busy or not bool(deep.get("inside")) or bool(tale.get("_busy")) or Cinematic.is_playing():
		return ""
	if state == OFF and open() and p.distance_to(box.global_position) < 2.6:
		return "take the frogs home"
	return ""


func use() -> bool:
	if offer(player.global_position) == "":
		return false
	begin()
	return true


func begin() -> void:
	twist = today_is()
	_day_of = _today()
	if int(_val("wood_hydra_day", -1)) != _day_of:
		_keep("wood_hydra_n", int(_val("wood_hydra_n", 0)) + 1)
		_keep("wood_hydra_day", _day_of)
	state = FROGS
	on_you = CAPS.size() + 1
	hits = 0
	_said.clear()
	for c in _caps:
		c.in = false
	_show_box(false)
	_pack = GameProps.make(&"back_basket")
	add_child(_pack)
	for k in 6:
		var f := GameProps.make(&"hy_frog")
		_pack.add_child(f)
		f.position = Vector3(sin(k * 2.1) * 0.15, 0.30 + 0.13 * int(k / 3), cos(k * 2.1) * 0.15)
		f.rotation.y = k * 2.0
		f.scale = Vector3.ONE * 0.8
		_packed.append(f)
	snd("strays/pat", player.global_position, 2.0)
	_croak(player.global_position)
	if twist == AWAKE:
		_to_sunk = 0.42
		_necks.visible = true
		for h in heads:
			(h.n as Node3D).visible = true
			h.shut = false
		_host_says("It's up already. Um. Hello!")
	else:
		_host_says("One on each, please. Gently." if host != null and host.get("id") == &"fluttershy" else "Twitchy tail! Twitchy tail!")


func _show_box(on: bool) -> void:
	for f in get_tree().get_nodes_in_group(&"hydra_box_frog"):
		(f as Node3D).visible = on


func _croak(at: Vector3) -> void:
	snd("wild/croak_%d" % (1 + randi() % 3), at, -1.0, randf_range(0.9, 1.15))


func _want_host() -> void:
	if host != null and is_instance_valid(host):
		return
	host = null
	for id in HOSTS:
		if sent(id) or StageActor.out_there(get_tree(), id):
			continue
		if not StageActor.may_stand(id):
			return
		host = StageActor.spawn(self, id, _p(HOST, 0.05))
		host.only_one(false)
		host.face(_p(BOX + Vector2(1.0, 3.0)))
		host.express(&"happy", 0.0)
		return


func _host_says(text: String, face := &"happy") -> void:
	if host != null and is_instance_valid(host):
		host.face(player.global_position)
		host.express(face, 0.15)
		say(host, text, 2.8)


# --- each frame ----------------------------------------------------------------------------------------------------

var _sounds := SoundsScript.new()
func _process(delta: float) -> void:
	_sounds.hold()
	if player == null or deep == null:
		return
	var inside: bool = deep.get("inside")
	if not done_laying():
		_come_up(inside)
		return
	if not inside:
		if state != OFF:
			finish(false)
		if host != null and is_instance_valid(host):
			host.queue_free()
		host = null
		return
	var on := state != OFF or open()
	box.visible = on
	body.visible = on
	_hill_solid.process_mode = Node.PROCESS_MODE_INHERIT if on and _sunk > 0.8 else Node.PROCESS_MODE_DISABLED
	if not on:
		if host != null and is_instance_valid(host):
			host.queue_free()
			host = null
		return
	_t += delta
	if state == OFF:
		_idle(delta)
		return
	if Cinematic.is_playing() and state != UP or bool(tale.get("_busy")):
		return
	match state:
		FROGS:
			_bog(delta)
		CHASE:
			_chase(delta)
	if _necks.visible:
		_sunk = move_toward(_sunk, _to_sunk, delta * (0.75 if _to_sunk < _sunk else 0.3))
		_place_body()
		_move_heads(delta)
		_draw_necks()
	_carry()


func _come_up(inside: bool) -> void:
	if not bool(tale.get("_laid")) or not bool(deep.get("_built")) or not (inside or player.global_position.distance_to(deep.get("MOUTH")) < 60.0) \
			or not bool((tale.get("zap") as Node3D).call("done_laying")) or not open() or not PiecePace.may() or Cinematic.is_playing():
		return
	if not _asked:
		if _todo.is_empty():
			for id in MODELS:
				ReaderScript.ask("res://assets/models/games/%s.glb" % id)
			_sounds.ask(HEARD, HOSTS)
			_todo = pieces()
			return
		if MODELS.any(func(id: StringName) -> bool: return ReaderScript.status("res://assets/models/games/%s.glb" % id) == ResourceLoader.THREAD_LOAD_IN_PROGRESS):
			return
		_asked = true
	var from := Time.get_ticks_usec()
	var next: Callable = _todo.pop_front()
	next.call()
	PiecePace.took(from, next)


var _bubble_t := 0.0
func _idle(delta: float) -> void:
	_want_host()
	# It breathes, for a hill. A bubble by it now and then.
	_sunk = move_toward(_sunk, 1.0, delta * 0.25)
	if _necks.visible and _sunk >= 1.0:
		_necks.visible = false
		for h in heads:
			(h.n as Node3D).visible = false
	_at = _w(HILL) if _sunk >= 1.0 else _at
	_yaw = PI if _sunk >= 1.0 else _yaw
	_place_body()
	body.position.y += 0.05 * sin(_t * 1.1)
	if _necks.visible:
		for i in heads.size():
			heads[i].to = _base(i) + Vector3(0, 0.4, 1.2)
			heads[i].quick = 1.6
			heads[i].to_open = 0.0
		_move_heads(delta)
		_draw_necks()
	_bubble_t -= delta
	if _bubble_t <= 0.0 and _far(_at) < 26.0:
		_bubble_t = randf_range(1.6, 3.4)
		_blub(_w(HILL + Vector2(sin(_t * 3.0), cos(_t * 5.0)) * 3.4), 0.5)
	if host != null and is_instance_valid(host) and _far(host.global_position) < 7.0 and _said.get("hello", -1) != _today():
		_said["hello"] = _today()
		_host_says(["They've come such a long way.", "Is somepony sneezing?", "The frogs asked for you."][today_is()] if host.get("id") == &"fluttershy"
				else ["Twitchy tail! It's a doozy!", "Itchy nose! Theirs, not mine!", "Doozy's awake!"][today_is()])


## A bubble of mud comes up and bursts.
func _blub(at: Vector3, size: float) -> void:
	var b := GameProps.make(&"bubble")
	add_child(b)
	b.global_position = at
	b.scale = Vector3.ONE * 0.05
	var tw := b.create_tween()
	tw.tween_property(b, "scale", Vector3.ONE * size, 0.7).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void:
		snd("wild/blub", at, -4.0, randf_range(0.8, 1.2) / maxf(0.5, size))
		burst(&"puff", at, Color(0.45, 0.40, 0.22), 4, size * 1.6, size, 0.5, 0.25)
		b.queue_free())


# --- the frogs -----------------------------------------------------------------------------------------------------

func _bog(delta: float) -> void:
	var p := player.global_position
	var q := _q()
	top_line("%d frog%s" % [on_you, "" if on_you == 1 else "s"])
	if q.y < 44.0 or q.y > 108.0:
		finish(false)
		return
	var last := on_you == 1
	for i in _caps.size():
		var c := _caps[i]
		var hill := i == CAPS.size()
		if c.in or hill and not last:
			continue
		# (Which are still without: they wink, the hill more than any.)
		c.t = float(c.t) + delta
		if float(c.t) > (0.9 if hill else 1.6):
			c.t = 0.0
			if _far(c.at) < 30.0:
				burst(&"star", (c.at as Vector3) + Vector3(0, 0.35, 0), Color(1.0, 0.9, 0.45), 2 if not hill else 4, 0.7, 1.5, 1.1, 0.5)
		if _far(c.at) < (NEAR if not hill else 2.3) and absf(p.y - (c.at as Vector3).y) < 2.2:
			_set_down(c, hill)
			if hill:
				return
	if last and not _said.has("hill"):
		_said["hill"] = true
		_host_says("Oh! That nice hill, over there.")
	# It turns over in its sleep: more of it every time.
	var gone_ := _caps.size() - on_you
	if twist != AWAKE:
		_to_sunk = 1.0
		if gone_ >= 3 and not _necks.visible:
			_necks.visible = true
			for h in heads:
				h.p = _base(heads.find(h)) + Vector3(0, -1.0, 0)
		var up := clampi(gone_ - 2, 0, 3)
		for i in heads.size():
			var h := heads[i]
			var rises := i < up and fposmod(_t * 0.16 + i * 0.37, 1.0) < 0.55 and _off_the_lens(i)
			(h.n as Node3D).visible = _necks.visible
			h.shut = true
			h.to = _w(HILL) + Vector3(RESTS[i].x * 1.1, 4.6 + 0.5 * sin(_t + i) if rises else -1.4, -RESTS[i].z)
			h.quick = 0.9
			h.look = (h.to as Vector3) + Vector3(sin(_t * 0.4 + i), -0.35, -3.0)
			if rises and not _said.has("rise%d" % i):
				_said["rise%d" % i] = true
				snd("wild/snore", _w(HILL), 2.0, 0.85 + 0.12 * i)
	else:
		# (The small one watches from before her: over her shoulder, it was all there was in the picture.)
		var cam := get_viewport().get_camera_3d()
		var ahead := (p - cam.global_position) * Vector3(1, 0, 1) if cam != null else Vector3.BACK
		ahead = ahead.normalized()
		for i in heads.size():
			var h := heads[i]
			h.to = _rest(i) if i != SMALL else p + ahead * 4.6 + ahead.cross(Vector3.UP) * (1.6 + 0.9 * sin(_t)) + Vector3(0, 2.6, 0)
			h.quick = 1.6
			h.look = p + Vector3(0, 1.2, 0)
			h.to_open = 0.25 if i != SMALL else 0.0


## Not up where it would come between her and the lens: two seconds of nothing but neck (2026-12-31).
func _off_the_lens(i: int) -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return true
	var her := player.global_position + Vector3(0, 1.0, 0)
	var tip := _w(HILL) + Vector3(RESTS[i].x * 1.1, 4.6, -RESTS[i].z - 1.5)
	var near_ := Geometry3D.get_closest_points_between_segments(cam.global_position, her + (her - cam.global_position).normalized() * 2.5, _w(HILL) + Vector3(0, 1.0, 0), tip)
	return near_[0].distance_to(near_[1]) > 4.6


func _set_down(c: Dictionary, hill: bool) -> void:
	c.in = true
	on_you -= 1
	var f: Node3D = c.frog
	f.visible = true
	var from := player.global_position + Vector3(0, 1.3, 0)
	var to: Vector3 = c.at
	f.global_position = from
	f.rotation.y = randf() * TAU
	var tw := f.create_tween()
	tw.tween_method(func(k: float) -> void: f.global_position = from.lerp(to, k) + Vector3(0, sin(PI * k) * 1.1, 0), 0.0, 1.0, 0.45)
	tw.tween_callback(_croak.bind(to))
	for k in _packed.size():
		_packed[k].visible = k < on_you
	if not hill:
		if twist == AWAKE and on_you < 6:
			# The small one has it before it has sat down; and lays it on its cap itself.
			heads[SMALL].p = to + Vector3(0, 1.6, 0)
		return
	_wake()


# --- it is not a hill ----------------------------------------------------------------------------------------------

## The first time in full; later only the end of it.
func _wake() -> void:
	state = UP
	top_line("")
	_hop_on_head()
	if _pack != null and is_instance_valid(_pack):
		_pack.queue_free()
	_pack = null
	_packed.clear()
	_necks.visible = true
	for h in heads:
		(h.n as Node3D).visible = true
	_yaw = PI
	var first := int(_val("wood_hydra_n", 0)) <= 1
	var p := player.global_position
	var up := Vector3.UP
	var hill := _w(HILL)
	var eyes := func(i: int) -> void:
		heads[i].shut = false
		snd("strays/pop", heads[i].p, 0.0, 0.7)
	_kick(0.5)
	snd("gorge/rumble", hill, 6.0, 0.8)
	_to_sunk = 0.0
	for i in heads.size():
		heads[i].quick = 2.2
	var shots: Array = [
		# Under your hooves: it goes up, and you with it, and off.
		{"from": hill + Vector3(-9.5, 2.4, -6.5), "look": hill + up * 1.5, "look_to": hill + up * 6.0, "time": 2.3 if first else 1.6, "fov": 58.0,
			"call": func() -> void:
				_throw_off(p)},
		# Four of them. Three roar. The small one is late, and looks round to see if anypony noticed.
		{"from": hill + Vector3(-5.5, 2.2, -10.0), "to": hill + Vector3(-4.8, 2.6, -9.0), "look": hill + up * 10.2, "time": 4.4 if first else 2.5, "fov": 64.0,
			"call": func() -> void:
				_yaw = atan2(-13.7, -13.0)
				var tw := Cinematic.cue(self)
				for i in 4:
					tw.tween_callback(eyes.bind(i))
					tw.tween_interval(0.10)
				tw.tween_interval(0.35)
				tw.tween_callback(_roar.bind(3))
				tw.tween_interval(1.35)
				tw.tween_callback(_squeak)},
	]
	_film_heads()
	await Cinematic.shared(get_tree()).play(shots, {"freeze": [player], "host": ranch})
	if state != UP or not bool(deep.get("inside")):
		return
	for h in heads:
		h.shut = false
		h.to_open = 0.0
	_sunk = 0.0
	_to_sunk = 0.0
	player.call("let_go")
	var at := _p(SHORE, 0.1)
	var on := _p(Vector2(-2.0, 100.0))
	ranch.call("_place_player", at, atan2(-(on.x - at.x), -(on.z - at.z)))
	_start_chase()


## While the film runs nothing else moves them.
func _film_heads() -> void:
	while state == UP and is_inside_tree():
		if Cinematic.held:
			await get_tree().process_frame
			continue
		var delta := get_process_delta_time()
		_t += delta
		_sunk = move_toward(_sunk, _to_sunk, delta * 0.8)
		_place_body()
		for i in heads.size():
			heads[i].to = _rest(i) if _sunk < 0.7 else _base(i) + Vector3(0, 1.5, 1.0)
			heads[i].look = _p(SHORE, 1.0) if not heads[i].shut else (heads[i].p as Vector3) + Vector3(0, 0, -3)
		_move_heads(delta)
		_draw_necks()
		await get_tree().process_frame


func _throw_off(p: Vector3) -> void:
	var to := _p(SHORE, 0.1)
	var tw := Cinematic.cue(self)
	tw.tween_interval(0.35)
	tw.tween_method(func(k: float) -> void:
		player.call("carry_to", p.lerp(to, k) + Vector3(0, sin(PI * k) * 5.5, 0))
		player.call("carried_facing", 0.0, 0.5 * sin(TAU * k)), 0.0, 1.0, 1.15)
	tw.tween_callback(func() -> void:
		snd("strays/slam", to, -3.0)
		burst(&"puff", to, Color(0.45, 0.40, 0.25), 6, 1.2, 0.6))


func _roar(many: int) -> void:
	for i in many:
		heads[i].to_open = 1.0
	snd("wild/roar", _at + Vector3(0, 9, 0), 9.0)
	_kick(0.6)


## All by itself, a good second late.
func _squeak() -> void:
	for i in 3:
		heads[i].to_open = 0.0
		heads[i].look = heads[SMALL].p
	heads[SMALL].to_open = 0.7
	snd("wild/squeak", heads[SMALL].p, 5.0)


## One of the frogs is on your head, and stays there.
func _hop_on_head() -> void:
	_hat = GameProps.make(&"hy_frog")
	add_child(_hat)
	_hat.scale = Vector3.ONE * 1.1


# --- and then you run ----------------------------------------------------------------------------------------------

func _start_chase() -> void:
	state = CHASE
	t_run = 0.0
	_gate_up()
	deep.call("edge_open", true)
	for c in pillars:
		_stand_up(c)
	_again_from_shore()
	tale.set("tune", &"stealth")
	big("RUN!", 0.9)
	if host != null and is_instance_valid(host):
		host.queue_free()
	host = null


func _again_from_shore() -> void:
	_at = _p(Vector2(12.0, 78.5))
	_at.y = _w(Vector2.ZERO).y - 0.2
	_s = _s_z(77.0)
	_next = 1.1
	_sneeze = 6.0
	_safe_for = 1.0
	for h in heads:
		h.s = 0
		h.quick = 4.0


func _gate_up() -> void:
	if _gate == null:
		_gate = StaticBody3D.new()
		_gate.collision_layer = CollisionLayers.PROPS
		_gate.collision_mask = 0
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(3.6, 5.0, 1.4)
		cs.shape = b
		cs.position.y = 1.5
		_gate.add_child(cs)
		add_child(_gate)
	_gate.global_position = _p(Vector2(-2.0, 109.2))
	_gate.process_mode = Node.PROCESS_MODE_INHERIT


func _chase(delta: float) -> void:
	t_run += delta
	_safe_for = maxf(0.0, _safe_for - delta)
	var q := _q()
	var p := player.global_position
	top_line("%.1f" % t_run)
	# Up out of the bog and after you, along the way.
	var run := TuningScript.f(&"player.run_speed")
	var here := _s_z(q.y)
	# (Never nearer than nine metres after you: the lens is four behind you, and it was in the thing's stomach.)
	var behind := here - _s
	var speed := run * (1.18 if behind > 17.0 else 0.94 if behind > 11.0 else 0.55 if behind > 9.0 else 0.0)
	if _sneeze < 0.0:
		speed = 0.0
	var o: Vector3 = deep.get("o")
	var stops := _s_z(EDGE)
	_s = minf(_s + speed * delta, stops)
	var to: Vector3 = tale.call("along", _s)
	to.y = float(ground_fn.call(to.x, to.z)) - 0.15
	var d := to - _at
	_at = _at.lerp(to, 1.0 - exp(-delta * 3.0))
	if Vector2(d.x, d.z).length() > 0.2:
		_yaw = lerp_angle(_yaw, atan2(p.x - _at.x, p.z - _at.z), 1.0 - exp(-delta * 3.5))
	var was := _step
	if _s < stops and speed > 0.0:
		_step = fposmod(_step + delta * 1.55, 1.0)
	if floorf(was * 2.0) != floorf(_step * 2.0):
		snd("strays/slam", _at, 5.0, 0.55)
		_kick(clampf(0.34 - 0.012 * _far(_at), 0.05, 0.3))
	_heads_after_you(delta, p, q)
	_cold(delta)
	_columns(delta, p, q)
	_in_the_air(delta)
	if _held_back > 0.0:
		_held_back -= delta
		player.velocity.x *= 0.72
		player.velocity.z *= 0.72
	if q.y > OVER - 0.6 and player.is_on_floor() and _tossed <= 0.0:
		_made_it()
	elif q.y < 54.0 or absf(q.x) > 24.0 or q.y > 140.0:
		finish(q.y > 131.0)


## One at a time, round and round: a shadow, and then its nose. The small one has the bridge.
func _heads_after_you(delta: float, p: Vector3, q: Vector2) -> void:
	var o: Vector3 = deep.get("o")
	_next -= delta
	var holds := _at.z - o.z > 88.0
	for i in heads.size():
		var h := heads[i]
		var m := _mark[i]
		if i == SMALL:
			if holds:
				# Flat over the first boards, with a rope in its teeth.
				h.to = _p(Vector2(-2.0, 109.4), 1.15)
				h.look = _p(Vector2(-2.0, 116.0), 0.6)
				h.quick = 3.2
				h.to_open = 0.12
				if not _said.has("bridge"):
					_said["bridge"] = true
					snd("strays/creak", _p(Vector2(-2, 110)), 6.0, 0.7)
			else:
				h.to = _rest(i)
				h.look = p
				h.to_open = 0.0
			continue
		h.t = float(h.t) + delta
		match int(h.s):
			0:
				h.to = _rest(i)
				h.look = p + Vector3(0, 1.0, 0)
				h.quick = 4.0
				h.to_open = 0.15
				m.visible = false
				if _next <= 0.0 and _turn == i and _sneeze > 0.0 and _tossed <= 0.0 and q.y < 124.0:
					h.s = 1
					h.t = 0.0
					# Where you will be, if you do not think of something.
					var v := Vector3(player.velocity.x, 0, player.velocity.z)
					h.aim = p + v * (STRIKE + 0.12)
					h.aim.y = float(ground_fn.call(h.aim.x, h.aim.z))
					# Out over the gorge it goes for whichever column you are on, and has it down.
					h.erase("col")
					if q.y > 110.0:
						for c in pillars:
							if float(c.t) >= 0.0 and float(c.down) == 0.0:
								h.col = c
								h.aim = c.at
					if (h.aim as Vector3).z > o.z + 109.5 and not h.has("col") or (h.aim as Vector3).distance_to(_at) > 19.0:
						h.s = 0
					_turn = (i + 1) % 3
					_next = 0.85 if h.s == 1 else 0.3
					if h.s == 1:
						snd("wild/hiss", h.p, 3.0, 0.9 + 0.1 * i)
			1:
				# Up, and its shadow on the ground closes.
				var k := clampf(float(h.t) / STRIKE, 0.0, 1.0)
				h.to = (h.aim as Vector3) + Vector3(0, 7.5, 0) + (_at - (h.aim as Vector3)).normalized() * 3.0
				h.look = h.aim
				h.to_open = 0.8
				h.quick = 5.0
				m.visible = true
				m.global_position = (h.aim as Vector3) + Vector3(0, 0.08, 0)
				m.scale = Vector3.ONE * lerpf(5.6, 3.1, k)
				# On the third kind of day the small one minds, once in a while.
				if twist == AWAKE and k > 0.7 and not h.has("spared") and randf() < delta * 0.5 and not holds:
					h.spared = true
					h.s = 3
					h.t = 0.0
					heads[SMALL].p = (h.p as Vector3) + Vector3(1.0, 0.3, 0)
					snd("wild/squeak", h.p, 3.0)
					snd("strays/knock", h.p, 6.0, 0.7)
				elif k >= 1.0:
					h.s = 2
					h.t = 0.0
					h.quick = 17.0
					h.to = (h.aim as Vector3) + Vector3(0, 0.7, 0)
			2:
				if float(h.t) > 0.15 and not h.has("hit"):
					h.hit = true
					m.visible = false
					h.to_open = 0.0
					snd("gorge/snap_%d" % (1 + i), h.aim, 5.0, 0.8)
					if h.has("col") and float(h.col.down) == 0.0:
						h.col.t = maxf(float(h.col.t), SWAYS)
					snd("strays/slam", h.aim, 2.0, 0.7)
					burst(&"puff", h.aim, Color(0.42, 0.36, 0.28), 9, 2.2, 1.0, 0.7, 0.7)
					_kick(clampf(0.5 - 0.03 * _far(h.aim), 0.0, 0.5))
					if _far(h.aim) < BITE and p.y - (h.aim as Vector3).y < 1.7 and _safe_for <= 0.0 and _tossed <= 0.0:
						_toss(h)
				if float(h.t) > 0.65:
					h.erase("hit")
					h.s = 4
					h.t = 0.0
			4:
				# Straight up again first, not home through the lens.
				h.to = (h.aim as Vector3) + Vector3(0, 9.5, 0)
				h.quick = 6.0
				if float(h.t) > 0.5:
					h.s = 0
			3:
				m.visible = false
				h.to = _rest(i) + Vector3(2.5 * (i - 1), -1.0, 0)
				h.to_open = 0.5
				if float(h.t) > 1.2:
					h.erase("spared")
					h.s = 0


## It has you by the scruff, shakes you once and throws you back where you began; and has to come round again itself.
func _toss(h: Dictionary) -> void:
	hits += 1
	snd("gorge/spit", player.global_position, 3.0)
	say(player, ["Put me down!", "Not the mane!", "I'm mostly bone!"][mini(hits - 1, 2)], 1.8, 1.4)
	_fling(_p(SHORE if _q().y < 86.0 else HALF_WAY, 0.1), 1.25)
	_safe_for = 2.6
	# (Whoever only ever runs straight is let get a little further each time: sixteen times back to the shore is no chase.)
	_next = minf(1.4 + 0.8 * hits, 5.4)
	var s0 := _s_z(77.0)
	_s = minf(_s, s0)
	h.to_open = 0.6


func _fling(to: Vector3, secs: float, high := 6.0) -> void:
	_toss_high = high
	_tossed = secs
	_toss_long = secs
	_toss_from = player.global_position
	_toss_to = to


func _in_the_air(delta: float) -> void:
	if _tossed <= 0.0:
		return
	_tossed -= delta
	var k := clampf(1.0 - _tossed / _toss_long, 0.0, 1.0)
	player.call("carry_to", _toss_from.lerp(_toss_to, k) + Vector3(0, sin(PI * k) * _toss_high, 0))
	player.call("carried_facing", 0.0 if _toss_high > 3.0 else PI, sin(TAU * k) * 0.7 * minf(1.0, _toss_high / 4.0))
	if _tossed <= 0.0:
		player.velocity = Vector3.ZERO
		player.call("let_go")
		snd("strays/slam", _toss_to, -4.0)
		burst(&"puff", _toss_to, Color(0.5, 0.45, 0.35), 5, 1.2, 0.5)


## It has a cold. All four go up, and back; and out it comes.
func _cold(delta: float) -> void:
	for g_: Dictionary in _gobs:
		if _far(g_.at) < 1.5 and player.is_on_floor() and _held_back <= 0.0:
			_held_back = 0.25
			if not g_.has("trod"):
				g_.trod = true
				snd("wild/blub", g_.at, 2.0, 0.7)
	if twist != COLD:
		_sneeze = 1.0
		return
	_sneeze -= delta
	if _sneeze < 0.0:
		var k := -_sneeze
		for i in 3:
			heads[i].to = _rest(i) + Vector3(0, 1.5, 0) - body.global_basis.z.normalized() * 2.0
			heads[i].to_open = 0.7
			heads[i].s = 0
			_mark[i].visible = false
		if k > 1.05:
			_sneeze = 5.5
			_kick(0.55)
			snd("wild/sneeze", _at + Vector3(0, 8, 0), 9.0)
			var ahead := player.global_position + Vector3(player.velocity.x, 0, player.velocity.z) * 1.1
			for n in 5:
				var at := ahead + Vector3(randf_range(-4.5, 4.5), 0, randf_range(-2.0, 6.5))
				if at.z > (deep.get("o") as Vector3).z + 108.0:
					continue
				at.y = float(ground_fn.call(at.x, at.z)) + 0.06
				_gob(at, 0.06 * n)


func _gob(at: Vector3, wait: float) -> void:
	var m := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 1.0
	sp.height = 0.34
	sp.radial_segments = 18
	sp.rings = 6
	m.mesh = sp
	m.material_override = paint(Color(0.55, 0.78, 0.30), "hydra_gob")
	add_child(m)
	m.global_position = at
	m.scale = Vector3.ONE * 0.05
	var d := {"at": at, "n": m}
	var tw := m.create_tween()
	tw.tween_interval(0.35 + wait)
	tw.tween_callback(func() -> void:
		_gobs.append(d)
		burst(&"puff", at, Color(0.6, 0.85, 0.35), 5, 1.4, 0.8, 0.5, 0.3))
	tw.tween_property(m, "scale", Vector3(1.35, 1.0, 1.35), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# --- the columns ---------------------------------------------------------------------------------------------------

func _columns(delta: float, p: Vector3, q: Vector2) -> void:
	for c in pillars:
		var on: bool = Vector2(p.x - (c.at as Vector3).x, p.z - (c.at as Vector3).z).length() < PILLAR_R + 0.35 and player.is_on_floor() and p.y > (c.at as Vector3).y - 1.0
		if on and float(c.t) < 0.0:
			c.t = 0.0
			snd("gorge/crack_1", c.at, 4.0)
		if float(c.t) >= 0.0:
			c.t = float(c.t) + delta
			var over := float(c.t) - SWAYS
			var n: Node3D = c.n
			if over < 0.0:
				n.rotation.z = 0.018 * sin(float(c.t) * 26.0)
			else:
				if float(c.down) == 0.0:
					snd("gorge/crack_2", c.at, 6.0, 0.8)
					(c.b as Node).process_mode = Node.PROCESS_MODE_DISABLED
				c.down = over
				# It goes over from its foot, and down with it.
				n.rotation.z = float(c.way) * 0.32 * over * over
				n.global_position = (c.at as Vector3) + Vector3(0, -5.0 * over * over, 0)
				n.visible = over < 2.2
	# Her front hooves are on it and the rest of her is not: up she scrambles, and it has felt that.
	if _tossed <= 0.0 and player.velocity.y <= 0.5 and not player.is_on_floor() or _tossed <= 0.0 and q.y > 111.5 and p.y < (pillars[0].at as Vector3).y - 0.4:
		for c in pillars:
			var off := Vector2(p.x - (c.at as Vector3).x, p.z - (c.at as Vector3).z).length()
			var under := (c.at as Vector3).y - p.y
			if float(c.down) == 0.0 and off < PILLAR_R + 1.15 and under > 0.3 and under < 2.4:
				_fling((c.at as Vector3) + Vector3(0, 0.1, 0), 0.38, 0.7)
				snd("strays/pat", p, 0.0, 0.9)
				return
	# Two hooves over the far edge are enough: up she scrambles.
	if _tossed <= 0.0 and q.y > 128.7 and q.y < 131.6 and p.y < (pillars[0].at as Vector3).y - 0.45 and p.y > (pillars[0].at as Vector3).y - 3.4:
		_fling(_p(Vector2(clampf(q.x, -5.0, 5.0), OVER + 0.3), 0.1), 0.55, 1.1)
		snd("strays/pat", p, 0.0, 0.8)
	# Missed. It is a long way down; and then it is not.
	if _tossed <= 0.0 and q.y > 111.0 and q.y < 131.0 and p.y < (pillars[0].at as Vector3).y - 7.0:
		hits += 1
		var at := p + Vector3(0, -2.2, 0)
		var b := GameProps.make(&"bubble")
		add_child(b)
		b.global_position = at
		b.scale = Vector3(6.5, 3.2, 6.5)
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector3(5.2, 7.0, 5.2), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(b, "scale", Vector3.ONE * 0.1, 0.12)
		tw.tween_callback(b.queue_free)
		snd("wild/boing", at, 6.0)
		snd("wild/blub", at, 6.0, 0.5)
		var next := OVER + 0.8
		for c in pillars:
			if float(c.t) < 0.0 and (c.at as Vector3).z > p.z + 1.0:
				next = NAN
				_fling((c.at as Vector3) + Vector3(0, 0.15, 0), 1.35)
				break
		if not is_nan(next):
			_fling(_p(Vector2(clampf(q.x, -5.0, 5.0), next), 0.15), 1.5)
		say(player, "Whoa!", 1.2, 1.4)


func _stand_up(c: Dictionary) -> void:
	c.t = -1.0
	c.down = 0.0
	(c.n as Node3D).visible = true
	(c.n as Node3D).global_position = c.at
	(c.n as Node3D).rotation.z = 0.0
	(c.b as Node).process_mode = Node.PROCESS_MODE_INHERIT


## The far side. All four of them at the edge. The big ones look at the small one.
func _made_it() -> void:
	finish(true)


func finish(over: bool) -> void:
	if state == OFF:
		return
	var was := state
	state = OFF
	top_line("")
	tale.set("tune", &"")
	if _tossed > 0.0:
		_tossed = 0.0
		player.call("let_go")
	if _pack != null and is_instance_valid(_pack):
		_pack.queue_free()
	_pack = null
	_packed.clear()
	_held_back = 0.0
	for m in _mark:
		if is_instance_valid(m):
			m.visible = false
	for g_ in _gobs:
		if is_instance_valid(g_.n):
			(g_.n as Node).queue_free()
	_gobs.clear()
	if _gate != null:
		_gate.process_mode = Node.PROCESS_MODE_DISABLED
	deep.call("edge_open", false)
	_to_sunk = 1.0
	_show_box(true)
	for c in _caps:
		(c.frog as Node3D).visible = c.in and over
	if was != CHASE:
		# (Put down half way: they are all back in the box, and it never woke.)
		_drop_hat(false)
		return
	_drop_hat(over)
	if over:
		snd("wild/squeak", heads[SMALL].p, 5.0)
		snd("gorge/cheer", player.global_position, 1.0)
		var bits := DayPay.take(_val, _keep, "wood_hydra", _day_of, worth(CAPS.size() + 1, hits, true), AGAIN)
		ranch.get("_economy").call("grant", bits)
		var tenths := int(t_run * 10.0)
		var best := int(_val("wood_hydra_best", 0))
		if best == 0 or tenths < best:
			_keep("wood_hydra_best", tenths)
		ranch.call("_toast", "%.1f s%s  +%d bits" % [t_run, "  Best yet!" if best > 0 and tenths < best else "", bits])
	for c in pillars:
		var tw := create_tween()
		tw.tween_interval(6.0)
		tw.tween_callback(func() -> void:
			if state != CHASE:
				_stand_up(c))


## The one on your head gets off, on the far side, and goes back over the bridge. It lives there.
func _drop_hat(over: bool) -> void:
	if _hat == null or not is_instance_valid(_hat):
		_hat = null
		return
	var f := _hat
	_hat = null
	if not over:
		f.queue_free()
		return
	var from := f.global_position
	var tw := f.create_tween()
	tw.tween_interval(1.2)
	tw.tween_callback(func() -> void: 
		var r: Object = ranch.get("_rig")
		if r != null:
			r.call("stand_back", 5.4)
			get_tree().create_timer(4.5, false).timeout.connect(func() -> void:
				if state == OFF and is_instance_valid(r):
					r.call("stand_back", 0.0))
		BarkScript.game_line(player, "You can get off now.", 2.6))
	tw.tween_interval(1.2)
	var last := from
	for k in 7:
		var to := _p(Vector2(-2.0, 131.0 - 2.4 * (k - 1))) if k > 0 else _p(Vector2(-1.0, 133.5))
		if k > 0:
			to.y = float(ground_fn.call(to.x, to.z))
		var a := last
		tw.tween_callback(_croak.bind(a) if k % 3 == 0 else func() -> void: pass)
		tw.tween_method(func(u: float) -> void:
			f.global_position = a.lerp(to, u) + Vector3(0, sin(PI * u) * 0.9, 0)
			f.rotation.y = atan2(to.x - a.x, to.z - a.z), 0.0, 1.0, 0.42)
		tw.tween_interval(0.14)
		last = to
	tw.tween_callback(f.queue_free)


func _carry() -> void:
	var v := player.get("visuals") as Node3D
	if v == null:
		return
	var f := -v.global_basis.z.normalized()
	if _pack != null and is_instance_valid(_pack):
		_pack.global_position = v.global_position - f * 0.16 + Vector3(0, 1.0, 0)
		_pack.rotation.y = atan2(f.x, f.z)
	if _hat != null and is_instance_valid(_hat):
		_hat.global_position = v.global_position + f * 0.42 + Vector3(0, 1.98, 0)
		_hat.rotation.y = atan2(f.x, f.z)
