class_name Cinematic
extends CanvasLayer
## THE ONE CINEMATIC PLAYER (P8 S9; docs/ideas-2026-11-08.md F, docs/aaa-review-2026-11-08.md
## 2.15; owner: "cut scenes and cinematics wanted"). Every moment the game stages on camera, a
## Bloom, the Collectors' cart, a Rainboom, Derpy coming down, a photo finish, plays through
## this, so each scene is data, not new code:
##
##   var c := Cinematic.shared(get_tree())
##   await c.play([{"from": a, "to": b, "look": p, "time": 3.0, "caption": "..."}, ...],
##       {"freeze": [player], "can_start": func(): return no_menu_open})
##
## A shot moves its own camera from `from` to `to` over `time` seconds (eased in and out) while
## it looks at `look` (a point, or `look_node`, a Node3D followed as it moves) and on to
## `look_to` if given; `fov` sets the lens and `fov_to` pulls it over the shot; `shake` jolts the
## camera by that many metres, dying away over the shot; `flash` whites the frame out and
## fades it over that many seconds (a boom, a crash); `caption` puts one line low in the frame, the way a
## title card does; `call` runs as the shot starts (start an actor's move, a sound, a burst).
## `speaker` outlines the caption in that pony's color (SPEAKER_COLORS).
## `from` may be "here" to start from wherever the game camera is, so the cut is a move.
## Cinema proof (2026-12-15) adds: `ease` ("inout" default, "out" to start fast and settle,
## "linear", "hold" for a locked-off frame at `from`); `follow` a Node3D the camera rides with,
## `from`/`to` then being offsets from it (a tracking shot); `dof` the focus distance in metres
## (or "look" to focus on whatever it looks at), blurring what is far and near of it; `setup` a
## Callable run as the shot starts that returns keys overriding the shot's (frame an actor
## wherever it has ended up); `until` a Callable that ends the shot early once it says yes.
## `cuts`: this one cuts, however soon after the last (a crash, a kick, the punch of a gag; something that only works behind a
## cut). `holds`: this one never does, the camera goes over from where it stands. With neither, goes_on() below decides.
## `arc` bows the move out by that much at its middle (round somepony standing in the way).
## Mid-shot, kick() jolts the camera and line() raises a subtitle.
##
## THE RULES (ideas doc F): short, letterboxed, always skippable (hold Esc, the pill says
## so and its ring fills, for SKIP_HOLD seconds), never ambushing: `can_start` is polled until it says yes,
## so a scene raised while a menu is up waits for the menu to close. While it plays, the bodies
## in `freeze` stop processing input and physics and get them back after.

signal started
signal finished(skipped: bool)

const BAR_FRACTION := 0.11
const BAR_SECONDS := 0.35
## Each speaker's caption outline: her mane's color (owner's pick, 2026-12-16).
const SPEAKER_COLORS := {
	&"dragon": Color(0.80, 0.36, 0.28),
	&"braeburn": Color(0.93, 0.62, 0.24), &"scootaloo": Color(0.98, 0.56, 0.42),
	&"derpyhooves": Color(0.96, 0.86, 0.45), &"maudpie": Color(0.64, 0.58, 0.79),
	&"fluttershy": Color(0.96, 0.62, 0.78), &"rainbowdash": Color(0.36, 0.72, 0.95),
	&"trixie": Color(0.45, 0.62, 0.92), &"octavia": Color(0.42, 0.39, 0.47),
	# The intro's two (2026-12-20): Mayor Mare's silver mane, Tumble's sky-blue one.
	&"mayor": Color(0.55, 0.53, 0.66), &"tumble": Color(0.30, 0.62, 0.92),
	# Up in Cloudsdale (world/cloud_shift.gd).
	&"lightningdust": Color(0.95, 0.70, 0.24), &"soarin": Color(0.28, 0.42, 0.78), &"cloudchaser": Color(0.52, 0.62, 0.90),
	&"sunsetshimmer": Color(0.95, 0.42, 0.24), &"moondancer": Color(0.66, 0.20, 0.32),
	&"celestia": Color(0.86, 0.50, 0.72), &"luna": Color(0.22, 0.25, 0.60), &"cocopommel": Color(0.30, 0.62, 0.70),
	# The day of the Rainboom (world/rainboom_day.gd).
	&"rarity": Color(0.42, 0.30, 0.66), &"sweetiebelle": Color(0.74, 0.52, 0.80), &"spitfire": Color(0.95, 0.50, 0.12),
	# The brothers and their machine (world/cider_race.gd).
	&"flim": Color(0.80, 0.22, 0.26), &"flam": Color(0.62, 0.16, 0.30),
	# Las Pegasus (world/vegas_story.gd).
	&"gladmane": Color(0.42, 0.40, 0.80), &"flitter": Color(0.36, 0.62, 0.78),
	# Too many Pinkies (world/pinkie_day.gd).
	&"pinkiepie": Color(0.92, 0.27, 0.55),
	# The doll and the see-saw (world/want_it.gd, see_saw.gd).
	&"twilight": Color(0.45, 0.24, 0.62), &"applejack": Color(0.91, 0.50, 0.18), &"applebloom": Color(0.84, 0.22, 0.32),
	&"starlight": Color(0.55, 0.36, 0.68),
	# His fins.
	&"spike": Color(0.36, 0.70, 0.30),
}
const DEFAULT_SPEAKER := Color(0.36, 0.27, 0.46)
## HOLD ESC ONLY, FOR A FULL SECOND (owner playtest 2026-12-20, U2: Space skipped scenes, so
## jumping skipped many by accident). Space and E do nothing over a scene now; the player is
## frozen, the ranch's E is swallowed (ranch.gd _fresh_interact), and a jump still held when
## the scene ends waits for its release (player.gd swallow_jump, called from _thaw).
const SKIP_HOLD := 1.0
const SKIP_ACTIONS: Array[StringName] = [&"ui_cancel"]

static var _shared: Cinematic
## Review probes set this: each shot's start is printed with the frame it starts on.
static var log_shots := false
## Who asked for the scene that is on ("file:function"): only for the probes.
static var now_from := ""
static var name_callers := false
## The same lines log_shots prints, kept for a caller that can't read stdout (the replay stage).
static var shot_log: Array[String] = []

## Counts the cuts: what moves with a pony's own momentum (actors/pony/pony_life.gd) starts afresh after one.
static var cuts := 0
static var _cut_frame := 0

var playing := false
## What is on, for whoever looks (systems/watch/rule_scene.gd): who asked for it, all its shots, which, and who speaks.
var by := ""
var shots_now: Array = []
var shot_now := {}
var shot_no := -1
var said_by: StringName = &""
## THE PAUSE MENU IS UP OVER IT (ui/pause_menu.gd; owner: "Pause works in every state"). This layer runs through every pause, as it has to
## over a menu that holds the world still, so it is told: no shot goes on, nothing fades, and no scene begins.
static var held := false
## What measures a scene as it plays (scenes/test/stage_watch.gd), only when FILLY_STAGE_WATCH is set.
var _watch: Node
var _clear: RefCounted
var _lent: Array = []
var _camera: Camera3D
var _was_current: Camera3D
var _top: ColorRect
var _bottom: ColorRect
var _caption: Label
## The spoken line on screen (StageActor.speak), "" when she has finished it.
var speaking := ""
var _skip_hint: Label
var _skip_fill: ColorRect
var _skip_ring: HoldRing
var _flash: ColorRect
var _skip_held := 0.0
## A jolt raised mid-shot (an impact the scene times itself), dying away fast.
var _kick := 0.0
var _kick_t := 0.0
var _cap_target := 0.0
## The caption's type size, as a share of its usual (line()'s `size`).
var _cap_scale := 1.0
var _skip := false
var _frozen: Array[Node] = []
## The game's own screen layers hidden for the scene (the HUD, a talk box), to show again after.
var _hidden_layers: Array[CanvasLayer] = []


