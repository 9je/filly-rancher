extends Node3D
## PASS IT ON. Our own, from no story but this one: what the ponies in a pen do of an evening, and you can sit down in it. A cushion lies by the
## gate from dusk (two of them at least must live there). E, and you sit. The one beside you whispers something. Did you hear it right? Three
## cards; one of them goes down the line from ear to ear, and what comes out at the far end is not what went in. Three times an evening, another
## sentence each time (HEARD, round and round, kept in the save). Back, or a jump, and you are up.
## A PEN YOU HAVE SENT SOMEPONY FROM (home_lamps.gd by_itself: that night and every third): there is a place in the line where nopony lies.
## They whisper to it all the same, and wait. And that night it comes out at the other end word for word. Nopony laughs.
##
## Those in it are held by pen_moments.gd (kind "pass"), which moves them; here is only what happens.

const GameProps := preload("res://world/game_props.gd")
const ReaderScript := preload("res://systems/reader.gd")
const Bark := preload("res://ui/bark.gd")
const CardsScript := preload("res://ui/tale_cards.gd")
const Yard := preload("res://world/home_yard.gd")
const Crusaders := preload("res://world/crusaders.gd")
const CUSHION := "res://assets/models/games/maud_cushion.glb"
const VAR := "home_pass"
const ROUNDS := 3
const REACH := 1.9
const SEAT := 0.22
const CALLS := 3
## [what is whispered, [[picture, what you may have heard, what comes out], ...]]
const HEARD: Array[Array] = [
	["There's soup on the stove.", [["soup", "A newt in the grove", "The newt is in LOVE."], ["kettle", "A boot and a glove", "One boot. No glove. Rude."], ["duck", "Ducks in the cove", "Shh. The ducks know."]]],
	["My hat is in the tree.", [["hat", "A cat in my tea", "Don't drink the cat."], ["owl", "Nat met a bee", "Owls get in free."], ["bed", "That's where I'll be", "She LIVES in a tree?"]]],
	["Who took the last pie?", [["pie", "Look, it can fly", "The pie got away."], ["claw", "A crook with one eye", "He's behind you."], ["smile", "You look rather shy", "I was the pie."]]],
	["The broom is by the door.", [["broom", "The moon's on the floor", "Somepony mop the moon."], ["mouse", "The goose wants more", "Feed the goose. NOW."], ["sleep", "Boom, goes the snore", "It's you. You snore."]]],
	["I saw a kite go by.", [["kite", "I sawed it. Goodbye", "Goodbye, half a kite."], ["cake", "I'll have a slice. Aye", "Cake. Just... cake."], ["stick", "It's quite nice and dry", "Mine is still wet."]]],
	["Put the book on the shelf.", [["book", "Cook for yourself", "She ate the whole shelf."], ["chair", "The hook is an elf", "I KNEW it was elves."], ["fork", "Look at yourself", "You look nice, you know."]]],
]

enum { IDLE, SAT, ASK, GOES, OVER }
var ranch: Node3D
var player: CharacterBody3D
var state := IDLE
var busy: bool:
	get: return state != IDLE
var cards: Control
var pen: Node3D
var gap := -1
var cast: Array = []
var _phase := 0
var _day := -1
var _done_day := -1
var _rounds := 0
var _seat: Node3D
var _seat_pen: Node3D
var _look := 0.0
var _calls := 0
var _call_t := 4.0
var _t := 0.0
var _k := 0.0
var _back := 0.0
var _from := Vector3.ZERO
var _row: Array = []
var _out := ""
var _then: Array = []


func setup(ranch_: Node3D, player_: Node3D) -> void:
	name = "HomePass"
	ranch = ranch_
	player = player_ as CharacterBody3D
	add_to_group(&"home_life")


func on() -> String:
	return "pass it on" if busy else ""


func tick(phase: int, day: int) -> void:
	if day != _day:
		_rounds = 0
		_calls = 0
	_phase = phase
	_day = day


func _story() -> Object:
	return ranch.call("get_story")


func _lamps() -> Node3D:
	return ranch.call("home_lamps")


func _moments() -> Node3D:
	return ranch.call("pen_moments")


## The pen it is in tonight: the nearest with two at home whose lamp is still lit.
func _tonight() -> Node3D:
	if _phase < 2 or _done_day == _day or _lamps() == null:
		return null
	var best: Node3D = null
	for slot: Node in ranch.call("_plot_slots"):
		var p := slot.call("get_built") as Node3D
		if p == null or not p.has_method("gate_point") or (p.call("ponies") as Array).size() < 2 or bool(_lamps().call("dark", p)) or _party(p):
			continue
		if best == null or p.global_position.distance_to(player.global_position) < best.global_position.distance_to(player.global_position):
			best = p
	return best


