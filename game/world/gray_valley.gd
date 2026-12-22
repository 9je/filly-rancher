extends Node
## THE STEWARD'S ROUTE (docs/REVEAL.md): sit down to tea with the Mayor, and every pony you send after
## that pays many times over, and takes a patch of the valley's color with her. The richer you are, the
## grayer it is; nothing on screen says so. Ponies keep theirs, so in the end they are the only color
## there is to be had. shaders/gray.gdshaderinc draws it.
##
## In the story: var gray_sent, how many since you sat down.

const ROUTE := "reveal_route"
const SENT := "gray_sent"
## Her share, by rarity, on top of the ordinary price.
const SHARE: Array[int] = [220, 420, 800, 1500]
## So many ponies take about two thirds of it.
const SPAN := 11.0
const RIDGE_GRAY := Color(0.40, 0.41, 0.43)
const SPREAD_SECONDS := 4.5

var ranch: Node
var shown := 0.0
var _tween: Tween
## Plain materials (gates, signs, pen timber) that no toon shader draws: material -> [its own color,
## where it stands in the order of going, painted by its corners]. Rebuilt on every send, so new building is caught.
var _plain := {}


func setup(ranch_: Node) -> void:
	name = "GrayValley"
	ranch = ranch_
	if want() > 0.0:
		_find_plain()
	_show(want())


func _story() -> Object:
	var gs: Object = ranch.get("_game_state")
	return gs.get("story") if gs != null else null


func on() -> bool:
	return _story() != null and str(_story().call("get_var", ROUTE, "")) == "steward"


## How much of it is gone for so many sent: a lot at first, never quite all.
static func gone_for(n: int) -> float:
	return 0.0 if n <= 0 else clampf(0.10 + 0.88 * (1.0 - exp(-float(n) / SPAN)), 0.0, 0.98)


func want() -> float:
	return gone_for(int(_story().call("get_var", SENT, 0))) if on() else 0.0


## One more went up. Returns what she is worth to you now.
func sent(rarity: int) -> int:
	if not on():
		return 0
	_story().call("set_var", SENT, int(_story().call("get_var", SENT, 0)) + 1)
	return SHARE[clampi(rarity, 0, SHARE.size() - 1)]


## The color goes when you are out there to see it go, not behind the counter.
func tick() -> void:
	if absf(want() - shown) < 0.001 or _tween != null and _tween.is_running():
		return
	if shown == 0.0 and want() == 0.0 or not bool(ranch.call("scene_free")):
		return
	var going := want() > shown
	_find_plain()
	_tween = create_tween()
	_tween.tween_method(_show, shown, want(), SPREAD_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if going:
		SceneSound.play(ranch, &"color_drain", -4.0)


func _show(k: float) -> void:
	shown = k
	RenderingServer.global_shader_parameter_set(&"color_gone", k)
	for m: StandardMaterial3D in _plain:
		var own: Color = _plain[m][0]
		var at: float = _plain[m][1]
		if _plain[m][2]:
			# Painted corner by corner (the trees on the ridges): no tint grays that, so it is let go.
			m.vertex_color_use_as_albedo = k < at
			m.albedo_color = own if k < at else RIDGE_GRAY
		else:
			m.albedo_color = own.lerp(gray_of(own), smoothstep(at, at + 0.08, k) * 0.94)


static func gray_of(c: Color) -> Color:
	var v := c.get_luminance() * 0.72 + 0.05
	return Color(v * 0.97, v * 0.99, minf(v * 1.03, 1.0), c.a)


## Solid, painted in one color, and not on anypony: a picture can not be grayed by its color alone.
func _find_plain() -> void:
	for g: GeometryInstance3D in ranch.find_children("*", "GeometryInstance3D", true, false):
		if g.get_parent() is Skeleton3D or g.global_position.y < -60.0:
			continue
		var mats: Array[Material] = []
		if g.material_override != null:
			mats.append(g.material_override)
		elif g is MeshInstance3D and (g as MeshInstance3D).mesh != null:
			for i in (g as MeshInstance3D).mesh.get_surface_count():
				mats.append((g as MeshInstance3D).get_active_material(i))
		elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh != null \
				and (g as MultiMeshInstance3D).multimesh.mesh != null:
			var mesh := (g as MultiMeshInstance3D).multimesh.mesh
			for i in mesh.get_surface_count():
				mats.append(mesh.surface_get_material(i))
		for m in mats:
			var s := m as StandardMaterial3D
			if s == null or _plain.has(s) or s.albedo_texture != null or s.emission_enabled \
					or s.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				continue
			var p := g.global_position
			_plain[s] = [s.albedo_color, 0.1 + 0.6 * fposmod(sin(p.x * 0.7 + p.z * 1.3) * 43.7, 1.0), s.vertex_color_use_as_albedo]


func _exit_tree() -> void:
	for m: StandardMaterial3D in _plain:
		m.albedo_color = _plain[m][0]
		m.vertex_color_use_as_albedo = _plain[m][2]
	RenderingServer.global_shader_parameter_set(&"color_gone", 0.0)
