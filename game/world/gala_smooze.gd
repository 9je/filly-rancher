extends Node3D
## THE SMOOZE (world/gala_story.gd, the first evening you are asked back). "Make New Friends but Keep Discord" (S5E7), as its
## pictures show it: a lime green heap on a red carpet, a darker pool low down inside it, a pale edge; a small blue top hat
## and a red bow tie; it eats what shines, and grows. Somepony shuts it in a room out of the way, which is the room with all
## the gold in it: the door shines round its edges. Then it is a flood, with ponies stuck in it to the knees. What stills it
## in the end is somepony who is quiet with it (there Tree Hugger, here Moondancer knows why, and you do it). And Celestia
## has had the best gala in years: she asked for it.
## Ours: that it is you who puts it in there, the door you ride, the ponies on your back, and what it will not eat.
##
## Four parts, and none of them can end you: LEAD (it comes after the tray on your back; what else shines is nearer),
## SURF (left and right, over, under; catch who is stuck), ROCK (as it goes, so you go). Flag gala_smooze.

const GameProps := preload("res://world/game_props.gd")
const Bark := preload("res://ui/bark.gd")
const Folk := preload("res://world/gala_folk.gd")
const Crowd := preload("res://world/gala_crowd.gd")
const TrackScript := preload("res://world/vegas_track.gd")
const KeysScript := preload("res://world/vegas_keys.gd")

## The door nopony goes in by, in the front wall of the ballroom.
const DOOR := Vector2(-6.0, -6.05)
## Who has something on that shines, and where she stands.
const SHINY := [[0, -6.6, -27.0], [3, 3.6, -24.6], [7, -2.4, -18.4], [10, 5.4, -14.6], [1, -10.4, -19.0], [9, 0.8, -10.6]]
const CREEP := 3.7
const PAY := 25
## What there is on the way: [how far, which side, what, which guest]
const WAY := [
	[17.0, 0.0, "pony", 0], [28.0, -1.7, "pony", 3], [39.0, 1.7, "pony", 7], [51.0, 0.0, "table", -1], [63.0, -1.5, "pony", 10],
	[76.0, 0.0, "lamp", -1], [88.0, 1.7, "pony", 5], [100.0, 0.0, "armor", -1], [112.0, -1.6, "pony", 2], [124.0, 0.0, "table", -1],
	[136.0, 1.6, "pony", 8], [149.0, 0.0, "lamp", -1], [161.0, 0.0, "prince", -1],
]
const WARN := 1.45
const HUMP := 1.5
const G := 14.0
const LEAP := 5.6
const ROCKS := 6
const ROCK_LONG := 1.75
const SWAYS := [-1, 1, -1, 1, 1, -1, 1, -1, -1, 1]

signal over
var story: Node3D
var player: CharacterBody3D
var place: Node3D
## "", lead, surf, rock
var part := ""
var t := 0.0
var licks := 0
var bumps := 0
var eaten: Array[int] = []
## Who sits on you, from below: holders.
var riders: Array[Node3D] = []
var most := 0
var good := 0
var _set: Node3D
var _it: Node3D
var _face: Node3D
var _hat: Node3D
var _tray: Node3D
var _leaves: Array[Node3D] = []
var _glow: MeshInstance3D
var _p := Vector2.ZERO
var _size := 1.0
var _wait := 0.0
var _trail: MultiMeshInstance3D
var _drops := 0
var _track: TrackScript
var _sheets := {}
var _board: Node3D
var _things: Array[Dictionary] = []
var _keys: CanvasLayer
var _shown := &"-"
var m := 0.0
var lat := 0.0
var _vel := 0.0
var _up := 0.0
var _vy := 0.0
var _low := 0.0
var _speed := 0.0
var _sway: Array[float] = []
var _shake := 0.0
var _eye := Vector3.INF
var _aim := Vector3.ZERO
var _step := 0
var _held := 0.0
var _count := 0


func setup(story_: Node3D, player_: CharacterBody3D) -> void:
	name = "GalaSmooze"
	story = story_
	player = player_
	place = story.get("place")


func _at(x: float, z: float, up := 0.0) -> Vector3:
	return place.call("at", x, z, up)


# --- what it is made of ---------------------------------------------------------------------------------

static var _heap: ArrayMesh
static var _looks := {}
## A heap, one high: it stands on a skirt of itself.
static func heap() -> ArrayMesh:
	if _heap != null:
		return _heap
	const PROFILE := [[0.0, 0.98], [0.03, 0.96], [0.09, 0.80], [0.17, 0.66], [0.27, 0.59], [0.40, 0.55], [0.54, 0.50], [0.68, 0.43], [0.80, 0.35], [0.90, 0.24], [0.97, 0.12], [1.0, 0.0]]
	const N := 36
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in PROFILE.size():
		for k in N + 1:
			var a := TAU * k / N
			var fold := 1.0 + (0.10 * sin(a * 5.0 + 0.6) + 0.05 * sin(a * 9.0)) * (1.0 - float(PROFILE[i][0]))
			st.set_uv(Vector2(float(k) / N, PROFILE[i][0]))
			st.add_vertex(Vector3(cos(a) * PROFILE[i][1] * fold, PROFILE[i][0], sin(a) * PROFILE[i][1] * fold))
	for i in PROFILE.size() - 1:
		for k in N:
			var q := i * (N + 1) + k
			for v: int in [q, q + 1, q + N + 1, q + 1, q + N + 2, q + N + 1]:
				st.add_index(v)
	st.generate_normals()
	_heap = st.commit()
	return _heap


static func look(kind: String) -> Material:
	if _looks.has(kind):
		return _looks[kind]
	var out: Material
	match kind:
		"heap", "mound":
			var a := ShaderMaterial.new()
			a.shader = load("res://shaders/smooze.gdshader")
			if kind == "mound":
				a.set_shader_parameter(&"sway", 0.3)
			out = a
		"drop", "ink", "gold":
			var b := StandardMaterial3D.new()
			b.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			b.albedo_color = {"drop": Color("8edb20"), "ink": Color("1f5a26"), "gold": Color("ffdf6b")}[kind]
			out = b
		_:
			var c := StandardMaterial3D.new()
			c.albedo_color = Color(kind)
			out = ToonStyler.to_toon(c, ToonStyler.PRESETS[&"prop"])
	_looks[kind] = out
	return out


