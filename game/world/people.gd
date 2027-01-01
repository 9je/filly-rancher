class_name People
extends Node3D
## THE VALLEY'S PEOPLE: the story cast standing in the world, and every conversation with
## them. Owns the NPC nodes, the TalkLibrary, one DialogueRunner, the TalkBox and a Babble
## voice. The ranch asks it for interaction candidates and hands TALK actions back; the
## story context comes from `context_provider` (a Callable returning the Dictionary that
## DialogueRunner documents), and everything a conversation does comes out as `effect`.
##
## Who stands where, and when, is `SPOTS` plus `presence`: a Callable(id) -> bool the ranch
## supplies from story state (Clover is nowhere until she is rescued, Static only at night
## on the Rescue path, and so on).

signal effect(kind: StringName, value: String)
signal talk_finished(speaker: StringName, dialogue_id: StringName)

const BodySpaceScript := preload("res://systems/body_space.gd")
const NpcScript := preload("res://actors/npc/npc.gd")
const LibraryScript := preload("res://systems/talk_library.gd")
const RunnerScript := preload("res://systems/dialogue_runner.gd")
const TalkBoxScript := preload("res://ui/talk_box.gd")
const BabbleScript := preload("res://systems/babble.gd")
const InteractionScript := preload("res://world/interaction.gd")
const FaceGuardScript := preload("res://ui/face_guard.gd")

## Where each character stands by default (ranch space), and the way she faces (degrees).
const SPOTS := {
	# Re-laid round the plaza 2026-10-25 (see ranch.tscn's Buildings): each by her place.
	# Again for P8 S7's plaza plan: the pen hands went out with the pens to the south-west.
	# Marigold at the Depot door, Bramble at the Market door, Pip by the mailbox, the two
	# pen hands at the yard's corner, Static on the road out.
	&"marigold": [Vector3(-5.0, 0.0, 1.6), 250.0],
	# Beside the plots, never on one: a spot inside a slot's footprint was fenced in by the
	# first pen built there (and the Market's own footprint lifted Bramble onto its plinth).
	&"fennel": [Vector3(-16.0, 0.0, 7.5), 110.0],
	&"bramble": [Vector3(7.6, 0.0, 1.4), 270.0],
	# Clear of the mailbox (8, 7) by more than TALK_RADIUS plus the mailbox's own 2.6 m: a
	# postmare standing at the box answered every E meant for it.
	&"pip": [Vector3(10.5, 0.0, 13.5), 240.0],
	&"static": [Vector3(16.0, 0.0, 14.0), 230.0],
	&"clover": [Vector3(-17.0, 0.0, 17.5), 120.0],
}
const TALK_RADIUS := 2.8
const CAST: Array[StringName] = [&"tumble", &"marigold", &"fennel", &"pip", &"bramble", &"static", &"clover"]

var library: TalkLibrary
var runner: DialogueRunner
var talk_box: TalkBox
var babble: Babble
var context_provider: Callable = func() -> Dictionary: return {}
var presence: Callable = func(_id: StringName) -> bool: return true
var player: Node3D
var camera: Camera3D
var npcs: Dictionary = {}
## The wild herd Tumble points at: a Callable returning the standing wild ponies (the
## ranch hands over spawner.get_spawned()).
var wild_provider: Callable = func() -> Array: return []
## Emitted when Tumble points at a Drifter (for the onboarding tip and the HUD ping).
signal tumble_pointed(pony: Node3D)
## True while Tumble has not introduced herself yet: she stands, she does not follow.
var tumble_waits: Callable

const POINT_RADIUS := 25.0
const POINT_EVERY := 2.5
const POINT_HOLD := 4.0
var _point_t := 0.0
var _pointed: Dictionary = {}
var _marker: Node3D

var _speaker: StringName = &""
var _rng := RandomNumberGenerator.new()

## THE "!" OVER A TOWNSPONY WITH SOMETHING NEW TO SAY (owner playtest 2026-10-25: "i found
## marigold but it wasnt clear if you dont know the pony"). A gold speech bubble, an icon
## rather than floating words, bobbing over her head and seen through walls from across
## the valley, so "Marigold is on her way over" has a face to look for. Hidden while she is
## the one talking.
const NEWS_EVERY := 0.25
const NEWS_HEIGHT := 2.55
var _news_t := 0.0
var _news: Dictionary = {}
static var _news_tex: ImageTexture


func _ready() -> void:
	library = LibraryScript.new()
	library.load_all()
	runner = RunnerScript.new()
	runner.finished.connect(_on_finished)
	talk_box = TalkBoxScript.new()
	add_child(talk_box)
	talk_box.advanced.connect(_on_advanced)
	talk_box.chose.connect(_on_chose)
	babble = BabbleScript.new()
	add_child(babble)
	_rng.randomize()


