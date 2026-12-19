extends "res://char_games/char_game.gd"
## CHEERILEE: pop quiz, all pictures. She puts a picture up on her chalkboard (an apple, a
## cloud, a rock, a flower); three pads hold three pictures; stand on the one that matches and
## press E. Right: a gold star on the board. Wrong: that picture wobbles, she shakes her head
## (soft miss), same question. Three questions.
## SHOW: she puts up an apple, trots to the apple pad, taps it, a gold star.

const ROUNDS := 3
const KINDS: Array[StringName] = [&"apple", &"cloud", &"rock", &"flower"]

var toward := Vector3.BACK
var across := Vector3.RIGHT
var board_at := Vector3.ZERO
var pads: Array[Vector3] = []
var pad_kind: Array[StringName] = []
var pad_items: Array[Node3D] = []
var pad_rings: Array[MeshInstance3D] = []
var shown: Node3D
var answer: StringName = &"apple"
var asked: Array[StringName] = []
var right := 0
var stars := 0
var cool := 0.0
var her_spot := Vector3.ZERO
var _shown := 0


var _set_up := false


func begin() -> void:
	pass


## Setup waits for the first frame: by then everything is in the tree and positions are real.
func _process_game(delta: float, dist: float) -> void:
	if not _set_up:
		_set_up = true
		_setup()
	super(delta, dist)


func _setup() -> void:
	show_seconds = 7.0
	timeout = 30.0
	if pony != null:
		pony.set(&"scene_hold", true)
	her_spot = pony.global_position if pony != null else Vector3.ZERO
	toward = player.global_position - her_spot
	toward.y = 0.0
	toward = toward.normalized() if toward.length() > 0.1 else Vector3.BACK
	across = toward.cross(Vector3.UP)
	# Her classroom on open ground: she stands at the back, the pads out front.
	var c := arena(7.0)
	her_spot = open_spot(c - toward * 2.5, 0.8)
	pony_to(her_spot, 3.5)
	# Her chalkboard on an easel behind her.
	board_at = open_spot(her_spot - toward * 1.2 + across * 2.6, 1.2)
	var board := prop(&"box", Vector3(2.0, 1.6, 0.08), Color(0.15, 0.32, 0.22), board_at + Vector3(0, 1.9, 0))
	board.basis = Basis.looking_at(toward, Vector3.UP)
	var frame := prop(&"box", Vector3(2.2, 1.8, 0.05), Color(0.55, 0.35, 0.2), board_at + Vector3(0, 1.9, 0) - toward * 0.04)
	frame.basis = Basis.looking_at(toward, Vector3.UP)
	for s in [-0.7, 0.7]:
		prop(&"box", Vector3(0.1, 1.2, 0.1), Color(0.55, 0.35, 0.2), board_at + across * s + Vector3(0, 0.6, 0))
	for i in 3:
		var at := open_spot(c + toward * 2.5 + across * float(i - 1) * 2.8, 0.9)
		pads.append(at)
		prop(&"cylinder", Vector3(1.4, 0.06, 1.4), Color(0.95, 0.9, 0.78), at + Vector3(0, 0.03, 0))
		prop(&"cylinder", Vector3(0.08, 0.7, 0.08), Color(0.55, 0.35, 0.2), at + Vector3(0, 0.35, 0))
		var r := marker(at, Color(1.0, 0.85, 0.3))
		r.scale = Vector3(0.75, 1.0, 0.75)
		pad_rings.append(r)
		pad_kind.append(&"")
		pad_items.append(null)
	_ask(&"apple")


func demo(_d: float, st: float) -> void:
	if _shown == 0 and st >= 1.2:
		_shown = 1
		say("Pop quiz, everypony!")
		pony_to(pads[right] - toward * 0.8, 3.5)
	elif _shown == 1 and st >= 4.2:
		_shown = 2
		pony_face(pads[right])
		pony_act(&"nod")
		_star()
	elif _shown == 2 and st >= 5.4:
		_shown = 3
		pony_to(her_spot, 3.5)


func start_play() -> void:
	_ask(_pick_new())


func step(delta: float, _dist: float) -> void:
	cool = maxf(0.0, cool - delta)
	if shown != null:
		shown.rotation.y += delta * 1.2
	for i in 3:
		if pad_items[i] != null:
			pad_items[i].rotation.y += delta * 1.2
	if pony != null and not pony.call("is_dashing"):
		pony_face(player.global_position)


func can_act() -> bool:
	if not _set_up:
		return false
	return cool <= 0.0 and _on_pad() >= 0


func act() -> void:
	var i := _on_pad()
	cool = 0.6
	if pad_kind[i] == answer:
		_star()
		pony_act(&"hop")
		if stars >= ROUNDS + 1:
			win()
			return
		_ask(_pick_new())
		return
	var it := pad_items[i]
	var tw := it.create_tween()
	for k in 3:
		tw.tween_property(it, "position:x", it.position.x + 0.15, 0.05)
		tw.tween_property(it, "position:x", it.position.x - 0.15, 0.05)
	tw.tween_property(it, "position:x", it.position.x, 0.05)
	pony_act(&"shake")
	fail()


