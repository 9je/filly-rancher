class_name Encounters
extends Node
## EVERY PONY IS A LITTLE SCENE (docs/ENCOUNTERS.md; owner 2026-12-15: "make encounters more
## unique and personality based"). A wild pony whose quirk has a scene is not won over by the
## trust ring: she is found doing something that says who she is, and won by joining in, her
## way. Hunt (hunt.gd) hands such a pony to tick() instead of its trust rules, and calls back
## `win` when the scene ends well.
##
## THE SCENES SO FAR
##   RACE  (Show-off)      she rears and waves you over; walk up and she points and is off to
##                         a landmark; get there close behind her. Lose and she laughs at you,
##                         then waits for a rematch.
##   SEEK  (Escape Artist) she spots you, giggles and bolts to hide behind something; you find
##                         her by her giggles. Found, she squeals and hides again; the third
##                         time (fourth for a rare pony) she gives up laughing.
##   BUCK  (Glutton)       she is under a tree stretching for apples she cannot reach. Buck
##                         the tree (E at its trunk): apples drop, she eats every one, then
##                         nuzzles you.
##   CREEP (Skittish)      she peeks from behind a tree. Turn your back and keep still: she
##                         tiptoes up while you are not looking, freezes (and pretends to
##                         graze) when you look round, skitters back a way if you walk at her.
##   TIPTOE (Sleepyhead)   asleep under a tree, Zs rising, twigs about. Sneak up: walking near
##                         her or a twig underhoof stirs her (her head comes up: a warning);
##                         woken, she huffs off to sleep under another tree.
##   FLOWER (Loner)        sitting alone. Empty-hoofed she turns her head away; rushed, she
##                         moves off and sits again. Pick a glinting flower nearby, give it to
##                         her, stay beside her a moment.
## Every scene ends on her own happy beat (CHEER_SECONDS) before the catch moment.
## Failing is part of a scene, never a reset to zero: the race waits for a rematch, a hider
## found too late is still found.

