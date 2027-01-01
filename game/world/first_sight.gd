extends Node3D
## THE FIRST SIGHT OF THE FACTORY (docs/REVEAL.md, "Three ways in"). Which of the three it is depends on
## how you played (sight_ways.gd), and only one plays per save: INVITED is sight_invited.gd, BROKE IN is
## sight_broke_in.gd. Here is what they share (her, her jar, the Mayor's office, the choice; the machine
## itself is sight_press.gd), and FOLLOWED, which is everypony else's:
##
## From Day 6, if you have sent somepony: night falls, and at Sunny Acres' door there she is, tag round
## her neck, as pleased as anything. She goes in. The door does not shut behind her.
## You go in after her. She hangs up what she came with, on the hook with nothing on it, and goes on
## through the strips. From the balcony you see her come down the yellow slide. She sees you, and hops.
## Then the belt takes one step. In the jar room the jar that was empty is not. Upstairs the Mayor is
## at the window. She has poured for two.
##
## THE CHOICE IS WHAT YOU DO: sit down (route "steward"), or walk out (route "heist"). Nothing asks.
##
## In the story: flag first_sight (done), var reveal_route; var reveal_way (which of the three, from its
## first scene on); var fs_her (who she is, once picked).

const Worn := preload("res://world/worn_tag.gd")
const GameProps := preload("res://world/game_props.gd")
const RecitalScript := preload("res://world/recital.gd")
const MayorIntroScript := preload("res://encounters/scenes/mayor_intro.gd")
const FluttershyHi := preload("res://encounters/scenes/fluttershy_hi.gd")
const PonyDataScript := preload("res://systems/pony_data.gd")

const Ways := preload("res://world/sight_ways.gd")
const PressScript := preload("res://world/sight_press.gd")
const ReaderScript := preload("res://systems/reader.gd")
const MODES := {Ways.INVITED: "res://world/sight_invited.gd", Ways.BROKE_IN: "res://world/sight_broke_in.gd"}

const DONE := "first_sight"
const WAY := "reveal_way"
const ROUTE := "reveal_route"
const PAY := 1500
## Where things are in there (rainbow_factory.gd): its blank hook, its empty jar, and her chair.
const HOOK := Vector3(6.9, 2.8 + 1.75, 21.6)
const PLINTH := Vector3(9.0, 1.14, 80.4)
const CHAIR := Vector3(0.0, 8.2, 68.6)
const SEAT_UP := 0.55
const ChairSit := preload("res://world/chair_sit.gd")
const RAIL := Vector3(0.9, 2.85, 26.3)

enum { WAIT, AJAR, HALL, SEEN, JAR, OFFICE, CHOSEN }

var ranch: Node3D
var player: CharacterBody3D
var works: Node3D
var her: StageActor
var mayor: Npc
var step := WAIT
var who: StringName = &""
## For the probes.
var force := false
## Which way it is, and who runs it (null: FOLLOWED, here).
var way := ""
var mode: Node
var press: Node
var _busy := false
var _day := 0
var _light: Node3D
var _veil: ColorRect
var _hung := false
var _jar: Node3D


func setup(ranch_: Node3D, player_: CharacterBody3D) -> void:
	name = "FirstSight"
	ranch = ranch_
	player = player_
	var layer := CanvasLayer.new()
	layer.layer = 90
	add_child(layer)
	_veil = ColorRect.new()
	_veil.color = Color(0, 0, 0, 0)
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_veil)
	press = PressScript.new()
	press.fs = self
	add_child(press)


func _story() -> Object:
	var gs: Object = ranch.get("_game_state")
	return gs.get("story") if gs != null else null


func _var(id: String, d: Variant) -> Variant:
	return _story().call("get_var", id, d) if _story() != null else d


## The last one with a name that you sent; never the first, who is in the cart behind the house. A
## pony you only know from the road, if you never sent one with a name.
func pick() -> StringName:
	var was := StringName(str(_var("fs_her", "")))
	if was != &"":
		return was
	var recital: Node = ranch.call("recital")
	var sent: Array = recital.call("_sent") if recital != null else []
	var first: Dictionary = _var("first_placed", {})
	var not_her := str((first.get("inst", {}) as Dictionary).get("data_id", ""))
	var got := &"carrottop"
	for id: Variant in sent:
		if str(id) != not_her and ResourceLoader.exists("res://data/ponies/%s.tres" % id):
			got = StringName(str(id))
	return got


