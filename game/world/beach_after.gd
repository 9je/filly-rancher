extends Node3D
## THE BEACH, TWICE MORE (docs/AREA_DEPTH.md 2; world/beach_story.gd is what came before).
##
## A LANTERN FOR EVERY CARD. Two days on, at dusk, she stands at the toll box with a light. It is night over there, for
## once, and the sea is a long way out. Seven lanterns stand along its edge with a name before each: push one while the
## water has it afloat and off it goes; push it on the sand and the next wave brings it back. Then all of the others go
## too. They all go to the one place. The one with a moon on it does not: it goes up the river.
##
## AN ANSWER. Two days after that the gull in the party hat is on the road again. A bottle has come in, and it has it.
## It will let go of it for hats. They have to sit straight; it has four on before it can not get up.
## What is in the bottle is short. What she does then depends on what you did with the card.
##
## If you have sent her, none of this waits for her: the lanterns are lit, nopony is there, and hers is one of them.
##
## In the story: flags beach_lit, beach_answer; vars beach_after_day (the last of these), beach_said_day.

const GameProps := preload("res://world/game_props.gd")
const Bark := preload("res://ui/bark.gd")
const GullScript := preload("res://world/gull.gd")
const SandWriting := preload("res://world/sand_writing.gd")
const CalendarScript := preload("res://systems/story_calendar.gd")
const TurnsScript := preload("res://world/kept_turns.gd")

const LIT := "beach_lit"
const ANSWER := "beach_answer"
const LANTERNS := &"lanterns"
const BOTTLE := &"bottle"
## Days between one of these and the next.
const GAP := 2
const DUSK := 2
const NIGHT := 3

## The waves that night: about this high, this much up and down, this long at first and at last.
const MID := -0.92
const SWELL := 0.17
const SLOW := 5.2
const QUICK := 3.8
const BOATS := 7
## How high up the sand they stand: the sea has them only at the top of a wave.
const STAND := -0.82
const FLOATS := 0.03

const PILE := Vector2(-23.2, 18.9)
const HATS := 4
## Where it goes with the bottle, a hat heavier each time.
const STOPS: Array[Vector2] = [Vector2(-4.2, 35.2), Vector2(-4.4, 12.5), Vector2(12.5, 21.0), Vector2(-3.4, 30.0)]

enum { OFF, WAIT, PUSH, FREE, TRADE, BUSY }

## (Untyped: beach_story.gd.)
var tale: Variant
var ranch: Node3D
var player: CharacterBody3D
var state := OFF
var kind: StringName = &""
var _phase := 0
var _day := 0
var _t := 0.0


func setup(tale_: Node3D) -> void:
	name = "BeachAfter"
	tale = tale_
	ranch = tale.ranch
	player = tale.player


func _flag(id: String) -> bool:
	return tale.flag(id)


# --- when -------------------------------------------------------------------------------------------

## Which one it is time for, that day at that hour: LANTERNS, BOTTLE or "".
static func due(phase: int, day: int, done_day: int, last_day: int, lit: bool, answer: bool) -> StringName:
	if day - maxi(done_day, last_day) < GAP:
		return &""
	if not lit:
		return LANTERNS if phase in [DUSK, NIGHT] else &""
	return BOTTLE if not answer and phase != NIGHT else &""


func due_now() -> StringName:
	if not _flag("beach_done"):
		return &""
	var k := due(_phase, _day, int(tale.get_v("beach_day", 0)), int(tale.get_v("beach_after_day", -9)), _flag(LIT), _flag(ANSWER))
	# Not on top of a day that has its news already; but what has been said today stands.
	if k != &"" and _told_day != _day and CalendarScript.new_today(tale._story(), _day, TurnsScript.MORNING + TurnsScript.EVENING) >= CalendarScript.NEW_IN_A_DAY:
		return &""
	return k


## She can be there: still on the beach, or living with you. Not if she was sent, and not if she is nowhere.
func company() -> bool:
	if tale.gone():
		return false
	if not _flag("beach_hers"):
		return true
	return (ranch.call("_owned_named_ids") as Array).any(func(id: Variant) -> bool: return StringName(String(id)) == tale.who()) if ranch.has_method("_owned_named_ids") else false


## One of the two is on, today, and you have heard of it.
func calls() -> bool:
	return kind != &"" and state == OFF and _told_day == _day and not bool(tale.beach.get("inside"))


func card() -> String:
	return "A light, by the river" if kind == LANTERNS else "Follow the gull to the beach"


func gull_wanted() -> bool:
	return state == OFF and kind == BOTTLE and not bool(tale.beach.get("inside"))


# --- in the valley: how you hear of it --------------------------------------------------------------

var _told_day := -1
var _lamp: Node3D
var _host: StageActor
var _host_said := false
var _host_gone := false


func tick(phase: int, day: int) -> void:
	_phase = phase
	_day = day
	_by_the_mailbox()
	_a_word()
	if bool(tale.beach.get("inside")):
		return
	kind = due_now()
	if kind == LANTERNS and tale.box != null:
		_light_the_box()
	elif kind != LANTERNS:
		_strike_box()
	if kind != &"" and _told_day != day and bool(ranch.call("by_itself")) and not Cinematic.is_playing():
		_told_day = day
		_toast("There's a light down by the river" if kind == LANTERNS else "That gull is back. It wants you to follow")


func _toast(text: String) -> void:
	var hud := ranch.get_node_or_null(^"HUD")
	if hud != null and hud.has_method("toast_now"):
		hud.call("toast_now", text)


## Beside the toll box: one lantern, and she, looking down the river.
func _light_the_box() -> void:
	var at: Vector3 = tale.box.global_position
	var far := player.global_position.distance_to(at)
	if _lamp == null and far < 120.0:
		_lamp = GameProps.make(&"bch_lantern")
		add_child(_lamp)
		_lamp.scale = Vector3.ONE * 1.5
		var by := Vector2(at.x - 1.1, at.z + 0.9)
		_lamp.global_position = Vector3(by.x, tale._surface(by.x, by.y), by.y)
		_glow(_lamp, 1.6, 7.0)
	if _host == null and not _host_gone and far > 12.0 and far < 90.0 and _flag("beach_hers") and company() and StageActor.may_stand(tale.who()):
		var by := Vector2(at.x - 2.6, at.z + 0.2)
		_host = StageActor.spawn(self, tale.who(), Vector3(by.x, tale._surface(by.x, by.y), by.y))
		_host.only_one()
		_host.face(tale.beach.get("MOUTH"))


func _strike_box() -> void:
	if _lamp != null:
		_lamp.queue_free()
		_lamp = null
	if is_instance_valid(_host):
		_host.queue_free()
	_host = null
	_host_said = false
	_host_gone = false


