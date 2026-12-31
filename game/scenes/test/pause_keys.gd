extends RefCounted
## Esc, three seconds of a player's keys in the menu, Esc: with real key events (pause_play.gd, pause_cloud.gd).
const KEYS: Array[Key] = [KEY_DOWN, KEY_S, KEY_E, KEY_UP, KEY_A, KEY_D, KEY_E, KEY_DOWN, KEY_S, KEY_LEFT, KEY_RIGHT]


static func key(k: Key, on: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = on
	Input.parse_input_event(e)


static func tap(tree: SceneTree, k: Key) -> void:
	key(k, true)
	for i in 4:
		await tree.process_frame
	key(k, false)
	for i in 3:
		await tree.process_frame


## False if the menu never held the game still, or did not let it go again.
## `film`: Esc is the film's own there, so the tree is stopped by hand (as a lost window or a pad does it), with the same keys.
static func menu(tree: SceneTree, secs := 3.0, film := false) -> bool:
	if film:
		tree.paused = true
	else:
		await tap(tree, KEY_ESCAPE)
	var held := tree.paused
	var n := 0
	while n * 7 < secs * 60.0:
		await tap(tree, KEYS[n % KEYS.size()])
		n += 1
	held = held and tree.paused
	if film:
		tree.paused = false
		await tree.process_frame
	else:
		await tap(tree, KEY_ESCAPE)
	return held and not tree.paused
