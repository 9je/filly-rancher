extends Node3D
## SUNNY ACRES FROM BEHIND. The front is a town house and stays one. Walk round it and the back is what
## the house is for: riveted plate, a loading door with something red behind it, three pipes that dive
## into the lawn and come up again at the foot of the hill, a thin chimney with a little color in its
## smoke, and the timbers that hold the front up. The iron, the hazard band and the heart are the
## factory's (world/rainbow_factory.gd); the brown posts and the thatch over it are the house's.
## No words, no prompt: ranch.gd stands it at boot.

const GameProps := preload("res://world/game_props.gd")
const LayersScript := preload("res://world/collision_layers.gd")

## Where the wall stands in the Depot's own frame (its front is +z), and how far the lawn is over its origin.
const WALL_Z := -2.62
## The chimney, in this node's frame (x right as you look at the back, z out of the wall).
const STACK := Vector3(-1.5, 0, 1.5)
const STACK_TOP := 15.2
## The mouth in the hill, in the same frame.
## (The hill you see is steeper than height_at() and starts nearer: its foot is about here.)
const HILL := Vector3(-1.6, 0, 32.2)
const SMOKE: Array[Color] = [Color("e88f8f"), Color("efb879"), Color("eadb80"), Color("97cf90"), Color("8abfe6"), Color("b698e0")]

var _glow: OmniLight3D


func setup(depot: Node3D, height_at: Callable) -> void:
	name = "SunnyBack"
	var at := depot.to_global(Vector3(0, 0, WALL_Z))
	at.y = float(height_at.call(at.x, at.z))
	global_transform = Transform3D(Basis(Vector3.UP, depot.global_rotation.y + PI), at)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = LayersScript.TERRAIN
	body.collision_mask = 0
	add_child(body)
	var wall := GameProps.make(&"sunny_back")
	add_child(wall)
	var stack := GameProps.make(&"sunny_stack")
	add_child(stack)
	stack.position = STACK
	for b: Array in [
			[Vector3(11.5, 5.0, 0.5), Vector3(0.05, 2.5, -0.15)],
			[Vector3(0.6, 3.6, 0.7), Vector3(-0.1, 1.8, 0.2)], [Vector3(0.6, 3.6, 0.7), Vector3(3.5, 1.8, 0.2)],
			# The pipes: under them you would only get stuck.
			[Vector3(3.0, 3.2, 2.75), Vector3(-3.35, 1.6, 1.4)],
			[Vector3(0.95, 5.0, 0.95), STACK + Vector3(0, 2.5, 0)],
			[Vector3(0.7, 2.4, 2.6), Vector3(-5.05, 1.2, 1.35)], [Vector3(0.7, 2.4, 2.6), Vector3(5.0, 1.2, 1.35)],
			[Vector3(0.5, 2.4, 2.6), Vector3(-0.72, 1.2, 1.35)]]:
		_block(body, b[0], b[1])
	# The hill's end of it, set into the slope.
	var far := to_global(HILL)
	far.y = float(height_at.call(far.x, far.z))
	var mouth := GameProps.make(&"sunny_hill")
	add_child(mouth)
	mouth.global_position = far
	mouth.rotation.y = PI
	var m := to_local(far)
	_block(body, Vector3(6.4, 5.0, 4.4), m + Vector3(0, 0.6, 1.9))
	_block(body, Vector3(3.4, 3.0, 3.2), m + Vector3(0, 0.2, -1.6))
	# Under the shutter it is red, and at night the lawn knows.
	_glow = OmniLight3D.new()
	_glow.light_color = Color(1.0, 0.26, 0.2)
	_glow.light_energy = 1.3
	_glow.omni_range = 4.2
	_glow.shadow_enabled = false
	_glow.distance_fade_enabled = true
	_glow.distance_fade_begin = 45.0
	_glow.distance_fade_length = 10.0
	add_child(_glow)
	_glow.position = Vector3(1.7, 0.5, 0.75)
	add_child(_smoke())
	for g: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		g.visibility_range_end = 150.0


static func _block(body: StaticBody3D, size: Vector3, where: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	cs.position = where
	body.add_child(cs)


## A thin gray thread, and one puff in it now and then that is not gray.
func _smoke() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = "Smoke"
	p.amount = 26
	p.lifetime = 6.0
	p.preprocess = 6.0
	p.visibility_aabb = AABB(Vector3(-4, -1, -2), Vector3(8, 8, 9))
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3(0.1, 1.0, 0.35)
	m.spread = 9.0
	m.initial_velocity_min = 0.55
	m.initial_velocity_max = 0.75
	m.gravity = Vector3(0.015, 0.0, 0.07)
	m.angle_min = -180.0
	m.angle_max = 180.0
	m.scale_min = 0.5
	m.scale_max = 1.05
	var c := Curve.new()
	for v: Vector2 in [Vector2(0, 0.3), Vector2(0.4, 1.0), Vector2(0.7, 1.35), Vector2(1, 0.0)]:
		c.add_point(v)
	var ct := CurveTexture.new()
	ct.curve = c
	m.scale_curve = ct
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var cols := PackedColorArray()
	var offs := PackedFloat32Array()
	for i in 9:
		offs.append(i / 9.0)
		cols.append(Color("d2d0d6") if i % 3 == 0 else SMOKE[i - i / 3 - 1])
	g.offsets = offs
	g.colors = cols
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_initial_ramp = gt
	p.process_material = m
	# Soft lumps (the same puff as every other): a bare ball showed its corners up close.
	var ball: Mesh = null
	var lump := (load("res://world/game_props.gd") as GDScript).call("make", &"puff") as Node3D
	for mi: MeshInstance3D in lump.find_children("*", "MeshInstance3D", true, false):
		ball = mi.mesh.duplicate() as Mesh
	lump.free()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 1.0
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	ball.surface_set_material(0, mat)
	p.draw_pass_1 = ball
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = STACK + Vector3(0, STACK_TOP, 0)
	return p
