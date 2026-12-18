extends GutTest
## The F9 tuning registry (game/systems/tuning.gd): bounded, persisted, and a no-op by default.

const TuningScript := preload("res://systems/tuning.gd")
const PlayerScript := preload("res://actors/player/player.gd")
const CameraRigScript := preload("res://actors/player/camera_rig.gd")
const TrustRulesScript := preload("res://systems/trust_rules.gd")
const EncountersScript := preload("res://actors/player/encounters.gd")
const SpawnerScript := preload("res://world/spawner.gd")
const PanelScript := preload("res://ui/tuning_panel.gd")

var _was_path := ""
var _path := ""


func before_each() -> void:
	_was_path = TuningScript.cfg_path
	_path = "user://test_tuning_%d.cfg" % randi()
	TuningScript.cfg_path = _path
	TuningScript.forget()


func after_each() -> void:
	if FileAccess.file_exists(_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_path))
	TuningScript.cfg_path = _was_path
	TuningScript.forget()


func test_defaults_match_the_constants_they_stand_in_for() -> void:
	var want := {
		&"player.run_speed": PlayerScript.RUN_SPEED,
		&"player.sprint_mult": PlayerScript.SPRINT_MULT,
		&"player.jump_height": PlayerScript.JUMP_HEIGHT,
		&"camera.distance": CameraRigScript.SPRING_DEFAULT,
		&"trust.engage_radius": TrustRulesScript.ENGAGE_RADIUS,
		&"trust.spook_radius": TrustRulesScript.SPOOK_RADIUS,
		&"trust.alarm_spook": TrustRulesScript.ALARM_SPOOK,
		&"trust.fill_mult": 1.0,
		&"trust.drain_mult": 1.0,
		&"enc.race_speed": EncountersScript.RACE_SPEED,
		&"enc.seek_hide_max": EncountersScript.SEEK_HIDE_MAX,
		&"enc.creep_still": EncountersScript.CREEP_STILL,
		&"enc.creep_scare_speed": EncountersScript.CREEP_SCARE_SPEED,
		&"enc.star_every": EncountersScript.STARS_EVERY,
		&"enc.sparkle_fall": EncountersScript.SPARKLE_FALL,
		&"enc.treat_reach": EncountersScript.TREAT_REACH,
		&"world.clock_speed": 1.0,
		&"world.drifter_respawn": SpawnerScript.STOCK_RESPAWN_SECONDS,
		&"audio.music_db": 0.0,
		&"audio.ambient_db": 0.0,
	}
	assert_eq(TuningScript.defs().size(), want.size(), "every row is checked here")
	for d: Dictionary in TuningScript.defs():
		var id := StringName(d["id"])
		assert_true(want.has(id), "%s has a source constant listed" % id)
		assert_almost_eq(float(d["default"]), float(want.get(id, INF)), 0.0001, String(id))
		assert_true(float(d["min"]) <= float(d["default"]) and float(d["default"]) <= float(d["max"]),
			"%s default inside its bounds" % id)
		assert_true(float(d["step"]) > 0.0, "%s has a step" % id)
		assert_ne(String(d.get("tip", "")), "", "%s has a tooltip" % id)
		assert_true(String(d["when"]) in ["live", "next"], "%s says when it applies" % id)


func test_no_file_reads_defaults_and_rules_are_unchanged() -> void:
	assert_false(FileAccess.file_exists(_path))
	for d: Dictionary in TuningScript.defs():
		assert_eq(TuningScript.f(StringName(d["id"])), float(d["default"]), String(d["id"]))
	# The rules behave as before: a calm common pony fills in DEFAULT_FILL seconds.
	assert_eq(TrustRulesScript.fill_rate(TrustRulesScript.Temper.DEFAULT, 0),
		1.0 / TrustRulesScript.DEFAULT_FILL)
	assert_eq(TrustRulesScript.spook_radius(), TrustRulesScript.SPOOK_RADIUS)


func test_set_clamps_to_bounds_and_snaps_to_step() -> void:
	assert_eq(TuningScript.set_value(&"player.run_speed", 99.0), 8.0, "clamped to max")
	assert_eq(TuningScript.f(&"player.run_speed"), 8.0)
	assert_eq(TuningScript.set_value(&"player.run_speed", -5.0), 3.5, "clamped to min")
	assert_almost_eq(TuningScript.set_value(&"player.run_speed", 5.23), 5.2, 0.0001, "snapped to 0.1")
	assert_true(TuningScript.is_default(&"player.run_speed"))
	assert_eq(TuningScript.set_value(&"world.drifter_respawn", 304.0), 300.0, "snapped to 10")


func test_live_rules_follow_the_value() -> void:
	TuningScript.set_value(&"trust.fill_mult", 2.0)
	assert_almost_eq(TrustRulesScript.fill_rate(TrustRulesScript.Temper.DEFAULT, 0),
		2.0 / TrustRulesScript.DEFAULT_FILL, 0.00001)
	TuningScript.set_value(&"trust.spook_radius", 4.0)
	assert_false(TrustRulesScript.loud({"dist": 6.0, "speed": 9.0}), "outside the tuned spook distance")


func test_save_and_load_roundtrip() -> void:
	TuningScript.set_value(&"player.jump_height", 1.5)
	TuningScript.set_value(&"audio.music_db", -6.0)
	assert_eq(TuningScript.save(), OK)
	TuningScript.forget()
	assert_almost_eq(TuningScript.f(&"player.jump_height"), 1.5, 0.0001)
	assert_eq(TuningScript.f(&"audio.music_db"), -6.0)
	assert_eq(TuningScript.f(&"player.run_speed"), 5.2, "untouched rows stay default")
	TuningScript.reset_all()
	TuningScript.save()
	TuningScript.forget()
	assert_eq(TuningScript.f(&"player.jump_height"), 0.9, "reset all is saved as defaults")


func test_a_hand_edited_file_is_clamped_and_unknown_keys_skipped() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value(TuningScript.SECTION, "player.run_speed", 500.0)
	cfg.set_value(TuningScript.SECTION, "no.such.row", 3.0)
	cfg.set_value(TuningScript.SECTION, "camera.distance", "far")
	cfg.save(_path)
	TuningScript.forget()
	assert_eq(TuningScript.f(&"player.run_speed"), 8.0)
	assert_eq(TuningScript.f(&"camera.distance"), 3.5)
	assert_false(TuningScript.has(&"no.such.row"))


func test_panel_formats_values() -> void:
	assert_eq(PanelScript.format_value(&"player.run_speed", 5.2), "5.2 m/s")
	assert_eq(PanelScript.format_value(&"player.sprint_mult", 1.5), "1.50x")
	assert_eq(PanelScript.format_value(&"audio.music_db", 3.0), "+3 dB")
	assert_eq(PanelScript.format_value(&"world.drifter_respawn", 300.0), "300 s")


func test_panel_builds_a_row_per_value_and_reset_works() -> void:
	var panel: CanvasLayer = PanelScript.new()
	add_child_autofree(panel)
	assert_false(panel.visible, "hidden until F9")
	panel.open()
	assert_true(panel.is_open())
	assert_eq(panel._rows.size(), TuningScript.defs().size())
	var slider: HSlider = panel._rows[&"player.run_speed"]["slider"]
	slider.value = 6.0
	assert_eq(TuningScript.f(&"player.run_speed"), 6.0, "the slider writes the registry")
	panel._reset(&"player.run_speed")
	assert_eq(TuningScript.f(&"player.run_speed"), 5.2)
	assert_eq(slider.value, 5.2)
	panel.close()
	assert_false(panel.is_open())