## She sees you, says so, and goes on ahead: down into the river and under the hill, on her own four hooves.
func _go_ahead() -> void:
	_host_said = true
	var h := _host
	h.face(player.global_position)
	h.express(&"happy", 0.2)
	Bark.pop(h, "It's a very low tide. Come on!", 3.0, h.id)
	await get_tree().create_timer(2.2, false).timeout
	if not is_instance_valid(h) or h.is_queued_for_deletion():
		return
	var m: Vector3 = tale.beach.get("MOUTH")
	var way: Array[Vector3] = [Vector3(125.2, 0, -6.6), Vector3(127.0, 0, m.z)]
	for t: Vector2 in (tale.beach.get("TUNNEL") as Array).slice(0, 5):
		way.append(m + Vector3(t.y, 0, -t.x))
	h.clip(&"trot")
	for p in way:
		while is_instance_valid(h) and not h.is_queued_for_deletion():
			if get_tree().paused:
				await get_tree().process_frame
				continue
			var a := h.global_position
			var d := (p - a) * Vector3(1, 0, 1)
			var dt := get_process_delta_time()
			if d.length() < 0.25:
				break
			a += d.normalized() * minf(d.length(), 4.8 * dt)
			a.y = tale._surface(a.x, a.z) if a.x < m.x + 0.5 else m.y
			h.global_position = a
			h.rotation.y = lerp_angle(h.rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-8.0 * dt))
			await get_tree().process_frame
	if is_instance_valid(h):
		h.queue_free()
		_host_gone = true


# --- in the valley: what stays ----------------------------------------------------------------------

var _heap: Node3D


## All she has, by your mailbox, from the day she came home packed. (If you send her, it stands there.)
func _by_the_mailbox() -> void:
	if _heap != null or not (_flag("beach_knot") and _flag("beach_hers")):
		return
	var box := ranch.get_node_or_null(^"Buildings/Mailbox") as Node3D
	if box == null or tale.beach.get("rnl") == null:
		return
	_heap = tale.heap_of_cases()
	add_child(_heap)
	var on := box.global_transform.orthonormalized()
	var p := on * Vector3(-1.9, 0, 0.1)
	_heap.global_position = Vector3(p.x, tale._surface(p.x, p.z), p.z)
	_heap.rotation.y = on.basis.get_euler().y + 0.2


const WORDS := {
	&"laid": ["I slept right through low tide.", "She's reading. She's fine."],
	&"sea": ["Is it low tide yet?", "Told you. Having fun."],
	&"knot": ["How far is Canterlot, on hoof?", "Second floor. By the window."],
}


## What she says the next day, once a day, when you come by her pen.
func _a_word() -> void:
	if not _flag("beach_hers") or _day <= maxi(int(tale.get_v("beach_day", 0)), int(tale.get_v("beach_after_day", -9))) or int(tale.get_v("beach_said_day", -1)) == _day or Cinematic.is_playing():
		return
	for x: Node in get_tree().get_nodes_in_group(&"pony_body"):
		var p := x as Pony
		if p == null or p.get_data() == null or StringName(p.get_data().id) != tale.who() or p.is_stock() or not p.is_visible_in_tree():
			continue
		if p.global_position.distance_to(player.global_position) < 6.5:
			tale.set_v("beach_said_day", _day)
			Bark.pop(p, WORDS[choice()][int(_flag(ANSWER))], 3.4, tale.who())
			return


## What you did with the card.
func choice() -> StringName:
	return &"knot" if _flag("beach_knot") else (&"laid" if _flag("beach_laid") else &"sea")


# --- there -------------------------------------------------------------------------------------------

var _doubles: Array[Node3D] = []


func is_on() -> bool:
	return state != OFF


## How many of the rows are still there. Hers alone kept them: once she has packed, or is gone, nopony does.
static func rows_kept(all: int, kept: bool, lit: bool, answer: bool, since: int) -> int:
	if kept or not lit:
		return all
	return 0 if answer and since > 0 else maxi(all - since, 3)


func arrived(on: bool) -> void:
	_leave()
	if not on:
		return
	tale.rows_left(rows_kept(tale.ROW_N.y, company() and not _flag("beach_knot"), _flag(LIT), _flag(ANSWER), _day - int(tale.get_v("beach_after_day", _day))))
	if tale.gone():
		_her_card()
	kind = due_now()
	_strike_box()
	match kind:
		LANTERNS:
			_night_falls()
		BOTTLE:
			_bottle_comes()
		_:
			if _flag(ANSWER):
				_in_its_hats()


## It never got them off again; and it does not want to.
func _in_its_hats() -> void:
	_set = Node3D.new()
	tale._root().add_child(_set)
	_stand_gull(Vector2(-4.4, 26.0))
	_gull.set("state", GullScript.STAND)
	for i in HATS:
		_one_more(_hat_of(i + 1))
	hats_on = HATS


## All of it put back as it was.
func _leave() -> void:
	state = OFF
	if is_instance_valid(_set):
		_set.queue_free()
	_set = null
	boats.clear()
	_lights.clear()
	_mm = null
	_moon = null
	_gull = null
	_bottle = null
	_tower.clear()
	_stack.clear()
	hats_on = 0
	for h: Node3D in tale.hats:
		h.visible = true
	tale.beach.set("night", 0.0)
	tale.tide.set("hold", NAN)
	tale.tide.set("gentle", false)
	tale.tide.set("quiet", 0.0)
	for p in _doubles:
		if is_instance_valid(p):
			StageActor.bring_back(p)
	_doubles.clear()
	if tale.her != null:
		(tale.her as Node).remove_from_group(StageActor.THE_ONE)


var _set: Node3D
var _here := false


## She is here too, if she can be: and not in her pen as well.
func _bring_her(at: Vector2, look: Vector2) -> void:
	_set = Node3D.new()
	tale._root().add_child(_set)
	_here = company() and tale.her != null
	if not _here:
		return
	var her: StageActor = tale.her
	if _flag("beach_hers"):
		her.add_to_group(StageActor.THE_ONE)
		for n: Node in get_tree().get_nodes_in_group(&"pony_body"):
			var p := n as Pony
			if p != null and p.get_data() != null and StringName(p.get_data().id) == her.id and not p.is_stock():
				StageActor.put_away(p)
				_doubles.append(p)
	her.visible = true
	her.express(&"neutral", 0.0)
	tale._her_at(at, look)


func _glow(on: Node3D, power: float, reach: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.76, 0.44)
	l.light_energy = power
	l.omni_range = reach
	l.shadow_enabled = false
	on.add_child(l)
	l.position.y = 0.9
	return l


func _h(x: float, z: float) -> float:
	return float(tale.beach.call("h", x, z))


