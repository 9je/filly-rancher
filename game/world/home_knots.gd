extends Node3D
## THE KNOTTED RAIL. Our own, from no story but this one. Whoever lives in a pen ties a strip of cloth in her own color on its top rail, one
## a day. You see one or two of them do it; the rest is there by evening. After a week the rail is full of them, and it is plain who has been
## with you longest, and who ties hers beside whose.
##   How it goes differs: she ties it and is pleased; the knot comes undone and she does it over; somepony comes to look.
## AFTER ONE IS SENT her strips stay where they are. Nopony ties one next to them, so there is a gap on either side. By day they blow about
## like the others. When it is dark the wind drops and all of them hang; hers stand out straight, toward Sunny Acres. Nopony says a word of it.
##
## One mesh a pen (MultiMesh), written only when a strip comes or the pen changes. Kept in the save: VAR, slot -> [[color, uid, place, weave], ...].

const RecitalScript := preload("res://world/recital.gd")
const PonyTraitsScript := preload("res://systems/pony_traits.gd")
const VAR := "home_knots"
const DAY_VAR := "home_knots_day"
const NEAR := 17.0
const FAR := 34.0
## From one you see to the next.
const BETWEEN := 50.0
## Places on one side of the pen, from its middle: between the posts, never behind one (they stand at 0, 1.3 and 3.9; at the gate 1.5 and 2.7).
const ALONG: Array[float] = [-3.2, -2.35, -1.8, -0.88, -0.42, 0.42, 0.88, 1.8, 2.35, 3.2]
const ON_SIDE := 10
const RAIL := 2.05
const LEN := 0.36

var ranch: Node3D
var player: Node3D
var _phase := 0
var _day := -1
var _wait := 12.0
var _look := 0.0
## Pen (instance id) -> {mm: MultiMeshInstance3D, sig: String}
var _drawn := {}
var _mat: ShaderMaterial
var _still := 0.0
static var _strip: ArrayMesh


func setup(ranch_: Node3D, player_: Node3D) -> void:
	name = "HomeKnots"
	ranch = ranch_
	player = player_
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/rail_knot.gdshader")
	_mat.set_shader_parameter(&"len", LEN)


func tick(phase: int, day: int) -> void:
	_phase = phase
	_day = day


func _story() -> Object:
	return ranch.call("get_story") if ranch.has_method("get_story") else null


func _pens() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for slot: Node in ranch.call("_plot_slots"):
		var pen := slot.call("get_built") as Node3D
		if pen != null and pen.has_method("body_for"):
			out.append(pen)
	return out


static func slot_of(pen: Node3D) -> String:
	return String(pen.get("slot_id"))


func strips(pen: Node3D) -> Array:
	var s := _story()
	var all: Variant = s.call("get_var", VAR, {}) if s != null else {}
	return (all as Dictionary).get(slot_of(pen), []) if all is Dictionary else []


## Who has not tied hers today.
func due(pen: Node3D) -> Array:
	var s := _story()
	if s == null or _day < 0:
		return []
	var done: Dictionary = s.call("get_var", DAY_VAR, {})
	return (pen.call("ponies") as Array).filter(func(i: Variant) -> bool: return int(done.get(String(i.uid), -1)) < _day)


static func color_of(inst: Variant) -> Color:
	var c: Array = RecitalScript.colors_of(inst)
	if c.is_empty():
		return Color(0.95, 0.72, 0.3)
	# (The stronger of coat and mane, and all of it: a pale coat came out as a gray rag in the shade of the rail.)
	var a := Color.html(str(c[0]))
	var b := Color.html(str(c[1])) if c.size() > 1 else a
	var it := a if a.s >= b.s else b
	return Color.from_hsv(it.h, clampf(it.s * 1.15, 0.0, 0.85) if it.s > 0.12 else it.s, maxf(it.v, 0.88))


## Place `k` on the rail of this pen, in the world; INF where the gate is.
func place(pen: Node3D, k: int) -> Vector3:
	var side := (k / ON_SIDE) % 4
	var along := ALONG[k % ON_SIDE]
	var gate: int = posmod(int(round(float(pen.get("gate_yaw_degrees")) / 90.0)), 4)
	if side == gate and absf(along) < 1.75:
		return Vector3.INF
	var out := Vector3(cos(side * PI * 0.5), 0.0, sin(side * PI * 0.5))
	var at := pen.global_position + pen.global_basis * (out * float(pen.get("HALF_EXTENT")) + Vector3(-out.z, 0, out.x) * along)
	at.y = _ground(pen, at) + RAIL
	return at


