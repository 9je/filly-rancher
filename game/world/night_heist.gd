extends Node3D
## THE BIG NIGHT (docs/HEIST.md): everything the board was for, in one go.
##
## At night, with three jobs done or more, the board says go. In at the pens (up through Maud's hole, or
## by the front door past one guard more), down the slide, under the presses, up the chimney with the steam; and home.
## Those you brought sleep in your barn. Those you did not, do not.
##
## The clock stands still while you are in there (ranch.gd): the night is as long as you need.
## In the story: flag heist_night; vars heist_out, heist_gone (names).

const Worn := preload("res://world/worn_tag.gd")
const PensScript := preload("res://world/night_pens.gd")
const PressesScript := preload("res://world/night_presses.gd")
const VentScript := preload("res://world/night_vent.gd")
const GameProps := preload("res://world/game_props.gd")
const GroundCue := preload("res://world/ground_cue.gd")
const MayorIntroScript := preload("res://encounters/scenes/mayor_intro.gd")

const FLAG := "heist_night"
const NEEDS := 3
const MOST := 12
## Nopony came out? Once more (then the last night comes either way: tea_morning.gd, last_night.gd).
const TRIES := 2
## Who could be in there tonight: ponies you would know from the road, best known first.
## (These four have a place of their own in the world till they are yours, and are nowhere else: in there only if they were taken.)
const ELSEWHERE: Array[StringName] = [&"flitter", &"lightningdust", &"braeburn", &"marblepie"]
const WHO: Array[StringName] = [&"lyra", &"bonbon", &"carrottop", &"berrypunch", &"minuette", &"cheerilee", &"lotusblossom",
	&"aloeblossom", &"cloudchaser", &"flitter", &"caramel", &"redheart", &"milkyway", &"cocopommel", &"braeburn", &"marblepie",
	&"limestonepie", &"pokeypierce", &"soarin", &"vinylscratch", &"drwhooves", &"nightlight", &"lightningdust", &"shiningarmor"]

enum { OFF, PENS, PRESSES, HOME, DONE, VENT }

var board: Node3D
var ranch: Node3D
var player: CharacterBody3D
var state := OFF
var works: Node3D
var pens: Node3D
var presses: Node3D
var vent: Node3D
var out: Array[StringName] = []
var gone: Array[StringName] = []
var _busy := false
var _veil: ColorRect
var _sleepers: Array[Node3D] = []


func setup(board_: Node3D) -> void:
	name = "NightHeist"
	board = board_
	ranch = board.get("ranch")
	player = board.get("player")


func _story() -> Object:
	return board.call("_story")


## What you have tonight.
func have() -> Dictionary:
	var d := {"party": 0}
	for j: String in ["key", "hole", "lantern", "cello", "cloud"]:
		d[j] = board.call("done", StringName(j))
	if board.call("done", &"cake"):
		d.party = int(_story().call("get_var", "heist_party", 1))
	# The wolves of the deep Everfree (everfree_after.gd): one guard is not at his post tonight.
	d["pack"] = bool(_story().call("has_flag", "wood_pack")) and not bool(_story().call("has_flag", "wood_sold"))
	# Luna, if you put the palace's lamps out with her (gala_dark.gd): now and then one of theirs goes out.
	d["moon"] = bool(_story().call("has_flag", "gala_dark"))
	return d


func ready_for_it(phase: int) -> bool:
	return phase == 3 and int(board.call("jobs_done")) >= NEEDS and (state == OFF and not bool(_story().call("has_flag", FLAG)) or again())


## You came home alone, and there is still somepony in there.
func again() -> bool:
	return state in [OFF, DONE] and bool(_story().call("has_flag", "heist_tea")) and (_story().call("get_var", "heist_out", []) as Array).is_empty() \
		and int(_story().call("get_var", "heist_tries", 1)) < TRIES and not _in_there().is_empty()


func _in_there() -> Array[StringName]:
	return who(ranch.call("_delivered_named_ids") + (_story().call("get_var", "heist_gone", []) as Array), ranch.call("_owned_named_ids"),
		_story().call("get_var", "taken_ids", []))


## Nopony who is yours already, nor whom you sent, nor who is in on it.
## First the ones they took from your pens (led_out.gd): it is them you came for.
static func who(sent: Array, owned: Array, taken: Array = []) -> Array[StringName]:
	var got: Array[StringName] = []
	var line: Array[StringName] = WHO.filter(func(i: StringName) -> bool: return taken.has(String(i)))
	line.append_array(WHO.filter(func(i: StringName) -> bool: return not taken.has(String(i)) and not ELSEWHERE.has(i)))
	for id in line:
		if got.size() < MOST and not sent.has(String(id)) and not sent.has(id) and not owned.has(String(id)) and not owned.has(id):
			got.append(id)
	return got


