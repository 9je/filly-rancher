extends Node3D
## TWILIGHT'S SLUMBER PARTY ("Look Before You Sleep", S1E8). Read and looked at on the show's wiki (page and gallery, 2026-12-31):
##   73, 74, 92   "Slumber 101: Everything You Ever Wanted to Know About Slumber Parties But Were Afraid to Ask": brown boards, gold bands, a
##                pillow on a sky-blue badge. 118, 147: a red quill ticks things off in it by magic. "Check."
##   86 to 114    mint green mud on their faces, laid on with a hoof; Applejack gets two slices of cucumber on her eyes, and eats them (104)
##   120 to 146   ghost stories: lights out, lightning, "...was the HEADLESS HORSE!", and two of them in each other's hooves
##   161 to 186   truth or dare, which comes to nothing but dares
##   188 to 211   a pillow fight nopony wanted: pale blue pillows, feathers everywhere, Twilight in the middle of it with one on her head
##   244 to 283   the tree struck by lightning comes in at the window, and the book has nothing on that. Twilight looks and looks.
##
## HERE: an evening of storm at home, IN a pen (nopony has to leave it): a sheet on poles, a lantern on the ground, pillows round it, Twilight at
## the back with her book, whoever lives there close together, and you among them. Walk in, or E at the gate, and there are two or three things of
## the list tonight (PARTIES), others the next time. Every beat has its own shot (SHOTS), nothing else is on the screen, one speaks at a time.
## You do them:
##   MUD     you lay it on, and the cucumber. One eats hers. Then it is your turn.
##   PILLOWS all over the pen. They wind up before they throw, and duck; a ring shows where it comes down. Three hits and you are under them.
##   STORY   Twilight tells it, you say who stood behind her. For as long as the lightning is there, so does he.
##   DARE    truth (three to pick from) or a dare: stand still, hop, fetch one in the dark.
##   BRANCH  heave, on the word.
##   (The branch: a flash, a crack, everypony jumps, and THEN it comes through the sheet.)
## WHEN   first on the second evening from FIRST_DAY on that is nopony's story, then every GAP days; it brings its own weather unless the day's was
##        made to order in Cloudsdale. PAY once, that evening.
## TWILIGHT SENT: the book lies there in the storm by itself, one box ticked. Nothing can be done with it.
## In the story: slumber_day (the last one), slumber_n (how many).

const GameProps := preload("res://world/game_props.gd")
const ReaderScript := preload("res://systems/reader.gd")
const Bark := preload("res://ui/bark.gd")
const CardsScript := preload("res://ui/tale_cards.gd")
const Tales := preload("res://world/camp_tales.gd")
const Yard := preload("res://world/home_yard.gd")
const Lamps := preload("res://world/home_lamps.gd")
const Chin := preload("res://world/chin_up.gd")
const Guard := preload("res://ui/face_guard.gd")
const MenuStyle_ := preload("res://ui/menu_style.gd")
const Knots := preload("res://world/home_knots.gd")
const HouseStyle := preload("res://ui/house_style.gd")
const InputDevice_ := preload("res://systems/input_device.gd")
const Mask := preload("res://world/mud_mask.gd")
const Crusaders := preload("res://world/crusaders.gd")
const GroundCue := preload("res://world/ground_cue.gd")
const WorldStateScript := preload("res://systems/world_state.gd")
const SHEET := preload("res://assets/textures/tale_shadows.png")
const HER := &"twilight"
const SND := "res://assets/audio/scenes/"
const SOUNDS: Array[String] = ["cloud/thunder_big.wav", "cloud/thunder.wav", "cloud/poof.wav", "cloud/whoosh.wav", "apple/splat.wav", "visits/apple_crunch.wav",
	"improve/crack_2.wav", "spike/creak.wav", "improve/ding.wav"]
const PROPS: Array[StringName] = [&"sl_book", &"sl_quill", &"sl_roof", &"lantern", &"tw_pillow", &"sl_bowl", &"sl_slice", &"sl_feather", &"sl_branch"]
const FIRST_DAY := 1
const GAP := 4
const PAY := 25
const NEAR := 40.0
const FAR := 62.0
const PALE := Color(0.50, 0.78, 0.96)
## Every box is ticked from somewhere else.
const TICKED: Array[StringName] = [&"over", &"list", &"faces", &"over"]
const PARTIES: Array[Array] = [[&"mud", &"pillows"], [&"story", &"dare", &"branch"], [&"pillows", &"story"], [&"mud", &"dare"], [&"story", &"pillows", &"branch"], [&"dare", &"mud"]]
## In the pen: [along the fence, out from its middle toward the gate].
const HOST := Vector2(0.0, -3.0)
const BOOK := Vector2(-1.3, -2.75)
## (Off to the side: before the lens it lay over Twilight's face.)
const LANTERN := Vector2(0.75, -1.45)
## Under her chin, for a story.
const CHIN := Vector2(0.0, -2.2)
const YOU := Vector2(0.35, 0.6)
const SEATS: Array[Vector2] = [Vector2(-1.8, -0.95), Vector2(1.95, -0.95), Vector2(-0.95, 0.4), Vector2(1.7, 0.4), Vector2(-2.8, -0.05), Vector2(3.0, -0.1)]
const PILES: Array[Vector2] = [Vector2(-3.2, 1.9), Vector2(3.1, 1.6), Vector2(-3.3, -3.2)]
## name -> [eye, aim (along, out, up), how wide, how bright]
const SHOTS := {
	&"book": [Vector3(-0.55, -0.35, 1.6), Vector3(-0.72, -2.9, 0.92), 46.0, 1.0],
	# (Over the back of the book, at her who reads it; and the page itself.)
	&"over": [Vector3(-2.45, -2.6, 1.3), Vector3(-0.3, -2.95, 1.12), 40.0, 1.0],
	&"list": [Vector3(-1.05, -1.45, 1.4), Vector3(-1.34, -2.75, 0.72), 38.0, 1.0],
	&"faces": [Vector3(0.1, -3.45, 1.6), Vector3(-0.05, -0.4, 0.95), 58.0, 0.62],
	&"all": [Vector3(2.9, 3.3, 2.5), Vector3(-0.15, -1.75, 0.8), 50.0, 0.8],
	&"arena": [Vector3(2.0, 3.65, 3.2), Vector3(-0.35, -1.1, 0.55), 68.0, 1.0],
}
## What stood behind her: [picture, on the card, what they say to it, what comes of it].
const ENDS: Array[Array] = [
	["headless", "The Headless Horse", "AAAAAH!", "drop"], ["duck", "A duck", "...Is that it?", "flat"], ["you", "You", "It's YOU?!", "back"],
	["kettle", "The dishes", "NOT THE DISHES!", "drop"], ["owl", "Who?", "Who? WHO?!", "hop"], ["claw", "The rent", "...That's not funny.", "back"]]
const TELLS: Array[Array] = [["Three ponies. One pen. Rain.", "Then there were TWO.", "And right behind her stood..."],
	["It was a night like this one.", "It WAS this one.", "She turned around. And there..."],
	["Somepony left the gate open.", "It wasn't open to get OUT.", "It was open for..."]]
const DARES: Array[StringName] = [&"still", &"hop", &"fetch"]
const BAIT: Array[String] = ["Your tail's on fire.", "Free cake!", "Is that a spider?", "Mayor's behind you.", "You've got mud there."]
const FIGHT := 55.0
const YOURS := 3

enum { OFF, LAID, BUSY }
var ranch: Node3D
var player: CharacterBody3D
var state := OFF
var busy: bool:
	get: return state == BUSY
var pen: Node3D
var her: StageActor
var step := &""
var cards: Control
var cast: Array = []
## Tonight's things, and which of them is on.
var list: Array = []
var at_step := -1
var masks := {}
var _phase := 0
var _day := -1
var _done_day := -9
var _asked_day := -9
var _root: Node3D
var _book: Node3D
var _quill: Node3D
var _ticks: Array = []
var _made := 0
var _kept := {}
var _then: Array = []
var _look := 0.0
var _call_t := 3.0
var _calls := 0
var _t := 0.0
var _hold := Vector3.INF
var _bolt := 0.0
var _glow: OmniLight3D
var _lantern: Node3D
var _chin: Node
var _found := {}
## Whose face the picture is of (null: of the place), and where the lens stands from it.
var _of: Node3D
var _off := Vector3.ZERO
var _seen_at := Vector3.ZERO
## Left out of this shot: they stood on the glass.
var _out: Array = []
var _line: Label
var _line_of: Label3D
var _ui: CanvasLayer
var _key: PanelContainer
var _key_row: HBoxContainer
var _key_said := ""
var _shot_from: Transform3D
var _shot_to: Transform3D
var _dim: CameraAttributesPractical
var _cut := &""
var _flash: OmniLight3D
var _shadow: MeshInstance3D
var _down: Array[Node3D] = []
var _n := 0
## Whose pillow is whose (cast -> SEATS).
var _seat: Array = []
## Npc -> whom she was following, or null.
var _aside := {}
var _aside_t := 0.0
var _lens: Camera3D
var _lens_t := 0.0
var _back_to: Camera3D
var _s := {}


func setup(ranch_: Node3D, player_: Node3D) -> void:
	name = "HomeSlumber"
	ranch = ranch_
	player = player_ as CharacterBody3D
	add_to_group(&"home_life")


func on() -> String:
	return "slumber " + String(step) if busy else ""


func tick(phase: int, day: int) -> void:
	_phase = phase
	_day = day
	if _asked_day != day:
		_asked_day = day
		_order(day)


func _story() -> Object:
	return ranch.call("get_story")


func _moments() -> Node3D:
	return ranch.call("pen_moments")


