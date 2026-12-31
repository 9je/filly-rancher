extends "res://char_games/char_game.gd"
## OCTAVIA: the cellist, and you draw her bow. She has lost it (encounters/scenes/octavia_hi.gd): it lies in
## the grass, and you bring it to her in your mouth. Then a thread of light ties you to it, and as you gallop
## to and fro before her you pull it over her strings. A pool of light keeps the time: gallop with it and her
## cello sings; fall out of it and the bow squeals, and it waits for you right there: what you have played you
## keep (owner 2026-12-26, "still a bit too hard and jank": a note was lost, and the light jumped back to where that note began). A gold note stands on the grass where the light will turn.
## Three phrases, sixteen notes on her score: long strokes; quick ones, of no two lengths; and round and round
## her. She plays until somepony cries, and they do: at the end of each phrase one of her four listeners is
## moved to tears (a sniffle, a hanky, hearts, a nose blown), and at the end they all are.
## THE PACE: the bow has some pull to it. While you draw it your gallop is a tenth over the speed of the
## light (_pace()), so a key held down keeps up with it, and what is left to do is to turn when it turns.
## (Playtest 2026-12-24, "doesn't make sense and is kinda hard cuz jank": the light went at 2 to 5 m/s and you
## at 7.8, so you tapped and overshot; the camera swung with you; the listeners looked hurt.)

const LookHere := preload("res://world/look_here.gd")
const CelloPlay := preload("res://world/cello_play.gd")
const ScoreSheet := preload("res://world/score_sheet.gd")
const CrittersScript := preload("res://encounters/critters.gd")
const Kit := preload("res://world/pose_kit.gd")
const TuningScript := preload("res://systems/tuning.gd")
const PIECE := preload("res://assets/audio/scenes/recital/piece.ogg")
const GOLD := Color(1.0, 0.82, 0.35)
const DARK := Color(0.36, 0.26, 0.52)
## Those of the phrase you are in.
const NEXT := Color(0.8, 0.68, 1.0)
const LINE := 3.4
const ROUND := 3.3
const SEATS := 4.9
const SEAT_UP := 0.54
const STAFF_W := 7.0
## Who goes at the end of each phrase: somepony across from where it leaves you standing.
const WHO: Array[int] = [1, 0, 2]
## How far off her bow lies, and how near her you bring it.
const LOST := 6.8
const HAND_OVER := 2.9
## How long you may be out of the light before the note is lost (a little longer after each you lose, twice).
const GRACE := 1.2
## Her score at the last slip.
## The strokes: where each ends (metres along the line; in the last phrase, degrees round her). Each phrase
## begins where the one before it ended.
const LEGATO: Array[float] = [-3.2, 3.2, -3.2, 3.2]
const ALLEGRO: Array[float] = [0.4, 3.0, -3.2, -0.6, -3.2, 2.6, 0.0]
const ROUNDS: Array[float] = [180.0, 70.0, 290.0, 200.0, 360.0]
## How fast the light goes in each (m/s), and the seconds it takes to get going, or to stop.
const CRUISE: Array[float] = [3.6, 4.3, 4.2]
const RAMP := 0.22
## From stepping into the light until it goes.
const COUNT_IN := 0.35
## And then it gets under way: a pull you can feel before it runs (2026-12-24: it was off at full speed a third of a second
## after you stepped in, so whoever had stopped there lost the next note, and the next: 24 in one game).
const EASE_IN := 0.9
var _since := 0.0


func _going() -> float:
	return lerpf(0.4, 1.0, smoothstep(0.0, EASE_IN, _since - COUNT_IN))


## The bright rim of a ground cue, in shares of its radius: that is where the light ends.
const RIM := 0.86

var _built := false
var dir := Vector3(0, 0, 1)
var right := Vector3(1, 0, 0)
var home := Vector3.ZERO
var cello_at := Vector3.ZERO
## The floor under her, with her cello and her bow on it, and how she holds them (world/cello_play.gd).
var stand: Node3D
var cello: Node3D
var bow: Node3D
var playing_it: SkeletonModifier3D
var _up := 0.0
var _down := false
var _tries := 0
## &"find" her bow, &"bring" it, she &"teach"es, you &"play".
var st: StringName = &""
var found := false
## The bow in the grass, then in your mouth.
var lost: Node3D
var lost_at := Vector3.ZERO
var lost_cue: Decal
var teach_t := 0.0
var light: Decal
## Where the light goes next, small and smaller, as far as its next turn.
var ahead: Array[Decal] = []
## The note that stands where it turns.
var mark: Node3D
var turn_at := Vector3.INF
var thread: MeshInstance3D
var lamps: Array[Node3D] = []
var staff_c := Vector3.ZERO
## The front row: {node, seat, way, hanky, moved, t}
var row: Array[Dictionary] = []
var piece: AudioStreamPlayer3D
var phrase_i := 0
## Seconds into this phrase; it waits for you to step in.
var bar_t := 0.0
var playing := false
var out_t := 0.0
var rest := 0.0
var good := 0
var pool := 1.2
var tempo := 1.0
var _sweet := 0.0
var _said := 0
var _pulled := 0.0
var _paced := false
var _drift := 0.0
var _glint := 0.0
var _your_sk: Skeleton3D
var _legs_of := {}
var _done_t := -1.0
var _left := 180.0
var _right := 180.0
var _dipped := false


