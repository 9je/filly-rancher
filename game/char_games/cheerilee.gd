extends "res://char_games/char_game.gd"
## CHEERILEE: pop quiz, all pictures. She puts one up on her chalkboard, three stools hold three
## answers; stand by the right one and press E. Six questions, the last the fifth again and longer:
##   the same    an apple on the board, and one of the three is an apple
##   its shadow  only the dark shape of it is up there
##   how many    two flowers on the board: which stool has two?
##   remember    you see all three, presents drop over them, and only then does she ask
##   mixed up    the same, and then the presents change places: keep your eye on them
## Right: a gold star along the board, and her pupils (two hens and a bunny) hop. Wrong: that one
## wobbles and she shakes her head (soft miss), same question.
## SHOW: she puts up an apple, trots to the apple, taps it, a gold star.
## (2026-12-22: it was the first kind, three times.)

const CrittersScript := preload("res://encounters/critters.gd")
const QUIZ: Array[StringName] = [&"same", &"shadow", &"count", &"memory", &"mixed", &"mixed"]
const PEEK := 2.0
const KINDS: Array[StringName] = [&"apple", &"cloud", &"rock", &"flower"]

var toward := Vector3.BACK
var across := Vector3.RIGHT
var board_at := Vector3.ZERO
var pads: Array[Vector3] = []
var pad_kind: Array[StringName] = []
var pad_items: Array[Node3D] = []
var pad_rings: Array[Node3D] = []
var shown: Node3D
var answer: StringName = &"apple"
var asked: Array[StringName] = []
var right := 0
## Stools that were no: out of it till the next question (2026-12-25: the button was there again at once, and somebody
## still working out what it was for gave the one wrong answer three times over).
var out: Array[int] = []
var stars := 0
var cool := 0.0
var her_spot := Vector3.ZERO
## The way the board looks (at the stools), which side of it she stands on, and how far from the middle of it.
var board_way := Vector3.BACK
var post_side := 1.0
const POST := 2.5
var _back_t := 0.0
var _shown := 0
var question := -1
var lids: Array[Node3D] = []
var peek := 0.0
## The presents changing places: how many times to go, how far through this one, which two.
var mixes := 0
var mix_t := 0.0
var mix_a := 0
var mix_b := 1
const MIX := 0.55
## Right, and the star going up: the next question after it.
var _then := 0.0
var pupils: Array[Node3D] = []


var _set_up := false


func begin() -> void:
	pass


func arena_size() -> float:
	return 7.0


## Setup waits for the first frame: by then everything is in the tree and positions are real.
func _process_game(delta: float, dist: float) -> void:
	if not _set_up:
		_set_up = true
		_setup()
	super(delta, dist)


func _setup() -> void:
	show_seconds = 7.0
	timeout = 40.0
	if pony != null:
		pony.set(&"scene_hold", true)
	her_spot = pony.global_position if pony != null else Vector3.ZERO
	toward = player.global_position - her_spot
	toward.y = 0.0
	toward = toward.normalized() if toward.length() > 0.1 else Vector3.BACK
	across = toward.cross(Vector3.UP)
	# HER BLACKBOARD AT THE BACK, AND SHE BESIDE IT, NEVER BEFORE IT (playtest 2026-12-26: "teacher pony was blocking
	# blackboard with object to go to"). She had a spot of her own 1.2 m nearer to you than the board, and where the
	# ground pushed the two about she was in front of it. Now her post is measured from the board, level with it and
	# past its edge: from anywhere before it no line to it can go through her.
	var c := arena(arena_size())
	var class_at := c + toward * 2.5
	board_at = open_spot(c - toward * 3.7 + across * 1.3, 1.2)
	board_way = ((class_at - board_at) * Vector3(1, 0, 1)).normalized()
	var along := board_way.cross(Vector3.UP)
	post_side = 1.0
	her_spot = Vector3.INF
	for far: float in [POST, POST + 0.8]:
		for s: float in [1.0, -1.0]:
			var at := on_ground(board_at + along * far * s - board_way * 0.6)
			if her_spot == Vector3.INF and is_open(at, 0.6):
				her_spot = at
				post_side = s
	if her_spot == Vector3.INF:
		her_spot = on_ground(board_at + along * POST - board_way * 0.6)
	pony_to(her_spot, 3.5)
	model(&"chalkboard", board_at, 1.0, board_way)
	for i in 3:
		var at := open_spot(c + toward * 2.5 + across * float(i - 1) * 2.8, 0.9)
		pads.append(at)
		ground_paint(at, Color(0.95, 0.9, 0.78), 0.75)
		model(&"stool", at)
		var r := marker(at, Color(1.0, 0.85, 0.3))
		r.scale = Vector3(0.75, 1.0, 0.75)
		pad_rings.append(r)
		pad_kind.append(&"")
		pad_items.append(null)
	for k in 3:
		var p: Node3D = CrittersScript.bunny() if k == 1 else CrittersScript.chicken(Color(1.0, 0.95, 0.85) if k == 0 else Color(0.8, 0.45, 0.25))
		add_child(p)
		p.global_position = on_ground(board_at + board_way * (0.9 + 0.5 * k) - along * post_side * (2.0 + 0.55 * k))
		p.look_at(Vector3(board_at.x, p.global_position.y, board_at.z), Vector3.UP)
		pupils.append(p)
	_ask(&"apple")


