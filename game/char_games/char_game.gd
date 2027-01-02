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
## ONE LINE SAYS WHAT TO DO: task(), up to 6 words, in the one place at the top of the screen, a line for each part of the
## game (owner 2026-12-31: "Unclear what to do or how things work" is the thing they had to say most often; this was NO TEXT
## till then). say() is one short bark (<= 32 chars) in her bubble, flavor only; marker() paints a soft pool of light on the ground where to go (a decal: it
## lies on the grass and slope, never floats or sinks; playtest 2026-12-20 M10). The game must
## read with every word hidden.
## Lifecycle: the host adds the game under the world, sets pony/player/world, calls begin(),
## then _process_game(delta, dist) every frame. TEST: bot(want_win) plays it (harness).

signal finished(won: bool)
## It went wrong for you just now (scenes/test/human_player.gd asks why).
signal missed

const ReaderScript := preload("res://systems/reader.gd")
const GroundCueScript := preload("res://world/ground_cue.gd")
const GameProps := preload("res://world/game_props.gd")
const OpenGround := preload("res://world/open_ground.gd")
const GamesNeed := preload("res://world/games_need.gd")
const HornGlow := preload("res://systems/horn_glow.gd")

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
## (Was 14 m: with two or three ponies about, you were always in somepony's. Owner 2026-12-24.)
const SHOW_RADIUS := 7.0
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


## What E does right now, one word, beside the button: "Shoo", "Stomp", "Turn it". Override.
func act_word() -> String:
	return ""


## The action button was pressed while can_act(). Override.
func act() -> void:
	pass


## After a fail(): put the round back at once (props, her spot). Override.
func reset_round() -> void:
	pass


## Past the timeout: make it easier (bigger ring, slower pony). Override.
func make_easier() -> void:
	pass


## WHICH OF TWO TURNS OF EVENTS THIS TIME: never the one there was last (`last`: the script's own static, -1 to begin with).
## Asked for once more (world/rematch.gd) with nothing played since the game was opened, it is not the first one again.
func next_visit(last: int) -> int:
	if last < 0:
		return 1 if pony != null and pony.has_meta(&"plays_again") else 0
	return 1 - last


## SOMETHING SHE WEARS FOR HER GAME, off again with it (world/gala_folk.gd WEAR has where each goes).
const FOLK := preload("res://world/gala_folk.gd")
var _worn: Array[StringName] = []


func wears(id: StringName, color := Color.WHITE) -> Node3D:
	var body := _her_body()
	if body == null or FOLK.skeleton(body) == null:
		return null
	var n: Node3D = FOLK.put_on(body, id, color)
	if n != null:
		_worn.append(id)
	return n


func wears_no_more() -> void:
	var body := _her_body()
	for id in _worn:
		if body != null:
			FOLK.take_off(body, id)
	_worn.clear()


## HER BODY SO FAR OVER HER HOOVES: standing in a cart, falling past. (Her hooves stay on the grass, where her own legs and
## the pull of the ground have them: lifted by them she fell a little farther every tick.) Down again with the game.
var _upped := false


func pony_up(y: float) -> void:
	var v: Node3D = pony.get(&"visuals") as Node3D if is_instance_valid(pony) else null
	if v != null:
		v.position.y = y
		_upped = y != 0.0


## The same for you.
var _you_worn: Array[StringName] = []


func you_wear(id: StringName) -> void:
	var body := _your_body()
	if body != null and FOLK.skeleton(body) != null and FOLK.put_on(body, id) != null:
		_you_worn.append(id)


func you_wear_no_more() -> void:
	var body := _your_body()
	for id in _you_worn:
		if body != null:
			FOLK.take_off(body, id)
	_you_worn.clear()


func _your_body() -> Node3D:
	var v: Node3D = player.get(&"visuals") as Node3D if is_instance_valid(player) else null
	if v != null:
		for n in v.get_children():
			if n is Node3D and n.get_node_or_null(^"AnimationPlayer") != null:
				return n
	return null


func _her_body() -> Node3D:
	var v: Node3D = pony.get(&"visuals") as Node3D if is_instance_valid(pony) else null
	return v.get_child(0) as Node3D if v != null and v.get_child_count() > 0 else null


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
## What you do right now, in up to six plain words, by the part the game is in: "Stand still when she looks". An E in it is drawn
## as the key. Empty: nothing is shown. test_game_tasks.gd asks every game for one.
func task() -> String:
	return ""


## How far you are with it, beside that line: "2/5". Only of what the line itself asks for. Empty: nothing is counted.
func count() -> String:
	return ""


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
	&"minuette": {&"show": &"grin", &"watch": &"happy", &"ending": &"sparkle"},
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


## (Which of them she has is asked once: 21 names looked up in 200, twice each, was 1 to 3 ms every tick. 2026-12-31)
var _my_tallies: Array[StringName] = []
var _tallies_known := false


func _tally() -> int:
	if not _tallies_known:
		_tallies_known = true
		_my_tallies = TALLIES.filter(func(k: StringName) -> bool: return k in self and get(k) is int)
	var n := 0
	for k in _my_tallies:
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
	return OUTRO + (1.5 if _ending == &"lap" else 0.0)


const OUTRO := 2.7
## She comes over first if she is off across the meadow (her face is what you are to see): the
## seconds that has taken.
var _over_t := 0.0
const OVER_MAX := 1.6
var _comes := false


func outro_step(delta: float) -> void:
	if not won or pony == null or not is_instance_valid(pony):
		return
	_road_on()
	_keep_warm()
	var you := player.global_position
	var d := flat(pony.global_position, you)
	if _out_t == 0.0 and _over_t == 0.0:
		_comes = d > 3.6 or not own_faces and _measure_head() \
			and _shot_from(pony.global_position, ((you - pony.global_position) * Vector3(1, 0, 1)).normalized()) == Vector3.ZERO
	if _out_t == 0.0 and _comes and _over_t < OVER_MAX and (_over_t < 0.2 or pony.call("is_dashing")):
		if _over_t == 0.0:
			var to := _beside_spot(you)
			var far := flat(pony.global_position, to)
			pony_to(to, maxf(6.0, far / 1.1))
			pony.set(&"_dash_speed", maxf(6.0, far / 1.1))
		_over_t += delta
		_look_at_her()
		return
	if _out_t == 0.0:
		# (Whatever she was in the middle of running to: here is where she stops.)
		if pony.has_method("is_dashing") and pony.call("is_dashing"):
			pony_to(pony.global_position, 1.0)
		pony_face(you)
		ending(0.0, 0.0)
	_out_t += delta
	ending(_out_t, delta)
	# (Her face is kept by the clock on the wall, this by the game's: worn afresh as it goes.)
	if int(_out_t / 0.4) != int((_out_t - delta) / 0.4):
		show_mood(manner(&"end"), 1.5)
	_run_lens(delta)
	# (She looks at you, whatever her game last had her look at.)
	if _shot_way != Vector3.ZERO and not pony.call("is_dashing"):
		if pony.has_method("turn_to"):
			pony.call("turn_to", you)
		elif way_of(pony).dot(_to_you()) < 0.94:
			pony_face(you)
	# (Not while she runs rings round you: the view would go round with her.)
	if _lens == null and not (_ending == &"lap" and _out_t < 1.5):
		_look_at_her()


## Where she pulls up by you: on her own side, unless something stands in her way there (Rainbow
## Dash stopped behind the post of her arch, reel 2026-12-22).
## (And somewhere her face can be filmed from, before anything.)
func _beside_spot(you: Vector3) -> Vector3:
	var out := ((pony.global_position - you) * Vector3(1, 0, 1)).normalized()
	var fair := Vector3.INF
	var measured := _measure_head()
	for far: float in [2.5, 3.3, 4.2]:
		for turn: float in [0.0, 0.6, -0.6, 1.2, -1.2, 1.9, -1.9, 2.6, -2.6]:
			var p := on_ground(you + out.rotated(Vector3.UP, turn) * far)
			if not is_open(p, 0.6) or not clear_view(pony.global_position, p) or not clear_view(you, p):
				continue
			if fair == Vector3.INF:
				fair = p
			if measured and _shot_from(p, ((you - p) * Vector3(1, 0, 1)).normalized()) != Vector3.ZERO:
				return p
	return fair if fair != Vector3.INF else you + out * 2.4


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


# --- her last look: the whole of her head, and nobody else's ---------------------------------
## The box round her head in her Head bone's own space (hat, horn, ears, mane; not what hangs
## below her chin), and her eyes in it. Measured once from what she wears.
var _head_box := AABB()
var _head_eye := Vector3.ZERO
var _head_sk: Skeleton3D
var _head_bone := -1
const HEAD_PARTS: Array[String] = ["head", "mane", "hair", "ear", "horn", "hat", "glasses", "goggles", "band"]
## How the shot is taken: which way from her it stands, and how it is framed (eased, so that a nod
## does not rock the picture).
var _shot_way := Vector3.ZERO
var _shot_mid := Vector3.INF
var _shot_h := 2.4
## Your own pony is in the picture whichever way it is taken: she fades out of it.
var _shot_hide := false
var _faded: Array[GeometryInstance3D] = []
var _put_by: Array[Node3D] = []


func _measure_head() -> bool:
	if _head_bone >= 0 and is_instance_valid(_head_sk):
		return true
	for k: Node in pony.find_children("*", "Skeleton3D", true, false):
		var b := (k as Skeleton3D).find_bone("Head")
		if b < 0:
			b = (k as Skeleton3D).find_bone("DEF_Head")
		if b >= 0:
			_head_sk = k
			_head_bone = b
			break
	if _head_bone < 0:
		return false
	var rest := _head_sk.get_bone_global_rest(_head_bone)
	var from_rest := rest.affine_inverse()
	var eye := Vector3.ZERO
	var eyes := 0
	for n: String in ["LeftEye", "RightEye"]:
		var e := _head_sk.find_bone(n)
		if e >= 0:
			eye += _head_sk.get_bone_global_rest(e).origin
			eyes += 1
	eye = eye / eyes if eyes > 0 else rest.origin + Vector3(0, 0.25, 0)
	var chin := rest.origin.y - 0.02
	var box := AABB(eye, Vector3.ZERO)
	for m: MeshInstance3D in pony.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or not m.is_visible_in_tree():
			continue
		var own := String(m.name).to_lower()
		var part := false
		for w in HEAD_PARTS:
			part = part or own.contains(w)
		if not part or own.contains("tail"):
			continue
		var bb: AABB
		if m.get_parent() == _head_sk:
			bb = m.transform * m.get_aabb()
		else:
			# (A hat on a bone of its own: from where it sits now, by way of the head it sits on.)
			var live := _head_sk.global_transform * _head_sk.get_bone_global_pose(_head_bone)
			bb = (rest * live.affine_inverse() * m.global_transform) * m.get_aabb()
		if bb.end.y < chin:
			continue
		var low := maxf(bb.position.y, chin)
		bb = AABB(Vector3(bb.position.x, low, bb.position.z), Vector3(bb.size.x, bb.end.y - low, bb.size.z))
		box = box.merge(bb)
	# (Hair down her back is not her head: no farther than this from her eyes.)
	var reach := AABB(eye - Vector3(0.95, 1.0, 0.95), Vector3(1.9, 3.0, 1.9))
	_head_box = box.intersection(reach)
	_head_eye = from_rest * eye
	_head_rest = rest
	return true


var _head_rest := Transform3D.IDENTITY


## Her head as it is held now: [eyes, the corners of the box round it], in the world.
func _head_now() -> Array:
	var live := _head_sk.global_transform * _head_sk.get_bone_global_pose(_head_bone)
	var pts: Array[Vector3] = []
	var back := live * _head_rest.affine_inverse()
	for k in 8:
		pts.append(back * _head_box.get_endpoint(k))
	return [live * _head_eye, pts]


