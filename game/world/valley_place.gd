extends Node3D
## ONE OF THE PLACES BETWEEN THE PLACES (world/valley_places.gd): what they all need.

const GameProps := preload("res://world/game_props.gd")
const BarkScript := preload("res://ui/bark.gd")
const GroundCueScript := preload("res://world/ground_cue.gd")
const Apple := preload("res://world/appleloosa.gd")
const MenuStyleScript := preload("res://ui/menu_style.gd")
const CAPTION := 1.5

var ranch: Node3D
var player: CharacterBody3D
var ground_fn: Callable
var world: Node3D
var phase := 1
var day := 0
## You are within sight of what moves here.
var near := false
## E is its own till it lets go.
var busy := false


## [callable], one a frame.
func pieces() -> Array[Callable]:
	return []


## The middle, for how near you are.
func mid() -> Vector2:
	return Vector2.ZERO


func offer(_p: Vector3) -> String:
	return ""


func use() -> bool:
	return false


func hours() -> void:
	pass


func new_day() -> void:
	pass


## Let go of her, whatever it was in the middle of.
func stop() -> void:
	pass


func g(x: float, z: float) -> Vector3:
	return Vector3(x, float(ground_fn.call(x, z)), z)


func far(x: float, z: float) -> float:
	return Vector2(player.global_position.x - x, player.global_position.z - z).length()


func put(id: StringName, at: Vector3, yaw := 0.0, hard := true, s := 1.0) -> Node3D:
	var n := GameProps.make(id)
	add_child(n)
	n.position = at
	n.rotation.y = yaw
	n.scale = Vector3.ONE * s
	if hard:
		Apple.solid(n, CollisionLayers.PROPS)
	else:
		var hit := n.find_child("Hit", true, false) as Node3D
		if hit != null:
			hit.hide()
	return n


## The hill as it is drawn (it is a thing that stands there, not the ground).
func _on_hill(x: float, z: float) -> Vector3:
	var p := g(x, z)
	if world == null or not is_inside_tree():
		return p
	# (The hills round the valley are solid to the lens only: world/valley_frame.gd RimLensStop. Trees are, too: past them.)
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 40, 0), p, CollisionLayers.CANOPY)
	var past: Array[RID] = []
	for i in 6:
		q.exclude = past
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			break
		if String((hit.collider as Node).name).begins_with("RimLensStop"):
			return Vector3(x, maxf(hit.position.y, p.y), z)
		past.append(hit.rid)
	return p


## Not drawn from across the valley.
static func small(n: Node3D, reach := 70.0) -> Node3D:
	for m: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false):
		m.visibility_range_end = reach
	return n


func story(key: String, or_else: Variant = null) -> Variant:
	var s: Object = ranch.call("get_story")
	return s.call("get_var", "valley_" + key, or_else) if s != null else or_else


func keep(key: String, v: Variant) -> void:
	var s: Object = ranch.call("get_story")
	if s != null:
		s.call("set_var", "valley_" + key, v)


func sent(id: StringName) -> bool:
	return (ranch.call("_not_in_the_wild") as Array).has(id)


func say(over: Node3D, text: String, secs := 2.6, up := 0.0) -> void:
	if not is_instance_valid(over):
		return
	# (One line at a time over anypony: the new one takes the old one's place.)
	var was: Variant = over.get_meta(&"valley_line") if over.has_meta(&"valley_line") else null
	if is_instance_valid(was):
		(was as Node).queue_free()
	var h := Node3D.new()
	over.add_child(h)
	over.set_meta(&"valley_line", h)
	h.position.y = up
	var l := BarkScript.pop(h, text, secs)
	if l != null:
		# (Half as big again as a word in passing: here it is the thing you came for.)
		l.pixel_size *= CAPTION
		l.outline_size = 30
	var tw := h.create_tween()
	tw.tween_interval(secs + 2.0)
	tw.tween_callback(h.queue_free)


## In the valley's own light, like every prop.
static func paint(c: Color, called: String, pic: Texture2D = null) -> Material:
	var src := StandardMaterial3D.new()
	src.resource_name = called
	src.albedo_color = c
	src.albedo_texture = pic
	if not ToonStyler.shading_enabled:
		return src
	var m := ToonStyler.to_toon(src, ToonStyler.PRESETS[&"prop"])
	m.next_pass = null
	return m


var _paper: CanvasLayer
var _big: Label
var _small: Label
## In the middle of the picture, as big as a count wants to be: it jumps in and is gone (world/gorge_race.gd counts like this).
func big(text: String, secs := 0.7) -> void:
	_on_top()
	_big.text = text
	_big.modulate.a = 1.0
	_big.pivot_offset = _big.size * 0.5
	_big.scale = Vector2.ONE * 1.7
	var tw := _big.create_tween()
	tw.tween_property(_big, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(maxf(0.05, secs - 0.44))
	tw.tween_property(_big, "modulate:a", 0.0, 0.22)


## Small, at the top, till it is told "".
func top_line(text: String) -> void:
	if text == "" and _small == null:
		return
	_on_top()
	_small.text = text


func _on_top() -> void:
	if _paper != null:
		return
	_paper = CanvasLayer.new()
	_paper.layer = 6
	add_child(_paper)
	_big = _label(210, 0.5)
	_small = _label(50, 0.115)


func _label(size: int, down: float) -> Label:
	var l := Label.new()
	l.add_theme_font_override(&"font", MenuStyleScript.title_font())
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_outline_color", Color(0.20, 0.16, 0.26))
	l.add_theme_constant_override(&"outline_size", size / 4)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.anchor_right = 1.0
	l.anchor_top = down
	l.anchor_bottom = down
	l.offset_top = -size
	l.offset_bottom = size
	_paper.add_child(l)
	return l


func snd(file: String, at: Vector3, db := 0.0, pitch := 1.0) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = load("res://assets/audio/scenes/%s.wav" % file)
	p.volume_db = db
	p.pitch_scale = pitch
	p.unit_size = 9.0
	p.max_distance = 60.0
	if AudioServer.get_bus_index(&"Effects") >= 0:
		p.bus = &"Effects"
	add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)
	p.play()


