extends Node
## HELPS A SLOW PC (owner playtest 2026-12-19: "pretty freaking laggy on his system"). While
## Settings.quality_auto holds (the player has never picked a preset), the median frame of each
## WINDOW seconds of play is checked. SLOW_WINDOWS slow ones in a row drop the preset one step (two
## at once when it is slower than half of what it should be), and it stops at Lowest. Added by
## world/ranch.gd once the settings are loaded.
##
## A SLOW SPELL IS NOT A SLOW PC (owner 2026-12-23: "screen quality also looked worse than
## before"). One slow 8 s window used to lower the preset and SAVE it, for good: cold shaders
## after an update, or a second copy of the game left open by the updater, was enough, and the
## next launch then opened soft. Now a step lasts for this run of the game only. The lower preset
## is saved when SLOW_STARTS launches in a row were all slow, and one good launch in between
## clears the count (a launch at under half the speed counts twice: such a PC opened at a picture
## it cannot draw three times over). She is told in a few words, once a step that stays. Scenes, loading
## and a window in the background are not judged.

const CinematicScript := preload("res://systems/cinematic.gd")
const LoadingScript := preload("res://ui/loading_screen.gd")

const WARMUP := 12.0
const WINDOW := 8.0
const SLOW_FPS := 40.0
const SLOW_WINDOWS := 3
const SLOW_STARTS := 3
## Judged play at a good rate, with no step taken, that makes this launch a good one.
const GOOD_PLAY := 120.0
## After a scene, a loading spell or time in the background, the first seconds are not judged.
const SETTLE := 4.0
## A step down must give so much more, or it was not the graphics.
const GAIN := 1.1
## A step builds shaders of its own: so long after it nothing is held against it.
const AFTER_STEP := 12.0
## Under this she is really slow: nothing is given back before Lowest has been tried too. (Not 30: a cap at 30 is not that.)
const REALLY_SLOW := 28.0
## "It is not the graphics" holds so long, or till she is somewhere else (a minute at least, or it would go up and down on every walk).
const VERDICT := 300.0
const VERDICT_LEAST := 60.0
## As fast as it goes, for a screen of 60; and so long at that before one step up is tried.
const FULL := 54.0
const UP_AFTER := 180.0

## One verdict a launch, however many times the ranch is loaded in it.
static var _launch_counted := false
## This launch was the last of SLOW_STARTS slow ones: its steps are saved.
static var _launch_confirms := false

var settings: Settings = null
var _warm := WARMUP
var _t := 0.0
var _frames := PackedFloat32Array()
var _slow_run := 0
var _good := 0.0
var _at_full := 0.0
var _went_up := false
## Nothing helped: seconds of judged play this still holds, and where it was found.
var _verdict := 0.0
var _verdict_at := ""
## The step that is being looked at: {fps, from, dip, up, very}. Empty when there is none. `from` and `fps` are those before the
## first of several.
var _tried := {}
## Going back up builds shaders: {q, dip}, for the next calm moment.
var _owed := {}
## No game and no story is on; where she is. (_process looks once a second.)
var calm := true
var place := ""
var _look_in := 0.0
## Never tried above what the game would pick for this card.
var ceiling := Settings.first_run_quality()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	get_viewport().size_changed.connect(_on_resized)
	# A probe or a film (-s some_script.gd) keeps the preset it began with: at --fixed-fps 30 every
	# frame looks slow, and films turned soft halfway. --auto-quality keeps it on (step_probe.gd).
	if get_tree().get_script() != null and not OS.get_cmdline_user_args().has("--auto-quality"):
		set_process(false)


func _process(delta: float) -> void:
	if settings == null:
		return
	if not settings.quality_auto:
		_tried = {}
		_owed = {}
		return
	if _not_play():
		_t = 0.0
		_frames.clear()
		_warm = maxf(_warm, SETTLE)
		return
	if settings.quality < Settings.Quality.HIGH and not settings.quality_told and _warm <= 0.0 and _tried.is_empty():
		tell(said(settings.quality))
		settings.save_to()
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = 1.0
		_look()
	var refresh := DisplayServer.screen_get_refresh_rate()
	sample(delta / maxf(Engine.time_scale, 0.01), slow_fps(refresh, Engine.max_fps), full_fps(refresh, Engine.max_fps))


func _look() -> void:
	var ranch := get_parent()
	calm = ranch == null or not (ranch.has_method(&"at_a_game") and bool(ranch.call(&"at_a_game")) or ranch.has_method(&"mid_story") and bool(ranch.call(&"mid_story")))
	var log := get_node_or_null(^"/root/SessionLog")
	if ranch != null and log != null and log.has_method(&"area_of"):
		place = String(log.call(&"area_of", ranch))


func _on_resized() -> void:
	if settings != null and DisplayServer.get_name() != "headless":
		settings.rescale(get_viewport(), DisplayServer.window_get_size().y)


func _not_play() -> bool:
	return CinematicScript.is_playing() or LoadingScript.active() \
		or not DisplayServer.window_is_focused()