func _init() -> void:
	replayable = true
	shot_fades = false


func begin() -> void:
	timeout = 60.0
	show_seconds = 3.4
	pool = by_tier(1.6, 1.45, 1.3)
	tempo = by_tier(0.92, 0.97, 1.05)


func arena_size() -> float:
	return 6.0


func _process_game(delta: float, dist: float) -> void:
	if not _built:
		# (A part of it a frame: all of it in one was 20 to 44 ms.)
		[_build, _build_score, _build_light, _build_row][_step].call()
		_step += 1
		_built = _step > 3
		super(delta, INF)
		return
	_hold(delta)
	_listen(delta)
	_hold_lost(delta)
	if not seen_done:
		_stage_view()
	super(delta, dist)
	_pace()
	_draw_thread()


var _step := 0

func _build() -> void:
	if pony != null:
		pony.set(&"scene_hold", true)
	home = arena(arena_size())
	if flat(home, pony.global_position) > 0.5:
		pony_to(home, 6.0)
	var to_p := (player.global_position - home) * Vector3(1, 0, 1)
	dir = to_p.normalized() if to_p.length() > 0.5 else Vector3(0, 0, 1)
	# The way with the most open grass before her.
	var most := -1
	var first := dir
	for turn: float in [0.0, 0.4, -0.4, 0.8, -0.8, 1.3, -1.3, 2.0, -2.0, PI]:
		var d := first.rotated(Vector3.UP, turn)
		var n := 0
		for x: float in [-3.0, -1.5, 0.0, 1.5, 3.0]:
			for out: float in [LINE, LINE + 2.5]:
				n += 1 if is_open(home + d * out + d.cross(Vector3.UP) * x, 0.7) else 0
		if n > most:
			most = n
			dir = d
		if n == 10:
			break
	right = Vector3(-dir.z, 0, dir.x)
	# How far round her there is grass to gallop on, each way.
	_left = _way_round(-1.0)
	_right = _way_round(1.0)
	pony_face(home + dir)
	cello_at = on_ground(home)
	stand = Node3D.new()
	add_child(stand)
	stand.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP), cello_at)
	var ps := CelloPlay.props(stand)
	cello = ps[0]
	bow = ps[1]
	bow.visible = false
	CelloPlay.lay_props(cello, bow, 0.0)
	playing_it = CelloPlay.attach(pony.get(&"visuals") as Node, stand, cello, bow) if pony != null else null


func _build_score() -> void:
	# Her score, over her: a note lights for every bit of it you play.
	staff_c = on_ground(home - dir * 0.9) + Vector3(0, 3.0, 0)
	_no_shadow(model(&"staff", staff_c, 1.0, dir))
	for i in _notes_to(3):
		var lp := model(&"note", _lamp_at(i), 0.62, dir)
		_no_shadow(lp)
		lamps.append(lp)
	_color_lamps()
	# What she plays, by name, on a stand at her side, turned to whoever listens ("Octavia's Overture": the owner asked for
	# it by name; the notes and the piece are our own, tools/synth/overture.py).
	for side: float in [-1.9, 1.9]:
		var by := home + right * side - dir * 0.2
		if is_open(by, 0.4) or side > 0.0:
			var desk := model(&"music_stand", on_ground(by), 1.25, dir)
			var leaf := ScoreSheet.make(0)
			desk.add_child(leaf)
			leaf.transform = ScoreSheet.on_desk(0)
			leaf.position.x = 0.0
			leaf.scale = Vector3.ONE * 1.35
			leaf.position.y += 0.06
			_no_shadow(desk)
			break


func _build_light() -> void:
	light = ground_cue(_spot(0, 0.0), GOLD, pool / RIM, 2.2)
	light.visible = false
	for i in 3:
		var a := ground_cue(_spot(0, 0.0), GOLD, 0.42 - 0.08 * i, 1.3)
		a.visible = false
		ahead.append(a)
	mark = model(&"note", _spot(0, 0.0), 1.15, dir)
	tint(mark, GOLD, 0.7)
	mark.visible = false
	thread = MeshInstance3D.new()
	thread.mesh = ImmediateMesh.new()
	thread.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tm := StandardMaterial3D.new()
	tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tm.vertex_color_use_as_albedo = true
	tm.cull_mode = BaseMaterial3D.CULL_DISABLED
	# (Seen over your own back: it is what ties you to her.)
	tm.no_depth_test = true
	thread.material_override = tm
	add_child(thread)
	thread.global_transform = Transform3D.IDENTITY
	# Her bow, in the grass off to one side, its tip in the air.
	lost = CelloPlay.BOW.instantiate() as Node3D
	add_child(lost)
	ToonStyler.style(lost, &"prop", {})
	lost_at = _lost_spot()
	lost.global_transform = Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.z) + 0.5) * Basis(Vector3.BACK, 0.42), lost_at + Vector3(0, 0.26, 0)).scaled_local(Vector3.ONE * 1.6)