## Is this one of its evenings?
func evening(day: int) -> bool:
	var s := _story()
	if s == null or day < FIRST_DAY or bool(ranch.call("homes_real")) or bool(s.call("has_flag", "gray_whole")):
		return false
	var last := int(s.call("get_var", "slumber_day", -9))
	if last == day:
		return true
	if last >= 0 and day - last < GAP:
		return false
	return not bool((ranch.call("crusader_camp") as Object).call("somepony", day, 3))


## Its own weather, asked for in the morning, if nopony has ordered the day's already.
func _order(day: int) -> void:
	var w: Object = ranch.get("_world")
	if w == null or not evening(day) or int(w.get("_ordered_cycle")) == day or bool(w.call("is_pinned")):
		return
	w.set("evening_storm", day)
	w.call("set_elapsed", w.call("elapsed"))


## The pen it is at: the first with two at home. Null for none.
func _where() -> Node3D:
	var best: Node3D = null
	for slot: Node in ranch.call("_plot_slots"):
		var p := slot.call("get_built") as Node3D
		if p == null or not p.has_method("gate_point") or _guests(p).size() < 2:
			continue
		if best == null or (p.call("ponies") as Array).size() > (best.call("ponies") as Array).size():
			best = p
	return best


func _guests(p: Node3D) -> Array:
	return (p.call("ponies") as Array).filter(func(i: Variant) -> bool: return StringName(i.data_id) != HER)


## The others leave this pen's evening alone till it is over (home_pass.gd, home_lamps.gd).
func has(p: Node3D) -> bool:
	return state != OFF and pen == p and _done_day != _day and not alone()


func alone() -> bool:
	return StageActor.is_gone(ranch, HER)


func at(v: Vector2) -> Vector3:
	return Yard.by_gate(pen, v.x, v.y - Pen.HALF_EXTENT)


## How they stand in the middle of it: along, out, up.
func _p3(v: Vector3) -> Vector3:
	return at(Vector2(v.x, v.y)) + Vector3(0, v.z, 0)


func _fine() -> bool:
	return bool(_moments().call("_quiet"))


func _want(path: String) -> bool:
	if _kept.has(path):
		return true
	if not _kept.has("?" + path):
		_kept["?" + path] = true
		ReaderScript.ask(path)
	match ReaderScript.status(path):
		ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
		ResourceLoader.THREAD_LOAD_LOADED:
			_kept[path] = ReaderScript.take(path)
		_:
			_kept[path] = null
	return true


func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	_lightning(delta)
	if busy:
		Crusaders.quiet(ranch)
		return
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.1
	var on_now := _phase >= 2 and evening(_day)
	if state != OFF and (not on_now or not is_instance_valid(pen) or Yard._flat(pen.global_position, player.global_position) > FAR):
		_put_away()
		return
	if not on_now or _made < 0:
		return
	if state == OFF:
		if pen == null or not is_instance_valid(pen):
			pen = _where()
		if pen == null or Yard._flat(pen.global_position, player.global_position) > NEAR:
			pen = null
			return
		_lay()
		return
	_wait_for_you()


## A piece in a turn, each when its file has been read.
func _lay() -> void:
	for p in PROPS:
		if not _want(GameProps.DIR + String(p) + ".glb"):
			return
	for w in SOUNDS:
		if not _want(SND + w):
			return
	if not alone() and not StageActor.may_stand(HER):
		return
	if _root == null:
		_root = Node3D.new()
		add_child(_root)
	match _made:
		0:
			_book = _put(&"sl_book", BOOK, 0.0)
			_ticks = []
			for i in 5:
				var t := _book.find_child("Tick%d*" % i, true, false) as Node3D
				_ticks.append(t)
				t.visible = alone() and i == 0
		1:
			_quill = _put(&"sl_quill", BOOK + Vector2(0.62, 0.1), 0.0)
			if alone():
				_quill.rotation.z = 1.45
		2:
			# (The Big Pen has its own over the back row: home_lamps.gd.)
			if not alone() and int(pen.get("capacity")) < Lamps.ROOF_FROM:
				_put(&"sl_roof", Vector2(0.0, Lamps.ROOF_OUT), 0.0)
		3:
			if not alone():
				_lantern = _put(&"lantern", LANTERN, 0.0)
				_lantern.position.y += 0.42
				_glow = OmniLight3D.new()
				_glow.light_color = Color(1.0, 0.80, 0.50)
				_glow.omni_range = 5.5
				_glow.light_energy = 1.1
				_glow.shadow_enabled = false
				_root.add_child(_glow)
				_glow.global_position = at(LANTERN) + Vector3(0, 0.55, 0)
		4:
			if not alone():
				for v: Vector2 in SEATS.slice(0, clampi(_guests(pen).size(), 2, SEATS.size())) + [YOU]:
					_pillow_down(v, 0.02)
		5:
			if not alone():
				for v: Vector2 in PILES:
					for k in 2:
						_pillow_down(v + Vector2(0.22 * k, 0.1 * k), 0.05 + 0.24 * k)
		6:
			_flash = OmniLight3D.new()
			_flash.light_color = Color(0.82, 0.88, 1.0)
			_flash.omni_range = 26.0
			_flash.light_energy = 0.0
			_flash.shadow_enabled = false
			_root.add_child(_flash)
			_flash.global_position = at(Vector2(0, 2.0)) + Vector3(0, 7.0, 0)
		7:
			if not alone():
				her = StageActor.spawn(_root, HER, at(HOST))
				her.only_one(false)
				her.face(at(Vector2(0, 4.0)))
				her.clip(&"sit")
				_chin = Chin.on(her)
				her.express(&"happy")
		_:
			state = LAID
			return
	_made += 1


func _put(id: StringName, where: Vector2, turn: float) -> Node3D:
	var n := GameProps.make(id)
	_root.add_child(n)
	n.global_position = at(where)
	var o := (at(where + Vector2(0, 1)) - at(where)) * Vector3(1, 0, 1)
	n.rotation.y = atan2(o.x, o.z) + turn
	return n


func _pillow(size := 1.0) -> Node3D:
	var n := GameProps.make(&"tw_pillow")
	_root.add_child(n)
	GameProps.tint(n, PALE)
	n.scale = Vector3.ONE * size
	return n


func _pillow_down(where: Vector2, up: float) -> void:
	var n := _pillow()
	n.global_position = at(where) + Vector3(0, up, 0)
	n.rotation = Vector3(0.05, _down.size() * 1.9, 0.06)
	_down.append(n)


func _put_away() -> void:
	if busy:
		_over()
	for k: Variant in masks.keys():
		if is_instance_valid(masks[k]):
			(masks[k] as Node).queue_free()
	masks.clear()
	if is_instance_valid(_root):
		_root.queue_free()
	_root = null
	her = null
	_flash = null
	_glow = null
	_lantern = null
	_chin = null
	_found.clear()
	_lens = null
	_of = null
	_out.clear()
	_shadow = null
	_down.clear()
	_made = 0
	pen = null
	state = OFF


func _say(words: String, secs := 2.2) -> void:
	if is_instance_valid(her):
		_one(her)
		Bark.game_line(her, words, secs, HER)


func _their(i: int, words: String, secs := 1.8) -> void:
	if i < cast.size() and is_instance_valid(cast[i]):
		_one(cast[i])
		Bark.game_line(cast[i], words, secs)


## One speaks at a time: whoever was still at it is done.
func _one(_who: Node3D) -> void:
	Bark.nopony_talks()
	for b: Node in get_tree().get_nodes_in_group(&"barks"):
		if solo_is(b.get_parent()):
			b.queue_free()


func solo_is(n: Node) -> bool:
	return n == player or n == her or cast.has(n)


func snd(file: String, p: Vector3, db := 0.0, tone := 1.0) -> void:
	var s := _kept.get(SND + file) as AudioStream
	if s == null:
		return
	var a := AudioStreamPlayer3D.new()
	a.stream = s
	a.volume_db = db
	a.pitch_scale = tone
	a.unit_size = 12.0
	a.max_distance = 90.0
	if AudioServer.get_bus_index(&"SFX") >= 0:
		a.bus = &"SFX"
	add_child(a)
	a.global_position = p
	a.finished.connect(a.queue_free)
	a.play()


func strike(power := 1.0) -> void:
	_bolt = power
	snd("cloud/thunder_big.wav" if power >= 1.0 else "cloud/thunder.wav", player.global_position + Vector3(0, 9, 0), -4.0 if power >= 1.0 else -12.0)


func _lightning(delta: float) -> void:
	if _flash == null:
		return
	_bolt = maxf(0.0, _bolt - delta * 1.7)
	# (Twice, as it does.)
	_flash.light_energy = 9.0 * _bolt * (1.0 if fmod(_bolt, 0.34) > 0.1 else 0.25)


## Before you have begun: she reads, looks up, and calls.
func _wait_for_you() -> void:
	if alone() or _done_day == _day or not is_instance_valid(her):
		return
	_call_t -= 0.1
	var far := Yard._flat(her.global_position, player.global_position)
	if _call_t > 0.0 or far > 20.0 or Bark.talk_left() > 0.0 or not _fine():
		return
	_call_t = 13.0
	her.face(player.global_position)
	if _calls < 3:
		_say(["A slumber party!", "It says to invite EVERYPONY.", "I read ahead. It gets good."][_calls])
	else:
		her.clip([&"nod", &"hop"][_calls % 2])
	_calls += 1


# --- E --------------------------------------------------------------------------------------------------------------------

func on_it(p: Vector3) -> bool:
	return busy or state == LAID and _done_day != _day and not alone() and _by_it(p)


## At the gate, or anywhere in the pen.
func _by_it(p: Vector3) -> bool:
	return Yard._flat(pen.call("gate_point"), p) < 2.4 or Yard._flat(at(Vector2.ZERO), p) < 3.9