## Stand every present character at her spot. Safe to call again (on a load, a new act).
func populate() -> void:
	# The same body as populate_paced(), with no pace: it never awaits, so it runs to the end
	# inside this call. call() by name because the parser insists a function that CAN await
	# is always awaited, and every existing caller of populate() is synchronous.
	call(&"populate_paced", Callable())


## populate(), handing a frame back after each character it stands: `await pace.call(done,
## total)` (the ranch's boot behind the loading screen, docs/playtest_fixes/loading.md).
func populate_paced(pace: Callable) -> void:
	var done := 0
	_sparkle_look()  # its shader is built behind the loading screen, not over the first pony
	for id in CAST:
		var want: bool = presence.call(id)
		if want and not npcs.has(id):
			_spawn(id)
		elif not want and npcs.has(id):
			if is_instance_valid(npcs[id]):
				(npcs[id] as Node).queue_free()
			npcs.erase(id)
		if not want:
			_fetch_ahead(id)
		done += 1
		if pace.is_valid():
			await pace.call(done, CAST.size())


## Whoever is not here yet has her model loaded on a worker thread, so the day she walks on it
## is not loaded in that frame (Tumble's first evening: a 63 ms hitch, 2026-12-22), and her body
## put together there too (another 10 of what was left).
var _fetched := {}


func _fetch_ahead(id: StringName) -> void:
	if _fetched.has(id) or preload("res://systems/reader.gd").no_picture:
		return
	_fetched[id] = true
	var def := load("res://data/characters/%s.tres" % id) as CharacterDef
	if def == null:
		return
	var path: String = preload("res://systems/donor_table.gd").model_path(def.build_look().donor)
	if ResourceLoader.exists(path):
		PonyVisuals.order_plain(path)


func npc(id: StringName) -> Npc:
	return Alive.or_null(npcs.get(id)) as Npc


func _spawn(id: StringName) -> void:
	var n: Npc = NpcScript.new()
	n.name = "Npc_%s" % id
	n.character_id = id
	var spot: Array = SPOTS.get(id, [Vector3.ZERO, 0.0])
	spot = [RnlLayout.home(spot[0]), spot[1]]
	n.position = spot[0]
	# On the ground there, not at 0: the valley's homestead lies 3.2 m up, and everypony stood under it and fell out of
	# the world at every start (NPC_FALL_RESCUE, four times, till 2026-12-24).
	var land: Variant = get_parent().get("terrain") if get_parent() != null else null
	if land is Terrain:
		n.position.y = (land as Terrain).height_at(n.position.x, n.position.z) + 0.25
	n.rotation.y = deg_to_rad(float(spot[1]))
	var c := BootClock.now()
	add_child(n)
	c = BootClock.lap("person built", c)
	n.watch = player
	if id == &"tumble" and player != null:
		n.global_position = _entry_point()
		# She follows only once she has introduced herself (OVERHAUL M2; owner 2026-12-13: "we
		# never got introduced to tumble, they just appear and follow you"). Until then she
		# waits by the gate and the ranch brings her over to say hello (ranch _tumble_intro).
		if not tumble_waits.is_valid() or not bool(tumble_waits.call()):
			n.set_mode_follow(player)
		_out_of_the_way(n)
	npcs[id] = n
	BootClock.lap("person placed", c)


## TUMBLE IS NEVER IN THE WAY (owner playtest 2026-12-20: "annoying and in the way"). She never
## body-blocks the player (no collision between them either way: the player walks through her
## and she through the player), follows a little wider than a heel, and waits outside wherever
## the player goes under a roof (npc.gd waits_outdoors). Out of cutscenes: _park_for_scenes().
const TUMBLE_FOLLOW_M := 3.2


func _out_of_the_way(n: Npc) -> void:
	n.waits_outdoors = true
	n.elsewhere = func() -> bool:
		var r := get_parent()
		return r != null and r.has_method(&"in_another_place") and bool(r.call(&"in_another_place"))
	n.follow_distance = TUMBLE_FOLLOW_M
	var body := player as PhysicsBody3D
	if body != null:
		n.add_collision_exception_with(body)
		body.add_collision_exception_with(n)


## OUT OF EVERY SCENE (owner playtest 2026-12-20): while a cutscene plays she is put away
## (hidden, still, no body), unless the scene itself casts her (meta in_scene: the Mayor's
## welcome); after it she stands where she stood, or comes in from out of the picture, never in a shot.
var _scene_parked := false
var _parked_on := 0


static func parks_for_scene(scene_playing: bool, cast_in_scene: bool) -> bool:
	return scene_playing and not cast_in_scene


