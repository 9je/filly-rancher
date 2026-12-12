extends GutTest
## ANY COLOUR (character customization 2026-12-11): a custom colour per slot, saved as hex,
## shown on her, cleared by picking a swatch; old saves keep their swatches.

const PlayerLookScript := preload("res://systems/player_look.gd")
const ScreenScene := preload("res://ui/creation_screen.tscn")


## The creator pauses the world when it opens; never leave the next test file paused
## (a paused tree hung the full suite at test_babble.gd's wait_seconds).
func after_each() -> void:
	get_tree().paused = false

func test_a_custom_colour_overrides_the_swatch_and_survives_a_save() -> void:
	var look: PlayerLook = PlayerLookScript.default_look()
	var palette := StockPalette.load_player()
	look.set_custom(&"coat", Color(0.2, 0.75, 0.55))
	look.set_custom(&"tail", Color(0.9, 0.1, 0.4))
	assert_eq(look.to_pony_look(palette).coat.to_html(false), Color(0.2, 0.75, 0.55).to_html(false))
	var back: PlayerLook = PlayerLookScript.from_dict(look.to_dict())
	assert_eq(back.colour_of(&"coat", palette).to_html(false), "33bf8c")
	assert_eq(back.colour_of(&"tail", palette).to_html(false), Color(0.9, 0.1, 0.4).to_html(false))
	assert_false(back.has_custom(&"mane"), "slots she left alone stay on their swatch")
	assert_eq(back.colour_of(&"mane", palette), palette.mane_at(back.mane))


func test_an_old_save_without_custom_colours_loads_its_swatches() -> void:
	var palette := StockPalette.load_player()
	var d := PlayerLookScript.default_look().to_dict()
	d.erase("custom")
	var look: PlayerLook = PlayerLookScript.from_dict(d)
	assert_true(look.custom.is_empty())
	assert_eq(look.to_pony_look(palette).coat, palette.coat_at(look.coat))


func test_a_bad_hex_or_unknown_slot_is_ignored() -> void:
	var d := PlayerLookScript.default_look().to_dict()
	d["custom"] = {"coat": "zzzzzz", "wings": "ff0000", "eyes": "00ff00"}
	var look: PlayerLook = PlayerLookScript.from_dict(d)
	assert_false(look.has_custom(&"coat"))
	assert_false(look.custom.has(&"wings"))
	assert_true(look.has_custom(&"eyes"))


func test_tail_and_second_mane_follow_a_custom_mane_when_unset() -> void:
	var look: PlayerLook = PlayerLookScript.default_look()
	look.set_custom(&"mane", Color(0.1, 0.2, 0.9))
	var l := look.to_pony_look(StockPalette.load_player())
	assert_eq(l.tail, l.mane)
	assert_eq(l.mane2, l.mane)


func test_the_creator_pot_sets_it_and_a_swatch_clears_it() -> void:
	var screen: Node = ScreenScene.instantiate()
	add_child_autofree(screen)
	await get_tree().process_frame
	screen.call("open", PlayerLookScript.default_look())
	await get_tree().process_frame
	for slot: StringName in PlayerLookScript.COLOUR_SLOTS:
		assert_not_null(screen.call("pot", slot), "a pot ends the %s row" % slot)
	screen.call("open_colour_picker", &"coat")
	await get_tree().process_frame
	assert_true(screen.call("colour_popover").call("is_open"))
	screen.call("set_custom_colour", &"coat", Color(0.2, 0.75, 0.55))
	var look: PlayerLook = screen.get("_look")
	assert_true(look.has_custom(&"coat"))
	assert_true(bool(screen.call("pot", &"coat").get("chosen")), "the pot wears the gold ring")
	screen.call("set_coat", 2)
	assert_false(look.has_custom(&"coat"), "a swatch takes over again")
	assert_false(bool(screen.call("pot", &"coat").get("chosen")))
	screen.call("colour_popover").call("close")
