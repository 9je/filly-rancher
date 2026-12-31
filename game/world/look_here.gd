extends RefCounted
## YOUR TURN, AND THE THING IT IS ABOUT IS IN THE PICTURE (owner 2026-12-31: "Unclear what to do or how things work"; strangers shown the
## first moment of each game: what there was to act on stood behind them, off the edge or behind their own pony). The view is turned to
## it once, as your turn begins, beside you and not behind you; the moment you turn it yourself it is yours (CameraRig.glance()).

const SECS := 1.5


static func at(game: Node3D, point: Vector3) -> void:
	var you: Node3D = game.get(&"player")
	if point == Vector3.INF or you == null or not game.is_inside_tree():
		return
	var rig: Object = game.call("_find_rig")
	if rig == null or not rig.has_method("glance") or Vector2(point.x - you.global_position.x, point.z - you.global_position.z).length() < 0.8:
		return
	# (A hair aside: with none at all the camera stops as soon as it is just in the picture, which is where your own back is.)
	rig.call("glance", game.call("_beside_you", point), SECS, 0.001)