static func _mesh(on: Node3D, mesh: Mesh, kind: String, at_ := Vector3.ZERO, size := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = look(kind)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(mi)
	mi.position = at_
	mi.scale = size
	return mi


static func _turned(rows: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 20
	for i in rows.size() - 1:
		for k in N:
			for v: Array in [[i, k], [i, k + 1], [i + 1, k], [i, k + 1], [i + 1, k + 1], [i + 1, k]]:
				var a := TAU * float(v[1]) / N
				st.add_vertex(Vector3(cos(a) * float(rows[v[0]][0]), rows[v[0]][1], sin(a) * float(rows[v[0]][0])))
	st.generate_normals()
	return st.commit()


## Its hat: blue, a pale stripe, a little too small.
static func hat(on: Node3D) -> Node3D:
	var h := Node3D.new()
	h.name = "Hat"
	on.add_child(h)
	_mesh(h, _turned([[0.0, 0.0], [0.30, 0.0], [0.33, 0.02], [0.33, 0.05], [0.30, 0.07], [0.19, 0.07]]), "4f9be8")
	_mesh(h, _turned([[0.185, 0.06], [0.19, 0.17]]), "cfe9ff")
	_mesh(h, _turned([[0.19, 0.17], [0.215, 0.42], [0.20, 0.445], [0.0, 0.445]]), "4f9be8")
	return h


func _make_it() -> void:
	_it = Node3D.new()
	_set.add_child(_it)
	_mesh(_it, heap(), "heap")
	_face = Node3D.new()
	_it.add_child(_face)
	var ball := SphereMesh.new()
	ball.radial_segments = 14
	ball.rings = 8
	for s: float in [-1.0, 1.0]:
		_mesh(_face, ball, "ink", Vector3(0.15 * s, 0.76, -0.365), Vector3(0.055, 0.085, 0.03)).name = "Eye%d" % int(s)
	_mesh(_face, ball, "ink", Vector3(0, 0.62, -0.45), Vector3(0.17, 0.03, 0.04)).name = "Mouth"
	var bow := GameProps.make(&"ribbon_bow")
	_it.add_child(bow)
	bow.position = Vector3(0, 0.44, -0.56)
	bow.scale = Vector3.ONE * 0.42
	GameProps.tint(bow, Color("d8262e"))
	_hat = hat(_it)
	_hat.position = Vector3(0.10, 0.96, 0.0)
	_hat.rotation.z = -0.22


## Open, for as long as it takes.
func _gape(k: float) -> void:
	(_face.get_node(^"Mouth") as Node3D).scale = Vector3(0.17 + 0.12 * k, 0.03 + 0.26 * k, 0.05 + 0.05 * k)


func _show_it() -> void:
	_it.global_position = _at(_p.x, _p.y)
	_it.scale = Vector3.ONE * _size


# --- the room as it is that evening ---------------------------------------------------------------------

func stand() -> void:
	if _set != null:
		return
	_set = Node3D.new()
	add_child(_set)
	_make_it()
	_it.visible = false
	for s: float in [-1.0, 1.0]:
		var hinge := Node3D.new()
		_set.add_child(hinge)
		hinge.global_position = _at(DOOR.x + s * 1.42, DOOR.y)
		hinge.scale = Vector3(0.8, 0.62, 0.8)
		var leaf := GameProps.make(&"ga_leaf")
		hinge.add_child(leaf)
		leaf.rotation.y = 0.0 if s < 0.0 else PI
		_leaves.append(hinge)
	var q := QuadMesh.new()
	q.size = Vector2(2.7, 3.7)
	_glow = _mesh(_set, q, "gold")
	_glow.global_position = _at(DOOR.x, DOOR.y + 0.22, 1.9)
	_glow.rotation.y = PI
	for g: GeometryInstance3D in _set.find_children("*", "GeometryInstance3D", true, false):
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _open(k: float) -> void:
	# (Into the room: behind them is the wall.)
	_leaves[0].rotation.y = k * 1.9
	_leaves[1].rotation.y = -k * 1.9


func clear() -> void:
	part = ""
	riders.clear()
	_things.clear()
	_sheets.clear()
	_leaves.clear()
	_track = null
	_eye = Vector3.INF
	if _keys != null:
		_keys.queue_free()
	_keys = null
	if _set != null:
		_set.queue_free()
	_set = null
	_trail = null
	_board = null
	_tray = null
	for id: String in ["hall_ball", "ball_front", "hall_front", "front"]:
		place.call("open_door", id, 0.0)


func play() -> void:
	stand()
	eaten.clear()
	licks = 0
	bumps = 0
	most = 0
	await _announced()
	await _lead()
	await _shut_in()
	await _surf()
	await _spilled()
	await _rock()
	await _after()
	var pay := PAY * most
	clear()
	story.call("set_flag", "gala_smooze")
	if pay > 0:
		((story.get("ranch") as Node).get("_economy") as Object).call("grant", pay)
		story.call("hint", "+%d bits, from ponies you caught" % pay)


func _snd(path: String, at_: Vector3, db := 0.0, reach := 16.0, pitch := 1.0) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = load("res://assets/audio/scenes/%s" % path)
	p.volume_db = db
	p.unit_size = reach
	p.max_distance = reach * 8.0
	p.pitch_scale = pitch
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	add_child(p)
	p.global_position = at_
	p.finished.connect(p.queue_free)
	p.play()


func _burp(low := 0.6) -> void:
	_snd("improve/glug.wav", _it.global_position, 2.0, 18.0, low)
	var tw := Cinematic.cue(self)
	tw.tween_method(func(k: float) -> void:
		if is_instance_valid(_face):
			_gape(sin(PI * k)), 0.0, 1.0, 0.5)


func _splat(at_: Vector3, n: int, hard: float) -> void:
	var c := CPUParticles3D.new()
	c.emitting = false
	c.one_shot = true
	c.amount = n
	c.lifetime = 1.3
	c.explosiveness = 0.95
	c.direction = Vector3.UP
	c.spread = 62.0
	c.initial_velocity_min = hard * 0.4
	c.initial_velocity_max = hard
	c.gravity = Vector3(0, -13.0, 0)
	c.scale_amount_min = 0.5
	c.scale_amount_max = 1.7
	var ball := SphereMesh.new()
	ball.radius = 0.12
	ball.height = 0.24
	ball.radial_segments = 8
	ball.rings = 5
	c.mesh = ball
	c.material_override = look("drop")
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(c)
	c.global_position = at_
	c.emitting = true
	c.finished.connect(c.queue_free)


# --- it is announced ------------------------------------------------------------------------------------

func _guests() -> void:
	var crowd: Node3D = story.get("crowd")
	crowd.call("clear")
	for r: Array in SHINY:
		crowd.call("stand", r[0], r[1], r[2], Vector2(0.0, -22.0))
	for r: Array in [[2, 12.4, -10.0], [4, 13.0, -30.4], [5, -12.6, -31.0], [6, 11.4, -35.0], [8, -12.4, -9.4], [11, -9.0, -35.6]]:
		crowd.call("stand", r[0], r[1], r[2], Vector2(0.0, -22.0))


func _announced() -> void:
	var guide := story.get("guide") as StageActor
	var prince := story.get("prince") as StageActor
	var guard := (story.get("guards") as Array)[0] as StageActor
	var horn := GameProps.make(&"ga_trumpet")
	_set.add_child(horn)
	horn.visible = false
	var lay := func() -> void:
		stand()
		_guests()
		for id: StringName in [&"hall_in", &"hall"]:
			(place.call("group", id) as Node3D).visible = true
		place.call("open_door", "ball_front", 1.0)
		place.call("open_door", "hall_ball", 1.0)
		story.call("_you", 0.8, -13.4, 0.0, -6.0)
		story.call("_put", guide, 2.2, -13.0, 0.0, -6.0)
		story.call("_put", prince, -1.4, -13.2, 0.0, -6.0)
		story.call("_put", guard, 2.5, -7.0, 0.0, -14.0)
		horn.visible = true
		horn.global_position = guard.face_point() + guard.global_basis * Vector3(0, -0.12, -0.35)
		horn.rotation.y = guard.rotation.y
		_size = 1.35
		_p = Vector2(0.0, 1.5)
		_it.rotation.y = 0.0
		_it.visible = true
		_show_it()
	await story.call("film", [
		{"time": 4.4, "fov": 48.0, "setup": func() -> Dictionary:
			lay.call()
			var tw := Cinematic.cue(self)
			tw.tween_interval(1.0)
			tw.tween_method(func(k: float) -> void:
				_p = Vector2(0.0, lerpf(1.5, -7.6, k))
				_show_it(), 0.0, 1.0, 3.2)
			return {"from": _at(-1.2, -14.6, 1.5), "to": _at(-0.8, -13.8, 1.5), "look": _at(0.6, -6.0, 1.3)}, "call": func() -> void:
				story.call("snd", "fanfare", guard.global_position, 0.0, 16.0)
				_snd("gala/wobble.wav", _at(0.0, -4.0), 0.0)
				story.call("after", 1.4, func() -> void: story.call("say", guard, "it", "Announcing... um. IT."))},
		# The trumpet shines too.
		{"time": 3.4, "fov": 44.0, "ease": "hold", "setup": func() -> Dictionary:
			_p = Vector2(0.4, -8.0)
			_show_it()
			_it.rotation.y = -PI * 0.55
			var from := horn.global_position
			var tw := Cinematic.cue(self)
			tw.tween_interval(0.5)
			tw.tween_method(func(k: float) -> void:
				_gape(sin(PI * minf(k * 0.8, 1.0)))
				horn.global_position = from.lerp(_it.global_position + Vector3(0.2, 0.8, 0.0), k)
				horn.scale = Vector3.ONE * (1.0 - 0.8 * k), 0.0, 1.0, 0.5)
			tw.tween_callback(func() -> void:
				horn.visible = false
				_gape(0.0)
				_size = 1.6
				_show_it()
				_snd("improve/gulp.wav", _it.global_position, 2.0)
				guard.express(&"oh", 0.0))
			tw.tween_interval(0.7)
			tw.tween_callback(func() -> void:
				_burp()
				story.call("snd", "fanfare", _it.global_position, -4.0, 16.0, 0.62))
			return {"from": _at(-1.6, -11.6, 1.3), "look": _at(1.3, -7.6, 1.15)}},
		story.call("face_shot", prince, 0.4, 2.1, 2.4, func() -> void:
			prince.express(&"oh", 0.0)
			story.call("say", prince, "invited", "Who INVITED that?")),
		# What it is after, and where to with it.
		{"time": 4.4, "fov": 46.0, "setup": func() -> Dictionary:
			horn.visible = false
			story.call("_you", -4.4, -8.6, DOOR.x, DOOR.y)
			story.call("_put", guide, -3.2, -9.6, DOOR.x, DOOR.y)
			_carry_tray()
			return {"from": _at(-2.4, -13.6, 1.9), "to": _at(-2.9, -13.0, 1.8), "look": _at(-5.0, -7.0, 1.5)}, "call": func() -> void:
				guide.express(&"grin", 0.0)
				story.call("say", guide, "silver", "It follows silver. In there with it!")},
	], true)
	horn.queue_free()
	place.call("open_door", "ball_front", 0.0)
	place.call("open_door", "hall_ball", 0.0)
	for id: StringName in [&"hall_in", &"hall"]:
		(place.call("group", id) as Node3D).visible = false


## On your back, and polished.
func _carry_tray() -> void:
	if _tray == null:
		_tray = GameProps.make(&"ga_tray")
		_set.add_child(_tray)
		_tray.scale = Vector3.ONE * 0.62


func _show_tray() -> void:
	if _tray == null:
		return
	var v := player.get_node(^"Visuals") as Node3D
	_tray.global_transform = v.global_transform * Transform3D(Basis(Vector3.UP, 0.3).scaled(Vector3.ONE * 0.62), Vector3(0, 1.22 + 0.02 * sin(t * 9.0), 0.25))


# --- after the tray -------------------------------------------------------------------------------------

func _lead() -> void:
	_guests()
	(story.get("prince") as Node3D).visible = false
	(story.get("guards") as Array)[0].visible = false
	story.call("_put", story.get("guide"), DOOR.x + 2.6, DOOR.y - 1.4, 0.0, -20.0)
	_carry_tray()
	_p = Vector2(6.0, -34.0)
	_size = 1.6
	_wait = 1.0
	_it.visible = true
	_show_it()
	story.call("_you", 1.6, -31.0, 6.0, -34.0)
	story.call("_no_lens")
	if not _trail:
		_make_trail()
	_mark_door()
	_open(1.0)
	t = 0.0
	part = "lead"
	story.call("hint", "It follows your tray. Keep it off THEIR silver")
	story.set("mode", "smooze")
	story.set("_busy", false)
	_lay_ahead()
	await over
	part = ""
	story.set("_busy", true)


var _spot: MeshInstance3D
func _mark_door() -> void:
	var ring := TorusMesh.new()
	ring.inner_radius = 1.25
	ring.outer_radius = 1.5
	ring.rings = 32
	ring.ring_segments = 6
	_spot = _mesh(_set, ring, "gold", Vector3.ZERO, Vector3(1, 0.12, 1))
	_spot.global_position = _at(DOOR.x, DOOR.y - 1.9, 0.05)


func _make_trail() -> void:
	var c := CylinderMesh.new()
	c.top_radius = 0.72
	c.bottom_radius = 0.8
	c.height = 0.03
	c.radial_segments = 14
	c.rings = 0
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = c
	mm.instance_count = 90
	mm.visible_instance_count = 0
	_trail = MultiMeshInstance3D.new()
	_trail.multimesh = mm
	_trail.material_override = look("drop")
	_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_set.add_child(_trail)
	_trail.global_position = _at(0, 0)
	_drops = 0


var _last_drop := Vector2.INF
func _leaves_some() -> void:
	if _last_drop.distance_to(_p) < 0.75:
		return
	_last_drop = _p
	var mm := _trail.multimesh
	var s := _size * (0.42 + 0.12 * sin(_drops * 2.4))
	mm.set_instance_transform(_drops % mm.instance_count, Transform3D(Basis.from_scale(Vector3(s, 1.0, s)), Vector3(_p.x + 0.2 * sin(_drops * 1.9), 0.015 + 0.001 * (_drops % 7), _p.y)))
	_drops += 1
	mm.visible_instance_count = mini(_drops, mm.instance_count)


## What it wants most: [where, which guest, or -1 for you]. Yours is polished, so it counts as nearer than it is.
static func wants(it: Vector2, you: Vector2, had: Array[int]) -> Array:
	var best := it.distance_to(you) * 0.5
	var out := [you, -1]
	for r: Array in SHINY:
		var d := it.distance_to(Vector2(r[1], r[2]))
		if int(r[0]) not in had and d < 5.2 and d < best:
			best = d
			out = [Vector2(r[1], r[2]), r[0]]
	return out


func _leading(delta: float) -> void:
	t += delta
	_wait -= delta
	_spot.scale = Vector3(1, 0.12, 1) * (1.0 + 0.10 * sin(t * 5.0))
	var me: Vector2 = place.call("here")
	var to := wants(_p, me, eaten)
	var goal: Vector2 = to[0]
	var home := Vector2(DOOR.x, DOOR.y - 1.9)
	# (At the door it smells what is in there.)
	if _p.distance_to(home) < 3.4:
		goal = home
		to = [home, -2]
	var off := goal - _p
	if _wait <= 0.0:
		_p += off.normalized() * minf(CREEP, off.length() * 3.0) * delta
		_leaves_some()
	_p = Vector2(clampf(_p.x, -13.4, 13.4), clampf(_p.y, -39.4, -7.2))
	_it.rotation.y = lerp_angle(_it.rotation.y, atan2(-off.x, -off.y), 1.0 - exp(-6.0 * delta))
	_show_it()
	# It goes as a jelly goes: long, and short.
	var hop := sin(t * 7.0) * (0.09 if _wait <= 0.0 else 0.03)
	_it.scale = Vector3(_size * (1.0 - hop), _size * (1.0 + hop), _size * (1.0 - hop))
	if _wait <= 0.0:
		_gape(clampf(1.0 - off.length() / 2.6, 0.0, 1.0) * 0.8 if int(to[1]) != -2 else 0.0)
	if int(to[1]) == -2 and off.length() < 0.5:
		over.emit()
	elif int(to[1]) >= 0 and off.length() < 0.95 + _size * 0.5:
		_eats(to[1])
	elif int(to[1]) == -1 and off.length() < 0.7 + _size * 0.45 and _wait <= 0.0:
		_licks()


const EATEN := {0: "That was my GRANDMOTHER'S.", 3: "It has my good side now.", 7: "I was WEARING that!", 10: "Well! It has taste.", 1: "My monocle! I can't see it!", 9: "Is it... insured?"}
func _eats(i: int) -> void:
	eaten.append(i)
	_size += 0.22
	_wait = 1.1
	_snd("improve/chomp_%d.wav" % (1 + eaten.size() % 3), _it.global_position, 2.0)
	get_tree().create_timer(0.55, false).timeout.connect(func() -> void:
		if part == "lead":
			_burp(0.75 - 0.05 * eaten.size()))
	_splat(_it.global_position + Vector3(0, _size, 0), 14, 4.0)
	var g: Node3D = (story.get("crowd").get("who") as Array)[i]
	Crowd.face(g, &"oh")
	Crowd.manner(g, "up", 0.9)
	Bark.pop(g, EATEN[i], 2.4)
	# Where it was there is some of it.
	var body := g.get_child(0) as Node3D
	var drip := _mesh(_set, heap(), "mound")
	drip.global_transform = Transform3D(Basis.from_scale(Vector3(0.36, 0.26, 0.36)), body.to_global(Folk.point(body, "crown")) - Vector3(0, 0.12, 0))


## The tray, the back of your neck, all of you. Then it gives it back.
func _licks() -> void:
	licks += 1
	_wait = 1.5
	_size = minf(_size + 0.05, 3.0)
	_snd("improve/gulp.wav", _it.global_position, 2.0, 16.0, 1.2)
	_splat(player.global_position + Vector3(0, 1.4, 0), 18, 4.0)
	story.call("_wear_face", &"oh")
	var out := (player.global_position - _it.global_position)
	out.y = 0.0
	player.velocity = out.normalized() * 6.0 + Vector3(0, 3.0, 0)
	if licks <= 2:
		Bark.pop(story.get("guide"), ["Don't let it LICK you!", "It likes you. Walk FASTER!"][licks - 1], 2.0)


# --- out of the way --------------------------------------------------------------------------------------

func _shut_in() -> void:
	var guide := story.get("guide") as StageActor
	var prince := story.get("prince") as StageActor
	var dame := story.get("dame") as StageActor
	_spot.visible = false
	if _tray != null:
		_tray.visible = false
	await story.call("film", [
		{"time": 3.4, "fov": 46.0, "setup": func() -> Dictionary:
			story.call("_you", -3.0, -9.4, DOOR.x, DOOR.y)
			story.call("_put", prince, -8.6, -8.2, DOOR.x, DOOR.y)
			story.call("_put", guide, -2.0, -8.0, DOOR.x, DOOR.y)
			_open(1.0)
			_it.rotation.y = PI
			var was := _size
			var tw := Cinematic.cue(self)
			tw.tween_method(func(k: float) -> void:
				_p = Vector2(DOOR.x, lerpf(DOOR.y - 2.0, DOOR.y + 0.4, k))
				_show_it()
				# Thin, to go in by.
				_it.scale = Vector3(lerpf(was, 0.75, k), lerpf(was, was * 1.25, k), lerpf(was, 0.2, k)), 0.0, 1.0, 1.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			tw.tween_callback(func() -> void:
				_it.visible = false
				_snd("gala/pop.wav", _at(DOOR.x, DOOR.y), 2.0))
			tw.tween_method(_open, 1.0, 0.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_callback(func() -> void: _snd("improve/clunk_1.wav", _at(DOOR.x, DOOR.y), 3.0))
			return {"from": _at(-3.6, -13.4, 1.9), "to": _at(-4.0, -12.8, 1.8), "look": _at(-5.8, -6.4, 1.5)}},
		story.call("face_shot", prince, 0.4, 2.1, 2.6, func() -> void:
			prince.express(&"smug", 0.0)
			story.call("say", prince, "handled", "Handled. Nopony ever goes in there.")),
		{"time": 2.8, "fov": 40.0, "ease": "hold", "setup": func() -> Dictionary:
			story.call("_put", dame, -7.2, -9.4, -8.6, -8.2)
			dame.express(&"happy", 0.0)
			return {"from": _at(-5.0, -12.6, 1.6), "look": _at(-7.9, -8.8, 1.45)}, "call": func() -> void:
				story.call("say", dame, "what", "What do you keep in there?")},
		story.call("face_shot", prince, -0.35, 1.8, 3.2, func() -> void:
			prince.express(&"smug", 0.0)
			story.call("say", prince, "all", "The silver. And the gold. All of... it.")
			story.call("after", 2.1, func() -> void: prince.express(&"oh", 0.3))),
		# Nothing, for a while; and then the edges of the door.
		{"time": 3.4, "fov": 42.0, "fov_to": 36.0, "setup": func() -> Dictionary:
			prince.visible = false
			dame.visible = false
			guide.visible = false
			story.call("hush", true)
			var tw := Cinematic.cue(self)
			tw.tween_interval(1.1)
			tw.tween_callback(func() -> void: _snd("improve/groan.wav", _at(DOOR.x, DOOR.y), 2.0, 18.0, 0.6))
			tw.tween_method(func(k: float) -> void:
				_open(0.16 * k + 0.02 * sin(k * 60.0) * k), 0.0, 1.0, 2.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			return {"from": _at(-5.2, -12.4, 1.5), "look": _at(DOOR.x, DOOR.y, 1.9)}},
		{"time": 1.5, "fov": 62.0, "ease": "hold", "setup": func() -> Dictionary:
			story.call("_you", DOOR.x, -9.4, DOOR.x, DOOR.y)
			story.call("_wear_face", &"oh")
			var tw := Cinematic.cue(self)
			tw.tween_interval(0.35)
			tw.tween_callback(func() -> void:
				_snd("improve/crash.wav", _at(DOOR.x, DOOR.y), 5.0, 24.0, 0.8)
				_snd("improve/splash.wav", _at(DOOR.x, DOOR.y), 4.0, 24.0, 0.7)
				Cinematic.shared(get_tree()).kick(0.5)
				_splat(_at(DOOR.x, DOOR.y, 1.6), 60, 11.0)
				_glow.visible = false
				_burst())
			return {"from": _at(-1.6, -14.8, 1.3), "look": _at(DOOR.x, DOOR.y - 1.0, 2.0)}},
	], true)
	story.call("hush", false)


## Both leaves, end over end. One of them is going to be useful.
func _burst() -> void:
	for i in 2:
		var h := _leaves[i]
		var from := h.global_position
		var side := i * 2.0 - 1.0
		var tw := h.create_tween()
		tw.tween_method(func(k: float) -> void:
			h.global_position = from + Vector3(side * 2.0 * k, 3.4 * sin(PI * minf(k * 0.8, 1.0)), -6.0 * k)
			h.rotation = Vector3(-k * 5.0, h.rotation.y, side * k), 0.0, 1.0, 1.0)
	_flood_from("ball", DOOR, 0.0)
	var mat := (_sheets.ball as MeshInstance3D).material_override as ShaderMaterial
	var tw := (_sheets.ball as Node).create_tween()
	tw.tween_method(func(r: float) -> void: mat.set_shader_parameter(&"reach", r), 0.0, 16.0, 1.2)


# --- the flood -------------------------------------------------------------------------------------------

const SHEETS := {"ball": [-15.0, 15.0, -41.0, -5.0], "hall": [-9.0, 9.0, -4.4, 26.2], "court": [-22.0, 22.0, 27.4, 61.0]}
## One sheet a room, standing up as it comes to it.
func _flood_from(room: String, from: Vector2, reach: float) -> void:
	if _sheets.has(room):
		return
	var r: Array = SHEETS[room]
	var pm := PlaneMesh.new()
	pm.size = Vector2(float(r[1]) - float(r[0]), float(r[3]) - float(r[2]))
	pm.subdivide_width = int(pm.size.x * 1.6)
	pm.subdivide_depth = int(pm.size.y * 1.6)
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/smooze_flood.gdshader")
	var o := _at(from.x, from.y)
	mat.set_shader_parameter(&"origin", Vector2(o.x, o.z))
	mat.set_shader_parameter(&"reach", reach)
	mat.set_shader_parameter(&"level", 0.35)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-24, -1, -20), Vector3(48, 6, 40))
	_set.add_child(mi)
	mi.global_position = _at((float(r[0]) + float(r[1])) * 0.5, (float(r[2]) + float(r[3])) * 0.5, 0.02)
	_sheets[room] = mi


## Twice round the ballroom, and out by the front.
static func way() -> TrackScript:
	var rows := [[Vector3(DOOR.x, 0, -7.6), Vector3.UP]]
	var a := -0.72
	while a < TAU * 2.0 + PI * 0.42:
		rows.append([Vector3(-8.4 * cos(a), 0, -23.0 - 11.2 * sin(a)), Vector3.UP])
		a += TAU / 12.0
	for p: Vector3 in [Vector3(4.6, 0, -32.6), Vector3(5.6, 0, -26.0), Vector3(2.4, 0, -18.0), Vector3(0, 0, -11.0), Vector3(0, 0, -4.6), Vector3(0, 0, 3.0), Vector3(-1.6, 0, 10.0), Vector3(1.0, 0, 18.0), Vector3(0, 0, 25.0), Vector3(0, 0, 29.0), Vector3(0, 0, 38.0)]:
		rows.append([p, Vector3.UP])
	return TrackScript.new(rows)


func _z(at_m: float) -> float:
	return _track.at(at_m).origin.z


## How deep it stands where you are by then: it rises as long as it is shut in.
func level(at_m: float) -> float:
	var z := _z(at_m)
	var out := smoothstep(-14.0, 2.0, z) if at_m > 150.0 else 0.0
	return lerpf(lerpf(0.4, 1.5, clampf(at_m / 165.0, 0.0, 1.0)), 0.35, out)


## A thing a frame, while you are still at it with the tray.
func _lay_ahead() -> void:
	_track = way()
	var rows: Array = WAY.duplicate()
	# The two doorways and the long hall between them.
	var d1 := _track.nearest(Vector3(0, 0, -5.0))
	var d2 := _track.nearest(Vector3(0, 0, 26.0))
	rows.append([d1 - 0.6, 0.0, "door", -1])
	rows.append([d1 + 13.5, 0.0, "table", -1])
	rows.append([d2 - 0.6, 0.0, "door", -1])
	for r: Array in rows:
		await get_tree().process_frame
		if _set == null:
			return
		var x := _track.at(r[0])
		var y := level(r[0])
		var n := Node3D.new()
		_set.add_child(n)
		n.global_transform = Transform3D(x.basis, x.origin + _at(0, 0) + x.basis.x * float(r[1]) + Vector3(0, y, 0))
		match r[2]:
			"pony", "prince":
				_mesh(n, heap(), "mound", Vector3(0, -0.35, 0), Vector3(1.5, HUMP + 0.1, 1.5))
			"table":
				_mesh(n, heap(), "mound", Vector3(0, -0.35, 0), Vector3(3.4, HUMP + 0.1, 1.6))
				var tb := GameProps.make(&"ga_table")
				n.add_child(tb)
				tb.position = Vector3(0, HUMP - 0.95, 0)
				tb.rotation = Vector3(0.08, 0, 0.05)
			"armor":
				_mesh(n, heap(), "mound", Vector3(0, -0.35, 0), Vector3(1.6, HUMP + 0.1, 1.6))
				var l := GameProps.make(&"ga_lantern")
				n.add_child(l)
				l.position = Vector3(0, HUMP - 0.9, 0)
				l.rotation.z = 0.22
			"lamp":
				var c := GameProps.make(&"ga_chandelier")
				n.add_child(c)
				c.scale = Vector3.ONE * 0.8
				c.position = Vector3(0, HUMP + 2.15 + 5.2 * 0.8, 0)
				var rod := CylinderMesh.new()
				rod.top_radius = 0.05
				rod.bottom_radius = 0.05
				rod.height = 8.0
				rod.radial_segments = 6
				_mesh(n, rod, "f2b92e", c.position + Vector3(0, 4.0, 0))
		for g: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false):
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visible = false
		_things.append({"m": r[0], "lat": r[1], "what": r[2], "who": r[3], "node": n, "done": false})
	_things.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.m < b.m)
	await get_tree().process_frame
	if _set == null:
		return
	_board = Node3D.new()
	_set.add_child(_board)
	var leaf := GameProps.make(&"ga_leaf")
	_board.add_child(leaf)
	leaf.transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5).scaled(Vector3(0.78, 0.78, 0.55)), Vector3(-0.70, 0.02, 1.7))
	_board.visible = false


