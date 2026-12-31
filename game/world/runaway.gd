extends Node3D
## THE RUNAWAY (docs/REVEAL.md, the Steward's route): some of them know.
##
## You have sent three or more, it is night, and a gate that was shut is not. One of yours is out. The
## valley is gray and she is not: she leaves her own color on the grass where she steps, and that is how
## you find her. She hides behind bushes and keeps the bush between you. She hears a run a long way off, a
## walk less far, a creep hardly at all; now and then she looks out, and then you had better stand still.
## She knows your tricks, you caught her with them: she throws her voice, and she doubles back on her
## own tracks. After three bushes she is at the end of the valley, and sits down.
##   E       sends her up, for a good deal more than usual
##   walk away, and she is gone; and a little of the color comes back. Nothing says so.
## Morning finds her gone too.
##
## In the story: var run_day (the last night of it), var ran_free (who got away).

const Worn := preload("res://world/worn_tag.gd")
const StockScript := preload("res://systems/stock_palette.gd")
const GameProps := preload("res://world/game_props.gd")
const GroundCue := preload("res://world/ground_cue.gd")
const BarkScript := preload("res://ui/bark.gd")
const Shift := preload("res://world/last_shift.gd")
const Layout := preload("res://world/rnl_layout.gd")
const WadeScript := preload("res://world/wade.gd")

const SENT := 3
const EVERY := 2
const DAY := "run_day"
const FREE := "ran_free"
const PAY := 1200
## How near she lets you come: at a run, at a walk, creeping.
const HEARS: Array[float] = [13.0, 7.0, 1.7]
const SEES := 14.0
const REACH := 2.3
const LETS_GO := 12.0
const BUSHES := 4
const FLED := 9.5
const AROUND := 1.15
## A look out: how long between, how long it lasts, and how long you have to stop.
const LOOKS_EVERY := 4.2
const LOOKS := 1.7
const GRACE := 0.45
const BEGS: Array[String] = ["I'll be good.", "You picked me. Remember?", "I won't tell anypony.", "But I like it here."]

enum { OFF, HIDES, RUNS, SITS, BUSY }

var ranch: Node3D
var player: CharacterBody3D
var state := OFF
var stage := 0
var uid: StringName = &""
var id: StringName = &""
var her: StageActor
var _pen: Node
var _places: Array[Vector3] = []
var _bushes: Array = []
var _bush := 0
var _t := 0.0
var _seen := 0.0
var _set: Node3D
var _coat := Color.WHITE
var _lead: Marker3D
var _no_way := -1


func setup(ranch_: Node3D, player_: CharacterBody3D) -> void:
	name = "Runaway"
	ranch = ranch_
	player = player_


func _story() -> Object:
	return ranch.call("get_story")


func _var(k: String, d: Variant) -> Variant:
	return _story().call("get_var", k, d)


## How far off she hears you.
static func hears(speed: float, creeping: bool) -> float:
	if speed < 0.25:
		return 0.0
	return HEARS[2] if creeping else HEARS[1] if speed < 6.2 else HEARS[0]


static func tonight(sent: int, day: int, last: int) -> bool:
	return sent >= SENT and day - last >= EVERY


## Somepony with a name, in a pen: [pen, instance], or [].
func _whom() -> Array:
	for s: Node3D in ranch.call("_plot_slots"):
		var pen := s.call("get_built") as Pen
		if pen == null:
			continue
		for inst: PonyInstance in pen.ponies():
			if not inst.is_stock() and pen.body_for(inst.uid) != null and not bool(ranch.call("is_racing", inst.uid)):
				return [pen, inst]
	return []


func _due(day: int) -> bool:
	return _story() != null and _no_way != day and str(_var("reveal_route", "")) == "steward" and tonight(int(_var("gray_sent", 0)), day, int(_var(DAY, -9)))


