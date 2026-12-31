extends Node3D
## WHAT THE PENS MAKE AND WHAT THEY EAT, TO BE SEEN (scenes/test/chores_probe.gd, 2026-12-31). Gems were a number inside the pen: nothing lay
## anywhere, and they were in your pouch only once the Market had been opened. Food went out of the pantry in a tenth of a second with nopony
## seen to eat.
##   GEMS   lie by the gate as they are made, ten at most to look at, a shape and a color for each rarity. Walk up to them and they are yours.
##          (The Market and the chute still sweep up what you leave: nothing is worth more or less than it was.)
##   FOOD   she who eats has it before her, and it gets less. Her favorite gets a grin. If they are hungry and there is nothing, one says so.

const GameProps := preload("res://world/game_props.gd")
const ReaderScript := preload("res://systems/reader.gd")
const Bark := preload("res://ui/bark.gd")
const HudScript := preload("res://ui/hud.gd")
const SHAPES: Array[StringName] = [&"gem_round", &"gem_long", &"gem_heart", &"gem_heart"]
const MOST := 10
const PICK := 1.7
const NEAR := 30.0
const ASKS := 75.0
const MEALS := 4
const EATS := 1.9

var ranch: Node3D
var player: Node3D
## Pen (instance id) -> {pen, gems: [[node, rarity]], ask}
var _pens := {}
var _look := 0.0
var _phase := 1
var _asked := false
## Eating now: [{p, n, t, size, pen, uid, food}]; and those whose turn is next (a whole pen is fed in a tenth of a second).
var _meals: Array[Dictionary] = []
var _next: Array[Dictionary] = []
var _serve := 0.0


func setup(ranch_: Node3D, player_: Node3D) -> void:
	name = "HomeYard"
	ranch = ranch_
	player = player_
	# (Whoever wants a pony calls let_go on this group: pen.gd.)
	add_to_group(&"pen_moments")


func tick(phase: int, _day: int) -> void:
	_phase = phase


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


static func _ground(pen: Node3D, at: Vector3) -> float:
	var g: Variant = pen.get("ground_sampler")
	return float(pen.call("_ground", at.x, at.z)) if g is Callable and (g as Callable).is_valid() else pen.global_position.y


## A place on the gate's side of a pen: `x` along the fence from the gate's middle, `out` from its rail, on the ground.
static func by_gate(pen: Node3D, x: float, out: float) -> Vector3:
	var gate: Vector3 = pen.call("gate_point")
	var o := (gate - pen.global_position) * Vector3(1, 0, 1)
	o = o.normalized() if o.length() > 0.1 else Vector3.BACK
	var at := gate + Vector3(-o.z, 0, o.x) * x + o * out
	at.y = _ground(pen, at)
	return at


func heap(pen: Node3D) -> Vector3:
	return by_gate(pen, 2.95, 0.55)


func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	_eat(delta)
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.12
	var made := false
	for slot: Node in ranch.call("_plot_slots"):
		var pen := slot.call("get_built") as Node3D
		if pen == null or not pen.has_signal("fed"):
			continue
		var id := pen.get_instance_id()
		if not _pens.has(id):
			_pens[id] = {"pen": pen, "gems": [], "ask": 0.0}
			pen.connect("fed", _ate.bind(pen))
		var row: Dictionary = _pens[id]
		row.ask = maxf(0.0, float(row.ask) - 0.12)
		if _flat(pen.global_position, player.global_position) > NEAR:
			continue
		# (Read as she comes home, not when the first of them eats: the bale lay there 4 s after it was gone from the pantry.)
		if not _asked:
			_asked = true
			for food: String in ["bf_bale", "apple"]:
				ReaderScript.ask("res://assets/models/games/%s.glb" % food)
		var all := int(pen.call("gems"))
		if all > 0 and _flat(heap(pen), player.global_position) < PICK and not Cinematic.is_playing():
			_pick_up(row)
			continue
		if (row.gems as Array).size() > mini(all, MOST):
			# (Swept up by the Market or the chute.)
			for g: Array in row.gems:
				if is_instance_valid(g[0]):
					g[0].queue_free()
			row.gems = []
		if not made and (row.gems as Array).size() < mini(all, MOST):
			made = _lay(row)
		_hungry(row)
	for id: int in _pens.keys():
		if not is_instance_valid(_pens[id].pen):
			for g: Array in _pens[id].gems:
				if is_instance_valid(g[0]):
					g[0].queue_free()
			_pens.erase(id)


