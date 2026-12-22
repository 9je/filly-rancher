extends Node3D
## ONE CHARACTER'S OWN CATCHING GAME (owner decisions 2026-12-18, docs/ROSTER_GAMES.md).
## Subclass with: extends "res://char_games/char_game.gd" (path-based, no class_name).
##
## THE SHAPE EVERY GAME HAS (owner: "all 33 must feel like one game"), enforced here:
##   1. SHOW: she does the thing first (demo(), show_seconds, the player cannot fail).
##   2. PLAY: the player copies (step()). Controls: MOVE (and look) plus ONE action button (E),
##      offered through can_act()/act(); the host shows only the button icon, never words.
##   3. WIN: win(): the chime, the camera on her, and an ending in her own manner (MANNERS: she
##      gallops to you, laps you, bows, creeps up shyly...), OUTRO seconds; she follows you.
## 20 to 40 seconds. Failing is soft: fail() counts a miss, plays a small "aw", and calls
## reset_round() at once: no fail screen, no penalty. Past `timeout` make_easier() runs once.
## NO TEXT: no hints, no instructions. say() is one short bark (<= 32 chars) in her bubble,
## flavor only; marker() paints a soft pool of light on the ground where to go (a decal: it
## lies on the grass and slope, never floats or sinks; playtest 2026-12-20 M10). The game must
## read with every word hidden.
## Lifecycle: the host adds the game under the world, sets pony/player/world, calls begin(),
## then _process_game(delta, dist) every frame. TEST: bot(want_win) plays it (harness).

signal finished(won: bool)

const GroundCueScript := preload("res://world/ground_cue.gd")
const GameProps := preload("res://world/game_props.gd")

var pony: Node3D
var player: Node3D
## RnlWorld in the game (tree_near, height_at), the harness ground in tests. May be null.
var world: Node
## Says a bark in her speech bubble (Callable(text)); set by the host.
var say_fn: Callable

var t := 0.0
## Seconds of PLAY before make_easier().
var timeout := 30.0
## Seconds she demonstrates before play starts.
var show_seconds := 3.0
var phase: StringName = &"show"
var play_t := 0.0
var eased := false
var misses := 0
var done := false
var won := false

## SHOW, DON'T TELL (playtest 2026-12-20 G1: "if you weren't looking in their direction when
## they'd have that text, then you're just completely lost"). Her show waits until you are
## close enough to see it (SHOW_RADIUS); she beckons till then. When it starts the camera eases
## round to frame her and her target (demo_focus()) for FRAME_SECONDS, then hands back, so a
## player who was looking elsewhere still sees it. Mid-game, walk up to her and press E (the
## button shows when nothing else is on offer): she shows it again (ask()).
const SHOW_RADIUS := 14.0
const FRAME_SECONDS := 2.8
const ASK_RADIUS := 2.6
## The camera rig (set by the host; else found from the active camera).
var rig: Object = null
## True for a game whose show can run again mid-game (demo() keyed on its show time, or put
## back by demo_reset(), and start_play() sets the round up afresh). Otherwise ask() frames
## her game, and she looks at you, nods and says her line again (remind()).
var replayable := false
## Her first line of the show (say() keeps it): what remind() says again.
var line := ""
var _show_live := false
var _show_from := 0.0
var _beckon_t := 0.0
## The middle of her game, from arena() (the default demo_focus()).
var _arena_c := Vector3.INF
## A game played in the sky (Twilight's stars): while it runs the camera may look higher
## than normal play allows (CameraRig.set_sky_look; playtest 2026-12-20 M11), eased in when
## her show starts and back out when the game ends or is put away.
var sky_game := false
var _sky_on := false
## How hard: 0 the first pony / early days, 1 Day 2+, 2 Day 3+ or a rare pony (G5). Set by
## the host before begin(); games read it in their setup.
var tier := 0
## Tumble watching, hinting, racing (char_games/tumble_helper.gd); null when she is not with you.
var _tumble: Object = null
## Seconds the show has waited for a clear sight of her.
const UNSEEN_MAX := 5.0
var _unseen_t := 0.0


## Set up props. Override. (Called once, then the SHOW phase runs.)
func begin() -> void:
	pass


## SHOW: she demonstrates. `st` is seconds into the show. Override.
func demo(_delta: float, _st: float) -> void:
	pass


## PLAY starts (after the show). Override.
func start_play() -> void:
	pass


## One PLAY frame. `dist` is flat metres from the player to her. Override.
func step(_delta: float, _dist: float) -> void:
	pass


## May the action button do something right now (the host shows the E icon)? Override.
func can_act() -> bool:
	return false


## The action button was pressed while can_act(). Override.
func act() -> void:
	pass


## After a fail(): put the round back at once (props, her spot). Override.
func reset_round() -> void:
	pass


## Past the timeout: make it easier (bigger ring, slower pony). Override.
func make_easier() -> void:
	pass


## One of three by how hard this game is (tier 0, 1, 2): by_tier(3, 4, 5).
func by_tier(easy: Variant, mid: Variant, hard: Variant) -> Variant:
	return easy if tier <= 0 else (mid if tier == 1 else hard)


## HOW FAST SHE CAN RUN IN HER GAME (playtest 2026-12-20 G10: "Why is Applejack faster than
## Rainbow Dash? That makes no sense."). Games ask for a speed; it is capped by her show self:
## Rainbow Dash is the fastest pony there is (DASH_TOP m/s), every other pony a share of it by
## her base_speed (data/ponies/*.tres: Dash 6.5, Spitfire 6.2, Soarin 6.0, Applejack 4.6...).
## speed_boost lifts the cap for a game that gives her wheels (Scootaloo's scooter).
const DASH_TOP := 8.2
var speed_boost := 1.0


func top_speed() -> float:
	var data: PonyData = pony.get_data() if pony != null and pony.has_method("get_data") else null
	var b := float(data.base_speed) if data != null else 4.0
	return DASH_TOP * clampf(b / 6.5, 0.45, 1.0) * speed_boost


## Where the camera looks during her show: her and her target. Override for a game whose
## target is not near her middle (Twilight's sky, a course of logs).
func demo_focus() -> Vector3:
	if pony == null:
		return Vector3.INF
	var her := pony.global_position + Vector3(0, 0.9, 0)
	if _arena_c == Vector3.INF:
		return her
	return her.lerp(_arena_c + Vector3(0, 0.6, 0), 0.5)


## Put a stateful show back to its start, for ask(). Override where demo() keeps counters.
func demo_reset() -> void:
	pass


## Shown again without the full show (replayable false): she looks at you, nods, her line.
func remind() -> void:
	pony_face(player.global_position)
	pony_act(&"nod")
	if line != "":
		say(line)


