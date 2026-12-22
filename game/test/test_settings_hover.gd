extends GutTest
## N7 (playtest 2026-12-21): "settings menu is also buggy and flickery selecting settings".
## The pointer crossing the menu, the wheel, and the keyboard with the pointer lying still.

const MenuScene := preload("res://ui/settings_menu.tscn")

var _menu: SettingsMenu
var _view: SubViewport


func before_each() -> void:
	_view = SubViewport.new()
	_view.size = Vector2i(1920, 1080)
	_view.gui_embed_subwindows = true
	add_child_autofree(_view)
	_menu = MenuScene.instantiate()
	_view.add_child(_menu)
	_menu.open(Settings.new())
	await wait_process_frames(4)


func _move(at: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	e.global_position = at
	e.relative = Vector2(3, 3)
	_view.push_input(e, true)
	await wait_process_frames(2)


func _centre(c: Control) -> Vector2:
	return c.get_global_rect().get_center()


func _focused() -> Control:
	return _view.gui_get_focus_owner()


func test_the_pointer_crossing_a_tab_does_not_turn_the_page() -> void:
	await _move(_centre(_menu._tab_buttons[2]))
	assert_eq(_menu.current_tab(), 0, "a tab turns on a click, not on the way past")
	_menu._tab_buttons[2].pressed.emit()
	assert_eq(_menu.current_tab(), 2)


func test_the_panel_never_moves_whatever_row_is_explained() -> void:
	var panel := _menu.find_child("Panel", true, false) as Control
	for tab in 4:
		_menu._show_tab(tab, false)
		await wait_process_frames(2)
		var first := panel.get_global_rect()
		for row in _menu._page_rows(tab):
			row.grab_focus()
			await wait_process_frames(2)
			assert_eq(panel.get_global_rect(), first, "tab %d, %s" % [tab, row.key])


func test_the_card_beside_the_rows_keeps_its_width() -> void:
	var widths := {}
	for tab in 4:
		_menu._show_tab(tab, false)
		await wait_process_frames(2)
		for row in _menu._page_rows(tab):
			row.grab_focus()
			await wait_process_frames(2)
			widths[int(row.size.x)] = String(row.key)
		assert_eq(widths.size(), 1, "rows change width on tab %d: %s" % [tab, str(widths)])
		widths.clear()


func test_the_pointer_picks_a_row_without_scrolling_the_page_under_it() -> void:
	_menu._show_tab(2, false)
	await wait_process_frames(3)
	# A row half cut by the bottom of the page: pointing at it must not drag the page.
	var view := _menu._scroll.get_global_rect()
	var cut: Control = null
	for row in _menu._page_rows(2):
		var r := row.get_global_rect()
		if r.position.y < view.end.y - 8.0 and r.end.y > view.end.y + 2.0:
			cut = row
	if cut == null:
		_menu._scroll.scroll_vertical = 30
		await wait_process_frames(2)
		for row in _menu._page_rows(2):
			var r := row.get_global_rect()
			if r.position.y < view.end.y - 8.0 and r.end.y > view.end.y + 2.0:
				cut = row
	assert_not_null(cut)
	var before := _menu._scroll.scroll_vertical
	await _move(Vector2(view.position.x + 60.0, view.end.y - 4.0))
	assert_eq(_focused(), cut)
	assert_eq(_menu._scroll.scroll_vertical, before, "the page jumped under the pointer")


func test_the_keyboard_keeps_its_row_with_the_pointer_lying_on_the_page() -> void:
	_menu._show_tab(2, false)
	await wait_process_frames(3)
	var rows := _menu._page_rows(2)
	await _move(_centre(rows[2]))
	assert_eq(_focused(), rows[2])
	# Down the column by keyboard: the page scrolls under the still pointer.
	for i in range(3, rows.size()):
		var k := InputEventKey.new()
		k.keycode = KEY_DOWN
		k.physical_keycode = KEY_DOWN
		k.pressed = true
		_view.push_input(k, true)
		await wait_process_frames(3)
		assert_eq(_focused(), rows[i], "row %d" % i)
	# The pointer moves again: it has the say again.
	await _move(_menu._scroll.get_global_rect().get_center())
	assert_true(_focused() is Button and _focused().get_global_rect().has_point(
		_menu._scroll.get_global_rect().get_center()), "the row under the pointer")