const ReaderScript := preload("res://systems/reader.gd")
const PonyTraitsScript := preload("res://systems/pony_traits.gd")
const PonyDataScript := preload("res://systems/pony_data.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const InputDeviceScript := preload("res://systems/input_device.gd")
## Playtest tuning (F9): race speed, the seek range and the creep thresholds read through it;
## the consts below are the defaults.
const TuningScript := preload("res://systems/tuning.gd")
const OpenGround := preload("res://world/open_ground.gd")
const CharGamesScript := preload("res://char_games/registry.gd")

enum Kind { NONE, RACE, SEEK, BUCK, CREEP, TIPTOE, FLOWER }

## Her scene is already playing when you come into view of it (she is FOUND doing it).
const START_RADIUS := 28.0
## The hider spots you and runs off giggling inside this.
const SEEK_SPOT_RADIUS := 12.0
## Her happy beat at the end of a scene, before the catch moment.
const CHEER_SECONDS := 1.3
## Past this with nothing done, the scene lets her go back to her day.
const DROP_RADIUS := 45.0
## ONE GAME AT A TIME IN ONE PLACE (G2, owner playtest 2026-12-20: two ponies stood in one
## spot ran their games on top of each other). No game starts within this many flat metres
## of a pony whose game is already under way: about two game arenas (CharGame.arena() is 7 m
## across its middle), so their props and rings never share ground. She waits her turn.
const GAME_SPACING := 16.0
## A waiting pony this close to one at play steps out of her way, to GAME_SPACING off.
const STEP_AWAY_RADIUS := 6.0

## RACE
const RACE_INVITE_RADIUS := 7.0
const RACE_DISTANCE := 30.0
const RACE_SPEED := 6.4
const RACE_WINDUP := 1.1
const RACE_FINISH_RADIUS := 2.6
## You must get there within this many seconds of her.
const RACE_MARGIN := 1.6
const RACE_RESPITE := 3.0

## SEEK
const SEEK_FINDS := 3
const SEEK_FOUND_RADIUS := 3.4
const SEEK_HIDE_MIN := 9.0
const SEEK_HIDE_MAX := 17.0
const SEEK_SPEED := 6.8
const SEEK_GIGGLE_EVERY := 3.2

## BUCK
const BUCK_TREE_RADIUS := 30.0
const BUCK_REACH := 3.6
const BUCK_APPLES := 4
const BUCK_EAT_SECONDS := 1.4

## (pony: Node3D) -> void: she is won over.
var win: Callable
var player: Node3D
## The valley (RnlWorld) for its trees; null on the old map (no BUCK there).
var world: Node

var _state: Dictionary = {}


static func kind_for(pony: Node3D) -> int:
	var q := StringName(str(pony.get(&"quirk")))
	match q:
		&"showoff":
			return Kind.RACE
		&"escapee":
			return Kind.SEEK
		&"glutton":
			return Kind.BUCK
		&"skittish":
			return Kind.CREEP
		&"sleepy":
			return Kind.TIPTOE
		&"loner":
			return Kind.FLOWER
	return Kind.NONE


## HER OWN GAME (docs/ROSTER_GAMES.md, char_games/): {pony instance id: game node}.
var _games: Dictionary = {}


static func _pony_id(pony: Node3D) -> StringName:
	var data: PonyData = pony.get_data() if pony.has_method("get_data") else null
	return data.id if data != null else &""


static func has_char_game(pony: Node3D) -> bool:
	return CharGamesScript.has_game(_pony_id(pony))


func _char_tick(pony: Node3D, dist: float, delta: float) -> void:
	var key := pony.get_instance_id()
	var g: Node3D = _games.get(key)
	if g == null or not is_instance_valid(g):
		# (On her way over to you: her things come out where she stops, world/coming_over.gd.)
		if dist > START_RADIUS or pony.has_meta(&"coming_over"):
			return
		# Nobody new sets out her things while another's game is on.
		if not pony.has_meta(FIRST_TURN) and not _may_begin(pony, dist, delta):
			return
		if not fits(pony):
			# (You have just watched her scene, and it ended where there is no room.)
			if pony.has_meta(FIRST_TURN):
				leads_on(pony, _fields())
			return
		if wait_turn(pony):
			return
		var c := BootClock.now()
		g = CharGamesScript.make(_game_id(pony))
		c = BootClock.lap("game script", c)
		g.set(&"pony", pony)
		g.set(&"player", player)
		g.set(&"world", world)
		g.set(&"rig", rig)
		g.set(&"shut_between", shut_between)
		g.set(&"tier", game_tier(pony))
		var hunt := get_parent()
		if hunt != null and "say" in hunt:
			g.set(&"say_fn", hunt.get(&"say"))
		var host: Node = world if world != null else get_tree().current_scene
		g.set_meta(CanonScenes.STAYS, true)
		host.add_child(g)
		_games[key] = g
		pony.set(&"trust_engaged", true)
		pony.set(&"scene_hold", true)
		c = BootClock.lap("game node", c)
		g.call("begin")
		BootClock.lap("game begin", c)
		return
	if bool(g.get(&"won")):
		# Her own ending plays out (CharGame.ending()); her catch moment next (Hunt._win).
		if g.has_meta(&"won_t"):
			g.call("outro_step", delta)
		if float(g.get(&"t")) - float(g.get_meta(&"won_t", float(g.get(&"t")))) >= float(g.call("outro_seconds")):
			if pony.has_meta(&"plays_again"):
				pony.set_meta(&"plays_again_misses", [int(g.get(&"misses")), bool(g.get(&"eased"))])
			_char_end(pony)
			_caught_at = Engine.get_physics_frames()
			if win.is_valid():
				win.call(pony)
		elif not g.has_meta(&"won_t"):
			g.set_meta(&"won_t", float(g.get(&"t")))
		g.set(&"t", float(g.get(&"t")) + delta)
		return
	if dist > DROP_RADIUS:
		_char_end(pony)
		return
	# ONE SHOW AT A TIME (filmed 2026-12-22: Berry Punch's began 10 m off while Carrot Top's was
	# being played; both had been set up, too far apart to count as near each other).
	if _not_begun(pony) and not pony.has_meta(FIRST_TURN) and not _nearest_waiting(pony, dist):
		# (Her ring too: Minuette's shone all through Carrot Top's game, 2026-12-31.)
		g.call("_ring_ahead", false)
		return
	if _not_begun(pony) and not _may_begin(pony, dist, delta):
		g.call("_ring_ahead", false)
		return
	var lap := BootClock.now()
	g.set_meta(&"gone_t", 0.0 if dist < GONE_FROM else float(g.get_meta(&"gone_t", 0.0)) + delta)
	g.set_meta(&"left_t", 0.0 if dist < LEFT_FROM else float(g.get_meta(&"left_t", 0.0)) + delta)
	if dist < LEFT_FROM and StringName(g.get(&"phase")) == &"play":
		g.set_meta(TOOK_PART, true)
	if bool(g.call("survey")):
		g.call("_process_game", delta, dist)
	BootClock.lap("game tick", lap)


static func _game_id(pony: Node3D) -> StringName:
	return &"pinkamena" if pony.has_meta(&"sad_pinkie") else _pony_id(pony)


## HER GAME'S SCRIPT IS READ BEFORE YOU REACH HER (lag 1A, 2026-12-22). It was compiled in the
## frame you walked up to a pony: 40 to 50 ms, and 115 for the first of a session. Every pony
## standing on the map has hers read on a worker thread, one at a time, and kept.
const GAMES_DIR := "res://char_games/%s.gd"
const READ_EVERY := 0.25
static var _scripts := {}
var _reading: StringName = &""
var _read_wait := 0.0


func _read_ahead(delta: float) -> void:
	_read_wait -= delta
	if _read_wait > 0.0:
		return
	_read_wait = READ_EVERY
	if _reading != &"":
		var path := GAMES_DIR % _reading
		var st := ReaderScript.status(path)
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
		_scripts[_reading] = ReaderScript.take(path) if st == ResourceLoader.THREAD_LOAD_LOADED else null
		_reading = &""
	var hunt := get_parent()
	var herd: Variant = hunt.get(&"ponies") if hunt != null else null
	if not (herd is Callable) or not (herd as Callable).is_valid():
		return
	for p: Variant in (herd as Callable).call():
		if not is_instance_valid(p) or not (p is Node3D):
			continue
		var id := _game_id(p)
		if _scripts.has(id) or not CharGamesScript.has_game(id):
			continue
		if ReaderScript.ask(GAMES_DIR % id) == OK:
			_reading = id
		else:
			_scripts[id] = null
		return


## Is anypony about to show you hers, or at it, or just done, this near `at`?
func any_near(at: Vector3, near := 16.0) -> bool:
	for g: Variant in _games.values():
		if g != null and is_instance_valid(g) and is_instance_valid((g as Node).get(&"pony")) \
				and at.distance_to(((g as Node).get(&"pony") as Node3D).global_position) < near:
			return true
	return false


## WALKED PAST IS NOT PLAYING (2026-12-24, calendar_probe.gd): a game that had begun as you went by counted as yours for
## as long as you were within 27 m of her, which is most of the town, and every scene, job and story waits for a game to
## be over: nothing happened any more. This far off for this long, and it holds nothing up. (She still has it for you.)
const LEFT_FROM := 14.0
const LEFT_FOR := 45.0
## And one you never came near while it was yours to play, this short: walk off as she shows it to you, and Trixie's evening
## show two streets on waited the whole 45 s with its card up (2026-12-27).
const PASSED_FOR := 8.0
const TOOK_PART := &"took_part"
## Right away from her (no chase leaves you this far behind for this long).
const GONE_FROM := 20.0
const GONE_FOR := 12.0


static func let_go_after(g: Node) -> float:
	return LEFT_FOR if g.has_meta(TOOK_PART) else PASSED_FOR


const STORY_OFF := 10.0


## Is anypony's game on (shown or being played) with you in it?
## `went_on`: you have gone to what the card sent you to, so a game you are out of (LEFT_FROM) is over for now.
func any_live(went_on := false, on_story := false) -> bool:
	# (Won, and her ending still going: Twilight's bears stood in the sky and somepony else's scene cut them off. Owner
	# 2026-12-26: "Cutscenes triggered before twilights game finished". Once she is yours or gone it is no more in _games.)
	for g: Variant in _games.values():
		if g != null and is_instance_valid(g) and (g as Node).get(&"won") == true and is_instance_valid((g as Node).get(&"pony")) \
				and (player as Node3D).global_position.distance_to(((g as Node).get(&"pony") as Node3D).global_position) < DROP_RADIUS:
			return true
	for other in live_others(null):
		# (Stood on a story's own spot, and her game is over there: Redheart's was 13.9 m from the mail, and left begins at 14.)
		if on_story and (player as Node3D).global_position.distance_to(other.global_position) > STORY_OFF:
			continue
		if float((_games[other.get_instance_id()] as Node).get_meta(&"left_t", 0.0)) > (1.0 if went_on else let_go_after(_games[other.get_instance_id()])):
			continue
		if float((_games[other.get_instance_id()] as Node).get_meta(&"gone_t", 0.0)) > GONE_FOR:
			continue
		if (player as Node3D).global_position.distance_to(other.global_position) < DROP_RADIUS * 0.6:
			return true
	return false


## NOBODY IS FORCED ON YOU, NOBODY IS KEPT FROM YOU (owner 2026-12-24: out of Octavia's into Cloudchaser's into
## Lyra's, "immediately forced into the next"; then of the 8 second wait that answered it: "this isnt fixing root
## cause ... if someone wants to hop from pony to pony fast they shouldnt be prevented"). The cause was ponies
## 1.4 m apart whose games began from 14 m off: the spawner spaces them now (spawner.gd APART) and a game
## begins close by (CharGame.SHOW_RADIUS). No clock.
## AND AGAIN, 2026-12-26: "Constant winning ... then being immediately forced into the next". Walking up to her still began
## it, and on a town green you walk up to somepony whichever way you go. So where a game ended the next is ASKED FOR: she
## has her name and E by her (hailed()), at once, and nothing begins by itself till you are REST_AWAY from there.
const REST_AWAY := 24.0
var _rest_at := Vector3.INF


func rest_now() -> void:
	_rest_at = (player as Node3D).global_position if player != null and is_instance_valid(player) else Vector3.INF


## Must a pony `dist` from the player leave them alone for now?
func resting(pony: Node3D, _dist: float) -> bool:
	# (Nor right on top of a scene or a talk: ranch.gd _mind_the_pace. E by her begins hers at once all the same.)
	if room_fn.is_valid() and not bool(room_fn.call()) and not pony.has_meta(FIRST_TURN):
		return true
	if _rest_at == Vector3.INF or player == null or not is_instance_valid(player) or pony.has_meta(FIRST_TURN):
		return false
	var gone := (player as Node3D).global_position.distance_to(_rest_at)
	if gone > REST_AWAY:
		_rest_at = Vector3.INF
		return false
	return true


## Of all who could begin now, only the one nearest you does.
func _nearest_waiting(pony: Node3D, dist: float) -> bool:
	if player == null or not is_instance_valid(player):
		return true
	var at := (player as Node3D).global_position
	for g: Variant in _games.values():
		if g == null or not is_instance_valid(g):
			continue
		var other: Variant = (g as Node).get(&"pony")
		if other != null and is_instance_valid(other) and other != pony and _not_begun(other as Node3D) \
				and _flat(at, (other as Node3D).global_position) < dist:
			return false
	return true


func _char_end(pony: Node3D) -> void:
	var key := pony.get_instance_id()
	if _games.has(key) and not _not_begun(pony):
		rest_now()
		# She has had it; after this she waits like anypony.
		if is_instance_valid(pony) and pony.has_meta(FIRST_TURN):
			pony.remove_meta(FIRST_TURN)
	var g: Node3D = _games.get(key)
	_games.erase(key)
	if g != null and is_instance_valid(g):
		g.queue_free()
	if is_instance_valid(pony):
		pony.set(&"scene_hold", false)
		pony.set(&"scene_pose", &"")
		pony.set(&"trust_engaged", false)


## HARDER LATER (playtest 2026-12-20 G5): 0 for the first pony and Day 1, 1 from Day 2,
## 2 from Day 3; a rare pony asks one step more. The first pony is always 0.
var day_fn: Callable
var first_fn: Callable
var room_fn: Callable


func game_tier(pony: Node3D) -> int:
	if pony.has_meta(&"plays_again"):
		return 2
	if first_fn.is_valid() and bool(first_fn.call()):
		return 0
	var day := int(day_fn.call()) if day_fn.is_valid() else 1
	var t := 0 if day <= 1 else (1 if day == 2 else 2)
	if _rare(pony):
		t += 1
	return clampi(t, 0, 2)


## The game whose pony the player has walked up to mid-game (E: she shows it again).
func _char_ask() -> Node3D:
	for g: Variant in _games.values():
		if g != null and is_instance_valid(g) and g.has_method("can_ask") and bool(g.call("can_ask")):
			return g
	return null


## The game the player is standing in, if its action button is live.
func _char_offer() -> Node3D:
	for g: Variant in _games.values():
		if g != null and is_instance_valid(g) and not bool(g.get(&"done")) \
				and StringName(g.get(&"phase")) == &"play" and bool(g.call("can_act")):
			return g
	return null


## Does this pony get a scene (rather than the trust ring) here?
func handles(pony: Node3D) -> bool:
	if has_char_game(pony):
		return true
	var k := kind_for(pony)
	if k == Kind.BUCK or k == Kind.TIPTOE:
		return world != null and world.has_method("tree_near") \
			and (world.call("tree_near", pony.global_position, BUCK_TREE_RADIUS) as Vector3) != Vector3.INF
	return k != Kind.NONE


func state_of(pony: Node3D) -> Dictionary:
	var key := pony.get_instance_id()
	if not _state.has(key):
		_state[key] = {"node": pony, "kind": kind_for(pony), "phase": &"", "t": 0.0, "n": 0,
			"spot": Vector3.INF, "giggle": 0.0, "apples": [], "her_t": 0.0,
			"props": [], "stir": 0.0, "still": 0.0, "held": false, "said": {}}
	return _state[key]


static func _rare(pony: Node3D) -> bool:
	var data: PonyData = pony.get_data() if pony.has_method("get_data") else null
	return data != null and int(data.rarity) >= PonyDataScript.Rarity.RARE


## In your line or in a pen, and not out for another go (world/rematch.gd).
static func _is_yours(pony: Node3D) -> bool:
	return not pony.has_meta(&"plays_again") and (pony.is_in_group(&"penned") or pony.has_method("is_following") and bool(pony.call("is_following")))


## Games and scenes whose pony is gone (freed: she left the map, was caught, the save
## reloaded) are put away, props and all, so nothing is left standing in the grass.
func sweep_gone() -> void:
	for key: Variant in _games.keys():
		var g: Variant = _games[key]
		var p: Variant = (g as Node).get(&"pony") if g != null and is_instance_valid(g) else null
		# ALREADY YOURS, AND HER GAME STILL WAITING (a story gave her to you: Scootaloo, home from Appleloosa). Nobody ticked it any
		# more, and she walked beside you as the nearest who waits, so nopony else could begin (_nearest_waiting): 73 to 101 s of
		# five mornings, human_days.gd 2026-12-27.
		if p != null and is_instance_valid(p) and _not_begun(p as Node3D) and _is_yours(p as Node3D):
			_char_end(p as Node3D)
			continue
		if g == null or not is_instance_valid(g) or p == null or not is_instance_valid(p):
			_games.erase(key)
			if g != null and is_instance_valid(g):
				(g as Node).queue_free()
	for key: Variant in _state.keys():
		var n: Variant = _state[key].get("node")
		if n == null or not is_instance_valid(n):
			var st: Dictionary = _state[key]
			_state.erase(key)
			_clear_props(st)


func _physics_process(delta: float) -> void:
	sweep_gone()
	_keep_clear(delta)
	_read_ahead(delta)
	_to_where_it_fits(delta)
	if _by_t >= HAIL_STILL and not in_a_game():
		var p := _beside_you()
		if p != null and not _by_staged and _by_room:
			leads_on(p, _fields())


## One tick of her scene. `dist` is flat metres to the player.
func tick(pony: Node3D, dist: float, delta: float) -> void:
	if has_char_game(pony):
		_char_tick(pony, dist, delta)
		return
	var st := state_of(pony)
	st["t"] = float(st["t"]) + delta
	if StringName(st["phase"]) == &"":
		if dist > START_RADIUS or resting(pony, dist):
			return
		if wait_turn(pony):
			return
		_begin(pony, st)
		return
	if StringName(st["phase"]) == &"cheer":
		if float(st["t"]) >= CHEER_SECONDS:
			_finish(pony)
		return
	if dist > DROP_RADIUS and StringName(st["phase"]) != &"race_run":
		_release(pony)
		return
	match int(st["kind"]):
		Kind.RACE:
			_tick_race(pony, st, dist)
		Kind.SEEK:
			_tick_seek(pony, st, dist, delta)
		Kind.BUCK:
			_tick_buck(pony, st, dist)
		Kind.CREEP:
			_tick_creep(pony, st, dist, delta)
		Kind.TIPTOE:
			_tick_tiptoe(pony, st, dist, delta)
		Kind.FLOWER:
			_tick_flower(pony, st, dist, delta)


## The ponies whose game or scene is under way now.
func busy_ponies() -> Array[Node3D]:
	var out: Array[Node3D] = []
	# Untyped first: a pony freed mid-game (she left with the hour) must not be assigned to a
	# typed variable (G8: that error stopped every game from starting after one left).
	for g: Variant in _games.values():
		if g != null and is_instance_valid(g):
			var p: Variant = (g as Node).get(&"pony")
			if p != null and is_instance_valid(p):
				out.append(p as Node3D)
	for st: Dictionary in _state.values():
		var p: Variant = st.get("node")
		if StringName(st["phase"]) != &"" and p != null and is_instance_valid(p) and not (p in out):
			out.append(p as Node3D)
	return out


## G2: the nearest pony at play within GAME_SPACING of `pony` (not herself), or null.
func busy_near(pony: Node3D) -> Node3D:
	var best: Node3D = null
	var best_d := GAME_SPACING
	for other: Node3D in busy_ponies():
		if other == pony:
			continue
		var d := Vector2(other.global_position.x - pony.global_position.x,
			other.global_position.z - pony.global_position.z).length()
		if d < best_d:
			best_d = d
			best = other
	return best


## Is a game or a scene that has BEGUN within GAME_SPACING of `at`? One who only waves is no game yet (busy_near() counts
## her: Applejack stood waving in the Orchard, and its shield was open to whoever came by, 2026-12-27).
func begun_near(at: Vector3) -> bool:
	var on := live_others(null)
	for st: Dictionary in _state.values():
		var p: Variant = st.get("node")
		if StringName(st["phase"]) != &"" and p != null and is_instance_valid(p):
			on.append(p as Node3D)
	return on.any(func(p: Node3D) -> bool: return Vector2(p.global_position.x - at.x, p.global_position.z - at.z).length() < GAME_SPACING)


## Should `pony` hold off starting her game (G2)? True while another game is under way close
## by. One standing right on top of it also trots out of its way (never a pinned canon pony:
## her spot is her scene's).
## A pony whose scene has just played goes first (canon_scenes.gd sets this on her): playtest
## 2026-12-21 N51 "Trixie scene then no game" was another pony's game running a few metres off,
## and hers waiting its turn without a word.
const FIRST_TURN := &"first_turn"


func wait_turn(pony: Node3D) -> bool:
	var other := busy_near(pony)
	if other == null:
		return false
	if pony.has_meta(FIRST_TURN):
		# You have just watched her scene: whoever else was at play here stops for her.
		for i in 8:
			if other == null:
				break
			_char_end(other)
			_release(other)
			other = busy_near(pony)
		return false
	if _not_begun(other) and _nearer(pony, other) and not _begun_near(pony):
		# She has only been waving from over there, her show not begun; you are here. (Milky Way,
		# 15 m off, kept Derpy silent beside you after her crash: filmed 2026-12-22.)
		_char_end(other)
		if busy_near(pony) == null:
			return false
	var away := pony.global_position - other.global_position
	away.y = 0.0
	if away.length() < STEP_AWAY_RADIUS and not pony.has_meta(&"pinned") and pony.has_method("dash_to") \
			and not (pony.has_method("is_dashing") and bool(pony.call("is_dashing"))):
		if away.length() < 0.1:
			away = Vector3(1, 0, 0).rotated(Vector3.UP, float(pony.get_instance_id() % 628) / 100.0)
		pony.call("dash_to", other.global_position + away.normalized() * GAME_SPACING, 3.0)
	return true


## NOPONY IN A GAME BUT WHOEVER'S IT IS (owner, 2026-12-26, of Applejack's: "Apple bloom in way"). wait_turn() sends a
## neighbor off, but it is only asked of one who may begin, and beside a game that is on nopony may: she stood where
## she was, or strolled in, with her own tree and crate set out and her waving over it all. So while you are at a game:
## what others have set out near it goes, and whoever is free and on its ground, or a step from it, trots off it. One
## who keeps a spot (canon_scenes.gd) goes back to it when the game is over.
const CLEAR_EVERY := 0.25
const CLEAR_EDGE := 3.0
const CLEAR_OFF := 5.0
var _clear_t := 0.0
## Pony -> where she keeps her spot, and the way she faced on it.
var _spots_left := {}


## [middle, how far round it is hers] of a game that is on, or [].
static func ground_of(g: Node) -> Array:
	var her: Variant = g.get(&"pony")
	if her == null or not is_instance_valid(her):
		return []
	var mid: Vector3 = g.get(&"_arena_c")
	return [mid if mid != Vector3.INF else (her as Node3D).global_position, maxf(float(g.call("arena_size")), 4.0) + CLEAR_EDGE]


func _keep_clear(delta: float) -> void:
	_clear_t -= delta
	if _clear_t > 0.0 or player == null or not is_instance_valid(player) or Cinematic.is_playing():
		return
	_clear_t = CLEAR_EVERY
	var on: Node = null
	for g: Variant in _games.values():
		if g != null and is_instance_valid(g) and is_instance_valid((g as Node).get(&"pony")) and not _not_begun((g as Node).get(&"pony")) \
				and _flat(player.global_position, ((g as Node).get(&"pony") as Node3D).global_position) < LIVE_NEAR * 1.5:
			on = g
			break
	if on == null:
		_back_to_their_spots()
		return
	var ground := ground_of(on)
	if ground.is_empty():
		return
	var her: Node3D = on.get(&"pony")
	for g: Variant in _games.values():
		if g == null or not is_instance_valid(g) or g == on or not is_instance_valid((g as Node).get(&"pony")):
			continue
		var other: Node3D = (g as Node).get(&"pony")
		var theirs := ground_of(g)
		if _not_begun(other) and _flat(theirs[0], ground[0]) < float(theirs[1]) + float(ground[1]):
			_char_end(other)
	for n: Node in get_tree().get_nodes_in_group(&"pony_body"):
		var p := n as Pony
		if p == null or p == her or not p.is_inside_tree() or not p.visible or p.process_mode == Node.PROCESS_MODE_DISABLED \
				or p.at_your_heels() or p.is_in_group(&"penned") or p.is_leaving() or p.is_dashing() or p.has_meta(&"in_scene"):
			continue
		var off := (p.global_position - (ground[0] as Vector3)) * Vector3(1, 0, 1)
		if off.length() >= float(ground[1]):
			continue
		if p.has_meta(&"pinned") and not _spots_left.has(p):
			_spots_left[p] = p.global_position
		p.dash_to(_off_it(p, ground, off), 4.5)


## The nearest way off that ground from where she stands that is not through a wall, nor across the middle of it.
func _off_it(p: Node3D, ground: Array, off: Vector3) -> Vector3:
	var way := off.normalized() if off.length() > 0.1 else Vector3.RIGHT
	for turn: float in [0.0, 0.35, -0.35, 0.7, -0.7, 1.05, -1.05, 1.4, -1.4]:
		var to: Vector3 = (ground[0] as Vector3) + way.rotated(Vector3.UP, turn) * (float(ground[1]) + CLEAR_OFF)
		if OpenGround.room(to.x, to.z) >= 0.8 and OpenGround.clear(p.global_position, to, 0.4):
			var g := _ground(to)
			return g if g != Vector3.INF else to
	return (ground[0] as Vector3) + way * (float(ground[1]) + CLEAR_OFF)


func _back_to_their_spots() -> void:
	for p: Variant in _spots_left.keys():
		if is_instance_valid(p) and (p as Node).has_meta(&"pinned") and not (p as Pony).at_your_heels() and not active(p):
			(p as Pony).dash_to(_spots_left[p], 3.0)
	_spots_left.clear()


## Is a game that HAS begun within GAME_SPACING of her? Then she has to wait anyway, and putting the
## waving one away as well only had that one made anew, props and all, on every single frame
## (days_film.gd, 2026-12-22: Cheerilee's, between Caramel's and Milky Way).
func _begun_near(pony: Node3D) -> bool:
	for other: Node3D in busy_ponies():
		if other != pony and not _not_begun(other) and Vector2(other.global_position.x - pony.global_position.x,
				other.global_position.z - pony.global_position.z).length() < GAME_SPACING:
			return true
	return false


func _not_begun(pony: Node3D) -> bool:
	var g: Variant = _games.get(pony.get_instance_id())
	return g != null and is_instance_valid(g) and (g as Node).has_method("waiting") and bool((g as Node).call("waiting"))


## The ponies whose games are really going on (show begun, not only waving), besides `pony`.
func live_others(pony: Node3D) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for key: int in _games:
		var g: Variant = _games[key]
		if g == null or not is_instance_valid(g) or bool((g as Node).get(&"done")) \
				or (pony != null and key == pony.get_instance_id()):
			continue
		var other: Variant = (g as Node).get(&"pony")
		if other != null and is_instance_valid(other) and not _not_begun(other):
			out.append(other as Node3D)
	return out


## May the show of `pony`, who has only been waving, begin now? Not while you are at another's game.
## One you have left behind (LIVE_NEAR) ends when you stop beside this one; galloping past her in a
## race or a chase is not stopping.
const LIVE_NEAR := 20.0
const STOP_BY := 9.0
const STOP_SECONDS := 2.0
var _stopped := {}


## (from, to) -> is one of them in a region whose gate is shut, and the other not? The map's answer
## (ranch.gd): a ray at the fence goes through its gateway (days_film.gd, 2026-12-22: Caramel).
var shut_between := Callable()


func _fenced_off(pony: Node3D) -> bool:
	var a := (player as Node3D).global_position
	if shut_between.is_valid() and bool(shut_between.call(a, pony.global_position)):
		return true
	var hers: Variant = _games.get(pony.get_instance_id())
	# (Nor when only she has come out to you and her things are in there: Mane Allgood's took you 8 m into the closed
	# Night Meadow, 2026-12-27.)
	if shut_between.is_valid() and hers != null and is_instance_valid(hers):
		var ground := ground_of(hers as Node)
		if not ground.is_empty() and bool(shut_between.call(a, ground[0])):
			return true
	return hers != null and is_instance_valid(hers) and (hers as Node).has_method("walled_off") \
		and bool((hers as Node).call("walled_off", a, pony.global_position))


## IS THERE ROOM FOR HER GAME A SHORT WALK FROM WHERE SHE STANDS? If not, she has none there and offers none (lead,
## 2026-12-31: "never a game far away"): chased off among houses she is a pony who strolls, till she is back where it fits.
## The herd is set down by the same measure (spawner.gd _need_of), so it is so wherever she was put.
const FITS_LEAST := 7.1
## (char_game.gd LOOK_REACH.)
const FITS_WALK := 16.0
const FITS_GOOD_FOR := 10.0
## With no such place free in all the open valley (the town has two, a fresh save), what will do: a bush over its rim.
const FITS_POOR := 6.5
var _least := {}
var _fit := {}


func fits(pony: Node3D) -> bool:
	# (Whom a story has set down somewhere plays where the story put her.)
	if not OpenGround.ready() or not has_char_game(pony) or pony.has_meta(&"sad_pinkie") or pony.has_meta(&"canon_id") or pony.has_meta(&"pinned"):
		return true
	var need := CharGamesScript.size_of(_game_id(pony))
	var at := pony.global_position
	if need <= 0.0 or OpenGround.room(at.x, at.z) == INF:
		return true
	var had: Variant = _fit.get(pony.get_instance_id())
	var now := Time.get_ticks_msec() * 0.001
	if had != null and _flat(had[0], at) < 1.0 and now < float(had[2]):
		return had[1]
	need = minf(need - 0.5, float(_least.get(pony.get_instance_id(), FITS_LEAST)))
	var ok := false
	for m: Vector3 in OpenGround.middles(at, need + 0.5, FITS_WALK):
		if OpenGround.room(m.x, m.z) >= need and not (shut_between.is_valid() and bool(shut_between.call(at, m))):
			ok = true
			break
	_fit[pony.get_instance_id()] = [at, ok, now + FITS_GOOD_FOR]
	return ok


## And she goes back to where it does, while nobody is looking: one of them at a time.
const FITS_EVERY := 0.5
const FITS_AGAIN := 20.0
const FITS_WITHIN := 85.0
const FITS_OFF := 24.0
var _fits_t := 0.0
var _fits_i := 0
var _fits_tried := {}


func _to_where_it_fits(delta: float) -> void:
	_fits_t -= delta
	if _fits_t > 0.0 or player == null or not is_instance_valid(player) or not OpenGround.ready():
		return
	_fits_t = FITS_EVERY
	var hunt := get_parent()
	var all: Array = hunt.call("winnable") if hunt != null and hunt.has_method("winnable") else []
	var sp := _fields()
	if all.is_empty() or sp == null:
		return
	_fits_i = (_fits_i + 1) % all.size()
	var p := all[_fits_i] as Pony
	if p == null or not p.is_inside_tree() or not p.visible or p.process_mode == Node.PROCESS_MODE_DISABLED or fits(p) or under_way(p) \
			or _is_yours(p) or p.at_your_heels() or p.is_leaving() or p.is_dashing() or p.has_meta(&"in_scene") or p.has_meta(&"coming_over") or p.has_meta(&"plays_again"):
		return
	var id := p.get_instance_id()
	var now := Time.get_ticks_msec() * 0.001
	if now < float(_fits_tried.get(id, 0.0)) or _in_sight(p.global_position):
		return
	_fits_tried[id] = now + FITS_AGAIN
	var to := place_for(p, sp)
	if to == Vector3.INF:
		# (Nowhere: not soon again. The search for one with nowhere to go is the dearest, 7 to 12 ms of one frame.)
		_fits_tried[id] = now + FITS_AGAIN * 6.0
	if to == Vector3.INF or _in_sight(to) or _flat(to, p.global_position) < 0.5:
		return
	put_away_waving(p)
	p.global_position = to + Vector3(0, 0.05, 0)
	p.velocity = Vector3.ZERO
	p.set(&"_home", p.global_position)


## Who knows the free fields (world/spawner.gd).
func _fields() -> Object:
	var hunt := get_parent()
	var sp: Variant = hunt.get_parent().get(&"spawner") if hunt != null and hunt.get_parent() != null else null
	return sp if is_instance_valid(sp) and sp is Object and (sp as Object).has_method("ground_for") else null


## YOU ARE BESIDE HER, AND THERE IS NO ROOM FOR HER GAME: she goes to where there is on her own feet, and you after her. She only
## ever went while nobody looked, so whoever stood by her and waited got nothing at all, not even a button (playtest 2026-12-26
## Q16; Derpy after her crash at the sign, Q12: the nearest room is 21 m off. Played 2027-01-02).
const LED_WITHIN := 40.0
const LED_AGAIN := 12.0
const LED_SPEED := 4.5
var _led := {}


func leads_on(p: Node3D, sp: Object) -> void:
	if sp == null or p == null or not p.has_method("dash_to") or fits(p) or Cinematic.is_playing():
		return
	if _is_yours(p) or p.call("at_your_heels") or p.call("is_leaving") or p.call("is_dashing") or p.has_meta(&"in_scene") \
			or p.has_meta(&"coming_over") or p.has_meta(&"plays_again"):
		return
	var id := p.get_instance_id()
	var now := Time.get_ticks_msec() * 0.001
	if now < float(_led.get(id, 0.0)):
		return
	_led[id] = now + LED_AGAIN
	var to := place_for(p, sp, LED_WITHIN)
	if to == Vector3.INF:
		# (Nowhere near: the looking is dear, and not soon again.)
		_led[id] = now + LED_AGAIN * 6.0
	if to == Vector3.INF or _flat(to, p.global_position) < 0.5:
		return
	put_away_waving(p)
	p.set(&"_home", to)
	p.call("dash_to", to, LED_SPEED)


## Where her game fits: where she is, the nearest free field with all of its room, or one that will do. INF: nowhere.
func place_for(p: Node3D, sp: Object, within := FITS_WITHIN) -> Vector3:
	if fits(p):
		return p.global_position
	var to: Vector3 = sp.call("ground_for", p, p.global_position, within)
	if to != Vector3.INF:
		return to
	_least[p.get_instance_id()] = FITS_POOR
	_fit.erase(p.get_instance_id())
	if fits(p):
		return p.global_position
	var m: Variant = sp.call("marker_of", p)
	return sp.call("_field_near", p.global_position, m.zone_id if m != null else &"ranch", FITS_POOR, within)


func _in_sight(at: Vector3) -> bool:
	if _flat(at, player.global_position) < FITS_OFF:
		return true
	var cam := get_viewport().get_camera_3d()
	return cam != null and (cam.is_position_in_frustum(at + Vector3.UP * 0.2) or cam.is_position_in_frustum(at + Vector3.UP * 1.8)) \
		and _flat(at, player.global_position) < 90.0


## GROUND A SCENE HAS TAKEN: whose (its node) -> [middle, radius]. Its cast stands there and waits for you, so nopony
## who strolls by begins a game of her own over it. Only while you are on it; one already under way goes on.
static var taken := {}


static func take_ground(whose: Node, at: Vector3, radius: float) -> void:
	taken[whose.get_instance_id()] = [at, radius]


static func give_ground(whose: Node) -> void:
	taken.erase(whose.get_instance_id())


static func on_taken_ground(at: Vector3) -> bool:
	for id: int in taken.keys():
		if not is_instance_id_valid(id):
			taken.erase(id)
		elif Vector2(at.x - taken[id][0].x, at.z - taken[id][0].z).length() < float(taken[id][1]):
			return true
	return false


func _may_begin(pony: Node3D, dist: float, delta: float) -> bool:
	var key := pony.get_instance_id()
	if on_taken_ground((player as Node3D).global_position):
		return false
	# Nor through a region's shut fence: Carrot Top played hers inside the Orchard with the player
	# at the rails outside, and it could not be won (first_minutes.gd, 2026-12-22).
	# Asked before her things are set out too, so she does not wave you over from where you cannot go.
	if _fenced_off(pony):
		return false
	if resting(pony, dist):
		return false
	var others := live_others(pony)
	if others.is_empty():
		_stopped.erase(key)
		return true
	for other in others:
		if (player as Node3D).global_position.distance_to(other.global_position) < LIVE_NEAR:
			_stopped.erase(key)
			return false
	var t := float(_stopped.get(key, 0.0)) + delta if dist < STOP_BY else 0.0
	_stopped[key] = t
	if t < STOP_SECONDS:
		return false
	_stopped.erase(key)
	for other in others:
		_char_end(other)
		_release(other)
	# You chose: you stopped by this one.
	_rest_at = Vector3.INF
	return true


## Is `pony` clearly nearer the player than `other` (by enough that they do not trade turns)?
func _nearer(pony: Node3D, other: Node3D) -> bool:
	if player == null or not is_instance_valid(player):
		return false
	var at: Vector3 = (player as Node3D).global_position
	return at.distance_to(pony.global_position) + 2.0 < at.distance_to(other.global_position)


## Is a scene under way with her (the Hunt leaves her alone otherwise)?
func active(pony: Node3D) -> bool:
	if _games.has(pony.get_instance_id()):
		return true
	var key := pony.get_instance_id()
	return _state.has(key) and StringName(_state[key]["phase"]) != &""


## Has her game or scene really begun (not only her waving you over)?
func under_way(pony: Node3D) -> bool:
	return active(pony) and not _not_begun(pony)


func put_away_waving(pony: Node3D) -> void:
	if _not_begun(pony):
		_char_end(pony)


func _begin(pony: Node3D, st: Dictionary) -> void:
	pony.set(&"trust_engaged", true)
	pony.set(&"scene_hold", true)
	match int(st["kind"]):
		Kind.RACE:
			# Up on her hind legs, waving you over.
			st["phase"] = &"race_invite"
			pony.call("face", player.global_position - pony.global_position)
			pony.call("play_action", &"rear")
			_sound(&"ui_confirm", pony.global_position)
		Kind.SEEK:
			# Bouncing about on her own until she spots you.
			st["phase"] = &"seek_play"
		Kind.BUCK:
			var tree: Vector3 = world.call("tree_near", pony.global_position, BUCK_TREE_RADIUS)
			st["spot"] = tree
			st["phase"] = &"buck_wait"
			# Under the tree, stretching up at the apples.
			var under := tree + (pony.global_position - tree).normalized() * 1.4
			under.y = pony.global_position.y
			pony.set(&"scene_hold", false)
			pony.call("dash_to", under, 3.0)
			pony.set(&"scene_pose", &"look")
		Kind.CREEP:
			_begin_creep(pony, st)
		Kind.TIPTOE:
			_begin_tiptoe(pony, st)
		Kind.FLOWER:
			_begin_flower(pony, st)


## Back to her day, scene unfinished; it starts afresh when you come back.
func _release(pony: Node3D) -> void:
	var st := state_of(pony)
	_clear_props(st)
	_state.erase(pony.get_instance_id())
	if is_instance_valid(pony):
		pony.set(&"scene_hold", false)
		pony.set(&"scene_pose", &"")
		pony.set(&"trust_engaged", false)


func _clear_props(st: Dictionary) -> void:
	for a: Variant in st["apples"] + st["props"]:
		if a != null and is_instance_valid(a):
			(a as Node).queue_free()
	st["apples"] = []
	st["props"] = []


## The scene ends well: her own happy beat first (she has just laughed, nodded or hopped),
## then the catch moment (Hunt._win: sparkles, the catch sound, the card).
func _won(pony: Node3D) -> void:
	var st := state_of(pony)
	st["phase"] = &"cheer"
	st["t"] = 0.0
	pony.call("dash_to", pony.global_position, 1.0)
	pony.set(&"scene_hold", true)
	pony.set(&"scene_pose", &"")
	pony.call("face", player.global_position - pony.global_position)


func _finish(pony: Node3D) -> void:
	_clear_props(state_of(pony))
	_state.erase(pony.get_instance_id())
	pony.set(&"scene_hold", false)
	pony.set(&"scene_pose", &"")
	rest_now()
	if win.is_valid():
		win.call(pony)


# --- RACE -------------------------------------------------------------------------------

func _tick_race(pony: Node3D, st: Dictionary, dist: float) -> void:
	var phase := StringName(st["phase"])
	var t := float(st["t"])
	match phase:
		&"race_invite":
			# Every few seconds another wave until you come close.
			if fmod(t, 3.0) < 0.02 and t > 0.5:
				pony.call("face", player.global_position - pony.global_position)
				pony.call("play_action", &"rear")
			if dist <= RACE_INVITE_RADIUS:
				var finish := _pick_finish(pony)
				if finish == Vector3.INF:
					return
				st["spot"] = finish
				st["phase"] = &"race_set"
				st["t"] = 0.0
				# She points her nose at the finish and stamps: ready, set...
				pony.call("face", finish - pony.global_position)
				pony.call("play_action", &"nod")
				_marker(finish, true)
				_say_once(st, &"how", "Race her to the flags!")
		&"race_set":
			if t >= RACE_WINDUP:
				st["phase"] = &"race_run"
				st["t"] = 0.0
				pony.set(&"scene_hold", false)
				var finish: Vector3 = st["spot"]
				var run := Vector2(finish.x - pony.global_position.x, finish.z - pony.global_position.z).length()
				var speed := TuningScript.f(&"enc.race_speed") * (1.12 if _rare(pony) else 1.0)
				st["her_t"] = run / speed + 0.35
				pony.call("dash_to", finish, speed)
				_sound(&"race_gallop", pony.global_position)
		&"race_run":
			var finish: Vector3 = st["spot"]
			var at := Vector2(player.global_position.x - finish.x,
				player.global_position.z - finish.z).length() <= RACE_FINISH_RADIUS
			var limit := float(st["her_t"]) + RACE_MARGIN
			if at and t <= limit:
				_marker(Vector3.INF, false)
				pony.call("face", player.global_position - pony.global_position)
				pony.call("play_action", &"hop")
				_sound(&"race_cheer", pony.global_position)
				_won(pony)
			elif t > limit:
				# She wins: a laugh at you from the finish, then she waits for a rematch.
				_marker(Vector3.INF, false)
				st["phase"] = &"race_gloat"
				st["t"] = 0.0
				pony.set(&"scene_hold", true)
				pony.call("face", player.global_position - pony.global_position)
				pony.call("play_action", &"laugh")
				_scene_sound(&"party_horn", -8.0, 1.2)
				_say_once(st, &"lost", "She won! Go again?")
		&"race_gloat":
			if t >= RACE_RESPITE:
				st["phase"] = &"race_invite"
				st["t"] = 0.0


## A point RACE_DISTANCE off, roughly away from the player, on open ground with a clear run.
func _pick_finish(pony: Node3D) -> Vector3:
	var away: Vector3 = pony.global_position - player.global_position
	away.y = 0.0
	away = away.normalized() if away.length_squared() > 0.01 else Vector3.FORWARD
	var space := get_viewport().world_3d.direct_space_state if is_inside_tree() else null
	# (Shorter if there is nowhere that far off: with none at all she waved for a race for ever, and never ran one.)
	for k in 36:
		var turn: float = [0.0, 0.4, -0.4, 0.9, -0.9, 1.4, -1.4, 2.0, -2.0, 2.6, -2.6, PI][k % 12]
		var end: Vector3 = pony.global_position + away.rotated(Vector3.UP, turn) * RACE_DISTANCE * [1.0, 0.75, 0.5][k / 12]
		if space == null:
			return end
		# Nor in or behind anything that is drawn and not solid.
		if OpenGround.room(end.x, end.z) < 1.8 or not OpenGround.clear(pony.global_position, end, 0.7):
			continue
		# Well inside the valley (not up the hills at its rim), on a run without a climb.
		if RnlLayout.active and not RnlLayout.BOUNDS.grow(-22.0).has_point(Vector2(end.x, end.z)):
			continue
		var g := _ground(end)
		if g == Vector3.INF or absf(g.y - pony.global_position.y) > 2.0:
			continue
		var mid := _ground(pony.global_position.lerp(end, 0.5))
		if mid == Vector3.INF or absf(mid.y - pony.global_position.y) > 2.0:
			continue
		if _blocked(pony.global_position + Vector3(0, 0.7, 0), g + Vector3(0, 0.7, 0), [pony.get_rid()]):
			continue
		return g
	return Vector3.INF


# --- SEEK -------------------------------------------------------------------------------

func _tick_seek(pony: Node3D, st: Dictionary, dist: float, delta: float) -> void:
	var phase := StringName(st["phase"])
	match phase:
		&"seek_play":
			if fmod(float(st["t"]), 2.2) < delta and float(st["t"]) > 0.3:
				pony.call("play_action", &"hop")
			if dist <= SEEK_SPOT_RADIUS:
				# A giggle, and she is off to hide.
				pony.call("face", player.global_position - pony.global_position)
				pony.call("play_action", &"laugh")
				_sound(&"sparkle", pony.global_position)
				_say_once(st, &"how", "Hide and seek! Find her.")
				st["phase"] = &"seek_run"
				_hide(pony, st)
		&"seek_run":
			var spot: Vector3 = st["spot"]
			var arrived := Vector2(pony.global_position.x - spot.x, pony.global_position.z - spot.z).length() < 1.0
			if arrived or not bool(pony.call("is_dashing")) or float(st["t"]) > 6.0:
				pony.call("dash_to", pony.global_position, 1.0)
				st["phase"] = &"seek_hidden"
				st["t"] = 0.0
				st["giggle"] = 1.2
				pony.set(&"scene_hold", true)
				pony.set(&"scene_pose", &"sit")
				pony.call("face", player.global_position - pony.global_position)
		&"seek_hidden":
			st["giggle"] = float(st["giggle"]) - delta
			if float(st["giggle"]) <= 0.0:
				st["giggle"] = SEEK_GIGGLE_EVERY + randf() * 1.2
				pony.call("play_action", &"laugh")
				_sound(&"sparkle", pony.global_position)
				_rustle(pony.global_position)
			# Found (not in the same breath she ducked down: she gets a moment to hide).
			if dist <= SEEK_FOUND_RADIUS and float(st["t"]) >= 1.0:
				st["n"] = int(st["n"]) + 1
				var need := SEEK_FINDS + (1 if _rare(pony) else 0)
				pony.set(&"scene_pose", &"")
				pony.call("face", player.global_position - pony.global_position)
				if int(st["n"]) >= need:
					pony.call("play_action", &"laugh")
					_sound(&"sparkle", pony.global_position)
					_won(pony)
					return
				# Found! A squeal and a hop, and she is off again.
				pony.call("play_action", &"hop")
				_scene_sound(&"pop_up", -4.0)
				st["phase"] = &"seek_run"
				_hide(pony, st)


## Off to a hiding place: somewhere SEEK_HIDE_MIN..MAX metres away the player cannot see,
## behind a house, a tree, a hedge. The best hidden spot wins; an open one only if none is.
func _hide(pony: Node3D, st: Dictionary) -> void:
	var best := Vector3.INF
	var best_score := -INF
	var eye: Vector3 = player.global_position + Vector3(0, 1.3, 0)
	var base_angle := randf() * TAU
	for i in 14:
		var ang := base_angle + TAU * float(i) / 14.0
		var r := lerpf(SEEK_HIDE_MIN, TuningScript.f(&"enc.seek_hide_max"), randf())
		var p: Vector3 = pony.global_position + Vector3(cos(ang), 0.0, sin(ang)) * r
		if RnlLayout.active and not RnlLayout.BOUNDS.grow(-10.0).has_point(Vector2(p.x, p.z)):
			continue
		var g := _ground(p)
		if g == Vector3.INF or absf(g.y - pony.global_position.y) > 3.0:
			continue
		if Vector2(g.x - player.global_position.x, g.z - player.global_position.z).length() < 6.0:
			continue
		if _blocked(pony.global_position + Vector3(0, 0.6, 0), g + Vector3(0, 0.6, 0), [pony.get_rid()]):
			continue
		# (Behind a thing, not in it: some of what is drawn is not solid.)
		if OpenGround.room(g.x, g.z) < 0.6:
			continue
		var hidden := _blocked(eye, g + Vector3(0, 0.7, 0), [pony.get_rid(), player.get_rid()])
		var away := Vector2(g.x - player.global_position.x, g.z - player.global_position.z).length()
		var score := (100.0 if hidden else 0.0) + away
		if score > best_score:
			best_score = score
			best = g
	if best == Vector3.INF:
		# Nowhere to hide on this side: she doubles back past you, giggling.
		var back: Vector3 = player.global_position - pony.global_position
		back.y = 0.0
		best = _ground(player.global_position + back.normalized() * 10.0)
		if best == Vector3.INF:
			best = player.global_position + Vector3(8, 0, 0)
	st["spot"] = best
	st["t"] = 0.0
	pony.set(&"scene_hold", false)
	pony.call("dash_to", best, SEEK_SPEED * (1.1 if _rare(pony) else 1.0))


# --- BUCK -------------------------------------------------------------------------------

func _tick_buck(pony: Node3D, st: Dictionary, _dist: float) -> void:
	var phase := StringName(st["phase"])
	var t := float(st["t"])
	match phase:
		&"buck_wait":
			if not bool(pony.call("is_dashing")):
				pony.set(&"scene_hold", true)
				pony.call("face", Vector3(st["spot"]) - pony.global_position)
			if _dist_to(Vector3(st["spot"])) <= 12.0:
				_say_once(st, &"how", "Buck the tree for her!")
			# Now and then she rears up at the branches, and drops back with a sigh.
			if fmod(t, 4.0) < 0.02 and t > 1.0:
				pony.call("play_action", &"rear")
		&"buck_eat":
			var apples: Array = st["apples"]
			if apples.is_empty():
				pony.set(&"scene_pose", &"")
				pony.call("face", player.global_position - pony.global_position)
				pony.call("play_action", &"hop")
				_sound(&"sparkle", pony.global_position)
				_won(pony)
				return
			var a := Alive.or_null(apples[0]) as Node3D
			if a == null or not is_instance_valid(a):
				apples.pop_front()
				return
			var to := a.global_position - pony.global_position
			to.y = 0.0
			if to.length() > 0.9:
				if not bool(pony.call("is_dashing")):
					pony.set(&"scene_hold", false)
					pony.call("dash_to", a.global_position, 2.6)
				st["t"] = 0.0
			else:
				pony.set(&"scene_hold", true)
				pony.set(&"scene_pose", &"graze")
				if t >= BUCK_EAT_SECONDS:
					apples.pop_front()
					a.queue_free()
					_sound(&"scoop_pop", pony.global_position)
					st["t"] = 0.0


## NOBODY STANDS THERE AND SAYS NOTHING (owner 2026-12-26: "Seeing a catchable pony but not triggering something or knowing
## what to do is annoying happened twice now"). One show at a time is right, but the rules that keep it so were silent:
## a game that had begun as you walked past somepony kept everypony within LIVE_NEAR of her from beginning, and so did
## the last game's ground, and whoever was a step nearer. They still begin by themselves as ever. But stand by one who has
## not begun and there is a button with her name, and with it she begins, whatever else was on.
const HAIL_REACH := 3.4
const HAIL_AFTER := 0.6
const HAIL_STILL := 1.4
var _by: Node3D
var _by_dist := INF
var _by_tick := -1
var _by_room := true
var _by_staged := false
var _by_t := 0.0
var _by_last: Node3D
var _hail_reach := HAIL_REACH


## The hunt's word, for everypony who could be yours: the nearest is who you stand by.
func stands_by(pony: Node3D, dist: float, room: bool, staged: bool) -> void:
	var now := Engine.get_physics_frames()
	if now != _by_tick:
		_by_t = _by_t + float(now - _by_tick) / Engine.physics_ticks_per_second if _by_last == _by and _by != null and now - _by_tick < 10 else 0.0
		_by_last = _by
		_by_tick = now
		_by = null
		_by_dist = HAIL_REACH
	if dist < _by_dist:
		_by = pony
		_by_dist = dist
		_by_room = room
		_by_staged = staged


## Who can be asked now: you stand by her, and nothing of hers has begun.
func hailed() -> Node3D:
	var p := _beside_you()
	return p if p != null and (_by_staged or fits(p)) else null


## Whom you stand by and could ask, whether or not there is room here for what she has.
func _beside_you() -> Node3D:
	var p := _by if is_instance_valid(_by) else null
	if p == null or p != _by_last or _by_t < HAIL_AFTER or _by_dist > _hail_reach or Engine.get_physics_frames() - _by_tick > 10:
		return null
	# (On the ground of a game that is on, E is that game's, and a press off the mark must not end it for whoever happens
	# to stand there: only if you have stopped right beside her.)
	if in_a_game() and (_by_t < HAIL_STILL or _by_dist > 2.4 or (player is CharacterBody3D and (player as CharacterBody3D).velocity.length() > 0.4)):
		return null
	if not _by_staged and not handles(p) or not _by_staged and under_way(p):
		return null
	# (She has heard you, and is on her way to where it begins. The button stood there for 19 s, and every further press turned her
	# round to you again: Lyra, in the first minutes of a new game, 2027-01-01.)
	if _has_heard(p):
		return null
	# (Won this very moment: "E Lotus" over a pony already yours, and nothing came of it. Day 10, 2026-12-29.)
	if _is_yours(p):
		return null
	if on_taken_ground((player as Node3D).global_position) or _fenced_off(p) or Cinematic.is_playing() or _on_show():
		return null
	return p


## Somepony's show has the picture (her own lens): "E Caramel" stood across Berry Punch's.
func _on_show() -> bool:
	for g: Variant in _games.values():
		if g != null and is_instance_valid(g):
			var lens: Variant = (g as Node).get(&"_lens")
			if lens != null and is_instance_valid(lens) and (lens as Camera3D).current:
				return true
	return false


## Asked, and hers not begun yet. Not for ever: should it never begin, you can ask again.
const HEARD_FOR := 8.0
const HEARD_AT := &"heard_at"


func _has_heard(pony: Node3D) -> bool:
	return pony.has_meta(FIRST_TURN) and pony.has_meta(HEARD_AT) \
		and Engine.get_physics_frames() - int(pony.get_meta(HEARD_AT)) < HEARD_FOR * Engine.physics_ticks_per_second


func hail(pony: Node3D) -> void:
	if not _by_room:
		var hunt := get_parent()
		if hunt != null and hunt.has_method("_say_full"):
			hunt.call("_say_full", pony, true)
		return
	# (Whose hour it is not says so herself: Twilight by day.)
	var g: Variant = _games.get(pony.get_instance_id())
	if g != null and is_instance_valid(g) and (g as Node).has_method("too_early") and bool((g as Node).call("too_early")):
		return
	for other in live_others(pony):
		_char_end(other)
		_release(other)
	for other in busy_ponies():
		if other != pony and _flat(other.global_position, pony.global_position) < GAME_SPACING:
			_char_end(other)
			_release(other)
	_rest_at = Vector3.INF
	pony.set_meta(FIRST_TURN, true)
	pony.set_meta(HEARD_AT, Engine.get_physics_frames())
	if pony.has_method("face_toward") and not (pony.has_method("is_dashing") and bool(pony.call("is_dashing"))):
		pony.call("face_toward", (player as Node3D).global_position)


static func _called(pony: Node3D) -> String:
	# (A stranger's own name, as on every other card: "E Pony", 2026-12-29.)
	var inst: Object = pony.call("get_instance") if pony.has_method("get_instance") else null
	if inst != null and inst.has_method("display_name"):
		return String(inst.call("display_name"))
	var d: PonyData = pony.get_data() if pony.has_method("get_data") else null
	return String(d.display_name) if d != null else ""


## The interact offer: her game's own button, her name if she has not begun, a glutton's tree.
## `else_here`: there is something else to press it for (a door, a pen): then only right beside her.
func offer(key: String, else_here := false) -> String:
	# IN a character game the button and one word: the button alone hung in the air, and nine of ten strangers asked "E, to do what?"
	# (2026-12-31).
	var playing := _char_offer()
	if playing != null:
		return ("%s %s" % [key, playing.call("act_word")]).strip_edges()
	if _char_ask() != null:
		return "%s Show me again" % key
	_hail_reach = 1.7 if else_here else HAIL_REACH
	var by := hailed()
	if by != null:
		# (Said before the press, as a price you have not got is: her name alone promised a game no full line can have.)
		return ("%s Play %s again" if by.has_meta(&"plays_again") else "%s %s") % [key, _called(by)] + ("" if _by_room else " (line full)")
	var st := _buck_here()
	if not st.is_empty():
		return "%s Buck the tree" % key
	var f := _flower_offer()
	if not f.is_empty():
		return "%s %s" % [key, "Give her the flower" if f["give"] else "Pick the flower"]
	return ""


## IN THE THICK OF HER GAME, E IS HER GAME'S (2026-12-24: a press a stride off the mark in Dash's and in Pinkie's opened
## the pony show's menu over it). True while you are on her ground and it is your turn; not for ever, so that somepony
## who has given up on it still has a barn door.
const GAME_HOLDS_E := 90.0


func in_a_game(however_long := false) -> bool:
	if player == null or not is_instance_valid(player):
		return false
	for g: Variant in _games.values():
		if g == null or not is_instance_valid(g) or bool(g.get(&"done")):
			continue
		# (And from the first of her show, not only once you play: E in the first seconds of Aloe's took the player up to Cloudsdale
		# from beside her, human_days.gd day 12, 2026-12-27.)
		if StringName(g.get(&"phase")) != &"play" and not (StringName(g.get(&"phase")) == &"show" and g.has_method("waiting") and not bool(g.call("waiting"))) \
				or not however_long and float(g.get(&"play_t")) > GAME_HOLDS_E:
			continue
		var mid: Vector3 = g.get(&"_arena_c")
		var off := player.global_position - mid
		if mid != Vector3.INF and Vector2(off.x, off.z).length() < float(g.get(&"_look_r")) + 2.0:
			return true
	return false


## NOTHING ELSE IS OFFERED while her game runs ("Read it", for a letter lying about, stood in the middle of the picture all
## through Aloe's, and over her face when she was won: film, 2026-12-31), nor in her close-up at the end, nor over her catch.
## (The ranch's own doors and pens come back after GAME_HOLDS_E, for who has given up on her.)
const CATCH_SHOWS := 240  # physics frames
var _caught_at := -CATCH_SHOWS


func only_hers() -> bool:
	return her_moment() or in_a_game(true)


## Won: her ending, and her catch after it.
func her_moment() -> bool:
	if Engine.get_physics_frames() - _caught_at < CATCH_SHOWS:
		return true
	return _ending_by_you()


func _ending_by_you() -> bool:
	if player == null or not is_instance_valid(player):
		return false
	for g: Variant in _games.values():
		if g != null and is_instance_valid(g) and g.get(&"won") == true and is_instance_valid(g.get(&"pony")) \
				and player.global_position.distance_to((g.get(&"pony") as Node3D).global_position) < DROP_RADIUS:
			return true
	return false


func work(fresh: bool) -> void:
	if not fresh:
		return
	var g := _char_offer()
	if g != null:
		g.call("act")
		return
	var asked := _char_ask()
	if asked != null:
		asked.call("ask")
		return
	var by := hailed()
	if by != null:
		hail(by)
		return
	var f := _flower_offer()
	if not f.is_empty():
		_flower_work(f)
		return
	var st := _buck_here()
	if st.is_empty():
		return
	var pony: Node3D = st["node"]
	var tree: Vector3 = st["spot"]
	if player.has_method("play_once"):
		player.call("play_once", &"rear")
	_sound(&"delivery_thud", tree)
	_shake_camera(0.35)
	# Look up at the tree she is under: the apples fall into view, and she runs to them.
	if rig != null and is_instance_valid(rig) and rig.has_method("reset_look"):
		var to: Vector3 = pony.global_position.lerp(tree, 0.5) - player.global_position
		rig.call("reset_look", atan2(-to.x, -to.z) + 0.3)
	_drop_apples(st, tree, pony)
	st["phase"] = &"buck_eat"
	st["t"] = 0.0
	pony.set(&"scene_pose", &"")
	pony.call("play_action", &"hop")


func _buck_here() -> Dictionary:
	if player == null:
		return {}
	for key in _state:
		var st: Dictionary = _state[key]
		if int(st["kind"]) != Kind.BUCK or StringName(st["phase"]) != &"buck_wait":
			continue
		if not is_instance_valid(st["node"]):
			continue
		var tree: Vector3 = st["spot"]
		if Vector2(player.global_position.x - tree.x, player.global_position.z - tree.z).length() <= BUCK_REACH:
			return st
	return {}


## Apples tumble out of the crown and bounce to rest round the trunk.
func _drop_apples(st: Dictionary, tree: Vector3, pony: Node3D) -> void:
	var apples: Array = []
	var toward: Vector3 = pony.global_position - tree
	toward.y = 0.0
	toward = toward.normalized() if toward.length_squared() > 0.01 else Vector3.FORWARD
	for i in BUCK_APPLES:
		var apple := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.14
		sm.height = 0.26
		apple.mesh = sm
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.86, 0.12, 0.14)
		m.roughness = 0.45
		apple.material_override = m
		var stem := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.012
		cm.bottom_radius = 0.016
		cm.height = 0.08
		stem.mesh = cm
		var sm2 := StandardMaterial3D.new()
		sm2.albedo_color = Color(0.35, 0.22, 0.1)
		stem.material_override = sm2
		stem.position = Vector3(0, 0.15, 0)
		apple.add_child(stem)
		get_parent().add_child(apple)
		var side := toward.rotated(Vector3.UP, (float(i) - 1.5) * 0.55)
		var land := _ground(tree + side * (1.6 + randf() * 1.6))
		if land == Vector3.INF:
			land = tree + side * 2.0
		land.y += 0.13
		var top := tree + side * 0.8 + Vector3(0, 3.6 + randf() * 0.8, 0)
		apple.global_position = top
		var tw := apple.create_tween()
		tw.tween_interval(randf() * 0.25)
		tw.tween_property(apple, "global_position", land, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(apple, "global_position", land + Vector3(0, 0.25, 0), 0.12).set_ease(Tween.EASE_OUT)
		tw.tween_property(apple, "global_position", land, 0.12).set_ease(Tween.EASE_IN)
		apples.append(apple)
	st["apples"] = apples


# --- CREEP (Skittish) --------------------------------------------------------------------
# She peeks out from behind a tree. Turn your back and keep still: she tiptoes up while you
# are not looking. Look round and she freezes and pretends to graze; walk at her and she
# skitters back a way (not all the way: each time she is a little braver).

const CREEP_CALL_RADIUS := 16.0
const CREEP_LOOK_DOT := 0.45
const CREEP_STILL := 0.5
const CREEP_SPEED_FAR := 1.9
const CREEP_SPEED_NEAR := 1.1
const CREEP_ARRIVE := 2.3
const CREEP_SCARE_SPEED := 1.2
const CREEP_RETREAT := 5.0


func _begin_creep(pony: Node3D, st: Dictionary) -> void:
	st["phase"] = &"creep_peek"
	var tree: Vector3 = world.call("tree_near", pony.global_position, BUCK_TREE_RADIUS) \
		if world != null and world.has_method("tree_near") else Vector3.INF
	if tree != Vector3.INF:
		# Behind the trunk from you, peeking round it.
		var back: Vector3 = tree - player.global_position
		back.y = 0.0
		# Half out beside the trunk (not hidden behind it, and not straight past your shoulder).
		var peek := tree + back.normalized() * 0.4 + back.normalized().cross(Vector3.UP) * 1.3
		var g := _ground(peek)
		if g != Vector3.INF:
			pony.set(&"scene_hold", false)
			pony.call("dash_to", g, 3.0)
	pony.set(&"scene_pose", &"look")


func _looking_at(at: Vector3) -> bool:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return true
	# From the player, not the camera: with your back turned the camera hangs on her side of
	# you, and a pony creeping up behind you is between the two.
	var to := at - player.global_position
	var fwd := -cam.global_transform.basis.z
	to.y = 0.0
	fwd.y = 0.0
	return to.normalized().dot(fwd.normalized()) > CREEP_LOOK_DOT


func _player_speed() -> float:
	var v: Vector3 = player.get(&"velocity") if player is CharacterBody3D else Vector3.ZERO
	return Vector2(v.x, v.z).length()


func _tick_creep(pony: Node3D, st: Dictionary, dist: float, delta: float) -> void:
	var phase := StringName(st["phase"])
	var speed := _player_speed()
	var looking := _looking_at(pony.global_position)
	st["still"] = float(st["still"]) + delta if speed < 0.3 else 0.0
	# Standing still in her scene, you turn with your view: look away and your back is to her.
	if speed < 0.3 and dist <= CREEP_CALL_RADIUS and phase != &"creep_flee":
		var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
		if cam != null and "_visual_yaw" in player:
			var f := -cam.global_transform.basis.z
			player.set(&"_visual_yaw", atan2(-f.x, -f.z))
	match phase:
		&"creep_peek", &"creep_freeze":
			if not bool(pony.call("is_dashing")):
				pony.set(&"scene_hold", true)
				pony.call("face", player.global_position - pony.global_position)
			if dist > CREEP_CALL_RADIUS:
				# A peek out every so often, to be found.
				if fmod(float(st["t"]), 3.0) < delta and float(st["t"]) > 0.5:
					pony.call("play_action", &"look")
				return
			_say_once(st, &"how", "Turn your back. Keep still.")
			if not looking and float(st["still"]) >= TuningScript.f(&"enc.creep_still"):
				st["phase"] = &"creep_step"
				pony.set(&"scene_pose", &"")
		&"creep_step":
			if looking:
				# Caught mid-step: freeze, and graze as if nothing happened.
				pony.call("dash_to", pony.global_position, 1.0)
				pony.set(&"scene_hold", true)
				pony.set(&"scene_pose", &"graze")
				pony.call("play_action", &"startle")
				_scene_sound(&"whoosh_by", -10.0, 1.4)
				st["phase"] = &"creep_freeze"
				return
			if speed >= 0.3:
				st["phase"] = &"creep_freeze"
				pony.call("dash_to", pony.global_position, 1.0)
				pony.set(&"scene_hold", true)
				return
			if dist <= CREEP_ARRIVE:
				pony.call("dash_to", pony.global_position, 1.0)
				pony.set(&"scene_hold", true)
				pony.set(&"scene_pose", &"")
				pony.call("face", player.global_position - pony.global_position)
				pony.call("play_action", &"hop")
				_scene_sound(&"okay_sparkle", -4.0)
				_sound(&"sparkle", pony.global_position)
				# Turn round to her: the happy beat is in front of you.
				var to_her: Vector3 = pony.global_position - player.global_position
				if rig != null and is_instance_valid(rig) and rig.has_method("reset_look"):
					rig.call("reset_look", atan2(-to_her.x, -to_her.z) + 0.5)
				if player.has_method("face"):
					player.call("face", atan2(-to_her.x, -to_her.z))
				_won(pony)
				return
			var back: Vector3 = pony.global_position - player.global_position
			back.y = 0.0
			# Up beside you rather than square behind you, so a look round finds her in view.
			var target := player.global_position + back.normalized().rotated(Vector3.UP, 0.7) * (CREEP_ARRIVE - 0.6)
			var brave := 1.0 + 0.15 * float(st["n"])
			if not bool(pony.call("is_dashing")) or fmod(float(st["t"]), 0.5) < delta:
				pony.set(&"scene_hold", false)
				pony.call("dash_to", target, (CREEP_SPEED_FAR if dist > 6.0 else CREEP_SPEED_NEAR) * brave)
	# Walked at her: she skitters back, then (a little braver) peeks again.
	if phase != &"creep_flee" and dist < 10.0 and speed > TuningScript.f(&"enc.creep_scare_speed") and dist > CREEP_ARRIVE:
		var v: Vector3 = player.get(&"velocity") if player is CharacterBody3D else Vector3.ZERO
		var to_her: Vector3 = pony.global_position - player.global_position
		to_her.y = 0.0
		if Vector3(v.x, 0, v.z).normalized().dot(to_her.normalized()) > 0.5:
			st["n"] = int(st["n"]) + 1
			st["phase"] = &"creep_flee"
			st["t"] = 0.0
			pony.set(&"scene_pose", &"")
			pony.call("play_action", &"startle")
			_scene_sound(&"spin_swish", -6.0)
			var away := _ground(pony.global_position + to_her.normalized() * CREEP_RETREAT)
			pony.set(&"scene_hold", false)
			pony.call("dash_to", away if away != Vector3.INF else pony.global_position, 5.5)
			_say_once(st, &"flee", "Too fast! Back turned, keep still.")
			return
	if phase == &"creep_flee" and float(st["t"]) > 1.6:
		st["phase"] = &"creep_peek"
		pony.set(&"scene_pose", &"look")


# --- TIPTOE (Sleepyhead) -----------------------------------------------------------------
# Asleep under a tree, Zs rising. Tiptoe (sneak) up to her: walking or hopping near her, or a
# twig snapping underhoof, stirs her. She lifts her head once as a warning; stirred right
# awake she huffs off to another tree and falls asleep again. Reach her and she wakes softly.

const TIPTOE_HEAR := 10.0
const TIPTOE_ARRIVE := 1.8
const TIPTOE_TWIGS := 5
const TIPTOE_TWIG_RADIUS := 0.55
const TIPTOE_STIR_WALK := 0.55
const TIPTOE_STIR_TWIG := 0.6
const TIPTOE_STIR_DECAY := 0.12


func _begin_tiptoe(pony: Node3D, st: Dictionary) -> void:
	st["phase"] = &"tiptoe_settle"
	var tree: Vector3 = world.call("tree_near", pony.global_position, BUCK_TREE_RADIUS)
	_tiptoe_bed(pony, st, tree)


## Off to the foot of `tree` to sleep, with twigs strewn on the way in.
func _tiptoe_bed(pony: Node3D, st: Dictionary, tree: Vector3) -> void:
	for a: Variant in st["props"]:
		if a != null and is_instance_valid(a):
			(a as Node).queue_free()
	st["props"] = []
	var side: Vector3 = player.global_position - tree
	side.y = 0.0
	side = side.normalized() if side.length_squared() > 0.01 else Vector3.FORWARD
	var bed := _ground(tree + side * 1.3)
	if bed == Vector3.INF:
		bed = tree + side * 1.3
	st["spot"] = bed
	pony.set(&"scene_hold", false)
	pony.set(&"scene_pose", &"")
	pony.call("dash_to", bed, 3.0)
	# Twigs on the ground between her and the way you come.
	for i in TIPTOE_TWIGS:
		var ang := (float(i) - 2.0) * 0.42 + randf_range(-0.12, 0.12)
		var at := _ground(bed + side.rotated(Vector3.UP, ang) * randf_range(2.6, 5.5))
		if at != Vector3.INF:
			st["props"].append(_twig(at))
	var zzz := _zzz()
	pony.add_child(zzz)
	zzz.position = Vector3(0, 1.3, 0.3)
	zzz.visible = false
	st["props"].append(zzz)
	st["zzz"] = zzz
	st["stir"] = 0.0


func _tick_tiptoe(pony: Node3D, st: Dictionary, dist: float, delta: float) -> void:
	var phase := StringName(st["phase"])
	var zzz: Node3D = Alive.or_null(st.get("zzz")) as Node3D
	match phase:
		&"tiptoe_settle":
			var at_bed := _flat(pony.global_position, Vector3(st["spot"])) < 1.3
			if not bool(pony.call("is_dashing")) or at_bed or float(st["t"]) > 7.0:
				pony.call("dash_to", pony.global_position, 1.0)
				pony.set(&"scene_hold", true)
				pony.set(&"scene_pose", &"sleep")
				pony.call("face", player.global_position - pony.global_position)
				if zzz != null and is_instance_valid(zzz):
					zzz.visible = true
				st["phase"] = &"tiptoe_sleep"
				st["t"] = 0.0
		&"tiptoe_sleep", &"tiptoe_stir":
			var stir := maxf(0.0, float(st["stir"]) - TIPTOE_STIR_DECAY * delta)
			var sneaking := bool(player.call("is_sneaking")) if player.has_method("is_sneaking") else false
			var speed := _player_speed()
			if dist <= TIPTOE_HEAR + 8.0:
				_say_once(st, &"how", "Shh! Hold %s to tiptoe." % InputDeviceScript.hint(&"sneak"))
			if dist <= TIPTOE_HEAR:
				if speed > 0.3 and not sneaking:
					stir += TIPTOE_STIR_WALK * delta * (2.0 if speed > 4.0 else 1.0)
				var on_floor: bool = player.is_on_floor() if player is CharacterBody3D else true
				if not on_floor:
					stir += 1.5 * delta
			for tw: Variant in st["props"]:
				var twig := Alive.or_null(tw) as Node3D
				if twig == null or not is_instance_valid(twig) or twig == zzz or bool(twig.get_meta(&"snapped", false)):
					continue
				var d := Vector2(player.global_position.x - twig.global_position.x,
					player.global_position.z - twig.global_position.z).length()
				if d <= TIPTOE_TWIG_RADIUS:
					twig.set_meta(&"snapped", true)
					_snap_twig(twig)
					stir += TIPTOE_STIR_TWIG
			st["stir"] = stir
			if stir >= 1.0:
				# Awake, and cross about it: a huff, and off to sleep somewhere else.
				st["n"] = int(st["n"]) + 1
				pony.set(&"scene_pose", &"")
				pony.call("face", player.global_position - pony.global_position)
				pony.call("play_action", &"shake")
				_scene_sound(&"head_shake", -3.0)
				if zzz != null and is_instance_valid(zzz):
					zzz.visible = false
				st["phase"] = &"tiptoe_huff"
				st["t"] = 0.0
				_say_once(st, &"woke", "She woke! Try again, quieter.")
				return
			if stir >= 0.45 and phase == &"tiptoe_sleep":
				# Warning: her head comes up, she looks about.
				st["phase"] = &"tiptoe_stir"
				pony.set(&"scene_pose", &"look")
				if zzz != null and is_instance_valid(zzz):
					zzz.visible = false
			elif stir < 0.3 and phase == &"tiptoe_stir":
				st["phase"] = &"tiptoe_sleep"
				pony.set(&"scene_pose", &"sleep")
				if zzz != null and is_instance_valid(zzz):
					zzz.visible = true
			if dist <= TIPTOE_ARRIVE:
				# A soft wake: a yawn of a stretch, then she nuzzles up.
				pony.set(&"scene_pose", &"")
				pony.call("face", player.global_position - pony.global_position)
				pony.call("play_action", &"nod")
				_scene_sound(&"okay_sparkle", -4.0)
				_sound(&"sparkle", pony.global_position)
				_won(pony)
		&"tiptoe_huff":
			if float(st["t"]) >= 1.3:
				var here: Vector3 = st["spot"]
				# Another tree 10 to 30 m off, on the far side from you.
				var next := Vector3.INF
				var best := INF
				var spots: PackedVector3Array = world.get(&"tree_spots") if world != null and &"tree_spots" in world else PackedVector3Array()
				for t2: Vector3 in spots:
					var d := _flat(t2, here)
					if d < 10.0 or d > 30.0:
						continue
					var off := Vector2(t2.x - here.x, t2.z - here.z).normalized()
					var from_you := Vector2(here.x - player.global_position.x, here.z - player.global_position.z).normalized()
					if off.dot(from_you) < 0.3:
						continue
					if RnlLayout.active and not RnlLayout.BOUNDS.grow(-15.0).has_point(Vector2(t2.x, t2.z)):
						continue
					if d < best:
						best = d
						next = t2
				if next == Vector3.INF:
					next = here
				_tiptoe_bed(pony, st, next)
				st["phase"] = &"tiptoe_settle"
				st["t"] = 0.0


func _twig(at: Vector3) -> Node3D:
	var root := Node3D.new()
	root.name = "Twig"
	get_parent().add_child(root)
	root.global_position = at + Vector3(0, 0.03, 0)
	root.rotation.y = randf() * TAU
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.42, 0.27, 0.14)
	m.roughness = 0.9
	for i in 2:
		var stick := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.025
		cm.bottom_radius = 0.035
		cm.height = 0.7 if i == 0 else 0.32
		cm.radial_segments = 6
		stick.mesh = cm
		stick.material_override = m
		stick.rotation_degrees = Vector3(0, 0 if i == 0 else 35, 90)
		stick.position = Vector3(0, 0.02, 0) if i == 0 else Vector3(0.12, 0.02, 0.08)
		root.add_child(stick)
	return root


