extends "res://char_games/char_game.gd"
## CHEERILEE: pop quiz, all pictures. She puts one up on her chalkboard, three stools hold three
## answers; stand by the right one and press E. Four questions out of these, the last always the mixed up one:
##   the same    an apple on the board, and one of the three is an apple
##   its shadow  only the dark shape of it is up there
##   how many    two flowers on the board: which stool has two?
##   remember    you see all three, presents drop over them, and only then does she ask
##   mixed up    the same, and then the presents change places: keep your eye on them
## Right: a gold star along the board, and her pupils (two hens and a bunny) hop. Wrong: that one
## wobbles and she shakes her head (soft miss), same question.
## SHOW: she puts up an apple, trots to the apple, taps it, a gold star.
##
## THEN CLASS IS OUT, and one of two (turn_kind, never the same one twice running):
##    DRAW IT. A shape on her board in one line, and you are the chalk: run it, dot by dot, all over the grass. The second
##    has its dots but not their order; the third has none, only the board. Then she says what it is.
##    THE PUNCH. Somepony has been at the jug. One sip each, and a purple heart. Keep them from seeing each other till the sand
##    has run out: stand between them. Close enough to touch noses, and it starts to work again.
##
## THE WIKI ("Hearts and Hooves Day" and its gallery, "Cheerilee"; looked at 2026-12-30): a checked blanket under a tree, blue flowers in
## a yellow pot, two glasses of bright pink punch; one look and there is a purple heart between them, eyes gone to hearts, noses
## together, shmoopy doo; an hour apart is the cure; and next day the two of them PRETEND, to pay the Crusaders back. Her mark is
## three flowers with smiles. (It was her special somepony then; whoever is about has the other glass here.)
## (2026-12-22: it was the first kind, three times. 2026-12-30: six questions, always in one order, and no more.)

const CrittersScript := preload("res://encounters/critters.gd")
var quiz: Array[StringName] = [&"shadow", &"count", &"memory", &"mixed"]
static var _last_turn := -1
var turn_kind: StringName = &"draw"
## &"quiz", then turn_kind.
var part_now: StringName = &"quiz"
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
	_last_turn = next_visit(_last_turn)
	turn_kind = [&"draw", &"punch"][_last_turn]
	var mid: Array[StringName] = [&"count", &"memory"]
	mid.shuffle()
	quiz = [&"shadow" if tier > 0 or randf() < 0.5 else &"same", mid[0], mid[1], &"mixed"]
	if turn_kind == &"punch":
		lover_id = whoever(LOVERS)
		if lover_id == &"":
			turn_kind = &"draw"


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


## THE CLASS FROM THE CLASS'S SIDE: as each part of it begins for you, and whenever you have walked round behind the board (strangers'
## first picture of your turn was the back of it: no stools, no drawing, not even yourself, 2026-12-31).
const OPENS := 2.6
var _behind := false


func play_shot() -> Array:
	if part_now != &"quiz" or pads.size() < 3:
		return []
	var from := ((player.global_position - board_at) * Vector3(1, 0, 1)).dot(board_way)
	_behind = from < (1.5 if _behind else 0.7)
	if play_t > OPENS and not _behind:
		return []
	shot_fades = false
	var look := board_at.lerp(pads[1], 0.45) + Vector3(0, 0.9, 0)
	return [on_ground(pads[1] + board_way * 4.6) + Vector3(0, 3.6, 0), look]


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
	if turn_kind == &"punch" and lover == null:
		StageActor.may_stand(lover_id)
	if part_now != &"quiz":
		st_t += delta
		if part_now == &"draw":
			_draw(delta)
		else:
			_punch(delta)
		return
	cool = maxf(0.0, cool - delta)
	_keep_post(delta)
	if _then > 0.0:
		_then -= delta
		if _then <= 0.0:
			if stars >= quiz.size() + 1:
				_class_out()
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
	var still := question >= 0 and quiz[question] == &"count"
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
	return part_now == &"quiz" and cool <= 0.0 and _then <= 0.0 and peek <= 0.0 and mixes <= 0 and _on_pad() >= 0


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
	if part_now != &"quiz":
		return
	if quiz[question] == &"memory" or quiz[question] == &"mixed":
		if quiz[question] == &"mixed":
			shown.visible = false
		for i in 3:
			_uncover(i)
		lids.clear()
		peek = PEEK


