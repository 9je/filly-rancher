extends Node3D
## OPEN HOUSE (docs/HEIST.md, afterwards): Sunny Acres is what it always said it was.
##
## From the morning after the machine choked there is nopony left to bill you. The bunting is back, Derpy
## has the door, and a pony you place gets a real family (ranch.gd act_one() is true again: the sign, the
## tags, the thank-you gifts). The Mayor's proudest words were that not one pony had ever come back.
## So: in the mornings one comes back. She trots up the road to your mailbox to say hi, leaves a flower
## pot by your door in her own color, and goes home. The newest one placed has the yard in town.
## The yard stays empty until then. Those the machine had do not come.
##
## In the story: var homed ([{inst, family, cycle}], newest last), pots ([html color]), visit_day,
## visit_n, flag came_back (the first of them).

const SunnyAcresScript := preload("res://systems/sunny_acres.gd")
const FamilyYard := preload("res://world/family_yard.gd")
const Worn := preload("res://world/worn_tag.gd")
const GameProps := preload("res://world/game_props.gd")
const BarkScript := preload("res://ui/bark.gd")
const RecitalScript := preload("res://world/recital.gd")
const HomesScript := preload("res://world/saved_homes.gd")
const DoorPony := &"derpyhooves"

const FLAG := "heist_end"
const SINCE := "heist_end_day"
const HOMED := "homed"
const KEEPS := 12
const GIFT := 60
const TROT := 3.6
## Derpy, by the door of it.
const DOOR_SAYS: Array[String] = ["Homes! Real ones! I checked!", "I check every house. Twice.", "They write back now!", "Nopony goes in the hill."]
const HI: Array[String] = ["I live with %s!", "%s say hi!", "I have a window!", "I came back!"]

## The neighbors (saved_homes.gd): with whoever she built it with, by name.
const HI_NEIGHBOR: Array[String] = ["I live with %s!", "%s snores. It's great.", "I have a door!", "I walked here. By myself!"]

enum { NONE, COMES, WAITS, GOES }

var ranch: Node3D
var player: CharacterBody3D
var state := NONE
var her: Node3D
var derpy: StageActor
var _row: Dictionary = {}
var _lead: Marker3D
var _pots: Array[Node3D] = []
var _said_day := -1
var _day := 0


func setup(ranch_: Node3D, player_: CharacterBody3D) -> void:
	name = "OpenHouse"
	HomesScript.visiting = &""
	ranch = ranch_
	player = player_
	_lead = Marker3D.new()
	add_child(_lead)


## Is Sunny Acres a home for ponies? (`day`: the clock's cycle.)
static func is_real(story: Object, day: int) -> bool:
	return story != null and bool(story.call("has_flag", FLAG)) and day > int(story.call("get_var", SINCE, day))


## A pony was placed with `family`.
static func note(story: Object, inst: PonyInstance, family: String, day: int) -> void:
	var all: Array = (story.call("get_var", HOMED, []) as Array).duplicate()
	all.append({"inst": inst.to_dict(), "family": family, "cycle": day})
	if all.size() > KEEPS:
		all = all.slice(all.size() - KEEPS)
	story.call("set_var", HOMED, all)


## The one in the yard: the newest who has slept a night there.
static func yard(story: Object, day: int) -> Dictionary:
	var out := {}
	for r: Dictionary in story.call("get_var", HOMED, []):
		if int(r.get("cycle", day)) < day:
			out = r
	return out


## Who comes up the road this morning: each in turn, but not the day she moved in.
static func visitor(rows: Array, n: int, day: int) -> Dictionary:
	var could := rows.filter(func(r: Dictionary) -> bool: return int(r.get("cycle", day)) < day)
	return could[n % could.size()] if not could.is_empty() else {}


## The ones you brought out live down the road, and come by in between. `built`: [[id, id]], a house each.
static func neighbors(built: Array, since: int) -> Array:
	var out: Array = []
	for pair: Array in built:
		for k in pair.size():
			var with := PonyInstance.create(StringName(String(pair[1 - k]))).display_name() if pair.size() == 2 else ""
			out.append({"id": String(pair[k]), "family": with, "cycle": since})
	return out


func _story() -> Object:
	return ranch.call("get_story")