## The frame for a lens standing `way` from her: [what its middle is on, how many metres high].
## Her eyes on the upper third, or lower if she wears something tall; air over the top of her.
func _head_frame(way: Vector3) -> Array:
	var now := _head_now()
	var eye: Vector3 = now[0]
	var right := Vector3.UP.cross(way).normalized()
	var top := 0.0
	var lo := 0.0
	var hi := 0.0
	for p: Vector3 in now[1]:
		var d := p - eye
		top = maxf(top, d.y)
		lo = minf(lo, d.dot(right))
		hi = maxf(hi, d.dot(right))
	var h := maxf(maxf(top / 0.29, 1.75), (hi - lo) / (0.62 * 16.0 / 9.0))
	h = minf(h, maxf(2.7, top / 0.38))
	var over := minf(0.14, 0.42 - top / h)
	return [eye + right * (lo + hi) * 0.5 - Vector3(0, over * h, 0), h]


## How far off the lens stands: nearer where there is no room.
var _shot_back := 3.5


## A lens with that much height in the picture, `back` metres off.
func _shot_fov(h: float) -> float:
	return rad_to_deg(2.0 * atan(h * 0.5 / _shot_back))


## Is any of your own pony in a picture taken from `at` of `mid`, `h` high?
func _in_shot(at: Vector3, mid: Vector3, h: float) -> bool:
	var basis := Basis.looking_at(mid - at, Vector3.UP)
	var f := way_of(player)
	for along: float in [-1.0, -0.5, 0.0, 0.5, 0.9]:
		for up: float in [0.4, 1.2, 1.9]:
			var p := basis.inverse() * (player.global_position + f * along + Vector3(0, up, 0) - at)
			if p.z > -0.15:
				if p.length() < 0.7:
					return true
				continue
			var half := -p.z / _shot_back * h * 0.5
			if absf(p.y) < half + 0.2 and absf(p.x) < half * 16.0 / 9.0 + 0.3:
				return true
	return false


## Nothing between the lens and her head, nor hard by it: walls, trunks, the crowns of trees.
func _shot_room(at: Vector3, eye: Vector3) -> bool:
	if at.y < ground(at.x, at.z) + 0.5 or not _lens_room(at, eye):
		return false
	var space := _space()
	var side := Vector3.UP.cross(at - eye).normalized() * 0.55
	for box in _prop_boxes():
		if box.has_point(at) or box.intersects_segment(eye, at) or box.intersects_segment(eye - Vector3(0, 0.35, 0), at) \
				or box.intersects_segment(eye + side, at) or box.intersects_segment(eye - side, at):
			return false
	for off: Vector3 in [side, -side, side * 1.7, side * -1.7, Vector3(0, 0.5, 0), Vector3(0, -0.6, 0)]:
		var q := PhysicsRayQueryParameters3D.create(eye + off, at, PROPS_MASK | 1 | CollisionLayers.CANOPY)
		q.exclude = [(player as CollisionObject3D).get_rid(), (pony as CollisionObject3D).get_rid()] if player is CollisionObject3D else []
		if not space.intersect_ray(q).is_empty():
			return false
	return true


## What this game has standing about, boxed: none of it is solid to a ray (Cheerilee's apple
## filled the picture).
func _prop_boxes() -> Array[AABB]:
	if _past_props:
		return []
	if _boxed_at == t and _boxed_at >= 0.0:
		return _boxes
	_boxed_at = t
	_boxes.clear()
	for m: Node in find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var bb := mi.global_transform * mi.get_aabb()
		if bb.size.y > 0.25 and bb.size.length() < 12.0:
			_boxes.append(bb.grow(0.12))
	return _boxes


var _boxes: Array[AABB] = []
var _boxed_at := -1.0
## Look for a shot as if her game's own things were not there.
var _past_props := false


## Whatever of her game stands between the lens and her, put away in a puff.
func _clear_props() -> void:
	var fr := _head_frame(_shot_way)
	var eye := pony.global_position + Vector3(0, 1.45, 0)
	var at: Vector3 = (fr[0] as Vector3) + _shot_way * _shot_back + Vector3(0, 0.12, 0)
	var side := Vector3.UP.cross(_shot_way).normalized()
	for n in get_children():
		var c := n as Node3D
		if c == null or c == _lens or not c.visible or c is Decal:
			continue
		for m: Node in c.find_children("*", "MeshInstance3D", true, false):
			var bb := ((m as MeshInstance3D).global_transform * (m as MeshInstance3D).get_aabb()).grow(0.12)
			var hit := bb.has_point(at) or bb.has_point(eye)
			for off: Vector3 in [Vector3.ZERO, side * 0.7, side * -0.7, Vector3(0, -0.7, 0)]:
				hit = hit or bb.intersects_segment(eye + off, at + off * 0.5) != null
			if hit:
				c.visible = false
				puff(bb.get_center(), 1.0, Color(1, 1, 1, 0.7))
				break


## Her left side first, all of it: manes fall over the other eye (Marble, Fluttershy, Rarity and
## Milky Way had no face at all from the right). Then from the front, and only then the right.
const SHOT_TURNS: Array[float] = [48.0, 36.0, 62.0, 24.0, 12.0, -12.0, -24.0, -36.0, -48.0, -62.0]


## The best way to stand for her last look, were she at `at` and facing `facing`; ZERO if there is
## none. Clear of you if it can be (`_shot_hide` says it could not).
func _shot_from(at: Vector3, facing: Vector3) -> Vector3:
	var shift := at - pony.global_position
	var second := Vector3.ZERO
	for i in SHOT_TURNS.size() * 2:
		_shot_back = 3.5 if i < SHOT_TURNS.size() else 2.6
		if second != Vector3.ZERO and (i == 5 or i >= SHOT_TURNS.size()):
			break
		var way := facing.rotated(Vector3.UP, deg_to_rad(SHOT_TURNS[i % SHOT_TURNS.size()]))
		var fr := _head_frame(way)
		var mid: Vector3 = (fr[0] as Vector3) + shift
		var lens := mid + way * _shot_back + Vector3(0, 0.12, 0)
		if not _shot_room(lens, at + Vector3(0, 1.45, 0)):
			continue
		if not _in_shot(lens, mid, float(fr[1])):
			_shot_hide = false
			return way
		if second == Vector3.ZERO:
			second = way
	if second != Vector3.ZERO and _shot_back < 3.0 and _shot_far(at, second):
		_shot_back = 3.5
	_shot_hide = second != Vector3.ZERO
	return second


## (Found while the lens was still at its full distance?)
func _shot_far(at: Vector3, way: Vector3) -> bool:
	var fr := _head_frame(way)
	return _shot_room((fr[0] as Vector3) + at - pony.global_position + way * 3.5 + Vector3(0, 0.12, 0), at + Vector3(0, 1.45, 0))


## You out of the picture and back: the screen-door the camera uses when it is close behind you.
func _fade_you(k: float, and_load := true) -> void:
	if _faded.is_empty():
		if k <= 0.0:
			return
		var root: Node = player.get_node_or_null(^"Visuals")
		for g: GeometryInstance3D in (root if root != null else player).find_children("*", "GeometryInstance3D", true, false):
			_faded.append(g)
		# What you carry goes with you: it hung in the air alone.
		for n in get_children() if and_load else []:
			var c := n as Node3D
			if c != null and c != _lens and c.visible and not c is Decal and flat(c.global_position, player.global_position) < 1.1 \
					and c.global_position.y > ground(c.global_position.x, c.global_position.z) + 0.6:
				_put_by.append(c)
	for g in _faded:
		if is_instance_valid(g):
			g.set_instance_shader_parameter(&"dither_fade", 1.0 - k)
	for c in _put_by:
		if is_instance_valid(c):
			c.visible = k < 0.5
	if k <= 0.0:
		_faded.clear()
		_put_by.clear()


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
	# (A crown has nothing solid in it.) Hers to stand under, not the lens's to look through.
	for tr in _trees():
		var near := Geometry2D.get_closest_point_to_segment(Vector2(tr.x, tr.z), Vector2(at.x, at.z), Vector2(to.x, to.z).lerp(Vector2(at.x, at.z), 0.25))
		if near.distance_to(Vector2(tr.x, tr.z)) < CROWN and at.y < tr.y + 6.0:
			return false
	return true


## Something DRAWN between two points that is not solid to a ray (a garden arch, a bush).
func drawn_between(a: Vector3, b: Vector3) -> bool:
	for id in RenderingServer.instances_cull_ray(a, b, get_world_3d().scenario):
		var o := instance_from_id(id) as GeometryInstance3D
		if o == null or is_ancestor_of(o) or player.is_ancestor_of(o) or pony.is_ancestor_of(o):
			continue
		var many := (o as MultiMeshInstance3D).multimesh if o is MultiMeshInstance3D else null
		for i in mini(many.instance_count, 300) if many != null else 1:
			var box := o.global_transform * o.get_aabb()
			if many != null:
				box = o.global_transform * many.get_instance_transform(i) * many.mesh.get_aabb()
			if box.get_longest_axis_size() < 7.0 and box.size.y > 1.2 and box.intersects_segment(a, b) != null:
				return true
	return false


## The place round `mid` that sees the most of `points`, nothing standing or growing in the way (a
## crown counts): tried the way `first` points first, then round and up from there. Asked for every
## frame: it looks a little at a time (all in one it was 20 to 60 ms), INF till it knows
## (`seen_done`), and INF for good if nowhere sees half of them. One such place to a game.
func seen_from(mid: Vector3, first: Vector3, points: Array[Vector3], fars: Array[float], ups: Array[float], turns: Array[float]) -> Vector3:
	var space := _space()
	if seen_done or space == null:
		return _seen
	if _seek.is_empty():
		_seen_most = points.size() * 0.5
		for up in ups:
			for far in fars:
				for turn in turns:
					var at := mid + first.rotated(Vector3.UP, turn) * far
					at.y = maxf(mid.y, ground(at.x, at.z)) + up
					_seek.append(Vector4(at.x, at.y, at.z, turn))
	var from := Time.get_ticks_usec()
	while _seek_i < _seek.size() and Time.get_ticks_usec() - from < 1200:
		var c := _seek[_seek_i]
		_seek_i += 1
		var at := Vector3(c.x, c.y, c.z)
		var shut := false
		for tr in _trees():
			# (Nor stood in one.)
			shut = shut or flat(tr, at) < 3.4 and at.y < tr.y + 7.0
		if shut:
			continue
		var n := points.size() - 0.3 * absf(c.w)
		var look := (mid - at).normalized()
		for p in points:
			# (In the picture, and not behind something.)
			var q := PhysicsRayQueryParameters3D.create(p, at, CollisionLayers.CANOPY)
			if look.angle_to(p - at) > 0.52 or not _lens_room(at, p) or not space.intersect_ray(q).is_empty() or drawn_between(p, at):
				n -= 1.0
			if n <= _seen_most:
				break
		if n > _seen_most:
			_seen_most = n
			_seen = at
	seen_done = _seek_i >= _seek.size()
	return _seen if seen_done else Vector3.INF


var seen_done := false
var _seen := Vector3.INF
var _seen_most := 0.0
var _seek: Array[Vector4] = []
var _seek_i := 0


## How far a tree's leaves reach, near enough.
const CROWN := 1.9
var _near_trees: Array[Vector3] = []
var _trees_at := Vector3.INF


## The trees round about (the world has thousands: asked for once).
func _trees() -> Array[Vector3]:
	var here := pony.global_position
	if _trees_at == Vector3.INF or flat(_trees_at, here) > 12.0:
		_trees_at = here
		_near_trees.clear()
		if world != null and "tree_spots" in world:
			for tr: Vector3 in world.get("tree_spots"):
				if absf(tr.x - here.x) < 40.0 and absf(tr.z - here.z) < 40.0:
					_near_trees.append(tr)
	return _near_trees


