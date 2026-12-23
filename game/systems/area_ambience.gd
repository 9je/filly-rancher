class_name AreaAmbience
extends Node
## EVERY PLACE IN THE VALLEY SOUNDS LIKE ITSELF (friends build, 2026-12-18: "every area has its
## own ambience"). The phase's beds (Sound.BEDS: dawn chorus, day meadow, dusk, night) are the
## floor everywhere; this lays one more bed per PLACE over them, by how close she stands to it:
## the town square's fete bustle, the orchard's midday birds and insects, the brook along the
## river, the lake's lapping, the Everfree's woods, the ranch's farmyard birds, and skylarks
## over the open meadow between them. Walking from the ranch into town crossfades by distance,
## not at a line.
##
## A CHILD OF THE Sound AUTOLOAD, and presentation only: it reads where the player is and what
## phase Sound was last told, and decides nothing the game reads. It plays from Sound.LIBRARY
## (the corpus test holds every file) on its own voices, one per AREA_BEDS row, on the Ambient
## bus, so the phase/zone bed machinery and its tests are untouched.
##
## ONLY IN THE RNL VALLEY (core-loop): the current scene must offer `rnl_world` and `player`
## (ranch.gd does). Anywhere else (the title, the old map, a test stage) every weight is 0.
##
## LEVELS. Each row's volume_db is under the phase bed (0 dB at -24 LUFS), never over it: the
## owner once found the ambience too loud, so a place adds colour, not volume. Inside the
## casino every place bed is silent.
##
## IT ALSO NAMES THE GROUND UNDER HER HOOVES. The valley's ground is one RnL mesh per material,
## each with its own trimesh body; Player.surface_for() reads a `step_surface` meta on the
## collider or its first ancestors and otherwise calls any non-Terrain collider timber, so
## every step in the valley sounded like a porch. tag_ground() stamps each ground mesh with
## its material's surface (grass, dirt road, cobbles, boards) once the valley is built.

## Sound.gd's own names, written out: sound.gd preloads this file, so this one cannot
## preload it back.
const BUS_AMBIENT := &"Ambient"
const LayersScript := preload("res://world/collision_layers.gd")
const SILENT_DB := -60.0
const ZONE_CASINO := &"casino"
const ZONE_NONE := &""

## place -> {bed, volume_db, phases: [dawn, day, dusk, night] gain 0..1}. Where each place is
## lives in AREAS (land places) or is the water itself (river).
const AREA_BEDS: Dictionary = {
	&"town": {"bed": &"bed_town_fete", "volume_db": -5.0, "phases": [0.35, 1.0, 0.55, 0.0]},
	&"orchard": {"bed": &"bed_orchard_midday", "volume_db": -4.0, "phases": [0.5, 1.0, 0.4, 0.0]},
	&"ranch": {"bed": &"bed_ranch_farmyard", "volume_db": -7.0, "phases": [0.8, 1.0, 0.5, 0.0]},
	&"everfree": {"bed": &"bed_woods_summer", "volume_db": -3.0, "phases": [0.7, 1.0, 0.7, 0.25]},
	&"lake": {"bed": &"bed_lake_lap", "volume_db": -4.0, "phases": [1.0, 1.0, 1.0, 1.0]},
	&"river": {"bed": &"bed_river_brook", "volume_db": -5.0, "phases": [1.0, 1.0, 1.0, 1.0]},
	&"meadow": {"bed": &"bed_meadow_larks", "volume_db": -9.0, "phases": [0.5, 1.0, 0.15, 0.0]},
}