## Which way this save finds out: the one it is on, or the one it has earned by now ("" for none yet).
func kind() -> String:
	if _story() == null:
		return Ways.FOLLOWED if force else ""
	var was := str(_var(WAY, ""))
	if was == "" and str(_var("fs_her", "")) != "":
		was = Ways.FOLLOWED
	return Ways.way(_day, Ways.sent_in(_story()), Ways.clues_in(_story()), was)


func done() -> bool:
	# (reveal_done: an old save that has already been up there by the old lift.)
	return _story() != null and (bool(_story().call("has_flag", DONE)) or bool(_story().call("has_flag", "reveal_done")))


## She has poured. Two ways to go on, and the card names both.
func choosing() -> bool:
	return step == OFFICE and not _busy and works != null and bool(works.get("inside"))


## FOLLOWED's night.
func due() -> bool:
	return force or not done() and kind() == Ways.FOLLOWED


## It begins: from here on it is this one.
func begin_way(id: String) -> void:
	way = id
	who = pick()
	if _story() != null:
		_story().call("set_var", "fs_her", String(who))
		_story().call("set_var", WAY, id)
		_story().call("set_var", NIGHT_OF, _day)


## Whoever runs INVITED or BROKE IN, called when it is first wanted.
func run_mode(id: String) -> void:
	if mode != null or not MODES.has(id):
		return
	mode = (load(MODES[id]) as GDScript).new()
	mode.fs = self
	mode.ranch = ranch
	mode.player = player
	mode.name = id.to_pascal_case()
	add_child(mode)


## Its script, read and made ready on a worker: here it was a stop of 100 to 190 ms in the first morning of a game.
var _asked := ""


func _read(id: String) -> bool:
	if mode != null or ReaderScript.no_picture:
		return true
	var path: String = MODES[id]
	if _asked != path:
		_asked = path
		if ReaderScript.ask(path) != OK:
			return true
	var st := ReaderScript.status(path)
	if st == ResourceLoader.THREAD_LOAD_LOADED:
		_script = ReaderScript.take(path)
	return st != ResourceLoader.THREAD_LOAD_IN_PROGRESS


## (Held till it is run.)
var _script: Resource


## The clock's word, a few times a second: the phase and the day (0-based).
func tick(phase: int, day: int) -> void:
	_day = day
	var k := kind()
	if MODES.has(k) and not force:
		if not _read(k):
			return
		run_mode(k)
		mode.tick(phase, day)
		return
	var night := phase == 3 or force
	if step == WAIT and night and due() and idle():
		if str(_var(WAY, "")) == Ways.FOLLOWED:
			# You saw her go in, another night. The door is open again. That is all there is to see.
			begin_way(Ways.FOLLOWED)
			_shine(true)
			step = AJAR
		elif StageActor.may_stand(pick()):
			_doorstep()
	elif step == AJAR and not night:
		# Tonight's door is shut by morning. There is one every night.
		step = WAIT
		_shine(false)


## (ranch.gd night_caller: the bed.) Two of the three ways in are only there in the dark.
func calls_tonight(day: int) -> bool:
	_day = day
	return not done() and step == WAIT and kind() in [Ways.FOLLOWED, Ways.BROKE_IN]


## The night it begins, and the one you go in: somepony is kicking at that wall, and the bear came into town a minute later.
## (Any other night the way in only stands open, and nothing waits for it.)
const NIGHT_OF := "fs_night"


func has_the_night(day: int) -> bool:
	return step > AJAR and step != CHOSEN or kind() in [Ways.FOLLOWED, Ways.BROKE_IN] and int(_var(NIGHT_OF, -1)) == day


func idle() -> bool:
	return not _busy and bool(ranch.call("scene_free")) and not Cinematic.is_playing()


## Where the trail goes while there is something to be found (ranch.gd _update_guide), or null.
func lead() -> Node3D:
	if done() or step > AJAR:
		return null
	if mode != null:
		return mode.lead()
	# FOLLOWED: the door she left open, for as long as it is (owner, 2026-12-24).
	return _light if step == AJAR and not _busy else null


# --- outside: Sunny Acres' door ----------------------------------------------------------------