## Whether a shot is running now, without making the shared Cinematic to ask it.
static func is_playing() -> bool:
	return _shared != null and is_instance_valid(_shared) and _shared.playing


## A shot is running and is not only now beginning: what is done to a pony this frame is seen being done.
static func on_camera() -> bool:
	return is_playing() and Engine.get_process_frames() - _cut_frame > 4


## A shot is running that you only watch.
static func filming() -> bool:
	return is_playing() and _shared._timed


static func shared(tree: SceneTree) -> Cinematic:
	if _shared == null or not is_instance_valid(_shared):
		_shared = Cinematic.new()
		_shared.name = "Cinematic"
		tree.root.add_child(_shared)
		if OS.has_environment("FILLY_STAGE_WATCH"):
			_shared._watch = (load("res://scenes/test/stage_watch.gd") as GDScript).new()
			_shared._watch.set(&"out", OS.get_environment("FILLY_STAGE_WATCH"))
			_shared.add_child(_shared._watch)
		elif OS.has_environment("FILLY_VOICE_BOOK"):  # (What is said and when: tools/voice_pace.py.)
			_shared._watch = (load("res://scenes/test/voice_book.gd") as GDScript).new()
			_shared.add_child(_shared._watch)
	return _shared


func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	_top = _bar()
	_bottom = _bar()
	_caption = Label.new()
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.add_theme_font_override(&"font", MenuStyle.title_font())
	# THE SPEAKER'S OWN OUTLINE (owner, 2026-12-16: the plum card "looks cheap and ai gen";
	# picked "pony colored outline" from seven, and "put the subtitles" in the black bar):
	# big white rounded letters, a thick outline in her color, a thin dark rim, no box,
	# centred in the bottom letterbox bar so they never cover the picture.
	_caption.add_theme_font_size_override(&"font_size", MenuStyle.font_px(54))
	_caption.add_theme_color_override(&"font_color", Color(1, 1, 1))
	_caption.add_theme_constant_override(&"outline_size", MenuStyle.font_px(18))
	_caption.add_theme_color_override(&"font_outline_color", DEFAULT_SPEAKER)
	_caption.add_theme_color_override(&"font_shadow_color", Color(0.11, 0.08, 0.15))
	_caption.add_theme_constant_override(&"shadow_outline_size", MenuStyle.font_px(24))
	_caption.add_theme_constant_override(&"shadow_offset_x", 0)
	_caption.add_theme_constant_override(&"shadow_offset_y", MenuStyle.font_px(2))
	_caption.modulate.a = 0.0
	add_child(_caption)
	_flash = ColorRect.new()
	_flash.color = Color(1.0, 0.98, 0.94, 0.0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_flash)
	# THE SKIP HINT IS A KIT PILL (Fable AAA round 3, #9: "tiny grey text"): cream words on a
	# small plum pill with a gold hairline, and a gold bar along its foot that fills while the
	# key is held, so the hold reads as a hold.
	_skip_hint = Label.new()
	_skip_hint.add_theme_font_override(&"font", MenuStyle.title_font())
	_skip_hint.add_theme_font_size_override(&"font_size", MenuStyle.font_px(28))
	_skip_hint.add_theme_color_override(&"font_color", Color(1.0, 0.95, 0.82))
	var pill := StyleBoxFlat.new()
	pill.bg_color = Color(0.25, 0.13, 0.32, 0.9)
	pill.border_color = Color(0.98, 0.78, 0.36, 0.8)
	pill.set_border_width_all(2)
	pill.set_corner_radius_all(20)
	# Room on the left for the hold ring.
	pill.content_margin_left = 20.0 + RING_PX + 10.0
	pill.content_margin_right = 20.0
	pill.content_margin_top = 5.0
	pill.content_margin_bottom = 7.0
	pill.anti_aliasing = true
	_skip_hint.add_theme_stylebox_override(&"normal", pill)
	_skip_fill = ColorRect.new()
	_skip_fill.color = Color(0.98, 0.78, 0.36)
	_skip_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_skip_hint.add_child(_skip_fill)
	# THE HOLD RING: a gold arc that sweeps round as Esc is held, so a hold reads as a hold.
	_skip_ring = HoldRing.new()
	_skip_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_skip_ring.size = Vector2(RING_PX, RING_PX)
	_skip_hint.add_child(_skip_ring)
	_skip_hint.visible = false
	add_child(_skip_hint)
	# The flash goes UNDER the bars (Fable round 4: a boom's white flash turned the letterbox
	# beige), and the words over both.
	move_child(_flash, 0)
	move_child(_caption, -1)
	move_child(_skip_hint, -1)
	visible = false


func _bar() -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(0.03, 0.02, 0.05)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	return r


