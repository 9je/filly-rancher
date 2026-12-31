extends MeshInstance3D
## WHAT RAINBOW DASH LEAVES BEHIND HER IN THE AIR, and you, for a while, out of Winsome Falls (world/place_falls.gd): six bands that
## hang where you galloped. One mesh, written over each frame; nothing at all while you walk.

const SECS := 90.0
const POINTS := 30
const APART := 0.34
## Under this she is not going fast enough for it.
const FAST := 4.4
const BANDS: Array[Color] = [Color(0.94, 0.27, 0.27), Color(0.98, 0.56, 0.20), Color(0.99, 0.86, 0.26), Color(0.39, 0.80, 0.33), Color(0.18, 0.62, 0.95), Color(0.52, 0.30, 0.80)]
const LOW := 0.34
const HIGH := 0.92

var player: CharacterBody3D
var left := SECS
## [where, how old] newest last.
var _way: Array[Vector3] = []
var _age: Array[float] = []
var _im := ImmediateMesh.new()
static var _mat: StandardMaterial3D


static func on(who: CharacterBody3D, into: Node3D) -> Node:
	for n: Node in into.get_children():
		if n.has_meta(&"rainbow_wake"):
			n.set("left", SECS)
			return n
	var w: Node3D = (load("res://world/rainbow_wake.gd") as GDScript).new()
	w.set("player", who)
	w.set_meta(&"rainbow_wake", true)
	into.add_child(w)
	return w


func _ready() -> void:
	name = "RainbowWake"
	top_level = true
	mesh = _im
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-2000, -500, -2000), Vector3(4000, 1000, 4000))
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat.vertex_color_use_as_albedo = true
		_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = _mat


func _process(delta: float) -> void:
	left -= delta
	if not is_instance_valid(player) or left <= 0.0 and _way.is_empty():
		queue_free()
		return
	var p := player.global_position
	# (Carried off to somewhere else, it does not stretch across the world.)
	if not _way.is_empty() and _way[-1].distance_to(p) > 6.0:
		_way.clear()
		_age.clear()
	var fast := Vector2(player.velocity.x, player.velocity.z).length() > FAST and left > 0.0
	if fast and (_way.is_empty() or _way[-1].distance_to(p) > APART):
		_way.append(p)
		_age.append(0.0)
	for i in _age.size():
		_age[i] += delta
	while not _age.is_empty() and (_age[0] > 1.15 or _way.size() > POINTS):
		_age.remove_at(0)
		_way.remove_at(0)
	_draw_it(p if fast else Vector3.INF)


func _draw_it(p: Vector3) -> void:
	_im.clear_surfaces()
	var pts := _way.duplicate()
	if p != Vector3.INF:
		pts.append(p)
	if pts.size() < 3:
		return
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var ka := 0.85 * i / float(pts.size() - 1)
		var kb := 0.85 * (i + 1) / float(pts.size() - 1)
		for k in BANDS.size():
			var h0 := lerpf(HIGH, LOW, k / 6.0)
			var h1 := lerpf(HIGH, LOW, (k + 1) / 6.0)
			var c := BANDS[k]
			for v: Array in [[a, h0, ka], [b, h0, kb], [b, h1, kb], [a, h0, ka], [b, h1, kb], [a, h1, ka]]:
				_im.surface_set_color(Color(c.r, c.g, c.b, v[2]))
				_im.surface_add_vertex((v[0] as Vector3) + Vector3(0, v[1], 0))
	_im.surface_end()
