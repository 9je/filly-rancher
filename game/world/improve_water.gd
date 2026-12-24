extends "res://world/improve.gd"
## REAL SKY WATER (docs/IMPROVEMENTS.md): the Lake, a pump, and a dozen bottles.
##   E   hold to fill, let go at the gold line
## Each one is a bit of the lake, and you can see which bit. The ducks stay as long as they can.
## Something looks out of the last bottle.
##
## The valley's water is one sheet (world/wade.gd): what is left has a hole cut in it, a bed of mud laid on the
## floor you already walk on, and a dam where the stream came in.

const Cut := Rect2(55.4, -33.6, 25.2, 17.2)
const LEVEL := 1.2
## A puddle is left.
const LOW := 0.80
const BOTTLES := 14
## On the far shore, the town across the water. x along the line (north), z away from the lake.
const LINE_AT := Vector3(80.4, 0, -24.6)
const GAP := 1.0
const NEAR_ := 0.035
const FAIR := 0.10
const DAM := Vector3(62.2, 0, -16.6)
## Where the ducks are, and where each sits when there is nothing to float on.
const DUCKS: Array[Vector3] = [Vector3(73.0, 0, -26.8), Vector3(72.1, 0, -26.4), Vector3(71.5, 0, -26.9), Vector3(70.9, 0, -26.3), Vector3(70.3, 0, -26.7)]

var n := 0
var fill := 0.0
var _sum := 0.0
var _line := 0.6
var _flow := 0.0
var _moving := 0.0
var _bottles: Array[Dictionary] = []
var _belt: Node3D
var _pump: Node3D
var _beam: Node3D
var _jet: MeshInstance3D
var _lake: MeshInstance3D
var _level := LEVEL
var _ducks: Array[Node3D] = []
var _rock := 0.0
var _was := 0.0
var _bed: Node3D
var _mark: Node3D
var _spilt := 0


func id() -> StringName:
	return &"water"


func may() -> bool:
	return not ranch.has_method("is_region_open") or bool(ranch.call("is_region_open", &"lake"))


func why() -> String:
	return "Not ours yet: the Lake"


func keys() -> String:
	return "%s  hold: fill to the line" % key(&"interact")


## The spout's place, and the line of bottles running from it: right as you look at the lake.
func _l(along: float, up := 0.0, back := 0.0) -> Vector3:
	return Vector3(LINE_AT.x + back, _y + up, LINE_AT.z - along)


var _y := 0.0


func _lay() -> void:
	_y = ground(LINE_AT.x, LINE_AT.z)
	n = 0
	fill = 0.0
	_sum = 0.0
	_flow = 0.0
	_moving = 0.0
	_spilt = 0
	_level = LEVEL
	_bottles.clear()
	_ducks.clear()
	fov = 47.0
	clear([&"_recital"], true)
	_bed = Node3D.new()
	_set.add_child(_bed)
	_drain(_bed)
	_lake = MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Cut.size
	_lake.mesh = q
	_lake.material_override = _water_look()
	_lake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_set.add_child(_lake)
	_lake.global_position = Vector3(Cut.get_center().x, LEVEL, Cut.get_center().y)
	_belt = prop(&"imp_line", _l(2.2), PI * 0.5)
	_pump = prop(&"imp_pump", _l(-1.3), PI * 0.5)
	_beam = _pump.find_child("Beam", true, false) as Node3D
	_jet = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.045
	c.bottom_radius = 0.06
	c.height = 1.0
	c.radial_segments = 10
	_jet.mesh = c
	_jet.material_override = _flat(Color(0.62, 0.88, 1.0))
	_jet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_set.add_child(_jet)
	smash.call("kind", &"drop", &"drop", Color("8fd6f7"), 50)
	for i in BOTTLES + 1:
		_bottles.append(_bottle(i))
	_mark = MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.215
	tor.outer_radius = 0.25
	tor.rings = 24
	tor.ring_segments = 6
	(_mark as MeshInstance3D).mesh = tor
	(_mark as MeshInstance3D).material_override = _flat(Color(1.0, 0.8, 0.2))
	_set.add_child(_mark)
	for i in DUCKS.size():
		var d := prop(&"imp_duck", Vector3(DUCKS[i].x, LEVEL - 0.03, DUCKS[i].z), PI * 0.5 + 0.5 * sin(i * 2.0), 1.7 if i == 0 else 0.95)
		GameProps.tint(d, Color("f6f0e0") if i == 0 else Color("ffd84a"))
		_ducks.append(d)
	she(_l(4.7, 0.0, -0.7), _l(0))
	player.visible = false
	_new_line()
	_move(0.0)
	_aim.global_position = _l(1.5, 1.25)
	_rig.global_position = _l(1.7, 2.35, 5.6)


