extends Node3D
## THE LIGHT IN THE CRYSTAL CAVES (docs/AREA_CAVES.md): it goes where you look.
##
## A cut gem that has light in it can be leaned on (E). Its beam then follows her eyes: whatever is in
## the middle of the screen is where it goes, by way of a mirror if that is a mirror. What it rests on
## wakes (STEPS), and color runs out from there over the gray (shaders/cave.gdshaderinc wakes).
##
## ONE NUMBER IS THE WHOLE STATE: step(), how many of STEPS are done (story var caves_step). They go in
## order and none comes undone, so there is no wrong place to stop, save, sleep or walk out.

signal woke(step: int)

const GameProps := preload("res://world/game_props.gd")
const LayersScript := preload("res://world/collision_layers.gd")

const STEP_VAR := "caves_step"
## Where the cut gems stand (the caves' x and z), and which way each looks when its light comes on.
const GEMS: Array[Vector2] = [Vector2(-4.5, 12.5), Vector2(5.0, 21.5), Vector2(3.0, 46.5), Vector2(0.0, 64.0), Vector2(0.0, 87.5), Vector2(-4.0, 107.0),
	Vector2(14.0, 116.0), Vector2(-5.0, 122.5), Vector2(0.0, 144.0), Vector2(-15.0, 153.0), Vector2(16.0, 157.0), Vector2(9.0, 176.5)]
const FIRST_LOOK: Array[Vector3] = [Vector3(0.6, 0.05, -0.6), Vector3(-0.8, 0.1, 0.5), Vector3(-1, 0.15, 0.4), Vector3(-1, 0.2, 0.3), Vector3(-1, 0.1, 0.3), Vector3(0.5, 0.3, 1.0),
	Vector3(0.3, 0.1, 1.0), Vector3(0.9, 0.2, 0.3), Vector3(0.7, 0.1, 0.8), Vector3(0.6, 0.6, 0.8), Vector3(-0.2, 0.5, 1.0), Vector3(0.6, 0.3, -0.5)]
const HIGH := 1.65
## The one that is only there in the glass, and the stump on this side that stands for it.
const HERS := 6
const GATES: Array[Vector2] = [Vector2(0.0, 30.0), Vector2(0.0, 94.0), Vector2(0.0, 130.5), Vector2(0.0, 183.5)]
const EYE := 1.7
## The panes round the heart: x, z.
const PANES: Array[Vector2] = [Vector2(-18.5, 164.0), Vector2(11.5, 152.8), Vector2(-9.0, 176.0), Vector2(19.0, 168.0), Vector2(-15.5, 171.5)]
const HEART_AT := Vector3(0.0, 3.0, 164.0)

## What wakes, in order: [what, which, the gem that can reach it].
const STEPS: Array = [[&"gem", 1, 0], [&"gate", 0, 1], [&"gem", 3, 2], [&"gem", 4, 3], [&"gate", 1, 4], [&"gem", 6, 5], [&"gem", 7, 6], [&"gate", 2, 7],
	[&"gem", 9, 8], [&"gem", 10, 9], [&"gem", 11, 10], [&"heart", 0, 11], [&"pane", 0, -1], [&"pane", 1, -1], [&"pane", 2, -1], [&"pane", 3, -1], [&"pane", 4, -1]]
const HEART_STEP := 11
const PANES_FROM := 12
## Which light comes on by itself, at how many steps done.
const HANDED := {0: 0, 2: 2, 5: 5, 8: 8}
## The color that runs out when a step is done: x, z, how far, how fast; y above the floor.
const RUNS: Array = [[5.0, 21.5, 11.0, 6.0], [0.0, 24.0, 21.0, 9.0], [0.0, 64.0, 22.0, 10.0], [0.0, 80.0, 27.0, 11.0], [0.0, 94.0, 13.0, 9.0], [14.0, 116.0, 11.0, 6.0], [-5.0, 122.5, 11.0, 7.0],
	[4.0, 117.0, 24.0, 10.0], [-15.0, 153.0, 17.0, 9.0], [16.0, 157.0, 19.0, 9.0], [9.0, 176.5, 20.0, 10.0], [0.0, 163.0, 52.0, 13.0]]
const REST := 0.75
const LEAN_FROM := 2.9
## Within this of what it wants, the light helps itself over (degrees).
const HELP := 4.6
## And within this of it on the screen, whatever stands between it and the lens.
const HELP_EYE := 2.4
## This long on one step and what it wants calls louder (seconds).
const CALLS_AT := 40.0
## The light held this long on a gate that is shut: it says no, and shows what is still gray.
const NO_AFTER := 0.45
const TOLD := "caves_told"
const LIGHT := Color(1.0, 0.95, 0.80)
## The ways that grow: points at the caves' x and z, y the top of the stones.
const WAY_A: Array[Vector2] = [Vector2(2.6, 49.4), Vector2(0.6, 60.6)]
const WAY_B: Array[Vector2] = [Vector2(2.6, 67.2), Vector2(9.0, 74.0), Vector2(9.2, 78.0), Vector2(2.6, 84.8)]
const HALF := 1.9
## A stone reaches as far as the way does.
const STONE := Vector3(1.55, 1.0, 1.55)
## Little gray ones to find, off the way: x, z, height over the floor (or, under 0, below the roof).
const SLEEPERS: Array[Vector3] = [Vector3(7.0, 11.0, 0.0), Vector3(-7.0, 25.0, 0.0), Vector3(-11.5, 47.5, 0.0), Vector3(-6.0, 64.5, 0.0), Vector3(-9.0, 87.0, 0.0), Vector3(5.8, 105.0, 0.0),
	Vector3(-8.0, 111.5, 0.0), Vector3(-20.0, 160.0, 0.0), Vector3(17.5, 172.0, 0.0), Vector3(-4.0, 178.5, 0.0)]
const A_DAY := 4

var caves: Node3D
var ranch: Node3D
var player: CharacterBody3D
## Which gem she is leaning on; -1 none.
var on := -1
## Pays a sleeper's gem (caves_story.gd).
var found_one := Callable()
## Which pane has somepony in it now, for the light to look for (caves_story.gd). -1 none.
var pane := -1
## May the light rest on it? The one in the glass can say no (caves_story.gd).
var may_rest := Callable()

var _laid := false
var _step := 0
var _gems: Array[Dictionary] = []
var _gates: Array[Dictionary] = []
var _panes: Array[Dictionary] = []
var _heart: Dictionary = {}
var _sleep: Array[Dictionary] = []
var _stones := {}
var _rails := {}
var _lamps: Array[Dictionary] = []
var _wakes: Array[Dictionary] = []
var _dirty := true
var _rest := 0.0
var _stuck := 0.0
var _hum: AudioStreamPlayer3D
var _glass_rid := {}
var _paint_at := 0
## SHE WALKS UP AND LEANS IN ONE GO (2026-12-24, human_caves.gd: the light was dropped once to eight times a gem). E is
## pressed with the key for walking still down, and that counted as walking off 0.35 s later. While she leans she
## stands; walking off is a push of its own, after the keys have been up, or one that is kept up.
const PUSH_OFF := 0.16
const WALKED_UP := 1.2
var _keys_up := false
var _push := 0.0
## What the light in hand ends on now, for how long, and whether it has been answered.
var _end_on: Object
var _end_for := 0.0
var _answered := false
## How near the light in hand is to what it is after, 0 to 1.
var _close := 0.0
## One dull mark over the last gate for each pane.
var _marks: Array[Dictionary] = []
var _runners: Array[Dictionary] = []
var _stump_lamp: OmniLight3D
## How much of it is out (Marble's game, caves_again.gd): 1 none is lit.
var dark := 0.0


