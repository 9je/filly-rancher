extends "res://char_games/char_game.gd"
## LIGHTNING DUST: the twister (the show: she whips one up at the Wonderbolt Academy to win, and
## does not much mind who is standing under it). She only comes out in rain and storms.
## SHOW: she gallops rings round nothing until it is a funnel.
## PLAY: run rings round it WITH the wind. It winds up as you go, taller and faster, and throws
## barrels round the ring for you to hop. Wound all the way it flings the two of you at the sky.
## Into a barrel, or too long against the wind = soft fail: it loses some of its wind.
## No button but jump (N53).

const TWISTER := preload("res://shaders/twister.gdshader")
const RING := 4.3
const IN := 1.9
const OUT := 8.0
const BARREL_R := 0.85
## From so far off the red under a barrel begins to fill, and at so far it is full.
const HOP_FROM := 5.0
const HOP_AT := 1.7
const GOLD := Color(1.0, 0.82, 0.25)

var home := Vector3.ZERO
var funnel: MeshInstance3D
var mat: ShaderMaterial
## 0 to 1: how far it is wound up. `shown` is what is drawn, easing after it.
var power := 0.0
var shown := 0.0
var laps := 3.0
var lost := 0.28
var spin := 0.0
## {"node", "a", "r", "speed", "safe"}
var barrels: Array[Dictionary] = []
var curls: Array[Dictionary] = []
var _set := false
var rng := RandomNumberGenerator.new()
var _last_a := INF
var _against := 0.0
var _hurt := 0.0
var _her_a := 0.0
var _dust_t := 0.0
var _tick := 0
var _demo := 0
## Seconds since the fling, or -1.
var _fling := -1.0


func begin() -> void:
	timeout = 40.0
	show_seconds = 4.8
	show_lens = false
	laps = by_tier(2.6, 3.4, 4.2)


func demo_focus() -> Vector3:
	return home + Vector3(0, 1.8, 0) if _set else Vector3.INF


func _ring(a: float, r: float) -> Vector3:
	return on_ground(home + Vector3(cos(a), 0, sin(a)) * r)


func _angle(p: Vector3) -> float:
	return atan2(p.z - home.z, p.x - home.x)


func arena_size() -> float:
	return 6.5


## (The next barrel comes round the bend.)
func stands_back() -> float:
	return 7.0


func _process_game(delta: float, dist: float) -> void:
	if not _set:
		_set = true
		_lay()
	_blow(delta)
	super(delta, dist)


func _lay() -> void:
	if pony != null:
		pony.set(&"scene_hold", true)
	home = arena(arena_size())
	_her_a = _angle(pony.global_position)
	funnel = MeshInstance3D.new()
	funnel.mesh = _funnel_mesh()
	mat = ShaderMaterial.new()
	mat.shader = TWISTER
	funnel.material_override = mat
	funnel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(funnel)
	funnel.global_position = home
	funnel.scale = Vector3.ONE * 0.01
	for k in 12:
		var c := model(&"wind_curl", home)
		tint(c, Color(0.95, 0.99, 1.0), 0.3)
		curls.append({"node": c, "a": TAU * k / 12.0, "r": rng.randf_range(2.6, 6.4), "h": rng.randf_range(0.5, 2.6)})


## A trumpet: narrow at the grass, flaring as it climbs. UV.x goes round, UV.y goes up.
static func _funnel_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 18
	var cols := 28
	for j in rows + 1:
		var h := float(j) / rows
		var r := 0.3 + 0.55 * h + 1.55 * pow(h, 2.4) + 0.12 * exp(-h * 14.0) * 4.0
		for i in cols + 1:
			var a := TAU * i / cols
			st.set_uv(Vector2(float(i) / cols, h))
			st.set_normal(Vector3(cos(a), 0.0, sin(a)))
			st.add_vertex(Vector3(cos(a) * r, h * 6.4, sin(a) * r))
	for j in rows:
		for i in cols:
			var p := j * (cols + 1) + i
			for v: int in [p, p + 1, p + cols + 1, p + 1, p + cols + 2, p + cols + 1]:
				st.add_index(v)
	return st.commit()