func offer(p: Vector3) -> String:
	if state == LAID:
		return "open the book" if _done_day != _day and not alone() and _by_it(p) and _fine() else ""
	if not busy:
		return ""
	if cards != null and cards.visible:
		return "this one"
	match step:
		&"mud":
			var i := _next_face()
			return ("" if i < 0 else "mud" if not masks.has(cast[i]) else "cucumber") if _s.get("go", false) else ""
		&"pillows":
			return "throw" if _s.get("go", false) and float(_s.load) <= 0.0 else ""
		&"dare":
			if _s.get("kind") == &"fetch" and _s.get("go", false):
				if not _s.has("got"):
					return "take it" if Yard._flat((_s.it as Node3D).global_position, p) < 2.0 else ""
				return "hand it over" if _by_it(p) else ""
		&"branch":
			return "heave" if _s.get("go", false) else ""
	return ""


func use() -> bool:
	if offer(player.global_position) == "":
		return false
	if state == LAID:
		return begin()
	if cards != null and cards.visible:
		_pick(int(cards.get("at")))
		return true
	match step:
		&"mud": _lay_on(_next_face())
		&"pillows": _throw()
		&"dare": _fetch()
		&"branch": _heave()
	return true


# --- the evening ----------------------------------------------------------------------------------------------------------------

func begin() -> bool:
	var m := _moments()
	m.call("stop")
	cast = (m.call("_free_ones", pen, 8) as Array).filter(func(p: Node3D) -> bool: return not bool(p.call("is_held")) and StringName(m.call("id_of", p)) != HER).slice(0, SEATS.size())
	if cast.size() < 2 or not bool(m.call("begin", &"party", pen, cast, {})):
		return false
	_row_up()
	_n = int(_story().call("get_var", "slumber_n", 0))
	_story().call("set_var", "slumber_n", _n + 1)
	_story().call("set_var", "slumber_day", _day)
	list = PARTIES[_n % PARTIES.size()]
	at_step = -1
	broke = ""
	state = BUSY
	step = &"book"
	_only_us(true)
	_back_to = get_viewport().get_camera_3d()
	_sit_down()
	_shot(&"book")
	her.face(at(BOOK))
	_say("Slumber 101. Page one!", 2.2)
	_after(3.4, _next_step)
	return true


func _row_up() -> void:
	# (Each to the seat nearest to her, so that nopony crosses the lantern.)
	_seat = []
	var free: Array = range(cast.size())
	for i in cast.size():
		var best: int = free[0]
		for k: int in free:
			if Yard._flat((cast[i] as Node3D).global_position, at(SEATS[k])) < Yard._flat((cast[i] as Node3D).global_position, at(SEATS[best])):
				best = k
		_seat.append(best)
		free.erase(best)


## While there is something to hear or to have done to them they sit on their pillows round the lantern.
func _settle() -> void:
	for i in cast.size():
		var a := _act(i)
		if a.goal != Vector3.INF:
			continue
		var to := at(SEATS[_seat[i]])
		if Yard._flat((cast[i] as Node3D).global_position, to) > 0.3:
			_moments().call("_walk", i, to, 2.9)
		elif a.pose != &"sit" and a.pose != &"lie":
			_moments().call("_stay", i, &"sit")
			_look_at(i, her.global_position)


func _next_step() -> void:
	at_step += 1
	_s = {}
	_t = 0.0
	if at_step >= list.size():
		_have_fun()
		return
	step = list[at_step]
	_sit_down()
	call(StringName("_begin_" + String(step)))


## The quill makes its tick, and she says so.
func _check(words := "Check!") -> void:
	var k := mini(at_step, 4)
	her.face(at(BOOK))
	her.express(&"grin")
	_say(words, 1.5)
	var q := _quill
	var home := q.global_position
	var there := (_ticks[k] as Node3D).global_position
	var tw := q.create_tween()
	if (_ticks[k] as VisualInstance3D) != null:
		there = (_ticks[k] as VisualInstance3D).global_transform * (_ticks[k] as VisualInstance3D).get_aabb().get_center()
	tw.tween_property(q, "global_position", there, 0.35)
	tw.tween_callback(func() -> void: (_ticks[k] as Node3D).visible = true)
	tw.tween_property(q, "global_position", home, 0.4).set_delay(0.25)
	snd("improve/ding.wav", at(BOOK), -12.0, 1.0 + 0.1 * k)
	_s["go"] = false
	step = &"book"
	_sit_down()
	_shot(TICKED[k % TICKED.size()])
	if _cut == &"faces":
		for i in cast.size():
			_moments().call("_face", i, &"grin", 1.8)
			_look_at(i, her.global_position)
		_moments().call("_clip", _n % cast.size(), &"hop")
	_after(2.1, _next_step)


func _have_fun() -> void:
	step = &"book"
	her.face(player.global_position)
	_shot(&"faces")
	_say("Have fun: CHECK.", 2.2)
	(_ticks[4] as Node3D).visible = true
	for i in cast.size():
		_moments().call("_clip", i, &"hop")
		_moments().call("_face", i, &"grin", 2.4)
	for inst: Variant in pen.call("ponies"):
		inst.happiness = minf(1.0, float(inst.happiness) + 0.06)
	var pay: Variant = (ranch.call("crusaders") as Object).get("pay")
	if pay is Callable and (pay as Callable).is_valid():
		(pay as Callable).call(PAY)
	ranch.call("_toast", "Slumber party. +%d bits" % PAY)
	_done_day = _day
	(ranch.call("home_lamps") as Node).call("stirred", pen)
	_after(2.4, _over)


func _over() -> void:
	state = LAID
	step = &""
	_then = []
	_free_you()
	if is_instance_valid(pen) and Yard._flat(player.global_position, pen.global_position) < 8.0:
		player.global_position = at(Vector2(0.0, Pen.HALF_EXTENT + 1.3)) + Vector3(0, 0.1, 0)
	_lit_from_below(false)
	_key_said = ""
	_all_back()
	_only_us(false)
	_lens_off()
	if cards != null:
		cards.call("put_away")
	for k in ["cues", "flying", "held", "fx"]:
		for n: Variant in _s.get(k, []):
			var node: Variant = n.n if n is Dictionary else n
			if is_instance_valid(node):
				(node as Node).queue_free()
	if _s.has("on_you"):
		for n: Node3D in _s.on_you:
			n.queue_free()
	_s = {}
	if is_instance_valid(_shadow):
		_shadow.visible = false
	# (Walked off in the middle of it: that was it for tonight.)
	_done_day = _day
	(ranch.call("home_lamps") as Node).call("stirred", pen)
	var m := _moments()
	if not (m.get("now") as Dictionary).is_empty() and m.get("now").kind == &"party":
		m.call("stop")
	if is_instance_valid(her):
		her.express(&"happy")
		her.face(at(BOOK))


func _after(s: float, f: Callable) -> void:
	_then.append([s, f])


## Why the last one broke off, "" when it did not (for the tests).
var broke := ""
func _why() -> String:
	var now: Dictionary = _moments().get("now")
	return "film %s, pen %s, her %s, now %s, cast %s, %.0f m off" % [Cinematic.is_playing(), is_instance_valid(pen), is_instance_valid(her), now.get("kind", "nothing"),
		cast.map(func(p: Variant) -> bool: return is_instance_valid(p)), Yard._flat(pen.global_position, player.global_position) if is_instance_valid(pen) else -1.0]


func _broken() -> bool:
	var now: Dictionary = _moments().get("now")
	return Cinematic.is_playing() or not is_instance_valid(pen) or not is_instance_valid(her) or now.is_empty() or now.kind != &"party" \
		or cast.any(func(p: Variant) -> bool: return not is_instance_valid(p)) or Yard._flat(pen.global_position, player.global_position) > 34.0


func _physics_process(delta: float) -> void:
	if not busy:
		return
	if _broken():
		broke = _why()
		_over()
		return
	_t += delta
	if _hold != Vector3.INF:
		var to_her := her.global_position - _hold
		player.call("carry_to", _hold, true)
		if player.has_method("carried_facing"):
			player.call("carried_facing", atan2(-to_her.x, -to_her.z), 0.0, &"sit" if step != &"branch" else &"")
	elif _cut == &"arena":
		_stay_in()
	if cards != null and cards.visible and float(_s.get("asked", 0.0)) + 16.0 < _t:
		_pick(randi() % 3)
	if not _s.get("loose", false):
		_settle()
	_show_key()
	_lens_goes(delta)
	_clear_the_yard(delta)
	if step != &"book":
		var f := StringName("_run_" + String(step))
		if has_method(f):
			call(f, delta)
	var left := delta
	for row: Array in _then.duplicate():
		row[0] -= left
		if float(row[0]) <= 0.0 and _then.has(row):
			_then.erase(row)
			(row[1] as Callable).call()
			if not busy:
				return


## Whoever comes by (Fennel, Marigold, Tumble at your heels) looks on from the side: they stood in the middle of the pillows.
func _clear_the_yard(delta: float) -> void:
	_aside_t -= delta
	if _aside_t > 0.0 or not ranch.is_inside_tree():
		return
	_aside_t = 0.6
	for n: Node in get_tree().get_nodes_in_group(Npc.GROUP):
		var p := n as Npc
		# (Those who only stand there are sent to the edge by people.gd, as from a pony's game; here are those at your heels.)
		if p == null or p.mode == Npc.Mode.STAND and not _aside.has(p) or not p.is_visible_in_tree() or Yard._flat(p.global_position, at(Vector2.ZERO)) > 9.0 and not _aside.has(p):
			continue
		if not _aside.has(p):
			_aside[p] = p.follow_target if p.mode == Npc.Mode.FOLLOW else null
		var to := at(Vector2(8.6 + 0.4 * (_aside.keys().find(p) % 2), 5.6 + 1.5 * _aside.keys().find(p)))
		if Yard._flat(p.global_position, to) > 0.8 and (p.mode != Npc.Mode.WALK_TO or p.walk_target.distance_to(to) > 0.5):
			p.set_mode_walk_to(to)


func middle() -> Vector3:
	return at(Vector2.ZERO) if is_instance_valid(pen) else Vector3.INF


