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
##   STARS (Night Owl)     by day she dozes (come back at dusk); after dark she lies looking up.
##                         Sit beside her and keep still: shooting stars cross the sky, she
##                         gasps at each (a star lights over her head); three and she is yours.
##   FRIENDS (Social)      she will not come alone. Arrive with a pony of yours near and the two
##                         touch noses. Alone twice, she tags along: walk her to any other pony.
##   SPARKLE (Sparkler)    she flicks sparkles up into the air; a ring on the ground shows where
##                         each comes down. Be under three before they land.
##   TREATS (Glutton, no tree near) she sniffs at your pouch: toss her three treats while she
##                         is close. Pouch empty: pick her a flower instead.
## A pony with no quirk gets a stable pick of FLOWER, SPARKLE or CREEP (kind_for), so every
## pony after the first catch (hunt.gd first_easy keeps the ring as the tutorial) has a game.
## Every scene ends on her own happy beat (CHEER_SECONDS) before the catch moment.
## Failing is part of a scene, never a reset to zero: the race waits for a rematch, a hider
## found too late is still found.

const PonyTraitsScript := preload("res://systems/pony_traits.gd")
const PonyDataScript := preload("res://systems/pony_data.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const InputDeviceScript := preload("res://systems/input_device.gd")
## Playtest tuning (F9): race speed, the seek range and the creep thresholds read through it;
## the consts below are the defaults.
const TuningScript := preload("res://systems/tuning.gd")
const CrittersScript := preload("res://encounters/critters.gd")

enum Kind { NONE, RACE, SEEK, BUCK, CREEP, TIPTOE, FLOWER, STARS, FRIENDS, SPARKLE, TREATS }

## Her scene is already playing when you come into view of it (she is FOUND doing it).
const START_RADIUS := 28.0
## The hider spots you and runs off giggling inside this.
const SEEK_SPOT_RADIUS := 12.0
## Her happy beat at the end of a scene, before the catch moment.
const CHEER_SECONDS := 1.3
## Past this with nothing done, the scene lets her go back to her day.
const DROP_RADIUS := 45.0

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
## The player's follow line (FRIENDS: a pony of yours to meet her); set by the Hunt.
var line: Node = null
## () -> Array of wild ponies (FRIENDS: somepony to introduce her to); set by the Hunt.
var others: Callable
## () -> int: treats in the pantry (TREATS); set by RanchTools. Unset reads as none.
var pantry: Callable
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
		&"night_owl":
			return Kind.STARS
		&"social":
			return Kind.FRIENDS
		&"sparkler":
			return Kind.SPARKLE
	# No quirk (or one without a scene of its own): a stable pick by her name, so the same
	# pony always plays the same game.
	var picks := [Kind.FLOWER, Kind.SPARKLE, Kind.CREEP]
	return int(picks[absi(hash(String(pony.name))) % picks.size()])


## Her scene HERE: a glutton with no tree near begs at your treat pouch instead.
func kind_here(pony: Node3D) -> int:
	var k := kind_for(pony)
	if k == Kind.BUCK and not _tree_near(pony):
		return Kind.TREATS
	return k


func _tree_near(pony: Node3D) -> bool:
	return world != null and world.has_method("tree_near") \
		and (world.call("tree_near", pony.global_position, BUCK_TREE_RADIUS) as Vector3) != Vector3.INF


## Does this pony get a scene (rather than the trust ring) here? Every pony does now; the
## ring is only the first catch's tutorial (hunt.gd first_easy).
func handles(pony: Node3D) -> bool:
	return kind_here(pony) != Kind.NONE


func state_of(pony: Node3D) -> Dictionary:
	var key := pony.get_instance_id()
	if not _state.has(key):
		_state[key] = {"node": pony, "kind": kind_here(pony), "age": 0.0, "phase": &"", "t": 0.0, "n": 0,
			"spot": Vector3.INF, "giggle": 0.0, "apples": [], "her_t": 0.0,
			"props": [], "stir": 0.0, "still": 0.0, "held": false, "said": {}}
	return _state[key]


static func _rare(pony: Node3D) -> bool:
	var data: PonyData = pony.get_data() if pony.has_method("get_data") else null
	return data != null and int(data.rarity) >= PonyDataScript.Rarity.RARE


## One tick of her scene. `dist` is flat metres to the player.
func tick(pony: Node3D, dist: float, delta: float) -> void:
	var st := state_of(pony)
	st["t"] = float(st["t"]) + delta
	if StringName(st["phase"]) == &"":
		if dist > START_RADIUS or float(_rest.get(pony.get_instance_id(), 0.0)) > _now():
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
		Kind.STARS:
			_tick_stars(pony, st, dist, delta)
		Kind.FRIENDS:
			_tick_friends(pony, st, dist, delta)
		Kind.SPARKLE:
			_tick_sparkle(pony, st, dist, delta)
		Kind.TREATS:
			_tick_treats(pony, st, dist, delta)
	# NEVER A SOFT-LOCK: a newer scene left unfinished this long lets her go back to her day
	# (with a word), and she will not start it again for a little while.
	if _state.has(pony.get_instance_id()) and int(st["kind"]) >= Kind.STARS:
		st["age"] = float(st["age"]) + delta
		if float(st["age"]) >= SCENE_GIVEUP:
			_say_once(st, &"bored", "She wandered off. Try again later.")
			_release(pony)
			_rest[pony.get_instance_id()] = _now() + REST_SECONDS


## Is a scene under way with her (the Hunt leaves her alone otherwise)?
func active(pony: Node3D) -> bool:
	var key := pony.get_instance_id()
	return _state.has(key) and StringName(_state[key]["phase"]) != &""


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
		Kind.STARS:
			_begin_stars(pony, st)
		Kind.FRIENDS:
			_begin_friends(pony, st)
		Kind.SPARKLE:
			_begin_sparkle(pony, st)
		Kind.TREATS:
			_begin_treats(pony, st)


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
	for turn: float in [0.0, 0.4, -0.4, 0.9, -0.9, 1.4, -1.4, 2.0, -2.0, 2.6, -2.6, PI]:
		var end: Vector3 = pony.global_position + away.rotated(Vector3.UP, turn) * RACE_DISTANCE
		if space == null:
			return end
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
			var a := apples[0] as Node3D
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


## The interact offer while the player stands at a glutton's tree.
func offer(key: String) -> String:
	var st := _buck_here()
	if not st.is_empty():
		return "%s Buck the tree" % key
	var f := _flower_offer()
	if not f.is_empty():
		return "%s %s" % [key, "Give her the flower" if f["give"] else "Pick the flower"]
	return ""


func work(fresh: bool) -> void:
	if not fresh:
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
	# No tree near (or no valley): she naps on the open grass where she is.
	var tree: Vector3 = world.call("tree_near", pony.global_position, BUCK_TREE_RADIUS) \
		if world != null and world.has_method("tree_near") else Vector3.INF
	if tree == Vector3.INF:
		var off: Vector3 = pony.global_position - player.global_position
		off.y = 0.0
		tree = pony.global_position + (off.normalized() if off.length_squared() > 0.01 else Vector3.FORWARD) * 1.3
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
	var zzz: Node3D = st.get("zzz") as Node3D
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
				_say_once(st, &"how", "Shh! Hold {sneak} to tiptoe.")
			if dist <= TIPTOE_HEAR:
				if speed > 0.3 and not sneaking:
					stir += TIPTOE_STIR_WALK * delta * (2.0 if speed > 4.0 else 1.0)
				var on_floor: bool = player.is_on_floor() if player is CharacterBody3D else true
				if not on_floor:
					stir += 1.5 * delta
			for tw: Variant in st["props"]:
				var twig := tw as Node3D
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
					# No tree that way: a patch of grass a dozen metres on, away from you.
					var away: Vector3 = here - player.global_position
					away.y = 0.0
					var grass := _ground(here + (away.normalized() if away.length_squared() > 0.01 else Vector3.FORWARD) * 12.0)
					next = grass if grass != Vector3.INF else here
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
		if not is_instance_valid(st["node"]):
			continue
		var forage := int(st["kind"]) == Kind.TREATS and StringName(st["phase"]) == &"treats_beg" \
			and bool(st.get("forage", false))
		if int(st["kind"]) != Kind.FLOWER and not forage:
			continue
		var pony: Node3D = st["node"]
		if StringName(st["phase"]) != &"flower_alone" and not forage:
			continue
		if bool(st["held"]):
			if _flat(player.global_position, pony.global_position) <= FLOWER_GIVE_REACH:
				return {"st": st, "give": true}
			continue
		for f: Variant in st["props"]:
			var fl := f as Node3D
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
	if int(st["kind"]) == Kind.TREATS:
		_treats_flower_given(pony, st)
		return
	# Given: it goes in front of her; she looks at it, then at you, and moves over.
	var carried: Node3D = st.get("carried") as Node3D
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
			# The keys named only when said, as bound right now (pad or keyboard).
			for action: StringName in [&"sneak", &"treat", &"interact"]:
				var tag := "{%s}" % action
				if text.contains(tag):
					text = text.replace(tag, InputDeviceScript.hint(action))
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


# --- the newer scenes' shared bits --------------------------------------------------------

## A newer scene (STARS and on) left unfinished this long lets her go back to her day.
const SCENE_GIVEUP := 150.0
## And then she will not start it again for this long.
const REST_SECONDS := 20.0
var _rest := {}


## The 3D world the props go in (the Hunt above is a plain Node).
func _host() -> Node3D:
	var n := get_parent()
	while n != null and not (n is Node3D):
		n = n.get_parent()
	return n as Node3D if n != null else (get_tree().current_scene as Node3D)


func _sparks(at: Vector3, n: int, reach: float, seed_ := 5) -> void:
	var host := _host() if is_inside_tree() else null
	if host != null:
		CrittersScript.sparks(host, at, n, reach, seed_)


static func _now() -> float:
	return float(Time.get_ticks_msec()) / 1000.0


## A row of little stars over her head that light up one by one: her progress, drawn, not
## written (owner: no floating text).
func _progress_row(pony: Node3D, st: Dictionary, n: int) -> void:
	var row := Node3D.new()
	row.name = "StarRow"
	pony.add_child(row)
	row.position = Vector3(0, 2.15, 0)
	var tex := _star_texture()
	for i in n:
		var s := Sprite3D.new()
		s.texture = tex
		s.pixel_size = 0.0075
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.shaded = false
		s.no_depth_test = true
		s.render_priority = 2
		s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
		s.modulate = Color(0.35, 0.38, 0.5, 0.75)
		s.position = Vector3((float(i) - float(n - 1) * 0.5) * 0.42, 0, 0)
		row.add_child(s)
	st["props"].append(row)
	st["row"] = row


func _light_progress(st: Dictionary, i: int) -> void:
	var row: Node3D = st.get("row") as Node3D
	if row == null or not is_instance_valid(row) or i < 0 or i >= row.get_child_count():
		return
	var s := row.get_child(i) as Sprite3D
	s.modulate = Color(1.0, 0.9, 0.4, 1.0)
	s.scale = Vector3.ONE * 0.4
	s.create_tween().tween_property(s, "scale", Vector3.ONE * 1.25, 0.35) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static var _star_tex: Texture2D = null


## A fat five-pointed star with a dark rim, like the Zs.
static func _star_texture() -> Texture2D:
	if _star_tex != null:
		return _star_tex
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := Vector2(n * 0.5, n * 0.53)
	for pass_i in 2:
		var outer := 30.0 if pass_i == 0 else 24.0
		var inner := 15.0 if pass_i == 0 else 11.0
		var col := Color(0.25, 0.2, 0.08) if pass_i == 0 else Color(1, 1, 1)
		var poly := PackedVector2Array()
		for k in 10:
			var a := -PI * 0.5 + PI * float(k) / 5.0
			var r := outer if k % 2 == 0 else inner
			poly.append(c + Vector2(cos(a), sin(a)) * r)
		for y in n:
			for x in n:
				if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), poly):
					img.set_pixel(x, y, col)
	_star_tex = ImageTexture.create_from_image(img)
	return _star_tex