## THE BOT (harness only). Called every frame; return what the player does:
## {"to": Vector3 (walk toward, INF = stand still), "act": bool (E), "look": Vector3 (aim the
## camera at, INF = behind the player), "speed": float (optional, m/s; the default run is 5.2)}.
## want_win false: play it WRONG, so the game must count a fail and must not be won. Override.
func bot(_want_win: bool) -> Dictionary:
	return {}


# --- how she takes it --------------------------------------------------------------------

## HER MANNERS: the face she shows you with, watches you with, wears when you do well, when it goes
## wrong, when it drags on, and at the end; and how she comes over once you have won her
## (ending()). Faces: PonyActing.FACES. Anypony not listed, or a missing key, is DEFAULT_MANNER.
const DEFAULT_MANNER := {&"show": &"happy", &"watch": &"happy", &"good": &"grin", &"bad": &"worried",
	&"drag": &"worried", &"end": &"grin", &"ending": &"gallop"}
const MANNERS := {
	&"aloeblossom": {&"ending": &"laugh"},
	&"applebloom": {&"show": &"worried", &"watch": &"worried", &"ending": &"lap"},
	&"applejack": {&"show": &"determined", &"watch": &"determined", &"ending": &"nod"},
	&"berrypunch": {&"show": &"grin", &"bad": &"laugh", &"ending": &"laugh"},
	&"bonbon": {&"show": &"determined", &"watch": &"determined", &"good": &"smug", &"bad": &"angry", &"end": &"coy", &"ending": &"nod"},
	&"braeburn": {&"show": &"grin", &"watch": &"grin", &"ending": &"rear"},
	&"caramel": {&"show": &"worried", &"watch": &"worried", &"ending": &"laugh"},
	&"cheerilee": {&"ending": &"nod", &"end": &"happy"},
	&"cloudchaser": {&"show": &"determined", &"watch": &"determined", &"ending": &"lap"},
	&"cocopommel": {&"show": &"worried", &"watch": &"worried", &"good": &"oh", &"end": &"shy", &"ending": &"creep"},
	&"derpyhooves": {&"bad": &"dazed_goofy", &"drag": &"dazed_goofy", &"ending": &"laugh"},
	&"drwhooves": {&"show": &"oh", &"watch": &"determined", &"ending": &"gallop"},
	&"flitter": {&"ending": &"lap"},
	&"fluttershy": {&"show": &"worried", &"watch": &"shy", &"good": &"happy", &"end": &"happy", &"ending": &"creep"},
	&"lightningdust": {&"show": &"cocky", &"watch": &"cocky", &"bad": &"laugh", &"drag": &"smug", &"ending": &"lap"},
	&"limestonepie": {&"show": &"angry", &"watch": &"deadpan", &"good": &"smug", &"bad": &"angry", &"drag": &"angry", &"end": &"deadpan_warm", &"ending": &"nod"},
	&"lyra": {&"show": &"grin", &"good": &"grin", &"ending": &"sparkle"},
	&"mane_allgood": {&"show": &"determined", &"watch": &"determined", &"good": &"oh", &"ending": &"rear"},
	&"marblepie": {&"show": &"shy", &"watch": &"shy", &"good": &"shy", &"end": &"shy", &"ending": &"creep"},
	&"maudpie": {&"show": &"deadpan", &"watch": &"deadpan", &"good": &"deadpan", &"bad": &"deadpan", &"drag": &"deadpan", &"end": &"deadpan_warm", &"ending": &"nod"},
	&"milkyway": {&"show": &"grin", &"ending": &"laugh"},
	&"minuette": {&"show": &"worried", &"watch": &"happy", &"ending": &"sparkle"},
	&"octavia": {&"show": &"deadpan", &"watch": &"deadpan", &"good": &"deadpan_warm", &"bad": &"wince", &"drag": &"deadpan", &"end": &"deadpan_warm", &"ending": &"bow"},
	&"pinkiepie": {&"show": &"grin", &"watch": &"grin", &"good": &"laugh", &"bad": &"laugh", &"drag": &"oh", &"ending": &"laugh"},
	&"pokeypierce": {&"show": &"grin", &"bad": &"oh", &"ending": &"rear"},
	&"rainbowdash": {&"show": &"cocky", &"watch": &"cocky", &"good": &"oh", &"bad": &"laugh", &"drag": &"cocky", &"ending": &"lap"},
	&"rarity": {&"show": &"sad", &"watch": &"worried", &"ending": &"bow"},
	&"redheart": {&"show": &"determined", &"end": &"happy", &"ending": &"nod"},
	&"scootaloo": {&"show": &"cocky", &"watch": &"grin", &"good": &"oh", &"ending": &"lap"},
	&"shiningarmor": {&"show": &"determined", &"watch": &"determined", &"ending": &"rear"},
	&"soarin": {&"show": &"grin", &"watch": &"worried", &"good": &"grin", &"bad": &"sad", &"ending": &"laugh"},
	&"spitfire": {&"show": &"determined", &"watch": &"determined", &"good": &"smug", &"bad": &"angry", &"drag": &"angry", &"end": &"smug", &"ending": &"rear"},
	&"starlightglimmer": {&"show": &"smug", &"watch": &"smug", &"good": &"oh", &"bad": &"laugh", &"drag": &"smug", &"ending": &"sparkle"},
	&"sunsetshimmer": {&"show": &"cocky", &"watch": &"smug", &"good": &"oh", &"bad": &"laugh", &"drag": &"cocky", &"end": &"grin", &"ending": &"gallop"},
	&"sweetiebelle": {&"show": &"grin", &"bad": &"laugh", &"ending": &"gallop"},
	&"trixie": {&"show": &"smug", &"watch": &"smug", &"good": &"oh", &"bad": &"laugh", &"drag": &"cocky", &"end": &"coy", &"ending": &"bow"},
	&"twilight": {&"ending": &"sparkle"},
	&"vinylscratch": {&"show": &"cocky", &"watch": &"grin", &"ending": &"rear"},
}
## A game with a face of its own to play (pinkamena.gd) turns all this off.
var own_faces := false
var _id := &""


func manner(what: StringName) -> StringName:
	if _id == &"" and pony != null and pony.has_method("get_data") and pony.get_data() != null:
		_id = pony.get_data().id
	return (MANNERS.get(_id, {}) as Dictionary).get(what, DEFAULT_MANNER[what])


## A face for `secs`, over the one she watches you with.
func show_mood(face: StringName, secs: float) -> void:
	if own_faces or pony == null or not pony.has_method("show_face"):
		return
	_mood_t = secs
	pony.call("show_face", face, secs * face_time)


