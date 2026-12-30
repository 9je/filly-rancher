extends Node3D
## THE SMALL STORY OF A PONY YOU KEEP (docs/FIVE_HOURS.md, point 3): what Applejack's and those after hers share.
## One a day for `days` days, while she lives with you; never on the Steward's side of things. The one in the pen
## is away while the one out here is about. A story sets HER, KEY, days and its place, and fills in _lay().
## vars <KEY>_n (days done), <KEY>_day.

const Turns := preload("res://world/kept_turns.gd")
const GameProps := preload("res://world/game_props.gd")
const BarkScript := preload("res://ui/bark.gd")

const DAY := 1

enum { OFF, WAITS, BUSY, PLAY, AFTER }

var HER := &""
var KEY := ""
var days := 3
## The card, while she waits.
var card := ""
## The hour it waits at (1 by day, 2 at dusk).
var hour := DAY

var ranch: Node3D
var player: CharacterBody3D
var state := OFF
var her: StageActor
var n := 0

var _phase := 0
var _day := 0
var _set: Node3D
var _doubles: Array = []
var _lead: Marker3D
var _cues: Node3D
var _t := 0.0
## The day its first words were said ("Applejack's story: day 1 of 3").
var _told_on := -1


func setup(ranch_: Node3D, player_: CharacterBody3D) -> void:
	ranch = ranch_
	player = player_
	_lead = Marker3D.new()
	add_child(_lead)


## Where she waits.
func place() -> Vector2:
	return Vector2.ZERO


## More that has to be so.
func _may() -> bool:
	return true


func _lay() -> void:
	pass


## What stays of it, story or no story.
func _keep() -> void:
	pass


func _struck() -> void:
	pass


func _story() -> Object:
	return ranch.call("get_story")


func _var(id: String, d: Variant) -> Variant:
	return _story().call("get_var", id, d)


func _put_var(id: String, v: Variant) -> void:
	_story().call("set_var", id, v)


func _has(f: String) -> bool:
	return bool(_story().call("has_flag", f))


func _flag(f: String) -> void:
	_story().call("set_flag", f)


func _g(at: Vector2, up := 0.0) -> Vector3:
	return (ranch.call("_ground_point", Vector3(at.x, 3.0, at.y)) as Vector3) + Vector3(0, up, 0)


func _far(at: Vector3) -> float:
	return Vector2(at.x - player.global_position.x, at.z - player.global_position.z).length()


func _pay(bits: int) -> void:
	(ranch.call("vanishing_cabinet").get("pay") as Callable).call(bits)


func penned() -> bool:
	for s: Node3D in ranch.call("_plot_slots"):
		var pen := s.call("get_built") as Pen
		if pen == null:
			continue
		for i: PonyInstance in pen.ponies():
			if StringName(i.data_id) == HER:
				return true
	return false


static func turn(phase: int, at: int, day: int, done: int, of: int, last_day: int, steward: bool) -> bool:
	return phase == at and done < of and day > last_day and not steward


## Days she has lived with you before her story may begin: winning her is over, and something else comes between
## (owner 2026-12-24: "we already got her and it's quests again").
const SETTLES := 2


func settled() -> bool:
	if n > 0 or int(_var(KEY + "_n", 0)) > 0:
		return true
	if not penned():
		return false
	var since := int(_var(KEY + "_since", -1))
	if since < 0:
		_put_var(KEY + "_since", _day)
		return false
	return _day - since >= SETTLES


func due() -> bool:
	return _story() != null and not StageActor.out_there(get_tree(), HER) and settled() and turn(_phase, hour, _day, int(_var(KEY + "_n", 0)), days, int(_var(KEY + "_day", -1)), String(_var("reveal_route", "")) == "steward") and _may() and penned() and Turns.may(_story(), KEY, _day)


