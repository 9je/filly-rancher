class_name TrustRing
extends MeshInstance3D
## THE TRUST RING (docs/CORE_LOOP.md, "Win over"): a ring on the ground round her hooves that
## fills as she comes to trust you. A picture, not a number: no text anywhere on it.
##
##   the track    a soft pale band: how far there is to go
##   the fill     her temperament's colour (TrustRules.color_for), clockwise from the side
##                nearest the camera's view, with a bright head where it has got to
##   alarm        the whole ring warms to red and shivers as she gets nervous; past it she bolts
##   locked       a sleepy pony by day: the track only, dimmed and blue
##   full         a flash and a ring of light spreading out (burst())
##
## DRAWN ON THE GROUND, ABOVE IT, NEVER IN IT. The quad lies on the ground's own normal under
## her, and the shader pulls every vertex RING_PULL metres toward the camera in view space, so
## grass, a bump or a slope under the ring never cuts through it and nothing z-fights; it is
## still hidden behind her legs, a fence or a tree, because the depth test stays on.

const RING_PULL := 0.35
const SHADER_CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, skip_vertex_transform, shadows_disabled, fog_disabled;

uniform vec4 fill_color : source_color = vec4(1.0, 0.84, 0.36, 1.0);
uniform float fill : hint_range(0.0, 1.0) = 0.0;
uniform float alarm : hint_range(0.0, 1.0) = 0.0;
uniform float locked : hint_range(0.0, 1.0) = 0.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform float start_angle = 0.0;
uniform float pull = 0.35;
uniform float time_s = 0.0;

varying vec2 v_uv;