func demo(_d: float, st: float) -> void:
	if _shown == 0 and st >= 1.2:
		_shown = 1
		say("Pop quiz, everypony!")
		# (Up beside the stool on the outside, not on the line from you to the board.)
		pony_to(on_ground(pads[right] + across * 1.15 * post_side - toward * 0.2), 4.0)
	elif _shown == 1 and st >= 4.2:
		_shown = 2
		pony_face(pads[right])
		pony_act(&"nod")
		_star()
	elif _shown == 2 and st >= 5.4:
		_shown = 3
		pony_to(her_spot, 5.0)


## Her board and the stool that answers it, both in the picture, from the class's side of the room and not over her
## shoulder: she was between the lens and the board for more than half of her show (board_probe.gd, 2026-12-26).
func demo_focus() -> Vector3:
	return super() if pads.size() < 3 else board_at.lerp(pads[right], 0.45) + Vector3(0, 1.2, 0)


func show_from() -> Vector3:
	if pads.size() < 3:
		return Vector3.INF
	for back: float in [4.2, 3.0]:
		for side: float in [1.0, 0.2, 2.2]:
			var at := pads[1] + board_way * back - board_way.cross(Vector3.UP) * post_side * side
			at.y = ground(at.x, at.z) + 2.9
			if _lens_from == at or _sees(at, board_at + Vector3(0, 1.8, 0), false):
				_lens_from = at
				return at
	return Vector3.INF


var _lens_from := Vector3.INF


func start_play() -> void:
	question = 0
	_ask(_pick_new())


## Off her post (you ran into her, somepony shoved her): back to it, not left standing before the board.
func _keep_post(delta: float) -> void:
	_back_t -= delta
	if _back_t <= 0.0 and pony != null and not pony.call("is_dashing"):
		_back_t = 0.4
		if flat(pony.global_position, her_spot) > 0.7:
			pony_to(her_spot, 4.5)


func step(delta: float, _dist: float) -> void:
	cool = maxf(0.0, cool - delta)
	_keep_post(delta)
	if _then > 0.0:
		_then -= delta
		if _then <= 0.0:
			if stars >= QUIZ.size() + 1:
				win()
				return
			question += 1
			_ask(_pick_new())
		return
	if peek > 0.0:
		peek -= delta
		if peek <= 0.0:
			_cover()
	if mixes > 0:
		_mix(delta)
	var still := question >= 0 and QUIZ[question] == &"count"
	if shown != null and not still:
		shown.rotation.y += delta * 1.2
	for i in 3:
		if pad_items[i] != null and not still:
			pad_items[i].rotation.y += delta * 1.2
	if pony != null and not pony.call("is_dashing"):
		pony_face(player.global_position)


func can_act() -> bool:
	if not _set_up:
		return false
	return cool <= 0.0 and _then <= 0.0 and peek <= 0.0 and mixes <= 0 and _on_pad() >= 0


func act() -> void:
	var i := _on_pad()
	cool = 0.6
	if pad_kind[i] == answer:
		_uncover(i)
		_star()
		pony_act(&"hop")
		burst(pad_items[i].global_position, Color(1.0, 0.82, 0.2), 10, 0.0)
		var up := pad_items[i].create_tween()
		up.tween_property(pad_items[i], "position:y", pad_items[i].position.y + 0.6, 0.18).set_ease(Tween.EASE_OUT)
		up.tween_property(pad_items[i], "position:y", pad_items[i].position.y, 0.2).set_ease(Tween.EASE_IN)
		_then = 0.75
		return
	var it := lids[i] if lids.size() == 3 else pad_items[i]
	var tw := it.create_tween()
	for k in 3:
		tw.tween_property(it, "position:x", it.position.x + 0.15, 0.05)
		tw.tween_property(it, "position:x", it.position.x - 0.15, 0.05)
	tw.tween_property(it, "position:x", it.position.x, 0.05)
	pony_act(&"shake")
	if lids.size() != 3:
		# (Under the presents you are to say it again, all three of them.)
		out.append(i)
		pad_rings[i].visible = false
		tw.tween_property(it, "scale", it.scale * 0.55, 0.25)
	fail()