func _var(k: String, d: Variant) -> Variant:
	return _story().call("get_var", k, d)


func _g(p: Vector3) -> Vector3:
	return ranch.call("_ground_point", p)


func _flat(p: Vector3) -> float:
	return Vector2(p.x - player.global_position.x, p.z - player.global_position.z).length()


func tick(phase: int, day: int) -> void:
	_day = day
	if _story() == null or not is_real(_story(), day):
		return
	var ledger: Object = (ranch.get("_game_state") as Object).get("ledger")
	if not bool(ledger.get("closed")) or int(ledger.get("balance")) > 0:
		ledger.call("shut", day)
		ranch.call("_push_balance")
	_stand_pots()
	_door_pony(phase < 2)
	if state == NONE and phase < 2 and int(_var("visit_day", -1)) < day and bool(ranch.call("scene_free")):
		var rows: Array = (_var(HOMED, []) as Array) + neighbors(_var(HomesScript.UP_VAR, []), int(_var(HomesScript.DAY_VAR, day)))
		var r := visitor(rows, int(_var("visit_n", 0)), day)
		if r.has("id") and StageActor.out_there(get_tree(), StringName(String(r.id))):
			r = {}
		if not r.is_empty() and _flat(_box()) < 45.0:
			_come(r)
	elif state == WAITS and phase >= 2:
		_go_home()


# --- the door --------------------------------------------------------------------------------------------

func _door_pony(on: bool) -> void:
	# (If you sent her, there is nopony at the door.)
	if (_var("delivered_ids", []) as Array).has(String(DoorPony)):
		on = false
	if on and derpy == null and StageActor.may_stand(DoorPony):
		var d: Transform3D = (ranch.call("first_sight") as Node3D).call("_door")
		derpy = StageActor.spawn(self, DoorPony, _g(d * Vector3(-2.2, 0, 1.6)))
		derpy.only_one(false)
		derpy.face(d * Vector3(0, 0, 12.0))
		derpy.express(&"happy", 0.0)
		derpy.clip(&"idle")
	elif not on and derpy != null:
		derpy.queue_free()
		derpy = null
	if derpy != null and _said_day < _day and _flat(derpy.global_position) < 7.0 and bool(ranch.call("scene_free")):
		_said_day = _day
		derpy.face(player.global_position)
		BarkScript.pop(derpy, DOOR_SAYS[_day % DOOR_SAYS.size()], 3.4, DoorPony)


# --- a visitor -------------------------------------------------------------------------------------------

func _box() -> Vector3:
	return (ranch.get_node(^"Buildings/Mailbox") as Node3D).global_position


## Down from town, round the market's corner, to the mailbox.
func _road() -> Array[Vector3]:
	var b := _box()
	return [_g(b + Vector3(19.0, 0, 7.0)), _g(b + Vector3(9.0, 0, 5.0)), _g(b + Vector3(2.4, 0, -1.6))]


func _come(r: Dictionary) -> void:
	_row = r
	state = COMES
	var road := _road()
	if r.has("id"):
		HomesScript.visiting = StringName(String(r.id))
	her = FamilyYard.show_pony(self, _inst(r), road[0])
	if not r.has("id"):
		Worn.put_on(her)
	her.set_physics_process(false)
	her.global_position = road[0]
	_walk(road, func() -> void:
		state = WAITS
		_turn(player.global_position)
		her.call("play_action", &"rear"))
	if not r.has("id") and not bool(_story().call("has_flag", "came_back")):
		_first(road)


static func _inst(r: Dictionary) -> PonyInstance:
	return PonyInstance.create(StringName(String(r.id))) if r.has("id") else PonyInstance.from_dict(r.inst)