func _park_for_scenes() -> void:
	var t := npc(&"tumble")
	if t == null:
		_scene_parked = false
		return
	var park := parks_for_scene(Cinematic.is_playing(), t.has_meta(&"in_scene"))
	# (Not back before the picture is yours again: where nobody sees is asked of the lens you look through.)
	if _scene_parked and not park and camera != null and is_instance_valid(camera) and get_viewport().get_camera_3d() != camera \
			and not t.has_meta(&"in_scene") and _parked_on < 60:
		_parked_on += 1
		return
	_parked_on = 0
	if park == _scene_parked:
		return
	_scene_parked = park
	if park:
		t.visible = false
		t.process_mode = Node.PROCESS_MODE_DISABLED
		t.set_meta(&"parked_layer", t.collision_layer)
		t.collision_layer = 0
		return
	t.visible = true
	t.process_mode = Node.PROCESS_MODE_INHERIT
	t.collision_layer = int(t.get_meta(&"parked_layer", t.collision_layer))
	# (She stands where she stood, or, where the scene has taken you off, comes from out of the picture. She was put 4 m
	# behind you whatever was there, in walls too, and in the picture when the scene had turned you round: 2026-12-31.)
	if player != null and t.mode == NpcScript.Mode.FOLLOW:
		t.come_back(player.global_position)


## TUMBLE WAITS AT THE DOOR. Her follow is a walk across the XZ plane toward the player, and
## the Palace's hall is under the map (game/world/palace_interior.gd), so following her in
## would mean standing on the grass over the hall's roof looking at nothing. She waits by the
## door instead and picks up following again when the player comes back out. Returns whether
## there was a companion following to park.
var _parked: Array[StringName] = []


func park_companions(at: Vector3) -> bool:
	_parked.clear()
	for id: StringName in npcs:
		var n: Npc = npcs[id]
		if n.mode == NpcScript.Mode.FOLLOW:
			n.set_mode_walk_to(at)
			_parked.append(id)
	return not _parked.is_empty()


func unpark_companions() -> void:
	for id: StringName in _parked:
		var n: Npc = Alive.or_null(npcs.get(id)) as Npc
		if n != null and is_instance_valid(n):
			n.set_mode_follow(player)
	_parked.clear()


## WHERE TUMBLE COMES IN FROM (PS1, playtest 2026-11-05 item 13: "Tumble spawned
## mid-conversation, inside the player"). She used to be stood up 2.5 m from the player in
## the middle of Marigold's welcome. Now she is stood up ENTRY_M out, behind the camera (out
## of the shot), on the first bearing clear of buildings, and trots in to her heel.
const ENTRY_M := 10.0


func _entry_point() -> Vector3:
	var at := player.global_position
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var back: Vector3 = cam.global_transform.basis.z if cam != null else player.global_basis.z
	back.y = 0.0
	back = back.normalized() if back.length_squared() > 1e-6 else Vector3.BACK
	for deg: float in [0.0, 30.0, -30.0, 55.0, -55.0, 80.0, -80.0]:
		var p := at + back.rotated(Vector3.UP, deg_to_rad(deg)) * ENTRY_M
		if Building.rescue_point(p) == Vector3.INF:
			return p
	return at + back * ENTRY_M


## THE GROUND BETWEEN TWO TALKING IS KEPT CLEAR (PS1, playtest 2026-11-05 item 10: "A pony
## walked through the conversation"): while she talks, a keep-out zone from the player to the
## speaker (systems/body_space.gd), re-laid each frame as they shift; gone when the talk ends.
func _keep_talk_clear() -> void:
	var speaker := npc(_speaker) if is_talking() else null
	if speaker == null or player == null:
		if BodySpaceScript.has_zone(&"talk"):
			BodySpaceScript.clear_zone(&"talk")
		return
	BodySpaceScript.set_zone(&"talk", player.global_position, speaker.global_position,
		BodySpaceScript.TALK_RADIUS, [player, speaker])


## THE SPEAKER IS NOT HIDDEN BEHIND THE PLAYER (P9, playtest 2026-11-10 item 39: "the speaker
## is hidden behind your pony while talking"). E is pressed facing her, so the lens, the
## player and the speaker are often on one line and the player's own body covers her. While
## her face is over the player's body on screen (and she is the further of the two), the lens
## swings round the player, a little each frame, until she stands clear beside her; at most
## NUDGE_MAX in all, so it never turns the view away from the scene.
const NUDGE_RATE := deg_to_rad(70.0)
const NUDGE_MAX := deg_to_rad(40.0)
## Half the player's body width on screen, as metres either side of her centre.
const BODY_HALF_W := 0.55
var _nudged := 0.0


