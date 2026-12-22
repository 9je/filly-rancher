extends Node
## STEPS THE GRAPHICS PRESET DOWN ON A SLOW PC (owner playtest 2026-12-19: "pretty freaking
## laggy on his system"). While Settings.quality_auto holds (the player has never picked a
## preset), the median frame of each WINDOW seconds of unpaused play is checked; slower than
## SLOW_FPS, the preset drops one step and is saved. It never steps back up, and stops at Low.
## Added by world/ranch.gd once the settings are loaded.

const WARMUP := 12.0
const WINDOW := 8.0
const SLOW_FPS := 40.0

var settings: Settings = null
var _warm := WARMUP
var _t := 0.0
var _frames := PackedFloat32Array()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	# A probe or a film (-s some_script.gd) keeps the preset it began with: at --fixed-fps 30 every
	# frame looks slow, and films turned soft halfway. --auto-quality keeps it on (step_probe.gd).
	if get_tree().get_script() != null and not OS.get_cmdline_user_args().has("--auto-quality"):
		set_process(false)


func _process(delta: float) -> void:
	if settings == null or not settings.quality_auto or settings.quality <= Settings.Quality.LOW:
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
	_t = 0.0
	_frames.clear()
	if median <= 0.0 or 1.0 / median >= slow_fps(DisplayServer.screen_get_refresh_rate(), Engine.max_fps):
		return
	settings.quality -= 1
	settings.apply_graphics(get_viewport(), false)
	settings.save_to()
	print("AUTO_QUALITY median %.1f fps, preset down to %s" % [1.0 / median,
		Settings.QUALITY_NAMES[settings.quality]])
	# The new preset gets a fresh warm-up before it is judged.
	_warm = 4.0


## Slower than this is slow HERE: SLOW_FPS, unless the screen or the frame cap allows no more
## (a 40 Hz handheld at a steady 39.7 was stepped down for nothing).
static func slow_fps(refresh: float, cap: int) -> float:
	var top := INF
	if refresh > 0.0:
		top = refresh
	if cap > 0:
		top = minf(top, cap)
	return minf(SLOW_FPS, top * 0.85)