## Faces are kept by the clock on the wall: a probe filming slower than that stretches them.
var face_time := 1.0
var _mood_t := 0.0
var _best := 0
var _since_good := 0.0
## What the games count your doing well in: one of these going up is a good moment.
const TALLIES: Array[StringName] = [&"got", &"lit", &"found", &"hits", &"tags", &"given", &"stars", &"good",
	&"cleared", &"eaten", &"drill", &"caught", &"_caught", &"call_i", &"next", &"blocks", &"hops", &"finds",
	&"round_i", &"leg", &"wave_i"]


func _tally() -> int:
	var n := 0
	for k in TALLIES:
		if k in self and get(k) is int:
			n += int(get(k))
	return n


## The face between the big moments: hers as she shows you, then the one she watches you with;
## a grin (or a "how did you do that?") each time you do well; and it slips when nothing goes
## right for a while.
func _wear_mood(delta: float) -> void:
	if own_faces:
		return
	var n := _tally() if phase == &"play" else 0
	_since_good += delta
	if n > _best and phase == &"play":
		_since_good = 0.0
		show_mood(manner(&"good"), 1.6)
	_best = n
	_mood_t -= delta
	if _mood_t > 0.0 or pony == null or not pony.has_method("show_face"):
		return
	# (`asked` false: a one-shot she plays, a laugh or a hop, still brings its own face.)
	_mood_t = 0.5
	if pony.get(&"_action") != &"":
		return
	var want := manner(&"show") if phase == &"show" else manner(&"drag" if _since_good > 14.0 else &"watch")
	pony.call("show_face", want, 0.8 * face_time, false)


# --- how it ends -------------------------------------------------------------------------

## HER ENDING, not everypony's (forty games all finished on the same hop and hearts). The host
## calls outro_step() for outro_seconds(), then she joins you. Override ending() for one of her own:
## called once with d = 0, then every frame, `s` seconds in.
var _ending: StringName = &"gallop"
var _out_t := 0.0
var _beat := 0


func outro_seconds() -> float:
	return _outro_len() + _over_t


func _outro_len() -> float:
	return OUTRO + (0.9 if _ending == &"lap" else 0.0)


const OUTRO := 2.3
## She comes over first if she is off across the meadow (her face is what you are to see): the
## seconds that has taken.
var _over_t := 0.0
const OVER_MAX := 1.6


func outro_step(delta: float) -> void:
	if not won or pony == null or not is_instance_valid(pony):
		return
	var you := player.global_position
	var d := flat(pony.global_position, you)
	if _out_t == 0.0 and d > 3.6 and _over_t < OVER_MAX:
		if _over_t == 0.0:
			pony_to(_beside_spot(you), maxf(7.0, d / 1.1))
			pony.set(&"_dash_speed", maxf(7.0, d / 1.1))
		_over_t += delta
		_look_at_her()
		return
	if _out_t == 0.0:
		pony_face(you)
		ending(0.0, 0.0)
	_out_t += delta
	ending(_out_t, delta)
	# (Her face is kept by the clock on the wall, this by the game's: worn afresh as it goes.)
	if int(_out_t / 0.4) != int((_out_t - delta) / 0.4):
		show_mood(manner(&"end"), 1.5)
	_run_lens(delta)
	# (Not while she runs rings round you: the view would go round with her.)
	if _lens == null and not (_ending == &"lap" and _out_t < 1.5):
		_look_at_her()


## Where she pulls up by you: on her own side, unless something stands in her way there (Rainbow
## Dash stopped behind the post of her arch, reel 2026-12-22).
func _beside_spot(you: Vector3) -> Vector3:
	var out := ((pony.global_position - you) * Vector3(1, 0, 1)).normalized() * 2.4
	for turn: float in [0.0, 0.7, -0.7, 1.3, -1.3, 1.9, -1.9]:
		var p := you + out.rotated(Vector3.UP, turn)
		if is_open(p, 0.6) and clear_view(pony.global_position, p) and clear_view(you, p):
			return p
	return you + out


func _look_at_her() -> void:
	var r := _find_rig()
	if r != null and r.has_method("frame_point"):
		r.call("frame_point", _beside_you(pony.global_position + Vector3(0, 0.95, 0)), 0.1)


## A LENS OF HER OWN, for the two moments you must see her: the show, and her face when you have won.
## It glides off your shoulder to its shot and back again (never a cut), and only where nothing
## stands in the way, a wall or the crown of a tree.
var _lens: Camera3D = null
var _lens_was: Camera3D = null
var _lens_side := 1.0
## 0 on your own camera, 1 in the shot.
var _lens_k := 0.0
var _lens_at := Transform3D.IDENTITY
var _lens_focus := Vector3.INF
const LENS_FOV := 38.0
const SHOW_FOV := 52.0
## A show that needs the whole view, not her close to (a lap, a swing under the stars): false.
var show_lens := true


func _lens_spot(side: float) -> Vector3:
	return pony.global_position + Vector3(0, 1.25, 0) + way_of(pony).rotated(Vector3.UP, deg_to_rad(42.0) * side) * 3.0


## Room for the lens at `at`, looking at `to`.
func _lens_room(at: Vector3, to: Vector3) -> bool:
	var space := _space()
	if space == null:
		return false
	var q := PhysicsRayQueryParameters3D.create(to, at, PROPS_MASK | 1)
	if player is CollisionObject3D and pony is CollisionObject3D:
		q.exclude = [(player as CollisionObject3D).get_rid(), (pony as CollisionObject3D).get_rid()]
	if not space.intersect_ray(q).is_empty():
		return false
	# (A crown has nothing solid in it.)
	if world != null and world.has_method("tree_near"):
		for k: float in [0.5, 1.0]:
			if (world.call("tree_near", to.lerp(at, k), 2.3) as Vector3) != Vector3.INF:
				return false
	return true


func _lens_open() -> bool:
	if _lens != null:
		return true
	var was := get_viewport().get_camera_3d() if is_inside_tree() else null
	if was == null or own_faces or _find_rig() == null:
		return false
	_lens_was = was
	_lens_k = 0.0
	_lens = Camera3D.new()
	_lens.attributes = was.attributes
	_lens.environment = was.environment
	_lens.cull_mask = was.cull_mask
	_lens.near = was.near
	_lens.far = was.far
	add_child(_lens)
	_lens.global_transform = was.global_transform
	_lens.fov = was.fov
	_lens.make_current()
	return true