func _get_camera() -> Camera3D:
	return get_viewport().get_camera_3d() if is_inside_tree() else null


## A glowing mote: an unshaded bright ball with a trail of fading quads behind it.
func _glow_mote(color: Color, radius: float, trail: float) -> Node3D:
	var root := Node3D.new()
	var head := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = 10
	sm.rings = 6
	head.mesh = sm
	var hm := StandardMaterial3D.new()
	hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hm.albedo_color = color
	head.material_override = hm
	head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(head)
	var p := CPUParticles3D.new()
	p.name = "Trail"
	p.local_coords = false
	p.amount = 48
	p.lifetime = 0.55
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 0.0
	p.initial_velocity_max = 0.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 1.0
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	var q := QuadMesh.new()
	q.size = Vector2(trail, trail)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.albedo_color = color
	qm.albedo_texture = _star_texture() if trail < 1.0 else null
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if trail < 1.0 else BaseMaterial3D.TRANSPARENCY_DISABLED
	q.material = qm
	p.mesh = q
	root.add_child(p)
	p.emitting = true
	return root


# --- STARS (Night Owl) ----------------------------------------------------------------------
# By day she dozes in the grass: come back at dusk. After dark she lies looking up. Sit
# beside her and keep still; shooting stars cross the sky, and she gasps at each one (a
# star lights over her head). Three and she is yours. Moving breaks the moment, never the
# count: sit again and the stars come again.

