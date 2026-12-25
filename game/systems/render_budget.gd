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


## Low draws things a little over half as far and drops shadows under 4 m; Medium three
## quarters (playtest 2026-12-21: Low drew about as much as High). settings.gd's
## apply_graphics() calls set_quality() on every change, the auto-quality's included.
const REACH_SCALE := [0.55, 0.75, 1.0]
const GROUP := &"render_budgeted"
## Ponies (wild, penned) stop drawing past PONY_REACH (a pony far off is still one draw per
## body part per pass); scaled gentler than props so the herd stays spottable for catching.
const PONY_REACH := 110.0
const PONY_SCALE := [0.7, 0.85, 1.0]
var quality := 2


func set_quality(q: int) -> void:
	quality = clampi(q, 0, 2)
	for g in get_tree().get_nodes_in_group(GROUP):
		_apply(g as GeometryInstance3D)


func _apply(g: GeometryInstance3D) -> void:
	if g == null or not is_instance_valid(g):
		return
	var reach: float = g.get_meta(&"rb_reach", 0.0)
	if g.has_meta(&"rb_pony"):
		g.visibility_range_end = PONY_REACH * PONY_SCALE[quality]
		return
	if reach > 0.0:
		g.visibility_range_end = reach * REACH_SCALE[quality] + float(g.get_meta(&"rb_spread", 0.0)) * 0.5
	var size: float = g.get_meta(&"rb_size", 0.0)
	var cast: int = g.get_meta(&"rb_cast", GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	if size < 1.5 or (quality == 0 and size < 4.0):
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		g.cast_shadow = cast as GeometryInstance3D.ShadowCastingSetting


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
		_budget_later.call_deferred(n.get_instance_id())


func _skipped(g: Node) -> bool:
	if g.get_viewport() != get_viewport():
		return true
	# Ponies and people are found by what they are, wherever they stand (the herd is under
	# the skipped Spawner, so this comes first).
	var p := g.get_parent()
	while p != null and p != get_tree().current_scene:
		if p is StageActor or p is Npc:
			return true
		if p is Pony:
			_pony(g)
			return true
		p = p.get_parent()
	for s in _skip:
		if is_instance_valid(s) and (s == g or s.is_ancestor_of(g)):
			return true
	return false


func _pony(g: GeometryInstance3D) -> void:
	if g.is_in_group(GROUP) or g.visibility_range_end > 0.0:
		return
	g.set_meta(&"rb_pony", true)
	g.visibility_range_end_margin = 6.0
	g.add_to_group(GROUP)
	_apply(g)


## (By number: some are gone again within the frame.)
func _budget_later(id: int) -> void:
	var g := instance_from_id(id) as GeometryInstance3D
	if g != null:
		_budget(g)


func _budget(g: GeometryInstance3D) -> void:
	if not is_instance_valid(g) or not g.is_inside_tree():
		return
	# NOTHING BLINKS AT THE END OF ITS REACH (2026-12-24): with no margin a tree came and went on the same
	# step, over and over, as she walked along that distance. It goes a little farther out than it comes back.
	if g.visibility_range_end > 0.0 and g.visibility_range_end_margin <= 0.0:
		g.visibility_range_end_margin = clampf(g.visibility_range_end * 0.03, 2.0, 12.0)
	if _skipped(g):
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
	if g.is_in_group(GROUP):
		return
	g.set_meta(&"rb_size", size)
	g.set_meta(&"rb_cast", g.cast_shadow)
	g.add_to_group(GROUP)
	if g.visibility_range_end > 0.0:
		_apply(g)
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
		g.set_meta(&"rb_reach", reach)
		g.set_meta(&"rb_spread", spread)
		g.visibility_range_end_margin = 4.0
		budgeted += 1
	_apply(g)
