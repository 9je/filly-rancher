extends GutTest
## The crash on the sound thread (systems/audio_safety.gd, _let_the_mixer_finish): every frame waits for a mix
## in progress before Godot frees the bus details that mix may still be reading. A thread holds the driver here
## the way the mixer does.

var _held := false
var _let_go := false


func after_each() -> void:
	get_tree().paused = false


func test_a_frame_waits_for_the_mix_in_progress() -> void:
	await _a_frame_waits()


func test_a_paused_frame_waits_too() -> void:
	get_tree().paused = true
	await _a_frame_waits()


func _a_frame_waits() -> void:
	_held = false
	_let_go = false
	await get_tree().process_frame
	var t := Thread.new()
	t.start(_hold)
	while not _held:
		OS.delay_usec(100)
	await get_tree().process_frame
	assert_true(_let_go, "the frame went on while a mix was still running")
	t.wait_to_finish()


func _hold() -> void:
	AudioServer.lock()
	_held = true
	OS.delay_msec(150)
	_let_go = true
	AudioServer.unlock()