func _ground(pen: Node3D, at: Vector3) -> float:
	var g: Variant = pen.get("ground_sampler")
	return float(pen.call("_ground", at.x, at.z)) if g is Callable and (g as Callable).is_valid() else pen.global_position.y


## Where the next one goes: beside one of a pony who still lives here if there is room, never beside one who does not. -1 for nowhere.
func free_place(pen: Node3D, rng_at := -1) -> int:
	var all := ON_SIDE * 4
	var taken := {}
	for row: Array in strips(pen):
		taken[int(row[2])] = lives_here(pen, row)
	var good: Array[int] = []
	var beside: Array[int] = []
	for k in all:
		if taken.has(k) or place(pen, k) == Vector3.INF:
			continue
		var a: Variant = taken.get(posmod(k - 1, all))
		var b: Variant = taken.get((k + 1) % all)
		if a == false or b == false:
			continue
		good.append(k)
		if a == true or b == true:
			beside.append(k)
	var from := beside if not beside.is_empty() and randf() < 0.7 else good
	return -1 if from.is_empty() else from[randi() % from.size() if rng_at < 0 else rng_at % from.size()]


func tie(pen: Node3D, inst: Variant, k: int) -> void:
	var s := _story()
	if s == null:
		return
	var done: Dictionary = (s.call("get_var", DAY_VAR, {}) as Dictionary).duplicate()
	done[String(inst.uid)] = _day
	s.call("set_var", DAY_VAR, done)
	if k < 0:
		return
	var all: Dictionary = (s.call("get_var", VAR, {}) as Dictionary).duplicate(true)
	var row: Array = all.get(slot_of(pen), [])
	row.append([color_of(inst).to_html(false), String(inst.uid), k, {&"earth": 0.0, &"unicorn": 0.5, &"pegasus": 1.0}.get(StringName(PonyTraitsScript.race_of(inst)), 0.0)])
	all[slot_of(pen)] = row
	s.call("set_var", VAR, all)


func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	var want := 1.0 if _phase >= 3 else 0.0
	if _still != want:
		_still = move_toward(_still, want, delta / 9.0)
		_mat.set_shader_parameter(&"still", smoothstep(0.0, 1.0, _still))
	_wait -= delta
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.7
	# One pen's rail at most is written in a frame.
	for pen in _pens():
		if _draw(pen):
			return
	for pen in _pens():
		var far := Vector2(pen.global_position.x - player.global_position.x, pen.global_position.z - player.global_position.z).length()
		var todo := due(pen)
		if todo.is_empty():
			continue
		if _phase >= 2 or far > FAR and _phase == 1:
			# (You were not there. It is done all the same, one at a time.)
			tie(pen, todo[0], free_place(pen))
			return
		if far < NEAR and _wait <= 0.0 and _show_one(pen, todo):
			_wait = BETWEEN
			return


func _show_one(pen: Node3D, todo: Array) -> bool:
	var m: Node3D = ranch.call("pen_moments") if ranch.has_method("pen_moments") else null
	if m == null or not (m.get("now") as Dictionary).is_empty() or not bool(m.call("_quiet")) or not (m.call("grief", pen) as Dictionary).is_empty():
		return false
	for inst: Variant in todo:
		var her: Variant = pen.call("body_for", inst.uid)
		if not bool(m.call("_idle", her)):
			continue
		var k := free_place(pen)
		if k < 0:
			tie(pen, inst, -1)
			return false
		var cast: Array = [her]
		if randf() < 0.45:
			for o: Node3D in m.call("_free_ones", pen, 8):
				if o != her and cast.size() < 2:
					cast.append(o)
		return bool(m.call("begin", &"knot", pen, cast, {"spot": place(pen, k), "slips": randf() < 0.35, "color": color_of(inst),
			"tie": func() -> void:
				if is_instance_valid(pen):
					tie(pen, inst, k)
					_draw(pen)}))
	return false


