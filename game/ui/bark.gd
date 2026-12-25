extends RefCounted
## ONE SHORT LINE OVER SOMEPONY'S HEAD (owner 2026-12-18: "one short line per bark, never a box
## the player has to click through"). A Label3D bubble that rises a little and fades.

const MenuStyleScript := preload("res://ui/menu_style.gd")


## While somepony's own story is on (world/kept_story.gd), only those in it are heard: a passer-by
## does not talk over the pause in a joke.
static var solo: Node = null


## `who`: whose voice it is, when `over` is not the pony herself (Trixie, inside her cabinet).
static func pop(over: Node3D, text: String, secs := 2.6, who: StringName = &"") -> Label3D:
	if over == null or not is_instance_valid(over) or not over.is_inside_tree() \
			or OS.get_cmdline_user_args().has("--no-text"):
		return null
	if is_instance_valid(solo) and solo.is_inside_tree() and not solo.is_ancestor_of(over):
		return null
	hush(over)
	var l := Label3D.new()
	l.set_meta(&"bark", true)
	l.add_to_group(&"barks")
	l.text = text
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = true
	# The game's own round letters, drawn big and shown small: at 30 px the thin body font had
	# no outline to speak of and went pale against the hills (2026-12-22).
	l.font = MenuStyleScript.title_font()
	l.font_size = 72
	l.outline_size = 28
	l.pixel_size = 0.00046
	l.render_priority = 20
	l.outline_render_priority = 19
	l.modulate = Color(1, 1, 1)
	l.outline_modulate = Color(0.25, 0.12, 0.3)
	l.position = Vector3(0, 2.3, 0)
	over.add_child(l)
	l.visible = not _as_caption(over, text, secs, who)
	l.horizontal_alignment = _side(over)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", 2.55, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(secs)
	tw.tween_property(l, "modulate:a", 0.0, 0.4)
	tw.tween_callback(l.queue_free)
	_say_it(over, text, who)
	return l


## By the edge of the picture it grows inward: the Mayor stands at the end of the press, and half of all she said was cut off.
static func _side(over: Node3D) -> HorizontalAlignment:
	var cam := over.get_viewport().get_camera_3d()
	var head := over.global_position + Vector3(0, 2.5, 0)
	if cam == null or cam.is_position_behind(head):
		return HORIZONTAL_ALIGNMENT_CENTER
	var x := cam.unproject_position(head).x / maxf(over.get_viewport().get_visible_rect().size.x, 1.0)
	if x < 0.0 or x > 1.0:
		return HORIZONTAL_ALIGNMENT_CENTER
	return HORIZONTAL_ALIGNMENT_RIGHT if x > 0.78 else HORIZONTAL_ALIGNMENT_LEFT if x < 0.22 else HORIZONTAL_ALIGNMENT_CENTER


## IN A FILM HER LINE IS A CAPTION, in her color, in the bar (the owner's pick, 2026-12-16): over her head it was 2.5 m up,
## and a close picture of her cut it off. A call from far down the road stays over whoever calls it, and so does what is said while
## you play. (The bubble is still there, unseen: whoever waits for her to have finished asks for it.)
const CALLS_FROM := 9.0


static func _as_caption(over: Node3D, text: String, secs: float, who: StringName) -> bool:
	if not Cinematic.is_playing():
		return false
	var cam := over.get_viewport().get_camera_3d()
	if cam == null:
		return false
	var head := over.global_position + Vector3(0, 2.75, 0)
	var far := head.distance_to(cam.global_position)
	var size := over.get_viewport().get_visible_rect().size
	var at := cam.unproject_position(head) if not cam.is_position_behind(head) else Vector2.ZERO
	var fits := at.y > size.y * 0.13 and at.y < size.y * 0.8 and at.x > size.x * 0.15 and at.x < size.x * 0.85
	if far > 24.0 or far > CALLS_FROM and fits:
		return false
	return Cinematic.shared(over.get_tree()).aside(text, _id_of(over, who), secs, fits)