## From the first page to the last box: no badge, no price, no bubble, no board, and nopony else has a word.
func _only_us(yes: bool) -> void:
	_screen(yes)
	Bark.solo = self if yes else null
	Bark.solo_too.clear()
	PlaceSign.under = middle() if yes else Vector3.INF
	if is_instance_valid(pen):
		if yes:
			Bark.solo_too.append(pen)
			pen.set_meta(&"party", true)
		else:
			pen.remove_meta(&"party")
	if yes:
		Bark.solo_too.append(player)


# --- the picture ----------------------------------------------------------------------------------------------------------------

## A cut, and then the lens comes nearer by a hair.
func _shot(which: StringName, bright := 1.0) -> void:
	var row: Array = SHOTS[which]
	_of = null
	_cut_to(which, _p3(row[0]), _p3(row[1]), row[2], minf(bright, row[3]) if bright < 1.0 else row[3])


func _cut_to(which: StringName, eye: Vector3, aim: Vector3, wide: float, bright: float) -> void:
	_cut = which
	if _lens == null:
		_lens = Camera3D.new()
		_lens.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		_lens.near = 0.05
		_dim = CameraAttributesPractical.new()
		_lens.attributes = _dim
		_root.add_child(_lens)
	_dim.exposure_multiplier = bright
	_lens.fov = wide
	_shot_from = Transform3D(Basis.looking_at(aim - eye, Vector3.UP), eye)
	_shot_to = Transform3D(_shot_from.basis, eye.lerp(aim, 0.05))
	_lens.global_transform = _shot_from
	_lens_t = 0.0
	if is_inside_tree():
		_lens.make_current()
	if _lit and which == &"faces":
		_lantern_at(at(CHIN))
	# Twilight looks up at who looks at her; over the book too.
	if is_instance_valid(_chin):
		_chin.set("at", eye if which == &"over" or which == &"face" and _of == her else at(YOU) + Vector3(0, 1.2, 0) if which != &"book" and which != &"list" else Vector3.INF)
	# (What comes near a film's lens on purpose is not dots: systems/cinematic.gd.)
	Cinematic._door(true)
	_all_in()
	_off_the_glass()


## HER FACE FILLS IT, wherever she has got to: from in front of her, round to the side as far as it takes until nothing stands between.
func _shot_of(p: Node3D, bright := 1.0, far := 1.75) -> void:
	_of = p
	_seen_at = _eyes(p)
	var mid := at(Vector2(0.0, -1.2)) if p != her else at(YOU)
	var to := (mid - p.global_position) * Vector3(1, 0, 1)
	to = to.normalized() if to.length() > 0.2 else Vector3.BACK
	var things: Array[Vector3] = [at(BOOK) + Vector3(0, 0.8, 0)]
	if not (p == her and _lit):
		things.append(at(CHIN if _lit else LANTERN) + Vector3(0, 0.85, 0))
	for turn: float in [0.3, -0.3, 0.55, -0.55, 0.8, -0.8, 1.1, -1.1]:
		# (From a little under her eyes: a fringe hangs over them, and nopony looks down on who tells the story.)
		_off = to.rotated(Vector3.UP, turn) * far + Vector3(0, -0.14, 0)
		var eye := _seen_at + _off
		var o := (eye - at(Vector2.ZERO)) * Vector3(1, 0, 1)
		if maxf(absf(o.x), absf(o.z)) < Pen.HALF_EXTENT - 0.45 and things.all(func(q: Vector3) -> bool:
				return Geometry3D.get_closest_point_to_segment(q, eye, _seen_at).distance_to(q) > 0.8):
			break
	if p == her and _lit:
		# (Low in the corner, before her: the light is under her chin, the lantern is not on her nose.)
		var aside := Vector3(_off.z, 0, -_off.x).normalized()
		_lantern_at(her.global_position + (_off * Vector3(1, 0, 1)).normalized() * 1.0 + aside * 0.62)
	_cut_to(&"face", _seen_at + _off, _seen_at, 42.0, bright)


func _lantern_at(p: Vector3) -> void:
	if is_instance_valid(_lantern):
		p.y = Yard._ground(pen, p)
		_lantern.global_position = p + Vector3(0, 0.42, 0)


## The middle between her eyes, as she is drawn.
func _eyes(p: Node3D) -> Vector3:
	if p == her and is_instance_valid(_chin) and bool(_chin.get("seen")):
		return (_chin.get("face_now") as Transform3D).origin
	if not _found.has(p):
		_found[p] = Mask.seek(p)
	var f: Array = _found[p]
	return Mask.frame(f[0], f[1], f[2], f[3]).origin if not f.is_empty() and is_instance_valid(f[0]) and f[0].is_inside_tree() else Guard.head_of(p)


## Everypony who can be in the picture.
func _bodies() -> Array:
	return (cast + [her, player]).filter(func(p: Variant) -> bool: return is_instance_valid(p))


func _drawn(p: Node3D) -> Node3D:
	var v := p.get_node_or_null(^"Visuals") as Node3D
	return v if v != null else p


func _all_in() -> void:
	for v: Variant in _out:
		if is_instance_valid(v):
			(v as Node3D).visible = true
	_out.clear()


## How near somepony is to the glass: her head, her chest and her rump, less what she measures round them.
func _near_glass(p: Node3D) -> float:
	var head := Guard.head_of(p)
	var ahead := (head - p.global_position) * Vector3(1, 0, 1)
	var chest := p.global_position + Vector3(0, 0.75, 0)
	var from := _lens.global_position
	return minf(from.distance_to(head) - 0.42, minf(from.distance_to(chest) - 0.45, from.distance_to(chest - ahead) - 0.45))


## NOPONY IS ON THE LENS. Whoever stands there is left out of this shot (she is back at the next cut), and so is whoever stands before the one
## it is of. (Twilight's own head, seen from inside, filled half the picture while the others gasped.)
func _off_the_glass() -> void:
	if _cut == &"" or _lens == null:
		return
	var close := _cut in [&"face", &"book", &"over", &"list"]
	var to := -_lens.global_basis.z
	var subject: Node3D = her if _cut in [&"book", &"over", &"list"] else _of
	var deep := to.dot(subject.global_position - _lens.global_position) if close and is_instance_valid(subject) else 0.0
	for p: Node3D in _bodies():
		var v := _drawn(p)
		if p == subject or not v.visible:
			continue
		var d := to.dot(p.global_position - _lens.global_position)
		if _near_glass(p) < GLASS or close and d > -0.6 and d < deep + 0.45:
			_leave_out(p)
	# (And a thing that is nearer than that: the lantern, a pillow in the air.)
	for n: Node3D in _small_things():
		if _thing_near(n) < GLASS:
			n.visible = false
			_out.append(n)


## SHE AND ALL SHE WEARS: two slices of cucumber hung in the air where a guest had been.
func _leave_out(p: Node3D) -> void:
	var v := _drawn(p)
	v.visible = false
	_out.append(v)
	for n: Variant in _worn(p):
		(n as Node3D).visible = false
		_out.append(n)


## What is drawn on her and is not her own body: the slices, a pillow held up, those she is under.
func _worn(p: Node3D) -> Array:
	# (A list of no kind: her pillow is gone once it is thrown, and a typed list asks a thing that is gone what it is. Every release build
	# dies of that, where a debug one only says so: soak bots, two crashes, 2027-01-01.)
	var out: Array = []
	out.append_array(p.get_children().filter(func(n: Node) -> bool: return n is Node3D and not n is Label3D and not n is CollisionShape3D and n != _drawn(p)))
	if p == player:
		out.append_array(_s.get("on_you", []))
	var i := cast.find(p)
	if i >= 0 and i < (_s.get("them", []) as Array).size() and is_instance_valid(_s.them[i].held):
		out.append(_s.them[i].held)
	return out.filter(func(n: Variant) -> bool: return is_instance_valid(n) and (n as Node3D).visible)


## Worn by nopony: drawn while she who has it on is not (the tests want none).
func worn_alone() -> Array[String]:
	var out: Array[String] = []
	for p: Node3D in _bodies():
		if not _drawn(p).visible:
			for n: Node3D in _worn(p):
				if n is VisualInstance3D or not n.find_children("*", "VisualInstance3D", true, false).is_empty():
					out.append("%s: %s of %s" % [_cut, n.name, p.name])
	return out


## What the fade at the lens would touch right now (the tests want none, ever).
const GLASS := 0.5
func on_the_glass() -> Array[String]:
	var out: Array[String] = []
	if _cut == &"" or _lens == null:
		return out
	for p: Node3D in _bodies():
		if _drawn(p).visible and _near_glass(p) < 0.42:
			out.append("%s %s %.2f" % [_cut, p.name, _near_glass(p)])
	for n: Node3D in _small_things():
		var near := _thing_near(n)
		if near < 0.42:
			out.append("%s %s %.2f" % [_cut, n.name, near])
	return out


## What of the set lies, stands or flies within reach of the lens and is drawn.
func _small_things() -> Array:
	return (_root.get_children() + _s.get("on_you", [])).filter(func(n: Variant) -> bool:
		return is_instance_valid(n) and n is Node3D and n != her and n != _lens and n != _shadow and not n is Light3D and n.visible \
			and n.global_position.distance_to(_lens.global_position) < 3.4)


func _thing_near(n: Node3D) -> float:
	var least := INF
	for g: Node in [n] + n.find_children("*", "MeshInstance3D", true, false):
		var m := g as MeshInstance3D
		if m == null or m.mesh == null or not m.is_visible_in_tree():
			continue
		var box := m.get_aabb()
		if box.size.length() < 3.5:
			var q := m.global_transform.affine_inverse() * _lens.global_position
			least = minf(least, (m.global_transform * q.clamp(box.position, box.end)).distance_to(_lens.global_position))
	return least


