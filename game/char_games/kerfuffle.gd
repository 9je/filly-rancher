extends "res://char_games/char_game.gd"
## KIT SMOKE (temporary, kerfuffle is cut): she waves, walk up, press E.
func demo(_d: float, _st: float) -> void:
	pony_act(&"rear")
func can_act() -> bool:
	return flat(player.global_position, pony.global_position) < 2.5
func act() -> void:
	win()
func step(_d: float, dist: float) -> void:
	if dist > 20.0:
		fail()
func bot(want_win: bool) -> Dictionary:
	if want_win:
		return {"to": pony.global_position, "act": can_act()}
	return {"to": pony.global_position + Vector3(0, 0, 40)}
