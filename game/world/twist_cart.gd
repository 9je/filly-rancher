extends Node3D
## THE TWIST, IN PICTURES (owner 2026-12-18: "the twist must land from pictures alone: the empty
## yard, the cart, the grey pony with your tag"). Dawn of Day 4, behind Sunny Acres: a Company
## cart, and in it the first pony you placed, her colour gone, still wearing the tag you tied on
## her; beside her the bundle of thank-you letters, never sent, all in one hand. No words.

const PonyScene := preload("res://actors/pony/pony.tscn")
const GameProps := preload("res://world/game_props.gd")
const CART := preload("res://assets/models/company_cart.glb")
const LayersScript := preload("res://world/collision_layers.gd")

## From Day 5 (days counted from 0) it comes for whoever has sent nopony.
const STRANGER_FROM := 4
## Somepony from another farm. Nopony you know.
const STRANGER := {"v": 2, "donor": "cheerilee", "race": "earth", "coat": "9fd0c0", "mane": "e08a5a", "mane2": "f0c090",
	"tail": "e08a5a", "eyes": "5a7fb0", "mark": {"talent": "painting", "motif": 0, "a": "4f8df0", "b": "f2c14e"}, "seed": 23}

var pony: Node3D
var _drain_left := 0.0
var _drain_tick := 0.0


func _process(delta: float) -> void:
	if _drain_left <= 0.0 or pony == null:
		return
	_drain_left -= delta
	_drain_tick -= delta
	if _drain_tick <= 0.0:
		_drain_tick = 0.2
		_drain(pony)


static func stranger() -> PonyInstance:
	var inst := PonyInstance.new()
	inst.data_id = &"stock_shy"
	inst.stock = STRANGER.duplicate(true)
	return inst


func build(inst: PonyInstance) -> void:
	# The cart itself: modelled (tools/blender_props/build_critters.py company_cart; boxes and
	# flat discs before, playtest 2026-12-20 G11): a plain unpainted grey-brown farm cart,
	# slatted sides, spoked iron-shod wheels, the shafts out along +X with no pony between them.
	# Its bed floor is 0.81 m up, where the letters and she sit.
	var cart := CART.instantiate() as Node3D
	cart.name = "CartModel"
	add_child(cart)
	ToonStyler.style(cart, &"prop", {})
	# Theirs, like the tag on her: the sun on both long sides.
	for s in [-1.0, 1.0]:
		var sun := GameProps.make(&"sun_badge")
		add_child(sun)
		sun.position = Vector3(1.0, 1.2, s * 1.09)
		sun.rotation.y = PI if s < 0.0 else 0.0
		sun.scale = Vector3.ONE * 0.36
		GameProps.theirs(sun, "cart")
	# The letters: a tied bundle on the bed, cream envelopes with the same red seal.
	for k in 10:
		var e := _box(Vector3(0.5, 0.04, 0.36), Vector3(-0.8 + randf_range(-0.04, 0.04),
			0.84 + k * 0.045, -0.35 + randf_range(-0.04, 0.04)), _mat(Color(0.98, 0.95, 0.86), 0.25))
		e.rotation.y = randf_range(-0.12, 0.12)
		var seal := _box(Vector3(0.07, 0.012, 0.07), Vector3(0, 0.02, 0), _mat(Color(0.8, 0.12, 0.2)))
		seal.reparent(e, false)
		seal.position = Vector3(0, 0.02, 0)
	_box(Vector3(0.05, 0.5, 0.38), Vector3(-0.8, 1.05, -0.35), _mat(Color(0.75, 0.15, 0.2)))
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
	# Her body is (re)built a moment after adopt(): keep draining for the first seconds.
	_drain_left = 3.0
	# The tag you tied on her, still on: the one bright thing in the cart. A sunny card with a
	# red heart, on a string round her neck, hanging over her chest toward us.
	var tag := Node3D.new()
	tag.name = "Tag"
	p.add_child(tag)
	tag.position = Vector3(0, 0.82, -0.66)
	var card := GameProps.make(&"home_tag")
	tag.add_child(card)
	card.rotation.y = PI


## The colour taken out: every toon surface goes flat grey (texture and mark gone), and the
## eyes get a grey film. (A plain overlay did not reach the toon coat: owner render 19:20.)
func _drain(p: Node3D) -> void:
	var film := StandardMaterial3D.new()
	film.albedo_color = Color(0.6, 0.6, 0.62, 0.45)
	film.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for n: Node in p.find_children("*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		var tag := p.find_child("Tag", true, false)
		if tag != null and tag.is_ancestor_of(m):
			continue
		if m.mesh == null:
			continue
		for i in m.mesh.get_surface_count():
			var mat := m.get_active_material(i)
			if mat is ShaderMaterial and (mat as ShaderMaterial).shader != null \
					and (mat as ShaderMaterial).shader.resource_path.contains("toon"):
				if mat.has_meta(&"drained"):
					continue
				var d := (mat as ShaderMaterial).duplicate() as ShaderMaterial
				d.set_meta(&"drained", true)
				d.set_shader_parameter("use_texture", false)
				d.set_shader_parameter("use_blend", false)
				d.set_shader_parameter("albedo", Color(0.7, 0.7, 0.72, 1.0))
				d.set_shader_parameter("hair_shine", 0.0)
				# Her face's baked shading, a marking and a hue remap all outlived the drain:
				# the head came out a dark smear against a grey body (owner, playtest
				# 2026-12-20 C5: "glitched and dark"). One even grey, and a faint rim so she
				# reads against the dawn haze.
				d.set_shader_parameter("use_ao", false)
				d.set_shader_parameter("marking", 0)
				d.set_shader_parameter("hue_remap", Vector4(-1.0, 0.0, 0.0, 0.0))
				d.set_shader_parameter("rim_strength", 0.25)
				# Neutral shade, not the toon's lavender: the lavender over grey read as a filter.
				d.set_shader_parameter("shadow_tint", Color(0.8, 0.8, 0.82))
				m.set_surface_override_material(i, d)
			elif mat is StandardMaterial3D:
				var sd := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
				sd.albedo_color = Color(0.62, 0.62, 0.64, sd.albedo_color.a)
				sd.albedo_texture = null
				m.set_surface_override_material(i, sd)
			else:
				m.material_overlay = film


func _neck_point(_p: Node3D) -> Vector3:
	return Vector3(0, 0.95, -0.42)


## Her head, roughly: up and forward of her middle.
func face_point() -> Vector3:
	if pony == null:
		return global_position + Vector3(0, 1.8, 0)
	return pony.global_position + Vector3(0, 1.25, 0) - pony.global_basis.z * 0.55


## The tag round her neck.
func tag_point() -> Vector3:
	var tag := find_child("Tag", true, false) as Node3D
	return tag.global_position if tag != null else face_point()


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