func offer(p: Vector3) -> String:
	if _busy:
		return ""
	if state == VENT:
		return str(vent.call("offer", p))
	return str(pens.call("offer", p)) if state == PENS else ""


func use() -> void:
	if state == PENS:
		pens.call("use")
	elif state == VENT:
		vent.call("use")


func start() -> void:
	if _busy or state != OFF and not again():
		return
	out = []
	gone = []
	_busy = true
	await _dark(true, 0.6)
	works = ranch.call("rainbow_factory")
	works.call("enter")
	await _at_hand(_in_there())
	pens = PensScript.new()
	pens.set_meta(CanonScenes.STAYS, true)
	ranch.add_child(pens)
	pens.call("setup", ranch, player, works)
	pens.call("begin", _in_there(), have())
	pens.connect("done", _down)
	state = PENS
	await _settle()
	_busy = false
	await _dark(false, 0.8)


## Everypony the next room has in it, read and put together over the frames of the dark before it: all of them made in one
## frame was a second and a half with the picture standing still.
func _at_hand(ids: Array) -> void:
	var left := ids.duplicate()
	while not left.is_empty():
		left = left.filter(func(i: Variant) -> bool: return not StageActor.may_stand(StringName(str(i))))
		await get_tree().process_frame


## A new room is drawn twice in the dark first: the light does not come up on a frame that is still being made.
func _settle() -> void:
	for i in 3:
		await get_tree().process_frame


## Down the slide, with those who were waiting at it.
func _down(ready_: Array[StringName], taken: Array[StringName]) -> void:
	_busy = true
	gone = taken.duplicate()
	await _dark(true, 0.4)
	pens.call("end")
	pens.queue_free()
	if ready_.is_empty():
		await _home()
		return
	presses = PressesScript.new()
	presses.set_meta(CanonScenes.STAYS, true)
	ranch.add_child(presses)
	presses.call("setup", ranch, player, works)
	_crystal = bool((ranch.call("get_story") as Object).call("has_flag", "caves_crystal"))
	presses.set("crystal", _crystal)
	presses.call("begin", ready_)
	presses.connect("done", _through)
	state = PRESSES
	await _settle()
	_busy = false
	await _dark(false, 0.5)


## You brought the hollow crystal (world/caves_copy.gd).
var _crystal := false
func _through(out_: Array[StringName], gone_: Array[StringName]) -> void:
	_busy = true
	out = out_.duplicate()
	gone.append_array(gone_)
	# Whoever you left standing in there in the dark.
	for p: Dictionary in presses.get("line").get("line"):
		if not p.gone and not gone.has((p.node as StageActor).id):
			gone.append((p.node as StageActor).id)
	if _crystal and not bool(presses.get("crystal")):
		# It held one of them, and that was all of it.
		(ranch.call("get_story") as Object).call("set_flag", "caves_crystal", false)
	await _dark(true, 0.5)
	presses.call("end")
	presses.queue_free()
	vent = VentScript.new()
	vent.set_meta(CanonScenes.STAYS, true)
	ranch.add_child(vent)
	vent.call("setup", ranch, player, works)
	vent.call("begin", out, have())
	vent.connect("done", _up_and_out)
	state = VENT
	await _settle()
	_busy = false
	await _dark(false, 0.5)


## Up the chimney, those who went; the rest are still down there when the door comes in.
func _up_and_out(up: Array[StringName], left: Array[StringName]) -> void:
	_busy = true
	out = up.duplicate()
	gone.append_array(left)
	await _dark(true, 0.35)
	vent.call("end")
	vent.queue_free()
	await _home()


func _home() -> void:
	state = HOME
	var s := _story()
	s.call("set_flag", FLAG)
	s.call("set_var", "heist_night_day", int((ranch.get("_world") as Object).call("cycle_index")))
	s.call("set_var", "heist_out", out.map(func(i: StringName) -> String: return String(i)))
	s.call("set_var", "heist_gone", (s.call("get_var", "heist_gone", []) as Array) + gone.map(func(i: StringName) -> String: return String(i)))
	s.call("set_var", "heist_tries", int(s.call("get_var", "heist_tries", 0)) + 1)
	var wild: Variant = ranch.get("spawner")
	if wild is Object and is_instance_valid(wild):
		(wild as Object).call("strike_gone")
	await _she_sees()
	works.call("leave")
	if not out.is_empty():
		await _at_hand(out)
		await _over_the_roof()
	ranch.call("_place_player", board.call("_b", Vector3(1.9, 0.92, 3.4)), 0.0)
	bed_down()
	_dark(false, 0.8)
	await _in_the_barn()
	state = DONE
	_busy = false