## (Forgot which? All three again.)
func reset_round() -> void:
	if QUIZ[question] == &"memory" or QUIZ[question] == &"mixed":
		if QUIZ[question] == &"mixed":
			shown.visible = false
		for i in 3:
			_uncover(i)
		lids.clear()
		peek = PEEK


func make_easier() -> void:
	# The right pad's ring glows brighter.
	for i in 3:
		pad_rings[i].scale = Vector3(1.0, 1.0, 1.0) if i == right else Vector3(0.6, 1.0, 0.6)


func bot(want_win: bool) -> Dictionary:
	if not _set_up:
		return {}
	if phase != &"play":
		return {"to": player.global_position}
	if lids.size() == 3 and mixes > 0:
		return {"to": pads[right] + toward * 0.6 if want_win else Vector3.INF, "watch": true, "tell": lids[right].global_position}
	if peek > 0.0:
		return {"to": pads[right] + toward * 0.6 if want_win else Vector3.INF, "watch": true, "tell": pads[right] + Vector3(0, 1.0, 0)}
	var i := right if want_win else (right + 1) % 3
	var at := pads[i] + toward * 0.3
	var there := flat(player.global_position, at) < 0.3
	return {"to": at, "act": there and cool <= 0.0 and Engine.get_process_frames() % 2 == 0,
		"look": board_at + Vector3(0, 1.8, 0) if there else Vector3.INF}


# --- pieces ---------------------------------------------------------------------------

func _on_pad() -> int:
	for i in 3:
		if flat(player.global_position, pads[i]) < 0.85 and not out.has(i):
			return i
	return -1


func _pick_new() -> StringName:
	var left: Array[StringName] = []
	for k in KINDS:
		if not asked.has(k):
			left.append(k)
	# (Counted: flowers or apples, which stand well in a row.)
	if question == 2:
		left = [&"apple", &"flower"]
	if left.is_empty():
		left = KINDS.duplicate()
	return left[randi() % left.size()]


## Put `kind` up on the board and lay out three pads, one of them the match.
func _ask(kind: StringName) -> void:
	# (The press that was still for the last one is not an answer to this; nor is one before you have seen the first.)
	cool = 0.55 if question != 0 else 1.3
	out.clear()
	for i in pad_rings.size():
		pad_rings[i].visible = true
	answer = kind
	asked.append(kind)
	if shown != null:
		shown.queue_free()
	for l in lids:
		if is_instance_valid(l):
			l.queue_free()
	lids.clear()
	var q: StringName = QUIZ[question] if question >= 0 else &"same"
	if q == &"count":
		_ask_count(kind)
		return
	shown = _item(kind)
	shown.global_position = board_at + Vector3(0, 1.8, 0) + board_way * 0.4
	shown.scale = Vector3(1.6, 1.6, 1.6)
	if q == &"shadow":
		tint(shown, Color(0.05, 0.04, 0.12), 0.0)
	elif q == &"memory" or q == &"mixed":
		shown.visible = false
		peek = PEEK
	var others: Array[StringName] = []
	for k in KINDS:
		if k != kind:
			others.append(k)
	others.shuffle()
	# (In her show it is the stool on her own side: she walks there and back and never once across the board.)
	right = randi() % 3 if question >= 0 else (2 if post_side > 0.0 else 0)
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


## How many: one, two and three of it, on the stools in any order.
func _ask_count(kind: StringName) -> void:
	var n := 1 + randi() % 3
	shown = _few(kind, n)
	shown.global_position = board_at + Vector3(0, 1.8, 0) + board_way * 0.4
	shown.scale = Vector3.ONE * 1.25
	var all := [1, 2, 3]
	all.shuffle()
	for i in 3:
		if pad_items[i] != null:
			pad_items[i].queue_free()
		pad_items[i] = _few(kind, all[i])
		pad_items[i].global_position = pads[i] + Vector3(0, 1.05, 0)
		pad_kind[i] = kind if int(all[i]) == n else &""
		if int(all[i]) == n:
			right = i
		pad_rings[i].scale = Vector3(0.75, 1.0, 0.75)
	sound(&"ui_page", board_at)


## `n` of a thing in a row (three: one on top), facing the class.
func _few(kind: StringName, n: int) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	for k in n:
		var it := _item(kind)
		it.reparent(root, false)
		it.scale = Vector3.ONE * 0.75
		it.position = Vector3(0, 0.5, 0) if k == 2 else Vector3((k - 0.5) * 0.56 if n > 1 else 0.0, 0, 0)
	root.rotation.y = atan2(toward.x, toward.z)
	return root


