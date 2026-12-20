extends "res://char_games/char_game.gd"
## NURSE REDHEART. A supply tray beside her: a bandage, a medicine bottle, a splint. She calls
## for one (its picture floats over her head): pick it off the tray (E) and hand it to her
## (E). The wrong one: "Not that one, dear," and it goes back. Three calls.

const NEED := 3
const PICK := 1.6
const GIVE := 2.4

var items: Array = []
var homes: Array = []
var calls: Array = []
var call_i := 0
var held := -1
var icon: Node3D
var _set := false
const NAMES := ["Bandage!", "Medicine!", "Splint!"]
var need := NEED


func _init() -> void:
	# Her show can run again when you ask her (E beside her mid-game; char_game.gd G1).
	replayable = true


func _process_game(delta: float, dist: float) -> void:
	if not _set:
		_set = true
		_setup()
	super(delta, dist)


func _item(k: int, at: Vector3) -> Node3D:
	match k:
		0:
			var b := prop(&"box", Vector3(0.36, 0.14, 0.26), Color(0.98, 0.98, 0.98), at)
			var c1 := prop(&"box", Vector3(0.2, 0.03, 0.06), Color(0.9, 0.15, 0.2), Vector3.ZERO)
			c1.reparent(b, false)
			c1.position = Vector3(0, 0.08, 0)
			var c2 := prop(&"box", Vector3(0.06, 0.03, 0.2), Color(0.9, 0.15, 0.2), Vector3.ZERO)
			c2.reparent(b, false)
			c2.position = Vector3(0, 0.08, 0)
			return b
		1:
			var bo := prop(&"cylinder", Vector3(0.18, 0.34, 0.18), Color(0.35, 0.55, 0.95), at + Vector3(0, 0.1, 0), 0.4)
			var cap := prop(&"cylinder", Vector3(0.1, 0.08, 0.1), Color(0.95, 0.95, 0.95), Vector3.ZERO)
			cap.reparent(bo, false)
			cap.position = Vector3(0, 0.2, 0)
			return bo
	var sp := prop(&"box", Vector3(0.7, 0.08, 0.12), Color(0.7, 0.5, 0.28), at)
	return sp


func _setup() -> void:
	timeout = 30.0
	show_seconds = 5.2
	var c := arena(6.0)
	pony_to(c, 3.0)
	var to := player.global_position - c
	to.y = 0.0
	to = to.normalized() if to.length_squared() > 0.01 else Vector3.BACK
	var side := to.cross(Vector3.UP).normalized()
	var tray_at := Vector3.INF
	for sgn: float in [1.0, -1.0]:
		var q := open_spot(c + side * 4.0 * sgn + to * 1.5, 1.5, 3.0)
		if open_line(q, c):
			tray_at = q
			side *= sgn
			break
	if tray_at == Vector3.INF:
		tray_at = open_spot(c + side * 4.0 + to * 1.5, 1.5, 4.0)
	prop(&"box", Vector3(2.4, 0.7, 0.8), Color(0.9, 0.9, 0.92), tray_at + Vector3(0, 0.35, 0))
	for k in 3:
		var at := tray_at + side * (float(k) - 1.0) * 0.75 + Vector3(0, 0.78, 0)
		items.append(_item(k, at))
		homes.append(at)
	calls = [0, 1, 2]
	calls.shuffle()
	need = by_tier(NEED, 4, 5)
	while calls.size() < need:
		calls.append(randi() % 3)


func _show_call() -> void:
	_call_icon(calls[call_i])
	var k: int = calls[call_i]
	say(NAMES[k])
	pony_act(&"nod")


func _call_icon(k: int) -> void:
	if icon != null:
		icon.queue_free()
	icon = _item(k, pony.global_position + Vector3(0, 2.6, 0))
	icon.scale = Vector3.ONE * 1.8



## SHOW (G1): she calls for one (its picture over her head), trots to the tray, takes it,
## brings it back. Then it is your turn.
var _demo_stage := 0


func demo(_d: float, st: float) -> void:
	var k := int(calls[NEED - 1])
	if _demo_stage == 0:
		_demo_stage = 1
		_call_icon(k)
		say("Quickly now, nurse!")
		pony_act(&"nod")
	elif _demo_stage == 1 and st >= 0.8:
		_demo_stage = 2
		pony_to(homes[k] + (_arena_c - homes[k]).normalized() * 0.9, 4.0)
	elif _demo_stage == 2 and flat(pony.global_position, homes[k]) < 1.3:
		_demo_stage = 3
		sound(&"forage_pick", homes[k])
		pony_to(_arena_c, 4.0)
	elif _demo_stage == 3 and st >= show_seconds - 0.3:
		_demo_stage = 4
		(items[k] as Node3D).global_position = homes[k]
		sound(&"sparkle")
		pony_act(&"hop")
	if _demo_stage == 3:
		(items[k] as Node3D).global_position = pony.global_position + Vector3(0, 1.5, 0)
	if icon != null:
		icon.rotation.y += 0.05
		icon.global_position = pony.global_position + Vector3(0, 2.6, 0)


func demo_reset() -> void:
	_demo_stage = 0
	held = -1
	for k in items.size():
		(items[k] as Node3D).global_position = homes[k]


func start_play() -> void:
	call_i = 0
	held = -1
	for k in items.size():
		(items[k] as Node3D).global_position = homes[k]
	_show_call()


func step(_delta: float, _dist: float) -> void:
	if icon != null:
		icon.rotation.y += 0.04
		icon.global_position = pony.global_position + Vector3(0, 2.6 + 0.08 * sin(play_t * 3.0), 0)
	if held >= 0:
		(items[held] as Node3D).global_position = player.global_position + Vector3(0, 1.5, 0)


func _near_item() -> int:
	var best := -1
	var bd := PICK
	for k in items.size():
		if k == held:
			continue
		var d := flat(player.global_position, (items[k] as Node3D).global_position)
		if d <= bd:
			bd = d
			best = k
	return best


func can_act() -> bool:
	if held >= 0:
		return flat(player.global_position, pony.global_position) <= GIVE
	return _near_item() >= 0


func act() -> void:
	if held < 0:
		held = _near_item()
		sound(&"forage_pick", player.global_position)
		return
	if held == int(calls[call_i]):
		(items[held] as Node3D).global_position = homes[held]
		held = -1
		call_i += 1
		sound(&"sparkle")
		if call_i >= need:
			if icon != null:
				icon.queue_free()
				icon = null
			say("Good as new. Thank you, dear.")
			win()
		else:
			_show_call()
		return
	pony_act(&"shake")
	if misses < 2:
		say("Not that one, dear.")
	fail()


func reset_round() -> void:
	if held >= 0:
		(items[held] as Node3D).global_position = homes[held]
	held = -1


func make_easier() -> void:
	# The right one glows on the tray.
	var it := items[int(calls[mini(call_i, need - 1)])] as MeshInstance3D
	var m := it.material_override as StandardMaterial3D
	m.emission_enabled = true
	m.emission = Color(1.0, 0.9, 0.4)
	m.emission_energy_multiplier = 1.5


func bot(want_win: bool) -> Dictionary:
	if not _set or phase != &"play" or call_i >= calls.size():
		return {"to": Vector3.INF}
	if held < 0:
		var want: int = calls[call_i] if want_win else (int(calls[call_i]) + 1) % 3
		return {"to": homes[want], "act": _near_item() == want}
	return {"to": pony.global_position, "act": can_act(), "look": pony.global_position + Vector3(0, 1.5, 0)}
