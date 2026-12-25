extends Node3D
## THE CRUSADERS CAMP OUT (2026-12-25; docs/SHOW_MOMENTS.md section 11, "Sleepless in Ponyville"). The evenings were the emptiest
## part of a day (scenes/test/human_days.gd): from dusk on there is a small tent and a fire somewhere on your way, and a tune.
##
## THE FIRE   E and you sit down with them. A tale (world/camp_tales.gd): one of them begins, you say what comes next with a card,
##            and it comes up as a shadow on the tent. They laugh, or go quiet, or are in the tent before you have seen them get up.
##            Two a night. Marshmallows for as long as you like. Back, or a jump, and you are up again.
## NEXT DAY   What was told last lies by your door, once, till dusk (Left, below).
## RAIN       The fire is under a sheet on four sticks. They are not. (There is a sun on the sheet. Nopony says where they got it.)
## WHICH      From Day 3 on, any night that is nopony's story: not the bear's, not one the late cart is out for till it is gone (or it
##            has been let go by), not one the board in the barn has a job for, not in a storm, and no more once Tumble has gone up.
##            It is no story of the calendar and takes nopony's morning.
## WHO        One that was sent has a log all the same, and her helmet is on it. With one of them left one log is taken. With none
##            the fire is out.
##
## In the story: camp_told ([ids], round and round), camp_left ({id, pic, day}: what lies by your door the day after).