func _build_row() -> void:
	# Four listeners, by invitation: at her two sides, where you see them go one by one, and clear of the light.
	var seats: Array[float] = []
	for deg: float in [-66.0, 66.0, -90.0, 90.0, 114.0, -114.0, 134.0, -134.0]:
		if seats.size() < 4 and is_open(home + dir.rotated(Vector3.UP, deg_to_rad(deg)) * SEATS, 0.5):
			seats.append(deg)
	while seats.size() < 4:
		seats.append([-66.0, 66.0, -90.0, 90.0][seats.size()])
	for i in 4:
		var out := dir.rotated(Vector3.UP, deg_to_rad(seats[i]))
		var at := on_ground(home + out * SEATS)
		model(&"recital_chair", at, 1.0, -out.lerp(-dir, 0.35))
		var c: Node3D = CrittersScript.bunny() if i % 2 == 0 else CrittersScript.chicken([Color(0.97, 0.95, 0.9), Color(0.93, 0.68, 0.3)][i / 2])
		add_child(c)
		c.scale = Vector3.ONE * 1.5
		c.global_position = at + Vector3(0, SEAT_UP, 0)
		c.look_at(c.global_position - out.lerp(-dir, 0.35), Vector3.UP)
		row.append({"node": c, "seat": c.global_position, "way": out, "hanky": null, "moved": false, "t": 0.0, "beat": -1})
	piece = AudioStreamPlayer3D.new()
	piece.stream = PIECE
	piece.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	piece.unit_size = 14.0
	piece.volume_db = -40.0
	add_child(piece)
	piece.global_position = cello_at + Vector3(0, 1, 0)


## (Her score hangs in the air, and its shadow lay across the grass you gallop on.)
func _no_shadow(n: Node3D) -> void:
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Somewhere off to one side where you and she can both see it.
func _lost_spot() -> Vector3:
	for need: float in [1.8, 1.0]:
		for far: float in [LOST, 5.6]:
			for turn: float in [0.7, -0.7, 0.4, -0.4, 1.0, -1.0, 0.0]:
				var p := on_ground(home + dir.rotated(Vector3.UP, turn) * far)
				if is_open(p, need) and open_line(home + dir * 1.5, p) and clear_view(home, p):
					return p
	return open_spot(home + dir * 5.0, 0.9, 5.0)


## The notes of the first `p` phrases.
func _notes_to(p: int) -> int:
	var n := 0
	for k in p:
		n += _strokes(k).size()
	return n


## A gap between one phrase and the next.
func _lamp_at(i: int) -> Vector3:
	var gap := (1.5 if i >= _notes_to(1) else 0.0) + (1.5 if i >= _notes_to(2) else 0.0)
	var u := (float(i) + gap + 0.5) / (_notes_to(3) + 3.0)
	return staff_c - right * (u - 0.5) * STAFF_W + Vector3(0, [-0.3, 0.0, 0.15, 0.0, 0.3, 0.15, 0.3, 0.0, -0.15][i % 9], 0) + dir * 0.06


func _color_lamps() -> void:
	for i in lamps.size():
		if i < good:
			tint(lamps[i], GOLD, 0.8)
		else:
			tint(lamps[i], NEXT if i < _notes_to(phrase_i + 1) else DARK, 0.25 if i < _notes_to(phrase_i + 1) else 0.0)


func _way_round(sgn: float) -> float:
	for k in range(1, 25):
		if not is_open(_round_at(sgn * k * 15.0), 0.6):
			return maxf(0.0, (k - 1) * 15.0)
	return 360.0


func _round_at(deg: float) -> Vector3:
	return home + dir.rotated(Vector3.UP, deg_to_rad(deg)) * ROUND


# --- the light ----------------------------------------------------------------------------

## Where the strokes of phrase `p` end.
func _ends(p: int) -> Array[float]:
	if p == 0:
		return LEGATO
	if p == 1:
		return ALLEGRO
	if _right >= 360.0:
		return ROUNDS
	# (Something stands in the way round: as far as there is grass, and back the other way.)
	var r := minf(_right, 180.0)
	var l := -minf(_left, 180.0)
	if r - l < 120.0:
		return [2.8, -1.0, 2.4, -3.2, 0.0]
	return [r, r * 0.3, l, l * 0.3, 0.0]


func _is_round(p: int) -> bool:
	return p >= 2 and minf(_right, 180.0) + minf(_left, 180.0) >= 120.0


## [where to, how long it takes] for each stroke of phrase `p`.
func _strokes(p: int) -> Array:
	if _legs_of.has(p):
		return _legs_of[p]
	var out := []
	var from := _from(p)
	for to in _ends(p):
		var metres := absf(to - from) * (deg_to_rad(ROUND) if _is_round(p) else 1.0)
		out.append([to, metres / CRUISE[p] + RAMP])
		from = to
	_legs_of[p] = out
	return out


func _from(p: int) -> float:
	return LEGATO[-1] if p == 1 else 0.0


func _length(p: int) -> float:
	return _begins(p, _strokes(p).size())


## When stroke `k` of phrase `p` begins.
func _begins(p: int, k: int) -> float:
	var s := 0.0
	for i in k:
		s += float(_strokes(p)[i][1])
	return s


## The stroke it is in, `bt` seconds into phrase `p`.
func _stroke_at(p: int, bt: float) -> int:
	var n := _strokes(p).size()
	for k in n:
		if bt < _begins(p, k + 1) - 0.0001:
			return k
	return n


func _place(p: int, at: float) -> Vector3:
	return on_ground(_round_at(at) if _is_round(p) else home + dir * LINE + right * at)