func setup(caves_: Node3D, ranch_: Node3D, player_: CharacterBody3D) -> void:
	name = "CaveLight"
	caves = caves_
	ranch = ranch_
	player = player_
	# The crystals at the mouth, out in the sun.
	_run((caves.get("MOUTH") as Vector3), 30.0, 0.0, true)
	_write()


func _story() -> Object:
	var gs: Object = ranch.get("_game_state")
	return gs.get("story") if gs != null else null


func step() -> int:
	return _step


func set_dark(k: float) -> void:
	if is_equal_approx(k, dark):
		return
	dark = k
	_dirty = true
	for l in _lamps:
		if int(l.at) <= _step:
			(l.l as OmniLight3D).light_energy = float(l.e) * (1.0 - k)


## How awake it is where she stands, for the air.
func lit_at(z: float) -> float:
	return _lit_at(z) * (1.0 - dark)


func _lit_at(z: float) -> float:
	if z < 34.0:
		return 0.55 if _step < 1 else (0.8 if _step < 2 else 1.0)
	if z < 97.0:
		return [0.15, 0.6, 0.9, 1.0][clampi(_step - 2, 0, 3)]
	if z < 133.0:
		return [0.15, 0.45, 0.75, 1.0][clampi(_step - 5, 0, 3)]
	return [0.0, 0.22, 0.42, 0.62, 1.0][clampi(_step - 8, 0, 4)]


## Nothing may grow where the gems, gates and ways are.
func in_the_way(x: float, z: float) -> bool:
	var p := Vector2(x, z)
	for g in GEMS:
		if g.distance_to(p) < 2.6:
			return true
	for g in GATES:
		if absf(z - g.y) < 2.0 and absf(x) < 3.4:
			return true
	for g in PANES:
		if g.distance_to(p) < 4.2:
			return true
	for s in SLEEPERS:
		if Vector2(s.x, s.y).distance_to(p) < 1.4:
			return true
	# The hole with somepony in it, and the floor before it (world/caves_eyes.gd).
	if Vector2(-5.8, 43.1).distance_to(p) < 4.8:
		return true
	return absf(z - 47.0) < 4.0 and absf(x) < 6.0 or absf(x) < 2.0 and z > 96.0 and z < 103.0


## Nothing big in or behind a pane: somepony has to stand there.
func by_a_pane(x: float, z: float, by: float) -> bool:
	return PANES.any(func(p: Vector2) -> bool:
		var back := p - (Vector2(0, 160.0) - p).normalized() * 1.7
		return p.distance_to(Vector2(x, z)) < by or back.distance_to(Vector2(x, z)) < by + 0.7)


# --- laying it out ------------------------------------------------------------------------------

func pieces() -> Array[Callable]:
	var out: Array[Callable] = []
	for i in GEMS.size():
		out.append(_lay_gem.bind(i))
	for i in GATES.size():
		out.append(_lay_gate.bind(i))
	for i in PANES.size():
		out.append(_lay_pane.bind(i))
	out.append(_lay_way.bind(0, WAY_A))
	out.append(_lay_way.bind(1, WAY_B))
	out.append(_lay_rest)
	out.append(_wake_up)
	return out


func _floor(x: float, z: float) -> float:
	return float(caves.call("h", x, z))


func _hue(room: int, k: int) -> Color:
	var l: Array = caves.get("HUE_A") if k % 2 == 0 else caves.get("HUE_B")
	return l[room]


func _room(z: float) -> int:
	var i := 0
	while i < 4 and z > float((caves.get("ENDS") as Array)[i]):
		i += 1
	return i


func _lay_gem(i: int) -> void:
	var p := GEMS[i]
	var n := GameProps.make(&"cv_turner")
	var y := _floor(p.x, p.y)
	(caves.get("root") if i == HERS else caves.call("holder", p.x, p.y) as Node3D).add_child(n)
	n.name = "Turner%d" % i
	n.position = Vector3(p.x, y, p.y)
	var hue := _hue(_room(p.y), i)
	var m: ShaderMaterial = caves.call("own_gem", hue)
	m.set_shader_parameter(&"glow", 1.7)
	caves.call("dress", n, true, m)
	caves.call("_solid", n.find_child("Cup", true, false).get_parent(), LayersScript.PROPS)
	var ball := _ball(n, 0.95, Vector3(0, HIGH, 0), "gem", i)
	_gems.append({"n": n, "at": Vector3(p.x, y + HIGH, p.y), "mat": m, "dir": FIRST_LOOK[i].normalized(), "lit": false, "rid": ball, "wake": 0.0, "hue": hue,
		"parts": [n.find_child("Gem", true, false), n.find_child("Claw", true, false)], "beam": [] as Array[MeshInstance3D], "end": null, "points": PackedVector3Array(), "bright": 0.0,
		"solid": _rids(n)})


static func _rids(n: Node) -> Array[RID]:
	var out: Array[RID] = []
	for b: Node in n.find_children("*", "CollisionObject3D", true, false):
		out.append((b as CollisionObject3D).get_rid())
	return out


func _ball(on_: Node3D, r: float, at: Vector3, meta: String, i: int) -> RID:
	var b := StaticBody3D.new()
	b.collision_layer = LayersScript.INTERACTION
	b.collision_mask = 0
	b.set_meta(StringName(meta), i)
	var cs := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = r
	cs.shape = s
	b.add_child(cs)
	on_.add_child(b)
	b.position = at
	return b.get_rid()


func _lay_gate(i: int) -> void:
	var p := GATES[i]
	var n := GameProps.make(&"cv_gate")
	(caves.call("holder", p.x, p.y) as Node3D).add_child(n)
	n.position = Vector3(p.x, _floor(p.x, p.y), p.y)
	var m: ShaderMaterial = caves.call("own_gem", _hue(mini(i, 3), 0))
	caves.call("dress", n, true, m)
	caves.call("_solid", n, LayersScript.PROPS)
	var rid := _ball(n, 1.0, Vector3(0, EYE, -0.35), "gate", i)
	var shut: Array[StaticBody3D] = []
	for b: Node in n.find_children("*", "StaticBody3D", true, false):
		if String(b.get_parent().name).begins_with("Gem"):
			shut.append(b)
	# No squeezing by, over or between while it is shut.
	var wall := StaticBody3D.new()
	wall.collision_layer = LayersScript.PROPS
	wall.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(7.0, 7.0, 0.5)
	cs.shape = bx
	cs.position.y = 3.0
	wall.add_child(cs)
	n.add_child(wall)
	shut.append(wall)
	_gates.append({"n": n, "at": n.position + Vector3(0, EYE, -0.35), "mat": m, "rid": rid, "shut": shut, "wake": 0.0, "open": false})
	if i == GATES.size() - 1:
		_lay_marks(n)


## How many are left, on the door itself.
func _lay_marks(gate: Node3D) -> void:
	var src := GameProps.make(&"cv_turner")
	var cut := (src.find_child("Gem", true, false) as MeshInstance3D).mesh
	src.free()
	for k in PANES.size():
		var mi := MeshInstance3D.new()
		mi.name = "Mark%d" % k
		mi.mesh = cut
		gate.add_child(mi)
		var a := deg_to_rad(144.0 - 27.0 * k)
		mi.position = Vector3(cos(a) * 2.82, 1.95 + sin(a) * 2.72, -0.78)
		mi.scale = Vector3.ONE * 0.5
		var m: ShaderMaterial = caves.call("own_gem", _pane_hue(k))
		m.set_shader_parameter(&"glow", 1.6)
		mi.set_surface_override_material(0, m)
		_marks.append({"n": mi, "mat": m, "wake": 0.0})