## Up at her window: the belt goes on, and there is nopony on it.
func _she_sees() -> void:
	var w := func(x: float, y: float, z: float) -> Vector3: return works.call("at", x, y, z)
	ranch.call("_place_player", w.call(9.0, 8.25, 78.0), PI)
	var mayor: Npc = MayorIntroScript.make_mayor(self, w.call(-1.1, 8.25, 67.9), null)
	mayor.set_physics_process(false)
	mayor.global_position = w.call(-1.1, 8.2, 67.9)
	var vis := mayor.get_node_or_null(^"Visuals") as Node3D
	var turn := func(to: Vector3) -> void:
		var d := to - mayor.global_position
		var yaw := atan2(-d.x, -d.z)
		mayor.rotation.y = 0.0
		if vis != null:
			vis.rotation.y = yaw
		mayor.set("_yaw", yaw)
	turn.call(w.call(-1.1, 8.2, 40.0))
	player.visible = false
	var cin := Cinematic.shared(get_tree())
	_dark(false, 0.4)
	await cin.play([
		{"from": w.call(-1.4, 10.3, 74.2), "to": w.call(-0.8, 10.1, 72.6), "look": w.call(-0.6, 9.2, 66.0), "time": 4.4, "fov": 50.0},
		{"time": 4.2, "fov": 32.0, "ease": "hold", "dof": "look",
			"setup": func() -> Dictionary:
				turn.call(w.call(-1.7, 8.2, 74.0))
				var h := mayor.global_position + Vector3(0, 1.62, 0)
				return {"from": h + Vector3(-0.5, 0.0, 3.0), "look": h},
			"call": func() -> void:
				MayorIntroScript.wear(mayor, &"happy")
				board.call("_after", 0.9, func() -> void: cin.line("Oh, how lovely. Visitors.", &"mayor"))},
	], {"freeze": [player], "host": ranch})
	await _dark(true, 0.3)
	player.visible = true
	mayor.queue_free()


## Sunny Acres by night, and out of the top of it comes everypony.
func _over_the_roof() -> void:
	var house := ranch.get_node(^"Buildings/Depot") as Node3D
	var front := house.global_basis.z.normalized()
	var top: Vector3 = board.call("house_hit", house.global_position + Vector3(0, 60, 0), Vector3.DOWN)
	ranch.call("_place_player", ranch.call("_ground_point", house.global_position + front * 14.0), 0.0)
	player.visible = false
	var set_ := Node3D.new()
	add_child(set_)
	var pipe := GameProps.make(&"roof_vent")
	set_.add_child(pipe)
	pipe.global_position = top
	var side := front.cross(Vector3.UP)
	var pop := func(i: int) -> void:
		var a := StageActor.spawn(set_, out[i], top + Vector3(0, 0.6, 0))
		a.express(&"laugh", 0.0)
		Worn.put_on(a)
		a.clip(&"hop")
		var w := (side * (-1.0 if i % 2 == 0 else 1.0) * (2.0 + 0.9 * (i / 2)) + front * (3.0 + (i * 7 % 5)))
		var tw := a.create_tween()
		tw.tween_method(func(k: float) -> void: a.global_position = top + w * k + Vector3(0, 0.6 + 13.0 * k * (1.0 - 0.75 * k), 0), 0.0, 1.0, 1.9)
		a.create_tween().tween_property(a, "rotation:y", TAU * 1.5, 1.9)
		for k in 3:
			var s := Sprite3D.new()
			s.texture = GroundCue.picture(&"puff")
			s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			s.pixel_size = 0.012
			s.modulate = (preload("res://world/rainbow_factory.gd").COLORS[(i + k) % 6] as Color).lerp(Color.WHITE, 0.4)
			set_.add_child(s)
			s.global_position = top + Vector3(0, 1.0, 0)
			var t2 := s.create_tween().set_parallel()
			t2.tween_property(s, "global_position", top + w * 0.3 + Vector3(k - 1.0, 4.0 + k, 0), 1.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			t2.tween_property(s, "modulate:a", 0.0, 1.3)
	_dark(false, 0.4)
	await Cinematic.shared(get_tree()).play([
		{"from": top + front * 21.0 + side * 5.0 + Vector3(0, -3.0, 0), "to": top + front * 23.0 + side * 4.0 + Vector3(0, -1.0, 0), "look": top + Vector3(0, 1.5, 0), "look_to": top + Vector3(0, 5.0, 0), "time": 5.6, "fov": 50.0,
			"call": func() -> void:
				for i in out.size():
					board.call("_after", 0.9 + 0.28 * i, func() -> void:
						if is_instance_valid(set_):
							SceneSound.play(ranch, &"pop_up", -4.0)
							pop.call(i))},
	], {"freeze": [player], "host": ranch})
	await _dark(true, 0.3)
	set_.queue_free()
	player.visible = true


# --- home -------------------------------------------------------------------------------------------------

## The hall's floor: five places a side, down its length, clear of the board and of the way in.
static func bed(i: int) -> Vector3:
	return Vector3([3.9, 2.4, 4.6][i % 3], 0.86, -4.2 + 1.35 * (i / 3) + 0.35 * (i % 3))


var _bedded := false
## They sleep in your barn, tonight and after.
func bed_down(all := true) -> void:
	if not _sleepers.is_empty() and (all or _bedded):
		return
	var housed: Array = []
	for home: Array in _story().call("get_var", "homes_up", []):
		housed.append_array(home)
	var ids: Array = (_story().call("get_var", "heist_out", []) as Array).filter(func(i: Variant) -> bool: return not housed.has(String(i)))
	var were := _sleepers.size()
	_bedded = true
	for i in range(_sleepers.size(), ids.size()):
		# (You come walking up to it: one of them at a time.)
		if not all and (i > were or not StageActor.may_stand(StringName(str(ids[i])))):
			_bedded = false
			break
		var a := StageActor.spawn(self, StringName(str(ids[i])), _on_floor(board.call("_b", bed(i))))
		a.face(board.call("_b", Vector3(1.0, 0.86, 2.0)))
		a.clip(&"sit" if i % 3 == 1 else &"idle")
		a.express(&"happy" if i % 2 == 0 else &"worried", 0.0)
		# (Till she has a door of her own to hang it over: saved_homes.gd.)
		Worn.put_on(a)
		_sleepers.append(a)


func _on_floor(at: Vector3) -> Vector3:
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 1.4, 0), at - Vector3(0, 1.5, 0), 3))
	return hit.position if not hit.is_empty() else at