static func _flat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	return m


func _bottle(i: int) -> Dictionary:
	var b := prop(&"imp_bottle", _l(0), PI * 0.5, 1.15)
	GameProps.tint(b, Color("6cc6f2"), 0.25)
	var cork := b.find_child("Cork", true, false) as Node3D
	cork.visible = false
	var w := b.find_child("Water", true, false) as Node3D
	w.scale.y = 0.001
	w.visible = false
	return {"n": b, "water": w, "cork": cork, "i": i}


func _new_line() -> void:
	_line = [0.62, 0.5, 0.78, 0.4, 0.85, 0.66, 0.3, 0.8, 0.55, 0.9, 0.45, 0.72, 0.6][n % 13]
	fill = 0.0


func _hello() -> Array:
	return [
		{"from": Vector3(84.0, LEVEL + 4.4, -33.0), "to": Vector3(82.5, LEVEL + 3.6, -31.5), "look": Vector3(66, LEVEL - 0.5, -25.0), "time": 3.6, "fov": 50.0,
			"call": func() -> void: says("All this, just lying about!", 0.6)},
	]


## How near the line: 2 on it, 1 near, 0 short or over.
static func judge(got: float, line: float) -> int:
	var o := absf(got - line)
	return 2 if o <= NEAR_ else (1 if o <= FAIR else 0)


func _step(dt: float) -> void:
	if _moving > 0.0:
		_moving = maxf(0.0, _moving - dt * 2.3)
		if _moving == 0.0:
			_new_line()
		_flow = maxf(0.0, _flow - dt * 6.0)
	elif n < BOTTLES:
		var on := Input.is_action_pressed(&"interact")
		_flow = move_toward(_flow, 1.0 if on else 0.0, dt * (5.0 if on else 9.0))
		fill += _flow * dt * (0.42 + 0.035 * n)
		if on and fmod(t, 0.62) < dt:
			snd("pump", _pump.global_position, -4.0, 1.0 + 0.03 * n)
		if on and _was <= 0.0:
			snd("glug", _l(0, 1.0), -8.0, 1.0 + 0.05 * n)
		if fill >= 1.0 or (not on and fill > 0.12 and _flow <= 0.05):
			_filled()
		_was = 1.0 if on else 0.0
	_rock += dt * 10.0 * _flow
	var want := lerpf(LEVEL, LOW, (n + clampf(fill, 0.0, 1.0) * float(_moving <= 0.0)) / BOTTLES)
	_level = move_toward(_level, want, dt * 0.09)
	_move(dt)


