extends GutTest
## An update can't change project.godot's startup settings: systems/boot_settings.gd saves them beside the game.
const Boot := preload("res://systems/boot_settings.gd")
## What the installed game (the base, v0.1.3) has in its own project.godot. Changes only with a new installer.
const BASE: Array[String] = ["snow_on", "color_gone", "see_through", "dread", "night_glow", "wet", "shade_air"]


func test_it_saves_the_setting_once_and_keeps_what_is_there() -> void:
	var dir := OS.get_user_data_dir().path_join("boot_settings_%d" % Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(dir)
	var c := ConfigFile.new()
	c.set_value("display", "window/size/mode", 3)
	c.save(dir.path_join("override.cfg"))
	assert_true(Boot.save_buffer(dir), "saved: the game starts again")
	assert_false(Boot.save_buffer(dir), "there already: it does not")
	var got := ConfigFile.new()
	assert_eq(got.load(dir.path_join("override.cfg")), OK)
	assert_eq(got.get_value("rendering", "limits/global_shader_variables/buffer_size"), Boot.BUFFER_WANT)
	assert_eq(got.get_value("display", "window/size/mode"), 3)


func test_every_shader_global_and_the_buffer_match_the_project() -> void:
	assert_eq(int(ProjectSettings.get_setting(Boot.BUFFER)), Boot.BUFFER_WANT)
	for n: StringName in Boot.GLOBALS:
		assert_true(ProjectSettings.has_setting("shader_globals/%s" % n), "%s is in project.godot" % n)


## One that is only in project.godot works here and is missing for everypony who clicked Update.
func test_a_shader_global_newer_than_the_installer_is_registered_by_hand() -> void:
	var seen := 0
	for p: Dictionary in ProjectSettings.get_property_list():
		var n := String(p.name)
		if n.begins_with("shader_globals/"):
			seen += 1
			n = n.trim_prefix("shader_globals/")
			assert_true(n in BASE or Boot.GLOBALS.has(StringName(n)), "%s: add it to boot_settings.gd GLOBALS" % n)
	assert_gt(seen, 6)


func test_a_folder_it_may_not_write_is_left_alone() -> void:
	assert_false(Boot.save_buffer("/proc/nowhere"))