func tick() -> void:
	if state == OFF and bool(_story().call("has_flag", FLAG)):
		state = DONE
	if state != DONE:
		return
	# They are out on the lawn, behind the hedges (tea_morning.gd).
	if int((board.get("tea") as Node).get("state")) in [1, 2, 3]:
		wake()
		return
	var far := player.global_position.distance_to((board.call("barn") as Node3D).global_position)
	if far < 45.0:
		bed_down(false)
	elif far > 60.0:
		wake()


func wake() -> void:
	for a in _sleepers:
		a.queue_free()
	_sleepers = []
	_bedded = false


## Whichever of them can be looked at from there: past nopony else's face, and round no post.
func _in_the_open(from: Vector3) -> StageActor:
	var best := _sleepers[0] as StageActor
	var most := -INF
	for n in _sleepers:
		var a := n as StageActor
		var f := a.face_point()
		var cam := f + (from - a.global_position).normalized() * 2.4 + Vector3(0, 0.1, 0)
		var room := 3.0
		for m in _sleepers:
			if m != n:
				var g := (m as StageActor).face_point()
				room = minf(room, g.distance_to(Geometry3D.get_closest_point_to_segment(g, cam, f)))
		if not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(cam, f, 1)).is_empty():
			room -= 2.0
		if room > most:
			most = room
			best = a
	return best


func _in_the_barn() -> void:
	var b := func(x: float, y: float, z: float) -> Vector3: return board.call("_b", Vector3(x, y, z))
	var shots := [
		{"from": b.call(1.4, 2.6, 5.6), "to": b.call(1.6, 2.3, 4.4), "look": b.call(3.2, 1.4, -3.0), "time": 5.0, "fov": 56.0},
	]
	if not _sleepers.is_empty():
		var one := _in_the_open(b.call(1.0, 0.86, 2.0))
		shots.append({"time": 3.4, "fov": 34.0, "ease": "hold", "dof": "look",
			"setup": func() -> Dictionary:
				var f := one.face_point()
				return {"from": f + (b.call(1.0, 0.86, 2.0) - one.global_position).normalized() * 2.4 + Vector3(0, 0.1, 0), "look": f},
			"call": func() -> void: board.call("_after", 1.0, func() -> void: one.express(&"grin", 0.4))})
	await Cinematic.shared(get_tree()).play(shots, {"freeze": [player], "host": ranch})


func _dark(on: bool, secs: float) -> void:
	if _veil == null:
		var layer := CanvasLayer.new()
		layer.layer = 91
		add_child(layer)
		_veil = ColorRect.new()
		_veil.color = Color(0, 0, 0, 0)
		_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
		_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(_veil)
	var tw := create_tween()
	tw.tween_property(_veil, "color:a", 1.0 if on else 0.0, secs)
	await tw.finished