## Under the leaves of a tree?
func under_tree(p: Vector3, reach := CROWN) -> bool:
	for tr in _trees():
		if flat(tr, p) < reach:
			return true
	return false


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
	# (Over your head on the way, and not through it: it came home past the inside of your face.)
	var past := flat(_lens.global_position, player.global_position)
	if past < 1.5 and _lens.global_position.y < player.global_position.y + 3.2:
		_lens.global_position.y += (1.5 - past) * 1.5 * sin(k * PI)
	_lens.fov = lerpf(_lens_was.fov, fov, k)
	_who_passes(delta, into and _lens_k > 0.35)
	if _lens_k <= 0.0 and not into:
		_put_lens_away()


## SOMEPONY WALKS IN FRONT OF THE LENS (filmed 2026-12-24: a neighbor stood before all of Sunset's last look, and
## another before Trixie's table): there is no going round one who is going round herself, so whoever is
## between the lens and its shot is seen through till she is out of it.
var _lens_to := Vector3.ZERO
## Each: [who, how far gone (0 to 1), her meshes, is she in the way].
var _passers := {}
var _passer_t := 0.0


func _who_passes(delta: float, on: bool) -> void:
	_passer_t -= delta
	if on and _passer_t <= 0.0:
		_passer_t = 0.1
		for id: int in _passers:
			_passers[id][3] = false
		var from := _lens_at.origin
		var way := _lens_to - from
		var box := BoxShape3D.new()
		box.size = Vector3(1.3, 2.2, maxf(way.length() - 0.4, 0.5))
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = box
		q.collision_mask = CollisionLayers.PONY
		q.transform = Transform3D(_lens_at.basis, from + way.normalized() * (box.size.z * 0.5 - 0.6))
		if pony is CollisionObject3D and player is CollisionObject3D:
			q.exclude = [(pony as CollisionObject3D).get_rid(), (player as CollisionObject3D).get_rid()]
		for hit in _space().intersect_shape(q, 8):
			var who := hit["collider"] as CharacterBody3D
			if who == null:
				continue
			var id := who.get_instance_id()
			if not _passers.has(id):
				_passers[id] = [who, 0.0, who.find_children("*", "GeometryInstance3D", true, false), true]
			_passers[id][3] = true
	for id: int in _passers.keys():
		var e: Array = _passers[id]
		if not is_instance_valid(e[0]):
			_passers.erase(id)
			continue
		var to := 0.92 if on and bool(e[3]) else 0.0
		if is_equal_approx(e[1], to):
			if to == 0.0:
				_passers.erase(id)
			continue
		e[1] = move_toward(e[1], to, delta / 0.3)
		_thin_out(e)


func _thin_out(e: Array) -> void:
	for m: Variant in e[2]:
		if is_instance_valid(m):
			(m as GeometryInstance3D).set_instance_shader_parameter(&"dither_fade", 1.0 - float(e[1]))


## A show that is seen best from one place (Rainbow Dash's lap, from up over the meadow): where the
## lens stands for it. INF: it stands nearer in, on your side, and follows demo_focus().
func show_from() -> Vector3:
	return Vector3.INF


## A moment in play that must be SEEN (Trixie's shuffle, over your own shoulder: you stood on the
## ball): [where the lens stands, what it looks at], or [] for your own camera. Kept short; you are
## seen through if you are in the way.
func play_shot() -> Array:
	return []


## A game seen from one place for long keeps you solid: you are half of what there is to see.
var shot_fades := true
var _shot_fade := 0.0
var _shot_faded := false


func _in_way(at: Vector3, to: Vector3) -> bool:
	var you := player.global_position + Vector3(0, 0.9, 0)
	return Geometry3D.get_closest_point_to_segment(you, at, to).distance_to(you) < 1.5


## The show, from near enough to see what she does.
func _show_shot(delta: float) -> void:
	var into := false
	# (Not while you are off somewhere else: the show's clock stands still then, and its camera kept the picture for as long, with no
	# button by anypony you stood beside. Carrot Top's, 26 m off, 25 s: played 2027-01-02.)
	if show_lens and phase == &"show" and _show_live and t - _show_from < show_seconds - 0.7 and not far_from_it():
		var want := demo_focus()
		if want != Vector3.INF:
			_lens_focus = want if _lens_focus == Vector3.INF else _lens_focus.lerp(want, 1.0 - exp(-delta * 5.0))
			var at := show_from()
			if at == Vector3.INF:
				if _show_off == Vector3.INF:
					_show_off = _pick_show_off()
				at = _lens_focus + _show_off
				at.y = maxf(at.y, ground(at.x, at.z) + 0.9)
				_room_t -= delta
				var shut := false
				if _show_off != Vector3.ZERO and _room_t <= 0.0:
					_room_t = 0.2
					shut = not _sees(at, _lens_focus)
					# YOU, OR SHE, WALKED INTO IT: the place was looked at once, when the show began, and in half of all the games
					# your own back was what a stranger saw of it (2026-12-31). It cuts to another, once in a while at most.
					_block_t = _block_t + 0.2 if _body_before(at, _lens_focus) else 0.0
					if _block_t >= 0.4 and t - _cut_at > 1.0:
						_cut_at = t
						_block_t = 0.0
						shut = true
				if _show_off != Vector3.ZERO and (shut or flat(pony.global_position, at) < 2.6):
					# She has walked up to it, or walked on and it followed her into a wall (Apple
					# Bloom's whole show was the inside of Sunny Acres): it stands somewhere else.
					_show_off = _pick_show_off()
					at = _lens_focus + _show_off
					if shut:
						_show_at = Vector3.INF
				# (Glides there.)
				_show_at = at if _show_at == Vector3.INF else _show_at.lerp(at, 1.0 - exp(-4.0 * delta))
				at = _show_at
			if _show_off != Vector3.ZERO:
				if _lens_open():
					into = true
					_lens_at = Transform3D(Basis.looking_at(_lens_focus - at, Vector3.UP), at)
					_lens_to = _lens_focus
	else:
		_lens_focus = Vector3.INF
		_show_off = Vector3.INF
		_show_at = Vector3.INF
		var shot := play_shot() if phase == &"play" else []
		var at := Vector3.INF
		if not shot.is_empty():
			_watching = false
			at = _clear_shot(_play_sight, shot[0], shot[1], delta)
		else:
			_play_sight.start()
			shot = _follow_lens(delta)
			if not shot.is_empty():
				at = shot[0]
		if at != Vector3.INF and _lens_open():
			into = true
			_lens_at = Transform3D(Basis.looking_at((shot[1] as Vector3) - at, Vector3.UP), at)
			_lens_to = shot[1]
		_shot_fade = move_toward(_shot_fade, 0.75 if into and shot_fades and not _watching and _in_way(at, shot[1]) else 0.0, delta / 0.25)
		if _shot_fade > 0.0 or _shot_faded:
			_shot_faded = _shot_fade > 0.0
			_fade_you(_shot_fade, false)
	_lens_move(delta, into, SHOW_FOV, 0.7)
	# Backed up against something, your own shoulder was the whole of the show: see through it.
	var cam := get_viewport().get_camera_3d()
	# (Only what is really before her, and never the whole of you: owner 2026-12-26, "Invisible during lotus minigame". With
	# the lens within three metres you were gone for all of her show, in the way or not.)
	var look := demo_focus() if phase == &"show" and _show_live else Vector3.INF
	var close := look != Vector3.INF and cam != null and flat(cam.global_position, player.global_position) < 3.0 \
			and _in_way(cam.global_position, look)
	if close or _show_hide > 0.0:
		_show_hide = move_toward(_show_hide, 0.7 if close else 0.0, delta / 0.3)
		_fade_you(_show_hide, false)


# --- nothing between the lens and what it is on ------------------------------------------------
## (Playtest 2026-12-24: "tracking a pony minigame through a wall so you can't see anything".) Looked at every
## LOOK_EVERY s. Shut off for BLIND_MOST and the lens goes round, up or in to the nearest way that is clear,
## keeps to it, and comes back once its own place has been clear for a while.
const LOOK_EVERY := 0.1
const BLIND_MOST := 0.25
## Ways off a shot's own place, nearest first: [round it (rad), up (m), how much of the distance].
static var _ways: Array[Vector3] = []


class Sight extends RefCounted:
	const OWN := Vector3(0, 0, 1)
	var way := OWN
	var want := OWN
	var next := 0.0
	var blind := 0.0
	var clear := 0.0
	var fresh := true
	var lost := false

	func start() -> void:
		if fresh:
			return
		way = OWN
		want = OWN
		next = 0.0
		blind = 0.0
		clear = 0.0
		fresh = true
		lost = false


var _play_sight := Sight.new()
var _watch_sight := Sight.new()


## Is `to` in plain sight from `at`: nothing solid between, no crown of a tree, nothing drawn (that
## last one is dear, 0.3 ms: whoever tries many places asks it of few)?
func _sees(at: Vector3, to: Vector3, all := true) -> bool:
	if not _lens_room(at, to):
		return false
	var q := PhysicsRayQueryParameters3D.create(to, at, CollisionLayers.CANOPY)
	return _space().intersect_ray(q).is_empty() and not (all and drawn_between(to, at))


## Is there a wall (or a roof) where the lens would stand?
func _in_wall(at: Vector3) -> bool:
	var space := _space()
	if space == null:
		return false
	var q := _ball(0.3)
	q.transform = Transform3D(Basis(), at)
	return not space.intersect_shape(q, 1).is_empty()


func _way_at(at: Vector3, to: Vector3, way: Vector3) -> Vector3:
	var off := at - to
	var p := to + Vector3(off.x, 0, off.z).rotated(Vector3.UP, way.x) * way.z + Vector3(0, off.y * way.z + way.y, 0)
	p.y = maxf(p.y, ground(p.x, p.z) + 0.6)
	return p


## Where a lens meant for `at`, on `to`, stands this frame; INF if it can see it from nowhere. `also`: something
## else to be kept in sight if it can be (you, when it is she who is watched).
func _clear_shot(s: Sight, at: Vector3, to: Vector3, delta: float, also := Vector3.INF) -> Vector3:
	s.next -= delta
	if s.next <= 0.0:
		s.next = LOOK_EVERY
		var here := _way_at(at, to, s.want)
		if _sees(here, to) and not _in_wall(here):
			s.blind = 0.0
			s.lost = false
			if s.want != Sight.OWN:
				s.clear = s.clear + LOOK_EVERY if _sees(at, to) and not _in_wall(at) else 0.0
				if s.clear >= 1.2:
					s.want = Sight.OWN
		else:
			s.clear = 0.0
			s.blind += LOOK_EVERY
			if s.fresh or s.lost or s.blind >= BLIND_MOST:
				var way := _nearest_way(at, to, s.want, also)
				s.lost = way == Vector3.INF
				if not s.lost:
					s.want = way
					s.blind = 0.0
		if s.fresh:
			s.fresh = false
			s.way = s.want
	if s.lost:
		return Vector3.INF
	s.way = s.way.lerp(s.want, 1.0 - exp(-6.0 * delta))
	var p := _way_at(at, to, s.way)
	if s.way.distance_to(s.want) > 0.05 and _in_wall(p):
		# Never through a wall: a cut, then.
		s.way = s.want
		p = _way_at(at, to, s.way)
	return p


func _nearest_way(at: Vector3, to: Vector3, from: Vector3, also: Vector3) -> Vector3:
	if _ways.is_empty():
		for turn: float in [0.0, 0.35, -0.35, 0.7, -0.7, 1.1, -1.1, 1.6, -1.6, 2.2, -2.2, PI]:
			for up: float in [0.0, 1.3, 3.0, 5.0]:
				for near: float in [1.0, 0.7, 0.45]:
					_ways.append(Vector3(turn, up, near))
		_ways.sort_custom(func(a: Vector3, b: Vector3) -> bool: return _far_off(a, Sight.OWN) < _far_off(b, Sight.OWN))
	var second := Vector3.INF
	var least := INF
	var asked := 0
	for w in _ways:
		var p := _way_at(at, to, w)
		if not _sees(p, to, false) or _in_wall(p):
			continue
		if asked < 6:
			asked += 1
			if drawn_between(to, p):
				continue
		if also != Vector3.INF and not _sees(p, also, false):
			if second == Vector3.INF:
				second = w
			continue
		# (Nearest to where it is now, of those nearest its own place.)
		var n := _far_off(w, Sight.OWN) + 0.5 * _far_off(w, from)
		if n < least:
			least = n
			second = w
		if _far_off(w, Sight.OWN) > least:
			break
	return second


