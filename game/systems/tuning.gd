extends RefCounted
## THE PLAYTEST TUNING REGISTRY (owner, 2026-12-18: "a debug menu so I can adjust constants
## during play test", and "It can't be unbounded I want like a slider to see how it reacts").
##
## Every value here is declared ONCE in DEFS with a group, a label, bounds, a step and a
## default that equals the constant it stands in for (game/test/test_tuning.gd checks each
## default against its source constant, so a retune of the constant that forgets this table
## fails a test instead of drifting). Gameplay code reads a value with `f(id)`; with no file
## on disk every read is the default, so a build nobody tuned plays exactly as before.
##
## The F9 panel (game/ui/tuning_panel.gd) is the only writer during play. Values persist to
## user://tuning.cfg and load on the first read. Static only, preloaded by path (no
## class_name: the global class cache is not rebuilt by a headless checkout).
##
## "live" rows change the game the moment the slider moves; "next" rows on the next use
## (the next jump, the next race, the next hiding spot). The panel says which in the tooltip.

const PATH := "user://tuning.cfg"
const SECTION := "tuning"

## id, group, label, min, max, step, default, when ("live" or "next"), tip.
## Groups show in this order.
const DEFS: Array[Dictionary] = [
	# --- Player (actors/player/player.gd) ---
	{"id": &"player.run_speed", "group": "Player", "label": "Run speed", "min": 3.5, "max": 8.0,
		"step": 0.1, "default": 5.2, "when": "live", "unit": "m/s",
		"tip": "Top ground speed with no key held (Player.RUN_SPEED). Past 6.0 a plain run counts as a sprint to wild ponies."},
	{"id": &"player.sprint_mult", "group": "Player", "label": "Sprint boost", "min": 1.0, "max": 2.2,
		"step": 0.05, "default": 1.5, "when": "live", "unit": "x",
		"tip": "Sprint speed as a multiple of the run speed (Player.SPRINT_MULT)."},
	{"id": &"player.jump_height", "group": "Player", "label": "Jump height", "min": 0.4, "max": 2.0,
		"step": 0.05, "default": 0.9, "when": "next", "unit": "m",
		"tip": "Peak of a standing jump (Player.JUMP_HEIGHT). Takes effect on the next jump."},
	# Hoof Hop (U3, owner playtest 2026-12-20: "a bit too fast", "Tarkov inertia").
	{"id": &"player.hop_max", "group": "Player", "label": "Hop speed cap", "min": 6.0, "max": 16.0,
		"step": 0.1, "default": 10.4, "when": "live", "unit": "m/s",
		"tip": "The most a strafed hop chain can reach (Player.HOP_MAX, 2x her run). Her sprint is 7.8."},
	{"id": &"player.air_steer", "group": "Player", "label": "Hop air steer", "min": 0.0, "max": 360.0,
		"step": 5.0, "default": 150.0, "when": "live", "unit": "deg/s",
		"tip": "How fast her flight turns to follow a key held within 60 degrees of it (Player.AIR_STEER_DEG). 0 = the old slide."},
	{"id": &"player.air_drag", "group": "Player", "label": "Hop air drag", "min": 0.0, "max": 6.0,
		"step": 0.1, "default": 1.5, "when": "live", "unit": "m/s2",
		"tip": "How much speed she sheds a second in a hop with no key held (Player.AIR_DRAG). 0 = she never slows."},
	# --- Camera (actors/player/camera_rig.gd) ---
	{"id": &"camera.distance", "group": "Camera", "label": "Camera distance", "min": 1.2, "max": 6.5,
		"step": 0.1, "default": 3.5, "when": "live", "unit": "m",
		"tip": "How far the camera sits behind you (CameraRig.SPRING_DEFAULT). Moving it sets the zoom now; the mouse wheel still zooms after."},
	# --- Wild ponies (systems/trust_rules.gd) ---
	{"id": &"trust.fill_mult", "group": "Wild ponies", "label": "Trust gain speed", "min": 0.25, "max": 4.0,
		"step": 0.05, "default": 1.0, "when": "live", "unit": "x",
		"tip": "How fast trust fills while she likes what you do. 2x halves the time to win her over."},
	{"id": &"trust.drain_mult", "group": "Wild ponies", "label": "Trust loss speed", "min": 0.0, "max": 4.0,
		"step": 0.05, "default": 1.0, "when": "live", "unit": "x",
		"tip": "How fast trust drains when you are near but not doing her thing, or out of range. 0 means it never drains."},
	{"id": &"trust.engage_radius", "group": "Wild ponies", "label": "Notice distance", "min": 6.0, "max": 20.0,
		"step": 0.5, "default": 12.0, "when": "live", "unit": "m",
		"tip": "Inside this her trust ring shows and her rules run (TrustRules.ENGAGE_RADIUS)."},
	{"id": &"trust.spook_radius", "group": "Wild ponies", "label": "Spook distance", "min": 3.0, "max": 14.0,
		"step": 0.5, "default": 8.0, "when": "live", "unit": "m",
		"tip": "Sprinting, jumping or charging at her only alarms her inside this (TrustRules.SPOOK_RADIUS)."},
	{"id": &"trust.alarm_spook", "group": "Wild ponies", "label": "Spook tolerance", "min": 0.1, "max": 2.0,
		"step": 0.05, "default": 0.4, "when": "live", "unit": "s",
		"tip": "Seconds of loud behavior before she bolts (TrustRules.ALARM_SPOOK). Higher is more forgiving."},
	# --- Encounters (actors/player/encounters.gd) ---
	{"id": &"enc.race_speed", "group": "Encounters", "label": "Race pony speed", "min": 4.0, "max": 9.0,
		"step": 0.1, "default": 6.4, "when": "next", "unit": "m/s",
		"tip": "How fast a Show-off runs her race (Encounters.RACE_SPEED). Takes effect on the next race."},
	{"id": &"enc.seek_hide_max", "group": "Encounters", "label": "Hide-and-seek range", "min": 10.0, "max": 30.0,
		"step": 0.5, "default": 17.0, "when": "next", "unit": "m",
		"tip": "Farthest a Prankster hides from where she was found (Encounters.SEEK_HIDE_MAX). Takes effect on her next hiding spot."},
	{"id": &"enc.creep_still", "group": "Encounters", "label": "Creep: stand still", "min": 0.1, "max": 3.0,
		"step": 0.1, "default": 0.5, "when": "live", "unit": "s",
		"tip": "Seconds you must keep still with your back turned before a Skittish pony creeps closer (Encounters.CREEP_STILL)."},
	{"id": &"enc.creep_scare_speed", "group": "Encounters", "label": "Creep: scare speed", "min": 0.5, "max": 4.0,
		"step": 0.1, "default": 1.2, "when": "live", "unit": "m/s",
		"tip": "Walking at a creeping pony faster than this sends her skittering back (Encounters.CREEP_SCARE_SPEED)."},
	# --- World ---
	{"id": &"world.clock_speed", "group": "World", "label": "Day clock speed", "min": 0.25, "max": 4.0,
		"step": 0.05, "default": 1.0, "when": "live", "unit": "x",
		"tip": "How fast the sky clock runs. 1x is a 20 minute day and night; 2x is 10 minutes."},
	{"id": &"world.drifter_respawn", "group": "World", "label": "Drifter return wait", "min": 30.0, "max": 900.0,
		"step": 10.0, "default": 300.0, "when": "live", "unit": "s",
		"tip": "Seconds before a field that lost a Drifter stands a new one (Spawner.STOCK_RESPAWN_SECONDS)."},
	# --- Sound: a mix trim on top of the player's own Settings volume ---
	{"id": &"audio.music_db", "group": "Sound", "label": "Music level", "min": -24.0, "max": 6.0,
		"step": 1.0, "default": 0.0, "when": "live", "unit": "dB",
		"tip": "Music mix, in dB on top of the Settings > Audio volume."},
	{"id": &"audio.ambient_db", "group": "Sound", "label": "Ambience level", "min": -24.0, "max": 6.0,
		"step": 1.0, "default": 0.0, "when": "live", "unit": "dB",
		"tip": "Ambience mix (birds, wind, places), in dB on top of the Settings > Audio volume."},
]

