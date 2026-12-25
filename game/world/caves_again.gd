extends Node3D
## TWO MORE TIMES IN THE CAVES (docs/AREA_DEPTH.md 4), on later days, each once.
##
## MARBLE'S GAME (two days after you found her). All the light goes out. She knocks two pebbles together and you
## go to them: she is there, and off again. Three times. Your own hooves are loud: gallop and you hear nothing,
## and come at her galloping and she is gone. If the one in the glass is still in the glass, she plays too:
## the same two pebbles, but they ring. (No Marble any more: Maud plays it for her. Neither: nopony does.)
##
## SHE IS EARLY (two days after that). In the Looking Room your reflection does things first. She walks off, looks
## up and catches a crystal. A moment later one falls on your side, in the same place. Stand where she stood.
## Five. Then she stops, and looks at you, and she has a Sunny Acres tag on, and no color.
##
## world/caves_story.gd owns it. In the story: flags caves_dark, caves_early; var caves_dark_day.

const GameProps := preload("res://world/game_props.gd")
const BarkScript := preload("res://ui/bark.gd")
const PonyPaintScript := preload("res://systems/pony_paint.gd")
const CalendarScript := preload("res://systems/story_calendar.gd")
const WorldStateScript := preload("res://systems/world_state.gd")
const Copy := preload("res://world/caves_copy.gd")

const DARK := "caves_dark"
const EARLY := "caves_early"
const DARK_DAY := "caves_dark_day"
const AFTER := 2
const PAY := 100
const MARBLE := &"marblepie"
const MAUD := &"maudpie"

## Where she may stand in the dark: the caves' x and z, all round the heart.
const SPOTS: Array[Vector2] = [Vector2(-7.5, 150.0), Vector2(8.0, 149.0), Vector2(-13.5, 157.5), Vector2(13.0, 162.5), Vector2(-12.5, 167.0), Vector2(12.0, 170.0),
	Vector2(-5.0, 173.5), Vector2(4.0, 174.5)]
const ROUNDS := 3
const FOUND := 1.9
const SEEN := 9.0
const LOUD := 4.6
const EVERY := 1.5

## Where she catches one, on your side of the glass.
const CATCH: Array[Vector2] = [Vector2(4.6, 121.8), Vector2(0.4, 111.0), Vector2(5.4, 108.6), Vector2(-0.6, 121.0), Vector2(4.8, 113.8), Vector2(0.2, 107.0), Vector2(5.2, 124.0), Vector2(-1.4, 113.0)]
const WANT := 5
const NEAR := 1.6
## So long after hers yours comes down: at first, and at the last.
const LEAD := Vector2(1.9, 1.35)
const HER_PACE := 6.0
const PLANE := 8.0

enum { OFF, FILM, HIDE, FOUND_HER, FOLLOW }
var state := OFF
var tale: Node3D
var caves: Node3D
var light: Node3D
var ranch: Node3D
var player: CharacterBody3D
var _day := 0
var _phase := 0
var _told := -1
## The dark.
var she: StageActor
var round_ := 0
var _at_spot := -1
var _click := 0.0
var _slipped := false
var _in_pane := -1
var _quiet := 0.0
var _turn_n := 0
var _doing: StageActor
var _rng := RandomNumberGenerator.new()
## The early one.
var got := 0
var tries := 0
var _walks := false
var _her_l := Vector2.ZERO
var _spot := 0
var _drops: Array[Dictionary] = []


func setup(tale_: Node3D) -> void:
	name = "CavesAgain"
	tale = tale_
	caves = tale.get("caves")
	light = tale.get("light")
	ranch = tale.get("ranch")
	player = tale.get("player")


func _story() -> Object:
	return tale.call("_story")


# --- when ---------------------------------------------------------------------------------------------------------