static func _far_off(a: Vector3, b: Vector3) -> float:
	return absf(a.x - b.x) + 0.35 * absf(a.y - b.y) + 1.1 * absf(a.z - b.z)


## THE PONY YOU FOLLOW: in these games she leads and you go after her, so she is what must be seen, by your own
## camera or, with a wall between, by a lens that comes round it. INF: nopony. Override for another.
const FOLLOWED: Array[StringName] = [&"bonbon", &"braeburn", &"spitfire"]


func watched() -> Vector3:
	manner(&"show")
	return pony.global_position + Vector3(0, 1.0, 0) if _id in FOLLOWED and pony != null else Vector3.INF


var _watching := false
var _watch_t := 0.0
var _watch_off := Vector3.ZERO
var _unseen := 0.0
var _watch_seen := 0.0
var _watch_next := 0.0


## [where the lens stands, what it is on] while your own camera cannot see her, else [].
func _follow_lens(delta: float) -> Array:
	var her := watched() if phase == &"play" else Vector3.INF
	var cam: Camera3D = _lens_was if _lens != null else get_viewport().get_camera_3d()
	if her == Vector3.INF or cam == null or not is_instance_valid(cam):
		_watching = false
		return []
	_watch_next -= delta
	_watch_t += delta
	if _watch_next <= 0.0:
		_watch_next = LOOK_EVERY
		var seen := _sees(cam.global_position, her)
		_unseen = 0.0 if seen else _unseen + LOOK_EVERY
		_watch_seen = _watch_seen + LOOK_EVERY if seen else 0.0
	if not _watching:
		if _unseen < BLIND_MOST:
			return []
		_watching = true
		_watch_t = 0.0
		_watch_sight.start()
		_watch_off = cam.global_position - her
		var out := Vector3(_watch_off.x, 0, _watch_off.z)
		out = (out.normalized() if out.length() > 0.5 else Vector3.BACK) * clampf(out.length(), 4.5, 8.0)
		_watch_off = Vector3(out.x, clampf(_watch_off.y, 1.8, 3.6), out.z)
	elif _watch_t > 1.4 and _watch_seen >= 0.5:
		_watching = false
		return []
	# (Your own camera turns to her meanwhile: it is to have her in it when it is given back.)
	var r := _find_rig()
	if r != null:
		r.call("frame_point", _beside_you(her), 0.1)
	var at := _clear_shot(_watch_sight, her + _watch_off, her, delta, player.global_position + Vector3(0, 1.0, 0))
	return [at, her] if at != Vector3.INF else []


## Where the lens stands for the show, from what it looks at, kept to for all of it: your side if
## it can, round and up from there till nothing is in the way. (It was measured from your own camera
## every frame, and with that squeezed up against a tree there was no shot at all: Sweetie Belle's
## first notes were watched past your own legs.) ZERO: nowhere.
var _show_off := Vector3.INF
var _show_at := Vector3.INF
var _show_hide := 0.0
var _room_t := 0.0


var _block_t := 0.0
var _cut_at := -9.0


## Is your body in the picture's way, or hers right before the lens?
func _body_before(at: Vector3, to: Vector3) -> bool:
	var you := player.global_position + Vector3(0, 0.9, 0)
	var on := Geometry3D.get_closest_point_to_segment(you, at, to)
	if on.distance_to(you) < 1.0 and on.distance_to(to) > 1.2:
		return true
	var ahead := (to - at) * Vector3(1, 0, 1)
	for who: Node3D in [player, pony]:
		var d := (who.global_position - at) * Vector3(1, 0, 1)
		if d.length() < 2.6 and d.dot(ahead) > 0.0:
			return true
	return false


func _pick_show_off() -> Vector3:
	var back := (player.global_position - _lens_focus) * Vector3(1, 0, 1)
	var dir := back.normalized() if back.length() > 0.5 else Vector3.BACK
	var far := clampf(back.length() * 0.75, 5.0, 7.5)
	var asked := 0
	for up: float in [0.9, 2.6, 4.2, 7.2]:
		for turn: float in [0.0, 0.35, -0.35, 0.7, -0.7, 1.1, -1.1, 1.6, -1.6]:
			var off := dir.rotated(Vector3.UP, turn) * far + Vector3(0, up, 0)
			var at := _lens_focus + off
			at.y = maxf(at.y, ground(at.x, at.z) + 0.9)
			var you := Geometry3D.get_closest_point_to_segment(player.global_position + Vector3(0, 1, 0), _lens_focus, at)
			if you.distance_to(player.global_position + Vector3(0, 1, 0)) < 1.5 or not _sees(at, _lens_focus, false):
				continue
			# (Nor your own face filling half of it, nor a barrel.)
			var from_lens := (player.global_position - at) * Vector3(1, 0, 1)
			if from_lens.length() < 4.0 and from_lens.dot(-off * Vector3(1, 0, 1)) > 0.0:
				continue
			# (Nor hers: Minuette walked up to it and looked in.)
			var shut := flat(pony.global_position, at) < 3.0
			for box in _prop_boxes():
				shut = shut or box.has_point(at) or box.intersects_segment(at, at.lerp(_lens_focus, 0.6)) != null
			if not shut and asked < 6:
				asked += 1
				shut = drawn_between(_lens_focus, at)
			if not shut:
				return off
	return Vector3.ZERO


func _run_lens(delta: float) -> void:
	if _out_t < (1.4 if _ending == &"lap" else 0.15):
		return
	var into := _out_t < _outro_len() - 0.45
	if into and _measure_head():
		if pony.call("is_dashing") and _out_t > _outro_len() * 0.45:
			# (Up against something, still running: that is far enough. Milky Way kept her back to you.)
			pony_to(pony.global_position, 1.0)
			pony_face(player.global_position)
		if _shot_way == Vector3.ZERO and not _no_shot and (not pony.call("is_dashing") or _out_t > _outro_len() * 0.5):
			_shot_way = _shot_from(pony.global_position, _to_you())
			if _shot_way == Vector3.ZERO:
				# Only her own game is in the way (an hourglass, a balloon): it is over, so out it goes.
				_past_props = true
				_shot_way = _shot_from(pony.global_position, _to_you())
				_past_props = false
				if _shot_way != Vector3.ZERO:
					_clear_props()
			if _shot_way == Vector3.ZERO and not _hopped and flat(pony.global_position, player.global_position) > 4.6:
				# She could not get to you (a house between: Pokey Pierce, ten metres off in a corner):
				# a puff there, a puff here, and here she is.
				_hopped = true
				var to := _beside_spot(player.global_position)
				puff(pony.global_position + Vector3(0, 0.8, 0), 2.4, Color(1, 1, 1, 0.9))
				pony_to(to, 1.0)
				pony.global_position = to + Vector3(0, 0.05, 0)
				pony_face(player.global_position)
				puff(to + Vector3(0, 0.8, 0), 2.4, Color(1, 1, 1, 0.9))
				_shot_way = _shot_from(pony.global_position, _to_you())
			_no_shot = _shot_way == Vector3.ZERO
		elif _shot_way != Vector3.ZERO and _shot_way.dot(_to_you()) < 0.4:
			# (She came round you after it was chosen, and her back was to it: Milky Way, Marble.)
			_shot_way = _shot_from(pony.global_position, _to_you())
			_shot_mid = Vector3.INF
			_no_shot = _shot_way == Vector3.ZERO
		into = _shot_way != Vector3.ZERO and _lens_open()
		if into:
			var fr := _head_frame(_shot_way)
			if _shot_mid == Vector3.INF:
				_shot_mid = fr[0]
				_shot_h = fr[1]
			else:
				var k := 1.0 - exp(-(12.0 if pony.call("is_dashing") else 4.0) * delta)
				_shot_mid = _shot_mid.lerp(fr[0], k)
				_shot_h = lerpf(_shot_h, maxf(float(fr[1]), _shot_h - 0.2), k)
			var at := _shot_mid + _shot_way * _shot_back + Vector3(0, 0.12, 0)
			_lens_at = Transform3D(Basis.looking_at(_shot_mid - at, Vector3.UP), at)
			_lens_to = _shot_mid
			_shot_hide = _shot_hide or _in_shot(at, _shot_mid, _shot_h)
			# (She walks on after the way was chosen: seven towels stood before Lotus' face, 2026-12-26.)
			_props_t -= delta
			if _props_t <= 0.0:
				_props_t = 0.25
				_clear_props()
			# What she says is read across the foot of the picture: over her head it was cut off.
			for c in pony.get_children():
				if c is Label3D and c.has_meta(&"bark"):
					var up := pony.global_position + Vector3(0, 2.55, 0)
					(c as Label3D).global_position = up.lerp(_shot_mid - Vector3(0, _shot_h * 0.36, 0) + _shot_way * 0.7, smoothstep(0.0, 1.0, _lens_k))
	else:
		into = false
	_lens_move(delta, into, _shot_fov(_shot_h), 0.5)
	if _shot_hide:
		_hide_k = move_toward(_hide_k, 1.0 if into and _lens_k > 0.3 else 0.0, delta / 0.25)
		_fade_you(_hide_k)


var _props_t := 0.0
var _no_shot := false
var _hopped := false
var _hide_k := 0.0


## From her to you, flat: the way she faces for it.
func _to_you() -> Vector3:
	var d := (player.global_position - pony.global_position) * Vector3(1, 0, 1)
	return d.normalized() if d.length() > 0.2 else way_of(pony)


func _put_lens_away() -> void:
	_fade_you(0.0)
	for e: Array in _passers.values():
		e[1] = 0.0
		_thin_out(e)
	_passers.clear()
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
			if _on_beat(1, s, 0.5) and flat(pony.global_position, you) > 4.8:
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
			if s < 1.3:
				_shot_way = Vector3.ZERO
				var a := float(get_meta(&"lap")) + s * TAU / 1.3 + 0.5
				pony_to(you + Vector3(sin(a), 0, cos(a)) * 2.4, 9.0)
			if _on_beat(1, s, 1.35):
				pony_to(pony.global_position, 1.0)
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
			if _on_beat(0, s, 0.3) and flat(pony.global_position, you) > 3.0:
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
				hearts(4)
		&"sparkle":
			# Her magic, in a ring round the two of you.
			if _on_beat(0, s, 0.0):
				pony_act(&"hop")
				magic(1.4)
			if s < 1.4 and int(s / 0.07) != int((s - _d) / 0.07):
				var a := s * TAU / 0.7
				glint(you.lerp(pony.global_position, 0.5) + Vector3(sin(a) * 2.2, 0.3 + s, cos(a) * 2.2),
					Color.from_hsv(0.75 + 0.15 * sin(a), 0.45, 1.0))
			if _on_beat(1, s, 1.4):
				pony_act(&"nod")
				hearts(4)


## Her horn lights, and `things` with it, for `secs` (systems/horn_glow.gd; nothing if she has none).
func magic(secs: float, things: Array = [], big := false) -> void:
	HornGlow.cast(pony, secs, things)
	if big:
		HornGlow.flare(pony, secs)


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
## HOW FAR BACK YOUR OWN CAMERA STANDS FOR HER GAME, metres (camera_rig.gd stand_back()); 0: where it always is. For a
## game played all round you: with 3.5 m of arm half of what you had to run to was behind you or past the edge.
func stands_back() -> float:
	return 0.0


var _stood := 0.0


func _stand_back(on: bool) -> void:
	var to := stands_back() if on else 0.0
	if to == _stood:
		return
	var r := _find_rig() if is_inside_tree() or rig != null else null
	if r != null and is_instance_valid(r) and r.has_method("stand_back"):
		r.call("stand_back", to)
		_stood = to


func waiting() -> bool:
	return phase == &"show" and not _show_live


# --- for subclasses ----------------------------------------------------------------------

