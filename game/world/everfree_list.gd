extends RefCounted
## FLUTTERSHY'S LIST (docs/AREA_DEPTH.md 1): every animal in the valley, drawn very small, each with a tick.
## Three have none. The sheet itself (a prop, `sheet()`), and the three of them on a scrap of it in the
## corner of the screen (`scrap()`), which stays there till they are all with you.
## The drawings: tools/textures/everfree_list.py.

const GameProps := preload("res://world/game_props.gd")
const DIR := "res://assets/ui/everfree/"
## The picture on the sheet: how large, where its foot is, and how far before the paper.
const WIDE := 0.8
const TALL := 0.98
const FOOT := 0.12
const FRONT := 0.024
const PAGE := Vector2(900, 1100)
## Where the three are drawn, and the empty box by each; and the bare place at the bottom.
const DRAWN: Array[Vector2] = [Vector2(165, 769), Vector2(450, 769), Vector2(735, 769)]
const BOX := Vector2(96, 84)
const YOU := Vector2(450, 992)
const FOAL := Vector2(690, 992)


static func at(px: Vector2, out := 0.0) -> Vector3:
	return Vector3((px.x / PAGE.x - 0.5) * WIDE, FOOT + (1.0 - px.y / PAGE.y) * TALL, FRONT + out)


static func _quad(tex: String, size: Vector2, clear: bool, tint := Color.WHITE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(DIR + tex + ".png")
	m.roughness = 1.0
	# Read in the shade of a wood and in a dark hall alike.
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = tint * Color(0.93, 0.92, 0.95)
	if clear:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.45
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## The sheet, standing on its rolled foot, facing +z; `done`: how many of the three are ticked.
static func sheet(done := 0) -> Node3D:
	var n := GameProps.make(&"ef_list")
	var page := _quad("page", Vector2(WIDE, TALL), false)
	page.name = "Page"
	n.add_child(page)
	page.position = Vector3(0, FOOT + TALL * 0.5, FRONT)
	for i in 3:
		var k := _quad("kit_%d" % i, Vector2.ONE * 210.0 / PAGE.x * WIDE, true)
		k.name = "Kit%d" % i
		n.add_child(k)
		k.position = at(DRAWN[i], 0.004)
		var t := _quad("tick", Vector2.ONE * 0.1, true)
		t.name = "Tick%d" % i
		n.add_child(t)
		t.position = at(DRAWN[i] + BOX, 0.008) + Vector3(0.012, 0.014, 0)
		t.visible = i < done
	return n


## One of the three gets her tick, or jumps to be looked at.
static func tick(on: Node3D, i: int) -> void:
	var t := on.get_node_or_null("Tick%d" % i) as Node3D
	if t == null:
		return
	t.visible = true
	t.scale = Vector3.ONE * 0.1
	t.create_tween().tween_property(t, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func jump(on: Node3D, i: int) -> void:
	var k := on.get_node_or_null("Kit%d" % i) as Node3D
	if k == null:
		return
	var tw := k.create_tween()
	tw.tween_property(k, "scale", Vector3.ONE * 1.4, 0.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(k, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


static func jump_drawn(on: Node3D, who: String) -> void:
	var k := on.get_node_or_null("Drawn_" + who) as Node3D
	if k != null:
		k.scale = Vector3.ONE * 0.05
		k.create_tween().tween_property(k, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Somepony drawn in at the bottom of it, in her own color: you, the first night; a foal, a later one.
static func draw_in(on: Node3D, who: String, coat: Color, ticked: bool) -> void:
	var where := FOAL if who == "foal" else YOU
	var k := _quad(who, Vector2.ONE * 0.165, true, coat)
	k.name = "Drawn_" + who
	on.add_child(k)
	k.position = at(where, 0.004)
	if ticked:
		tick_her(on, who)


static func tick_her(on: Node3D, who: String) -> void:
	var t := _quad("tick", Vector2.ONE * 0.1, true)
	on.add_child(t)
	t.position = at((FOAL if who == "foal" else YOU) + BOX, 0.008)
	t.scale = Vector3.ONE * 0.1
	t.create_tween().tween_property(t, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## THE CORNER OF THE SCREEN: a scrap of the same paper, a little crooked, the three on it.
class Scrap:
	extends Control
	const PX := 92.0
	const SIZE := Vector2(330, 118)
	var _kits: Array[Texture2D] = []
	var _tick: Texture2D
	var got: Array[bool] = [false, false, false]
	var _pop: Array[float] = [0.0, 0.0, 0.0]

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		for i in 3:
			_kits.append(load(DIR + "kit_%d.png" % i))
		_tick = load(DIR + "tick.png")
		custom_minimum_size = SIZE
		size = SIZE
		pivot_offset = SIZE * 0.5
		rotation = -0.035
		set_anchors_preset(Control.PRESET_TOP_RIGHT)
		offset_left = -SIZE.x - 26.0
		offset_right = -26.0
		offset_top = 22.0
		offset_bottom = 22.0 + SIZE.y

	func set_got(i: int, on: bool, show_it := true) -> void:
		if got[i] == on:
			return
		got[i] = on
		_pop[i] = 1.0 if show_it and on else 0.0
		queue_redraw()

	func _process(delta: float) -> void:
		var still := true
		for i in 3:
			if _pop[i] > 0.0:
				_pop[i] = maxf(0.0, _pop[i] - delta * 1.6)
				still = false
		if not still:
			queue_redraw()

	func _draw() -> void:
		var edge := PackedVector2Array([Vector2(4, 9), Vector2(70, 3), Vector2(160, 8), Vector2(250, 2), Vector2(326, 7), Vector2(322, 60),
			Vector2(328, 111), Vector2(240, 116), Vector2(150, 111), Vector2(64, 117), Vector2(2, 112), Vector2(7, 58)])
		var under := PackedVector2Array()
		for p in edge:
			under.append(p + Vector2(4, 6))
		draw_colored_polygon(under, Color(0.12, 0.06, 0.16, 0.35))
		draw_colored_polygon(edge, Color(0.992, 0.96, 0.87))
		edge.append(edge[0])
		draw_polyline(edge, Color(0.72, 0.58, 0.42), 2.0, true)
		for i in 3:
			var c := Vector2(56 + 106 * i, 57)
			var s := PX * (1.0 + 0.28 * sin(PI * _pop[i]))
			draw_texture_rect(_kits[i], Rect2(c - Vector2.ONE * s * 0.5, Vector2.ONE * s), false, Color(1, 1, 1, 1))
			if got[i]:
				var t := 50.0 * (1.0 + 0.9 * _pop[i])
				draw_texture_rect(_tick, Rect2(c + Vector2(32, 26) - Vector2.ONE * t * 0.5, Vector2.ONE * t), false)


static func scrap(on: Node) -> Scrap:
	var layer := CanvasLayer.new()
	layer.name = "WoodList"
	layer.layer = 4
	on.add_child(layer)
	var s := Scrap.new()
	layer.add_child(s)
	return s
