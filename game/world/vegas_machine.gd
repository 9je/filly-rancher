extends Node3D
## THE MACHINE THAT WORKS (world/vegas_finds.gd): SWARM, on its own glass, with you standing at it. The rules are in
## swarm_game.gd and the picture in swarm_screen.gd. The band is the one of the day of the swarm (assets/audio/scenes/
## swarm): the tuba alone, and the more follow you the more of it plays.

signal over

const Game := preload("res://world/swarm_game.gd")
const Screen := preload("res://world/swarm_screen.gd")
const KeysScript := preload("res://world/vegas_keys.gd")
## Which of the row along the wall (las_pegasus.gd _arcade_things): the last one, that nopony stands at.
const AT := Vector2(50.3, 10.9)
const COST := 2
const BAND := {"tuba": 0, "drum": 5, "accordion": 12, "banjo": 20, "harmonica": 30}
const SWARM := "res://assets/audio/scenes/swarm/"
## Who was here before you, and what being over them pays, once.
const BOARD: Array = [[&"pinkiepie", "PINKIE", 15000, 60], [&"rainbowdash", "DASH", 8000, 30], [&"", "FLIM", 4000, 20], [&"lyra", "LYRA", 1500, 10], [&"derpyhooves", "DERPY", 500, 5]]

var s: Node3D
var game: Game
var _screen: Screen
var _view: SubViewport
var _glass: MeshInstance3D
var _keys: CanvasLayer
var _band := {}
var _phase := ""
var _t := 0.0
var _off := 0.0
var _light: OmniLight3D


func setup(story: Node3D) -> void:
	name = "Machine"
	s = story


## A place by the machine, from its own front: x along it, z out from it.
func by(x: float, up: float, out: float) -> Vector3:
	return s.call("at", AT.x - x, AT.y - out, up)


static func names(best: int, sent: Callable) -> Array:
	var rows: Array = []
	for r: Array in BOARD:
		# (Nopony wiped it. Only the name went.)
		rows.append(["-----" if r[0] != &"" and sent.call(r[0]) else r[1], r[2], false])
	if best > 0:
		rows.append(["YOU", best, true])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	return rows.slice(0, 7)


## What going from `was` to `now` pays: each on the board is paid for once.
static func pays(was: int, now: int) -> int:
	var n := 0
	for r: Array in BOARD:
		if now > int(r[2]) and was <= int(r[2]):
			n += int(r[3])
	return n


## The glass is lit before anypony plays: this is what the machine says to itself.
func light_up() -> void:
	if _view != null:
		return
	_view = SubViewport.new()
	_view.size = Vector2i(int(Game.W * Screen.DOT), int(Game.H * Screen.DOT))
	_view.disable_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_view)
	_screen = Screen.new()
	_view.add_child(_screen)
	_glass = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.84, 0.672)
	_glass.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = _view.get_texture()
	_glass.material_override = m
	_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_glass)
	var tilt := deg_to_rad(17.0)
	_glass.global_position = by(0.0, 1.72 + 0.07 * sin(tilt), 0.17 + 0.07 * cos(tilt))
	_glass.global_basis = Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -tilt)


func _process(delta: float) -> void:
	if _phase == "" or Cinematic.is_playing():
		return
	_t += delta
	s.call("lens", by(-0.1, 1.98, 1.78), by(-0.1, 1.70, 0.17), 36.0)
	match _phase:
		"play":
			_playing(delta)
		"board":
			if _t > 1.2 and Input.is_action_just_pressed(&"interact"):
				if s.call("pay", COST):
					_deal()
				else:
					s.call("hint", "It wants 2 bits")
					_leave()
			elif _t > 0.6 and Input.is_action_just_pressed(&"move_back"):
				_leave()
	for id: String in _band:
		var on: bool = _phase == "play" and game.parade.size() >= int(BAND[id])
		_band[id].volume_db = move_toward(_band[id].volume_db, -9.0 if on else -60.0, delta * (60.0 if on else 40.0))