## Land places in the valley (Godot x, z): full weight inside `radius`, fading to nothing
## `fade` metres further out. Read off the valley plan (playtest/2026-12-15/rnlplan) and
## RnlLayout: the homestead sits at its HOME_SHIFT, the regions at REGION_CENTRES.
const AREAS: Dictionary = {
	&"town": {"centre": Vector2(5.0, -28.0), "radius": 28.0, "fade": 20.0},
	&"ranch": {"centre": Vector2(-80.0, 0.0), "radius": 22.0, "fade": 16.0},
	&"orchard": {"centre": Vector2(-52.0, 44.0), "radius": 16.0, "fade": 14.0},
	&"everfree": {"centre": Vector2(74.0, 56.0), "radius": 18.0, "fade": 14.0},
	&"lake": {"centre": Vector2(64.0, -30.0), "radius": 9.0, "fade": 12.0},
}
## The brook is loudest at the water's edge and gone this far from it.
const RIVER_NEAR := 3.0
const RIVER_FAR := 15.0
const WATER_CELL := 3.0
## How fast a place fades in or out as she walks, in amplitude per second.
const SLEW := 0.6
const TICK := 0.2

var _voices: Dictionary = {}
var _amp: Dictionary = {}
var _t := 0.0
var _water: Dictionary = {}
var _tagged_world: Object = null
## Tests: pin the player position instead of reading the scene (Vector2.INF = off).
var position_override := Vector2.INF


func _ready() -> void:
	for place: StringName in AREA_BEDS.keys():
		var v := AudioStreamPlayer.new()
		v.name = "Area_%s" % place
		v.bus = String(BUS_AMBIENT)
		v.process_mode = Node.PROCESS_MODE_ALWAYS
		v.volume_db = SILENT_DB
		add_child(v)
		_voices[place] = v
		_amp[place] = 0.0


## Every place's weight (0..1) for a player standing at `p`, before the phase gate. Pure apart
## from the water map, which is empty until the valley is built.
func weights_at(p: Vector2) -> Dictionary:
	var out := {}
	var land := 0.0
	for place: StringName in AREAS.keys():
		var a: Dictionary = AREAS[place]
		var d := p.distance_to(a.centre)
		var w := clampf(1.0 - (d - float(a.radius)) / float(a.fade), 0.0, 1.0)
		w = w * w * (3.0 - 2.0 * w)
		out[place] = w
		land = maxf(land, w)
	var r := river_weight(p) * (1.0 - float(out.get(&"lake", 0.0)))
	out[&"river"] = r
	# The open meadow is wherever no other place is.
	out[&"meadow"] = clampf(1.0 - land, 0.0, 1.0) * (1.0 - 0.5 * r)
	return out


## 1 at the water's edge, 0 from RIVER_FAR out; 0 everywhere before the valley is built.
func river_weight(p: Vector2) -> float:
	if _water.is_empty():
		return 0.0
	var reach := int(ceil(RIVER_FAR / WATER_CELL))
	var c := Vector2i(floori(p.x / WATER_CELL), floori(p.y / WATER_CELL))
	var best := INF
	for dx in range(-reach, reach + 1):
		for dz in range(-reach, reach + 1):
			if _water.has(Vector2i(c.x + dx, c.y + dz)):
				best = minf(best, Vector2(dx, dz).length() * WATER_CELL)
	if best == INF:
		return 0.0
	return clampf(1.0 - (best - RIVER_NEAR) / (RIVER_FAR - RIVER_NEAR), 0.0, 1.0)


## A phase's gain for `place` (phase -1, before any clock, counts as day).
static func phase_gain(place: StringName, phase: int) -> float:
	var row: Dictionary = AREA_BEDS.get(place, {})
	var gains: Array = row.get("phases", [0.0, 0.0, 0.0, 0.0])
	return float(gains[clampi(phase if phase >= 0 else 1, 0, 3)])


## The amplitude each place's voice is heading for right now (for tests and the gate).
func targets(p: Vector2, phase: int, zone: StringName) -> Dictionary:
	var out := {}
	var w := weights_at(p)
	for place: StringName in AREA_BEDS.keys():
		out[place] = 0.0 if zone == ZONE_CASINO or zone == &"wood" or zone == &"desert" or zone == &"caves" or zone == &"shore" \
			else float(w.get(place, 0.0)) * phase_gain(place, phase)
	return out