func _keep_speaker_in_view(delta: float) -> void:
	var who: StringName = runner.current().get("who", _speaker)
	var n := npc(who)
	if n == null:
		n = npc(_speaker)
	var cam := camera if camera != null else (get_viewport().get_camera_3d() if is_inside_tree() else null)
	if n == null or cam == null or player == null or n == player:
		return
	var rig := player.get_node_or_null(^"CameraPivot/CameraRig")
	if rig == null or not rig.has_method(&"add_look_delta") or absf(_nudged) >= NUDGE_MAX:
		return
	var face := FaceGuardScript.face_rect(cam, n)
	var body := FaceGuardScript.body_rect(cam, player, 1.9, BODY_HALF_W)
	if not face.has_area() or not body.has_area() or not face.intersects(body):
		return
	if cam.global_position.distance_to(n.global_position) <= cam.global_position.distance_to(player.global_position):
		return
	# Swinging the lens round her by +yaw moves what stands beyond her to the right on screen;
	# push the speaker the way she already leans (right if dead behind), so the turn is short.
	var dx := face.get_center().x - body.get_center().x
	var dir := 1.0 if dx >= 0.0 else -1.0
	var step := minf(NUDGE_RATE * delta, NUDGE_MAX - absf(_nudged))
	rig.call(&"add_look_delta", -dir * step, 0.0)
	_nudged += dir * step


## NOBODY WALKS IN ON A GAME (2026-12-24: Marigold stood in the middle of Maud's, "E Talk to Marigold" up
## all through it). While you are at a pony's game the townsfolk offer no talk and show no bubble, and
## anypony standing on its ground goes to its edge, and back to her own spot when it is over. Go GAME_NEAR
## from the pony and they talk to you again. (Tumble has her own part in a game: char_games/tumble_helper.gd.)
const GAME_NEAR := 16.0
const GAME_ROOM := 6.0
const GAME_EDGE := 9.5
## The pony whose game you are at stands here, or INF.
var _game_at := Vector3.INF
## id -> [where she stood, where she was sent]
var _made_way := {}


func _game_spot() -> Vector3:
	# (Twilight's slumber party at a pen's gate is one too: world/home_slumber.gd.)
	var party: Variant = Alive.or_null(get_parent().get(&"_home_slumber")) if get_parent() != null else null
	if party != null and bool((party as Object).get(&"busy")):
		return (party as Object).call(&"middle")
	var hunt: Variant = Alive.or_null(get_parent().get(&"hunt")) if get_parent() != null else null
	var games: Variant = Alive.or_null((hunt as Object).get(&"encounters")) if hunt != null else null
	if games == null or player == null or not is_instance_valid(player):
		return Vector3.INF
	for p: Node3D in (games as Object).call(&"live_others", null):
		if player.global_position.distance_to(p.global_position) < GAME_NEAR:
			return p.global_position
	return Vector3.INF


func _make_way() -> void:
	_game_at = _game_spot()
	if _game_at == Vector3.INF:
		for id: StringName in _made_way:
			var back := npc(id)
			var way: Array = _made_way[id]
			# Only if nothing else has given her somewhere to be since.
			if back != null and (back.mode == NpcScript.Mode.STAND or back.mode == NpcScript.Mode.WALK_TO and back.walk_target == way[1]):
				back.set_mode_walk_to(way[0])
		_made_way.clear()
		return
	for id: StringName in npcs:
		var n := npc(id)
		# (Tumble at your heels makes room herself, systems/tumble_helper.gd; waiting as one of the town she does it like the rest.)
		if n == null or id == &"tumble" and _tags_along(id) or _made_way.has(id) or n.mode != NpcScript.Mode.STAND or n.has_meta(&"in_scene") or not n.is_visible_in_tree():
			continue
		var mid := (_game_at + player.global_position) * 0.5
		var off := (n.global_position - mid) * Vector3(1, 0, 1)
		if off.length() > GAME_ROOM:
			continue
		var out := off.normalized() if off.length() > 0.1 else Vector3.RIGHT
		var to := mid + out * GAME_EDGE
		to.y = n.global_position.y
		_made_way[id] = [n.global_position, to]
		n.set_mode_walk_to(to)


## Interaction candidates: the nearest character in reach, as a TALK action.
var _offered_last: StringName = &""
## Something else has E here (ranch.gd interaction_candidates(), as it finds it): she who goes with you is not offered.
var e_taken := false


