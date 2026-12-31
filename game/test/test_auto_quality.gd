extends GutTest
## A slow spell lowers the picture for this run only; a slow PC keeps the lower preset after
## three slow launches in a row; v0.1.5's wrongly saved step is undone once.

const AQ := preload("res://systems/auto_quality.gd")
const S := preload("res://systems/settings.gd")
const HIGH := S.Quality.HIGH
const MEDIUM := S.Quality.MEDIUM
const LOW := S.Quality.LOW
const LOWEST := S.Quality.LOWEST

var _own_path := ""
var _path := ""


func before_each() -> void:
	_own_path = S.settings_path
	_path = OS.get_temp_dir().path_join("filly_aq_%d.cfg" % randi())
	S.settings_path = _path
	S.new().save_to()
	_launch()


func after_each() -> void:
	S.settings_path = _own_path
	DirAccess.remove_absolute(_path)
	_launch()


## A new run of the game: the per-launch verdict starts over.
func _launch() -> Node:
	AQ._launch_counted = false
	AQ._launch_confirms = false
	var s := S.new()
	s.load_from()
	var aq: Node = AQ.new()
	aq.settings = s
	add_child_autofree(aq)
	return aq


## How much faster each preset is than High, where it is the graphics that are slow.
const HELPS := {HIGH: 1.0, MEDIUM: 1.2, LOW: 1.45, LOWEST: 1.7}


## `fps` on High. `helps` false: the processor or a cap holds it, and it is the same on every preset.
func _play(aq: Node, seconds: float, fps: float, helps := true) -> void:
	var t := 0.0
	while t < seconds:
		var d := 1.0 / minf(fps * (HELPS[aq.settings.quality] if helps else 1.0), 60.0)
		aq.sample(d, 40.0)
		t += d


func _saved() -> int:
	var s := S.new()
	s.load_from()
	return s.quality


func test_a_short_slow_spell_changes_nothing() -> void:
	var aq := _launch()
	_play(aq, 12.0 + 17.0, 15.0)
	_play(aq, 60.0, 60.0)
	assert_eq(aq.settings.quality, HIGH)


func test_freezes_in_good_play_change_nothing() -> void:
	var aq := _launch()
	for i in 60:
		_play(aq, 1.0, 60.0)
		aq.sample(0.5, 40.0)
	assert_eq(aq.settings.quality, HIGH)


func test_a_slow_run_is_helped_but_not_saved() -> void:
	var aq := _launch()
	_play(aq, 40.0, 22.0)
	assert_eq(aq.settings.quality, MEDIUM, "help within 40 s")
	aq.settings.save_to()
	assert_eq(_saved(), HIGH, "not while it is only being tried either")
	_play(aq, 40.0, 22.0)
	assert_eq(aq.settings.quality, LOW)
	_play(aq, 45.0, 22.0)
	assert_eq(aq.settings.quality, LOWEST)
	assert_eq(_saved(), HIGH, "the next launch opens at the full picture")
	aq.settings.music_volume = 0.1
	aq.settings.save_to()
	assert_eq(_saved(), HIGH, "saving another setting does not save the step")
	var draft: S = aq.settings.duplicate_settings()
	aq.settings.copy_from(draft)
	aq.settings.save_to()
	assert_eq(_saved(), HIGH, "nor does the settings menu's Apply")


func test_three_slow_launches_in_a_row_are_saved() -> void:
	for i in 2:
		_play(_launch(), 130.0, 22.0)
		assert_eq(_saved(), HIGH)
	_play(_launch(), 130.0, 22.0)
	assert_eq(_saved(), LOWEST, "a truly slow PC opens at what it settled on")


## 15 fps on High: two steps at the first look, and the second such launch is believed.
func test_a_very_slow_pc_goes_down_faster() -> void:
	var aq := _launch()
	_play(aq, 40.0, 15.0)
	assert_eq(aq.settings.quality, LOW, "within 40 s")
	_play(aq, 50.0, 15.0)
	assert_eq(aq.settings.quality, LOWEST, "within 90 s")
	assert_eq(_saved(), HIGH)
	_play(_launch(), 90.0, 15.0)
	assert_eq(_saved(), LOWEST)


class Hud:
	extends Node
	var said: Array[String] = []
	func toast(t: String) -> void: said.append(t)


func test_she_is_told_in_a_few_words() -> void:
	var ranch := Node.new()
	add_child_autofree(ranch)
	var hud := Hud.new()
	hud.name = "HUD"
	ranch.add_child(hud)
	var aq := _launch()
	aq.reparent(ranch)
	_play(aq, 40.0, 30.0)
	assert_eq(hud.said.size(), 0, "not before it has helped")
	_play(aq, 20.0, 30.0)
	assert_eq(hud.said, ["Graphics set to Medium for a smoother game. Change it in Settings."] as Array[String])
	assert_true(aq.settings.quality_told, "and not again at the next start")