const STARS_BESIDE := 2.6
const STARS_SETTLE := 1.2
const STARS_NEED := 3
const STARS_GASP_AFTER := 0.7
## Seconds between shooting stars (tuning enc.star_every).
const STARS_EVERY := 3.0


func _is_dark() -> bool:
	return PonyTraitsScript.night or PonyTraitsScript.dusk


func _begin_stars(pony: Node3D, st: Dictionary) -> void:
	pony.call("dash_to", pony.global_position, 1.0)
	pony.set(&"scene_hold", true)
	var zzz := _zzz()
	pony.add_child(zzz)
	zzz.position = Vector3(0, 1.3, 0.3)
	st["props"].append(zzz)
	st["zzz"] = zzz
	if _is_dark():
		_stars_lie(pony, st)
	else:
		st["phase"] = &"stars_doze"
		pony.set(&"scene_pose", &"sleep")


func _stars_lie(pony: Node3D, st: Dictionary) -> void:
	st["phase"] = &"stars_wait"
	st["still"] = 0.0
	pony.set(&"scene_pose", &"lie")
	# Looking out, away from whoever comes, up at the sky.
	pony.call("face", pony.global_position - player.global_position)
	var zzz: Node3D = st.get("zzz") as Node3D
	if zzz != null and is_instance_valid(zzz):
		zzz.visible = false


