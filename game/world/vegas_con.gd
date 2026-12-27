extends Node3D
## THE WHISPERS (world/vegas_story.gd). He has told each brother what the other never said. So you carry what they do say,
## from one end of the hall to the other, and not under his nose: where he looks lies on the floor as a pool of light. Among
## the guests you are one of the guests. His hair knows before he does.

signal over(won: bool)

const GameProps := preload("res://world/game_props.gd")
const Crowd := preload("res://world/gala_crowd.gd")
const REACH := 11.5
const HALF := 0.46
## How long he can look at you with a secret before he says so.
const PATIENCE := 0.55
const HIDE := 1.7
## Where the two of them stand: as far from each other as the hall lets them.
const FLIM := Vector2(-15.0, 3.6)
const FLAM := Vector2(15.4, 3.8)
## Whose words, to whom, how fast he goes about.
const ROUNDS: Array[Dictionary] = [
	{"from": 0, "walk": 0.0, "turn": 0.95, "tell": "Tell him he DID sell that first tonic.", "gets": "He said I sold it? He SAID that?"},
	{"from": 1, "walk": 2.1, "turn": 0.0, "tell": "Tell him I kept his old hat.", "gets": "My OLD hat? From the fair?"},
	{"from": 0, "walk": 2.9, "turn": 0.0, "tell": "Tell him I can't rhyme alone.", "gets": "...Neither can I."},
]

var s: Node3D
var on := false
var round_ := 0
var caught := 0
## Have you a whisper with you?
var carrying := false
var heat := 0.0
var _t := 0.0
var _walk := 0.0
var _pool: MeshInstance3D
var _note: Node3D
var _wait := 0.0
var _look := 0.0
var _slow := 1.0


func setup(story: Node3D) -> void:
	name = "Con"
	s = story


func begin() -> void:
	on = true
	carrying = false
	heat = 0.0
	_t = 0.0
	_wait = 0.0
	_pool = MeshInstance3D.new()
	_pool.mesh = _fan()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = false
	_pool.material_override = m
	_pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_pool)
	_note = GameProps.make(&"ga_letter")
	add_child(_note)
	_note.scale = Vector3.ONE * 0.9
	_note.visible = false
	_him().express(&"smug", 0.0)


## Where he looks, on the floor.
static func _fan() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 18
	const RINGS := 6
	for r in RINGS:
		for i in N:
			for v: Array in [[r, i], [r + 1, i], [r, i + 1], [r, i + 1], [r + 1, i], [r + 1, i + 1]]:
				var d := REACH * float(v[0]) / RINGS
				var a := lerpf(-HALF, HALF, float(v[1]) / N)
				var side := 1.0 - pow(absf(float(v[1]) / N * 2.0 - 1.0), 6.0)
				st.set_color(Color(1.0, 0.93, 0.62, (0.62 if v[0] < RINGS else 0.0) * (0.35 + 0.65 * side)))
				st.add_vertex(Vector3(-sin(a) * d, 0, -cos(a) * d))
	return st.commit()


func _him() -> StageActor:
	return s.get("gladmane")


func who(k: int) -> StageActor:
	return s.get("flim") if k == 0 else s.get("flam")


## Him or his brother, whoever you want now.
func target() -> StageActor:
	var from: int = ROUNDS[round_].from
	return who(1 - from if carrying else from)


func offer(from: Vector3) -> String:
	if not on or _wait > 0.0 or target().global_position.distance_to(from) > 3.4:
		return ""
	return "whisper it" if carrying else "listen"


func use() -> void:
	var a := target()
	s.call("snd", "psst", a.global_position, 2.0)
	if not carrying:
		carrying = true
		a.express(&"worried", 0.2)
		s.call("bark", a, ROUNDS[round_].tell, 3.4)
		_note.visible = true
		return
	carrying = false
	_note.visible = false
	a.express([&"gasp", &"oh", &"sad"][round_], 0.2)
	s.call("bark", a, ROUNDS[round_].gets, 3.2)
	s.call("snd", "ding", a.global_position, -4.0)
	round_ += 1
	if round_ >= ROUNDS.size():
		end(true)


func end(won: bool) -> void:
	on = false
	for n: Node in [_pool, _note]:
		if n != null:
			n.queue_free()
	_hair(0.0)
	if won:
		over.emit(true)


