extends Node3D
## PINKIE'S SEESAW CATAPULT WORKS (playtest 2026-12-21 N69: "catapult launch mini game doesn't
## work"). The valley map has always had one standing in town, a boulder tower over a seesaw, and
## nothing happened when you walked up to it. Now: stand by the low plate, E, and the boulder rolls
## off the tower onto the high end. You fly where you are looking (air keys steer a little). A
## bullseye with a star over it lies where a good shot comes down; land on it for a few bits, and
## the next one is laid somewhere else.
##
## rnl_world.gd hands over the map's own mesh and its place; the beam (three boxes of the mesh) is
## cut out of it so it can swing. Local metres: +X along the beam to the low plate, +Y up.

const LayersScript := preload("res://world/collision_layers.gd")
const GameProps := preload("res://world/game_props.gd")
const BloomCeremonyScript := preload("res://world/bloom_ceremony.gd")

const PIVOT := Vector3(2.16, 0.78, 0.0)
const SEAT := Vector3(3.68, 0.42, 0.0)
const TOP := Vector3(-1.5, 5.18, 0.0)
const HIGH_PLATE := Vector3(0.68, 1.45, 0.0)
const BOULDER_R := 0.55
## How far the beam swings when the boulder lands.
const SWING := deg_to_rad(40.0)
const USE_RADIUS := 2.4
## The throw: across and up, metres a second.
const ACROSS := 8.5
const UP := 16.5
const BULLSEYE_R := 2.6
const BITS := 5
## Bullseyes that pay in a day.
const PAID_A_DAY := 5
const FLIPS := 2.0
const FLIP_SECONDS := 1.9

var player: CharacterBody3D
## Pays `n` bits (ranch.gd). Called on a paid bullseye.
var pay := Callable()
## Today's number (ranch.gd), for the daily cap.
var today := Callable()
## Where the day's count is kept, so a load does not start it again (ranch.gd). None in a test.
var story: Object

var _arm: Node3D
var _boulder: Node3D
var _mark: Decal
var _star: Node3D
var target := Vector3.INF
var busy := false
var flying := false
var hits := 0
var _air := 0.0
var _paid := 0
var _paid_day := -1
var _look_t := 0.0


## `mesh` as converted (centimetres, X the long way), `xf` where the map puts it.
func setup(mesh: Mesh, xf: Transform3D, trimesh: Callable) -> void:
	name = "Catapult"
	var s := xf.basis.get_scale()
	transform = Transform3D(xf.basis.orthonormalized(), xf.origin)
	var frame := MeshInstance3D.new()
	frame.name = "Frame"
	frame.mesh = _cut(mesh, s, false)
	add_child(frame)
	_arm = Node3D.new()
	_arm.name = "Beam"
	_arm.position = PIVOT
	add_child(_arm)
	var beam := MeshInstance3D.new()
	beam.mesh = _cut(mesh, s, true)
	beam.position = -PIVOT
	_arm.add_child(beam)
	var body := StaticBody3D.new()
	body.collision_layer = LayersScript.PROPS
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	cs.shape = trimesh.call(frame.mesh, true)
	body.add_child(cs)
	add_child(body)


## The mesh's beam triangles (`beam`) or all the rest, in metres.
static func _cut(mesh: Mesh, s: Vector3, beam: bool) -> ArrayMesh:
	var out := ArrayMesh.new()
	for si in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(si)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for i in v.size():
			v[i] = v[i] * s
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
		var keep := PackedInt32Array()
		for t in range(0, idx.size(), 3):
			var mine := _is_beam(v[idx[t]]) and _is_beam(v[idx[t + 1]]) and _is_beam(v[idx[t + 2]])
			if mine == beam:
				keep.append_array([idx[t], idx[t + 1], idx[t + 2]])
		if keep.is_empty():
			continue
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_INDEX] = keep
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		out.surface_set_material(out.get_surface_count() - 1, mesh.surface_get_material(si))
	return out


## The plank down the middle, or either square plate on its ends.
static func _is_beam(p: Vector3) -> bool:
	if p.x < 0.2 or p.x > 4.16:
		return false
	return absf(p.z) <= 0.143 or (absf(p.z) <= 0.52 and (p.x >= 3.2 or p.x <= 1.14))


func _ready() -> void:
	_boulder = GameProps.make(&"boulder")
	add_child(_boulder)
	_seat_boulder()