func candidates(at: Vector3) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if talk_box != null and talk_box.is_open() or _game_at != Vector3.INF:
		return out
	# WHO GOES WHERE YOU GO COMES AFTER WHO LIVES HERE: Tumble at 1.1 m had E, and Marigold at 1.8 m could not be spoken to
	# (review, 2026-12-31). The nearest of the others first; she only when there is none.
	var best: StringName = &""
	var best_d := TALK_RADIUS
	var beside: StringName = &""
	var beside_d := TALK_RADIUS
	var ctx: Dictionary = context_provider.call() if context_provider.is_valid() else {}
	for id: StringName in npcs:
		var n: Node3D = npcs[id]
		var d := Vector2(at.x - n.global_position.x, at.z - n.global_position.z).length()
		# (Whoever was on the card stays on it a step longer: at the very edge it blinked on and off.)
		if id == _offered_last and d < TALK_RADIUS + 0.5:
			d = minf(d, TALK_RADIUS - 0.01)
		# NOBODY IS OFFERED WITH NOTHING TO SAY (playtest 2026-11-10 item 37: "Talk to Tumble"
		# on screen and E did nothing). talk() picks her line the same way; when there is none
		# it refuses, so the prompt was a promise the key could not keep.
		var tags := _tags_along(id)
		if d >= (beside_d if tags else best_d):
			continue
		if library.pick(id, ctx) == null:
			continue
		# A COMPANION WITH NOTHING NEW IS TALKED TO ONLY WHEN LOOKED AT (PT4; playtest
		# 2026-11-05 item 18: aiming at Twilight, the prompt read "E: talk to Tumble").
		# STRICTER (OVERHAUL M2; owner 2026-12-13: "they hated tumble cuz we kept accidentally
		# talking to them"). At your heels she was in the aim half the time, so E chatted. A
		# companion now takes E only with news (her gold bubble) AND looked at; her small talk
		# comes on its own.
		if tags \
				and (not _looked_at(n) or not (has_news(id) or _on_purpose(n))):
			continue
		# A wild pony in the aim: a companion is not offered at all, news or none.
		if tags and _wild_in_aim(at):
			continue
		# NOBODY OFF SCREEN IS OFFERED (P8, playtest 2026-11-08 item 54: "E: talk to Tumble"
		# with Tumble out of view). A companion at her heels is often behind the camera; news
		# or none, she is offered only once she is in the frame.
		if tags and not _on_screen(n):
			continue
		if tags:
			beside_d = d
			beside = id
		else:
			best_d = d
			best = id
	if best == &"":
		best = beside
		best_d = beside_d
	_offered_last = best
	if best != &"":
		var c := InteractionScript.candidate(InteractionScript.Kind.TALK, best_d, _display_name(best))
		# A COMPANION AT YOUR HEELS IS NOT WHO E IS FOR. Tumble follows the player everywhere,
		# so she was always the nearest person, and talk outranks every building: E at the
		# mailbox, the Market or the Depot talked to her instead. With nothing new to say she
		# steps aside for whatever else is in reach (ranch.gd drops a "companion" talk when a
		# building is offered too).
		# With nothing new to say she steps aside for a building in reach (ranch.gd drops a
		# "companion" talk when a building is offered too): Tumble at your heels, Bramble at
		# her own counter, Pip by the mailbox. Somebody with news still has the key.
		# And Tumble with news or without (owner 2026-12-31: "Tumble never takes the E prompt when another interactable is
		# closer"): with something new to tell she held E at the mailbox, the Market and every pen.
		if _tags_along(best) or not has_news(best):
			c["companion"] = true
		out.append(c)
	return out


## She goes where you go, so she is always in reach: at your heels, or waiting at a door or at a game's edge for you.
func _tags_along(id: StringName) -> bool:
	return id == &"tumble" and (not tumble_waits.is_valid() or not bool(tumble_waits.call())) or (npcs[id] as Npc).mode == NpcScript.Mode.FOLLOW


## AT CATCH TIME E IS FOR THE CATCH (PS8, playtest 2026-11-05 item 18: "her talk prompt
## steals E"): a wild pony the camera is turned toward, within beam range of `at`.
const AIM_RANGE := 16.0


func _wild_in_aim(at: Vector3) -> bool:
	for p in wild_provider.call():
		var pony := Alive.or_null(p) as Node3D
		if pony != null and is_instance_valid(pony) \
				and pony.global_position.distance_to(at) < AIM_RANGE and _looked_at(pony):
			return true
	return false


## Whether the camera is turned toward `n` (within LOOK_CONE of straight ahead, flat).
## True with no camera (headless), so the rule above never hides anybody from a test.
const LOOK_CONE := 0.9


## ON PURPOSE (playtest 2026-12-21 N17, "better and not happening accidentally but legit
## impossible"): with no news she took E from nobody, under a bubble that said she would. Stand
## still a moment and look straight at her and she does. Never on the move, so never by accident.
const STILL_S := 0.5
const STILL_SPEED := 0.4
const LOOK_STRAIGHT := 0.95
var _still := 0.0
var _still_at := Vector3.INF


func _track_still(delta: float) -> void:
	if player == null or not is_instance_valid(player) or delta <= 0.0:
		return
	var at: Vector3 = (player as Node3D).global_position
	var moved := INF if _still_at == Vector3.INF else at.distance_to(_still_at) / delta
	_still_at = at
	_still = _still + delta if moved < STILL_SPEED else 0.0


