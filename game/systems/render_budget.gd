extends Node
## THE DRAW BUDGET (owner playtest 2026-12-21 N5/N9/N14: "maybe 15 fps", "worse than
## yesterday", "depending on where he is in the map"). perf_census.gd counted 1700 objects in
## the worst view: 370 prop batches, every wild bush (19 parts since the modelled bush), pens,
## buildings, all drawn at any distance (no visibility range) and mostly casting shadows; 6000+
## draws with the toon outlines. This gives every object a view distance by its size, and
## takes small things out of the shadow pass:
##   longest side < 0.5 m: 32 m, no shadow
##   < 1.5 m: 58 m, no shadow
##   < 4 m:  105 m
##   < 12 m: 180 m
##   bigger: 230 m for map prop batches (trees), else no limit (buildings, terrain)
## Objects that already have a range keep it. The distant backdrop, the valley frame, the
## ground, the sky, ponies, people, the player and anything in a SubViewport are left alone.
## It runs over the scene at start and on every object added later (bushes, pens, games).

const SKIP_NAMES := [&"Backdrop", &"ValleyFrame", &"Ground", &"Terrain", &"SkyDome", &"SkyRig",
	&"Player", &"People", &"Spawner", &"Attendants", &"NightLights", &"SkyEvents"]
## A MultiMesh (the map's props: one per prop per 32 m square) is judged by one instance's
## size, and its reach grows by half its spread, so its far edge is not cut short.

var _skip: Array[Node] = []
var budgeted := 0


func _ready() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	for n in SKIP_NAMES:
		for found in scene.find_children(String(n), "", true, false):
			_skip.append(found)
	for v in scene.find_children("*", "GeometryInstance3D", true, false):
		_budget(v as GeometryInstance3D)
	get_tree().node_added.connect(_on_node_added)
	print("RENDER_BUDGET applied to %d objects" % budgeted)


func _on_node_added(n: Node) -> void:
	if n is GeometryInstance3D:
		# Deferred: the node is placed and scaled after add_child.
		_budget.call_deferred(n)


func _skipped(g: Node) -> bool:
	if g.get_viewport() != get_viewport():
		return true
	for s in _skip:
		if is_instance_valid(s) and (s == g or s.is_ancestor_of(g)):
			return true
	# Ponies and people are found by what they are, wherever they stand.
	var p := g.get_parent()
	while p != null and p != get_tree().current_scene:
		if p is StageActor or p is Pony or p is Npc:
			return true
		p = p.get_parent()
	return false


func _budget(g: GeometryInstance3D) -> void:
	if not is_instance_valid(g) or not g.is_inside_tree() or _skipped(g):
		return
	var b := g.global_transform.basis
	var scl := maxf(b.x.length(), maxf(b.y.length(), b.z.length()))
	var size := g.get_aabb().size.length() * scl
	var spread := 0.0
	var mmi := g as MultiMeshInstance3D
	if mmi != null:
		var mm := mmi.multimesh
		if mm == null or mm.mesh == null:
			return
		spread = size
		size = mm.mesh.get_aabb().size.length() * scl
	if size < 1.5:
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if g.visibility_range_end > 0.0:
		return
	var reach := 0.0
	if size < 0.5:
		reach = 32.0
	elif size < 1.5:
		reach = 58.0
	elif size < 4.0:
		reach = 105.0
	elif size < 12.0:
		reach = 180.0
	elif mmi != null:
		# Big props (trees) in a 32 m batch: the far ones go too; the backdrop and the valley
		# frame carry the skyline past this.
		reach = 230.0
	if reach > 0.0:
		g.visibility_range_end = reach + spread * 0.5
		g.visibility_range_end_margin = 4.0
		budgeted += 1
