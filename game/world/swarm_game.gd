extends RefCounted
## SWARM, the game in the machine (world/vegas_machine.gd): 160 by 128 dots. Pinkie and her tuba at the bottom, parasprites
## coming down in rows. Nopony ever got rid of one by shooting at it ("Swarm of the Century"): what a note does is make it
## follow the band. One that gets by eats an apple, and coughs up two more. After the third wave Twilight has cast her
## spell, as she did there: they leave the apples alone and eat words. The word they eat is the one that says how many
## you have left.
## Rules only, and what is where: no node, no picture, so a test can play it.

const W := 160.0
const H := 128.0
const YOU_Y := 104.0
const FOOD_Y := 119.0
const SPEED := 96.0
const NOTE_UP := 128.0
const NOTE_EVERY := 0.24
const LIVES := 5
const COLS := 6
const WORD := "SCORE"

var rng := RandomNumberGenerator.new()
var x := W * 0.5
var t := 0.0
var wave := 0
var points := 0
## Those behind her, in the order they came.
var parade: Array[int] = []
## What is left of the five: apples, then letters.
var food: Array[bool] = []
## {x, y, k color, dive, up (coughed up, rising), n}
var bugs: Array[Dictionary] = []
var notes: Array[Vector2] = []
## Said across the middle, and how long yet.
var says := ""
var says_t := 0.0
var over := false
## What happened since you last looked: "note", "hit", "eat", "cough", "wave", "spell", "over".
var heard: Array[String] = []
var trail: Array[float] = []
var _cool := 0.0
var _side := 1.0
var _drop := 0.0
var _dive := 0.0


func begin(seed_: int) -> void:
	rng.seed = seed_
	food.assign([true, true, true, true, true])
	for i in 200:
		trail.append(x)
	next_wave()


func words() -> bool:
	return wave > 3


func left() -> int:
	return food.count(true)


static func food_x(i: int) -> float:
	return 24.0 + 28.0 * i


func next_wave() -> void:
	wave += 1
	if wave > 1:
		points += parade.size() * 5
	heard.append("wave")
	says = "WAVE %d" % wave
	says_t = 1.5
	if wave == 4:
		says = "SHE CAST A SPELL/THEY WON'T EAT/APPLES NOW"
		says_t = 3.2
		food.assign([true, true, true, true, true])
		heard.append("spell")
	var rows := mini(2 + wave / 2, 5)
	for r in rows:
		for c in COLS:
			bugs.append({"x": 30.0 + c * 17.0 + (4.0 if r % 2 else 0.0), "y": 14.0 + r * 12.0 - 60.0, "k": (r + wave) % 5, "dive": false, "up": 0.0, "n": r * COLS + c})
	_drop = 60.0
	_side = 1.0
	_dive = 3.0


## How fast the rows go: quicker each wave, and quicker the fewer are left.
func pace() -> float:
	return (13.0 + wave * 3.0) * (1.0 + 0.9 * (1.0 - clampf(bugs.size() / 18.0, 0.0, 1.0)))


func step(delta: float, way: float, play: bool) -> void:
	if over:
		return
	t += delta
	says_t = maxf(0.0, says_t - delta)
	x = clampf(x + way * SPEED * delta, 9.0, W - 9.0)
	trail.push_front(x)
	if trail.size() > 200:
		trail.pop_back()
	_cool -= delta
	if play and _cool <= 0.0:
		_cool = NOTE_EVERY
		notes.append(Vector2(x + 3.0, YOU_Y - 8.0))
		heard.append("note")
	for i in range(notes.size() - 1, -1, -1):
		notes[i].y -= NOTE_UP * delta
		if notes[i].y < -4.0:
			notes.remove_at(i)
	_fly(delta)
	_meet()
	if bugs.is_empty() and not over:
		next_wave()


func _fly(delta: float) -> void:
	var down := minf(_drop, 46.0 * delta)
	_drop -= down
	var turn := false
	for b in bugs:
		if b.dive:
			var i := _nearest_food(b.x)
			var to := Vector2(food_x(i) if i >= 0 else W * 0.5, FOOD_Y)
			var p := Vector2(b.x, b.y).move_toward(to, (20.0 + wave * 5.0) * delta)
			b.x = p.x + sin(t * 7.0 + b.n) * 14.0 * delta
			b.y = p.y
		elif b.up > 0.0:
			b.up -= delta
			b.y -= 44.0 * delta
			b.x = clampf(b.x + sin(t * 5.0 + b.n) * 34.0 * delta, 8.0, W - 8.0)
			b.dive = b.up <= 0.0
		else:
			b.y += down
			if _drop <= 0.0:
				b.x += _side * pace() * delta
				turn = turn or b.x < 8.0 and _side < 0.0 or b.x > W - 8.0 and _side > 0.0
				if b.y > 84.0:
					b.dive = true
	if turn:
		_side = -_side
		_drop = 6.0
	_dive -= delta
	if _dive <= 0.0 and _drop <= 0.0:
		_dive = maxf(0.9, 3.4 - wave * 0.35)
		var may := bugs.filter(func(b: Dictionary) -> bool: return not b.dive and b.up <= 0.0)
		if not may.is_empty():
			may[rng.randi() % may.size()].dive = true


func _nearest_food(at: float) -> int:
	var best := -1
	for i in LIVES:
		if food[i] and (best < 0 or absf(food_x(i) - at) < absf(food_x(best) - at)):
			best = i
	return best


func _meet() -> void:
	for i in range(notes.size() - 1, -1, -1):
		for j in range(bugs.size() - 1, -1, -1):
			if absf(bugs[j].x - notes[i].x) < 7.0 and absf(bugs[j].y - notes[i].y) < 6.0:
				points += 10 * mini(wave, 9) * (2 if bugs[j].dive else 1)
				parade.append(bugs[j].k)
				bugs.remove_at(j)
				notes.remove_at(i)
				heard.append("hit")
				break
	for j in range(bugs.size() - 1, -1, -1):
		var b := bugs[j]
		if not b.dive or b.y < FOOD_Y - 3.0:
			continue
		var i := _nearest_food(b.x)
		if i < 0:
			break
		food[i] = false
		heard.append("eat")
		bugs.remove_at(j)
		if left() == 0:
			over = true
			heard.append("over")
			return
		# Two for one. It always was.
		if bugs.size() < 40:
			for k in 2:
				bugs.append({"x": b.x - 5.0 + 10.0 * k, "y": FOOD_Y - 8.0, "k": b.k, "dive": false, "up": 1.5, "n": b.n + k * 3})
			heard.append("cough")


## Where the i-th behind her walks.
func follower(i: int) -> float:
	return trail[mini(6 + i * 6, trail.size() - 1)]


## Which way one who can play would go: under the lowest, a little ahead of it. (Tests, and the machine's own show.)
static func aim(g: RefCounted) -> float:
	var best := {}
	for b: Dictionary in g.bugs:
		if b.y > 4.0 and b.y < YOU_Y - 8.0 and (best.is_empty() or b.y + (30.0 if b.dive else 0.0) > best.y + (30.0 if best.dive else 0.0)):
			best = b
	if best.is_empty():
		return 0.0
	var ahead: float = 0.0 if best.dive or best.up > 0.0 else g._side * g.pace() * (YOU_Y - best.y) / NOTE_UP
	var d: float = best.x + ahead - g.x - 3.0
	return 0.0 if absf(d) < 2.0 else signf(d)