func _tick_stars(pony: Node3D, st: Dictionary, dist: float, delta: float) -> void:
	var phase := StringName(st["phase"])
	var speed := _player_speed()
	match phase:
		&"stars_doze":
			st["age"] = 0.0
			if dist <= 12.0:
				_say_once(st, &"day", "A night owl. Come back at dusk.")
			if _is_dark():
				_stars_lie(pony, st)
		&"stars_wait":
			if not _is_dark():
				st["phase"] = &"stars_doze"
				pony.set(&"scene_pose", &"sleep")
				var zzz: Node3D = st.get("zzz") as Node3D
				if zzz != null and is_instance_valid(zzz):
					zzz.visible = true
				return
			if dist <= 10.0:
				_say_once(st, &"how", "Stargazing. Sit beside her, keep still.")
			if dist <= STARS_BESIDE and speed < 0.3:
				st["still"] = float(st["still"]) + delta
			else:
				st["still"] = 0.0
			if float(st["still"]) >= STARS_SETTLE:
				st["phase"] = &"stars_watch"
				st["t"] = 0.0
				st["giggle"] = 1.2
				st["gasp"] = -1.0
				if st.get("row") == null:
					_progress_row(pony, st, _stars_need(pony))
				_scene_sound(&"chirps", -10.0, 0.8)
		&"stars_watch":
			if speed > 0.3 or dist > STARS_BESIDE + 0.6:
				# The moment is broken; the stars she has seen stay seen.
				st["phase"] = &"stars_wait"
				st["still"] = 0.0
				pony.call("play_action", &"look")
				_say_once(st, &"moved", "Shh. Sit still, the stars come back.")
				return
			if float(st["gasp"]) >= 0.0:
				st["gasp"] = float(st["gasp"]) - delta
				if float(st["gasp"]) < 0.0:
					# Her gasp: a jolt of delight and the next little star lights.
					_light_progress(st, int(st["n"]))
					st["n"] = int(st["n"]) + 1
					pony.call("play_action", &"startle")
					_scene_sound(&"okay_sparkle", -5.0, 1.0 + 0.08 * float(st["n"]))
					if int(st["n"]) >= _stars_need(pony):
						pony.set(&"scene_pose", &"")
						pony.call("face", player.global_position - pony.global_position)
						pony.call("play_action", &"hop")
						_sound(&"sparkle", pony.global_position)
						_won(pony)
				return
			st["giggle"] = float(st["giggle"]) - delta
			if float(st["giggle"]) <= 0.0:
				st["giggle"] = TuningScript.f(&"enc.star_every") + randf() * 0.8
				_shooting_star()
				st["gasp"] = STARS_GASP_AFTER


func _stars_need(pony: Node3D) -> int:
	return STARS_NEED + (1 if _rare(pony) else 0)


## A shooting star across the camera's sky: from upper left to right, high in view.
func _shooting_star() -> void:
	_scene_sound(&"whoosh_by", -14.0, 1.7)
	var cam := _get_camera()
	if cam == null:
		return
	var b := cam.global_transform.basis
	var fwd := -b.z
	var right := b.x
	var up := b.y
	const D := 60.0
	var side := 1.0 if randf() < 0.5 else -1.0
	var from := cam.global_position + fwd * D + up * D * randf_range(0.26, 0.34) - right * side * D * randf_range(0.35, 0.5)
	var to := from + right * side * D * randf_range(0.55, 0.75) - up * D * randf_range(0.1, 0.18)
	var star := _glow_mote(Color(1.0, 0.97, 0.82), 0.55, 1.3)
	star.name = "ShootingStar"
	get_parent().add_child(star)
	star.global_position = from
	var tw := star.create_tween()
	tw.tween_property(star, "global_position", to, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		var head := star.get_child(0) as Node3D
		if head != null:
			head.visible = false
		var tr := star.get_node_or_null(^"Trail") as CPUParticles3D
		if tr != null:
			tr.emitting = false)
	tw.tween_interval(0.7)
	tw.tween_callback(star.queue_free)


