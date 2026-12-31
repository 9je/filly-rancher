extends RefCounted
## ONE SHORT LINE OVER SOMEPONY'S HEAD (owner 2026-12-18: "one short line per bark, never a box
## the player has to click through"). A Label3D bubble that rises a little and fades.

const MenuStyleScript := preload("res://ui/menu_style.gd")


## While somepony's own story is on (world/kept_story.gd), only those in it are heard: a passer-by
## does not talk over the pause in a joke.
static var solo: Node = null
## Others who are in it, wherever they hang in the tree (the pen and you, at the slumber party: world/home_slumber.gd).
static var solo_too: Array[Node] = []


## `who`: whose voice it is, when `over` is not the pony herself (Trixie, inside her cabinet).
static func pop(over: Node3D, text: String, secs := 2.6, who: StringName = &"") -> Label3D:
	if over == null or not is_instance_valid(over) or not over.is_inside_tree() \
			or OS.get_cmdline_user_args().has("--no-text"):
		return null
	if is_instance_valid(solo) and solo.is_inside_tree() and not solo.is_ancestor_of(over) \
			and not solo_too.any(func(n: Variant) -> bool: return is_instance_valid(n) and (n == over or n.is_ancestor_of(over))):
		return null
	var id := _id_of(over, who)
	var path := take_for(id, text) if id != &"" else ""
	var said := (load(path) as AudioStream).get_length() if path != "" and ResourceLoader.exists(path) else 0.0
	# Not into the middle of somepony's line: the end of it is waited for, if it is near.
	var wait := talk_left()
	if wait > (HOLD_ON if _talker != id else HOLD_ON * 0.5):
		wait = 0.0
	if wait <= 0.0:
		hush(over)
	else:
		_hush_words(over)
	# As long as she says it, or as it takes to read; and not much longer.
	secs = maxf(secs, reads(text)) if said <= 0.0 else clampf(secs, said + 0.3, maxf(said + 0.9, reads(text)))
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
	l.horizontal_alignment = _side(over)
	var keep := l.create_tween().set_loops()
	keep.tween_interval(0.016)
	keep.tween_callback(_kept_in.bind(l))
	var tw := l.create_tween()
	if wait > 0.0:
		l.visible = false
		talks(over.get_tree(), id, wait + maxf(said, 0.6))
		tw.tween_interval(wait)
		tw.tween_callback(_begin.bind(l, over, text, secs, who))
	else:
		_begin(l, over, text, secs, who)
	tw.tween_property(l, "position:y", 2.55, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# (It rises and fades in the time she is given, not on top of it.)
	tw.tween_interval(secs if said <= 0.0 else maxf(0.1, secs - 0.5))
	tw.tween_property(l, "modulate:a", 0.0, 0.4)
	# (Its outline has an alpha of its own: every line went out as a dark ghost of itself.)
	tw.parallel().tween_property(l, "outline_modulate:a", 0.0, 0.4)
	tw.tween_callback(l.queue_free)
	return l


## A LINE IN A PONY'S GAME is what you came for, not a word in passing ("The plug! Sit on it! Hard!" could hardly be read on a
## small picture, 2026-12-31): its letters are never less than this much of the picture's height, however wide the lens.
const LEAST := 0.037
const GAME_LINE := &"game_line"


static func game_line(over: Node3D, text: String, secs := 2.6, who: StringName = &"") -> Label3D:
	var l := pop(over, text, secs, who)
	if l != null:
		l.set_meta(GAME_LINE, true)
		l.outline_size = 32
		_sized(l)
		var tw := l.create_tween().set_loops()
		tw.tween_interval(0.016)
		tw.tween_callback(_sized.bind(l))
	return l


## (Again and again: the lens changes in the middle of a line.)
static func _sized(l: Label3D) -> void:
	if l.is_inside_tree():
		size_for(l, l.get_viewport().get_camera_3d())


static func size_for(l: Label3D, cam: Camera3D) -> void:
	if cam != null:
		l.pixel_size = maxf(0.00046, LEAST * 2.0 * tan(deg_to_rad(cam.fov) * 0.5) / l.font_size)


## NO LINE RUNS OUT OF THE PICTURE ("Straight line. There and b", and a frog's own thanks half over the top edge: films of
## 2026-12-31). While she who says it is in the picture, or only just out of it, the words are pushed in from the edge.
const EDGE := Vector2(0.015, 0.07)
const JUST_OUT := 0.14
## Nor under the pouch, the list or the help key ("Uh oh. It's all shaken up!" began beneath the pouch, film of 2026-12-31).
const HUD_GROUP := &"hud_corners"
const OFF_BY := 10.0
## Pixels in a tick (0.016 s).
const SLIDE := 14.0


static func _kept_in(l: Label3D) -> void:
	if not l.is_inside_tree() or not l.visible:
		return
	var cam := l.get_viewport().get_camera_3d()
	if cam == null or cam.is_position_behind(l.global_position):
		return
	if not l.has_meta(&"size"):
		l.set_meta(&"size", l.font.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.font_size))
	var view := l.get_viewport().get_visible_rect().size
	# Letters drawn at `font_size` to picture pixels, for a label of a fixed size.
	var k := l.pixel_size * view.y / (2.0 * tan(deg_to_rad(cam.fov) * 0.5))
	var off: Array[Rect2] = []
	for hud in l.get_tree().get_nodes_in_group(HUD_GROUP):
		if hud.get_viewport() == l.get_viewport():
			off.append_array(hud.call(&"corner_rects"))
	var at := cam.unproject_position(l.global_position)
	var size := (l.get_meta(&"size") as Vector2) * k
	var edge := push_in(at, size, l.horizontal_alignment, view)
	# In from the edge at once; off a card that comes or goes, it slides. This is the ONE place that moves a spoken line: the HUD
	# had its own for the prompt card, the two undid each other each frame, and the words shook (found 2026-12-31).
	var more := push_in(at, size, l.horizontal_alignment, view, off) - edge
	if l.has_meta(&"more"):
		more = (l.get_meta(&"more") as Vector2).move_toward(more, SLIDE)
	l.set_meta(&"more", more)
	l.offset = (edge + more) / k