func _process_game(delta: float, dist: float) -> void:
	if done:
		return
	# Somebody else took you off it (a scene, your bed, player.gd's own net).
	if riding and "carried" in player and player.get(&"carried") == Vector3.INF:
		ride_lost()
	_wear_mood(delta)
	if phase == &"show" and not _show_live:
		# On her way to her spot she goes round the houses, waited for or not. (She stopped at the first corner for good,
		# and Twilight's telescope stood round it: her game never began. 2026-12-24.)
		_road_on()
		# Nor through a house (the town is all corners): she waits till you can see her, or a
		# few seconds if something will not get out of the way.
		var hidden := false
		if dist > SHOW_RADIUS and dist < 30.0 and _by_her_things():
			dist = SHOW_RADIUS
		if dist <= SHOW_RADIUS and _unseen_t < UNSEEN_MAX and pony != null:
			hidden = not pony.has_meta(&"first_turn") and not clear_view(player.global_position, pony.global_position)
			_unseen_t += delta
		var off := far_from_it()
		# (Where she begins from she walks to herself, while it waits; from far off too, if you are the one who is there.)
		var place := her_place()
		var there := place == Vector3.INF or dist > 30.0 and flat(player.global_position, place) > 30.0 or goes_to(place, delta)
		_ring_ahead(off or flat(player.global_position, _arena_c) > SEE_ARENA if _arena_c != Vector3.INF and pony != null else false)
		if dist > SHOW_RADIUS or hidden or off or not there:
			if not there:
				return
			# You came to her and her ground is farther on: she goes ahead to it. (She waited by you for good, and it for
			# you: Flitter, 135 s, 2026-12-27.)
			if pony != null and _arena_c != Vector3.INF and flat(player.global_position, pony.global_position) < SHOW_RADIUS \
					and flat(player.global_position, _arena_c) > SEE_ARENA and flat(pony.global_position, _arena_c) > 3.0:
				if not pony.call("is_dashing"):
					pony_to(_arena_c, 5.0)
				return
			# Too far to see it: she waves you over now and then, and the show waits.
			_beckon_t -= delta
			if _beckon_t <= 0.0 and pony != null:
				_beckon_t = 4.0
				pony_face(player.global_position)
				pony_act(&"rear")
			return
		_ring_ahead(false)
		_show_live = true
		_show_from = t
		if pony != null:
			pony.set_meta(StageActor.AT_HER_GAME, true)
		if _tumble == null:
			_tumble = load("res://char_games/tumble_helper.gd").make(self)
		if _tumble != null:
			_tumble.show_started()
		_sky(sky_game)
		frame_camera(FRAME_SECONDS)
	if t == 0.0:
		_warm_the_catch()
	t += delta
	_keep_warm()
	_road_on()
	_keep_framed(delta)
	if _find_rig() != null:
		_show_shot(delta)
	if phase == &"show":
		# (You walked off in the middle of it: it goes no further till you are back.)
		if far_from_it():
			t -= delta
			return
		demo(delta, t - _show_from)
		# (Off the ground by the time it is played on: up against a bush she waited there till play began.)
		if _tumble != null:
			_tumble.in_show(delta)
		if t - _show_from >= show_seconds:
			phase = &"play"
			start_play()
		return
	play_t += delta
	_stand_back(true)
	_idle_by_her(delta)
	if not eased and play_t >= timeout:
		eased = true
		make_easier()
	step(delta, dist)
	if _tumble != null:
		_tumble.step(delta)


## You are nowhere near where it is played. Neither show nor play begins then, whoever you stand by (2026-12-31).
func far_from_it() -> bool:
	return _arena_c != Vector3.INF and is_instance_valid(player) and flat(player.global_position, _arena_c) > maxf(_look_r, arena_size()) + FAR_FROM_IT


const FAR_FROM_IT := 7.0
var _way_ring: Decal


## SHE SHOWS THE WAY: while her game waits for you and its ground is farther on, there is a ring of light on it.
func _ring_ahead(on: bool) -> void:
	if on and not is_instance_valid(_way_ring):
		_way_ring = ground_cue(on_ground(_arena_c), Color(1.0, 0.85, 0.3), 1.6)
	elif not on and is_instance_valid(_way_ring):
		_way_ring.queue_free()
		_way_ring = null


## Where she has to be when her show begins, once it is laid out; INF: anywhere. Override.
func her_place() -> Vector3:
	return Vector3.INF


## To the middle of her ground on her own feet, or put there while nobody looks: true once she is there. (Bon Bon, Mane
## Allgood, Lyra, Pokey Pierce, Scootaloo and three more were set down on it before your eyes, 2026-12-31.)
const THERE_BY := 9.0
const THERE_ANYHOW := 25.0
var _there_t := 0.0


func goes_to(at: Vector3, delta: float) -> bool:
	if pony == null or flat(pony.global_position, at) < 0.65:
		return true
	_there_t += delta
	# (After THERE_ANYHOW there is no way there: a game that never begins is worse.)
	if not pony.has_method("dash_to") or _there_t > THERE_ANYHOW or not _in_picture(pony.global_position) and not _in_picture(at):
		pony.global_position = on_ground(at) + Vector3(0, 0.05, 0)
		return true
	if not pony.call("is_dashing"):
		# (She cannot get there: it is played from where she got to, if that is on it.)
		if _there_t > THERE_BY and flat(pony.global_position, at) < 1.5:
			return true
		_road_next = 0.0
		pony_to(at, 5.0)
	return false


func _in_picture(at: Vector3) -> bool:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	return cam != null and (cam.is_position_in_frustum(at + Vector3.UP * 0.2) or cam.is_position_in_frustum(at + Vector3.UP * 1.6))


## You stand by what she has set out, and she is on its far side: that is near her. (Owner 2026-12-26: "Seeing a catchable
## pony but not triggering something or knowing what to do is annoying". From beside their things a third of the games
## never began: scenes/test/start_probe.gd.)
const BY_HER_THINGS := 3.0
func _by_her_things() -> bool:
	for n in get_children():
		if n is Node3D and not n is Camera3D and (n as Node3D).visible \
				and flat((n as Node3D).global_position, player.global_position) < BY_HER_THINGS:
			return true
	return false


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
		# (Nothing on the ground is offered in the middle of the sky: hud.gd set_prompt.)
		if on:
			add_to_group(&"sky_games")
		elif is_in_group(&"sky_games"):
			remove_from_group(&"sky_games")


## HER GAME IS OVER, WHEREVER IT WAS: whatever it hid is there again. (Sunset is out of sight behind a glass for a second at a
## time; walk off then, or have a story take you away, and she was gone for the rest of the day with her name still on the
## compass. 2026-12-30.) A film that has her put away is left to it, and gives her back seen.
func _unhide() -> void:
	if not is_instance_valid(pony) or pony.visible:
		return
	if pony.has_meta(StageActor.AWAY):
		pony.get_meta(StageActor.AWAY)[1] = true
	else:
		pony.visible = true


func _exit_tree() -> void:
	if is_instance_valid(pony) and pony.has_meta(StageActor.AT_HER_GAME):
		pony.remove_meta(StageActor.AT_HER_GAME)
	_unhide()
	worked_ahead()
	wears_no_more()
	you_wear_no_more()
	if _upped:
		pony_up(0.0)
	_sky(false)
	_stand_back(false)
	_put_lens_away()
	ride_end()
	# Put away unwon: Tumble stops watching and follows you again.
	if _tumble != null and not won:
		_tumble.finished(false)


## Walk up to her mid-game, stop, and press E: may she show it again now? (Only for whoever stands by her with nothing on
## for ASK_AFTER s. 2026-12-25: the button stood over her all through Shining Armor's game, which has no button, and all
## through Trixie's shuffle, where one press too early for a hat was her whole show again.)
const ASK_AFTER := 1.5
var _near_t := 0.0


func can_ask() -> bool:
	return _may_ask() and _near_t >= ASK_AFTER


func _may_ask() -> bool:
	return phase == &"play" and not done and not riding and pony != null and player != null \
		and flat(player.global_position, pony.global_position) <= ASK_RADIUS and not can_act()


func _idle_by_her(delta: float) -> void:
	_near_t = _near_t + delta if _may_ask() and player_still() else 0.0


## She shows it again: the whole show (the round put back first), or, for a game whose show
## cannot run twice, a look, a nod and her line, with the camera framing her game.
func ask() -> void:
	if done:
		return
	if riding:
		ride_lost()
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
	_stand_back(false)
	sound(&"ui_confirm")
	if pony != null:
		pony_face(player.global_position)
		show_mood(manner(&"end"), OUTRO + OVER_MAX + 1.0)
		# (Won by a unicorn: your own horn, in your own color.)
		HornGlow.cast(player, 1.4)
		HornGlow.flare(player)
		_ending = manner(&"ending")
		_framed = 0.0
		_frame_side = 0.0
	if _tumble != null:
		_tumble.finished(true)
	finished.emit(true)
	_warm_the_catch()


## WHAT HER CATCH NEEDS IS READ AS HER GAME BEGINS (lag, owner 2026-12-24: "Rare catch the full screen
## ones all laggy"): the sparkles' script and the rare one's tune were read from the disk and compiled in the
## frame she was won, 10 to 20 ms of it. On a worker thread now, and kept.
## Kept on the tree's root, never in a static: a material that outlives the rendering server aborts the game as
## it quits.
const CATCH_KEPT := &"catch_kept"
static var _warming: Array[String] = []


func _warm_the_catch() -> void:
	if not is_inside_tree() or get_tree().root.has_meta(CATCH_KEPT) or not _warming.is_empty():
		return
	_warming.append("res://world/bloom_ceremony.gd")
	var music := get_node_or_null(^"/root/Music")
	if music != null:
		var tunes: Dictionary = (music.get_script() as Script).get_script_constant_map().get("STINGS", {})
		for id: StringName in [&"rare", &"first_catch"]:
			if tunes.has(id) and ResourceLoader.exists(tunes[id]):
				_warming.append(tunes[id])
	for path in _warming:
		ReaderScript.ask(path)


## One a call, once it is read.
func _keep_warm() -> void:
	_star_done()
	if _warming.is_empty():
		return
	var st := ReaderScript.status(_warming[0])
	if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return
	var path: String = _warming.pop_front()
	if st == ResourceLoader.THREAD_LOAD_LOADED:
		var read := ReaderScript.take(path)
		_keep_on_root(get_tree().root, [read])
		if read is GDScript:
			_spark_from = read
			_star_task = WorkerThreadPool.add_task(Callable(read, &"star_texture"), false, "catch star")


## The sparkles' star is drawn dot by dot (25 ms), so that is done on a worker thread. The sparkles themselves
## are made here: made on the worker, they aborted the game as it quit. Their materials are kept, for an engine
## material's shader is thrown away with the last that uses it, and was built over again, 7 ms, for every
## pony won.
static var _spark_from: GDScript = null
static var _star_task := -1


func _star_done() -> void:
	if _star_task < 0 or not WorkerThreadPool.is_task_completed(_star_task):
		return
	WorkerThreadPool.wait_for_task_completion(_star_task)
	_star_task = -1
	_spark_ahead(_spark_from, get_tree().root)


static func _spark_ahead(from: GDScript, root: Window) -> void:
	var spark := from.call("sparkles", [Color.WHITE, Color.WHITE, Color.WHITE] as Array[Color]) as GPUParticles3D
	_keep_on_root(root, [spark.process_material, spark.draw_pass_1])
	spark.free()


## All of it while the game loads (registry.gd keep_all()): the star's shader and picture were 8 to 25 ms of the first game
## of every session, just as the pony began to show you.
static func warm_at_load(root: Window) -> void:
	if root.has_meta(CATCH_KEPT):
		return
	_spark_ahead(load("res://world/bloom_ceremony.gd"), root)
	(load("res://world/smash.gd") as GDScript).call("warm", root)
	var music := root.get_node_or_null(^"Music")
	if music != null:
		var tunes: Dictionary = (music.get_script() as Script).get_script_constant_map().get("STINGS", {})
		for id: StringName in [&"rare", &"first_catch"]:
			if tunes.has(id) and ResourceLoader.exists(tunes[id]):
				_keep_on_root(root, [load(tunes[id])])