func _door() -> Transform3D:
	var b := ranch.get_node(^"Buildings/Depot") as Node3D
	var out := b.global_basis.z.normalized()
	var at := b.global_position + out * (float(b.get("depth")) * 0.5)
	at = ranch.call("_ground_point", at)
	return Transform3D(Basis(Vector3.UP.cross(out).normalized(), Vector3.UP, out), at)


func _shine(on: bool) -> void:
	if _light != null:
		_light.queue_free()
		_light = null
	if not on:
		return
	var d := _door()
	_light = Node3D.new()
	add_child(_light)
	_light.global_transform = d
	var open := GameProps.make(&"sight_door")
	_light.add_child(open)
	open.position.z = 0.06
	(open.find_child("LeafL", true, false) as Node3D).rotation.y = -1.75
	(open.find_child("LeafR", true, false) as Node3D).rotation.y = 1.45
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.82, 0.45)
	l.light_energy = 0.8
	l.omni_range = 5.5
	l.position = Vector3(0, 2.0, 1.6)
	_light.add_child(l)
	var spill := SpotLight3D.new()
	spill.light_color = Color(1.0, 0.86, 0.5)
	spill.light_energy = 1.6
	spill.spot_range = 14.0
	spill.spot_angle = 24.0
	spill.position = Vector3(0, 2.6, 0.2)
	_light.add_child(spill)
	spill.look_at(d * Vector3(0, 0, 6.0), Vector3.UP)


func _doorstep() -> void:
	_busy = true
	begin_way(Ways.FOLLOWED)
	var d := _door()
	var walk := func(x: float, z: float) -> Vector3: return ranch.call("_ground_point", d * Vector3(x, 0, z))
	her = _body(walk.call(2.4, 9.5))
	_tag(her)
	her.face(d.origin)
	her.express(&"happy", 0.0)
	_shine(true)
	var cam := func(x: float, y: float, z: float) -> Vector3: return walk.call(x, z) + Vector3(0, y, 0)
	var aside := StageActor.clear_set(ranch, d * Vector3(0, 0, 6.0), 12.0)
	var signs: Array[Node3D] = []
	for n in ranch.get_children():
		if n is Node3D and String(n.name).begins_with("Sign") and (n as Node3D).visible and n.global_position.distance_to(d.origin) < 5.0:
			signs.append(n)
			n.visible = false
	var shots := [
		{"from": cam.call(5.6, 2.2, 15.0), "to": cam.call(4.6, 1.9, 13.4), "look": cam.call(0.6, 1.9, 3.0), "time": 3.6, "fov": 46.0,
			"call": func() -> void:
				her.clip(&"trot")
				var tw := her.glide([walk.call(0.6, 4.4), walk.call(0.0, 2.6)], 2.9)
				tw.tween_callback(func() -> void: her.clip(&"idle"))
				her.create_tween().tween_property(her, "rotation:y", her.rotation.y, 2.0)},
		# On the step she looks back, and it is you she is looking for.
		{"time": 2.6, "fov": 34.0, "ease": "hold", "dof": "look",
			"setup": func() -> Dictionary:
				her.global_position = walk.call(0.0, 2.6)
				her.face(walk.call(-1.6, 9.0))
				var f := her.face_point()
				return {"from": f + d.basis * Vector3(-0.5, 0.1, 3.0), "look": f},
			"call": func() -> void:
				her.express(&"grin", 0.3)
				_later(1.3, func() -> void: her.clip(&"hop"))},
		{"from": cam.call(-3.0, 1.7, 9.4), "to": cam.call(-2.6, 1.7, 7.8), "look": cam.call(0.0, 1.8, 0.0), "time": 4.0, "fov": 44.0,
			"call": func() -> void:
				her.clip(&"walk")
				her.face(d.origin - d.basis.z * 3.0)
				her.glide([d.origin + d.basis.z * 0.2, d.origin - d.basis.z * 1.4], 1.7).tween_callback(func() -> void: her.visible = false)},
	]
	await Cinematic.shared(get_tree()).play(shots, {"freeze": [player], "host": ranch})
	StageActor.restore_set(aside)
	for n in signs:
		n.visible = true
	her.queue_free()
	her = null
	step = AJAR
	_busy = false


# --- E -----------------------------------------------------------------------------------------