## Play `shots`; resolves when the scene ends (or is skipped). See the class comment.
func play(shots: Array, opts: Dictionary = {}) -> bool:
	var asked_by := _called_by() if _watch != null or name_callers or WatchScript.wanted() else ""
	# (Asked again each time: with two of them waiting, both began at once when the first was over.)
	var can_start: Callable = opts.get("can_start", Callable())
	while playing or held or can_start.is_valid() and not bool(can_start.call()):
		if playing:
			await finished
			# Not inside that one's own end: whoever staged it strikes the set first (you were still hidden for it).
			_struck.emit.call_deferred()
			await _struck
		else:
			await get_tree().process_frame
	if _watch != null:
		_watch.call(&"scene_starts", asked_by)
	now_from = asked_by
	by = asked_by
	shots_now = shots
	shot_no = -1
	said_by = &""
	playing = true
	_skip = false
	_skip_held = 0.0
	# The game camera's see-through tube and fades off for the scene (camera_rig.gd
	# release_lens: a frozen rig would leave them cutting through the scene's own shots).
	get_tree().call_group(CameraRig.LENS_GROUP, &"release_lens")
	speaking = ""
	# Whoever was on her way home from the last one is home.
	get_tree().call_group(&"goes_home", &"strike")
	# What a passer-by was just saying does not hang in the first picture.
	get_tree().call_group(&"barks", &"queue_free")
	_bark().call("hush_all")
	_freeze(opts.get("freeze", []))
	var vp := get_viewport()
	# NO TEMPORAL AA (it was on for scenes from 2026-12-15 to 12-22): the first picture that uses
	# it needs a second build of every material, all in one frame. The first scene of a session
	# froze for 11 to 27 s, and built behind the loading screen instead it cost every start 10 s
	# and more (scenes/test/cine_cost.gd). The soft far background (_set_dof) costs nothing and
	# does most of the work against thin things shimmering behind her.
	_was_current = vp.get_camera_3d()
	_camera = Camera3D.new()
	_camera.name = "CinematicCamera"
	var host: Node = opts.get("host", get_tree().current_scene)
	host.add_child(_camera)
	if _was_current != null:
		_camera.global_transform = _was_current.global_transform
		_camera.fov = _was_current.fov
	_camera.current = true
	_hide_layers()
	# Tighter, softer sun shadows for the scene (take 5: the mane's shadow on Maud's muzzle
	# crawled frame to frame in her close-ups); put back after.
	var sun_was := {}
	for n: Node in PlacedScript.about(get_tree().root, "DirectionalLight3D"):
		var sun := n as DirectionalLight3D
		if sun.shadow_enabled:
			sun_was[sun] = [sun.directional_shadow_max_distance, sun.shadow_blur]
			sun.directional_shadow_max_distance = minf(sun.directional_shadow_max_distance, 24.0)
			sun.shadow_blur = maxf(sun.shadow_blur, 1.6)
	visible = true
	_last_look = Vector3.INF
	_look_now = Vector3.INF
	_stood = 0.0
	_film_t = 0.0
	_recent.clear()
	_skip_hint.text = "Hold %s to skip" % InputDeviceScript.hint(&"ui_cancel")
	_skip_hint.visible = bool(opts.get("skippable", true))
	started.emit()
	# The first shot is up from the first frame, and the bars come in over it: held on the game's own view while
	# they closed, it showed the stage being set (a pony gone from where she stood, another out of nowhere).
	_bars(1.0)
	_clear = ClearShotScript.new(get_tree())
	_enliven(shots)
	# (A shot may put more on the end while it runs: world/improvements.gd.)
	var i := -1
	while i + 1 < shots.size():
		i += 1
		if _skip:
			break
		if log_shots:
			print("CIN_SHOT %d %d" % [i, Engine.get_process_frames()])
			shot_log.append("CIN_SHOT %d %d" % [i, Engine.get_process_frames()])
		if _watch != null:
			_watch.call(&"shot_starts", i, shots[i], shots.size())
		var then: Dictionary = shots[i + 1] if i + 1 < shots.size() else {}
		_then = then.get("from") if then.get("from") is Vector3 and not then.has("setup") and bool(then.get("sets", true)) else Vector3.INF
		_last_shot = i + 1 >= shots.size()
		await _shot(shots[i])
	if _watch != null:
		_watch.call(&"scene_ends", _skip)
	if log_shots:
		print("CIN_END %d" % Engine.get_process_frames())
		shot_log.append("CIN_END %d" % Engine.get_process_frames())
	_timed = false
	_door(false)
	if _skip:
		for t in _cues:
			t.kill()
	_cues.clear()
	_aside_left = 0.0
	_caption.modulate.a = 0.0
	_flash.color.a = 0.0
	await _bars(0.0)
	while held:
		await get_tree().process_frame
	# AFTER THE FRAME'S LAST TWEEN, AND BEFORE THE ENGINE FREES WHAT IS QUEUED: _hand_back() below. Whoever staged this
	# strikes the set the moment play() returns, and no tween of it takes a step after that (skipped, half of them still run).
	_seen_off = false
	create_tween().tween_callback(_hand_back)
	await _at_end
	var left := AfterSceneScript.seen(get_tree(), _camera) if not _skip else {}
	# What was left out of the last shot comes back with the game's own view, not under it.
	_show_you()
	_clear.call(&"restore")
	_clear = null
	if _was_current != null and is_instance_valid(_was_current):
		_was_current.current = true
	_camera.queue_free()
	_camera = null
	visible = false
	_show_layers()
	for sun: DirectionalLight3D in sun_was:
		if is_instance_valid(sun):
			sun.directional_shadow_max_distance = float(sun_was[sun][0])
			sun.shadow_blur = float(sun_was[sun][1])
	_look_on(_last_look)
	_thaw()
	for l: Variant in _lent:
		if is_instance_valid(l):
			(l as Node).call(&"leave")
	_lent.clear()
	_folk.clear()
	_house.clear()
	playing = false
	if _skip:
		_bark().call("stop_narrating")
		_bark().call("nopony_talks")
	# Once whoever staged it has put them back on their marks, before anything is drawn.
	# (Not into a game with a view of its own: its cast are on their marks for it.)
	_view = _was_current
	_left = left
	_seen_off = true
	finished.emit(_skip)
	return _skip


var _last_shot := false


static func _bark() -> GDScript:
	return load("res://ui/bark.gd") as GDScript


## Where the shot after this one is taken from, if that is known yet.
var _then := Vector3.INF
signal _struck
signal _at_end
var _seen_off := false
## (Not typed: a story's own camera is gone with its set.)
var _view: Variant
var _left := {}


## play() ends in here, and whoever called it has struck the set by the time emit() returns: their cast is queued but
## not yet freed, so AfterScene can still see one of them off.
func _hand_back() -> void:
	# (A pause in this very frame: it ends when the menu is gone.)
	if held:
		create_tween().tween_callback(_hand_back)
		return
	_at_end.emit()
	if not _seen_off:
		return
	var view: Variant = _view
	var left := _left
	_view = null
	_left = {}
	if is_inside_tree() and is_instance_valid(view) and get_viewport().get_camera_3d() == view:
		AfterSceneScript.go_on(get_tree(), left)


## A cue of the film that is on ("in half a second she says it"), as a tween of `n` to hang it on. Skipped, the film takes
## what it had still to do with it: `n` is often a story or a pony that goes on living, and the cue would find the set gone.
static func cue(n: Node) -> Tween:
	var tw := n.create_tween()
	if is_playing():
		_shared._cues = _shared._cues.filter(func(t: Tween) -> bool: return t.is_valid())
		_shared._cues.append(tw)
	return tw


var _cues: Array[Tween] = []


## What comes near the lens goes in a screen door (shaders/dither.gdshaderinc): in a film's own close picture that is dots
## over the very thing it is of, so there only what is on the glass goes.
static func _door(film: bool) -> void:
	RenderingServer.global_shader_parameter_set(&"lens_door", Vector2(0.12, 0.42) if film else Vector2(0.35, 1.0))


const InputDeviceScript := preload("res://systems/input_device.gd")
const WatchScript := preload("res://systems/watch/watch.gd")
const PlacedScript := preload("res://systems/placed.gd")