func _on_purpose(n: Node3D) -> bool:
	return _still >= STILL_S and _looked_at(n, LOOK_STRAIGHT)


func _on_screen(n: Node3D) -> bool:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return true
	return cam.is_position_in_frustum(n.global_position + Vector3(0, 1.0, 0))


func _looked_at(n: Node3D, cone := LOOK_CONE) -> bool:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return true
	var to := n.global_position - cam.global_position
	var fwd := -cam.global_transform.basis.z
	to.y = 0.0
	fwd.y = 0.0
	if to.length_squared() < 1e-6 or fwd.length_squared() < 1e-6:
		return true
	return to.normalized().dot(fwd.normalized()) > cone


## Start talking to `id` (or the character called `display`). Returns false if she has
## nothing to say.
func talk(id_or_name: String) -> bool:
	var id := _id_for(id_or_name)
	if id == &"" or is_talking():
		return false
	var ctx: Dictionary = context_provider.call()
	var d := library.pick(id, ctx, _rng)
	if d == null:
		return false
	_speaker = id
	runner.start(d, ctx)
	var bus := get_node_or_null("/root/Events")
	if bus != null:
		bus.emit_signal("talk_started", id)
	_show()
	return true


## Run conversation `dialogue_id` with `speaker` regardless of what she would pick (the
## Factory's scripted lines). Returns false if there is no such conversation.
func talk_id(speaker: StringName, dialogue_id: StringName) -> bool:
	if is_talking():
		return false
	var d := library.by_id(dialogue_id)
	if d == null:
		return false
	_speaker = speaker
	runner.start(d, context_provider.call())
	var bus := get_node_or_null("/root/Events")
	if bus != null:
		bus.emit_signal("talk_started", speaker)
	_show()
	return true


## Adopt an Npc built elsewhere (the Factory's guide, Collectors, stewards) so she can talk.
func add_npc(id: StringName, n: Npc) -> void:
	npcs[id] = n
	if n.get_parent() == null:
		add_child(n)
	n.watch = player


func is_talking() -> bool:
	return _speaker != &""


## Something new to say (the "!" over her head).
func has_news(id: StringName) -> bool:
	return library.has_news(id, context_provider.call())


func _show() -> void:
	var line := runner.current()
	if line.is_empty():
		return
	var who: StringName = line.who
	var n := npc(who)
	line["who_name"] = _display_name(who)
	talk_box.camera = camera
	talk_box.show_line(line, n if n != null else npc(_speaker), _color_of(who))
	if n != null:
		n.act(line.mood, line.anim)
		var def := n.def
		if def != null:
			babble.set_voice(def.voice_pitch, def.voice_timbre)
	babble.stop()
	babble.say(str(line.text))


func _process(delta: float) -> void:
	_track_still(delta)
	var talking := is_talking()
	for id: StringName in npcs:
		var n: Npc = npcs[id]
		if is_instance_valid(n):
			# The one talking and anyone at the player's heels; the rest of town walks on.
			n.hold_still = talking and (id == _speaker or n.mode == NpcScript.Mode.FOLLOW)
	_park_for_scenes()
	_make_way()
	_tumble_finder(delta)
	_update_news(delta)
	_keep_talk_clear()
	if not is_talking():
		_nudged = 0.0
		return
	_keep_speaker_in_view(delta)
	var who: StringName = runner.current().get("who", _speaker)
	var n := npc(who)
	if n != null:
		n.set_talking(babble.is_speaking(), babble.envelope)


func _on_advanced() -> void:
	runner.advance()
	_after_step()


func _on_chose(i: int) -> void:
	runner.choose(i)
	_after_step()


func _after_step() -> void:
	_flush_effects()
	if runner.is_running():
		_show()


func _flush_effects() -> void:
	for e: Dictionary in runner.effects:
		if e.has("flag"):
			effect.emit(&"flag", str(e.flag))
		if e.has("event"):
			effect.emit(&"event", str(e.event))
	runner.effects.clear()


func _on_finished(dialogue_id: StringName) -> void:
	_flush_effects()
	var d := library.by_id(dialogue_id)
	if d != null and d.once:
		library.mark_seen(dialogue_id)
	talk_box.close()
	babble.stop()
	for id: StringName in npcs:
		if is_instance_valid(npcs[id]):
			(npcs[id] as Npc).set_talking(false)
	var who := _speaker
	_speaker = &""
	_keep_talk_clear()
	var bus := get_node_or_null("/root/Events")
	if bus != null:
		bus.emit_signal("talk_ended", who)
	talk_finished.emit(who, dialogue_id)


func _id_for(s: String) -> StringName:
	if npcs.has(StringName(s)):
		return StringName(s)
	for id: StringName in npcs:
		if _display_name(id) == s:
			return id
	return &""