## This pen's strips as they are now; true if anything had to be written.
func _draw(pen: Node3D) -> bool:
	var rows := strips(pen)
	var home: Array = (pen.call("ponies") as Array).map(func(i: Variant) -> String: return String(i.uid))
	var id := pen.get_instance_id()
	var sig := "%d %s" % [rows.size(), home]
	if String((_drawn.get(id, {}) as Dictionary).get("sig", "")) == sig or rows.is_empty() and not _drawn.has(id):
		return false
	if not _drawn.has(id):
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = MultiMesh.new()
		mi.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		mi.multimesh.use_colors = true
		mi.multimesh.use_custom_data = true
		mi.multimesh.mesh = strip_mesh()
		mi.material_override = _mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 60.0
		mi.top_level = true
		# (On the pen, so that it goes when the pen does.)
		pen.add_child(mi)
		mi.global_transform = Transform3D.IDENTITY
		_drawn[id] = {"mm": mi}
	var mm: MultiMesh = (_drawn[id].mm as MultiMeshInstance3D).multimesh
	_drawn[id].sig = sig
	mm.instance_count = rows.size()
	for i in rows.size():
		var row: Array = rows[i]
		var at := place(pen, int(row[2]))
		if at == Vector3.INF:
			at = pen.global_position + Vector3(0, -5, 0)
		var side := (int(row[2]) / ON_SIDE) % 4
		mm.set_instance_transform(i, Transform3D(pen.global_basis * Basis(Vector3.UP, -float(side) * PI * 0.5), at))
		mm.set_instance_color(i, Color.html(String(row[0])).srgb_to_linear())
		mm.set_instance_custom_data(i, Color(fposmod(float(row[2]) * 0.377, 1.0), stands_out(pen, row), weave_of(row), 0))
	if ranch.has_method("crate_position"):
		var to := ((ranch.call("crate_position") as Vector3) - pen.global_position) * Vector3(1, 0, 1)
		if to.length() > 1.0:
			_mat.set_shader_parameter(&"toward", Vector2(to.x, to.z).normalized())
	return true


## An earth pony's cloth is striped, a unicorn's has dots, a pegasus' fades to white like a feather.
static func weave_of(row: Array) -> float:
	return float(row[3]) if row.size() > 3 else 0.0


## 1 for the strip of one who does not live here any more.
func stands_out(pen: Node3D, row: Array) -> float:
	return 0.0 if lives_here(pen, row) else 1.0


## By who she is, not by what she is: every pony out of the generator is a "stock_shy" or the like, and with one of them gone and another at
## home nothing stood out. (Rows of three are from before that, with the id.)
static func lives_here(pen: Node3D, row: Array) -> bool:
	return (pen.call("ponies") as Array).any(func(i: Variant) -> bool:
		return String(i.uid) == String(row[1]) or row.size() < 4 and String(i.data_id) == String(row[1]))


## The strip: a knot round the rail, and two tails of cloth that are cut on a slant. Its outside is +X.
static func strip_mesh() -> ArrayMesh:
	if _strip != null:
		return _strip
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# The turn round the rail (0.12 deep, 0.12 high), a little loose.
	var ring: Array[Vector2] = []
	for i in 9:
		var a := TAU * float(i) / 8.0
		ring.append(Vector2(cos(a) * 0.115, sin(a) * 0.105))
	for i in 8:
		var n := Vector3(ring[i].x + ring[i + 1].x, ring[i].y + ring[i + 1].y, 0).normalized()
		_quad(st, Vector3(ring[i].x, ring[i].y, -0.055), Vector3(ring[i + 1].x, ring[i + 1].y, -0.062), Vector3(ring[i + 1].x, ring[i + 1].y, 0.062), Vector3(ring[i].x, ring[i].y, 0.055), n, 0.0, 0.0)
	for tail in 2:
		var lean := 0.075 if tail == 0 else -0.06
		var long := LEN if tail == 0 else LEN * 0.8
		var steps := 6
		for i in steps:
			var a := float(i) / steps
			var b := float(i + 1) / steps
			var wa := lerpf(0.034, 0.066, sqrt(a))
			var wb := lerpf(0.034, 0.066, sqrt(b))
			var cut := 0.03 if i == steps - 1 else 0.0
			var x := 0.125 + 0.012 * tail
			_quad(st, Vector3(x, -0.02 - long * a, lean * a - wa), Vector3(x + 0.015 * sin(b * 5.0), -0.02 - long * b - cut, lean * b - wb),
				Vector3(x + 0.015 * sin(b * 5.0), -0.02 - long * b + cut, lean * b + wb), Vector3(x, -0.02 - long * a, lean * a + wa), Vector3(0.9, 0.43, 0), a * long / LEN, b * long / LEN)
	_strip = st.commit()
	return _strip


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, ka: float, kb: float) -> void:
	for v: Array in [[a, 0.0, ka], [b, 0.0, kb], [c, 1.0, kb], [a, 0.0, ka], [c, 1.0, kb], [d, 1.0, ka]]:
		st.set_normal(n)
		st.set_uv(Vector2(v[1], v[2]))
		st.add_vertex(v[0])