static func _pane_hue(i: int) -> Color:
	return Color.from_hsv(fmod(0.02 + i * 0.21, 1.0), 0.5, 1.0)


func _lay_pane(i: int) -> void:
	var p := PANES[i]
	var n := GameProps.make(&"cv_pane")
	(caves.get("root") as Node3D).add_child(n)
	n.position = Vector3(p.x, _floor(p.x, p.y), p.y)
	var to := Vector2(0, 160.0) - p
	n.rotation.y = atan2(to.x, to.y)
	var hue := _pane_hue(i)
	var m: ShaderMaterial = caves.call("own_gem", hue)
	caves.call("dress", n, true, m)
	caves.call("_solid", n, LayersScript.PROPS)
	var g: MeshInstance3D = caves.call("glass", Vector3.ZERO, Vector2(2.9, 4.8), Color(0.62, 0.66, 0.78), 0.12)
	g.reparent(n, false)
	g.position = Vector3(0, 2.4, 0.1)
	g.rotation = Vector3.ZERO
	# A room of its own behind it: she is in the glass, not out behind a wall.
	var box := MeshInstance3D.new()
	box.name = "Inside"
	box.mesh = _niche()
	var dark := ShaderMaterial.new()
	dark.shader = load("res://shaders/cave_niche.gdshader")
	dark.set_shader_parameter(&"hue", hue)
	box.material_override = dark
	box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(box)
	# And rock round that, from outside.
	var rock := MeshInstance3D.new()
	rock.name = "Back"
	rock.mesh = _shell(i)
	rock.material_override = caves.get("ground_mat")
	n.add_child(rock)
	var body := StaticBody3D.new()
	body.collision_layer = LayersScript.PROPS
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	cs.shape = rock.mesh.create_trimesh_shape()
	(cs.shape as ConcavePolygonShape3D).backface_collision = true
	body.add_child(cs)
	rock.add_child(body)
	var rid := _ball(n, 1.7, Vector3(0, 1.9, 0.2), "pane", i)
	_panes.append({"n": n, "at": n.position + Vector3(0, 1.9, 0), "mat": m, "rid": rid, "wake": 0.0, "glass": g, "hue": hue, "solid": _rids(n), "dark": dark})


