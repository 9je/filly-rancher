extends Node3D
## WHO IS IN THE HALL (docs/AREA_DEPTH.md 1). Every animal in the valley, packed in down both sides and
## round the thrones, the birds on whatever is tall enough. They stay, once you have found them: come
## back any day and they are asleep there, her list on its stand, a wolf by the step.
##   kept     you gave the Mayor her bits back: twice as many, more every time you look
##   sold     you did not: swept, and empty, and eleven bells in a row on the floor. A broom.
## Drawn as a few batches (a kind and a color each), with a handful of live ones along the aisle: a hall
## of eighty at five parts and three passes each was 900 drawn things.

const GameProps := preload("res://world/game_props.gd")
const Critters := preload("res://encounters/critters.gd")
const ListScript := preload("res://world/everfree_list.gd")
const LayersScript := preload("res://world/collision_layers.gd")

const X := -2.0
const FURS: Array[Color] = [Color(0.72, 0.46, 0.26), Color(0.46, 0.34, 0.3), Color(0.95, 0.86, 0.7), Color(0.5, 0.52, 0.62), Color(0.95, 0.95, 0.97)]
const HENS: Array[Color] = [Color(0.97, 0.95, 0.9), Color(0.62, 0.36, 0.2), Color(0.9, 0.7, 0.35)]
const FEATHERS: Array[Color] = [Color(0.35, 0.62, 0.95), Color(0.98, 0.82, 0.25), Color(0.95, 0.45, 0.5), Color(0.5, 0.8, 0.5)]
const FEW := 58
const MANY := 104
## Awake enough to breathe and look about: those nearest the aisle.
const LIVE := 5
const SHEET := Vector2(-0.45, 165.1)
const BELLS := 11

var deep: Node3D
var full := false
## The one with a gap beside it on the floor, for the night count (everfree_after.gd).
var beds: Array[Vector3] = []
var sheet: Node3D
var _crowd: Node3D
var _batch := {}
var _live_n := 0


func _at(x: float, z: float, up := 0.0) -> Vector3:
	return deep.call("at", x, z, up)


## A piece a frame, hidden. `many`: they have heard that it is safe.
func pieces(many: bool) -> Array[Callable]:
	var out: Array[Callable] = [func() -> void:
		if _crowd != null:
			_crowd.queue_free()
		_crowd = Node3D.new()
		_crowd.name = "Crowd"
		_crowd.visible = false
		add_child(_crowd)
		_batch.clear()
		_live_n = 0
		beds.clear()]
	out.append(_place.bind(many))
	for kind: String in ["bunny", "hen", "bird"]:
		for i in {"bunny": FURS, "hen": HENS, "bird": FEATHERS}[kind].size():
			out.append(_draw.bind(kind, i))
	return out


func show_them(on: bool) -> void:
	full = on
	if _crowd != null:
		_crowd.visible = on


## Her list, on the floor beside the step, facing whoever comes in. The three have their ticks.
func stand_list(done: int, you: Variant = null, foal := false) -> Node3D:
	if sheet != null and is_instance_valid(sheet):
		sheet.queue_free()
	sheet = ListScript.sheet(done)
	add_child(sheet)
	sheet.global_position = _at(SHEET.x, SHEET.y, 0.03)
	sheet.rotation.y = PI - 0.12
	if you is Color:
		ListScript.draw_in(sheet, "you", you, true)
	if foal:
		ListScript.draw_in(sheet, "foal", Color.WHITE, true)
	return sheet


func swept() -> void:
	show_them(false)
	if sheet != null and is_instance_valid(sheet):
		sheet.queue_free()
		sheet = null
	for i in BELLS:
		var b := GameProps.make(&"reed_bell")
		add_child(b)
		b.global_position = _at(X - 2.5 + 0.5 * i, 163.6, 0.03)
		b.rotation.y = 0.4 * sin(i * 2.1)
	var broom := GameProps.make(&"ef_broom")
	add_child(broom)
	broom.global_position = _at(X + 3.3, 167.2, 0.02)
	broom.rotation.y = PI