func _display_name(id: StringName) -> String:
	var n := npc(id)
	if n != null and n.def != null:
		return n.def.display_name
	return String(id).capitalize()


## Her signature colour for the bubble: the most saturated of her coat, mane and eyes,
## pulled to a mid value so a white mane or a cream coat still gives a visible outline.
func _color_of(id: StringName) -> Color:
	var n := npc(id)
	if n == null or n.def == null:
		return Color(0.55, 0.4, 0.75)
	var l := n.def.build_look()
	var best := l.mane
	for c: Color in [l.coat, l.mane, l.mane2, l.eyes]:
		if c.s > best.s:
			best = c
	return Color.from_hsv(best.h, clampf(maxf(best.s, 0.45), 0.0, 0.85), 0.62)


# --- Tumble, the finder (STORY.md beat 1.2) -----------------------------------------------

func _tumble_finder(delta: float) -> void:
	var tumble := npc(&"tumble")
	if tumble == null or is_talking():
		return
	_point_t -= delta
	if _marker != null and is_instance_valid(_marker):
		_marker.rotation.y += delta * 2.0
		_marker.position.y = 2.4 + sin(Time.get_ticks_msec() / 220.0) * 0.12
	if _point_t > 0.0:
		return
	_point_t = POINT_EVERY
	var best: Node3D = null
	var best_d := POINT_RADIUS
	var now := Time.get_ticks_msec()
	for p in wild_provider.call():
		var pony := Alive.or_null(p) as Node3D
		if pony == null or not is_instance_valid(pony):
			continue
		if pony.has_method("is_leaving") and pony.call("is_leaving"):
			continue
		var key := pony.get_instance_id()
		if now - int(_pointed.get(key, -1000000)) < 30000:
			continue
		var d := pony.global_position.distance_to(tumble.global_position)
		if d < best_d:
			best_d = d
			best = pony
	if best == null:
		return
	_pointed[best.get_instance_id()] = now
	_point_at(tumble, best)


func _point_at(tumble: Npc, pony: Node3D) -> void:
	tumble.act(&"happy", &"look")
	if tumble.face() != null:
		tumble.face().look_target = pony.global_position + Vector3(0, 1.0, 0)
		tumble.face().look_weight = 1.0
	if _marker != null and is_instance_valid(_marker):
		_marker.queue_free()
	_marker = _sparkle_marker()
	pony.add_child(_marker)
	_marker.position = Vector3(0, 2.4, 0)
	# By id, not by reference: the marker rides on the pony, and a pony caught inside the
	# hold takes it with her, leaving a lambda holding a freed capture.
	var mid := _marker.get_instance_id()
	get_tree().create_timer(POINT_HOLD, false).timeout.connect(func() -> void:
		var m := instance_from_id(mid) as Node
		if m != null:
			m.queue_free())
	tumble_pointed.emit(pony)
	var sound := get_node_or_null("/root/Sound")
	if sound != null:
		sound.call("play_at", &"sparkle", pony.global_position)


## A floating four-point star over the pony she found, in Tumble's own mane blue.
func _sparkle_marker() -> Node3D:
	var root := Node3D.new()
	var q := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.7, 0.7)
	q.mesh = quad
	q.material_override = _sparkle_look()
	root.add_child(q)
	return root


## One material for every star, kept: Godot drops a material's shader with the last one that
## uses it, so each star Tumble hung up built it again, 11 ms (lag 1A, 2026-12-22).
static var _sparkle_mat: StandardMaterial3D


static func _sparkle_look() -> StandardMaterial3D:
	if _sparkle_mat != null:
		return _sparkle_mat
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_texture = BloomCeremony.star_texture()
	m.albedo_color = Color(0.55, 0.85, 1.0)
	m.no_depth_test = true
	m.render_priority = 10
	_sparkle_mat = m
	return m


