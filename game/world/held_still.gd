extends RefCounted
## THE GAME HOLDS STILL UNDER THE MENU. A loop that waits for the next picture, or a plain timer, goes on while the tree is
## paused, and hears the menu's keys as its own: Down in the menu was "walk away" from the hats, and the bell of the duel rang under
## it (a reviewer's find, 2026-12-31). So: `await HeldStill.frame(self)`, `await HeldStill.secs(self, s)`.


## The next picture in which the game goes on. True if a pause lay between: what was held down then is not held any more.
static func frame(n: Node) -> bool:
	var tree := n.get_tree()
	await tree.process_frame
	var was := false
	while tree.paused:
		was = true
		while tree.paused:
			await tree.process_frame
		# (The press that closed the menu is over by the one after.)
		await tree.process_frame
	return was


static func secs(n: Node, s: float) -> void:
	await n.get_tree().create_timer(s, false).timeout


## WALKED AWAY FROM IT: a step back, or the menu's Unstuck (ranch.gd unstick). A game that holds her still until she wins it or steps back
## said nowhere that she could, and Unstuck told her "Back on solid ground" and left her held (the soak in Appleloosa, 2027-01-02).
static var _let_go_until := 0


static func let_go() -> void:
	_let_go_until = Time.get_ticks_msec() + 2000


static func walked_away() -> bool:
	if Time.get_ticks_msec() < _let_go_until:
		_let_go_until = 0
		return true
	return Input.is_action_just_pressed(&"move_back")