func _snap_twig(twig: Node3D) -> void:
	_scene_sound(&"rock_plonk", -2.0, 1.6)
	_sound(&"forage_pick", twig.global_position)
	var tw := twig.create_tween()
	tw.tween_property(twig, "scale", Vector3(1.0, 0.4, 1.0), 0.08)
	if twig.get_child_count() > 0:
		var stick := twig.get_child(0) as Node3D
		tw.parallel().tween_property(stick, "rotation_degrees:y", 25.0, 0.08)


## Rising Zs over a sleeping pony: drawn shapes on billboards, not text (owner: no floating
## text), soft blue with a dark rim like the show's.
func _zzz() -> Node3D:
	var root := Node3D.new()
	root.name = "Zzz"
	var tex := _z_texture()
	for i in 3:
		var z := Sprite3D.new()
		z.texture = tex
		z.pixel_size = 0.009 + 0.004 * float(i)
		z.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		z.shaded = false
		z.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
		root.add_child(z)
		var tw := z.create_tween().set_loops()
		tw.tween_interval(float(i) * 0.7)
		tw.tween_callback(func() -> void:
			z.position = Vector3.ZERO
			z.modulate.a = 0.0)
		tw.tween_property(z, "modulate:a", 1.0, 0.3)
		tw.parallel().tween_property(z, "position", Vector3(0.25, 0.7, 0), 2.1)
		tw.tween_property(z, "modulate:a", 0.0, 0.3)
	return root


