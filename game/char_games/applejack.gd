extends "res://char_games/char_game.gd"
## APPLEJACK: applebucking. The apples ripen one at a time (green -> glowing red); buck the
## trunk from her spot while one is red and it drops for her. Buck on all green and only leaves
## come down (a soft miss). Four apples.
## SHOW: she trots to the trunk ring, waits for the red one, bucks, it drops, she munches it.
## PLAY: stand in the ring, E bucks.

const NEED := 4
const GREEN := Color(0.55, 0.78, 0.25)
const RED := Color(0.95, 0.12, 0.1)

var tree := Vector3.INF
var ring_at := Vector3.ZERO
var watch_at := Vector3.ZERO
var ring: Node3D
var apples: Array[MeshInstance3D] = []
var homes: Array[Vector3] = []
var ripe := -1
var ripe_left := 0.0
var ripe_len := 1.5
var gap := 1.8
var gap_left := 1.0
var cool := 0.0
var got := 0
var _shown := 0
var _bot_tog := false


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
	var her: Vector3 = pony.global_position if pony != null else Vector3.ZERO
	if world != null and world.has_method("tree_near"):
		# Near enough to see from where you met her (G8: a tree 40 m off took her out of sight).
		tree = world.call("tree_near", her, 16.0)
	if tree == Vector3.INF:
		# No orchard tree here: plant one of her own beside her.
		tree = open_spot(her + Vector3(4, 0, 3), 2.0)
		prop(&"cylinder", Vector3(0.7, 3.0, 0.7), Color(0.45, 0.3, 0.18), tree + Vector3(0, 1.5, 0))
		prop(&"sphere", Vector3(4.0, 3.2, 4.0), Color(0.25, 0.55, 0.2), tree + Vector3(0, 3.8, 0))
	# Her bucking spot is on the side of the trunk the player comes from.
	var side := player.global_position - tree if player != null else Vector3(-1, 0, 0)
	side.y = 0.0
	side = side.normalized() if side.length() > 0.1 else Vector3(-1, 0, 0)
	ring_at = open_spot(tree + side * 1.5, 0.5, 3.0)
	watch_at = open_spot(tree + side * 2.6 + side.cross(Vector3.UP) * 2.4, 0.6)
	ring = marker(ring_at, Color(1.0, 0.85, 0.3))
	# Five apples hang on the near side of the crown, low enough to see from the ring.
	for i in 5:
		var a := deg_to_rad(-48.0 + i * 24.0)
		var dir := side.rotated(Vector3.UP, a)
		var h := 2.65 + 0.35 * float(i % 2)
		var p := tree + dir * 1.75 + Vector3(0, h, 0)
		homes.append(p)
		apples.append(prop(&"sphere", Vector3(0.36, 0.36, 0.36), GREEN, p, 0.4))
	pony_to(ring_at, 4.0)


func demo(_d: float, st: float) -> void:
	if _shown == 0 and st >= 3.2:
		_shown = 1
		pony_face(tree)
		_ripen(2)
	elif _shown == 1 and st >= 4.2:
		_shown = 2
		_buck_fx()
		pony_act(&"rear")
		_drop(2, ring_at)
		say("Yee-haw!")
	elif _shown == 2 and st >= 5.4:
		_shown = 3
		pony_act(&"nod")
	elif _shown == 3 and st >= 6.2:
		_shown = 4
		pony_to(watch_at, 4.0)


func start_play() -> void:
	ripe = -1
	gap_left = 0.8
	pony_face(tree)


func step(delta: float, _dist: float) -> void:
	cool = maxf(0.0, cool - delta)
	if pony != null and flat(pony.global_position, watch_at) < 0.8:
		pony_face(ring_at)
	if ripe >= 0:
		ripe_left -= delta
		if ripe_left <= 0.0:
			_unripen()
			gap_left = gap
	else:
		gap_left -= delta
		if gap_left <= 0.0:
			_ripen(randi() % apples.size())
	# The red one pulses so it is hard to miss.
	if ripe >= 0:
		var s := 1.35 + 0.12 * sin(play_t * 12.0)
		apples[ripe].scale = Vector3(s, s, s)


