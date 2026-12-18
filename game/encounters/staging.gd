class_name Staging
extends RefCounted
## ENCOUNTER BLOCKS (overnight 2026-12-15): the camera grammar Derpy's and Maud's proofs were
## built by hand, as reusable pieces, so a new pony's scene is data plus one or two gags of
## her own rather than every camera placed by eye.
##
## A Staging is one set: HER (`actor`, standing at `at`), YOU (the player, at `talk`) and THE
## LINE between you. Every camera comes from those two points, all on one side of the line
## (`cam_side`), so cuts never jump the axis. Each block returns a Cinematic shot dictionary;
## a scene lists blocks, adds its own `call`s for acting and sound, and plays them.
##
##   var st := Staging.make(ranch, player, &"fluttershy", spot, toward_you_dir)
##   var shots := [st.establish(5.0), st.close(4.0, "fluttershy/1", "Um... hi."), st.two_shot(3.0)]
##   await st.play(shots)
##
## The checks a take needs (cameras clear of props, hooves on land) are built in: play() hides
## whatever is between any camera and her, and every shot's camera is listed in cams().

var world: Node3D
var ranch: Node
var player: Node3D
var actor: StageActor
var cin: Cinematic
var ground: Callable
## Her spot, yours, the unit vector from her to you, and the camera side of the line.
var at: Vector3
var talk: Vector3
var to_you: Vector3
var cam_side: Vector3
## Every camera position a block has handed out, for the sight-line clear.
var _cams: Array[Vector3] = []
var _hidden: Array = []
## Hold-to-skip on (Cinematic's pill): the game turns it on for scenes it plays
## (actors/player/canon_scenes.gd, ranch.gd's Derpy opening); the test stage leaves it off.
static var skippable := false


## `at` is her spot; `you_dir` the way from her to where you stand; `gap` how far apart.
## `side_hint` picks which side of the line the cameras keep (toward it, if given).
static func make(ranch_: Node, player_: Node3D, pony_id: StringName, at_: Vector3, you_dir: Vector3,
		gap := 3.0, side_hint := Vector3.ZERO) -> Staging:
	var st := Staging.new()
	st.ranch = ranch_
	st.player = player_
	st.world = ranch_.get_tree().current_scene as Node3D
	var terrain: Object = ranch_.get("terrain")
	st.ground = func(x: float, z: float) -> float:
		return float(terrain.call("height_at", x, z)) if terrain != null else at_.y
	st.at = st.on_ground(at_)
	var d := you_dir
	d.y = 0.0
	st.to_you = d.normalized()
	st.talk = st.on_ground(st.at + st.to_you * gap)
	st.cam_side = Vector3(-st.to_you.z, 0.0, st.to_you.x)
	if side_hint != Vector3.ZERO and st.cam_side.dot(side_hint) < 0.0:
		st.cam_side = -st.cam_side
	st.actor = StageActor.spawn(st.world, pony_id, st.at)
	st.actor.face(st.talk)
	st.cin = Cinematic.shared(ranch_.get_tree())
	# On what a ray down actually hits, not 5 cm over the height function (owner, take 4,
	# Fluttershy: "player seems to be floating?"; physics does not settle them in a scene).
	player_.global_position = st.floor_at(st.talk)
	var pd := st.at - st.talk
	# Her body turns to face her; her own Visuals yaw (left over from walking up, in the game)
	# would add to it, and her drawn pose would lag at the walk-up spot: both reset.
	var vis := player_.get_node_or_null(^"Visuals") as Node3D
	if vis != null:
		vis.rotation.y = 0.0
	player_.rotation.y = atan2(-pd.x, -pd.z)
	if player_.has_method("reset_tick_blend"):
		player_.call("reset_tick_blend")
	return st


func on_ground(p: Vector3) -> Vector3:
	return Vector3(p.x, float(ground.call(p.x, p.z)), p.z)


## The ground a ray down hits at p (paths and pads sit above the terrain's own height),
## ignoring the player and the actor; the height function when nothing is hit.
func floor_at(p: Vector3) -> Vector3:
	var g := on_ground(p)
	var space := world.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(g + Vector3(0, 1.5, 0), g - Vector3(0, 1.0, 0))
	var ex: Array[RID] = []
	if player is CollisionObject3D:
		ex.append((player as CollisionObject3D).get_rid())
	q.exclude = ex
	var hit := space.intersect_ray(q)
	return hit.position if not hit.is_empty() else g


func _cam(p: Vector3) -> Vector3:
	_cams.append(p)
	return p