func tick(phase: int, day: int) -> void:
	_phase = phase
	_day = day
	if _story() == null or player == null:
		return
	_keep()
	if state in [BUSY, PLAY]:
		BarkScript.solo = self
	elif BarkScript.solo == self:
		BarkScript.solo = null
	var far := _far(_g(place()))
	if state == BUSY:
		return
	if state == PLAY and _told_on != _day:
		_told_on = _day
		_open_words()
	if state == PLAY:
		if phase > hour + 1 or far > 45.0:
			strike()
		return
	match state:
		OFF:
			n = int(_var(KEY + "_n", 0))
			if far < 55.0 and due() and not _taken() and bool(ranch.call("scene_free")) and StageActor.may_stand(HER):
				state = WAITS
				_set = Node3D.new()
				add_child(_set)
				_lay()
				_away()
		WAITS:
			if far > 75.0 or not due():
				strike()
			else:
				_away()
		AFTER:
			if far > 34.0 or phase > hour + 1 or day != int(_var(KEY + "_day", -1)):
				strike()


## Another of these stands where this one would.
func _taken() -> bool:
	for k: Node3D in (ranch.get("_kept_stories") as Array) + [ranch.get("_twitchy")]:
		if k != null and k != self and int(k.get("state")) != OFF:
			var at: Vector2 = k.call("place") if k.has_method("place") else k.get("LAWN")
			if at.distance_to(place()) < 27.0:
				return true
	# Nor in front of the gala's coach.
	var gala: Node3D = ranch.get("_gala")
	if gala != null and gala.call("stands_near", place()):
		return true
	# Nor on the lawn while the doll's things stand on it (the "HELP" cloth lay under a market stall, 2026-12-27).
	var doll: Node3D = ranch.get("_want_it")
	if doll != null and doll.call("stands_near", place()):
		return true
	# Nor under the balloon.
	var vegas: Node3D = ranch.get("_vegas")
	return vegas != null and vegas.call("stands_near", place())


## The one in the pen.
func _away() -> void:
	for x: Node in get_tree().get_nodes_in_group(&"pony_body"):
		var p := x as Pony
		if p == null or p.get_data() == null or StringName(p.get_data().id) != HER or p.is_stock():
			continue
		if _doubles.any(func(e: Array) -> bool: return is_instance_valid(e[0]) and e[0] == p):
			continue
		_doubles.append([p])
		StageActor.put_away(p)


func strike() -> void:
	for e: Array in _doubles:
		if is_instance_valid(e[0]):
			StageActor.bring_back(e[0])
	_doubles = []
	_struck()
	her = null
	if _set != null:
		_set.queue_free()
	_set = null
	state = OFF


## Whose story it is and how far along: it is hers, told a day at a time, and not one more game of yours
## (playtest 2026-12-24: the pigs "felt random").
func _open_words() -> void:
	_say_now("%s's side story: part %d of %d" % [_her_name(), n + 1, days])


## Ahead of whatever news is queued.
func _say_now(text: String) -> void:
	var hud := ranch.get_node_or_null(^"HUD")
	if hud != null and hud.has_method("toast_now"):
		hud.call("toast_now", text)


func _her_name() -> String:
	var d := load("res://data/ponies/%s.tres" % HER) as PonyData
	return d.display_name if d != null else String(HER).capitalize()


## Today's is done: written down first, whatever comes after.
func _done() -> void:
	_put_var(KEY + "_n", n + 1)
	_put_var(KEY + "_day", _day)
	if n + 1 >= days:
		_flag(KEY + "_done")
	else:
		ranch.call("_toast", "%s's story: more tomorrow" % _her_name())
	state = AFTER


func lead() -> Node3D:
	if _story() == null or state > WAITS or not due() or state == OFF and _taken():
		return null
	_lead.global_position = _g(place())
	return _lead


func _prop(on: Node3D, id: StringName, at: Vector3, yaw := 0.0, size := 1.0) -> Node3D:
	var m := GameProps.make(id)
	on.add_child(m)
	m.global_position = at
	m.rotation.y = yaw
	m.scale = Vector3.ONE * size
	return m


# --- films -----------------------------------------------------------------------------------------------------------

func _after(secs: float, f: Callable) -> void:
	var tw := (_cues if _cues != null else _set).create_tween()
	tw.tween_interval(secs)
	tw.tween_callback(f)


func _speak(take: String, text: String) -> void:
	her.speak("%s/%s_%s" % [HER, KEY, take], text, Cinematic.shared(get_tree()))