func _filled() -> void:
	var how := judge(fill, _line)
	var b := _bottles[n]
	var at: Vector3 = (b.n as Node3D).global_position + Vector3(0, 0.95, 0)
	if fill >= 1.0:
		how = 0
		_spilt += 1
		snd("splash", at, -2.0)
		smash.call("burst", &"drop", at, 22, Vector3(1, 2, 0), 2.6, 0.7, 0.1)
		if _spilt == 1:
			calls("There's plenty more!", 1.8)
	_sum += [0.25, 0.7, 1.0][how]
	n += 1
	_moving = 1.0
	var cork: Node3D = b.cork
	cork.visible = true
	cork.position.y = 1.5
	cork.create_tween().tween_property(cork, "position:y", 0.84, 0.16).set_ease(Tween.EASE_IN)
	after(0.16, func() -> void: snd("cork", at, 0.0, 0.9 + 0.04 * n))
	if how == 2:
		snd("ding", at, -3.0, 1.0 + 0.05 * n)
	match n:
		4:
			calls("I can see the bottom!", 2.0)
		7:
			calls("Ducks love a walk.", 2.0)
		10:
			calls("Nearly all of it now!", 2.0)
	kick(0.05)
	if n >= BOTTLES:
		well = clampf((_sum / BOTTLES - 0.35) / 0.6, 0.0, 1.0)
		snd("glug", Vector3(64, LEVEL, -25), 8.0, 0.55)
		after(2.2, func() -> void: done_ = true)


func _move(_dt: float) -> void:
	_lake.global_position.y = _level
	_boat(_level)
	_beam.rotation.z = 0.22 * sin(_rock)
	var step := smoothstep(0.0, 1.0, 1.0 - _moving) if _moving > 0.0 else 1.0
	for b in _bottles:
		var i: int = b.i
		var at := float(n - i) if _moving <= 0.0 else float(n - i) - 1.0 + step
		var node: Node3D = b.n
		node.global_position = _l(at * GAP, 0.8)
		node.visible = at > -0.4 and at < 5.2
		var w: Node3D = b.water
		if i == n and _moving <= 0.0:
			w.visible = fill > 0.005
			w.scale.y = clampf(fill, 0.001, 1.0)
	_jet.visible = _flow > 0.02 and _moving <= 0.0
	# Out of the spout, down the neck, to what is in there.
	var top := _l(0, 1.52)
	var foot := _l(0, 0.85 + 0.66 * clampf(fill, 0.0, 1.0))
	if _moving <= 0.0:
		_jet.global_position = (top + foot) * 0.5
		_jet.scale = Vector3(_flow, maxf(0.05, top.y - foot.y), _flow)
	_mark.visible = _moving <= 0.0 and n < BOTTLES
	_mark.global_position = _l(0, 0.8 + 1.15 * (0.02 + 0.58 * _line))
	for i in _ducks.size():
		var d := _ducks[i]
		var floor_ := ground(d.global_position.x, d.global_position.z)
		var afloat := _level - 0.03 > floor_ + 0.02
		d.global_position.y = maxf(floor_, _level - 0.03 + 0.015 * sin(t * 2.0 + i))
		d.rotation.z = 0.05 * sin(t * 1.6 + i * 1.3) if afloat else 0.0
		if afloat:
			d.rotation.y += _dt * 0.12 * sin(t * 0.4 + i)


func _bye() -> Array:
	var last: Node3D = _bottles[BOTTLES - 1].n
	var frog := prop(&"imp_frog", last.global_position, -PI * 0.5, 0.95)
	frog.visible = false
	return [
		{"from": Vector3(82.0, LEVEL + 3.6, -31.0), "to": Vector3(80.0, LEVEL + 2.6, -29.5), "look": Vector3(67, LEVEL - 0.6, -25.0), "time": 4.6, "fov": 50.0,
			"call": func() -> void:
				says("Look at all that ROOM.", 0.8)
				_walk_ducks()},
		{"setup": func() -> Dictionary:
			var c := last.global_position + Vector3(0, 0.42, 0)
			return {"from": c + Vector3(2.3, 0.25, 0.5), "to": c + Vector3(1.35, 0.1, 0.16), "look": c}, "time": 5.2, "fov": 34.0, "dof_amount": 0.03,
			"call": func() -> void:
				frog.visible = true
				frog.global_position = last.global_position + Vector3(0, 0.36, 0)
				_blink(frog)
				after(1.6, func() -> void: snd("cork", last.global_position, -10.0, 0.6))},
	]