func can_act() -> bool:
	if not _set_up:
		return false
	return cool <= 0.0 and player != null and flat(player.global_position, ring_at) < 1.3


func act() -> void:
	cool = 0.6
	if player.has_method("play_once"):
		player.call("play_once", &"rear")
	_buck_fx()
	if ripe >= 0:
		var i := ripe
		ripe = -1
		_drop(i, pony.global_position if pony != null else ring_at)
		got += 1
		gap_left = gap
		sound(&"forage_pick")
		if got >= NEED:
			win()
		else:
			pony_act(&"nod")
		return
	# All green: only leaves rain down.
	for k in 6:
		var leaf := prop(&"box", Vector3(0.12, 0.03, 0.18), Color(0.3, 0.6, 0.2),
			tree + Vector3(randf_range(-1.6, 1.6), 2.6, randf_range(-1.6, 1.6)))
		var tw := leaf.create_tween()
		tw.tween_property(leaf, "global_position:y", ground(leaf.global_position.x, leaf.global_position.z) + 0.05, 1.2)
		tw.tween_callback(leaf.queue_free)
	pony_act(&"shake")
	fail()


func reset_round() -> void:
	if ripe >= 0:
		_unripen()
	gap_left = gap


func make_easier() -> void:
	ripe_len = 3.0
	gap = 0.6
	ring.scale = Vector3(1.4, 1.0, 1.4)


func bot(want_win: bool) -> Dictionary:
	if not _set_up:
		return {}
	var at := flat(player.global_position, ring_at) < 1.0
	var press := false
	if at and phase == &"play":
		if want_win:
			press = ripe >= 0 and ripe_left < ripe_len - 0.25
		else:
			_bot_tog = not _bot_tog
			press = ripe < 0 and _bot_tog
	return {"to": ring_at, "act": press, "look": tree + Vector3(0, 2.6, 0) if at else Vector3.INF}


# --- pieces ---------------------------------------------------------------------------

func _ripen(i: int) -> void:
	ripe = i
	ripe_left = ripe_len
	_tint(apples[i], RED, 2.2)
	sound(&"sparkle", apples[i].global_position)


func _unripen() -> void:
	if ripe < 0:
		return
	_tint(apples[ripe], GREEN, 0.4)
	apples[ripe].scale = Vector3.ONE
	ripe = -1


func _tint(m: MeshInstance3D, c: Color, glow: float) -> void:
	var mat := m.material_override as StandardMaterial3D
	mat.albedo_color = c
	mat.emission_enabled = true
	mat.emission = c
	mat.emission_energy_multiplier = glow


## The whole crown shivers: every apple jiggles.
func _buck_fx() -> void:
	sound(&"delivery_thud", tree)
	for i in apples.size():
		var a := apples[i]
		var tw := a.create_tween()
		tw.tween_property(a, "global_position", homes[i] + Vector3(0.12, 0, 0.0), 0.06)
		tw.tween_property(a, "global_position", homes[i] - Vector3(0.12, 0, 0.0), 0.08)
		tw.tween_property(a, "global_position", homes[i], 0.06)


## The apple drops, rolls to her hooves, she eats it; a fresh green one grows back.
func _drop(i: int, to: Vector3) -> void:
	var a := apples[i]
	var home := homes[i]
	var fallen := prop(&"sphere", Vector3(0.36, 0.36, 0.36), RED, home, 1.0)
	a.visible = false
	_tint(a, GREEN, 0.4)
	a.scale = Vector3.ONE
	var g := on_ground(home) + Vector3(0, 0.18, 0)
	var feet := on_ground(to) + Vector3(0, 0.18, 0)
	var tw := fallen.create_tween()
	tw.tween_property(fallen, "global_position", g, 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(fallen, "global_position", feet, 0.5)
	tw.tween_property(fallen, "scale", Vector3.ZERO, 0.5)
	tw.tween_callback(fallen.queue_free)
	tw.tween_callback(func() -> void:
		if is_instance_valid(a):
			a.visible = true)
