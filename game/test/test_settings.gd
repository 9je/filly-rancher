extends GutTest
## Tests for game/systems/settings.gd. Settings live in user://settings.cfg, NOT in the
## save: they are about the machine and the person, not the ranch, and a traded save
## must not carry someone else's mouse sensitivity.

const SettingsScript := preload("res://systems/settings.gd")
const SaveIOScript := preload("res://systems/save_io.gd")
const SCRATCH := "user://test_scratch/settings_test.cfg"


func before_each() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://test_scratch"))
	if FileAccess.file_exists(SCRATCH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SCRATCH))


func test_defaults() -> void:
	var s = SettingsScript.new()
	assert_almost_eq(s.master_volume, 1.0, 0.0001)
	assert_almost_eq(s.mouse_sensitivity, 0.0035, 0.00001)
	assert_false(s.invert_look)


func test_round_trips_through_a_file() -> void:
	var s = SettingsScript.new()
	s.master_volume = 0.4
	s.mouse_sensitivity = 0.006
	s.invert_look = true
	assert_true(s.save_to(SCRATCH))
	var back = SettingsScript.new()
	back.load_from(SCRATCH)
	assert_almost_eq(back.master_volume, 0.4, 0.0001)
	assert_almost_eq(back.mouse_sensitivity, 0.006, 0.00001)
	assert_true(back.invert_look)


func test_loading_a_missing_file_keeps_defaults() -> void:
	var s = SettingsScript.new()
	s.load_from("user://test_scratch/does_not_exist.cfg")
	assert_almost_eq(s.master_volume, 1.0, 0.0001)


func test_steps_are_clamped_and_signal() -> void:
	var s = SettingsScript.new()
	watch_signals(s)
	for i in range(20):
		s.step_volume(1)
	assert_almost_eq(s.master_volume, 1.0, 0.0001, "volume tops out at 1.0")
	for i in range(20):
		s.step_volume(-1)
	assert_almost_eq(s.master_volume, 0.0, 0.0001, "and bottoms out at 0.0")
	for i in range(50):
		s.step_sensitivity(1)
	assert_lte(s.mouse_sensitivity, SettingsScript.SENSITIVITY_MAX)
	for i in range(50):
		s.step_sensitivity(-1)
	assert_gte(s.mouse_sensitivity, SettingsScript.SENSITIVITY_MIN)
	s.toggle_invert()
	assert_true(s.invert_look)
	assert_signal_emitted(s, "changed")


func test_apply_audio_sets_the_master_bus() -> void:
	var s = SettingsScript.new()
	var master := AudioServer.get_bus_index("Master")
	var was_muted := AudioServer.is_bus_mute(master)
	var was_db := AudioServer.get_bus_volume_db(master)
	s.master_volume = 0.5
	s.apply_audio()
	assert_almost_eq(AudioServer.get_bus_volume_db(master), linear_to_db(0.5), 0.01)
	s.master_volume = 0.0
	s.apply_audio()
	assert_true(AudioServer.is_bus_mute(master), "zero volume mutes rather than sending -inf dB")
	# Put the bus back so this test does not change the rest of the run.
	AudioServer.set_bus_mute(master, was_muted)
	AudioServer.set_bus_volume_db(master, was_db)


func test_the_two_new_volumes_default_open() -> void:
	var s = SettingsScript.new()
	assert_almost_eq(s.ambient_volume, Settings.AMBIENT_DEFAULT, 0.0001)
	assert_almost_eq(s.effects_volume, 1.0, 0.0001)


func test_the_two_new_volumes_round_trip_through_a_file() -> void:
	var s = SettingsScript.new()
	s.ambient_volume = 0.3
	s.effects_volume = 0.7
	assert_true(s.save_to(SCRATCH))
	var back = SettingsScript.new()
	back.load_from(SCRATCH)
	assert_almost_eq(back.ambient_volume, 0.3, 0.0001)
	assert_almost_eq(back.effects_volume, 0.7, 0.0001)


func test_ambient_steps_clamp_at_both_ends_and_signal() -> void:
	var s = SettingsScript.new()
	watch_signals(s)
	for i in range(20):
		s.step_ambient(-1)
	assert_almost_eq(s.ambient_volume, 0.0, 0.0001)
	for i in range(20):
		s.step_ambient(1)
	assert_almost_eq(s.ambient_volume, 1.0, 0.0001)
	assert_signal_emitted(s, "changed")