void vertex() {
	v_uv = UV;
	vec4 view = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	view.xyz -= normalize(view.xyz) * pull;
	VERTEX = view.xyz;
	NORMAL = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float band(float r, float a, float b, float aa) {
	return smoothstep(a - aa, a + aa, r) * (1.0 - smoothstep(b - aa, b + aa, r));
}

void fragment() {
	vec2 p = (v_uv - 0.5) * 2.0;
	float r = length(p);
	float aa = max(fwidth(r) * 1.2, 0.004);
	// Angle clockwise from start_angle, 0..1.
	float ang = atan(p.x, -p.y) - start_angle;
	float t = fract(ang / 6.2831853);

	float track = band(r, 0.76, 0.95, aa);
	float rim = band(r, 0.715, 0.76, aa) + band(r, 0.95, 0.995, aa);
	float fill_band = band(r, 0.745, 0.965, aa);
	float filled = 1.0 - smoothstep(fill - 0.004, fill + 0.004, t);
	if (fill >= 0.999) { filled = 1.0; }
	// The head: a round bead where the fill has got to.
	vec2 head_dir = vec2(sin(fill * 6.2831853 + start_angle), -cos(fill * 6.2831853 + start_angle));
	float head = 1.0 - smoothstep(0.1 - aa, 0.1 + aa, length(p - head_dir * 0.855));
	head *= step(0.001, fill) * step(fill, 0.999);

	vec3 warm = mix(fill_color.rgb, vec3(1.0, 0.22, 0.16), alarm);
	float shiver = alarm * (0.5 + 0.5 * sin(time_s * 38.0));
	vec3 track_col = mix(vec3(1.0, 0.98, 0.94), vec3(1.0, 0.55, 0.5), alarm);
	track_col = mix(track_col, vec3(0.55, 0.6, 0.9), locked);
	vec3 col = track_col;
	float alpha = track * mix(0.62, 0.4, locked);
	alpha = max(alpha, rim * 0.7);
	col = mix(col, vec3(0.16, 0.10, 0.22), clamp(rim * (1.0 - track), 0.0, 1.0));
	float f = fill_band * filled * (1.0 - locked);
	col = mix(col, warm * (1.0 + 0.35 * flash), f);
	alpha = max(alpha, f * 0.96);
	// A thin light line along the middle of the fill, so it reads as lit, not painted.
	float sheen = band(r, 0.845, 0.87, aa) * f;
	col = mix(col, vec3(1.0), sheen * 0.45);
	col = mix(col, vec3(1.0, 0.98, 0.9), head);
	alpha = max(alpha, head);
	// The faintest wash inside, her colour, so the ring reads as hers from far off.
	float inner = (1.0 - smoothstep(0.0, 0.78, r)) * 0.10 * fill * (1.0 - locked);
	col = mix(col, warm, inner / max(alpha + inner, 0.001));
	alpha = max(alpha, inner);
	alpha *= (1.0 - 0.35 * shiver);
	alpha = clamp(alpha + flash * track * 0.4, 0.0, 1.0);
	ALBEDO = col;
	ALPHA = alpha * fade;
}
"""

static var _shader: Shader = null

var _mat: ShaderMaterial
var _radius := 1.2
var _time := 0.0
var _burst: MeshInstance3D = null


func _init() -> void:
	name = "TrustRing"
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var quad := PlaneMesh.new()
	quad.size = Vector2(2.0, 2.0)
	mesh = quad
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER_CODE
	_mat = ShaderMaterial.new()
	_mat.shader = _shader
	_mat.set_shader_parameter(&"pull", RING_PULL)
	material_override = _mat
	visible = false


func _process(delta: float) -> void:
	_time += delta
	_mat.set_shader_parameter(&"time_s", _time)


## Show the ring round `pony` (who stands on `ground_normal`) at `fill`, in `color`.
func show_on(pony: Node3D, fill_amount: float, color: Color, alarm_amount: float,
		is_locked: bool, ground_normal: Vector3 = Vector3.UP) -> void:
	visible = true
	var scale_y := 1.0
	var vis := pony.get_node_or_null(^"Visuals") as Node3D
	if vis != null:
		scale_y = clampf(absf(vis.scale.x), 0.6, 1.3)
	_radius = 1.25 * scale_y
	place(pony.global_position, ground_normal)
	set_fill(fill_amount, color, alarm_amount, is_locked)


## Lay the ring flat on the ground at `at`.
func place(at: Vector3, ground_normal: Vector3 = Vector3.UP, radius: float = -1.0) -> void:
	if radius > 0.0:
		_radius = radius
	var up := ground_normal.normalized() if ground_normal.length_squared() > 0.01 else Vector3.UP
	var fwd := Vector3.FORWARD
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam != null:
		# The fill starts on the side nearest the camera, so the first of it is in view.
		fwd = cam.global_position - at
	fwd = (fwd - up * fwd.dot(up))
	if fwd.length_squared() < 0.001:
		fwd = Vector3.FORWARD
	fwd = fwd.normalized()
	var right := up.cross(fwd).normalized()
	var basis := Basis(right, up, right.cross(up))
	global_transform = Transform3D(basis.scaled(Vector3(_radius, 1.0, _radius)), at + up * 0.04)
	# Start the fill at the near side (local +Z points at the camera; the shader's 0 is -Y in UV,
	# which is local -Z), so turn it half round.
	_mat.set_shader_parameter(&"start_angle", PI)


func set_fill(fill_amount: float, color: Color, alarm_amount: float, is_locked: bool) -> void:
	_mat.set_shader_parameter(&"fill", clampf(fill_amount, 0.0, 1.0))
	_mat.set_shader_parameter(&"fill_color", color)
	_mat.set_shader_parameter(&"alarm", clampf(alarm_amount, 0.0, 1.0))
	_mat.set_shader_parameter(&"locked", 1.0 if is_locked else 0.0)
	_mat.set_shader_parameter(&"fade", 1.0)


func hide_ring() -> void:
	visible = false


## THE CATCH: the ring flashes white-hot and a copy of it spreads out and fades. Short: the
## catch is a beat, not a cutscene (owner: "no full-screen animation for commons").
func burst(color: Color) -> void:
	if not is_inside_tree():
		return
	var copy := MeshInstance3D.new()
	copy.mesh = mesh
	copy.top_level = true
	copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter(&"pull", RING_PULL)
	m.set_shader_parameter(&"fill", 1.0)
	m.set_shader_parameter(&"fill_color", color)
	m.set_shader_parameter(&"flash", 1.0)
	copy.material_override = m
	get_parent().add_child(copy)
	copy.global_transform = global_transform
	var start := global_transform
	var tw := copy.create_tween()
	tw.tween_method(func(t: float) -> void:
		if not is_instance_valid(copy):
			return
		var s := 1.0 + 0.9 * t
		copy.global_transform = Transform3D(start.basis.scaled(Vector3(s, 1.0, s)), start.origin)
		m.set_shader_parameter(&"fade", 1.0 - t), 0.0, 1.0, 0.55) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(copy.queue_free)
	_mat.set_shader_parameter(&"flash", 1.0)
	var tw2 := create_tween()
	tw2.tween_method(func(v: float) -> void: _mat.set_shader_parameter(&"fade", v), 1.0, 0.0, 0.45)
	tw2.tween_callback(func() -> void:
		visible = false
		_mat.set_shader_parameter(&"flash", 0.0)
		_mat.set_shader_parameter(&"fade", 1.0))
