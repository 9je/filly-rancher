extends Node3D
## THE TWIST, IN PICTURES (owner 2026-12-18: "the twist must land from pictures alone: the empty
## yard, the cart, the grey pony with your tag"). Dawn of Day 4, behind Sunny Acres: a Company
## cart, and in it the first pony you placed, her colour gone, still wearing the tag you tied on
## her; beside her the bundle of thank-you letters, never sent, all in one hand. No words.

const PonyScene := preload("res://actors/pony/pony.tscn")
const LayersScript := preload("res://world/collision_layers.gd")

var pony: Node3D


func build(inst: PonyInstance) -> void:
	var wood := _mat(Color(0.28, 0.2, 0.16))
	var iron := _mat(Color(0.18, 0.18, 0.2))
	# The bed and its slatted sides: a plain grey-brown box, no paint, no flowers.
	_box(Vector3(2.6, 0.18, 1.7), Vector3(0, 0.72, 0), wood)
	for x in [-1.25, 1.25]:
		_box(Vector3(0.1, 0.8, 1.7), Vector3(x, 1.2, 0), wood)
	for z in [-0.8, 0.8]:
		for k in 4:
			_box(Vector3(2.6, 0.1, 0.08), Vector3(0, 0.9 + k * 0.22, z), wood)
	for x in [-0.9, 0.9]:
		for z in [-0.92, 0.92]:
			var w := MeshInstance3D.new()
			var c := CylinderMesh.new()
			c.top_radius = 0.42
			c.bottom_radius = 0.42
			c.height = 0.1
			w.mesh = c
			w.material_override = iron
			w.rotation.x = PI * 0.5
			w.position = Vector3(x, 0.42, z)
			add_child(w)
	# The shafts, no pony between them yet.
	for z in [-0.45, 0.45]:
		_box(Vector3(1.8, 0.08, 0.08), Vector3(2.1, 0.75, z), wood)
	# The letters: a tied bundle on the bed, cream envelopes with the same red seal.
	for k in 7:
		var e := _box(Vector3(0.42, 0.03, 0.3), Vector3(-0.85 + randf_range(-0.03, 0.03),
			0.83 + k * 0.035, 0.45 + randf_range(-0.03, 0.03)), _mat(Color(0.97, 0.93, 0.82)))
		e.rotation.y = randf_range(-0.12, 0.12)
		var seal := _box(Vector3(0.07, 0.012, 0.07), Vector3(0, 0.02, 0), _mat(Color(0.8, 0.12, 0.2)))
		seal.reparent(e, false)
		seal.position = Vector3(0, 0.02, 0)
	_box(Vector3(0.05, 0.3, 0.32), Vector3(-0.85, 0.95, 0.45), _mat(Color(0.55, 0.4, 0.25)))
	if inst == null:
		return
	# Her: the same pony, colour gone.
	var p: Node3D = PonyScene.instantiate()
	p.name = "GreyPony"
	p.set_meta(&"display_only", true)
	p.collision_layer = 0
	p.collision_mask = 0
	var det := p.get_node_or_null("DetectionArea") as Area3D
	if det != null:
		det.collision_layer = 0
		det.collision_mask = 0
	p.position = Vector3(0.1, 0.82, -0.2)
	add_child(p)
	p.adopt(inst)
	p.set(&"scene_hold", true)
	p.set_physics_process(false)
	pony = p
	_drain(p)
	# The tag you tied on her, still on: the one bright thing in the cart.
	var tag := _box(Vector3(0.16, 0.2, 0.02), Vector3.ZERO, _mat(Color(1.0, 0.82, 0.3), 0.6))
	tag.name = "Tag"
	var neck := _neck_point(p)
	tag.reparent(p, false)
	tag.position = neck
	tag.rotation.y = PI * 0.5


## The colour taken out: every surface of her gets a grey overlay, eyes and all.
func _drain(p: Node3D) -> void:
	var grey := StandardMaterial3D.new()
	grey.albedo_color = Color(0.58, 0.58, 0.6, 0.86)
	grey.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	grey.roughness = 1.0
	for m: Node in p.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).material_overlay = grey


func _neck_point(_p: Node3D) -> Vector3:
	return Vector3(0, 0.95, -0.42)


## Her head, roughly: up and forward of her middle.
func face_point() -> Vector3:
	if pony == null:
		return global_position + Vector3(0, 1.8, 0)
	return pony.global_position + Vector3(0, 1.25, 0) - pony.global_basis.z * 0.55


func _box(size: Vector3, at: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.material_override = mat
	m.position = at
	add_child(m)
	return m


func _mat(c: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	return m