func reset_round() -> void:
	pass


func make_easier() -> void:
	# The right pad's ring glows brighter.
	for i in 3:
		pad_rings[i].scale = Vector3(1.0, 1.0, 1.0) if i == right else Vector3(0.6, 1.0, 0.6)


func bot(want_win: bool) -> Dictionary:
	if not _set_up:
		return {}
	if phase != &"play":
		return {"to": player.global_position}
	var i := right if want_win else (right + 1) % 3
	var at := pads[i] + toward * 0.3
	var there := flat(player.global_position, at) < 0.3
	return {"to": at, "act": there and cool <= 0.0 and Engine.get_process_frames() % 2 == 0,
		"look": board_at + Vector3(0, 1.8, 0) if there else Vector3.INF}


# --- pieces ---------------------------------------------------------------------------

func _on_pad() -> int:
	for i in 3:
		if flat(player.global_position, pads[i]) < 0.85:
			return i
	return -1


func _pick_new() -> StringName:
	var left: Array[StringName] = []
	for k in KINDS:
		if not asked.has(k):
			left.append(k)
	if left.is_empty():
		left = KINDS.duplicate()
	return left[randi() % left.size()]


## Put `kind` up on the board and lay out three pads, one of them the match.
func _ask(kind: StringName) -> void:
	answer = kind
	asked.append(kind)
	if shown != null:
		shown.queue_free()
	shown = _item(kind)
	shown.global_position = board_at + Vector3(0, 1.8, 0) + toward * 0.4
	shown.scale = Vector3(1.6, 1.6, 1.6)
	var others: Array[StringName] = []
	for k in KINDS:
		if k != kind:
			others.append(k)
	others.shuffle()
	right = randi() % 3
	var o := 0
	for i in 3:
		if pad_items[i] != null:
			pad_items[i].queue_free()
		pad_kind[i] = kind if i == right else others[o]
		if i != right:
			o += 1
		pad_items[i] = _item(pad_kind[i])
		pad_items[i].global_position = pads[i] + Vector3(0, 1.05, 0)
		pad_items[i].scale = Vector3(1.2, 1.2, 1.2)
		pad_rings[i].scale = Vector3(0.75, 1.0, 0.75)
	sound(&"ui_page", board_at)


## A gold star appears in the row along the top of the board.
func _star() -> void:
	var s := _star_mesh()
	s.global_position = board_at + Vector3(0, 2.5, 0) + toward * 0.08 + across * (-0.7 + stars * 0.45)
	stars += 1
	sound(&"sparkle", board_at)


func _star_mesh() -> Node3D:
	var root := Node3D.new()
	add_child(root)
	for k in 5:
		var arm := prop(&"box", Vector3(0.07, 0.2, 0.04), Color(1.0, 0.82, 0.2), Vector3.ZERO, 1.8)
		arm.reparent(root, false)
		arm.rotation.z = k * TAU / 5.0
		arm.position = Vector3(-sin(arm.rotation.z), cos(arm.rotation.z), 0) * 0.08
	root.basis = Basis.looking_at(toward, Vector3.UP)
	return root


func _item(kind: StringName) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	var parts := []
	match kind:
		&"apple":
			parts = [[&"sphere", Vector3(0.55, 0.5, 0.55), Color(0.9, 0.12, 0.1), Vector3.ZERO],
				[&"cylinder", Vector3(0.05, 0.2, 0.05), Color(0.4, 0.25, 0.1), Vector3(0, 0.3, 0)],
				[&"sphere", Vector3(0.2, 0.06, 0.12), Color(0.3, 0.7, 0.2), Vector3(0.1, 0.36, 0)]]
		&"cloud":
			parts = [[&"sphere", Vector3(0.45, 0.4, 0.4), Color.WHITE, Vector3(-0.25, 0, 0)],
				[&"sphere", Vector3(0.55, 0.5, 0.45), Color.WHITE, Vector3(0, 0.1, 0)],
				[&"sphere", Vector3(0.45, 0.4, 0.4), Color.WHITE, Vector3(0.25, 0, 0)]]
		&"rock":
			parts = [[&"sphere", Vector3(0.6, 0.38, 0.5), Color(0.5, 0.5, 0.52), Vector3.ZERO],
				[&"sphere", Vector3(0.3, 0.22, 0.3), Color(0.42, 0.42, 0.45), Vector3(0.18, 0.12, 0.05)]]
		_:
			parts = [[&"sphere", Vector3(0.2, 0.2, 0.2), Color(1.0, 0.9, 0.3), Vector3.ZERO]]
			for k in 6:
				var a := k * TAU / 6.0
				parts.append([&"sphere", Vector3(0.2, 0.2, 0.08), Color(1.0, 0.45, 0.7), Vector3(cos(a), sin(a), 0) * 0.18])
			parts.append([&"cylinder", Vector3(0.04, 0.3, 0.04), Color(0.3, 0.7, 0.2), Vector3(0, -0.25, 0)])
	for p in parts:
		var m := prop(p[0], p[1], p[2], Vector3.ZERO, 0.5)
		m.reparent(root, false)
		m.position = p[3]
	return root