## Which of the two is on: "" for none. `player_`: is there anypony left to play with?
static func due(book: Object, day: int, player_: bool) -> StringName:
	if book == null or not bool(book.call("has_flag", "caves_found")):
		return &""
	var since := int(book.call("get_var", "caves_day", day))
	if not bool(book.call("has_flag", DARK)) and player_:
		return &"dark" if day - since >= AFTER else &""
	if bool(book.call("has_flag", EARLY)):
		return &""
	return &"early" if day - int(book.call("get_var", DARK_DAY, since)) >= AFTER else &""


## Who hides: Marble, or Maud for her, or nopony.
func hider() -> StringName:
	return MARBLE if not bool(tale.call("sent", MARBLE)) else (MAUD if not bool(tale.call("sent", MAUD)) else &"")


## Not on a morning that has something new in it already (systems/story_calendar.gd).
func today() -> StringName:
	var d := due(_story(), _day, hider() != &"")
	if d != &"" and CalendarScript.new_today(_story(), _day, []) > 0 and not bool(caves.get("inside")):
		return &""
	return d


func words() -> String:
	match today():
		&"dark":
			return "%s wants to play. In the caves." % ("Marble" if hider() == MARBLE else "Maud")
		&"early":
			return "Your reflection blinked first. The caves?"
	return ""


## The one in the glass, is she still in it?
func _in_glass() -> bool:
	return not int(tale.get("copy").call("state")) in [Copy.OUT, Copy.BROKE]


func tick(phase: int, day: int) -> void:
	_day = day
	_phase = phase
	if state != OFF or bool(caves.get("inside")) or phase == WorldStateScript.Phase.NIGHT or _told == day:
		return
	var w := words()
	if w != "" and not Cinematic.is_playing() and bool(ranch.call("scene_free")):
		_told = day
		if ranch.get("_said_steps") is Dictionary:
			ranch.get("_said_steps")[w] = day
		ranch.call("_toast", w)


func holds_glass() -> bool:
	return state == FOLLOW or state == FILM and _walks


## Where the cart takes you today.
func stop() -> float:
	return 100.6 if today() == &"early" else 141.0


func _at(x: float, z: float, up := 0.02) -> Vector3:
	return caves.call("at", x, z, up)


func _later(secs: float, f: Callable) -> void:
	var tw := Cinematic.cue(self)
	tw.tween_interval(secs)
	tw.tween_callback(f)


## The same, in a scene, and only while it runs.
func _film(secs: float, f: Callable) -> void:
	_later(secs, func() -> void:
		if state == FILM:
			f.call())


func _process(delta: float) -> void:
	if player == null or _story() == null:
		return
	if state == FILM:
		if _walks:
			_early_walk(delta)
		_fall(delta)
		return
	if not bool(caves.get("inside")):
		if state != OFF:
			_stop_all()
		return
	if Cinematic.is_playing() or bool(tale.get("_busy")) or not bool(tale.get("_laid")):
		return
	var l: Vector3 = caves.call("local", player.global_position)
	match state:
		OFF:
			if player.is_on_floor():
				if l.z > 139.5 and l.z < 152.0 and today() == &"dark":
					_lights_out()
				elif l.z > 107.0 and l.z < 124.0 and today() == &"early":
					_early()
		HIDE, FOUND_HER:
			if l.z < 137.0 or l.z > 184.0:
				_stop_all()
			elif state == HIDE:
				_hide(l, delta)
		FOLLOW:
			if l.z < 98.5 or l.z > 131.0:
				_stop_all()
			else:
				_early_walk(delta)
				_fall(delta)


## You walked out of it. It is all there next time.
func _stop_all() -> void:
	state = OFF
	_walks = false
	light.call("set_dark", 0.0)
	for a: Variant in [she, _doing]:
		if is_instance_valid(a):
			a.queue_free()
	she = null
	_doing = null
	for d in _drops:
		if is_instance_valid(d.n):
			d.n.queue_free()
	_drops.clear()


# --- in the dark ----------------------------------------------------------------------------------------------------

