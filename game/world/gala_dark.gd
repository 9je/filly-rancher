extends Node3D
## LAMPS OUT (world/gala_story.gd, the second evening). Luna wants her stars back. You put out the garden's eight
## lanterns; a guard with a taper walks round and lights them again, the one that went out longest ago first. He
## takes his flame from a lamp: blow his taper out and he has to go and find one that still burns. When five are
## out for the first time a second one comes. All eight dark at once, and the sky is hers.
##
## Up there are the ones you sent. Flag gala_dark; at the heist it is worth something (night_heist.gd "moon").

const GameProps := preload("res://world/game_props.gd")
const HornGlow := preload("res://systems/horn_glow.gd")
const Bark := preload("res://ui/bark.gd")
const REACH := 2.7
const PACE := 3.3
const LIGHTS_IN := 1.5
const FLAME := Vector3(0, 0.94, -1.42)
const WARM := Color(1.0, 0.88, 0.55)
const COLD := Color(0.17, 0.17, 0.34)
## A pony, from her nose round to her nose: x to the back of her, y up.
const PONY: Array[Vector2] = [Vector2(-1.9, 1.05), Vector2(-1.35, 1.7), Vector2(-1.05, 2.15), Vector2(-0.8, 1.35), Vector2(-0.3, 0.75),
	Vector2(0.9, 0.8), Vector2(1.7, 0.15), Vector2(1.0, 0.35), Vector2(1.05, -1.1), Vector2(0.7, 0.0), Vector2(-0.45, -0.05), Vector2(-0.6, -1.15), Vector2(-0.95, 0.4), Vector2(-1.25, 0.95)]

signal over
var story: Node3D
var player: CharacterBody3D
var place: Node3D
## Where, and since when each is out (-1: it burns).
var at: Array[Vector2] = []
var out: Array[float] = []
## {node, pole, lit, way: Array[Vector2], goal, wait}
var men: Array[Dictionary] = []
var best := 0
var _globes: MultiMeshInstance3D
var _omni: Array[Light3D] = []
var _was: Array[float] = []
var _t := 0.0
var _k := 0.0
var _hinted := false


func setup(story_: Node3D, player_: CharacterBody3D) -> void:
	name = "LampsOut"
	story = story_
	player = player_
	place = story.get("place")


static func spots(gz: float) -> Array[Vector2]:
	return [Vector2(-5.6, gz + 21.0), Vector2(5.6, gz + 21.0), Vector2(-12.3, gz + 11.5), Vector2(12.3, gz + 5.5), Vector2(-12.3, gz - 0.8), Vector2(12.3, gz - 7.4), Vector2(-9.6, gz - 12.6), Vector2(9.6, gz - 12.6)]


## Round by the gaps in the hedges.
static func way(from: Vector2, to: Vector2, rows: Array) -> Array[Vector2]:
	var pts: Array[Vector2] = []
	var down := to.y < from.y
	var on := rows.duplicate()
	if not down:
		on.reverse()
	for r: Array in on:
		var z := float(r[0])
		if minf(from.y, to.y) < z and z < maxf(from.y, to.y):
			var s := 1.8 if down else -1.8
			pts.append(Vector2(float(r[1]), z + s))
			pts.append(Vector2(float(r[1]), z - s))
	pts.append(to)
	return pts


static func far(from: Vector2, to: Vector2, rows: Array) -> float:
	var d := 0.0
	for p in way(from, to, rows):
		d += from.distance_to(p)
		from = p
	return d


func dark() -> int:
	return out.filter(func(t: float) -> bool: return t >= 0.0).size()


func play() -> void:
	var gz: float = place.get("GZ")
	var luna := story.get("luna") as StageActor
	var guide := story.get("guide") as StageActor
	story.call("_play", "waltz_far", -12.0)
	var lay := func() -> void:
		place.call("go", &"garden")
		_set_out()
	await story.call("film", [
		{"time": 5.0, "setup": func() -> Dictionary:
			lay.call()
			return {"from": place.call("at", 6.0, gz + 24.0, 7.0), "to": place.call("at", 3.0, gz + 23.0, 5.4), "look": place.call("at", 0.0, gz - 6.0, 2.0), "fov": 60.0}},
		story.call("face_shot", luna, 0.7, 3.0, 4.2, func() -> void:
			luna.express(&"deadpan", 0.0)
			story.call("say", luna, "lamps", "Eight lamps, and not one star.")),
		story.call("face_shot", luna, -0.7, 2.7, 3.8, func() -> void:
			luna.express(&"smug", 0.3)
			story.call("say", luna, "outall", "Put them out. All of them.")),
		{"time": 3.8, "setup": func() -> Dictionary:
			var n: Node3D = men[0].node
			return {"from": n.global_position + Vector3(-3.2, 1.9, 3.4), "to": n.global_position + Vector3(-2.7, 1.8, 2.9), "look": n.global_position + Vector3(0, 1.5, -0.4), "fov": 46.0}, "call": func() -> void:
				story.call("say", luna, "taper", "He will light them again. He's dull.")},
	], true)
	if men.is_empty():
		lay.call()
	guide.visible = false
	story.call("_you", 0.0, gz + 17.6, 0.0, gz)
	# (Out of the lens behind you, and looking on.)
	story.call("_put", luna, 4.4, gz + 20.8, 0.0, gz + 8.0)
	story.set("mode", "dark")
	story.set("_busy", false)
	story.call("_no_lens")
	story.call("hint", "Put out all eight lamps")
	_t = 0.0
	await over
	story.set("_busy", true)
	await _sky()
	_pack_up()


