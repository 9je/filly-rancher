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
		return []
	var here := stands(game, you)
	var first := not game.has_meta(&"look_way")
	if first:
		# (You are half of this picture: solid. Its own way again after it, whether the game asked for all of it or not.)
		game.create_tween().tween_callback(game.set.bind(&"shot_fades", game.get(&"shot_fades"))).set_delay(secs)
	game.set(&"shot_fades", false)
	if first:
		var to := (thing - here) * Vector3(1, 0, 1)
		if to.length() < 0.5:
			var cam := game.get_viewport().get_camera_3d()
			to = -cam.global_basis.z * Vector3(1, 0, 1) if cam != null else Vector3.FORWARD
		game.set_meta(&"look_way", to.normalized())
		_pick_eye(game, here, thing, to.normalized())
	var at := _eye(you.global_position, thing, game.get_meta(&"look_way"), game.get_meta(&"look_eye"))
	return [at, you.global_position.lerp(thing, 0.55) + Vector3(0, 0.5, 0)]


## The same held still from the first moment, whoever runs where: `a` before the lens, `b` beyond it, both in it. (Following you it
## swung off after whatever was nearest by then: a rock and grass were all of Fluttershy's first picture.)
static func wide(game: Node3D, a: Vector3, b: Vector3, secs := HELD) -> Array:
	if a == Vector3.INF or b == Vector3.INF or float(game.get(&"play_t")) >= secs:
		return []
	if not game.has_meta(&"look_a"):
		var way := (b - a) * Vector3(1, 0, 1)
		way = way.normalized() if way.length() > 0.5 else Vector3.FORWARD
		game.set_meta(&"look_a", a)
		game.set_meta(&"look_b", b)
		game.set_meta(&"look_way", way)
		_pick_eye(game, a, b, way)
		game.create_tween().tween_callback(game.set.bind(&"shot_fades", game.get(&"shot_fades"))).set_delay(secs)
	game.set(&"shot_fades", false)
	var from: Vector3 = game.get_meta(&"look_a")
	var to: Vector3 = game.get_meta(&"look_b")
	var way_: Vector3 = game.get_meta(&"look_way")
	return [_eye(from, to, way_, game.get_meta(&"look_eye")) + Vector3(0, 1.2, 0) - way_ * 1.5, from.lerp(to, 0.5) + Vector3(0, 0.5, 0)]


## The side, and the height, from which nothing stands before the two of you, nor she before the lens. (Chosen here: left to
## _clear_shot() it went in close, and a rock was all there was.)
static func _pick_eye(game: Node3D, here: Vector3, thing: Vector3, way: Vector3) -> void:
	var pony: Node3D = game.get(&"pony")
	var most := -INF
	for up: float in [0.0, 1.6, 3.6]:
		for side: float in [1.0, -1.0]:
			var eye := _eye(here, thing, way, Vector2(side, up))
			var good := -0.25 * up
			if pony != null:
				var her := pony.global_position
				for p: Vector3 in [here, thing]:
					var on := Geometry2D.get_closest_point_to_segment(Vector2(her.x, her.z), Vector2(eye.x, eye.z), Vector2(p.x, p.z))
					good -= 1.0 if on.distance_to(Vector2(her.x, her.z)) < 0.9 and flat_far(her, thing) > 1.0 else 0.0
			for p: Vector3 in [here.lerp(thing, 0.55) + Vector3(0, 0.5, 0), here + Vector3(0, 1.0, 0), thing + Vector3(0, 0.8, 0)]:
				good -= 0.0 if bool(game.call("_sees", eye, p)) else 2.0
			# (And your own pony, if you are not one of the two: Caramel's hens were in the picture and you were up a tree.)
			var you: Node3D = game.get(&"player")
			if you != null and flat_far(you.global_position, here) > 1.5:
				good -= 0.0 if bool(game.call("_sees", eye, you.global_position + Vector3(0, 0.8, 0))) else 1.0
			if good > most:
				most = good
				game.set_meta(&"look_eye", Vector2(side, up))
			if good >= 0.0:
				return


static func flat_far(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


static func _eye(you: Vector3, thing: Vector3, way: Vector3, from: Vector2) -> Vector3:
	var far := Vector2(thing.x - you.x, thing.z - you.z).length()
	return you - way * (4.2 + 0.3 * far) + way.cross(Vector3.UP) * from.x * 2.6 + Vector3(0, 3.0 + 0.12 * far + from.y, 0)


## For show_from(): one place for all of her show, far and high enough that she never walks into it, with `mid` in plain sight and you
## out of the way. (Flitter flies round the pool: three rounds of strangers saw the inside of her head.) INF: the usual one.
static func over(game: Node3D, mid: Vector3, far: float, up: float) -> Vector3:
	if game.has_meta(&"look_over"):
		return game.get_meta(&"look_over")
	var you: Node3D = game.get(&"player")
	var way := (you.global_position - mid) * Vector3(1, 0, 1)
	way = way.normalized() if way.length() > 0.5 else Vector3.BACK
	var best := Vector3.INF
	for more: float in [0.0, 2.0]:
		for turn: float in [0.5, -0.5, 0.9, -0.9, 1.4, -1.4, 2.0, -2.0, 2.7, -2.7]:
			var at := mid + way.rotated(Vector3.UP, turn) * far + Vector3(0, up + more, 0)
			if best == Vector3.INF and flat_far(at, you.global_position) > 3.0 and bool(game.call("_sees", at, mid)) and not bool(game.call("_in_wall", at)):
				best = at
	game.set_meta(&"look_over", best)
	return best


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


## A SOLID THING SET DOWN OVER YOU lets you out first, and then it is solid. It pushed you out by the shortest way, and that could be down:
## the ground holds from above only, so you fell for ever (Rainbow Dash's tents as you ran by, 2026-12-31). Say it of the
## body as soon as it is made. (`body`: a box, as char_game.gd solid() makes it.)
static func give_way(game: Node3D, body: StaticBody3D) -> void:
	if not is_instance_valid(body) or not _in_it(game, body):
		return
	var layer := body.collision_layer
	body.collision_layer = 0
	var tw := body.create_tween().set_loops().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_interval(0.05)
	tw.tween_callback(func() -> void:
		if not _in_it(game, body):
			body.collision_layer = layer
			tw.kill())


## Any shape, by the box round it.
static func _in_it(game: Node3D, body: StaticBody3D) -> bool:
	var you := game.get(&"player") as Node3D if is_instance_valid(game) else null
	if you == null or not you.is_inside_tree() or not body.is_inside_tree():
		return false
	for n: Node in body.get_children():
		var cs := n as CollisionShape3D
		if cs == null or cs.shape == null:
			continue
		var half := Vector3.ZERO
		if cs.shape is BoxShape3D:
			half = (cs.shape as BoxShape3D).size * 0.5
		elif cs.shape is CylinderShape3D:
			var c := cs.shape as CylinderShape3D
			half = Vector3(c.radius, c.height * 0.5, c.radius)
		elif cs.shape is SphereShape3D:
			half = Vector3.ONE * (cs.shape as SphereShape3D).radius
		else:
			continue
		var at := cs.global_transform.affine_inverse() * (you.global_position + Vector3(0, 0.65, 0))
		# (Your own half width, and a step of a run.)
		if absf(at.x) < half.x + 0.6 and absf(at.z) < half.z + 0.6 and absf(at.y) < half.y + 0.75:
			return true
	return false