func _shot(shot: Dictionary) -> void:
	shot_no += 1
	shot_now = shot
	# `setup` frames a shot at the moment it starts (where an actor has ended up): it returns
	# keys that override the shot's own.
	var setup: Callable = shot.get("setup", Callable())
	var stood := _where_all() if _stood > 0.0 else {}
	if setup.is_valid():
		# (What it does to them is done behind the cut: whoever it turns is turned, before it asks where her face is.)
		_cut_frame = Engine.get_process_frames()
		shot.merge(setup.call(), true)
	var t := float(shot.get("time", 2.0))
	var from: Variant = shot.get("from", "here")
	var over := not from is String and _goes_over(shot)
	if not from is String and not over:
		cuts += 1
		_cut_frame = Engine.get_process_frames()
	var start: Vector3 = _camera.global_position if from is String else from as Vector3
	var end: Vector3 = shot.get("to", start)
	var ease_kind := String(shot.get("ease", "inout"))
	if ease_kind == "hold":
		end = start
	var follow: Node3D = shot.get("follow", null)
	_set_dof(shot.get("dof", null), start, shot)
	var look_node: Node3D = shot.get("look_node", null)
	var look_a: Vector3 = shot.get("look", start + Vector3.FORWARD)
	var look_b: Vector3 = shot.get("look_to", look_a)
	if shot.has("fov"):
		_camera.fov = float(shot.fov)
	var fov_a := _camera.fov
	var fov_b := float(shot.get("fov_to", fov_a))
	var shake := float(shot.get("shake", 0.0))
	if shot.has("flash"):
		_flash.color.a = 1.0
		create_tween().tween_property(_flash, "color:a", 0.0, float(shot.flash)) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_timed = not until_valid(shot)
	_door(_timed)
	_just_said = false
	var call: Callable = shot.get("call", Callable())
	if call.is_valid():
		call.call()
	# (Somepony was put somewhere else for it, or came or went: that is only to be done behind a cut.)
	if over and not bool(shot.get("holds", false)) and _moved(stood):
		over = false
		cuts += 1
		_cut_frame = Engine.get_process_frames()
	if not from is String and not over:
		_recent = _recent.filter(func(b: float) -> bool: return b > _film_t - CROWD)
		_recent.append(_film_t)
		_stood = 0.0
	if over:
		# From where it stands, round to where this one was to end: a push, a pan, the way a hoof-held camera follows a talk.
		start = _camera.global_position
		fov_a = _held_fov
		_camera.fov = fov_a
	var was_look := _look_now
	var move := t
	if over:
		move = clampf(start.distance_to(end) / GLIDE, minf(0.9, t), t)
	var caption := String(shot.get("caption", ""))
	# `speaker` colors a shot's caption the way line() does; without it, the house plum.
	if caption != "":
		said_by = StringName(shot.get("speaker", &""))
		_caption.add_theme_color_override(&"font_outline_color",
			SPEAKER_COLORS.get(StringName(shot.get("speaker", &"")), DEFAULT_SPEAKER))
	# An empty caption fades out what was showing rather than flashing an empty box.
	if caption != "":
		_cap_scale = 1.0
		_caption.text = caption
		_place_caption()
	# But never a line still being said: a cut in the middle of it wiped it (Maud's "That's a
	# rock. It's not Boulder." starts a tenth of a second before one, and was never seen).
	if caption != "":
		speaking = ""
		_heard(caption)
	_cap_target = 1.0 if caption != "" or speaking != "" or _aside_left > 0.0 or _just_said \
		or _words_left > 0.0 and float(_bark().call("talk_left")) > 0.0 else 0.0
	_show_you()
	# (A face behind a piece of the set that cannot step out: from a little to the side. clear_shot.gd. `stay`: it is looked at through something on purpose.)
	if not from is String and not over and follow == null and look_node == null and not shot.has("stay") and not until_valid(shot) and bool(shot.get("sets", true)) and not bool(shot.get("as_framed", false)):
		var bow: Vector3 = shot.get("arc", Vector3.ZERO)
		var way: Dictionary = _clear.call(&"other_place", [start, start.lerp(end, 0.5) + bow, end], [look_a])
		if not way.is_empty():
			start = ClearShotScript.placed(start, look_a, way)
			end = ClearShotScript.placed(end, look_a, way)
			if shot.has("arc"):
				shot.arc = bow.rotated(Vector3.UP, way.turn)
			if log_shots or OS.has_environment("FILLY_STAGE_WATCH"):
				print("SHOT_MOVED %d of %s: %d deg, %.2f up, %.1f nearer, was behind %s" % [cuts, _called_by(), rad_to_deg(way.turn), way.lift, way.near, _clear.get("_why")])
	# Where you stand is wherever you were when it began: a shot that is not of you goes on without
	# you if you are in the way of it, from its first frame when that can be told.
	var guard := not until_valid(shot) and not bool(shot.get("with_you", false))
	if guard and follow == null and look_node == null:
		for i in 9:
			var g := i / 8.0
			_clear_you(start.lerp(end, g) + (shot.get("arc", Vector3.ZERO) as Vector3) * sin(PI * g), look_a.lerp(look_b, g))
			_clear_heads(start.lerp(end, g) + (shot.get("arc", Vector3.ZERO) as Vector3) * sin(PI * g), look_a.lerp(look_b, g))
	_enliven_at(look_node.global_position if look_node != null and is_instance_valid(look_node) else look_a)
	# What stands between the lens and them is out of this shot (clear_shot.gd): `sets` false leaves it all be.
	var clearing := bool(shot.get("sets", true)) and not until_valid(shot)
	if clearing:
		var cams := []
		var looks := []
		for i in 5:
			var g := i / 4.0
			cams.append(_over_ground(start.lerp(end, g) + (shot.get("arc", Vector3.ZERO) as Vector3) * sin(PI * g) + (follow.global_position if follow != null else Vector3.ZERO)))
			looks.append(look_node.global_position + Vector3(0, float(shot.get("look_height", 1.0)), 0) if look_node != null and is_instance_valid(look_node) else look_a.lerp(look_b, g))
		_clear.call(&"begin", cams, looks, not from is String and not over)
	else:
		_clear.call(&"restore")
	var clear_in := 0.2
	var tilt := _tilt if over else -1.0
	var e := 0.0
	# A scene you play in (Derpy's round) is over when it is over, not at a time.
	var until: Callable = shot.get("until", Callable())
	# (And the film is not over in the middle of a word.)
	while (e < t or _last_shot and not until.is_valid() and e < t + 5.0 and float(_bark().call("talk_left")) > 0.0) and not _skip and not (until.is_valid() and bool(until.call())):
		if held:
			await get_tree().process_frame
			continue
		var dt := get_process_delta_time()
		e += dt
		_film_t += dt
		_stood += dt
		var u := clampf(e / move, 0.0, 1.0)
		var k := smoothstep(0.0, 1.0, u)
		if ease_kind == "out":
			k = 1.0 - pow(1.0 - u, 3.0)
		elif ease_kind == "linear":
			k = u
		_camera.global_position = (round_to(start, end, look_b, k) if over else start.lerp(end, k)) + (shot.get("arc", Vector3.ZERO) as Vector3) * sin(PI * k)
		if follow != null and is_instance_valid(follow):
			_camera.global_position += follow.global_position
		if _kick > 0.0005:
			# One smooth jolt, 4-5 Hz, well under the frame rate (take 5: 13 Hz noise aliased
			# at 30 fps into a whole-frame jump every frame, Trixie's "flicker").
			_kick_t += dt
			_camera.global_position += Vector3(sin(_kick_t * TAU * 4.0) * 0.4, sin(_kick_t * TAU * 5.0 + 0.6), 0.0) * _kick * exp(-6.0 * _kick_t)
			if _kick_t > 1.0:
				_kick = 0.0
		_camera.global_position = _over_ground(_camera.global_position)
		_camera.fov = lerpf(fov_a, fov_b, k)
		if shake > 0.0:
			var left := pow(1.0 - clampf(e / t, 0.0, 1.0), 2.0) * shake
			_camera.global_position += Vector3(sin(e * TAU * 4.3), sin(e * TAU * 3.1 + 1.3), cos(e * TAU * 3.7)) * left
		var at := look_node.global_position + Vector3(0, float(shot.get("look_height", 1.0)), 0) \
			if look_node != null and is_instance_valid(look_node) else look_a.lerp(look_b, k)
		if over and was_look.is_finite():
			at = was_look.lerp(at, k)
		_look_now = at
		if over and u < 1.0 and shot.has("dof"):
			# (In focus all the way there: set for where it ends, the whole picture went soft on the way.)
			_set_dof(shot.dof, _camera.global_position, {"look": at, "dof_amount": shot.get("dof_amount", 0.12 if shot.dof != null else 0.07)})
		if not _camera.global_position.is_equal_approx(at):
			_camera.look_at(at, Vector3.UP)
		if guard and not bool(shot.get("as_framed", false)):
			var up := _headroom(at)
			tilt = up if tilt < 0.0 else lerpf(tilt, up, 1.0 - exp(-dt * 3.0))
			_camera.rotate_object_local(Vector3.RIGHT, tilt)
			_tilt = tilt
		if guard:
			_clear_you(_camera.global_position, at)
			_clear_heads(_camera.global_position, at)
		_last_look = at if guard else Vector3.INF
		clear_in -= dt
		if _then.is_finite() and e > 0.3 and dt < 0.03:
			_clear.call(&"ahead", _then)
			_then = Vector3.INF
		_clear.call(&"idle")
		if clearing and clear_in <= 0.0:
			clear_in = 0.2
			_clear.call(&"step", _camera.global_position, at)
		_caption.modulate.a = move_toward(_caption.modulate.a, _cap_target, dt * 3.0)
		_held_fov = _camera.fov
		await get_tree().process_frame


