extends "res://systems/watch/rule.gd"
## NOPONY FALLS THROUGH THE GROUND (a tent set down over her pushed her under it, 2026-12-31). Under the ground and falling as
## nothing lets her that has a floor. The game sets her down again (player.gd _fall_rescue): that hides it, this says it.

const UNDER := 3.0
const FAST := -15.0


func called() -> String:
	return "fall"


func look(_dt: float) -> void:
	if not is_instance_valid(player) or not player.is_inside_tree() or not Pony.ground_height.is_valid():
		return
	# (Down a gap that is there to be jumped, ghastly_gorge.gd: that place sets her up again itself.)
	if player.has_meta(&"meant_to_fall") and Engine.get_physics_frames() - int(player.get_meta(&"meant_to_fall")) < 10:
		return
	var p := player.global_position
	if player.velocity.y > FAST or p.y > float(Pony.ground_height.call(p.x, p.z)) - UNDER:
		return
	watch.bad(self, "you fell through the ground", p, {"vy": snappedf(player.velocity.y, 0.1)}, 0.0)