## Twilight's slumber party is at this one's gate, and is not over yet (world/home_slumber.gd).
func _party(p: Node3D) -> bool:
	var s: Node = ranch.call("home_slumber") if ranch.has_method("home_slumber") else null
	return s != null and (bool(s.call("has", p)) or bool(s.get("busy")))


func seat_at(p: Node3D) -> Vector3:
	return Yard.by_gate(p, -2.6, 0.95)


func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	if busy:
		Crusaders.quiet(ranch)
		return
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.5
	var p := _tonight()
	# (Once you have been near it, it stays with that pen.)
	if is_instance_valid(_seat) and is_instance_valid(_seat_pen) and p != null and not bool(_lamps().call("dark", _seat_pen)) and not _party(_seat_pen) \
			and (_seat_pen.call("ponies") as Array).size() > 1 and Yard._flat(_seat.global_position, player.global_position) < 26.0:
		p = _seat_pen
	if p == null or p != _seat_pen:
		if is_instance_valid(_seat):
			_seat.queue_free()
		_seat = null
		_seat_pen = null
	if p == null:
		return
	if _seat == null:
		if not ResourceLoader.has_cached(CUSHION):
			ReaderScript.ask(CUSHION)
			if ReaderScript.status(CUSHION) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				return
		_seat = GameProps.make(&"maud_cushion")
		add_child(_seat)
		_seat.global_position = seat_at(p)
		_seat_pen = p
		return
	_call_t -= 0.5
	var far := Yard._flat(_seat.global_position, player.global_position)
	if _calls < CALLS and _call_t <= 0.0 and far < 13.0 and far > 2.5 and Bark.talk_left() <= 0.0 and bool(_moments().call("_quiet")):
		var near: Variant = p.call("nearest_resident", _seat.global_position)
		var her: Variant = p.call("body_for", near.uid) if near != null else null
		if is_instance_valid(her):
			_calls += 1
			_call_t = 16.0
			Bark.pop(her, ["Psst. Over here.", "Psst! Sit!", "You're missing it!"][_calls - 1], 2.2)


## Right on the cushion: Old Fennel, who stands by, does not have the key then.
func on_it(at: Vector3) -> bool:
	return busy or is_instance_valid(_seat) and Yard._flat(_seat.global_position, at) < 1.0


func offer(at: Vector3) -> String:
	match state:
		IDLE:
			return "sit down" if is_instance_valid(_seat) and Yard._flat(_seat.global_position, at) < REACH and bool(_moments().call("_quiet")) else ""
		ASK:
			return "pass it on" if cards != null and cards.visible else ""
	return ""


func use() -> bool:
	if offer(player.global_position) == "":
		return false
	if state == IDLE:
		return sit_down()
	pick(int(cards.get("at")))
	return true


func sit_down() -> bool:
	pen = _seat_pen
	var m := _moments()
	m.call("stop")
	cast = (m.call("_free_ones", pen, 4) as Array).filter(func(p: Node3D) -> bool: return not bool(p.call("is_held")))
	if cast.size() < 2:
		return false
	gap = 1 if bool(_lamps().call("by_itself", pen)) else -1
	if gap > 0:
		cast = cast.slice(0, 3)
	if not bool(m.call("begin", &"pass", pen, cast, {"act": Callable()})):
		return false
	var o := (seat_at(pen) - (pen.call("gate_point") as Vector3)) * Vector3(1, 0, 1)
	var place := 0
	for i in cast.size():
		if i == gap:
			place += 1
		m.call("_walk", i, Yard.by_gate(pen, -2.5 + 1.45 * place, -1.45), 1.7)
		place += 1
	o = o.normalized()
	state = SAT
	_t = 0.0
	_k = 0.0
	_back = 0.0
	_then = []
	_from = player.global_position
	if cards == null:
		cards = CardsScript.new()
		var hud := ranch.get_node_or_null(^"HUD")
		(hud if hud != null else self as Node).add_child(cards)
	_after(2.6, _whisper)
	return true


func get_up() -> void:
	state = IDLE
	_then = []
	_calls = CALLS
	if cards != null:
		cards.call("put_away")
	var m := _moments()
	if not (m.get("now") as Dictionary).is_empty() and m.get("now").kind == &"pass":
		m.call("stop")
	if is_instance_valid(player):
		player.call("let_go")


func _after(s: float, f: Callable) -> void:
	_then.append([s, f])