## Where the light is, `bt` seconds into phrase `p`: quickly off, an even pull, quickly to a stop.
func _spot(p: int, bt: float) -> Vector3:
	var from := _from(p)
	bt = maxf(bt, 0.0)
	for k: Array in _strokes(p):
		var secs := float(k[1])
		if bt < secs:
			var v := 1.0 / (secs - RAMP)
			var x := 0.5 * v * RAMP + v * (bt - RAMP)
			if bt < RAMP:
				x = 0.5 * v * bt * bt / RAMP
			elif bt > secs - RAMP:
				x = 1.0 - 0.5 * v * (secs - bt) * (secs - bt) / RAMP
			return _place(p, lerpf(from, float(k[0]), x))
		bt -= secs
		from = float(k[0])
	return _place(p, from)


## Up behind her cello as soon as she is on her spot and has turned to you; down again before she comes over.
func _hold(delta: float) -> void:
	if playing_it == null or not is_instance_valid(playing_it):
		return
	var v := pony.get(&"visuals") as Node3D
	var way := (-v.global_basis.z * Vector3(1, 0, 1)).normalized()
	if not found:
		# Beside her cello, and nothing to play it with.
		playing_it.set("k", 0.0)
		playing_it.call("frame")
		if flat(pony.global_position, home) > 0.6 and _tries < 2 and not (pony.has_method("is_dashing") and pony.call("is_dashing")):
			_tries += 1
			pony_to(home, 6.0)
		return
	if _up <= 0.0 and not _down:
		# On her spot, or as near it as she got; and turned to you.
		if pony.has_method("is_dashing") and pony.call("is_dashing"):
			return
		if flat(pony.global_position, home) > 0.6 and _tries < 2:
			_tries += 1
			pony_to(home, 6.0)
			return
		if way.dot(dir) < 0.97:
			pony_face(pony.global_position + dir)
			return
	_up = move_toward(_up, 0.0 if _down else 1.0, delta / (0.35 if _down else 0.6))
	if not _down:
		# To where she really stands.
		var at := Transform3D(Basis.looking_at(way, Vector3.UP), Vector3(pony.global_position.x, v.global_position.y, pony.global_position.z))
		stand.global_transform = stand.global_transform.interpolate_with(at, 1.0 - exp(-10.0 * delta))
	playing_it.set("k", smoothstep(0.0, 1.0, _up))
	playing_it.call("frame")


func _show_light(p: int, bt: float) -> void:
	var at := _spot(p, bt)
	light.visible = true
	light.global_position = at
	var k := mini(_stroke_at(p, bt), _strokes(p).size() - 1)
	var ends := _begins(p, k + 1)
	turn_at = _spot(p, ends)
	mark.visible = true
	mark.global_position = turn_at + Vector3(0, 0.55 + 0.1 * absf(sin(t * 5.0)), 0)
	for i in ahead.size():
		var then := maxf(bt, 0.0) + 0.3 * (i + 1)
		ahead[i].visible = then < ends
		ahead[i].global_position = _spot(p, then)
	_bow_with(at)


## The bow goes with whoever draws it: the way you gallop is the way it goes.
func _bow_with(at: Vector3) -> void:
	if playing_it != null:
		playing_it.set("stroke", clampf((at - home).dot(right) / 3.4, -1.0, 1.0))


func _put_light_out() -> void:
	light.visible = false
	mark.visible = false
	turn_at = Vector3.INF
	for a in ahead:
		a.visible = false


## Her cello, as well as you are keeping up: 1 sings, 0 is silent; `fall` is how fast it dies away. It
## only ever gets thinner: it was slowed down as well, which sounded like a tape stopping.
func _voice(want: float, delta: float, fall := 2.0) -> void:
	_sweet = move_toward(_sweet, want, delta * (5.0 if want > _sweet else fall))
	if not piece.is_inside_tree():
		return
	if want > 0.0 and not piece.playing:
		piece.play()
	piece.stream_paused = _sweet <= 0.01
	piece.volume_db = linear_to_db(maxf(_sweet, 0.01)) - 1.0


## THE PACE: just faster than the light while you are in it (more so round her: four keys go round a ring in
## corners), and quicker to catch it up.
func _pace() -> void:
	if not is_instance_valid(player) or not ("speed_mult" in player):
		return
	var off := flat(player.global_position, light.global_position)
	if st != &"play" or not playing or done or off > 6.0:
		if _paced:
			_paced = false
			player.set("speed_mult", 1.0)
		return
	_paced = true
	var top: float = TuningScript.f(&"player.run_speed")
	if player.has_method("is_sprinting") and player.call("is_sprinting"):
		top *= TuningScript.f(&"player.sprint_mult")
	player.set("speed_mult", minf(1.0, CRUISE[phrase_i] * tempo * _going() * (1.5 if off > pool else (1.35 if _is_round(phrase_i) else 1.12)) / top))