func _process(delta: float) -> void:
	if not on or Cinematic.is_playing():
		return
	_t += delta
	_wait = maxf(0.0, _wait - delta)
	var g := _him()
	var r: Dictionary = ROUNDS[round_]
	if _wait <= 0.0:
		if float(r.walk) > 0.0:
			_go_round(g, float(r.walk) * _slow, delta)
		else:
			g.clip(&"idle")
			g.global_position = g.global_position.lerp(s.call("at", 0.0, 7.6), 1.0 - exp(-2.0 * delta))
			_look = PI + 1.25 * sin(_t * float(r.turn) * _slow)
			g.rotation.y = lerp_angle(g.rotation.y, _look, 1.0 - exp(-6.0 * delta))
	_pool.global_position = g.global_position + Vector3(0, 0.05, 0)
	_pool.rotation.y = g.rotation.y
	_watch(delta)
	if _note.visible:
		_note.global_position = (s.get("player") as Node3D).global_position + Vector3(0, 2.75 + 0.07 * sin(_t * 4.0), 0)
		_note.rotation.y = _t * 1.6


## Round his own fountain, a word for everypony; and now and then he stops and turns right round.
func _go_round(g: StageActor, v: float, dt: float) -> void:
	var stop := fmod(_t, 7.0) > 5.4
	if stop:
		g.clip(&"idle")
		_look += 2.6 * dt
	else:
		_walk += v * dt / 8.4
		g.clip(&"walk")
		var p := Vector2(sin(_walk + PI), -cos(_walk + PI)) * 8.4
		var to: Vector3 = s.call("at", p.x, p.y)
		var way := to - g.global_position
		way.y = 0.0
		g.global_position = g.global_position.move_toward(to, maxf(v * 1.6, way.length() * 2.0) * dt)
		if way.length() > 0.02:
			_look = atan2(-way.x, -way.z)
	g.rotation.y = lerp_angle(g.rotation.y, _look, 1.0 - exp(-6.0 * dt))


## Can he see you there? In the pool of it, with nothing of the fountain between, and nopony to be taken for.
func sees() -> bool:
	var g := _him()
	var you: Vector3 = (s.get("player") as Node3D).global_position
	var d := g.global_transform.affine_inverse() * you
	var flat := Vector2(d.x, d.z)
	if flat.length() > REACH or flat.length() > 0.9 and absf(atan2(-d.x, -d.z)) > HALF:
		return false
	return not hidden()


func hidden() -> bool:
	var you: Vector3 = (s.get("player") as Node3D).global_position
	var n := 0
	for w: Node3D in (s.get("crowd") as Node).get("who"):
		if w.visible and w.global_position.distance_to(you) < HIDE:
			n += 1
	return n > 0


## Is his eye on that way, or coming to it?
func eye_on(p: Vector3) -> bool:
	var g := _him()
	var d := g.global_transform.affine_inverse() * p
	return Vector2(d.x, d.z).length() < REACH + 1.0 and absf(atan2(-d.x, -d.z)) < HALF + 0.55


func _watch(dt: float) -> void:
	var seen := carrying and _wait <= 0.0 and sees()
	heat = clampf(heat + (dt / PATIENCE if seen else -dt * 0.9), 0.0, 1.0)
	(_pool.material_override as StandardMaterial3D).albedo_color = Color(1, 1, 1).lerp(Color(1.0, 0.32, 0.30), heat)
	_hair(heat)
	if heat >= 1.0:
		_got_you()


## It leans toward a secret.
func _hair(k: float) -> void:
	var h := _him().find_child("Wear_vg_pomp", true, false) as Node3D
	if h == null or h.get_child_count() == 0:
		return
	(h.get_child(0) as Node3D).rotation.x = -0.5 * k + 0.06 * sin(_t * 30.0) * k


func _got_you() -> void:
	caught += 1
	_slow = maxf(0.6, 1.0 - 0.13 * caught)
	carrying = false
	heat = 0.0
	_note.visible = false
	_wait = 2.8
	var g := _him()
	g.clip(&"idle")
	g.face((s.get("player") as Node3D).global_position)
	g.express(&"coy", 0.1)
	s.call("snd", "lose", g.global_position, -6.0)
	s.call("bark", g, ["Whisperin', sugar? I collect those.", "Sugar, I hear with my hair.", "Now whose little secret is that?"][(caught - 1) % 3], 2.6)
	s.call("your_face", &"oh", 1.6)