static var _z_tex: Texture2D = null


static func _z_texture() -> Texture2D:
	if _z_tex != null:
		return _z_tex
	var n := 48
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rim := Color(0.18, 0.22, 0.48)
	var fill := Color(0.86, 0.92, 1.0)
	# The Z's spine: top bar, diagonal, bottom bar; drawn twice, rim then fill.
	for pass_i in 2:
		var r := 6 if pass_i == 0 else 3
		var c := rim if pass_i == 0 else fill
		var pts: Array[Vector2] = []
		for t in 40:
			var f := float(t) / 39.0
			pts.append(Vector2(lerpf(10, 38, f), 10))
			pts.append(Vector2(lerpf(38, 10, f), lerpf(10, 38, f)))
			pts.append(Vector2(lerpf(10, 38, f), 38))
		for p in pts:
			for dx in range(-r, r + 1):
				for dy in range(-r, r + 1):
					if dx * dx + dy * dy <= r * r:
						var x := int(p.x) + dx
						var y := int(p.y) + dy
						if x >= 0 and y >= 0 and x < n and y < n:
							img.set_pixel(x, y, c)
	_z_tex = ImageTexture.create_from_image(img)
	return _z_tex


# --- FLOWER (Loner) ----------------------------------------------------------------------
# Sitting on her own, looking out. Walk up empty-hoofed and she turns her head away; run at
# her and she gets up and sits again further along. Flowers glint nearby: pick one, give it
# to her, then stay beside her a moment and she leans on you.