## How far words of `size` said at `at` must move to be in the picture. In pixels, y up as a label's offset is.
## `off`: what else is drawn on the picture, to stay clear of.
static func push_in(at: Vector2, size: Vector2, side: int, view: Vector2, off: Array[Rect2] = []) -> Vector2:
	var out := view * JUST_OUT
	if at.x < -out.x or at.y < -out.y or at.x > view.x + out.x or at.y > view.y + out.y:
		return Vector2.ZERO
	var left := at.x - size.x * 0.5
	if side == HORIZONTAL_ALIGNMENT_LEFT:
		left = at.x
	elif side == HORIZONTAL_ALIGNMENT_RIGHT:
		left = at.x - size.x
	var top := at.y - size.y * 0.5
	var m := view * EDGE
	var far := Vector2(maxf(m.x, view.x - m.x - size.x), maxf(m.y, view.y - m.y - size.y))
	var in_it := Vector2(clampf(left, m.x, far.x), clampf(top, m.y, far.y))
	var to := _clear_of(in_it, size, m, far, off)
	return Vector2(to.x - left, top - to.y)


## The place nearest to `at` (a top left corner, between `least` and `most`) where words of `size` lie on none of `off`.
static func _clear_of(at: Vector2, size: Vector2, least: Vector2, most: Vector2, off: Array[Rect2]) -> Vector2:
	var hits := func(p: Vector2) -> bool:
		return off.any(func(r: Rect2) -> bool: return r.grow(OFF_BY - 1.0).intersects(Rect2(p, size)))
	if not hits.call(at):
		return at
	var xs: Array[float] = [at.x]
	var ys: Array[float] = [at.y]
	for r in off:
		xs.append_array([r.end.x + OFF_BY, r.position.x - OFF_BY - size.x])
		ys.append_array([r.end.y + OFF_BY, r.position.y - OFF_BY - size.y])
	var best := at
	var least_way := INF
	for x in xs:
		for y in ys:
			var p := Vector2(x, y)
			if x < least.x or y < least.y or x > most.x or y > most.y or at.distance_to(p) >= least_way or hits.call(p):
				continue
			best = p
			least_way = at.distance_to(p)
	return best


## The line over her head now, or null.
static func line_over(over: Node3D) -> Label3D:
	for c in over.get_children():
		if c is Label3D and c.has_meta(&"bark") and (c as Label3D).visible and not c.is_queued_for_deletion():
			return c
	return null