## Nopony ever had. The camera goes to the road before you know why.
func _first(road: Array[Vector3]) -> void:
	_story().call("set_flag", "came_back")
	var spike := ranch.get("spike") as Node3D
	var end: Vector3 = road[2]
	var cin := Cinematic.shared(get_tree())
	await cin.play([
		{"from": _g(end + Vector3(-5.0, 0, 3.4)) + Vector3(0, 1.5, 0), "to": _g(end + Vector3(-4.2, 0, 3.0)) + Vector3(0, 1.4, 0),
			"look": road[1] + Vector3(0, 1.0, 0), "look_to": end + Vector3(0, 1.0, 0), "time": 5.2, "fov": 42.0},
		{"time": 3.4, "fov": 34.0, "ease": "hold",
			"setup": func() -> Dictionary: return {"from": spike.global_position + (end - spike.global_position).normalized() * 2.6 + Vector3(0, 0.95, 0), "look": spike.global_position + Vector3(0, 0.75, 0)},
			"call": func() -> void:
				spike.call("express", &"oh")
				spike.create_tween().tween_callback(func() -> void:
					cin.line("One came back.", &"spike")
					BarkScript.narrate(cin, &"spike", "One came back.")).set_delay(1.1)},
	], {"freeze": [player], "host": ranch})
	if is_instance_valid(spike):
		spike.call("express", &"glad")


func _turn(to: Vector3) -> void:
	var v := to - her.global_position
	her.rotation.y = 0.0
	(her.get("visuals") as Node3D).rotation.y = atan2(-v.x, -v.z)


func _walk(road: Array[Vector3], then: Callable) -> void:
	her.call("_play", &"trot")
	var tw := her.create_tween()
	for i in range(1, road.size()):
		var a := road[i - 1]
		var b := road[i]
		tw.tween_callback(_turn.bind(b))
		var n := maxi(1, int(a.distance_to(b)))
		for k in range(1, n + 1):
			tw.tween_property(her, "global_position", _g(a.lerp(b, float(k) / n)), a.distance_to(b) / n / TROT)
	tw.tween_callback(func() -> void:
		her.call("_play", &"idle")
		then.call())


func lead() -> Node3D:
	if state != WAITS:
		return null
	_lead.global_position = her.global_position
	return _lead


func offer(_p: Vector3) -> String:
	return "hi!" if state == WAITS and _flat(her.global_position) < 2.6 and not Cinematic.is_playing() else ""


func use() -> bool:
	if offer(player.global_position) == "":
		return false
	state = GOES
	_turn(player.global_position)
	her.call("play_action", &"rear")
	var n := int(_var("visit_n", 0))
	var lines := HI_NEIGHBOR if _row.has("id") else HI
	var say := lines[n % lines.size()]
	if say.contains("%s") and String(_row.family) == "":
		say = lines[2]
	BarkScript.pop(her, _cap(say % String(_row.family)) if say.contains("%s") else say, 3.2, StringName(her.name))
	SceneSound.play(ranch, &"okay_sparkle", -8.0)
	(ranch.get("_economy") as Object).call("grant", GIFT)
	var pots: Array = (_var("pots", []) as Array).duplicate()
	var c: Array = RecitalScript.colors_of(_inst(_row))
	if pots.size() < KEEPS:
		pots.append(String(c[0]) if not c.is_empty() else "ff8fb0")
		_story().call("set_var", "pots", pots)
	_story().call("set_var", "visit_n", n + 1)
	_story().call("set_var", "visit_day", _day)
	get_tree().create_timer(2.6, false).timeout.connect(_go_home)
	return true


static func _cap(s: String) -> String:
	return s.left(1).to_upper() + s.substr(1)


func _go_home() -> void:
	if her == null or not is_instance_valid(her):
		return
	state = GOES
	_story().call("set_var", "visit_day", _day)
	var road := _road()
	road.reverse()
	_walk(road, func() -> void:
		her.queue_free()
		her = null
		HomesScript.visiting = &""
		state = NONE)


## Along the front of the farmhouse, left and right of the door.
func _stand_pots() -> void:
	var want: Array = _var("pots", [])
	var house := ranch.get_node(^"Buildings/Farmhouse") as Building
	while _pots.size() < want.size():
		var i := _pots.size()
		var p := GameProps.make(&"flower_pot")
		GameProps.tint(p, Color(String(want[i])), 0.0)
		add_child(p)
		var x := (house.door_width * 0.5 + 1.0 + 0.85 * (i / 2)) * (1.0 if i % 2 == 0 else -1.0)
		p.global_position = _g(house.to_global(Vector3(x, 0, house.depth * 0.5 + 0.55)))
		p.rotation.y = i * 1.3
		_pots.append(p)
