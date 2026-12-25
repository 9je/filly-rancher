extends "res://char_games/char_game.gd"
## VINYL SCRATCH: the DJ. Her booth (two spinning decks, two speaker stacks) faces a 3x3
## dance floor. The build: the tiles flicker in party colors faster and faster while the
## speakers pump. The DROP: a deep bass boom, every tile goes dark but ONE, which blazes
## white. Be standing on it before it fades. She shows it: she leaves the decks, lands on the
## lit tile at the drop and hops. Then you: five drops, each sooner than the last. Caught on a dark tile when it fades
## = a soft fail (the floor shrugs, the next build starts). Off the floor nothing happens.

const TILE := 2.0
const DROPS := 5
const PARTY := [Color(1.0, 0.3, 0.6), Color(0.3, 0.8, 1.0), Color(0.6, 0.3, 1.0), Color(1.0, 0.8, 0.2), Color(0.3, 1.0, 0.5)]
## A tile at rest.
const OFF := Color(0.3, 0.27, 0.42)
const TARGETS := [2, 6, 0, 8, 1, 5, 3, 7]

var _built := false
var dir := Vector3(0, 0, 1)
var right := Vector3(1, 0, 0)
var home := Vector3.ZERO
var floor_c := Vector3.ZERO
var tiles: Array[Node3D] = []
var decks: Array[Node3D] = []
var cones: Array[Node3D] = []
var bass: AudioStreamWAV
var audio: AudioStreamPlayer3D
## build, drop, rest
var st: StringName = &"rest"
var st_t := 0.0
var build_len := 3.0
var window := 1.2
var beat_t := 0.0
var target := 0
var drop_i := 0
var hits := 0
var pump := 0.0
var shown := false


func begin() -> void:
	timeout = 42.0
	show_seconds = 6.0
	work_ahead(func() -> void: bass = _boom())


func arena_size() -> float:
	return 8.0


func _process_game(delta: float, dist: float) -> void:
	if not _built:
		_built = true
		_build()
	super(delta, dist)


func _build() -> void:
	if pony != null:
		pony.set(&"scene_hold", true)
	# Booth and floor centred on open ground: the floor middle sits ~3 m from her.
	home = arena(arena_size())
	var o := home
	if flat(o, pony.global_position) > 0.5:
		pony_to(o, 6.0)
	var to_p := player.global_position - home
	to_p.y = 0.0
	dir = to_p.normalized() if to_p.length() > 0.5 else Vector3(0, 0, 1)
	right = Vector3(-dir.z, 0, dir.x)
	pony_face(home + dir)
	# Her booth, between her and the floor.
	var bc := on_ground(home + dir * 1.1)
	solid(model(&"dj_desk", bc, 1.0, dir))
	for sgn in [-1.0, 1.0]:
		var at: Vector3 = bc + Vector3(0, 0.97, 0) + right * (0.72 * sgn)
		var d := model(&"turntable", at)
		model(&"tonearm", at, 1.0, dir)
		decks.append(d)
		# Speaker stacks either side.
		var sp := on_ground(home + dir * 1.1 + right * (2.2 * sgn))
		model(&"speaker", sp, 1.0, dir)
		var cone := model(&"speaker_cone", sp + Vector3(0, 0.72, 0) + dir * 0.44, 1.0, dir)
		cones.append(cone)
	# The floor: 3x3 tiles, a dark frame.
	floor_c = on_ground(home + dir * 5.6)
	model(&"dance_floor", floor_c, 1.0, dir)
	for i in 9:
		var tl := model(&"dance_tile", _tile_pos(i) + Vector3(0, 0.07, 0), 1.0, dir)
		tint(tl, OFF)
		tiles.append(tl)
	audio = AudioStreamPlayer3D.new()
	add_child(audio)
	audio.global_position = bc + Vector3(0, 1.2, 0)
	worked_ahead()


func _tile_pos(i: int) -> Vector3:
	var cx := float(i % 3 - 1)
	var cz := float(i / 3 - 1)
	return on_ground(floor_c + right * (cx * TILE) + dir * (cz * TILE))


func _tile_of(p: Vector3) -> int:
	var d := p - floor_c
	var x := d.dot(right) / TILE + 1.5
	var z := d.dot(dir) / TILE + 1.5
	if x < 0.0 or x >= 3.0 or z < 0.0 or z >= 3.0:
		return -1
	return int(z) * 3 + int(x)