func make_easier() -> void:
	if part_now != &"quiz":
		return  # (`eased`: dots nearer to a hit; they come at each other slower.)
	# The right pad's ring glows brighter.
	for i in 3:
		pad_rings[i].scale = Vector3(1.0, 1.0, 1.0) if i == right else Vector3(0.6, 1.0, 0.6)


func act_word() -> String:
	return "Pick"


func count() -> String:
	if phase != &"play":
		return ""
	if part_now == &"draw":
		return "%d/%d" % [mini(shape_i, shapes.size()), shapes.size()]
	return "%d/%d" % [clampi(question, 0, quiz.size()), quiz.size()] if part_now == &"quiz" else ""


func task() -> String:
	if part_now == &"draw":
		return "Run from dot to dot" if shape_i == 0 else "Run the shape on the board"
	if part_now == &"punch":
		return "Watch them drink" if st in [&"set", &"sip", &"smit"] else "Stand between the two ponies"
	if peek > 0.0:
		return "Remember which stool has what"
	if mixes > 0:
		return "Watch the presents move"
	match quiz[question] if question >= 0 and question < quiz.size() else &"same":
		&"shadow":
			return "Match the shadow with E"
		&"count":
			return "Find the same number with E"
		&"memory", &"mixed":
			return "Pick the matching present: E"
	return "Press E at the matching stool"


func bot(want_win: bool) -> Dictionary:
	if not _set_up:
		return {}
	if phase != &"play":
		return {"to": player.global_position}
	if part_now == &"draw":
		return _bot_draw(want_win)
	if part_now == &"punch":
		return _bot_punch(want_win)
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
	if quiz[question] == &"count":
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
	var q: StringName = quiz[question] if question >= 0 else &"same"
	if q == &"count":
		_ask_count(kind)
		return
	shown = _item(kind)
	shown.global_position = board_at + Vector3(0, 1.8, 0) + board_way * 0.4
	shown.scale = Vector3(1.6, 1.6, 1.6)
	if q == &"shadow":
		# (All of it: a tint left its own colors in it, and it was no shadow.)
		var dark := StandardMaterial3D.new()
		dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		dark.albedo_color = Color(0.05, 0.04, 0.12)
		for m: MeshInstance3D in shown.find_children("*", "MeshInstance3D", true, false):
			m.material_override = dark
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
	if quiz[question] == &"mixed":
		mixes = by_tier(3, 4, 5) + (2 if question == quiz.size() - 1 else 0)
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


# --- class is out ---------------------------------------------------------------------------------------

var st: StringName = &""
var st_t := 0.0
var yard := Vector3.ZERO


func _go(to: StringName) -> void:
	st = to
	st_t = 0.0


func can_ask() -> bool:
	return part_now == &"quiz" and super()


func stands_back() -> float:
	return 0.0 if part_now == &"quiz" else 7.5


## The stools away, and the grass is hers.
func _class_out() -> void:
	part_now = turn_kind
	for i in 3:
		if pad_items[i] != null:
			pad_items[i].queue_free()
			pad_items[i] = null
		pad_rings[i].visible = false
		puff(pads[i] + Vector3(0, 0.6, 0), 1.6, Color(1, 1, 1, 0.9))
	for n in get_children():
		if n is Node3D and n.has_meta(&"prop") and n.get_meta(&"prop") == &"stool":
			n.queue_free()
	for l in lids:
		if is_instance_valid(l):
			l.queue_free()
	lids.clear()
	if shown != null:
		shown.queue_free()
		shown = null
	yard = pads[1] + board_way * 0.8
	if turn_kind == &"draw":
		say("Art class! You're the chalk!")
		_go(&"wipe")
	else:
		say("Recess! Ooh, who made punch?")
		_go(&"set")


# --- the chalk --------------------------------------------------------------------------------------------