const GameProps := preload("res://world/game_props.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const SolidScript := preload("res://world/appleloosa.gd")
const WorldStateScript := preload("res://systems/world_state.gd")
const ReaderScript := preload("res://systems/reader.gd")
const BarkScript := preload("res://ui/bark.gd")
const NightLightsScript := preload("res://world/night_lights.gd")
const CrittersScript := preload("res://encounters/critters.gd")
const Crusaders := preload("res://world/crusaders.gd")
const Jobs := preload("res://world/crusade_jobs.gd")
const Tales := preload("res://world/camp_tales.gd")
const CardsScript := preload("res://ui/tale_cards.gd")
const SHEET := preload("res://assets/textures/tale_shadows.png")

const CREW: Array[StringName] = [&"applebloom", &"sweetiebelle", &"scootaloo"]
const FIRST_DAY := 2
const NEAR := 74.0
const FAR := 104.0
## You have been this near tonight's: it stays where it is.
const KNOWN := 34.0
## Open ground 8 m across (data/open_ground.bytes) in or by the squares that had nothing at night (human_days.gd DAYQUIET), and
## which way the tent's side looks.
const SPOTS: Array[Array] = [[Vector2(-89.0, 26.0), 1.18], [Vector2(-60.0, -20.0), 1.18], [Vector2(-75.0, 62.0), 4.32], [Vector2(25.0, 53.0), 4.71],
	# (Over the river and up north there was none: for 234 s of 260 with nothing to do on Day 8 the nearest was too far off.)
	[Vector2(77.0, -38.0), 3.6], [Vector2(119.0, 23.0), 4.6], [Vector2(20.0, -104.0), 0.0], [Vector2(78.0, -103.0), 5.4]]
const TENT := Vector2(0.0, -3.3)
## The logs: yours, and theirs.
const YOURS := Vector2(-1.0, 2.45)
const LOGS: Array[Array] = [[Vector2(-3.0, -0.5), 1.3], [Vector2(2.9, -0.7), -1.3], [Vector2(2.5, 1.35), -0.8]]
const SEAT := 0.44
const ASIDE := 0.32
const MOUTH := Vector2(2.7, -3.3)
const A_NIGHT := 2
const CALL_EVERY := 15.0
const SND := "res://assets/audio/scenes/"
const SOUNDS: Array[String] = ["camp/fire.wav", "camp/tune.wav", "camp/twig.wav", "camp/eek.wav", "camp/sizzle.wav", "camp/whoof.wav", "camp/blow.wav", "camp/who.wav",
	"pinkies/whee.wav", "improve/ding.wav", "improve/bong.wav", "apple/whistle.wav", "mail/flap.wav", "rainbow/boing.wav", "visits/cupcake_nom.wav"]
const PROPS: Array[String] = ["camp_tent", "camp_fire", "camp_log", "camp_stick", "camp_awning", "cmc_helmet", "scooter"]
const PICTURES := {&"applebloom": "applebloom", &"sweetiebelle": "sweetiebelle", &"scootaloo": "scootaloo"}
## A late cart that has been called and let be is not asked about again for so long.
const CART_LATE := 150.0

enum { CLOSED, SET, SAT, TELL, TOAST }

var ranch: Node3D
var player: CharacterBody3D
var ground_fn: Callable
var state := CLOSED
## Sat down with them: E is theirs, and nothing else begins.
var busy: bool:
	get: return state in [SAT, TELL, TOAST]
var crew: Array[StageActor] = []
var left_by_door: Left = null
var cards: Control
var us := 0

var _root: Node3D
var _fire: Node3D
var _flame: MeshInstance3D
var _lamp: OmniLight3D
var _halo: MeshInstance3D
var _canvas: ShaderMaterial
var _tent: Node3D
var _roof: Node3D
var _bed: AudioStreamPlayer3D
var _stick: Node3D
var _torch: MeshInstance3D
var _spot := -1
var _known := false
var _day := -1
var _phase := -1
var _asked := {}
var _kept := {}
var _logs := 0
var _made := 0
var _spare: Array[StringName] = []
var _t := 0.0
var _call_t := 3.0
var _calls := 0
var _buckets := 99
var _tonight := 0
var _tonight_of := -1
var _k := 0.0
var _from := Vector3.ZERO
var _tale := {}
var _beat := 0
var _asking := false
var _ask_t := 0.0
## What is still to happen, one after another: [seconds from the one before, what].
var _then: Array = []
var _burn := 1.0
var _close := 0.0
var _burn_to := 1.0
var _show := Vector4.ZERO
var _show_to := Vector4.ZERO
var _fades := 0.0
var _fades_to := 0.0
var _in_tent := false
var _heat := 0.0
var _flare := 0.0
var _toast_t := 0.0
var _eaten := 0
var _back := 0.0


func setup(ranch_: Node3D, player_: CharacterBody3D, ground_: Callable) -> void:
	name = "CrusaderCamp"
	ranch = ranch_
	player = player_
	ground_fn = ground_
	set_process(false)
	set_physics_process(false)


func _story() -> Object:
	var gs: Object = ranch.get("_game_state")
	return gs.get("story") if gs != null else null


func _flag(id: String) -> bool:
	return bool(_story().call("has_flag", id))


func _var(key: String, otherwise: Variant) -> Variant:
	return _story().call("get_var", key, otherwise)


func _crusaders() -> Node3D:
	return ranch.call("crusaders") as Node3D


func left() -> Array[StringName]:
	return _crusaders().call("left")


func live() -> Array[StageActor]:
	var out: Array[StageActor] = []
	for a: Variant in crew:
		if is_instance_valid(a):
			out.append(a)
	return out


func g(x: float, z: float, up := 0.0) -> Vector3:
	return Vector3(x, float(ground_fn.call(x, z)) + up, z)


func at(x: float, z: float, up := 0.0) -> Vector3:
	var p := _root.global_transform * Vector3(x, 0, z)
	return g(p.x, p.z, up)


func here(up := 0.0) -> Vector3:
	return at(0, 0, up)


func _flat(p: Vector3) -> float:
	return Vector2(player.global_position.x - p.x, player.global_position.z - p.z).length()


# --- which nights, and where ---------------------------------------------------------------------------------------------

func due(day: int, phase: int) -> bool:
	return phase >= WorldStateScript.Phase.DUSK and day >= FIRST_DAY and not _flag("tumble_gone") and not _others(day, phase) \
		and (ranch.get("_world") as Object).call("weather") != WorldStateScript.Weather.STORM


func _others(day: int, phase: int) -> bool:
	return somepony(day, phase) or _carts(day)


## Somepony's story has this night (asked by world/late_shift.gd too, which leaves the cart its own road).
func somepony(day: int, phase: int) -> bool:
	var bear: Object = ranch.get("_ursa")
	if bear != null and (int(bear.get("state")) in [1, 2, 3] or bool(bear.call("has_the_stage", day)) or bool(bear.call("has_the_road", WorldStateScript.Phase.NIGHT, day))):
		return true
	var board: Object = ranch.get("_heist")
	if board != null and (bool(board.call("at_a_job")) or bool(board.call("tonight")) or bool(board.call("key_due", phase))):
		return true
	var last: Object = ranch.get("_last_one")
	return last != null and int(last.get("state")) in [2, 3, 5, 6]


## The late cart's: the one it is first out for, and every third after that till it has been followed; from it being gone, or let go
## by for a good while, the night is anypony's.
func _carts(day: int) -> bool:
	var cart: Object = ranch.get("_late_cart")
	if cart == null or not bool(cart.call("calls_tonight", day)):
		return false
	if int(cart.get("state")) >= 2:
		return true
	if not _flag("late_cart_seen") and day % 3 != 1:
		return false
	var into := fposmod(float((ranch.get("_world") as Object).call("elapsed")), WorldStateScript.CYCLE_SECONDS) - 780.0
	return into < CART_LATE


func _place() -> int:
	if _known and _spot >= 0:
		return _spot if _flat(Vector3(SPOTS[_spot][0].x, 0, SPOTS[_spot][0].y)) < NEAR else -1
	var best := -1
	var least := NEAR
	var cart: Node3D = ranch.get("_late_cart")
	for i in SPOTS.size():
		var p := Vector3(SPOTS[i][0].x, 0, SPOTS[i][0].y)
		# (Not put up under your nose.)
		if _flat(p) < least and _flat(p) > 24.0 and _bare(SPOTS[i][0]) and not _late_there(SPOTS[i][0]):
			# (It may still come by there tonight.)
			if cart != null and _cart_to_come(cart) and (cart.get("ROAD") as Array).any(func(q: Vector2) -> bool: return q.distance_to(SPOTS[i][0]) < 20.0):
				continue
			least = _flat(p)
			best = i
	return best


## Sunny Acres' own evening jobs keep their distance, and so do these (world/late_shift.gd).
func _late_there(p: Vector2) -> bool:
	var late: Variant = ranch.get("_late")
	return late is Node3D and (late as Node3D).get("parts").any(func(o: Node3D) -> bool:
		return is_instance_valid(o) and bool(o.get("up")) and Vector2(o.get("at").x, o.get("at").z).distance_to(p) < 20.0)


func _cart_to_come(cart: Object) -> bool:
	return int(cart.get("_done_night")) != _day and not _flag("color_jar") and not _flag("gray_whole") and not _flag("heist_end")


func _bare(p: Vector2) -> bool:
	return bool(_crusaders().call("_bare", p)) and not bool(_crusaders().call("_lived_in", p))


# --- the clock's word --------------------------------------------------------------------------------------------------------

func tick(phase: int, day: int) -> void:
	_phase = phase
	if _story() == null or player == null or not player.is_inside_tree() or _crusaders() == null:
		return
	if day != _day:
		_day = day
		if state == CLOSED:
			_spot = -1
			_known = false
	_door(phase, day)
	if busy:
		return
	if state != CLOSED and (not due(day, phase) or _flat(here()) > FAR):
		_strike()
		return
	if state == CLOSED:
		if not due(day, phase) or int(_crusaders().get("state")) != 0 or Cinematic.is_playing() or not bool(ranch.call("scene_free")):
			return
		if CREW.any(func(id: StringName) -> bool: return StageActor.out_there(get_tree(), id)):
			return
		if _tonight_of != day:
			_tonight_of = day
			_tonight = 0
			_buckets = 99
			_known = false
		var i := _place()
		if i < 0 or not _hear():
			return
		_spot = i
		_lay()
		return
	_known = _known or _flat(here()) < KNOWN
	_ready_up()


func _hear() -> bool:
	for p in PROPS:
		_want(GameProps.DIR + p + ".glb")
	for s in SOUNDS:
		_want(SND + s)
	for w: String in _asked:
		if not _kept.has(w):
			match ReaderScript.status(w):
				ResourceLoader.THREAD_LOAD_LOADED:
					_kept[w] = ReaderScript.take(w)
				ResourceLoader.THREAD_LOAD_IN_PROGRESS:
					return false
				_:
					_kept[w] = null
	return left().all(func(who: StringName) -> bool: return StageActor.may_stand(who))


func _want(path: String) -> void:
	if not _asked.has(path):
		_asked[path] = true
		ReaderScript.ask(path)


func _lay() -> void:
	state = SET
	_t = 0.0
	_call_t = 4.0
	_made = 0
	_logs = 0
	_root = Node3D.new()
	_root.name = "Set"
	add_child(_root)
	_root.global_position = g(SPOTS[_spot][0].x, SPOTS[_spot][0].y)
	_root.rotation.y = SPOTS[_spot][1]
	_spare = left()
	_show = Vector4.ZERO
	_show_to = Vector4.ZERO
	_fades = 0.0
	_fades_to = 0.0
	_burn = 0.0
	_burn_to = 1.0
	_in_tent = false
	set_process(true)


func _put(prop: StringName, x: float, z: float, yaw := 0.0, up := 0.0) -> Node3D:
	var n := GameProps.make(prop)
	_root.add_child(n)
	n.global_position = at(x, z, up)
	n.rotation.y = yaw
	return n


## A thing a tick.
func _ready_up() -> void:
	_made += 1
	match _made:
		1:
			_tent = _put(&"camp_tent", TENT.x, TENT.y)
			SolidScript.solid(_tent, LayersScript.PROPS)
			_tent.add_to_group(&"small_thing")
		2:
			_side()
		3:
			_fire = _put(&"camp_fire", 0, 0)
			_fire.add_to_group(&"small_thing")
			_light_up()
		4, 5, 6:
			_log_for(_made - 4)
		7:
			var n := _put(&"camp_log", YOURS.x, YOURS.y)
			SolidScript.solid(n, LayersScript.PROPS)
			var sc := _put(&"scooter", -2.9, -3.0, 1.1)
			sc.visible = left().has(&"scootaloo")
		8, 9, 10:
			if not _spare.is_empty():
				var who: StringName = _spare.pop_front()
				if not bool(_crusaders().call("_with_you", who)):
					var a := StageActor.spawn(_root, who, here())
					a.only_one()
					crew.append(a)
					_sit(a)
	if _made > 3 and _roof == null and (ranch.get("_world") as Object).call("weather") == WorldStateScript.Weather.RAIN:
		_roof = _put(&"camp_awning", 0, 0)
	for a in live():
		if _made > 10 and bool(_crusaders().call("_with_you", a.id)):
			crew.erase(a)
			a.queue_free()


## Hers, whether she is on it or not.
func _log_for(i: int) -> void:
	var n := _put(&"camp_log", LOGS[i][0].x, LOGS[i][0].y, LOGS[i][1] + PI * 0.5 if i < 2 else LOGS[i][1])
	SolidScript.solid(n, LayersScript.PROPS)
	if left().has(CREW[i]):
		return
	var h := GameProps.make(&"cmc_helmet")
	var stripes := h.find_child("Stripes*", true, false) as Node3D
	if stripes != null:
		stripes.visible = CREW[i] == &"scootaloo"
	GameProps.tint(h, Jobs.HELMETS[CREW[i]])
	_root.add_child(h)
	h.global_position = at(LOGS[i][0].x, LOGS[i][0].y, 0.5)
	h.rotation = Vector3(0.05, 0.7 + i, 0.08)


func _side() -> void:
	var q := QuadMesh.new()
	q.size = Vector2(3.1, 2.14)
	_canvas = ShaderMaterial.new()
	_canvas.shader = load("res://shaders/camp_canvas.gdshader")
	_canvas.set_shader_parameter(&"shadows", SHEET)
	q.material = _canvas
	var m := MeshInstance3D.new()
	m.name = "Side"
	m.mesh = q
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tent.add_child(m)
	# On the slope of it, a finger off the cloth.
	var tilt := atan2(1.35, 2.0)
	m.position = Vector3(0, 1.06, 0.655) + Vector3(0, sin(tilt), cos(tilt)) * 0.035
	m.rotation.x = -tilt


static func flame(size: float) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(1.6, 3.2)
	q.center_offset = Vector3(0, 1.6, 0)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/camp_flame.gdshader")
	mat.set_shader_parameter(&"seed", randf() * 6.0)
	q.material = mat
	var m := MeshInstance3D.new()
	m.name = "Flame"
	m.mesh = q
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.extra_cull_margin = 2.0
	m.scale = Vector3.ONE * size
	return m


func _light_up() -> void:
	if left().is_empty():
		_burn_to = 0.0
		(_fire.find_child("Glow*", true, false) as Node3D).visible = false
		return
	_flame = flame(1.0)
	_root.add_child(_flame)
	_flame.global_position = here(0.12)
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(1.0, 0.68, 0.36)
	_lamp.omni_range = 11.0
	_lamp.light_energy = 0.0
	_lamp.shadow_enabled = false
	_root.add_child(_lamp)
	_lamp.global_position = here(1.3)
	_halo = NightLightsScript.halo(Color(1.0, 0.62, 0.3), 5.5, 0.55)
	_root.add_child(_halo)
	_halo.global_position = here(0.9)
	_bed = AudioStreamPlayer3D.new()
	_bed.stream = _kept.get(SND + "camp/fire.wav") as AudioStream
	_bed.unit_size = 5.0
	_bed.max_distance = 45.0
	_bed.volume_db = -4.0
	_bed.bus = _bus()
	_root.add_child(_bed)
	_bed.global_position = here(0.4)
	_bed.finished.connect(_bed.play)
	_bed.play()


static func _bus() -> StringName:
	return &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"


## On her log, her face to the fire.
func _sit(a: StageActor) -> void:
	var i := CREW.find(a.id)
	a.visible = true
	a.stop()
	a.rotation = Vector3.ZERO
	a.global_position = at(LOGS[i][0].x, LOGS[i][0].y, SEAT)
	a.face(here())
	a.clip(&"sit", 0.2)
	a.express(&"happy")


func _strike() -> void:
	set_process(false)
	set_physics_process(false)
	if busy:
		get_up()
	_then.clear()
	state = CLOSED
	if is_instance_valid(cards):
		cards.queue_free()
	cards = null
	if is_instance_valid(_root):
		_root.queue_free()
	_root = null
	_fire = null
	_flame = null
	_lamp = null
	_halo = null
	_canvas = null
	_tent = null
	_roof = null
	_bed = null
	_stick = null
	_torch = null
	crew.clear()
	_spare.clear()
	_asked.clear()
	_kept.clear()


func _exit_tree() -> void:
	if busy and is_instance_valid(player):
		player.call("let_go")


# --- E ------------------------------------------------------------------------------------------------------------------------

func offer(from: Vector3) -> String:
	if left_by_door != null and state in [CLOSED, SET]:
		var w := left_by_door.word(from)
		if w != "":
			return w
	if Cinematic.is_playing():
		return ""
	match state:
		SET:
			if crew.is_empty() or _made < 8 or _in_tent or not _free():
				return ""
			return "sit down" if Vector2(from.x - at(YOURS.x, YOURS.y).x, from.z - at(YOURS.x, YOURS.y).z).length() < 2.9 else ""
		SAT:
			return "this one" if cards != null and cards.visible else ""
		TELL:
			return "this one" if _asking else ""
		TOAST:
			return "take it out" if _toast_t <= 0.0 else ""
	return ""


func _free() -> bool:
	return bool(_crusaders().call("_free"))


func use() -> bool:
	var w := offer(player.global_position)
	if w == "":
		return false
	if left_by_door != null and state in [CLOSED, SET] and left_by_door.word(player.global_position) == w:
		left_by_door.use()
		return true
	match state:
		SET:
			sit_down()
		SAT:
			_chosen()
		TELL:
			pick(cards.get("at"))
		TOAST:
			_take_out()
	return true


func sit_down() -> void:
	state = SAT
	_t = 0.0
	_k = 0.0
	_back = 0.0
	_from = player.global_position
	_hush()
	set_physics_process(true)
	if cards == null:
		cards = CardsScript.new()
		var hud := ranch.get_node_or_null(^"HUD")
		(hud if hud != null else self as Node).add_child(cards)
		cards.connect("moved", func() -> void: snd("mail/flap.wav", player.global_position, -16.0, 1.5))
	_look(at(TENT.x, TENT.y + 1.2, 1.0), 1.6)
	var gone := CREW.filter(func(id: StringName) -> bool: return not left().has(id))
	if crew.is_empty():
		return
	if not gone.is_empty() and _tonight == 0:
		say(0, "Not that log. This one's good.", 2.6)
	elif _roof != null and _tonight == 0:
		say(0, "Fire's dry. We take turns.", 2.6)
	else:
		say(1, ["You came!", "Sit, sit, sit!", "We saved you a log."][_day % 3], 2.0)
	_menu(1.0)


func get_up() -> void:
	state = SET
	set_physics_process(false)
	_then.clear()
	_asking = false
	if cards != null:
		cards.call("put_away")
	_drop_stick()
	if is_instance_valid(player):
		player.call("carry_to", at(YOURS.x, YOURS.y + 1.15, 0.05), true)
		player.call("let_go")
	_show_to = Vector4.ZERO
	_fades_to = 0.0
	_burn_to = 1.0
	_call_t = 9.0
	for a in live():
		if not a.visible or _in_tent:
			_out_again(a)
	_in_tent = false
	if not crew.is_empty():
		say(2, "More for us!" if _eaten == 0 else "Night!", 1.8)


## What there is to do: a tale, as long as there are any tonight, and the marshmallows.
func _menu(wait := 0.4) -> void:
	state = SAT
	_after(wait, func() -> void:
		var what := [["book", "A story"], ["stick", "Marshmallow"], ["bed", "Good night"]]
		if _tonight >= A_NIGHT:
			what.pop_front()
		cards.call("deal", what))


func _chosen() -> void:
	var w := String(cards.call("word"))
	cards.call("put_away")
	if w == "A story":
		tell(next_tale())
	elif w == "Good night":
		get_up()
	else:
		_toast()


# --- a tale ----------------------------------------------------------------------------------------------------------------------

## Round the list, so that none comes twice before all of them have.
func next_tale() -> String:
	var told: Array = _var("camp_told", [])
	return String(Tales.TALES[told.size() % Tales.TALES.size()].id)


func tell(id: String) -> void:
	_tale = Tales.of(id)
	state = TELL
	_beat = 0
	_then.clear()
	_show = Vector4.ZERO
	_show_to = Vector4.ZERO
	_fades = 0.0
	_fades_to = 0.0
	_burn_to = 0.62
	for a in live():
		a.express(&"happy")
	_after(0.3, func() -> void:
		_picture(0, _tale.pic, Vector3(0.4, 0.06, 0.56))
		_look(at(TENT.x, TENT.y + 1.2, 1.0), 2.0))
	for l: Array in _tale.from:
		_line(l)
	_after(0.0, _ask)


func _line(l: Array) -> void:
	var secs := reads(l[1])
	_after(0.0, func() -> void: say(l[0], l[1], secs - 0.3))
	_after(secs, func() -> void: pass)


static func reads(text: String) -> float:
	return clampf(1.0 + text.length() * 0.05, 1.7, 3.6)


func _after(secs: float, f: Callable) -> void:
	_then.append([secs, f])


func _ask() -> void:
	var a: Dictionary = _tale.ask[_beat]
	say(a.q[0], a.q[1], 12.0)
	for w in live():
		w.face(player.global_position)
	_after(0.7, func() -> void:
		cards.call("deal", (a.cards as Array).map(func(c: Array) -> Array: return [c[0], c[1]]), 1)
		_asking = true
		_ask_t = 0.0)


func pick(i: int) -> void:
	if not _asking:
		return
	_asking = false
	cards.call("put_away")
	var c: Array = _tale.ask[_beat].cards[i]
	_hush()
	BarkScript.pop(player, c[1], 1.5)
	snd("improve/ding.wav", player.global_position, -12.0, 0.9 + 0.15 * _beat)
	_picture(1 + _beat, c[0], Vector3(0.67 if _beat == 0 else 0.88, 0.06, 0.38))
	for a in live():
		a.face(here())
	_after(1.3, func() -> void: pass)
	if _beat == 0:
		if c[0] in ["hat", "teeth"] and _tale.left == "shoe":
			_tale = _tale.duplicate()
			_tale.left = String(c[0])
		_beat = 1
		for l: Array in c[2]:
			_line(l)
		_how(c[3])
		_after(0.2, _ask)
		return
	for l: Array in c[2]:
		_line(l)
	_how(c[3])
	_after(0.5, _told)


func _told() -> void:
	var s := _story()
	var told: Array = (_var("camp_told", []) as Array).duplicate()
	told.append(_tale.id)
	s.call("set_var", "camp_told", told)
	s.call("set_var", "camp_left", {"id": _tale.left, "day": _day})
	_tonight += 1
	_show_to = Vector4.ZERO
	_fades_to = 0.0
	_burn_to = 1.0
	if _tonight >= A_NIGHT:
		say(1, "One more?", 1.4)
		_after(1.7, func() -> void: say(0, "Tomorrow.", 1.6))
	_menu(1.2)


## [what it does to them, with a rest for it to be seen in]
func _how(what: String) -> void:
	match what:
		"laugh":
			_after(0.0, func() -> void:
				snd("pinkies/whee.wav", here(1.0), -8.0, 1.25)
				for a in live():
					a.express(&"laugh"))
			_after(1.5, func() -> void: _faces(&"happy"))
		"hush":
			_after(0.0, func() -> void:
				_burn_to = 0.35
				_faces(&"worried"))
			_after(2.6, func() -> void: _burn_to = 0.62)
		"twig":
			_after(1.3, func() -> void: _faces(&"worried"))
			_after(0.8, func() -> void:
				snd("camp/twig.wav", at(5.0, 11.0, 0.5), 2.0)
				_faces(&"gasp"))
			_after(1.0, _all_in)
			_come_out()
		"eek":
			_after(0.2, _all_in)
			_come_out()
		"owl":
			_after(0.9, func() -> void: snd("camp/who.wav", at(-8.0, -7.0, 5.0), 3.0))
			_after(1.9, _all_in)
			_come_out()
		"duck":
			_after(0.9, func() -> void:
				snd("rainbow/boing.wav", at(-7.0, -5.0, 0.5), -4.0, 2.3)
				_faces(&"gasp"))
			_after(0.8, _all_in)
			_come_out()
		"bonk":
			_after(0.7, func() -> void:
				snd("improve/bong.wav", at(-9.0, -9.0, 1.0), -2.0, 1.2)
				_faces(&"gasp"))
			_after(1.3, func() -> void: say(2, "That was it.", 1.8))
			_after(0.6, func() -> void:
				for a in live():
					a.express(&"laugh"))
			_after(1.6, func() -> void: _faces(&"happy"))
		"hum":
			# (From where it is. Nopony says which house.)
			_after(0.8, func() -> void:
				_burn_to = 0.3
				_far("acres", Vector3(-89.0, 4.0, -8.0))
				_look(Vector3(-89.0, 6.0, -8.0), 3.4))
			_after(1.1, func() -> void:
				for a in live():
					a.face(Vector3(-89.0, 0, -8.0))
					a.express(&"neutral"))
			_after(3.0, func() -> void:
				_burn_to = 1.0
				say(2, "New story.", 1.8))
			_after(1.4, func() -> void:
				for a in live():
					a.face(here()))
		"train":
			_after(0.8, func() -> void:
				_burn_to = 0.35
				_far("train", Vector3(120.0, 6.0, -90.0))
				_faces(&"worried"))
			_after(2.4, func() -> void: say(2, "That's just the wind.", 1.9))
			_after(2.1, func() -> void: say(1, "It's on time.", 2.0))
			_after(2.0, func() -> void: _burn_to = 1.0)
		"gray":
			_after(0.3, func() -> void:
				_fades_to = 1.0
				_burn_to = 0.3
				_faces(&"neutral"))
			_after(3.4, func() -> void: say(0, "...Who wants a marshmallow?", 2.2))
			_after(1.6, func() -> void: _burn_to = 1.0)
		"alone":
			_after(0.8, func() -> void:
				say(2, "NOPE.", 1.4)
				var a := _who(2)
				if a != null:
					a.express(&"gasp")
					_in(a))
			_after(2.0, func() -> void:
				if live().size() > 1:
					say(1, "I liked it.", 1.9))
			_after(2.2, func() -> void:
				var a := _who(2)
				if a != null:
					_out_again(a))
			_after(1.6, func() -> void: _in_tent = false)


func _faces(f: StringName) -> void:
	for a in live():
		a.express(f)


## INTO THE TENT, and what you see of them is on its side.
func _all_in() -> void:
	snd("camp/eek.wav", here(1.0), 0.0, 1.0 if live().size() > 1 else 1.2)
	_show_to = Vector4.ZERO
	for i in live().size():
		var a := live()[i]
		a.express(&"gasp")
		a.create_tween().tween_callback(_in.bind(a)).set_delay(0.09 * i)
	_after(1.5, func() -> void:
		_burn_to = 0.8
		for i in live().size():
			_picture(i, PICTURES[live()[i].id], Vector3(0.62 + 0.2 * (i - (live().size() - 1) * 0.5), 0.02, 0.5), -1.0 if i % 2 == 1 else 1.0))


func _come_out() -> void:
	_after(2.6, func() -> void: say(0, ["Is it gone?", "Did it eat you?", "...We were tired."][_tonight + _day % 2], 2.0))
	_after(1.6, func() -> void:
		_show_to = Vector4.ZERO
		_burn_to = 1.0
		for a in live():
			_out_again(a))
	_after(1.7, func() -> void:
		_in_tent = false
		_faces(&"happy"))


func _in(a: StageActor) -> void:
	_in_tent = true
	var from := a.global_position
	var round := [from, at(3.1, -1.9), at(MOUTH.x, MOUTH.y), at(1.1, TENT.y, 0.05)]
	a.stop()
	a.rotation = Vector3.ZERO
	a.clip(&"gallop", 0.05)
	a.face(round[1])
	var tw := a.glide([from + Vector3(0, 0.45, 0), round[1], round[2], round[3]], 1.15)
	var turn := a.create_tween()
	turn.tween_interval(0.42)
	turn.tween_callback(func() -> void: a.face(at(-4.0, TENT.y)))
	tw.tween_callback(func() -> void: a.visible = false)


func _out_again(a: StageActor) -> void:
	var i := CREW.find(a.id)
	a.stop()
	a.visible = true
	a.global_position = at(1.4, TENT.y, 0.05)
	a.clip(&"trot", 0.0)
	a.express(&"worried")
	var to := at(LOGS[i][0].x, LOGS[i][0].y + 0.5)
	a.face(at(MOUTH.x + 1.0, MOUTH.y))
	var way := [at(1.4, TENT.y, 0.05), at(MOUTH.x, MOUTH.y), at(3.2, -1.7), to]
	if i == 0:
		# (Behind the fire, not through it.)
		way.insert(3, at(0.0, -1.6))
	var tw := a.glide(way, 1.4 if i > 0 else 1.9)
	var turn := a.create_tween()
	turn.tween_interval(0.55)
	turn.tween_callback(func() -> void: a.face(to))
	tw.tween_callback(func() -> void: _sit(a))


# --- the shadows, and the view ----------------------------------------------------------------------------------------------------

## `place`: its middle across, its foot, how tall.
func _picture(i: int, pic: String, place: Vector3, way := 1.0) -> void:
	if _canvas == null:
		return
	_canvas.set_shader_parameter([&"pic_a", &"pic_b", &"pic_c", &"pic_d"][i], Vector4(Tales.cell(pic), place.x, place.y, place.z))
	_show[i] = 0.02 * way
	_show_to[i] = way


## Shown, not made to look: the least touch and the view is yours again (camera_rig.gd glance()).
func _look(p: Vector3, secs: float) -> void:
	var rig: Node3D = Crusaders._rig(ranch)
	if rig != null:
		# (A little to the side of it: she sits before it herself.)
		rig.call("glance", p, secs, ASIDE)


## What lies right before her, seen past her.
func past_her(p: Vector3) -> void:
	var rig: Node3D = Crusaders._rig(ranch)
	if rig != null:
		var way := angle_difference(atan2(-(p.x - rig.global_position.x), -(p.z - rig.global_position.z)), rig.global_rotation.y)
		rig.call("glance", p, 1.6, maxf(0.75, absf(way)) * (1.0 if way >= 0.0 else -1.0) if absf(way) < 1.4 else signf(way) * 0.75)


# --- marshmallows --------------------------------------------------------------------------------------------------------------------

func _toast() -> void:
	state = TOAST
	_heat = 0.0
	_flare = 0.0
	_toast_t = 0.0
	_drop_stick()
	_stick = GameProps.make(&"camp_stick")
	_root.add_child(_stick)
	var from := at(YOURS.x + 0.28, YOURS.y - 0.42, 1.02)
	_stick.global_transform = Transform3D(Basis.looking_at(here(0.78) - from, Vector3.UP, true), from)
	GameProps.tint(_stick, Color("fff8ee"))
	(_stick.find_child("Mallow*", true, false) as Node3D).scale *= 1.7
	_burn_to = 0.8
	snd("camp/sizzle.wav", here(0.6), -4.0)


const RAW := 0.34
const GOLD := 0.6
const DARK := 0.86


static func browned(heat: float) -> Color:
	var c := Color("fff8ee").lerp(Color("f3cf8a"), smoothstep(0.15, GOLD, heat))
	c = c.lerp(Color("d08f3e"), smoothstep(GOLD - 0.05, DARK - 0.06, heat))
	return c.lerp(Color("2a1a14"), smoothstep(DARK, 1.04, heat))


func _brown(delta: float) -> void:
	if _toast_t > 0.0:
		_toast_t -= delta
		if _toast_t <= 0.0:
			_drop_stick()
			_burn_to = 1.0
			_menu(0.1)
		return
	# (The fire has moods: a gust, and it goes twice as fast.)
	_flare = maxf(0.0, _flare - delta)
	if _flare <= 0.0 and randf() < delta * 0.28:
		_flare = 0.8
	var was := _heat
	_heat += delta * (0.15 if _flare <= 0.0 else 0.32)
	GameProps.tint(_stick, browned(_heat), 0.15 if _flare > 0.0 else 0.0)
	if was < GOLD and _heat >= GOLD or was < RAW and _heat >= RAW:
		snd("camp/sizzle.wav", here(0.6), -2.0, 1.2)
	if _heat >= 1.0 and _torch == null:
		snd("camp/whoof.wav", here(0.8), -2.0)
		_torch = flame(0.26)
		_stick.add_child(_torch)
		_torch.position = Vector3(0, -0.04, 1.46)
		for a in live():
			a.express(&"gasp")
		say(1, "It's on FIRE!", 1.6)
	if _heat >= 1.55:
		_take_out()


func _take_out() -> void:
	_toast_t = 2.3
	var p := _stick.global_position
	_stick.create_tween().tween_property(_stick, "rotation:x", _stick.rotation.x - 0.5, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _torch != null:
		snd("camp/blow.wav", p, 0.0)
		_torch.queue_free()
		_torch = null
		CrittersScript.smoke(self, _stick.to_global(Vector3(0, 0, 1.46)), 4, 0.16, Color(0.35, 0.33, 0.36))
	if _heat < RAW:
		say(0, "It's still cold.", 1.9)
	elif _heat < GOLD:
		say(0, "Little longer next time.", 1.9)
	elif _heat < DARK:
		_eaten += 1
		snd("improve/ding.wav", p, -4.0, 1.3)
		say(1, ["Perfect.", "PERFECT!", "How do you DO that?"][_eaten % 3], 1.9)
		_faces(&"laugh")
		get_tree().create_timer(0.8, false).timeout.connect(func() -> void:
			if is_instance_valid(_stick):
				snd("visits/cupcake_nom.wav", _stick.global_position, -4.0)
				(_stick.find_child("Mallow*", true, false) as Node3D).visible = false)
	elif _heat < 1.0:
		say(2, "Crunchy! Gimme.", 1.9)
	else:
		say(2, "That's how I like 'em.", 1.9)


func _drop_stick() -> void:
	if is_instance_valid(_stick):
		_stick.queue_free()
	_stick = null
	_torch = null


# --- every frame ----------------------------------------------------------------------------------------------------------------------

## She is on her log for as long as she says so herself (player.gd carry_to()).
func _physics_process(delta: float) -> void:
	if not busy or _root == null:
		return
	if Cinematic.is_playing():
		get_up()
		return
	_k = minf(1.0, _k + delta / 0.45)
	var seat := at(YOURS.x, YOURS.y, SEAT)
	player.call("carry_to", _from.lerp(seat, _k) + Vector3(0, 0.35 * sin(_k * PI), 0), true)
	var to := here() - seat
	player.call("carried_facing", atan2(-to.x, -to.z), 0.0, &"sit" if _k >= 1.0 else &"")
	# Up: back, held for a moment, or a jump.
	_back = _back + delta if Input.get_axis(&"move_forward", &"move_back") > 0.6 else 0.0
	if _k >= 1.0 and (_back > 0.35 or Input.is_action_just_pressed(&"jump")):
		get_up()


func _process(delta: float) -> void:
	var c := Time.get_ticks_usec()
	_run(minf(delta, 0.05))
	us = Time.get_ticks_usec() - c


func _run(delta: float) -> void:
	if _root == null or not is_instance_valid(player):
		return
	_t += delta
	var far := _flat(here())
	if _flame != null and far < 90.0:
		_burn = move_toward(_burn, _burn_to, delta * 0.9)
		var jump := 1.0 + 0.09 * sin(_t * 9.1) + 0.06 * sin(_t * 23.0)
		_lamp.light_energy = 2.6 * _burn * jump
		(_flame.mesh as QuadMesh).material.set_shader_parameter(&"high", _burn)
		(_flame.mesh as QuadMesh).material.set_shader_parameter(&"flare", _flare)
		# (Seen from afar it is a glow; from your log it lay over the shadows on the tent.)
		_close = move_toward(_close, 1.0 if busy else 0.0, delta * 1.5)
		_halo.scale = Vector3.ONE * (0.5 + 0.5 * _burn) * lerpf(1.0, 0.3, _close)
		if _canvas != null:
			for i in 4:
				_show[i] = move_toward(_show[i], _show_to[i], delta * 2.2)
			_fades = move_toward(_fades, _fades_to, delta * 0.4)
			_canvas.set_shader_parameter(&"lit", 0.25 + 0.75 * maxf(_burn, 0.4 if busy else 0.0) if busy else 0.55 * _burn)
			_canvas.set_shader_parameter(&"show", _show)
			_canvas.set_shader_parameter(&"fades", _fades)
	if busy:
		Crusaders.quiet(ranch)
		_play_out(delta)
		if state == TOAST and _stick != null:
			_brown(delta)
		elif _asking:
			_ask_t += delta
			# (You need not. Then one of them does.)
			if _ask_t > 14.0:
				say(2, "Fine. I'LL pick.", 1.2)
				pick(randi() % 3)
	elif state == SET:
		_play(delta, far)


func _play_out(delta: float) -> void:
	var left_ := delta
	while not _then.is_empty() and busy:
		_then[0][0] -= left_
		if float(_then[0][0]) > 0.0:
			return
		left_ = -float(_then[0][0])
		var f: Callable = _then.pop_front()[1]
		# (What it asks for comes before what was already to come.)
		var rest := _then
		_then = []
		f.call()
		if not busy:
			return
		_then.append_array(rest)


## Heard from a way off: a tune on a box with strings, and buckets of oats.
func _play(delta: float, far: float) -> void:
	_call_t -= delta
	if _call_t > 0.0 or _made < 11 or crew.is_empty():
		return
	_call_t = CALL_EVERY
	if not _free():
		_call_t = 3.0
		return
	if far < 8.0:
		say(_calls, ["Want a story?", "There's a log for you!", "We're not scared."][_calls % 3], 2.8)
	else:
		snd("camp/tune.wav", here(1.0), 5.0)
		say(1, "%d buckets of oats on the wall..." % _buckets, 3.4)
		_buckets = maxi(1, _buckets - 1)
	_calls += 1


func calls() -> int:
	return _calls


func _who(i: int) -> StageActor:
	var c := live()
	for a in c:
		if a.id == CREW[i]:
			return a
	return c[i % c.size()] if not c.is_empty() else null


func say(i: int, text: String, secs := 2.4) -> void:
	var a := _who(i % 3)
	if a == null:
		return
	# (From inside the tent as well.)
	BarkScript.pop(a if a.visible else _tent, text, secs, a.id)


func _hush() -> void:
	for a in live():
		BarkScript.hush(a)
	if _tent != null:
		BarkScript.hush(_tent)


func snd(file: String, p: Vector3, db := 0.0, tone := 1.0) -> void:
	_sound(self, _kept.get(SND + file) as AudioStream, p, db, tone)


static func _sound(on: Node, s: AudioStream, p: Vector3, db: float, tone: float, reach := 110.0) -> AudioStreamPlayer3D:
	if s == null:
		return null
	var a := AudioStreamPlayer3D.new()
	a.stream = s
	a.volume_db = db
	a.pitch_scale = tone
	a.unit_size = 12.0
	a.max_distance = reach
	a.bus = _bus()
	on.add_child(a)
	a.global_position = p
	a.finished.connect(a.queue_free)
	a.play()
	return a


## From over there, wherever that is: as loud as the night lets it be.
func _far(what: String, from: Vector3) -> void:
	var way := (from - here()).normalized()
	var s: AudioStream = SceneSound.stream(&"acres_tune") if what == "acres" else _kept.get(SND + "apple/whistle.wav") as AudioStream
	var a := _sound(self, s, here(2.0) + way * 26.0, -5.0 if what == "acres" else -9.0, 0.92 if what == "acres" else 0.8)
	if a != null and what == "acres":
		a.create_tween().tween_property(a, "volume_db", -40.0, 1.4).set_delay(3.6)


# --- THE DAY AFTER ----------------------------------------------------------------------------------------------------------------------

func _door(phase: int, day: int) -> void:
	var l: Dictionary = _var("camp_left", {})
	if left_by_door != null:
		if phase >= WorldStateScript.Phase.DUSK or l.is_empty() or left_by_door.gone:
			left_by_door.queue_free()
			left_by_door = null
			_story().call("set_var", "camp_left", {})
		return
	if l.is_empty() or phase >= WorldStateScript.Phase.DUSK or day <= int(l.day):
		return
	if day > int(l.day) + 1:
		_story().call("set_var", "camp_left", {})
		return
	var house := ranch.get_node_or_null(^"Buildings/Farmhouse") as Building
	if house == null or _flat(house.global_position) > 60.0 or Cinematic.is_playing():
		return
	left_by_door = Left.new()
	left_by_door.id = String(l.id)
	left_by_door.camp = self
	add_child(left_by_door)
	var p := house.to_global(Vector3(-2.3, 0, house.apron_foot_z() + 0.9))
	left_by_door.stand(g(p.x, p.z), house.global_rotation.y)


## WHAT YOU SAID LAST NIGHT, by your door in the morning. Nopony put it there.
class Left extends Node3D:
	const PROP := {"shoe": "", "teeth": "", "hat": "aj_hat", "poster": "ap_wanted", "hum": "tw_teapot", "duck": "imp_duck", "flower": "flower", "pie": "pie", "ticket": "sight_ticket", "cupcake": "cupcake"}
	const SIZE := {"shoe": 0.8, "teeth": 0.8, "hat": 1.3, "poster": 1.3, "hum": 1.2, "duck": 1.5, "flower": 2.2, "pie": 1.8, "ticket": 1.6, "cupcake": 2.2}
	const WORD := {"shoe": "look at it", "teeth": "look at it", "hat": "look at it", "poster": "read it", "hum": "lift the lid", "duck": "look at it", "flower": "smell it", "pie": "look at it", "ticket": "read it", "cupcake": "eat it"}
	const SAYS := {"shoe": "\"Thank you, and have a nice day.\"", "teeth": "\"Thank you, and have a nice day.\"", "hat": "\"Thank you, and have a nice day.\"",
		"poster": "\"LOST: one head.\"", "hum": "It's empty.", "duck": "It's a duck.", "flower": "It smells fine.", "pie": "\"More, please.\"",
		"ticket": "\"One way.\"", "cupcake": "Nothing happened."}
	var id := ""
	var camp: Node3D
	var gone := false
	var thing: Node3D
	var _used := false
	var _near := 0
	var _hum: AudioStreamPlayer3D
	var _unseen := 0.0

	func stand(p: Vector3, yaw: float) -> void:
		global_position = p
		rotation.y = yaw + 0.3
		var prop := String(PROP.get(id, ""))
		if prop == "":
			thing = (load("res://assets/models/prize_horseshoe.glb") as PackedScene).instantiate() as Node3D
			GameProps.dress(thing)
		else:
			thing = GameProps.make(StringName(prop))
		add_child(thing)
		thing.scale = Vector3.ONE * float(SIZE.get(id, 1.0))
		add_to_group(&"small_thing")
		if id == "flower":
			GameProps.tint(thing, Color(0.62, 0.62, 0.64))
		if id == "hum":
			_hum = AudioStreamPlayer3D.new()
			_hum.stream = SceneSound.stream(&"acres_tune")
			_hum.unit_size = 2.5
			_hum.max_distance = 16.0
			_hum.pitch_scale = 1.35
			_hum.volume_db = -10.0
			_hum.bus = camp.call("_bus")
			add_child(_hum)
			_hum.finished.connect(_hum.play)
			_hum.play()
		set_process(id == "duck")

	func word(from: Vector3) -> String:
		return String(WORD.get(id, "")) if not _used and Vector2(from.x - global_position.x, from.z - global_position.z).length() < 2.1 else ""

	func use() -> void:
		_used = true
		var you: CharacterBody3D = camp.get("player")
		camp.call("past_her", global_position + Vector3(0, 0.3, 0))
		BarkScript.pop(you, SAYS.get(id, ""), 2.6)
		if _hum != null:
			_hum.stop()
		if id == "cupcake":
			SceneSound.play(camp.get("ranch"), &"acres_tune", -40.0)
			thing.visible = false
		if id == "duck":
			thing.look_at(you.global_position * Vector3(1, 0, 1) + Vector3(0, thing.global_position.y, 0), Vector3.UP, true)

	## It is a duck. When you do not look it is nearer.
	func _process(delta: float) -> void:
		var you: CharacterBody3D = camp.get("player")
		var cam := get_viewport().get_camera_3d()
		if cam == null or not is_instance_valid(you) or _near > 5:
			return
		var far := Vector2(you.global_position.x - global_position.x, you.global_position.z - global_position.z).length()
		_unseen = 0.0 if cam.is_position_in_frustum(global_position + Vector3(0, 0.2, 0)) else _unseen + delta
		if _unseen < 1.6 or far < 3.2 or far > 40.0 or Cinematic.is_playing():
			return
		_unseen = 0.0
		_near += 1
		var to := you.global_position + cam.global_basis.z * Vector3(1, 0, 1) * (2.4 if far > 5.0 else 1.6)
		global_position = camp.call("g", to.x, to.z)
		var d := you.global_position - global_position
		rotation.y = atan2(d.x, d.z)