const FLOWER_COUNT := 3
const FLOWER_REACH := 1.7
const FLOWER_GIVE_REACH := 2.6
const FLOWER_SIT_SECONDS := 2.5
const FLOWER_NOTICE := 9.0


func _begin_flower(pony: Node3D, st: Dictionary) -> void:
	st["phase"] = &"flower_alone"
	pony.call("dash_to", pony.global_position, 1.0)
	pony.set(&"scene_hold", true)
	pony.set(&"scene_pose", &"sit")
	# Looking out at the view, away from whoever comes.
	pony.call("face", pony.global_position - player.global_position)
	_flower_patch(pony, st)


## Glinting flowers round about, out of her reach but in yours.
func _flower_patch(pony: Node3D, st: Dictionary) -> void:
	var base := randf() * TAU
	var tries := 0
	while st["props"].size() < FLOWER_COUNT and tries < 24:
		tries += 1
		var ang := base + TAU * float(tries) / 7.0
		var p := pony.global_position + Vector3(cos(ang), 0, sin(ang)) * randf_range(6.0, 11.0)
		var g := _ground(p)
		if g == Vector3.INF or absf(g.y - pony.global_position.y) > 1.0:
			continue
		if _blocked(g + Vector3(0, 1.5, 0), g + Vector3(0, 0.1, 0), []):
			continue
		st["props"].append(_flower(g, tries))