## One line each, x right and y up as on the board, about one across.
const HEART: Array[Vector2] = [Vector2(0, -0.95), Vector2(-0.55, -0.4), Vector2(-0.98, 0.2), Vector2(-0.8, 0.75), Vector2(-0.35, 0.8), Vector2(0, 0.4),
	Vector2(0.35, 0.8), Vector2(0.8, 0.75), Vector2(0.98, 0.2), Vector2(0.55, -0.4)]
const FISH: Array[Vector2] = [Vector2(-1.05, 0.0), Vector2(-0.45, 0.55), Vector2(0.25, 0.4), Vector2(0.95, -0.55), Vector2(0.95, 0.55), Vector2(0.25, -0.4), Vector2(-0.45, -0.55)]
const HOUSE: Array[Vector2] = [Vector2(-0.75, -0.8), Vector2(-0.75, 0.15), Vector2(0.0, 0.9), Vector2(0.75, 0.15), Vector2(0.75, -0.8)]
const STAR5: Array[Vector2] = [Vector2(-0.6, -0.8), Vector2(0.0, 1.0), Vector2(0.6, -0.8), Vector2(-0.97, 0.31), Vector2(0.97, 0.31)]
const BOLT: Array[Vector2] = [Vector2(-0.1, 1.0), Vector2(-0.6, 0.0), Vector2(-0.05, 0.0), Vector2(-0.3, -1.0), Vector2(0.6, 0.2), Vector2(0.05, 0.2), Vector2(0.5, 1.0)]
const CUP: Array[Vector2] = [Vector2(-0.8, 0.55), Vector2(-0.5, -0.8), Vector2(0.5, -0.8), Vector2(0.8, 0.55), Vector2(0.4, 0.95), Vector2(0.0, 0.6), Vector2(-0.4, 0.95)]
const EASY := [HEART, HOUSE]
const HARDER := [FISH, CUP]
const HARDEST := [STAR5, BOLT]
## What she takes them for.
const TITLES := {"HEART": "A strawberry! Lovely!", "HOUSE": "A barn! With a pointy hat!", "FISH": "It's... Gummy! Isn't it?", "CUP": "A cupcake! I'm hungry now.",
	"STAR5": "A star! For a star.", "BOLT": "A... very nervous snake!"}
const BIG := 3.7
const NEAR := 0.8
var shape: Array[Vector2] = []
var shapes: Array = []
var shape_i := 0
var dots: Array[Vector3] = []
var dot_cues: Array[Decal] = []
## The dots you have been to; the first is gone back to at the end.
var dot_i := 0
var drawn: Array[Vector3] = []
var _marks_at: Array[int] = []
var _line_mesh: MeshInstance3D
var _board_mesh: MeshInstance3D
var _off_dot := -1


func _draw(delta: float) -> void:
	_keep_post(delta)
	match st:
		&"wipe":
			if st_t > 1.3:
				shapes = [EASY.pick_random(), HARDER.pick_random(), HARDEST.pick_random()]
				_set_shape()
		&"draw":
			_chalk(delta)
		&"look":
			if st_t > 1.7:
				shape_i += 1
				if shape_i < shapes.size():
					_set_shape()
				else:
					win()


static func _chalk_stuff() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.98, 0.98, 0.95)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _on_grass(v: Vector2) -> Vector3:
	# (As you see it from the class's side of the yard, facing her board.)
	return on_ground(yard + Vector3.UP.cross(board_way) * v.x * BIG - board_way * v.y * BIG)


