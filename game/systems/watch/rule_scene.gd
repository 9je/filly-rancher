extends "res://systems/watch/rule.gd"
## ONE SCENE AT A TIME, EACH ONCE, FROM ITS OWN TRIGGER, AND EVERYPONY IN IT THERE (docs/REPEATS.md 7; owner: "Trixie, Derpy and Rainbow
## Dash events all fired at once", "Cutscenes triggering while you're already in a minigame", "player is halfway in a mountain",
## "Octavia ... wasn't in the cutscene", "My character standing in front of spike smoke scene blocking it").
## What a scene is, and who asked for it, it reads off systems/cinematic.gd; how the game stood just before, off its own last look.

const Bodies := preload("res://systems/watch/pony_bodies.gd")
const CharShape := preload("res://world/collision_layers.gd")
const CLOSE_ON := 3.0
## The pause after a scene (ranch.gd AFTER_A_SCENE), less the clock's own coarseness: what begins by itself waits that long. What she walked
## up to does not, nor what she asks for.
const PAUSE := 19.0
## Those who come to her wherever she is: that she stands on some story's ground says nothing for them (ranch.gd by_itself()).
const COME_TO_HER: Array[String] = ["tumble_paper:", "led_out:", "runaway:", "beach_after:", "statue_moment:", "heist_board:_slip"]
const FAR_OFF := 22.0
const ASKED := 2.5
## Scenes that are a pony's game's own, or come of what you did at a counter: a game or a menu before them is how they begin.
## (And the rides, which only E begins, a few seconds after.)
const OF_A_GAME: Array[String] = ["bloom_ceremony", "canon_scenes", "encounters", "char_game", "race_cinematic", "appleloosa", "cloud_shift", "vegas_story"]
## (One asked for under the pause menu waits for it to go: systems/cinematic.gd `held`.)
const OF_A_MENU: Array[String] = ["send_off", "palace_interior", "race_cinematic", "creation_screen", "mayor_intro"]
## One scene told in two files: the second is no other one.
const GOES_ON := {"more_acres": "last_one"}
## Those meant to come again: another pony, another day.
const AGAIN: Array[String] = ["send_off", "bloom_ceremony", "race_cinematic", "balloon_ride", "led_out"]
## Said by nopony who stands there.
const VOICES: Array[StringName] = [&"", &"narrator", &"you", &"player", &"crowd"]
## A crowd of her, drawn as one mesh.
const A_CROWD: Array[String] = ["pinkie_day"]

## Told before: signature -> the game's clock then. In this process only, and forgotten when an older save is loaded.
static var told := {}

var _was_on := false
var _was := {}
var _since_e := 99.0
var _since_end := 99.0
var _end_by := ""
var _by := ""
var _shot_t := 0.0
var _cuts := -1
var _step := 0.0
var _sample := 0.0
var _said := ""
var _said_t := 0.0
var _looks := 0


func called() -> String:
	return "scene"


func look(dt: float) -> void:
	_since_e = 0.0 if Input.is_action_pressed(&"interact") or Input.is_action_pressed(&"ui_accept") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) else _since_e + dt
	var c: Cinematic = Cinematic._shared if Cinematic.is_playing() else null
	if c == null:
		if _was_on:
			_was_on = false
			_since_end = 0.0
			_end_by = _by
		_since_end += dt
		_sample -= dt
		if _sample <= 0.0 and player != null:
			_sample = 0.1
			_was = {"game": bool(ranch.call("at_a_game")), "menu": String(ranch.call("blocking_menu")), "at": player.global_position, "came": bool(ranch.call("_came_for_it")),
				"speed": Vector2(player.velocity.x, player.velocity.z).length()}
		return
	if c.get_tree().paused:
		return
	if not _was_on:
		_was_on = true
		_by = c.by
		_begins(c)
		_cuts = -1
	if c.shot_no != _cuts:
		_cuts = c.shot_no
		_shot_t = 0.0
	_shot_t += dt
	_step -= dt
	if _step <= 0.0 and c._camera != null:
		_step = 0.1
		_plays(c)


func _file(by: String) -> String:
	return by.get_slice(":", 0)


