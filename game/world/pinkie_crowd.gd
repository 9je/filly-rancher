extends Node3D
## TWO DOZEN OF HER, CHEAPLY (world/pinkie_day.gd). Each is Pinkie Pie's own model in one of a few poses (baked and thinned
## by scenes/test/bake_pinkies.gd), in her own materials, one MultiMesh a pose. What moves her is where she is put: a pose
## changes at the top and the foot of a hop, as in a flip book. No skeletons, nothing solid.

const ReaderScript := preload("res://systems/reader.gd")
const DIR := "res://assets/models/pinkies/"
const POSES: Array[StringName] = [&"up", &"down", &"run_a", &"run_b", &"fly", &"stand", &"what", &"sit", &"sit_tense", &"sit_left", &"sit_right",
	&"sit_up", &"sit_giggle", &"round", &"round_shut"]
const MOST := 40
const HER := &"pinkiepie"

static var _meshes := {}
static var _mats := {}
static var _asked := false

var _of := {}
var _shade: MultiMeshInstance3D
var _n := {}


## All of it read and dressed, a little at a time: call until it says true. (Her materials are those of a body of hers.)
static func ready_up(on: Node) -> bool:
	if not _asked:
		_asked = true
		for p in POSES + [&"shade"]:
			ReaderScript.ask(DIR + p + ".res")
		return false
	for p: StringName in POSES + [&"shade"]:
		if _meshes.has(p):
			continue
		if ReaderScript.status(DIR + p + ".res") != ResourceLoader.THREAD_LOAD_LOADED:
			return false
		_meshes[p] = ReaderScript.take(DIR + p + ".res")
		return false
	if _mats.is_empty():
		if not StageActor.may_stand(HER):
			return false
		var c0 := Time.get_ticks_usec()
		var a := StageActor.spawn(on, HER, Vector3(0, -900, 0))
		var c1 := Time.get_ticks_usec()
		_dress(a)
		print("PINKIES spawn %d dress %d" % [c1 - c0, Time.get_ticks_usec() - c1])
		a.queue_free()
		return false
	return true


static func _dress(a: StageActor) -> void:
	var by := {}
	for mi: MeshInstance3D in a.body.find_children("*", "MeshInstance3D", true, false):
		by[String(mi.name)] = mi
	for p in POSES:
		var mesh: ArrayMesh = _meshes[p]
		for i in mesh.get_surface_count():
			var from := mesh.surface_get_name(i).get_slice("|", 1)
			if not _mats.has(from):
				var mi: MeshInstance3D = by.get(from.get_slice("#", 0))
				var m := mi.get_active_material(int(from.get_slice("#", 1))) if mi != null else null
				# (Her lids are a number in the eye's material: hers, and not theirs.)
				if m is ShaderMaterial and (m as ShaderMaterial).shader == PonyFace.EYE_SHADER:
					m = m.duplicate()
					(m as ShaderMaterial).set_shader_parameter(&"lid", 0.0)
				_mats[from] = m
			mesh.surface_set_material(i, _mats[from])


func _init() -> void:
	name = "Pinkies"


func _ready() -> void:
	for p in POSES:
		_of[p] = _many(_meshes.get(p))
	_shade = _many(_meshes.get(&"shade"))
	_shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	begin()
	done()


func _many(mesh: Mesh) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = MOST
	mm.visible_instance_count = 0
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# (Or the engine works out how far they go every time one is moved.)
	n.custom_aabb = AABB(Vector3(-60, -30, -60), Vector3(120, 90, 120))
	add_child(n)
	return n


## A frame of them: begin(), put() each, done(). Places are in this node's own measure.
func begin() -> void:
	for p in POSES:
		_n[p] = 0
	_n[&"shade"] = 0


func put(pose: StringName, at: Transform3D, shade := true) -> void:
	var k: int = _n[pose]
	if k >= MOST:
		return
	(_of[pose] as MultiMeshInstance3D).multimesh.set_instance_transform(k, at)
	_n[pose] = k + 1
	if shade and int(_n[&"shade"]) < MOST:
		_shade.multimesh.set_instance_transform(_n[&"shade"], at)
		_n[&"shade"] += 1


func done() -> void:
	for p in POSES:
		var mm := (_of[p] as MultiMeshInstance3D).multimesh
		if mm.visible_instance_count != _n[p]:
			mm.visible_instance_count = _n[p]
			(_of[p] as MultiMeshInstance3D).visible = _n[p] > 0
	_shade.multimesh.visible_instance_count = _n[&"shade"]


## Where one stands: her hooves, which way she looks (0: -z, as the ponies), how squashed, how tipped.
static func stand(at: Vector3, yaw: float, squash := 0.0, tip := 0.0, roll := 0.0, size := 1.0) -> Transform3D:
	var b := Basis(Vector3.UP, yaw)
	if tip != 0.0 or roll != 0.0:
		b = b * Basis(Vector3.RIGHT, tip) * Basis(Vector3.FORWARD, roll)
	var s := Vector3(1.0 + squash * 0.5, 1.0 - squash, 1.0 + squash * 0.5) * size
	return Transform3D(b.scaled_local(s), at)