# --- FRIENDS (Social) -----------------------------------------------------------------------
# She will not come alone. Walk up with a pony of yours near (one in your follow line) and
# the two touch noses: she joins. Alone, she says so; come alone twice (or hang about) and
# she tags along after you instead: walk her to any other pony, and they touch noses.

const FRIENDS_NOTICE := 9.0
const FRIENDS_WITH_YOU := 10.0
const FRIENDS_MEET := 4.0
const FRIENDS_TRIES := 2
const FRIENDS_NEAR_SECONDS := 6.0
const FRIENDS_TAG_SECONDS := 100.0


func _begin_friends(pony: Node3D, st: Dictionary) -> void:
	st["phase"] = &"friends_wait"
	st["near"] = false
	st["near_t"] = 0.0
	pony.call("dash_to", pony.global_position, 1.0)
	pony.set(&"scene_hold", true)
	pony.set(&"scene_pose", &"look")


## A pony of yours near the player (FRIENDS_WITH_YOU), or null.
func _your_pony_near() -> Node3D:
	if line == null or not is_instance_valid(line) or not line.has_method("bodies"):
		return null
	for b: Node3D in line.call("bodies"):
		if b != null and is_instance_valid(b) and _flat(b.global_position, player.global_position) <= FRIENDS_WITH_YOU:
			return b
	return null


## Any other pony within `reach` of her (yours or wild), or null.
func _pony_near(pony: Node3D, reach: float) -> Node3D:
	var pool: Array = []
	if others.is_valid():
		pool.append_array(others.call())
	if line != null and is_instance_valid(line) and line.has_method("bodies"):
		pool.append_array(line.call("bodies"))
	var best: Node3D = null
	var best_d := reach
	for p: Variant in pool:
		var o := p as Node3D
		if o == null or o == pony or not is_instance_valid(o) or not o.visible:
			continue
		var d := _flat(o.global_position, pony.global_position)
		if d <= best_d:
			best_d = d
			best = o
	return best


func _tick_friends(pony: Node3D, st: Dictionary, dist: float, delta: float) -> void:
	var phase := StringName(st["phase"])
	match phase:
		&"friends_wait":
			var near := dist <= FRIENDS_NOTICE
			if near and not bool(st["near"]):
				var friend := _your_pony_near()
				if friend != null:
					_friends_meet(pony, st, friend)
					return
				st["n"] = int(st["n"]) + 1
				pony.call("face", player.global_position - pony.global_position)
				pony.call("play_action", &"sad")
				_say_once(st, &"how", "She wants to meet your friends. Bring a pony along.")
			st["near"] = near
			if near:
				var friend := _your_pony_near()
				if friend != null:
					_friends_meet(pony, st, friend)
					return
				st["near_t"] = float(st["near_t"]) + delta
			if int(st["n"]) >= FRIENDS_TRIES or float(st["near_t"]) >= FRIENDS_NEAR_SECONDS:
				# Fine: you will do. She tags along to find a pony herself.
				st["phase"] = &"friends_tag"
				st["t"] = 0.0
				pony.set(&"scene_pose", &"")
				pony.call("face", player.global_position - pony.global_position)
				pony.call("play_action", &"hop")
				_sound(&"ui_confirm", pony.global_position)
				_say_once(st, &"tag", "She tags along. Walk her to a pony.")
		&"friends_tag":
			var friend := _pony_near(pony, FRIENDS_MEET)
			if friend != null:
				_friends_meet(pony, st, friend)
				return
			if float(st["t"]) >= FRIENDS_TAG_SECONDS:
				_say_once(st, &"bored", "She's tired. Back she goes.")
				_release(pony)
				_rest[pony.get_instance_id()] = _now() + REST_SECONDS
				return
			# At your side, a couple of metres back.
			if dist > 3.0:
				var back: Vector3 = pony.global_position - player.global_position
				back.y = 0.0
				var spot := player.global_position + back.normalized() * 2.2
				pony.set(&"scene_hold", false)
				var pace := clampf(_player_speed() * 1.1 + (dist - 3.0) * 0.6, 2.5, 10.0)
				pony.call("dash_to", spot, pace)
			elif bool(pony.call("is_dashing")):
				pony.call("dash_to", pony.global_position, 1.0)
				pony.set(&"scene_hold", true)
		&"friends_meet":
			var friend: Node3D = st.get("friend") as Node3D
			var t := float(st["t"])
			if friend == null or not is_instance_valid(friend):
				_won(pony)
				return
			if t < 2.0 and _flat(pony.global_position, friend.global_position) > 1.4:
				if not bool(pony.call("is_dashing")):
					pony.set(&"scene_hold", false)
					var to := friend.global_position + (pony.global_position - friend.global_position).normalized() * 1.15
					pony.call("dash_to", to, 3.0)
				return
			if not bool(st.get("touched", false)):
				# Nose to nose: a little nuzzle, and both of them light up.
				st["touched"] = true
				st["t"] = 0.0
				pony.call("dash_to", pony.global_position, 1.0)
				pony.set(&"scene_hold", true)
				pony.call("face", friend.global_position - pony.global_position)
				if friend.has_method("face"):
					friend.call("face", pony.global_position - friend.global_position)
				pony.call("play_action", &"nod")
				if friend.has_method("play_action"):
					friend.call("play_action", &"nod")
				_scene_sound(&"chirps", -6.0)
				_sound(&"sparkle", pony.global_position.lerp(friend.global_position, 0.5))
				if is_inside_tree():
					_sparks(pony.global_position.lerp(friend.global_position, 0.5) + Vector3(0, 1.3, 0), 10, 0.9)
				return
			if t >= 1.1:
				pony.call("face", player.global_position - pony.global_position)
				pony.call("play_action", &"hop")
				_scene_sound(&"okay_sparkle", -4.0)
				_won(pony)