func _broken() -> bool:
	var now: Dictionary = _moments().get("now")
	return Cinematic.is_playing() or not is_instance_valid(pen) or now.is_empty() or now.kind != &"pass" \
			or cast.any(func(p: Variant) -> bool: return not is_instance_valid(p))


func _physics_process(delta: float) -> void:
	if not busy:
		return
	if _broken():
		get_up()
		return
	_k = minf(1.0, _k + delta / 0.45)
	var seat := seat_at(pen) + Vector3(0, SEAT, 0)
	player.call("carry_to", _from.lerp(seat, _k) + Vector3(0, 0.3 * sin(_k * PI), 0), true)
	var to := (pen.global_position - seat) * Vector3(1, 0, 1)
	player.call("carried_facing", atan2(-to.x, -to.z), 0.0, &"sit" if _k >= 1.0 else &"")
	_back = _back + delta if Input.get_axis(&"move_forward", &"move_back") > 0.6 else 0.0
	if _k >= 1.0 and (_back > 0.35 or Input.is_action_just_pressed(&"jump")):
		get_up()
		return
	_t += delta
	if state == ASK and _t > 14.0:
		pick(randi() % 3)
	if _then.is_empty():
		return
	_then[0][0] -= delta
	if float(_then[0][0]) <= 0.0:
		(_then.pop_front()[1] as Callable).call()


func _a(i: int) -> Dictionary:
	return _moments().get("now").acts[i]


func _hear(i: int, at: Vector3) -> void:
	if _broken() or i >= cast.size():
		return
	_a(i).look = at
	_a(i).head = at + Vector3(0, 1.1, 0)


func _whisper() -> void:
	var s := _story()
	var n := int(s.call("get_var", VAR, 0))
	s.call("set_var", VAR, n + 1)
	_row = HEARD[n % HEARD.size()]
	_hear(0, player.global_position)
	for i in range(1, cast.size()):
		_hear(i, (cast[0] as Node3D).global_position)
	_moments().call("_clip", 0, &"nod")
	Bark.pop(cast[0], "Psst. " + String(_row[0]), 3.4)
	_after(2.2, func() -> void:
		cards.call("deal", (_row[1] as Array).map(func(c: Array) -> Array: return [c[0], c[1]]), 1)
		state = ASK
		_t = 0.0)


func pick(i: int) -> void:
	if state != ASK:
		return
	state = GOES
	cards.call("put_away")
	var c: Array = _row[1][i]
	_out = String(_row[0]) if gap > 0 else String(c[2])
	Bark.pop(player, "\"%s...\"" % c[1], 1.6)
	_after(1.3, _on_to.bind(1))


## From the one before to number `i`, or to where nopony is.
func _on_to(i: int) -> void:
	if i == gap:
		var empty := Yard.by_gate(pen, -2.5 + 1.45 * gap, -1.45)
		_hear(0, empty)
		_moments().call("_clip", 0, &"nod")
		# (As long as it takes to be told something. Then the next one has it.)
		_after(2.8, func() -> void:
			_hear(1, empty)
			_moments().call("_clip", 1, &"nod"))
		if cast.size() > 2:
			_after(1.8, _on_to.bind(2))
		else:
			_after(1.6, _comes_out)
		return
	if i >= cast.size():
		_comes_out()
		return
	_hear(i - 1, (cast[i] as Node3D).global_position)
	_hear(i, (cast[i - 1] as Node3D).global_position)
	_moments().call("_clip", i - 1, &"nod")
	_after(0.7, func() -> void:
		if gap < 0:
			_moments().call("_face", i, &"oh", 1.0))
	_after(0.7, _on_to.bind(i + 1))


func _comes_out() -> void:
	var i := cast.size() - 1
	_hear(i, player.global_position)
	Bark.pop(cast[i], _out, 2.8)
	if gap < 0:
		_after(0.9, func() -> void:
			for k in cast.size():
				_hear(k, player.global_position)
				_moments().call("_face", k, &"grin", 2.2)
				_moments().call("_clip", k, &"hop"))
	else:
		_after(1.2, func() -> void:
			for k in cast.size():
				_hear(k, Yard.by_gate(pen, -2.5 + 1.45 * gap, -1.45)))
	_rounds += 1
	_lamps().call("stirred", pen)
	state = OVER
	if _rounds >= ROUNDS:
		_after(2.8, func() -> void:
			_done_day = _day
			if gap < 0:
				Bark.pop(cast[0], "Bedtime.", 1.8))
		_after(0.8, get_up)
	else:
		_after(3.0, _whisper)