func _holder(r: Dictionary) -> Node3D:
	return story.get("prince") if r.what == "prince" else (story.get("crowd").get("who") as Array)[r.who]


func _surf() -> void:
	var crowd: Node3D = story.get("crowd")
	# (Skipped before they were all laid out.)
	while _board == null:
		await get_tree().process_frame
	_flood_from("ball", DOOR, 16.0)
	_glow.visible = false
	_it.visible = false
	for l in _leaves:
		if is_instance_valid(l):
			l.visible = false
	if _tray != null:
		_tray.visible = false
	_trail.visible = false
	story.call("_nopony")
	for id: StringName in [&"hall_in", &"hall", &"ball_back", &"court", &"front", &"sky", &"roofs"]:
		(place.call("group", id) as Node3D).visible = true
	for id: String in ["ball_front", "hall_ball", "hall_front", "front"]:
		place.call("open_door", id, 1.0)
	for r in _things:
		(r.node as Node3D).visible = true
		if r.what in ["pony", "prince"]:
			var n := _holder(r)
			n.visible = true
			if r.what == "prince":
				(n as StageActor).clip(&"idle", 0.0)
				(n as StageActor).express(&"oh", 0.0)
			else:
				Crowd.clip(n, &"idle", 0.0)
				Crowd.face(n, &"oh")
	_board.visible = true
	# It wears it in front of you, like a ship.
	_hat.reparent(_set)
	_hat.scale = Vector3.ONE * 2.0
	m = 5.0
	lat = 0.0
	_vel = 0.0
	_up = 0.0
	_vy = 0.0
	_low = 0.0
	_speed = 5.6
	riders.clear()
	_sway.clear()
	_eye = Vector3.INF
	_shown = &"-"
	story.call("_hold_you", true)
	story.call("quiet", true)
	story.call("_play", "waltz", -3.0, 12.0 * 1.8)
	(story.get("_music") as AudioStreamPlayer).pitch_scale = 1.45
	_keys = KeysScript.new()
	add_child(_keys)
	t = 0.0
	part = "surf"
	_place_you(0.0)
	story.call("_wear_face", &"grin")
	Bark.pop(player, "...It's a DOOR.", 1.8)
	story.set("_busy", false)
	await over
	part = ""
	story.set("_busy", true)
	(story.get("_music") as AudioStreamPlayer).pitch_scale = 1.0
	_keys.queue_free()
	_keys = null