## One frame of play, `delta` real seconds long, judged against `slow` frames a second; `full` is as fast as it goes here.
func sample(delta: float, slow: float, full := FULL) -> void:
	if not _owed.is_empty():
		if calm:
			_go(int(_owed.q), int(_owed.dip))
			_owed = {}
		return
	if _warm > 0.0:
		_warm -= delta
		return
	_t += delta
	_frames.append(delta)
	if _t < WINDOW:
		return
	var sorted := _frames.duplicate()
	sorted.sort()
	var median := sorted[sorted.size() / 2]
	var span := _t
	_t = 0.0
	_frames.clear()
	if median <= 0.0:
		return
	var fps := 1.0 / median
	if _verdict > 0.0:
		_verdict -= span
		if place != _verdict_at and _verdict < VERDICT - VERDICT_LEAST:
			_verdict = 0.0
	if not _tried.is_empty():
		_judge(fps, full)
		return
	if fps >= slow:
		_slow_run = 0
		_good += span
		if _good >= GOOD_PLAY and not _launch_counted:
			_launch_counted = true
			if settings.slow_starts > 0:
				settings.slow_starts = 0
				settings.save_to()
		_at_full = _at_full + span if fps >= full else 0.0
		if _at_full >= UP_AFTER and calm and not _went_up and settings.quality < ceiling:
			_step_up(fps)
		return
	_at_full = 0.0
	if _verdict > 0.0 or settings.quality <= Settings.Quality.LOWEST:
		return
	_slow_run += 1
	if _slow_run >= SLOW_WINDOWS:
		_slow_run = 0
		_step_down(fps, slow)


func tell(what: String) -> void:
	settings.quality_told = true
	# (hud.gd shows it when there is room.)
	var hud: Node = get_parent().get_node_or_null(^"HUD") if get_parent() != null else null
	if hud != null and hud.has_method(&"toast"):
		hud.call(&"toast", what)


static func said(q: int) -> String:
	return "Graphics set to %s for a smoother game. Change it in Settings." % Settings.quality_name(q)


func _step_down(fps: float, slow := SLOW_FPS) -> void:
	var very := fps < slow * 0.5
	_tried = {"fps": fps, "from": settings.quality, "dip": settings.quality_dip, "up": false, "very": very}
	var steps := mini(2 if very else 1, settings.quality - Settings.Quality.LOWEST)
	# (For this run only, till it has shown what it is worth: whatever is saved meanwhile saves the picture she had.)
	_go(settings.quality - steps, settings.quality_dip + steps)
	print("AUTO_QUALITY median %.1f fps, preset down to %s, to see" % [fps, Settings.quality_name(settings.quality)])


## ONE BAD SPELL IS NOT FOR GOOD: once a run, after some minutes as fast as it goes, one step up; it stays if it is as fast there.
func _step_up(fps: float) -> void:
	_went_up = true
	_at_full = 0.0
	_tried = {"fps": fps, "from": settings.quality, "dip": settings.quality_dip, "up": true}
	_go(settings.quality + 1, maxi(settings.quality_dip - 1, 0))
	print("AUTO_QUALITY full speed for a while, preset up to %s, to see" % Settings.quality_name(settings.quality))


func _go(q: int, dip: int) -> void:
	settings.quality = q
	settings.quality_dip = dip
	if is_inside_tree():
		settings.apply_graphics(get_viewport(), false)
	_warm = AFTER_STEP


## DID IT HELP? (2026-12-31: held at 30 by the processor or by the card's own driver, she was taken to Lowest and it was not one
## frame faster.) Down has to be worth GAIN. ONE LOOK CAN BE WRONG, though: she walks into a place twice as heavy and the step looks
## worth nothing. So while she is really slow it goes on down, and only when Lowest gives nothing either is all of it given back,
## for VERDICT seconds. Nothing is saved or said before a step has helped.
func _judge(fps: float, full: float) -> void:
	var was := _tried
	_tried = {}
	# (She has picked one herself meanwhile.)
	if not settings.quality_auto:
		return
	if bool(was.up):
		if fps < minf(full, float(was.fps) * 0.95):
			_go(int(was.from), int(was.dip))
			_at_full = 0.0
			print("AUTO_QUALITY median %.1f fps, back down to %s" % [fps, Settings.quality_name(settings.quality)])
			return
		settings.save_to()
		print("AUTO_QUALITY %s it is" % Settings.quality_name(settings.quality))
		return
	if fps < float(was.fps) * GAIN:
		if fps < REALLY_SLOW and settings.quality > Settings.Quality.LOWEST:
			_tried = was
			_go(settings.quality - 1, settings.quality_dip + 1)
			print("AUTO_QUALITY median %.1f fps and it was %.1f: on down to %s, to see" % [fps, was.fps, Settings.quality_name(settings.quality)])
			return
		_verdict = VERDICT
		_verdict_at = place
		_owed = {"q": was.from, "dip": was.dip}
		print("AUTO_QUALITY median %.1f fps and it was %.1f: no faster, back to %s" % [fps, was.fps, Settings.quality_name(int(was.from))])
		return
	if not _launch_counted:
		_launch_counted = true
		settings.slow_starts += 2 if bool(was.very) else 1
		if settings.slow_starts >= SLOW_STARTS:
			settings.slow_starts = 0
			_launch_confirms = true
	if _launch_confirms:
		settings.quality_dip = int(was.dip)
	tell(said(settings.quality))
	settings.save_to()
	print("AUTO_QUALITY median %.1f fps, it was %.1f: %s%s" % [fps, was.fps, Settings.quality_name(settings.quality), "" if _launch_confirms else " for now"])


## Slower than this is slow HERE: SLOW_FPS, unless the screen or the frame cap allows no more
## (a 40 Hz handheld at a steady 39.7 was stepped down for nothing).
static func slow_fps(refresh: float, cap: int) -> float:
	var top := INF
	if refresh > 0.0:
		top = refresh
	if cap > 0:
		top = minf(top, cap)
	return minf(SLOW_FPS, top * 0.85)


static func full_fps(refresh: float, cap: int) -> float:
	var top := 60.0
	if refresh > 0.0:
		top = minf(top, refresh)
	if cap > 0:
		top = minf(top, cap)
	return top * 0.9