func test_effects_steps_clamp_at_both_ends() -> void:
	var s = SettingsScript.new()
	for i in range(20):
		s.step_effects(-1)
	assert_almost_eq(s.effects_volume, 0.0, 0.0001)
	for i in range(20):
		s.step_effects(1)
	assert_almost_eq(s.effects_volume, 1.0, 0.0001)


func test_a_step_that_changes_nothing_emits_nothing() -> void:
	var s = SettingsScript.new()
	s.ambient_volume = 1.0
	watch_signals(s)
	s.step_ambient(1)
	assert_signal_emit_count(s, "changed", 0)


## v1: every bus has its own slider (UI no longer rides Effects).
func test_apply_audio_pushes_every_slider_and_zero_mutes() -> void:
	var s = SettingsScript.new()
	s.master_volume = 1.0
	s.ambient_volume = 0.5
	s.effects_volume = 0.0
	s.ui_volume = 0.0
	s.music_volume = 0.25
	s.apply_audio()
	var ambient: int = AudioServer.get_bus_index("Ambient")
	var effects: int = AudioServer.get_bus_index("Effects")
	var ui: int = AudioServer.get_bus_index("UI")
	assert_gt(ambient, 0)
	assert_false(AudioServer.is_bus_mute(ambient))
	assert_almost_eq(AudioServer.get_bus_volume_db(ambient), linear_to_db(0.5), 0.01)
	# Zero mutes rather than setting -inf dB.
	assert_true(AudioServer.is_bus_mute(effects))
	assert_true(AudioServer.is_bus_mute(ui))
	var music: int = AudioServer.get_bus_index("Music")
	assert_almost_eq(AudioServer.get_bus_volume_db(music), linear_to_db(0.25), 0.01)
	# Put the buses back so a later test in the same run is not reading this one's leavings.
	s.effects_volume = 1.0
	s.ui_volume = 0.8
	s.music_volume = 0.8
	s.apply_audio()


func test_a_loaded_file_missing_the_new_keys_keeps_the_defaults() -> void:
	# A settings.cfg written before this slice has no ambient_volume key at all; it must
	# load as "wide open", not as silence.
	var cfg := ConfigFile.new()
	cfg.set_value("settings", "master_volume", 0.8)
	assert_eq(cfg.save(SCRATCH), OK)
	var s = SettingsScript.new()
	s.load_from(SCRATCH)
	assert_almost_eq(s.master_volume, 0.8, 0.0001)
	assert_almost_eq(s.ambient_volume, Settings.AMBIENT_DEFAULT, 0.0001)
	assert_almost_eq(s.effects_volume, 1.0, 0.0001)


# --- THE TEST MODE REDIRECT ----------------------------------------------------------------
#
# settings.cfg is the same class of defect as the save slots: a gate boot that opened the pause
# menu and changed a knob rewrote the player's own settings file. It follows SaveIO's session
# directory rather than reading the environment a second time, so there is exactly one read of
# FILLY_TEST_SAVE_DIR in the whole project.

func test_a_redirected_save_directory_takes_the_settings_file_with_it() -> void:
	assert_eq(SettingsScript.resolve_settings_path("/tmp/filly-saves-1234"),
		"/tmp/filly-saves-1234/settings.cfg",
		"a run that saves elsewhere must not be able to rewrite the player's own knobs")


func test_the_default_directory_leaves_the_settings_file_where_it_was() -> void:
	assert_eq(SettingsScript.resolve_settings_path(SaveIOScript.DEFAULT_SAVE_DIR),
		SettingsScript.PATH,
		"settings.cfg sits beside saves/, not inside it, when nothing was redirected")


## The wiring, in both directions, exactly like test_save_io.gd's session directory test.
func test_the_session_settings_path_follows_the_session_save_directory() -> void:
	assert_eq(SettingsScript.settings_path,
		SettingsScript.resolve_settings_path(SaveIOScript.session_save_dir),
		"_static_init() must resolve the settings path from SaveIO's session directory")
	if SaveIOScript.session_save_dir == SaveIOScript.DEFAULT_SAVE_DIR:
		assert_eq(SettingsScript.settings_path, SettingsScript.PATH,
			"nothing was exported, so the settings file is the player's own")
	else:
		assert_ne(SettingsScript.settings_path, SettingsScript.PATH,
			"a redirected process must not be able to reach the player's settings file")