func _lights_out() -> void:
	state = FILM
	tale.set("_busy", true)
	light.call("let_go")
	round_ = 0
	_at_spot = -1
	_rng.seed = 90 + _day
	# Up on the sill by the gem, both of you.
	var here := _at(2.6, 143.2)
	var you := _at(0.2, 141.2, 0.05)
	var to_her := here - you
	she = StageActor.spawn(self, hider(), here).only_one()
	she.face(you)
	she.express(&"shy" if she.id == MARBLE else &"deadpan", 0.0)
	ranch.call("_place_player", you, atan2(-to_her.x, -to_her.z))
	var cin := Cinematic.shared(get_tree())
	await cin.play([
		{"from": _at(-0.7, 138.8, 1.9), "to": _at(-0.6, 139.0, 1.8), "look": _at(1.9, 143.2, 0.95), "time": 3.4, "fov": 46.0, "with_you": true,
			"call": func() -> void:
				_film(0.9, _knock_here)
				_film(1.9, _knock_here)},
		{"time": 3.2, "fov": 34.0, "ease": "hold", "dof": "look",
			"setup": func() -> Dictionary:
				var f := she.face_point()
				return {"from": f + _flat_way(f, you).rotated(Vector3.UP, 0.45) * 1.9 + Vector3.UP * 0.05, "look": f},
			"call": func() -> void:
				_film(0.4, func() -> void: she.speak("", "Mm-hmm." if she.id == MARBLE else "Marble's game. Close your eyes.", cin))},
		{"from": _at(-1.6, 138.9, 2.4), "look": _at(3.0, 150.0, 3.0), "time": 3.4, "fov": 56.0, "with_you": true,
			"call": func() -> void:
				create_tween().tween_method(func(k: float) -> void: light.call("set_dark", k), 0.0, 1.0, 1.9)
				_film(2.2, func() -> void:
					_snd("caves/patter", here, 0.0)
					she.visible = false)},
	], {"freeze": [player], "host": ranch})
	light.call("set_dark", 1.0)
	tale.set("_busy", false)
	state = HIDE
	_hop()
	_say("Follow the pebbles. Walk: hooves are loud.")


static func _flat_way(a: Vector3, b: Vector3) -> Vector3:
	return Vector3(b.x - a.x, 0.0, b.z - a.z).normalized()


func _say(words_: String) -> void:
	if ranch.has_method("_toast"):
		ranch.call("_toast", words_)


func _knock_here() -> void:
	if is_instance_valid(she):
		_clack(she.global_position + Vector3.UP * 0.5, false, 0.0)


## Two pebbles, and the spark off them.
func _clack(w: Vector3, glass: bool, db: float) -> void:
	_snd("caves/clack_in" if glass else "caves/clack", w, db)
	if db < -8.0:
		return
	for k in 2:
		_later(0.01 + 0.17 * k, func() -> void:
			var mi := MeshInstance3D.new()
			var s := SphereMesh.new()
			s.radius = 0.11
			s.height = 0.22
			s.radial_segments = 8
			s.rings = 4
			mi.mesh = s
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.disable_fog = true
			m.albedo_color = Color(0.62, 0.82, 1.0) if glass else Color(1.0, 0.78, 0.42)
			mi.material_override = m
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var l := OmniLight3D.new()
			l.light_color = m.albedo_color
			l.light_energy = 1.6
			l.omni_range = 3.4
			mi.add_child(l)
			add_child(mi)
			mi.global_position = w
			var tw := mi.create_tween().set_parallel()
			tw.tween_property(mi, "scale", Vector3.ONE * 0.05, 0.22)
			tw.tween_property(l, "light_energy", 0.0, 0.22)
			tw.chain().tween_callback(mi.queue_free))