## (ranch.gd night_caller: the bed.)
func calls_tonight(day: int) -> bool:
	var w := _whom() if state == OFF and _due(day) else []
	return not w.is_empty() and not _route((w[0] as Node3D).global_position).is_empty()


## She is out there, or was tonight: the bear does not come as well (ursa_night.gd _mine).
func has_the_night(day: int) -> bool:
	return state != OFF or _story() != null and int(_var(DAY, -9)) == day


func tick(phase: int, day: int) -> void:
	if state != OFF:
		if phase != 3 and state != BUSY:
			_gone()
		return
	if phase != 3 or not _due(day) or not bool(ranch.call("scene_free")):
		return
	var w := _whom()
	if not w.is_empty() and _out(w[0], w[1]):
		_night = day


var _night := -9


## The sheet came off Spike's plan (heist_board.gd): she may come home.
func leave_off() -> void:
	if state in [HIDES, RUNS, SITS]:
		_clean()


func lead() -> Node3D:
	return _lead if state == HIDES and stage == 0 else null


# --- the way she goes ------------------------------------------------------------------------------

func _room(c: Vector3) -> bool:
	if WadeScript.wet_at(c.x, c.z) or not Layout.BOUNDS.grow(-8.0).has_point(Vector2(c.x, c.z)):
		return false
	for r: Vector2 in Layout.REGION_CENTRES.values():
		if r.distance_to(Vector2(c.x, c.z)) < 36.0:
			return false
	var q := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.8
	q.shape = ball
	for i in BUSHES + 1:
		var p := _g(c + (_bush_at(i) if i < BUSHES else Vector3.ZERO))
		if absf(p.y - _g(c).y) > 1.2:
			return false
		q.transform = Transform3D(Basis.IDENTITY, p + Vector3(0, 1.1, 0))
		if not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
			return false
	return true


static func _bush_at(i: int) -> Vector3:
	var a := TAU * i / BUSHES + 0.5
	return Vector3(cos(a) * 4.2, 0, sin(a) * 3.4)


func _g(p: Vector3) -> Vector3:
	return ranch.call("_ground_point", p)


## Four places, each farther from home than the last.
func _route(from: Vector3) -> Array[Vector3]:
	var got: Array[Vector3] = []
	var at := from
	for k in 4:
		var best := Vector3.INF
		var most := -INF
		for i in 24:
			for r: float in [24.0, 30.0]:
				var a := TAU * i / 24.0
				var p := _g(at + Vector3(cos(a) * r, 0, sin(a) * r))
				var far := p.distance_to(from) - 2.0 * maxf(0.0, absf(p.y - at.y) - 2.0) + 3.0 * sin(i * 2.4 + k)
				if far > most and _room(p):
					most = far
					best = p
		if best == Vector3.INF:
			break
		got.append(best)
		at = best
	return got


# --- out she goes ---------------------------------------------------------------------------------------

## False when there is nowhere for her to run to: it is not her night after all, and tomorrow she tries again.
func _out(pen: Node, inst: PonyInstance) -> bool:
	_pen = pen
	uid = inst.uid
	id = inst.data_id
	var body: Node3D = pen.call("body_for", uid)
	var from := body.global_position
	_places = _route((pen as Node3D).global_position)
	if _places.is_empty():
		_no_way = int((ranch.get("_world") as Object).call("cycle_index"))
		return false
	StageActor.put_away(body)
	_coat = Shift.coat_of(id)
	_set = Node3D.new()
	add_child(_set)
	_lead = Marker3D.new()
	_set.add_child(_lead)
	for p in _places:
		var row: Array[Node3D] = []
		for i in BUSHES:
			var b := GameProps.make(&"wild_bush")
			_set.add_child(b)
			b.global_position = _g(p + _bush_at(i))
			b.rotation.y = i * 1.7
			b.scale = Vector3.ONE * 1.35
			row.append(b)
		_bushes.append(row)
	her = StageActor.spawn(_set, id, from)
	her.express(&"worried", 0.0)
	stage = 0
	_lead.global_position = _places[0]
	ranch.call("_toast", "A gate is open. %s is not in." % inst.display_name())
	SceneSound.play(ranch, &"pop_up", -10.0, 0.7)
	_to_bush(from, 0, true)
	return true


