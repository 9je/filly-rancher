extends Node3D
## LAMPLIGHT AFTER DARK (P8 S4; docs/aaa-review-2026-11-08.md 2.1: "night is an underexposed
## day"). Night in the reference games is readable because lamps and doors are the brightest
## things on screen. A warm porch lamp hangs over every building's front door, with a small
## glowing bulb the glow picks up; lit through DUSK and NIGHT, out by day, and eased between
## so a phase change never snaps. Self-driven off the ranch's WorldState, so the ranch script
## needs no hook.

const WorldStateScript := preload("res://systems/world_state.gd")
const LAMP_COLOR := Color(1.0, 0.78, 0.5)
const LAMP_ENERGY := 2.8
const LAMP_RANGE := 8.5
const BULB_EMISSION := 5.0
const FADE_SECONDS := 4.0
## How often the phase is looked at; a phase lasts minutes.
const POLL_SECONDS := 0.5
## Dusk is lamps coming on, not midnight: the windows and halos stand at this much of night.
const DUSK_LEVEL := 0.6
const HALO_SIZE := 1.5
const HaloShader := preload("res://shaders/halo.gdshader")

var _lamps: Array[OmniLight3D] = []
var _bulbs: Array[StandardMaterial3D] = []
## The bulbs themselves: lit orbs at night, hidden by day (Fable round 6: an unlit bulb read
## as "a stray grey disc" on every facade).
var _bulb_nodes: Array[MeshInstance3D] = []
var _level := 0.0
var _want := 0.0
## Rain on the ground (0 dry, 1 soaked), eased like the lamps; the `wet` shader global.
var _wet := 0.0
var _wet_want := 0.0
var _poll := 0.0
## STREET LAMPS (docs/MAP_AUDIT.md round 4: "dusk: lamps unlit"). The RnL town's 67 lampposts:
## every lantern's glass glows (one shared material), and a small pool of warm shadowless lights,
## each with its halo, sits in the lanterns nearest the camera, so the count stays capped.
const STREET_POOL := 10
const STREET_ENERGY := 2.2
const STREET_RANGE := 7.0
const GLASS_EMISSION := 3.2
var _street_heads := PackedVector3Array()
var _street_glass: Array[ShaderMaterial] = []
var _street_lights: Array[OmniLight3D] = []
var _street_halos: Array[MeshInstance3D] = []


func _ready() -> void:
	_build.call_deferred()


func _build() -> void:
	var buildings := get_parent().get_node_or_null(^"Buildings")
	if buildings == null:
		return
	for b: Node in buildings.get_children():
		if not (b is Node3D) or b.get("depth") == null or b.get("wall_height") == null:
			continue
		var n := b as Node3D
		var depth := float(n.get("depth"))
		var h := clampf(float(n.get("wall_height")) * 0.55, 2.6, 4.2)
		var at := n.global_position + n.global_basis.z * (depth * 0.5 + 0.35) + Vector3.UP * h
		var lamp := OmniLight3D.new()
		lamp.name = "PorchLamp_" + n.name
		lamp.light_color = LAMP_COLOR
		lamp.omni_range = LAMP_RANGE
		lamp.omni_attenuation = 1.8
		lamp.shadow_enabled = false
		lamp.light_energy = 0.0
		add_child(lamp)
		lamp.global_position = at
		_lamps.append(lamp)
		var bulb := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.16
		sphere.height = 0.32
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 0.9, 0.7)
		mat.emission_enabled = true
		mat.emission = LAMP_COLOR
		mat.emission_energy_multiplier = 0.0
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sphere.material = mat
		bulb.mesh = sphere
		bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(bulb)
		bulb.global_position = at
		_bulbs.append(mat)
		_bulb_nodes.append(bulb)
		add_child(halo(LAMP_COLOR, HALO_SIZE, 0.9))
		get_child(get_child_count() - 1).global_position = at
	_build_street()
	_poll = 0.0
	_read_phase()
	_level = _want
	_wet = _wet_want
	RenderingServer.global_shader_parameter_set(&"wet", _wet)
	_write()


