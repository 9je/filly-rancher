extends RefCounted
## WHERE THE COPIES IN A MULTIMESH STAND. With no picture (--headless) the engine keeps no places for them, so a
## checker that asks what is in front of a lens saw no trees at all: there, whoever plants them leaves the list here.
## With a picture nothing is kept twice.

static var none := DisplayServer.get_name() == "headless"
const KEY := &"placed"


## Everything drawn whose box meets `box`, below `root`. The engine keeps what is drawn sorted by place and is asked for
## it: the whole tree gone through for it, some ten thousand nodes, was 20 to 100 ms at every cut to another place. (With
## no picture it knows no sizes, so there the tree it is.)
static func drawn_in(root: Node, box: AABB) -> Array:
	var vp := root.get_viewport() if root.is_inside_tree() else null
	var world := vp.find_world_3d() if vp != null else null
	if none or world == null:
		return root.find_children("*", "GeometryInstance3D", true, false)
	var out := []
	for id in RenderingServer.instances_cull_aabb(box, world.scenario):
		var g := instance_from_id(id) as GeometryInstance3D
		if g != null and root.is_ancestor_of(g):
			out.append(g)
	return out


static func keep(mm: MultiMesh, xfs: Array) -> void:
	if none:
		mm.set_meta(KEY, xfs)


static func at(mm: MultiMesh, i: int) -> Transform3D:
	if none:
		var l: Array = mm.get_meta(KEY, [])
		return l[i] if i < l.size() else Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -900, 0))
	return mm.get_instance_transform(i)


static func put(mm: MultiMesh, i: int, xf: Transform3D) -> void:
	if none:
		var l: Array = mm.get_meta(KEY, [])
		if i < l.size():
			l[i] = xf
	mm.set_instance_transform(i, xf)