## The next place: not near you, nor where she was.
static func next_spot(from: Vector2, was: int, rng: RandomNumberGenerator) -> int:
	var far: Array[int] = []
	for i in SPOTS.size():
		if i != was and SPOTS[i].distance_to(from) > 11.0:
			far.append(i)
	return far[rng.randi() % far.size()] if not far.is_empty() else (was + 1) % SPOTS.size()


func _hop() -> void:
	var l: Vector3 = caves.call("local", player.global_position)
	_at_spot = next_spot(Vector2(l.x, l.z), _at_spot, _rng)
	var p := SPOTS[_at_spot]
	she.global_position = _at(p.x, p.y)
	she.visible = true
	she.clip(&"idle", 0.0)
	_click = 0.9
	_slipped = false
	_in_pane = -1
	_turn_n = 0
	if round_ >= 1 and _in_glass():
		# The other one, in the pane that is farthest from her.
		var best := 0.0
		var panes: Array = light.get("PANES")
		for i in panes.size():
			var d := (panes[i] as Vector2).distance_to(p)
			if d > best:
				best = d
				_in_pane = i


func _hide(l: Vector3, delta: float) -> void:
	var p := SPOTS[_at_spot]
	var far := Vector2(l.x, l.z).distance_to(p)
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	var loud := speed > LOUD
	she.face(player.global_position)
	# (Her outline would show through the dark from across the hall.)
	she.visible = far < SEEN
	if far < FOUND:
		_found()
		return
	if loud and far < 5.5 and not _slipped:
		# She heard you coming.
		_snd("caves/patter", she.global_position, 0.0)
		_hop()
		_slipped = true
		return
	if _in_pane >= 0 and Vector2(l.x, l.z).distance_to((light.get("PANES") as Array)[_in_pane]) < 3.6:
		_wrong(_in_pane)
		return
	_quiet -= delta
	_click -= delta
	if _click <= 0.0:
		_click = EVERY
		_turn_n += 1
		var db := -18.0 if loud else 2.0
		if _in_pane >= 0 and _turn_n % 2 == 0 and _quiet <= 0.0:
			var n: Node3D = (light.get("_panes") as Array)[_in_pane].n
			_clack(n.global_transform * Vector3(0, 1.0, 0.25), true, db)
		else:
			_clack(she.global_position + Vector3.UP * 0.5 - she.global_basis.z * 0.5, false, db)


## Not her. Somepony very like her, and pleased with herself.
func _wrong(i: int) -> void:
	_in_pane = -1
	var n: Node3D = (light.get("_panes") as Array)[i].n
	_doing = tale.get("_marble_in")
	if _doing != null:
		var at := n.global_transform * Vector3(0, 0.16, -1.35)
		_doing.global_position = at
		_doing.face(player.global_position)
		_doing.visible = true
		_doing.express(&"happy", 0.0)
		BarkScript.pop(_doing, "Mm-hmm!", 2.4)
		var hers := _doing
		_later(2.6, func() -> void:
			if is_instance_valid(hers):
				hers.visible = false)
	_doing = null
	(light.get("_panes") as Array)[i].flash = 1.0
	_snd("caves/glass", n.global_position + Vector3.UP * 1.5, 2.0)
	_later(0.8, func() -> void:
		if state == HIDE:
			_snd("caves/patter", she.global_position, 0.0)
			_hop()
			_in_pane = -1)


func _found() -> void:
	state = FOUND_HER
	round_ += 1
	var c: Color = [Color(0.95, 0.5, 0.8), Color(0.5, 0.9, 0.9), Color(1.0, 0.85, 0.5)][(round_ - 1) % 3]
	_lamp = caves.call("lamp", caves.call("local", she.global_position + Vector3.UP * 1.8), c.lightened(0.3), 6.0, 0.0)
	var lamp := _lamp
	lamp.create_tween().tween_property(lamp, "light_energy", 1.1, 0.25)
	_snd("caves/wake_%d" % (round_ + 1), she.global_position, 2.0)
	she.express(&"happy" if round_ == ROUNDS else &"shy", 0.2)
	if round_ >= ROUNDS:
		_later(0.7, _lights_up)
		return
	BarkScript.pop(she, "Mm-hmm." if she.id == MARBLE else ["Warm.", "Warmer."][round_ - 1], 1.4)
	_later(1.7, func() -> void:
		if state != FOUND_HER:
			return
		lamp.create_tween().tween_property(lamp, "light_energy", 0.0, 0.3)
		_snd("caves/patter", she.global_position, 0.0)
		she.visible = false
		_later(1.0, func() -> void:
			if state == FOUND_HER:
				state = HIDE
				_hop()))