static func _keep_on_root(root: Window, more: Array) -> void:
	if is_instance_valid(root):
		root.set_meta(CATCH_KEPT, (root.get_meta(CATCH_KEPT, []) as Array) + more)


## A SOFT FAIL: counted, a small "aw", the round put back at once. Never a fail screen.
func fail() -> void:
	if not off_is_a_miss() and wandered_off():
		# (Her round is put back, and nobody is told off: 2026-12-24, eleven misses for ten seconds behind a tree.)
		reset_round()
		return
	missed.emit()
	misses += 1
	sound(&"ui_back")
	show_mood(manner(&"bad"), 1.8)
	reset_round()


## Is running off the very thing you must not do in it (Rarity's gems)? Override.
func off_is_a_miss() -> bool:
	return false


## Gone right out of her ground (and of her sight), half way through: nothing that happens there is your doing.
func wandered_off() -> bool:
	if phase != &"play" or riding or _arena_c == Vector3.INF or not is_instance_valid(player) or not is_instance_valid(pony):
		return false
	return flat(player.global_position, _arena_c) > _look_r + 7.0 and flat(player.global_position, pony.global_position) > 9.0


## Kept for older code: a miss is a fail.
func miss() -> void:
	fail()


## One short bark in her bubble (flavor only; nothing the player needs).
func say(text: String) -> void:
	assert(text.length() <= 32, "a bark is one short line: %s" % text)
	if phase == &"show" and line == "":
		line = text
	if pony != null and is_instance_valid(pony) and pony.is_inside_tree():
		(load("res://ui/bark.gd")).game_line(pony, text)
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


## Where something is coming down (ground_cue.gd drop()): drop_fill() it from 0 to 1, full is down.
func drop_cue(at: Vector3, good: bool, radius: float) -> Node3D:
	var n := GroundCueScript.drop(good, radius)
	add_child(n)
	n.global_position = on_ground(at)
	return n


func drop_fill(n: Node3D, k: float) -> void:
	GroundCueScript.drop_at(n, k)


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


## SOMETHING WORKED OUT BY SUMS, not read from a file (Lyra's strings, note by note: 40 ms in the
## frame her game began): `work` runs on a worker thread from begin() on, while the ground is
## looked over, and worked_ahead() waits for whatever is left of it. It must touch no node.
var _work := -1


func work_ahead(work: Callable) -> void:
	_work = WorkerThreadPool.add_task(work, false, "a pony's game")


func worked_ahead() -> void:
	if _work >= 0:
		WorkerThreadPool.wait_for_task_completion(_work)
		_work = -1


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


## One ball a size, kept: a game laying itself out asks hundreds of times (lag 1A, 2026-12-22).
static var _balls := {}


static func _ball(need: float) -> PhysicsShapeQueryParameters3D:
	var q: PhysicsShapeQueryParameters3D = _balls.get(need)
	if q == null:
		var sh := SphereShape3D.new()
		sh.radius = need
		q = PhysicsShapeQueryParameters3D.new()
		q.shape = sh
		q.collision_mask = PROPS_MASK | 1
		if _balls.size() < 64:
			_balls[need] = q
	return q


## Nothing solid within `need` metres of `p` (trees, houses, fences, rocks), and no water.
func is_open(p: Vector3, need := 1.0) -> bool:
	var space := _space()
	if space == null:
		return true
	if RnlLayout.active and Wade.wet_at(p.x, p.z):
		return false
	# What is drawn and not solid (playtest 2026-12-24, "pony games spawning in walls").
	if OpenGround.room(p.x, p.z) < need:
		return false
	var q := _ball(need)
	# Lifted clear of the ground, so the ground's own layer can count too: the valley's
	# houses (Fluttershy's cottage) are on it, and a ball above the grass touches only them.
	q.transform = Transform3D(Basis(), on_ground(p) + Vector3(0, need + 0.45, 0))
	q.exclude = [_seat.get_rid()] if _seat != null else []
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
	# (A game with no arena is laid out round her: Braeburn's stops were set out through a wall.)
	var mid := _arena_c if _arena_c != Vector3.INF else (pony.global_position if pony != null and pony.is_inside_tree() else p)
	if flat(p, mid) >= 24.0:
		mid = Vector3.INF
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
	# (The map first: it is the quickest of the three, and says no the most often.)
	if not OpenGround.clear(a, b):
		return false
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


## A region's shut fence between a and b, as the map has it (ranch.gd _shut_between, handed on by encounters.gd). It was looked
## for with a ray at the wall over the rails, and that wall is built only while a pony leaps it: the answer was always no.
var shut_between := Callable()


func walled_off(a: Vector3, b: Vector3) -> bool:
	return shut_between.is_valid() and bool(shut_between.call(a, b))


## The middle of the game: the most open ground near her, a clear circle of `radius` metres if
## one is near (its rim checked at 12 points: open, and level with the middle), else the best
## found. A hillside is no arena (N40, N41: the DJ's floor went into the hill).
func arena(radius := 7.0) -> Vector3:
	# (Looked for already, a little at a time, from where she stands: survey().)
	if _look_r != radius or not _look_done or flat(_look_from, pony.global_position) > 0.5:
		_look_start(radius)
		_look_on(0)
	_arena_c = _look_best
	return _arena_c


## HOW BIG A GAME SHE LAYS OUT: what she passes to arena(), said ahead, so that the ground can be
## looked over before it is needed. 0: she asks for none, or not till later. Override.
func arena_size() -> float:
	return 0.0


## THE GROUND LOOKED OVER A LITTLE EACH TICK (lag 1A, 2026-12-22: arena() took 6 to 41 ms, all of
## it in the frame her game began). The host calls this every tick after begin(), and does not run
## the game till it says true; arena() then has its answer. Anybody who does not call it gets
## the same answer in one go.
const SURVEY_USEC := 1500


func survey() -> bool:
	var ground_known := _survey_ground()
	return _hers_read() and ground_known


func _survey_ground() -> bool:
	if not _hers_asked:
		_hers_ask()
	var r := arena_size()
	if _look_done or r <= 0.0 or pony == null:
		return true
	if _look_r != r:
		_look_start(r)
		_trees()
		return false
	return _look_on(SURVEY_USEC)


## EVERYTHING HER GAME READS IS READ BEFORE IT BEGINS, ON WORKERS, AND KEPT TILL IT IS OVER (lag 1A, 2026-12-31): the models
## and sounds her file names (world/games_need.gd, made by tools/games_need.py). Each was read in the frame it was first
## wanted, 5 to 20 ms, and again whenever the last of them had gone: a splash of Berry Punch's was 20 to 50 ms every time.
## She waits for them a few tenths of a second at most.
const HERS_WAIT := 90
var _hers_asked := false
var _hers_unasked: Array[String] = []
var _hers_due: Array[String] = []
var _hers_ticks := 0


func _hers_ask() -> void:
	_hers_asked = true
	if ReaderScript.no_picture:
		return
	var me := StringName((get_script() as Script).resource_path.get_file().get_basename())
	for id: StringName in GamesNeed.PROPS.get(me, []):
		_hers_unasked.append(GameProps.DIR + id + ".glb")
	for id: StringName in GamesNeed.CUES.get(me, []):
		_hers_unasked.append(SceneSound.ROOT + String(SceneSound.CUES[id].path))


func _hers_read() -> bool:
	if _hers_due.is_empty() and _hers_unasked.is_empty():
		return true
	var from := Time.get_ticks_usec()
	# (Asking takes its time too, 0.2 ms each.)
	while not _hers_unasked.is_empty() and Time.get_ticks_usec() - from < 800:
		var next: String = _hers_unasked.pop_front()
		if ReaderScript.ask(next) == OK:
			_hers_due.append(next)
	for path in _hers_due.duplicate():
		if ReaderScript.status(path) != ReaderScript.NEXT:
			_hers_due.erase(path)
			_props_kept.append(ReaderScript.take(path))
			if Time.get_ticks_usec() - from > 1000:
				break
	_hers_ticks += 1
	return _hers_due.is_empty() and _hers_unasked.is_empty() or _hers_ticks > HERS_WAIT


## So far in from its edge a game's ground has to be clear (systems/watch/rule_spawn.gd says the same).
const LOOK_RIM := 0.5
static var _drum: PhysicsShapeQueryParameters3D


## How many things stand on the ground `r` metres round `c`, or hang over it at head height: all of it, not some points of it.
func solids_on(c: Vector3, r: float) -> int:
	var space := _space()
	if space == null or r <= 0.0:
		return 0
	if _drum == null:
		_drum = PhysicsShapeQueryParameters3D.new()
		_drum.shape = CylinderShape3D.new()
		(_drum.shape as CylinderShape3D).height = 2.0
		# (Not the ground's layer: the valley's own hills reach into it anywhere, and the flattest place lost to a wood by them.)
		_drum.collision_mask = PROPS_MASK
	(_drum.shape as CylinderShape3D).radius = r
	_drum.transform.origin = on_ground(c) + Vector3(0, 1.4, 0)
	var n := 0
	for h: Dictionary in space.intersect_shape(_drum, 16):
		var b := h.collider as Node
		if not (b is CharacterBody3D or is_ancestor_of(b)):
			n += 1
	return n


## Her surroundings, looked at in rings: which middle, how much of its ground so far, the best yet.
var _look_r := 0.0
var _look_done := false
var _look_from := Vector3.ZERO
var _look_i := 0
var _look_j := -1
var _look_n := 0
## Is all of this one clear?
var _look_ok := false
var _look_c := Vector3.ZERO
var _look_best := Vector3.ZERO
var _look_best_n := -100
## Never a game far away: a walk of so much from where she stands, and no more. Where that has no room for it she has no game
## (encounters.gd fits()). It was 34 m for a morning, 2026-12-31: play began with you up to 37 m from it.
const LOOK_REACH := 16.0
const SHORT_COSTS := 6.0
const STEEP_COSTS := 2
const LOOK_RINGS: Array[float] = [0.0, 4.0, 8.0, 12.0, 16.0]
## The middles to look at: the roomiest on the map of the valley, else rings round her.
var _look_at: Array[Vector3] = []
## Who stands about in stories of their own, and will not make way.
var _look_folk: Array[Vector3] = []


func _look_start(radius: float) -> void:
	_look_r = radius
	_look_done = false
	_look_from = pony.global_position
	_look_at = OpenGround.middles(_look_from, radius, LOOK_REACH)
	if _look_at.is_empty():
		for i in 8 * (LOOK_RINGS.size() - 1) + 1:
			var a := TAU * ((i - 1) % 8 if i > 0 else 0) / 8.0
			_look_at.append(_look_from + Vector3(cos(a), 0, sin(a)) * LOOK_RINGS[ceili(i / 8.0)])
	_look_folk.clear()
	if is_inside_tree():
		for n: Node in get_tree().get_nodes_in_group(StageActor.CAST) + get_tree().get_nodes_in_group(&"pony_body"):
			var who := n as Node3D
			if who != null and who != pony and who.is_visible_in_tree() and (who is StageActor or who.has_meta(&"pinned")) \
					and flat(who.global_position, _look_from) < LOOK_REACH + radius + 2.0:
				_look_folk.append(who.global_position)
	_look_i = 0
	_look_j = -1
	_look_best = on_ground(_look_from)
	_look_best_n = -100


