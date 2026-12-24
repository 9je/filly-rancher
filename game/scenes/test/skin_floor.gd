extends RefCounted
## WHERE A POSED PONY'S SKIN IS, without a renderer: her outermost skinned vertices (26 ways out from
## every bone), moved by a pose. For tools and tests that ask what touches the floor. Slow to
## set up (it reads the meshes), quick to ask; never for the game itself.

const Retarget := preload("res://systems/retarget.gd")

var sk: Skeleton3D
## Skeleton space -> her body's own.
var space: Transform3D
## [bone it follows most, [[bone, weight, point in that bone's space], ...]]
var verts: Array = []


func _init(pony: Node3D) -> void:
	sk = pony.find_children("*", "Skeleton3D", true, false)[0]
	space = Retarget._space(sk, pony)
	var ways: Array[Vector3] = []
	for x in [-1, 0, 1]:
		for y in [-1, 0, 1]:
			for z in [-1, 0, 1]:
				if x != 0 or y != 0 or z != 0:
					ways.append(Vector3(x, y, z).normalized())
	for m: MeshInstance3D in pony.find_children("*", "MeshInstance3D", true, false):
		if m.skin == null or not m.visible:
			continue
		var binds := []
		for i in m.skin.get_bind_count():
			var named := m.skin.get_bind_name(i)
			binds.append([sk.find_bone(named) if named != &"" else m.skin.get_bind_bone(i), m.skin.get_bind_pose(i)])
		for s in m.mesh.get_surface_count():
			_take(m.mesh.surface_get_arrays(s), binds, ways)


func _take(arrays: Array, binds: Array, ways: Array[Vector3]) -> void:
	var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	if at.is_empty() or arrays[Mesh.ARRAY_BONES] == null:
		return
	var bones: PackedInt32Array = PackedInt32Array(arrays[Mesh.ARRAY_BONES])
	var weights: PackedFloat32Array = PackedFloat32Array(arrays[Mesh.ARRAY_WEIGHTS])
	@warning_ignore("integer_division")
	var n := bones.size() / at.size()
	var out := {}
	for i in at.size():
		var top := i * n
		for k in range(i * n + 1, i * n + n):
			if weights[k] > weights[top]:
				top = k
		var b := bones[top]
		if not out.has(b):
			var far := PackedFloat32Array()
			far.resize(ways.size())
			far.fill(-INF)
			var who := PackedInt32Array()
			who.resize(ways.size())
			out[b] = [far, who]
		for w in ways.size():
			var d := at[i].dot(ways[w])
			if d > out[b][0][w]:
				out[b][0][w] = d
				out[b][1][w] = i
	for b: int in out:
		var seen := {}
		for i: int in out[b][1]:
			if seen.has(i):
				continue
			seen[i] = true
			var pulls := []
			for k in n:
				var bind: Array = binds[bones[i * n + k]]
				if weights[i * n + k] > 0.001 and bind[0] >= 0:
					pulls.append([bind[0], weights[i * n + k], (bind[1] as Transform3D) * at[i]])
			if not pulls.is_empty():
				verts.append([binds[b][0], pulls])


static func point(vert: Array, pose: Array) -> Vector3:
	var p := Vector3.ZERO
	var w := 0.0
	for pull: Array in vert[1]:
		p += ((pose[pull[0]] as Transform3D) * (pull[2] as Vector3)) * float(pull[1])
		w += pull[1]
	return p / w


## The lowest skin of the bones `mine` takes (Callable(bone name) -> bool), pose from Retarget._globals.
func lowest(pose: Array, mine := Callable()) -> float:
	var y := INF
	var yes := {}
	for v: Array in verts:
		if mine.is_valid():
			if not yes.has(v[0]):
				yes[v[0]] = mine.call(sk.get_bone_name(v[0]))
			if not yes[v[0]]:
				continue
		y = minf(y, (space * point(v, pose)).y)
	return y


## The pose her skeleton is in now, modifiers and all.
func live_pose() -> Array:
	var out := []
	for b in sk.get_bone_count():
		out.append(sk.get_bone_global_pose(b))
	return out