func _process(delta: float) -> void:
	if tale == null:
		return
	_t += delta
	if _host != null and is_instance_valid(_host) and not _host_said and not Cinematic.is_playing() and _host.global_position.distance_to(player.global_position) < 8.5:
		_go_ahead()
	if _gull != null:
		_mind_gull(delta)
	if state == OFF:
		return
	_lamps(delta)
	if state in [PUSH, FREE]:
		_swell(delta)
	if state == BUSY or Cinematic.is_playing():
		return
	var q: Vector2 = tale.beach.call("here")
	match state:
		WAIT:
			if kind == LANTERNS and (q.distance_to(tale.ROWS) < 11.5 or _here and tale._here(tale.her).distance_to(q) < 7.0):
				_one_for_each()
			elif kind == BOTTLE and q.y > 15.0:
				_it_has_it()
		PUSH:
			if boats.all(func(b: Dictionary) -> bool: return b.gone):
				state = BUSY
				_all_go()
		TRADE:
			_trade(delta, q)
	_her_eyes(delta, q)


## She looks at you when you are near, and at the sea when you are not.
func _her_eyes(delta: float, q: Vector2) -> void:
	if not _here or tale._to != Vector2.INF:
		return
	var her: StageActor = tale.her
	var at: Vector3 = player.global_position if tale._here(her).distance_to(q) < 6.0 else tale._w(Vector2(tale._here(her).x + 2.0, 90.0))
	var w := at - her.global_position
	her.rotation.y = lerp_angle(her.rotation.y, atan2(-w.x, -w.z), 1.0 - exp(-4.0 * delta))


func offer() -> String:
	if Cinematic.is_playing():
		return ""
	var q: Vector2 = tale.beach.call("here")
	match state:
		PUSH:
			return "Push" if not _boat_near(q).is_empty() else ""
		TRADE:
			if _gull != null and bool(_gull.call("is_down")) and not _stack.is_empty() and _gull_at().distance_to(q) < 3.2:
				return "Put a hat on it"
			if _stack.is_empty() and q.distance_to(PILE) < 3.0:
				return "Take the hats"
	return ""


func use() -> bool:
	match offer():
		"Push":
			push(_boat_near(tale.beach.call("here")))
		"Put a hat on it":
			_put_on()
		"Take the hats":
			_take_hats()
		_:
			return false
	return true


# --- a lantern for every card -------------------------------------------------------------------------

## The seven at the edge: {n, at, name, sand (the writing), gone, v, slip, a}.
var boats: Array[Dictionary] = []
## All the rest: {at (x, y, z), base, yaw, v}. Drawn as one.
var _lights: Array[Dictionary] = []
var _mm: MultiMesh
var _moon: Node3D
var _wave := 0.0
var _told_push := false
var notes := 0


func _night_falls() -> void:
	state = WAIT
	for f: Dictionary in tale.finds:
		(f.n as Node3D).queue_free()
	tale.finds.clear()
	tale.beach.set("night", 1.0)
	tale.tide.set("gentle", true)
	tale.tide.set("hold", 0.0)
	tale.tide.set("level", tale.tide.LOW_AT)
	tale.tide.set("quiet", 0.5)
	(tale.tide.get("drawn_to") as Array).clear()
	_bring_her(Vector2(-5.0, 29.0), tale.ROWS)
	_told_push = false
	notes = 0
	_wave = 0.5
	var src := GameProps.make(&"bch_lantern")
	var mi := src.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var mesh := mi.mesh.duplicate() as Mesh
	for i in mesh.get_surface_count():
		mesh.surface_set_material(i, mi.get_active_material(i))
	src.free()
	var left := rows_kept(tale.ROW_N.y, true, false, false, 0)
	for c: Dictionary in tale.cards:
		if int(c.row) < left:
			_light_at(c.at + Vector2(0.67, 0.05))
	for i in 6:
		_light_at(tale.extra_at(i) + Vector2(0.67, 0.05))
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.mesh = mesh
	_mm.instance_count = _lights.size()
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = _mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.extra_cull_margin = 400.0
	_set.add_child(mmi)
	var e: Vector2 = tale.place_of(tale.EMPTY) + (Vector2(0.67, 0.05) if _flag("beach_laid") else Vector2.ZERO)
	_moon = _stand_one(&"bch_lantern_moon", e)
	for x: float in [-20.5, -13.5]:
		var l := _glow(_set, 1.5, 10.0)
		l.position = Vector3(x, _h(x, 26.6) + 1.5, 26.6)
	_draw_lights()


func _light_at(at: Vector2) -> void:
	var y := _h(at.x, at.y)
	_lights.append({"at": Vector3(at.x, y, at.y), "yaw": hash(at) % 60 * 0.02 - 0.6, "v": Vector3.ZERO, "home": Vector3(at.x, y, at.y), "gone": false})


func _stand_one(id: StringName, at: Vector2) -> Node3D:
	var n := GameProps.make(id)
	_set.add_child(n)
	n.scale = Vector3.ONE * 1.25
	n.position = Vector3(at.x, _h(at.x, at.y), at.y)
	return n


func _draw_lights() -> void:
	if _mm == null:
		return
	for i in _lights.size():
		var l := _lights[i]
		var p: Vector3 = l.at
		var bob := 0.03 * sin(_t * 1.7 + i) if p.y > (l.home as Vector3).y + 0.02 or p.z > 42.0 else 0.0
		_mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(bob, float(l.yaw), bob * 1.4)).scaled(Vector3.ONE * (0.001 if l.gone else 1.0)), p + Vector3(0, bob, 0)))


func _lamps(delta: float) -> void:
	if _mm == null:
		return
	var lv: float = tale.tide.get("level")
	for l in _lights:
		if l.gone:
			continue
		var p: Vector3 = l.at
		p += (l.v as Vector3) * delta
		p.y = maxf(_h(p.x, p.z), lv - 0.03)
		l.at = p
	_draw_lights()


func _her_name() -> String:
	var d := load("res://data/ponies/%s.tres" % tale.who()) as PonyData
	return d.display_name if d != null else ""


## The names on the seven. If you have sent her, hers is the one in the middle.
static func on_the_edge(names: Array[String], hers: String) -> Array[String]:
	var out: Array[String] = names.filter(func(n: String) -> bool: return n != hers)
	if hers != "":
		out.insert(BOATS / 2, hers)
	return out.slice(0, BOATS)


## Where the seven stand, each with its name before it.
func _lay_boats() -> void:
	var all := on_the_edge(tale.names(), "" if company() else _her_name())
	for i in BOATS:
		var x := -25.0 + 3.3 * i
		var z: float = tale.line_at(x, STAND)
		var n := _stand_one(&"bch_lantern", Vector2(x, z))
		n.rotation.y = 0.2 * sin(i * 2.0)
		n.scale = Vector3.ONE * 1.6
		var w := SandWriting.new()
		_set.add_child(w)
		w.write(all[i].get_slice(" ", 0) if all[i].length() > 11 else all[i], 0.44, Vector2(x, z - 1.15), _h)
		boats.append({"n": n, "at": Vector2(x, z), "home": Vector2(x, z), "name": all[i], "sand": w, "gone": false, "v": 0.0, "slip": 0.0, "a": 1.0})


static func wave_at(w: float) -> float:
	return MID + SWELL * cos(TAU * w)


