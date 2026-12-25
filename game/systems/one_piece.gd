extends RefCounted
## MANY SMALL THINGS THAT NEVER MOVE, DRAWN AS ONE (lag 1A, 2026-12-25). Every mesh costs a draw in the depth pass, one in
## the picture, one for its ink line and one in each square of the sun's shadow, however small it is: a pen of sixty
## sticks was some three hundred. join() lays the pieces into one mesh, a surface for each material they wear.


## A mesh of all of `pieces` (MeshInstance3Ds with nothing that bends), as they stand now, in `home`'s own space. The
## pieces themselves are left alone: hide them, or free them. Null when there is nothing to join.
static func join(pieces: Array, home: Node3D) -> MeshInstance3D:
	var tools := {}
	for p: MeshInstance3D in pieces:
		if p == null or p.mesh == null:
			continue
		var at := _from(home, p)
		for s in p.mesh.get_surface_count():
			var mat := p.get_active_material(s)
			if not tools.has(mat):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				tools[mat] = st
			(tools[mat] as SurfaceTool).append_from(p.mesh, s, at)
	if tools.is_empty():
		return null
	var mesh := ArrayMesh.new()
	for mat: Material in tools:
		(tools[mat] as SurfaceTool).commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, mat)
	var out := MeshInstance3D.new()
	out.mesh = mesh
	return out


static func _from(home: Node3D, n: Node3D) -> Transform3D:
	var at := n.transform
	var p := n.get_parent() as Node3D
	while p != null and p != home:
		at = p.transform * at
		p = p.get_parent() as Node3D
	return at