func _set_shape() -> void:
	shape.assign(shapes[shape_i])
	dots.clear()
	for d in dot_cues:
		d.queue_free()
	dot_cues.clear()
	drawn.clear()
	_marks_at.clear()
	dot_i = 0
	_off_dot = -1
	for i in shape.size():
		var at := _on_grass(shape[i])
		dots.append(at)
		var d := ground_cue(at, Color(1.0, 0.85, 0.3), 0.62, 1.2)
		d.visible = false
		dot_cues.append(d)
	if _line_mesh != null:
		# (The last picture blows off.)
		_line_mesh.queue_free()
		for i in 5:
			puff(yard + Vector3(randf_range(-2, 2), 0.3, randf_range(-2, 2)), 1.8, Color(1, 1, 1, 0.7), 0.6, 0.8)
	_line_mesh = MeshInstance3D.new()
	_line_mesh.mesh = ImmediateMesh.new()
	_line_mesh.material_override = _chalk_stuff()
	_line_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_line_mesh)
	_on_board()
	scene_cue(&"pop_up", -6.0, 1.3)
	sound(&"ui_page", board_at)
	_go(&"draw")
	if shape_i == 1:
		say("Now without my help!")
	elif shape_i == 2:
		say("And now without the dots!")


## Hers, on the board, a gold star where it begins.
func _on_board() -> void:
	if _board_mesh == null:
		_board_mesh = MeshInstance3D.new()
		_board_mesh.mesh = ImmediateMesh.new()
		_board_mesh.material_override = _chalk_stuff()
		_board_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_board_mesh)
		shown = _star_mesh()
		shown.scale = Vector3.ONE * 0.5
	var mid := board_at + Vector3(0, 1.72, 0) + board_way * 0.22
	var right_way := Vector3.UP.cross(board_way).normalized()
	var pts: Array[Vector3] = []
	for i in shape.size() + 1:
		var v := shape[i % shape.size()]
		pts.append(mid + right_way * v.x * 0.62 + Vector3(0, v.y * 0.62, 0))
	_strip(_board_mesh.mesh as ImmediateMesh, pts, 0.045, board_way)
	shown.global_position = pts[0] + board_way * 0.06


## A chalk line through `pts`, `half` either side, flat to `up`.
func _strip(m: ImmediateMesh, pts: Array[Vector3], half: float, up: Vector3) -> void:
	m.clear_surfaces()
	if pts.size() < 2:
		return
	m.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in pts.size() - 1:
		var on := pts[i + 1] - pts[i]
		if on.length_squared() < 0.0001:
			continue
		var out := on.normalized().cross(up).normalized() * half
		var over := on.normalized() * half * 0.7
		var q: Array[Vector3] = [pts[i] - out - over, pts[i] + out - over, pts[i + 1] + out + over, pts[i + 1] - out + over]
		for k: int in [0, 1, 2, 0, 2, 3]:
			m.surface_add_vertex(q[k])
	m.surface_end()


func _closed() -> bool:
	return dot_i > shape.size()


func _chalk(_delta: float) -> void:
	var p := player.global_position
	if not pony.call("is_dashing"):
		pony_face(p)
	var n := shape.size()
	for i in n:
		# First they light one after another; then all alike; then not at all, but the first and those you have.
		var done_with := i < dot_i and not (i == 0 and dot_i == n)
		dot_cues[i].visible = not done_with and (shape_i < 2 or dot_i == 0 and i == 0 or dot_i == n and i == 0 or eased)
		var next := i == dot_i % n
		var bright := 2.0 + 0.8 * sin(t * 6.0) if next and (shape_i == 0 or dot_i == 0 or dot_i == n) else 0.6
		dot_cues[i].emission_energy = bright
	if dot_i > 0 and (drawn.is_empty() or flat(drawn[-1], p) > 0.22):
		drawn.append(on_ground(p) + Vector3(0, 0.05, 0))
		_strip(_line_mesh.mesh as ImmediateMesh, drawn, 0.13, Vector3.UP)
		if drawn.size() % 4 == 0:
			puff(p + Vector3(0, 0.15, 0), 0.5, Color(1, 1, 1, 0.8), 0.25, 0.4)
	var want := dot_i % n
	var reach := NEAR * (1.35 if shape_i == 2 else 1.0) * (1.4 if eased else 1.0)
	if flat(p, dots[want]) < reach:
		dot_i += 1
		_marks_at.append(drawn.size())
		_off_dot = -1
		sound(StringName("dig_gem_%d" % clampi(dot_i, 1, 9)), p)
		glint(p + Vector3(0, 1.2, 0), Color(1.0, 0.9, 0.5))
		if _closed():
			_admired()
		return
	if dot_i == 0:
		return
	# Straight over to one that is not next: rubbed out, back to the last that was right. (On the way to the next one, or still by
	# the last, it is only a line that wobbles.)
	for i in n:
		if i == want or i == dot_i - 1 or i == _off_dot or i < dot_i:
			continue
		var on_way := Geometry3D.get_closest_point_to_segment(dots[i], dots[dot_i - 1], dots[want])
		if flat(p, dots[i]) < 0.6 and flat(on_way, dots[i]) > 1.1:
			_off_dot = i
			drawn.resize(mini(drawn.size(), _marks_at[-1]))
			drawn.append(on_ground(dots[dot_i - 1]) + Vector3(0, 0.05, 0))
			_strip(_line_mesh.mesh as ImmediateMesh, drawn, 0.13, Vector3.UP)
			puff(p + Vector3(0, 0.4, 0), 1.4, Color(1, 1, 1, 0.9))
			scene_cue(&"vs_scratch", -8.0)
			glint(dots[want] + Vector3(0, 0.8, 0), Color(1.0, 0.85, 0.35))
			pony_act(&"shake")
			if misses < 2:
				say("Look at the board, dear!")
			fail()
			return