func _lens_off() -> void:
	_all_in()
	if _cut != &"":
		Cinematic._door(false)
	_cut = &""
	_of = null
	if _lens != null and _lens.current:
		_lens.clear_current()
		if is_instance_valid(_back_to):
			_back_to.make_current()


func _lens_goes(delta: float) -> void:
	if _lens == null or _cut == &"":
		return
	_lens_t += delta
	if is_instance_valid(_of):
		# (She nods, laughs, hops: it goes with her, not at once.)
		_seen_at = _seen_at.lerp(_eyes(_of), 1.0 - exp(-7.0 * delta))
		var eye := _seen_at + _off * lerpf(1.0, 0.95, smoothstep(0.0, 5.0, _lens_t))
		_lens.global_transform = Transform3D(Basis.looking_at(_seen_at - eye - Vector3(0, 0.05, 0), Vector3.UP), eye)
	else:
		_lens.global_transform = _shot_from.interpolate_with(_shot_to, 0.0 if _cut == &"arena" else smoothstep(0.0, 5.0, _lens_t))
	_off_the_glass()


## You on your pillow with the rest of them.
func _sit_down() -> void:
	_hold = at(YOU)


func _stand_up() -> void:
	_free_you()


## The game's own signs go out of the picture, all at once and without a word to them; the key you need is drawn here.
func _screen(ours: bool) -> void:
	var hud := ranch.get_node_or_null(^"HUD") as CanvasLayer
	if hud != null:
		hud.offset = Vector2(0, 20000) if ours else Vector2.ZERO
	if ours and _ui == null:
		_ui = CanvasLayer.new()
		_ui.layer = 3
		add_child(_ui)
		_key = PanelContainer.new()
		_key.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_key.add_theme_stylebox_override("panel", HouseStyle.pill_box(24, 0.9, Vector2(10, 6)))
		_key_row = HBoxContainer.new()
		_key_row.add_theme_constant_override(&"separation", 12)
		_key.add_child(_key_row)
		_ui.add_child(_key)
	if _ui != null:
		_ui.visible = ours


## WHAT IS SAID IS READ AT THE FOOT OF THE PICTURE while the lens is near (over a head it was above the frame); in a fight it is over whoever says it.
func _show_line() -> void:
	if _ui == null:
		return
	if _line == null:
		_line = Label.new()
		_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_line.add_theme_font_override(&"font", MenuStyle_.title_font())
		_line.add_theme_font_size_override(&"font_size", 38)
		_line.add_theme_color_override(&"font_color", Color(1, 1, 1))
		_line.add_theme_constant_override(&"outline_size", 14)
		_ui.add_child(_line)
	var now: Label3D = null
	for b: Node in get_tree().get_nodes_in_group(&"barks"):
		if b is Label3D and not b.is_queued_for_deletion() and solo_is(b.get_parent()):
			(b as Label3D).layers = 1 if _cut in [&"arena", &""] else 0
			if (b as Label3D).visible:
				now = b
	_line.visible = now != null and not _cut in [&"arena", &""]
	if now == null:
		_line_of = null
		return
	if now != _line_of:
		_line_of = now
		_line.text = now.text
		var c := Color(0.45, 0.2, 0.62)
		if now.get_parent() != her:
			var inst: Variant = pen.call("find_pony", _uid(now.get_parent()))
			c = Knots.color_of(inst) if inst != null else Color(0.25, 0.12, 0.3)
		_line.add_theme_color_override(&"font_outline_color", Color.from_hsv(c.h, minf(1.0, c.s * 1.2), 0.42))
	_line.modulate.a = now.modulate.a
	var see := _line.get_viewport_rect().size
	_line.size = Vector2(see.x, 50.0)
	_line.position = Vector2(0.0, see.y * (0.06 if cards != null and cards.visible else 0.83))


func _show_key() -> void:
	_show_line()
	if _key == null:
		return
	var verb := "" if cards != null and cards.visible else offer(player.global_position)
	_key.visible = verb != ""
	if verb == "" or verb == _key_said:
		_key.position = Vector2((_key.get_viewport_rect().size.x - _key.size.x) * 0.5, _key.get_viewport_rect().size.y * (0.84 if _cut == &"arena" else 0.74))
		return
	_key_said = verb
	HouseStyle.fill_glyph_row(_key_row, ["", InputDevice_.hint(&"interact"), verb.capitalize()], 24, HouseStyle.CREAM, 36.0)
	_key.reset_size()


func _all_back() -> void:
	for p: Variant in _aside:
		if is_instance_valid(p) and is_instance_valid(_aside[p]):
			(p as Npc).set_mode_follow(_aside[p])
	_aside.clear()


## In a fight or a dare you go where you like, in the pen.
func _stay_in() -> void:
	var m := at(Vector2.ZERO)
	var off := player.global_position - m
	var most := Pen.HALF_EXTENT - 0.55
	if maxf(absf(off.x), absf(off.z)) > most:
		player.global_position = Vector3(m.x + clampf(off.x, -most, most), player.global_position.y, m.z + clampf(off.z, -most, most))
	# (Not under the lens, with three pillows on your head.)
	var o := (at(Vector2(0, 1)) - at(Vector2(0, 0)))
	var deep := o.dot(player.global_position - m)
	if deep > 2.3:
		player.global_position -= o * (deep - 2.3)


func _free_you() -> void:
	if _hold != Vector3.INF:
		_hold = Vector3.INF
		player.call("let_go")


func _act(i: int) -> Dictionary:
	return _moments().get("now").acts[i]


func _look_at(i: int, p: Vector3) -> void:
	_act(i).look = p
	_act(i).head = p + Vector3(0, 1.1, 0)


func _all_look(p: Vector3) -> void:
	for i in cast.size():
		_look_at(i, p)


func _deal(what: Array) -> void:
	if cards == null:
		cards = CardsScript.new()
		_ui.add_child(cards)
	_s["asked"] = _t
	cards.call("deal", what, 1)


func _pick(i: int) -> void:
	cards.call("put_away")
	if _s.has("picked"):
		(_s.picked as Callable).call(i)


# --- mud ------------------------------------------------------------------------------------------------------------------

func _begin_mud() -> void:
	_say("Step one. MUD.", 1.8)
	_s = {"go": false, "sliced": [], "eats": _n % cast.size(), "fx": [_put(&"sl_bowl", Vector2(0.75, -1.2), 0.0)]}
	_shot(&"all")
	_after(1.5, func() -> void:
		_s["go"] = true
		_shot_of(cast[0]))


## (You stand about: she does it, one after another. The book says everypony.)
func _run_mud(delta: float) -> void:
	if not _s.get("go", false):
		return
	_s["idle"] = float(_s.get("idle", 0.0)) + delta
	if float(_s.idle) < 12.0:
		return
	_s.idle = 9.5
	var all := cast.all(func(p: Node3D) -> bool: return masks.has(p))
	for i in cast.size():
		if not masks.has(cast[i]) or all and not (_s.sliced as Array).has(i):
			her.clip(&"nod")
			_lay_on(i)
			_s.idle = 9.5
			return


func _next_mud() -> void:
	var i := _next_face()
	if i >= 0 and step == &"mud":
		_s["go"] = true
		_shot_of(cast[i])


## Whose turn, round the lantern: mud first, and once all have it the cucumbers.
func _next_face() -> int:
	for i in cast.size():
		if not masks.has(cast[i]):
			return i
	for i in cast.size():
		if not (_s.sliced as Array).has(i):
			return i
	return -1


func _lay_on(i: int) -> void:
	if i < 0:
		return
	var p: Node3D = cast[i]
	_s["idle"] = 0.0
	player.call("play_action", &"nod") if player.has_method("play_action") else null
	_look_at(i, (_lens.global_position if _lens != null else player.global_position + Vector3(0, 1.1, 0)) - Vector3(0, 1.1, 0))
	if not masks.has(p):
		masks[p] = Mask.put(p, 0.45)
		snd("apple/splat.wav", p.global_position, -8.0, 1.1 + 0.1 * i)
		_moments().call("_face", i, [&"wince", &"oh", &"happy", &"wince"][i % 4], 1.6)
		_their(i, ["It's COLD.", "Is it meant to move?", "Ooh. Fancy.", "In my EAR?"][(i + _n) % 4], 1.6)
		if cast.all(func(q: Node3D) -> bool: return masks.has(q)):
			_s.go = false
			_after(1.5, func() -> void:
				her.face(at(YOU))
				_shot_of(her)
				_say("Now the cucumbers.", 1.8))
		else:
			_s.go = false
		_after(3.3 if not cast.any(func(q: Node3D) -> bool: return not masks.has(q)) else 1.25, _next_mud)
		return
	(_s.sliced as Array).append(i)
	if masks[p] != null:
		masks[p].call("cucumber")
	_moments().call("_face", i, &"happy", 2.0)
	if i == int(_s.eats):
		_after(1.1, func() -> void:
			if masks.get(cast[i]) != null:
				masks[cast[i]].call("eaten")
			snd("visits/apple_crunch.wav", (cast[i] as Node3D).global_position, -4.0)
			_moments().call("_face", i, &"grin", 2.0)
			_their(i, "What? They're good.", 1.8))
	_s.go = false
	if (_s.sliced as Array).size() < cast.size():
		_after(2.7 if i == int(_s.eats) else 0.9, _next_mud)
	else:
		_after(2.6, func() -> void:
			her.face(player.global_position)
			_shot_of(her)
			_say("And the host does YOU.", 1.8))
		_after(4.2, func() -> void:
			her.clip(&"nod")
			_shot_of(player)
			masks[player] = Mask.put(player, 0.6)
			snd("apple/splat.wav", player.global_position, -6.0, 0.9)
			for k in cast.size():
				_moments().call("_face", k, &"laugh", 1.8))
		_after(5.8, func() -> void: _shot(&"all"))
		_after(7.4, _check)


# --- pillows --------------------------------------------------------------------------------------------------------------------

