extends Node3D
## SNOW IN THE VALLEY FOR A DAY (docs/AREA_CLOUDSDALE.md), because somepony made it: it comes down in the very
## flakes she pressed (world/cloud_stations.gd), lies on whatever faces up (gray.gdshaderinc `snowed`), and
## is gone by the next dawn.

const FeelScript := preload("res://world/cloud_feel.gd")
const FILL := 55.0
const MELT := 14.0

var shift: Node3D
var ranch: Node3D
var player: CharacterBody3D
var deep := 0.0
var _written := 0.0
var _falls: Array[GPUParticles3D] = []
var _made_for := -1
## A probe's word for it: -1 the clock's.
var force := -1.0


func setup(shift_: Node3D, ranch_: Node3D, player_: CharacterBody3D) -> void:
	name = "SnowDay"
	shift = shift_
	ranch = ranch_
	player = player_


var _on := false
func tick() -> void:
	var w: Object = ranch.get("_world")
	_on = w != null and bool(w.call("snowing"))


func _process(delta: float) -> void:
	var want := 1.0 if _on else 0.0
	if force >= 0.0:
		deep = force
	else:
		deep = move_toward(deep, want, delta / (FILL if want > deep else MELT))
	if deep <= 0.0 and _written <= 0.0:
		return
	var out := not bool((shift.get("city") as Object).get("inside")) and not (ranch.has_method("in_factory") and bool(ranch.call("in_factory")))
	var roofed := _roofed()
	var k := deep if out else 0.0
	if absf(k - _written) > 0.002 or k == 0.0:
		_written = k
		RenderingServer.global_shader_parameter_set(&"snow_on", k)
	var rig: Object = ranch.get("sky_rig")
	if rig != null:
		rig.call("set_snow", smoothstep(0.0, 0.35, k))
	if _on or force > 0.0:
		_falling()
	var cam := get_viewport().get_camera_3d()
	for i in _falls.size():
		var f := _falls[i]
		f.emitting = (_on or force > 0.0) and out and not roofed
		f.visible = out and not roofed
		if cam != null:
			var ahead := -cam.global_basis.z
			f.global_position = cam.global_position + Vector3(ahead.x, 0, ahead.z).normalized() * 7.0 + Vector3(0, 8.5, 0)
	if deep <= 0.0:
		for f in _falls:
			f.queue_free()
		_falls.clear()


var _roof_t := 0.0
var _roof := false
func _roofed() -> bool:
	_roof_t -= get_process_delta_time()
	if _roof_t <= 0.0:
		_roof_t = 0.3
		var from := player.global_position + Vector3(0, 1.8, 0)
		var q := PhysicsRayQueryParameters3D.create(from, from + Vector3(0, 9, 0), 2)
		_roof = not get_world_3d().direct_space_state.intersect_ray(q).is_empty()
	return _roof


## How far out on its arms each of a flake's stamps put its barbs.
static func arms_of(id: String) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for s in id.split("-", false):
		var k := int(s.substr(0, 1))
		var b := int(s.substr(1, 1))
		out.append(0.16 + 0.27 * b + 0.045 * k)
	return out


func _falling() -> void:
	if not _falls.is_empty():
		return
	var ids: Array = (shift.call("val", "cloud_flakes", []) as Array).slice(-3)
	while ids.size() < 3:
		ids.append(["10-31-22", "00-21-42", "11-32"][ids.size()])
	for i in 3:
		var p := GPUParticles3D.new()
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = Vector3(15, 1.0, 15)
		pm.direction = Vector3.DOWN
		pm.spread = 12.0
		pm.initial_velocity_min = 1.0
		pm.initial_velocity_max = 1.7
		pm.gravity = Vector3.ZERO
		pm.angle_min = -180.0
		pm.angle_max = 180.0
		pm.angular_velocity_min = -50.0
		pm.angular_velocity_max = 50.0
		pm.scale_min = 0.55
		pm.scale_max = 1.25
		pm.turbulence_enabled = true
		pm.turbulence_noise_strength = 0.35
		pm.turbulence_noise_scale = 4.0
		pm.turbulence_influence_min = 0.03
		pm.turbulence_influence_max = 0.08
		p.process_material = pm
		p.amount = 260
		p.lifetime = 8.5
		p.preprocess = 0.0
		p.local_coords = false
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.visibility_aabb = AABB(Vector3(-20, -16, -20), Vector3(40, 20, 40))
		var q := QuadMesh.new()
		q.size = Vector2(0.15, 0.15)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.albedo_texture = FeelScript.flake_dot(arms_of(ids[i]))
		m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		m.distance_fade_min_distance = 0.4
		m.distance_fade_max_distance = 1.4
		q.material = m
		p.draw_pass_1 = q
		add_child(p)
		_falls.append(p)


func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set(&"snow_on", 0.0)