## The thread of light from whoever draws the bow to the bow: taut and trembling while it sings.
func _draw_thread() -> void:
	var im := thread.mesh as ImmediateMesh
	im.clear_surfaces()
	var cam := get_viewport().get_camera_3d()
	if cam == null or not found or done or _done_t >= 0.0 or _up < 0.9:
		return
	var a := player.global_position + Vector3(0, 0.95, 0)
	if st == &"teach":
		if not _hen_draws():
			return
		a = (row[3]["node"] as Node3D).global_position + Vector3(0, 0.45, 0)
	var b := bow.global_transform * CelloPlay.GRIP
	var live := clampf(_sweet, 0.0, 1.0)
	var pts: Array[Vector3] = []
	var across := (b - a).normalized().cross(Vector3.UP)
	for i in 25:
		var u := i / 24.0
		var arch := sin(PI * u)
		pts.append(a.lerp(b, u) + Vector3(0, -0.45 * (1.0 - live) * arch, 0) + across * 0.05 * live * arch * sin(u * 16.0 - t * 40.0))
	for w: Array in [[0.13, 0.15 + 0.25 * live], [0.04, 0.6 + 0.4 * live]]:
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in pts.size():
			var along := pts[mini(i + 1, 24)] - pts[maxi(i - 1, 0)]
			var side := along.cross(cam.global_position - pts[i]).normalized() * float(w[0])
			im.surface_set_color(Color(1.0, 0.66, 0.12, float(w[1])))
			im.surface_add_vertex(pts[i] - side)
			im.surface_add_vertex(pts[i] + side)
		im.surface_end()


# --- her bow ------------------------------------------------------------------------------

func _mouth() -> Transform3D:
	var f := way_of(player)
	if _your_sk == null:
		_your_sk = Kit.skeleton(player)
	var at := player.global_position + Vector3(0, 1.25, 0) + f * 0.35
	if _your_sk != null:
		at = _your_sk.global_transform * _your_sk.get_bone_global_pose(_your_sk.find_bone("Head")).origin
	return Transform3D(Basis.looking_at(f, Vector3.UP), at + f * 0.42 - Vector3(0, 0.05, 0)).scaled_local(Vector3.ONE * CelloPlay.BOW_SIZE)


func _hold_lost(delta: float) -> void:
	if lost == null:
		return
	if st == &"bring":
		lost.global_transform = _mouth()
	elif not found:
		_glint -= delta
		if _glint <= 0.0:
			_glint = 1.1
			glint(lost.global_transform * Vector3(0.3, 0.02, 0), Color(1.0, 0.95, 0.7))


## She has it: from your mouth to her cello.
func _hand_over() -> void:
	found = true
	st = &"teach"
	teach_t = 0.0
	_said = 0
	_tries = 0
	if lost_cue != null:
		lost_cue.queue_free()
		lost_cue = null
	var it := lost
	lost = null
	var a := it.global_transform
	var tw := it.create_tween()
	tw.tween_method(func(u: float) -> void:
		if is_instance_valid(bow):
			var to := bow.global_transform
			var q := a.basis.get_rotation_quaternion().slerp(to.basis.get_rotation_quaternion(), u)
			it.global_transform = Transform3D(Basis(q), a.origin.lerp(to.origin, u) + Vector3(0, 0.8 * sin(PI * u), 0)).scaled_local(Vector3.ONE * CelloPlay.BOW_SIZE), 0.0, 1.0, 0.45)
	tw.tween_callback(func() -> void:
		if is_instance_valid(bow):
			bow.visible = true
			sound(&"sparkle", bow.global_position)
		it.queue_free())
	hearts(1)
	say("You found it! Bravo!")


# --- the show -----------------------------------------------------------------------------

## Her cello, and no bow; and what is that, glinting in the grass?
func demo(_delta: float, s: float) -> void:
	if _said == 0:
		_said = 1
		_dip(true)
		pony_face(home + dir)
		_head(&"shake", 0.45, 4.0, 1.5)
	if _said == 1 and s > 1.3 and lost != null and st == &"":
		_said = 2
		pony_face(lost_at)


## From the front for this too: her, and off to one side her bow.
func show_from() -> Vector3:
	return _stage_view()


func demo_focus() -> Vector3:
	if not seen_done and phase == &"show" and is_inside_tree():
		return Vector3.INF
	if _said >= 2 and lost != null and st == &"":
		return lost_at.lerp(home, 0.35) + Vector3(0, 0.6, 0)
	return home + Vector3(0, 1.2, 0)


func demo_reset() -> void:
	_said = 0


func ask() -> void:
	if done:
		return
	if st == &"play" or st == &"teach":
		_teach_again()
	else:
		super()


func _teach_again() -> void:
	st = &"teach"
	teach_t = 1.2
	_said = 1
	playing = false
	out_t = 0.0
	bar_t = _begins(phrase_i, good - _notes_to(phrase_i))
	_put_light_out()


func start_play() -> void:
	if st == &"":
		st = &"find"
		lost_cue = ground_cue(lost_at, GOLD, 1.2, 2.0)
	LookHere.at(self, lost_at if st == &"find" else home)


## One stroke of it and back, by the gold hen: whoever gallops in the light draws the bow.
const TEACH_AT := 2.1


func _hen_draws() -> bool:
	return st == &"teach" and teach_t > TEACH_AT and teach_t < TEACH_AT + _begins(0, 2)


func _teach(delta: float) -> void:
	teach_t += delta
	var c: Node3D = row[3]["node"]
	var bt := teach_t - TEACH_AT
	if _said == 0 and teach_t > 1.7:
		_said = 1
	if _said == 1 and teach_t > 1.9:
		_said = 2
		say("Run, dear. You draw the bow.")
	if bt < _begins(0, 2):
		if teach_t > 0.9:
			_show_light(0, bt)
			var was := c.global_position
			c.global_position = c.global_position.lerp(light.global_position + Vector3(0, absf(sin(t * 11.0)) * 0.14, 0), 1.0 - exp(-(5.0 if bt < 0.0 else 16.0) * delta))
			var go := (c.global_position - was) * Vector3(1, 0, 1)
			if go.length() > 0.004:
				c.look_at(c.global_position + go, Vector3.UP)
		_voice(1.0 if bt > 0.0 else 0.0, delta)
		_sway(sin(bt * 2.6) if bt > 0.0 else 0.0)
		_join(delta, bt)
		return
	_your_turn()