## On with it for `usec` (0: to the end). True when there is an answer.
func _look_on(usec: int) -> bool:
	var stop := Time.get_ticks_usec() + usec
	while true:
		if _look_i >= _look_at.size():
			break
		if _look_j < 0:
			_look_c = _look_at[_look_i]
			if not is_open(_look_c, 1.2) or walled_off(_look_from, _look_c):
				_look_i += 1
			else:
				_look_j = 0
				# She walks there in a straight line, and so do you: not round a house (reel
				# 2026-12-22: Rarity was still behind one, and her gems laid out on the far side).
				_look_n = -8 if flat(_look_from, _look_c) > 0.5 and not open_line(_look_from, _look_c) else 0
				# 24 points are not the ground between them, and a bush stands between two of them: every metre the
				# map says is missing counts too (2026-12-24: Scootaloo had 7.8 m where she stood and went to lay her
				# ramp where there were 4.6; Rarity walked 16 m to a tighter place).
				# (Nor where somepony of a story stands, or one who keeps a spot: 2026-12-26.)
				for at in _look_folk:
					if flat(at, _look_c) < _look_r + 1.0:
						_look_n -= 12
				# (Twice as much as they did: Fluttershy laid her game against the Market's wall, 2.2 m short, with a whole
				# square 23 m off on its other side. A walk, or a house to go round on the way, is less than that. 2026-12-31.)
				_look_n -= ceili(SHORT_COSTS * clampf(_look_r - LOOK_RIM - OpenGround.room(_look_c.x, _look_c.z), 0.0, 8.0))
				# (And what is solid and not on the map: eaves over its edge, a sign, what you built. The 24 points went by
				# them: a quarter of all grounds had something on them, spawn_sweep.gd, 2026-12-31.)
				var things := solids_on(_look_c, _look_r - LOOK_RIM)
				_look_n -= 4 * mini(things, 5)
				_look_ok = things == 0 and OpenGround.room(_look_c.x, _look_c.z) >= _look_r - LOOK_RIM
				# (And near her, where two are about as good: Flitter stood in the middle of an open field and laid her pool
				# 15 m off, 2026-12-27. But all of the room is worth a walk.)
				_look_n -= int(clampf((flat(_look_from, _look_c) - 5.0) * 0.5, 0.0, 7.0 if _look_ok else 20.0))
		# The rim AND the ground inside it (2026-12-21: with only the rim read, a tree in the
		# middle of the ring went unseen, and walls of rocks were laid round it).
		elif _look_j < 24 and _look_n + 2 * (24 - _look_j) > _look_best_n:
			var j := _look_j
			var out: float = [1.0, 0.7, 0.4][0 if j < 12 else (1 if j < 19 else 2)] * _look_r
			var b := TAU * j / (12.0 if j < 12 else (7.0 if j < 19 else 5.0))
			var rim := _look_c + Vector3(cos(b), 0, sin(b)) * out
			# (A hillside under its rim is worse than a bush there: Trixie's hats stood in one with level ground 8 m off that the
			# map called a hand's breadth too small, 2026-12-31.)
			if absf(ground(rim.x, rim.z) - ground(_look_c.x, _look_c.z)) > 0.12 * out + 0.1:
				_look_n -= STEEP_COSTS
			elif is_open(rim, 0.8):
				# (Ground under leaves is half as good: the camera has to see it.)
				_look_n += 1 if under_tree(rim) else 2
			_look_j += 1
		else:
			# (All of it read, or it can no longer be the best.)
			if _look_n > _look_best_n and _look_j == 24:
				_look_best_n = _look_n
				_look_best = on_ground(_look_c)
				if _look_n == 48:
					break
			_look_i += 1
			_look_j = -1
		if usec > 0 and Time.get_ticks_usec() > stop:
			return false
	_look_done = true
	return true


## THE STRAIGHT GAMES' LANE (a ramp and crates, a string of balloons): `back` metres behind
## and `ahead` in front of its middle, all of it open, level and walkable. Looks along `first`
## and round from there at the arena, then beside it, farther and farther out; the first clean
## one wins, else the least bad. Returns [middle, heading].
func clear_lane(first: Vector3, back: float, ahead: float) -> Array:
	var lane := _clearest_lane(first, back, ahead)
	# (That is where her game is, for whoever keeps off it or looks it over.)
	_arena_c = lane[0]
	_lane_is = [lane[0], lane[1], back, ahead]
	return lane


## [middle, heading, metres behind, metres ahead] of a straight game, or [].
var _lane_is: Array = []


func _clearest_lane(first: Vector3, back: float, ahead: float) -> Array:
	var c := arena(8.0)
	var best := [c, first]
	var least := INF
	for ring: float in [0.0, 4.0, 8.0, 12.0, 16.0]:
		for j in (1 if ring == 0.0 else 8):
			var m := c + Vector3(cos(TAU * j / 8.0), 0, sin(TAU * j / 8.0)) * ring
			# (No farther from her than any game, and by the same rules: not on kept ground, nor over a shut fence.)
			if ring > 0.0 and (flat(m, _look_from) > LOOK_REACH or OpenGround.kept(m.x, m.z, 2.0) or not is_open(m, 1.0) or walled_off(_look_from, m)):
				continue
			for k in 8:
				var d := first.rotated(Vector3.UP, 0.4 * float((k + 1) / 2) * (1.0 if k % 2 == 0 else -1.0))
				var n := _in_the_way(m, d, back, ahead, least - ring * 0.01) + ring * 0.01
				if n < least:
					least = n
					best = [on_ground(m), d]
				if n < 0.9:
					return best
	return best


## How much stands in a lane through `c` along `d`: under 1 is clear and level all the way. Given up on at `most`:
## there is a better one already (looked at to the end, every one of them, Night Light's swing took 130 ms to put up).
func _in_the_way(c: Vector3, d: Vector3, back: float, ahead: float, most := INF) -> float:
	var s := d.cross(Vector3.UP).normalized()
	var a := c - d * back
	var b := c + d * ahead
	var n := 0.0
	for off: float in [0.0, 1.0, -1.0]:
		n += 0.0 if open_line(a + s * off, b + s * off) else 1.0
		if n >= most:
			return n
	# (A line is open between its ends: they are looked at here. Pokey's last balloon was in a bush.)
	for end: Vector3 in [a, b]:
		for off: float in [0.0, 1.0, -1.0]:
			if OpenGround.room(end.x + s.x * off, end.z + s.z * off) < 0.5:
				n += 1.0
				break
		if OpenGround.kept(end.x, end.z) or walled_off(c, end):
			n += 2.0
	if n >= most:
		return n
	# And room to walk back beside it, on one side at least.
	for off: float in [2.1, -2.1]:
		n += 0.0 if open_line(a + s * off, b + s * off) else 0.45
		if n >= most:
			return n
	# You get to its start without going round a fence or a grove.
	n += 0.0 if open_line(player.global_position, a) else 1.0
	for i in 6:
		var p := a.lerp(b, i / 5.0)
		n += 0.0 if absf(ground(p.x, p.z) - ground(c.x, c.z)) < 1.1 else 1.0
		# (And nothing hangs over it: balloons climb and a swing goes up. Night Light's went up into a tree, 2026-12-31.)
		n += 0.0 if _sky_over(p) else 0.5
	return n


func _sky_over(p: Vector3) -> bool:
	var space := _space()
	if space == null:
		return true
	var g := on_ground(p) + Vector3(0, 0.5, 0)
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(g, g + Vector3(0, 9.0, 0), PROPS_MASK)).is_empty()


## For a game laid out at its arena(), which can be 17 m from where you met her (round a house):
## how far you are from seeing her show, counting the way to the arena. Pass it on to
## _process_game() and the show waits for you to follow her there.
const SEE_ARENA := 11.0


func show_dist(dist: float) -> float:
	if phase != &"show" or _show_live or _arena_c == Vector3.INF:
		return dist
	return dist if flat(player.global_position, _arena_c) <= SEE_ARENA else INF


## A JUMP THAT GOES WHERE YOU LEAN (2026-12-24: eight ways on the keyboard and hardly any steering in the air: a
## person who ran at Pokey's balloons missed the first by a hand's breadth nineteen times in twenty). In the air
## and leaning toward `to` (or not at all), her way turns and stretches to be there in `secs`. Lean away from it
## and you are on your own.
func glide_to(to: Vector3, secs: float, delta: float, pull := 7.0) -> void:
	var body := player as CharacterBody3D
	if body == null or riding:
		return
	var way := (to - body.global_position) * Vector3(1, 0, 1)
	var wish := Vector3.ZERO
	if body.has_method("_movement_basis"):
		var bas: Basis = body.call("_movement_basis")
		var keys := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		wish = (bas.x * keys.x + bas.z * keys.y) * Vector3(1, 0, 1)
	if wish.length() > 0.2 and way.length() > 0.4 and wish.normalized().dot(way.normalized()) < 0.35:
		return
	var want := (way / maxf(secs, 0.12)).limit_length(9.0)
	var k := 1.0 - exp(-pull * delta)
	body.velocity.x = lerpf(body.velocity.x, want.x, k)
	body.velocity.z = lerpf(body.velocity.z, want.z, k)


## YOU RIDE SOMETHING (Milky Way's bottle, Night Light's moon): call ride() every frame with where
## your hooves are; ride_wish() is how you lean (flat, 0 to 1 long); hopped_off() is a jump. `still`:
## you stand on it instead of galloping. ride_end() lets you go.
var riding := false
var _seat: StaticBody3D
## A RIDE THAT NOBODY MOVES LETS YOU GO (owner 2026-12-24: "we got stuck in the air"). Whatever stops the game from
## being ticked (a menu, a scene, a pony who leaves with the hour) stops ride() too, and you hung where it left you.
const RIDE_QUIET := 0.4
var _ride_quiet := 0.0


func _physics_process(delta: float) -> void:
	if not riding:
		return
	_ride_quiet += delta
	if _ride_quiet > RIDE_QUIET:
		ride_lost()


## The ride ended without the game's say. Override to put the round back where it can go on from.
func ride_lost() -> void:
	ride_end()


func ride(at: Vector3, still := false) -> void:
	riding = true
	_ride_quiet = 0.0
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


## Looking the way it goes, tipped as it is, in `pose`: for a ride on something's back. After ride(), every tick.
func ride_facing(yaw: float, tip := 0.0, pose := &"") -> void:
	if player.has_method("carried_facing"):
		player.call("carried_facing", yaw, tip, pose)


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


## A HOP A HAIR LATE IS STILL A HOP (2026-12-24, human_games.gd: somebody good at it, a twentieth of a second late, lost
## the ribbon four times in one game). What you hop over has you only if you have not left the grass LATE seconds after
## it touched you. Ask it every frame with whether it touches you now; true: it has you.
const LATE := 0.14
var _touch_t := -1.0
var _hopped_t := 0.0


func caught_by(touching: bool, delta: float) -> bool:
	_hopped_t = maxf(0.0, _hopped_t - delta)
	if _touch_t < 0.0:
		if touching and _hopped_t <= 0.0:
			_touch_t = 0.0
		return false
	_touch_t += delta
	var body := player as CharacterBody3D
	if body != null and body.velocity.y > 1.0:
		# Off the grass in time: over it, and clear of it till you are down again.
		_touch_t = -1.0
		_hopped_t = 0.4
		return false
	if _touch_t < LATE:
		return false
	_touch_t = -1.0
	return true


## The seconds it takes to look round to `p` from where you look now: a clock that allows for the run to a thing and not
## for finding it was lost before you had turned (2026-12-24: Pinkie, up behind your back).
func turn_secs(p: Vector3) -> float:
	var way := (p - player.global_position) * Vector3(1, 0, 1)
	var see := look_dir() * Vector3(1, 0, 1)
	if way.length() < 1.0 or see.length() < 0.1:
		return 0.0
	return maxf(0.0, see.normalized().angle_to(way.normalized()) - 0.6) / (PI - 0.6)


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


## A BIG THING OF HERS THAT COMES BETWEEN THE LENS AND YOU is seen through while it does: its middle `up` metres up, `r` round
## that. Asked for every frame it is about.
var _past := {}