func offer(p: Vector3) -> String:
	if _busy or Cinematic.is_playing():
		return ""
	var theirs: String = mode.offer(p) if mode != null else ""
	if theirs != "":
		return theirs
	if step == AJAR and way != Ways.BROKE_IN:
		var d := _door().origin
		return "go in" if Vector2(p.x - d.x, p.z - d.z).length() < 3.6 and absf(p.y - d.y) < 3.0 else ""
	# Out in the valley again there is nothing to go out of (the place itself stays built).
	if step < HALL or step == CHOSEN or works == null or not bool(works.get("inside")):
		return ""
	var q: Vector3 = p - (works.get("ORIGIN") as Vector3)
	if step == JAR and Vector2(q.x - PLINTH.x, q.z - PLINTH.z).length() < 1.9 and q.y < 3.0 and _jar != null:
		return "take her"
	if step == OFFICE and Vector2(q.x - CHAIR.x, q.z - CHAIR.z).length() < 2.3 and q.y > 7.0:
		return "sit down"
	# (The other half of the choice, said as plainly as the chair: walking on through does it too.)
	if step == OFFICE and q.z > 75.4 and q.y > 7.0:
		return "walk out"
	if step != OFFICE and q.z < 1.9 and q.y > 2.0:
		return "go out"
	return ""


func use() -> bool:
	var what := offer(player.global_position)
	if mode != null and what != "" and mode.offer(player.global_position) == what:
		mode.use(what)
		return true
	match what:
		"go in":
			_go_in()
		"go out":
			_go_out(false)
		"take her":
			_take()
		"sit down":
			_sit()
		"walk out":
			_walk_out()
		_:
			return false
	return true


func _dark(on: bool, secs := 0.5) -> void:
	var tw := create_tween()
	tw.tween_property(_veil, "color:a", 1.0 if on else 0.0, secs)
	await tw.finished


func _go_in() -> void:
	_busy = true
	await _dark(true, 0.35)
	_shine(false)
	enter_works()
	await get_tree().create_timer(0.25, false).timeout
	_dark(false, 0.6)
	_busy = false


## Into the sunny hallway, with her at the far end of the coat room.
func enter_works(where := Vector3(2.5, 2.85, 2.2)) -> void:
	who = pick()
	works = ranch.call("rainbow_factory")
	works.call("enter", where, PI)
	step = HALL
	if mode != null:
		# (Whom you will meet in here, put together while you walk there.)
		StageActor.at_hand(who)
		mode.entered()
	else:
		_set_her()


func _go_out(shut: bool) -> void:
	_busy = true
	await _dark(true, 0.5)
	works.call("leave")
	if mode != null:
		mode.left()
	for n: Variant in [her, mayor]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	her = null
	mayor = null
	if _jar != null:
		_jar.queue_free()
		_jar = null
	var d: Transform3D = mode.door() if mode != null else _door()
	ranch.call("_place_player", ranch.call("_ground_point", d * Vector3(0, 0, 3.0)) + Vector3(0, 0.1, 0), atan2(-d.basis.z.x, -d.basis.z.z))
	step = CHOSEN if shut else AJAR
	if mode != null:
		mode.outside(not shut)
	else:
		_shine(not shut)
	await get_tree().create_timer(0.5, false).timeout
	await _dark(false, 0.9)
	_busy = false


# --- inside --------------------------------------------------------------------------------------

func _w(x: float, y: float, z: float) -> Vector3:
	return works.call("at", x, y, z)


func _body(at: Vector3) -> StageActor:
	var a := StageActor.spawn(self, who, at)
	if who == &"fluttershy":
		FluttershyHi._trim_lashes(a)
	return a


## The tag you know.
func _tag(a: StageActor) -> void:
	Worn.put_on(a)


func _coat() -> Color:
	var c: Array = RecitalScript.COLORS.get(String(who), [])
	return Color(str(c[0])) if not c.is_empty() else Color(1.0, 0.75, 0.35)


func _her_name() -> String:
	var d := load("res://data/ponies/%s.tres" % who) as PonyDataScript
	return d.display_name if d != null else ""


## She is at the hook when you come through the front.
func _set_her() -> void:
	if her != null:
		her.queue_free()
	her = _body(_w(HOOK.x - 1.5, 2.8, HOOK.z - 0.2))
	her.face(_w(HOOK.x, 2.8, HOOK.z - 0.2))
	her.express(&"happy", 0.0)
	_tag(her)
	_hung = false