## One gem more on the heap; the dearest are laid first.
func _lay(row: Dictionary) -> bool:
	var pen: Node3D = row.pen
	var have := {}
	for g: Array in row.gems:
		have[g[1]] = int(have.get(g[1], 0)) + 1
	var by: Dictionary = pen.call("gems_by_rarity")
	for r: int in [3, 2, 1, 0]:
		if int(by.get(r, 0)) <= int(have.get(r, 0)):
			continue
		var path := "res://assets/models/games/%s.glb" % SHAPES[r]
		if not ResourceLoader.has_cached(path):
			ReaderScript.ask(path)
			if ReaderScript.status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				return true
		var n := GameProps.make(SHAPES[r])
		add_child(n)
		n.add_to_group(&"pen_gems")
		GameProps.tint(n, HudScript.RARITY_COLORS[r], 0.25)
		var k := (row.gems as Array).size()
		var a := float(k) * 2.4
		var at := heap(pen) + Vector3(cos(a), 0, sin(a)) * 0.13 * sqrt(float(k))
		n.global_position = at + Vector3(0, 0.05 + 0.10 * float(k % 3), 0)
		n.rotation = Vector3(0.3 * sin(a), a, 0.3 * cos(a))
		n.scale = Vector3.ONE * 0.01
		n.create_tween().tween_property(n, "scale", Vector3.ONE * (0.75 if r == 3 else 0.55), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		row.gems.append([n, r])
		return true
	return false


func _pick_up(row: Dictionary) -> void:
	var gs: Object = ranch.get("_game_state")
	if gs == null:
		return
	var by: Dictionary = row.pen.call("take_gems_by_rarity")
	var n := 0
	for r: int in by:
		(gs.get("gems") as Object).call("add", r, int(by[r]))
		n += int(by[r])
	var wait := 0.0
	for g: Array in row.gems:
		if not is_instance_valid(g[0]):
			continue
		var node: Node3D = g[0]
		var from := node.global_position
		var tw := node.create_tween()
		tw.tween_interval(wait)
		tw.tween_method(func(k: float) -> void:
			if is_instance_valid(player):
				node.global_position = from.lerp(player.global_position + Vector3(0, 0.9, 0), k) + Vector3(0, sin(k * PI) * 0.8, 0)
				node.scale = Vector3.ONE * lerpf(0.55, 0.2, k), 0.0, 1.0, 0.34)
		tw.tween_callback(func() -> void:
			_sound(&"scoop_pop", node.global_position, -8.0)
			node.queue_free())
		wait += 0.05
	row.gems = []
	if ranch.has_method("_toast"):
		ranch.call("_toast", "+%d gem%s" % [n, "" if n == 1 else "s"])


func _ate(uid: StringName, food_id: StringName, pen: Node3D) -> void:
	if _next.size() < 6 and is_instance_valid(pen) and _flat(pen.global_position, player.global_position) < NEAR and not bool(ranch.get("_sleeping")):
		_next.append({"uid": uid, "food": food_id, "pen": pen, "wait": 0.0})


func _eat(delta: float) -> void:
	for m: Dictionary in _meals.duplicate():
		m.t += delta
		var p: Variant = m.p
		if not is_instance_valid(p) or not p.is_inside_tree() or bool(p.call("is_held")) or not is_instance_valid(m.n) or m.t > EATS:
			_done(m, m.t > EATS)
			continue
		(m.n as Node3D).scale = Vector3.ONE * float(m.size) * (1.0 - 0.28 * floorf(float(m.t) / EATS * 4.0))
		p.set(&"velocity", Vector3.ZERO)
		p.call("_update_animation", 0.0, delta, 0.0)
	_serve -= delta
	if _next.is_empty() or _serve > 0.0 or _meals.size() >= MEALS:
		return
	# (Whoever is nearest you first: they ate at the back of the pen while the one before you looked on.)
	_next.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return _how_far(x) < _how_far(y))
	var o: Dictionary = _next[0]
	o.wait += delta
	var what: StringName = &"apple" if String(o.food).contains("apple") else &"bf_bale"
	var path := "res://assets/models/games/%s.glb" % what
	if not ResourceLoader.has_cached(path):
		ReaderScript.ask(path)
		if ReaderScript.status(path) != ResourceLoader.THREAD_LOAD_LOADED:
			if o.wait > 8.0:
				_next.pop_front()
			return
	var p: Variant = o.pen.call("body_for", o.uid) if is_instance_valid(o.pen) else null
	# (By day food goes before a hello. Not of an evening: then they lie asleep, or sit in a row.)
	if _phase < 2 and is_instance_valid(p) and p.is_inside_tree() and bool(p.get(&"scene_hold")):
		get_tree().call_group(&"pen_moments", &"let_go", p)
	if is_instance_valid(p) and p.is_inside_tree() and (bool(p.get(&"scene_hold")) or bool(p.call("is_held"))) and o.wait < 6.0:
		o.held = float(o.get("held", 0.0)) + 100.0
		return
	_next.pop_front()
	if not is_instance_valid(p) or not p.is_inside_tree() or bool(p.get(&"scene_hold")) or bool(p.call("is_held")):
		return
	_serve = 0.35
	var vis: Node3D = p.get(&"visuals")
	var ahead := (-vis.global_basis.z if vis != null else Vector3.FORWARD) * Vector3(1, 0, 1)
	var n := GameProps.make(what)
	add_child(n)
	n.add_to_group(&"ate")
	var at: Vector3 = p.global_position + ahead.normalized()
	at.y = _ground(o.pen, at)
	n.global_position = at
	p.set(&"scene_hold", true)
	p.set(&"posed", true)
	p.set(&"scene_pose", &"graze")
	_meals.append({"p": p, "n": n, "t": 0.0, "size": 0.8 if what == &"apple" else 0.42, "pen": o.pen, "uid": o.uid, "food": o.food})


