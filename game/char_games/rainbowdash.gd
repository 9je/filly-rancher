extends "res://char_games/char_game.gd"
## RAINBOW DASH: "20% cooler". She points at a finish arch off to the side, gives you a head
## start, then streaks after you. Get under the arch before she does (close counts).

const FINISH_OUT := 24.0
const HEAD_START := 1.2
## Her top speed: DASH_TOP, the fastest of every pony (G10).
const HER_SPEED := DASH_TOP
const GRACE := 0.5

var finish := Vector3.INF
var her_start := Vector3.ZERO
var her_time := 0.0
var her_speed := HER_SPEED
var head_start := HEAD_START
var arch: Array = []
var running := false


var _set := false


## Set up on the first frame, once everything is in the tree (positions are real then).
func _process_game(delta: float, dist: float) -> void:
	if not _set:
		_set = true
		_setup()
	super(delta, dist)


func _setup() -> void:
	timeout = 25.0
	show_seconds = 2.5
	head_start = by_tier(2.1, 1.7, 1.4)
	her_start = pony.global_position
	var mid := pony.global_position.lerp(player.global_position, 0.5)
	var side := (player.global_position - pony.global_position).cross(Vector3.UP)
	side.y = 0.0
	side = side.normalized() if side.length_squared() > 0.01 else Vector3.RIGHT
	# The finish on open ground with a clear run from her start (and from you); another
	# bearing if a tree or house is in the way.
	var want := mid + side * FINISH_OUT - her_start
	want.y = 0.0
	var run := want.length()
	var first := Vector3.INF
	finish = Vector3.INF
	for k in 16:
		var ang := 0.35 * float((k + 1) / 2) * (1.0 if k % 2 == 0 else -1.0)
		var f := open_spot(her_start + want.normalized().rotated(Vector3.UP, ang) * run, 2.0, 3.0)
		if not open_line(her_start, f):
			continue
		if first == Vector3.INF:
			first = f
		if open_line(player.global_position, f):
			finish = f
			break
	if finish == Vector3.INF:
		finish = first if first != Vector3.INF else on_ground(mid + side * FINISH_OUT)
	side = finish - her_start
	side.y = 0.0
	side = side.normalized()
	# A finish arch: two striped posts and a gold bar, and the ring where to stand.
	for s: float in [-1.6, 1.6]:
		var post_at := finish + side.cross(Vector3.UP).normalized() * s
		for k in 4:
			arch.append(prop(&"cylinder", Vector3(0.2, 0.8, 0.2),
				Color(0.98, 0.96, 0.92) if k % 2 == 0 else Color(0.36, 0.62, 0.98),
				post_at + Vector3(0, 0.4 + 0.8 * k, 0)))
	var bar := prop(&"box", Vector3(3.4, 0.45, 0.12), Color(1.0, 0.84, 0.28), finish + Vector3(0, 3.3, 0), 0.6)
	bar.look_at(bar.global_position + side, Vector3.UP)
	arch.append(bar)
	arch.append(marker(finish, Color(0.4, 0.75, 1.0)))


func demo(_d: float, st: float) -> void:
	if st < 0.05:
		pony_face(finish)
		pony_act(&"rear")
		say("Race ya! Head start's yours!")


func start_play() -> void:
	_go()


func _go() -> void:
	running = true
	play_t = 0.0 if not eased else play_t
	her_time = 0.0
	sound(&"race_gallop")


## Tumble races for the arch too, and loses (tumble_helper.gd).
func race_point() -> Vector3:
	return finish


func step(delta: float, _dist: float) -> void:
	if not running:
		return
	her_time += delta
	var her_run := flat(her_start, finish) / her_speed
	if her_time >= head_start and her_time - delta < head_start:
		pony_to(finish, her_speed)
		pony_act(&"hop")
	if flat(player.global_position, finish) <= 1.6 and her_time <= head_start + her_run + GRACE:
		running = false
		say("Okay, that was kinda awesome.")
		win()
	elif her_time > head_start + her_run + GRACE:
		running = false
		if misses < 2:
			say("Too slow!")
		pony_act(&"laugh")
		fail()


func reset_round() -> void:
	# She trots back to the start and you go again from where you are.
	if pony != null:
		pony.global_position = her_start
		pony_to(her_start, 1.0)
	_go()


func make_easier() -> void:
	her_speed = HER_SPEED * 0.75


func bot(want_win: bool) -> Dictionary:
	if not _set:
		return {}
	if want_win:
		return {"to": finish, "look": pony.global_position + Vector3(0, 1, 0) if her_time < head_start + 0.6 else finish}
	return {"to": Vector3.INF}