func _begin_pillows() -> void:
	her.face(at(BOOK))
	_shot(&"over")
	_say("\"Pillow fight.\" How do you...", 2.0)
	_s = {"go": false, "load": 0.0, "hits": 0, "on_you": [], "flying": [], "held": [], "cues": [], "them": [], "her": 11.0, "her_n": 0, "t": 0.0, "fx": []}
	for i in cast.size():
		(_s.them as Array).append({"hp": 2, "next": 1.6 + 1.1 * i, "wind": -1.0, "duck": 0.0, "move": 1.0 + 0.7 * i, "held": null})
		_look_at(i, player.global_position)
	_after(1.6, func() -> void:
		_shot(&"arena")
		# (Rarity had that look too.)
		_fly(cast[0], (cast[0] as Node3D).global_position + Vector3(0, 1.8, 0), her, her.global_position, 0.6, -1))
	_after(2.7, func() -> void:
		_s["go"] = true
		_s["loose"] = true
		_stand_up()
		_their(0, "It. Is. ON.", 1.4))


func _run_pillows(delta: float) -> void:
	for f: Dictionary in (_s.flying as Array).duplicate():
		f.t += delta
		var k := clampf(float(f.t) / float(f.T), 0.0, 1.0)
		var to: Vector3 = f.to
		if is_instance_valid(f.who) and f.who is Node3D and f.who != player:
			to = (f.who as Node3D).global_position + Vector3(0, 1.1, 0)
		(f.n as Node3D).global_position = (f.from as Vector3).lerp(to, k) + Vector3(0, sin(k * PI) * float(f.high), 0)
		(f.n as Node3D).rotate_y(delta * 9.0)
		(f.n as Node3D).rotate_x(delta * 5.0)
		if k >= 1.0:
			(_s.flying as Array).erase(f)
			_lands(f)
			if not _s.has("them"):
				return
	for i in (_s.on_you as Array).size():
		var n: Node3D = _s.on_you[i]
		n.global_position = player.global_position + Vector3(0, 2.0 + 0.24 * i, 0)
		n.rotation.y = i * 0.8 + 0.1 * sin(_t * 5.0)
	if not _s.go:
		return
	_s.t += delta
	_s.load = maxf(0.0, float(_s.load) - delta)
	for i in cast.size():
		_theirs(i, delta)
	_hers(delta)
	if float(_s.t) > FIGHT:
		_end_fight("We're out of feathers.", false)


## Anywhere in the pen but on the lantern, on Twilight or on you.
func _somewhere() -> Vector3:
	for k in 6:
		var to := at(Vector2(randf_range(-3.1, 3.1), randf_range(-3.1, 2.3)))
		if Yard._flat(to, player.global_position) > 2.2 and Yard._flat(to, at(HOST)) > 1.6 and Yard._flat(to, at(LANTERN)) > 0.9:
			return to
	return at(Vector2(-2.6, 0.0))


## One of them: here and there, wind up, throw; down flat now and then when one of yours is on its way.
func _theirs(i: int, delta: float) -> void:
	var w: Dictionary = _s.them[i]
	var p: Node3D = cast[i]
	if int(w.hp) <= 0:
		return
	_look_at(i, player.global_position)
	if float(w.duck) > 0.0:
		w.duck -= delta
		if float(w.duck) <= 0.0:
			_moments().call("_stay", i)
		return
	if float(w.wind) >= 0.0:
		w.wind += delta
		(w.held as Node3D).global_position = p.global_position + Vector3(0, 2.05 + 0.1 * sin(float(w.wind) * 30.0), 0)
		if float(w.wind) > 0.75:
			w.wind = -1.0
			w.next = randf_range(2.0, 3.4) + 0.35 * cast.size()
			(w.held as Node3D).queue_free()
			w.held = null
			_moments().call("_clip", i, &"nod")
			# (At each other as well: nopony is on anypony's side.)
			var others: Array = range(cast.size()).filter(func(k: int) -> bool: return k != i and int(_s.them[k].hp) > 0)
			if not others.is_empty() and randf() < 0.4:
				_fly(p, p.global_position + Vector3(0, 2.0, 0), cast[others[randi() % others.size()]], Vector3.ZERO, 0.7, -2)
				w.next *= 0.6
				return
			var v := player.velocity * Vector3(1, 0, 1)
			var to := player.global_position + v * 0.45
			to.y = Yard._ground(pen, to)
			_fly(p, p.global_position + Vector3(0, 2.0, 0), player, to, 0.95, i)
		return
	w.move -= delta
	if float(w.move) <= 0.0:
		# (All over the place, as in the show: along the rail at a run, back, up on her hind legs, a bounce, down flat and up.)
		w.move = randf_range(0.8, 1.7)
		match randi() % 6:
			0, 1, 2:
				_moments().call("_walk", i, _somewhere(), randf_range(2.4, 3.6))
			3:
				_moments().call("_stay", i)
				_moments().call("_clip", i, &"rear")
			4:
				_moments().call("_clip", i, &"hop")
				_moments().call("_face", i, [&"grin", &"laugh", &"cocky"][randi() % 3], 1.2)
			_:
				w.duck = 0.55
				_moments().call("_stay", i, &"lie")
	w.next -= delta
	# (Two at a time at most, so that there is always a way out.)
	if float(w.next) <= 0.0 and (_s.them as Array).filter(func(x: Dictionary) -> bool: return float(x.wind) >= 0.0).size() < 2:
		w.wind = 0.0
		_moments().call("_stay", i)
		_moments().call("_face", i, &"determined", 0.9)
		w.held = _pillow(0.9)
		(_s.held as Array).append(w.held)


## As long as her look takes; at 1.3 s neither it nor her sitting down was seen to its end.
const HER_TURN := 3.1


## Twilight, who gets it in the face, asks for it to stop, and then finds that she likes it.
func _hers(delta: float) -> void:
	_s.her -= delta
	# (Book, fight, book: there must be something about this in there.)
	var was_up := int((float(_s.t) - delta) / HER_TURN) % 2
	if int(float(_s.t) / HER_TURN) % 2 != was_up:
		her.face(at(BOOK) if was_up == 1 else at(Vector2(0.4, 1.0)))
		her.clip(&"look" if was_up == 1 else &"sit")
		if int(_s.her_n) < 3:
			her.express(&"oh" if was_up == 1 else &"worried")
	if float(_s.her) > 0.0:
		return
	_s.her_n += 1
	match int(_s.her_n):
		1:
			_s.her = 2.2
			_fly(cast[cast.size() - 1], (cast[cast.size() - 1] as Node3D).global_position + Vector3(0, 1.9, 0), her, her.global_position, 0.7, -1)
		2:
			_s.her = 1.6
			_say("Not the BOOK!", 1.4)
		3:
			_s.her = 1.4
			her.express(&"cocky")
			_say("Ooh. NOW I get it.", 1.6)
		_:
			# (At whoever: she is new to it.)
			_s.her = 2.6
			her.clip(&"nod")
			var up: Array = range(cast.size()).filter(func(k: int) -> bool: return int(_s.them[k].hp) > 0)
			if int(_s.her_n) % 2 == 0 and up.size() > 1:
				_fly(her, her.global_position + Vector3(0, 2.6, 0), cast[up[randi() % up.size()]], Vector3.ZERO, 0.8, -1)
			else:
				_fly(her, her.global_position + Vector3(0, 2.6, 0), player, player.global_position, 0.95, 9)


## `by`: the number of who threw it, -1 for one that is only for show, 100 for yours.
func _fly(_from_whom: Node3D, from: Vector3, who: Node3D, to: Vector3, secs: float, by: int) -> void:
	var n := _pillow(0.95)
	n.global_position = from
	var f := {"n": n, "from": from, "to": to, "who": who, "t": 0.0, "T": secs, "by": by, "high": 1.5 if by != 100 else 0.55, "cue": null}
	if who == player:
		f.to = to + Vector3(0, 0.2, 0)
		var cue := GroundCue.make(Color(0.75, 0.9, 1.0), 0.95, 0.9)
		_root.add_child(cue)
		cue.global_position = to
		f.cue = cue
		(_s.cues as Array).append(cue)
	(_s.flying as Array).append(f)
	snd("cloud/whoosh.wav", from, -16.0, 1.2)


func _throw() -> void:
	_s.load = 0.6
	var look := -player.global_basis.z
	var vis := player.get_node_or_null(^"Visuals") as Node3D
	if vis != null:
		look = -vis.global_basis.z
	var best := -1
	var most := 0.1
	for i in cast.size():
		if int(_s.them[i].hp) <= 0:
			continue
		var d := ((cast[i] as Node3D).global_position - player.global_position) * Vector3(1, 0, 1)
		var k := look.dot(d.normalized()) - d.length() * 0.03
		if k > most:
			most = k
			best = i
	var from := player.global_position + Vector3(0, 1.7, 0)
	if best < 0:
		# (Over the hills and far away.)
		_fly(player, from, null, from + look * 9.0 - Vector3(0, 1.6, 0), 0.7, 100)
		return
	var w: Dictionary = _s.them[best]
	var far := Yard._flat((cast[best] as Node3D).global_position, player.global_position)
	# Winding up she can not get out of its way; standing about she may.
	if float(w.wind) < 0.0 and float(w.duck) <= 0.0 and randf() < clampf(0.2 + far * 0.05, 0.25, 0.6):
		w.duck = 0.95
		_moments().call("_stay", best, &"lie")
	_fly(player, from, cast[best], Vector3.ZERO, 0.28 + far * 0.035, 100)