func _process(delta: float) -> void:
	_poll -= delta
	if _poll <= 0.0:
		_poll = POLL_SECONDS
		_read_phase()
		_place_street()
	if not is_equal_approx(_wet, _wet_want):
		_wet = move_toward(_wet, _wet_want, delta / (FADE_SECONDS * 3.0))
		RenderingServer.global_shader_parameter_set(&"wet", _wet)
	if is_equal_approx(_level, _want):
		return
	_level = move_toward(_level, _want, delta / FADE_SECONDS)
	_write()


func _build_street() -> void:
	var rnl: Object = get_parent().get("rnl_world")
	if rnl == null:
		return
	_street_heads = rnl.get("lamp_heads")
	_street_glass.assign(rnl.get("lamp_glass"))
	for i in mini(STREET_POOL, _street_heads.size()):
		var l := OmniLight3D.new()
		l.name = "StreetLamp%d" % i
		l.light_color = LAMP_COLOR
		l.omni_range = STREET_RANGE
		l.omni_attenuation = 1.8
		l.shadow_enabled = false
		l.light_energy = 0.0
		l.visible = false
		add_child(l)
		_street_lights.append(l)
		var h := halo(LAMP_COLOR, 1.1, 0.8)
		h.visible = false
		add_child(h)
		_street_halos.append(h)


## The pool moves to the lanterns nearest the camera (on the phase poll; a phase lasts minutes).
func _place_street() -> void:
	if _street_lights.is_empty() or _level <= 0.001:
		return
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return
	var at := cam.global_position
	var order: Array = []
	for i in _street_heads.size():
		order.append([at.distance_squared_to(_street_heads[i]), i])
	order.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for k in _street_lights.size():
		var p := _street_heads[int(order[k][1])]
		_street_lights[k].global_position = p
		_street_halos[k].global_position = p


func _read_phase() -> void:
	var w: Object = get_parent().get("_world")
	if w == null:
		return
	var p := int(w.call("phase"))
	_want = 1.0 if p == WorldStateScript.Phase.NIGHT \
		else DUSK_LEVEL if p == WorldStateScript.Phase.DUSK else 0.0
	var wx := int(w.call("weather"))
	_wet_want = 1.0 if wx == WorldStateScript.Weather.RAIN or wx == WorldStateScript.Weather.STORM \
		else 0.0


## Lit at `level` (0 day, 1 full night), now. For renders and tests.
func set_level(level: float) -> void:
	_want = level
	_level = level
	_read_wet_now()
	_write()


func _read_wet_now() -> void:
	var w: Object = get_parent().get("_world") if get_parent() != null else null
	if w == null:
		return
	var wx := int(w.call("weather"))
	_wet_want = 1.0 if wx == WorldStateScript.Weather.RAIN or wx == WorldStateScript.Weather.STORM \
		else 0.0
	_wet = _wet_want
	RenderingServer.global_shader_parameter_set(&"wet", _wet)


## A soft billboard disc that glows with the night_glow global (shaders/halo.gdshader).
static func halo(colour: Color, size: float, strength: float) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := ShaderMaterial.new()
	m.shader = HaloShader
	m.set_shader_parameter(&"tint", colour)
	m.set_shader_parameter(&"strength", strength)
	q.material = m
	var mi := MeshInstance3D.new()
	mi.name = "Halo"
	mi.mesh = q
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _write() -> void:
	# The windows painted into every house and every lamp's halo read this.
	RenderingServer.global_shader_parameter_set(&"night_glow", _level)
	for l in _lamps:
		l.light_energy = LAMP_ENERGY * _level
		l.visible = _level > 0.001
	for b in _bulb_nodes:
		b.visible = _level > 0.02
	for m in _street_glass:
		m.set_shader_parameter(&"emission_energy", GLASS_EMISSION * _level)
	for l in _street_lights:
		l.light_energy = STREET_ENERGY * _level
		l.visible = _level > 0.001
	for h in _street_halos:
		h.visible = _level > 0.02
	_place_street()
	for m in _bulbs:
		m.emission_energy_multiplier = BULB_EMISSION * _level
		m.albedo_color = Color(0.55, 0.5, 0.45).lerp(Color(1.0, 0.9, 0.7), _level)