func _friends_meet(pony: Node3D, st: Dictionary, friend: Node3D) -> void:
	st["phase"] = &"friends_meet"
	st["t"] = 0.0
	st["friend"] = friend
	st["touched"] = false
	pony.set(&"scene_pose", &"")
	pony.call("play_action", &"hop")


# --- SPARKLE (Sparkler) ---------------------------------------------------------------------
# She flicks sparkles up into the air, delighted with herself. Each one arcs over and comes
# down where a ring glows on the grass: be under it before it lands. Three caught and she is
# delighted with you too. A miss is only a miss: she flicks another.

const SPARKLE_NOTICE := 11.0
const SPARKLE_NEED := 3
const SPARKLE_CATCH := 1.4
const SPARKLE_HEIGHT := 5.5
const SPARKLE_GAP := 1.3
const SPARKLE_FLICKS := 12
## Seconds a sparkle is in the air (tuning enc.sparkle_fall).
const SPARKLE_FALL := 3.0


func _begin_sparkle(pony: Node3D, st: Dictionary) -> void:
	st["phase"] = &"sparkle_pose"
	st["giggle"] = 0.6
	pony.call("dash_to", pony.global_position, 1.0)
	pony.set(&"scene_hold", true)
	pony.set(&"scene_pose", &"look")


func _tick_sparkle(pony: Node3D, st: Dictionary, dist: float, delta: float) -> void:
	var phase := StringName(st["phase"])
	match phase:
		&"sparkle_pose":
			# Admiring her own sparkles: a little burst now and then, to be found by.
			st["giggle"] = float(st["giggle"]) - delta
			if float(st["giggle"]) <= 0.0:
				st["giggle"] = 2.4
				pony.call("play_action", &"rear")
				if is_inside_tree():
					_sparks(pony.global_position + Vector3(0, 1.9, 0), 8, 0.8, randi())
				_sound(&"sparkle", pony.global_position)
			if dist <= SPARKLE_NOTICE:
				st["phase"] = &"sparkle_play"
				st["giggle"] = 0.9
				pony.call("face", player.global_position - pony.global_position)
				pony.call("play_action", &"laugh")
				if st.get("row") == null:
					_progress_row(pony, st, _sparkle_need(pony))
				_say_once(st, &"how", "Catch her sparkles! Stand under them.")
		&"sparkle_play":
			var mote: Dictionary = st.get("mote", {})
			if mote.is_empty():
				if dist > SPARKLE_NOTICE + 4.0:
					st["phase"] = &"sparkle_pose"
					return
				st["giggle"] = float(st["giggle"]) - delta
				if float(st["giggle"]) <= 0.0:
					if int(st.get("flicks", 0)) >= SPARKLE_FLICKS:
						_say_once(st, &"bored", "She's bored. Try again later.")
						_release(pony)
						_rest[pony.get_instance_id()] = _now() + REST_SECONDS
						return
					st["flicks"] = int(st.get("flicks", 0)) + 1
					_flick(pony, st)
				return
			mote["t"] = float(mote["t"]) + delta
			var u := clampf(float(mote["t"]) / float(mote["dur"]), 0.0, 1.0)
			var from: Vector3 = mote["from"]
			var to: Vector3 = mote["to"]
			var at := from.lerp(to, u) + Vector3(0, 4.0 * SPARKLE_HEIGHT * u * (1.0 - u), 0)
			var node: Node3D = mote["node"] as Node3D
			if node != null and is_instance_valid(node):
				node.global_position = at
			var ring: Node3D = mote["ring"] as Node3D
			if ring != null and is_instance_valid(ring):
				# The ring tightens as it comes down: a clock you can read without words.
				var k := lerpf(1.6, 0.8, u)
				ring.scale = Vector3(k, 1.0, k)
			var under := _flat(player.global_position, to) <= SPARKLE_CATCH
			if u >= 0.6 and under:
				_light_progress(st, int(st["n"]))
				st["n"] = int(st["n"]) + 1
				_mote_end(st, true)
				_sound(&"sparkle", player.global_position)
				_scene_sound(&"okay_sparkle", -6.0, 1.0 + 0.1 * float(st["n"]))
				pony.call("face", player.global_position - pony.global_position)
				if int(st["n"]) >= _sparkle_need(pony):
					pony.call("play_action", &"laugh")
					_won(pony)
					return
				pony.call("play_action", &"hop")
				st["giggle"] = SPARKLE_GAP
			elif u >= 1.0:
				_mote_end(st, false)
				_scene_sound(&"pop_up", -12.0, 0.8)
				_say_once(st, &"miss", "Missed! Get under the next one.")
				st["giggle"] = SPARKLE_GAP


