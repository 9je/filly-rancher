extends Node3D
## AFTER YOU FOUND HER (docs/AREA_DEPTH.md 1).
##
## THE COUNTER. The next morning the Mayor has one out in front of the Depot, yellow cloth, a dish of
## sweets, a board of lost bunnies. Has anypony seen any animals? She puts 800 bits down. Take them and you
## have pointed. Walk away and you have not.
##   taken  the hall is swept, and empty. Nopony ever says a word to you about it.
##   left   the hall fills up, and Angel comes for you twice more:
## THE SPLINTER, a later day. A wolf has something in its foot. She pulls; you hold it still, which is done
## with your eyes: keep the middle of your view on its face. It shuffles about, and hens go by. Look away
## and it takes its foot back. Three pulls. What comes out is painted yellow.
## THE NIGHT COUNT, a later night. She counts them, and there is one too many. Somewhere in there is one
## that is not asleep, in ears it made itself. Softly: it hears you, and is off to another place. It has been a
## bunny, and a hen, and a wolf. It is a foal, and its tag is cut.
## If you have sent Fluttershy, it is Angel who pulls, and Angel who counts, with his bell.
##
## In the story: flags wood_sold / wood_kept, wood_splinter, wood_counted, wood_pack (docs/HEIST.md);
## var wood_day (when the last of these was).

const GameProps := preload("res://world/game_props.gd")
const Critters := preload("res://encounters/critters.gd")
const Bunnies := preload("res://encounters/visits/fluttershy_bunnies.gd")
const BarkScript := preload("res://ui/bark.gd")
const MayorScript := preload("res://encounters/scenes/mayor_intro.gd")
const GeneratorScript := preload("res://systems/pony_generator.gd")
const VisualsScript := preload("res://actors/pony/pony_visuals.gd")
const CabinetScript := preload("res://world/vanishing_cabinet.gd")
const ListScript := preload("res://world/everfree_list.gd")

const HER := &"fluttershy"
const BITS := 800
const SOLD := "wood_sold"
const KEPT := "wood_kept"
const SPLINTER := "wood_splinter"
const COUNTED := "wood_counted"
const PACK := "wood_pack"
## So far off her counter, and the answer is no.
const WALKS_OFF := 8.0
const NIGHT := 3

# The splinter: this near the middle of your view (degrees); how long one pull takes, how fast it goes.
const STEADY := 6.5
const PULLS := 3
const PULL_SECS: Array[float] = [2.3, 2.7, 3.1]
const LOSES := 1.5
const GRACE := 0.22
const WOLF := Vector2(-2.0, 161.4)
const YOU := Vector2(-2.0, 156.4)

# The count.
const FINDS := 1.9
const HEARS := 6.0
const LOUD := 2.6
const FOAL_SEED := 105

enum { OFF, COUNTER, HOLD, SEEK, BUSY }

var tale: Node3D
var deep: Node3D
var ranch: Node3D
var player: CharacterBody3D
var state := OFF
var mayor: Npc
var _stand: Node3D
var _bag: Node3D
var _met := false
var _day := 0
var _phase := 0
# The splinter.
var wolf: Node3D
var calm := 0.0
var pulls := 0
var slips := 0
var _off := 0.0
var _goal := WOLF
var _step_t := 1.5
var _hen_t := 4.0
var _splint: Node3D
var _fov := 0.0
var _t := 0.0
# The count.
var foal: Node3D
var stage_n := 0
var flights := 0
var _mask: Node3D
var _spot := Vector3.ZERO
var _hic := 2.0
var _moving := false
var _rng := RandomNumberGenerator.new()


func setup(tale_: Node3D) -> void:
	name = "EverfreeAfter"
	tale = tale_
	deep = tale.get("deep")
	ranch = tale.get("ranch")
	player = tale.get("player")
	_rng.seed = 8


func _story() -> Object:
	return tale.call("_story")


func _flag(id: String) -> bool:
	return bool(tale.call("_flag", id))


func sold() -> bool:
	return _flag(SOLD)


func _since() -> int:
	return _day - int(_story().call("get_var", "wood_day", _day))


func _done_today(flag: String) -> void:
	_story().call("set_flag", flag)
	_story().call("set_var", "wood_day", _day)


## Sent on the cart: she is never here again, and it is Angel who does it.
func she_is_here() -> bool:
	var sent: Array = ranch.call("_delivered_named_ids")
	return not sent.has(HER) and not sent.has(String(HER))


## What Angel is out on the road for, or "".
func calls() -> String:
	if not _flag(KEPT) or _since() < 1:
		return ""
	if not _flag(SPLINTER):
		return SPLINTER if _phase != NIGHT else ""
	if not _flag(COUNTED):
		return COUNTED if _phase == NIGHT else ""
	return ""


func lead() -> Node3D:
	if state == COUNTER and mayor != null and is_instance_valid(mayor):
		return _stand
	var a: Node3D = tale.get("angel")
	return a if a != null and calls() != "" and not bool(deep.get("inside")) else null


func card() -> String:
	return "The Mayor has a question" if state == COUNTER else "Angel wants you"


func tick(phase: int, day: int) -> void:
	_day = day
	_phase = phase
	if not _flag("wood_found") or state == BUSY:
		return
	if int(_story().call("get_var", "wood_day", -99)) == -99:
		_story().call("set_var", "wood_day", day)
	var decided := _flag(SOLD) or _flag(KEPT)
	if state == OFF and not decided and _since() >= 1 and phase != NIGHT and bool(ranch.call("scene_free")) and not bool(deep.get("inside")):
		_open_counter()
	elif state == COUNTER and phase == NIGHT and not _met:
		_close_counter()
	if mayor != null and state == OFF and player.global_position.distance_to(_stand.global_position) > 42.0:
		_close_counter()


