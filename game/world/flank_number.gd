extends Resource
## THE NUMBER ON HER FLANK. "Fall Weather Friends" (mlp.fandom.com gallery, looked at 2026-12-27): a small cream paper with a thin
## dark edge, a hoof-drawn number on it, low on both hips just under the mark. Applejack is 8, Rainbow Dash 11, Twilight 42.
## It lies on her coat and is moved by the bones that move the coat under it: where it lies was worked out ahead from the models
## (scenes/test/bake_numbers.gd).
const PATH := "res://data/flank_fit.res"
const PICTURES := "res://assets/textures/run_numbers.png"
## Which quarter of the picture.
const CELLS := {5: Vector2(0, 0), 8: Vector2(0.5, 0), 11: Vector2(0, 0.5), 42: Vector2(0.5, 0.5)}
const N := 6
## Model file's name -> which of `fits`; a fit: [corners in the skeleton's own space, four bones each, four weights each], bone names.
@export var of := {}
@export var fits: Array = []

static var _all: Resource
static var _mats := {}
static var _meshes := {}


## On `who` (anything with a body under it). Returns it, or null where there is no such body.
static func put_on(who: Node, number: int) -> MeshInstance3D:
	if _all == null:
		_all = load(PATH)
	take_off(who)
	for sk: Skeleton3D in who.find_children("*", "Skeleton3D", true, false):
		if sk.is_queued_for_deletion():
			continue
		var which := _which(sk)
		if which < 0:
			continue
		var fit: Dictionary = _all.get("fits")[which]
		var mi := MeshInstance3D.new()
		mi.name = "FlankNumber"
		mi.mesh = _mesh(which, number)
		var skin := Skin.new()
		for b: String in fit.bones:
			skin.add_named_bind(b, sk.get_bone_global_rest(sk.find_bone(b)).affine_inverse())
		mi.skin = skin
		mi.material_override = _paper()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta(&"own_paint", true)
		sk.add_child(mi)
		mi.skeleton = NodePath("..")
		return mi
	return null


static func take_off(who: Node) -> void:
	for n: Node in who.find_children("FlankNumber", "MeshInstance3D", true, false):
		n.name = "FlankNumberOff"
		n.queue_free()


static func _which(sk: Skeleton3D) -> int:
	var of_: Dictionary = _all.get("of")
	var n: Node = sk
	while n != null:
		var model := n.scene_file_path.get_file().get_basename()
		if of_.has(model):
			return of_[model]
		n = n.get_parent()
	return int(of_.get("twilight" if sk.find_bone("DEF_Hip") >= 0 else "lyra", -1)) if sk.find_bone("DEF_Hip") >= 0 or sk.find_bone("Pelvis") >= 0 else -1


static func _mesh(which: int, number: int) -> ArrayMesh:
	var key := "%d_%d" % [which, number]
	if _meshes.has(key):
		return _meshes[key]
	var fit: Dictionary = _all.get("fits")[which]
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	for side in 2:
		for j in N:
			for i in N:
				uv.append((CELLS.get(number, CELLS[5]) as Vector2) + Vector2(i, j) / (N - 1.0) * 0.5)
				if i < N - 1 and j < N - 1:
					var a := side * N * N + j * N + i
					ix.append_array([a, a + 1, a + N + 1, a, a + N + 1, a + N])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = fit.at
	arr[Mesh.ARRAY_NORMAL] = fit.up
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_BONES] = fit.by
	arr[Mesh.ARRAY_WEIGHTS] = fit.how
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_meshes[key] = m
	return m


static func _paper() -> Material:
	if not _mats.has(0):
		_mats[0] = (load("res://world/valley_place.gd") as GDScript).call("paint", Color(1, 1, 1), "run_number", load(PICTURES))
	return _mats[0]