func _set_out() -> void:
	_pack_up()
	story.call("_nopony")
	var gz: float = place.get("GZ")
	(place.get("gate") as StaticBody3D).collision_layer = preload("res://world/collision_layers.gd").PROPS
	at = spots(gz)
	out.clear()
	for i in at.size():
		out.append(-1.0)
	best = 0
	_hinted = false
	var ball := SphereMesh.new()
	ball.radius = 0.335
	ball.height = 0.67
	ball.radial_segments = 16
	ball.rings = 8
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	ball.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = ball
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, place.call("at", at[i].x, at[i].y, 3.26)))
		mm.set_instance_color(i, WARM)
	_globes = MultiMeshInstance3D.new()
	_globes.multimesh = mm
	_globes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_globes)
	_omni.assign((place.call("group", &"garden") as Node).find_children("*", "OmniLight3D", true, false))
	_was.clear()
	for l in _omni:
		_was.append(l.light_energy if is_instance_valid(l) else 0.0)
	var crowd: Node3D = story.get("crowd")
	for r: Array in [[0, 3.6, gz + 22.4, 0.0, gz + 20.0], [1, -10.2, gz + 6.2, 0.0, gz + 6.0], [5, 10.4, gz + 0.2, 0.0, gz], [7, -3.4, gz + 22.8, 0.0, gz + 20.0]]:
		crowd.call("stand", r[0], r[1], r[2], Vector2(r[3], r[4]))
	story.call("_put", story.get("luna"), 1.4, gz + 20.4, 0.0, gz + 26.0)
	_man(0, Vector2(0.0, gz - 9.4))


func _man(i: int, p: Vector2) -> void:
	var g: StageActor = (story.get("guards") as Array)[i]
	story.call("_put", g, p.x, p.y, 0.0, place.get("GZ"))
	var pole := GameProps.make(&"ga_taper")
	g.add_child(pole)
	pole.position = Vector3(0.34, 0.1, 0.1)
	men.append({"node": g, "pole": pole, "lit": true, "way": [] as Array[Vector2], "goal": -1, "wait": 0.6})


func _pack_up() -> void:
	for m in men:
		if is_instance_valid(m.pole):
			(m.pole as Node3D).queue_free()
		(m.node as StageActor).stop()
	men.clear()
	if _globes != null:
		_globes.queue_free()
		_globes = null
	for i in _omni.size():
		if is_instance_valid(_omni[i]):
			_omni[i].light_energy = _was[i]
	_omni.clear()
	_night(0.0)


func _night(k: float) -> void:
	_k = k
	var rig: Object = (story.get("ranch") as Node).get("sky_rig")
	if rig != null and rig.has_method("set_gala_dark"):
		rig.call("set_gala_dark", k)


# --- you -------------------------------------------------------------------------------------------

func _near(p: Vector2) -> int:
	var hit := -1
	for i in at.size():
		if out[i] < 0.0 and at[i].distance_to(p) < REACH and (hit < 0 or at[i].distance_to(p) < at[hit].distance_to(p)):
			hit = i
	return hit


func _his(from: Vector3) -> int:
	for i in men.size():
		if bool(men[i].lit) and Vector2(from.x, from.z).distance_to(Vector2((men[i].node as Node3D).global_position.x, (men[i].node as Node3D).global_position.z)) < REACH:
			return i
	return -1


func offer(from: Vector3) -> String:
	if _his(from) >= 0:
		return "blow out his taper"
	return "blow it out" if _near(_flat(from)) >= 0 else ""


func _flat(p: Vector3) -> Vector2:
	var o: Vector3 = place.get("O")
	return Vector2(p.x - o.x, p.z - o.z)