## Toward its shot (`into`) or home, over `secs`.
func _lens_move(delta: float, into: bool, fov: float, secs: float) -> void:
	if _lens == null:
		return
	if not is_instance_valid(_lens_was):
		_put_lens_away()
		return
	_lens_k = move_toward(_lens_k, 1.0 if into else 0.0, delta / secs)
	var k := smoothstep(0.0, 1.0, _lens_k)
	_lens.global_transform = _lens_was.global_transform.interpolate_with(_lens_at, k)
	_lens.fov = lerpf(_lens_was.fov, fov, k)
	if _lens_k <= 0.0 and not into:
		_put_lens_away()


## The show, from near enough to see what she does.
func _show_shot(delta: float) -> void:
	var into := false
	if show_lens and phase == &"show" and _show_live and t - _show_from < show_seconds - 0.7:
		var want := demo_focus()
		if want != Vector3.INF:
			_lens_focus = want if _lens_focus == Vector3.INF else _lens_focus.lerp(want, 1.0 - exp(-delta * 5.0))
			var from := (_lens_was if _lens != null else get_viewport().get_camera_3d() as Camera3D)
			if from != null:
				var back := (from.global_position - _lens_focus) * Vector3(1, 0, 1)
				var at := _lens_focus + back.normalized() * clampf(back.length() * 0.6, 4.6, 7.5) + Vector3(0, 0.7, 0)
				at.y = maxf(at.y, ground(at.x, at.z) + 0.9)
				if back.length() > 5.0 and _lens_room(at, _lens_focus) and _lens_open():
					into = true
					_lens_at = Transform3D(Basis.looking_at(_lens_focus - at, Vector3.UP), at)
	else:
		_lens_focus = Vector3.INF
	_lens_move(delta, into, SHOW_FOV, 0.7)


func _run_lens(delta: float) -> void:
	if _out_t < (1.5 if _ending == &"lap" else 0.2):
		return
	var into := _out_t < _outro_len() - 0.5
	if into:
		if _lens_k == 0.0 or _lens == null:
			for side: float in [_lens_side, -_lens_side]:
				if _lens_room(_lens_spot(side), pony.global_position + Vector3(0, 1.25, 0)):
					_lens_side = side
					break
		var at := _lens_spot(_lens_side)
		into = _lens_room(at, pony.global_position + Vector3(0, 1.25, 0)) and _lens_open()
		if into:
			_lens_at = Transform3D(Basis.looking_at(pony.global_position + Vector3(0, 1.12, 0) - at, Vector3.UP), at)
	_lens_move(delta, into, LENS_FOV, 0.5)


func _put_lens_away() -> void:
	if _lens != null and is_instance_valid(_lens):
		if _lens.current and is_instance_valid(_lens_was):
			_lens_was.make_current()
		_lens.queue_free()
	_lens = null
	_lens_k = 0.0


## True once, when the ending reaches `at` seconds: beats in order.
func _on_beat(i: int, s: float, at: float) -> bool:
	if _beat != i or s < at:
		return false
	_beat += 1
	return true


func ending(s: float, _d: float) -> void:
	var you := player.global_position
	var near := you + ((pony.global_position - you) * Vector3(1, 0, 1)).normalized() * 2.4
	match _ending:
		&"gallop":
			# Straight over to you, and up she goes.
			if _on_beat(0, s, 0.0):
				pony_act(&"hop")
			if _on_beat(1, s, 0.5) and flat(pony.global_position, you) > 3.1:
				pony_to(near, 7.0)
			if _on_beat(2, s, 1.35):
				pony_face(you)
				pony_act(&"hop")
				hearts(6)
		&"lap":
			# Once round you, flat out.
			if _on_beat(0, s, 0.0):
				sound(&"race_gallop")
				set_meta(&"lap", atan2(pony.global_position.x - you.x, pony.global_position.z - you.z))
			if s < 1.5:
				var a := float(get_meta(&"lap")) + s * TAU / 1.5 + 0.5
				pony_to(you + Vector3(sin(a), 0, cos(a)) * 2.4, 9.0)
			if _on_beat(1, s, 1.55):
				pony_face(you)
				pony_act(&"rear")
				hearts(4)
		&"laugh":
			if _on_beat(0, s, 0.0):
				pony_act(&"laugh")
				hearts(3)
			if _on_beat(1, s, 1.2):
				pony_act(&"hop")
				hearts(5)
		&"creep":
			# A step, another, and she is beside you.
			if _on_beat(0, s, 0.3):
				pony_to(near, 2.4)
			if _on_beat(1, s, 1.6):
				pony_face(you)
				pony_act(&"nod")
				hearts(1)
		&"nod":
			# That will do. No more is needed.
			if _on_beat(0, s, 0.5):
				pony_act(&"nod")
			if _on_beat(1, s, 1.2):
				hearts(1)
		&"bow":
			# (The droop of the head, with a pleased face on it, is a bow.)
			if _on_beat(0, s, 0.25):
				pony_act(&"sad")
				for i in 7:
					glint(pony.global_position + Vector3(0, 2.6, 0), Color(1.0, 0.9, 0.55))
			if _on_beat(1, s, 1.5):
				pony_act(&"nod")
				hearts(3)
		&"rear":
			if _on_beat(0, s, 0.15):
				pony_act(&"rear")
				burst(pony.global_position + Vector3(0, 1.6, 0), Color(1.0, 0.85, 0.35), 8)
			if _on_beat(1, s, 1.3):
				pony_to(near, 5.0)
				hearts(4)
		&"sparkle":
			# Her magic, in a ring round the two of you.
			if _on_beat(0, s, 0.0):
				pony_act(&"hop")
			if s < 1.4 and int(s / 0.07) != int((s - _d) / 0.07):
				var a := s * TAU / 0.7
				glint(you.lerp(pony.global_position, 0.5) + Vector3(sin(a) * 2.2, 0.3 + s, cos(a) * 2.2),
					Color.from_hsv(0.75 + 0.15 * sin(a), 0.45, 1.0))
			if _on_beat(1, s, 1.4):
				pony_act(&"nod")
				hearts(4)


## Little hearts off her, one after another (M10: they were pink balls).
func hearts(n: int) -> void:
	for i in n:
		var h := glow_sprite(&"heart", pony.global_position + Vector3(randf_range(-0.5, 0.5), 1.6 + i * 0.12, randf_range(-0.5, 0.5)) * Vector3(1.0 if n > 1 else 0.0, 1, 1.0 if n > 1 else 0.0),
			0.32, Color(1.0, 0.45, 0.7))
		var tw := h.create_tween()
		tw.tween_property(h, "global_position:y", h.global_position.y + 1.4, 1.0)
		tw.parallel().tween_property(h, "scale", Vector3.ZERO, 1.0)
		tw.tween_callback(h.queue_free)