## The sea has it: it can go.
static func afloat(level: float) -> bool:
	return level > STAND + FLOATS


## A tween that ends with the scene it is in, skipped or not.
func _cue() -> Tween:
	return (tale._cues if tale._cues != null else _set as Node).create_tween()


func _hold_at(y: float) -> void:
	tale.tide.set("hold", inverse_lerp(tale.tide.LOW_AT, tale.tide.HIGH_AT, y))


func _swell(delta: float) -> void:
	if state == PUSH and not Cinematic.is_playing():
		var n := boats.filter(func(b: Dictionary) -> bool: return b.gone).size()
		var was := _wave
		_wave += delta / lerpf(SLOW, QUICK, float(n) / BOATS)
		# In it comes, with a hush, and out.
		if floorf(_wave + 0.32) > floorf(was + 0.32):
			tale._snd("lap", tale._w(Vector2(-14.0, 44.0)), 2.0)
		_hold_at(wave_at(_wave))
	var lv: float = tale.tide.get("level")
	for i in boats.size():
		var b := boats[i]
		var at: Vector2 = b.at
		var n: Node3D = b.n
		if b.gone:
			b.v = move_toward(float(b.v), 1.1 if at.y < 92.0 + 4.0 * (i % 3) else 0.0, delta * 0.7)
			at += Vector2(0.25 * sin(_t * 0.4 + i), float(b.v)) * delta
			b.a = maxf(float(b.a) - delta * 0.7, 0.0)
			(b.sand as SandWriting).modulate.a = 0.9 * float(b.a)
		elif float(b.slip) > 0.0:
			# On the sand it only scrapes along; the next wave brings it back up.
			b.slip = float(b.slip) - delta
			at = at.move_toward((b.home as Vector2) + Vector2(0, 1.3), delta * 2.6)
		elif afloat(lv):
			at = at.move_toward(b.home, delta * 1.6)
		b.at = at
		var y := maxf(_h(at.x, at.y), lv - 0.03)
		var up := lv - 0.03 > _h(at.x, at.y)
		n.position = Vector3(at.x, y, at.y)
		var rock := 0.07 if up else 0.0
		n.rotation.x = lerpf(n.rotation.x, rock * sin(_t * 2.6 + i) + (0.22 if float(b.slip) > 0.0 else 0.0), 1.0 - exp(-7.0 * delta))
		n.rotation.z = lerpf(n.rotation.z, rock * sin(_t * 2.1 + i * 2.0), 1.0 - exp(-7.0 * delta))


func _boat_near(q: Vector2) -> Dictionary:
	var best := {}
	var far := 2.5
	for b in boats:
		var d := (b.at as Vector2).distance_to(q)
		if not b.gone and float(b.slip) <= 0.0 and d < far:
			far = d
			best = b
	return best


## Afloat, and off it goes; at the very top of a wave it takes the next one along with it.
func push(b: Dictionary) -> bool:
	if b.is_empty() or b.gone:
		return false
	if not afloat(float(tale.tide.get("level"))):
		b.slip = 1.1
		tale._snd("dig_2", (b.n as Node3D).global_position, -2.0)
		if not _told_push:
			_told_push = true
			_toast("Wait until the water lifts it")
		return false
	_off(b)
	if absf(wrapf(_wave, -0.5, 0.5)) < 0.05:
		var next := {}
		for o in boats:
			if not o.gone and (o.home as Vector2).distance_to(b.home) < 3.8:
				next = o
		if not next.is_empty():
			_off(next)
	return true


const SCALE: Array[int] = [0, 2, 4, 7, 9, 12, 16]
func _off(b: Dictionary) -> void:
	b.gone = true
	b.v = 3.4
	b.slip = 0.0
	tale._snd("splash", (b.n as Node3D).global_position, -10.0)
	_note((b.n as Node3D).global_position, SCALE[mini(notes, SCALE.size() - 1)])
	notes += 1


## The buoy's bell, small, each one higher than the last.
func _note(at: Vector3, step: int) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = load("res://assets/audio/scenes/beach/bell.wav")
	p.volume_db = -6.0
	p.unit_size = 14.0
	p.pitch_scale = 1.5 * pow(2.0, step / 12.0)
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)
	p.play()


func _say(key: String, text: String) -> void:
	if _here:
		tale.say(key, text)


## A shot of her face, or if she is not here, this instead.
func _face(side: float, off: float, secs: float, f: Callable, instead: Dictionary) -> Array:
	return [tale._close(side, off, 33.0, secs, f)] if _here else ([instead] if not instead.is_empty() else [])


