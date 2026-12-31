extends Node3D
## PASSING (world/gala_story.gd): somepony does it, and then you do. Bow, chin up, left, right, laugh:
## the four movement keys and jump. A manner leaves the head of whoever shows it and flies to yours, and
## when it lands in the ring is when you do it. That is all there is on the screen.
##
## Done well, heads turn away. Badly, and the nearest turn to you, then more of them; when all of them
## have, `thrown` is said, and the story finds you a door. Nothing here is lost for good.

const Crowd := preload("res://world/gala_crowd.gd")

signal thrown
signal ended

const KEYS := {"up": &"move_forward", "down": &"move_back", "left": &"move_left", "right": &"move_right", "laugh": &"jump"}
const INKS := {"up": Color("ffc83d"), "down": Color("5aa9f2"), "left": Color("ff7fb4"), "right": Color("63cf8f"), "laugh": Color("ff9a4d")}
## How near is near enough, seconds.
const WINDOW := 0.27

var story: Node3D
var crowd: Node3D
var player: Node3D
var on := false
## The Steward's: nopony would dream of it. They copy you.
var free := false
var limit := 5
## {t, id, path: [[Node3D, when], ...], state: 0 to come, 1 done, -1 missed}
var notes: Array[Dictionary] = []
var heads := 0
var run := 0
var good := 0
var clock: Callable
var teach := 0
## Called with a note as you do it (the dance moves with it).
var on_good: Callable
var _shown := 0
var _stray := 0
var _flash := 0.0
var _bad := 0.0
var _layer: CanvasLayer
var _cues: Cues


func setup(story_: Node3D, crowd_: Node3D, player_: Node3D) -> void:
	name = "Manners"
	story = story_
	crowd = crowd_
	player = player_
	_layer = CanvasLayer.new()
	_layer.layer = 4
	add_child(_layer)
	_cues = Cues.new()
	_cues.m = self
	_cues.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cues.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_cues)
	_layer.visible = false


func begin(list: Array[Dictionary], clock_: Callable, keep_heads := false) -> void:
	notes = list
	clock = clock_
	on = true
	run = 0
	_shown = 0
	_stray = 0
	if not keep_heads:
		heads = 0
		crowd.call("stare", null)
	_layer.visible = true


func stop() -> void:
	on = false
	_layer.visible = false


func you() -> Node3D:
	return player.get_node(^"Visuals")


static func note(t: float, id: String, path: Array) -> Dictionary:
	return {"t": t, "id": id, "path": path, "state": 0, "told": 0}


## Left on the screen is left, whichever way she faces.
static func seen(n: Node3D, id: String) -> String:
	if id != "left" and id != "right":
		return id
	var cam := n.get_viewport().get_camera_3d()
	if cam == null:
		return id
	return id if cam.global_basis.x.dot(n.global_basis.x) >= 0.0 else ("right" if id == "left" else "left")


func _process(delta: float) -> void:
	_flash = maxf(0.0, _flash - delta * 3.0)
	_bad = maxf(0.0, _bad - delta * 2.0)
	if not on:
		return
	var t: float = clock.call()
	for n in notes:
		# Whoever has it now does it.
		while int(n.told) < (n.path as Array).size() and t >= float(n.path[n.told][1]):
			var who: Node3D = n.path[n.told][0]
			if t - float(n.path[n.told][1]) < 0.4 and is_instance_valid(who):
				Crowd.manner(who, seen(who, n.id), 0.62)
				if int(n.told) == 0:
					story.call("snd", "copy_" + String(n.id), who.global_position, -7.0, 12.0)
			n.told += 1
		if int(n.state) == 0 and t > float(n.t) + WINDOW:
			n.state = 1 if free else -1
			if not free:
				_miss()
				if not on:
					return
	for id: String in KEYS:
		if Input.is_action_just_pressed(KEYS[id]):
			_press(id, t)
			if not on:
				return
	if not notes.is_empty() and t > float(notes.back().t) + 0.7:
		stop()
		ended.emit()


