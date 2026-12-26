extends "res://scenes/test/human_games.gd"
## CAN YOU SEE CHEERILEE'S BLACKBOARD (playtest 2026-12-26: "teacher pony was blocking blackboard with object to go to")?
## Her game played by somebody, at many places; every tick of play, from your own camera and from behind each stool:
## does anypony stand in the line to what is on it? All of human_games.gd's words (--spots= --from= --was=<old script>).
##   BOARD <where>: hidden from your camera <s> s of <s>, by <who>; from behind the stools <n> of <n> looks

var _of := 0.0
var _hid := 0.0
var _by := {}
var _looks := 0
var _shut := 0
var _tick_n := 0


func _one(id: StringName, at: Vector3, spot: int, skill: StringName) -> void:
	_of = 0.0
	_hid = 0.0
	_by = {}
	_looks = 0
	_shut = 0
	_all = {}
	_who = {}
	await super(id, at, spot, skill)
	print("BOARD %d (%.0f, %.0f): hidden from your camera %.1f s of %.1f, by %s; from behind the stools %d of %d looks" % [spot, at.x, at.z, _hid, _of, _by, _shut, _looks])
	for k: String in _all:
		print("BOARD %d %s: %d of %d shut" % [spot, k, _all[k][1], _all[k][0]])
	print("BOARD %d by %s" % [spot, _who])


## Who stands in the line from `eye` to the middle of the board's picture (a pony: 1.9 m high, 0.55 m about).
func _between(eye: Vector3, to: Vector3) -> String:
	for n in get_nodes_in_group(&"pony_body") + get_nodes_in_group(Npc.GROUP):
		var p := n as Node3D
		if p == null or p == player or not p.is_visible_in_tree() or p.global_position.distance_to(to) > 25.0:
			continue
		var a := Vector2(eye.x, eye.z)
		var b := Vector2(to.x, to.z)
		var q := Vector2(p.global_position.x, p.global_position.z)
		var near := Geometry2D.get_closest_point_to_segment(q, a, b)
		var k := a.distance_to(near) / maxf(a.distance_to(b), 0.01)
		if near.distance_to(q) < 0.55 and k > 0.02 and k < 0.98 and lerpf(eye.y, to.y, k) < p.global_position.y + 1.9:
			return str(p.name) if p is Npc else str(p.call("get_data").id)
	return ""


## From all the ground before the board (4 to 11 m off, up to 65 degrees round to either side), by what part of the game it
## is: {"waiting"/"show"/"play": [looks, shut]}; and from your own camera in that part: "cam <part>".
var _all := {}
var _who := {}


func _count(key: String, who: String) -> void:
	var shut := who != ""
	if shut:
		_who[key + " " + who] = int(_who.get(key + " " + who, 0)) + 1
	if not _all.has(key):
		_all[key] = [0, 0]
	_all[key][0] += 1
	_all[key][1] += int(shut)


func _everywhere(g: Node3D) -> void:
	var part := "waiting" if bool(g.call("waiting")) else str(g.get(&"phase"))
	var to: Vector3 = g.get(&"board_at") + Vector3(0, 1.8, 0)
	var cam := root.get_camera_3d()
	if cam.is_position_in_frustum(to):
		_count("cam " + part, _between(cam.global_position, to))
	var way: Vector3 = g.get(&"board_way") if g.get(&"board_way") != null else g.get(&"toward")
	for r: float in [4.0, 6.0, 8.5, 11.0]:
		for a in range(-65, 66, 13):
			var eye := to + way.rotated(Vector3.UP, deg_to_rad(a)) * r
			eye.y = to.y + 0.6
			_count(part, _between(eye, to))


func _through(g: Node3D, dt: float) -> void:
	super(g, dt)
	if g.get(&"board_at") != null and (g.get(&"pads") as Array).size() == 3 and Engine.get_physics_frames() % 15 == 0:
		_everywhere(g)
	if g.get(&"phase") != &"play" or g.get(&"board_at") == null or (g.get(&"pads") as Array).size() < 3:
		return
	var to: Vector3 = g.get(&"board_at") + Vector3(0, 1.8, 0)
	var cam := root.get_camera_3d()
	if cam.is_position_in_frustum(to):
		_of += dt
		var who := _between(cam.global_position, to)
		if who != "":
			_hid += dt
			_by[who] = snappedf(float(_by.get(who, 0.0)) + dt, 0.01)
	_tick_n += 1
	if _tick_n % 15 == 0:
		for pad: Vector3 in g.get(&"pads"):
			for side: float in [-1.5, 0.0, 1.5]:
				var back := ((pad - to) * Vector3(1, 0, 1)).normalized()
				_looks += 1
				if _between(pad + back * 3.8 + back.cross(Vector3.UP) * side + Vector3(0, 2.4, 0), to) != "":
					_shut += 1