## Her face as it will be once she faces you (measured by turning her for a moment).
func face_toward_you() -> Vector3:
	var y0 := actor.rotation.y
	actor.face(talk)
	var fp := actor.face_point()
	actor.rotation.y = y0
	return fp


## WIDE: the place, both of you small in it, a slow push in. `dist` back, `height` up.
func establish(time: float, dist := 6.0, height := 1.5, fov := 42.0) -> Dictionary:
	var mid := at.lerp(talk, 0.4)
	return {"from": _cam(mid + cam_side * dist + Vector3(0, height, 0)),
		"to": _cam(mid + cam_side * (dist - 1.2) + Vector3(0, height - 0.15, 0)),
		"look": mid + Vector3(0, 0.75, 0), "time": time, "fov": fov, "ease": "linear"}


## HER CLOSE-UP: a three-quarter, `angle` degrees off her eye-line on the camera side, a hair
## below her eyes, her face on the far third so she looks into the open frame. Says `text`
## (take `line`) after `lead` seconds if given.
func close(time: float, line := "", text := "", lead := 0.8, angle := 40.0, dist := 2.4,
		fov := 30.0) -> Dictionary:
	var fp := face_toward_you()
	var toward := (to_you * cos(deg_to_rad(angle)) + cam_side * sin(deg_to_rad(angle))).normalized()
	var from := fp + toward * dist + Vector3(0, -0.05, 0)
	var fwd := (fp - from).normalized()
	var right := fwd.cross(Vector3.UP).normalized()
	var into := signf(to_you.dot(right))
	var shot := {"from": _cam(from), "ease": "hold", "look": fp + right * into * 0.24 + Vector3(0, -0.08, 0),
		"time": time, "fov": fov, "dof": "look"}
	if line != "" or text != "":
		shot["call"] = say_after(lead, line, text)
	return shot


## OVER YOUR SHOULDER onto her: your shoulder a slice on the near side, her face clear.
func ots(time: float, line := "", text := "", lead := 0.6, fov := 30.0) -> Dictionary:
	var fp := face_toward_you()
	var shot := {"from": _cam(talk + to_you * 1.5 + cam_side * 1.75 + Vector3(0, 1.45, 0)), "ease": "hold",
		"look": fp + Vector3(0, -0.3, 0), "time": time, "fov": fov, "dof": "look"}
	if line != "" or text != "":
		shot["call"] = say_after(lead, line, text)
	return shot


## INSERT: low and close on a thing (a prop, a hoof, a tuft of mane in a hedge).
func insert(time: float, point: Vector3, dist := 1.4, height := 0.45, fov := 34.0) -> Dictionary:
	var dir := (to_you + cam_side * 0.65).normalized()
	return {"from": _cam(point + dir * dist + Vector3(0, height, 0)), "ease": "hold",
		"look": point + Vector3(0, 0.15, 0), "time": time, "fov": fov, "dof": "look"}


## TWO-SHOT: the two of you square to the line, a slow drift back. The closing frame.
func two_shot(time: float, dist := 5.4, height := 1.15, fov := 42.0) -> Dictionary:
	var two := at.lerp(talk, 0.45)
	return {"from": _cam(two + cam_side * dist + Vector3(0, height, 0)),
		"to": _cam(two + cam_side * (dist + 0.3) + Vector3(0, height + 0.05, 0)),
		"look": two + Vector3(0, 0.8, 0), "time": time, "fov": fov}


## A line after `lead` seconds, as a shot `call`.
func say_after(lead: float, line: String, text: String) -> Callable:
	return func() -> void:
		var tw := actor.create_tween()
		tw.tween_interval(lead)
		tw.tween_callback(func() -> void: actor.speak(line, text, cin))


## Two calls as one (a block's line plus a scene's own acting).
static func both(a: Callable, b: Callable) -> Callable:
	return func() -> void:
		if a.is_valid():
			a.call()
		if b.is_valid():
			b.call()


## Play the shots: clears the set round her and every sight line first, puts it all back after.
func play(shots: Array, keep: Array = []) -> void:
	_hidden = StageActor.clear_set(world, at, 30.0)
	var k := [actor, player]
	k.append_array(keep)
	_hidden.append_array(StageActor.clear_view(world, _cams, at + Vector3(0, 0.7, 0), k))
	await cin.play(shots, {"freeze": [player], "skippable": Staging.skippable, "host": world})
	StageActor.restore_set(_hidden)


func done() -> void:
	if is_instance_valid(actor):
		actor.queue_free()