func _press(id: String, t: float) -> void:
	var me := you()
	Crowd.manner(me, seen(me, id), 0.55)
	story.call("snd", "copy_" + id, me.global_position, 0.0, 12.0)
	if free:
		crowd.call("all", id, 0.8, 0.05, me.global_position)
	var best := {}
	for n in notes:
		if int(n.state) == 0 and absf(float(n.t) - t) < WINDOW and (best.is_empty() or absf(float(n.t) - t) < absf(float(best.t) - t)):
			best = n
	if best.is_empty():
		# A bow for nothing. Two are eccentric; three are noticed.
		_stray += 1
		if _stray >= 3 and not free:
			_stray = 0
			_miss()
		return
	if String(best.id) != id and not free:
		best.state = -1
		_miss()
		return
	best.state = 1
	good += 1
	run += 1
	_shown += 1
	_flash = 1.0
	if on_good.is_valid():
		on_good.call(best)
	if run % 4 == 0 and heads > 0:
		heads -= 1
		crowd.call("stare", me if heads > 0 else null, heads * 3)


func _miss() -> void:
	run = 0
	heads += 1
	_bad = 1.0
	crowd.call("stare", you(), heads * 3)
	story.call("snd", "hush" if heads < limit else "scratch", you().global_position, -2.0, 14.0)
	if heads >= limit:
		stop()
		thrown.emit()