func _how_far(o: Dictionary) -> float:
	var p: Variant = o.pen.call("body_for", o.uid) if is_instance_valid(o.pen) else null
	return (_flat(p.global_position, player.global_position) if is_instance_valid(p) and p.is_inside_tree() else 0.0) + float(o.get("held", 0.0))


func _done(m: Dictionary, full: bool) -> void:
	_meals.erase(m)
	if is_instance_valid(m.n):
		m.n.queue_free()
	if not is_instance_valid(m.p):
		return
	m.p.set(&"scene_hold", false)
	m.p.set(&"posed", false)
	m.p.set(&"scene_pose", &"")
	if full and is_instance_valid(m.pen) and m.p.has_method("show_face"):
		m.p.call("show_face", &"grin" if _favorite(m.pen, m.uid, m.food) else &"happy", 2.0)


func let_go(p: Node3D) -> void:
	for m: Dictionary in _meals.duplicate():
		if is_same(m.p, p):
			_done(m, false)


func _favorite(pen: Node3D, uid: StringName, food_id: StringName) -> bool:
	var inst: PonyInstance = pen.call("find_pony", uid)
	return inst != null and Needs.is_favorite(inst, food_id)


## Hungry, and the pantry is bare: whoever is nearest says so when you come by.
func _hungry(row: Dictionary) -> void:
	var pen: Node3D = row.pen
	if float(row.ask) > 0.0 or _flat(pen.global_position, player.global_position) > 7.0 or Bark.talk_left() > 0.0 or bool(ranch.get("_sleeping")):
		return
	if not (pen.call("ponies") as Array).any(func(i: PonyInstance) -> bool: return i.hunger >= Needs.HUNGRY_THRESHOLD + 0.05):
		return
	var near: Variant = pen.call("nearest_resident", player.global_position)
	var p: Variant = pen.call("body_for", near.uid) if near != null else null
	if not is_instance_valid(p) or bool(p.get(&"scene_hold")):
		return
	row.ask = ASKS
	Bark.pop(p, "Got any hay?", 2.4)
	p.call("show_face", &"sad", 2.6)


func _sound(id: StringName, at: Vector3, db := 0.0) -> void:
	var so := get_node_or_null(^"/root/Sound")
	if so != null and so.has_method("play_at"):
		so.call("play_at", id, at, db)
