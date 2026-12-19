extends RefCounted
## ONE SHORT LINE OVER SOMEPONY'S HEAD (owner 2026-12-18: "one short line per bark, never a box
## the player has to click through"). A Label3D bubble that rises a little and fades.

static func pop(over: Node3D, text: String, secs := 2.6) -> Label3D:
	if over == null or not is_instance_valid(over) or not over.is_inside_tree() \
			or OS.get_cmdline_user_args().has("--no-text"):
		return null
	for c in over.get_children():
		if c is Label3D and c.has_meta(&"bark"):
			c.queue_free()
	var l := Label3D.new()
	l.set_meta(&"bark", true)
	l.text = text
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = true
	l.pixel_size = 0.0011
	l.font_size = 30
	l.outline_size = 10
	l.modulate = Color(1, 1, 1)
	l.outline_modulate = Color(0.25, 0.12, 0.3)
	l.position = Vector3(0, 2.3, 0)
	over.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", 2.55, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(secs)
	tw.tween_property(l, "modulate:a", 0.0, 0.4)
	tw.tween_callback(l.queue_free)
	return l