func _lands(f: Dictionary) -> void:
	var n: Node3D = f.n
	if is_instance_valid(f.cue):
		(f.cue as Node).queue_free()
	var there := n.global_position
	var hit: Variant = f.who
	if hit == player:
		if _s.go and Yard._flat(player.global_position, f.to) < 0.85 and player.global_position.y - (f.to as Vector3).y < 0.9:
			_feathers(there)
			_you_are_hit(n)
			return
	elif hit == her:
		_feathers(there)
		her.express(&"gasp")
		her.squash()
	elif hit != null and cast.has(hit):
		var i := cast.find(hit)
		if float(_s.them[i].duck) > 0.0:
			_moments().call("_face", i, &"cocky", 1.0)
			n.global_position += Vector3(0, 0.0, 0)
		else:
			_feathers(there)
			if int(f.by) == -2:
				# (From one of them it does not count, it only lands.)
				_moments().call("_stay", i)
				_moments().call("_clip", i, &"hop")
				_moments().call("_face", i, &"gasp", 0.9)
				_s.them[i].move = 0.5
			else:
				_she_is_hit(i)
	# It lies where it fell.
	if is_instance_valid(n):
		n.global_position.y = Yard._ground(pen, n.global_position)
		n.rotation = Vector3(0, n.rotation.y, 0)
		_down.append(n)
		if _down.size() > 14:
			(_down.pop_front() as Node).queue_free()


func _she_is_hit(i: int) -> void:
	var w: Dictionary = _s.them[i]
	if int(w.hp) <= 0:
		return
	w.hp -= 1
	if w.held != null and is_instance_valid(w.held):
		(w.held as Node).queue_free()
	w.held = null
	w.wind = -1.0
	w.next = maxf(float(w.next), 1.4)
	_moments().call("_face", i, &"wince", 1.0)
	if int(w.hp) > 0:
		_moments().call("_clip", i, &"hop")
		return
	_moments().call("_stay", i, &"lie")
	_moments().call("_face", i, &"dazed", 4.0)
	_their(i, ["I'm out. I'm down.", "Tell my pillow... goodbye.", "Feathers. In my TEETH.", "Worth it."][i % 4], 1.6)
	if (_s.them as Array).all(func(x: Dictionary) -> bool: return int(x.hp) <= 0):
		_end_fight("You WON a slumber party?", true)


func _you_are_hit(n: Node3D) -> void:
	_s.hits += 1
	(_s.on_you as Array).append(n)
	n.scale = Vector3.ONE * 0.95
	n.rotation = Vector3.ZERO
	if player.has_method("show_face"):
		player.call("show_face", &"wince", 0.8)
	if int(_s.hits) >= YOURS:
		for i in cast.size():
			if int(_s.them[i].hp) > 0:
				_moments().call("_clip", i, &"hop")
				_moments().call("_face", i, &"laugh", 2.0)
		_end_fight("She's under there. Somewhere.", false)


func _end_fight(words: String, won: bool) -> void:
	if not _s.go:
		return
	_s.go = false
	for w: Dictionary in _s.them:
		if w.held != null and is_instance_valid(w.held):
			(w.held as Node).queue_free()
		w.held = null
		w.wind = -1.0
	_say(words, 2.2)
	if won and player.has_method("show_face"):
		player.call("show_face", &"grin", 2.0)
	_after(2.6, func() -> void:
		for q: Node3D in _s.on_you:
			q.queue_free()
		_s.on_you = []
		_s["loose"] = false
		her.clip(&"sit"))
	_after(3.2, _check.bind("Fight: check!"))


