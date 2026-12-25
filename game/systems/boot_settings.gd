extends RefCounted
## STARTUP SETTINGS AN UPDATE CAN'T CARRY (2026-12-24). A patch pack is mounted once the game is up
## (systems/updater.gd), after the engine has read project.godot from the BASE install: anything added there
## since the base never reaches somepony who only clicked Update. What has to is done here instead, from the
## first patched autoload (systems/audio_safety.gd). At the next full installer (a new base) all of it is a no-op.
##
##   1. New shader globals are registered by hand.
##   2. A setting the renderer reads as it starts goes in override.cfg beside the game, which the engine reads
##      on every launch, and the game starts itself again, once.

const BUFFER := "rendering/limits/global_shader_variables/buffer_size"
const BUFFER_WANT := 262144
const GLOBALS := {&"color_from": [RenderingServer.GLOBAL_VAR_TYPE_VEC2, Vector2(-90, 0)],
	&"color_back": [RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4.ZERO],
	&"lens_door": [RenderingServer.GLOBAL_VAR_TYPE_VEC2, Vector2(0.35, 1.0)],
	&"line_ends": [RenderingServer.GLOBAL_VAR_TYPE_FLOAT, 4000.0]}
## On the second start's command line: never a third.
const AGAIN := "--settings-saved"


static func add_globals() -> void:
	# What the engine started with is the base's project.godot: not in there, not registered.
	for n: StringName in GLOBALS:
		if not ProjectSettings.has_setting("shader_globals/%s" % n):
			RenderingServer.global_shader_parameter_add(n, GLOBALS[n][0], GLOBALS[n][1])


## True when the game has to start again for it.
static func save_buffer(folder: String) -> bool:
	var file := folder.path_join("override.cfg")
	var c := ConfigFile.new()
	if FileAccess.file_exists(file) and c.load(file) != OK:
		return false
	var at := BUFFER.find("/")
	if int(c.get_value(BUFFER.left(at), BUFFER.substr(at + 1), 0)) >= BUFFER_WANT:
		return false
	c.set_value(BUFFER.left(at), BUFFER.substr(at + 1), BUFFER_WANT)
	return c.save(file) == OK


## From an autoload's _ready().
static func check(tree: SceneTree) -> void:
	var has := int(ProjectSettings.get_setting(BUFFER, 65536))
	print("SETTINGS instance room %d" % has)
	if has >= BUFFER_WANT or not OS.has_feature("template") or OS.get_cmdline_user_args().has(AGAIN):
		return
	if not save_buffer(OS.get_executable_path().get_base_dir()):
		print("SETTINGS could not be saved beside the game")
		return
	print("SETTINGS saved, starting again")
	var args := OS.get_cmdline_args()
	args.append("--")
	args.append_array(OS.get_cmdline_user_args())
	args.append(AGAIN)
	OS.set_restart_on_exit(true, args)
	tree.quit()