static func _id_of(over: Node3D, who: StringName) -> StringName:
	if who != &"":
		return who
	if over.has_method("get_data"):
		var data: Resource = over.call("get_data")
		return data.get("id") if data != null else &""
	if over.get("acting") != null:
		return over.get("id")
	if over.get("character_id") != null:
		return over.get("character_id")
	return &""


## Is she saying something now?
static func speaking(over: Node3D) -> bool:
	if over == null or not is_instance_valid(over):
		return false
	for c in over.get_children():
		if c is Label3D and c.has_meta(&"bark") and not c.is_queued_for_deletion():
			return true
	return false


## Mid-sentence, gone: a scene is starting.
static func hush(over: Node3D) -> void:
	for c in over.get_children():
		if c is Label3D and c.has_meta(&"bark"):
			c.queue_free()
	var v := over.get_node_or_null(^"BarkVoice")
	if v != null:
		v.name = "BarkVoiceOld"
		v.queue_free()


## HER OWN VOICE (2026-12-22): a bark with a recorded take is heard from where she stands, and
## near you her mouth says it. The take is voice/proof/<pony id>/say_<the words>.wav; a bark with
## none stays a bubble.
static func take_for(id: StringName, text: String) -> String:
	var slug := ""
	for ch in text.to_lower():
		if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9"):
			slug += ch
		elif slug != "" and not slug.ends_with("_"):
			slug += "_"
	return "res://assets/audio/voice/proof/%s/say_%s.wav" % [id, slug.trim_suffix("_")]


## A caption's line, heard wherever the camera is: plays `id`'s take of `text` under `host` and
## returns its path, or "" when there is none.
## ONE AT A TIME (owner, 2026-12-24: the Mayor's lines "stacked on top of each other"): the line before is
## cut off by the next, and by the end of the scene (systems/cinematic.gd).
static var _narrating: AudioStreamPlayer = null
static var _narrator: StringName = &""
## Pony id -> the player with her voice in it. Nopony says two things at once, whichever way she
## was asked to (a bark, a scene's caption, StageActor.speak).
static var _voices := {}


## `v` is `id`'s voice from now on: whatever she was still saying stops.
static func take_over(id: StringName, v: Node) -> void:
	var was: Variant = _voices.get(id)
	if is_instance_valid(was) and was != v:
		was.stop()
		was.queue_free()
	_voices[id] = v


## Is `id` in the middle of a scene's line?
static func is_narrating(id: StringName) -> bool:
	return is_instance_valid(_narrating) and _narrating.playing and _narrator == id


static func stop_narrating() -> void:
	if is_instance_valid(_narrating):
		_narrating.stop()
		_narrating.queue_free()
	_narrating = null


static func narrate(host: Node, id: StringName, text: String) -> String:
	stop_narrating()
	var path := take_for(id, text)
	if not ResourceLoader.exists(path):
		return ""
	var v := AudioStreamPlayer.new()
	v.stream = load(path) as AudioStream
	v.bus = &"Voice"
	host.add_child(v)
	v.play()
	v.finished.connect(v.queue_free)
	_narrating = v
	_narrator = id
	take_over(id, v)
	return path


static func _say_it(over: Node3D, text: String, who: StringName) -> void:
	var id := _id_of(over, who)
	if id == &"":
		return
	var path := take_for(id, text)
	# (Mid-line in a scene, her bark is only a bubble.)
	if not ResourceLoader.exists(path) or is_narrating(id):
		return
	var v := AudioStreamPlayer3D.new()
	v.name = "BarkVoice"
	v.stream = load(path)
	v.bus = &"Voice"
	v.position = Vector3(0, 1.3, 0)
	v.unit_size = 9.0
	v.max_distance = 45.0
	v.finished.connect(v.queue_free)
	over.add_child(v)
	v.play()
	take_over(id, v)
	var env := PonyActing.envelope_of(path)
	if over.has_method("talk"):
		over.call("talk", env)
	elif over.get("acting") != null:
		(over.get("acting") as PonyActing).say_line(env)