var _lamp: OmniLight3D
func _lights_up() -> void:
	if state != FOUND_HER:
		return
	state = FILM
	tale.set("_busy", true)
	var p := SPOTS[_at_spot]
	var in_ := (Vector2(0.0, 146.0) - p).normalized()
	var you := p + in_ * 2.3
	var side := in_.orthogonal()
	ranch.call("_place_player", _at(you.x, you.y, 0.05), atan2(-(_at(p.x, p.y) - _at(you.x, you.y)).x, -(_at(p.x, p.y) - _at(you.x, you.y)).z))
	she.face(player.global_position)
	var cin := Cinematic.shared(get_tree())
	await cin.play([
		{"from": _at(you.x + side.x * 2.6, you.y + side.y * 2.6, 1.7), "to": _at(you.x + side.x * 3.2 + in_.x * 0.8, you.y + side.y * 3.2 + in_.y * 0.8, 2.0), "look": she.global_position + Vector3.UP * 0.9, "time": 3.4, "fov": 50.0, "with_you": true,
			"call": func() -> void:
				_snd("caves/heart", _at(0.0, 160.0, 4.0), -2.0)
				create_tween().tween_method(func(k: float) -> void: light.call("set_dark", k), 1.0, 0.0, 2.2)
				if is_instance_valid(_lamp):
					_lamp.create_tween().tween_property(_lamp, "light_energy", 0.0, 1.8)},
		{"time": 4.2, "fov": 32.0, "ease": "hold", "dof": "look",
			"setup": func() -> Dictionary:
				var f := she.face_point()
				return {"from": f + _flat_way(f, player.global_position).rotated(Vector3.UP, 0.75) * 1.8 + Vector3.UP * 0.05, "look": f},
			"call": func() -> void:
				_film(0.6, func() -> void: she.speak("", "Mm-hmm." if she.id == MARBLE else "She'd have won.", cin))
				if she.id == MARBLE:
					# The first word anypony has had out of her.
					_film(2.4, func() -> void: she.speak("", "...Again?", cin))},
	], {"freeze": [player], "host": ranch})
	light.call("set_dark", 0.0)
	_story().call("set_flag", DARK)
	_story().call("set_var", DARK_DAY, _day)
	_pay(PAY, "You found her three times.")
	she.queue_free()
	she = null
	state = OFF
	tale.set("_busy", false)


func _pay(bits: int, words_: String) -> void:
	if ranch.get("_economy") != null:
		ranch.get("_economy").call("grant", bits)
		_say("%s +%d bits" % [words_, bits])


# --- your reflection is early ---------------------------------------------------------------------------------------------