## It bobs, and turns to look at you.
func _blink(f: Node3D) -> void:
	var y := f.global_position.y
	var tw := f.create_tween()
	tw.tween_method(func(k: float) -> void:
		f.global_position.y = y + 0.035 * sin(k * 9.0)
		f.rotation.y = -PI * 0.5 + 0.9 * (1.0 - smoothstep(0.25, 0.4, k)) , 0.0, 1.0, 6.0)


## Somewhere there will be another one.
func _walk_ducks() -> void:
	for i in _ducks.size():
		var d := _ducks[i]
		var from := d.global_position
		var to := Vector3(78.6 - 0.75 * i, 0, -28.2 + 0.25 * i)
		d.rotation = Vector3(0, atan2(-(to.x - from.x), -(to.z - from.z)), 0)
		d.create_tween().tween_method(func(k: float) -> void:
			var p := from.lerp(to, k)
			p.y = ground(p.x, p.z) + 0.05 * absf(sin(k * 26.0 + i))
			d.global_position = p
			d.rotation.z = 0.16 * sin(k * 26.0 + i), 0.0, 1.0, 8.0)


func _strike() -> void:
	clear([], false)
	_bottles.clear()
	_ducks.clear()
	if not done_:
		_refill()
		_boat(LEVEL)


func _back() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI * 0.5), g(Vector3(84.0, 0, -26.5)) + Vector3(0, 0.1, 0)) if done_ else _at


# --- the hole ----------------------------------------------------------------------------------------------------------

var _cut_from: Array = []


func _water_look() -> Material:
	for e: Array in _cut_from:
		return (e[0] as MeshInstance3D).get_active_material(0)
	return _flat(Color(0.3, 0.6, 0.85))


## The sheet with a hole in it, the mud, the dam. Costs about what a tree does, once.
func _drain(on: Node3D) -> void:
	if _cut_from.is_empty():
		var rnl := ranch.get("rnl_world") as Node3D
		for mi: MeshInstance3D in rnl.find_children("worldspawn*", "MeshInstance3D", true, false):
			if Wade.is_water(mi) and (mi.global_transform * mi.get_aabb()).intersects(AABB(Vector3(Cut.position.x, LEVEL - 0.5, Cut.position.y), Vector3(Cut.size.x, 1.0, Cut.size.y))):
				var was := mi.mesh
				var over: Array = []
				for s in was.get_surface_count():
					over.append(mi.get_surface_override_material(s))
				var now := holed(was, mi.global_transform, Cut)
				_cut_from.append([mi, was, over])
				mi.mesh = now
				for s in over.size():
					mi.set_surface_override_material(s, over[s])
	Wade.dry = Cut
	on.add_child(_mud())
	var d := prop(&"imp_dam", Vector3(DAM.x, LEVEL - 1.15, DAM.z), 0.0, 1.0, on)
	d.scale = Vector3(1.05, 1.0, 1.0)


func _refill() -> void:
	for e: Array in _cut_from:
		if is_instance_valid(e[0]):
			var mi: MeshInstance3D = e[0]
			mi.mesh = e[1]
			for s in (e[2] as Array).size():
				mi.set_surface_override_material(s, e[2][s])
	_cut_from.clear()
	Wade.dry = Rect2()


## `mesh` without what lies in `r` (the world's x and z). Every triangle that crosses it is cut along its four sides.
static func holed(mesh: Mesh, xf: Transform3D, r: Rect2) -> ArrayMesh:
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var nm: Variant = a[Mesh.ARRAY_NORMAL]
		var uv: Variant = a[Mesh.ARRAY_TEX_UV]
		var ix: Variant = a[Mesh.ARRAY_INDEX]
		var count: int = (ix as PackedInt32Array).size() if ix != null else v.size()
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for t0 in range(0, count, 3):
			var poly: Array = []
			for k in 3:
				var i: int = ix[t0 + k] if ix != null else t0 + k
				var w := xf * v[i]
				poly.append([Vector2(w.x, w.z), v[i], nm[i] if nm != null else Vector3.UP, uv[i] if uv != null else Vector2.ZERO])
			for piece: Array in outside(poly, r):
				for k in range(1, piece.size() - 1):
					for c: Array in [piece[0], piece[k], piece[k + 1]]:
						st.set_normal(c[2])
						st.set_uv(c[3])
						st.add_vertex(c[1])
		st.generate_tangents()
		st.set_material(mesh.surface_get_material(s))
		st.commit(out)
	return out