func _wide(z: float) -> float:
	return 0.55 if absf(z + 4.8) < 2.6 or absf(z - 27.0) < 2.8 else 2.7


func _surfing(delta: float) -> void:
	t += delta
	_shake = maxf(0.0, _shake - delta * 1.8)
	_speed = move_toward(_speed, lerpf(6.4, 9.4, clampf(m / 190.0, 0.0, 1.0)), 3.0 * delta)
	m += _speed * delta
	var to := Input.get_axis(&"move_left", &"move_right")
	_vel = lerpf(_vel, to * 5.4, 1.0 - exp(-9.0 * delta))
	lat = lerpf(lat + _vel * delta, 0.0, 1.0 - exp(-0.35 * delta))
	var w := _wide(_z(m))
	lat = lerpf(lat, clampf(lat, -w, w), 1.0 - exp(-10.0 * delta))
	_low = lerpf(_low, float(Input.is_action_pressed(&"move_back")), 1.0 - exp(-13.0 * delta))
	if _up <= 0.0 and Input.is_action_just_pressed(&"jump"):
		_vy = LEAP
		_up = 0.001
		_snd("rainboom/whoosh.wav", player.global_position, -8.0)
	if _up > 0.0:
		_vy -= G * delta
		_up += _vy * delta
		if _up <= 0.0:
			_up = 0.0
			_vy = 0.0
			_splat(_board.global_position, 14, 4.5)
			_snd("gala/plop.wav", _board.global_position, 0.0)
	_rise()
	_place_you(delta)
	_meet()
	_watch(delta)
	if m >= _track.length - 1.0:
		over.emit()


