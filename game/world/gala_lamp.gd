extends Node3D
## A WARM LAMP (systems/decor.gd GIFTS, world/gala_box.gd): the jar you did not hand back, on a turned foot by your
## house, under Lady Lampshade's shade. By day it is a lamp. At night it is her color. When the factory is dead
## the color has gone home, and there is a clean jar under it.

const GameProps := preload("res://world/game_props.gd")
const Box := preload("res://world/gala_box.gd")
const LayersScript := preload("res://world/collision_layers.gd")

var hue := Color("ff6fb0")
var empty := false
var _jar: Node3D
var _shade: Node3D
var _light: OmniLight3D
var _k := -1.0
var _wait := 0.0
var _ranch: Node


static func glow(phase: int, gone: bool) -> float:
	return 0.0 if gone else [0.35, 0.12, 0.7, 1.0][clampi(phase, 0, 3)]


func _ready() -> void:
	_ranch = get_parent()
	while _ranch != null and not _ranch.has_method("get_story"):
		_ranch = _ranch.get_parent()
	var story: Object = _ranch.call("get_story") if _ranch != null else null
	if story != null:
		hue = Color(str(story.call("get_var", "gala_hue", "ff6fb0")))
	add_child(GameProps.make(&"ga_lampstand"))
	_jar = GameProps.make(&"ga_jar")
	add_child(_jar)
	_jar.position.y = 0.56
	_jar.scale = Vector3.ONE * 1.3
	_shade = GameProps.make(&"ga_shade")
	add_child(_shade)
	_shade.position.y = 0.86
	_shade.scale = Vector3.ONE * 1.25
	Box.light_shade(_shade, hue, 0.0)
	_light = OmniLight3D.new()
	_light.light_color = hue
	_light.omni_range = 6.0
	_light.shadow_enabled = false
	add_child(_light)
	_light.position.y = 1.1
	var b := StaticBody3D.new()
	b.collision_layer = LayersScript.PROPS
	b.collision_mask = 0
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = 0.45
	cy.height = 1.5
	cs.shape = cy
	cs.position.y = 0.75
	b.add_child(cs)
	add_child(b)
	_look()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = 1.0
		_look()


func _look() -> void:
	var story: Object = _ranch.call("get_story") if _ranch != null else null
	empty = story != null and bool(story.call("has_flag", "heist_end"))
	var world: Object = _ranch.get("_world") if _ranch != null else null
	var k := glow(int(world.call("phase")) if world != null else 1, empty)
	if is_equal_approx(k, _k):
		return
	_k = k
	GameProps.tint(_jar, Color("e9e6ee") if empty else hue, k)
	_light.visible = k > 0.05
	_light.light_energy = 1.0 * k
	for mi: MeshInstance3D in _shade.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i) as ShaderMaterial
			if m != null:
				m.set_shader_parameter(&"emission_energy", 0.45 * k)