## You are in the light with the hen: the stroke is yours from where it is. (Whoever had seen it already stood and waited
## for five seconds till she was through, 2026-12-25.)
const JOINED := 0.5
var _joined := 0.0


func _join(delta: float, bt: float) -> bool:
	var inside := good == 0 and phrase_i == 0 and light.visible and flat(player.global_position, light.global_position) <= pool
	_joined = _joined + delta if inside else 0.0
	if _joined < JOINED:
		return false
	_joined = 0.0
	_your_turn(bt > 1.0)
	playing = true
	# (Before the hen was off: from the start, as ever.)
	_pulled = 0.0 if bt > 0.0 else COUNT_IN
	_since = COUNT_IN + EASE_IN if bt > 0.0 else 0.0
	bar_t = maxf(bt, 0.0)
	out_t = 0.0
	sound(&"sparkle", light.global_position)
	return true


func _your_turn(told := true) -> void:
	var c: Node3D = row[3]["node"]
	st = &"play"
	var tw := c.create_tween()
	tw.tween_property(c, "global_position", (row[3]["seat"] as Vector3), 0.6)
	c.look_at(c.global_position - ((row[3]["way"] as Vector3).lerp(dir, 0.35)), Vector3.UP)
	playing = false
	if not told:
		say("Run, dear. You draw the bow.")
	elif good == 0:
		say("My Overture. Somepony will cry.")


## The whole stage, from the front, from when she has her bow to the end: nothing swings.
func _stage_view() -> Vector3:
	var mid := _stage_mid()
	var pts: Array[Vector3] = [home + Vector3(0, 1.3, 0), home + Vector3(0, 1.3, 0), staff_c]
	for x: float in [-3.2, 0.0, 3.2]:
		pts.append(home + dir * LINE + right * x + Vector3(0, 0.6, 0))
	for r in row:
		pts.append((r["seat"] as Vector3) + Vector3(0, 0.4, 0))
	return seen_from(mid, dir, pts, [9.0, 8.0], [4.2, 3.0, 5.6], [0.0, 0.25, -0.25, 0.5, -0.5])


func _stage_mid() -> Vector3:
	return home + dir * 1.2 + Vector3(0, 1.25, 0)


## (Your turn began with her, the cello and the staff behind you, and the bow under your own hooves: 2026-12-31.)
const OPENS := 2.6


func play_shot() -> Array:
	if not found and st == &"find" and play_t < OPENS:
		var way := ((home - lost_at) * Vector3(1, 0, 1)).normalized()
		shot_fades = false
		return [on_ground(lost_at - way * 4.4 + way.cross(Vector3.UP) * 2.6) + Vector3(0, 3.2, 0), lost_at.lerp(home, 0.4) + Vector3(0, 0.7, 0)]
	if not found:
		return []
	shot_fades = true
	var at := _stage_view()
	return [at, _stage_mid()] if at != Vector3.INF else []


# --- play ---------------------------------------------------------------------------------

func step(delta: float, _dist: float) -> void:
	if _done_t >= 0.0:
		_done_t += delta
		_down = _done_t > 1.6
		_voice(1.0, delta)
		if _done_t > 2.1:
			win()
		return
	if st == &"find":
		if flat(player.global_position, lost_at) < 1.3:
			st = &"bring"
			sound(&"sparkle", lost_at)
			burst(lost_at + Vector3(0, 0.5, 0), GOLD, 8, 0.0)
			lost_cue.global_position = on_ground(home + dir * 1.9)
			pony_face(player.global_position)
		return
	if st == &"bring":
		if flat(player.global_position, home) < HAND_OVER:
			_hand_over()
		return
	if st == &"teach":
		_teach(delta)
		return
	if rest > 0.0:
		# (She holds the last note.)
		rest -= delta
		_voice(0.35, delta, 1.2)
		if rest < 1.3:
			# (The light is where the next one begins: be in it, and it begins.)
			_show_light(phrase_i, 0.0)
			_bow_with(player.global_position)
			if flat(player.global_position, light.global_position) <= pool:
				rest = 0.0
		return
	var inside := flat(player.global_position, light.global_position) <= pool
	if not playing:
		# It waits for you, breathing.
		_show_light(phrase_i, bar_t)
		_bow_with(player.global_position)
		light.scale = Vector3.ONE * (1.0 + 0.1 * absf(sin(t * 4.0)))
		_voice(0.0, delta, 0.8)
		if flat(player.global_position, light.global_position) <= pool:
			playing = true
			_pulled = COUNT_IN
			_since = 0.0
			light.scale = Vector3.ONE
			sound(&"sparkle", light.global_position)
		return
	_pulled -= delta
	_since += delta
	if _pulled > 0.0:
		_voice(1.0, delta)
		_show_light(phrase_i, bar_t)
		_bow_with(player.global_position)
		return
	# (Out of it, it drags a little for you: a step behind was behind for good, at the pace it kept.)
	bar_t += delta * tempo * _going() * (1.0 if inside else 0.5)
	_show_light(phrase_i, bar_t)
	_bow_with(player.global_position)
	out_t = 0.0 if inside else out_t + delta
	_voice(1.0 if inside else 0.4, delta)
	light.emission_energy = 2.6 if inside else 0.9
	# Lost in it, eyes shut, as long as you do not spoil it.
	if inside:
		show_mood(&"asleep", 0.3)
		_music(delta)
	_sway(sin(bar_t * 2.6) if inside else 0.0)
	var done_n := _notes_to(phrase_i) + _stroke_at(phrase_i, bar_t)
	if done_n > good:
		_to_score(good, _spot(phrase_i, bar_t))
		good = done_n
	if out_t > GRACE * (1.4 if eased else 1.0 + 0.2 * mini(misses, 2)):
		_sour()
	elif bar_t >= _length(phrase_i):
		_phrase_over()