func _sparkle_need(pony: Node3D) -> int:
	return SPARKLE_NEED + (1 if _rare(pony) else 0)


## A flick of her head and a sparkle goes up; a ring on the grass shows where it comes down:
## a few metres from the player, on open ground, never right where she already stands.
func _flick(pony: Node3D, st: Dictionary) -> void:
	pony.call("face", player.global_position - pony.global_position)
	pony.call("play_action", &"rear")
	_sound(&"sparkle", pony.global_position)
	var head := pony.global_position + Vector3(0, 1.9, 0)
	if is_inside_tree():
		_sparks(head, 8, 0.7, randi())
	var land := Vector3.INF
	var base := randf() * TAU
	for i in 10:
		var ang := base + TAU * float(i) / 10.0
		var r := randf_range(3.0, 5.5)
		var p := player.global_position + Vector3(cos(ang), 0, sin(ang)) * r
		if _flat(p, pony.global_position) < 2.0:
			continue
		var g := _ground(p)
		if g == Vector3.INF or absf(g.y - player.global_position.y) > 1.5:
			continue
		if _blocked(player.global_position + Vector3(0, 0.6, 0), g + Vector3(0, 0.6, 0), [player.get_rid()] if player is CollisionObject3D else []):
			continue
		land = g
		break
	if land == Vector3.INF:
		land = player.global_position + Vector3(2.5, 0, 0)
	var dur := TuningScript.f(&"enc.sparkle_fall")
	var node := _glow_mote(Color(1.0, 0.86, 0.35) if int(st.get("flicks", 0)) % 2 == 0 else Color(0.5, 0.82, 1.0), 0.16, 0.32)
	node.name = "Sparkle"
	var ring := _land_ring(land)
	if is_inside_tree():
		get_parent().add_child(node)
		node.global_position = head
	st["mote"] = {"node": node, "ring": ring, "from": head, "to": land + Vector3(0, 0.5, 0), "t": 0.0, "dur": dur}


func _mote_end(st: Dictionary, caught: bool) -> void:
	var mote: Dictionary = st.get("mote", {})
	st["mote"] = {}
	if mote.is_empty():
		return
	var node: Node3D = mote["node"] as Node3D
	var ring: Node3D = mote["ring"] as Node3D
	if is_inside_tree() and node != null and is_instance_valid(node):
		_sparks(node.global_position + (Vector3(0, 1.0, 0) if caught else Vector3.ZERO),
			10 if caught else 5, 0.9 if caught else 0.4, randi())
	for n: Variant in [node, ring]:
		if n != null and is_instance_valid(n):
			(n as Node).queue_free()


## Where the sparkle comes down: a soft gold ring on the grass.
func _land_ring(at: Vector3) -> Node3D:
	var root := Node3D.new()
	root.name = "SparkleRing"
	var tm := TorusMesh.new()
	tm.inner_radius = 0.62
	tm.outer_radius = 0.78
	tm.rings = 24
	tm.ring_segments = 6
	var mi := MeshInstance3D.new()
	mi.mesh = tm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.85, 0.35)
	mi.material_override = m
	mi.scale = Vector3(1, 0.25, 1)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	if is_inside_tree():
		get_parent().add_child(root)
		root.global_position = at + Vector3(0, 0.06, 0)
	return root


# --- TREATS (Glutton, no tree near) ---------------------------------------------------------
# No apples here, so she comes sniffing at your treat pouch. Toss her a treat while she is
# close: she catches it and munches; three and she is yours. Outrun her and she sulks and
# starts counting again. Pouch empty: a flower glints nearby; pick it and give it to her.

const TREATS_NEED := 3
const TREATS_LOST := 12.0
const TREATS_EAT := 0.9
## A toss reaches her inside this (tuning enc.treat_reach).
const TREAT_REACH := 5.0