func _tick_flower(pony: Node3D, st: Dictionary, dist: float, delta: float) -> void:
	var phase := StringName(st["phase"])
	var speed := _player_speed()
	match phase:
		&"flower_alone":
			# She looks away from you, out at the view.
			if dist <= FLOWER_NOTICE:
				_say_once(st, &"how", "She looks lonely. A flower?")
			if dist < 3.5 and speed > 4.5 and not bool(st["held"]) and _toward(pony.global_position) > 0.5:
				# Rushed: up she gets, and sits down again a little way off.
				st["phase"] = &"flower_move"
				st["t"] = 0.0
				pony.set(&"scene_pose", &"")
				pony.call("play_action", &"shake")
				_scene_sound(&"head_shake", -4.0)
				var away: Vector3 = pony.global_position - player.global_position
				away.y = 0.0
				var to := _ground(pony.global_position + away.normalized() * 7.0)
				pony.set(&"scene_hold", false)
				pony.call("dash_to", to if to != Vector3.INF else pony.global_position, 2.4)
				_say_once(st, &"rush", "Easy. She likes it quiet.")
				return
			if dist < 3.0 and not bool(st["held"]) and float(st.get("snub", 0.0)) <= 0.0:
				# Empty-hoofed: a turn of the head, away.
				st["snub"] = 4.0
				pony.call("face", pony.global_position - player.global_position)
				pony.call("play_action", &"sad")
			st["snub"] = maxf(0.0, float(st.get("snub", 0.0)) - delta)
		&"flower_move":
			if (not bool(pony.call("is_dashing")) and float(st["t"]) > 0.6) or float(st["t"]) > 3.5:
				pony.call("dash_to", pony.global_position, 1.0)
				pony.set(&"scene_hold", true)
				pony.set(&"scene_pose", &"sit")
				st["phase"] = &"flower_alone"
		&"flower_given":
			# Stay a moment beside her.
			if dist <= 3.2 and speed < 0.4:
				st["still"] = float(st["still"]) + delta
			elif dist > 3.2 or speed > 2.0:
				st["still"] = 0.0
			if float(st["still"]) >= FLOWER_SIT_SECONDS:
				pony.set(&"scene_pose", &"")
				pony.call("face", player.global_position - pony.global_position)
				pony.call("play_action", &"hop")
				_scene_sound(&"okay_sparkle", -4.0)
				_sound(&"sparkle", pony.global_position)
				_won(pony)