## THE AMBIENCE STARTS UNDER THE MIX. The owner, on her first full playtest: the beds are too
## loud. Spec section 6: "ambient beds down (start -6 dB on the Ambient bus default)".
##
## A DEFAULT, NOT A CEILING. The slider still reaches 100%; this is only where it starts, so a
## player who wants the dawn chorus at full can still have it and a player who never opens the
## settings page is not shouted at.
func test_the_ambient_bus_starts_six_decibels_down() -> void:
	var s: Settings = SettingsScript.new()
	assert_almost_eq(s.ambient_volume, Settings.AMBIENT_DEFAULT, 0.0001)
	assert_almost_eq(linear_to_db(Settings.AMBIENT_DEFAULT), -6.0, 0.1,
		"the default is six decibels down, measured rather than asserted")


func test_the_other_sliders_still_start_open() -> void:
	var s: Settings = SettingsScript.new()
	assert_almost_eq(s.master_volume, 1.0, 0.0001,
		"only the ambience moved; the master and the effects did not")
	assert_almost_eq(s.effects_volume, 1.0, 0.0001)


func test_a_saved_ambient_setting_still_wins_over_the_new_default() -> void:
	# M15, final-review.md M7: SaveIO.session_save_dir, NOT A HARD-CODED user:// PATH.
	# FILLY_TEST_SAVE_DIR redirects SaveIO.save_dir and Settings.settings_path, not a literal
	# "user://" string, so the old path was the one hole left in R0's "a sweep leaves the
	# player's directory alone" property: this file was created for real, on every suite run,
	# in ~/.local/share/godot/app_userdata/Filly Rancher/. session_save_dir is exactly the
	# directory every other test in this file already trusts (see
	# test_the_session_settings_path_follows_the_session_save_directory above), and it is a
	# real native mktemp path on any run that sets FILLY_TEST_SAVE_DIR, which every documented
	# gate and suite command does.
	var path := SaveIOScript.session_save_dir.path_join("test_settings_ambient.cfg")
	var s: Settings = SettingsScript.new()
	s.ambient_volume = 1.0
	assert_true(s.save_to(path))
	var back: Settings = SettingsScript.new()
	back.load_from(path)
	assert_almost_eq(back.ambient_volume, 1.0, 0.0001,
		"a player who already turned it up keeps it turned up")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


## v1: the new fields survive a save, and a key bound twice moves rather than doubles.
func test_v1_fields_round_trip_and_a_key_does_one_thing() -> void:
	var path := OS.get_temp_dir().path_join("filly_settings_v1_%d.cfg" % randi())
	var a := SettingsScript.new()
	a.music_volume = 0.3
	a.ui_volume = 0.2
	a.voice_volume = 0.6
	a.quality = SettingsScript.Quality.LOW
	a.fullscreen = true
	a.vsync = false
	a.bind(&"jump", KEY_J)
	a.bind(&"interact", KEY_J)
	assert_eq(int(a.bindings.get(&"jump", 0)), KEY_E, "J moved to interact, and jump took interact's old E")
	assert_true(a.save_to(path))
	var b := SettingsScript.new()
	b.load_from(path)
	assert_almost_eq(b.music_volume, 0.3, 0.001)
	assert_almost_eq(b.ui_volume, 0.2, 0.001)
	assert_eq(b.quality, SettingsScript.Quality.LOW)
	assert_true(b.fullscreen)
	assert_false(b.vsync)
	assert_eq(int(b.bindings.get(&"interact", 0)), KEY_J)
	DirAccess.remove_absolute(path)


## A key taken from an action that only had its project default swaps that action onto the
## thief's old key, so no key does two things and no action is left without one.
func test_stealing_a_default_key_swaps_it() -> void:
	var a := SettingsScript.new()
	var w := SettingsScript.key_of(&"move_forward", {})
	var space := SettingsScript.key_of(&"jump", {})
	assert_gt(w, 0)
	a.bind(&"jump", w)
	assert_eq(SettingsScript.key_of(&"jump", a.bindings), w)
	assert_eq(SettingsScript.key_of(&"move_forward", a.bindings), space)
	a.unbind(&"jump")
	assert_eq(SettingsScript.key_of(&"jump", a.bindings), space)