func _seat_boulder() -> void:
	_boulder.position = TOP
	_boulder.rotation = Vector3.ZERO
	_boulder.scale = Vector3.ONE


func seat_point() -> Vector3:
	return to_global(SEAT)


## How far `p` is from the plate, INF while it is busy.
func gap(p: Vector3) -> float:
	if busy or flying:
		return INF
	var s := seat_point()
	return Vector2(p.x - s.x, p.z - s.z).length()


## Nothing to aim at while somepony is aiming at something else (mail_round.gd, over town).
func rest(on: bool) -> void:
	set_process(not on)
	if on and target != Vector3.INF:
		target = Vector3.INF
		_mark.visible = false
		_star.visible = false


## Lay the bullseye once somepony comes near.
func _process(delta: float) -> void:
	if _star != null and _star.visible:
		_star.rotate_y(delta * 1.6)
		_star.position.y = target.y + 2.4 + 0.15 * sin(Time.get_ticks_msec() * 0.003)
	_look_t -= delta
	if _look_t > 0.0 or player == null or busy or flying:
		return
	_look_t = 0.5
	var s := seat_point()
	var d := Vector2(player.global_position.x - s.x, player.global_position.z - s.z).length()
	if d < 9.0 and target == Vector3.INF:
		_lay_target()
	elif d > 45.0 and target != Vector3.INF:
		target = Vector3.INF
		_mark.visible = false
		_star.visible = false


func _lay_target() -> void:
	var good: Array[Vector3] = []
	for k in 24:
		var p := lands_at(Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 24.0))
		if p != Vector3.INF:
			good.append(p)
	if good.is_empty():
		return
	target = good.pick_random()
	if _mark == null:
		_mark = Decal.new()
		_mark.texture_albedo = _bullseye()
		_mark.texture_emission = _mark.texture_albedo
		_mark.emission_energy = 0.35
		_mark.size = Vector3(BULLSEYE_R * 2.0, 3.0, BULLSEYE_R * 2.0)
		_mark.top_level = true
		add_child(_mark)
		_star = GameProps.make(&"star")
		_star.top_level = true
		_star.scale = Vector3.ONE * 2.2
		add_child(_star)
	_mark.global_position = target
	_star.global_position = target + Vector3(0, 2.4, 0)
	_mark.visible = true
	_star.visible = true


## Where a throw along flat unit `dir` comes down with no key held, or INF if it hits a wall, a
## roof or a slope, or there is no room to land.
func lands_at(dir: Vector3) -> Vector3:
	var space := get_world_3d().direct_space_state
	var p := seat_point() + Vector3(0, 0.6, 0)
	var v := dir * ACROSS + Vector3(0, UP, 0)
	var g := float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
	const DT := 0.1
	for i in 80:
		var n := p + v * DT - Vector3(0, 0.5 * g * DT * DT, 0)
		v.y -= g * DT
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p, n, LayersScript.TERRAIN | LayersScript.PROPS))
		if not hit.is_empty():
			var c := hit["collider"] as CollisionObject3D
			if (hit["normal"] as Vector3).y < 0.94 or (c != null and c.collision_layer & LayersScript.PROPS != 0):
				return Vector3.INF
			var ball := SphereShape3D.new()
			ball.radius = 1.6
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = ball
			q.transform = Transform3D(Basis(), (hit["position"] as Vector3) + Vector3(0, 2.0, 0))
			q.collision_mask = LayersScript.PROPS
			return hit["position"] if space.intersect_shape(q, 1).is_empty() else Vector3.INF
		p = n
	return Vector3.INF


