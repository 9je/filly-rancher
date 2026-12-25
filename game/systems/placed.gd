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
	var whole := root == root.get_tree().root
	for id in RenderingServer.instances_cull_aabb(box, world.scenario):
		var g := instance_from_id(id) as GeometryInstance3D
		if g != null and (whole or root.is_ancestor_of(g)):
			out.append(g)
	return out


## The ranch's own that never has a pony, a sun or a screen in it: two thirds of all the nodes there are.
const STILL: Array[StringName] = [&"Rnl", &"ValleyFrame", &"Strip", &"Terrain", &"NightLights"]


## Every `type` below `root` (the tree's root, or the ranch), but not what stands in STILL, nor in a menu: each look through
## everything is 4 ms, and a film begins with five of them.
static func about(root: Node, type: String) -> Array:
	var out := []
	# (The same question twice in a frame: who is about, for the cast and for the lens.)
	var frame := Engine.get_process_frames()
	if not none and _last.get("frame") == frame and _last.get("type") == type and _last.get("root") == root.get_instance_id():
		return (_last["out"] as Array).filter(func(n: Variant) -> bool: return is_instance_valid(n))
	var screens := type == "CanvasLayer"
	for a in root.get_children():
		if a.name in STILL:
			continue
		if a.is_class(type):
			out.append(a)
		if a.get_child_count() < 30:
			out.append_array(a.find_children("*", type, true, false))
			continue
		for b in a.get_children():
			if b.name in STILL or not screens and b is CanvasLayer:
				continue
			if b.is_class(type):
				out.append(b)
			out.append_array(b.find_children("*", type, true, false))
	_last = {"frame": frame, "type": type, "root": root.get_instance_id(), "out": out.duplicate()}
	return out


static var _last := {}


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