## The parts of a polygon that lie outside a rectangle: up to four, none overlapping.
static func outside(poly: Array, r: Rect2) -> Array:
	var out: Array = []
	var rest := poly
	for side_: Array in [[0, r.position.x, -1.0], [0, r.end.x, 1.0], [1, r.position.y, -1.0], [1, r.end.y, 1.0]]:
		var far := _half(rest, side_[0], side_[1], side_[2])
		if far.size() >= 3:
			out.append(far)
		rest = _half(rest, side_[0], side_[1], -float(side_[2]))
		if rest.size() < 3:
			break
	return out


static func _half(poly: Array, axis: int, at: float, way: float) -> Array:
	var out: Array = []
	for i in poly.size():
		var a: Array = poly[i]
		var b: Array = poly[(i + 1) % poly.size()]
		var da := ((a[0] as Vector2)[axis] - at) * way
		var db := ((b[0] as Vector2)[axis] - at) * way
		if da >= 0.0:
			out.append(a)
		if da * db < 0.0:
			var k := da / (da - db)
			out.append([(a[0] as Vector2).lerp(b[0], k), (a[1] as Vector3).lerp(b[1], k), (a[2] as Vector3).lerp(b[2], k).normalized(), (a[3] as Vector2).lerp(b[3], k)])
	return out


## The bed, on the floor you wade on: dark in the middle, cracked and dry round the edge.
func _mud() -> MeshInstance3D:
	const S := 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := int(Cut.size.x / S)
	var h := int(Cut.size.y / S)
	var noise := FastNoiseLite.new()
	noise.seed = 3
	noise.frequency = 0.35
	# How far in from the shore, in steps: it gets deeper toward the middle, so the water goes in from its edges.
	var far := PackedInt32Array()
	far.resize((w + 1) * (h + 1))
	for j in h + 1:
		for i in w + 1:
			var wet_here := i > 0 and j > 0 and i < w and j < h and Wade.wet_at(Cut.position.x + i * S, Cut.position.y + j * S)
			far[j * (w + 1) + i] = mini(far[(j - 1) * (w + 1) + i], far[j * (w + 1) + i - 1]) + 1 if wet_here else 0
	for j in range(h - 1, -1, -1):
		for i in range(w - 1, -1, -1):
			var a := j * (w + 1) + i
			far[a] = mini(far[a], mini(far[a + 1], far[a + w + 1]) + 1)
	for j in h + 1:
		for i in w + 1:
			var x := Cut.position.x + i * S
			var z := Cut.position.y + j * S
			var deep := Wade.depth_at(x, z) * lerpf(0.12, 1.0, smoothstep(0.0, 13.0, float(far[j * (w + 1) + i])))
			var k := clampf(deep / Wade.DEPTH, 0.0, 1.0)
			var b := noise.get_noise_2d(x, z)
			st.set_color(Color("a98a62").lerp(Color("6a4c39"), clampf(k * 0.85 + b * 0.5, 0.0, 1.0)))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(x, LEVEL - deep + 0.02 + 0.035 * b * k, z))
	for j in h:
		for i in w:
			var x := Cut.position.x + (i + 0.5) * S
			var z := Cut.position.y + (j + 0.5) * S
			if not (Wade.wet_at(x, z) or Wade.wet_at(x - S, z) or Wade.wet_at(x + S, z) or Wade.wet_at(x, z - S) or Wade.wet_at(x, z + S)):
				continue
			var a := j * (w + 1) + i
			for q: int in [a, a + 1, a + w + 1, a + 1, a + w + 2, a + w + 1]:
				st.add_index(q)
	st.generate_normals()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	var out := MeshInstance3D.new()
	out.name = "Mud"
	out.mesh = st.commit()
	out.material_override = m
	return out


