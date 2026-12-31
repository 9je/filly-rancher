extends Node3D
## ONE OF THE HERD (tools/blender_props/props_herd.py): what it looks like doing things. Where it goes is up to whoever has it
## (world/apple_herd.gd): set `pace` to how fast it goes, `low` to how far down its head is, `gape` to how open its mouth.
## Its front is its own -z, as a pony's is.

const GameProps := preload("res://world/game_props.gd")
const KINDS: Array[StringName] = [&"bf_bark", &"bf_soil", &"bf_brick"]

var id: StringName
var size := 1.0
var pace := 0.0
## 0 looking at you, 1 charging head down.
var low := 0.0
var gape := 0.0
var licking := false
var happy := 0.0
var t := 0.0
var _low := 0.0
var _body: Node3D
var _parts := {}
var _rest := {}
var _dust: GPUParticles3D
static var _dust_mat: ParticleProcessMaterial
static var _dust_mesh: QuadMesh


static func make(id_: StringName, size_ := 1.0) -> Node3D:
	var b := (load("res://world/buffalo.gd") as GDScript).new() as Node3D
	b.set("id", id_)
	b.set("size", size_)
	return b


func _ready() -> void:
	t = randf() * 9.0
	_body = Node3D.new()
	add_child(_body)
	var m := GameProps.make(id)
	_body.add_child(m)
	# (The model looks along +z.)
	m.rotation.y = PI
	m.scale = Vector3.ONE * size
	for n: Node3D in m.find_children("*", "MeshInstance3D", true, false):
		_parts[String(n.name)] = n
		_rest[String(n.name)] = n.position
	if _parts.has("Tongue"):
		(_parts["Tongue"] as Node3D).visible = false


func dust(on: bool) -> void:
	if on and _dust == null:
		if _dust_mat == null:
			_dust_mat = ParticleProcessMaterial.new()
			_dust_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
			_dust_mat.emission_box_extents = Vector3(0.8, 0.1, 0.9)
			_dust_mat.direction = Vector3.UP
			_dust_mat.spread = 55.0
			_dust_mat.initial_velocity_min = 0.5
			_dust_mat.initial_velocity_max = 1.6
			_dust_mat.gravity = Vector3(0, 0.3, 0)
			_dust_mat.scale_min = 0.6
			_dust_mat.scale_max = 1.5
			_dust_mat.angle_min = -180.0
			_dust_mat.angle_max = 180.0
			var c := Curve.new()
			c.add_point(Vector2(0, 0.35))
			c.add_point(Vector2(0.35, 1.0))
			c.add_point(Vector2(1, 0.0))
			var ct := CurveTexture.new()
			ct.curve = c
			_dust_mat.scale_curve = ct
			_dust_mesh = QuadMesh.new()
			_dust_mesh.size = Vector2.ONE * 1.1
			var g := Gradient.new()
			g.offsets = PackedFloat32Array([0.0, 0.74, 0.86])
			g.colors = PackedColorArray([Color(1, 1, 1, 0.95), Color(1, 1, 1, 0.95), Color(1, 1, 1, 0)])
			var gt := GradientTexture2D.new()
			gt.gradient = g
			gt.width = 64
			gt.height = 64
			gt.fill = GradientTexture2D.FILL_RADIAL
			gt.fill_from = Vector2(0.5, 0.5)
			gt.fill_to = Vector2(1.0, 0.5)
			var sm := StandardMaterial3D.new()
			sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
			sm.albedo_texture = gt
			sm.albedo_color = Color("f1d3a4")
			sm.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
			sm.distance_fade_min_distance = 1.0
			sm.distance_fade_max_distance = 3.0
			_dust_mesh.material = sm
		_dust = GPUParticles3D.new()
		_dust.process_material = _dust_mat
		_dust.draw_pass_1 = _dust_mesh
		_dust.amount = 14
		_dust.lifetime = 1.1
		_dust.local_coords = false
		_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_dust.visibility_aabb = AABB(Vector3(-6, -1, -6), Vector3(12, 6, 12))
		add_child(_dust)
		_dust.position = Vector3(0, 0.25, 0.4 * size)
	if _dust != null:
		_dust.emitting = on


## Where a pie goes: between its eyes, in the world.
func face() -> Vector3:
	return global_transform * Vector3(0, lerpf(1.45, 0.85, _low) * size, -2.05 * size) if id != &"bf_heart" else global_transform * Vector3(0, 1.75, -1.2)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var small := id == &"bf_heart"
	t += delta * (clampf(pace, 0.0, 14.0) * (0.115 if not small else 0.16) / maxf(size, 0.5) + 0.12)
	var go := clampf(pace / 5.0, 0.0, 1.0)
	_low = lerpf(_low, low, 1.0 - exp(-9.0 * delta))
	# A gallop: the front two, then the back two, and all of it rocks over them.
	var a := t * TAU
	for row: Array in [["LegFL", 0.0], ["LegFR", 0.35], ["LegBL", PI], ["LegBR", PI + 0.35]]:
		(_parts[row[0]] as Node3D).rotation.x = sin(a + float(row[1])) * 0.85 * go
	_body.position.y = maxf(0.0, sin(a + 0.6)) * 0.26 * go * size + absf(sin(t * TAU * 5.0)) * 0.22 * happy
	_body.rotation.x = sin(a + 1.4) * 0.085 * go
	_body.rotation.z = sin(t * TAU * 2.5) * 0.07 * happy
	var h := _parts["Head"] as Node3D
	h.rotation.x = 0.62 * _low - 0.30 * gape * (1.0 - _low) + 0.06 * sin(a) * go + (0.03 * sin(t * 9.0) if go < 0.1 else 0.0)
	h.rotation.y = 0.16 * sin(t * 4.0) * (1.0 - go)
	if small:
		return
	# The jaw and the tongue go where the head goes.
	var hinge: Vector3 = _rest["Head"]
	for k: String in ["Jaw", "Tongue"]:
		var n := _parts[k] as Node3D
		n.position = hinge + h.basis * ((_rest[k] as Vector3) - hinge)
		n.basis = h.basis
	var jaw := _parts["Jaw"] as Node3D
	jaw.basis = h.basis * Basis(Vector3.RIGHT, 0.75 * gape)
	var tongue := _parts["Tongue"] as Node3D
	tongue.visible = licking
	if licking:
		tongue.basis = h.basis * Basis(Vector3.UP, 0.75 * sin(t * 60.0 / maxf(1.0, 1.0 + go * 9.0)))