## Her color on the grass, a hoof at a time.
func _print_at(p: Vector3, way: Vector3) -> void:
	var d := Decal.new()
	d.texture_albedo = GroundCue.picture(&"hoof")
	d.texture_emission = d.texture_albedo
	d.emission_energy = 0.5
	d.modulate = _coat
	d.size = Vector3(0.62, 1.6, 0.62)
	d.cull_mask = 1
	_set.add_child(d)
	d.global_position = p
	d.rotation.y = atan2(-way.x, -way.z)


func _tracks(from: Vector3, to: Vector3, secs := 0.0) -> void:
	var n := int(from.distance_to(to) / 2.1)
	var way := (to - from).normalized()
	for i in n:
		var side := way.cross(Vector3.UP) * (0.22 if i % 2 == 0 else -0.22)
		var p := _g(from.lerp(to, float(i) / n) + side)
		if secs <= 0.0:
			_print_at(p, way)
		else:
			get_tree().create_timer(secs * i / n, false).timeout.connect(func() -> void:
				if state != OFF and is_instance_valid(_set):
					_print_at(p, way))


## You are after her: nothing else begins meanwhile (ranch.gd mid_story()).
const AFTER_HER := 45.0
func chased() -> bool:
	return state != OFF and is_instance_valid(her) and _flat(her.global_position) < AFTER_HER


## Off to the next place, or the first.
func _to_bush(from: Vector3, k: int, first := false) -> void:
	state = RUNS
	stage = k
	_bush = (k * 2 + 1) % BUSHES
	var bush := (_bushes[k][_bush] as Node3D).global_position
	var to := _g(bush + (bush - player.global_position).normalized() * 1.2 * Vector3(1, 0, 1))
	var secs := from.distance_to(to) / FLED
	her.visible = true
	her.clip(&"gallop")
	her.express(&"oh", 0.1)
	her.face(to)
	# (She was away before you noticed: the tracks are there, she is not.)
	_tracks(from, to, 0.0 if first else secs)
	if k == 2:
		# Doubled back on herself: the prints go on to the next place as well.
		_tracks(to, _places[mini(3, _places.size() - 1)] + Vector3(2, 0, 2))
	var tw := her.create_tween()
	var n := 14
	for i in range(1, n + 1):
		tw.tween_property(her, "global_position", _g(from.lerp(to, float(i) / n)), 0.01 if first else secs / n)
	tw.tween_callback(func() -> void:
		her.clip(&"idle")
		her.express(&"worried", 0.2)
		_t = 0.0
		_seen = 0.0
		state = SITS if k >= _places.size() - 1 else HIDES
		if state == SITS:
			her.clip(&"sit")
			her.express(&"sad", 0.3)
		elif k == 1:
			_throw_voice())


## "Over here!" It is not.
func _throw_voice() -> void:
	get_tree().create_timer(2.2, false).timeout.connect(func() -> void:
		if state != HIDES or stage != 1:
			return
		var other := _bushes[1][(_bush + 2) % BUSHES] as Node3D
		var m := Marker3D.new()
		_set.add_child(m)
		var off := (other.global_position - _places[1]).normalized() * 11.0
		m.global_position = _g(_places[1] + off)
		BarkScript.pop(m, "Over here!", 2.6, id))


func _flat(p: Vector3) -> float:
	return Vector2(p.x - player.global_position.x, p.z - player.global_position.z).length()