## apply_bindings rebuilds from the project's own events: an action back on its default gets
## its default key again, not whatever the InputMap held last.
func test_apply_bindings_rebuilds_from_the_defaults() -> void:
	var a := SettingsScript.new()
	a.bind(&"jump", KEY_J)
	a.apply_bindings()
	var has_j := false
	for e in InputMap.action_get_events(&"jump"):
		if e is InputEventKey and (e as InputEventKey).physical_keycode == KEY_J:
			has_j = true
	assert_true(has_j)
	a.unbind(&"jump")
	a.apply_bindings()
	var keys: Array[int] = []
	for e in InputMap.action_get_events(&"jump"):
		if e is InputEventKey:
			keys.append(int((e as InputEventKey).physical_keycode))
	assert_false(KEY_J in keys, "J is gone")
	assert_true(SettingsScript.key_of(&"jump", {}) in keys, "the default is back")


func test_a_saved_binding_that_is_nonsense_is_dropped() -> void:
	var path := OS.get_temp_dir().path_join("filly_settings_bad_%d.cfg" % randi())
	var cfg := ConfigFile.new()
	cfg.set_value(SettingsScript.SECTION, "bindings", {"jump": "banana", "interact": -4,
		"pause": KEY_ESCAPE, "sneak": KEY_K, "not_an_action": KEY_L})
	cfg.save(path)
	var b := SettingsScript.new()
	b.load_from(path)
	assert_eq(b.bindings, {&"sneak": KEY_K})
	DirAccess.remove_absolute(path)


## PT7 (playtest 2026-11-05: the town leaning out at the screen's edges): the old 75 degree
## default moves to 60 once; a field of view she picked herself is never touched.
func test_the_old_default_fov_moves_to_the_new_one_once() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("settings", "fov", SettingsScript.FOV_OLD_DEFAULT)
	cfg.save(SCRATCH)
	var s = SettingsScript.new()
	s.load_from(SCRATCH)
	assert_almost_eq(s.fov, SettingsScript.FOV_DEFAULT, 0.001)
	s.fov = SettingsScript.FOV_OLD_DEFAULT
	assert_true(s.save_to(SCRATCH))
	var back = SettingsScript.new()
	back.load_from(SCRATCH)
	assert_almost_eq(back.fov, SettingsScript.FOV_OLD_DEFAULT, 0.001,
		"chosen again after the move, it is hers")


func test_a_chosen_fov_is_kept() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("settings", "fov", 90.0)
	cfg.save(SCRATCH)
	var s = SettingsScript.new()
	s.load_from(SCRATCH)
	assert_almost_eq(s.fov, 90.0, 0.001)


## FS8.1 GAMEPAD REBINDING: the buttons move too, by the keyboard's rules. Only an action the
## project gives a pad button is rebound (the sticks stay as authored); a button another action
## held moves that action onto the old one; the binds save, and nonsense in the file is dropped.
func test_a_pad_button_rebinds_and_swaps() -> void:
	var a := SettingsScript.new()
	assert_true(SettingsScript.pad_rebindable(&"jump"))
	assert_false(SettingsScript.pad_rebindable(&"move_forward"), "a stick is not a button")
	var jump := SettingsScript.pad_button_of(&"jump", {})
	var talk := SettingsScript.pad_button_of(&"interact", {})
	a.pad_bind(&"jump", talk)
	assert_eq(SettingsScript.pad_button_of(&"jump", a.pad_bindings), talk)
	assert_eq(SettingsScript.pad_button_of(&"interact", a.pad_bindings), jump, "interact took jump's old button")
	assert_eq(a.last_swapped, &"interact")
	a.pad_bind(&"move_forward", JOY_BUTTON_A)
	assert_false(a.pad_bindings.has(&"move_forward"))
	a.pad_bind(&"jump", JOY_BUTTON_B)
	assert_eq(SettingsScript.pad_button_of(&"jump", a.pad_bindings), talk, "B backs out of menus, never bound")
	a.unbind(&"jump")
	assert_eq(SettingsScript.pad_button_of(&"jump", a.pad_bindings), jump, "the default is back")


func test_pad_binds_apply_save_and_load() -> void:
	var a := SettingsScript.new()
	a.pad_bind(&"treat", JOY_BUTTON_RIGHT_SHOULDER)
	a.apply_bindings()
	var buttons: Array[int] = []
	for e in InputMap.action_get_events(&"treat"):
		if e is InputEventJoypadButton:
			buttons.append(int((e as InputEventJoypadButton).button_index))
	assert_eq(buttons, [JOY_BUTTON_RIGHT_SHOULDER] as Array[int], "only the new button")
	a.save_to(SCRATCH)
	var b := SettingsScript.new()
	b.load_from(SCRATCH)
	assert_true(b.differences(a).is_empty(), "differs in %s" % [b.differences(a)])
	a.unbind(&"treat")
	a.apply_bindings()


