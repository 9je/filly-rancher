extends GutTest
## THE UPDATER IS THE FIRST AUTOLOAD, ALWAYS (systems/updater.gd): it mounts the patch over the installed base, and every script
## an autoload above it loads comes from the base for good, the old one, with all it preloads. (2026-12-31: a log of errors wanted
## to be first, and would have loaded a hundred.)


static func first(text: String) -> String:
	var cfg := ConfigFile.new()
	return cfg.get_section_keys("autoload")[0] if cfg.parse(text) == OK and cfg.has_section("autoload") else ""


func test_the_updater_is_first() -> void:
	assert_eq(first(FileAccess.get_file_as_string("res://project.godot")), "Updater")


func test_it_would_be_seen() -> void:
	assert_eq(first("[autoload]\n\nFriendLog=\"*res://systems/friend_log.gd\"\nUpdater=\"*res://systems/updater.gd\"\n"), "FriendLog")


func test_the_updater_loads_nothing_of_ours() -> void:
	var text := FileAccess.get_file_as_string("res://systems/updater.gd")
	assert_false(text.contains("preload("), "what it preloads is the base's too")