## The rooms fill, and empty into the next.
func _rise() -> void:
	var z := _z(m)
	var late := m > 150.0
	var ball := (_sheets.ball as MeshInstance3D).material_override as ShaderMaterial
	ball.set_shader_parameter(&"reach", 16.0 + 16.0 * t)
	ball.set_shader_parameter(&"level", level(m) if not (late and z > -4.0) else lerpf(level(m), 0.3, smoothstep(-4.0, 14.0, z)))
	if late and z > -9.0:
		_flood_from("hall", Vector2(0, -8.0), 0.0)
		var hall := (_sheets.hall as MeshInstance3D).material_override as ShaderMaterial
		hall.set_shader_parameter(&"reach", z + 8.0 + 5.0)
		hall.set_shader_parameter(&"level", level(m))
	if late and z > 21.0:
		_flood_from("court", Vector2(0, 22.0), 0.0)
		var court := (_sheets.court as MeshInstance3D).material_override as ShaderMaterial
		court.set_shader_parameter(&"reach", z - 22.0 + 7.0)
		court.set_shader_parameter(&"level", 0.35)


## The top of the wave, where the door lies.
func _crest() -> Transform3D:
	var x := _track.at(m)
	var y := level(m) + HUMP + 0.10 * sin(t * 5.0) + _up
	return Transform3D(x.basis, x.origin + _at(0, 0) + x.basis.x * lat + Vector3(0, y, 0))


