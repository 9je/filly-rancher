extends Node3D
## THE SIGN (late_shift.gd). SUNNY ACRES in lights on a board by the Strip, from Day 8, day and night; lit from dusk. The wiring is theirs, and so
## some of the letters stay dark, and what is left says something. One of them stands under it with a manual. Kick the box, till it is right.
## Walk away from it, and look back.

const Shift := preload("res://world/late_shift.gd")
const GameProps := preload("res://world/game_props.gd")

## [where, which way it looks]
const SPOTS: Array[Array] = [[Vector2(48.0, 56.0), -0.98]]
## S U N N Y A C R E S, by number: which are lit.
const ALL: Array[int] = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9]
const ACES: Array[int] = [0, 1, 2, 3, 4, 5, 6, 8, 9]
const YES: Array[int] = [4, 8, 9]
const SNARES: Array[int] = [0, 2, 5, 7, 8, 9]
const US: Array[int] = [1, 9]
const SUE: Array[int] = [0, 1, 8]
const SURE: Array[int] = [0, 1, 7, 8]
## What a night's kicks give, one after another, and what he has to say about each.
const NIGHTS: Array[Array] = [
	[[ACES, "Aces? That's the casino."], [YES, "Yes what?"], [SNARES, "...Kick it. Kick it!"], [ALL, "There. Nopony saw that."]],
	[[US, "It means us. I think."], [SUE, "Who's Sue?"], [SURE, "It doesn't sound sure."], [ALL, "Don't breathe on it."]],
]
const PAYS := 15
const LIT := Color(1.0, 0.86, 0.45)
const DARK := Color(0.2, 0.12, 0.17)
const BOX := Vector3(2.7, 0.0, 1.0)

var shift: Node3D
var up := false
var done := false
var busy := false
var at := Vector3.ZERO
var who: Npc
var lit: Array[int] = []
var _root: Node3D
var _board: Node3D
var _l: Array[Node3D] = []
var _light: OmniLight3D
var _kicks := 0
var _night := false
var _fixed := false
var _turned := false
var _rest := 0.0
var _hum := 8.0


func new_day(_day: int) -> void:
	_kicks = 0
	_fixed = false
	_turned = false


func stand(i: int, _day: int) -> void:
	up = true
	at = shift.call("g", SPOTS[i][0].x, SPOTS[i][0].y)
	_root = Node3D.new()
	add_child(_root)
	_root.global_position = at
	_root.rotation.y = SPOTS[i][1]
	_board = GameProps.make(&"late_sign")
	_root.add_child(_board)
	# (Its two posts and the struts behind them: you can walk under it.)
	var body := StaticBody3D.new()
	body.collision_layer = preload("res://world/collision_layers.gd").PROPS
	body.collision_mask = 0
	for x: float in [-2.7, 2.7]:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(0.34, 2.6, 1.0)
		cs.shape = sh
		body.add_child(cs)
		cs.position = Vector3(x, 1.3, -0.4)
	_board.add_child(body)
	_l.clear()
	for k in 10:
		_l.append(_board.find_child("L%d*" % k, true, false) as Node3D)
	_light = OmniLight3D.new()
	_light.light_color = LIT
	_light.omni_range = 9.0
	_light.light_energy = 0.0
	_light.shadow_enabled = false
	_root.add_child(_light)
	_light.position = Vector3(0, 2.6, 2.2)
	_night = false
	show_(([] as Array[int]))


func down() -> void:
	up = false
	set_process(false)
	if is_instance_valid(_root):
		_root.queue_free()
	_root = null
	who = null
	_l.clear()


func steps() -> Array:
	return NIGHTS[int(shift.call("value", "late_signs", 0)) % NIGHTS.size()]


func tick(phase: int, _day: int) -> void:
	var night := phase >= 2
	if night == _night:
		return
	_night = night
	set_process(night)
	if not night:
		show_(([] as Array[int]))
		if is_instance_valid(who):
			who.queue_free()
		who = null
		_root.remove_from_group(&"small_thing")
		return
	_root.add_to_group(&"small_thing")
	_kicks = 0
	_fixed = bool(shift.call("is_finished", self))
	_turned = _fixed
	show_(SNARES if _fixed else steps()[0][0])
	var p := _root.to_global(Vector3(4.3, 0, 1.3))
	# (Past the end of it: what he says stands over his head, not over the letters.)
	who = shift.call("pony", _root, shift.call("g", p.x, p.z), _root.to_global(Vector3(2.0, 0, 4.5)))


## These come on, the rest are dark.
func show_(which: Array) -> void:
	lit.assign(which)
	for k in _l.size():
		if _l[k] != null:
			GameProps.tint(_l[k], LIT if k in lit else DARK, 1.5 if k in lit else 0.0)
	_light.light_energy = 0.16 * lit.size()


func word(from: Vector3) -> String:
	if not _night or _fixed or _rest > 0.0:
		return ""
	var b := _root.to_global(BOX)
	return "kick it" if Vector2(from.x - b.x, from.z - b.z).length() < 1.9 else ""


func use() -> void:
	_kicks += 1
	_rest = 1.5
	var b := _root.to_global(BOX) + Vector3(0, 1.0, 0)
	shift.call("snd", "heist/kick.wav", b, 0.0)
	var t := _board.create_tween()
	for i in 4:
		t.tween_property(_board, "rotation:z", 0.018 if i % 2 == 0 else -0.018, 0.05)
	t.tween_property(_board, "rotation:z", 0.0, 0.05)
	var next: Array = steps()[mini(_kicks, steps().size() - 1)]
	# All out, a stutter, and what it says now.
	var f := create_tween()
	f.tween_callback(show_.bind([] as Array[int]))
	f.tween_interval(0.28)
	for i in 3:
		f.tween_callback(show_.bind([randi() % 10, randi() % 10, randi() % 10] as Array[int]))
		f.tween_callback(func() -> void: shift.call("snd", "zero/zap.wav", b + Vector3(0, 1.6, 0), -14.0, randf_range(1.2, 1.7)))
		f.tween_interval(0.09)
	f.tween_callback(show_.bind(next[0]))
	f.tween_interval(1.1 if next[0] == SNARES else 0.4)
	f.tween_callback(func() -> void:
		shift.call("say", who, next[1], 2.3)
		if _kicks >= steps().size() - 1:
			_right())


func _right() -> void:
	_fixed = true
	shift.call("finished", self)
	(shift.call("story") as Object).call("set_var", "late_signs", int(shift.call("value", "late_signs", 0)) + 1)
	shift.call("snd", "improve/ding.wav", at + Vector3(0, 2.5, 0), 0.0)
	shift.call("pay", PAYS)


func _process(delta: float) -> void:
	if _root == null:
		return
	_rest = maxf(0.0, _rest - delta)
	var far: float = shift.call("far", Vector2(at.x, at.z))
	if _fixed and not _turned and far > 12.0:
		_turned = true
		shift.call("snd", "zero/zap.wav", at + Vector3(0, 2.6, 0), -6.0, 1.3)
		show_(SNARES)
	if _fixed or far > 30.0:
		return
	_hum -= delta
	if _hum <= 0.0:
		_hum = 14.0
		shift.call("snd", "zero/zap.wav", at + Vector3(0, 2.6, 0), -12.0, 1.4)
		if _kicks == 0:
			shift.call("say", who, steps()[0][1], 2.6)