## The bus each audio row trims.
const BUS_FOR := {&"audio.music_db": "Music", &"audio.ambient_db": "Ambient"}

## Where the file lives. Tests point it at a scratch file.
static var cfg_path := PATH
## Bumped on every change, so a reader can tell cheaply that something moved.
static var revision := 0
## Only the values somebody set; everything else reads as its default.
static var _values: Dictionary = {}
static var _loaded := false
static var _by_id: Dictionary = {}
## dB each bus currently carries on top of the Settings level (see bus_db()).
static var _bus_trim_applied: Dictionary = {}


static func defs() -> Array[Dictionary]:
	return DEFS


static func def(id: StringName) -> Dictionary:
	if _by_id.is_empty():
		for d: Dictionary in DEFS:
			_by_id[StringName(d["id"])] = d
	return _by_id.get(id, {})


static func has(id: StringName) -> bool:
	return not def(id).is_empty()


## The value to play with. Unknown ids are a programming error: pushed, and 0 returned.
static func f(id: StringName) -> float:
	if not _loaded:
		load_file()
	if _values.has(id):
		return float(_values[id])
	var d := def(id)
	if d.is_empty():
		push_error("Tuning: unknown id %s" % id)
		return 0.0
	return float(d["default"])


static func default_of(id: StringName) -> float:
	return float(def(id).get("default", 0.0))