func current_amp(place: StringName) -> float:
	return float(_amp.get(place, 0.0))


func silence() -> void:
	for place: StringName in _voices.keys():
		var v: AudioStreamPlayer = _voices[place]
		v.stop()
		v.volume_db = SILENT_DB
		_amp[place] = 0.0


func _process(delta: float) -> void:
	_t += delta
	if _t < TICK:
		return
	var step := _t
	_t = 0.0
	var p := _player_xz()
	var sound := get_parent()
	var phase: int = int(sound.call("current_phase")) if sound != null and sound.has_method("current_phase") else 1
	var zone: StringName = sound.call("current_zone") if sound != null and sound.has_method("current_zone") \
		else ZONE_NONE
	var want: Dictionary = {}
	if p == Vector2.INF:
		for place: StringName in AREA_BEDS.keys():
			want[place] = 0.0
	else:
		want = targets(p, phase, zone)
	for place: StringName in AREA_BEDS.keys():
		var a := move_toward(float(_amp[place]), float(want[place]), SLEW * step)
		_amp[place] = a
		_drive(place, a)


func _drive(place: StringName, a: float) -> void:
	var v: AudioStreamPlayer = _voices[place]
	if a <= 0.002:
		if v.playing:
			v.stop()
		v.volume_db = SILENT_DB
		return
	var row: Dictionary = AREA_BEDS[place]
	v.volume_db = float(row.volume_db) + linear_to_db(a)
	if not v.playing:
		var sound := get_parent()
		if sound == null or not sound.has_method("entry"):
			return
		var entry: Dictionary = sound.call("entry", StringName(row.bed))
		var paths: PackedStringArray = entry.get("paths", PackedStringArray())
		if paths.is_empty():
			return
		var stream := sound.call("stream_for", paths[0]) as AudioStream
		if stream == null:
			return
		v.stream = stream
		# Start somewhere in the loop, so a place never opens on the same second.
		v.play(fmod(float(hash(place) % 997) * 0.37, maxf(1.0, stream.get_length() - 1.0)))


func _player_xz() -> Vector2:
	if position_override != Vector2.INF:
		return position_override
	if not is_inside_tree():
		return Vector2.INF
	var scene := get_tree().current_scene
	if scene == null:
		return Vector2.INF
	var world: Variant = scene.get(&"rnl_world")
	var player: Variant = scene.get(&"player")
	if not (world is Node3D) or not (player is Node3D) or not is_instance_valid(world) \
			or not is_instance_valid(player):
		return Vector2.INF
	if _tagged_world != world:
		_tagged_world = world
		tag_ground(world as Node3D)
		_water = water_cells(world as Node3D)
	var at := (player as Node3D).global_position
	return Vector2(at.x, at.z)


# --- the ground under her hooves ------------------------------------------------------------

## The hoofstep set for an RnL material name (Player.SURFACE_* ids).
static func surface_for_material(material_name: String) -> StringName:
	var n := material_name.to_lower()
	if n.contains("grass"):
		return &"hoof_grass"
	if n.contains("dirt") or n.contains("water") or n.contains("mud"):
		return &"hoof_dirt"
	if n.contains("wood") or n.contains("plank") or n.contains("stare") or n.contains("stage"):
		return &"hoof_wood"
	if n.contains("stone") or n.contains("concrete") or n.contains("tile") or n.contains("checker") \
			or n.contains("pool") or n.contains("diving") or n.contains("brick") or n.contains("cobble"):
		return &"hoof_stone"
	return &""