func test_a_saved_pad_bind_that_is_nonsense_is_dropped() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value(SettingsScript.SECTION, "pad_bindings", {"jump": "banana", "treat": JOY_BUTTON_B,
		"move_back": JOY_BUTTON_X, "sneak": JOY_BUTTON_Y, "nope": JOY_BUTTON_A})
	cfg.save(SCRATCH)
	var b := SettingsScript.new()
	b.load_from(SCRATCH)
	assert_eq(b.pad_bindings, {&"sneak": JOY_BUTTON_Y})


## Review 2026-11-06: on a pad the run and the Gallop row share L3; moving Gallop moves the run.
func test_the_run_follows_the_gallop_button() -> void:
	var a := SettingsScript.new()
	a.pad_bind(&"gallop", JOY_BUTTON_RIGHT_STICK)
	a.apply_bindings()
	var buttons: Array[int] = []
	for e in InputMap.action_get_events(&"sprint"):
		if e is InputEventJoypadButton:
			buttons.append(int((e as InputEventJoypadButton).button_index))
	assert_eq(buttons, [JOY_BUTTON_RIGHT_STICK] as Array[int], "the run is on the new button only")
	a.unbind(&"gallop")
	a.apply_bindings()
	buttons.clear()
	for e in InputMap.action_get_events(&"sprint"):
		if e is InputEventJoypadButton:
			buttons.append(int((e as InputEventJoypadButton).button_index))
	assert_eq(buttons, [JOY_BUTTON_LEFT_STICK] as Array[int], "and back on L3 with the default")


## Lag 1A (2026-12-21): the auto-quality stepping down froze play for 8 s, because a new MSAA
## mode rebuilds every pipeline. The game's own steps keep the session's MSAA; hers change it.
func test_auto_steps_keep_the_sessions_antialiasing() -> void:
	assert_eq(SettingsScript.msaa_preset(SettingsScript.NONE_YET, 2, true), 2, "the first preset sets it")
	assert_eq(SettingsScript.msaa_preset(2, 1, true), 2, "an auto step keeps it")
	assert_eq(SettingsScript.msaa_preset(2, 0, true), 2)
	assert_eq(SettingsScript.msaa_preset(-1, 1, true), -1, "Lowest is a preset too, not \"none yet\"")
	assert_eq(SettingsScript.msaa_preset(2, 0, false), 0, "her own pick changes it")


## Lag 1A (2026-12-22): Godot drops every compiled pipeline each time the sun's filter is set, the
## same value included, so it is set only when it changes.
func test_the_shadow_filter_is_only_set_when_it_changes() -> void:
	var soft := RenderingServer.SHADOW_QUALITY_SOFT_HIGH
	var hard := RenderingServer.SHADOW_QUALITY_HARD
	assert_eq(SettingsScript.filter_change(-1, 2), soft, "the first time")
	assert_eq(SettingsScript.filter_change(soft, 2), -1, "never again for the same one")
	assert_eq(SettingsScript.filter_change(soft, 1), hard, "her own pick of Medium")
	assert_eq(SettingsScript.filter_change(hard, 0), -1, "Medium and Low share theirs")


func test_a_forty_hertz_screen_is_not_a_slow_pc() -> void:
	var aq: GDScript = load("res://systems/auto_quality.gd")
	assert_eq(aq.slow_fps(144.0, 0), 40.0)
	assert_eq(aq.slow_fps(-1.0, 0), 40.0, "a screen that does not say")
	assert_almost_eq(aq.slow_fps(40.0, 0), 34.0, 0.01)
	assert_almost_eq(aq.slow_fps(144.0, 30), 25.5, 0.01, "her own frame cap")


## Cards with 4 GB or less start on Medium; the bigger ones keep High.
func test_small_cards_by_name() -> void:
	for n in ["NVIDIA GeForce GTX 1060 3GB", "NVIDIA GeForce GTX 1060", "NVIDIA GeForce GTX 1050 Ti", "NVIDIA GeForce GTX 1650", "GeForce GTX 970",
			"Radeon RX 560 Series", "AMD Radeon RX 6500 XT", "NVIDIA GeForce MX150"]:
		assert_true(Settings.small_card(n), n)
	for n in ["NVIDIA GeForce GTX 1060 6GB", "NVIDIA GeForce GTX 1070", "NVIDIA GeForce GTX 1080 Ti", "NVIDIA GeForce GTX 1660 SUPER", "NVIDIA GeForce RTX 3060",
			"AMD Radeon RX 9070 (RADV NAVI48)", "AMD Radeon RX 580 Series", "NVIDIA GeForce RTX 4050 Laptop GPU"]:
		assert_false(Settings.small_card(n), n)


