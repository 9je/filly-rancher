extends Node3D
## THE LINE: one stretch of railway where the train stands still and the desert goes by (`v` metres a
## second toward -x). The second half of the ride out, the handcar and the car roofs are all played
## here (world/appleloosa.gd, world/apple_story.gd): a body on a thing that does not move cannot slide
## off it or fall through it.
##
## Everything beside the track lives in a ring of strips, each wrapped back to the front when it has
## gone by. `s` is how far the train has come.

const GameProps := preload("res://world/game_props.gd")
const TRACK := 6.0
const STRIP := 60.0
const STRIPS := 10
const FAR := 1080.0
## The other track, for the handcar.
const SECOND_Z := 5.0

var town: Node3D
var v := 0.0
var s := 0.0
var _rails: Node3D
var _strips: Array[Node3D] = []
var _far: Array[Array] = []
var _tube: MeshInstance3D
var _tube_x := 1e9
## Things the desert brings: [node, x]. Whoever put them there takes them away.
var coming: Array[Array] = []


func setup(town_: Node3D) -> void:
	name = "Line"
	town = town_
	visible = false


func pieces() -> Array[Callable]:
	var out: Array[Callable] = [_lay]
	for i in STRIPS:
		out.append(_strip.bind(i))
	out.append(_mesas)
	return out


func _lay() -> void:
	add_child(town.flat_desert(town.C_DIRT, -0.1))
	_rails = Node3D.new()
	add_child(_rails)
	town.rails(_rails, -240.0, 300.0, 0.0)
	town.rails(_rails, -240.0, 300.0, SECOND_Z)
	# Something under her hooves, should she come off.
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	cs.shape = WorldBoundaryShape3D.new()
	body.add_child(cs)
	add_child(body)
	body.position.y = -0.05
	_body = cs
	_body.disabled = true
	_tube = town.black_box(Vector3(200.0, 9.0, 7.0), Vector3(0, 3.8, 0))
	add_child(_tube)
	_tube.visible = false


var _body: CollisionShape3D


func _strip(i: int) -> void:
	var n := Node3D.new()
	add_child(n)
	_strips.append(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 700 + i
	for row: Array in [[&"ap_scrub", 34, 0.7, 1.5, 5.5], [&"ap_rock", 9, 0.4, 1.7, 8.0], [&"cactus", 8, 0.9, 1.7, 8.0]]:
		var xfs := []
		for k: int in row[1]:
			var side := -1.0 if k % 2 else 1.0
			var z: float = side * (float(row[4]) + pow(rng.randf(), 1.7) * 62.0) + (SECOND_Z if side > 0.0 else 0.0)
			xfs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(row[2], row[3])), Vector3(rng.randf() * STRIP, -0.08, z)))
		town.many(n, row[0], xfs, 0.0, 400.0, false)
	for k in 2:
		var p := GameProps.make(&"ap_pole")
		n.add_child(p)
		p.position = Vector3(15.0 + k * 30.0, -0.1, -5.4)
	# Pale tracks and dark patches, so the ground is seen to move.
	for k in 7:
		var q := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 1.0
		cy.bottom_radius = 1.0
		cy.height = 0.02
		cy.radial_segments = 22
		q.mesh = cy
		q.material_override = _patch(k % 3)
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(q)
		var side := -1.0 if k % 2 else 1.0
		var z := side * rng.randf_range(9.0, 48.0)
		q.position = Vector3(rng.randf() * STRIP, -0.085, z)
		q.scale = Vector3(rng.randf_range(4.0, 13.0), 1.0, rng.randf_range(1.6, 4.4))


static var _patches: Array[Material] = []
func _patch(k: int) -> Material:
	if _patches.is_empty():
		for c: Color in [town.C_WORN, town.C_RUT, town.C_SAGE]:
			var m := StandardMaterial3D.new()
			m.albedo_color = c
			_patches.append(ToonStyler.to_toon(m, ToonStyler.PRESETS[&"prop"]))
	return _patches[k]


func _mesas() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 16:
		var id: StringName = [&"ap_mesa_a", &"ap_mesa_b", &"ap_mesa_c"][i % 3]
		var n := GameProps.make(id)
		add_child(n)
		(n.find_child("Hit", true, false) as Node3D).visible = false
		var near := i % 4 == 0
		n.position = Vector3(0, -0.6, (1.0 if i % 2 else -1.0) * (rng.randf_range(85, 110) if near else rng.randf_range(150, 300)))
		n.rotation.y = rng.randf() * TAU
		n.scale = Vector3.ONE * (rng.randf_range(1.0, 1.5) if near else rng.randf_range(1.8, 3.2))
		_far.append([n, FAR * i / 16.0])


func show_line(on: bool) -> void:
	visible = on
	if _body != null:
		_body.disabled = not on
	if not on:
		v = 0.0


## Start in the middle of a tunnel that is about to end.
func in_tunnel(way: float) -> void:
	_tube.visible = true
	_tube_x = -50.0 * way if way > 0.0 else 50.0
	_move(0.0)


func in_open() -> void:
	_tube.visible = false
	_tube_x = 1e9
	_move(0.0)


## A tunnel on its way, from ahead.
func tunnel_comes(way: float) -> void:
	_tube.visible = true
	_tube_x = 128.0 * way


func _process(delta: float) -> void:
	if visible and _rails != null:
		_move(v * delta)


func _move(d: float) -> void:
	s += d
	_rails.position.x = -fposmod(s, TRACK)
	for i in _strips.size():
		_strips[i].position.x = fposmod(i * STRIP - s + 300.0, STRIP * STRIPS) - 300.0
	for f in _far:
		(f[0] as Node3D).position.x = fposmod(float(f[1]) - s + FAR * 0.5, FAR) - FAR * 0.5
	if _tube.visible:
		_tube_x -= d
		_tube.position.x = _tube_x
		if absf(_tube_x) > 400.0:
			_tube.visible = false
	for c in coming:
		(c[0] as Node3D).position.x -= d