## E on the plate: she steps on, the boulder rolls off the tower, and up she goes.
func use() -> bool:
	if busy or flying or player == null:
		return false
	busy = true
	var mode := player.process_mode
	player.process_mode = Node.PROCESS_MODE_DISABLED
	player.velocity = Vector3.ZERO
	var tw := create_tween()
	tw.tween_property(player, "global_position", seat_point() + Vector3(0, 0.05, 0), 0.2)
	tw.parallel().tween_property(_boulder, "position", Vector3(-0.72, TOP.y, 0.0), 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(_boulder, "rotation:z", -1.6, 0.3)
	tw.tween_property(_boulder, "position:x", HIGH_PLATE.x, 0.5)
	tw.parallel().tween_property(_boulder, "position:y", HIGH_PLATE.y, 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(_boulder, "rotation:z", -4.4, 0.5)
	tw.tween_callback(_throw.bind(mode))
	tw.tween_property(_arm, "rotation:z", SWING, 0.1)
	tw.parallel().tween_property(_boulder, "position:y", 0.15, 0.1)
	tw.tween_interval(2.2)
	# The boulder is back on its tower for the next go.
	tw.tween_property(_boulder, "scale", Vector3.ONE * 0.01, 0.25)
	tw.parallel().tween_property(_arm, "rotation:z", 0.0, 0.5).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func() -> void:
		_seat_boulder()
		_boulder.scale = Vector3.ONE * 0.01)
	tw.tween_property(_boulder, "scale", Vector3.ONE, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_callback(func() -> void: busy = false)
	return true


func _throw(mode: Node.ProcessMode) -> void:
	player.process_mode = mode
	var cam := get_viewport().get_camera_3d()
	var dir := -cam.global_basis.z if cam != null else -global_basis.x
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD
	player.global_position = seat_point() + Vector3(0, 0.6, 0)
	player.velocity = dir * ACROSS + Vector3(0, UP, 0)
	if player.has_method("face"):
		player.call("face", atan2(-dir.x, -dir.z))
	flying = true
	_air = 0.0
	_sound(&"delivery_thud", to_global(HIGH_PLATE))
	_sound(&"scoop_pop", player.global_position)
	_sparkle(seat_point(), [Color(1, 0.95, 0.8), Color(1.0, 0.75, 0.9)])


func _physics_process(delta: float) -> void:
	if not flying:
		return
	_air += delta
	if player != null:
		# Two somersaults on the way over, upright again well before she lands.
		var k := clampf((_air - 0.25) / FLIP_SECONDS, 0.0, 1.0)
		player.set(&"flip", 0.0 if k >= 1.0 else -TAU * FLIPS * smoothstep(0.0, 1.0, k))
	if player == null or _air > 12.0:
		flying = false
		if player != null:
			player.set(&"flip", 0.0)
	elif _air > 0.4 and player.is_on_floor():
		flying = false
		player.set(&"flip", 0.0)
		_landed()


func _landed() -> void:
	var at := player.global_position
	_sparkle(at, [Color(0.95, 0.92, 0.8), Color(0.8, 0.9, 0.6)])
	if target == Vector3.INF or Vector2(at.x - target.x, at.z - target.z).length() > BULLSEYE_R:
		return
	hits += 1
	_sparkle(target + Vector3(0, 0.6, 0), [Color(1.0, 0.85, 0.3), Color(1.0, 0.5, 0.75), Color(0.5, 0.85, 1.0)])
	_sound(&"capture_success", at)
	var day := int(today.call()) if today.is_valid() else 0
	if story != null:
		_paid_day = int(story.call("get_var", "catapult_day", -1))
		_paid = int(story.call("get_var", "catapult_paid", 0))
	if day != _paid_day:
		_paid_day = day
		_paid = 0
	if _paid < PAID_A_DAY and pay.is_valid():
		_paid += 1
		if story != null:
			story.call("set_var", "catapult_day", day)
			story.call("set_var", "catapult_paid", _paid)
		pay.call(BITS)
	target = Vector3.INF
	_lay_target()


func _sound(id: StringName, at: Vector3) -> void:
	var s := get_node_or_null(^"/root/Sound")
	if s != null and s.has_method("play_at"):
		s.call("play_at", id, at)


func _sparkle(at: Vector3, colors: Array[Color]) -> void:
	var p := BloomCeremonyScript.sparkles(colors)
	p.top_level = true
	add_child(p)
	p.global_position = at
	p.emitting = true
	get_tree().create_timer(3.0, false).timeout.connect(p.queue_free)


static func _bullseye() -> ImageTexture:
	const N := 256
	var im := Image.create(N, N, true, Image.FORMAT_RGBA8)
	for y in N:
		for x in N:
			var r := Vector2(x + 0.5 - N * 0.5, y + 0.5 - N * 0.5).length() / (N * 0.5)
			var c := Color(0, 0, 0, 0)  # black: a decal's glow ignores alpha, and white showed as a square
			if r < 0.98:
				var red := int(r / 0.98 * 5.0) % 2 == 0
				c = Color(0.93, 0.3, 0.4) if red else Color(1.0, 0.97, 0.9)
				c.a = clampf((0.98 - r) * 40.0, 0.0, 1.0)
			im.set_pixel(x, y, c)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)