func _early() -> void:
	state = FILM
	_walks = false
	tale.set("_busy", true)
	light.call("let_go")
	got = 0
	tries = 0
	_spot = 0
	ranch.call("_place_player", _at(1.6, 114.6, 0.05), 0.0)
	_her_l = Vector2(1.6, 114.6)
	var me: Node3D = tale.get("_me")
	var cin := Cinematic.shared(get_tree())
	var first := CATCH[0]
	# Till she goes, she is what a reflection is (caves_story.gd _glasses).
	tale.set("_showing", true)
	await cin.play([
		{"from": _at(-1.6, 111.4, 2.1), "to": _at(-1.4, 111.8, 2.1), "look": _at(PLANE, 115.8, 1.2), "time": 4.2, "fov": 46.0, "with_you": true,
			"call": func() -> void:
				_film(1.7, func() -> void:
					# And there she goes.
					_snd("caves/tick", _at(PLANE, 115.0, 1.4), 2.0)
					_walks = true)},
		{"from": _at(1.5, 119.4, 2.1), "look": _at(PLANE, 122.6, 2.0), "time": 4.8, "fov": 62.0, "ease": "hold",
			"call": func() -> void:
				# (However far the first shot got.)
				_walks = true
				_her_l = first
				_drop(first, true, 0.35, 0)
				_drop(first, false, 0.35 + LEAD.x, 0)},
	], {"freeze": [player], "host": ranch})
	tale.set("_showing", false)
	_clear_drops()
	_walks = true
	state = FOLLOW
	_spot = 1
	tale.set("_busy", false)
	if me != null:
		me.visible = true
	_say("She's early. Stand where she stands.")


## How long yours takes after hers, once you have caught `n`.
static func lead(n: int) -> float:
	return lerpf(LEAD.x, LEAD.y, clampf(float(n) / (WANT - 1), 0.0, 1.0))


var _stand := 0.0
var _threw := false
func _early_walk(delta: float) -> void:
	var me: Node3D = tale.get("_me")
	if me == null:
		return
	var to := CATCH[_spot % CATCH.size()]
	var off := to - _her_l
	var walking := off.length() > 0.1 and state != FILM or off.length() > 0.1 and _spot == 0
	if walking:
		_her_l = _her_l.move_toward(to, HER_PACE * delta * (0.45 if state == FILM else 1.0))
	me.visible = true
	var at := _at(2.0 * PLANE - _her_l.x, _her_l.y)
	var yaw: float
	if walking:
		yaw = atan2(-(_at(2.0 * PLANE - to.x, to.y) - at).x, -(_at(2.0 * PLANE - to.x, to.y) - at).z)
	else:
		var d := player.global_position - at
		yaw = atan2(-d.x, -d.z)
	tale.call("_stand", me, at, lerp_angle(me.get_meta(&"yaw", yaw), yaw, 1.0 - exp(-9.0 * delta)), true)
	me.set_meta(&"yaw", lerp_angle(me.get_meta(&"yaw", yaw), yaw, 1.0 - exp(-9.0 * delta)))
	tale.call("_wear", me, (&"walk" if state == FILM else &"gallop") if walking else &"idle", tale.call("_now_in", me))
	if state != FOLLOW:
		return
	if walking:
		_stand = 0.0
		_threw = false
		return
	_stand += delta
	if not _threw and _stand > 0.15:
		_threw = true
		var n := lead(got)
		_drop(to, true, 0.0, tries)
		_drop(to, false, n, tries)
		# And what else comes down: where you two just stood.
		var was := CATCH[(_spot + CATCH.size() - 1) % CATCH.size()]
		_rock(was, true, 0.1)
		_rock(was, false, 0.1 + n)
	elif _stand > lead(got) + 1.1:
		_spot += 1
		tries += 1


const DROP := 0.62
## A crystal comes down at `p` (yours, or at her side of the glass) after `wait`.
func _drop(p: Vector2, hers: bool, wait: float, k: int) -> void:
	var n := GameProps.make(&"cv_shard_a")
	var m: ShaderMaterial = caves.call("own_gem", Color.from_hsv(fmod(0.12 + 0.19 * k, 1.0), 0.55, 1.0))
	m.set_shader_parameter(&"own_wake", 1.0)
	m.set_shader_parameter(&"glow", 1.2)
	caves.call("dress", n, true, m)
	_add_drop(n, p, hers, wait, false)
	n.scale = Vector3.ONE * 0.62