## What a picture. What is it?
func _admired() -> void:
	var name := ""
	for k: String in ["HEART", "HOUSE", "FISH", "CUP", "STAR5", "BOLT"]:
		if get_script().get_script_constant_map()[k] == shapes[shape_i]:
			name = k
	for i in dots.size():
		var tw := create_tween()
		tw.tween_interval(0.06 * i)
		tw.tween_callback(burst.bind(dots[i] + Vector3(0, 0.3, 0), Color(1.0, 0.9, 0.5), 5, 0.0))
		dot_cues[i].visible = false
	scene_cue(&"okay_sparkle", -3.0)
	pony_act(&"hop")
	_star_again()
	if shape_i == shapes.size() - 1:
		# (She is a teacher. Whatever it is, it goes on the wall.)
		say("It's ME! I'm hanging it up!" if misses < 2 else "It's... a potato! A plus!")
	else:
		say(TITLES[name])
	_go(&"look")


func _star_again() -> void:
	for p in pupils:
		if is_instance_valid(p):
			var y := ground(p.global_position.x, p.global_position.z)
			var tw := p.create_tween()
			tw.tween_property(p, "position:y", y + 0.45, 0.15).set_ease(Tween.EASE_OUT)
			tw.tween_property(p, "position:y", y, 0.17).set_ease(Tween.EASE_IN)


func _bot_draw(want_win: bool) -> Dictionary:
	if st != &"draw":
		return {"to": Vector3.INF}
	var n := shape.size()
	if not want_win and dot_i > 0:
		return {"to": dots[(dot_i + 1) % n]}
	return {"to": dots[dot_i % n], "eyes": board_at + Vector3(0, 1.7, 0) if shape_i > 0 else dots[dot_i % n]}


# --- the punch --------------------------------------------------------------------------------------------

const LOVERS: Array[StringName] = [&"caramel", &"braeburn", &"drwhooves", &"soarin", &"nightlight"]
const LOVE := Color(0.78, 0.35, 0.95)
const FAR := 3.4
const KISS := 1.7
var lover_id: StringName = &""
var lover: StageActor
var glasses: Array[Node3D] = []
var sand: Node3D
var apart := 0.0
var apart_need := 16.0
var ang := 0.0
var gap := FAR
var _turn := 1.0
var _turn_t := 2.0
var _heart: Sprite3D
var _heart_t := 0.0
var _mooned := false
var _pay := false


func _spot_of(i: int) -> Vector3:
	var out := board_way.cross(Vector3.UP).rotated(Vector3.UP, ang) * gap
	return on_ground(yard + (out if i == 0 else -out))


## Does your body stand in the line of their eyes?
func between() -> bool:
	var a := pony.global_position
	var b := lover.global_position
	var p := on_ground(player.global_position)
	var q := Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), Vector2(a.x, a.z), Vector2(b.x, b.z))
	return q.distance_to(Vector2(p.x, p.z)) < 0.72 * (1.35 if eased else 1.0) and flat(p, a) > 0.5 and flat(p, b) > 0.5