## A hump of rock with a pane in the front of it.
static func _shell(seed_: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 60 + seed_
	var cut: Array[Vector2] = [Vector2(-1.15, -0.2), Vector2(-1.1, 0.4), Vector2(-1.0, 0.8), Vector2(-0.86, 1.0), Vector2(0.0, 1.09), Vector2(0.86, 1.0), Vector2(1.0, 0.8), Vector2(1.1, 0.4), Vector2(1.15, -0.2)]
	var rings: Array = []
	# How far back, half as wide as, how high.
	for r: Vector3 in [Vector3(-0.12, 1.98, 5.1), Vector3(-1.4, 2.25, 5.5), Vector3(-2.8, 1.95, 5.2), Vector3(-3.7, 1.15, 3.7)]:
		var ring := PackedVector3Array()
		for c in cut:
			var by := 0.0 if r.x > -0.5 else 0.22
			ring.append(Vector3(c.x * r.y + signf(c.x) * rng.randf() * by, c.y * r.z + rng.randf() * by, r.x - rng.randf() * by))
		rings.append(ring)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var put := func(a: Vector3, b: Vector3, c: Vector3) -> void:
		var g := rng.randf_range(0.33, 0.42)
		for v: Vector3 in [a, b, c]:
			st.set_color(Color(g, g, g + 0.05))
			st.add_vertex(v)
	for k in rings.size() - 1:
		for j in cut.size() - 1:
			put.call(rings[k][j], rings[k + 1][j], rings[k][j + 1])
			put.call(rings[k][j + 1], rings[k + 1][j], rings[k + 1][j + 1])
	var last: PackedVector3Array = rings[rings.size() - 1]
	for j in range(1, cut.size() - 1):
		put.call(last[0], last[j + 1], last[j])
	st.generate_normals()
	return st.commit()


## The inside of a crystal: a back, two sides, a floor and a top, open at the glass.
static func _niche() -> ArrayMesh:
	var w := 1.62
	var top := 4.95
	var deep := -2.7
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := [Vector3(-w, -0.4, 0.0), Vector3(w, -0.4, 0.0), Vector3(w, top, 0.0), Vector3(-w, top, 0.0),
		Vector3(-w * 0.86, 0.14, deep), Vector3(w * 0.86, 0.14, deep), Vector3(w * 0.8, top * 0.94, deep), Vector3(-w * 0.8, top * 0.94, deep)]
	c[0].y = 0.14
	c[1].y = 0.14
	for q: Array in [[4, 5, 6, 7], [0, 4, 7, 3], [5, 1, 2, 6], [0, 1, 5, 4], [7, 6, 2, 3]]:
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.set_uv(Vector2((c[q[k]] as Vector3).y / top, -(c[q[k]] as Vector3).z / -deep))
			st.add_vertex(c[q[k]])
	st.generate_normals()
	return st.commit()


func _lay_way(k: int, line: Array[Vector2]) -> void:
	var stones: Array[Node3D] = []
	var y := 0.0
	var gem: ShaderMaterial = caves.call("own_gem", _hue(1, k))
	gem.set_shader_parameter(&"own_wake", 1.0)
	gem.set_shader_parameter(&"glow", 0.8)
	var faces := PackedVector3Array()
	var n := 0
	for i in line.size() - 1:
		var a := line[i]
		var b := line[i + 1]
		var side := (b - a).normalized().orthogonal() * HALF
		var ya := _way_y(a)
		var yb := _way_y(b)
		var v := [Vector3(a.x + side.x, ya, a.y + side.y), Vector3(a.x - side.x, ya, a.y - side.y), Vector3(b.x + side.x, yb, b.y + side.y), Vector3(b.x - side.x, yb, b.y - side.y)]
		for t: int in [0, 1, 2, 1, 3, 2]:
			faces.append(v[t])
		# The corners, so there is no hole in a bend.
		# And broad where it leaves its ledge: a corner cut short is not a fall.
		for e: Vector2 in ([a, b] if i == line.size() - 2 else [a]):
			var r := HALF if e != line[0] and e != line[line.size() - 1] else 2.6
			for q in 6:
				var u := Vector2.from_angle(TAU * q / 6.0) * r
				var w := Vector2.from_angle(TAU * (q + 1) / 6.0) * r
				for c: Vector2 in [Vector2.ZERO, u, w]:
					faces.append(Vector3(e.x + c.x, _way_y(e), e.y + c.y))
		var d := a.distance_to(b)
		var many := maxi(2, roundi(d / 1.75))
		for j in many + (1 if i == line.size() - 2 else 0):
			var c := a.lerp(b, float(j) / many)
			var s := GameProps.make(&"cv_step")
			(caves.call("holder", c.x, c.y) as Node3D).add_child(s)
			s.name = "Stone%d_%d" % [k, n]
			s.position = Vector3(c.x + 0.16 * sin(n * 2.3), lerpf(ya, yb, float(j) / many) + 0.02 - 0.015 * (n % 3), c.y)
			s.rotation.y = n * 1.1
			s.scale = Vector3.ONE * 0.001
			s.visible = false
			caves.call("dress", s, true, gem)
			stones.append(s)
			n += 1
			if c == line[0] or c == line[line.size() - 1]:
				for sd: float in [-1.0, 1.0]:
					var e := s.duplicate() as Node3D
					s.get_parent().add_child(e)
					e.name = "Stone%d_%d" % [k, n]
					e.position += Vector3(side.x, -0.03, side.y) * sd * 1.15
					stones.append(e)
					n += 1
	var body := StaticBody3D.new()
	body.collision_layer = LayersScript.TERRAIN
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := ConcavePolygonShape3D.new()
	sh.backface_collision = true
	sh.set_faces(faces)
	cs.shape = sh
	cs.disabled = true
	body.add_child(cs)
	(caves.get("root") as Node3D).add_child(body)
	_stones[k] = stones
	_rails[k] = cs


func _way_y(p: Vector2) -> float:
	# Each end lies on its ledge.
	var y := 0.0
	if p.x > 8.0:
		return 0.1
	return maxf(y, _floor(p.x, p.y) if float(caves.call("gap", p.x, p.y)) < 0.05 else 0.0) + 0.05


func _lay_rest() -> void:
	_heart = {"at": HEART_AT, "wake": 0.0, "rid": _ball(caves.get("root"), 5.9, HEART_AT, "heart", 0)}
	# The sun, through a hole somepony fell in by.
	var g0: Vector3 = _gems[0].at
	var hole := Vector3(g0.x + 1.6, float(caves.call("roof", g0.x + 1.6, g0.z)) + 0.6, g0.z - 0.8)
	var shaft := _tube(0.85)
	(caves.get("root") as Node3D).add_child(shaft)
	_stretch(shaft, hole, g0 - (hole - g0).normalized() * 0.4)
	(shaft.material_override as ShaderMaterial).set_shader_parameter(&"strength", 0.55)
	caves.call("lamp", g0 + Vector3(0.6, 2.0, -0.4), Color(1.0, 0.9, 0.66), 9.0, 1.6)
	# Lamps that come with the color: x, z, up, room hue, range, energy, at how many steps.
	for l: Array in [[5.0, 21.5, 2.6, 0, 10.0, 1.2, 1], [-3.0, 24.0, 3.0, 1, 11.0, 1.1, 2], [0.0, 34.0, 2.6, 0, 9.0, 1.0, 2], [3.0, 47.0, 3.0, 0, 11.0, 1.1, 2], [0.0, 64.0, 3.0, 1, 14.0, 1.3, 3], [-9.0, 56.0, -4.0, 0, 18.0, 1.5, 3],
			[8.0, 76.0, 3.0, 0, 13.0, 1.2, 4], [-9.0, 77.0, -6.0, 1, 20.0, 1.6, 4], [0.0, 88.0, 3.2, 0, 12.0, 1.2, 4], [0.0, 97.5, 2.6, 0, 8.0, 0.9, 5], [-4.0, 107.0, 3.2, 0, 10.0, 1.0, 5], [14.0, 116.0, 3.0, 1, 10.0, 1.3, 6],
			[-5.0, 122.0, 3.0, 1, 11.0, 1.2, 7], [2.0, 113.0, 4.5, 0, 13.0, 1.1, 8], [0.0, 137.0, 2.8, 0, 9.0, 0.9, 8], [0.0, 144.0, 4.0, 0, 12.0, 1.0, 8], [-14.0, 154.0, 4.0, 0, 16.0, 1.4, 9], [15.0, 158.0, 4.0, 1, 17.0, 1.4, 10],
			[8.0, 174.0, 4.0, 0, 16.0, 1.4, 11], [0.0, 157.0, 9.0, 1, 26.0, 1.7, 12], [-10.0, 170.0, 8.0, 0, 20.0, 1.4, 12], [0.0, 166.0, 21.0, 1, 24.0, 1.6, 12], [0.0, 189.0, 3.0, 1, 9.0, 0.8, 17]]:
		var z: float = l[1]
		var c := _hue(_room(z), l[3]).lerp(Color.WHITE, 0.45)
		var y: float = l[2]
		if float(caves.call("gap", l[0], z)) < 0.2 and z < 183.0:
			y += _floor(l[0], z)
		elif z >= 183.0:
			y += _floor(0.0, 189.0)
		_lamps.append({"l": caves.call("lamp", Vector3(l[0], y, z), c, l[4], 0.0), "e": l[5], "at": l[6]})
	for i in SLEEPERS.size():
		var s := SLEEPERS[i]
		var n := GameProps.make(&"cv_shard_a")
		(caves.get("root") as Node3D).add_child(n)
		n.position = Vector3(s.x, _floor(s.x, s.y) - 0.05, s.y)
		n.rotation.y = i * 1.7
		n.scale = Vector3.ONE * 0.85
		var m: ShaderMaterial = caves.call("own_gem", Color.from_hsv(fmod(i * 0.29, 1.0), 0.55, 1.0))
		m.set_shader_parameter(&"glow", 1.4)
		caves.call("dress", n, true, m)
		_sleep.append({"n": n, "at": n.position + Vector3(0, 0.7, 0), "mat": m, "rid": _ball(n, 1.1, Vector3(0, 0.75, 0), "sleeper", i), "wake": 1.0, "gray": false})
	for b: Node in (caves.get("root") as Node3D).find_children("*", "StaticBody3D", true, false):
		if b.has_meta(&"glass"):
			_glass_rid[(b as StaticBody3D).get_rid()] = float(b.get_meta(&"glass"))
	_stump_lamp = caves.call("lamp", _post(HERS), LIGHT, 4.0, 0.0)
	_hum = AudioStreamPlayer3D.new()
	var hum := "res://assets/audio/scenes/caves/beam.wav"
	if ResourceLoader.exists(hum):
		var st := load(hum) as AudioStreamWAV
		st.loop_mode = AudioStreamWAV.LOOP_FORWARD
		st.loop_end = int(st.get_length() * st.mix_rate)
		_hum.stream = st
	_hum.volume_db = -60.0
	_hum.unit_size = 8.0
	_hum.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	(caves.get("root") as Node3D).add_child(_hum)


## Everything as she left it.
func _wake_up() -> void:
	_run(caves.call("at", 0.0, 1.0), 10.5, 0.0, true)
	_laid = true
	_light_gem(0, true)
	var st := _story()
	var was := clampi(int(st.call("get_var", STEP_VAR, 0)) if st != null else 0, 0, STEPS.size())
	for s in was:
		_do(s, true)
	_step = was
	_hand_on(true)
	for l in _lamps:
		if int(l.at) <= _step:
			(l.l as OmniLight3D).light_energy = float(l.e)
	_new_day()


# --- what wakes ---------------------------------------------------------------------------------

func _run(at: Vector3, far: float, speed: float, now := false) -> void:
	_wakes.append({"p": at, "r": far if now else 0.5, "to": far, "v": speed})
	_dirty = true


func _do(s: int, now: bool) -> void:
	var what: Array = STEPS[s]
	if s < RUNS.size():
		var r: Array = RUNS[s]
		_run(caves.call("place", Vector3(r[0], _floor(r[0], r[1]) + 1.5 if float(caves.call("gap", r[0], r[1])) < 0.5 else -3.0, r[1])), r[2], r[3], now)
	var i: int = what[1]
	match what[0]:
		&"gem":
			_light_gem(i, now)
			if i == 3:
				_grow(0, now)
			elif i == 4:
				_grow(1, now)
		&"gate":
			_open(i, now)
		&"pane":
			_panes[i].wake = 1.0
			_fill_pane(i)
			_marks[i].wake = 1.0
			if i == PANES.size() - 1:
				_open(3, now)
		&"heart":
			_heart.wake = 1.0


## The light is in hand from one room to the next: what a gate's eye has, the next gem gets.
func _hand_on(now: bool) -> void:
	for k: int in HANDED:
		var g: int = HANDED[k]
		if _step >= k and not bool(_gems[g].lit):
			_light_gem(g, now)
			_run(caves.call("at", GEMS[g].x, GEMS[g].y, 1.0), 5.0, 5.0, now)


func _light_gem(i: int, now: bool) -> void:
	var g := _gems[i]
	g.lit = true
	g.wake = 1.0
	if now:
		g.bright = 1.0
		# It still looks where it was left: on to the next.
		for s: Array in STEPS:
			if s[2] == i and _done(STEPS.find(s)):
				g.dir = _way_to(i, _target(STEPS.find(s)).at)
	else:
		_snd("caves/wake_%d" % (1 + i % 5), g.at, 0.0)
	_trace(i)


func _done(s: int) -> bool:
	return s < maxi(_step, int(_story().call("get_var", STEP_VAR, 0)) if _story() != null else 0)


func _open(i: int, now: bool) -> void:
	var g := _gates[i]
	if g.open:
		return
	g.open = true
	g.wake = 1.0
	for b: StaticBody3D in g.shut:
		b.collision_layer = 0
	var n: Node3D = g.n
	var tw: Tween = null if now else n.create_tween().set_parallel()
	for mi: MeshInstance3D in n.find_children("Gem*", "MeshInstance3D", true, false):
		# Each blade back into the arch it grew from.
		if now:
			mi.scale = Vector3.ONE * 0.24
			mi.visible = String(mi.name) != "GemEye"
			continue
		var k := String(mi.name).right(1).to_int()
		tw.tween_property(mi, "scale", Vector3.ONE * (0.24 if String(mi.name) != "GemEye" else 0.01), 0.7).set_delay(0.35 + 0.09 * k).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	if not now:
		_snd("caves/gate", g.at, 2.0)


func _grow(k: int, now: bool) -> void:
	(_rails[k] as CollisionShape3D).set_deferred(&"disabled", false)
	var i := 0
	for s: Node3D in _stones[k]:
		s.visible = true
		if now:
			s.scale = STONE
		else:
			var tw := s.create_tween()
			tw.tween_interval(0.13 * i)
			tw.tween_property(s, "scale", STONE, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			if i % 2 == 0:
				tw.parallel().tween_callback(_snd.bind("caves/grow_%d" % (1 + (i / 2) % 4), caves.call("place", s.position), -4.0))
		i += 1
	# Behind the glass they were put up with the rest: they grow there too.
	var b: Node3D = (caves.get("behind") as Dictionary).get(1)
	if b != null:
		for s: Node3D in b.find_children("Stone%d_*" % k, "Node3D", true, false):
			s.visible = true
			if now:
				s.scale = STONE
			else:
				var tw := s.create_tween()
				tw.tween_interval(0.13 * String(s.name).get_slice("_", 1).to_int())
				tw.tween_property(s, "scale", STONE, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## What step `s` is after: {at, rid, wake}.
func _target(s: int) -> Dictionary:
	if s >= STEPS.size():
		return {}
	var what: Array = STEPS[s]
	match what[0]:
		&"gem": return _gems[what[1]]
		&"gate": return _gates[what[1]]
		&"heart": return _heart
	return _panes[pane] if pane >= 0 else {}


## This step's light has rested where it wanted.
func _next() -> void:
	var s := _step
	_step += 1
	_rest = 0.0
	_stuck = 0.0
	if _story() != null:
		_story().call("set_var", STEP_VAR, _step)
	if STEPS[s][0] == &"pane":
		# The one it was found in, whichever that was.
		_panes[pane].wake = 1.0
		_fill_pane(pane)
		_snd("caves/wake_%d" % (1 + s % 5), _panes[pane].at, 2.0)
		send(_panes[pane].at, _gates[3].at + Vector3(0, 2.4, 0), _pane_hue(s - PANES_FROM), _light_mark.bind(s - PANES_FROM))
		if _step == STEPS.size():
			_open(3, false)
	else:
		_do(s, false)
	for l in _lamps:
		if int(l.at) == _step:
			create_tween().tween_property(l.l, "light_energy", float(l.e), 1.6)
	_hand_later()
	woke.emit(s)


## Lit for good: the glass and all behind it full of its color.
func _fill_pane(i: int) -> void:
	(_panes[i].glass.material_override as ShaderMaterial).set_shader_parameter(&"tint", (_panes[i].hue as Color).lightened(0.4))
	(_panes[i].dark as ShaderMaterial).set_shader_parameter(&"wake", 1.0)


func _light_mark(k: int) -> void:
	_marks[k].wake = 1.0
	_snd("caves/wake_%d" % (1 + k % 5), _gates[3].at, 2.0)


func _hand_later() -> void:
	await get_tree().create_timer(1.3, false).timeout
	if is_instance_valid(caves):
		_hand_on(false)


# --- leaning ------------------------------------------------------------------------------------

## Where she stands to lean on it: her own gem, or the stump.
func _post(i: int) -> Vector3:
	var g: Vector3 = _gems[i].at
	return Vector3(16.0 - g.x, g.y, g.z) if i == HERS else g


func _near(from: Vector3) -> int:
	if not _laid or not bool(caves.get("inside")):
		return -1
	var p: Vector3 = caves.call("local", from)
	for i in _gems.size():
		if bool(_gems[i].lit) and Vector2(_post(i).x - p.x, _post(i).z - p.z).length() < LEAN_FROM and absf(_post(i).y - HIGH - p.y) < 2.0:
			return i
	return -1


func offer(from: Vector3) -> String:
	if Cinematic.is_playing():
		return ""
	if on >= 0:
		return "let go"
	var i := _near(from)
	return "" if i < 0 else ("lean on nothing" if i == HERS else "lean on it")


func use() -> bool:
	if offer(player.global_position) == "":
		return false
	if on >= 0:
		let_go()
		return true
	on = _near(player.global_position)
	_push = 0.0
	_keys_up = false
	player.set("speed_mult", 0.0)
	_snd("caves/lean", _gems[on].at, -4.0)
	_end_on = null
	_end_for = 0.0
	_look_level(true)
	if _hum.stream != null:
		_hum.play()
	tell(1, "The light goes where you look.")
	return true


## Once in a game, the first time there is something new to do: bit `what` of TOLD.
func tell(what: int, words: String) -> void:
	var st := _story()
	if st == null or not ranch.has_method("_toast"):
		return
	var had := int(st.call("get_var", TOLD, 0))
	if had & what == 0:
		st.call("set_var", TOLD, had | what)
		ranch.call("_toast", words)


func let_go() -> void:
	if on < 0:
		return
	on = -1
	_look_level(false)
	player.set("speed_mult", 1.0)
	_rest = 0.0
	_close = 0.0
	_end_on = null
	create_tween().tween_property(_hum, "volume_db", -60.0, 0.4)


## THE LIGHT GOES WHERE SHE LOOKS, so the view may not look anywhere by itself. With the last gem right behind her, as she comes
## to it, the lens climbed over it and looked at the floor, 46 degrees off the heart she was turned to, till she looked up past
## 12 degrees and it all swung round (human_caves.gd: never done in 60 s by either hand, 2027-01-02).
func _look_level(yes: bool) -> void:
	# (Each asked first whether it is still there: the ranch may be on its way out too.)
	var rig: Variant = ranch
	for of: StringName in [&"hunt", &"encounters", &"rig"]:
		if not is_instance_valid(rig):
			return
		rig = (rig as Object).get(of)
	if is_instance_valid(rig):
		(rig as Object).set("keep_level", yes)


func _physics_process(delta: float) -> void:
	if not _laid or player == null:
		return
	_run_on(delta)
	_waves(delta)
	if not bool(caves.get("inside")):
		let_go()
		return
	_stuck += delta
	if on >= 0:
		# (Set again every tick: the Gallop Shoes may run out meanwhile.)
		player.set("speed_mult", 0.0)
		var moving := Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back").length() > 0.35
		_keys_up = _keys_up or not moving
		_push = _push + delta if moving else 0.0
		if _push > (PUSH_OFF if _keys_up else WALKED_UP) or Cinematic.is_playing() or _near(player.global_position) != on:
			let_go()
	if on >= 0:
		_aim(delta)
		_answer(delta)
	if on >= 0:
		var d := caves.call("dir_to_world", _gems[on].dir) as Vector3
		if on == HERS:
			d.z = -d.z
		var yaw := atan2(-d.x, -d.z)
		player.call("face", lerp_angle((player.get("visuals") as Node3D).rotation.y, yaw, 0.2))
		_hum.position = _gems[on].at
		_hum.volume_db = lerpf(_hum.volume_db, -9.0, 0.1)
		_hum.pitch_scale = 1.0 + 0.5 * _rest / REST
	else:
		# One a tick is looked at again: a gate opens, a stone grows.
		var i := Engine.get_physics_frames() % _gems.size()
		if bool(_gems[i].lit):
			_trace(i)
	_shine(delta)


## The light goes to the middle of the screen.
func _aim(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var from := cam.global_position
	var look := -cam.global_basis.z
	var post: Vector3 = caves.call("place", _post(on))
	var skip: Array[RID] = [player.get_rid()]
	skip.append_array(_glass_rid.keys())
	skip.append_array(_gems[on].solid)
	var q := PhysicsRayQueryParameters3D.create(from + look * (maxf((post - from).dot(look), 0.0) + 0.8), from + look * 90.0, LayersScript.WORLD, skip)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var to: Vector3 = caves.call("local", hit.position if not hit.is_empty() else from + look * 60.0)
	if on == HERS:
		to.x = 16.0 - to.x
	var want := (to - (_gems[on].at as Vector3)).normalized()
	# A little help, near what it is after.
	var t := _target(_step)
	if not t.is_empty() and (STEPS[_step][2] == on or STEPS[_step][2] < 0):
		var there := _way_to(on, t.at)
		# What it wants may be behind a post or a cart from here and in plain sight of the gem.
		var seen: Vector3 = t.at
		if on == HERS:
			seen.x = 16.0 - seen.x
		elif there.angle_to((seen - (_gems[on].at as Vector3)).normalized()) > 0.05:
			seen.x = 22.0 - seen.x
		var eye := look.angle_to((caves.call("place", seen) as Vector3) - from)
		if rad_to_deg(want.angle_to(there)) < HELP or rad_to_deg(eye) < HELP_EYE:
			want = there
		_close = clampf(1.0 - rad_to_deg((_gems[on].dir as Vector3).angle_to(there)) / 24.0, 0.0, 1.0)
	else:
		_close = 0.0
	want.y = clampf(want.y, -0.75, 0.9)
	var dir: Vector3 = _gems[on].dir
	var k := clampf(delta * 11.0, 0.0, 1.0)
	_gems[on].dir = dir.slerp(want, k).normalized() if dir.angle_to(want) < 3.0 and dir.angle_to(want) > 0.0005 else want
	var on_it := _trace(on)
	if on_it and (not may_rest.is_valid() or bool(may_rest.call(_step))):
		_rest += delta
		t.wake = maxf(float(t.get("wake", 0.0)), _rest / REST)
		if _rest >= REST:
			_next()
	else:
		_rest = maxf(_rest - delta * 1.5, 0.0)


## What the light in hand rests on says yes (_aim) or no: never nothing.
func _answer(delta: float) -> void:
	var end: Object = _gems[on].get("on") if on >= 0 else null
	if not is_instance_valid(end) or end != _end_on:
		_end_on = end if is_instance_valid(end) else null
		_end_for = 0.0
		_answered = false
		return
	_end_for += delta
	if _answered or _end_for < NO_AFTER or _step >= STEPS.size():
		return
	var t := _target(_step)
	if not t.is_empty() and t.rid == (end as CollisionObject3D).get_rid() and (STEPS[_step][2] == on or STEPS[_step][2] < 0):
		return
	if end.has_meta(&"gate") and not bool(_gates[int(end.get_meta(&"gate"))].open):
		_answered = true
		_refuse(int(end.get_meta(&"gate")))
	elif end.has_meta(&"gem") and not bool(_gems[int(end.get_meta(&"gem"))].lit) or end.has_meta(&"pane") and float(_panes[int(end.get_meta(&"pane"))].wake) < 1.0:
		_answered = true
		_snd("caves/tick", _gems[on].points[_gems[on].points.size() - 1], 0.0, 0.62)


## A shut gate: its blades knock together, and what light it was given runs off to what is still gray.
func _refuse(i: int) -> void:
	var g := _gates[i]
	_snd("caves/tick", g.at, 5.0, 0.55)
	for mi: MeshInstance3D in (g.n as Node3D).find_children("Gem*", "MeshInstance3D", true, false):
		var tw := mi.create_tween()
		tw.tween_property(mi, "scale", Vector3.ONE * 0.94, 0.06)
		tw.tween_property(mi, "scale", Vector3.ONE * 1.03, 0.07)
		tw.tween_property(mi, "scale", Vector3.ONE, 0.10)
	if i == GATES.size() - 1:
		for m in _marks:
			if float(m.wake) < 1.0:
				m.flash = 1.0
	var t := _target(_step)
	if not t.is_empty() and _runners.is_empty():
		send(g.at, t.at, LIGHT, func() -> void:
			t.flash = 1.0
			_snd("caves/wake_%d" % (1 + _step % 5), t.at, -4.0))


## A spark goes from one place to another, color sliding over the rock under it. Returns how long it takes.
func send(from: Vector3, to: Vector3, hue: Color, then := Callable(), fast := 13.0) -> float:
	var n := MeshInstance3D.new()
	n.mesh = (_marks[0].n as MeshInstance3D).mesh
	n.scale = Vector3.ONE * 0.34
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m: ShaderMaterial = caves.call("own_gem", hue)
	m.set_shader_parameter(&"own_wake", 1.0)
	m.set_shader_parameter(&"glow", 3.0)
	n.set_surface_override_material(0, m)
	(caves.get("root") as Node3D).add_child(n)
	n.position = from
	caves.call("lamp", Vector3.ZERO, hue.lerp(Color.WHITE, 0.4), 6.0, 1.4, n)
	# Round the great crystal, not through it.
	var mid := (from + to) * 0.5
	var c := Vector2(HEART_AT.x, HEART_AT.z)
	var a := Vector2(from.x, from.z)
	var b := Vector2(to.x, to.z)
	var by := Geometry2D.get_closest_point_to_segment(c, a, b)
	if a.distance_to(c) > 7.0 and b.distance_to(c) > 7.0 and by.distance_to(c) < 9.0:
		var side := (by - c).normalized() if by.distance_to(c) > 0.3 else (b - a).normalized().orthogonal()
		var off := side * (9.0 - by.distance_to(c)) * 2.0
		mid += Vector3(off.x, 0, off.y)
	var w := {"p": caves.call("place", from), "r": 2.4, "to": 2.4, "v": 0.0}
	_wakes.append(w)
	var long := maxf(from.distance_to(mid) + mid.distance_to(to), 1.0) / fast
	_runners.append({"n": n, "a": from, "m": mid, "b": to, "t": 0.0, "long": long, "w": w, "then": then})
	return long


func _run_on(delta: float) -> void:
	for r: Dictionary in _runners.duplicate():
		r.t = minf(float(r.t) + delta / float(r.long), 1.0)
		var k := smoothstep(0.0, 1.0, float(r.t))
		var p := (r.a as Vector3).lerp(r.m, k).lerp((r.m as Vector3).lerp(r.b, k), k)
		(r.n as Node3D).position = p
		(r.n as Node3D).rotate_y(delta * 5.0)
		r.w.p = caves.call("place", Vector3(p.x, _floor(p.x, p.z) + 0.6, p.z))
		_dirty = true
		if float(r.t) >= 1.0:
			_runners.erase(r)
			_wakes.erase(r.w)
			(r.n as Node3D).queue_free()
			if (r.then as Callable).is_valid():
				(r.then as Callable).call()


## From gem `i` to a place: straight, or off the long glass when the spire is in the way.
func _way_to(i: int, to: Vector3) -> Vector3:
	if i == 3 and to.z > 70.0 and to.x < 11.0:
		to.x = 22.0 - to.x
	return (to - (_gems[i].at as Vector3)).normalized()


## Draw gem `i`'s light to wherever it goes. True if it ends on what this step is after.
func _trace(i: int) -> bool:
	var g := _gems[i]
	var from: Vector3 = g.at
	var dir: Vector3 = g.dir
	var pts := PackedVector3Array([from])
	var skip: Array[RID] = []
	skip.append_array(g.solid)
	# His and hers: the light goes through the great glass as if it were air.
	if i == 5 or i == HERS:
		for r: RID in _glass_rid:
			if is_equal_approx(_glass_rid[r], 8.0):
				skip.append(r)
	var space := get_world_3d().direct_space_state
	var got := false
	var end: Object = null
	for k in 5:
		var a: Vector3 = caves.call("place", from)
		var b: Vector3 = caves.call("place", from + dir * 90.0)
		var q := PhysicsRayQueryParameters3D.create(a, b, LayersScript.WORLD | LayersScript.INTERACTION, skip)
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			pts.append(from + dir * 90.0)
			break
		var at: Vector3 = caves.call("local", hit.position)
		end = hit.collider
		if end.has_meta(&"glass") and _glass_rid.has(hit.rid):
			pts.append(at)
			var n: Vector3 = caves.call("dir_to_local", hit.normal)
			dir = dir.bounce(n.normalized())
			from = at + dir * 0.06
			continue
		pts.append(_touch(at, dir, end, a, b, skip))
		break
	g.on = end
	g.points = pts
	var last := pts[pts.size() - 1]
	if end != null and _step < STEPS.size():
		var t := _target(_step)
		got = not t.is_empty() and t.rid == (end as CollisionObject3D).get_rid() and (STEPS[_step][2] == i or STEPS[_step][2] < 0)
	if on == i:
		if end != null and end.has_meta(&"sleeper"):
			_wake_sleeper(int(end.get_meta(&"sleeper")))
		_paint(last)
	_draw_beam(g, i)
	return got


## Where the light is drawn to: what it wakes is a ball round the thing, the light goes on to the thing.
func _touch(at: Vector3, dir: Vector3, end: Object, a: Vector3, b: Vector3, skip: Array[RID]) -> Vector3:
	var body := end as CollisionObject3D
	if body == null or body.collision_layer & LayersScript.WORLD != 0:
		return at
	var q := PhysicsRayQueryParameters3D.create(a, b, LayersScript.WORLD, skip)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var mid: Vector3 = caves.call("local", body.global_position)
	var past := maxf((mid - at).dot(dir), 0.0)
	if not hit.is_empty():
		var on_it: Vector3 = caves.call("local", hit.position)
		if on_it.distance_to(at) < past + 1.2:
			return on_it
	return at + dir * past


## Color wherever it has been: a patch at a time, the oldest going gray again.
const PAINTS := 14
var _paints: Array[Dictionary] = []
func _paint(l: Vector3) -> void:
	var w: Vector3 = caves.call("place", l)
	for p in _paints:
		if (p.p as Vector3).distance_to(w) < 1.7:
			return
	if _paints.size() < PAINTS:
		var n := {"p": w, "r": 0.3, "to": 3.4, "v": 5.0}
		_paints.append(n)
		_wakes.append(n)
	else:
		var n := _paints[_paint_at % PAINTS]
		_paint_at += 1
		n.p = w
		n.r = 0.3
	_dirty = true


func _waves(delta: float) -> void:
	for w in _wakes:
		if float(w.r) < float(w.to):
			w.r = minf(float(w.r) + float(w.v) * delta, float(w.to))
			_dirty = true
	if _dirty:
		_write()


func _write() -> void:
	_dirty = false
	var a := PackedVector4Array()
	a.resize(48)
	for i in mini(_wakes.size(), 48):
		var p: Vector3 = _wakes[i].p
		a[i] = Vector4(p.x, p.y, p.z, float(_wakes[i].r) * (1.0 - dark) - 2.0 * dark)
	for m: ShaderMaterial in [caves.get("rock_mat"), caves.get("ground_mat"), caves.get("gem_mat"), caves.get("heart_mat")]:
		if m == null:
			continue
		m.set_shader_parameter(&"wakes", a)
		m.set_shader_parameter(&"wake_count", mini(_wakes.size(), 48))


# --- drawing it ---------------------------------------------------------------------------------

func _tube(r: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = 1.0
	c.radial_segments = 14
	c.rings = 1
	c.cap_top = false
	c.cap_bottom = false
	mi.mesh = c
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/cave_beam.gdshader")
	m.set_shader_parameter(&"tint", LIGHT)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _stretch(mi: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var y := b - a
	var l := y.length()
	mi.visible = l > 0.05
	if l < 0.05:
		return
	y /= l
	var x := y.cross(Vector3(0.21, 0.3, 0.93)).normalized()
	mi.transform = Transform3D(Basis(x, y * l, x.cross(y)), (a + b) * 0.5)
	(mi.material_override as ShaderMaterial).set_shader_parameter(&"length_m", l)


func _draw_beam(g: Dictionary, i: int) -> void:
	var pts: PackedVector3Array = g.points
	var segs: Array = []
	for k in pts.size() - 1:
		segs.append([pts[k], pts[k + 1]])
	# And the same again in the glass that room has.
	var plane := 8.0 if i in [5, 6, 7] else (11.0 if i in [3, 4] else 0.0)
	if plane > 0.0:
		for k in pts.size() - 1:
			# Hers starts behind the glass: there is no second one on this side, coming out of nothing.
			if i == HERS:
				if pts[k + 1].x < plane and pts[k].x > plane:
					var cut := pts[k].lerp(pts[k + 1], (pts[k].x - plane) / (pts[k].x - pts[k + 1].x))
					segs.append([Vector3(2.0 * plane - cut.x, cut.y, cut.z), Vector3(2.0 * plane - pts[k + 1].x, pts[k + 1].y, pts[k + 1].z)])
				continue
			segs.append([Vector3(2.0 * plane - pts[k].x, pts[k].y, pts[k].z), Vector3(2.0 * plane - pts[k + 1].x, pts[k + 1].y, pts[k + 1].z)])
	var beam: Array[MeshInstance3D] = g.beam
	while beam.size() < segs.size():
		var t := _tube(0.17)
		(caves.get("root") as Node3D).add_child(t)
		(t.material_override as ShaderMaterial).set_shader_parameter(&"tint", LIGHT.lerp(g.hue, 0.35))
		beam.append(t)
	for k in beam.size():
		if k < segs.size():
			_stretch(beam[k], segs[k][0], segs[k][1])
		else:
			beam[k].visible = false
	if g.end == null:
		g.end = caves.call("lamp", Vector3.ZERO, LIGHT, 5.5, 0.6)
		# Where the light in hand falls, to be seen past her own ears.
		var spot := _tube(1.0)
		var ball := SphereMesh.new()
		ball.radius = 0.55
		ball.height = 1.1
		spot.mesh = ball
		(spot.material_override as ShaderMaterial).set_shader_parameter(&"strength", 1.5)
		spot.visible = false
		(caves.get("root") as Node3D).add_child(spot)
		g.spot = spot
	(g.spot as MeshInstance3D).position = pts[pts.size() - 1]
	(g.end as OmniLight3D).position = pts[pts.size() - 1] - (pts[pts.size() - 1] - pts[pts.size() - 2]).normalized() * 0.5
	var d: Vector3 = g.dir
	# What stands behind the glass looks the same way (it hangs in a room turned over).
	if not g.has("twin"):
		var b: Dictionary = caves.get("behind")
		if b.size() == 3:
			g.twin = true
			for h: Node3D in b.values():
				var t := h.find_child("Turner%d" % i, true, false)
				if t != null:
					g.parts.append_array([t.find_child("Gem", true, false), t.find_child("Claw", true, false)])
	for n: Node3D in g.parts:
		if n != null:
			n.rotation = Vector3(-asin(clampf(d.y, -1.0, 1.0)), atan2(d.x, d.z), 0.0)
			if String(n.name).begins_with("Claw"):
				n.rotation.x = 0.0


## The gems' own light, and the one the light is after, breathing in the dark.
func _shine(delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var after := _target(_step)
	for g in _gems:
		if bool(g.lit) and float(g.bright) < 1.0:
			g.bright = minf(float(g.bright) + delta * 1.6, 1.0)
		for b: MeshInstance3D in g.beam:
			(b.material_override as ShaderMaterial).set_shader_parameter(&"strength", (1.0 - dark) * float(g.bright) * (1.7 if on >= 0 and _gems[on] == g else 0.62))
		if g.get("spot") != null:
			(g.spot as MeshInstance3D).visible = on >= 0 and _gems[on] == g
			(g.end as OmniLight3D).light_energy = (1.7 if (g.spot as MeshInstance3D).visible else 0.6) * (1.0 - dark)
	# The one that has the light to give breathes too, until she has hold of it. (Gem 10 sees only pane 3:
	# scenes/test/caves_stand.gd.)
	var giver: int = STEPS[_step][2] if _step < STEPS.size() else -1
	for k in _gems.size():
		if bool(_gems[k].lit):
			var gives := on < 0 and (k == giver or giver == -1 and _step >= PANES_FROM and _step < STEPS.size() and k >= 8 and (k != 10 or pane == 3))
			(_gems[k].mat as ShaderMaterial).set_shader_parameter(&"glow", 1.7 + (1.3 * (0.5 + 0.5 * sin(t * 3.4)) if gives else 0.0))
	_stump_lamp.light_energy = 0.9 + 0.5 * sin(t * 3.4) if giver == HERS and on != HERS else 0.0
	var late := _stuck > CALLS_AT
	var breath := 0.5 + 0.5 * sin(t * (4.0 if late else 2.6))
	for l: Array in [_gems, _gates, _panes, _sleep, _marks]:
		for g: Dictionary in l:
			var w := float(g.wake)
			if is_same(g, after) and _rest <= 0.0:
				w = 0.16 + (0.34 if late else 0.14) * breath + 0.34 * _close
				g.wake = 0.0
			w = clampf(maxf(w * (1.0 - dark), _flash(g, delta)), 0.0, 1.0)
			(g.mat as ShaderMaterial).set_shader_parameter(&"own_wake", w)
			if g.has("dark") and (float(g.wake) < 1.0 or dark > 0.0 or bool(g.get("was_dark", false))):
				g.was_dark = dark > 0.0
				(g.dark as ShaderMaterial).set_shader_parameter(&"wake", w if float(g.wake) >= 1.0 else w * 0.55)
	# The great one asks, once the last light is on it.
	var asks := 0.0
	if _step == HEART_STEP:
		asks = 0.12 + (0.45 if late else 0.30) * breath + 0.3 * _close
		asks = maxf(asks, maxf(float(_heart.wake), _flash(_heart, delta)))
	if caves.get("heart_mat") != null:
		(caves.get("heart_mat") as ShaderMaterial).set_shader_parameter(&"asks", asks)
	# What it wants, out loud: the great one from the first, the rest after a good while.
	var every := 9.0 if late else (5.0 if _step == HEART_STEP and on < 0 else 0.0)
	if every > 0.0 and _stuck > 2.0 and fmod(_stuck, every) < delta and not after.is_empty():
		_snd("caves/wake_%d" % (1 + _step % 5), after.at, -7.0)


static func _flash(g: Dictionary, delta: float) -> float:
	var f := float(g.get("flash", 0.0))
	if f > 0.0:
		g.flash = maxf(f - delta * 1.1, 0.0)
	return f


# --- the little gray ones --------------------------------------------------------------------------

var _day := -1
func new_day(day: int) -> void:
	if day != _day:
		_day = day
		if _laid:
			_new_day()


## Which are gray today, less those she has lit since.
func _new_day() -> void:
	var st := _story()
	var had: Array = st.call("get_var", "caves_gems", []) if st != null else []
	var rng := RandomNumberGenerator.new()
	rng.seed = 700 + maxi(_day, 0)
	var order := range(SLEEPERS.size())
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var k: int = order[i]
		order[i] = order[j]
		order[j] = k
	# (Nothing in here goes gray once the one in the glass is out of it for good: caves_copy.gd.)
	var drinks := st == null or int(st.call("get_var", "caves_copy", 0)) != 4
	for i in SLEEPERS.size():
		var gray := order.find(i) < A_DAY and drinks and not had.has("%d:%d" % [_day, i])
		_sleep[i].gray = gray
		_sleep[i].wake = 0.0 if gray else 1.0


func _wake_sleeper(i: int) -> void:
	var s := _sleep[i]
	if not bool(s.gray):
		return
	s.gray = false
	s.wake = 1.0
	_snd("caves/wake_%d" % (1 + i % 5), s.at, 0.0)
	var st := _story()
	if st != null:
		var had: Array = (st.call("get_var", "caves_gems", []) as Array).filter(func(k: Variant) -> bool: return str(k).begins_with("%d:" % _day))
		had.append("%d:%d" % [_day, i])
		st.call("set_var", "caves_gems", had)
	if found_one.is_valid():
		found_one.call(i)


## The top of the grown way at a place, or NAN.
func board(x: float, z: float) -> float:
	for k: int in _rails:
		if (_rails[k] as CollisionShape3D).disabled:
			continue
		var line := WAY_A if k == 0 else WAY_B
		for i in line.size() - 1:
			if Geometry2D.get_closest_point_to_segment(Vector2(x, z), line[i], line[i + 1]).distance_to(Vector2(x, z)) < HALF:
				return 0.08
	return NAN


func _snd(id: String, l: Vector3, db := 0.0, pitch := 1.0) -> void:
	var path := "res://assets/audio/scenes/%s.wav" % id
	if not ResourceLoader.exists(path) or not is_inside_tree():
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = load(path)
	p.volume_db = db
	p.pitch_scale = pitch
	p.unit_size = 11.0
	p.max_distance = 80.0
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	add_child(p)
	p.global_position = caves.call("place", l)
	p.finished.connect(p.queue_free)
	p.play()


## (Never leave her rooted: the caves may go while she leans.)
func _exit_tree() -> void:
	_look_level(false)
	if on >= 0 and is_instance_valid(player):
		player.set("speed_mult", 1.0)