## Stamp every ground mesh of the valley with the surface its material reads as. A mesh with
## several materials takes the one covering most of it (by vertex count); one that names no
## surface (dev textures, black trim) is left alone and keeps the open-ground default.
static func tag_ground(world: Node3D) -> int:
	var ground := world.get_node_or_null(^"Ground")
	if ground == null:
		return 0
	var tagged := 0
	for mi: MeshInstance3D in ground.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		var votes := {}
		for i in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(i)
			if mat == null:
				continue
			var s := surface_for_material(mat.resource_name)
			if s == &"":
				continue
			var arrays := mi.mesh.surface_get_arrays(i)
			var count := (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			votes[s] = int(votes.get(s, 0)) + count
		var best: StringName = &""
		var most := -1
		for s: StringName in votes.keys():
			if int(votes[s]) > most:
				most = int(votes[s])
				best = s
		if best != &"":
			mi.set_meta(&"step_surface", best)
			tagged += 1
	return tagged


## The water's footprint on a WATER_CELL grid: every cell a water triangle covers.
static func water_cells(world: Node3D) -> Dictionary:
	var out := {}
	var ground := world.get_node_or_null(^"Ground")
	if ground == null:
		return out
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state \
		if world.is_inside_tree() else null
	for mi: MeshInstance3D in ground.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(i)
			if mat == null or not mat.resource_name.to_lower().contains("water"):
				continue
			# The town's swimming pool is water too, and a brook burbling out of it is wrong.
			if mi.get_aabb().size.x < 20.0 and mi.get_aabb().size.z < 20.0:
				continue
			var arrays := mi.mesh.surface_get_arrays(i)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null \
				else PackedInt32Array()
			var xf := mi.global_transform
			var tri := index.size() / 3 if not index.is_empty() else verts.size() / 3
			for t in tri:
				var a := xf * verts[index[t * 3] if not index.is_empty() else t * 3]
				var b := xf * verts[index[t * 3 + 1] if not index.is_empty() else t * 3 + 1]
				var c := xf * verts[index[t * 3 + 2] if not index.is_empty() else t * 3 + 2]
				var marked := {}
				_mark_triangle(marked, Vector2(a.x, a.z), Vector2(b.x, b.z), Vector2(c.x, c.z))
				# The valley's water is one wide sheet laid UNDER the ground (665 m by 700):
				# a cell is water only where a ray from the sky meets the sheet first.
				var top := maxf(a.y, maxf(b.y, c.y))
				for cell: Vector2i in marked.keys():
					if out.has(cell):
						continue
					var x := (cell.x + 0.5) * WATER_CELL
					var z := (cell.y + 0.5) * WATER_CELL
					# Only where she can hear it from: the valley floor and a brook's reach.
					if not RnlLayout.BOUNDS.grow(RIVER_FAR).has_point(Vector2(x, z)):
						continue
					if space == null:
						out[cell] = true
						continue
					var q := PhysicsRayQueryParameters3D.create(Vector3(x, top + 40.0, z),
						Vector3(x, top - 20.0, z), LayersScript.TERRAIN)
					var hit := space.intersect_ray(q)
					if not hit.is_empty() and hit.collider is Node and (hit.collider as Node).get_parent() == mi:
						out[cell] = true
	return out


static func _mark_triangle(out: Dictionary, a: Vector2, b: Vector2, c: Vector2) -> void:
	var lo := Vector2i(floori(minf(a.x, minf(b.x, c.x)) / WATER_CELL), floori(minf(a.y, minf(b.y, c.y)) / WATER_CELL))
	var hi := Vector2i(floori(maxf(a.x, maxf(b.x, c.x)) / WATER_CELL), floori(maxf(a.y, maxf(b.y, c.y)) / WATER_CELL))
	# A sliver smaller than a cell still marks the cell its first corner is in.
	out[Vector2i(floori(a.x / WATER_CELL), floori(a.y / WATER_CELL))] = true
	if (hi.x - lo.x + 1) * (hi.y - lo.y + 1) > 40000:
		return
	for x in range(lo.x, hi.x + 1):
		for z in range(lo.y, hi.y + 1):
			var p := Vector2((x + 0.5) * WATER_CELL, (z + 0.5) * WATER_CELL)
			if Geometry2D.point_is_inside_triangle(p, a, b, c):
				out[Vector2i(x, z)] = true