func _rock(p: Vector2, hers: bool, wait: float) -> void:
	var n := GameProps.make(&"cv_tooth")
	caves.call("dress", n)
	_add_drop(n, p, hers, wait, true)
	n.scale = Vector3(0.7, 0.55, 0.7)


func _add_drop(n: Node3D, p: Vector2, hers: bool, wait: float, rock: bool) -> void:
	(caves.get("root") as Node3D).add_child(n)
	n.visible = false
	n.rotation = Vector3(PI, 0.0, 0.25)
	var x := 2.0 * PLANE - p.x if hers else p.x
	_drops.append({"n": n, "p": Vector2(x, p.y), "hers": hers, "t": -wait, "rock": rock, "top": minf(float(caves.call("roof", p.x, p.y)), 8.6)})


func _clear_drops() -> void:
	for d in _drops:
		if is_instance_valid(d.n):
			(d.n as Node3D).queue_free()
	_drops.clear()


func _fall(delta: float) -> void:
	for d: Dictionary in _drops.duplicate():
		if not is_instance_valid(d.n):
			_drops.erase(d)
			continue
		d.t = float(d.t) + delta
		var n := d.n as Node3D
		if float(d.t) < 0.0:
			continue
		n.visible = true
		var floor_y: float = caves.call("h", (d.p as Vector2).x, (d.p as Vector2).y)
		var k := float(d.t) / DROP
		n.position = Vector3((d.p as Vector2).x, lerpf(float(d.top), floor_y + 0.5, minf(k * k, 1.0)), (d.p as Vector2).y)
		# A pony's back is at a meter.
		if k >= 0.92:
			_drops.erase(d)
			_down(d)


func _down(d: Dictionary) -> void:
	var n := d.n as Node3D
	var w := n.global_position
	if bool(d.rock):
		_snd("caves/stone", w, -14.0 if d.hers else 0.0)
		if not d.hers and state == FOLLOW and _near(d.p) < 1.1:
			SceneSound.play(ranch, &"bonk", -4.0)
			player.velocity = Vector3(player.velocity.x * -0.5, 3.2, player.velocity.z * -0.5)
		_crumble(n, Color(0.5, 0.5, 0.58))
		return
	var caught: bool = d.hers or state == FOLLOW and _near(d.p) < NEAR
	if not caught:
		_snd("caves/tick", w, 4.0)
		_crumble(n, Color(0.8, 0.84, 0.95))
		return
	_snd("caves/wake_%d" % (1 + (got % 5)), w, -10.0 if d.hers else 2.0)
	var tw := n.create_tween().set_parallel()
	tw.tween_property(n, "scale", n.scale * 1.5, 0.12)
	tw.chain().tween_property(n, "scale", Vector3.ONE * 0.01, 0.22)
	tw.chain().tween_callback(n.queue_free)
	if d.hers:
		return
	got += 1
	if got >= WANT:
		_last_look()
	else:
		_say("%d of %d" % [got, WANT])


func _near(p: Vector2) -> float:
	var l: Vector3 = caves.call("local", player.global_position)
	return Vector2(l.x, l.z).distance_to(p)


func _crumble(n: Node3D, c: Color) -> void:
	var from := n.position
	n.queue_free()
	for k in 6:
		var b := GameProps.make(&"gem_round")
		GameProps.tint(b, c)
		(caves.get("root") as Node3D).add_child(b)
		b.position = from
		b.scale = Vector3.ONE * (0.3 + 0.08 * (k % 3))
		var a := k * 1.05
		var to := from + Vector3(cos(a) * 1.1, -0.42, sin(a) * 1.1)
		var tw := b.create_tween()
		tw.tween_property(b, "position", (from + to) * 0.5 + Vector3.UP * 0.5, 0.16).set_ease(Tween.EASE_OUT)
		tw.tween_property(b, "position", to, 0.2).set_ease(Tween.EASE_IN)
		tw.tween_interval(0.5)
		tw.tween_property(b, "scale", Vector3.ONE * 0.01, 0.2)
		tw.tween_callback(b.queue_free)