## Little notes off her strings.
func _music(delta: float) -> void:
	_drift -= delta
	if _drift > 0.0:
		return
	_drift = 0.4
	var from := cello.global_transform * CelloPlay.contact()
	var n := model(&"note", from, 0.3, dir)
	tint(n, [GOLD, Color(1.0, 0.6, 0.8), Color(0.6, 0.85, 1.0)][randi() % 3], 0.5)
	var to := from + right * randf_range(-1.6, 1.6) + Vector3(0, randf_range(1.2, 1.9), 0) + dir * 0.4
	var tw := n.create_tween().set_parallel()
	tw.tween_property(n, "global_position", to, 1.5).set_ease(Tween.EASE_OUT)
	tw.tween_property(n, "scale", Vector3.ONE * 0.02, 0.4).set_delay(1.1)
	tw.chain().tween_callback(n.queue_free)


func _sway(a: float) -> void:
	if playing_it != null:
		playing_it.set("sway", lerpf(float(playing_it.get("sway")), a, 0.15))


## Her head, down and up again, or from side to side: she has her hooves full.
func _head(what: StringName, by: float, turns: float, secs: float) -> void:
	if playing_it != null:
		playing_it.create_tween().tween_method(func(u: float) -> void: playing_it.set(what, by * sin(PI * turns * u) * (1.0 - u * 0.5)), 0.0, 1.0, secs)


## The note you drew, from the grass up to its place on her score.
func _to_score(i: int, from: Vector3) -> void:
	var n := model(&"note", from + Vector3(0, 0.6, 0), 1.0, dir)
	tint(n, GOLD, 0.8)
	sound(&"sparkle", from)
	var tw := n.create_tween().set_parallel()
	tw.tween_property(n, "global_position", lamps[i].global_position, 0.45).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(n, "scale", Vector3.ONE * 0.62, 0.45)
	tw.chain().tween_callback(func() -> void:
		n.queue_free()
		if good > i:
			_light_lamp(i))


func _light_lamp(i: int) -> void:
	tint(lamps[i], GOLD, 0.8)
	burst(lamps[i].global_position, GOLD, 5, 0.0)
	_head(&"bend", 0.2, 1.0, 0.5)


## The bow slips, and the light waits where it is.
func _sour() -> void:
	_sway(0.0)
	scene_cue(&"pinkie_squeak", -8.0, 0.55)
	_head(&"shake", 0.35, 4.0, 0.8)
	puff(light.global_position + Vector3(0, 0.5, 0), 1.0, Color(0.6, 0.5, 0.75, 0.7))
	fail()


func reset_round() -> void:
	# (Still slipping after that: she plays it slower and slower with you, as one does.)
	if eased and misses % 4 == 0:
		tempo = maxf(tempo * 0.88, 0.55)
	playing = false
	out_t = 0.0
	_color_lamps()


func _phrase_over() -> void:
	_moved(WHO[phrase_i])
	phrase_i += 1
	playing = false
	bar_t = 0.0
	out_t = 0.0
	_put_light_out()
	if phrase_i < 3:
		rest = 1.9
		_color_lamps.call_deferred()
		return
	# And that is all of them: on their feet, and flowers.
	_done_t = 0.0
	for i in row.size():
		if not bool(row[i]["moved"]):
			_moved(i)
		_throw_flower(i)
	# (There are four in the audience. It sounds like more.)
	scene_cue(&"applause", -8.0)
	say("My Overture! Well played!")


func _throw_flower(i: int) -> void:
	var f := model(&"daisy", (row[i]["seat"] as Vector3) + Vector3(0, 0.6, 0), 0.8, dir)
	var from := f.global_position
	var to := on_ground(home + dir * (1.2 + 0.2 * (i % 2)) + right * (i - 1.5) * 0.55) + Vector3(0, 0.12, 0)
	var spin := randf_range(3.0, 6.0)
	var tw := f.create_tween()
	tw.tween_interval(0.25 * i)
	tw.tween_method(func(u: float) -> void:
		f.global_position = from.lerp(to, u) + Vector3(0, 1.5 * sin(PI * u), 0)
		f.rotation = Vector3(-PI / 2.0 * u, spin * u, 0), 0.0, 1.0, 0.7)


func make_easier() -> void:
	pool *= 1.2
	tempo *= 0.9
	light.size = light.size * Vector3(1.2, 1.0, 1.2)


# --- the front row ------------------------------------------------------------------------

