extends RefCounted
## WHERE THE COPIES IN A MULTIMESH STAND. With no picture (--headless) the engine keeps no places for them, so a
## checker that asks what is in front of a lens saw no trees at all: there, whoever plants them leaves the list here.
## With a picture nothing is kept twice.

static var none := DisplayServer.get_name() == "headless"
const KEY := &"placed"
## A probe that times the game without a screen (--as-seen, systems/reader.gd) is told of nothing drawn: with a picture the
## engine's own list answers in no time, and the look through every copy in the valley that stands in for it here was
## 100 to 580 ms of a film's first frame that no player ever had (2026-12-31).
static var timed := none and not preload("res://systems/reader.gd").no_picture


## Everything drawn whose box meets `box`, below `root`. The engine keeps what is drawn sorted by place and is asked for
## it: the whole tree gone through for it, some ten thousand nodes, was 20 to 100 ms at every cut to another place. (With
## no picture it knows no sizes, so there the tree it is.)
static func drawn_in(root: Node, box: AABB) -> Array:
	if timed:
		return []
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


## The ranch's own that never has a pony, a sun or a screen in it.
const STILL: Array[StringName] = [&"Rnl", &"ValleyFrame", &"Strip", &"Terrain", &"NightLights"]


## Every `type` (one of KNOWN) below `root` (the tree's root, or the ranch), but not what stands in STILL, nor in a menu.
## A film begins with five such questions. Each was a look through everything there is, 3 to 6 ms: now who comes is
## written down as they come (lag 1A, 2026-12-25), after one look through everything the first time.
const KNOWN: Array[String] = ["CharacterBody3D", "Skeleton3D", "CanvasLayer", "DirectionalLight3D"]
## type -> {instance id: true}
static var _here := {}


static func watch(tree: SceneTree) -> void:
	if not _here.is_empty():
		return
	for type in KNOWN:
		_here[type] = {}
		for n in tree.root.find_children("*", type, true, false):
			_here[type][n.get_instance_id()] = true
	tree.node_added.connect(_came)


static func _came(n: Node) -> void:
	if n is Skeleton3D:
		_here["Skeleton3D"][n.get_instance_id()] = true
	elif n is CharacterBody3D:
		_here["CharacterBody3D"][n.get_instance_id()] = true
	elif n is CanvasLayer:
		_here["CanvasLayer"][n.get_instance_id()] = true
	elif n is DirectionalLight3D:
		_here["DirectionalLight3D"][n.get_instance_id()] = true


static func about(root: Node, type: String) -> Array:
	watch(root.get_tree())
	var out := []
	var all: Dictionary = _here[type]
	for id: int in all.keys():
		var n := instance_from_id(id) as Node
		if n == null:
			all.erase(id)
			continue
		if not n.is_inside_tree() or n.is_queued_for_deletion():
			continue
		var up := n.get_parent()
		while up != null and up != root and not up.name in STILL and (type == "CanvasLayer" or not up is CanvasLayer):
			up = up.get_parent()
		if up == root:
			out.append(n)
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
