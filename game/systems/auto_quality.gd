extends Node
## HELPS A SLOW PC (owner playtest 2026-12-19: "pretty freaking laggy on his system"). While
## Settings.quality_auto holds (the player has never picked a preset), the median frame of each
## WINDOW seconds of play is checked. SLOW_WINDOWS slow ones in a row drop the preset one step,
## (two at once when it is slower than half of what it should be), and it stops at Lowest. Added by world/ranch.gd once the settings are loaded.
##
## A SLOW SPELL IS NOT A SLOW PC (owner 2026-12-23: "screen quality also looked worse than
## before"). One slow 8 s window used to lower the preset and SAVE it, for good: cold shaders
## after an update, or a second copy of the game left open by the updater, was enough, and the
## next launch then opened soft. Now a step lasts for this run of the game only. The lower preset
## is saved when SLOW_STARTS launches in a row were all slow, and one good launch in between
## clears the count (a launch at under half the speed counts twice: such a PC opened at a picture
## it cannot draw three times over). She is told in a few words, once a step. Scenes, loading and a window in the background are not judged.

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


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	# A probe or a film (-s some_script.gd) keeps the preset it began with: at --fixed-fps 30 every
	# frame looks slow, and films turned soft halfway. --auto-quality keeps it on (step_probe.gd).
	if get_tree().get_script() != null and not OS.get_cmdline_user_args().has("--auto-quality"):
		set_process(false)


func _process(delta: float) -> void:
	if settings == null or not settings.quality_auto:
		return
	if settings.quality < Settings.Quality.HIGH and not settings.quality_told and _warm <= 0.0 and not _not_play():
		settings.quality_told = true
		settings.save_to()
		tell()
	if settings.quality <= Settings.Quality.LOWEST:
		_warm = maxf(_warm - delta, 0.0)
		return
	if _not_play():
		_t = 0.0
		_frames.clear()
		_warm = maxf(_warm, SETTLE)
		return
	sample(delta / maxf(Engine.time_scale, 0.01),
		slow_fps(DisplayServer.screen_get_refresh_rate(), Engine.max_fps))


func _not_play() -> bool:
	return CinematicScript.is_playing() or LoadingScript.active() \
		or not DisplayServer.window_is_focused()


## One frame of play, `delta` real seconds long, judged against `slow` frames a second.
func sample(delta: float, slow: float) -> void:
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
	if median <= 0.0 or 1.0 / median >= slow:
		_slow_run = 0
		_good += span
		if _good >= GOOD_PLAY and not _launch_counted:
			_launch_counted = true
			if settings.slow_starts > 0:
				settings.slow_starts = 0
				settings.save_to()
		return
	_slow_run += 1
	if _slow_run >= SLOW_WINDOWS:
		_slow_run = 0
		_step_down(1.0 / median, slow)


## (hud.gd shows it when there is room.)
func tell() -> void:
	var hud: Node = get_parent().get_node_or_null(^"HUD") if get_parent() != null else null
	if hud != null and hud.has_method(&"toast"):
		hud.call(&"toast", said(settings.quality))


static func said(q: int) -> String:
	return "Graphics set to %s for a smoother game. Change it in Settings." % Settings.quality_name(q)


func _step_down(fps: float, slow := SLOW_FPS) -> void:
	var very := fps < slow * 0.5
	if not _launch_counted:
		_launch_counted = true
		settings.slow_starts += 2 if very else 1
		if settings.slow_starts >= SLOW_STARTS:
			settings.slow_starts = 0
			_launch_confirms = true
	var steps := mini(2 if very else 1, settings.quality - Settings.Quality.LOWEST)
	settings.quality -= steps
	if not _launch_confirms:
		settings.quality_dip += steps
	settings.quality_told = true
	settings.apply_graphics(get_viewport(), false)
	settings.save_to()
	print("AUTO_QUALITY median %.1f fps, preset down to %s%s" % [fps,
		Settings.quality_name(settings.quality), "" if _launch_confirms else " for now"])
	tell()
	# The new preset gets a fresh warm-up before it is judged.
	_warm = SETTLE


## Slower than this is slow HERE: SLOW_FPS, unless the screen or the frame cap allows no more
## (a 40 Hz handheld at a steady 39.7 was stepped down for nothing).
static func slow_fps(refresh: float, cap: int) -> float:
	var top := INF
	if refresh > 0.0:
		top = refresh
	if cap > 0:
		top = minf(top, cap)
	return minf(SLOW_FPS, top * 0.85)