func _place_you(delta: float) -> void:
	var x := _crest()
	var lie := Basis(Vector3.BACK, -_vel * 0.055) * Basis(Vector3.RIGHT, 0.05 * sin(t * 4.3) + clampf(_vy, -4.0, 4.0) * 0.05)
	_board.global_transform = Transform3D(x.basis * lie, x.origin)
	_board.visible = true
	# (The wave under it is one of its own heaps; its hat goes ahead.)
	_it.visible = true
	_face.visible = false
	_it.global_transform = Transform3D(x.basis.scaled(Vector3(3.1, HUMP + 0.25, 3.1)), x.origin - Vector3(0, HUMP + _up + 0.12, 0))
	_hat.global_transform = Transform3D(x.basis * Basis(Vector3.BACK, 0.22 * sin(t * 3.1)) * Basis(Vector3.UP, t * 0.6), x.origin - x.basis.z * 2.7 - Vector3(0, 0.25 + _up * 0.7, 0)).scaled_local(Vector3.ONE * 1.7)
	var you := _board.global_transform * Transform3D(Basis(Vector3.RIGHT, 0.0), Vector3(0, 0.22, 0.1))
	player.global_position = you.origin
	player.velocity = Vector3.ZERO
	player.call("reset_tick_blend")
	(player.get_node(^"Visuals") as Node3D).global_basis = you.basis
	story.call("your_clip", &"lie" if _low > 0.5 else &"idle")
	_tower(you, delta)


## On your back, and on hers, and on hers. It sways late, and the higher the later.
func _tower(you: Transform3D, delta: float) -> void:
	var at_ := you.translated_local(Vector3(0, 1.02 - 0.55 * _low, 0.12))
	for i in riders.size():
		while _sway.size() <= i:
			_sway.append(0.0)
		var want := _vel * 0.050 if i == 0 else _sway[i - 1]
		_sway[i] = lerpf(_sway[i], want + 0.025 * sin(t * 6.0 + i), 1.0 - exp(-(11.0 - i) * delta))
		var n := riders[i]
		var fold := _low * (0.95 if i == 0 else 0.12)
		at_ = Transform3D(at_.basis.orthonormalized() * Basis(Vector3.BACK, _sway[i] * 0.55) * Basis(Vector3.RIGHT, fold), at_.origin)
		n.global_transform = Transform3D(at_.basis, at_.origin)
		_keep(n)
		at_ = at_.translated_local(Vector3(0, 0.98, 0.05))


## (The guests turn back to where they stood, unless told: gala_crowd.gd.)
func _keep(n: Node3D) -> void:
	var i := (story.get("crowd").get("who") as Array).find(n)
	if i >= 0:
		(story.get("crowd").get("rest") as Array)[i] = n.rotation.y


const CAUGHT := ["Oh thank goodness.", "Is this seat taken?", "Don't look at my hem!", "Onward!", "I can see my HOUSE.", "Is it always like this?", "My hooves are ruined. WHEEE!"]
const FLUNG := ["Wheee!", "My DRESS!", "Tell my florist!", "Again! Again!"]
func _meet() -> void:
	var next: Dictionary = {}
	for r in _things:
		if r.done:
			continue
		var d: float = float(r.m) - m
		if r.what in ["pony", "prince"]:
			# Up to the knees in it, and it rocks her.
			var n := _holder(r)
			var on: Node3D = r.node
			n.global_transform = on.global_transform * Transform3D(Basis(Vector3.UP, PI + 0.3 * sin(t * 1.4 + d)) * Basis(Vector3.BACK, 0.10 * sin(t * 2.6 + float(r.m))), Vector3(0, HUMP - 0.45 + 0.08 * sin(t * 3.0 + float(r.m)), 0))
			_keep(n)
		if d > 0.0:
			if next.is_empty():
				next = r
			continue
		r.done = true
		match r.what:
			"pony", "prince":
				if absf(lat - float(r.lat)) < 1.2:
					_catch(r)
				else:
					Bark.pop(_holder(r), "Hello? HELLO?" if r.what == "pony" else "Come BACK here!", 1.8)
			"table":
				if _up < 0.42:
					_bump(r)
				else:
					_snd("gala/shine.wav", player.global_position, -4.0)
			"lamp", "door":
				if _low < 0.5:
					_bump(r)
				else:
					_snd("rainboom/whoosh.wav", player.global_position, -6.0, 16.0, 1.3)
			"armor":
				if absf(lat - float(r.lat)) < 1.05:
					_bump(r)
	_tell(next)


func _catch(r: Dictionary) -> void:
	var n := _holder(r)
	(r.node as Node3D).visible = false
	riders.append(n)
	most = maxi(most, riders.size())
	_splat(n.global_position, 16, 4.0)
	_snd("gala/pop.wav", n.global_position, 2.0, 16.0, 0.9 + 0.07 * riders.size())
	if r.what == "prince":
		(n as StageActor).express(&"smug", 0.1)
		Bark.pop(n, "The top. Naturally.", 2.2)
	else:
		Crowd.face(n, &"happy")
		Bark.pop(n, CAUGHT[(riders.size() - 1) % CAUGHT.size()], 1.7)


