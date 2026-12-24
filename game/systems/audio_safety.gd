extends Node
## Autoload (see game/project.godot's [autoload] block). Backstop, not the primary
## defence -- every known non-interactive invocation site (tools/run_tests.sh,
## tools/run_windows_build.sh, .github/workflows/smoke_run.sh, and the gate commands
## documented in docs/pipeline.md/docs/ci.md/docs/windows-testing.md) already passes
## `--audio-driver Dummy` itself. This exists for the case those scripts were built to
## guard against but cannot themselves prevent: a future ad-hoc invocation (someone
## hand-typing one of the `xvfb-run`/`proton run` recipes documented in this project's
## own scene-script headers -- see game/world/ranch.gd, game/scenes/test/capture_test.gd,
## wild_ponies.gd, camera_test.gd, terrain_probe.gd) that forgets the flag. Those
## recipes are windowed/offscreen runs (NOT --headless, which would render nothing), so
## Godot's own `--headless` -> dummy-audio-driver mapping does not apply to them, and
## without this they would open a real audio device by default.
##
## MUST run before anything else's _ready() can call AudioStreamPlayer.play() (the
## capture voice line, game/actors/player/magic_beam.gd, is the concrete incident this
## was written for) -- autoloads initialise before the main/current scene, so declaring
## this first in [autoload] is enough; no ordering trick beyond that is needed.
##
## Trigger condition mirrors this codebase's own existing "is this an automated run"
## test (see game/world/ranch.gd's DisplayServer.get_name() == "headless" /
## _screenshot_dir checks): headless already implies a Dummy audio driver by itself
## (redundant here, kept for defence in depth against that mapping ever changing), and
## every offscreen/windowed automated capture in this project is driven by a
## `--screenshot...` user arg (`--screenshot-dir=` in most scenes, `--screenshot=` in
## terrain_probe.gd) -- never present in genuine interactive play, so it is the one
## signal common to all of them and safe to key off.
## (The first autoload an update can change: what an update can't carry by itself is seen to here.)
const BootSettings := preload("res://systems/boot_settings.gd")


func _init() -> void:
	BootSettings.add_globals()


func _ready() -> void:
	get_tree().process_frame.connect(_let_the_mixer_finish)
	BootSettings.check(get_tree())
	var automated := DisplayServer.get_name() == "headless"
	if not automated:
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--screenshot"):
				automated = true
				break
	if not automated:
		return
	var master := AudioServer.get_bus_index("Master")
	if master >= 0:
		AudioServer.set_bus_mute(master, true)


## THE CRASH ON THE SOUND THREAD (signal 11, 2026-12-24). In Godot 4.7.2, giving a playing sound a new volume,
## bus or (in 3D) place retires its old bus details, and AudioServer.update() frees them on the main thread one
## frame later without asking whether the mixer is still copying them. If the PC takes the mixer off the CPU for
## that one frame, it reads freed memory. The mixer works with the driver locked, so taking that lock once a
## frame waits out any mix that saw the old details, before they are freed. It must run every frame, paused or
## not, which is why it hangs on the tree's own signal and not on a _process.
func _let_the_mixer_finish() -> void:
	AudioServer.lock()
	AudioServer.unlock()