## Lowest (2026-12-31) is -1: every row of settings must be asked through of_quality, or it takes High's.
func test_lowest_is_the_lowest_of_everything() -> void:
	assert_eq(Settings.quality_name(Settings.Quality.LOWEST), "Lowest")
	assert_eq(Settings.quality_name(Settings.Quality.HIGH), "High")
	assert_eq(Settings.of_quality(-1, [1, 2, 3, 4]), 1)
	assert_eq(Settings.of_quality(2, [1, 2, 3, 4]), 4)
	var rb: Node = (load("res://systems/render_budget.gd") as GDScript).new()
	add_child_autofree(rb)
	var seen := []
	for q in [-1, 0, 1, 2]:
		rb.call("set_quality", q)
		var row := []
		for reach: float in [32.0, 105.0, 230.0]:
			var map := Node3D.new()
			map.name = "Rnl"
			var g := MultiMeshInstance3D.new()
			map.add_child(g)
			g.set_meta(&"rb_reach", reach)
			g.set_meta(&"rb_size", 5.0)
			rb.call("_apply", g)
			row.append(g.visibility_range_end)
			map.free()
		seen.append(row)
	for i in 3:
		for k in 3:
			assert_lt(float(seen[i][k]), float(seen[i + 1][k]), "%d %d" % [i, k])


func test_lowest_goes_through_the_file_and_the_steps() -> void:
	var path := OS.get_temp_dir().path_join("filly_lowest_%d.cfg" % randi())
	var a := SettingsScript.new()
	a.quality = SettingsScript.Quality.LOW
	assert_true(a.step_quality(-1))
	assert_eq(a.quality, SettingsScript.Quality.LOWEST)
	assert_false(a.step_quality(-1))
	a.quality_auto = false
	a.save_to(path)
	var b := SettingsScript.new()
	b.load_from(path)
	assert_eq(b.quality, SettingsScript.Quality.LOWEST)
	DirAccess.remove_absolute(path)


func test_lowest_draws_as_many_lines_on_every_window() -> void:
	assert_almost_eq(Settings.lowest_scale(1080), 0.5, 0.001)
	assert_almost_eq(Settings.lowest_scale(720), 0.67, 0.001, "never finer than Low")
	assert_almost_eq(Settings.lowest_scale(2160), 0.25, 0.001)