## A flower in reach of the player: {st, node, give: false} to pick it, or {st, give: true}
## when she carries one and stands by its pony.
func _flower_offer() -> Dictionary:
	if player == null:
		return {}
	for key in _state:
		var st: Dictionary = _state[key]
		if int(st["kind"]) != Kind.FLOWER or not is_instance_valid(st["node"]):
			continue
		var pony: Node3D = st["node"]
		if StringName(st["phase"]) != &"flower_alone":
			continue
		if bool(st["held"]):
			if true and _flat(player.global_position, pony.global_position) <= FLOWER_GIVE_REACH:
				return {"st": st, "give": true}
			continue
		for f: Variant in st["props"]:
			var fl := Alive.or_null(f) as Node3D
			if fl != null and is_instance_valid(fl) and _flat(player.global_position, fl.global_position) <= FLOWER_REACH:
				return {"st": st, "node": fl, "give": false}
	return {}


func _flower_work(f: Dictionary) -> void:
	var st: Dictionary = f["st"]
	var pony: Node3D = st["node"]
	if not bool(f["give"]):
		# Picked: it rides along in her mouth.
		var fl: Node3D = f["node"]
		st["props"].erase(fl)
		for other: Variant in st["props"]:
			if other != null and is_instance_valid(other):
				(other as Node).queue_free()
		st["props"] = []
		var holder: Node3D = player.get(&"visuals") as Node3D
		if holder == null:
			holder = player
		fl.reparent(holder, false)
		fl.position = Vector3(0, 0.85, -0.75)
		fl.rotation = Vector3(deg_to_rad(-70), 0, 0)
		var bob: Variant = fl.get_meta(&"bob", null)
		if bob is Tween:
			(bob as Tween).kill()
		fl.scale = Vector3.ONE * 1.1
		var glint := fl.get_node_or_null(^"Glint")
		if glint != null:
			glint.queue_free()
		st["held"] = true
		st["carried"] = fl
		_sound(&"forage_pick", player.global_position)
		pony.call("play_action", &"look")
		return
	# Given: it goes in front of her; she looks at it, then at you, and moves over.
	var carried: Node3D = Alive.or_null(st.get("carried")) as Node3D
	if carried != null and is_instance_valid(carried):
		var front: Vector3 = player.global_position.lerp(pony.global_position, 0.5)
		carried.reparent(get_parent(), true)
		var land := _ground(front)
		var tw := carried.create_tween()
		tw.tween_property(carried, "global_position", (land if land != Vector3.INF else front) + Vector3(0, 0.02, 0), 0.35).set_trans(Tween.TRANS_QUAD)
		tw.parallel().tween_property(carried, "rotation", Vector3(0, carried.rotation.y, 0), 0.35)
		tw.parallel().tween_property(carried, "scale", Vector3.ONE * 1.6, 0.35)
		st["props"] = [carried]
	st["held"] = false
	st["phase"] = &"flower_given"
	st["still"] = 0.0
	# She stays sat, turns to you, and nods at it.
	pony.set(&"scene_pose", &"sit")
	pony.call("face", player.global_position - pony.global_position)
	pony.call("play_action", &"nod")
	_scene_sound(&"chirps", -6.0)
	if player.has_method("play_once"):
		player.call("play_once", &"nod")
	_say_once(st, &"sit", "Stay with her a moment.")


