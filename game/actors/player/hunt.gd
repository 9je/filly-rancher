class_name Hunt
extends Node
## WIN HER OVER: the live half of the trust catch (the rule is game/systems/trust_rules.gd).
## Built by game/world/ranch.gd, which hands it the player, the beam, the follow line and a
## way to list the wild ponies.
##
## EVERY TICK, for each wild pony within TrustRules.ENGAGE_RADIUS:
##   - she is ENGAGED: her bolt-on-sight reaction is handed to the trust rules (Pony.trust_engaged);
##   - one TrustRules.step(): her trust fills, drains, or her alarm rises; a spook makes her
##     bolt (Pony.bolt_from) and costs her trust;
##   - a show-off runs her race (_tick_race);
## and the ring is drawn round the one the player is working on (the most trusting, then the
## nearest). Full trust and room in the line: she is won over (_win).
##
## NOTHING HERE RUNS UNDER A MENU, IN A TALK OR IN THE PALACE (Player.hop_blocked is the
## ranch's one flag for all three): the ring hides and nopony's trust moves.

const TrustRulesScript := preload("res://systems/trust_rules.gd")
const PonyTraitsScript := preload("res://systems/pony_traits.gd")
const PonyDataScript := preload("res://systems/pony_data.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const TrustRingScript := preload("res://actors/player/trust_ring.gd")
const EncountersScript := preload("res://actors/player/encounters.gd")
const RematchScript := preload("res://world/rematch.gd")
## (pony) -> void: one of yours, out for another go, has had it.
var again_won: Callable
const CanonScenesScript := preload("res://actors/player/canon_scenes.gd")
const CatchMarkScript := preload("res://actors/player/catch_mark.gd")

signal won_over(pony: Node3D, instance: PonyInstance)
signal spooked(pony: Node3D)

var player: Node3D
var beam: Node3D
var line: FollowerLine
## () -> Array of wild pony nodes to consider.
var ponies: Callable
## (text: String) -> void, for the one line said when the follow line is full.
var say: Callable
## True while the player has caught nopony yet (set by the ranch).
var first_easy: Callable
## Tests and probes: drive the rules without a player's Input (see ctx_override).
var enabled := true

## THE SHOW-OFF'S RACE.
const RACE_START_RADIUS := 6.0
const RACE_CALM_SECONDS := 1.0
const RACE_DISTANCE := 17.0
const RACE_SPEED := 6.2
const RACE_WINDUP := 0.75
const RACE_COOLDOWN := 2.5

var ring: TrustRing
## The hearts over everypony who can come home with you (actors/player/catch_mark.gd).
var marks: CatchMarkScript
## The personality scenes (docs/ENCOUNTERS.md); ponies they handle skip the trust rules.
var encounters: Encounters
## The canon ponies' staged scenes (actors/player/canon_scenes.gd): walk up, her scene plays.
var canon: CanonScenesScript
var _state: Dictionary = {}
var _focus: Node3D = null
var _was_on_floor := true
var _time := 0.0
## Who you have been told that about, with your line full, till there is room; and when last (ms). Once for each you walk up
## to and never twice in half a minute: it stood on the screen most of an evening (owner's notes, 2026-12-25).
var _full_for := {}
var _full_at := -FULL_REST_MS
const FULL_REST_MS := 30000


func _say_full(pony: Node3D, asked := false) -> void:
	if asked and say.is_valid():
		say.call("Your line is full. Pen them first.")
		return
	if not say.is_valid() or _full_for.has(pony.get_instance_id()):
		return
	var now := Time.get_ticks_msec()
	if now - _full_at < FULL_REST_MS:
		return
	_full_for[pony.get_instance_id()] = true
	_full_at = now
	say.call("Your line is full. Pen them first.")


func _ready() -> void:
	ring = TrustRingScript.new()
	add_child(ring)
	marks = CatchMarkScript.new()
	marks.name = "Hearts"
	add_child(marks)
	encounters = EncountersScript.new()
	encounters.name = "Encounters"
	add_child(encounters)
	encounters.win = _scene_won
	canon = CanonScenesScript.new()
	canon.name = "CanonScenes"
	add_child(canon)
	canon.win = _scene_won


## Her running record: {trust, alarm, wary, race, ...}. Public for the probes and the tests.
func state_of(pony: Node3D) -> Dictionary:
	var key := pony.get_instance_id()
	if not _state.has(key):
		_state[key] = {"trust": 0.0, "alarm": 0.0, "wary": 0.0, "race": 0, "race_t": 0.0,
			"her_time": 0.0, "finish": Vector3.INF, "calm_t": 0.0, "race_cd": 0.0, "node": pony}
	return _state[key]


func trust_of(pony: Node3D) -> float:
	return float(state_of(pony)["trust"])


func focus() -> Node3D:
	return _focus if _focus != null and is_instance_valid(_focus) else null


static func temper_of(pony: Node3D) -> int:
	var data: PonyData = pony.get_data() if pony.has_method("get_data") else null
	var personality: int = int(data.personality) if data != null else PonyDataScript.Personality.BOLD
	return TrustRulesScript.temper_for(StringName(str(pony.get("quirk"))), personality)


static func rarity_of(pony: Node3D) -> int:
	var data: PonyData = pony.get_data() if pony.has_method("get_data") else null
	if data == null or (pony.has_method("is_stock") and pony.is_stock()):
		return 0
	return int(data.rarity)


static func is_dark() -> bool:
	return PonyTraitsScript.night or PonyTraitsScript.dusk


func _physics_process(delta: float) -> void:
	_time += delta
	if not enabled or player == null or not is_instance_valid(player) or not ponies.is_valid():
		ring.hide_ring()
		marks.hide_all()
		return
	if bool(player.get(&"hop_blocked")) or (canon != null and canon.busy):
		ring.hide_ring()
		marks.hide_all()
		return
	if Cinematic.is_playing():
		marks.hide_all()
	else:
		marks.follow(player, winnable, delta)
	var on_floor: bool = player.is_on_floor() if player is CharacterBody3D else true
	var vel: Vector3 = player.get(&"velocity") if player is CharacterBody3D else Vector3.ZERO
	var hopped := _was_on_floor and not on_floor and vel.y > 1.5
	_was_on_floor = on_floor
	var base := {
		"speed": Vector2(vel.x, vel.z).length(),
		"airborne": not on_floor and absf(vel.y) > 1.0,
		"hopped": hopped,
		"sneaking": bool(player.call("is_sneaking")) if player.has_method("is_sneaking") else false,
		"dark": is_dark(),
		"followers": line.count() if line != null else 0,
	}
	tick(base, delta)


## How close you come to one of your own who is out before she falls in behind you.
const HOME_REACH := 4.0


## One tick for every pony in range, given the player's half of the context (`base`).
## Public so a test can drive it with a made-up player.
func tick(base: Dictionary, delta: float) -> void:
	var seen := {}
	var best: Node3D = null
	var best_score := -INF
	for p in ponies.call():
		var pony := Alive.or_null(p) as Node3D
		if pony == null or not _huntable(pony):
			continue
		var to: Vector3 = pony.global_position - player.global_position
		to.y = 0.0
		var dist := to.length()
		var st := state_of(pony)
		seen[pony.get_instance_id()] = true
		# PUT AWAY, SHE IS NOT HERE (2026-12-26): asleep behind a shut fence, or out in a story while this body waits. Her
		# game began all the same, for whoever stood where she would have been, and there was nopony in it.
		if pony.process_mode == Node.PROCESS_MODE_DISABLED:
			if encounters != null and not encounters.under_way(pony):
				encounters.put_away_waving(pony)
			continue
		# ALREADY YOURS (owner, 2026-12-24: "having to do cmc games again when they hop the fence is
		# annoying"): one who hopped her pen's fence comes along as soon as you reach her.
		if pony.has_meta(&"escaped"):
			if dist < HOME_REACH:
				if bool(beam.call("has_follow_room")):
					_win(pony)
				else:
					_say_full(pony)
			continue
		# ONE OF YOURS, OUT FOR ANOTHER GO (world/rematch.gd): asked, never by herself, and she takes no room in your line.
		if encounters != null and pony.has_meta(RematchScript.AGAIN):
			if pony.has_meta(RematchScript.HAD):
				continue
			encounters.player = player
			encounters.stands_by(pony, dist, true, false)
			if encounters.under_way(pony) or pony.has_meta(EncountersScript.FIRST_TURN):
				encounters.tick(pony, dist, get_physics_process_delta_time() if delta <= 0.0 else delta)
			continue
		if encounters != null:
			encounters.player = player
			var staged := canon != null and canon.handles(pony)
			if not staged or not canon.held(pony):
				encounters.stands_by(pony, dist, beam == null or bool(beam.call("has_follow_room")), staged)
		# A CANON PONY'S STAGED SCENE (actors/player/canon_scenes.gd).
		if canon != null and canon.handles(pony):
			canon.player = player
			# Nor does her scene cut into another's game (Applejack's, a second into Berry Punch's:
			# days_film.gd, 2026-12-22).
			if encounters != null:
				encounters.player = player
				if encounters.resting(pony, dist):
					continue
				if dist < 14.0 and not encounters.live_others(pony).is_empty() and not encounters._may_begin(pony, dist, get_physics_process_delta_time() if delta <= 0.0 else delta):
					continue
			canon.tick(pony, dist)
			continue
		# HER OWN SCENE, NOT THE RING (docs/ENCOUNTERS.md).
		var first := first_easy.is_valid() and bool(first_easy.call())
		# Every character has her own game (owner 2026-12-18): no tutorial ring in front of it.
		if encounters != null and (encounters.has_char_game(pony) or not (first and not encounters.active(pony))) \
				and encounters.handles(pony):
			encounters.player = player
			# (One who has only waved so far counts as not started: Caramel's game was played and won
			# with the line full, and the win thrown away. days_film.gd, 2026-12-22.)
			if beam != null and not beam.call("has_follow_room") and not encounters.under_way(pony):
				encounters.put_away_waving(pony)
				# G8 ("it felt like it wasn't triggering"): her game will not start while your
				# line is full. Say so once when you walk up to her, rather than nothing at all.
				if dist < 8.0:
					_say_full(pony)
				continue
			encounters.tick(pony, dist, get_physics_process_delta_time() if delta <= 0.0 else delta)
			continue
		var engaged := dist <= TrustRulesScript.engage_radius()
		pony.set(&"trust_engaged", engaged)
		if not engaged and float(st["trust"]) <= 0.0:
			continue
		var ctx := base.duplicate()
		ctx["dist"] = dist
		var flat_vel: Vector3 = base.get("velocity", Vector3.ZERO)
		if player is CharacterBody3D:
			var v: Vector3 = player.get(&"velocity")
			flat_vel = Vector3(v.x, 0.0, v.z)
		var to_dir := to / dist if dist > 0.01 else Vector3.ZERO
		ctx["toward"] = flat_vel.normalized().dot(to_dir) if flat_vel.length() > 0.1 else 0.0
		ctx["facing"] = _facing(to_dir)
		ctx["eating_fav"] = bool(pony.call("is_eating_favorite")) if pony.has_method("is_eating_favorite") else false
		var temper := temper_of(pony)
		# THE FIRST PONY IS EASY (naive run 2026-12-18, seed 3: the nearest Drifter was skittish,
		# the pouch was empty, and a new player tried for six minutes). Until the first catch
		# every pony only wants a calm approach.
		if first_easy.is_valid() and bool(first_easy.call()):
			temper = TrustRulesScript.Temper.DEFAULT
		st["wary"] = maxf(0.0, float(st["wary"]) - delta)
		st["race_cd"] = maxf(0.0, float(st["race_cd"]) - delta)
		if temper == TrustRulesScript.Temper.SHOWOFF:
			_tick_race(pony, st, ctx, delta)
		ctx["racing"] = int(st["race"]) != 0
		var bolting: bool = pony.has_method("is_bolting") and pony.is_bolting()
		var rules := TrustRulesScript.step(temper, rarity_of(pony), float(st["trust"]),
			float(st["alarm"]), ctx, delta)
		if float(st["wary"]) > 0.0 or bolting:
			# Just spooked: no trust to be had until she has settled.
			rules["trust"] = minf(float(rules["trust"]), float(st["trust"]))
		st["alarm"] = rules["alarm"]
		if bool(rules["spooked"]) and not bolting:
			st["trust"] = 0.0
			st["wary"] = TrustRulesScript.WARY_SECONDS
			st["race"] = 0
			pony.call("bolt_from", player.global_position)
			_sound(&"race_gallop", pony.global_position)
			spooked.emit(pony)
			_spook_hint(temper)
			continue
		st["trust"] = rules["trust"]
		if float(st["trust"]) >= 1.0 and int(st["race"]) == 0:
			if beam != null and beam.call("has_follow_room"):
				_win(pony)
				continue
			_say_full(pony)
		if engaged:
			var score := float(st["trust"]) * 10.0 - dist + (5.0 if int(st["race"]) != 0 else 0.0)
			if score > best_score:
				best_score = score
				best = pony
	# Forget ponies who went away (freed, caught, out of range with nothing earned).
	for key in _state.keys():
		if not seen.has(key):
			var node: Variant = _state[key].get("node")
			if node == null or not is_instance_valid(node) or float(_state[key]["trust"]) <= 0.0:
				if node != null and is_instance_valid(node):
					(node as Node).set(&"trust_engaged", false)
				_state.erase(key)
	if beam == null or beam.call("has_follow_room"):
		_full_for.clear()
	_focus = best
	_draw_ring()


## WHY SHE RAN, said the first few times (naive real-input run 2026-12-18: a new player chased
## pony after pony for four minutes with nothing saying what she wanted). Short, in her terms.
const SPOOK_HINTS := {
	TrustRulesScript.Temper.DEFAULT: "Too fast! Walk up calmly and stay near her.",
	TrustRulesScript.Temper.SHY: "Too fast! Hold C to sneak up, facing her.",
	TrustRulesScript.Temper.SKITTISH: "Too close! Toss her a treat (F) and step back. No treats? Try another pony.",
	TrustRulesScript.Temper.SHOWOFF: "She wants a race: run after her to her finish!",
	TrustRulesScript.Temper.SLEEPY: "Shh! Come back at dusk and sneak up (C).",
	TrustRulesScript.Temper.SOCIAL: "Easy! Walk up calmly. Friends following you help.",
}
const SPOOK_HINT_TIMES := 3
var _spook_hints_said := {}


func _spook_hint(temper: int) -> void:
	if not say.is_valid():
		return
	var n := int(_spook_hints_said.get(temper, 0))
	if n >= SPOOK_HINT_TIMES:
		return
	_spook_hints_said[temper] = n + 1
	say.call(String(SPOOK_HINTS.get(temper, SPOOK_HINTS[TrustRulesScript.Temper.DEFAULT])))


## Everypony you could win right now: the wild ones, and whoever a story here is about.
func winnable() -> Array:
	var out := []
	for p: Variant in ponies.call():
		var pony := Alive.or_null(p) as Node3D
		if pony != null and _huntable(pony) and not pony.has_meta(RematchScript.AGAIN):
			out.append(pony)
	out.append_array(get_tree().get_nodes_in_group(CatchMarkScript.GROUP))
	return out


func _huntable(pony: Node3D) -> bool:
	if not pony.has_method("bolt_from") or not pony.is_physics_processing():
		return false
	if pony.is_in_group(&"penned") or pony.call("is_following") or pony.call("is_held"):
		return false
	if pony.has_method("is_leaving") and pony.is_leaving():
		return false
	return true


## The cosine between where the player's body faces and the way to her.
func _facing(to_dir: Vector3) -> float:
	var vis := player.get_node_or_null(^"Visuals") as Node3D
	if vis == null or to_dir == Vector3.ZERO:
		return 1.0
	var fwd := -vis.global_transform.basis.z
	fwd.y = 0.0
	if fwd.length_squared() < 0.001:
		return 1.0
	return fwd.normalized().dot(to_dir)


func _draw_ring() -> void:
	var pony := focus()
	if pony == null:
		ring.hide_ring()
		return
	var st := state_of(pony)
	var temper := temper_of(pony)
	var color := TrustRulesScript.color_for(temper)
	var locked := not TrustRulesScript.open(temper, {"dark": is_dark()})
	# Square-rooted, so the first nerves already show: the warning has to be seen to be fair.
	var alarm := sqrt(clampf(float(st["alarm"]) / TrustRulesScript.alarm_spook(), 0.0, 1.0))
	if int(st["race"]) != 0 and Vector3(st["finish"]) != Vector3.INF:
		# THE RACE: the ring stands on her finish line. Get here.
		ring.visible = true
		ring.place(Vector3(st["finish"]), _ground_normal(Vector3(st["finish"])), 1.7)
		ring.set_fill(float(st["trust"]), color, 0.0, false)
		return
	ring.show_on(pony, float(st["trust"]), color, alarm, locked, _ground_normal(pony.global_position))


func _ground_normal(at: Vector3) -> Vector3:
	if not is_inside_tree():
		return Vector3.UP
	var space := get_viewport().world_3d.direct_space_state
	var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, 1.0, 0), at + Vector3(0, -3.0, 0),
		LayersScript.TERRAIN)
	var hit := space.intersect_ray(q)
	return hit.get("normal", Vector3.UP) if not hit.is_empty() else Vector3.UP