func _begin_treats(pony: Node3D, st: Dictionary) -> void:
	st["phase"] = &"treats_beg"
	st["eat"] = 0.0
	pony.set(&"scene_pose", &"look")
	if _pantry_count() <= 0:
		_treats_forage(pony, st)


func _pantry_count() -> int:
	return int(pantry.call()) if pantry.is_valid() else 0


func _treats_forage(pony: Node3D, st: Dictionary) -> void:
	if bool(st.get("forage", false)):
		return
	st["forage"] = true
	_flower_patch(pony, st)


func _tick_treats(pony: Node3D, st: Dictionary, dist: float, delta: float) -> void:
	if StringName(st["phase"]) != &"treats_beg":
		return
	if dist <= 9.0:
		if bool(st.get("forage", false)):
			_say_once(st, &"forage", "Pouch empty! Pick her a flower.")
		else:
			_say_once(st, &"how", "She sniffs your pouch. Toss a treat ({treat}).")
	if float(st["eat"]) > 0.0:
		st["eat"] = float(st["eat"]) - delta
		if float(st["eat"]) <= 0.0:
			pony.set(&"scene_pose", &"look")
			if int(st["n"]) >= _treats_need(pony):
				pony.set(&"scene_pose", &"")
				pony.call("face", player.global_position - pony.global_position)
				pony.call("play_action", &"hop")
				_scene_sound(&"okay_sparkle", -4.0)
				_won(pony)
		return
	if dist > TREATS_LOST and int(st["n"]) > 0:
		# Outrun: she sulks, and the count starts again.
		st["n"] = 0
		_unlight_progress(st)
		pony.call("play_action", &"sad")
		_say_once(st, &"lost", "Too far! Treats in a row, close by.")
	# Trotting after you, nose at your pouch, a couple of metres off.
	if dist > 3.2 and dist <= TREATS_LOST + 6.0:
		var back: Vector3 = pony.global_position - player.global_position
		back.y = 0.0
		pony.set(&"scene_hold", false)
		pony.call("dash_to", player.global_position + back.normalized() * 1.9, clampf(_player_speed() * 0.95, 2.6, 6.5))
	elif dist <= 3.2 and bool(pony.call("is_dashing")):
		pony.call("dash_to", pony.global_position, 1.0)
		pony.set(&"scene_hold", true)
		pony.call("face", player.global_position - pony.global_position)


func _treats_need(pony: Node3D) -> int:
	return TREATS_NEED + (1 if _rare(pony) else 0)


func _unlight_progress(st: Dictionary) -> void:
	var row: Node3D = st.get("row") as Node3D
	if row == null or not is_instance_valid(row):
		return
	for c in row.get_children():
		(c as Sprite3D).modulate = Color(0.35, 0.38, 0.5, 0.75)
		(c as Node3D).scale = Vector3.ONE


## The begging glutton the player can toss to right now, or null (RanchTools.toss_treat asks).
func treat_target() -> Node3D:
	if player == null:
		return null
	for key in _state:
		var st: Dictionary = _state[key]
		if int(st["kind"]) != Kind.TREATS or StringName(st["phase"]) != &"treats_beg":
			continue
		var pony: Node3D = st["node"]
		if is_instance_valid(pony) and _flat(pony.global_position, player.global_position) <= TuningScript.f(&"enc.treat_reach"):
			return pony
	return null


## A treat reached her (RanchTools flew it to her mouth): she munches; a step done.
func fed(pony: Node3D) -> void:
	var st := state_of(pony)
	if int(st["kind"]) != Kind.TREATS or StringName(st["phase"]) != &"treats_beg":
		return
	if st.get("row") == null:
		_progress_row(pony, st, _treats_need(pony))
	_light_progress(st, int(st["n"]))
	st["n"] = int(st["n"]) + 1
	st["eat"] = TREATS_EAT
	pony.call("dash_to", pony.global_position, 1.0)
	pony.set(&"scene_hold", true)
	pony.set(&"scene_pose", &"graze")
	_sound(&"scoop_pop", pony.global_position)


## Pressed the treat key with nothing in the pantry, a begging glutton by: flowers instead.
func pouch_empty(pony: Node3D) -> void:
	var st := state_of(pony)
	_treats_forage(pony, st)
	_say_once(st, &"forage", "Pouch empty! Pick her a flower.")


func _treats_flower_given(pony: Node3D, st: Dictionary) -> void:
	var carried: Node3D = st.get("carried") as Node3D
	if carried != null and is_instance_valid(carried):
		carried.queue_free()
	st["held"] = false
	st["n"] = _treats_need(pony)
	st["eat"] = TREATS_EAT * 1.5
	pony.call("face", player.global_position - pony.global_position)
	pony.set(&"scene_hold", true)
	pony.set(&"scene_pose", &"graze")
	_sound(&"scoop_pop", pony.global_position)
	_scene_sound(&"chirps", -6.0)