## ONE CAMERA FOR ONE BEAT (owner, 2026-12-26: "Cameras changing several times in a short period in several cutscenes looks
## bad"). A shot of what the last one was of, from nearly the same side, is no new picture but a jump; and one that comes when the
## last has only just begun, or the third in a few seconds, is one too many. Those are not cut to: the camera goes over, if it
## can get there at an easy pace without passing through anypony or anything.
const GLIDE := 1.5
const FASTEST := 2.4
const CROWD := 6.0
const SHORT := 2.8
var _look_now := Vector3.INF
var _held_fov := 50.0
var _tilt := 0.0
## How long this camera has stood, the film's own clock, and when it last cut.
var _stood := 0.0
var _film_t := 0.0
var _recent: Array = []


## Is this shot better reached by a move than by a cut? `cam`, `at`, `fov`: what is on now; `crowded`: it would be one cut too many.
static func goes_on(cam: Vector3, at: Vector3, fov: float, to: Vector3, look: Vector3, to_fov: float, secs: float, crowded: bool) -> bool:
	var near := cam.distance_to(look)
	var then := to.distance_to(look)
	if near < 0.9 or then < 0.6 or cam.distance_to(to) > FASTEST * secs * 0.8:
		return false
	# What it is of has to be in the picture already.
	if (at - cam).angle_to(look - cam) > deg_to_rad(fov) * 0.62:
		return false
	var round_it := rad_to_deg((cam - look).angle_to(to - look))
	var size := (near * tan(deg_to_rad(fov) * 0.5)) / (then * tan(deg_to_rad(to_fov) * 0.5))
	return round_it < 30.0 and size > 0.6 and size < 1.7 or crowded and round_it < 75.0


## From here to there round what is looked at, not straight past its nose.
static func round_to(a: Vector3, b: Vector3, look: Vector3, k: float) -> Vector3:
	var p := a - look
	var q := b - look
	var turn := Vector2(p.x, p.z).angle_to(Vector2(q.x, q.z))
	var out := Vector2(p.x, p.z).rotated(turn * k).normalized() * lerpf(Vector2(p.x, p.z).length(), Vector2(q.x, q.z).length(), k)
	return look + Vector3(out.x, lerpf(p.y, q.y, k), out.y)


func _goes_over(shot: Dictionary) -> bool:
	if _stood <= 0.0 or not _look_now.is_finite() or bool(shot.get("cuts", false)) or until_valid(shot) or shot.get("follow") != null or shot.has("flash") or shot.has("stay"):
		return false
	if bool(shot.get("holds", false)):
		return true
	if not _you_hidden.is_empty() or bool(shot.get("as_framed", false)):
		return false
	var t := float(shot.get("time", 2.0))
	var ln: Node3D = shot.get("look_node", null)
	var look: Vector3 = ln.global_position + Vector3(0, float(shot.get("look_height", 1.0)), 0) if ln != null else shot.get("look_to", shot.get("look", Vector3.ZERO))
	var to: Vector3 = shot.get("to", shot.from) if String(shot.get("ease", "inout")) != "hold" else shot.from
	var cam := _camera.global_position
	var crowded := _stood < SHORT or t < SHORT or _recent.filter(func(b: float) -> bool: return b > _film_t - CROWD).size() >= 2
	if not goes_on(cam, _look_now, _held_fov, to, look, float(shot.get("fov_to", shot.get("fov", _held_fov))), t, crowded):
		return false
	# Nopony on the way, not even you, and no wall.
	var folk: Array = get_tree().get_nodes_in_group(&"scene_cast") + get_tree().get_nodes_in_group(&"townsfolk") + _frozen
	var last := cam
	for i in range(1, 9):
		var p := round_to(cam, to, look, i / 8.0)
		for n: Variant in folk:
			if is_instance_valid(n) and n is Node3D and (n as Node3D).is_visible_in_tree():
				var q := p - (n as Node3D).global_position
				if q.y > -0.3 and q.y < 2.3 and Vector2(q.x, q.z).length() < 1.0:
					return false
		var ray := PhysicsRayQueryParameters3D.create(last, p)
		if last.distance_to(p) > 0.01 and not _camera.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			return false
		last = p
	return true


## Everypony in it, and where she stands and which way.
func _where_all() -> Dictionary:
	var o := {}
	for n: Variant in get_tree().get_nodes_in_group(&"scene_cast") + get_tree().get_nodes_in_group(&"townsfolk") + _frozen:
		if is_instance_valid(n) and n is Node3D:
			o[n] = [(n as Node3D).global_position, (n as Node3D).global_basis.z, (n as Node3D).is_visible_in_tree()]
	return o


func _moved(was: Dictionary) -> bool:
	var now := _where_all()
	for n: Variant in now:
		if not was.has(n):
			if now[n][2]:
				return true
		elif now[n][2] != was[n][2] or now[n][2] and ((now[n][0] as Vector3).distance_to(was[n][0]) > 0.12 or (now[n][1] as Vector3).angle_to(was[n][1]) > 0.35):
			return true
	for n: Variant in was:
		if not now.has(n) and was[n][2]:
			return true
	return false


## A lens that would be in the hill, or skimming it, stands over it. (One far under the land is somewhere else: a cave.)
static func _over_ground(p: Vector3) -> Vector3:
	if not Pony.ground_height.is_valid():
		return p
	var h := float(Pony.ground_height.call(p.x, p.z))
	return Vector3(p.x, h + 0.2, p.z) if p.y < h + 0.2 and p.y > h - 1.2 else p


## HEADS IN THE PICTURE: how far to tip the lens up so that whoever a shot is of is not cut off at the brow by the top bar
## (Trixie did her whole show without a hat to be seen). Not a close-up, and not more than a nudge: a shot of hooves stays one.
const HEAD_TOP := 0.42
const NUDGE := 0.17


func _headroom(at: Vector3) -> float:
	var cam := _camera.global_position
	var to := at - cam
	if to.length() < 0.5:
		return 0.0
	var half := atan(tan(deg_to_rad(_camera.fov) * 0.5) * (1.0 - 2.0 * BAR_FRACTION)) * 0.95
	var size := get_viewport().get_visible_rect().size
	var wide := atan(tan(deg_to_rad(_camera.fov) * 0.5) * size.x / maxf(1.0, size.y))
	var need := 0.0
	for c: Node in get_tree().get_nodes_in_group(&"scene_cast"):
		if not c.has_method(&"face_point") or not (c as Node3D).is_visible_in_tree():
			continue
		var f: Vector3 = c.call(&"face_point")
		var d := f - cam
		var flat := Vector2(d.x, d.z).length()
		if flat < 2.2 or flat > 11.0 or f.distance_to(at) > 1.9 or f.y - at.y > 1.1:
			continue
		if absf(Vector2(to.x, to.z).angle_to(Vector2(d.x, d.z))) > wide * 0.75:
			continue
		var over := atan2(d.y + HEAD_TOP, flat) - atan2(to.y, Vector2(to.x, to.z).length()) - half
		need = maxf(need, minf(over, 2.0 * NUDGE - over))
	return need