## A shot of her face, and nopony in the way of it.
func _on_her(secs: float, side: float, back: float, f: Callable, up := 0.05) -> Dictionary:
	return {"time": secs, "fov": 34.0, "dof": "look", "ease": "hold", "call": f,
		"setup": func() -> Dictionary:
			player.visible = false
			var at := her.face_point()
			var b := Basis(Vector3.UP, her.global_rotation.y + PI)
			return {"from": at + b * Vector3(side, up, back), "look": at}}


func film(shots: Array, where: Vector3, keep: Array = []) -> void:
	_cues = Node3D.new()
	add_child(_cues)
	var mine := _cues
	var cams: Array[Vector3] = []
	for s: Dictionary in shots:
		for w: String in ["from", "to"]:
			if s.get(w) is Vector3:
				cams.append(s[w])
	var hidden := StageActor.clear_view(ranch, cams, where + Vector3(0, 0.8, 0), [self, player] + keep)
	await Cinematic.shared(get_tree()).play(shots, {"freeze": [player], "host": ranch})
	StageActor.restore_set(hidden)
	player.visible = true
	# (Its own only: the next film may have begun, beach_story.gd _scene.)
	if is_instance_valid(mine):
		mine.queue_free()
	if _cues == mine:
		_cues = null


# --- a rope, a thread ---------------------------------------------------------------------------------------------------

func _rope_mesh() -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = ImmediateMesh.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("e9c98a")
	mat.roughness = 1.0
	m.material_override = mat
	_set.add_child(m)
	m.global_transform = Transform3D.IDENTITY
	return m


## A tube from one to the other: `sag` in the middle, `shake` when it strains.
func _draw(m: MeshInstance3D, a: Vector3, b: Vector3, sag: float, shake := 0.0, thick := 0.035) -> void:
	var im := m.mesh as ImmediateMesh
	im.clear_surfaces()
	if a.distance_to(b) < 0.05:
		return
	var pts: Array[Vector3] = []
	for i in 15:
		var u := i / 14.0
		var hum := sin(u * PI) * shake * sin(_t * 60.0 + u * 9.0)
		pts.append(a.lerp(b, u) - Vector3(0, sin(u * PI) * sag - hum, 0))
	var side := (b - a).normalized().cross(Vector3.UP)
	side = Vector3.RIGHT if side.length() < 0.1 else side.normalized()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 14:
		var up := (pts[i + 1] - pts[i]).normalized().cross(side).normalized()
		for k in 6:
			var r0 := side * cos(TAU * k / 6.0) + up * sin(TAU * k / 6.0)
			var r1 := side * cos(TAU * (k + 1) / 6.0) + up * sin(TAU * (k + 1) / 6.0)
			for v: Array in [[pts[i], r0], [pts[i + 1], r0], [pts[i + 1], r1], [pts[i], r0], [pts[i + 1], r1], [pts[i], r1]]:
				im.surface_set_normal(v[1])
				im.surface_add_vertex((v[0] as Vector3) + (v[1] as Vector3) * thick)
	im.surface_end()


func _mouth() -> Vector3:
	# Where she is drawn, not where she was at the last step: a rope must not trail behind her.
	return player.get_global_transform_interpolated() * Vector3(0, 0.98, -0.72)


# --- a pony of the town --------------------------------------------------------------------------------------------------

const Visuals := preload("res://actors/pony/pony_visuals.gd")
const RaceCrowd := preload("res://world/race_crowd.gd")


func _citizen(on: Node3D, i: int, at: Vector3, toward: Vector3, clip := &"sit") -> Node3D:
	var look: PonyLook = PonyLook.from_stock(RaceCrowd.TOWN[i % RaceCrowd.TOWN.size()][0])
	var data := load("res://data/ponies/%s.tres" % look.donor) as PonyData
	var s := Node3D.new()
	on.add_child(s)
	s.global_position = at
	var d := toward - at
	s.rotation.y = atan2(-d.x, -d.z)
	var body := Visuals.build(data) if data != null else null
	if body != null:
		s.add_child(body)
		PonyPaint.apply(body, look)
		_act(s, clip)
	return s


func _act(s: Node3D, clip: StringName) -> void:
	for a: AnimationPlayer in s.find_children("*", "AnimationPlayer", true, false):
		if a.has_animation(clip) and a.current_animation != String(clip):
			a.play(clip, 0.2)