func _update_news(delta: float) -> void:
	var bob := sin(Time.get_ticks_msec() / 260.0) * 0.1
	for id: StringName in _news:
		var m: Node3D = _news[id]
		if is_instance_valid(m) and m.visible:
			m.position.y = NEWS_HEIGHT + bob
	# A conversation puts every talk cue away at once, not at the next refresh (render check
	# 2026-12-09: the "..." hung over Bramble's head through her hello).
	if is_talking():
		for id: StringName in _talk_cue:
			var c0 := Alive.or_null(_talk_cue[id]) as Node3D
			if c0 != null:
				c0.visible = false
	# Nor does a cue sit on her own words while she says something, or float in the background
	# of a cutscene (both seen 2026-12-22).
	for cues: Dictionary in [_talk_cue, _news]:
		for id: StringName in cues:
			var cue := Alive.or_null(cues[id]) as Node3D
			if cue != null and cue.visible and (Cinematic.is_playing() or _is_barking(cue.get_parent())):
				cue.visible = false
	_news_t -= delta
	if _news_t > 0.0 or context_provider == null or not context_provider.is_valid():
		return
	_news_t = NEWS_EVERY
	var ctx: Dictionary = context_provider.call()
	for id: StringName in npcs:
		var n: Npc = npcs[id]
		if n == null or not is_instance_valid(n):
			continue
		var want := n.is_visible_in_tree() and _speaker != id and not Cinematic.is_playing() and not _is_barking(n) and _game_at == Vector3.INF and library.has_news(id, ctx)
		# (Hers who goes about with you only where E would answer her: ranch.gd gives it to a door, a pen or a game first, and to
		# whoever lives here, and the "!" over her head said otherwise. Review, 2026-12-31.)
		if want and _tags_along(id) and (e_taken or _offered_last != &"" and not _tags_along(_offered_last)):
			want = false
		var m: Node3D = _news.get(id)
		if want and (m == null or not is_instance_valid(m)):
			m = news_marker()
			n.add_child(m)
			m.position = Vector3(0, NEWS_HEIGHT, 0)
			_news[id] = m
		if m != null and is_instance_valid(m):
			m.visible = want
		# THE TALK CUE (playtest 2026-12-07 item 25: "it could also be more obvious whos a
		# townpony to talk to vs a drifter"): near the player, a townspony with nothing new
		# wears a small cream bubble with three dots. A Drifter never does; the gold "!" wins.
		var near := player != null and is_instance_valid(player) \
			and n.global_position.distance_to(player.global_position) <= TALK_CUE_M
		var cue_on := near and not want and n.is_visible_in_tree() and not is_talking() and not Cinematic.is_playing() and not _is_barking(n) and _game_at == Vector3.INF
		# At your heels her bubble shows only while E would answer it (N17).
		if cue_on and n.mode == NpcScript.Mode.FOLLOW:
			var at: Vector3 = player.global_position
			cue_on = Vector2(at.x - n.global_position.x, at.z - n.global_position.z).length() < TALK_RADIUS \
				and _on_purpose(n) and _on_screen(n) and not _wild_in_aim(at) and library.pick(id, ctx) != null
		var c: Node3D = _talk_cue.get(id)
		if cue_on and (c == null or not is_instance_valid(c)):
			c = talk_marker()
			n.add_child(c)
			c.position = Vector3(0, NEWS_HEIGHT, 0)
			_talk_cue[id] = c
		if c != null and is_instance_valid(c):
			c.visible = cue_on


## Has she a line over her head right now (ui/bark.gd)?
static func _is_barking(over: Node) -> bool:
	for c in over.get_children():
		if c is Label3D and c.has_meta(&"bark") and not c.is_queued_for_deletion():
			return true
	return false


## How near she has to be for a townspony's talk cue to show.
const TALK_CUE_M := 12.0
var _talk_cue: Dictionary = {}
static var _talk_tex: ImageTexture


## Whether `id` wears the talk cue right now. For the suite.
func shows_talk_cue(id: StringName) -> bool:
	var c: Node3D = _talk_cue.get(id)
	return c != null and is_instance_valid(c) and c.visible


## The cream speech bubble with three dots: someone to talk to.
static func talk_marker() -> Node3D:
	if _talk_tex == null:
		_talk_tex = IconSet.texture("talk", 128, false)
	var root := Node3D.new()
	root.name = "TalkCue"
	var q := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.5, 0.5)
	q.mesh = quad
	q.material_override = WorldMarkerScript.material(_talk_tex)
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(q)
	return root


## Whether `id` wears the "!" right now. For the suite.
func shows_news(id: StringName) -> bool:
	var m: Node3D = _news.get(id)
	return m != null and is_instance_valid(m) and m.visible


const WorldMarkerScript := preload("res://ui/world_marker.gd")


## The gold speech bubble with a "!" in it, from the icon set.
static func news_marker() -> Node3D:
	if _news_tex == null:
		# The icon set's speech bubble (P8 S5; item 73: the old drawn "!" was a giant).
		_news_tex = IconSet.texture("news", 128, false)
	var root := Node3D.new()
	root.name = "NewsMarker"
	var q := MeshInstance3D.new()
	var quad := QuadMesh.new()
	# Smaller, and hidden by walls like anything else in the world (Fable AAA round 1: "the
	# '!' speech bubbles over NPCs ... are floating UI"): a cue, not a sign drawn over the town.
	quad.size = Vector2(0.5, 0.5)
	q.mesh = quad
	# Never a giant (Fable AAA round 2, #9): its own billboard material shrinks it inside a few
	# metres and fades it out beside the lens (game/ui/world_marker.gd).
	var m: ShaderMaterial = WorldMarkerScript.material(_news_tex)
	q.material_override = m
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(q)
	return root