## Depth of field for a shot: a focus distance, "look" (whatever the shot looks at), or null
## for none. Far blur starts a little past the subject, near blur a little in front of it.
func _set_dof(dof: Variant, cam_at: Vector3, shot: Dictionary) -> void:
	var focus := 0.0
	if dof == null or dof is String:
		var ln: Node3D = shot.get("look_node", null)
		var at: Vector3 = ln.global_position if ln != null else shot.get("look", cam_at + Vector3.FORWARD)
		var f: Node3D = shot.get("follow", null)
		var cam := cam_at + (f.global_position if f != null else Vector3.ZERO)
		focus = cam.distance_to(at)
	else:
		focus = float(dof)
	var a := CameraAttributesPractical.new()
	if dof == null:
		# EVERY SHOT softens its far background a little (flicker root cause, 2026-12-15:
		# thin distant edges -- fence rails, bunting, tree crowns -- crawl a pixel as the
		# camera moves; this halves it). The show's backgrounds
		# are soft paintings anyway. Starts well behind the subject, so they stay crisp.
		a.dof_blur_far_enabled = true
		a.dof_blur_far_distance = maxf(focus * 1.8, focus + 8.0)
		a.dof_blur_far_transition = maxf(10.0, focus)
		a.dof_blur_near_enabled = false
		a.dof_blur_amount = float(shot.get("dof_amount", 0.07))
		_camera.attributes = a
		return
	a.dof_blur_far_enabled = true
	a.dof_blur_far_distance = focus + maxf(1.0, focus * 0.35)
	a.dof_blur_far_transition = maxf(2.0, focus * 0.8)
	a.dof_blur_near_enabled = focus > 2.5
	a.dof_blur_near_distance = maxf(0.3, focus * 0.45)
	a.dof_blur_near_transition = maxf(0.3, focus * 0.3)
	a.dof_blur_amount = float(shot.get("dof_amount", 0.12))
	_camera.attributes = a


func _process(delta: float) -> void:
	if held:
		_skip_held = 0.0
		return
	_busy_left -= delta
	if _aside_left > 0.0:
		_aside_left -= delta
		if _aside_left <= 0.0 and speaking == "":
			_cap_target = 0.0
	# WORDS GO WHEN THEY HAVE BEEN SAID, OR READ: till the next cut they hung there over whatever came after.
	if playing and _words_left > 0.0:
		_words_left -= delta
		if _words_left <= 0.0 and speaking == "" and _aside_left <= 0.0 and _timed:
			_cap_target = 0.0
	if not playing or not _skip_hint.visible:
		return
	var held := false
	for a: StringName in SKIP_ACTIONS:
		if InputMap.has_action(a) and Input.is_action_pressed(a):
			held = true
	_skip_held = _skip_held + delta if held else 0.0
	var held_k := clampf(_skip_held / SKIP_HOLD, 0.0, 1.0)
	_skip_hint.modulate.a = 0.85 + 0.15 * held_k
	var inset := 18.0
	_skip_fill.position = Vector2(inset, _skip_hint.size.y - 6.0)
	_skip_fill.size = Vector2((_skip_hint.size.x - inset * 2.0) * held_k, 3.0)
	_skip_ring.position = Vector2(18.0, (_skip_hint.size.y - RING_PX) * 0.5)
	if not is_equal_approx(_skip_ring.k, held_k):
		_skip_ring.k = held_k
		_skip_ring.queue_redraw()
	if _skip_held >= SKIP_HOLD:
		_skip = _may_skip()


## A spoken line's subtitle, raised mid-shot when the line is said ("" clears it). `size`
## scales its type (a whisper's tiny "yay." is 0.6); the next line is full size again.
func line(text: String, speaker: StringName = &"", size := 1.0) -> void:
	speaking = ""
	_aside_left = 0.0
	# (Raised by a shot's own `call`: that shot does not wipe it.)
	_just_said = text != ""
	if text != "":
		_heard(text)
		said_by = speaker
		_cap_scale = size
		_caption.add_theme_color_override(&"font_outline_color", SPEAKER_COLORS.get(speaker, DEFAULT_SPEAKER))
		_caption.text = text
		_place_caption()
	_cap_target = 1.0 if text != "" else 0.0


## What somepony in the picture just says (ui/bark.gd), as a caption for `secs`. False: not here, you play in this one; or somepony
## else's line is still being read and hers `fits` over her head.
var _timed := false
var _just_said := false
var _aside_left := 0.0
var _busy_left := 0.0


func aside(text: String, speaker: StringName, secs: float, fits := false) -> bool:
	if not playing or not _timed or fits and _busy_left > 0.0 and _cap_target > 0.0:
		return false
	line(text, speaker)
	_aside_left = secs + 0.35
	return true


## As long as it takes to read.
func _heard(text: String) -> void:
	_aside_left = 0.0
	_words = text
	_words_left = 1.4 * float(_bark().call("reads", text)) + 0.8
	_busy_left = maxf(1.0, text.length() * 0.055)


var _words := ""
var _words_left := 0.0


## `text` is being said, for `secs`: its caption, up already or about to be, goes with it.
static func words_end(text: String, secs: float) -> void:
	if not is_playing():
		return
	var c := _shared
	var after := func() -> void:
		if is_instance_valid(c) and c.playing and c._words == text and c._cap_target > 0.0:
			c._words_left = maxf(secs + 0.4, float(_bark().call("reads", text)))
	after.call_deferred()


## Jolt the camera now by `amount` metres (an impact); it dies away in about half a second.
func kick(amount: float) -> void:
	_kick = maxf(_kick, amount)
	if amount >= 0.04:
		get_tree().call_group(PonyLifeScript.GROUP, &"jolt", amount)
	_kick_t = 0.0


## Is Esc held its skip? (Else a press of it is the pause menu's at once.)
func may_be_skipped() -> bool:
	return playing and _skip_hint.visible and not _skip


func skip() -> void:
	_skip = _may_skip()


## A scene that is being measured is measured whole (FILLY_STAGE_WHOLE: only the ones named there).
func _may_skip() -> bool:
	return _watch == null or not bool(_watch.call(&"wants_whole"))


## Who plays this scene: the script and the function that called.
static func _called_by() -> String:
	for f: Dictionary in get_stack():
		var file := String(f["source"]).get_file()
		if not file in ["cinematic.gd", "staging.gd", "visit_set.gd"] and f["function"] != "film" and f["function"] != "_film":
			return "%s:%s" % [file.get_basename(), f["function"]]
	return "?"


func _bars(to: float) -> void:
	var size := get_viewport().get_visible_rect().size
	var h := size.y * BAR_FRACTION
	_top.size = Vector2(size.x, h)
	_bottom.size = Vector2(size.x, h)
	_place_caption()
	_skip_hint.size = Vector2.ZERO
	var pill_size := _skip_hint.get_combined_minimum_size()
	_skip_hint.size = pill_size
	# In the TOP bar: the bottom one is the subtitles' (a long line ran under the pill).
	_skip_hint.position = Vector2(size.x - pill_size.x - 40.0, h * 0.5 - pill_size.y * 0.5)
	if to > 0.0 and (_top.position.y <= -h + 0.5 or _bottom.position.y < size.y - h - 0.5):
		# Coming in from closed: start each bar just off its own edge (owner: "a weird cut";
		# a fresh bottom bar sat at y 0 and swept down through the whole frame).
		_top.position.y = -h
		_bottom.position.y = size.y
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_top, "position:y", -h + h * to, BAR_SECONDS)
	tw.tween_property(_bottom, "position:y", size.y - h * to, BAR_SECONDS)
	await tw.finished


