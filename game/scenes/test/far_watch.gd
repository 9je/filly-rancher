extends Node
## WHAT render_budget.gd HID WRONGLY till 2026-12-31, by name. FILLY_FAR=1 on any probe that boots with ps_boot.gd: every half
## second, each thing in sight that the old rule (its size at birth, no word of its wide box) would not have drawn and the new one does.
##   HID <metres to the lens> old <reach> new <reach> <class> <path> | <script of the nearest parent that has one>

var _old := {}
var _said := {}
var _in := 0.0
var _looks := 0


static func on(tree: SceneTree) -> void:
	var w: Node = (load("res://scenes/test/far_watch.gd") as GDScript).new()
	w.name = "FarWatch"
	tree.root.add_child(w)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(func(n: Node) -> void:
		if n is GeometryInstance3D:
			_birth.call_deferred(n.get_instance_id()))


func _birth(id: int) -> void:
	var g := instance_from_id(id) as GeometryInstance3D
	if g == null or not g.is_inside_tree() or _old.has(id) or g.visibility_range_end > 0.0 and not g.has_meta(&"rb_reach"):
		return
	var b := g.global_transform.basis
	var scl := maxf(b.x.length(), maxf(b.y.length(), b.z.length()))
	var size := g.get_aabb().size.length() * scl
	var spread := 0.0
	var mmi := g as MultiMeshInstance3D
	if mmi != null:
		if mmi.multimesh == null or mmi.multimesh.mesh == null:
			return
		spread = size
		size = mmi.multimesh.mesh.get_aabb().size.length() * scl
	var reach := 32.0 if size < 0.5 else 58.0 if size < 1.5 else 105.0 if size < 4.0 else 180.0 if size < 12.0 else 230.0 if mmi != null else 0.0
	if reach > 0.0:
		_old[id] = reach + spread * 0.5


func _process(delta: float) -> void:
	_in -= delta
	var cam := get_viewport().get_camera_3d()
	if _in > 0.0 or cam == null:
		return
	_in = 0.5
	_looks += 1
	if _looks % 60 == 1:
		print("FAR %d things known, %d in the budget, lens %s" % [_old.size(), get_tree().get_node_count_in_group(&"render_budgeted"), cam.global_position])
	var bud := get_tree().root.find_child("RenderBudget", true, false)
	for id: int in _old.keys():
		if not is_instance_id_valid(id):
			_old.erase(id)
			continue
		var g := instance_from_id(id) as GeometryInstance3D
		if _said.has(id) or not g.is_visible_in_tree() or bud != null and bool(bud.call("_skipped", g)) and not g.has_meta(&"budget_skip"):
			continue
		if "emitting" in g and not bool(g.get("emitting")):
			continue
		var box := g.custom_aabb if g.custom_aabb.has_volume() else g.get(&"visibility_aabb") as AABB if "visibility_aabb" in g else g.get_aabb()
		if box.size.length() <= 0.0:
			continue
		var d := cam.global_position.distance_to(g.global_transform * box.get_center())
		if d < float(_old[id]) + 4.0 or g.visibility_range_end > 0.0 and d > g.visibility_range_end:
			continue
		if box.size.length() < 60.0 and not cam.is_position_in_frustum(g.global_transform * box.get_center()):
			continue
		if not g.is_in_group(&"render_budgeted") and not g.has_meta(&"budget_skip"):
			continue
		_said[id] = true
		var by := ""
		var p: Node = g
		while p != null and by == "":
			by = (p.get_script() as Script).resource_path.get_file() if p.get_script() != null else ""
			p = p.get_parent()
		var kind := "%s %s" % [by, g.get_class()]
		if _said.has(kind):
			continue
		_said[kind] = true
		print("HID %.0f old %.0f new %.0f %s %s | %s" % [d, _old[id], g.visibility_range_end, g.get_class(), g.get_path(), by])