func see_past(n: Node3D, up: float, r: float, delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var you := player.global_position + Vector3(0, 0.9, 0)
	var at := n.global_position + Vector3(0, up, 0)
	var near := Geometry3D.get_closest_point_to_segment(at, cam.global_position, you)
	var to: float = 0.7 if near.distance_to(at) < r and near.distance_to(you) > 0.5 else 0.0
	var was: float = _past.get(n, 0.0)
	if is_equal_approx(was, to):
		return
	_past[n] = move_toward(was, to, delta / 0.25)
	_thin(n, 1.0 - _past[n])


func see_past_no_more(n: Node3D) -> void:
	_past.erase(n)
	_thin(n, 1.0)


func _thin(n: Node3D, k: float) -> void:
	for m: Node in n.find_children("*", "GeometryInstance3D", true, false):
		(m as GeometryInstance3D).set_instance_shader_parameter(&"dither_fade", k)


## HER PROPS READ AHEAD (2026-12-27): on a worker, and she waits for them, a tenth of a second or so. Read where they were
## first wanted, a game's dozen props were 60 to 85 ms in the frame it began. True when all of them are here.
var _props_asked := false
var _props_due: Array[String] = []
var _props_kept: Array[Resource] = []


func read_ahead(ids: Array) -> bool:
	if not _props_asked:
		_props_asked = true
		for id: StringName in ids:
			var path := GameProps.DIR + String(id) + ".glb"
			if not ResourceLoader.has_cached(path) and ReaderScript.ask(path) == OK:
				_props_due.append(path)
	for path in _props_due.duplicate():
		if ReaderScript.status(path) != ReaderScript.NEXT:
			_props_due.erase(path)
			_props_kept.append(ReaderScript.take(path))
			return _props_due.is_empty()
	return _props_due.is_empty()


## A MODELLED PROP (world/game_props.gd: assets/models/games/<id>.glb), toon-shaded like the rest
## of the world (playtest 2026-12-21 N25: no more balls and boxes). `front`: the flat way its face
## (+z) looks; ZERO leaves it as it is. Its colours are its own; tint() recolours the ones made to
## be (an apple, a gem, a note).
func model(id: StringName, at: Vector3, size := 1.0, front := Vector3.ZERO) -> Node3D:
	var n := GameProps.make(id)
	add_child(n)
	n.set_meta(&"prop", id)
	front.y = 0.0
	if front.length_squared() > 0.0001:
		n.basis = Basis.looking_at(-front, Vector3.UP)
	n.scale = Vector3.ONE * size
	n.global_position = at
	return n


## A big one you go round, not through: a box about its feet, a little inside its edges. (Found by human_games.gd's
## "through", 2026-12-25: a nurse's cart, a pie stand and a DJ's desk you stood in the middle of.)
func solid(n: Node3D, inside := 0.8, waits := true) -> Node3D:
	var bb := AABB()
	for m: Node in n.find_children("*", "MeshInstance3D", true, false):
		var b := n.global_transform.affine_inverse() * (m as MeshInstance3D).global_transform * (m as MeshInstance3D).get_aabb()
		bb = bb.merge(b) if bb.has_volume() else b
	if not bb.has_volume():
		return n
	var size := n.global_basis.get_scale()
	var box := BoxShape3D.new()
	box.size = Vector3(bb.size.x * size.x * inside, bb.size.y * size.y, bb.size.z * size.z * inside)
	var cs := CollisionShape3D.new()
	cs.shape = box
	var body := StaticBody3D.new()
	body.collision_layer = PROPS_MASK
	body.add_child(cs)
	add_child(body)
	body.global_transform = Transform3D(n.global_basis.orthonormalized(), n.global_transform * bb.get_center())
	# (Set down over you it would push you out by the shortest way, and that can be down, through the ground: 2026-12-31.)
	if waits:
		preload("res://world/look_here.gd").give_way(self, body)
	return n


## Solid to your camera and to nothing else: it comes in front of it, as it does of a wall, where it would have looked at the
## back of it. lens_wall_on() while you play by it.
func lens_wall(n: Node3D) -> StaticBody3D:
	var before := get_child_count()
	# (Solid to the lens only: it must never come back as a thing you walk into.)
	solid(n, 1.0, false)
	var body := get_child(before) as StaticBody3D if get_child_count() > before else null
	lens_wall_on(body, false)
	return body


## A solid thing a game made by itself, not by solid(): it too waits till you are out of it (once it stands where it belongs).
func gives_way(body: StaticBody3D) -> void:
	# (Its own method: put off with the game as a word in it, it was an error when she was gone in the same frame.)
	_let_out.call_deferred(body)


func _let_out(made: StaticBody3D) -> void:
	preload("res://world/look_here.gd").give_way(self, made)


func lens_wall_on(body: StaticBody3D, on: bool) -> void:
	if body != null and (body.collision_layer != 0) != on:
		body.collision_layer = CollisionLayers.CANOPY if on else 0


## The same, as a piece of another prop, `at` in its local metres.
func part(id: StringName, parent: Node3D, at := Vector3.ZERO, size := 1.0) -> Node3D:
	var n := GameProps.make(id)
	parent.add_child(n)
	n.position = at
	n.scale = Vector3.ONE * size
	return n


## Colour a model's tintable parts; `glow` is light of its own ("look at me").
func tint(n: Node3D, color: Color, glow := 0.0) -> void:
	GameProps.tint_alike(n, color, glow)


## The flat way somepony is facing (her body turns, not her root).
func way_of(who: Node3D) -> Vector3:
	var v: Node3D = who.get(&"visuals") as Node3D
	var f := -(v if v != null else who).global_basis.z
	f.y = 0.0
	return f.normalized() if f.length_squared() > 0.0001 else Vector3.FORWARD


## A PONY YOU HAVE SENT NEVER COMES BACK, nor for a part in somepony else's game (Pinkie Pie, two days gone, jumped
## out of Minuette's camera). Then it is played without her, or another has her part.
func is_gone(id: StringName) -> bool:
	var ranch := get_node_or_null(^"/root/Ranch") if is_inside_tree() else null
	if ranch == null or not ranch.has_method("_not_in_the_wild"):
		return false
	return (ranch.call("_not_in_the_wild") as Array).any(func(v: Variant) -> bool: return StringName(str(v)) == id)


## The first of these who is still about, and is not her whose game it is.
func whoever(ids: Array[StringName]) -> StringName:
	var hers: Object = pony.call("get_data") if pony != null and pony.has_method("get_data") else null
	for id in ids:
		if not is_gone(id) and (hers == null or StringName(str(hers.get(&"id"))) != id):
			return id
	return &""


## How high a pony's back is (things she carries sit on it, never in the air by her).
const BACK := 1.12


## A soft puff (steam, dust) that swells, rises and is gone.
## Thins out as the lens comes into it: one at the finish filled the whole picture (Rainbow Dash's last race).
static var _puff_stuff: StandardMaterial3D = null


func puff(at: Vector3, size: float, color: Color, rise := 0.8, secs := 0.9) -> void:
	var s := glow_sprite(&"puff", at, size, color)
	if _puff_stuff == null:
		_puff_stuff = StandardMaterial3D.new()
		_puff_stuff.albedo_texture = s.texture
		_puff_stuff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_puff_stuff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_puff_stuff.cull_mode = BaseMaterial3D.CULL_DISABLED
		_puff_stuff.vertex_color_use_as_albedo = true
		_puff_stuff.vertex_color_is_srgb = true
		_puff_stuff.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_puff_stuff.billboard_keep_scale = true
		_puff_stuff.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		_puff_stuff.distance_fade_min_distance = 0.8
		_puff_stuff.distance_fade_max_distance = 2.6
	s.material_override = _puff_stuff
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


## Walk her somewhere (her own pathing in the game, a straight slide in the harness). Never into a wall or
## through a house: with something in the way she goes round it (_road_about), or as near as there is a way.
func pony_to(at: Vector3, speed := 3.0) -> void:
	_road_bends.clear()
	if pony == null or not pony.has_method("dash_to"):
		return
	_road_speed = minf(speed, top_speed())
	var first := at
	if flat(pony.global_position, at) > 2.5 and t >= _road_next and _road_shut(pony.global_position, at):
		_road_next = t + 0.4
		_road_bends = _road_about(pony.global_position, at)
		if not _road_bends.is_empty():
			first = _road_bends.pop_front()
	_road_leg = first
	pony.call("dash_to", first, _road_speed)


var _road_bends: Array[Vector3] = []
var _road_leg := Vector3.ZERO
var _road_speed := 3.0
var _road_next := 0.0


## On to the next bend before she pulls up at this one (so is_dashing() holds all the way).
func _road_on() -> void:
	if _road_bends.is_empty() or pony == null or not is_instance_valid(pony):
		return
	if not pony.call("is_dashing"):
		_road_bends.clear()
		return
	var d := flat(pony.global_position, _road_leg)
	if d < 0.75 or d < 1.8 and _road_wide(pony.global_position, _road_bends[0]):
		_road_leg = _road_bends.pop_front()
		pony.call("dash_to", _road_leg, _road_speed)


## Something between the two, leaving out the last step at either end (she may well stand by a tree).
func _road_shut(a: Vector3, b: Vector3) -> bool:
	var d := (b - a) * Vector3(1, 0, 1)
	var trim := d.normalized() * 1.2
	if d.length() < 3.0:
		return not clear_view(a, b)
	return not OpenGround.clear(a + trim, b - trim, 0.35) or not clear_view(a, b)


## Room for the width of her all the way?
func _road_wide(a: Vector3, b: Vector3) -> bool:
	var side := ((b - a) * Vector3(1, 0, 1)).normalized().cross(Vector3.UP) * 0.5
	return OpenGround.clear(a, b, 0.5) and clear_view(a + side, b + side) and clear_view(a - side, b - side)


## The bends of the shortest way round from a to b, on a grid of metres; the end of it is b, or as near as there
## is a way. Empty: nothing better than straight at it.
func _road_about(a: Vector3, b: Vector3) -> Array[Vector3]:
	var lo := Vector2i(floori(minf(a.x, b.x)) - 9, floori(minf(a.z, b.z)) - 9)
	var hi := Vector2i(ceili(maxf(a.x, b.x)) + 9, ceili(maxf(a.z, b.z)) + 9)
	var out: Array[Vector3] = []
	if hi.x - lo.x > 60 or hi.y - lo.y > 60:
		return out
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(lo, hi - lo + Vector2i.ONE)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	var space := _space()
	var ball := _ball(0.5)
	var from := Vector2i(roundi(a.x), roundi(a.z))
	var to := Vector2i(roundi(b.x), roundi(b.z))
	for z in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			var c := Vector2i(x, z)
			if maxi(absi(c.x - from.x), absi(c.y - from.y)) <= 1:
				continue
			var p := Vector3(x, 0, z)
			var shut := OpenGround.room(x, z) < 0.6
			if not shut and space != null and Geometry2D.get_closest_point_to_segment(Vector2(x, z), Vector2(a.x, a.z), Vector2(b.x, b.z)).distance_to(Vector2(x, z)) < 7.0:
				# (What you have built is on no map.)
				ball.transform = Transform3D(Basis(), on_ground(p) + Vector3(0, 0.95, 0))
				shut = not space.intersect_shape(ball, 1).is_empty()
			if shut:
				grid.set_point_solid(c)
	if grid.is_point_solid(to):
		for r in [1, 2]:
			for j in range(-r, r + 1):
				for i in range(-r, r + 1):
					if grid.is_point_solid(to) and grid.region.has_point(to + Vector2i(i, j)) and not grid.is_point_solid(to + Vector2i(i, j)):
						to += Vector2i(i, j)
	var ids := grid.get_id_path(from, to, true)
	if ids.size() < 2:
		return out
	var pts: Array[Vector3] = [a]
	for id in ids.slice(1):
		pts.append(on_ground(Vector3(id.x, 0, id.y)))
	if ids[-1] == to and flat(pts[-1], b) < 3.0 and not _road_shut(pts[-1], b):
		pts.append(b)
	# Pulled tight: only the bends are kept.
	var i := 0
	while i < pts.size() - 1:
		var j := pts.size() - 1
		while j > i + 1 and not _road_wide(pts[i], pts[j]):
			j -= 1
		out.append(pts[j])
		i = j
	return out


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
