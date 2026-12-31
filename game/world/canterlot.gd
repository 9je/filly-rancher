extends Node3D
## CANTERLOT (docs/AREA_CANTERLOT.md): one palace on one evening, a coach ride away. The place itself;
## who is in it and what goes wrong is world/gala_story.gd.
##
## Built like Appleloosa (world/appleloosa.gd): far to the west in the same scene, a piece a frame once
## the coach stands in the valley, and nothing of it before that.
##
## ITS OWN MEASURE: in is -z. The bridge comes up from z 128, the forecourt, the front at z 27, the hall
## behind it, the ballroom behind that, then the garden with the royal box at its far end. West of the
## hall is the laundry yard, where the other doors come out. x is to the right as you walk in.
##
## ONE ROOM AT A TIME is drawn (ROOMS): its walls, and what can be seen from it.

const Steps := preload("res://systems/steps.gd")
const GaitScript := preload("res://systems/gait.gd")
const GameProps := preload("res://world/game_props.gd")
const PiecePace := preload("res://world/piece_pace.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const Apple := preload("res://world/appleloosa.gd")
const StoryScript := preload("res://world/gala_story.gd")
const Folk := preload("res://world/gala_folk.gd")

const O := Vector3(-2400.0, 40.0, 0.0)
## The middles: forecourt, hall, ballroom, garden.
const CZ := 44.0
const HZ := 11.0
const BZ := -23.2
const GZ := -66.7
const BACK := -41.2
const BOX_Z := GZ - 19.6
const MOON := Vector3(26.0, 0.0, GZ)
const HIGH := 12.0
## What is drawn from where.
const ROOMS := {
	&"court": [&"court", &"front", &"sky", &"roofs"],
	&"yard": [&"yard", &"hall", &"front", &"sky", &"roofs"],
	&"hall": [&"hall", &"hall_in"],
	&"ball": [&"ball", &"ball_back"],
	&"garden": [&"garden", &"ball_back", &"sky", &"roofs"],
}
## Where the coach stands in the valley, on the old mail road, and which way it leaves.
const STAND := Vector2(-82.0, -21.0)
const LEAVE := Vector2(-1.0, 0.0)

var ranch: Node3D
var player: CharacterBody3D
var rnl: Object
var inside := false
var room: StringName = &""
var story: Node3D
var o := O
var coach: Node3D
var _groups := {}
var _root: Node3D
var _built := false
var _steps: Array[Callable] = []
var _step_ms := PackedInt32Array()
var _sky := 0.0
var _away: Array[Node3D] = []
var _riding := false


func setup(ranch_: Node3D, player_: CharacterBody3D, rnl_: Object) -> void:
	name = "Canterlot"
	# After the valley's own grade.
	process_priority = 110
	ranch = ranch_
	player = player_
	rnl = rnl_
	rnl.set("beyond_west", self)
	story = StoryScript.new()
	add_child(story)
	story.call("setup", self, ranch, player)


func tick(phase: int, day: int) -> void:
	story.call("tick", phase, day)


func offer(from: Vector3) -> String:
	return "" if _riding or Cinematic.is_playing() else String(story.call("offer", from))


func use() -> bool:
	return bool(story.call("use"))


# --- the ground --------------------------------------------------------------------------------

static func h(x: float, z: float) -> float:
	var r := Vector2(x, z - BOX_Z).length()
	if r < 8.4:
		return 0.4 * minf(4.0, 1.0 + floorf((8.4 - r) / 0.75))
	return 0.0


## What rnl_world asks.
func ground(x: float, z: float) -> float:
	return O.y + h(x - O.x, z - O.z)


func at(x: float, z: float, up := 0.0) -> Vector3:
	return Vector3(O.x + x, O.y + h(x, z) + up, O.z + z)


func here() -> Vector2:
	return Vector2(player.global_position.x - O.x, player.global_position.z - O.z)


# --- standing things up ---------------------------------------------------------------------------

func group(id: StringName) -> Node3D:
	if not _groups.has(id):
		var n := Node3D.new()
		n.name = String(id).capitalize()
		_root.add_child(n)
		n.visible = false
		_groups[id] = n
	return _groups[id]


func put(on: StringName, id: StringName, x: float, z: float, yaw := 0.0, s := 1.0, up := 0.0) -> Node3D:
	var n := GameProps.make(id)
	group(on).add_child(n)
	n.position = Vector3(x, up, z)
	n.rotation.y = yaw
	n.scale = Vector3.ONE * s
	return n


## A plain block to bump into; hoof sounds are the floor's.
func wall(x0: float, x1: float, z0: float, z1: float, tall := 4.0, y := 0.0) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = LayersScript.PROPS
	b.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(x1 - x0, tall, z1 - z0)
	cs.shape = bs
	b.add_child(cs)
	_root.add_child(b)
	b.position = Vector3((x0 + x1) * 0.5, y + tall * 0.5, (z0 + z1) * 0.5)
	return b


## [x, z, yaw, scale, up] each, drawn as one.
func many(on: StringName, id: StringName, rows: Array, shade := false) -> void:
	var xfs := []
	for r: Array in rows:
		var s: float = r[3] if r.size() > 3 else 1.0
		xfs.append(Transform3D(Basis(Vector3.UP, r[2]).scaled(Vector3.ONE * s), Vector3(r[0], r[4] if r.size() > 4 else 0.0, r[1])))
	Apple.many(group(on), id, xfs, 0.0, 400.0, shade)


func flat(on: StringName, x0: float, x1: float, z0: float, z1: float, c: Color, y := 0.0) -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(x1 - x0, z1 - z0)
	mi.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	mi.material_override = ToonStyler.to_toon(m, ToonStyler.PRESETS[&"prop"])
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	group(on).add_child(mi)
	mi.position = Vector3((x0 + x1) * 0.5, y, (z0 + z1) * 0.5)


func lamp(on: StringName, p: Vector3, c: Color, r: float, e: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = c
	l.omni_range = r
	l.light_energy = e
	l.shadow_enabled = false
	group(on).add_child(l)
	l.position = p
	return l


func no_shade(on: StringName) -> void:
	for g: GeometryInstance3D in group(on).find_children("*", "GeometryInstance3D", true, false):
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# --- the palace -------------------------------------------------------------------------------------

func begin() -> void:
	if _root != null:
		return
	_root = Node3D.new()
	_root.name = "Palace"
	add_child(_root)
	_root.global_position = O
	_steps = [_floors, _mountain, _towers, _bridge, _front, _court, _hall, _hall_things, _ball, _ball_things, _yard, _yard_doors, _garden, _hedges, _garden_things, _box, _coach]
	_steps.append_array(story.call("pieces"))


func _step() -> void:
	var t0 := Time.get_ticks_usec()
	var next: Callable = _steps.pop_front()
	next.call()
	PiecePace.took(t0, next)
	_step_ms.append(roundi((Time.get_ticks_usec() - t0) / 1000.0))
	if _steps.is_empty():
		_built = true
		print("CANTERLOT built, ms a piece: ", _step_ms)


func build_all() -> void:
	begin()
	while not _steps.is_empty():
		_step()


func _physics_process(_delta: float) -> void:
	if not _steps.is_empty() and PiecePace.may() and bool(story.call("may_step", _steps[0])):
		_step()


func _floors() -> void:
	# One slab under all of it: the hoof's floor.
	var b := StaticBody3D.new()
	b.collision_layer = LayersScript.TERRAIN
	b.collision_mask = 0
	b.set_meta(&"step_surface", &"hoof_stone")
	for r: Array in [[0.0, 0.0, 70.0, 188.0], [0.0, 105.0, 9.0, 90.0]]:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(r[2], 2.0, r[3])
		cs.shape = bs
		cs.position = Vector3(r[0], -1.0, r[1])
		b.add_child(cs)
	_root.add_child(b)
	put(&"court", &"ga_floor_court", 0.0, CZ)
	put(&"hall_in", &"ga_floor_hall", 0.0, HZ)
	put(&"ball", &"ga_floor_ball", 0.0, BZ)
	put(&"garden", &"ga_floor_garden", 0.0, GZ)
	flat(&"yard", -24.0, -9.4, -4.0, 26.4, Color("d3c6e8"))
	for i in 5:
		for j in 9:
			if (i + j) % 2:
				flat(&"yard", -24.0 + i * 2.9, -21.1 + i * 2.9, -4.0 + j * 3.3, -0.7 + j * 3.3, Color("efe9f7"), 0.01)


func _mountain() -> void:
	var rows := []
	for r: Array in [[0.0, 44.0, 0.3, 2.0], [-6.0, 8.0, 1.7, 2.1], [6.0, -22.0, 2.9, 2.2], [0.0, -56.0, 4.1, 2.3], [2.0, -84.0, 5.2, 1.7], [-34.0, 6.0, 0.9, 0.9], [36.0, -30.0, 2.2, 1.0], [-36.0, -58.0, 1.2, 0.9],
			[0.0, 176.0, 0.8, 2.6], [-64.0, 150.0, 2.0, 2.2], [70.0, 170.0, 3.0, 2.4]]:
		rows.append([r[0], r[1], r[2], r[3], -0.25 if absf(r[1]) < 100.0 and absf(r[0]) < 20.0 else -7.0 if r[1] < 100.0 else -0.4])
	many(&"sky", &"ga_cliff", rows)
	many(&"sky", &"ga_fall", [[-31.0, 24.0, -PI * 0.5, 1.0, -1.0], [31.0, 36.0, PI * 0.5, 1.1, -1.0], [-14.0, 62.5, 0.0, 1.0, -0.3], [15.5, 62.0, 0.0, 1.2, -0.3], [32.0, -52.0, PI * 0.5, 1.0, -1.0], [-32.0, -74.0, -PI * 0.5, 1.2, -1.0]])
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var clouds := []
	for i in 74:
		var a := rng.randf() * TAU
		var r := rng.randf_range(46.0, 250.0)
		clouds.append([cos(a) * r, sin(a) * r * 1.1 - 10.0, rng.randf() * TAU, rng.randf_range(1.4, 3.6), rng.randf_range(-46.0, -30.0)])
	many(&"sky", &"ga_cloud", clouds)
	flat(&"sky", -900.0, 900.0, -900.0, 900.0, Color("e9b9d8"), -52.0)
	# The rest of the town, up the mountain behind: the valley's own far Canterlot, near for once.
	for mi: MeshInstance3D in (rnl as Node).find_children("*canterlot_skybox*", "MeshInstance3D", true, false):
		if "cloud" in String(mi.name):
			continue
		var city := MeshInstance3D.new()
		city.mesh = mi.mesh
		for i in mi.mesh.get_surface_count():
			city.set_surface_override_material(i, mi.get_active_material(i))
		group(&"sky").add_child(city)
		var b := mi.mesh.get_aabb()
		var s := 150.0 / maxf(b.size.y * mi.global_basis.get_scale().y, 0.01)
		city.basis = mi.global_basis.scaled(Vector3.ONE * s)
		var mid := city.basis * b.get_center()
		city.position = Vector3(-70.0, 18.0, -330.0) - mid
		break
	no_shade(&"sky")


func _towers() -> void:
	many(&"roofs", &"ga_tower", [[-24.6, 25.6, 0.2, 1.0], [24.6, 25.6, 0.9, 1.0], [-19.5, -8.0, 0.0, 1.35], [19.5, -8.0, 1.0, 1.5], [-19.0, -38.0, 2.0, 1.7], [19.5, -37.0, 0.4, 1.4],
		[-44.0, -20.0, 0.4, 1.9, -8.0], [46.0, -34.0, 1.4, 2.2, -8.0], [-46.0, -88.0, 1.0, 1.8, -8.0], [40.0, -96.0, 2.0, 2.0, -8.0], [-24.0, -104.0, 0.0, 2.3, -6.0], [16.0, -112.0, 0.6, 2.8, -6.0]])
	many(&"roofs", &"ga_spire", [[-4.9, 26.2, 0.0, 0.62, 13.0], [4.9, 26.2, 0.4, 0.62, 13.0], [-14.0, 25.0, 0.0, 0.8, 11.0], [14.0, 25.0, 0.3, 0.8, 11.0], [-15.6, -41.0, 0.0, 0.7, 11.0], [15.6, -41.0, 0.7, 0.7, 11.0],
		[-39.4, -17.0, 0.0, 1.0, 10.0], [41.0, -30.0, 0.0, 1.1, 12.0], [10.4, -109.0, 0.0, 1.3, 14.0]])
	many(&"roofs", &"ga_dome", [[0.0, BZ, 0.0, 1.35, HIGH], [0.0, HZ, 0.3, 0.62, HIGH], [-4.0, -122.0, 0.2, 1.9, 16.0]])
	no_shade(&"roofs")


func _bridge() -> void:
	var rows := []
	for i in 6:
		rows.append([0.0, 68.0 + i * 12.0, 0.0])
	many(&"court", &"ga_bridge", rows)
	for s: float in [-1.0, 1.0]:
		wall(s * 4.4 - 0.4, s * 4.4 + 0.4, 62.0, 140.0, 3.0)
	wall(-5.0, 5.0, 100.0, 101.0, 4.0)


func _front() -> void:
	put(&"front", &"ga_front", 0.0, 26.9)
	doors["front"] = []
	for s: float in [-1.0, 1.0]:
		var d := put(&"front", &"ga_leaf", s * 1.8, 26.75, 0.0 if s < 0.0 else PI, 1.0)
		d.scale = Vector3(1.0, 1.18, 1.0)
		doors["front"].append(d)
	wall(-24.5, 24.5, 26.0, 28.0)
	var rails := []
	for i in 7:
		rails.append([-22.5 + i * 3.0, 62.0, 0.0])
		rails.append([4.5 + 1.5 - 0.0 + i * 3.0, 62.0, 0.0])
	for i in 12:
		rails.append([-24.0, 27.5 + i * 3.0, PI * 0.5])
		rails.append([24.0, 27.5 + i * 3.0, PI * 0.5])
	many(&"court", &"ga_rail", rails)
	for s: float in [-1.0, 1.0]:
		wall(s * 24.0 - 0.4, s * 24.0 + 0.4, 26.0, 63.0)
		wall(minf(s * 4.5, s * 24.0), maxf(s * 4.5, s * 24.0), 61.7, 62.3)


func _court() -> void:
	put(&"court", &"ga_fountain", 0.0, CZ).name = "Fountain"
	_post(0.0, CZ, 3.8, 1.0)
	many(&"court", &"ga_lantern", [[-5.6, 60.0, 0.0], [5.6, 60.0, 0.0], [-5.6, 31.0, 0.0], [5.6, 31.0, 0.0], [-13.0, CZ, 0.0], [13.0, CZ, 0.0]])
	many(&"court", &"ga_topiary", [[-3.6, 29.2, 0.0, 1.1], [3.6, 29.2, 0.0, 1.1], [-9.0, 30.0, 0.0], [9.0, 30.0, 0.0], [-16.0, 30.0, 0.0], [16.0, 30.0, 0.0]])
	many(&"court", &"ga_swan", [[-16.0, 53.0, 0.7, 1.5], [16.0, 53.0, -0.7, 1.5]])
	var hedge := []
	for s: float in [-1.0, 1.0]:
		for i in 4:
			hedge.append([s * 19.5, 36.0 + i * 3.0, PI * 0.5])
		for i in 3:
			hedge.append([s * (10.5 + i * 3.0), 58.6, 0.0])
	many(&"court", &"ga_hedge", hedge)
	for s: float in [-1.0, 1.0]:
		lamp(&"court", Vector3(s * 5.6, 3.6, 31.0), Color(1.0, 0.82, 0.55), 9.0, 0.9)
	no_shade(&"front")


func _post(x: float, z: float, r: float, tall: float) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = LayersScript.PROPS
	b.collision_mask = 0
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = r
	cy.height = tall
	cs.shape = cy
	cs.position.y = tall * 0.5
	b.add_child(cs)
	_root.add_child(b)
	b.position = Vector3(x, 0, z)


## The two leaves of a doorway in the wall on z.
var doors := {}
func _door(on: StringName, id: String, z: float) -> void:
	var pair := []
	for s: float in [-1.0, 1.0]:
		pair.append(put(on, &"ga_leaf", s * 1.8, z, 0.0 if s < 0.0 else PI))
	doors[id] = pair


func open_door(id: String, k: float) -> void:
	if doors.has(id):
		(doors[id][0] as Node3D).rotation.y = -k * 1.75
		(doors[id][1] as Node3D).rotation.y = PI + k * 1.75


func _hall() -> void:
	var side := []
	var plain := []
	for i in 5:
		var z := HZ + 12.0 - i * 6.0
		side.append([9.0, z, -PI * 0.5])
		plain.append([-9.0, z, PI * 0.5])
	many(&"hall", &"ga_bay", side)
	many(&"hall", &"ga_bay_plain", plain)
	many(&"hall_in", &"ga_bay_plain", [[-6.0, -4.0, 0.0], [6.0, -4.0, 0.0], [-6.0, 26.0, PI], [6.0, 26.0, PI]])
	many(&"hall_in", &"ga_bay_door", [[0.0, -4.0, 0.0], [0.0, 26.0, PI]])
	_door(&"hall_in", "hall_front", 26.2)
	_door(&"hall_in", "hall_ball", -4.25)
	var top := put(&"hall_in", &"ga_ceiling_hall", 0.0, HZ, 0.0, 1.0, HIGH)
	top.name = "Ceiling"
	for s: float in [-1.0, 1.0]:
		wall(s * 9.25 - 0.4, s * 9.25 + 0.4, -4.0, 26.0)
	wall(-9.0, 9.0, -4.6, -3.9)
	wall(-9.0, 9.0, 25.9, 26.4)


func _hall_things() -> void:
	many(&"hall_in", &"ga_chandelier", [[0.0, HZ + 9.0, 0.0, 0.85, HIGH], [0.0, HZ - 6.0, 0.4, 0.85, HIGH]])
	many(&"hall_in", &"ga_column", [[-7.6, 24.6, 0.0], [7.6, 24.6, 0.0], [-7.6, -2.6, 0.0], [7.6, -2.6, 0.0]])
	many(&"hall_in", &"ga_plant", [[-7.4, 13.8, 0.0, 1.1], [7.4, 2.4, 2.0, 1.1], [7.6, 20.4, 1.0, 1.1]])
	many(&"hall_in", &"ga_lantern", [[-8.0, 8.0, 0.0], [8.0, 8.0, 0.0], [-8.0, 20.0, 0.0], [8.0, 14.0, 0.0]])
	no_shade(&"hall_in")
	no_shade(&"hall")


func _ball() -> void:
	var side := []
	for i in 6:
		var z := BZ + 15.0 - i * 6.0
		side.append([15.0, z, -PI * 0.5])
		side.append([-15.0, z, PI * 0.5])
	many(&"ball", &"ga_bay", side)
	many(&"ball", &"ga_bay_plain", [[-12.0, -5.2, PI], [-6.0, -5.2, PI], [6.0, -5.2, PI], [12.0, -5.2, PI]])
	many(&"ball", &"ga_bay_door", [[0.0, -5.2, PI]])
	many(&"ball_back", &"ga_bay", [[-12.0, BACK, 0.0], [-6.0, BACK, 0.0], [6.0, BACK, 0.0], [12.0, BACK, 0.0]])
	many(&"ball_back", &"ga_bay_door", [[0.0, BACK, 0.0]])
	_door(&"ball", "ball_front", -4.95)
	_door(&"ball_back", "ball_garden", BACK - 0.25)
	put(&"ball", &"ga_ceiling_ball", 0.0, BZ, 0.0, 1.0, HIGH)
	for s: float in [-1.0, 1.0]:
		wall(s * 15.2 - 0.4, s * 15.2 + 0.4, BACK - 0.5, -5.0)
	wall(-15.0, 15.0, -5.4, -4.7)
	wall(-15.0, 15.0, BACK - 0.5, BACK + 0.1)


## The color bar, the band, plants to be behind.
const BAR := Vector2(-12.6, BZ + 7.0)
const BAND := Vector2(0.0, BACK + 1.0)
func _ball_things() -> void:
	many(&"ball", &"ga_chandelier", [[0.0, BZ, 0.0, 1.5, HIGH], [-9.5, BZ + 11.0, 0.3, 0.8, HIGH], [9.5, BZ + 11.0, 0.5, 0.8, HIGH], [-9.5, BZ - 11.0, 0.2, 0.8, HIGH], [9.5, BZ - 11.0, 0.1, 0.8, HIGH]])
	many(&"ball", &"ga_column", [[-13.4, -7.0, 0.0], [13.4, -7.0, 0.0], [-13.4, BACK + 1.6, 0.0], [13.4, BACK + 1.6, 0.0]])
	put(&"ball", &"ga_bar", BAR.x, BAR.y, PI * 0.5, 1.25).name = "Bar"
	wall(BAR.x - 1.0, BAR.x + 0.8, BAR.y - 2.5, BAR.y + 2.5, 3.0)
	for x: float in [-8.6, 8.6]:
		put(&"ball", &"ga_dais", x, BACK + 0.4, 0.0, 0.72)
		_post(x, BACK + 0.4, 3.2, 0.38)
	many(&"ball", &"ga_stand", [[-9.6, BACK + 2.4, PI, 1.0, 0.36], [-7.4, BACK + 2.4, PI, 1.0, 0.36], [7.4, BACK + 2.4, PI, 1.0, 0.36], [9.6, BACK + 2.4, PI, 1.0, 0.36]])
	many(&"ball", &"ga_plant", [[-13.4, BZ + 1.4, 0.0, 1.2], [13.2, BZ + 9.0, 1.0, 1.2], [13.2, BZ - 6.0, 2.0, 1.2], [-13.2, BZ - 8.0, 0.6, 1.2]])
	many(&"ball", &"ga_table", [[13.0, BZ + 2.0, PI * 0.5, 1.0]])
	wall(12.2, 14.0, BZ - 0.5, BZ + 4.5, 1.5)
	no_shade(&"ball")
	no_shade(&"ball_back")


# --- behind it ---------------------------------------------------------------------------------------

const BASKET := Vector2(-15.2, 9.0)
const LINES: Array[Vector2] = [Vector2(-18.6, 17.4), Vector2(-18.6, 21.2)]
## The other ways out, on the hall's outer wall (x -9.5, facing west): name -> z.
const WAYS := {"chute": 9.0, "catflap": 3.0, "cuckoo": 15.0, "portrait": 21.0}
func _yard() -> void:
	var rails := []
	for i in 10:
		rails.append([-24.0, -2.5 + i * 3.0, PI * 0.5])
	many(&"yard", &"ga_rail", rails)
	wall(-24.5, -23.6, -5.0, 27.0)
	wall(-24.0, -9.0, -5.2, -4.0)
	var hedge := []
	for i in 5:
		hedge.append([-22.2 + i * 3.0, -3.4, 0.0, 1.0])
	many(&"yard", &"ga_hedge", hedge)
	for l in LINES:
		put(&"yard", &"ga_wash", l.x, l.y)
	many(&"yard", &"ga_lantern", [[-22.6, 8.0, 0.0], [-10.8, 25.0, 0.0], [-22.6, 24.8, 0.0], [-10.8, -2.4, 0.0]])
	many(&"yard", &"ga_topiary", [[-22.4, 1.0, 0.0, 0.8], [-22.4, 15.0, 0.0, 0.8]])
	put(&"yard", &"ga_basket", BASKET.x, BASKET.y)
	_post(BASKET.x, BASKET.y, 1.45, 1.1)
	lamp(&"yard", Vector3(-11.4, 3.4, 9.0), Color(1.0, 0.82, 0.55), 10.0, 0.8)


var ways := {}
func _yard_doors() -> void:
	for id: String in WAYS:
		ways[id] = put(&"yard", StringName("ga_" + id), -9.52, WAYS[id], -PI * 0.5)


# --- the garden ------------------------------------------------------------------------------------------

## The hedges across the walk, [z, the middle of its gap]; the maze the cake goes through.
const ROWS: Array = [[GZ + 14.5, -8.5], [GZ + 8.5, 8.5], [GZ + 2.5, -8.5], [GZ - 4.5, 8.5]]
const SIDE := 13.5
func _garden() -> void:
	var rails := []
	for i in 16:
		var z := GZ + 23.5 - i * 3.0
		rails.append([-26.0, z, PI * 0.5])
		if absf(z - GZ) > 3.4:
			rails.append([26.0, z, PI * 0.5])
	for i in 17:
		var x := -24.0 + i * 3.0
		if absf(x) > 8.0:
			rails.append([x, GZ - 25.0, 0.0])
	for i in 4:
		rails.append([-24.0 + i * 3.0, GZ + 25.0, 0.0])
		rails.append([24.0 - i * 3.0, GZ + 25.0, 0.0])
	many(&"garden", &"ga_rail", rails)
	wall(-26.4, -25.6, GZ - 25.0, GZ + 25.0)
	wall(25.6, 26.4, GZ - 25.0, GZ - 3.6)
	wall(25.6, 26.4, GZ + 3.6, GZ + 25.0)
	wall(-26.0, 26.0, GZ - 25.4, GZ - 24.6)
	put(&"garden", &"ga_balcony", MOON.x, MOON.z)
	for i in 9:
		var a := -PI * 0.5 + PI * i / 8.0
		_post(MOON.x + cos(a) * 4.3, MOON.z + sin(a) * 4.3, 0.75, 3.0)
	var b := StaticBody3D.new()
	b.collision_layer = LayersScript.TERRAIN
	b.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(12.0, 1.0, 10.0)
	cs.shape = bs
	b.add_child(cs)
	_root.add_child(b)
	b.position = Vector3(MOON.x + 4.0, -0.5, MOON.z)


var gate: StaticBody3D
func _hedges() -> void:
	var hedge := []
	for r: Array in ROWS:
		var x := -SIDE + 1.5
		while x < SIDE:
			if absf(x - float(r[1])) > 3.4:
				hedge.append([x, r[0], 0.0])
				wall(x - 1.5, x + 1.5, r[0] - 0.5, r[0] + 0.5, 3.0)
			x += 3.0
	for s: float in [-1.0, 1.0]:
		var z := GZ + 18.0
		while z > GZ - 10.0:
			if s < 0.0 or absf(z - GZ) > 3.2:
				hedge.append([s * SIDE, z, PI * 0.5])
			z -= 3.0
		wall(s * SIDE - 0.5, s * SIDE + 0.5, GZ - 10.5, GZ + 19.5 if s < 0.0 else GZ - 2.4, 3.0)
	wall(SIDE - 0.5, SIDE + 0.5, GZ + 1.6, GZ + 19.5, 3.0)
	many(&"garden", &"ga_hedge", hedge)
	# Shut till the cake is where it goes: nopony wanders off with it.
	gate = wall(SIDE - 0.4, SIDE + 0.4, GZ - 2.6, GZ + 1.8, 3.0)


func _garden_things() -> void:
	many(&"garden", &"ga_lantern", [[-5.6, GZ + 21.0, 0.0], [5.6, GZ + 21.0, 0.0], [-SIDE + 1.2, GZ + 11.5, 0.0], [SIDE - 1.2, GZ + 5.5, 0.0], [-SIDE + 1.2, GZ - 0.8, 0.0], [SIDE - 1.2, GZ - 7.4, 0.0], [-9.6, GZ - 12.6, 0.0], [9.6, GZ - 12.6, 0.0], [20.0, GZ - 3.6, 0.0], [20.0, GZ + 3.6, 0.0]])
	many(&"garden", &"ga_topiary", [[-4.4, GZ + 24.2, 0.0], [4.4, GZ + 24.2, 0.0], [-20.0, GZ + 21.6, 0.0], [20.0, GZ + 21.6, 0.0], [16.0, GZ - 3.4, 0.0], [16.0, GZ + 3.4, 0.0]])
	many(&"garden", &"ga_swan", [[-20.0, GZ + 8.0, 0.4, 1.6], [20.0, GZ + 13.0, -0.6, 1.6], [-20.0, GZ - 12.0, 2.0, 1.4], [20.0, GZ - 14.0, -2.0, 1.5]])
	many(&"garden", &"ga_table", [[-11.0, GZ + 21.6, 0.0], [11.0, GZ + 21.6, 0.0]])
	for s: float in [-1.0, 1.0]:
		wall(s * 11.0 - 2.4, s * 11.0 + 2.4, GZ + 20.8, GZ + 22.4, 1.5)
	for p: Vector3 in [Vector3(0, 3.6, GZ + 20.0), Vector3(-10, 3.4, GZ + 11.0), Vector3(10, 3.4, GZ + 4.0), Vector3(-10, 3.4, GZ - 1.0), Vector3(0, 3.8, GZ - 11.0)]:
		lamp(&"garden", p, Color(1.0, 0.80, 0.52), 11.0, 0.55)


func _box() -> void:
	put(&"garden", &"ga_box", 0.0, BOX_Z)
	for i in 4:
		_post(0.0, BOX_Z, 8.4 - i * 0.75, 0.4 * (i + 1))
	for i in 9:
		var a := PI * i / 8.0
		_post(cos(a) * 6.0, BOX_Z - sin(a) * 6.0, 0.9, 6.0)


# --- the coach ----------------------------------------------------------------------------------------------

var _team: Array[Node3D] = []
var _wheels: Array[Node3D] = []
var speed := 0.0
func _coach() -> void:
	if coach != null:
		return
	coach = Node3D.new()
	coach.name = "Coach"
	add_child(coach)
	var body := GameProps.make(&"ga_coach")
	coach.add_child(body)
	for id: String in ["WheelFL", "WheelFR", "WheelBL", "WheelBR"]:
		_wheels.append(body.find_child(id, true, false))
	for s: float in [-0.5, 0.5]:
		var n := Node3D.new()
		coach.add_child(n)
		n.position = Vector3(s, 0, -3.6)
		Folk.make("guard", n)
		_team.append(n)
	coach.visible = false


## It stands in the valley as soon as there is a letter: before any of the rest is built.
func stand_coach() -> void:
	_coach()
	var p := Vector3(STAND.x, 0, STAND.y)
	p.y = float(rnl.call("surface_at", p.x, p.z))
	coach.global_position = p
	coach.rotation = Vector3(0, atan2(-LEAVE.x, -LEAVE.y), 0)
	coach.visible = true
	_solid_coach(true)


## Is the coach waiting in the valley, near there?
func stands_near(p: Vector2, r := 16.0) -> bool:
	return coach != null and coach.visible and not inside and p.distance_to(STAND) < r


var _coach_body: StaticBody3D
func _solid_coach(on: bool) -> void:
	if _coach_body == null:
		_coach_body = StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(2.4, 2.4, 7.0)
		cs.shape = bs
		cs.position = Vector3(0, 1.2, -1.4)
		_coach_body.add_child(cs)
		coach.add_child(_coach_body)
		_coach_body.collision_mask = 0
	_coach_body.collision_layer = LayersScript.PROPS if on else 0


## Where you sit, and where she does, facing you.
func seat(i: int) -> Vector3:
	return coach.to_global([Vector3(0.0, 1.46, 0.95), Vector3(0.0, 1.46, -0.95), Vector3(-0.42, 1.46, -0.95), Vector3(0.42, 1.46, -0.95)][i])


## Nopony here has heard of what you owe: the valley's dread stops at the bridge.
func _tone() -> void:
	var sky: Object = ranch.get("sky_rig")
	var env: Environment = sky.get("_environment") if sky != null else null
	if env != null:
		var g := WorldTone.grade(0.0)
		env.adjustment_saturation = g.saturation * (0.55 if bool(story.call("gray")) else 1.0)
		env.adjustment_contrast = g.contrast
		env.adjustment_brightness = g.brightness
		env.volumetric_fog_enabled = false
	var tone: WorldTone = ranch.get("world_tone")
	if tone != null:
		RenderingServer.global_shader_parameter_set(&"dread", 0.0)
		(tone.get("_vignette") as CanvasItem).visible = false


func _process(delta: float) -> void:
	if inside:
		_tone()
	if coach == null or not coach.visible:
		return
	for n in _team:
		var a := n.get_child(0).get_node_or_null(^"AnimationPlayer") as AnimationPlayer
		var clip: StringName = Steps.of(n).pick(speed, delta, [[0.1, &"walk"], [1.4, &"trot"]])
		if a != null and a.current_animation != clip:
			a.play(clip, 0.2)
		if a != null:
			a.speed_scale = GaitScript.playback_scale_for_clip(clip, speed)
	if absf(speed) > 0.0:
		for w in _wheels:
			w.rotate_object_local(Vector3.RIGHT, -speed * delta / 0.8)


# --- being there -----------------------------------------------------------------------------------------------

## The evening's sky: k 0 the valley's own, 1 all of it. gray: after the end, no color in it.
func light(k: float) -> void:
	_sky = k
	var rig: Object = ranch.get("sky_rig")
	if rig != null:
		rig.call("set_gala", k, room in [&"hall", &"ball"])


func dark(k: float) -> void:
	var rig: Object = ranch.get("sky_rig")
	if rig != null:
		rig.call("set_wood", 0.0, k)


func go(to: StringName) -> void:
	room = to
	for id: StringName in _groups:
		(_groups[id] as Node3D).visible = inside and id in ROOMS[to]
	light(1.0 if inside else 0.0)


func be_inside(on: bool) -> void:
	if inside == on:
		return
	inside = on
	(rnl as Node3D).visible = not on
	if on:
		_away.clear()
		for id: NodePath in [^"ValleyFrame", ^"Buildings", ^"Attendants", ^"DeepEverfree", ^"Strip", ^"GuideTrail", ^"Appleloosa", ^"CrystalCaves", ^"TideBeach", ^"GhastlyGorge", ^"Cloudsdale"]:
			var n := ranch.get_node_or_null(id) as Node3D
			if n != null and n.visible:
				n.visible = false
				_away.append(n)
	else:
		for n in _away:
			if is_instance_valid(n):
				n.visible = true
		for id: StringName in _groups:
			(_groups[id] as Node3D).visible = false
		light(0.0)
	if ranch.has_method("in_the_wood"):
		ranch.call("in_the_wood", on, STAND + Vector2(0, 4))


func show_for_probe(to := &"court") -> void:
	build_all()
	be_inside(true)
	go(to)