func _begins(c: Cinematic) -> void:
	var file := _file(_by)
	var more := {"by": _by}
	if _was.is_empty():
		return
	# (What she asks for herself may come over anything. And a game she has walked out of is over the moment she stands on a story's own
	# ground, so the ranch is asked again: Cheerilee's, at the see-saw.)
	var asked := _since_e < ASKED
	if bool(_was.game) and not asked and bool(ranch.call("at_a_game")) and not file in OF_A_GAME:
		watch.bad(self, "%s begins while a pony's game is on" % _by, Vector3.INF, more)
	if not String(_was.menu) in ["", "PauseMenu"] and not file in OF_A_MENU:
		watch.bad(self, "%s begins over %s" % [_by, _was.menu], Vector3.INF, more)
	if _since_end < CLOSE_ON and not asked and _file(_end_by) != file and GOES_ON.get(file, "") != _file(_end_by):
		watch.bad(self, "%s on the heels of %s" % [_by, _end_by], Vector3.INF, {"gap": snappedf(_since_end, 0.01)})
	elif _since_end < PAUSE and _end_by != "" and not asked and _file(_end_by) != file and not file in OF_A_GAME and not file in OF_A_MENU \
			and (not bool(_was.came) or COME_TO_HER.any(func(s: String) -> bool: return _by.begins_with(s))):
		watch.bad(self, "%s begins by itself in the pause after %s" % [_by, _end_by], Vector3.INF, {"gap": snappedf(_since_end, 0.1)})
	# Whoever ran by and touched nothing, and it plays somewhere else.
	if _since_e > ASKED and float(_was.speed) > 3.0 and c.shots_now.size() > 0:
		var near := INF
		for p: Vector3 in _places(c):
			near = minf(near, Vector2(p.x - _was.at.x, p.z - _was.at.z).length())
		if near < INF and near > FAR_OFF:
			watch.bad(self, "%s begins as she runs by, and plays far off" % _by, _was.at, {"m": snappedf(near, 0.1)})
	if not file in AGAIN:
		var w: Object = ranch.get("_world")
		var now := float(w.call("elapsed")) if w != null else 0.0
		var key := _by + "|" + "|".join(c.shots_now.map(func(s: Dictionary) -> String: return "%s/%s/%s" % [s.get("caption", ""), s.get("time", 0.0), s.get("fov", 0.0)]))
		if not asked and told.has(key) and now > float(told[key]):
			watch.bad(self, "%s a second time" % _by, Vector3.INF, {"first": snappedf(told[key], 1.0), "now": snappedf(now, 1.0)})
		told[key] = now


## Where it is played: what its shots look at, and who is in it.
func _places(c: Cinematic) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for s: Dictionary in c.shots_now.slice(0, 3):
		var n: Variant = s.get("look_node")
		if is_instance_valid(n) and n is Node3D:
			out.append((n as Node3D).global_position)
		elif s.get("look") is Vector3:
			out.append(s.look)
	for n: Node in c.get_tree().get_nodes_in_group(&"scene_cast"):
		out.append((n as Node3D).global_position)
	return out


func _plays(c: Cinematic) -> void:
	var cam := c._camera.global_position
	if c.get_viewport().get_camera_3d() != c._camera and not Cinematic.until_valid(c.shot_now):
		watch.bad(self, "another camera has %s" % _by, cam, {}, 0.3)
	# (The first moments of a shot are its cut.)
	if _shot_t < 0.3:
		return
	var home := not bool(ranch.call("in_another_place"))
	for n: Node in c.get_tree().get_nodes_in_group(&"scene_cast"):
		var a := n as Node3D
		if a == null or not a.is_visible_in_tree() or a.global_position.distance_to(cam) > 30.0 or not c._camera.is_position_in_frustum(a.global_position + Vector3.UP * 0.6):
			continue
		var id := String(a.get("id")) if "id" in a else String(a.name)
		var body: Variant = a.get("body") if "body" in a else null
		# (Another of her is the one you see: StageActor.one_each.)
		if "body" in a and not StageActor._is_away(a) and (not is_instance_valid(body) or not c._you_hidden.has(body) and not _drawn(body)):
			watch.bad(self, "%s without a body in %s" % [id, _by], a.global_position, {"shot": _cuts}, 0.3)
		elif home and c._look_now.is_finite() and a.global_position.distance_to(c._look_now) < 6.0:
			# (Only whom it is of: the town's own stand about in it, one in her balloon.)
			_stands(a, id)
	if player != null and _drawn(player.get_node_or_null(^"Visuals")) and player.global_position.distance_to(cam) < 30.0:
		if home:
			_stands(player, "the player")
		var to := c._look_now
		var mid := player.global_position + Vector3.UP * 0.9
		if to.is_finite() and to.distance_to(mid) > 1.7 and not bool(c.shot_now.get("with_you", false)) and not Cinematic.until_valid(c.shot_now):
			var near := Geometry3D.get_closest_points_between_segments(cam, cam.lerp(to, 0.8), player.global_position + Vector3.UP * 0.35, player.global_position + Vector3.UP * 1.3)
			if near[0].distance_to(near[1]) < 0.28:
				watch.bad(self, "the player stands before the lens in %s" % _by, player.global_position, {"shot": _cuts, "m": snappedf(cam.distance_to(mid), 0.1)}, 0.4)
	# Whose line is on the screen: she has to be there.
	if c._cap_target > 0.0 and c._caption.text != "":
		if c._caption.text != _said:
			_said = c._caption.text
			_said_t = 0.0
			_looks = 0
		_said_t += 0.1
		# ("told_over" in the shot: heard and not seen on purpose, Tumble on the tour or Trixie in her cabinet.)
		# (Twice a line, no more: the whole valley is looked through for her.)
		if _said_t > 0.45 + 0.35 * _looks and _looks < 2 and not c.said_by in VOICES and not _file(_by) in A_CROWD \
				and not bool(c.shot_now.get("told_over", false)):
			_looks = 9 if _is_there(c, c.said_by, cam) else _looks + 1
			if _looks == 2:
				watch.bad(self, "%s speaks in %s and is not there" % [c.said_by, _by], cam, {"line": _said.left(40), "shot": _cuts})