## What else she is early for.
func _last_look() -> void:
	state = FILM
	_walks = false
	tale.set("_busy", true)
	_clear_drops()
	var me: Node3D = tale.get("_me")
	var own: PonyLook = player.call("current_look")
	var at := _at(2.0 * PLANE - 5.4, 115.4)
	var you := _at(5.4, 115.4, 0.05)
	ranch.call("_place_player", you, 0.0)
	me.visible = true
	tale.call("_stand", me, at, PI, true)
	tale.call("_wear", me, &"idle", 0.0)
	var gray := own.copy()
	for part: String in ["coat", "mane", "mane2", "tail"]:
		var c: Color = gray.get(part)
		var v := c.get_luminance() * 0.5 + 0.26
		gray.set(part, Color(v, v, v * 1.03))
	gray.mark = {}
	gray.mark_png = ""
	var tag := GameProps.make(&"home_tag")
	var had_drop := bool(tale.call("_flag", Copy.CRYSTAL))
	var cin := Cinematic.shared(get_tree())
	var face := at + Vector3.UP * 1.35
	await cin.play([
		{"from": _at(2.2, 112.4, 1.9), "to": _at(2.5, 112.7, 1.85), "look": _at(PLANE, 115.4, 1.15), "time": 3.0, "fov": 46.0, "with_you": true},
		# Nopony says a thing.
		{"from": _at(PLANE - 0.7, 114.7, 1.5), "to": _at(PLANE - 0.35, 114.9, 1.45), "look": face - Vector3.UP * 0.1, "look_to": face - Vector3.UP * 0.25, "time": 4.6, "fov": 40.0,
			"call": func() -> void:
				PonyPaintScript.apply(me, gray)
				me.scale = me.get_meta(&"shape", Vector3.ONE)
				tale.call("_stand", me, at, PI, true)
				me.add_child(tag)
				tag.position = Vector3(0, 0.82, -0.66)
				tag.rotation.y = PI
				_snd("caves/tick", _at(PLANE, 115.4, 1.4), 2.0)},
		# You, and nothing on you.
		{"from": _at(PLANE - 0.4, 114.4, 1.5), "look": you + Vector3.UP * 1.25, "time": 2.6, "fov": 50.0, "ease": "hold", "with_you": true,
			"call": func() -> void:
				tag.queue_free()
				PonyPaintScript.apply(me, own)},
		{"from": _at(2.0, 112.2, 2.0), "look": _at(4.0, 116.4, 0.6), "time": 2.8, "fov": 46.0, "ease": "hold", "with_you": true,
			"call": func() -> void:
				if not had_drop:
					var c: Node3D = tale.get("copy").call("own_hollow")
					(caves.get("root") as Node3D).add_child(c)
					c.name = "Gift"
					c.position = Vector3(3.9, 6.0, 116.8)
					var to: float = caves.call("h", 3.9, 116.8)
					var tw := c.create_tween()
					tw.tween_property(c, "position:y", to, 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BOUNCE)
					_film(0.3, func() -> void: _snd("caves/wake_5", c.global_position, 2.0))},
	], {"freeze": [player], "host": ranch})
	if is_instance_valid(tag):
		tag.queue_free()
	PonyPaintScript.apply(me, own)
	me.scale = me.get_meta(&"shape", Vector3.ONE)
	var gift := (caves.get("root") as Node3D).get_node_or_null(^"Gift")
	if gift != null:
		gift.queue_free()
	_story().call("set_flag", EARLY)
	state = OFF
	tale.set("_busy", false)
	if had_drop:
		_pay(PAY * 2, "She shows you nothing more.")
	else:
		_story().call("set_flag", Copy.CRYSTAL)
		_say("A hollow crystal. It can hold a color.")


func _snd(id: String, w: Vector3, db := 0.0) -> void:
	tale.call("_snd", id, w, db)