func play() -> void:
	light_up()
	s.call("hold_you", true)
	# Beside the glass, not before it.
	var a := by(-1.62, 0.0, 0.95)
	var o: Vector3 = s.get("place").get("O")
	s.call("you", a.x - o.x, a.z - o.z, AT.x, AT.y - 0.2)
	_light = OmniLight3D.new()
	_light.light_color = Color("a8b8ff")
	_light.omni_range = 2.6
	_light.light_energy = 0.9
	_light.shadow_enabled = false
	add_child(_light)
	_light.global_position = by(-0.2, 1.7, 0.9)
	_keys = KeysScript.new()
	add_child(_keys)
	for id: String in BAND:
		var p := AudioStreamPlayer.new()
		p.stream = load(SWARM + "march_%s.ogg" % id)
		if p.stream is AudioStreamOggVorbis:
			(p.stream as AudioStreamOggVorbis).loop = true
		p.volume_db = -60.0
		p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
		add_child(p)
		_band[id] = p
	for id: String in _band:
		_band[id].play()
	_deal()


func _deal() -> void:
	game = Game.new()
	game.begin(randi())
	_screen.game = game
	_screen.on_it = "play"
	_phase = "play"
	_t = 0.0
	_off = 0.0
	_keys.call("show_keys", [[&"move_left", "Left"], [&"move_right", "Right"], [&"interact", "Play"], [&"move_back", "Hold: leave"]])
	s.call("your_face", &"determined", 0.0)


func _playing(delta: float) -> void:
	var play_: bool = _t > 0.4 and (Input.is_action_pressed(&"interact") or Input.is_action_pressed(&"jump"))
	var heads := {}
	for b in game.bugs:
		heads[b.n] = Vector2(b.x, b.y)
	var had := game.points
	game.step(minf(delta, 0.05), Input.get_axis(&"move_left", &"move_right"), play_)
	for h in game.heard:
		_hear(h, game.points - had)
	game.heard.clear()
	_off = _off + delta if Input.is_action_pressed(&"move_back") else 0.0
	if _off > 0.6:
		game.over = true
	if game.over:
		_done()


func _hear(what: String, got: int) -> void:
	var at := _glass.global_position
	match what:
		"note":
			s.call("snd", "tick", at, -8.0, 9.0, [0.75, 0.84, 1.0, 0.84][int(_t / Game.NOTE_EVERY) % 4])
		"hit":
			s.call("snd", "ding", at, -7.0, 9.0, 1.0 + 0.06 * (game.parade.size() % 8))
			_screen.pop_at(game.x, Game.YOU_Y - 14.0, "+%d" % got)
		"eat":
			_one("munch", -6.0)
			s.call("your_face", &"gasp", 0.8)
		"cough":
			_one("hic", -8.0)
		"spell":
			_one("spell", -8.0)
			s.call("your_face", &"oh", 2.0)
		"wave":
			if game.wave > 1:
				s.call("snd", "win", at, -8.0)


func _one(id: String, db: float) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = load(SWARM + id + ".wav")
	p.volume_db = db
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


func _done() -> void:
	var was := int(s.call("val", "vegas_swarm", 0))
	var now := maxi(was, game.points)
	s.call("set_val", "vegas_swarm", now)
	var rows := names(now, func(id: StringName) -> bool: return s.call("is_sent", id))
	_screen.board = rows
	_screen.yours = -1
	for i in rows.size():
		if rows[i][2] and game.points == now:
			_screen.yours = i
	_screen.on_it = "board"
	_phase = "board"
	_t = 0.0
	s.call("snd", "win" if game.points > was else "lose", _glass.global_position, -4.0)
	s.call("your_face", &"happy" if game.points > was else &"deadpan", 3.0)
	_keys.call("show_keys", [[&"interact", "Again: 2 bits"], [&"move_back", "Leave"]])
	var won := pays(was, now)
	if won > 0:
		s.call("grant", won)


func _leave() -> void:
	_phase = ""
	for n: Node in _band.values() + [_keys, _light]:
		n.queue_free()
	_band.clear()
	_screen.on_it = "ask"
	s.call("hold_you", false)
	s.call("no_lens")
	over.emit()