## The wind itself, every frame: funnel, curls, dust.
func _blow(delta: float) -> void:
	_hurt = maxf(0.0, _hurt - delta)
	shown = lerpf(shown, power, 1.0 - exp(-delta * 4.0))
	spin -= delta * lerpf(0.7, 2.6, shown)
	mat.set_shader_parameter(&"spin", spin)
	mat.set_shader_parameter(&"power", shown)
	var s := lerpf(0.32, 1.15, shown)
	if _fling >= 0.0:
		s += _fling * 0.9
		mat.set_shader_parameter(&"see", clampf(1.3 - _fling * 1.1, 0.0, 1.0))
	funnel.scale = Vector3(s * 0.85, s, s * 0.85)
	for c in curls:
		c["a"] += delta * lerpf(0.9, 2.0, shown)
		var n: Node3D = c["node"]
		var at := _ring(c["a"], c["r"])
		n.global_position = at + Vector3(0, c["h"], 0)
		n.look_at(n.global_position + Vector3(-sin(c["a"]), 0, cos(c["a"])), Vector3.UP)
	_dust_t -= delta
	if _dust_t <= 0.0:
		_dust_t = lerpf(0.5, 0.16, shown)
		puff(_ring(rng.randf() * TAU, 0.8 + shown), 0.8 + shown, Color(0.86, 0.84, 0.74, 0.55), 0.7, 0.7)


# --- show -----------------------------------------------------------------------------

func demo_reset() -> void:
	_demo = 0
	power = 0.0


func demo(delta: float, st: float) -> void:
	if _demo == 0:
		_demo = 1
		say("Watch THIS, rookie!")
		pony_act(&"rear")
	elif st > 0.8 and st < 4.0:
		_her_a = _angle(pony.global_position)
		pony_to(_ring(_her_a + 0.75, 3.4), 8.0)
		power = clampf((st - 0.8) / 3.0, 0.0, 1.0) * 0.75
	elif st >= 4.0 and _demo == 1:
		_demo = 2
		pony_face(player.global_position)
		pony_act(&"hop")
		say("With the wind! Go go go!")
	if _demo == 2:
		power = maxf(0.1, power - delta * 0.9)


# --- play -----------------------------------------------------------------------------