## In the hill, or in a wall. (Derpy is stuck in that hole: it is what the scene is about.)
func _stands(a: Node3D, id: String) -> void:
	# (Meant: in a balloon's basket, in Trixie's cabinet.)
	if a.has_meta(Bodies.NO_FLOOR):
		return
	var p := a.global_position
	if Pony.ground_height.is_valid():
		var h := float(Pony.ground_height.call(p.x, p.z))
		if p.y < h - 0.45 and p.y > h - 25.0:
			# (Somepony comes up from behind a bush, three seconds and no more. The player never.)
			watch.bad(self, "%s is in the ground in %s" % [id, _by], p, {"m": snappedf(h - p.y, 0.1), "shot": _cuts}, 0.5 if a == player else 3.2)
			return
	var q := PhysicsPointQueryParameters3D.new()
	q.position = p + Vector3.UP * 0.75
	q.collision_mask = CharShape.WORLD
	for hit: Dictionary in a.get_world_3d().direct_space_state.intersect_point(q, 4):
		var what := hit.collider as CollisionObject3D
		# (Under an arch or a roof made of a mesh the engine counts one face over her, and calls that inside.)
		if what != null and what.shape_owner_get_shape(what.shape_find_owner(hit.shape), 0) is ConcavePolygonShape3D:
			continue
		if what != null and not a.is_ancestor_of(what) and what != a and not (id == "derpyhooves" and _file(_by) == "sight_broke_in"):
			watch.bad(self, "%s is inside something in %s" % [id, _by], p, {"what": "%s of %s" % [what.name, what.get_parent().name], "shot": _cuts}, 0.5)
			return


static func _drawn(n: Variant) -> bool:
	if not is_instance_valid(n) or not n is Node3D or not (n as Node3D).is_visible_in_tree():
		return false
	for m: Node in (n as Node).find_children("*", "MeshInstance3D", true, false):
		if (m as MeshInstance3D).is_visible_in_tree() and (m as MeshInstance3D).mesh != null:
			return true
	return false


static func _id_of(n: Node) -> StringName:
	if "id" in n and n.get("id") != null:
		return StringName(str(n.get("id")))
	if "character_id" in n:
		return StringName(str(n.get("character_id")))
	if n.has_method(&"get_data"):
		var d: Variant = n.call(&"get_data")
		if d is Object and "id" in d:
			return StringName(str(d.get("id")))
	return &""


func _is_there(c: Cinematic, who: StringName, cam: Vector3) -> bool:
	var tree := c.get_tree()
	for n: Variant in tree.get_nodes_in_group(&"scene_cast") + tree.get_nodes_in_group(&"townsfolk") + c._folk:
		if not is_instance_valid(n) or not n is Node3D or (n as Node3D).global_position.distance_to(cam) > 60.0:
			continue
		var same := String(_id_of(n)).replace("_", "") == String(who).replace("_", "") or String(n.name).to_lower().replace("_", "").contains(String(who).replace("_", ""))
		if same and (_drawn(n) or c._you_hidden.any(func(b: Variant) -> bool: return is_instance_valid(b) and n.is_ancestor_of(b))):
			return true
	# (Spike, the Mayor: bodies of their own, by their node's name.)
	var top := ranch
	for n: Node in top.find_children("*%s*" % String(who).capitalize().replace(" ", ""), "Node3D", true, false):
		if (n as Node3D).global_position.distance_to(cam) < 60.0 and _drawn(n):
			return true
	return false