func use(from: Vector3) -> void:
	var h := _his(from)
	story.call("_wear_face", &"oh")
	story.call("snd", "hush", from, 0.0, 12.0)
	if h >= 0:
		var m := men[h]
		_flame(m, false)
		m.goal = -1
		m.wait = 1.1
		(m.node as StageActor).face(from)
		(m.node as StageActor).clip(&"idle")
		Bark.pop(m.node, ["My lady!", "I had that lit.", "Who keeps doing that?"][randi() % 3], 1.6)
		return
	var i := _near(_flat(from))
	if i < 0:
		return
	out[i] = _t
	_globes.multimesh.set_instance_color(i, COLD)
	story.call("snd", "moon", place.call("at", at[i].x, at[i].y, 3.0), -5.0, 14.0, 0.9 + 0.05 * dark())
	best = maxi(best, dark())
	if dark() >= 5 and men.size() < 2:
		_man(1, Vector2(0.0, float(place.get("GZ")) + 23.0) if _flat(from).y < float(place.get("GZ")) + 4.0 else Vector2(0.0, float(place.get("GZ")) - 9.4))
		Bark.pop(men[1].node, "They're going OUT!", 2.0)
		story.call("snd", "bell", (men[1].node as Node3D).global_position, -6.0, 20.0)
	if dark() == at.size():
		over.emit()


func _flame(m: Dictionary, on: bool) -> void:
	m.lit = on
	var f := (m.pole as Node3D).find_child("Flame", true, false) as Node3D
	if f != null:
		f.visible = on


# --- them ------------------------------------------------------------------------------------------

func run(delta: float) -> void:
	_t += delta
	var k := float(dark()) / at.size()
	_night(move_toward(_k, k, delta * 0.35))
	for i in _omni.size():
		_omni[i].light_energy = lerpf(_was[i], 0.0, _k)
	for m in men:
		_walk(m, delta)
	if not _hinted and _t > 75.0:
		_hinted = true
		Bark.pop(story.get("luna"), "His taper. Blow.", 3.0)


## The lamp for him: with a flame, the one out longest that the other is not going to; without, the nearest that burns.
func _pick(m: Dictionary) -> int:
	var here := _flat((m.node as Node3D).global_position)
	var hit := -1
	for i in at.size():
		if (out[i] >= 0.0) != bool(m.lit) or men.any(func(o: Dictionary) -> bool: return not is_same(o, m) and int(o.goal) == i and bool(m.lit)):
			continue
		if hit < 0 or (out[i] < out[hit] if bool(m.lit) else far(here, at[i], place.get("ROWS")) < far(here, at[hit], place.get("ROWS"))):
			hit = i
	return hit


func _walk(m: Dictionary, delta: float) -> void:
	var n := m.node as StageActor
	m.wait = float(m.wait) - delta
	if float(m.wait) > 0.0:
		return
	var goal: int = m.goal
	# Somepony got there first.
	if goal >= 0 and (out[goal] >= 0.0) != bool(m.lit):
		goal = -1
	if goal < 0:
		goal = _pick(m)
		m.goal = goal
		if goal < 0:
			n.clip(&"idle")
			m.wait = 0.4
			return
		var from := _flat(n.global_position)
		# On the walk's side of it.
		var to := at[goal] + Vector2(-signf(at[goal].x) * 1.3, 0.0)
		m.way = way(from, to, place.get("ROWS"))
	var pts: Array[Vector2] = m.way
	var p := _flat(n.global_position)
	if pts.is_empty():
		n.clip(&"idle")
		if not m.has("busy"):
			m.busy = LIGHTS_IN
			n.face(place.call("at", at[goal].x, at[goal].y))
			return
		m.busy = float(m.busy) - delta
		if float(m.busy) > 0.0:
			return
		m.erase("busy")
		m.goal = -1
		if bool(m.lit):
			out[goal] = -1.0
			_globes.multimesh.set_instance_color(goal, WARM)
			story.call("snd", "shine", n.global_position, -8.0, 12.0)
		else:
			_flame(m, true)
		return
	m.erase("busy")
	var to2 := pts[0]
	var step := PACE * delta
	if p.distance_to(to2) <= step:
		pts.pop_front()
	p = p.move_toward(to2, step)
	n.global_position = place.call("at", p.x, p.y)
	var d := to2 - p
	if d.length() > 0.05:
		n.rotation.y = lerp_angle(n.rotation.y, atan2(-d.x, -d.y), 1.0 - exp(-8.0 * delta))
	n.clip(&"trot")


# --- what is up there --------------------------------------------------------------------------------