func _feathers(where: Vector3) -> void:
	snd("cloud/poof.wav", where, -8.0, 1.25)
	var p := CPUParticles3D.new()
	var src := (_kept[GameProps.DIR + "sl_feather.glb"] as PackedScene)
	if not _kept.has("feather"):
		var one := src.instantiate()
		_kept["feather"] = (one.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		one.free()
	p.mesh = _kept["feather"]
	p.amount = 24
	p.one_shot = true
	p.explosiveness = 0.95
	p.lifetime = 3.2
	p.direction = Vector3.UP
	p.spread = 80.0
	p.initial_velocity_min = 1.2
	p.initial_velocity_max = 4.2
	p.gravity = Vector3(0, -1.1, 0)
	p.damping_min = 1.0
	p.damping_max = 1.8
	p.angular_velocity_min = -200.0
	p.angular_velocity_max = 200.0
	p.angle_max = 360.0
	p.particle_flag_rotate_y = true
	_root.add_child(p)
	p.global_position = where + Vector3(0, 0.3, 0)
	p.emitting = true
	p.finished.connect(p.queue_free)


# --- a story -----------------------------------------------------------------------------------------------------------------------

func _begin_story() -> void:
	var tell: Array = TELLS[_n % TELLS.size()]
	_s = {"picked": _the_end}
	_lit_from_below(true)
	_shot_of(her, 0.55, 2.1)
	her.face(at(YOU))
	her.express(&"smug")
	_all_look(her.global_position)
	_say(tell[0], 2.4)
	_after(2.7, func() -> void:
		_shot(&"faces")
		for i in cast.size():
			_moments().call("_face", i, [&"worried", &"oh", &"smug", &"worried", &"gasp", &"worried"][i], 2.0)
		_say(tell[1], 2.2))
	_after(4.4, func() -> void: strike(0.45))
	_after(5.0, func() -> void:
		_shot_of(her, 0.55, 2.1)
		_say(tell[2], 2.4))
	_after(6.6, func() -> void:
		var from := (_n * 2) % ENDS.size()
		_s["ends"] = [ENDS[from], ENDS[(from + 1) % ENDS.size()], ENDS[(from + 3) % ENDS.size()]]
		_deal((_s.ends as Array).map(func(e: Array) -> Array: return [e[0], e[1]])))


func _the_end(i: int) -> void:
	var e: Array = _s.ends[i]
	_one(player)
	Bark.game_line(her, "...%s!" % String(e[1]).to_upper(), 1.5)
	her.express(&"gasp")
	# He is there behind her for as long as the lightning is.
	_after(0.9, func() -> void:
		strike(1.0)
		_stands_there(String(e[0])))
	_after(1.75, func() -> void:
		_shot(&"faces")
		_s["loose"] = true
		_take_it(String(e[3]))
		_their(_n % cast.size(), e[2], 1.8))
	_after(4.0, func() -> void:
		_shot_of(her, 0.55, 2.1)
		her.express(&"gasp" if String(e[3]) != "flat" else &"deadpan")
		_say(["That was NOT in the book.", "I made up the first part...", "Who wants a night light?"][_n % 3], 2.0))
	_after(6.4, func() -> void:
		_s["loose"] = false
		_lit_from_below(false)
		_check("Scary story: check."))


## The lantern under her chin.
var _lit := false
func _lit_from_below(yes: bool) -> void:
	_lit = yes
	if _glow == null:
		return
	var there := at(CHIN if yes else LANTERN)
	_lantern.global_position = there + Vector3(0, 0.42, 0)
	_glow.global_position = there + Vector3(0, 0.55, 0)
	_glow.light_color = Color(0.72, 1.0, 0.55) if yes else Color(1.0, 0.80, 0.50)
	_glow.light_energy = 2.0 if yes else 1.1
	_glow.omni_range = 4.2 if yes else 5.5


func _take_it(how: String) -> void:
	for k in cast.size():
		if how == "drop":
			_moments().call("_stay", k, &"lie")
			_moments().call("_face", k, &"gasp", 2.0)
		elif how == "hop":
			_moments().call("_stay", k)
			_moments().call("_clip", k, &"hop")
			_moments().call("_face", k, &"gasp", 1.6)
		elif how == "back":
			_moments().call("_walk", k, at(SEATS[_seat[k]] * 1.25 + Vector2(0, 0.3)), 2.4)
			_look_at(k, her.global_position)
			_moments().call("_face", k, &"worried", 2.4)
		else:
			_moments().call("_face", k, &"deadpan", 2.4)


## For as long as the lightning lasts he is there, behind her.
func _stands_there(pic: String) -> void:
	if not is_instance_valid(_shadow):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/lightning_figure.gdshader")
		m.set_shader_parameter(&"sheet", SHEET)
		var q := QuadMesh.new()
		q.size = Vector2(2.7, 2.7)
		q.material = m
		_shadow = MeshInstance3D.new()
		_shadow.mesh = q
		_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_root.add_child(_shadow)
	var c := Tales.cell(pic)
	((_shadow.mesh as QuadMesh).material as ShaderMaterial).set_shader_parameter(&"cell", Vector2(c % 8, c / 8))
	_shadow.global_position = _p3(Vector3(-0.55, -4.0, 1.5))
	_shadow.visible = true
	_after(0.6, func() -> void:
		if is_instance_valid(_shadow):
			_shadow.visible = false)


# --- truth or dare --------------------------------------------------------------------------------------------------------------------

func _begin_dare() -> void:
	_s = {"picked": _truth_or}
	her.face(player.global_position)
	_shot_of(her)
	_all_look(player.global_position)
	_say("Truth or dare. You first.", 2.0)
	_after(1.9, func() -> void:
		_shot(&"all")
		_deal([["mouse", "Truth"], ["claw", "Dare"], ["dots", "Do I have to?"]]))


func _truth_or(i: int) -> void:
	if i == 0:
		_truth()
		return
	if i == 2:
		_say("The book says yes.", 1.6)
	var kind: StringName = DARES[_n % DARES.size()]
	_after(1.4 if i == 2 else 0.4, func() -> void:
		_s = {"kind": kind, "go": false, "t": 0.0, "n": 0, "was": true}
		_shot_of(cast[0])
		_their(0, {&"still": "I dare you: don't move.", &"hop": "I dare you: six hops. Fast!", &"fetch": "Fetch it. Out THERE."}[kind], 2.0)
		if kind == &"fetch":
			_s["it"] = _pillow(1.1)
			(_s.it as Node3D).global_position = _out_there()
			_s["fx"] = [_s.it]
			var cue := GroundCue.make(Color(0.75, 0.9, 1.0), 1.3, 1.2)
			_root.add_child(cue)
			cue.global_position = (_s.it as Node3D).global_position
			_s["cues"] = [cue]
		_after(1.8, func() -> void:
			_s["go"] = true
			_s["t"] = 0.0
			_free_you()
			if kind == &"fetch":
				# (Out there with your own eyes, and nopony else.)
				player.global_position = at(Vector2(0.0, Pen.HALF_EXTENT + 1.6)) + Vector3(0, 0.1, 0)
				_lens_off()
			else:
				player.global_position = at(Vector2(0.2, 0.9)) + Vector3(0, 0.05, 0)
				_shot(&"arena")))


## Somewhere in the dark with nothing standing on it, 11 to 15 m off.
func _out_there() -> Vector3:
	var space := player.get_world_3d().direct_space_state
	var ball := SphereShape3D.new()
	ball.radius = 1.0
	var best := at(Vector2(0, 13.0))
	for far: float in [17.0, 15.0, 19.0]:
		for x: float in [0.0, 4.0, -4.0, 8.0, -8.0]:
			var p := at(Vector2(x, far))
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = ball
			q.transform.origin = p + Vector3(0, 1.5, 0)
			if space.intersect_shape(q, 1).is_empty():
				return p
	return best


func _run_dare(delta: float) -> void:
	if not _s.get("go", false) or not _s.has("kind"):
		return
	_s.t += delta
	var speed := (player.velocity * Vector3(1, 0, 1)).length()
	match _s.kind:
		&"still":
			if float(_s.t) > 1.2 * float(int(_s.n) + 1) and int(_s.n) < 5:
				var k: int = _s.n
				_s.n += 1
				_their(k % cast.size(), BAIT[(k + _n) % BAIT.size()], 1.3)
				_moments().call("_clip", k % cast.size(), &"hop")
				if k == 3:
					strike(0.6)
			if float(_s.t) > 0.8 and (speed > 0.8 or not player.is_on_floor()):
				_dared(false, "HA! Moved!")
			elif float(_s.t) > 7.5:
				_dared(true, "Is she... asleep?")
		&"hop":
			var up := not player.is_on_floor()
			if up and not bool(_s.get("was", false)):
				_s.n += 1
				Bark.pop(player, str(_s.n), 0.6)
				_moments().call("_clip", int(_s.n) % cast.size(), &"hop")
			_s["was"] = up
			if int(_s.n) >= 6:
				_dared(true, "She did it. She DID it!")
			elif float(_s.t) > 9.0:
				_dared(false, "That was %d." % int(_s.n))
		&"fetch":
			if _s.has("got"):
				(_s.it as Node3D).global_position = player.global_position + Vector3(0, 1.95, 0)
			if float(_s.t) > 26.0:
				_dared(false, "It's cold by now.")


func _fetch() -> void:
	if not _s.has("got"):
		_s["got"] = true
		for c: Node in _s.cues:
			c.queue_free()
		_s.cues = []
		strike(1.0)
		_after(0.5, func() -> void: _their(0, "Behind you. BEHIND YOU.", 1.8))
		return
	_dared(true, "She went OUT there.")


func _dared(did: bool, words: String) -> void:
	_s.go = false
	_sit_down()
	_shot(&"faces")
	_dim.exposure_multiplier = 1.0
	_their(cast.size() - 1, words, 1.8)
	for i in cast.size():
		_moments().call("_face", i, &"grin" if did else &"laugh", 1.8)
		_moments().call("_clip", i, &"hop")
	if _s.has("it"):
		(_s.it as Node).queue_free()
	for c: Variant in _s.get("cues", []):
		if is_instance_valid(c):
			(c as Node).queue_free()
	_s.erase("kind")
	_after(2.0, _check.bind("Dare: check!" if did else "Dared: check!"))


func _truth() -> void:
	var names: Array = []
	for i in 2:
		var inst: Variant = pen.call("find_pony", _uid(cast[i]))
		names.append(String(inst.display_name()) if inst != null else "Her")
	_s = {"picked": func(k: int) -> void:
		if k == 2:
			for i in cast.size():
				_moments().call("_clip", i, &"nod")
			_shot(&"faces")
			_their(0, "We know.", 1.6)
		else:
			_shot_of(cast[k])
			_their(k, "WHAT?!", 1.4)
			_moments().call("_face", k, &"gasp", 1.8)
			_moments().call("_clip", k, &"hop")
			_moments().call("_face", 1 - k, &"laugh", 2.0)
			_after(1.5, func() -> void:
				_shot_of(cast[1 - k])
				_their(1 - k, "Told you.", 1.4))
		_after(3.0, _check.bind("Truth: check!"))}
	_shot_of(her)
	_say("Who snores?", 1.8)
	_after(1.6, func() -> void:
		_shot(&"all")
		_deal([["pony", names[0]], ["pony", names[1]], ["you", "Me"]]))


func _uid(p: Node3D) -> StringName:
	for inst: Variant in pen.call("ponies"):
		if is_same(pen.call("body_for", inst.uid), p):
			return inst.uid
	return &""


# --- the branch ------------------------------------------------------------------------------------------------------------------------

func _begin_branch() -> void:
	_s = {"go": false, "n": 0, "beat": 0.0, "said": false}
	her.face(at(YOU))
	her.express(&"happy")
	_shot(&"all")
	_dim.exposure_multiplier = 1.0
	_say("What could possibly go wrong?", 1.9)
	# The flash. Then the crack. Everypony is in the air. THEN it comes through the sheet.
	_after(2.2, func() -> void:
		_dim.exposure_multiplier = 3.4
		strike(1.3))
	_after(2.32, func() -> void: _dim.exposure_multiplier = 0.45)
	_after(2.42, func() -> void: _dim.exposure_multiplier = 2.6)
	_after(2.55, func() -> void:
		_dim.exposure_multiplier = 1.0
		snd("improve/crack_2.wav", at(LANTERN), 2.0, 0.6)
		_s["loose"] = true
		for i in cast.size():
			_moments().call("_stay", i)
			_moments().call("_clip", i, &"hop")
			_moments().call("_face", i, &"gasp", 3.0)
			_look_at(i, at(LANTERN) + Vector3(0, 3, 0))
		her.express(&"gasp")
		her.squash())
	_after(3.5, func() -> void: _say("Sorry I asked.", 1.2))
	_after(4.6, func() -> void:
		_dim.exposure_multiplier = 1.0
		var b := _put(&"sl_branch", Vector2(0.9, -0.35), PI + 0.35)
		_s["it"] = b
		_s["fx"] = [b]
		var lies := b.global_position
		b.global_position = lies + Vector3(0, 7.0, 0)
		b.rotation.z = 0.8
		var tw := b.create_tween()
		tw.set_parallel()
		tw.tween_property(b, "global_position", lies, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(b, "rotation:z", 0.0, 0.42)
		tw.chain().tween_callback(func() -> void:
			snd("spike/creak.wav", lies, 0.0, 0.7)
			snd("apple/splat.wav", lies, -4.0, 0.6)
			_feathers(lies)
			for i in cast.size():
				_moments().call("_walk", i, at(SEATS[_seat[i]] * 1.3), 3.2)
				_look_at(i, lies)))
	_after(6.4, func() -> void:
		_shot(&"book")
		her.face(at(BOOK))
		_say("B. Boa. Bran muffin...", 1.9))
	_after(8.5, func() -> void:
		_shot(&"over")
		_say("There's NOTHING on branches!", 1.9))
	_after(10.6, func() -> void:
		_shot(&"all")
		_hold = at(Vector2(0.0, 1.5))
		_their(0, "Heave when I say.", 1.7)
		_s["go"] = true
		_s["beat"] = -2.0)


func _run_branch(delta: float) -> void:
	if not _s.go:
		return
	_s.beat += delta
	if float(_s.beat) >= 0.0 and not _s.said:
		_s.said = true
		var k := int(_s.n) % cast.size()
		_their(k, "HEAVE!", 0.8)
		_moments().call("_clip", k, &"hop")
	if float(_s.beat) > 0.85:
		# (You let three go by: they pull without you.)
		_s["miss"] = int(_s.get("miss", 0)) + 1
		if int(_s.miss) >= 3:
			_heave()
			return
		_s.beat = -randf_range(0.7, 1.7)
		_s.said = false


func _heave() -> void:
	var b: Node3D = _s.it
	var o := (at(Vector2(0, 1)) - at(Vector2(0, 0))) * Vector3(1, 0, 1)
	var good := float(_s.beat) >= -0.05
	snd("spike/creak.wav", b.global_position, -6.0, 1.0 if good else 0.7)
	if not good:
		_their(int(_s.n) % cast.size(), ["That was a ho.", "I didn't SAY it.", "Wait for it..."][randi() % 3], 1.0)
		b.create_tween().tween_property(b, "rotation:z", 0.0, 0.3).from(0.12)
		_s.beat = -1.3
		_s.said = false
		return
	_s.n += 1
	_s.beat = -randf_range(0.9, 1.6)
	_s.said = false
	var tw := b.create_tween()
	tw.tween_property(b, "global_position", b.global_position + o * 0.75 + (at(Vector2(-0.3, 0)) - at(Vector2.ZERO)) + Vector3(0, 0.05, 0), 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if int(_s.n) < 4:
		return
	_s.go = false
	# (And over the rail with it.)
	var from := b.global_position
	var away := at(Vector2(-1, -0.3)) - at(Vector2.ZERO)
	tw.tween_method(func(k: float) -> void:
		b.global_position = from + away * 9.0 * k + Vector3(0, sin(k * PI) * 3.2, 0)
		b.rotation.z = -k * 2.4, 0.0, 1.0, 0.8)
	tw.tween_callback(b.queue_free)
	_after(1.3, func() -> void:
		_shot(&"over")
		her.face(at(BOOK))
		_say("I'm writing it in myself.", 2.0))
	_s["loose"] = false
	_after(3.4, _check.bind("Branch: check!"))