func _flower(at: Vector3, i: int) -> Node3D:
	var colors := [Color(1, 0.55, 0.75), Color(1, 0.92, 0.3), Color(0.7, 0.6, 1.0), Color(1, 1, 1)]
	var petal := colors[i % colors.size()] as Color
	var root := Node3D.new()
	root.name = "LonerFlower"
	get_parent().add_child(root)
	root.global_position = at
	var stem := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.015
	cm.bottom_radius = 0.02
	cm.height = 0.42
	cm.radial_segments = 6
	stem.mesh = cm
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.3, 0.6, 0.22)
	stem.material_override = sm
	stem.position = Vector3(0, 0.21, 0)
	root.add_child(stem)
	var pm := StandardMaterial3D.new()
	pm.albedo_color = petal
	pm.emission_enabled = true
	pm.emission = petal * 0.25
	for k in 6:
		var p := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.06
		s.height = 0.05
		s.radial_segments = 8
		s.rings = 4
		p.mesh = s
		p.material_override = pm
		var a := TAU * float(k) / 6.0
		p.position = Vector3(cos(a) * 0.07, 0.43, sin(a) * 0.07)
		root.add_child(p)
	var c := MeshInstance3D.new()
	var cs := SphereMesh.new()
	cs.radius = 0.04
	cs.height = 0.06
	c.mesh = cs
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(1.0, 0.75, 0.15)
	c.material_override = cmat
	c.position = Vector3(0, 0.45, 0)
	root.add_child(c)
	# A glint, so it is found by looking.
	var g := CPUParticles3D.new()
	g.name = "Glint"
	g.amount = 4
	g.lifetime = 1.2
	g.direction = Vector3.UP
	g.spread = 30.0
	g.initial_velocity_min = 0.2
	g.initial_velocity_max = 0.5
	g.gravity = Vector3.ZERO
	g.scale_amount_min = 0.6
	g.scale_amount_max = 1.2
	var q := QuadMesh.new()
	q.size = Vector2(0.09, 0.09)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(1, 1, 0.85)
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = gm
	g.mesh = q
	g.position = Vector3(0, 0.5, 0)
	root.add_child(g)
	var bob := root.create_tween().set_loops()
	# Big enough to spot from where she sits, and nodding in the breeze.
	bob.tween_property(root, "scale", Vector3.ONE * 2.1, 0.6).set_trans(Tween.TRANS_SINE)
	bob.tween_property(root, "scale", Vector3.ONE * 1.8, 0.6).set_trans(Tween.TRANS_SINE)
	root.set_meta(&"bob", bob)
	return root


## How straight at `p` the player is moving (cosine; 0 when still).
func _toward(p: Vector3) -> float:
	var v: Vector3 = player.get(&"velocity") if player is CharacterBody3D else Vector3.ZERO
	var to := p - player.global_position
	v.y = 0.0
	to.y = 0.0
	if v.length() < 0.1 or to.length() < 0.01:
		return 0.0
	return v.normalized().dot(to.normalized())


func _dist_to(p: Vector3) -> float:
	return _flat(player.global_position, p)


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## A short line on the toast, once per scene per key; and each line only the first
## SAY_TIMES scenes of that kind (the third show-off of the day needs no telling).
const SAY_TIMES := 2
var _said_times := {}


func _say_once(st: Dictionary, key: StringName, text: String) -> void:
	var said: Dictionary = st["said"]
	if said.has(key):
		return
	said[key] = true
	var tally := "%d/%s" % [int(st["kind"]), key]
	if int(_said_times.get(tally, 0)) >= SAY_TIMES:
		return
	_said_times[tally] = int(_said_times.get(tally, 0)) + 1
	var hunt := get_parent()
	if hunt != null and "say" in hunt:
		var s: Callable = hunt.get(&"say")
		if s.is_valid():
			s.call(text)


## A cue from the cutscene kit (SceneSound), on the Effects bus.
func _scene_sound(cue: StringName, db := 0.0, pitch := 1.0) -> void:
	if is_inside_tree() and SceneSound.has(cue):
		SceneSound.play(self, cue, db, pitch)


# --- bits -------------------------------------------------------------------------------

var _finish_marker: Node3D = null


## The race's finish: a striped post with a pennant at the landmark (gone with `show` false).
func _marker(at: Vector3, show: bool) -> void:
	if _finish_marker != null and is_instance_valid(_finish_marker):
		_finish_marker.queue_free()
	_finish_marker = null
	if not show or not is_inside_tree():
		return
	# A finish arch you can see from the start line over her shoulder: striped posts, a gold
	# banner, a row of pennants, and a sparkle on top.
	var root := Node3D.new()
	root.name = "RaceFinish"
	get_parent().add_child(root)
	root.global_position = at
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.98, 0.96, 0.92)
	var pink := StandardMaterial3D.new()
	pink.albedo_color = Color(0.96, 0.38, 0.62)
	var blue := StandardMaterial3D.new()
	blue.albedo_color = Color(0.36, 0.62, 0.98)
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(1.0, 0.84, 0.28)
	gold.emission_enabled = true
	gold.emission = Color(0.5, 0.35, 0.05)
	const HALF := 2.2
	const TALL := 3.4
	for side: float in [-HALF, HALF]:
		for k in 6:
			var seg := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.11
			cm.bottom_radius = 0.11
			cm.height = TALL / 6.0
			cm.radial_segments = 10
			seg.mesh = cm
			seg.material_override = white if k % 2 == 0 else (pink if side < 0.0 else blue)
			seg.position = Vector3(side, TALL / 6.0 * (float(k) + 0.5), 0)
			root.add_child(seg)
		var knob := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.2
		sm.height = 0.4
		knob.mesh = sm
		knob.material_override = gold
		knob.position = Vector3(side, TALL + 0.15, 0)
		root.add_child(knob)
	var banner := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(HALF * 2.0, 0.55, 0.06)
	banner.mesh = bm
	banner.material_override = gold
	banner.position = Vector3(0, TALL - 0.35, 0)
	root.add_child(banner)
	for k in 9:
		var flag := MeshInstance3D.new()
		var pr := PrismMesh.new()
		pr.size = Vector3(0.34, 0.42, 0.02)
		flag.mesh = pr
		var fm := (pink if k % 3 == 0 else (blue if k % 3 == 1 else white)).duplicate() as StandardMaterial3D
		fm.cull_mode = BaseMaterial3D.CULL_DISABLED
		flag.material_override = fm
		flag.rotation_degrees = Vector3(0, 0, 180)
		flag.position = Vector3(lerpf(-HALF + 0.3, HALF - 0.3, float(k) / 8.0), TALL - 0.85, 0)
		root.add_child(flag)
	var glint := CPUParticles3D.new()
	glint.amount = 14
	glint.lifetime = 1.4
	glint.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	glint.emission_box_extents = Vector3(HALF, 0.2, 0.1)
	glint.direction = Vector3.UP
	glint.spread = 25.0
	glint.initial_velocity_min = 0.4
	glint.initial_velocity_max = 0.9
	glint.gravity = Vector3.ZERO
	var q := QuadMesh.new()
	q.size = Vector2(0.14, 0.14)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(1, 0.95, 0.7)
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = gm
	glint.mesh = q
	glint.position = Vector3(0, TALL, 0)
	root.add_child(glint)
	root.scale = Vector3(1, 0.05, 1)
	root.create_tween().tween_property(root, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var to: Vector3 = player.global_position - at
	to.y = 0.0
	if to.length_squared() > 0.01:
		root.look_at(at - to, Vector3.UP)
	_finish_marker = root


## A puff of leaves where she is hiding, with each giggle.
func _rustle(at: Vector3) -> void:
	if not is_inside_tree():
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = 10
	p.lifetime = 0.9
	p.explosiveness = 0.9
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 1.2
	p.initial_velocity_max = 2.2
	p.gravity = Vector3(0, -3.0, 0)
	var q := QuadMesh.new()
	q.size = Vector2(0.12, 0.08)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.45, 0.72, 0.3)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = m
	p.mesh = q
	get_parent().add_child(p)
	p.global_position = at + Vector3(0, 1.0, 0)
	p.emitting = true
	get_tree().create_timer(1.5).timeout.connect(p.queue_free)


func _ground(p: Vector3) -> Vector3:
	if not is_inside_tree():
		return p
	var space := get_viewport().world_3d.direct_space_state
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 5, 0), p + Vector3(0, -8, 0), LayersScript.TERRAIN)
	var hit := space.intersect_ray(q)
	return hit["position"] if not hit.is_empty() else Vector3.INF


func _blocked(a: Vector3, b: Vector3, exclude: Array) -> bool:
	if not is_inside_tree():
		return false
	var space := get_viewport().world_3d.direct_space_state
	var q := PhysicsRayQueryParameters3D.create(a, b, LayersScript.WORLD | LayersScript.PEN_GATE)
	q.exclude = exclude
	return not space.intersect_ray(q).is_empty()


## The camera rig (Hunt passes the beam's aim source), for a nudge on the buck.
var rig: Object = null


func _shake_camera(amount: float) -> void:
	if rig != null and is_instance_valid(rig) and rig.has_method("add_trauma"):
		rig.call("add_trauma", amount)


func _sound(id: StringName, at: Vector3) -> void:
	if not is_inside_tree():
		return
	var node: Node = get_node_or_null(^"/root/Sound")
	if node != null and node.has_method("play_at"):
		node.call("play_at", id, at)
