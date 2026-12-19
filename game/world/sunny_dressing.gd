extends RefCounted
## SUNNY ACRES HOMES, DRESSED (Act One; docs/CORE_LOOP.md: "a bright little station with
## bunting"). Two swags of triangle bunting across the Depot's front, in the show's candy
## colours, and a flower tub either side of the door. Built in the building's own frame (its
## front is local +Z, the ground local y 0); ranch.gd adds it on Days 1 and 2 and takes it
## away from Day 3 (_dress_depot()).

const BUNTING: Array[Color] = [Color(1.0, 0.55, 0.7), Color(1.0, 0.86, 0.36),
	Color(0.55, 0.82, 1.0), Color(0.62, 0.9, 0.55), Color(0.8, 0.62, 1.0), Color(1.0, 0.68, 0.42)]
const CORD := Color(0.96, 0.94, 0.88)
const TUB := Color(0.62, 0.4, 0.26)
const FLOWERS: Array[Color] = [Color(1.0, 0.5, 0.65), Color(1.0, 0.9, 0.4),
	Color(0.98, 0.98, 1.0), Color(0.72, 0.55, 1.0)]


static func build(width: float, depth: float, door_width: float, door_height: float) -> Node3D:
	var root := Node3D.new()
	var front := depth * 0.5 + 0.25
	var top := door_height + 1.3
	# Two swags meeting over the door, and a lower one across the door itself.
	var half := minf(width * 0.42, 6.5)
	_swag(root, Vector3(-half, top + 0.9, front), Vector3(0, top + 1.1, front), 0.7)
	_swag(root, Vector3(0, top + 1.1, front), Vector3(half, top + 0.9, front), 0.7)
	_swag(root, Vector3(-door_width * 0.75, door_height + 0.45, front + 0.05),
		Vector3(door_width * 0.75, door_height + 0.45, front + 0.05), 0.35)
	# Flower tubs either side of the door.
	for sx in [-1.0, 1.0]:
		_tub(root, Vector3(sx * (door_width * 0.5 + 0.9), 0.0, front + 0.6))
	ToonStyler.style(root, &"prop")
	return root


## One swag: a cord sagging `sag` metres between `a` and `b`, a pennant every 0.42 m.
static func _swag(root: Node3D, a: Vector3, b: Vector3, sag: float) -> void:
	var span := a.distance_to(b)
	var n := maxi(2, int(span / 0.42))
	var cord_mat := StandardMaterial3D.new()
	cord_mat.albedo_color = CORD
	var pts: Array[Vector3] = []
	for i in n + 1:
		var t := float(i) / float(n)
		pts.append(a.lerp(b, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0))
	for i in n:
		var p0 := pts[i]
		var p1 := pts[i + 1]
		var seg := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(p0.distance_to(p1), 0.025, 0.025)
		seg.mesh = cm
		seg.material_override = cord_mat
		# No shadow: at noon the cord laid one long thin dark line down the lawn beside the
		# Depot (docs/MAP_AUDIT.md round 4); the pennants keep theirs.
		seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		seg.position = (p0 + p1) * 0.5
		seg.rotation.z = atan2(p1.y - p0.y, p1.x - p0.x)
		root.add_child(seg)
		# A pennant hanging from the middle of the segment: a downward triangle.
		var flag := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.3, 0.36, 0.02)
		flag.mesh = pm
		var fm := StandardMaterial3D.new()
		fm.albedo_color = BUNTING[i % BUNTING.size()]
		fm.cull_mode = BaseMaterial3D.CULL_DISABLED
		flag.material_override = fm
		flag.position = (p0 + p1) * 0.5 - Vector3(0, 0.19, 0)
		flag.rotation.z = PI
		root.add_child(flag)


static func _tub(root: Node3D, at: Vector3) -> void:
	var tub := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.42
	tm.bottom_radius = 0.34
	tm.height = 0.5
	tub.mesh = tm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = TUB
	tub.material_override = mat
	tub.position = at + Vector3(0, 0.25, 0)
	root.add_child(tub)
	var leaves := MeshInstance3D.new()
	var lm := SphereMesh.new()
	lm.radius = 0.42
	lm.height = 0.5
	leaves.mesh = lm
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = Color(0.4, 0.7, 0.34)
	leaves.material_override = lmat
	leaves.position = at + Vector3(0, 0.6, 0)
	root.add_child(leaves)
	var head := SphereMesh.new()
	head.radius = 0.11
	head.height = 0.2
	for i in 7:
		var ang := TAU * float(i) / 7.0
		var f := MeshInstance3D.new()
		f.mesh = head
		var fm := StandardMaterial3D.new()
		fm.albedo_color = FLOWERS[i % FLOWERS.size()]
		f.material_override = fm
		f.position = at + Vector3(cos(ang) * 0.27, 0.8 + 0.05 * sin(ang * 3.0), sin(ang) * 0.27)
		root.add_child(f)