## Whoever is on top finds out first.
func _bump(r: Dictionary) -> void:
	bumps += 1
	_shake = 1.0
	_speed *= 0.62
	_snd("rainboom/bonk.wav", player.global_position, 2.0)
	_splat(_board.global_position, 24, 6.0)
	story.call("_wear_face", &"dazed_goofy")
	if riders.is_empty():
		return
	var n: Node3D = riders.pop_back()
	Bark.pop(n, FLUNG[bumps % FLUNG.size()] if r.what != "lamp" else "I LIVE here now.", 2.0)
	var from := n.global_position
	if r.what == "lamp":
		# She has hold of it, and round it goes.
		var on: Node3D = r.node
		n.global_position = on.global_transform * Vector3(0, HUMP + 1.7, 0)
		on.create_tween().tween_property(on, "rotation:z", 0.4, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		return
	var x := _track.at(m)
	var to := from + x.basis.x * (3.0 if bumps % 2 else -3.0) + x.basis.z * 3.0
	to.y = _at(0, 0).y + level(m) - 0.5
	var tw := n.create_tween()
	tw.tween_method(func(k: float) -> void:
		n.global_position = from.lerp(to, k) + Vector3(0, 1.8 * sin(PI * k), 0)
		n.rotation = Vector3(0, k * 7.0, 0)
		_keep(n), 0.0, 1.0, 0.8)
	tw.tween_callback(func() -> void:
		_splat(n.global_position, 16, 4.0)
		_snd("gala/plop.wav", n.global_position, 2.0))


## The key that is wanted: toward who is stuck, away from what is hard.
static func key_for(r: Dictionary, lat_: float) -> StringName:
	match r.what:
		"table":
			return &"jump"
		"lamp", "door":
			return &"move_back"
		"armor":
			return &"" if absf(lat_ - float(r.lat)) > 1.3 else &"move_left" if lat_ < float(r.lat) else &"move_right"
	var d := float(r.lat) - lat_
	return &"" if absf(d) < 0.6 else &"move_left" if d < 0.0 else &"move_right"


func _tell(next: Dictionary) -> void:
	var want: StringName = &""
	if not next.is_empty():
		var s := (float(next.m) - m) / maxf(_speed, 4.0)
		var soon := WARN
		if next.what == "table":
			# (So that up is over it, whoever presses as it lights.)
			soon = 0.52
		elif next.what in ["lamp", "door"]:
			soon = 0.9
		if s < soon:
			want = key_for(next, lat)
	if want == _shown:
		return
	_shown = want
	if want == &"":
		_keys.call("show_keys", [])
		return
	_keys.call("show_keys", [[want, {&"jump": "over!", &"move_back": "duck!"}.get(want, "catch her!" if next.what in ["pony", "prince"] else "round it!")]])
	_keys.call("hot", want, true)


func _watch(delta: float) -> void:
	var tall := riders.size() * (1.0 - 0.5 * _low)
	var back := _track.at(maxf(m - 6.6 - 0.55 * tall, 0.0))
	var ahead := _track.at(m + 5.0)
	var base := _at(0, 0) + Vector3(0, level(m) + HUMP, 0)
	var eye := back.origin + base + back.basis.x * lat * 0.55 + Vector3(0, 2.5 + 0.42 * tall, 0)
	var aim := ahead.origin + base + ahead.basis.x * lat * 0.75 + Vector3(0, 0.9 + 0.34 * tall, 0)
	# Under the doorways with it, and never up in the ceiling.
	var z := back.origin.z
	if absf(z + 4.8) < 3.2 or absf(z - 27.0) < 3.2 or m > 150.0 and absf(_z(m) + 4.8) < 3.0:
		eye.y = minf(eye.y, _at(0, 0).y + 5.0)
	eye.y = minf(eye.y, _at(0, 0).y + 10.6)
	if _eye == Vector3.INF:
		_eye = eye
		_aim = aim
	_eye = _eye.lerp(eye, 1.0 - exp(-9.0 * delta))
	_aim = _aim.lerp(aim, 1.0 - exp(-8.0 * delta))
	var jolt := Vector3(sin(t * 47.0), cos(t * 53.0), 0) * 0.16 * _shake * _shake
	story.call("_lens", _eye + jolt, _aim, 60.0 + 0.9 * _speed)


# --- where it runs out -----------------------------------------------------------------------------------

const HERE := Vector2(-10.0, 37.5)
const YOU_AT := Vector2(-10.0, 43.4)
func _spilled() -> void:
	var guide := story.get("guide") as StageActor
	var her := story.get("her") as StageActor
	var crowd: Node3D = story.get("crowd")
	var who: Array = crowd.get("who")
	riders.clear()
	var lay := func() -> void:
		place.call("go", &"court")
		for r in _things:
			(r.node as Node3D).visible = false
		_board.visible = false
		(player.get_node(^"Visuals") as Node3D).rotation = Vector3.ZERO
		for k: String in _sheets:
			(_sheets[k] as Node3D).visible = false
		_big()
		_face.visible = true
		if _hat.get_parent() != _it:
			_hat.reparent(_it)
		_hat.transform = Transform3D(Basis(Vector3.BACK, -0.22), Vector3(0.10, 0.96, 0.0))
		_it.rotation = Vector3(0, PI, 0)
		_size = 4.4
		_p = HERE
		_it.visible = true
		_show_it()
		story.call("_nopony")
		story.call("_hold_you", true)
		for i in 9:
			var a := lerpf(-0.75, 0.75, i / 8.0)
			crowd.call("stand", i, HERE.x + sin(a) * 9.4 + 1.6, HERE.y + cos(a) * 9.8 + 1.6, HERE, &"sit")
			Crowd.face(who[i], &"oh")
		story.call("_put", story.get("prince"), -3.0, 41.0, HERE.x, HERE.y, &"sit")
		story.call("_put", her, YOU_AT.x + 1.9, YOU_AT.y + 0.7, HERE.x, HERE.y)
		story.call("_put", guide, YOU_AT.x - 1.8, YOU_AT.y + 0.9, HERE.x, HERE.y)
		story.call("_you", YOU_AT.x, YOU_AT.y, HERE.x, HERE.y)
		story.call("your_clip", &"idle")
	story.call("_play", "waltz_far", -10.0)
	await story.call("film", [
		{"time": 3.6, "fov": 56.0, "setup": func() -> Dictionary:
			lay.call()
			_snd("improve/splash.wav", _at(HERE.x, HERE.y + 3.0), 4.0, 24.0, 0.8)
			for k in 4:
				_splat(_at(HERE.x - 4.5 + 3.0 * k, HERE.y + 3.4, 1.0), 26, 8.0)
			var tw := Cinematic.cue(self)
			tw.tween_method(func(k: float) -> void:
				_it.scale = Vector3(4.4 + 1.8 * (1.0 - k), 4.4 * k + 0.4 * (1.0 - k), 4.4 + 1.8 * (1.0 - k)), 0.0, 1.0, 1.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			return {"from": _at(-2.6, 50.4, 2.0), "to": _at(-3.2, 49.6, 2.4), "look": _at(-9.4, 39.0, 2.2)}},
		{"time": 2.6, "fov": 40.0, "ease": "hold", "setup": func() -> Dictionary:
			_worry(1.0)
			_snd("improve/groan.wav", _at(HERE.x, HERE.y), 0.0, 18.0, 1.5)
			return {"from": _at(HERE.x + 1.4, HERE.y + 6.4, 2.6), "look": _at(HERE.x, HERE.y + 1.6, 3.2)}},
		# She knows a thing or two about too much of a party.
		story.call("face_shot", her, 0.45, 2.1, 4.0, func() -> void:
			her.express(&"deadpan", 0.0)
			story.call("after", 0.4, func() -> void: story.call("say", her, "toomuch", "It isn't cross. It's too LOUD in there."))),
		story.call("face_shot", her, 0.45, 2.1, 2.8, func() -> void:
			her.express(&"happy", 0.0)
			story.call("say", her, "rock", "Rock with it. I do that.")),
	], true)
	lay.call()
	_worry(1.0)


func _big() -> void:
	_trail.multimesh.visible_instance_count = 0
	_drops = 0


## Its eyes go up in the middle, and the mouth shakes.
func _worry(k: float) -> void:
	for s: float in [-1.0, 1.0]:
		var e := _face.get_node("Eye%d" % int(s)) as Node3D
		e.scale = Vector3(0.055 + 0.02 * k, 0.085 + 0.03 * k, 0.03)
		e.rotation.z = -s * 0.5 * k


func _rock() -> void:
	t = 0.0
	_step = 0
	_held = 0.0
	_count = 0
	good = 0
	_keys = KeysScript.new()
	add_child(_keys)
	_keys.call("show_keys", [[&"move_left", ""], [&"move_right", "as it goes"]])
	story.call("_lens", _at(YOU_AT.x + 1.2, YOU_AT.y + 7.2, 2.7), _at(HERE.x, HERE.y + 2.0, 2.0), 50.0)
	part = "rock"
	story.set("mode", "smooze")
	story.set("_busy", false)
	await over
	part = ""
	story.set("_busy", true)
	_keys.queue_free()
	_keys = null


func _rocking(delta: float) -> void:
	t += delta
	var side: int = SWAYS[_step % SWAYS.size()]
	var k := clampf(t / ROCK_LONG, 0.0, 1.0)
	# (You both look at each other: its left is yours only from where you see it, and that is the side that counts.)
	var lean := sin(PI * k) * side
	_it.rotation = Vector3(0, PI, 0)
	_it.global_basis = Basis(Vector3.BACK, -lean * 0.30) * Basis(Vector3.UP, PI) * Basis.from_scale(Vector3.ONE * _size * (1.0 + 0.02 * sin(t * 9.0)))
	var mine := Input.get_axis(&"move_left", &"move_right")
	if k > 0.10 and k < 0.92 and signf(mine) == side:
		_held += delta
	var v := player.get_node(^"Visuals") as Node3D
	v.rotation.z = lerpf(v.rotation.z, mine * -0.30, 1.0 - exp(-8.0 * delta))
	_keys.call("hot", &"move_left", side < 0 and k < 0.85)
	_keys.call("hot", &"move_right", side > 0 and k < 0.85)
	if k < 1.0:
		return
	t = 0.0
	_step += 1
	if _held > ROCK_LONG * 0.38:
		good += 1
		_gives_back()
		if good >= ROCKS:
			over.emit()
	else:
		_snd("improve/oops.wav", _it.global_position, -4.0, 18.0, 0.8)
		_worry(1.0)
		_size = minf(_size + 0.12, 4.6)
	_held = 0.0


const BACK := [&"ga_tray", &"ga_tiara", &"ga_monocle", &"ga_tiara", &"ga_shoe", &"ga_trumpet"]
## Smaller by what it gives back; each lands on the heap with a note of the waltz.
func _gives_back() -> void:
	_worry(1.0 - float(good) / ROCKS)
	var was := _size
	var to := lerpf(4.4, 1.3, float(good) / ROCKS)
	create_tween().tween_method(func(s: float) -> void: _size = s, was, to, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_burp(0.6 + 0.12 * good)
	story.call("snd", "shine", _it.global_position, 0.0, 16.0, [1.0, 1.25, 1.5, 1.25, 1.5, 2.0][good - 1])
	var crowd: Node3D = story.get("crowd")
	for i in 3 if good < ROCKS else 5:
		_coughs_up(BACK[(good - 1 + i) % BACK.size()])
	Crowd.face((crowd.get("who") as Array)[good % 9], &"happy")


func _coughs_up(id: StringName) -> void:
	var n := GameProps.make(id)
	_set.add_child(n)
	var from := _it.global_position + Vector3(0, _size * 0.62, 0.45 * _size)
	var a := _count * 2.4
	var r := 0.22 * sqrt(float(_count))
	var to := _at(HERE.x + 4.4 + cos(a) * r, HERE.y + 3.0 + sin(a) * r, 0.10 * maxf(0.0, 4.0 - r * 3.0))
	n.scale = Vector3.ONE * {&"ga_tiara": 1.4, &"ga_monocle": 1.3, &"ga_shoe": 1.4, &"ga_tray": 0.8}.get(id, 0.9)
	_count += 1
	var tw := n.create_tween()
	tw.tween_method(func(k: float) -> void:
		n.global_position = from.lerp(to, k) + Vector3(0, 2.4 * sin(PI * k), 0)
		n.rotation = Vector3(k * 5.0, a + k * 8.0, 0.3 * k), 0.0, 1.0, 0.8)
	tw.tween_callback(func() -> void: story.call("snd", "jar", to, -6.0, 12.0, 1.0 + 0.1 * (_count % 5)))


# --- after ------------------------------------------------------------------------------------------------

func _after() -> void:
	var guide := story.get("guide") as StageActor
	var celestia := story.get("celestia") as StageActor
	var guard := (story.get("guards") as Array)[0] as StageActor
	var crowd: Node3D = story.get("crowd")
	var small := func() -> void:
		_size = 1.3
		_p = HERE
		_it.rotation = Vector3(0, PI, 0)
		_worry(0.0)
		_show_it()
	await story.call("film", [
		{"time": 4.2, "fov": 46.0, "setup": func() -> Dictionary:
			small.call()
			story.call("_put", celestia, HERE.x - 2.2, HERE.y + 0.6, HERE.x, HERE.y + 4.0)
			celestia.express(&"happy", 0.0)
			crowd.call("all", "down", 1.4)
			story.call("snd", "claps", _at(HERE.x, HERE.y + 6.0), 0.0, 18.0)
			return {"from": _at(HERE.x + 1.0, HERE.y + 6.8, 1.6), "to": _at(HERE.x + 0.6, HERE.y + 6.0, 1.6), "look": _at(HERE.x - 0.8, HERE.y + 0.6, 1.5)}},
		story.call("face_shot", celestia, 0.5, 2.8, 5.0, func() -> void:
			celestia.express(&"coy", 0.0)
			story.call("say", celestia, "iasked", "I invited it. You have NO idea how dull these get.")),
		# One has to go back in: he has had it since the door.
		{"time": 3.0, "fov": 42.0, "ease": "hold", "setup": func() -> Dictionary:
			story.call("_put", guard, HERE.x + 2.4, HERE.y + 1.2, HERE.x, HERE.y)
			guard.express(&"worried", 0.0)
			celestia.visible = false
			var horn := GameProps.make(&"ga_trumpet")
			_set.add_child(horn)
			horn.global_position = _at(HERE.x, HERE.y, 0.7)
			horn.scale = Vector3.ONE * 0.2
			var tw := Cinematic.cue(self)
			tw.tween_interval(0.8)
			tw.tween_callback(func() -> void:
				_burp(1.1)
				story.call("snd", "fanfare", _it.global_position, -6.0, 14.0, 1.4))
			tw.tween_method(func(k: float) -> void:
				horn.global_position = _at(HERE.x, HERE.y, 0.7).lerp(guard.face_point() + Vector3(0, 0.55, 0), k) + Vector3(0, 0.8 * sin(PI * k), 0)
				horn.scale = Vector3.ONE * lerpf(0.2, 0.9, k), 0.0, 1.0, 0.5)
			tw.tween_callback(func() -> void: guard.express(&"deadpan", 0.05))
			return {"from": _at(HERE.x + 1.6, HERE.y + 5.4, 1.4), "look": _at(HERE.x + 1.2, HERE.y + 0.4, 1.25)}},
		# All of the ballroom, and what stands in the middle of it as it stood before.
		{"time": 5.6, "fov": 44.0, "setup": func() -> Dictionary:
			place.call("go", &"ball")
			_it.visible = false
			_all_but_the_bar()
			story.call("hush", true)
			var b: Vector2 = place.get("BAR")
			return {"from": _at(b.x + 9.0, b.y + 3.6, 4.4), "to": _at(b.x + 4.2, b.y + 1.0, 1.9), "look": _at(b.x + 0.6, b.y, 0.8), "look_to": _at(b.x, b.y, 1.7)}, "call": func() -> void:
				story.call("after", 3.4, func() -> void: story.call("snd", "jar", _at(-12.6, -16.2), -6.0))},
		story.call("face_shot", guide, 0.45, 2.0, 4.0, func() -> void:
			place.call("go", &"court")
			_trail.visible = false
			_it.visible = true
			story.call("_put", guide, HERE.x + 5.0, 33.0, 0.0, 26.0)
			guide.express(&"worried", 0.0)
			story.call("after", 1.7, func() -> void:
				guide.express(&"happy", 0.4)
				story.call("say", guide, "picky", "...Picky. Home, I think.")))
	], true)
	(player.get_node(^"Visuals") as Node3D).rotation = Vector3.ZERO
	story.call("hush", false)
	place.call("go", &"court")
	story.call("_nopony")
	story.call("_hold_you", false)
	story.call("_you", 1.2, 34.0, 0.0, 31.0)
	story.call("_put", guide, -1.0, 33.2, 1.2, 34.0)
	guide.express(&"happy", 0.0)


## Everything that shone is gone from there. The jars shine. It went round them.
func _all_but_the_bar() -> void:
	var b: Vector2 = place.get("BAR")
	var mm := _trail.multimesh
	var i := 0
	for r in 5:
		for k in 18:
			var a := PI * (float(k) + 0.5 * (r % 2)) / 17.0 - PI * 0.5
			var d := 3.3 + 1.15 * r
			var s := 1.15 + 0.25 * sin(k * 2.1 + r)
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(s, 1.0, s)), Vector3(b.x + cos(a) * d, 0.015 + 0.001 * (i % 7), b.y + sin(a) * d * 1.1)))
			i += 1
	mm.visible_instance_count = i
	_trail.visible = true


# --- every frame --------------------------------------------------------------------------------------------

func run(delta: float) -> void:
	delta = minf(delta, 0.05)
	match part:
		"lead":
			_leading(delta)
		"surf":
			_surfing(delta)
		"rock":
			_rocking(delta)


func _process(_delta: float) -> void:
	if _tray != null and _tray.visible:
		_show_tray()