func _punch(delta: float) -> void:
	match st:
		&"set":
			if glasses.is_empty():
				apart_need = by_tier(14.0, 17.0, 20.0)
				model(&"picnic_blanket", on_ground(yard) + Vector3(0, 0.02, 0), 0.9, board_way)
				var pot := model(&"flower_pot", on_ground(yard) + Vector3(0, 0.05, 0), 0.8)
				tint(pot, Color(0.35, 0.7, 0.9))
				for i in 2:
					glasses.append(model(&"vp_cup", on_ground(yard + board_way.cross(Vector3.UP) * (0.7 - 1.4 * i)) + Vector3(0, 0.05, 0), 1.3))
				gap = 1.9
				pony_to(_spot_of(0), 5.0)
			if lover == null and st_t > 0.4 and StageActor.may_stand(lover_id):
				lover = StageActor.spawn(self, lover_id, _spot_of(1) - board_way.cross(Vector3.UP) * 3.0)
				lover.express(&"happy", 0.0)
				lover.clip(&"trot")
			if lover != null:
				lover.global_position = on_ground(lover.global_position.move_toward(_spot_of(1), 3.0 * delta))
				lover.face(_spot_of(0))
				if flat(lover.global_position, _spot_of(1)) < 0.1 and st_t > 2.0:
					lover.clip(&"idle")
					pony_face(lover.global_position)
					say("Cheers!")
					_go(&"sip")
		&"sip":
			for i in 2:
				var who: Vector3 = (pony if i == 0 else lover).global_position
				var to := who.lerp(yard, 0.36) + Vector3(0, 1.25, 0)
				glasses[i].global_position = glasses[i].global_position.lerp(to, 1.0 - exp(-6.0 * delta))
				glasses[i].rotation.x = 0.9 * smoothstep(0.7, 1.1, st_t)
			if st_t > 0.9 and st_t - delta <= 0.9:
				scene_cue(&"lb_gulp", -3.0)
			if st_t > 1.7:
				for g in glasses:
					if not is_instance_valid(g):
						continue
					puff(g.global_position, 0.9, Color(LOVE, 0.9))
					g.queue_free()
				_smitten()
				say("Hello, you shmoopy-doo.")
				_go(&"smit")
		&"smit":
			_gaze(delta)
			if st_t > 1.6:
				sand = model(&"hourglass", on_ground(yard) + Vector3(0, 4.3, 0), 1.0)
				say("...Get BETWEEN us! Please!")
				gap = FAR
				_go(&"apart")
		&"apart":
			_keep_apart(delta)
		&"over":
			if not _pay and st_t > 1.0:
				_pay = true
				if misses == 0:
					say("Did you... hold my hoof?")
				else:
					say("Not a word to the class.")
				pony_act(&"startle")
				lover.express(&"oh", 0.1)
			if st_t > 2.6 and not _mooned:
				_mooned = true
				# (And next day they did it on purpose. "Hearts and Hooves Day".)
				if misses > 1:
					say("...Shmoopy-doo! Ha! Your FACE!")
					pony_act(&"laugh")
				else:
					say("Who made that punch?!")
				lover.express(&"laugh", 0.1)
				lover.clip(&"laugh")
				_star_again()
			if st_t > 4.0:
				win()


func _smitten() -> void:
	show_mood(&"coy", 60.0)
	lover.express(&"shy", 0.1)
	scene_cue(&"g3_bless", -6.0, 1.2)
	burst(yard + Vector3(0, 1.7, 0), LOVE, 14, 0.1)
	if _heart == null:
		_heart = glow_sprite(&"heart", yard + Vector3(0, 1.7, 0), 1.1, LOVE)


## The heart over the middle, as big as they are near.
func _gaze(_delta: float) -> void:
	var mid := (pony.global_position + lover.global_position) * 0.5
	_heart.global_position = mid + Vector3(0, 1.7, 0)
	_heart.visible = true
	_heart.scale = Vector3.ONE * lerpf(1.6, 0.7, clampf((gap - KISS) / (FAR - KISS), 0.0, 1.0)) * (1.0 + 0.12 * sin(t * 9.0))


