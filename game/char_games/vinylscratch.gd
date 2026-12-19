extends "res://char_games/char_game.gd"
## VINYL SCRATCH: the DJ. Her booth (two spinning decks, two speaker stacks) faces a 3x3
## dance floor. The build: the tiles flicker in party colors faster and faster while the
## speakers pump. The DROP: a deep bass boom, every tile goes dark but ONE, which blazes
## white. Be standing on it before it fades. She shows it: she leaves the decks, lands on the
## lit tile at the drop and hops. Then you: three drops. Caught on a dark tile when it fades
## = a soft fail (the floor shrugs, the next build starts). Off the floor nothing happens.

const TILE := 2.0
const PARTY := [Color(1.0, 0.3, 0.6), Color(0.3, 0.8, 1.0), Color(0.6, 0.3, 1.0), Color(1.0, 0.8, 0.2), Color(0.3, 1.0, 0.5)]
const TARGETS := [2, 6, 0, 8, 1, 5, 3, 7]

var _built := false
var dir := Vector3(0, 0, 1)
var right := Vector3(1, 0, 0)
var home := Vector3.ZERO
var floor_c := Vector3.ZERO
var tiles: Array[MeshInstance3D] = []
var decks: Array[MeshInstance3D] = []
var cones: Array[MeshInstance3D] = []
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
	timeout = 32.0
	show_seconds = 6.0


func _process_game(delta: float, dist: float) -> void:
	if not _built:
		_built = true
		_build()
	super(delta, dist)


func _build() -> void:
	if pony != null:
		pony.set(&"scene_hold", true)
	# Booth and floor centred on open ground: the floor middle sits ~3 m from her.
	home = arena(8.0)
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
	var desk := prop(&"box", Vector3(2.6, 0.95, 0.8), Color(0.12, 0.12, 0.16), bc + Vector3(0, 0.48, 0))
	desk.look_at(desk.global_position + dir, Vector3.UP)
	var stripe := prop(&"box", Vector3(2.62, 0.08, 0.82), Color(0.3, 0.8, 1.0), bc + Vector3(0, 0.75, 0), 2.0)
	stripe.look_at(stripe.global_position + dir, Vector3.UP)
	for sgn in [-1.0, 1.0]:
		var d := prop(&"cylinder", Vector3(0.7, 0.05, 0.7), Color(0.05, 0.05, 0.05), bc + Vector3(0, 0.98, 0) + right * (0.65 * sgn))
		prop(&"box", Vector3(0.2, 0.02, 0.08), Color(0.3, 0.8, 1.0), d.global_position + Vector3(0, 0.035, 0), 1.5).reparent(d)
		decks.append(d)
		# Speaker stacks either side.
		var sp := on_ground(home + dir * 1.1 + right * (2.2 * sgn))
		var box := prop(&"box", Vector3(0.9, 1.8, 0.8), Color(0.1, 0.1, 0.12), sp + Vector3(0, 0.9, 0))
		box.look_at(box.global_position + dir, Vector3.UP)
		var cone := prop(&"sphere", Vector3(0.6, 0.6, 0.2), Color(0.25, 0.25, 0.3), sp + Vector3(0, 1.0, 0) + dir * 0.42)
		cone.look_at(cone.global_position + dir, Vector3.UP)
		cones.append(cone)
	# The floor: 3x3 tiles, a dark frame.
	floor_c = on_ground(home + dir * 5.6)
	var frame := prop(&"box", Vector3(TILE * 3 + 0.4, 0.06, TILE * 3 + 0.4), Color(0.08, 0.08, 0.1), floor_c + Vector3(0, 0.03, 0))
	frame.look_at(frame.global_position + dir, Vector3.UP)
	for i in 9:
		var tl := prop(&"box", Vector3(TILE - 0.12, 0.08, TILE - 0.12), Color(0.2, 0.2, 0.25), _tile_pos(i) + Vector3(0, 0.05, 0), 0.5)
		tl.look_at(tl.global_position + dir, Vector3.UP)
		tiles.append(tl)
	audio = AudioStreamPlayer3D.new()
	add_child(audio)
	audio.global_position = bc + Vector3(0, 1.2, 0)
	bass = _boom()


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
	var m := tiles[i].material_override as StandardMaterial3D
	m.albedo_color = c
	m.emission = c
	m.emission_energy_multiplier = glow


func _start_build() -> void:
	st = &"build"
	st_t = 0.0
	beat_t = 0.0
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
					_paint(i, PARTY[randi() % PARTY.size()] if on else Color(0.2, 0.2, 0.25), 1.5 if on else 0.3)
				sound(&"reel_tick", floor_c)
			if st_t >= build_len:
				st = &"drop"
				st_t = 0.0
				pump = 1.5
				for i in 9:
					_paint(i, Color(0.06, 0.06, 0.08), 0.0)
				_paint(target, Color(1, 1, 1), 4.0)
				if audio != null and audio.is_inside_tree():
					audio.stream = bass
					audio.play()
		&"drop":
			var f := 1.0 - st_t / window
			_paint(target, Color(1, 1, 1).lerp(Color(0.3, 0.8, 1.0), 1.0 - f), 4.0 * f + 0.5)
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
		if hits >= 3:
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