# --- the counter ----------------------------------------------------------------------------------

func _ground(p: Vector3) -> Vector3:
	p.y = float(ranch.get("rnl_world").call("surface_at", p.x, p.z))
	return p


func _open_counter() -> void:
	var depot := ranch.get_node_or_null(^"Buildings/Depot") as Node3D
	if depot == null:
		return
	var f := depot.global_basis.z.normalized()
	var s := depot.global_basis.x.normalized()
	var at := _ground(depot.global_position + f * (float(depot.get("depth")) * 0.5 + 3.4) + s * 5.6)
	_stand = GameProps.make(&"ef_counter")
	add_child(_stand)
	_stand.global_position = at
	_stand.rotation.y = atan2(f.x, f.z)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.3, 1.1, 1.0)
	cs.shape = box
	cs.position.y = 0.55
	body.collision_layer = tale.LayersScript.PROPS
	body.collision_mask = 0
	body.add_child(cs)
	_stand.add_child(body)
	mayor = MayorScript.make_mayor(ranch, _ground(at - f * 1.15) + Vector3(0, 0.05, 0), player)
	mayor.set_mode_stand(mayor.global_position)
	MayorScript.wear(mayor, &"happy")
	_met = false
	state = COUNTER


func _close_counter() -> void:
	if mayor != null and is_instance_valid(mayor):
		mayor.queue_free()
	if _stand != null and is_instance_valid(_stand):
		_stand.queue_free()
	mayor = null
	_stand = null
	_bag = null
	_met = false
	state = OFF


func _says(text: String, secs: float, look := &"happy") -> void:
	Cinematic.shared(get_tree()).line(text, &"mayor")
	var act := MayorScript.face(mayor)
	if act != null:
		act.express(look)
		act.say(secs)


## The set to themselves: whoever stands about, and whoever has strolled in since the shot before.
func _clear(aside: Array, p: Vector3) -> void:
	var known := aside.map(func(h: Array) -> Object: return h[0])
	for h: Array in StageActor.clear_set(ranch, p, 11.0):
		if h[0] == mayor:
			mayor.visible = true
			mayor.process_mode = Node.PROCESS_MODE_INHERIT
		elif h[0] not in known:
			aside.append(h)


func _asks() -> void:
	state = BUSY
	_met = true
	var at := _stand.global_position
	var f := _stand.global_basis.z.normalized()
	var s := _stand.global_basis.x.normalized()
	var up := Vector3.UP
	var you := _ground(at + f * 1.75)
	ranch.call("_place_player", you + up * 0.04, atan2(f.x, f.z))
	var aside := []
	_clear(aside, at + f * 2.0)
	var cues := Node.new()
	add_child(cues)
	var after := func(secs: float, g: Callable) -> void:
		var tw := cues.create_tween()
		tw.tween_interval(secs)
		tw.tween_callback(g)
	var top := at + up * 1.04
	var them := at - f * 1.15
	# Somebunny came with you. It is behind you, and it is trying not to be.
	var bun: Node3D = tale.call("_bunny", Color(0.95, 0.86, 0.7))
	add_child(bun)
	bun.scale = Vector3.ONE * 1.4
	var hid := _ground(you + f * 1.0 + s * 0.3)
	bun.global_position = hid
	bun.rotation.y = atan2(-f.x, -f.z)
	var shots: Array = [
		{"from": you + f * 2.4 - s * 1.5 + up * 2.0, "to": you + f * 1.9 - s * 1.3 + up * 1.8, "look": them + up * 1.15, "time": 2.8, "fov": 42.0, "with_you": true,
			"call": func() -> void: after.call(0.5, func() -> void: _says("Such a quiet valley today.", 1.7))},
		{"from": them + f * 2.5 + s * 0.7 + up * 1.5, "to": them + f * 2.2 + s * 0.6 + up * 1.48, "look": them + up * 1.28, "time": 2.7, "fov": 34.0, "dof": "look",
			"call": func() -> void:
				_clear(aside, at + f * 2.0)
				after.call(0.4, func() -> void: _says("Seen any animals, dear?", 1.6))},
		{"from": top + f * 1.6 - s * 0.9 + up * 0.75, "to": top + f * 1.25 - s * 0.7 + up * 0.55, "look": top + up * 0.15 + s * 0.1, "time": 2.7, "fov": 40.0,
			"call": func() -> void:
				_clear(aside, at + f * 2.0)
				after.call(0.45, func() -> void:
					_bag = GameProps.make(&"bit_bag")
					add_child(_bag)
					_bag.scale = Vector3.ONE * 0.95
					_bag.global_position = top + up * 0.9 + s * 0.1
					_bag.rotation.y = _stand.rotation.y
					var tw := _bag.create_tween()
					tw.tween_property(_bag, "global_position", top + s * 0.1, 0.22).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
					tw.tween_callback(func() -> void:
						tale.call("_snd", "beach/coin", top, 2.0)
						tale.call("_snd", "strays/pat", top, 3.0)))
				after.call(0.9, func() -> void: _says("800 bits. You need only point.", 1.7, &"smug"))},
		# Two ears, over your back. They go down.
		{"from": hid + f * 2.2 + s * 1.3 + up * 0.8, "look": hid + up * 0.62, "time": 2.4, "fov": 42.0, "with_you": true,
			"call": func() -> void:
				_clear(aside, at + f * 2.0)
				after.call(0.7, func() -> void:
					tale.call("_snd", "strays/jingle", hid, -8.0)
					var tw := cues.create_tween().set_parallel()
					for e: String in ["EarL", "EarR"]:
						tw.tween_property(bun.get_node(e), "rotation:x", 1.35, 0.35).set_trans(Tween.TRANS_SINE)
					tw.tween_property(bun, "scale:y", 0.95, 0.35))},
	]
	await Cinematic.shared(get_tree()).play(shots, {"freeze": [player], "host": ranch})
	StageActor.restore_set(aside)
	cues.queue_free()
	if _bag == null:
		_bag = GameProps.make(&"bit_bag")
		add_child(_bag)
		_bag.scale = Vector3.ONE * 0.95
	_bag.global_position = top + s * 0.1
	bun.queue_free()
	state = COUNTER