## Her name, on a card that had none.
func _card(at: Transform3D, wide: float, text := "") -> Label3D:
	var l := Label3D.new()
	l.text = text if text != "" else _her_name()
	l.font_size = 64
	l.outline_size = 0
	l.modulate = Color(0.24, 0.14, 0.2)
	# By the letters' own width: a name of forty Ws ran off the card.
	l.pixel_size = wide / maxf(maxf(280.0, 34.0 * l.text.length()), 1.03 * ThemeDB.fallback_font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.font_size).x)
	l.double_sided = false
	works.add_child(l)
	l.transform = at
	return l


func _process(delta: float) -> void:
	if step < HALL or step == CHOSEN or works == null or not bool(works.get("inside")):
		return
	var q: Vector3 = player.global_position - (works.get("ORIGIN") as Vector3)
	if mode != null:
		mode.frame(delta, q)
	if _busy or Cinematic.is_playing():
		return
	if step == HALL and mode == null:
		if not _hung and q.z > 10.6:
			_hung = true
			_hang_it_up()
		if q.z > 24.6 and q.y > 2.0:
			_from_the_balcony()
	elif step == SEEN and mode == null and q.z > 69.0 and q.y < 3.0:
		step = JAR
	elif step == JAR and q.y > 7.5 and q.z < 76.4:
		_tea()
	elif step == OFFICE:
		_turn_mayor(player.global_position)
		if q.z > 77.6:
			_walk_out()


## The bow off, on to the hook, a look at it, and through the strips. No camera: you see it or you do not.
func _hang_it_up() -> void:
	var bow := GameProps.make(&"ribbon_bow")
	works.add_child(bow)
	bow.position = HOOK + Vector3(-0.24, -0.22, 0)
	bow.rotation.y = -PI * 0.5
	bow.scale = Vector3.ONE * 0.4
	GameProps.tint(bow, _coat(), 0.0)
	_card(Transform3D(Basis(Vector3.UP, -PI * 0.5), HOOK + Vector3(-0.1, 0.14, 0)), 0.3)
	her.clip(&"rear")
	await get_tree().create_timer(1.1, false).timeout
	if her == null:
		return
	her.clip(&"idle")
	await get_tree().create_timer(0.5, false).timeout
	if her == null or step != HALL:
		return
	her.clip(&"trot")
	her.face(_w(2.5, 2.8, 22.0))
	var tw := her.glide([_w(2.5, 2.8, 21.4)], 1.7)
	tw.tween_callback(func() -> void: her.face(_w(2.5, 2.8, 30.0)))
	tw.tween_property(her, "global_position", _w(2.5, 2.8, 24.4), 1.0)
	tw.tween_callback(func() -> void: her.visible = false)


func _later(secs: float, f: Callable) -> void:
	var tw := Cinematic.cue(self)
	tw.tween_interval(secs)
	tw.tween_callback(f)


func _from_the_balcony() -> void:
	_busy = true
	ranch.call("_place_player", _w(RAIL.x, RAIL.y, RAIL.z), PI)
	press.begin(RAIL + Vector3(0, 1.6, 2.6))
	var your_face := func() -> Vector3: return player.global_position + Vector3(0, 1.5, 0.45)
	var shots := [
		# All of it, over your shoulder.
		{"from": _w(3.5, 5.9, 23.9), "to": _w(3.1, 5.5, 24.6), "look": _w(0.4, 4.8, 46.0), "time": 4.0, "fov": 64.0},
		press.slide("works_again", "Again! Again!"),
		# And there she is, and glad of it.
		{"from": _w(0.9, 2.5, 33.0), "look": _w(0.6, 3.3, 27.0), "time": 2.6, "fov": 50.0, "ease": "hold",
			"call": func() -> void:
				her.face(_w(RAIL.x, 0, RAIL.z))
				her.express(&"happy", 0.2)
				_later(0.5, func() -> void: her.clip(&"hop"))},
		press.belt(),
		press.drip(),
		press.slam(),
		# Nothing. Then the next one.
		{"time": 2.6, "fov": 34.0, "dof": "look", "ease": "hold",
			"setup": func() -> Dictionary:
				var f: Vector3 = your_face.call()
				return {"from": f + Vector3(-0.4, 0.0, 2.2), "look": f},
			"call": press.glow},
		press.run_on(),
		press.out(),
	]
	await Cinematic.shared(get_tree()).play(shots, {"freeze": [player], "host": ranch})
	press.end()
	_fill_jar()
	step = SEEN
	_busy = false