## The card sits centred just above the lower bar, as wide as its line.
func _place_caption() -> void:
	var size := get_viewport().get_visible_rect().size
	var h := size.y * BAR_FRACTION
	# Sized from the screen, not the menu text scale (take 5: at 720p the menu scale made
	# them half the size of the style the owner picked). Fills about half the bar.
	var px := int(round(size.y * 0.05 * _cap_scale))
	_caption.add_theme_font_size_override(&"font_size", px)
	_caption.add_theme_constant_override(&"outline_size", int(round(px * 0.34)))
	_caption.add_theme_constant_override(&"shadow_outline_size", int(round(px * 0.46)))
	_caption.add_theme_constant_override(&"shadow_offset_y", maxi(1, int(round(px * 0.04))))
	_caption.size = Vector2.ZERO
	var want := _caption.get_combined_minimum_size()
	_caption.size = want
	# Centred in the bottom bar.
	_caption.position = Vector2((size.x - want.x) * 0.5, size.y - h * 0.5 - want.y * 0.5)


## THE FRAME IS THE SCENE'S (P8 render check: the HUD and a talk box sat over Derpy's crash).
## Every other visible screen layer is put away for the scene and put back after.
func _hide_layers() -> void:
	_hidden_layers.clear()
	for n: Node in PlacedScript.about(get_tree().root, "CanvasLayer"):
		var l := n as CanvasLayer
		# (A card had it hidden as the scene began, and gave it back in the middle: purse and jar over Rarity's face.)
		if l.name == &"HUD" and l != self and not l.visibility_changed.is_connected(_hud_back):
			l.visibility_changed.connect(_hud_back.bind(l))
		if l != self and l.visible and l.layer < layer:
			l.visible = false
			_hidden_layers.append(l)


## Somebody shows the game's own display again while a scene plays: not till it is over.
func _hud_back(l: CanvasLayer) -> void:
	if playing and l.visible and _camera != null:
		if not _hidden_layers.has(l):
			_hidden_layers.append(l)
		# (After this, not in it: the engine tells the layer first and what is on it second, and that is what shows.)
		_away_again.call_deferred(l)


func _away_again(l: Variant) -> void:
	if is_instance_valid(l) and playing and _camera != null:
		(l as CanvasLayer).visible = false


func _show_layers() -> void:
	# (Taken out first: showing one tells _hud_back.)
	var back := _hidden_layers.duplicate()
	_hidden_layers.clear()
	for l: Variant in back:
		if is_instance_valid(l):
			if (l as CanvasLayer).visibility_changed.is_connected(_hud_back):
				(l as CanvasLayer).visibility_changed.disconnect(_hud_back)
			(l as CanvasLayer).visible = true


## A player caught at a run was held for the whole scene on that frame, a hind leg in the air
## (Maud's scene, 2026-12-22). She stops and stands, and goes on breathing while the scene plays.
const MOVING := [&"amble", &"walk", &"trot", &"fast_trot", &"gallop", &"sprint", &"jump", &"hop"]


static func _stand(n: Node) -> void:
	if not n.has_method("get_animation_player"):
		return
	var a := n.call("get_animation_player") as AnimationPlayer
	if a == null or not a.has_animation(&"idle"):
		return
	if a.current_animation == &"" or MOVING.has(StringName(a.current_animation)):
		a.speed_scale = 1.0
		a.play(&"idle", 0.12)
	n.set_meta(&"cine_anim_mode", a.process_mode)
	a.process_mode = Node.PROCESS_MODE_ALWAYS


static func _unstand(n: Node) -> void:
	if not n.has_meta(&"cine_anim_mode"):
		return
	var a := n.call("get_animation_player") as AnimationPlayer
	if a != null:
		a.process_mode = n.get_meta(&"cine_anim_mode")
	n.remove_meta(&"cine_anim_mode")


## You come out of it looking at what it left you with, not with your back to it (a scene that stands you somewhere does so
## after this, and has the last word).
const LOOK_ON := 13.0
var _last_look := Vector3.INF


func _look_on(at: Vector3) -> void:
	if at == Vector3.INF:
		return
	for n: Node in _frozen:
		if not is_instance_valid(n) or not n is Node3D or not n.has_method(&"swallow_jump"):
			continue
		var you := n as Node3D
		var d := at - you.global_position
		var flat := Vector2(d.x, d.z).length()
		var rig := you.get_node_or_null(^"CameraPivot/CameraRig") as Node3D
		var vis := you.get_node_or_null(^"Visuals") as Node3D
		if rig == null or vis == null or flat < 1.0 or flat > LOOK_ON or absf(d.y) > 5.0:
			continue
		var yaw := atan2(-d.x, -d.z)
		if absf(angle_difference(rig.global_rotation.y, yaw)) > 0.9:
			rig.call(&"reset_look", yaw)
			vis.rotation = Vector3(0, yaw, 0)
			if you.has_method(&"reset_tick_blend"):
				you.call(&"reset_tick_blend")


## Everypony standing about in a scene who is not its cast (you, a townspony, one of the herd) breathes, shifts and looks at
## who is speaking, as its cast do (actors/pony/pony_life.gd), until it is over.
func _enliven(shots: Array) -> void:
	var at := _camera.global_position
	for s: Dictionary in shots:
		if s.get("look") is Vector3:
			at = s.look
			break
	_folk = PlacedScript.about(get_tree().root, "CharacterBody3D").filter(func(n: Node) -> bool: return n.has_method(&"get_animation_player"))
	_house = PlacedScript.about(get_tree().root, "Skeleton3D").filter(func(n: Node) -> bool: return (n as Skeleton3D).find_bone("LeftBall") >= 0)
	_enliven_at(at)


## Everypony there was when it began, and those not yet awake among them woken round each place it goes to.
var _folk: Array = []
var _house: Array = []


func _enliven_at(at: Vector3) -> void:
	for n: Variant in _folk:
		if not is_instance_valid(n) or not (n as Node).is_inside_tree():
			continue
		var who := n as Node3D
		if who.global_position.distance_to(at) > 18.0 and not n in _frozen:
			continue
		if _lent.any(func(l: Variant) -> bool: return is_instance_valid(l) and is_same((l as Node).get(&"walker"), who)):
			continue
		var a := who.call(&"get_animation_player") as AnimationPlayer
		var turns := who.get_node_or_null(^"Visuals") as Node3D
		if a == null or turns == null:
			continue
		var l := PonyLifeScript.attach(turns, turns, a)
		if l == null:
			continue
		# (One a scene has taken off her own legs gets them from this.)
		l.set(&"gaits", not n in _frozen and not who.is_physics_processing())
		l.set(&"walker", who)
		# (Held by this scene, or by whoever dressed it: the Mayor on her red carpet.)
		l.call(&"lend", n in _frozen or not who.can_process())
		_lent.append(l)
	_wake_the_house(at)


## The ones who only sit and watch (a crowd in its chairs, a pony at a window): the nearest of them breathe and look too.
const HOUSE := 10