## One star that drifts down and goes out.
func glint(at: Vector3, color: Color) -> void:
	var st := glow_sprite(&"star", at + Vector3(randf_range(-0.7, 0.7), randf_range(-0.2, 0.3), randf_range(-0.7, 0.7)), randf_range(0.2, 0.4), color)
	var tw := st.create_tween()
	tw.tween_property(st, "global_position:y", at.y - 1.6, 1.1)
	tw.parallel().tween_property(st, "scale", Vector3.ZERO, 1.1).set_ease(Tween.EASE_IN)
	tw.tween_callback(st.queue_free)


## A HIT: stars thrown out from `at`, all round, and the ground gives a little.
func burst(at: Vector3, color: Color, n := 10, kick := 0.12) -> void:
	for i in n:
		var a := TAU * i / n + randf() * 0.4
		var st := glow_sprite(&"star", at, randf_range(0.28, 0.55), color.lightened(0.35 * (i % 2)))
		var tw := st.create_tween()
		tw.tween_property(st, "global_position", at + Vector3(sin(a) * 1.5, randf_range(-0.3, 1.1), cos(a) * 1.5), 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw.tween_property(st, "scale", Vector3.ZERO, 0.22)
		tw.tween_callback(st.queue_free)
	jolt(kick)


func jolt(amount: float) -> void:
	var r := _find_rig() if amount > 0.0 and is_inside_tree() else null
	if r != null and r.has_method("add_trauma"):
		r.call("add_trauma", amount)


## One of the cutscene kit's sounds, if it is there.
func scene_cue(id: StringName, db := -4.0, pitch := 1.0) -> void:
	if is_inside_tree() and SceneSound.has(id):
		SceneSound.play(self, id, db, pitch)


## Her show has not begun: you are too far off, or something stands between you (the bots walk
## up to her, as you would).
func waiting() -> bool:
	return phase == &"show" and not _show_live


# --- for subclasses ----------------------------------------------------------------------

func _process_game(delta: float, dist: float) -> void:
	if done:
		return
	_wear_mood(delta)
	if phase == &"show" and not _show_live:
		# Nor through a house (the town is all corners): she waits till you can see her, or a
		# few seconds if something will not get out of the way.
		var hidden := false
		if dist <= SHOW_RADIUS and _unseen_t < UNSEEN_MAX and pony != null:
			hidden = not clear_view(player.global_position, pony.global_position)
			_unseen_t += delta
		if dist > SHOW_RADIUS or hidden:
			# Too far to see it: she waves you over now and then, and the show waits.
			_beckon_t -= delta
			if _beckon_t <= 0.0 and pony != null:
				_beckon_t = 4.0
				pony_face(player.global_position)
				pony_act(&"rear")
			return
		_show_live = true
		_show_from = t
		if _tumble == null:
			_tumble = load("res://char_games/tumble_helper.gd").make(self)
		if _tumble != null:
			_tumble.show_started()
		_sky(sky_game)
		frame_camera(FRAME_SECONDS)
	t += delta
	_keep_framed(delta)
	if _find_rig() != null:
		_show_shot(delta)
	if phase == &"show":
		demo(delta, t - _show_from)
		if t - _show_from >= show_seconds:
			phase = &"play"
			start_play()
		return
	play_t += delta
	if not eased and play_t >= timeout:
		eased = true
		make_easier()
	step(delta, dist)
	if _tumble != null:
		_tumble.step(delta)


## Where Tumble sniffs to hint at what you are looking for, or INF (nothing to find, or found).
## Override in a hunt game.
func hint_point() -> Vector3:
	return Vector3.INF


## The camera eases round to her show for `seconds` and stays with it as she moves, then hands back.
func frame_camera(seconds: float) -> void:
	var r := _find_rig()
	if r != null and demo_focus() != Vector3.INF and r.has_method("frame_point"):
		_framed = minf(seconds, show_seconds + 0.4)
		_frame_side = 0.0
		_keep_framed(0.0)


var _framed := 0.0
var _frame_side := 0.0


func _keep_framed(delta: float) -> void:
	if _framed <= 0.0:
		return
	_framed -= delta
	var r := _find_rig()
	var at := demo_focus()
	if r != null and at != Vector3.INF:
		r.call("frame_point", _beside_you(at), maxf(_framed, 0.05))


## Look a little past `at`, so it stands beside your own pony in the picture: the lens is right
## behind you, and aimed dead at her it filmed the back of your head (reel 2026-12-22: in 14 of
## 14 shows she was behind it).
func _beside_you(at: Vector3) -> Vector3:
	var off := at - player.global_position
	var up := off.y
	off.y = 0.0
	var d := off.length()
	if d < 0.8:
		return at
	var turn := asin(clampf(0.24 * (4.5 + d) / d, 0.0, 0.72))
	if _frame_side == 0.0:
		# The way that turns the camera least.
		var f := look_dir()
		_frame_side = 1.0 if Vector3(f.x, 0, f.z).signed_angle_to(off, Vector3.UP) < 0.0 else -1.0
	return player.global_position + off.rotated(Vector3.UP, turn * _frame_side) + Vector3(0, up, 0)


func _find_rig() -> Object:
	if rig != null and is_instance_valid(rig):
		return rig
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var n: Node = cam
	while n != null:
		if n.has_method("frame_point"):
			rig = n
			return n
		n = n.get_parent()
	return null


func _sky(on: bool) -> void:
	if on == _sky_on:
		return
	var r := _find_rig() if (is_inside_tree() or rig != null) else null
	if r != null and is_instance_valid(r) and r.has_method("set_sky_look"):
		r.call("set_sky_look", on)
		_sky_on = on


func _exit_tree() -> void:
	_sky(false)
	_put_lens_away()
	ride_end()
	# Put away unwon: Tumble stops watching and follows you again.
	if _tumble != null and not won:
		_tumble.finished(false)


## Walk up to her mid-game and press E: may she show it again now?
func can_ask() -> bool:
	return phase == &"play" and not done and pony != null and player != null \
		and flat(player.global_position, pony.global_position) <= ASK_RADIUS and not can_act()


## She shows it again: the whole show (the round put back first), or, for a game whose show
## cannot run twice, a look, a nod and her line, with the camera framing her game.
func ask() -> void:
	if done:
		return
	if replayable:
		demo_reset()
		phase = &"show"
		_show_live = true
		_show_from = t
		if _tumble == null:
			_tumble = load("res://char_games/tumble_helper.gd").make(self)
		if _tumble != null:
			_tumble.show_started()
	else:
		remind()
	frame_camera(FRAME_SECONDS)


## WON: the chime, her face, the camera on her, and her own way of coming over to you (ending()).
func win() -> void:
	if done:
		return
	done = true
	won = true
	_sky(false)
	sound(&"ui_confirm")
	if pony != null:
		pony_face(player.global_position)
		show_mood(manner(&"end"), OUTRO + OVER_MAX + 1.0)
		_ending = manner(&"ending")
		_framed = 0.0
		_frame_side = 0.0
	if _tumble != null:
		_tumble.finished(true)
	finished.emit(true)


## A SOFT FAIL: counted, a small "aw", the round put back at once. Never a fail screen.
func fail() -> void:
	misses += 1
	sound(&"ui_back")
	show_mood(manner(&"bad"), 1.8)
	reset_round()


## Kept for older code: a miss is a fail.
func miss() -> void:
	fail()


## One short bark in her bubble (flavor only; nothing the player needs).
func say(text: String) -> void:
	assert(text.length() <= 32, "a bark is one short line: %s" % text)
	if phase == &"show" and line == "":
		line = text
	if pony != null and is_instance_valid(pony) and pony.is_inside_tree():
		(load("res://ui/bark.gd")).pop(pony, text)
	elif say_fn.is_valid():
		say_fn.call(text)


## Where to go: a soft pool of light painted on the ground (M10: it used to be a glowing
## torus, half sunk in the grass). Returns it (a Decal; free it, move it or scale it yourself).
func marker(at: Vector3, color := Color(1.0, 0.85, 0.3)) -> Node3D:
	return ground_cue(at, color, 0.95)


## A lit patch of ground, `radius` metres: projected onto the terrain, so it hugs any slope.
func ground_cue(at: Vector3, color: Color, radius: float, glow := 1.4) -> Decal:
	var d := GroundCueScript.make(color, radius, glow)
	add_child(d)
	d.global_position = on_ground(at)
	return d


## Paint on the ground with no glow of its own: a pad, a shadow, a patch of reeds.
func ground_paint(at: Vector3, color: Color, radius: float) -> Decal:
	return ground_cue(at, color, radius, 0.0)


## A soft glowing billboard picture (no ball, no disc): &"heart", &"star", &"puff", &"ring". `size` in metres.
func glow_sprite(kind: StringName, at: Vector3, size: float, color: Color) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = GroundCueScript.picture(kind)
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	s.transparent = true
	s.modulate = color
	s.pixel_size = size / float(GroundCueScript.SIZE)
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(s)
	s.global_position = at
	return s


func sound(id: StringName, at: Vector3 = Vector3.INF) -> void:
	if not is_inside_tree():
		return
	var node: Node = get_node_or_null(^"/root/Sound")
	if node != null and node.has_method("play_at"):
		node.call("play_at", id, at if at != Vector3.INF else (pony.global_position if pony != null else Vector3.ZERO))


func ground(x: float, z: float) -> float:
	if world != null and world.has_method("height_at"):
		return float(world.call("height_at", x, z))
	return 0.0


func on_ground(p: Vector3) -> Vector3:
	return Vector3(p.x, ground(p.x, p.z), p.z)


## OPEN GROUND IN THE REAL VALLEY (naive run 2026-12-18 19:30: Lotus's stepping stones ran
## through apple trunks). Every prop, ring and target a game lays out goes through open_spot();
## a game's whole layout is centred on arena(). The test meadow has a solid tree to prove it.
const PROPS_MASK := 1 << 1


func _space() -> PhysicsDirectSpaceState3D:
	return get_world_3d().direct_space_state if is_inside_tree() else null


## Nothing solid within `need` metres of `p` (trees, houses, fences, rocks), and no water.
func is_open(p: Vector3, need := 1.0) -> bool:
	var space := _space()
	if space == null:
		return true
	if RnlLayout.active and Wade.wet_at(p.x, p.z):
		return false
	var sh := SphereShape3D.new()
	sh.radius = need
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = sh
	# Lifted clear of the ground, so the ground's own layer can count too: the valley's
	# houses (Fluttershy's cottage) are on it, and a ball above the grass touches only them.
	q.transform = Transform3D(Basis(), on_ground(p) + Vector3(0, need + 0.45, 0))
	q.collision_mask = PROPS_MASK | 1
	if _seat != null:
		q.exclude = [_seat.get_rid()]
	if not space.intersect_shape(q, 1).is_empty():
		return false
	# A roof overhead: houses are hollow shells, so the middle of a room touched no wall and
	# read as open ground (2026-12-21: hats, hourglasses and rocks were laid out indoors).
	var g := on_ground(p) + Vector3(0, 0.5, 0)
	var up := PhysicsRayQueryParameters3D.create(g, g + Vector3(0, 16.0, 0), PROPS_MASK | 1)
	up.hit_back_faces = true
	if _seat != null:
		up.exclude = [_seat.get_rid()]
	return space.intersect_ray(up).is_empty()


## Gentle ground: nowhere `r` metres round `p` stands more than a shallow slope off it.
func is_level(p: Vector3, r := 1.5) -> bool:
	var y := ground(p.x, p.z)
	for k in 8:
		var a := TAU * k / 8.0
		if absf(ground(p.x + cos(a) * r, p.z + sin(a) * r) - y) > 0.36 * r + 0.1:
			return false
	return true


## The nearest open spot to `p` (on the ground), searching rings out to `reach` metres: on
## gentle ground if there is any (N40: hourglasses and rings lay up a mountainside).
## `apart` keeps it that far from every spot in `from` (N43: two rings pushed off the same tree
## landed on top of each other). Best of all it can be walked to straight from the middle of her
## game; and it is never the inside of a house for want of anything nearer (reel 2026-12-22:
## Rarity's gem lay in a parlour with no door).
func open_spot(p: Vector3, need := 1.0, reach := 10.0, from: Array[Vector3] = [], apart := 0.0) -> Vector3:
	var crowded := func(c: Vector3) -> bool:
		for f in from:
			if flat(c, f) < apart:
				return true
		return false
	var mid := _arena_c if _arena_c != Vector3.INF and flat(p, _arena_c) < 24.0 else Vector3.INF
	var steep := Vector3.INF
	var cut_off := Vector3.INF
	var r := 0.0
	while r <= maxf(reach, 14.0):
		if r > reach and (cut_off != Vector3.INF or steep != Vector3.INF):
			break
		for k in (1 if r == 0.0 else 12):
			var a := TAU * k / 12.0
			var c: Vector3 = p + Vector3(cos(a), 0, sin(a)) * r
			if not is_open(c, need) or crowded.call(c):
				continue
			if not is_level(c):
				if steep == Vector3.INF:
					steep = on_ground(c)
			elif mid != Vector3.INF and not open_line(mid, c):
				if cut_off == Vector3.INF:
					cut_off = on_ground(c)
			else:
				return on_ground(c)
		r += 1.0
	# Everything near was round the back of a house: nearer the middle, where you can walk to it
	# (reel 2026-12-22: Rarity's gem lay behind one, and nothing said so).
	if cut_off != Vector3.INF:
		for k: float in [0.8, 0.65, 0.5, 0.35]:
			for turn: float in [0.0, 0.35, -0.35, 0.7, -0.7, 1.1, -1.1]:
				var c := mid + ((p - mid) * Vector3(1, 0, 1)).rotated(Vector3.UP, turn) * k
				if is_open(c, need) and is_level(c) and not crowded.call(c) and open_line(mid, c):
					return on_ground(c)
		return cut_off
	return steep if steep != Vector3.INF else on_ground(p)


## Can somepony walk straight from a to b: nothing solid on the line, and no wade across the lake
## (reel 2026-12-22: Soarin's pie stand stood on the far shore)?
func open_line(a: Vector3, b: Vector3) -> bool:
	if RnlLayout.active:
		var n := ceili(flat(a, b) / 1.5)
		for i in range(1, n):
			var p := a.lerp(b, float(i) / n)
			if Wade.wet_at(p.x, p.z):
				return false
	return clear_view(a, b)


## Nothing solid between a and b, knee to head height.
func clear_view(a: Vector3, b: Vector3) -> bool:
	var space := _space()
	if space == null:
		return true
	for h in [0.6, 1.4]:
		var q := PhysicsRayQueryParameters3D.create(on_ground(a) + Vector3(0, h, 0), on_ground(b) + Vector3(0, h, 0), PROPS_MASK | (1 if h > 1.0 else 0))
		if not space.intersect_ray(q).is_empty():
			return false
	return not walled_off(a, b)


## A region's fence between a and b. Its rails are knee-high and a ray goes between them; the wall
## over them is one only bodies feel, on the ponies' layer (Soarin's pie stand was put across it).
func walled_off(a: Vector3, b: Vector3) -> bool:
	var space := _space()
	if space == null:
		return false
	var w := PhysicsRayQueryParameters3D.create(on_ground(a) + Vector3(0, 1.4, 0), on_ground(b) + Vector3(0, 1.4, 0), CollisionLayers.PONY)
	for i in 6:
		var hit := space.intersect_ray(w)
		if hit.is_empty():
			return false
		if (hit["collider"] as Node).is_in_group(&"region_wall"):
			return true
		w.exclude = w.exclude + [hit["rid"]]
	return false


## The middle of the game: the most open ground near her, a clear circle of `radius` metres if
## one is near (its rim checked at 12 points: open, and level with the middle), else the best
## found. A hillside is no arena (N40, N41: the DJ's floor went into the hill).
func arena(radius := 7.0) -> Vector3:
	var best := on_ground(pony.global_position)
	var best_n := -100
	for ring in [0.0, 4.0, 8.0, 12.0, 17.0]:
		for k in (1 if ring == 0.0 else 8):
			var a := TAU * k / 8.0
			var c: Vector3 = pony.global_position + Vector3(cos(a), 0, sin(a)) * ring
			if not is_open(c, 1.2) or walled_off(pony.global_position, c):
				continue
			# The rim AND the ground inside it (2026-12-21: with only the rim read, a tree in the
			# middle of the ring went unseen, and walls of rocks were laid round it).
			var n := 0
			for j in 24:
				var out: float = [1.0, 0.7, 0.4][0 if j < 12 else (1 if j < 19 else 2)] * radius
				var b := TAU * j / (12.0 if j < 12 else (7.0 if j < 19 else 5.0))
				var rim := c + Vector3(cos(b), 0, sin(b)) * out
				if absf(ground(rim.x, rim.z) - ground(c.x, c.z)) <= 0.12 * out + 0.1 and is_open(rim, 0.8):
					n += 1
			# She walks there in a straight line, and so do you: not round a house (reel
			# 2026-12-22: Rarity was still behind one, and her gems laid out on the far side).
			if ring > 0.0 and not open_line(pony.global_position, c):
				n -= 9
			if n > best_n:
				best_n = n
				best = on_ground(c)
			if n == 24:
				_arena_c = best
				return best
	_arena_c = best
	return best


## THE STRAIGHT GAMES' LANE (a ramp and crates, a string of balloons): `back` metres behind
## and `ahead` in front of its middle, all of it open, level and walkable. Looks along `first`
## and round from there at the arena, then beside it, farther and farther out; the first clean
## one wins, else the least bad. Returns [middle, heading].
func clear_lane(first: Vector3, back: float, ahead: float) -> Array:
	var c := arena(8.0)
	var best := [c, first]
	var least := INF
	for ring: float in [0.0, 4.0, 8.0, 13.0, 18.0]:
		for j in (1 if ring == 0.0 else 8):
			var m := c + Vector3(cos(TAU * j / 8.0), 0, sin(TAU * j / 8.0)) * ring
			if ring > 0.0 and not is_open(m, 1.0):
				continue
			for k in 8:
				var d := first.rotated(Vector3.UP, 0.4 * float((k + 1) / 2) * (1.0 if k % 2 == 0 else -1.0))
				var n := _in_the_way(m, d, back, ahead) + ring * 0.01
				if n < least:
					least = n
					best = [on_ground(m), d]
				if n < 0.9:
					return best
	return best


## How much stands in a lane through `c` along `d`: under 1 is clear and level all the way.
func _in_the_way(c: Vector3, d: Vector3, back: float, ahead: float) -> float:
	var s := d.cross(Vector3.UP).normalized()
	var a := c - d * back
	var b := c + d * ahead
	var n := 0.0
	for off: float in [0.0, 1.0, -1.0]:
		n += 0.0 if open_line(a + s * off, b + s * off) else 1.0
	# And room to walk back beside it, on one side at least.
	for off: float in [2.1, -2.1]:
		n += 0.0 if open_line(a + s * off, b + s * off) else 0.45
	# You get to its start without going round a fence or a grove.
	n += 0.0 if open_line(player.global_position, a) else 1.0
	for i in 6:
		var p := a.lerp(b, i / 5.0)
		n += 0.0 if absf(ground(p.x, p.z) - ground(c.x, c.z)) < 1.1 else 1.0
	return n


## For a game laid out at its arena(), which can be 17 m from where you met her (round a house):
## how far you are from seeing her show, counting the way to the arena. Pass it on to
## _process_game() and the show waits for you to follow her there.
const SEE_ARENA := 11.0


func show_dist(dist: float) -> float:
	if phase != &"show" or _show_live or _arena_c == Vector3.INF:
		return dist
	return dist if flat(player.global_position, _arena_c) <= SEE_ARENA else INF


## YOU RIDE SOMETHING (Milky Way's bottle, Night Light's moon): call ride() every frame with where
## your hooves are; ride_wish() is how you lean (flat, 0 to 1 long); hopped_off() is a jump. `still`:
## you stand on it instead of galloping. ride_end() lets you go.
var riding := false
var _seat: StaticBody3D


func ride(at: Vector3, still := false) -> void:
	riding = true
	if player.has_method("carry_to"):
		player.call("carry_to", at, still)
		return
	# The test stand-in: a little solid seat under it, so it can stand and jump.
	if _seat == null:
		_seat = StaticBody3D.new()
		_seat.collision_layer = PROPS_MASK | 1
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(1.6, 0.1, 1.6)
		cs.shape = box
		_seat.add_child(cs)
		add_child(_seat)
	_seat.global_position = at - Vector3(0, 0.06, 0)
	player.global_position = at
	player.set(&"velocity", Vector3(player.velocity.x, 0.0, player.velocity.z))


func ride_end() -> void:
	if not riding:
		return
	riding = false
	if is_instance_valid(player) and player.has_method("let_go"):
		player.call("let_go")
	if _seat != null and is_instance_valid(_seat):
		_seat.free()
	_seat = null


func ride_wish() -> Vector3:
	var v: Vector3 = player.get(&"velocity")
	v.y = 0.0
	return (v / 5.2).limit_length(1.0)


func hopped_off() -> bool:
	return (player.get(&"velocity") as Vector3).y > 1.5


## Your nose-down turn in the air or on a ride, radians (nothing on the test stand-in).
func set_flip(a: float) -> void:
	if "flip" in player:
		player.set(&"flip", a)


## Your hooves over the ground, metres.
func up_by() -> float:
	return player.global_position.y - ground(player.global_position.x, player.global_position.z)


## Down from a flight: on the ground, or on anything that holds you up (a stage, a doorstep, a
## dance floor: the terrain alone does not know those).
func landed() -> bool:
	return up_by() < 0.12 or player is CharacterBody3D and (player as CharacterBody3D).is_on_floor()


## Flat distance.
static func flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func player_speed() -> float:
	var v: Vector3 = player.get(&"velocity") if player is CharacterBody3D else Vector3.ZERO
	return Vector2(v.x, v.z).length()


## Is she standing still (the "freeze" a game may ask for: no input, no extra button)?
func player_still() -> bool:
	return player_speed() < 0.3


## The camera's flat forward (where the player is looking).
func look_dir() -> Vector3:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return Vector3.FORWARD
	var f := -cam.global_basis.z
	return f.normalized()


## Is the camera aimed at `p` within `deg` degrees?
func looking_at(p: Vector3, deg: float = 12.0) -> bool:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return false
	var to := (p - cam.global_position).normalized()
	return (-cam.global_basis.z).dot(to) >= cos(deg_to_rad(deg))


## A MODELLED PROP (world/game_props.gd: assets/models/games/<id>.glb), toon-shaded like the rest
## of the world (playtest 2026-12-21 N25: no more balls and boxes). `front`: the flat way its face
## (+z) looks; ZERO leaves it as it is. Its colours are its own; tint() recolours the ones made to
## be (an apple, a gem, a note).
func model(id: StringName, at: Vector3, size := 1.0, front := Vector3.ZERO) -> Node3D:
	var n := GameProps.make(id)
	add_child(n)
	front.y = 0.0
	if front.length_squared() > 0.0001:
		n.basis = Basis.looking_at(-front, Vector3.UP)
	n.scale = Vector3.ONE * size
	n.global_position = at
	return n


## The same, as a piece of another prop, `at` in its local metres.
func part(id: StringName, parent: Node3D, at := Vector3.ZERO, size := 1.0) -> Node3D:
	var n := GameProps.make(id)
	parent.add_child(n)
	n.position = at
	n.scale = Vector3.ONE * size
	return n


## Colour a model's tintable parts; `glow` is light of its own ("look at me").
func tint(n: Node3D, color: Color, glow := 0.0) -> void:
	GameProps.tint(n, color, glow)


## The flat way somepony is facing (her body turns, not her root).
func way_of(who: Node3D) -> Vector3:
	var v: Node3D = who.get(&"visuals") as Node3D
	var f := -(v if v != null else who).global_basis.z
	f.y = 0.0
	return f.normalized() if f.length_squared() > 0.0001 else Vector3.FORWARD


## How high a pony's back is (things she carries sit on it, never in the air by her).
const BACK := 1.12


## A soft puff (steam, dust) that swells, rises and is gone.
func puff(at: Vector3, size: float, color: Color, rise := 0.8, secs := 0.9) -> void:
	var s := glow_sprite(&"puff", at, size, color)
	s.scale = Vector3.ONE * 0.4
	var tw := s.create_tween().set_parallel()
	tw.tween_property(s, "global_position:y", at.y + rise, secs)
	tw.tween_property(s, "scale", Vector3.ONE, secs).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(s, "modulate:a", 0.0, secs).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(s.queue_free)


## An apple tree standing at `at`, for a game that needs one where the map has none: 4.7 m tall,
## its crown from 2 m up (playtest 2026-12-20 G11: no trunk-and-ball trees).
func plant_tree(at: Vector3) -> Node3D:
	return model(&"apple_tree", on_ground(at))


## Walk her somewhere (her own pathing in the game, a straight slide in the harness).
func pony_to(at: Vector3, speed := 3.0) -> void:
	if pony != null and pony.has_method("dash_to"):
		pony.call("dash_to", at, minf(speed, top_speed()))


## In your way in the middle of her own game, she steps out of it (2026-12-22: Mane Allgood stood
## between two of her bushes, and a straight walk from one to the other ended against her).
func make_way() -> void:
	if pony == null or not pony.has_method("is_dashing") or pony.call("is_dashing"):
		return
	var to := (pony.global_position - player.global_position) * Vector3(1, 0, 1)
	if to.length() > 1.5 or to.length() < 0.05:
		return
	var body := player as CharacterBody3D
	var way := (body.velocity if body != null else Vector3.ZERO) * Vector3(1, 0, 1)
	if way.length() > 0.5 and way.normalized().dot(to.normalized()) < 0.3:
		return
	var side := to.normalized().cross(Vector3.UP)
	for s: float in [1.0, -1.0]:
		var p := on_ground(pony.global_position + side * 2.2 * s)
		if is_open(p, 0.6):
			pony_to(p, 5.0)
			return


func pony_face(at: Vector3) -> void:
	if pony != null and pony.has_method("face"):
		pony.call("face", at - pony.global_position)


func pony_act(action: StringName) -> void:
	if pony != null and pony.has_method("play_action"):
		pony.call("play_action", action)