static func _begin(l: Label3D, over: Node3D, text: String, secs: float, who: StringName) -> void:
	if not is_instance_valid(over) or l.is_queued_for_deletion():
		return
	l.visible = not _as_caption(over, text, secs, who)
	if l.visible:
		_give_way(l)
	_say_it(over, text, who)


## WORDS OVER WORDS: a call from down the road ("CUTIE MARK CRUSADER PIG FEEDERS!", 60 m off) lay right across what the pony
## in front of you was saying, since every line is the same size however far it is. While you play, the nearer one has it.
const DOWN_THE_ROAD := 18.0


static func _give_way(l: Label3D) -> void:
	var cam := l.get_viewport().get_camera_3d()
	if cam == null or Cinematic.is_playing():
		return
	var far := l.global_position.distance_to(cam.global_position)
	for n: Node in l.get_tree().get_nodes_in_group(&"barks"):
		var o := n as Label3D
		if o == null or o == l or not o.visible or o.is_queued_for_deletion():
			continue
		var there := o.global_position.distance_to(cam.global_position)
		if there > DOWN_THE_ROAD and there > far:
			o.visible = false
		elif far > DOWN_THE_ROAD:
			l.visible = false
			return


## How long a line takes to read, at an easy pace.
static func reads(text: String) -> float:
	return maxf(1.0, 0.45 + 0.055 * text.length())


## ONE PONY AT A TIME (owner, 2026-12-26: "weird dialogue pacing"). Whoever talks, however she was asked to, holds the floor for
## as long as her take is and a breath after it; the next to speak waits for that (StageActor.speak, pop above). Kept by the
## game's clock, not by whether a sound happens to be playing.
const BREATH := 0.18
## In play a line waits this long for its turn; past that it is said over the other, or cuts her own short.
const HOLD_ON := 1.6
static var _floor: SceneTreeTimer = null
static var _talker: StringName = &""


static func talks(tree: SceneTree, id: StringName, secs: float) -> void:
	if tree != null and secs + BREATH > talk_left():
		_floor = tree.create_timer(secs + BREATH, tree.paused)
		_talker = id


static func talk_left() -> float:
	return _floor.time_left if _floor != null else 0.0


static func nopony_talks() -> void:
	_floor = null


## A film begins: whoever was talking down the road is not heard into it.
static func hush_all() -> void:
	for id: Variant in _voices:
		var v: Variant = _voices[id]
		if is_instance_valid(v) and (v as Node).is_inside_tree() and bool(v.playing):
			var tw := (v as Node).create_tween()
			tw.tween_property(v, "volume_db", -40.0, 0.25)
			tw.tween_callback((v as Node).queue_free)
	_voices.clear()
	_narrating = null
	nopony_talks()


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
	_hush_words(over)
	var v := over.get_node_or_null(^"BarkVoice")
	if v != null:
		v.name = "BarkVoiceOld"
		v.queue_free()


static func _hush_words(over: Node3D) -> void:
	for c in over.get_children():
		if c is Label3D and c.has_meta(&"bark"):
			c.queue_free()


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
	return is_instance_valid(_narrating) and not _narrating.is_queued_for_deletion() and _narrator == id and _talker == id and talk_left() > BREATH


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
	# (The film's own layer runs through a pause, and her line ran on with it under the pause menu. One that began over a menu that holds
	# the world still goes on through that.)
	v.process_mode = Node.PROCESS_MODE_ALWAYS if host.get_tree().paused else Node.PROCESS_MODE_PAUSABLE
	host.add_child(v)
	v.play()
	v.finished.connect(v.queue_free)
	_narrating = v
	_narrator = id
	take_over(id, v)
	talks(host.get_tree(), id, v.stream.get_length())
	Cinematic.words_end(text, v.stream.get_length())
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
	talks(over.get_tree(), id, v.stream.get_length())
	_mouth(over, path)


## (Her take is read through on a worker, 3 to 8 ms of every line: her mouth begins a frame or two after her voice.)
static func _mouth(over: Node3D, path: String) -> void:
	var env: PackedFloat32Array = await PonyActing.envelope_soon(path, over.get_tree())
	if not is_instance_valid(over):
		return
	if over.has_method("talk"):
		over.call("talk", env)
	elif over.get("acting") != null:
		(over.get("acting") as PonyActing).say_line(env)