func _physics_process(delta: float) -> void:
	if state == SITS:
		if _flat(her.global_position) < 6.0 and _seen == 0.0:
			_seen = 1.0
			her.face(player.global_position)
			BarkScript.pop(her, BEGS[absi(hash(id)) % BEGS.size()], 3.2, id)
		elif _seen > 0.0 and _flat(her.global_position) > LETS_GO:
			_gone()
		return
	# (She minds a film and a menu, not the quiet ranch.gd leaves after one: for those 20 s she stood there, deaf and blind.)
	if state != HIDES or Cinematic.is_playing() or not bool(ranch.call("_no_other_menu_open")):
		return
	_t += delta
	var into := fposmod(_t, LOOKS_EVERY + LOOKS)
	var looks := into > LOOKS_EVERY
	var bush := (_bushes[stage][_bush] as Node3D).global_position
	var away := ((bush - player.global_position) * Vector3(1, 0, 1)).normalized()
	var to := bush + away * 1.2
	if looks:
		to += away.cross(Vector3.UP) * 1.25
		her.face(player.global_position)
	her.global_position = _g(her.global_position.move_toward(Vector3(to.x, her.global_position.y, to.z), (2.6 if looks else AROUND) * delta))
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	var d := _flat(her.global_position)
	var knows := d < hears(speed, bool(player.call("is_sneaking")))
	if looks and into - LOOKS_EVERY > GRACE and d < SEES and speed > 0.3:
		knows = true
	if knows:
		SceneSound.play(ranch, &"whoosh_by", -10.0)
		_to_bush(her.global_position, stage + 1)


# --- got her --------------------------------------------------------------------------------------------

func offer(_p: Vector3) -> String:
	if her == null or not state in [HIDES, SITS] or _flat(her.global_position) > REACH:
		return ""
	return "got you" if state == HIDES else "send her up"


func use() -> bool:
	match offer(player.global_position):
		"got you":
			state = SITS
			_seen = 0.0
			her.clip(&"sit")
			her.express(&"sad", 0.1)
			SceneSound.play(ranch, &"head_shake", -6.0)
			return true
		"send her up":
			_send()
			return true
	return false


func _send() -> void:
	state = BUSY
	# You put it over her ears, and she lets you.
	her.clip(&"idle")
	Worn.put_on(her).call("fly_on", player.global_position + Vector3(0, 1.0, 0), 1.0, func() -> void: SceneSound.play(ranch, &"bonk", -12.0, 1.4))
	await get_tree().create_timer(1.35, false).timeout
	if not is_instance_valid(her):
		return
	her.clip(&"walk")
	var house := (ranch.get_node(^"Buildings/Depot") as Node3D).global_position
	var way := ((house - her.global_position) * Vector3(1, 0, 1)).normalized()
	her.face(her.global_position + way * 4.0)
	var tw := her.create_tween()
	var from := her.global_position
	for i in range(1, 9):
		tw.tween_property(her, "global_position", _g(from + way * 1.1 * i), 0.55)
	await tw.finished
	var r: Dictionary = ranch.call("deliver_pony", uid)
	if bool(r.get("ok", false)):
		(ranch.get("_economy") as Object).call("grant", PAY)
	_clean()


## Let go, or too late. She does not look back.
func _gone() -> void:
	state = BUSY
	if is_instance_valid(_pen) and bool(_pen.call("has_pony", uid)):
		var body: Node3D = _pen.call("release_body", uid, ranch)
		if body != null:
			body.queue_free()
		(ranch.get("_game_state") as Object).call("remove_pony", uid)
	var free: Array = (_var(FREE, []) as Array).duplicate()
	free.append(String(id))
	_story().call("set_var", FREE, free)
	_story().call("set_var", "gray_sent", maxi(0, int(_var("gray_sent", 0)) - 1))
	_clean()


func _clean() -> void:
	state = OFF
	# (Only now it has been: left in the middle of it and come back to, she is out again.)
	_story().call("set_var", DAY, _night)
	if is_instance_valid(_pen) and bool(_pen.call("has_pony", uid)):
		var body: Node3D = _pen.call("body_for", uid)
		if body != null:
			StageActor.bring_back(body)
	_set.queue_free()
	_set = null
	her = null
	_bushes = []
	_places = []