func start_play() -> void:
	power = 0.1
	_last_a = INF
	var n: int = by_tier(1, 2, 3)
	var from := _angle(player.global_position)
	for k in n:
		var b := part(&"barrel", self, Vector3.ZERO, 0.8)
		b.scale = Vector3.ONE * 0.05
		b.create_tween().tween_property(b, "scale", Vector3.ONE * 0.8, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		barrels.append({"node": b, "a": from + TAU * (k + 0.6) / n, "r": RING + [0.0, 0.9, -0.8][k], "roll": 0.0,
			"cue": drop_cue(home, false, BARREL_R / 0.9)})


func _airborne() -> bool:
	return player.global_position.y > ground(player.global_position.x, player.global_position.z) + 0.3


func step(delta: float, _dist: float) -> void:
	if _fling >= 0.0:
		_fly(delta)
		return
	var p := player.global_position
	var a := _angle(p)
	var r := flat(p, home)
	_roll(delta)
	# She laps the outside, just ahead of you, like it is a race.
	if pony != null:
		_her_a = _angle(pony.global_position)
		var gap := wrapf(a + 0.7 - _her_a, -PI, PI)
		pony_to(_ring(_her_a + 0.6, 6.4), clampf(5.4 + gap * 3.0, 2.5, 8.0))
	if _last_a != INF and r > IN and r < OUT:
		# Metres run round the ring; hugging the middle is no short cut.
		var ran := clampf(wrapf(a - _last_a, -PI, PI) * minf(r, RING), -0.4, 0.4)
		if ran > 0.002 and _hurt <= 0.0:
			power += ran / (TAU * RING * laps)
			_against = maxf(0.0, _against - ran)
		elif ran < -0.002:
			_against -= ran
			power = maxf(0.06, power + ran / (TAU * RING * laps))
		else:
			power = maxf(0.06, power - delta * 0.03)
	else:
		power = maxf(0.06, power - delta * 0.03)
	_last_a = a
	if _against > 4.0:
		_against = 0.0
		say("Other way! WITH the wind!")
		# (The first time you are told, and that is all: nobody can know it. After that it is a miss.)
		if _told:
			fail()
		_told = true
	# A click at each eighth, rising: you hear it winding up.
	if int(power * 8.0) > _tick:
		_tick = int(power * 8.0)
		sound(&"wheel_ratchet", home)
		puff(home, 2.0 + power * 2.0, Color(GOLD, 0.5), 1.6, 0.5)
		if _tick == 5:
			say("Ha! Keep up!")
	if power >= 1.0:
		_let_go()


func _roll(delta: float) -> void:
	var p := player.global_position
	var hit := false
	for b in barrels:
		var w := lerpf(0.28, 0.5, power)
		b["a"] += delta * w
		b["roll"] += delta * w * float(b["r"]) / 0.35
		var n: Node3D = b["node"]
		var at := _ring(b["a"], b["r"])
		var out := Vector3(cos(b["a"]), 0, sin(b["a"]))
		var on := out.cross(Vector3.UP)
		n.global_transform = Transform3D(Basis(on, out, on.cross(out)).rotated(out, float(b["roll"])).scaled(n.scale), at + Vector3(0, 0.34, 0) - out * 0.4)
		# (WHEN TO HOP, 2026-12-25: the red fills as you come up to it from behind, and full is now.)
		var before := wrapf(float(b["a"]) - _angle(p), -PI, PI) * RING
		var near := before > 0.0 and before < HOP_FROM and absf(flat(p, home) - float(b["r"])) < 1.6
		var cue: Node3D = b["cue"]
		cue.visible = near
		if near:
			cue.global_position = at
			drop_fill(cue, inverse_lerp(HOP_FROM, HOP_AT, before))
		if _hurt <= 0.0 and flat(p, at) < BARREL_R and p.y - at.y < 0.5:
			hit = true
			_hit_at = at
	if caught_by(hit, delta) and _hurt <= 0.0:
		_hurt = 1.2
		puff(_hit_at + Vector3(0, 0.6, 0), 1.2, Color(0.8, 0.65, 0.45, 0.8), 0.5, 0.4)
		sound(&"delivery_thud", _hit_at)
		fail()


var _hit_at := Vector3.ZERO
var _told := false


## Not back to the start: some of its wind goes, and you are on your hooves again.
func reset_round() -> void:
	power = maxf(0.06, power - lost)
	_tick = int(power * 8.0)


func make_easier() -> void:
	laps *= 0.7
	lost = 0.12


## Wound all the way: up you both go.
func _let_go() -> void:
	_fling = 0.0
	power = 1.0
	sound(&"boom_launch", home)
	say("WOOOOO!")
	for b in barrels:
		(b["cue"] as Node3D).queue_free()
		var n: Node3D = b["node"]
		var tw := n.create_tween()
		tw.tween_property(n, "global_position", n.global_position + Vector3(0, 9, 0) + (n.global_position - home) * 1.6, 0.9)
		tw.parallel().tween_property(n, "scale", Vector3.ONE * 0.05, 0.9)
	for k in 10:
		var s := glow_sprite(&"star", home + Vector3(0, 1.0, 0), 0.5, GOLD)
		var a := TAU * k / 10.0
		var tw := s.create_tween()
		tw.tween_property(s, "global_position", home + Vector3(cos(a) * 5.0, 6.0 + (k % 3) * 1.5, sin(a) * 5.0), 1.0).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(s, "scale", Vector3.ONE * 0.05, 1.3)
	var body := player as CharacterBody3D
	if body != null:
		var a := _angle(player.global_position)
		body.velocity = Vector3(-sin(a) * 3.0, 14.0, cos(a) * 3.0)
		if player.has_method("play_once"):
			player.call("play_once", &"jump")
	var hers: Node3D = pony.get(&"visuals") if pony != null else null
	if hers != null:
		pony_act(&"jump")
		var tw := hers.create_tween()
		tw.tween_property(hers, "position:y", 9.0, 1.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(hers, "rotation:y", hers.rotation.y + TAU * 2.0, 1.3)
		tw.tween_property(hers, "position:y", 0.0, 1.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _fly(delta: float) -> void:
	_fling += delta
	# Down again on your own hooves, then the win.
	if _fling > 2.6 and not _airborne() or _fling > 5.0:
		funnel.visible = false
		win()


func bot(want_win: bool) -> Dictionary:
	if not _set or phase != &"play" or _fling >= 0.0:
		return {"to": Vector3.INF}
	var p := player.global_position
	var a := _angle(p)
	if not want_win:
		return {"to": _ring(a - 0.6, RING)}
	for b in barrels:
		var ahead := wrapf(float(b["a"]) - a, -PI, PI) * RING
		if ahead > 0.2 and ahead < 2.1 and absf(flat(p, home) - float(b["r"])) < 1.4:
			return {"to": _ring(a + 0.6, RING), "jump": not _airborne()}
	return {"to": _ring(a + 0.6, RING)}