func _wake_the_house(at: Vector3) -> void:
	var near: Array = []
	for s: Variant in _house:
		if not is_instance_valid(s) or not (s as Node).is_inside_tree():
			continue
		var sk := s as Skeleton3D
		if not sk.is_visible_in_tree() or sk.has_node(^"Life"):
			continue
		var body := sk.get_parent() as Node3D
		if body != null and not body.has_node(^"AnimationPlayer") and body.get_parent() is Node3D:
			body = body.get_parent() as Node3D
		var a := body.get_node_or_null(^"AnimationPlayer") as AnimationPlayer if body != null else null
		var top := body.get_parent() as Node3D if a != null else null
		var far := sk.global_position.distance_to(at)
		if top != null and far < 14.0:
			near.append([far, body, top, a])
	near.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	for e: Array in near.slice(0, HOUSE):
		var l := PonyLifeScript.attach(e[1], e[2], e[3])
		if l != null:
			l.set(&"gaits", false)
			l.call(&"lend", false)
			_lent.append(l)


## NOTHING GOES THROUGH YOU (owner 2026-12-24: "cutscenes glitching through your player model").
## The player is held where the scene found them, and every scene was framed around its own cast. A
## shot whose camera passes through them, has them square between it and what it looks at, or has one
## of the cast standing in them, is taken with them out of the picture; the next shot has them back
## unless it is the same there. Shots of the player, and shots you play in, are left alone.
const LENS_ROOM := 1.15
const CAST_ROOM := 0.65
const ABOUT_YOU := 1.6
var _you_hidden: Array[Node3D] = []


static func until_valid(shot: Dictionary) -> bool:
	return (shot.get("until", Callable()) as Callable).is_valid()


## Nearer than this to the middle of a head is in it, or in its mane.
const HEAD_ROOM := 0.55


## Is somepony standing at `you` (their feet) in the way of a picture from `cam` of `at`?
## `faces`: whom else it could be a shot of. Beside you is not of you: Fluttershy's was taken through the player's tail.
static func in_the_way(cam: Vector3, at: Vector3, you: Vector3, faces: Array = []) -> bool:
	var a := you + Vector3.UP * 0.35
	var b := you + Vector3.UP * 1.35
	var near := Geometry3D.get_closest_point_to_segment(cam, a, b).distance_to(cam)
	var room := 0.3
	var mid := you + Vector3.UP * 0.9
	if at.distance_to(mid) < ABOUT_YOU:
		var theirs := false
		for f: Vector3 in faces:
			theirs = theirs or at.distance_to(f) < minf(at.distance_to(mid), 0.7) and cam.distance_to(f) > cam.distance_to(mid) + 0.3
		if not theirs:
			return near < 0.45 or near < 1.25 and (at - cam).angle_to(mid - cam) > 0.3
		room = 0.42
	if near < LENS_ROOM:
		return true
	# Square in front of the subject, not at the edge of the frame or beside them.
	var p := Geometry3D.get_closest_points_between_segments(cam, cam.lerp(at, 0.85), a, b)
	return p[0].distance_to(p[1]) < room


func _clear_you(cam: Vector3, at: Vector3) -> void:
	var faces := []
	for c: Node in get_tree().get_nodes_in_group(&"scene_cast"):
		if c.has_method(&"face_point") and (c as Node3D).is_visible_in_tree():
			faces.append(c.call(&"face_point"))
	for n: Node in _frozen:
		if not is_instance_valid(n) or not n is Node3D or not n.is_in_group(&"player") and not n.has_method(&"swallow_jump"):
			continue
		var who := n as Node3D
		var body := who.get_node_or_null(^"Visuals") as Node3D
		if body == null or not body.is_visible_in_tree():
			continue
		var you := who.global_position
		var gone := in_the_way(cam, at, you, faces)
		if not gone and at.distance_to(you + Vector3.UP * 0.9) >= ABOUT_YOU:
			for c: Node in get_tree().get_nodes_in_group(&"scene_cast") + get_tree().get_nodes_in_group(&"lens_fade"):
				var other := c as Node3D
				if other == null or who.is_ancestor_of(other) or not other.is_visible_in_tree():
					continue
				var d := other.global_position - you
				if absf(d.y) < 1.0 and Vector2(d.x, d.z).length() < CAST_ROOM:
					gone = true
					break
		if gone:
			body.visible = false
			_you_hidden.append(body)
			if log_shots or OS.has_environment("FILLY_STAGE_WATCH"):
				var mid := you + Vector3.UP * 0.9
				print("CIN_WITHOUT_YOU shot %d of %s: %.1f m off, %d deg aside, looks %.1f m past" % [cuts, _called_by(),
						cam.distance_to(mid), rad_to_deg((at - cam).angle_to(mid - cam)), cam.distance_to(at) - cam.distance_to(mid)])


## Nor is the lens ever in the head of somepony the shot is not of (stage_watch, 2026-12-26: it stood in Applejack by the cider
## machine and in Berry Punch at Trixie's show). Out of the picture till the next one, like you.
func _clear_heads(cam: Vector3, at: Vector3) -> void:
	for c: Node in get_tree().get_nodes_in_group(&"scene_cast"):
		var body := c.get("body") as Node3D
		if body == null or not c.has_method(&"face_point") or not body.is_visible_in_tree():
			continue
		var face: Vector3 = c.call(&"face_point")
		var feet := (c as Node3D).global_position
		if cam.distance_to(face) > 2.0 or at.distance_to(face) < ABOUT_YOU:
			continue
		var poll := Vector3(feet.x, face.y, feet.z)
		if Geometry3D.get_closest_point_to_segment(cam, poll, face).distance_to(cam) < HEAD_ROOM:
			body.visible = false
			_you_hidden.append(body)
			if log_shots:
				print("CIN_WITHOUT %s" % c.name)


func _show_you() -> void:
	for b: Variant in _you_hidden:
		if is_instance_valid(b):
			(b as Node3D).visible = true
	_you_hidden.clear()


func _freeze(nodes: Array) -> void:
	_frozen.clear()
	for n: Node in nodes:
		if n != null and is_instance_valid(n) and n.process_mode != Node.PROCESS_MODE_DISABLED:
			n.set_meta(&"cine_mode", n.process_mode)
			n.process_mode = Node.PROCESS_MODE_DISABLED
			_stand(n)
			_frozen.append(n)


func _thaw() -> void:
	for n: Node in _frozen:
		if is_instance_valid(n):
			n.process_mode = n.get_meta(&"cine_mode", Node.PROCESS_MODE_INHERIT)
			_unstand(n)
			# A jump key held through the scene is not a jump after it (U2).
			if n.has_method(&"swallow_jump"):
				n.call(&"swallow_jump")
	_frozen.clear()


const PonyLifeScript := preload("res://actors/pony/pony_life.gd")
const AfterSceneScript := preload("res://systems/after_scene.gd")
const ClearShotScript := preload("res://systems/clear_shot.gd")
const RING_PX := 30.0


## The skip pill's hold ring: a faint full circle, and a gold arc over it from twelve
## o'clock round to `k` (0..1) of the way.
class HoldRing extends Control:
	var k := 0.0

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5 - 3.0
		draw_arc(c, r, 0.0, TAU, 40, Color(1.0, 0.95, 0.82, 0.3), 4.0, true)
		if k > 0.001:
			draw_arc(c, r, -PI * 0.5, -PI * 0.5 + TAU * k, maxi(4, int(40.0 * k)),
				Color(0.98, 0.78, 0.36), 5.0, true)