func _sky() -> void:
	var gz: float = place.get("GZ")
	var luna := story.get("luna") as StageActor
	for m in men:
		(m.node as StageActor).clip(&"idle")
	var many := mini(int(story.call("sent")), 5)
	var eye: Vector3 = place.call("at", 1.4, gz + 20.0, 1.7)
	var up := _drawn(eye, many)
	await story.call("film", [
		{"time": 3.4, "setup": func() -> Dictionary:
			story.call("_put", luna, 1.9, gz + 17.0, 0.0, gz - 30.0)
			story.call("_you", 0.1, gz + 17.4, 0.0, gz - 30.0)
			(story.get("crowd") as Node3D).call("clear")
			for m in men:
				(m.node as Node3D).visible = false
			_night(1.0)
			for l in _omni:
				if is_instance_valid(l):
					l.light_energy = 0.0
			return {"from": eye + Vector3(-0.8, 0.2, 1.6), "to": eye + Vector3(-0.8, 0.1, 1.2), "look": place.call("at", 1.0, gz + 16.0, 1.9), "fov": 50.0}, "call": func() -> void:
				story.call("hush", true)
				HornGlow.cast(luna, 5.0)
				story.call("snd", "moon", luna.global_position, 0.0, 20.0)},
		{"from": eye, "to": eye + Vector3(0, 0.2, 0), "look": eye + Vector3(0, 1.5, -20.0), "look_to": eye + Vector3(0, 13.0, -20.0), "time": 7.4, "fov": 62.0, "call": func() -> void:
			_come_out(up, 1.6)
			story.call("after", 4.2, func() -> void: story.call("say", luna, "names" if many > 0 else "nonew", "My sister keeps the names. I keep these." if many > 0 else "Not one new one. Keep it so."))},
		story.call("face_shot", luna, 0.7, 2.9, 4.6, func() -> void:
			luna.express(&"sad", 0.2)
			story.call("after", 0.8, func() -> void: story.call("say", luna, "favor", "Some night you'll need a lamp out."))),
	], true)
	up.queue_free()
	story.call("hush", false)
	story.call("set_flag", "gala_dark")
	story.call("_you", 0.4, gz + 21.0, 0.0, gz + 24.0)
	story.call("_put", story.get("guide"), -1.4, gz + 23.6, 0.4, gz + 21.0)
	luna.visible = false


## One of them for each you sent, five at the most, over the hedges.
func _drawn(eye: Vector3, many: int) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	var star := StandardMaterial3D.new()
	star.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	star.albedo_color = Color(1.0, 0.98, 0.9)
	star.disable_fog = true
	var line := star.duplicate() as StandardMaterial3D
	line.albedo_color = Color(0.62, 0.68, 1.0, 0.75)
	line.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var dot := SphereMesh.new()
	dot.radius = 0.5
	dot.height = 1.0
	dot.radial_segments = 8
	dot.rings = 4
	dot.material = star
	for i in many:
		var one := Node3D.new()
		root.add_child(one)
		var side := (i - (many - 1) * 0.5) * 0.36
		var high := 0.60 + 0.13 * float(i % 2)
		one.global_position = eye + Vector3(sin(side) * cos(high), sin(high), -cos(side) * cos(high)) * 170.0
		one.look_at(eye, Vector3.UP, true)
		one.scale = Vector3.ONE * 9.5
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = dot
		mm.instance_count = PONY.size()
		var mesh := ImmediateMesh.new()
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, line)
		for j in PONY.size():
			var a := PONY[j]
			var b := PONY[(j + 1) % PONY.size()]
			mm.set_instance_transform(j, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * (0.17 if j % 3 else 0.25)), Vector3(a.x, a.y, 0)))
			var off := (b - a).orthogonal().normalized() * 0.022
			for q: Vector2 in [a + off, b + off, b - off, a + off, b - off, a - off]:
				mesh.surface_add_vertex(Vector3(q.x, q.y, 0))
		mesh.surface_end()
		line.cull_mode = BaseMaterial3D.CULL_DISABLED
		for what: Array in [["Stars", mm], ["Lines", mesh]]:
			var g: GeometryInstance3D
			if what[1] is MultiMesh:
				g = MultiMeshInstance3D.new()
				(g as MultiMeshInstance3D).multimesh = mm
			else:
				g = MeshInstance3D.new()
				(g as MeshInstance3D).mesh = mesh
			g.name = what[0]
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			g.visible = false
			one.add_child(g)
	return root


func _come_out(root: Node3D, wait: float) -> void:
	for i in root.get_child_count():
		var one := root.get_child(i)
		story.call("after", wait + 0.7 * i, func() -> void:
			(one.get_node(^"Stars") as Node3D).visible = true
			story.call("snd", "moon", player.global_position, -6.0, 20.0, 1.0 + 0.12 * i))
		story.call("after", wait + 0.7 * i + 0.4, func() -> void: (one.get_node(^"Lines") as Node3D).visible = true)
