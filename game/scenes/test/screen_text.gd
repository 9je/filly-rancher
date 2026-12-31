extends RefCounted
## Every word on the screen just now, top to bottom: for somebody who has never seen the game and is given only a picture
## and this (docs/WORK_RULES.md, clarity).
static func of(tree: SceneTree) -> Array[String]:
	var found: Array = []
	var screen := tree.root.get_visible_rect()
	for kind in ["Label", "RichTextLabel", "Button"]:
		for c: Control in tree.root.find_children("*", kind, true, false):
			if not c.is_visible_in_tree() or _alpha(c) < 0.25:
				continue
			var s: String = c.call("get_parsed_text") if c is RichTextLabel else String(c.get("text"))
			s = s.strip_edges().replace("\n", " / ")
			var r := c.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, c.size)
			if s != "" and screen.intersects(r):
				found.append([r.position.y, r.position.x, s])
	found.sort()
	var cam := tree.root.get_camera_3d()
	for c: Label3D in tree.root.find_children("*", "Label3D", true, false):
		if cam != null and c.is_visible_in_tree() and c.modulate.a > 0.25 and c.text != "" and not cam.is_position_behind(c.global_position) \
				and screen.has_point(cam.unproject_position(c.global_position)) and cam.global_position.distance_to(c.global_position) < 40.0:
			found.append([9999.0, 0.0, "(in the world) " + c.text.replace("\n", " / ")])
	var out: Array[String] = []
	for f: Array in found:
		if not out.has(f[2]):
			out.append(f[2])
	return out


static func _alpha(c: CanvasItem) -> float:
	var a := c.self_modulate.a
	var n: Node = c
	while n is CanvasItem:
		a *= (n as CanvasItem).modulate.a
		n = n.get_parent()
	return a