## The usual cards, and the preset meant for each. (2026-12-31: "RX 550" was found in "RX 5500 XT", and it got Lowest.)
const CHIP := RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU
const CARDS := {
	# Lowest
	"NVIDIA GeForce GT 710": -1, "NVIDIA GeForce GT 1030": -1, "NVIDIA GeForce GTX 750 Ti": -1, "NVIDIA GeForce GTX 650": -1, "NVIDIA GeForce MX150": -1,
	"NVIDIA GeForce MX250": -1, "NVIDIA GeForce 940MX": -1, "NVIDIA GeForce 830M": -1, "NVIDIA GeForce GTX 560 Ti": -1, "AMD Radeon 530": -1, "AMD Radeon(TM) 630": -1, "AMD Radeon RX 550": -1, "Radeon RX 550X": -1, "AMD Radeon HD 6450": -1, "AMD Radeon R5 M330": -1, "AMD Radeon R7 240": -1,
	# Medium
	"NVIDIA GeForce GTX 860M": 1, "NVIDIA GeForce GTX 850M": 1, "NVIDIA GeForce GTX 965M": 1, "NVIDIA GeForce GTX 765M": 1, "Quadro P1000": 1, "NVIDIA T600 Laptop GPU": 1,
	"NVIDIA GeForce GTX 950": 1, "NVIDIA GeForce GTX 960": 1, "NVIDIA GeForce GTX 970": 1, "NVIDIA GeForce GTX 980": 1, "NVIDIA GeForce GTX 1050": 1,
	"NVIDIA GeForce GTX 1050 Ti": 1, "NVIDIA GeForce GTX 1050Ti": 1, "NVIDIA GeForce GTX 1060 3GB": 1, "NVIDIA GeForce GTX 1060 6GB": 1, "NVIDIA GeForce GTX 1650": 1,
	"NVIDIA GeForce GTX 1650 SUPER": 1, "NVIDIA GeForce RTX 2050": 1, "NVIDIA GeForce RTX 3050 Laptop GPU": 1, "NVIDIA GeForce MX450": 1, "AMD Radeon RX 460": 1,
	"AMD Radeon RX 480": 1, "Radeon RX 560 Series": 1, "AMD Radeon RX 570": 1, "AMD Radeon RX 580 Series": 1, "AMD Radeon RX 590": 1, "AMD Radeon RX 5500 XT": 1,
	"AMD Radeon RX 5500M": 1, "AMD Radeon RX 6400": 1, "AMD Radeon RX 6500 XT": 1, "AMD Radeon HD 7970": 1, "AMD Radeon R9 290": 1, "Intel(R) Arc(TM) A380 Graphics": 1,
	# High
	"NVIDIA GeForce GTX 980 Ti": 2, "NVIDIA GeForce GTX 1070": 2, "NVIDIA GeForce GTX 1080 Ti": 2, "NVIDIA GeForce GTX 1660": 2, "NVIDIA GeForce GTX 1660 Ti": 2,
	"NVIDIA GeForce RTX 2060": 2, "NVIDIA GeForce RTX 2070 SUPER": 2, "NVIDIA GeForce RTX 3050": 2, "NVIDIA GeForce RTX 3060 Laptop GPU": 2, "NVIDIA GeForce RTX 3080": 2,
	"NVIDIA GeForce RTX 4060": 2, "NVIDIA GeForce RTX 4050 Laptop GPU": 2, "NVIDIA GeForce RTX 4090": 2, "NVIDIA GeForce RTX 5070 Ti": 2, "AMD Radeon RX 5600 XT": 2,
	"AMD Radeon RX 5700 XT": 2, "AMD Radeon RX 6600": 2, "AMD Radeon RX 6700 XT": 2, "AMD Radeon RX 7600": 2, "AMD Radeon RX 7900 XTX": 2,
	"AMD Radeon RX 9070 (RADV NAVI48)": 2, "Radeon RX Vega 56": 2, "AMD Radeon VII": 2, "Intel(R) Arc(TM) A770 Graphics": 2, "Intel(R) Arc(TM) B580 Graphics": 2,
	"A card nobody has heard of": 2,
}
const CHIPS := {
	"Intel(R) HD Graphics 4000": -1, "Intel(R) UHD Graphics 620": -1, "Intel(R) UHD Graphics": -1, "AMD Radeon(TM) Graphics": -1, "AMD Radeon(TM) Vega 8 Graphics": -1,
	"AMD Radeon Graphics (RADV RENOIR)": -1,
	"Intel(R) Iris(R) Xe Graphics": 0, "Intel(R) Arc(TM) 140V GPU (16GB)": 0, "AMD Radeon 680M": 0, "AMD Radeon 780M Graphics": 0, "AMD Radeon(TM) 890M Graphics": 0,
	"AMD Custom GPU 0405 (RADV VANGOGH)": 0, "Apple M1": 0, "Apple M2 Pro": 0,
}


func test_the_preset_by_the_card() -> void:
	for n: String in CARDS:
		assert_eq(Settings.card_quality(RenderingDevice.DEVICE_TYPE_DISCRETE_GPU, n), int(CARDS[n]), n)
	for n: String in CHIPS:
		assert_eq(Settings.card_quality(CHIP, n), int(CHIPS[n]), n)
	assert_eq(Settings.card_quality(RenderingDevice.DEVICE_TYPE_CPU, "llvmpipe (LLVM 17.0.6, 256 bits)"), -1)


func test_a_window_of_another_size_has_as_many_lines() -> void:
	var s := SettingsScript.new()
	var vp := SubViewport.new()
	add_child_autofree(vp)
	s.quality = SettingsScript.Quality.LOWEST
	for a: Array in [[1080, 0.5], [2160, 0.25], [720, 0.67]]:
		s.rescale(vp, a[0])
		assert_almost_eq(vp.scaling_3d_scale, float(a[1]), 0.001)
	s.quality = SettingsScript.Quality.HIGH
	vp.scaling_3d_scale = 1.0
	s.rescale(vp, 2160)
	assert_eq(vp.scaling_3d_scale, 1.0)
	var aq: Node = (load("res://systems/auto_quality.gd") as GDScript).new()
	add_child_autofree(aq)
	assert_true(get_viewport().size_changed.is_connected(aq._on_resized), "and somebody listens")