func _keep_apart(delta: float) -> void:
	var shut := between()
	var quick: float = by_tier(0.75, 0.95, 1.15) * (0.75 if eased else 1.0) * (1.0 + 0.35 * apart / apart_need)
	_turn_t -= delta
	if shut:
		# Round you they go, to see past; now one way, now the other.
		if _turn_t <= 0.0:
			_turn_t = randf_range(1.3, 2.7)
			_turn = -_turn if randf() < 0.6 else _turn
			(lover as StageActor).express([&"worried", &"shy", &"sad"].pick_random(), 0.15)
		gap = move_toward(gap, FAR, delta * 1.1)
		apart += delta
		_heart.visible = false
		_heart_t = 0.0
	else:
		gap = move_toward(gap, 0.0, delta * quick * 1.25)
		_gaze(delta)
		_heart_t -= delta
		if _heart_t <= 0.0:
			_heart_t = 0.5
			scene_cue(&"ly_%d" % clampi(int((FAR - gap) * 4.0), 0, 6), -8.0)
			hearts(1)
	ang += _turn * quick * delta * (0.75 if shut else 0.25)
	var him := _spot_of(1)
	lover.global_position = on_ground(lover.global_position.move_toward(him, 5.0 * delta))
	lover.face(pony.global_position)
	lover.clip(&"trot" if shut else &"walk")
	# (She walks there on her own legs, a stride ahead of where she is to be.)
	var ahead := on_ground(yard + (_spot_of(0) - yard).rotated(Vector3.UP, _turn * 0.18))
	pony_to(ahead, 4.0)
	# The sand runs while they do not see each other, and stands when they do.
	sand.rotation.y += delta * (1.5 if shut else 0.0)
	sand.rotation.z = 0.0 if shut else 0.12 * sin(t * 20.0)
	sand.scale = Vector3.ONE * (1.0 + 0.25 * maxf(0.0, sin(t * 5.0)) * (1.0 if shut else 0.0))
	if int(apart / apart_need * 8.0) != int((apart - (delta if shut else 0.0)) / apart_need * 8.0):
		var k := int(apart / apart_need * 8.0)
		sound(StringName("dig_gem_%d" % clampi(k, 1, 9)), sand.global_position)
		var s := _star_mesh()
		s.global_position = sand.global_position + Vector3(sin(k * TAU / 8.0), cos(k * TAU / 8.0), 0).rotated(Vector3.UP, atan2(board_way.x, board_way.z)) * 1.15
		s.scale = Vector3.ONE * 0.55
	if gap < KISS and flat(pony.global_position, lover.global_position) < KISS * 2.0 + 0.4:
		# Nose to nose. All over again.
		for i in 3:
			hearts(4)
		burst(_heart.global_position, LOVE, 16, 0.15)
		scene_cue(&"pinkie_squeak", -6.0, 0.8)
		_smitten()
		gap = FAR
		apart = maxf(0.0, apart - by_tier(1.5, 2.5, 3.5))
		pony.global_position = _spot_of(0)
		lover.global_position = _spot_of(1)
		if misses < 3:
			say(["Shmoopy-doo!", "Sugar bear!", "Who's my cutie-patootie?"][misses])
		fail()
		return
	if apart >= apart_need:
		burst(sand.global_position, LOVE, 18, 0.12)
		sand.visible = false
		_heart.visible = false
		scene_cue(&"ip_bell", -3.0)
		pony_to(pony.global_position, 1.0)
		pony_face(lover.global_position)
		lover.clip(&"idle")
		lover.express(&"dazed", 0.1)
		show_mood(&"dazed", 1.2)
		_go(&"over")


func _bot_punch(want_win: bool) -> Dictionary:
	if st != &"apart":
		return {"to": yard + board_way * 1.4}
	if not want_win:
		return {"to": yard + board_way.rotated(Vector3.UP, ang) * 4.0}
	return {"to": (pony.global_position + lover.global_position) * 0.5}