# --- the show-off's race ---------------------------------------------------------------

func _tick_race(pony: Node3D, st: Dictionary, ctx: Dictionary, delta: float) -> void:
	var race := int(st["race"])
	var dist: float = float(ctx["dist"])
	if race == 0:
		var calm := float(ctx["speed"]) < TrustRulesScript.CALM_SPEED
		if dist <= RACE_START_RADIUS and calm and float(st["wary"]) <= 0.0 \
				and float(st["race_cd"]) <= 0.0 and float(st["trust"]) < 1.0:
			st["calm_t"] = float(st["calm_t"]) + delta
		else:
			st["calm_t"] = 0.0
		if float(st["calm_t"]) >= RACE_CALM_SECONDS:
			var finish := _pick_finish(pony)
			if finish != Vector3.INF:
				st["finish"] = finish
				st["race"] = 3
				st["race_t"] = 0.0
				st["calm_t"] = 0.0
				# The challenge: a toss of the head and a hop, then she is off.
				pony.call("face", player.global_position - pony.global_position)
				pony.call("play_action", &"hop")
				_sound(&"ui_confirm", pony.global_position)
		return
	st["race_t"] = float(st["race_t"]) + delta
	var finish: Vector3 = st["finish"]
	if race == 3:
		if float(st["race_t"]) >= RACE_WINDUP:
			st["race"] = 1
			st["race_t"] = 0.0
			var run := Vector2(finish.x - pony.global_position.x, finish.z - pony.global_position.z).length()
			st["her_time"] = run / RACE_SPEED + 0.5
			pony.set(&"_action", &"")
			pony.call("dash_to", finish, RACE_SPEED)
		return
	var at_finish := Vector2(player.global_position.x - finish.x,
		player.global_position.z - finish.z).length() <= TrustRulesScript.RACE_FINISH_RADIUS
	var t: float = float(st["race_t"])
	var her_time: float = float(st["her_time"])
	if at_finish or t > her_time + TrustRulesScript.RACE_GRACE:
		var won := at_finish and TrustRulesScript.race_won(t, her_time)
		st["trust"] = TrustRulesScript.after_race(float(st["trust"]), won, rarity_of(pony))
		st["race"] = 0
		st["race_cd"] = RACE_COOLDOWN
		st["finish"] = Vector3.INF
		if won:
			pony.call("play_action", &"hop")
			_sound(&"sparkle", pony.global_position)
		else:
			_sound(&"ui_denied", pony.global_position)


