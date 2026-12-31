extends RefCounted
## CAN SHE SEE IT? A menu with a dark sheet on a higher layer is a black screen with no way out (Esc while asleep stopped the world with the ranch's
## black sheet at 0.896 over the menu on layer 3; 2026-12-31). Every scene has its own way of going black (first_sight, night_heist, last_one, ...),
## so nobody is asked: the screen's own layers are looked through.

## How dark a sheet over all of it may be.
const CLEAR := 0.35


## What lies over `menu` ("PalaceFade 0.90 on 90"), or "".
static func over(menu: CanvasLayer) -> String:
	if menu == null or not menu.is_inside_tree():
		return ""
	var size := menu.get_viewport().get_visible_rect().size
	for n: Node in menu.get_tree().root.find_children("*", "CanvasLayer", true, false):
		var l := n as CanvasLayer
		if l == menu or menu.is_ancestor_of(l) or not l.visible or l.layer <= menu.layer:
			continue
		for c: Node in l.get_children():
			var a := _dark(c, size)
			if a > CLEAR:
				return "%s %.2f on %d" % [l.name, a, l.layer]
	return ""


static func _dark(n: Node, size: Vector2) -> float:
	var c := n as Control
	if c == null or not c.visible or c.modulate.a <= CLEAR:
		return 0.0
	var a := 0.0
	var r := c.get_global_rect()
	if r.size.x >= size.x * 0.9 and r.size.y >= size.y * 0.9:
		if c is ColorRect:
			a = (c as ColorRect).color.a
		elif c is TextureRect and (c as TextureRect).texture != null:
			a = 1.0
		elif c is Panel or c is PanelContainer:
			var box := c.get_theme_stylebox(&"panel") as StyleBoxFlat
			a = box.bg_color.a if box != null and box.draw_center else 0.0
		a *= c.self_modulate.a
	for k: Node in c.get_children():
		a = maxf(a, _dark(k, size))
	return a * c.modulate.a