func _one_for_each() -> void:
	state = BUSY
	var her: StageActor = tale.her
	if _here:
		tale._her_at(Vector2(-5.0, 29.0), tale.ROWS)
	var shots: Array = [
		{"from": tale._w(Vector2(-26.5, 35.0), 2.7), "to": tale._w(Vector2(-23.5, 36.2), 2.5), "look": tale._w(Vector2(-15.5, 26.0), 0.3), "time": 4.8, "fov": 50.0,
			"call": func() -> void: tale._after(1.4, func() -> void: _say("each", "One for every card."))},
		# The one with a moon, in her place.
		{"from": _moon.global_position + tale._w(Vector2(1.4, 0)) - tale._w(Vector2.ZERO) + Vector3(-1.9, 0.9, 0), "look": _moon.global_position + Vector3(0, 0.3, 0), "time": 2.8, "fov": 36.0},
	]
	shots.append_array(_face(0.7, 2.5, 3.4, func() -> void:
		her.express(&"happy", 0.3)
		tale._after(0.2, func() -> void: _say("float", "They go out with the sea.")), {}))
	shots.append(
		# And in it comes, to the seven that stand lowest.
		{"from": tale._w(Vector2(-1.5, 39.4), 1.5), "to": tale._w(Vector2(-2.5, 39.8), 1.4), "look": tale._w(Vector2(-14.0, 44.0), 0.2), "time": 6.0, "fov": 46.0,
			"call": func() -> void:
				_lay_boats()
				var tw := _cue()
				_hold_at(-1.7)
				tale.tide.set("level", -1.7)
				tw.tween_method(_hold_at, -1.7, wave_at(0.0), 4.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				state = FREE
				tale._snd("ride", tale._w(Vector2(-12.0, 46.0)), -4.0)
				tale._after(2.6, func() -> void: _say("push", "Push when the water lifts them."))})
	await tale._scene(shots)
	if boats.is_empty():
		_lay_boats()
	_wave = 0.0
	_hold_at(wave_at(0.0))
	state = PUSH
	_toast("Push each lantern when the water lifts it")
	if _here:
		tale._send(Vector2(-0.6, 39.0), Vector2(-6.0, 60.0), 3.6)


## THEY ALL GO. Over the dry sand, off the flats, out; and you see where to.
func _all_go() -> void:
	await get_tree().create_timer(1.6, false).timeout
	if state != BUSY or not is_instance_valid(_set):
		return
	tale.set_flag(LIT)
	tale.set_v("beach_after_day", _day)
	var her: StageActor = tale.her
	var beach: Node3D = tale.beach
	var pipe: Vector2 = beach.get("PIPE")
	# (Clear of her castles, and dry.)
	var at := Vector2(-3.4, 17.6)
	var you := Vector2(-1.1, 17.4)
	var smile := _glow(_set, 0.0, 26.0)
	smile.position = Vector3(pipe.x, -2.0, pipe.y - 6.0)
	var shots: Array = [
		{"from": tale._w(Vector2(-6.4, 19.5), 2.7), "to": tale._w(Vector2(-7.4, 18.6), 3.0), "look": tale._w(tale.ROWS + Vector2(1.0, 1.0), 0.2), "look_to": tale._w(tale.ROWS + Vector2(2.0, 8.0), 0.2), "time": 6.0, "fov": 52.0,
			"call": func() -> void:
				state = FREE
				if _here:
					tale._her_at(at, Vector2(-7.0, 90.0))
				ranch.call("_place_player", tale._w(you, 0.05), beach.call("yaw_to", you, Vector2(-7.0, 90.0)))
				var tw := _cue()
				tw.tween_method(_hold_at, float(tale.tide.get("level")), 1.12, 3.4).set_trans(Tween.TRANS_SINE)
				tw.parallel().tween_method(tale._leak, 0.0, 1.0, 2.2)
				tale._snd("ride", tale._w(tale.ROWS), 0.0)
				tw.tween_callback(func() -> void:
					for i in _lights.size():
						_lights[i].v = Vector3(0.10 * sin(i * 1.3), 0, 1.5 + 0.35 * sin(i * 2.4)))},
		# The two of you, and all of them, out there.
		{"from": tale._w(Vector2(-2.2, 12.6), 2.4), "to": tale._w(Vector2(-2.3, 11.4), 2.9), "look": tale._w(Vector2(-3.4, 34.0), 1.3), "time": 5.6, "fov": 50.0, "with_you": true,
			"call": func() -> void:
				_spread()
				_hold_at(0.1)
				tale.tide.set("level", 0.1)
				tale._leak(0.0)
				tale._after(1.2, func() -> void: _say("night", "Goodnight, everypony."))},
		# It is dark out there; and then it is not, and it is smiling.
		{"from": beach.call("place", Vector3(pipe.x + 11.0, -0.6, pipe.y - 27.0)), "to": beach.call("place", Vector3(pipe.x + 8.5, -0.9, pipe.y - 23.5)), "look": beach.call("place", Vector3(pipe.x, -0.6, pipe.y)), "time": 9.0, "fov": 48.0,
			"call": func() -> void:
				_hold_at(-3.0)
				tale.tide.set("level", -3.0)
				_file_in()
				smile.create_tween().tween_property(smile, "light_energy", 3.2, 3.4).set_trans(Tween.TRANS_SINE)
				tale._after(2.6, func() -> void: SceneSound.play(ranch, &"acres_tune", -9.0, 0.72))},
	]
	var knot := choice() == &"knot"
	shots.append_array(_face(0.7, 2.4, 4.4, func() -> void:
		_back_to_shore()
		her.express(&"happy" if not knot else &"worried", 0.0)
		tale._after(0.5, func() -> void: _say("same", "They all go the same way." if not knot else "They all went the same way."))
		tale._after(2.6, func() -> void: her.express(&"oh" if not knot else &"determined", 0.4)), {}))
	shots.append(
		# But for one.
		{"from": beach.call("place", Vector3(10.0, 1.7, 25.0)), "to": beach.call("place", Vector3(9.0, 1.9, 20.0)), "look_node": _moon, "look_height": 0.3, "time": 6.4, "fov": 46.0,
			"call": func() -> void:
				if not _here:
					_back_to_shore()
				_up_the_river()
				if _here:
					her.face(beach.call("place", Vector3(1.0, 0, 4.0)))
				tale._after(1.6, func() -> void: _say("wrong", "That's the wrong way."))})
	shots.append_array(_face(-0.65, 2.4, 4.6, func() -> void:
		her.express(&"happy", 0.2)
		tale._after(0.4, func() -> void: _say("crowds", "She never did like crowds."))
		tale._after(2.4, func() -> void: her.express(&"laugh", 0.2)), {}))
	await tale._scene(shots)
	_back_to_shore()
	if is_instance_valid(_moon):
		_moon.visible = false
	for l in _lights:
		l.gone = true
	for b in boats:
		(b.n as Node3D).visible = false
		(b.sand as Node3D).visible = false
	smile.light_energy = 0.0
	tale.tide.set("hold", NAN)
	tale.tide.call("let_run")
	tale.tide.set("gentle", false)
	tale.rows_left(rows_kept(tale.ROW_N.y, _here and not knot, true, false, 0))
	if _here:
		tale._her_at(at, you)
		her.express(&"happy", 0.4)
	state = FREE
	kind = &""


## (The next picture is of them a good way out.)
func _spread() -> void:
	for i in _lights.size():
		var r := float(i) / _lights.size()
		_lights[i].at = Vector3(-5.0 + (5.0 + 16.0 * r) * sin(i * 2.4), 0.0, 33.0 + 44.0 * r)
		_lights[i].v = Vector3(0.1 * sin(i), 0, 1.4)
	for b in boats:
		b.at = Vector2((b.at as Vector2).x * 0.7, 70.0 + 5.0 * sin((b.at as Vector2).x))
	if _moon != null:
		_moon.visible = false


## One behind the other, in at the smile, and each is out as it goes in.
func _file_in() -> void:
	var pipe: Vector2 = tale.beach.get("PIPE")
	for i in _lights.size():
		_lights[i].v = Vector3.ZERO
		var k := i * 0.017
		var tw := _cue()
		var side := 1.4 * sin(i * 1.9)
		var go := func(u: float) -> void:
			var s := u - k
			var z := lerpf(pipe.y - 34.0, pipe.y + 1.6, s)
			_lights[i].at = Vector3(pipe.x + side + 6.0 * sin(i * 0.7) * smoothstep(0.75, 0.0, s) - 5.0 * smoothstep(0.6, 0.0, s), 0.0, z)
			_lights[i].gone = z > pipe.y + 0.9
		tw.tween_method(go, 0.42, 1.95, 14.0)
	for b in boats:
		(b.n as Node3D).visible = false


func _back_to_shore() -> void:
	for l in _lights:
		l.gone = true
	_hold_at(MID + SWELL)
	tale.tide.set("level", MID + SWELL)
	tale._leak(0.0)


## Hers: against the stream, up the middle of it, and under the hill.
func _up_the_river() -> void:
	if not is_instance_valid(_moon):
		return
	_moon.visible = true
	_moon.scale = Vector3.ONE * 1.5
	_glow(_moon, 1.5, 7.0)
	var go := func(z: float) -> void:
		if not is_instance_valid(_moon):
			return
		var y := lerpf(float(tale.beach.get("RIVER")), -0.70, smoothstep(0.0, 36.0, z)) - smoothstep(36.0, 47.0, z) * 0.8
		_moon.position = Vector3(float(tale.beach.call("stream", z)) + 0.35 * sin(z * 0.5), maxf(y, float(tale.tide.get("level"))) - 0.03 + 0.03 * sin(_t * 2.2), z)
		_moon.rotation = Vector3(0.05 * sin(_t * 2.6), 0.3 * sin(z * 0.4), 0.05 * sin(_t * 2.1))
	_moon.create_tween().tween_method(go, 37.0, 2.0, 11.0)


# --- an answer -------------------------------------------------------------------------------------------

var _gull: Node3D
var _bottle: Node3D
var _tower: Array[Node3D] = []
## The hats on your back.
var _stack: Array[Node3D] = []
var hats_on := 0
var _stop := 0
var _hop := 0.0
var _down := false
var _slip_said := false
var _cry := 3.0
var _tip := false


func _bottle_comes() -> void:
	state = WAIT
	_stop = 0
	_down = false
	_tip = false
	_slip_said = false
	_bring_her(Vector2(-9.8, 22.4), Vector2(-5.0, 60.0))
	_bottle = GameProps.make(&"bch_bottle")
	_set.add_child(_bottle)
	_bottle.scale = Vector3.ONE * 1.5
	# (The ranch's glass is so clear that on bright sand there is no bottle.)
	var green := GameProps.glass().duplicate() as StandardMaterial3D
	green.albedo_color = Color(0.36, 0.74, 0.68, 0.5)
	for mi: MeshInstance3D in _bottle.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			if mi.get_active_material(i) == GameProps.glass():
				mi.set_surface_override_material(i, green)
	_bottle_in_foam()
	var s := STOPS[0]
	_stand_gull(s)
	_gull.call("start", tale.beach.call("place", Vector3(s.x + 16.0, 8.0, s.y + 26.0)), 0.0)
	_gull.call("wheel", tale.beach.call("place", Vector3(s.x + 4.0, 7.0, s.y + 16.0)), 8.0, 6.0)


func _stand_gull(at: Vector2) -> void:
	_gull = GullScript.new()
	_set.add_child(_gull)
	_gull.call("setup", tale._surface, tale._snd, 2.3)
	_gull.call("start", tale._w(at), 0.4)
	_tower = [tale._hat(_gull.call("head"), tale.HATS[0], Vector3(0, 0.196, -0.055), 0.27)]


func _hat_of(i: int) -> Node3D:
	var h := GameProps.make(&"bch_hat")
	_set.add_child(h)
	GameProps.tint(h, tale.HATS[i % 4])
	return h


## On the top of the others.
func _one_more(h: Node3D) -> void:
	h.reparent(_tower[_tower.size() - 1], false)
	h.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0.27, 0))
	_tower.append(h)