func _place(many: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var o: Vector3 = deep.get("o")
	var middle := _at(X, 159.5)
	var taken: Array[Vector2] = []
	var k := 0
	for tries in 900 if many else 400:
		if k >= (MANY if many else FEW):
			break
		var x := rng.randf_range(2.6, 8.2) * (1.0 if rng.randf() < 0.5 else -1.0)
		var z := rng.randf_range(149.5 if many and k > FEW else 155.5, 168.5)
		if z > 165.0:
			x = rng.randf_range(-7.5, 7.5)
		if absf(x) < 2.0 and z < 168.2 or absf(x) < 3.4 and z > 166.6 or absf(x) < 3.6 and z > 163.6:
			continue
		var q := Vector2(x, z)
		if taken.any(func(t: Vector2) -> bool: return t.distance_to(q) < 0.95):
			continue
		var at := _perch(X + x, z)
		if at.y - o.y > float(deep.call("h", X + x, z)) + 0.35:
			continue
		taken.append(q)
		beds.append(at)
		var size := rng.randf_range(1.1, 1.9)
		var hen := k % 8 == 5
		_sit("hen" if hen else "bunny", k % (HENS.size() if hen else FURS.size()), at, 1.7 if hen else size, middle, rng, absf(x) < 4.2)
		if k % 6 == 2:
			_sit("bird", k % 4, at + Vector3(0, 0.36 * size, 0), 3.0, middle, rng, false)
		k += 1
	for i in 110 if many else 60:
		var x := rng.randf_range(-10.5, 10.5)
		var z := rng.randf_range(148.0, 171.5)
		var at := _perch(X + x, z)
		var up := at.y - o.y - float(deep.call("h", X + x, z))
		if up > 0.9 and up < 7.0:
			_sit("bird", i % 4, at, 3.6, middle, rng, false)


func _sit(kind: String, i: int, at: Vector3, size: float, toward: Vector3, rng: RandomNumberGenerator, near: bool) -> void:
	var d := toward - at
	var b := Basis(Vector3.UP, atan2(-d.x, -d.z) + rng.randf_range(-0.5, 0.5)).scaled(Vector3.ONE * size)
	if near and _live_n < LIVE:
		_live_n += 1
		var n := _one(kind, i, true)
		_crowd.add_child(n)
		n.global_transform = Transform3D(b, at)
		return
	var key := "%s%d" % [kind, i]
	if not _batch.has(key):
		_batch[key] = []
	(_batch[key] as Array).append(Transform3D(b, at))


static func _one(kind: String, i: int, lives: bool) -> Node3D:
	if kind == "hen":
		return Critters.chicken(HENS[i])
	if kind == "bird":
		return Critters.bird(FEATHERS[i])
	return Critters._model(Critters.BUNNY, "Bunny", &"bunny" if lives else &"none", {"fur": FURS[i]})


static func _shown(n: Node3D) -> Array:
	return n.find_children("*", "MeshInstance3D", true, false).filter(func(mi: MeshInstance3D) -> bool: return mi.visible and mi.mesh != null)


## Kind, and how many corners its parts have -> its shape: the arrays of one mesh, a surface for each material. Put together
## ahead (scenes/test/bake_solids.gd): to read the parts back off the card was 25 to 34 ms for each of twelve colors.
const SHAPES := "res://data/crowd_shapes.res"
static var _shapes: Dictionary = (load(SHAPES) as Resource).get_meta(&"shapes") if ResourceLoader.exists(SHAPES) else {}


## `n` in the tree, at its zero.
static func shape_of(n: Node3D) -> Array:
	var tools := {}
	for mi: MeshInstance3D in _shown(n):
		for s in mi.mesh.get_surface_count():
			var m := mi.get_active_material(s)
			if not tools.has(m):
				tools[m] = SurfaceTool.new()
			(tools[m] as SurfaceTool).append_from(mi.mesh, s, mi.global_transform)
	return tools.values().map(func(t: SurfaceTool) -> Array: return t.commit_to_arrays())


## All of one kind and color: its parts put together as one mesh, and that many times over.
func _draw(kind: String, i: int) -> void:
	var xfs: Array = _batch.get("%s%d" % [kind, i], [])
	if xfs.is_empty():
		return
	var n := _one(kind, i, false)
	add_child(n)
	n.global_transform = Transform3D.IDENTITY
	var mats: Array[Material] = []
	var key := kind
	for mi: MeshInstance3D in _shown(n):
		for s in mi.mesh.get_surface_count():
			key += " %d" % (mi.mesh as ArrayMesh).surface_get_array_len(s)
			if not mats.has(mi.get_active_material(s)):
				mats.append(mi.get_active_material(s))
	if not _shapes.has(key):
		_shapes[key] = shape_of(n)
	var mesh := ArrayMesh.new()
	for k in mats.size():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _shapes[key][k])
		mesh.surface_set_material(k, mats[k])
	n.queue_free()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for k in xfs.size():
		mm.set_instance_transform(k, xfs[k])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.visibility_range_end = 60.0
	if kind == "bird":
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_crowd.add_child(mmi)
	mmi.global_transform = Transform3D.IDENTITY


## The top of whatever stands there.
func _perch(x: float, z: float) -> Vector3:
	var from := _at(x, z, 14.0)
	var q := PhysicsRayQueryParameters3D.create(from, from - Vector3(0, 16, 0), LayersScript.TERRAIN | LayersScript.PROPS)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.position if not hit.is_empty() else _at(x, z, 0.05)