## What is drawn: the ring over your head, what is on its way to it, and how many eyes are on you.
class Cues extends Control:
	const InputDeviceScript := preload("res://systems/input_device.gd")
	const MenuStyleScript := preload("res://ui/menu_style.gd")
	const PLUM := Color(0.27, 0.13, 0.34)
	const GOLD := Color("f6c64a")
	var m: Node3D

	func _ready() -> void:
		add_to_group(&"hud_corners")

	func _process(_delta: float) -> void:
		if is_visible_in_tree():
			queue_redraw()

	## Where the signs go by: no words there (ui/bark.gd; an arrow stood in "Is this fun? It might be.", film of 2026-12-31).
	func corner_rects() -> Array[Rect2]:
		var out: Array[Rect2] = []
		if m == null or not bool(m.get("on")) or not is_visible_in_tree():
			return out
		var u := size.y / 700.0
		var way := Rect2(_over(m.call("you")), Vector2.ZERO)
		if way.position.x < -900.0:
			return out
		for n: Dictionary in m.get("notes"):
			for step: Array in n.path:
				var p := _over(step[0]) if is_instance_valid(step[0]) else Vector2(-999, -999)
				if p.x > -900.0:
					way = way.expand(p)
		way = way.grow(35.0 * u)
		out.append(way.grow_side(SIDE_TOP, 46.0 * u))
		return out

	func _over(n: Node3D) -> Vector2:
		var cam := get_viewport().get_camera_3d()
		# (Over the hat, on you.)
		var p := n.global_position + Vector3(0, 2.75 if n == m.call("you") else 2.35, 0)
		if cam == null or cam.is_position_behind(p):
			return Vector2(-999, -999)
		return cam.unproject_position(p)

	func _draw() -> void:
		if m == null or not bool(m.get("on")):
			return
		var u := size.y / 700.0
		var home := _over(m.call("you"))
		var t: float = (m.get("clock") as Callable).call()
		var fl: float = m.get("_flash")
		var bad: float = m.get("_bad")
		if bad > 0.0:
			home.x += sin(bad * 30.0) * 7.0 * bad * u
		# The ring.
		draw_arc(home, 35.0 * u * (1.0 + 0.25 * fl), 0, TAU, 40, PLUM, 11.0 * u, true)
		draw_arc(home, 35.0 * u * (1.0 + 0.25 * fl), 0, TAU, 40, GOLD.lerp(Color.WHITE, fl) if bad <= 0.0 else GOLD.lerp(Color("d86a7a"), bad), 6.0 * u, true)
		for n: Dictionary in m.get("notes"):
			if int(n.state) == 1 and t > float(n.t) or t > float(n.t) + 0.5 or (n.path as Array).is_empty():
				continue
			var path: Array = n.path
			var from := float(path[0][1])
			if t < from:
				continue
			var at := home
			var k := 1.0
			for i in path.size():
				var t0 := float(path[i][1])
				var t1 := float(path[i + 1][1]) if i + 1 < path.size() else float(n.t)
				if t >= t0 and t < t1:
					k = clampf((t - t0) / maxf(t1 - t0, 0.01), 0.0, 1.0)
					# It rests with her a moment, then it goes.
					var go := smoothstep(0.25, 1.0, k)
					var a := _over(path[i][0])
					var b := _over(path[i + 1][0]) if i + 1 < path.size() else home
					at = a.lerp(b, go) + Vector2(0, -sin(PI * go) * 46.0 * u)
			var alpha := 1.0
			var r := 29.0 * u * minf(1.0, 0.4 + (t - from) * 5.0)
			if int(n.state) == -1:
				alpha = clampf(1.0 - (t - float(n.t)) * 2.4, 0.0, 1.0)
				at += Vector2(0, 90.0 * u * maxf(0.0, t - float(n.t)))
			sign_of(at, r, String(n.id), alpha)
			if int(m.get("_shown")) < int(m.get("teach")) and int(n.state) == 0:
				_key(at + Vector2(0, -r - 24.0 * u), String(n.id), u)
		var heads: int = m.get("heads")
		for i in heads:
			_eye(home + Vector2((i - (heads - 1) * 0.5) * 30.0 * u, -62.0 * u), 11.0 * u)

	func sign_of(at: Vector2, r: float, id: String, alpha: float) -> void:
		draw_circle(at, r * 1.14, Color(PLUM, alpha), true, -1.0, true)
		draw_circle(at, r, Color(INKS[id], alpha), true, -1.0, true)
		draw_arc(at, r * 0.84, PI * 1.1, PI * 1.6, 12, Color(1, 1, 1, 0.55 * alpha), r * 0.1, true)
		var white := Color(1, 1, 1, alpha)
		if id == "laugh":
			for s: float in [-1.0, 1.0]:
				draw_arc(at + Vector2(s * r * 0.36, -r * 0.08), r * 0.2, PI * 1.05, PI * 1.95, 10, white, r * 0.13, true)
			var pts := PackedVector2Array()
			for i in 13:
				pts.append(at + Vector2(cos(PI * i / 12.0) * r * 0.5, r * 0.16 + sin(PI * i / 12.0) * r * 0.42))
			draw_colored_polygon(pts, white)
			return
		var a: float = {"up": 0.0, "right": PI * 0.5, "down": PI, "left": -PI * 0.5}[id]
		var shape := PackedVector2Array()
		for p: Vector2 in [Vector2(0, -0.62), Vector2(0.56, 0.02), Vector2(0.22, 0.02), Vector2(0.22, 0.56), Vector2(-0.22, 0.56), Vector2(-0.22, 0.02), Vector2(-0.56, 0.02)]:
			shape.append(at + p.rotated(a) * r)
		draw_colored_polygon(shape, white)
		shape.append(shape[0])
		draw_polyline(shape, white, r * 0.1, true)

	func _key(at: Vector2, id: String, u: float) -> void:
		var text := letter(KEYS[id])
		if text == "":
			return
		var f := MenuStyleScript.title_font()
		var fs := int(24.0 * u)
		var w := maxf(f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 16.0 * u, 32.0 * u)
		var box := StyleBoxFlat.new()
		box.bg_color = Color(1, 0.98, 0.94)
		box.border_color = PLUM
		box.set_border_width_all(int(3.0 * u))
		box.set_corner_radius_all(int(8.0 * u))
		draw_style_box(box, Rect2(at - Vector2(w * 0.5, 17.0 * u), Vector2(w, 34.0 * u)))
		draw_string(f, at + Vector2(-w * 0.5, 8.0 * u), text, HORIZONTAL_ALIGNMENT_CENTER, w, fs, PLUM)

	static func letter(action: StringName) -> String:
		if InputDeviceScript._last != InputDeviceScript.Kind.KEYBOARD:
			return "A" if action == &"jump" else ""
		for e in InputMap.action_get_events(action):
			if e is InputEventKey:
				var k := e as InputEventKey
				return OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(k.physical_keycode) if k.physical_keycode != 0 and DisplayServer.get_name() != "headless" else k.keycode if k.keycode != 0 else k.physical_keycode)
		return ""

	func _eye(at: Vector2, r: float) -> void:
		var pts := PackedVector2Array()
		for i in 17:
			var a := TAU * i / 16.0
			pts.append(at + Vector2(cos(a) * r * 1.25, sin(a) * r * 0.85))
		draw_colored_polygon(pts, Color(1, 1, 1))
		draw_polyline(pts, PLUM, r * 0.28, true)
		draw_circle(at, r * 0.46, PLUM, true, -1.0, true)