func _fill_jar() -> void:
	_jar = press.her_jar(1.45)
	works.add_child(_jar)
	_jar.position = PLINTH
	_jar.rotation.y = PI
	_card(Transform3D(Basis(Vector3.UP, PI), PLINTH + Vector3(0, 0.225, -0.275)), 0.24)
	var l := OmniLight3D.new()
	l.light_color = _coat()
	l.light_energy = 1.4
	l.omni_range = 4.0
	_jar.add_child(l)
	l.position.y = 0.6


func _take() -> void:
	_jar.queue_free()
	_jar = null
	if _story() != null:
		_story().call("set_var", "her_jar", String(who))
	ranch.call("_toast", "Warm. It hums.")


# --- the Mayor ------------------------------------------------------------------------------------

## What she says, unless the way you came gives her something better (tea()).
const TEA: Array[String] = ["Isn't it the loveliest red?", "Oh, don't look like that, dear.", "Everypony loves a rainbow.",
	"You brought most of this one in.", "Sit. It's getting cold."]


func _tea() -> void:
	_busy = true
	var words := TEA.duplicate()
	if mode != null:
		words.assign(mode.tea(words))
	if mayor != null:
		mayor.queue_free()
	mayor = MayorIntroScript.make_mayor(self, _w(1.2, 8.25, 70.3), null)
	# A pony of the town stands on the valley's ground, wherever she is: here she is only placed.
	mayor.set_physics_process(false)
	mayor.global_position = _w(1.2, 8.2, 70.3)
	_turn_mayor(_w(1.0, 8.2, 60.0))
	var turn := _turn_mayor
	turn.call(_w(1.0, 8.2, 60.0))
	var spot := _w(4.0, 8.25, 74.4)
	ranch.call("_place_player", spot, atan2(-(1.2 - 4.0), -(70.3 - 74.4)))
	var head := func() -> Vector3: return mayor.global_position + Vector3(0, 1.62, 0) - _mayor_body().global_basis.z * 0.35
	var cin := Cinematic.shared(get_tree())
	var say := func(delay: float, text: String, secs: float) -> void:
		_later(delay, func() -> void:
			if not cin.playing:
				return
			cin.line(text, &"mayor")
			mayor.set_talking(true, 0.55)
			_later(secs, func() -> void:
				if is_instance_valid(mayor):
					mayor.set_talking(false)))
	var shots := [
		{"from": _w(-1.6, 10.2, 75.0), "to": _w(-1.0, 10.0, 73.8), "look": _w(1.2, 9.5, 67.6), "time": 4.6, "fov": 52.0,
			"call": func() -> void: say.call(1.4, words[0], 1.8)},
		{"time": 4.4, "fov": 34.0, "dof": "look",
			"setup": func() -> Dictionary:
				turn.call(spot)
				var h: Vector3 = head.call()
				return {"from": h + (spot - mayor.global_position).normalized() * 3.0 + Vector3(0.7, 0, 0), "to": h + (spot - mayor.global_position).normalized() * 2.5 + Vector3(0.5, 0, 0), "look": h},
			"call": func() -> void:
				MayorIntroScript.wear(mayor, &"happy")
				say.call(0.6, words[1], 2.0)},
		{"from": _w(-0.6, 10.5, 67.7), "to": _w(-0.2, 10.4, 67.2), "look": _w(2.6, 3.2, 52.0), "time": 4.4, "fov": 54.0,
			"call": func() -> void: say.call(0.4, words[2], 1.8)},
		{"time": 4.6, "fov": 30.0, "dof": "look", "ease": "hold",
			"setup": func() -> Dictionary:
				var h: Vector3 = head.call()
				return {"from": h + (spot - mayor.global_position).normalized() * 2.4, "look": h},
			"call": func() -> void:
				MayorIntroScript.wear(mayor, &"grin")
				say.call(0.5, words[3], 2.2)},
		{"from": _w(-2.5, 9.9, 66.95), "look": _w(0.35, 9.25, 69.0), "time": 3.4, "fov": 50.0, "ease": "hold",
			"call": func() -> void: say.call(0.3, words[4], 1.6)},
	]
	await cin.play(shots, {"freeze": [player], "host": ranch})
	step = OFFICE
	_busy = false


func _mayor_body() -> Node3D:
	var v := mayor.get_node_or_null(^"Visuals") as Node3D
	return v if v != null else mayor