static func is_default(id: StringName) -> bool:
	return is_equal_approx(f(id), default_of(id))


## Clamped into the row's bounds and snapped to its step (from its min).
static func clamp_value(id: StringName, v: float) -> float:
	var d := def(id)
	if d.is_empty():
		return v
	var lo := float(d["min"])
	var hi := float(d["max"])
	var step := float(d["step"])
	var out := clampf(v, lo, hi)
	if step > 0.0:
		out = clampf(lo + roundf((out - lo) / step) * step, lo, hi)
	return out


## Set a value (clamped) and apply anything that needs a push. Returns what was stored.
static func set_value(id: StringName, v: float) -> float:
	if not has(id):
		push_error("Tuning: unknown id %s" % id)
		return 0.0
	if not _loaded:
		load_file()
	var c := clamp_value(id, v)
	if is_equal_approx(c, default_of(id)):
		_values.erase(id)
	else:
		_values[id] = c
	revision += 1
	_apply(id)
	return c


static func reset(id: StringName) -> void:
	set_value(id, default_of(id))


static func reset_all() -> void:
	if not _loaded:
		load_file()
	var ids := _values.keys()
	_values.clear()
	revision += 1
	for id: StringName in ids:
		_apply(id)


## Write every changed value (defaults are not written, so a reset row stays a reset row).
static func save() -> Error:
	var cfg := ConfigFile.new()
	for id: StringName in _values:
		cfg.set_value(SECTION, String(id), float(_values[id]))
	return cfg.save(cfg_path)


## Read the file (if any). Unknown keys are skipped; every value is clamped to its bounds.
static func load_file() -> void:
	_loaded = true
	_values.clear()
	revision += 1
	var cfg := ConfigFile.new()
	if not FileAccess.file_exists(cfg_path) or cfg.load(cfg_path) != OK:
		return
	if not cfg.has_section(SECTION):
		return
	for key: String in cfg.get_section_keys(SECTION):
		var id := StringName(key)
		if not has(id):
			continue
		var raw: Variant = cfg.get_value(SECTION, key, null)
		if not (raw is float or raw is int):
			continue
		var c := clamp_value(id, float(raw))
		if not is_equal_approx(c, default_of(id)):
			_values[id] = c


## Forget everything in memory (tests): the next read loads the file again.
static func forget() -> void:
	_values.clear()
	_loaded = false
	revision += 1


## Push every value that needs a push (the bus trims). Called once at boot by the panel.
static func apply_all() -> void:
	for id: StringName in BUS_FOR:
		_apply(id)


static func _apply(id: StringName) -> void:
	if BUS_FOR.has(id):
		_apply_bus_trim(String(BUS_FOR[id]), f(id))


## THE SOUND ROWS ARE A TRIM, NOT A SECOND VOLUME. Settings owns each bus's level (the
## player's slider); Settings._apply_bus() asks bus_db() for the level plus this trim, and a
## change here moves the bus by the difference, so neither overwrites the other.
static func bus_db(bus: String, base_db: float) -> float:
	var trim := 0.0
	for id: StringName in BUS_FOR:
		if BUS_FOR[id] == bus:
			trim = f(id)
	_bus_trim_applied[bus] = trim
	return base_db + trim


static func _apply_bus_trim(bus: String, trim: float) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index < 0:
		return
	var was := float(_bus_trim_applied.get(bus, 0.0))
	if is_equal_approx(was, trim):
		return
	AudioServer.set_bus_volume_db(index, AudioServer.get_bus_volume_db(index) - was + trim)
	_bus_trim_applied[bus] = trim