## A handful of small pictures that come out of `at` and are gone: hearts, dust, snow, drops.
func burst(pic: StringName, at: Vector3, color: Color, n: int, wide := 1.0, up := 1.0, secs := 0.9, size := 0.4) -> void:
	for i in n:
		var s := Sprite3D.new()
		s.texture = GroundCueScript.picture(pic)
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.shaded = false
		s.modulate = color
		s.pixel_size = size * randf_range(0.7, 1.25) / float(GroundCueScript.SIZE)
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(s)
		s.global_position = at
		var a := randf() * TAU
		var r := sqrt(randf()) * wide
		var to := at + Vector3(cos(a) * r, up * randf_range(0.4, 1.1), sin(a) * r)
		var tw := s.create_tween().set_parallel()
		tw.tween_property(s, "global_position", to, secs).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(s, "modulate:a", 0.0, secs * 0.5).set_delay(secs * 0.5)
		tw.chain().tween_callback(s.queue_free)


## Lettering on a board, `size` meters a line.
func letters(on: Node3D, text: String, at: Vector3, size: float, color := Color(0.24, 0.13, 0.10), tilt := 0.0, lean := 0.0, wide := 0.0) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = 64
	l.pixel_size = size / 64.0
	# (No wider than the board it is on: every notice in the valley ran over its edges, 2026-12-31.)
	if wide > 0.0:
		var theme := ThemeDB.get_project_theme()
		var font: Font = theme.default_font if theme != null and theme.default_font != null else ThemeDB.fallback_font
		var long := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, 64).x
		l.pixel_size = minf(l.pixel_size, wide / maxf(long, 1.0))
	l.outline_size = 0
	l.modulate = color
	l.shaded = false
	l.double_sided = false
	l.line_spacing = -8.0
	l.position = at
	l.rotation = Vector3(lean, 0, tilt)
	l.visibility_range_end = 45.0
	on.add_child(l)
	return l


## Flat stones from `pts[0]` on, one draw for all of them.
func stones(pts: Array[Vector2], apart := 1.7) -> void:
	var src := GameProps.make(&"vp_stone")
	var mi := src.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var at: Array[Vector2] = []
	var left := 0.0
	for i in pts.size() - 1:
		var d := pts[i].distance_to(pts[i + 1])
		while left < d:
			at.append(pts[i].lerp(pts[i + 1], left / d))
			left += apart
		left -= d
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mi.mesh
	mm.instance_count = at.size()
	for i in at.size():
		var p := at[i] + Vector2(sin(i * 2.4), cos(i * 3.1)) * 0.22
		var e := 0.4
		var up := Vector3(g(p.x - e, p.y).y - g(p.x + e, p.y).y, 2.0 * e, g(p.x, p.y - e).y - g(p.x, p.y + e).y).normalized()
		var b := Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, i * 1.9)
		mm.set_instance_transform(i, Transform3D(b * (0.8 + 0.25 * absf(sin(i * 5.3))), g(p.x, p.y)))
	var m := MultiMeshInstance3D.new()
	m.multimesh = mm
	m.material_override = mi.get_active_material(0)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	src.free()


## The lens steps aside to show it (world/show_finds.gd), if it is free to.
func show_it(at: Vector3, secs: float, back: float, high: float, toward := 0.3) -> void:
	var odd: Variant = ranch.call("odd_things") if ranch.has_method("odd_things") else null
	if odd != null and odd.get("finds") != null:
		(odd.get("finds") as Object).call("view", at, secs, back, high, toward)


## The same, from around `at`: the first place `back` off that sees all of `sees`, near `first` (a way on the ground) if it can.
func show_from(at: Vector3, sees: Array[Vector3], secs: float, back: float, high: float, first: float) -> void:
	var odd: Variant = ranch.call("odd_things") if ranch.has_method("odd_things") else null
	if odd == null or odd.get("finds") == null:
		return
	var from: Array[Vector3] = []
	for d: float in [1.0, 0.75]:
		for up: float in [0.0, 1.4]:
			for a: float in [0.0, 0.3, -0.3, 0.6, -0.6, 0.9, -0.9]:
				from.append(at + Vector3(sin(first + a) * back * d, high + up, cos(first + a) * back * d))
	if not (odd.get("finds") as Object).call("view_from", from, at, sees, secs):
		show_it(at, secs, back, high)


func rig() -> Object:
	var hunt: Variant = ranch.get("hunt")
	return hunt.encounters.get("rig") if hunt != null and hunt.encounters != null else null