func _bottle_in_foam() -> void:
	var s := STOPS[0]
	_bottle.position = Vector3(s.x - 0.1, _h(s.x, s.y) + 0.19, s.y)
	_bottle.rotation = Vector3(0, 1.3, 0)


func _gull_at() -> Vector2:
	var l: Vector3 = tale.beach.call("local", _gull.global_position)
	return Vector2(l.x, l.z)


func _it_has_it() -> void:
	state = BUSY
	var her: StageActor = tale.her
	var s := STOPS[0]
	var b: Vector3 = tale._w(s, 0.3)
	var shots: Array = [
		{"from": tale._w(s + Vector2(2.2, -2.6), 1.0), "to": tale._w(s + Vector2(1.9, -2.2), 0.9), "look": b, "time": 3.0, "fov": 38.0,
			"call": func() -> void:
				_gull.call("start", tale.beach.call("place", Vector3(s.x - 6.0, 3.4, s.y + 7.0)), 0.0)
				_gull.call("land", tale._w(s + Vector2(0.0, 0.42)))
				_bottle.rotation.x = 0.0
				_bottle.create_tween().tween_property(_bottle, "rotation:y", 1.7, 1.4).set_trans(Tween.TRANS_SINE)},
		# Its.
		{"from": tale._w(s + Vector2(1.0, -2.3), 0.75), "look": tale._w(s + Vector2(0.0, 0.3), 0.75), "time": 3.0, "fov": 40.0,
			"call": func() -> void:
				_perch_now()
				_gull.set("look", tale._w(s + Vector2(1.0, -2.3), 0.8))
				tale._after(0.8, func() -> void: _gull.call("call_out", "gull_5", 2.0))},
	]
	shots.append_array(_face(0.7, 2.5, 3.2, func() -> void:
		her.face(b)
		her.express(&"oh", 0.1)
		tale._after(0.4, func() -> void: _say("letter", "Is that a letter?")), {}))
	shots.append(
		{"from": tale._w(PILE + Vector2(2.9, 3.0), 1.5), "to": tale._w(PILE + Vector2(2.5, 2.6), 1.3), "look": tale._w(PILE + Vector2(0.0, 0.1), 0.25), "time": 3.4, "fov": 42.0,
			"call": func() -> void:
				_gull.call("call_out", "gull_2", 0.0)
				tale._after(0.4, func() -> void: _say("likes_hats", "It only ever wants hats."))})
	await tale._scene(shots)
	_perch_now()
	_gull.set("look", Vector3.INF)
	state = TRADE
	_toast("Trade the gull for it: hats, by her camp")


## Skipped or not, there it stands, with a foot on it.
func _perch_now() -> void:
	if not bool(_gull.call("is_down")):
		_gull.global_position = tale._w(STOPS[_stop] + Vector2(0.0, 0.42))
		_gull.set("state", GullScript.STAND)
		_gull.set("vel", Vector3.ZERO)
	if _bottle.get_parent() != _gull:
		_hold_bottle()


func _hold_bottle() -> void:
	_bottle.reparent(_gull, false)
	_bottle.position = Vector3(0.0, 0.19, -0.40)
	_bottle.rotation = Vector3(0, PI * 0.5, 0)


## A hat stays when the pile stands upright, near enough.
static func straight(lean: float, most: float) -> bool:
	return absf(lean) <= maxf(most * 0.42, 0.06)


static func most_lean(n: int) -> float:
	return 0.05 + 0.13 * n


func lean_now() -> float:
	return most_lean(hats_on) * sin(_t * (2.5 + 0.35 * hats_on))