## A point RACE_DISTANCE off, roughly away from the player, on open ground with a clear run.
func _pick_finish(pony: Node3D) -> Vector3:
	var away: Vector3 = pony.global_position - player.global_position
	away.y = 0.0
	if away.length_squared() < 0.01:
		away = Vector3.FORWARD
	away = away.normalized()
	var space := get_viewport().world_3d.direct_space_state if is_inside_tree() else null
	for turn: float in [0.0, 0.6, -0.6, 1.1, -1.1, 1.6, -1.6, 2.2, -2.2]:
		var dir := away.rotated(Vector3.UP, turn)
		var end: Vector3 = pony.global_position + dir * RACE_DISTANCE
		if space == null:
			return end
		var from: Vector3 = pony.global_position + Vector3(0, 0.7, 0)
		var q := PhysicsRayQueryParameters3D.create(from, end + Vector3(0, 0.7, 0),
			LayersScript.WORLD | LayersScript.PEN_GATE)
		q.exclude = [pony.get_rid()]
		if not space.intersect_ray(q).is_empty():
			continue
		var down := PhysicsRayQueryParameters3D.create(end + Vector3(0, 4, 0), end + Vector3(0, -6, 0),
			LayersScript.TERRAIN)
		var hit := space.intersect_ray(down)
		if hit.is_empty():
			continue
		var ground: Vector3 = hit["position"]
		if absf(ground.y - pony.global_position.y) > 2.5:
			continue
		if pony.has_method("_in_lake") and bool(pony.call("_in_lake", ground)):
			continue
		return ground
	return Vector3.INF