func _turn_mayor(to: Vector3) -> void:
	var d := to - mayor.global_position
	mayor.rotation.y = 0.0
	_mayor_body().rotation.y = atan2(-d.x, -d.z)
	mayor.set("_yaw", _mayor_body().rotation.y)


func _sit() -> void:
	_busy = true
	# ON the chairs, both (owner 2026-12-24: "she's clipping through the chair": you were put standing in the
	# middle of yours, and she behind hers). Where the chairs are, and which way: rainbow_factory.gd.
	ranch.call("_place_player", _w(CHAIR.x, CHAIR.y + 0.02, CHAIR.z), PI + 1.3)
	mayor.global_position = _w(2.8, 8.2, 68.5)
	_turn_mayor(_w(2.8 - sin(1.2), 8.2, 68.5 + cos(1.2)))
	var seated := [ChairSit.sit(player, SEAT_UP), ChairSit.sit(_mayor_body(), SEAT_UP)]
	MayorIntroScript.wear(mayor, &"grin")
	var cin := Cinematic.shared(get_tree())
	var coins := _pile()
	await cin.play([
		{"from": _w(1.4, 9.9, 73.6), "to": _w(1.4, 9.8, 72.8), "look": _w(1.4, 9.4, 66.0), "time": 4.4, "fov": 46.0,
			"call": func() -> void: _later(0.8, func() -> void: cin.line("I knew you had it in you.", &"mayor"))},
		{"from": _w(1.9, 10.1, 71.4), "to": _w(1.7, 9.9, 71.1), "look": _w(1.4, 9.15, 69.0), "time": 3.0, "fov": 34.0,
			"call": func() -> void:
				coins.visible = true
				SceneSound.play(ranch, &"bonk", -10.0)},
	], {"freeze": [player], "host": ranch})
	(ranch.get("_economy") as Object).call("grant", PAY)
	ranch.call("_toast", "+%d bits" % PAY)
	coins.queue_free()
	_done("steward")
	_rise_in(0.55, seated[0])
	await _go_out(true)


## Up again, once it is dark.
func _rise_in(secs: float, s: Node) -> void:
	await get_tree().create_timer(secs, false).timeout
	if s != null and is_instance_valid(s):
		s.call("rise")


func _pile() -> Node3D:
	var n := GameProps.make(&"bit_bag")
	works.add_child(n)
	n.position = Vector3(1.4, 8.95, 69.1)
	n.visible = false
	return n


## You turned round. She does not stop you.
func _walk_out() -> void:
	_busy = true
	_done("heist")
	var cin := Cinematic.shared(get_tree())
	# You come up the passage and out past the lens; she has come as far as the opening, and stays there, smiling.
	ranch.call("_place_player", _w(4.6, 8.25, 76.8), PI)
	mayor.global_position = _w(4.9, 8.2, 72.4)
	_turn_mayor(_w(5.6, 8.2, 80.0))
	MayorIntroScript.wear(mayor, &"happy")
	await cin.play([
		{"from": _w(6.1, 9.95, 82.4), "to": _w(6.05, 9.9, 82.1), "look": _w(5.0, 9.45, 76.0), "time": 4.0, "fov": 40.0, "with_you": true,
			"call": func() -> void:
				Cinematic.cue(self).tween_property(player, "global_position", _w(4.6, 8.25, 79.0), 3.5)
				var legs := player.call("get_animation_player") as AnimationPlayer
				if legs != null and legs.has_animation(&"walk"):
					legs.process_mode = Node.PROCESS_MODE_ALWAYS
					legs.speed_scale = 1.0
					legs.play(&"walk", 0.15)
				_later(0.6, func() -> void: cin.line(mode.bye() if mode != null else "Same time tomorrow, dear!", &"mayor"))
				# (Dark before it is over: the passage came back for a blink, with you standing in it.)
				_later(3.45, func() -> void: _dark(true, 0.5))},
	], {"freeze": [player], "host": ranch})
	var walked := player.call("get_animation_player") as AnimationPlayer
	if walked != null:
		walked.process_mode = Node.PROCESS_MODE_INHERIT
	await _go_out(true)


func _done(route: String) -> void:
	if _story() == null:
		return
	_story().call("set_flag", DONE)
	_story().call("set_var", NIGHT_OF, _day)
	_story().call("set_var", ROUTE, route)