func _mind_gull(delta: float) -> void:
	if _tip or not is_instance_valid(_gull):
		return
	_gull.set("ears", player.global_position)
	_gull.call("step", delta)
	var down: bool = _gull.call("is_down")
	# A tower of them, each on the last, that sways the more the higher it is.
	var lean := lean_now() if down else 0.4 * lean_now()
	for i in _tower.size():
		_tower[i].rotation.z = lerpf(_tower[i].rotation.z, lean / _tower.size() + (0.15 if hats_on == 0 else 0.0), 1.0 - exp(-14.0 * delta))
	for i in _stack.size():
		var vis := player.get_node_or_null(^"Visuals") as Node3D
		var b := (vis if vis != null else player as Node3D).global_basis.orthonormalized()
		var to := (vis if vis != null else player as Node3D).global_position + Vector3(0, 1.22 + 0.17 * i, 0) + b.z * 0.34
		_stack[i].global_position = _stack[i].global_position.lerp(to, 1.0 - exp(-(22.0 - 3.0 * i) * delta))
		_stack[i].global_basis = b.scaled(Vector3.ONE)


func _trade(delta: float, q: Vector2) -> void:
	var s := STOPS[_stop]
	var down: bool = _gull.call("is_down")
	var g := _gull_at()
	if not down:
		_hop -= delta
		if int(_gull.get("state")) == GullScript.FLY:
			if g.distance_to(s) < 7.5 and _hop <= 0.0:
				_gull.call("land", tale._w(s))
			else:
				# (The heavier, the lower.)
				_gull.call("go", tale._w(s, 4.6 - 1.0 * hats_on), 6.4 - 0.6 * hats_on)
		return
	_gull.set("look", player.global_position)
	_cry -= delta
	if _cry <= 0.0:
		_cry = randf_range(5.0, 9.0)
		_gull.call("call_out", ["gull_1", "gull_2", "gull_5"][randi() % 3], 0.0)
	# With nothing to give, it is off to the next place.
	if _stack.is_empty() and g.distance_to(q) < 4.2:
		_fly_on()
		if not _slip_said:
			_slip_said = true
			_toast("It wants a hat first: the heap by her camp")


func _fly_on() -> void:
	_stop = (_stop + 1) % STOPS.size()
	_hop = 0.9
	_gull.call("call_out", "gull_4", 0.0)
	_gull.call("up")


func _take_hats() -> void:
	var need := HATS - hats_on
	for i in need:
		var h := _hat_of(i + 1)
		h.global_position = tale._w(PILE, 0.3 + 0.2 * i)
		_stack.append(h)
	for i in (tale.hats as Array).size():
		(tale.hats[i] as Node3D).visible = i >= need
	tale._snd("pull", tale._w(PILE), 0.0)
	_toast("Set them on it when the pile stands straight")