## What stands by itself may be a ball, a letter, something to pick up: as far off as on High. Only the map's own batches come in.
func test_what_you_play_with_does_not_vanish_before_your_hooves() -> void:
	var rb: Node = (load("res://systems/render_budget.gd") as GDScript).new()
	add_child_autofree(rb)
	var ball := MeshInstance3D.new()
	ball.mesh = SphereMesh.new()
	(ball.mesh as SphereMesh).radius = 0.12
	(ball.mesh as SphereMesh).height = 0.24
	var gems := _batch(ball.mesh)
	for g: Node in [ball, gems]:
		add_child_autofree(g)
	for q in [2, 1, 0, -1]:
		rb.set_quality(q)
		for g: GeometryInstance3D in [ball, gems]:
			g.remove_from_group(&"render_budgeted")
			g.visibility_range_end = 0.0
			rb._budget(g)
			assert_gte(g.visibility_range_end, 32.0, "%s on %d" % [g.get_class(), q])
	# The same ball as a part of a house, and as something to find in there.
	var house := Node3D.new()
	house.name = "Buildings"
	add_child_autofree(house)
	ball.reparent(house)
	rb._budget(ball)
	rb.set_quality(-1)
	assert_true(rb._furniture(ball))
	assert_lt(ball.visibility_range_end, 32.0, "the map's furniture does come in")
	ball.add_to_group(&"small_thing")
	assert_false(rb._furniture(ball))
	assert_false(rb._furniture(gems))
	# Asked once a thing, not at every change of the preset: that was 50 ms.
	var post := MeshInstance3D.new()
	post.mesh = ball.mesh
	house.add_child(post)
	rb._budget(post)
	assert_eq(post.get_meta(&"rb_furniture"), true)
	post.set_meta(&"rb_furniture", false)
	rb.set_quality(-1)
	assert_eq(post.visibility_range_end, 32.0, "what it says is what counts")
	# Carried off by somepony: asked again.
	post.set_meta(&"rb_furniture", true)
	post.reparent(self)
	rb._budget(post)
	assert_eq(post.get_meta(&"rb_furniture"), false)
	post.free()


func _batch(mesh: Mesh) -> MultiMeshInstance3D:
	var g := MultiMeshInstance3D.new()
	g.multimesh = MultiMesh.new()
	g.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	g.multimesh.mesh = mesh
	g.multimesh.instance_count = 2
	return g


## On Lowest only ponies are drawn with ink. Nothing is written into a material for it (2026-12-31: they are shared and copied, and
## after a load on Lowest a third of the valley had no line and no shadow, on High too).
func test_the_ink_goes_without_a_mark_on_any_material() -> void:
	var Budget: GDScript = load("res://systems/render_budget.gd")
	var make := func() -> MeshInstance3D:
		var g := MeshInstance3D.new()
		g.mesh = BoxMesh.new()
		(g.mesh as BoxMesh).size = Vector3.ONE * 5.0
		var m := ShaderMaterial.new()
		m.shader = ToonStyler.TOON
		m.next_pass = ShaderMaterial.new()
		g.material_override = m
		return g
	var barn: MeshInstance3D = make.call()
	add_child_autofree(barn)
	var hers: MeshInstance3D = make.call()
	var her := Node3D.new()
	her.name = "Player"
	add_child_autofree(her)
	her.add_child(hers)
	var line: Material = barn.material_override.next_pass
	var old: Node = Budget.new()
	add_child(old)
	old.set_quality(-1)
	old._no_line(barn)
	old._no_line(hers)
	her.name = "Spike"
	old._no_line(hers)
	assert_eq(Budget.lineless.keys(), [barn.material_override.get_instance_id()], "the barn's is left out, hers and Spike's are not")
	assert_eq(barn.material_override.next_pass, line, "and the material still says what it is")
	var copy := (load("res://systems/same_paint.gd") as GDScript).call("of", barn.material_override) as ShaderMaterial
	assert_eq(copy.next_pass, line, "a copy made on Lowest has its line")
	old._no_new_shadow(barn)
	assert_eq(barn.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	# The ranch is loaded again, still on Lowest, and then High.
	remove_child(old)
	old.free()
	assert_eq(Budget.lineless.size(), 0, "the ranch that goes gives them back")
	var next: Node = Budget.new()
	add_child_autofree(next)
	next.set_quality(-1)
	next._budget(barn)
	assert_eq(barn.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	assert_eq(Budget.lineless.size(), 1, "what comes later goes without too")
	next.set_quality(2)
	assert_eq(Budget.lineless.size(), 0)
	assert_eq(barn.material_override.next_pass, line)