## A deep bass drop: a falling 70 to 40 Hz sine with a punchy start.
func _boom() -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 0.9)
	var data := PackedByteArray()
	data.resize(n * 2)
	var ph := 0.0
	for s in n:
		var tt := float(s) / rate
		var hz := lerpf(70.0, 40.0, minf(tt / 0.6, 1.0))
		ph += TAU * hz / rate
		var env := minf(tt / 0.01, 1.0) * exp(-tt * 3.0)
		data.encode_s16(s * 2, int(clampf(sin(ph) * env * 0.9, -1.0, 1.0) * 32000))
	var st2 := AudioStreamWAV.new()
	st2.format = AudioStreamWAV.FORMAT_16_BITS
	st2.mix_rate = rate
	st2.data = data
	return st2


func _paint(i: int, c: Color, glow: float) -> void:
	tint(tiles[i], c, glow)


func _start_build() -> void:
	st = &"build"
	st_t = 0.0
	beat_t = 0.0
	magic(build_len + window, decks)
	target = TARGETS[drop_i % TARGETS.size()]
	drop_i += 1


## The party: one cycle of build, drop and rest. Returns true on the frame the window ends.
func _party(delta: float) -> bool:
	st_t += delta
	pump = maxf(pump - delta * 4.0, 0.0)
	for d in decks:
		d.rotate_y(delta * (9.0 if st == &"build" else 4.0))
	for c in cones:
		c.scale = Vector3.ONE * (1.0 + 0.35 * pump)
	match st:
		&"build":
			var k := st_t / build_len
			var gap := lerpf(0.45, 0.1, k)
			beat_t -= delta
			if beat_t <= 0.0:
				beat_t = gap
				pump = 1.0
				for i in 9:
					var on := randf() < 0.45
					_paint(i, PARTY[randi() % PARTY.size()] if on else OFF, 0.6 if on else 0.0)
				sound(&"reel_tick", floor_c)
			if st_t >= build_len:
				st = &"drop"
				st_t = 0.0
				pump = 1.5
				for i in 9:
					_paint(i, Color(0.06, 0.06, 0.08), 0.0)
				_paint(target, Color(1, 1, 1), 1.0)
				if audio != null and audio.is_inside_tree():
					audio.stream = bass
					audio.play()
		&"drop":
			var f := 1.0 - st_t / window
			_paint(target, Color(1, 1, 1).lerp(Color(0.3, 0.8, 1.0), 1.0 - f), 0.9 * f + 0.2)
			if st_t >= window:
				st = &"rest"
				st_t = 0.0
				return true
		&"rest":
			if st_t >= 1.0:
				_start_build()
	return false


func demo(delta: float, s: float) -> void:
	if not shown:
		shown = true
		_start_build()
		pony_act(&"nod")
	if st == &"drop" and st_t < delta * 1.5:
		pony_to(_tile_pos(target), 8.0)
	var ended := _party(delta)
	if ended:
		pony_act(&"hop")
		_paint(target, Color(1.0, 0.8, 0.2), 3.0)
	if s > show_seconds - 0.8 and st == &"rest":
		pony_to(home, 8.0)


func start_play() -> void:
	pony_to(home, 8.0)
	st = &"rest"
	st_t = 0.0


func step(delta: float, _dist: float) -> void:
	if not _party(delta):
		return
	var on := _tile_of(player.global_position)
	if on == target:
		hits += 1
		_paint(target, Color(1.0, 0.8, 0.2), 3.0)
		sound(&"sparkle", _tile_pos(target))
		pony_act(&"hop")
		# Each build shorter than the last, and the light on the floor with it.
		build_len = maxf(1.5, build_len * 0.84)
		window = maxf(0.95, window * 0.95)
		jolt(0.1)
		if hits >= DROPS:
			win()
	elif on >= 0:
		fail()


func reset_round() -> void:
	pony_act(&"shake")
	for i in 9:
		_paint(i, Color(0.2, 0.2, 0.25), 0.3)


func make_easier() -> void:
	window = 1.8


func bot(want_win: bool) -> Dictionary:
	if tiles.is_empty():
		return {}
	if st != &"drop":
		return {"to": floor_c}
	var i := target if want_win else (target + 3) % 9
	return {"to": _tile_pos(i)}