# --- for good -------------------------------------------------------------------------------------------------------------

const STALL := Vector3(81.4, 0, -29.0)


func left(on: Node3D) -> void:
	_drain(on)
	var at := g(STALL)
	var yaw := PI * 0.5
	var c := prop(&"imp_sill", at, yaw, 1.0, on)
	solid(on, at, Vector3(2.6, 2.2, 0.9), yaw)
	for i in 6:
		var b := bright(GameProps.make(&"imp_bottle"))
		c.add_child(b)
		b.position = Vector3(-0.95 + 0.38 * i, 1.0, 0.12 * (i % 2))
		b.scale = Vector3.ONE * 0.8
		b.rotation.y = 0.2 * sin(i * 1.9)
		GameProps.tint(b, Color("6cc6f2"), 0.25)
		if i == 4:
			var f := GameProps.make(&"imp_frog")
			b.add_child(f)
			f.position = Vector3(0, 0.28, 0)
			f.rotation.y = PI
			f.scale = Vector3.ONE * 0.95
	var pump := prop(&"imp_pump", _pump_at(), PI * 0.5, 1.0, on)
	solid(on, pump.global_position, Vector3(1.6, 2.0, 1.6))
	# The ducks have gone, all but the one that is not sure.
	var d := prop(&"imp_duck", g(Vector3(71.6, 0, -26.3)), 1.2, 0.95, on)
	GameProps.tint(d, Color("ffd84a"))
	_boat(LOW)
	var puddle := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Cut.size
	puddle.mesh = q
	puddle.material_override = _water_look()
	puddle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(puddle)
	puddle.global_position = Vector3(Cut.get_center().x, LOW, Cut.get_center().y)


func _pump_at() -> Vector3:
	return g(Vector3(LINE_AT.x, 0, LINE_AT.z + 1.3))


## It goes down with the water, and lies on its side on the bottom.
var _boat_was: Array = []


func _boat(level: float) -> void:
	var props := (ranch.get("rnl_world") as Node3D).get_node_or_null(^"Props")
	if props == null:
		return
	if _boat_was.is_empty():
		for m: MultiMeshInstance3D in props.find_children("rnl_ponyville_boat*", "MultiMeshInstance3D", true, false):
			for i in m.multimesh.instance_count:
				var x := m.multimesh.get_instance_transform(i)
				if Cut.has_point(Vector2(x.origin.x, x.origin.z)):
					_boat_was.append([m, i, x])
	for e: Array in _boat_was:
		if not is_instance_valid(e[0]):
			continue
		var x: Transform3D = e[2]
		var mid := x * (e[0] as MultiMeshInstance3D).multimesh.mesh.get_aabb().get_center()
		var k := clampf((LEVEL - level) / (LEVEL - LOW), 0.0, 1.0)
		var turn := Transform3D(Basis(Vector3(0.8, 0, 0.6), 0.34 * smoothstep(0.5, 1.0, k)), Vector3.ZERO)
		(e[0] as MultiMeshInstance3D).multimesh.set_instance_transform(e[1], Transform3D(Basis.IDENTITY, mid - Vector3(0, 0.55 * k, 0)) * turn * Transform3D(Basis.IDENTITY, -mid) * x)


func views() -> Array:
	return [[Vector3(84.0, LEVEL + 4.6, -33.0), Vector3(67, LEVEL - 0.5, -25)], [Vector3(85.4, LEVEL + 1.7, -27.6), Vector3(81, LEVEL + 1.0, -28.6)], [Vector3(66, LEVEL + 1.3, -28), Vector3(61, LEVEL, -22)]]
