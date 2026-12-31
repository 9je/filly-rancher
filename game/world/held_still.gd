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