## Straight, and it stays; crooked, and it is on the sand, and then on your back again.
func _put_on() -> void:
	var lean := lean_now()
	var h: Node3D = _stack.pop_back()
	var on := _tower[_tower.size() - 1]
	var g := _gull.global_position
	if hats_on > 0 and not straight(lean, most_lean(hats_on)):
		tale._snd("snip", g, 2.0)
		var way := signf(lean) * _gull.global_basis.x.normalized()
		var from := on.global_position + Vector3(0, 0.3, 0)
		var to := g - way * 1.3
		var tw := h.create_tween()
		tw.tween_method(func(k: float) -> void:
			h.global_position = from.lerp(to, k) + Vector3(0, sin(PI * k) * 0.35, 0)
			h.rotation.z = k * 5.0, 0.0, 1.0, 0.55).set_ease(Tween.EASE_IN)
		tw.tween_interval(0.35)
		tw.tween_callback(func() -> void: _stack.append(h))
		_gull.call("call_out", "gull_5", 0.0)
		return
	hats_on += 1
	_one_more(h)
	h.scale = Vector3.ONE * 0.6
	h.create_tween().tween_property(h, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tale._snd("tag", g, 2.0)
	_gull.call("call_out", "gull_1", 0.0)
	if hats_on < HATS:
		_after_a_bit(0.7, _fly_on)
	else:
		state = BUSY
		_after_a_bit(0.6, _over_it_goes)


func _after_a_bit(secs: float, f: Callable) -> void:
	var tw := _set.create_tween()
	tw.tween_interval(secs)
	tw.tween_callback(f)


## One too many. It thinks about it; and it is on its beak in the sand, asleep, and very happy.
func _over_it_goes() -> void:
	tale.set_flag(ANSWER)
	tale.set_v("beach_after_day", _day)
	var her: StageActor = tale.her
	var g := _gull.global_position
	var at := _gull_at()
	# On this side of it: up the beach, where it is dry.
	var hers := at + Vector2(-2.9, -2.0)
	var you := at + Vector2(1.9, -1.9)
	var page_at := at + Vector2(-1.25, -2.75)
	var bot := at + Vector2(0.35, -1.35)
	var page := _page()
	page.visible = false
	var who: StringName = choice()
	var e: Vector2 = tale.place_of(tale.EMPTY)
	var shots: Array = [
		{"from": tale._w(at + Vector2(-0.2, -4.3), 1.2), "to": tale._w(at + Vector2(-0.2, -4.0), 1.1), "look": g + Vector3(0, 0.75, 0), "look_to": g + Vector3(0, 0.4, 0), "time": 4.4, "fov": 42.0,
			"call": func() -> void:
				_gull.set("look", tale._w(at + Vector2(-1.0, -6.0)))
				tale._after(1.3, func() -> void: _tip_over())
				ranch.call("_place_player", tale._w(you, 0.05), tale.beach.call("yaw_to", you, at))
				if _here:
					tale._her_at(hers + Vector2(-3.0, -1.5), at)
					tale._after(1.9, func() -> void: tale._send(hers, bot, 2.6))},
		# The page. It is not long.
		{"from": tale._w(page_at + Vector2(0.0, -0.85), 1.95), "to": tale._w(page_at + Vector2(0.0, -0.7), 1.7), "look": tale._w(page_at, 0.17), "time": 5.0, "fov": 40.0,
			"call": func() -> void:
				_put_tip()
				if _here:
					tale._her_at(hers, page_at)
				tale._snd("pull", tale._w(bot), 4.0)
				page.visible = true
				page.position = Vector3(page_at.x, _h(page_at.x, page_at.y) + 0.17, page_at.y)
				_bottle.position = Vector3(bot.x, _h(bot.x, bot.y) + 0.19, bot.y)
				for part: String in ["Cork", "Letter"]:
					(_bottle.find_child(part, true, false) as Node3D).visible = false},
	]
	shots.append_array(_face(0.65, 2.3, 4.2, func() -> void:
		her.express(&"oh", 0.0)
		tale._after(0.5, func() -> void: _say("hoofwriting", "That's her hoofwriting."))
		tale._after(2.6, func() -> void: her.express(&"happy", 0.4)), {}))
	if not _here:
		shots.append(_lay_by_her_name(page))
	elif who == &"laid":
		shots.append_array([
			# She takes the card up again, and rubs out the name.
			{"from": tale._w(e + Vector2(0.6, -2.0), 1.9), "to": tale._w(e + Vector2(0.4, -1.7), 1.7), "look": tale._w(e + Vector2(0.1, 0.5), 0.3), "time": 4.0, "fov": 44.0,
				"call": func() -> void:
					tale._her_at(e + Vector2(0.15, 1.75), e)
					ranch.call("_place_player", tale._w(e + Vector2(2.3, 0.5), 0.05), tale.beach.call("yaw_to", e + Vector2(2.3, 0.5), e))
					tale._after(1.4, _card_up)},
			{"from": tale._w(tale.MOON_NAME + Vector2(4.0, -4.2), 2.2), "to": tale._w(tale.MOON_NAME + Vector2(2.6, -4.0), 2.2), "look": tale._w(tale.MOON_NAME, 0.1), "time": 4.4, "fov": 46.0,
				"call": func() -> void:
					var nm: Vector2 = tale.MOON_NAME
					tale._her_at(nm + Vector2(-3.3, -0.7), nm + Vector2(0.0, 0.2))
					tale._send(nm + Vector2(2.6, -0.9), nm, 1.7)
					for i in 4:
						tale._after(0.3 + 0.7 * i, func() -> void: tale._snd("write", tale._w(nm), 4.0))
					if tale._moon_name != null:
						(tale._moon_name as Node3D).create_tween().tween_property(tale._moon_name, "modulate:a", 0.0, 3.4)},
		])
		shots.append_array(_face(-0.6, 2.4, 4.4, func() -> void:
			her.express(&"happy", 0.2)
			tale._after(0.4, func() -> void: _say("empty", "That place can stay empty.")), {}))
	elif who == &"sea":
		shots.append_array(_face(-0.6, 2.4, 5.2, func() -> void:
			her.express(&"laugh", 0.1)
			tale._after(0.2, func() -> void: _say("see", "See? Still having fun."))
			tale._after(2.3, func() -> void: her.express(&"happy", 0.4))
			tale._after(2.6, func() -> void: _say("later", "I'll write back tomorrow.")), {}))
	else:
		shots.append_array(_face(-0.6, 2.4, 5.4, func() -> void:
			her.express(&"laugh", 0.1)
			tale._after(0.2, func() -> void: _say("knew", "Canterlot! I knew it!"))
			tale._after(2.4, func() -> void: her.express(&"determined", 0.3))
			tale._after(2.6, func() -> void: _say("already", "And I'm already packed.")), {}))
	await tale._scene(shots)
	_put_tip()
	if who == &"laid" and _here:
		_card_up()
		if tale._moon_name != null:
			(tale._moon_name as Node3D).visible = false
	page.visible = true
	if _here:
		# She has it with her.
		page.visible = false
		her.express(&"happy", 0.4)
	kind = &""
	state = FREE


## Her card, out of the place that was kept for it.
func _card_up() -> void:
	var card: Node3D = tale._moon_down
	if card == null or not is_instance_valid(card):
		return
	tale._moon_down = null
	tale._snd("tag", card.global_position, 2.0)
	var tw := card.create_tween()
	tw.tween_property(card, "position", card.position + Vector3(0.1, 0.9, 0.9), 0.6).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(card, "scale", card.scale * 0.8, 0.6)
	tw.tween_callback(card.queue_free)


## If you have sent her, there is a card with her name, in a row that is still there when the answer comes. (The cards
## are laid once; you may have sent her since.)
func _her_card() -> void:
	var hers := _her_name()
	var here := (tale._card_names as Array).filter(func(l: Dictionary) -> bool: return int(l.row) == tale.EMPTY.y)
	if here.is_empty() or here.any(func(l: Dictionary) -> bool: return l.name == hers):
		return
	var to: Dictionary = here[here.size() - 1]
	for l: Dictionary in tale._card_names:
		if l.name == hers:
			tale.card_name(l, to.name)
	tale.card_name(to, hers)


## Nopony is there to read it. You leave it by the card that has her name.
func _lay_by_her_name(page: Node3D) -> Dictionary:
	var hers := _her_name()
	var by: Vector2 = tale.place_of(Vector2i(0, 2))
	for l: Dictionary in tale._card_names:
		if l.name == hers:
			by = l.at
	return {"from": tale._w(by + Vector2(1.7, -2.6), 1.7), "to": tale._w(by + Vector2(1.1, -2.0), 1.4), "look": tale._w(by + Vector2(0.3, -0.2), 0.05), "time": 6.0, "fov": 38.0,
		"call": func() -> void:
			var p := by + Vector2(0.66, 0.0)
			page.position = Vector3(p.x, _h(p.x, p.y) + 0.17, p.y)
			var you := by + Vector2(-0.4, -2.6)
			ranch.call("_place_player", tale._w(you, 0.05), tale.beach.call("yaw_to", you, by))
			tale._snd("tag", tale._w(by), 0.0)}


func _tip_over() -> void:
	if _tip:
		return
	_tip = true
	var g := _gull
	var tw := g.create_tween()
	tw.tween_property(g, "rotation:x", 0.16, 0.5).set_trans(Tween.TRANS_SINE)
	tw.tween_property(g, "rotation:x", -1.12, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		tale._snd("slump", g.global_position, 4.0)
		tale._sand_up(g.global_position + Vector3(0, 0.2, 0), 10))
	tw.tween_property(g, "rotation:x", -1.02, 0.25)
	# It lets go of it.
	var b := _bottle
	b.reparent(_set)
	var a := _gull_at()
	var to := a + Vector2(0.35, -1.35)
	var end := Vector3(to.x, _h(to.x, to.y) + 0.19, to.y)
	var tb := b.create_tween()
	tb.tween_interval(0.7)
	tb.tween_property(b, "position", end, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _put_tip() -> void:
	if not _tip:
		_tip = true
		_bottle.reparent(_set)
	_gull.rotation.x = -1.02


func _page() -> Node3D:
	var n := GameProps.make(&"bch_answer")
	_set.add_child(n)
	# Lying on the sand, for somepony who looks out to sea.
	n.basis = Basis(Vector3(-1, 0, 0), Vector3(0, 0.24, 0.97).normalized(), Vector3(0, 0.97, -0.24).normalized()).scaled(Vector3.ONE * 1.9)
	for l: Array in [["Reading.", 0.050, 0.07, Color(0.20, 0.13, 0.36)], ["Do not visit.", 0.035, -0.04, Color(0.20, 0.13, 0.36)], ["CANTERLOT LIBRARY", 0.0175, -0.20, Color(0.42, 0.22, 0.60)]]:
		var t := Label3D.new()
		t.text = l[0]
		t.font = tale.MenuStyleScript.sign_font()
		t.font_size = 96
		t.pixel_size = float(l[1]) / 60.0
		t.outline_size = 0
		t.modulate = l[3]
		t.shaded = false
		t.double_sided = false
		n.add_child(t)
		# (The page bows up in the middle; down at the stamp it lies flat.)
		t.position = Vector3(0.0, float(l[2]), 0.075 if float(l[2]) > -0.1 else 0.045)
	return n