func test_a_good_launch_clears_the_count() -> void:
	for i in 2:
		_play(_launch(), 90.0, 30.0)
	_play(_launch(), 150.0, 60.0)
	for i in 2:
		_play(_launch(), 90.0, 30.0)
	assert_eq(_saved(), HIGH)


func test_two_ranches_in_one_run_count_once() -> void:
	for i in 4:
		var aq := _launch() if i == 0 else null
		if aq == null:
			aq = AQ.new()
			aq.settings = S.new()
			aq.settings.load_from()
			add_child_autofree(aq)
		_play(aq, 90.0, 30.0)
	assert_eq(_saved(), HIGH)


func _old_file(quality: int, auto: Variant) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value(S.SECTION, "quality", quality)
	if auto != null:
		cfg.set_value(S.SECTION, "quality_auto", auto)
	cfg.save(_path)


func test_a_v015_step_down_is_undone_once() -> void:
	_old_file(LOW, true)
	var s := S.new()
	s.load_from()
	assert_eq(s.quality, HIGH, "the picture comes back")
	s.save_to()
	for i in 3:
		_play(_launch(), 80.0, 30.0)
	assert_lt(_saved(), HIGH, "and once only")


func test_a_preset_she_chose_is_never_touched() -> void:
	_old_file(LOW, false)
	assert_eq(_saved(), LOW)
	_old_file(MEDIUM, null)
	var s := S.new()
	s.load_from()
	assert_eq(s.quality, MEDIUM, "a file from before the game picked presets")
	assert_false(s.quality_auto)
	_old_file(HIGH, false)
	var aq := _launch()
	for i in 1200:
		aq._process(1.0 / 15.0)
	assert_eq(aq.settings.quality, HIGH, "hers, however slow")


## Held at 30 by the processor, or by a cap in the card's own driver: it is no faster on Lowest, so she keeps her picture.
func test_what_does_not_help_is_taken_back() -> void:
	var aq := _launch()
	_play(aq, 40.0, 30.0, false)
	assert_eq(aq.settings.quality, MEDIUM, "tried")
	_play(aq, 400.0, 30.0, false)
	assert_eq(aq.settings.quality, HIGH, "and back, and not tried again this run")
	assert_eq(aq.settings.quality_dip, 0)
	assert_eq(aq.settings.slow_starts, 0, "it says nothing about the card")
	for i in 4:
		_play(_launch(), 200.0, 15.0, false)
	assert_eq(_saved(), HIGH, "however many runs")


## One bad spell (a download, a cold start) and then as fast as it goes.
func test_a_bad_spell_is_not_for_good() -> void:
	var aq := _launch()
	_play(aq, 50.0, 30.0)
	assert_eq(aq.settings.quality, MEDIUM)
	_play(aq, 170.0, 60.0)
	assert_eq(aq.settings.quality, MEDIUM, "not at once")
	_play(aq, 40.0, 60.0)
	assert_eq(aq.settings.quality, HIGH, "up again")
	assert_eq(aq.settings.quality_dip, 0)


func test_up_only_once_and_down_again_when_it_is_too_much() -> void:
	var cfg := S.new()
	cfg.quality = LOWEST
	cfg.save_to()
	var aq := _launch()
	_play(aq, 205.0, 36.0)
	assert_eq(aq.settings.quality, LOW, "one step is tried")
	_play(aq, 15.0, 36.0)
	assert_eq(aq.settings.quality, LOWEST, "52 is not 60")
	var most := LOWEST
	for i in 60:
		_play(aq, 10.0, 36.0)
		most = maxi(most, aq.settings.quality)
	assert_eq(most, LOWEST, "once a run")
	# A PC that can: a step higher every run, and it is saved.
	_play(_launch(), 230.0, 60.0)
	assert_eq(_saved(), LOW)


func test_never_above_what_the_card_is_for() -> void:
	var cfg := S.new()
	cfg.quality = LOW
	cfg.save_to()
	var aq := _launch()
	aq.ceiling = LOW
	_play(aq, 600.0, 60.0)
	assert_eq(aq.settings.quality, LOW)


func test_her_own_pick_ends_a_try() -> void:
	var aq := _launch()
	_play(aq, 40.0, 30.0)
	assert_eq(aq.settings.quality, MEDIUM)
	aq.settings.quality = LOW
	aq.settings.quality_auto = false
	_play(aq, 30.0, 30.0, false)
	assert_eq(aq.settings.quality, LOW)
	for i in 1200:
		aq._process(1.0 / 60.0)
	assert_eq(aq.settings.quality, LOW)