## So beautiful: a sniffle, a hanky, and hearts.
func _moved(i: int) -> void:
	var r := row[i]
	r["moved"] = true
	r["t"] = 0.0
	r["beat"] = -1
	var c: Node3D = r["node"]
	var h := part(&"hanky", c, Vector3(0, 0.3, -0.2))
	h.scale = Vector3.ONE * 0.01
	_no_shadow(h)
	r["hanky"] = h


func _heart(at: Vector3) -> void:
	var s := glow_sprite(&"heart", at, 0.34, Color(1.0, 0.45, 0.65))
	var tw := s.create_tween().set_parallel()
	tw.tween_property(s, "global_position", at + right * randf_range(-0.3, 0.3) + Vector3(0, 1.0, 0), 1.5).set_ease(Tween.EASE_OUT)
	tw.tween_property(s, "modulate:a", 0.0, 0.5).set_delay(1.0)
	tw.chain().tween_callback(s.queue_free)


## They sway with her, all of them, as long as you keep it going, and stop dead when you do. The ones who
## are gone dab one eye, then the other, blow their noses once, and go on swaying with their eyes shut.
func _listen(delta: float) -> void:
	for i in row.size():
		var r := row[i]
		var c: Node3D = r["node"]
		if st == &"teach" and i == 3:
			continue
		var swing := 0.13 * sin(t * 2.6 + 0.5 * i) * smoothstep(0.4, 1.0, _sweet)
		if not bool(r["moved"]):
			c.rotation.z = lerpf(c.rotation.z, swing, 1.0 - exp(-6.0 * delta))
			continue
		r["t"] = float(r["t"]) + delta
		var tt := float(r["t"])
		var h: Node3D = r["hanky"]
		var hen := i % 2 == 1
		var eye := Vector3(0.07, 0.5 if hen else 0.41, -0.24 if hen else -0.2)
		var at := Vector3(0, eye.y - 0.1, eye.z)
		var bend_to := 0.0
		if tt < 1.5 or tt > 2.6 and fposmod(tt, 3.4) < 0.9:
			# One eye, and the other.
			at = Vector3(eye.x * (1.0 if fposmod(tt, 0.9) < 0.45 else -1.0), eye.y + 0.02 + 0.02 * sin(tt * 22.0), eye.z)
		elif tt < 2.4:
			at = Vector3(0, eye.y - 0.03, eye.z - 0.05)
			bend_to = -0.22
			h.rotation.z = 0.35 * sin(tt * 70.0)
		h.position = h.position.lerp(at, 1.0 - exp(-14.0 * delta))
		h.scale = Vector3.ONE * lerpf(h.scale.x, 1.25, 1.0 - exp(-10.0 * delta))
		c.rotation.x = lerpf(c.rotation.x, bend_to, 1.0 - exp(-14.0 * delta))
		c.rotation.z = lerpf(c.rotation.z, swing * 1.3, 1.0 - exp(-6.0 * delta))
		if not hen and tt > 0.2:
			var life := c.get_node_or_null(^"Life")
			if life != null:
				life.set("_blink", -0.001)
		var beat := 0 if tt < 1.5 else (1 if tt < 2.2 else 2 + int((tt - 2.2) / 1.7))
		if beat != int(r["beat"]):
			r["beat"] = beat
			var top := c.global_position + Vector3(0, 0.95, 0)
			if beat == 0:
				scene_cue(&"sniffle", -2.0, 1.0 + 0.1 * i)
			if beat == 1:
				scene_cue(&"nose_blow", -4.0, [1.0, 1.25, 0.8, 1.1][i])
			else:
				_heart(top)


## The meadow's own music makes way for hers.
func _dip(on: bool) -> void:
	if on == _dipped:
		return
	_dipped = on
	var ranch := get_node_or_null(^"/root/Ranch")
	if ranch != null and ranch.has_method("_music_dip"):
		ranch.call("_music_dip", on)


func _exit_tree() -> void:
	super()
	_dip(false)
	if _paced and is_instance_valid(player):
		player.set("speed_mult", 1.0)
	if playing_it != null and is_instance_valid(playing_it):
		playing_it.queue_free()


func outro_step(delta: float) -> void:
	_down = true
	_hold(delta)
	_listen(delta)
	_voice(0.0, delta, 0.5)
	super(delta)


func hint_point() -> Vector3:
	return lost_at if phase == &"play" and st == &"find" else Vector3.INF


func task() -> String:
	match st:
		&"", &"find":
			return "Bring Octavia her cello bow"
		&"bring":
			return "Give Octavia her bow"
	return "Run along inside the light"


func bot(want_win: bool) -> Dictionary:
	if not _built or phase != &"play" or _done_t >= 0.0:
		return {"to": Vector3.INF}
	if st == &"find":
		return {"to": lost_at}
	if st == &"bring":
		return {"to": home + dir * 2.4}
	var eyes := home + Vector3(0, 1.0, 0)
	if st == &"teach" and good == 0 and phrase_i == 0:
		# (Along with the hen.)
		var bt := teach_t - TEACH_AT
		return {"to": _spot(0, bt + 0.12), "eyes": eyes} if want_win and teach_t > 0.9 else {"to": Vector3.INF, "eyes": eyes}
	if not want_win and playing:
		return {"to": home + dir * 4.4 - right * 3.0, "eyes": eyes}
	return {"to": _spot(phrase_i, bar_t + 0.12 if playing else bar_t), "eyes": eyes, "watch": playing}