## Presents over all three, and up goes the question.
func _cover() -> void:
	lids.clear()
	for i in 3:
		var l := model(&"present", pads[i] + Vector3(0, 2.6, 0), 0.6, toward)
		lids.append(l)
		var it := pad_items[i]
		var tw := l.create_tween()
		tw.tween_property(l, "global_position", pads[i] + Vector3(0, 0.62, 0), 0.25).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_callback(it.hide)
	sound(&"delivery_thud", board_at)
	cool = 0.5
	if QUIZ[question] == &"mixed":
		mixes = by_tier(3, 4, 5) + (2 if question == QUIZ.size() - 1 else 0)
		mix_t = -0.45
		return
	_put_up()


## Now she asks.
func _put_up() -> void:
	shown.visible = true
	shown.scale = Vector3.ONE * 0.2
	shown.create_tween().tween_property(shown, "scale", Vector3.ONE * 1.6, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.25)


## Two of the presents go round each other, what is under them with them.
func _mix(delta: float) -> void:
	var was := mix_t
	mix_t += delta
	if mix_t < 0.0:
		return
	if was < 0.0 or was == 0.0:
		mix_a = randi() % 3
		mix_b = (mix_a + 1 + randi() % 2) % 3
		scene_cue(&"spin_swish", -7.0, 1.2)
	var len := MIX * (1.3 if eased else 1.0)
	var k := smoothstep(0.0, 1.0, clampf(mix_t / len, 0.0, 1.0))
	var mid := pads[mix_a].lerp(pads[mix_b], 0.5)
	for pair: Array in [[mix_a, 1.0], [mix_b, -1.0]]:
		var off := (pads[pair[0]] - mid).rotated(Vector3.UP, PI * k)
		# (Wide of the third one, in front and behind.)
		lids[pair[0]].global_position = on_ground(mid + off) + Vector3(0, 0.62 + 0.25 * sin(k * PI), 0)
	if mix_t < len:
		return
	for l: Array in [lids, pad_items, pad_kind]:
		var x: Variant = l[mix_a]
		l[mix_a] = l[mix_b]
		l[mix_b] = x
	if right == mix_a:
		right = mix_b
	elif right == mix_b:
		right = mix_a
	for i in 3:
		lids[i].global_position = pads[i] + Vector3(0, 0.62, 0)
		pad_items[i].global_position = pads[i] + Vector3(0, 1.05, 0)
	sound(&"hoof_wood", pads[mix_a])
	mix_t = 0.0
	mixes -= 1
	if mixes <= 0:
		_put_up()
		cool = 0.35


func _uncover(i: int) -> void:
	if lids.size() == 3 and is_instance_valid(lids[i]):
		puff(lids[i].global_position + Vector3(0, 0.4, 0), 1.0, Color(1, 1, 1, 0.8))
		lids[i].queue_free()
		pad_items[i].visible = true


## A gold star appears in the row along the top of the board.
func _star() -> void:
	var s := _star_mesh()
	s.global_position = board_at + Vector3(0, 2.5, 0) + board_way * 0.14 + board_way.cross(Vector3.UP) * (-0.84 + stars * 0.28)
	stars += 1
	sound(&"sparkle", board_at)
	for p in pupils:
		var y := ground(p.global_position.x, p.global_position.z)
		var tw := p.create_tween()
		tw.tween_property(p, "position:y", y + 0.45, 0.15).set_ease(Tween.EASE_OUT).set_delay(randf() * 0.15)
		tw.tween_property(p, "position:y", y, 0.17).set_ease(Tween.EASE_IN)


func _star_mesh() -> Node3D:
	var s := model(&"star", Vector3.ZERO, 0.8, board_way)
	tint(s, Color(1.0, 0.82, 0.2), 0.45)
	return s


## A thing to match: an apple, a cloud, a rock or a flower, its middle at the root.
func _item(kind: StringName) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	match kind:
		&"apple":
			tint(part(&"apple", root, Vector3.ZERO, 1.6), Color(0.93, 0.16, 0.13))
		&"cloud":
			tint(part(&"cloud", root, Vector3.ZERO, 0.95), Color(0.97, 0.98, 1.0))
		&"rock":
			part(&"rock_a", root, Vector3(-0.08, -0.2, 0), 0.72)
		_:
			tint(part(&"flower", root, Vector3(0, 0.15, 0), 0.85), Color(1.0, 0.45, 0.7))
	return root