func offer(p: Vector3) -> String:
	if state == COUNTER and _met and _bag != null and p.distance_to(_stand.global_position) < 3.2:
		return "point to the trees, for %d bits" % BITS
	return ""


func use() -> bool:
	if offer(player.global_position) == "":
		return false
	_point()
	return true


func _point() -> void:
	state = BUSY
	_done_today(SOLD)
	var at := _stand.global_position
	var f := _stand.global_basis.z.normalized()
	var s := _stand.global_basis.x.normalized()
	var up := Vector3.UP
	var them := at - f * 1.15
	var top := at + up * 1.04
	var you := _ground(at + f * 1.75)
	var to: Vector3 = (deep.get("MOUTH") as Vector3) - you
	ranch.call("_place_player", you + up * 0.04, atan2(-to.x, -to.z))
	var bag := _bag
	_bag = null
	var cues := Node.new()
	add_child(cues)
	var after := func(secs: float, g: Callable) -> void:
		var tw := cues.create_tween()
		tw.tween_interval(secs)
		tw.tween_callback(g)
	var away := Vector3(to.x, 0, to.z).normalized()
	var aside := []
	_clear(aside, you)
	if is_instance_valid(bag):
		bag.global_position = top - s * 0.7
	await Cinematic.shared(get_tree()).play([
		# You, looking at the trees.
		{"from": you + away * 2.3 + up * 1.3 + away.cross(up) * 0.7, "look": you + up * 1.2, "time": 2.0, "fov": 40.0, "with_you": true},
		# Up over the roofs, and there they are.
		{"from": you - away * 3.4 + up * 2.6, "to": you - away * 6.0 + up * 14.0, "look": you + away * 14.0 + up * 1.6, "look_to": you + away * 70.0 + up * 3.0, "time": 3.2, "fov": 44.0, "with_you": true,
			"call": func() -> void:
				_clear(aside, you)
				after.call(0.4, func() -> void: _says("The trees! Of course.", 1.4))},
		{"from": them + f * 2.4 + s * 0.6 + up * 1.5, "look": them + up * 1.25, "time": 3.0, "fov": 36.0, "dof": "look",
			"call": func() -> void:
				_clear(aside, you)
				after.call(0.3, func() -> void: _says("Thank you, dear. Do have a sweet.", 1.9, &"grin"))
				after.call(0.8, func() -> void: tale.call("_snd", "sight/acres_tune", top, -7.0))},
	], {"freeze": [player], "host": ranch})
	StageActor.restore_set(aside)
	cues.queue_free()
	if is_instance_valid(bag):
		var tw := bag.create_tween()
		tw.tween_property(bag, "global_position", you + up * 0.8, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(bag.queue_free)
	(ranch.get("_economy") as Object).call("grant", BITS)
	ranch.call("_toast", "+%d bits" % BITS)
	tale.call("_snd", "beach/coin", you, 2.0)
	state = OFF
	tale.call("lay_the_hall")


## Away from her counter, and nothing said.
func _say_nothing() -> void:
	state = OFF
	_done_today(KEPT)
	var bag := _bag
	_bag = null
	BarkScript.pop(mayor, "Not one? What a shame.", 3.0, &"mayor")
	MayorScript.wear(mayor, &"deadpan")
	if is_instance_valid(bag):
		var tw := bag.create_tween()
		tw.tween_interval(0.6)
		tw.tween_property(bag, "position:y", bag.position.y - 0.9, 0.3).set_ease(Tween.EASE_IN)
		tw.tween_callback(bag.queue_free)
	# It has been behind you all this time. It would like you to know.
	var bun: Node3D = tale.call("_bunny", Color(0.95, 0.86, 0.7))
	add_child(bun)
	bun.scale = Vector3.ONE * 1.4
	var from := _ground(player.global_position + player.global_basis.z * 0.1 + Vector3(1.1, 0, 0.6))
	bun.global_position = from
	tale.call("_snd", "strays/jingle", from, 2.0)
	var way := (deep.get("MOUTH") as Vector3) - from
	way.y = 0.0
	way = way.normalized()
	bun.rotation.y = atan2(-(player.global_position - from).x, -(player.global_position - from).z)
	var tw := bun.create_tween()
	for k in 3:
		tw.tween_property(bun, "position:y", from.y + 0.45, 0.13).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
		tw.tween_property(bun, "position:y", from.y, 0.13).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(0.5)
	tw.tween_callback(func() -> void: bun.rotation.y = atan2(-way.x, -way.z))
	tw.tween_method(func(k: float) -> void:
		var p := _ground(from + way * 16.0 * k)
		bun.global_position = p + Vector3(0, absf(sin(k * PI * 13.0)) * 0.45, 0), 0.0, 1.0, 3.4)
	tw.tween_callback(bun.queue_free)
	tale.call("lay_the_hall")


# --- in the hall ------------------------------------------------------------------------------------

func _at(x: float, z: float, up := 0.0) -> Vector3:
	return deep.call("at", x, z, up)


func _process(delta: float) -> void:
	if player == null:
		return
	_t += delta
	if state == COUNTER and not Cinematic.is_playing():
		var d := player.global_position.distance_to(_stand.global_position)
		if not _met and d < 4.6 and player.is_on_floor() and bool(ranch.call("scene_free")):
			_asks()
		elif _met and d > WALKS_OFF:
			_say_nothing()
	elif state == HOLD and not Cinematic.is_playing():
		_hold(delta)
	elif state == SEEK:
		_seek(delta)


## You have come up the hall, and he has brought you for something.
func arrive() -> void:
	match calls():
		SPLINTER:
			_splinter()
		COUNTED:
			_count()


func _her(at: Vector3, toward: Vector3) -> StageActor:
	if not she_is_here():
		return null
	var a := StageActor.spawn(self, HER, at)
	FluttershyHi._trim_lashes(a)
	a.face(toward)
	return a


## The board in its foot: further out with every pull.
func _set_splint(k: float) -> void:
	if is_instance_valid(_splint):
		_splint.position = Vector3(0, -0.36, 0.1) + Vector3(0, -0.13, 0.10) * k


func _splinter() -> void:
	state = BUSY
	tale.set("_busy", true)
	var pack: Array = tale.get("_pack")
	wolf = pack[2]
	var up := Vector3.UP
	var at := _at(WOLF.x, WOLF.y)
	wolf.set_physics_process(false)
	wolf.set("dozes", false)
	wolf.global_position = at
	wolf.rotation.y = PI
	wolf.set("paw", 1.0)
	wolf.call("led", Vector3(0, 0, -1), 0.0, 0.016, 60.0)
	_splint = GameProps.make(&"ef_splinter")
	(wolf.get("parts")["ShinFR"] as Node3D).add_child(_splint)
	_splint.rotation = Vector3(2.5, 0.0, 0.25)
	_set_splint(0.0)
	var her := _her(_at(WOLF.x + 1.5, WOLF.y - 1.5, 0.05), at)
	tale.call("_have_angel")
	var angel: Node3D = tale.get("angel")
	var his := _at(WOLF.x + (-1.5 if her != null else 1.0), WOLF.y - 1.5, 0.05)
	angel.global_position = his
	angel.rotation.y = PI + (0.5 if her != null else -0.6)
	var you := _at(YOU.x, YOU.y, 0.05)
	ranch.call("_place_player", you, PI)
	var foot := func() -> Vector3: return (_splint as Node3D).global_position
	var say := func(take: String, text: String) -> void:
		if her != null:
			her.speak("fluttershy/wood_" + take, text, Cinematic.shared(get_tree()))
	var cues := Node.new()
	add_child(cues)
	var after := func(secs: float, g: Callable) -> void:
		var tw := cues.create_tween()
		tw.tween_interval(secs)
		tw.tween_callback(g)
	await Cinematic.shared(get_tree()).play([
		{"from": you + Vector3(1.6, 2.2, -3.0), "to": you + Vector3(1.4, 2.0, -2.2), "look": at + up * 1.2, "time": 3.0, "fov": 46.0, "with_you": true,
			"call": func() -> void: after.call(0.9, func() -> void: say.call("hurt", "She won't let me near it."))},
		{"time": 3.0, "fov": 34.0, "dof": "look",
			"setup": func() -> Dictionary:
				var p: Vector3 = foot.call()
				return {"from": p + Vector3(-0.9, 0.35, -1.7), "to": p + Vector3(-0.75, 0.25, -1.35), "look": p},
			"call": func() -> void:
				tale.call("_snd", "everfree/fall", at, -3.0)
				Bunnies._tap(angel, 2)},
		{"time": 3.0, "fov": 34.0, "dof": "look",
			"setup": func() -> Dictionary:
				var e := face_of(wolf)
				return {"from": e + Vector3(-0.75, 0.15, -2.9), "to": e + Vector3(-0.55, 0.1, -2.4), "look": e},
			"call": func() -> void: after.call(0.3, func() -> void: say.call("eyes", "Look her in the eyes. Please."))},
	], {"freeze": [player], "host": ranch})
	cues.queue_free()
	calm = 0.0
	pulls = 0
	slips = 0
	_off = 0.0
	_goal = WOLF
	_step_t = 1.6
	_hen_t = 5.0
	ranch.call("_place_player", you, PI)
	player.set_physics_process(false)
	player.velocity = Vector3.ZERO
	tale.call("_teach", 4, "Hold her eyes")
	_who = her
	state = HOLD


var _who: StageActor = null


## How far off the middle of your view its face is, in degrees.
func off_her_eyes() -> float:
	var cam := get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(wolf):
		return 180.0
	return rad_to_deg((-cam.global_basis.z).angle_to(face_of(wolf) - cam.global_position))


static func face_of(w: Node3D) -> Vector3:
	var h: Node3D = w.get("parts")["Head"]
	return h.global_position + h.global_basis.z * 0.2


## One frame of it: `off` degrees from its face. Returns "pull" or "slip" when there is one.
func hold_step(off: float, delta: float) -> String:
	if off < STEADY:
		_off = 0.0
		calm += delta / PULL_SECS[mini(pulls, PULLS - 1)]
		if calm >= 1.0:
			pulls += 1
			calm = 0.0
			return "pull"
	else:
		_off += delta
		if _off > GRACE:
			calm -= delta * LOSES / PULL_SECS[mini(pulls, PULLS - 1)]
			if calm < -0.55:
				calm = 0.0
				if pulls > 0:
					pulls -= 1
					slips += 1
					return "slip"
	return ""


func _hold(delta: float) -> void:
	var o: Vector3 = deep.get("o")
	# It would rather be somewhere else.
	_step_t -= delta
	if _step_t <= 0.0:
		_step_t = _rng.randf_range(1.5, 2.6) - 0.25 * pulls
		_goal = Vector2(WOLF.x + _rng.randf_range(-2.3, 2.3), WOLF.y + _rng.randf_range(-0.5, 0.8))
	var p := Vector2(wolf.global_position.x - o.x, wolf.global_position.z - o.z)
	var to := _goal - p
	var v := clampf(to.length() * 2.0, 0.0, 1.5 + 0.45 * pulls)
	p += to.normalized() * minf(v * delta, to.length())
	wolf.set("_look", lerpf(float(wolf.get("_look")), clampf(-calm, 0.0, 0.5) * 1.6 * signf(to.x), clampf(delta * 5.0, 0.0, 1.0)))
	var yaw := (player.global_position - wolf.global_position)
	wolf.call("led", yaw, 0.0, delta)
	wolf.set("_stride", float(wolf.get("_stride")) + v * delta * 2.2)
	wolf.global_position = Vector3(o.x + p.x, float(tale.call("floor_at", o.x + p.x, o.z + p.y)), o.z + p.y)
	# She stays by the foot.
	if is_instance_valid(_who):
		var by := wolf.global_position + Vector3(1.45, 0.02, -1.35)
		_who.global_position = _who.global_position.lerp(by, clampf(delta * 3.0, 0.0, 1.0))
		_who.face(wolf.global_position)
	# Somebody has to go by, just now, singing.
	_hen_t -= delta
	if _hen_t <= 0.0:
		_hen_t = _rng.randf_range(4.5, 7.0)
		_hen_by()
	var did := hold_step(off_her_eyes(), delta)
	_set_splint(pulls + clampf(calm, 0.0, 1.0) * 0.6)
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		var want := 13.0 * clampf(calm, 0.0, 1.0)
		var next := lerpf(_fov, want, clampf(delta * 5.0, 0.0, 1.0))
		cam.fov -= next - _fov
		_fov = next
	if did == "pull":
		tale.call("_snd", "strays/pop", wolf.global_position, 2.0)
		tale.call("_snd", "strays/creak", wolf.global_position, -4.0)
		wolf.set("_shake", 0.5)
		if is_instance_valid(_who):
			_who.squash(Vector3(0, 0, 1), 0.2, 0.3)
		if pulls >= PULLS:
			_out()
	elif did == "slip":
		tale.call("_snd", "everfree/rise", wolf.global_position, -4.0)
		tale.call("_snd", "strays/pat", wolf.global_position, 0.0)


func _hen_by() -> void:
	var hen := Critters.chicken([Color(0.97, 0.95, 0.9), Color(0.62, 0.36, 0.2), Color(0.9, 0.7, 0.35)][_rng.randi() % 3])
	add_child(hen)
	hen.scale = Vector3.ONE * 1.7
	var side := -1.0 if _rng.randf() < 0.5 else 1.0
	var a := _at(WOLF.x + side * 6.0, 159.0)
	var b := _at(WOLF.x - side * 6.0, 158.6)
	hen.global_position = a
	hen.rotation.y = atan2(-(b - a).x, -(b - a).z)
	tale.call("_snd", "strays/jingle", a, 2.0)
	var tw := hen.create_tween()
	tw.tween_method(func(k: float) -> void:
		var p := a.lerp(b, k)
		hen.global_position = Vector3(p.x, float(tale.call("floor_at", p.x, p.z)) + absf(sin(k * 40.0)) * 0.12, p.z), 0.0, 1.0, 2.1)
	tw.tween_callback(hen.queue_free)


func _let_go_of_view() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		cam.fov += _fov
	_fov = 0.0


func _out() -> void:
	state = BUSY
	_let_go_of_view()
	var up := Vector3.UP
	var o: Vector3 = deep.get("o")
	var at := wolf.global_position
	var fell := _at(at.x - o.x + 0.35, at.z - o.z - 1.35, 0.26)
	wolf.set("paw", 0.0)
	wolf.set("_look", 0.0)
	wolf.call("led", player.global_position - at, 0.0, 0.016, 60.0)
	_splint.reparent(self)
	_splint.global_position = fell
	_splint.rotation = Vector3(-PI * 0.5, 0.5, 0.0)
	_splint.scale = Vector3.ONE * 1.25
	var you := _at(YOU.x, YOU.y, 0.05)
	ranch.call("_place_player", you, PI)
	var her := _who
	var cues := Node.new()
	add_child(cues)
	var after := func(secs: float, g: Callable) -> void:
		var tw := cues.create_tween()
		tw.tween_interval(secs)
		tw.tween_callback(g)
	var by := you + Vector3(-0.15, 0, 3.0)
	await Cinematic.shared(get_tree()).play([
		# Out. It is a bit of somepony's fence, or cart.
		{"from": fell + Vector3(-0.7, 1.1, -1.5), "to": fell + Vector3(-0.35, 0.9, -0.95), "look": fell, "time": 3.4, "fov": 38.0,
			"call": func() -> void:
				tale.call("_snd", "strays/pat", fell, 4.0)
				after.call(1.2, func() -> void: tale.call("_snd", "sight/acres_low", fell, -4.0))
				after.call(1.0, func() -> void:
					if her != null:
						her.face(fell)
						her.speak("fluttershy/wood_paint", "It's painted.", Cinematic.shared(get_tree())))},
		# All four feet down. Then over to you, slowly, all of it.
		{"from": you + Vector3(3.3, 1.8, 0.6), "to": you + Vector3(2.9, 1.6, 0.9), "look": you + Vector3(0, 1.1, 1.4), "time": 5.0, "fov": 46.0, "with_you": true,
			"call": func() -> void:
				var from := wolf.global_position
				var tw := cues.create_tween()
				tw.tween_method(func(k: float) -> void:
					var p := from.lerp(by, k)
					wolf.call("led", by - from, 1.6 * (1.0 - k) + 0.2, 0.016)
					wolf.global_position = Vector3(p.x, float(tale.call("floor_at", p.x, p.z)), p.z), 0.0, 1.0, 2.3)
				# Its forehead, on yours.
				tw.tween_method(func(k: float) -> void:
					wolf.set("_low", k)
					wolf.call("_pose"), 0.0, 1.0, 0.8).set_trans(Tween.TRANS_SINE)
				tw.tween_callback(func() -> void:
					tale.call("_snd", "strays/pat", by, -2.0)
					player.call("play_once", &"nod"))},
	], {"freeze": [player], "host": ranch})
	cues.queue_free()
	player.set_physics_process(true)
	wolf.set("_low", 0.0)
	_done_today(SPLINTER)
	if her != null:
		her.queue_free()
	_who = null
	tale.call("no_angel")
	await tale.call("_walk_out", "Angel will come again, one night")
	_splint.queue_free()
	(tale.get("turn") as Node3D).call("lie_at_the_gate", tale.get("_pack"))
	state = OFF
	tale.set("_busy", false)


# --- the night count ----------------------------------------------------------------------------------

## A foal, as anypony's are. Nopony you know.
func _make_foal() -> Node3D:
	var n := Node3D.new()
	n.name = "OneTooMany"
	add_child(n)
	var look: PonyLook = GeneratorScript.generate(FOAL_SEED, {"foal": true, "race": &"earth"})
	var body := VisualsScript.build(load("res://data/ponies/%s.tres" % look.donor) as PonyData)
	if body != null:
		n.add_child(body)
		PonyPaint.apply(body, look)
	var tag := GameProps.make(&"home_tag")
	n.add_child(tag)
	tag.name = "Tag"
	tag.scale = Vector3.ONE * 0.62
	tag.position = Vector3(0, 0.5, -0.42)
	tag.rotation.y = PI
	return n


const MASKS: Array[StringName] = [&"ef_ears", &"ef_comb", &"ef_twigs"]


func _dress(i: int) -> void:
	if is_instance_valid(_mask):
		_mask.queue_free()
	_mask = GameProps.make(MASKS[i])
	foal.add_child(_mask)
	_mask.scale = Vector3.ONE * 0.8
	_mask.rotation.y = PI


func _head_of(n: Node3D) -> Vector3:
	var sks := n.find_children("*", "Skeleton3D", true, false)
	if not sks.is_empty():
		var sk := sks[0] as Skeleton3D
		var sum := Vector3.ZERO
		var k := 0
		for b: String in ["LeftEye", "RightEye"]:
			var i := sk.find_bone(b)
			if i >= 0:
				sum += (sk.global_transform * sk.get_bone_global_pose(i)).origin
				k += 1
		if k > 0:
			return sum / k
	return n.global_position + Vector3(0, 0.75, 0)


## The first two times it is in among the others; the last, between the paws of the one by the step.
func _next_spot(i: int) -> Vector3:
	if i == 2:
		var w: Node3D = (tale.get("_pack") as Array)[2]
		return w.global_position + w.global_basis.z * 1.95
	var beds: Array = (tale.get("hall") as Node3D).get("beds")
	var o: Vector3 = deep.get("o")
	var best := _at(WOLF.x - 4.0, 158.0)
	var score := -99.0
	for k in 160:
		var x := _rng.randf_range(2.8, 6.6) * (1.0 if _rng.randf() < 0.5 else -1.0)
		var z := _rng.randf_range(153.0, 163.5)
		var at := _at(WOLF.x + x, z)
		if at.y - o.y > 1.9:
			continue
		var gap := 9.0
		for b: Vector3 in beds:
			gap = minf(gap, Vector2(b.x - at.x, b.z - at.z).length())
		var far := minf(at.distance_to(player.global_position), 7.0) + minf(at.distance_to(foal.global_position), 5.0)
		var s := minf(gap, 1.1) * 12.0 + far
		if s > score:
			score = s
			best = at
	return best


func _count() -> void:
	state = BUSY
	tale.set("_busy", true)
	var cx := WOLF.x
	var up := Vector3.UP
	deep.set("gloom", 0.35)
	foal = _make_foal()
	stage_n = 0
	flights = 0
	_dress(0)
	_spot = _next_spot(0)
	_lie_down()
	var her := _her(_at(cx + 1.5, 163.2, 0.05), _at(cx - 4.0, 155.0))
	_who = her
	tale.call("_have_angel")
	var angel: Node3D = tale.get("angel")
	angel.global_position = _at(cx - 0.6, 163.2, 0.05)
	angel.rotation.y = 0.0
	var you := _at(cx, 156.6, 0.05)
	ranch.call("_place_player", you, PI)
	var sheet: Node3D = (tale.get("hall") as Node3D).get("sheet")
	var page := sheet.global_position + up * 0.62 if is_instance_valid(sheet) else _at(cx, 165.0, 0.6)
	var cues := Node.new()
	add_child(cues)
	var after := func(secs: float, g: Callable) -> void:
		var tw := cues.create_tween()
		tw.tween_interval(secs)
		tw.tween_callback(g)
	var say := func(take: String, text: String) -> void:
		if her != null:
			her.speak("fluttershy/wood_" + take, text, Cinematic.shared(get_tree()))
	await Cinematic.shared(get_tree()).play([
		{"from": you + Vector3(1.8, 3.0, -4.0), "to": you + Vector3(1.4, 2.6, -2.6), "look": _at(cx, 163.0, 1.0), "time": 3.8, "fov": 50.0, "with_you": true,
			"call": func() -> void:
				for k in 5:
					after.call(0.3 + 0.5 * k, func() -> void:
						Bunnies._tap(angel, 1)
						tale.call("_snd", "strays/jingle", angel.global_position, -2.0))
				after.call(0.5, func() -> void: say.call("n104", "One hundred and four..."))
				after.call(2.4, func() -> void: say.call("n105", "One hundred and five."))},
		{"from": page + Vector3(0.3, 0.25, -1.5), "to": page + Vector3(0.2, 0.1, -1.2), "look": page - up * 0.1, "time": 2.6, "fov": 42.0},
		{"from": _at(cx + 0.3, 160.6, 1.35), "look": _at(cx + 0.45, 163.3, 0.95), "time": 3.4, "fov": 42.0, "dof": "look",
			"call": func() -> void:
				if her != null:
					her.face(you)
				after.call(0.3, func() -> void: say.call("toomany", "That's one too many."))
				after.call(1.0, func() -> void: tale.call("_snd", "strays/pop", _spot, 0.0))},
		{"from": _at(cx + 0.4, 164.5, 2.6), "to": _at(cx + 0.2, 163.6, 2.8), "look": _at(cx, 155.0, 0.4), "time": 3.0, "fov": 58.0,
			"call": func() -> void: after.call(0.3, func() -> void: say.call("softly", "Softly. They're all asleep."))},
	], {"freeze": [player], "host": ranch})
	cues.queue_free()
	tale.call("_teach", 5, "Listen for the hiccup")
	tale.set("_busy", false)
	_hic = 1.0
	state = SEEK


func _lie_down() -> void:
	foal.global_position = Vector3(_spot.x, float(tale.call("floor_at", _spot.x, _spot.z)) + 0.02, _spot.z)
	var d := _at(WOLF.x, 158.0) - foal.global_position
	foal.rotation.y = atan2(-d.x, -d.z)
	CabinetScript._act(foal, &"lie")
	_moving = false


func _seek(delta: float) -> void:
	if not is_instance_valid(foal):
		return
	if is_instance_valid(_mask):
		var h := _head_of(foal)
		_mask.global_position = h + Vector3(0, [0.17, 0.13, 0.03][stage_n], 0) - foal.global_basis.z * [-0.08, -0.05, 0.2][stage_n]
	if _moving or Cinematic.is_playing():
		return
	# It cannot help it.
	_hic -= delta
	if _hic <= 0.0:
		_hic = 2.7
		tale.call("_snd", "strays/pop", foal.global_position, 5.0)
		var tw := foal.create_tween()
		tw.tween_property(foal, "scale", Vector3(0.94, 1.16, 0.94), 0.07)
		tw.tween_property(foal, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var d := Vector2(foal.global_position.x - player.global_position.x, foal.global_position.z - player.global_position.z).length()
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	if d < HEARS and speed > LOUD:
		# Somepony is running.
		flights += 1
		_off_it_goes(false)
	elif d < FINDS:
		if stage_n < 2:
			_off_it_goes(true)
		else:
			_found_it()


## Up, and through the lot of them, and down again somewhere else. As something else, if you had it.
func _off_it_goes(found: bool) -> void:
	_moving = true
	var from := foal.global_position
	tale.call("_snd", "visits/scramble", from, 3.0)
	tale.call("_snd", "strays/jingle", from, 0.0)
	if found:
		stage_n += 1
	_spot = _next_spot(stage_n)
	CabinetScript._act(foal, &"gallop")
	var mid := _at(WOLF.x, clampf((from.z + _spot.z) * 0.5 - (deep.get("o") as Vector3).z, 154.0, 162.0))
	var c := Curve3D.new()
	c.add_point(from, Vector3.ZERO, (mid - from) * 0.4)
	c.add_point(mid, (from - _spot) * 0.2, (_spot - from) * 0.2)
	c.add_point(_spot, (mid - _spot) * 0.4)
	var long := c.get_baked_length()
	var tw := foal.create_tween()
	tw.tween_method(func(k: float) -> void:
		var p := c.sample_baked(k * long)
		var q := c.sample_baked(minf(long, k * long + 0.3))
		if q.distance_to(p) > 0.05:
			foal.rotation.y = atan2(-(q - p).x, -(q - p).z)
		foal.global_position = Vector3(p.x, float(tale.call("floor_at", p.x, p.z)) + 0.02, p.z), 0.0, 1.0, maxf(0.7, long / 6.5))
	tw.tween_callback(func() -> void:
		if found:
			_dress(stage_n)
		_lie_down()
		_hic = 1.6
		tale.call("_snd", "strays/pat", _spot, -2.0))


func _found_it() -> void:
	state = BUSY
	tale.set("_busy", true)
	var up := Vector3.UP
	var at := foal.global_position
	var w: Node3D = (tale.get("_pack") as Array)[2]
	var d := player.global_position - at
	d.y = 0.0
	d = d.normalized() if d.length() > 0.2 else Vector3(0, 0, -1)
	# From the open side of it, whichever way you came.
	d = (d + (at - w.global_position).normalized() * 0.6)
	d.y = 0.0
	d = d.normalized()
	var o: Vector3 = deep.get("o")
	var you := _at(at.x + d.x * 1.9 - o.x, at.z + d.z * 1.9 - o.z, 0.05)
	ranch.call("_place_player", you, atan2(d.x, d.z))
	foal.rotation.y = atan2(-d.x, -d.z)
	var side := d.cross(up)
	var her := _who
	var sheet: Node3D = (tale.get("hall") as Node3D).call("stand_list", 3, tale.call("_coat"))
	var page := sheet.global_position + up * 0.62
	var cues := Node.new()
	add_child(cues)
	var after := func(secs: float, g: Callable) -> void:
		var tw := cues.create_tween()
		tw.tween_interval(secs)
		tw.tween_callback(g)
	var say := func(take: String, text: String) -> void:
		if her != null:
			her.speak("fluttershy/wood_" + take, text, Cinematic.shared(get_tree()))
	if her != null:
		her.global_position = _at(at.x - o.x - side.x * 1.6 + d.x * 0.7, at.z - o.z - side.z * 1.6 + d.z * 0.7, 0.05)
		her.face(at)
	var head := _head_of(foal)
	await Cinematic.shared(get_tree()).play([
		# One eye, behind the twigs.
		{"from": head + d * 1.35 + up * 0.3, "to": head + d * 1.1 + up * 0.22, "look": head, "time": 2.4, "fov": 38.0, "dof": "look",
			"call": func() -> void: after.call(1.2, func() -> void: tale.call("_snd", "strays/pop", at, 4.0))},
		# Well. That is that, then.
		{"from": at + d * 2.0 + side * 1.0 + up * 1.0, "to": at + d * 1.8 + side * 0.9 + up * 0.95, "look": at + up * 0.6, "time": 3.6, "fov": 40.0,
			"call": func() -> void:
				CabinetScript._act(foal, &"idle")
				if is_instance_valid(_mask):
					var m := _mask
					var tw := cues.create_tween()
					tw.tween_property(m, "global_position", at + d * 0.65 - side * 0.35 + up * 0.08, 0.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
					tw.parallel().tween_property(m, "rotation", Vector3(-1.4, 0.6, 0.3), 0.4)
					tw.tween_callback(func() -> void: tale.call("_snd", "strays/pat", at, 0.0))
				after.call(1.0, func() -> void: say.call("chicken", "Were you the chicken, too?"))},
		# Its tag. The cord is cut. Somepony has bitten it.
		{"from": at + d * 1.25 + up * 0.62, "to": at + d * 1.0 + up * 0.58, "look": at + d * 0.35 + up * 0.52, "time": 2.4, "fov": 36.0, "dof": "look",
			"call": func() -> void: after.call(0.4, func() -> void: tale.call("_snd", "sight/acres_low", at, -6.0))},
		{"from": page + Vector3(0.12, 0.0, -1.35), "to": page + Vector3(0.05, -0.28, -0.95), "look": page - up * 0.2, "look_to": page - up * 0.38, "time": 3.6, "fov": 42.0,
			"call": func() -> void:
				after.call(0.5, func() -> void:
					ListScript.draw_in(sheet, "foal", Color.WHITE, false)
					ListScript.jump_drawn(sheet, "foal")
					tale.call("_snd", "strays/pat", page, 0.0))
				after.call(1.7, func() -> void:
					ListScript.tick_her(sheet, "foal")
					tale.call("_snd", "strays/jingle", page, 2.0))},
		# Back down between the paws. The big head comes round it.
		{"from": at + d * 3.0 + side * 1.5 + up * 1.7, "to": at + d * 3.6 + side * 1.9 + up * 2.2, "look": w.global_position.lerp(at, 0.6) + up * 0.5, "time": 4.6, "fov": 44.0, "with_you": true,
			"call": func() -> void:
				if is_instance_valid(_mask):
					_mask.queue_free()
				CabinetScript._act(foal, &"lie")
				foal.rotation.y = atan2(d.x, d.z) + 0.5
				after.call(0.6, func() -> void: say.call("hundredfive", "One hundred and five."))},
	], {"freeze": [player], "host": ranch})
	cues.queue_free()
	_done_today(COUNTED)
	_story().call("set_flag", PACK)
	deep.set("gloom", 0.0)
	if her != null:
		her.queue_free()
	_who = null
	tale.call("no_angel")
	await tale.call("_walk_out", "They know you now")
	state = OFF
	tale.set("_busy", false)


## It lives there, now.
func stays() -> void:
	if not _flag(COUNTED) or is_instance_valid(foal):
		return
	foal = _make_foal()
	var w: Node3D = (tale.get("_pack") as Array)[2]
	foal.global_position = w.global_position + w.global_basis.z * 1.95
	foal.rotation.y = w.rotation.y + 0.5
	CabinetScript._act(foal, &"lie")
