extends GutTest
## P3 (owner, 2026-12-24): "Changing cost color in hex editor is laggy". What one step of a drag costs, for each pot,
## and what comes when the color is left alone.

const CreationScreenScene := preload("res://ui/creation_screen.tscn")
const PlayerLookScript := preload("res://systems/player_look.gd")
const StyleIconTintScript := preload("res://ui/style_icon_tint.gd")

var _was := false


## As in the game with a screen: the cards are painted on workers. Headless they are painted here (1.9 s), which is not
## what a player gets.
func before_each() -> void:
	_was = StyleIconTintScript.threaded
	StyleIconTintScript.threaded = true


func after_each() -> void:
	get_tree().paused = false
	StyleIconTintScript.drain()
	StyleIconTintScript.threaded = _was


func test_a_dragged_color_is_cheap_and_so_is_its_rest() -> void:
	var screen: Node = CreationScreenScene.instantiate()
	add_child_autofree(screen)
	screen.open(PlayerLookScript.default_look())
	for i in 30:
		await get_tree().process_frame
	screen.set_process(false)
	for slot: StringName in screen.get("_pots").keys():
		if slot == &"ink":
			continue
		var worst := 0.0
		var sum := 0.0
		for i in 20:
			var t := Time.get_ticks_usec()
			screen.set_custom_colour(slot, Color.from_hsv(i / 20.0, 0.6, 0.8))
			screen._settle_color(0.0)
			var ms := (Time.get_ticks_usec() - t) / 1000.0
			sum += ms
			worst = maxf(worst, ms)
			await get_tree().process_frame
		var t2 := Time.get_ticks_usec()
		screen._settle_color(1.0)
		var rest := (Time.get_ticks_usec() - t2) / 1000.0
		gut.p("DRAG %s: middle %.1f ms, worst %.1f, then the rest %.1f" % [slot, sum / 20.0, worst, rest])
		var after := 0.0
		var last := Time.get_ticks_usec()
		while not (screen.get("_cards_due") as Array).is_empty():
			screen._color_cards_due()
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			after = maxf(after, (now - last) / 1000.0)
			last = now
		gut.p("  and the longest frame while the workers paint: %.1f" % after)
		assert_lt(sum / 20.0, 8.0, "%s: a step of the drag" % slot)
		assert_lt(rest, 60.0, "%s: the moment she lets go" % slot)
	# What made it slow, whatever else the PC is doing: the disk is not asked again for cards that are there.
	var there: Dictionary = screen.get_script().get("_there")
	assert_gt(there.size(), 80, "every card's file is known after the first time")
	StyleIconTintScript.drain()
	var look: PlayerLook = screen.look()
	var grid: SwatchGrid = screen.get("_mane_style_grid")
	assert_eq(grid.cell(0).icon, StyleIconTintScript.tinted(load("res://%s" % grid.get_meta(&"cards")[0].trim_prefix("res://")),
		look.colour_of(&"coat", screen.get("_palette")), look.colour_of(&"mane", screen.get("_palette")), "styles"),
		"and the cards wear her last colors")
