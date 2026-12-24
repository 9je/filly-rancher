extends GutTest
## An update can't change project.godot's startup settings: systems/boot_settings.gd saves them beside the game.
const Boot := preload("res://systems/boot_settings.gd")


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


func test_a_folder_it_may_not_write_is_left_alone() -> void:
	assert_false(Boot.save_buffer("/proc/nowhere"))
