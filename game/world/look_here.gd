extends RefCounted
## YOUR TURN, AND THE THING IT IS ABOUT IS IN THE PICTURE (owner 2026-12-31: "Unclear what to do or how things work"; strangers shown the
## first moment of each game: what there was to act on stood behind them, off the edge or behind their own pony). The view is turned to
## it once, as your turn begins, beside you and not behind you; the moment you turn it yourself it is yours (CameraRig.glance()).

const SECS := 1.5
## The least way off it is taken to be.
const FAR := 8.0
## How long the first picture of your turn is held.
const HELD := 2.6


static func at(game: Node3D, point: Vector3) -> void:
	var you: Node3D = game.get(&"player")
	if point == Vector3.INF or you == null or not game.is_inside_tree():
		return
	var here := stands(game, you)
	var rig: Object = game.call("_find_rig")
	if rig == null or not rig.has_method("glance") or Vector2(point.x - here.x, point.z - here.z).length() < 0.8:
		return
	# Round to it, not down on it: a thing at your hooves had the lens straight over your head, and everything else was off the picture.
	var to: Vector3 = game.call("_beside_you", point) - you.global_position
	if here != you.global_position:
		to = point - here
	var up := to.y
	to.y = 0.0
	var far := maxf(to.length(), FAR)
	# (A hair aside: with none at all the camera stops as soon as it is just in the picture, which is where your own back is.)
	rig.call("glance", here + to.normalized() * far + Vector3(0, maxf(up, 0.6), 0), SECS, 0.001)


## Where you are, or are about to land (stand()).
static func stands(game: Node3D, you: Node3D) -> Vector3:
	return game.get_meta(&"look_spot") if game.has_meta(&"look_spot") else you.global_position


## The first picture of your turn, for play_shot(): you and `thing` side by side in it, from behind you and a little up. [] once it has
## been held, and your own camera is already round to it. (Strangers' second round, 2026-12-31: your own back hid it, or it was off the edge.)
static func opening(game: Node3D, thing: Vector3, secs := HELD) -> Array:
	var you: Node3D = game.get(&"player")
	if thing == Vector3.INF or you == null or float(game.get(&"play_t")) >= secs:
		if game.has_meta(&"look_fades"):
			game.set(&"shot_fades", game.get_meta(&"look_fades"))
			game.remove_meta(&"look_fades")
		return []
	var here := stands(game, you)
	if not game.has_meta(&"look_fades"):
		game.set_meta(&"look_fades", game.get(&"shot_fades"))
		game.set(&"shot_fades", false)
		var to := (thing - here) * Vector3(1, 0, 1)
		if to.length() < 0.5:
			var cam := game.get_viewport().get_camera_3d()
			to = -cam.global_basis.z * Vector3(1, 0, 1) if cam != null else Vector3.FORWARD
		game.set_meta(&"look_way", to.normalized())
		# From the side where she is not before the lens.
		var pony: Node3D = game.get(&"pony")
		var most := -INF
		for s: float in [1.0, -1.0]:
			var eye := _eye(here, thing, to.normalized(), s)
			var room := 9.0
			if pony != null:
				for p: Vector3 in [here, thing]:
					var her := pony.global_position
					room = minf(room, Geometry3D.get_closest_point_to_segment(her, eye * Vector3(1, 0, 1) + Vector3(0, her.y, 0), p * Vector3(1, 0, 1) + Vector3(0, her.y, 0)).distance_to(her))
			if not bool(game.call("_lens_room", eye, thing + Vector3(0, 0.8, 0))):
				room -= 5.0
			if room > most + 0.3:
				most = room
				game.set_meta(&"look_side", s)
	var at := _eye(you.global_position, thing, game.get_meta(&"look_way"), game.get_meta(&"look_side"))
	return [at, you.global_position.lerp(thing, 0.55) + Vector3(0, 0.5, 0)]


static func _eye(you: Vector3, thing: Vector3, way: Vector3, side: float) -> Vector3:
	var far := Vector2(thing.x - you.x, thing.z - you.z).length()
	return you - way * (4.2 + 0.3 * far) + way.cross(Vector3.UP) * side * 2.6 + Vector3(0, 3.0 + 0.12 * far, 0)


## You begin where the thing can be done: clear of what she has set out, with it before you. A hop there, and only if you are not
## well placed already (the caller asks).
static func stand(game: Node3D, spot: Vector3, to: Vector3) -> void:
	var you: Node3D = game.get(&"player")
	if you == null or not game.is_inside_tree():
		return
	game.set_meta(&"look_spot", spot)
	var from := you.global_position
	var way := (to - spot) * Vector3(1, 0, 1)
	if you.has_method("face") and way.length() > 0.1:
		you.call("face", atan2(-way.x, -way.z))
	var hop := func(k: float) -> void:
		you.global_position = from.lerp(spot, k) + Vector3(0, 0.05 + 3.2 * k * (1.0 - k), 0)
		if you is CharacterBody3D:
			(you as CharacterBody3D).velocity = Vector3.ZERO
	var tw := game.create_tween()
	tw.tween_method(hop, 0.0, 1.0, 0.4)
	tw.tween_callback(game.remove_meta.bind(&"look_spot"))