# --- the catch -----------------------------------------------------------------------

## A scene ended well: she is won over, if there is room (a full line waits for the pen).
func _scene_won(pony: Node3D) -> void:
	if pony.has_meta(RematchScript.AGAIN):
		_juice(pony, TrustRulesScript.color_for(temper_of(pony)))
		if again_won.is_valid():
			again_won.call(pony)
		return
	if beam != null and beam.call("has_follow_room"):
		_win(pony)
	elif say.is_valid():
		say.call("Your line is full. Pen them first.")


func _win(pony: Node3D) -> void:
	var instance: PonyInstance = beam.call("mint_for", pony)
	if instance == null:
		return
	line.claim(pony, instance)
	if not bool(beam.call("store_won", pony, instance)):
		line.unclaim(instance.uid)
		return
	_state.erase(pony.get_instance_id())
	var color := TrustRulesScript.color_for(temper_of(pony))
	ring.place(pony.global_position, _ground_normal(pony.global_position))
	ring.set_fill(1.0, color, 0.0, false)
	ring.burst(color)
	_juice(pony, color)
	won_over.emit(pony, instance)


## THE CATCH MOMENT, short: a pop of her colours, a happy hop, the catch sound, a nudge of
## the camera. The card (game/ui/catch_card.gd) does the rest, small for anypony not rare.
func _juice(pony: Node3D, color: Color) -> void:
	var colors: Array[Color] = [color, Color(1, 0.97, 0.85), Color(1, 0.8, 0.92)]
	if pony.has_method("look"):
		var look: PonyLook = pony.call("look")
		if look != null:
			colors = [look.coat.lightened(0.2), look.mane.lightened(0.25), Color(1, 1, 0.85)]
	if is_inside_tree():
		var burst := BloomCeremony.sparkles(colors)
		burst.amount = 26 if rarity_of(pony) >= PonyDataScript.Rarity.RARE else 16
		burst.lifetime = 0.7
		get_parent().add_child(burst)
		burst.global_position = pony.global_position + Vector3(0, 1.0, 0)
		burst.emitting = true
		get_tree().create_timer(1.6).timeout.connect(burst.queue_free)
	pony.call("play_action", &"hop")
	_sound(&"capture_success", pony.global_position)
	var rig: Variant = beam.get(&"_aim_source") if beam != null else null
	if rig != null and is_instance_valid(rig) and (rig as Object).has_method("add_trauma"):
		(rig as Object).call("add_trauma", 0.25)


func _sound(id: StringName, at: Vector3) -> void:
	if not is_inside_tree():
		return
	var node: Node = get_node_or_null(^"/root/Sound")
	if node != null and node.has_method("play_at"):
		node.call("play_at", id, at)
