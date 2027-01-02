class_name Happenings
extends Node
## THINGS THAT HAPPEN TO YOU (MISSION.md, "Fun and anti-repetition rules": novelty every few
## minutes, and activities that rotate). The valley does not wait for the player to make
## the next thing happen: a sun shower brings pegasi down, Tumble spots a canon
## pony out in the grass, the Palace has its grand opening, the track has a race day, a foal
## goes missing. Each fires once a save, on the play clock and the story, with a toast and a
## novelty entry, and leaves the player something to go and do.
##
## The schedule (ALL in play minutes, each also waiting on its own condition):
##   9   sun_shower     three pegasus Drifters come down near you (after a couple of catches)
##   13  sighting_1     a rare canon pony appears somewhere open; then at most two a day, six
##                      minutes apart (RareGate.sighting_due; playtest 2026-11-08 item 12)
##   17  palace_flyer   the Palace on the Strip opens (the casino was shut till now)
##   26  newsletter     Pip photographs the ranch for the Corporation newsletter (a clue)
##   30  race_day       the track's first race day (after the Palace is open)
##   35  lost_foal      Pip's lost foal: bring her back for a reward
##   40  collector_visit  a Collector in a grey coat walks past your fence, pauses, walks on
##   45  starry         two starry Drifters (a rare coat) wander down from the hills

const OpenGround := preload("res://world/open_ground.gd")
const BarkScript := preload("res://ui/bark.gd")
const GeneratorScript := preload("res://systems/pony_generator.gd")
const AccessoriesScript := preload("res://systems/accessories.gd")
const PonyPaintScript := preload("res://systems/pony_paint.gd")
const RareGateScript := preload("res://systems/rare_gate.gd")
const PrizeCounterScript := preload("res://systems/prize_counter.gd")
const WorldStateScript := preload("res://systems/world_state.gd")
const LOST_FOAL_REWARD := 150

var ranch: Node
## The canon pony Tumble last pointed out (the bot and the HUD both look for her).
var sighting: Node3D
var lost_foal: Node3D
var _check_t := 0.0


func _gs() -> Node:
	return ranch.get("_game_state")


func _story() -> Story:
	return _gs().get("story")


func _t() -> float:
	return float(_gs().get("play_seconds"))


## How long a sighting leads the trail and the card (OVERHAUL M4: skipper_7 chased one 5-10
## minutes while "Bloom ponies for tomorrow's colour" was hidden). She stays catchable after.
const SIGHTING_LEAD := 90.0


## True while a sighting is fresh enough to lead the card.
func sighting_leads() -> bool:
	var st := _story()
	if st == null:
		return false
	return _t() - float(st.get_var("sighting_at", -INF)) < SIGHTING_LEAD


func _done(id: String) -> bool:
	return id in (_story().get_var("happened", []) as Array)


func _mark(id: String) -> void:
	var list: Array = _story().get_var("happened", [])
	list.append(id)
	_story().set_var("happened", list)
	_story().set_var("happening_at", _t())


const SpawnerDrifters := preload("res://world/spawner.gd")


## DERPY AFTER HER CRASH, AND YOU QUIT BEFORE HER GAME (playtest 2026-12-26 Q12 "did we lose it"; played 2027-01-02): only the crash
## ever set her down, and that plays once a save, so after Continue there was nopony by the broken sign. Asked once, as you come in.
var _derpy_looked := false
var _derpy_owed := false


func derpy_waits_still() -> Node3D:
	if not RnlLayout.active or not _introduced(&"derpyhooves") or bool(ranch.get("_derpy_opening_on")):
		return null
	return _canon_guest(&"derpyhooves", ranch.call("_ground_point", ranch.get("NO_FLY_AT") + Vector3(0, 0, 2.2)), 5.0)


func _physics_process(delta: float) -> void:
	if ranch == null or _gs() == null or not bool(ranch.get("_interactive")):
		return
	if not _derpy_looked:
		_derpy_looked = true
		_derpy_owed = _introduced(&"derpyhooves")
	_check_t += delta
	if _check_t < 1.0:
		return
	_check_t = 0.0
	# (Noted on the first tick, so that a crash in this very second is not taken for an old one; set down once the ranch stands.)
	if _derpy_owed:
		_derpy_owed = false
		derpy_waits_still()
	if not out_and_free():
		return
	# (Nor on the heels of the last thing, like all that comes by itself: a sighting's film began 4.3 s after Pinkie's game.
	# The soak, 2027-01-02. Here and not in out_and_free(): stories you have walked up to ask that.)
	if ranch.has_method("by_itself") and not bool(ranch.call("by_itself")):
		return
	var story := _story()
	var t := _t()
	# ONE AT A TIME, AND ONLY WITH HER THERE (playtest 2026-11-10 items 3 and 5: Trixie, Derpy
	# and Rainbow Dash all at once; a shower's worth of events fired and gone while the game
	# sat idle). The ladder below is keyed off play time, so a long menu, the Palace or an idle
	# spell built up a backlog that then went off one a second. Now: EVENT_GAP between any two
	# world events, and nothing while she has stood still for IDLE_HOLD.
	_track_idle(delta_since_check())
	if _idle_for >= IDLE_HOLD:
		return
	if t - float(story.get_var("happening_at", -INF)) < EVENT_GAP:
		return
	var catches := int(story.get_var("catches", 0))
	# NO DRIFTERS IN THIS BUILD (owner 2026-12-20, D6: "we did keep drifters, even though I
	# really thought we removed them"): the shower and the starry night were the two events
	# still standing generated ponies on the map. Struck off the ladder, not skipped silently.
	if not SpawnerDrifters.DRIFTERS:
		for id in ["sun_shower", "starry"]:
			if not _done(id):
				_mark(id)
	if not _done("sun_shower") and t >= 9.0 * 60.0 and catches >= 2:
		_sun_shower()
	elif not _done("palace_flyer") and t >= 17.0 * 60.0:
		_palace_flyer()
	# Not before there is something to celebrate (playtest 2026-12-21 N21: "smile pony of the
	# week 0 ponies").
	elif not _done("newsletter") and t >= 26.0 * 60.0 and int(story.deliveries) >= NEWSLETTER_PONIES:
		_newsletter()
	elif not _done("race_day") and t >= 30.0 * 60.0 and story.has_flag("palace_open"):
		_race_day()
	elif not _done("lost_foal") and t >= 35.0 * 60.0:
		_lost_foal()
	# Never in Act One (Sunny Acres Homes, Days 1-2): a Collector taking notes tells the twist.
	elif not _done("collector_visit") and t >= 40.0 * 60.0 \
			and not (ranch.has_method("act_one") and bool(ranch.call("act_one"))):
		_collector_visit()
	elif not _done("starry") and t >= 45.0 * 60.0:
		_starry()
	elif not _done("rainboom") and t >= 52.0 * 60.0 and _introduced(&"rainbowdash"):
		_rainboom()
	elif not _done("derpy_mail") and t >= 57.0 * 60.0 and _introduced(&"derpyhooves"):
		_derpy_mail()
	elif not _done("trixie_show") and t >= 63.0 * 60.0 and story.has_flag("palace_open") and _introduced(&"trixie"):
		_trixie_show()
	elif _sighting_due(story, t):
		if _sighting():
			var day := _cycle()
			if int(story.get_var("sighting_day", -1)) != day:
				story.set_var("sighting_day", day)
				story.set_var("sightings_today", 0)
			story.set_var("sightings_today", int(story.get_var("sightings_today", 0)) + 1)
			story.set_var("sighting_at", t)
			story.set_var("happening_at", t)
			story.set_var("sightings", int(story.get_var("sightings", 0)) + 1)
	_check_lost_foal()


## WORLD EVENTS WAIT UNTIL SHE IS OUT AND FREE (playtest 2026-11-08 item 13: sightings and
## spotting fired while she was in the casino or a menu, and she missed them): outdoors (not
## in the Palace), no menu up, nobody talking to her.
func out_and_free() -> bool:
	if ranch.has_method("at_a_game") and bool(ranch.call("at_a_game")):
		return false
	if not bool(ranch.call("_no_other_menu_open")) or bool(ranch.get("_in_palace")) \
			or ranch.has_method("in_factory") and bool(ranch.call("in_factory")) \
			or ranch.has_method("on_the_beach") and (bool(ranch.call("on_the_beach")) or bool(ranch.call("in_the_gorge")) or bool(ranch.call("at_the_gala")) or bool(ranch.call("in_las_pegasus"))):
		return false
	var people: Node = ranch.get("people")
	return people == null or not bool(people.call("is_talking"))


## Seconds of play between two world events (the ladder's own spacing is minutes; this only
## bites when a backlog would fire them back to back).
const EVENT_GAP := 75.0
## Standing still this long, she is away from the keyboard: the world waits for her.
const IDLE_HOLD := 60.0
const IDLE_MOVE_M := 0.6
var _idle_for := 0.0
var _idle_at := Vector3.INF
var _last_check_ms := 0


func delta_since_check() -> float:
	var now := Time.get_ticks_msec()
	var d := 1.0 if _last_check_ms == 0 else float(now - _last_check_ms) / 1000.0
	_last_check_ms = now
	return clampf(d, 0.0, 5.0)


func _track_idle(d: float) -> void:
	var p := _player()
	if p == null:
		return
	if _idle_at == Vector3.INF or p.global_position.distance_to(_idle_at) > IDLE_MOVE_M:
		_idle_at = p.global_position
		_idle_for = 0.0
	else:
		_idle_for += d


func _cycle() -> int:
	var world: WorldState = ranch.call("get_world_state")
	return world.cycle_index() if world != null else 0


## A sighting may fire: at most RareGate.SIGHTINGS_PER_DAY a day, spaced, and not while the
## last one is still out there to be found.
func _sighting_due(story: Story, t: float) -> bool:
	if sighting != null and is_instance_valid(sighting) and not sighting.is_queued_for_deletion():
		return false
	var today := int(story.get_var("sightings_today", 0)) \
		if int(story.get_var("sighting_day", -1)) == _cycle() else 0
	return RareGateScript.sighting_due(today, float(story.get_var("sighting_at", -INF)), t,
		PrizeCounterScript.extra_sightings(story, _cycle()))


func _player() -> Node3D:
	return ranch.get("player")


func _ground(x: float, z: float) -> Vector3:
	var terrain: Node = ranch.get("terrain")
	var y := float(terrain.call("height_at", x, z)) if terrain != null and terrain.has_method("height_at") else 0.0
	return Vector3(x, y + 0.3, z)


## A point `near..far` metres from the player that the herd could stand on (inside the
## map, clear of the homestead's buildings), or INF.
func _spot(near: float, far: float) -> Vector3:
	var p := _player().global_position
	for i in 16:
		var a := randf() * TAU
		var r := randf_range(near, far)
		var x := p.x + cos(a) * r
		var z := p.z + sin(a) * r
		if absf(x) > 95.0 or absf(z) > 95.0:
			continue
		if Vector2(x, z - (-4.0)).length() < 16.0:
			continue
		if not _open_at(x, z):
			continue
		return _ground(x, z)
	# Nowhere open that far out (she is deep in a corner of the map): nearer, anywhere open.
	for i in 24:
		var a := randf() * TAU
		var r := randf_range(10.0, near)
		var x := clampf(p.x + cos(a) * r, -95.0, 95.0)
		var z := clampf(p.z + sin(a) * r, -95.0, 95.0)
		if _open_at(x, z):
			return _ground(x, z)
	return Vector3.INF


## Whether the ground at (x, z) is somewhere the player may go (no shut permit fence).
func _open_at(x: float, z: float) -> bool:
	var reg: RegionRegistry = ranch.call("_regions_registry")
	var region: RegionData = reg.region_at(Vector2(x, z)) if reg != null else null
	if region == null or region.permit_cost <= 0:
		return true
	var shop: Object = ranch.call("get_shop")
	return shop != null and bool(shop.call("owns_permit", region.id))


func _stock_data() -> PonyData:
	var reg: Object = _gs().call("get_registry")
	return reg.call("by_id", &"stock_curious") if reg != null else null


# --- the happenings ---------------------------------------------------------------------

func _sun_shower() -> void:
	_mark("sun_shower")
	var spawner: Node = ranch.get("spawner")
	var data: PonyData = load("res://data/hidden/stock_curious.tres")
	var made := 0
	for i in 3:
		var at := _spot(9.0, 16.0)
		if at == Vector3.INF:
			continue
		var look := GeneratorScript.generate(int(_t() * 1000.0) + i * 7, {"race": &"pegasus"})
		if spawner.call("spawn_guest", data, look.to_dict(), at) != null:
			made += 1
	ranch.call("_toast", "Sun shower! It's raining pegasi: %d ponies came down with it." % made)
	ranch.call("_novelty", "event", "sun_shower", "A sun shower brings pegasi down")


## Tumble points one out: a canon pony nopony has caught yet, somewhere open.
func _sighting() -> bool:
	var reg: Object = _gs().call("get_registry")
	var book: Object = _gs().get("compendium")
	if reg == null:
		return false
	var pool: Array = []
	var world: WorldState = ranch.call("get_world_state")
	for d: PonyData in reg.call("all"):
		if String(d.id).begins_with("stock_") or d.rarity < 1:
			continue
		# Caught (2) or delivered (3) already: Tumble points out somepony new.
		if book != null and int(book.call("state_of", d.id)) >= 2:
			continue
		# HER HOURS, HER WEATHER, HER DECORATION, ONE NEW LEGENDARY A DAY (RareGate, item 12):
		# Tumble only points out somepony who could really be out there now.
		if world != null and not d.available(world.phase(), world.weather()):
			continue
		if not bool(ranch.call("rare_allowed", d)):
			continue
		pool.append(d)
	if pool.is_empty():
		return false
	pool.sort_custom(func(a: PonyData, b: PonyData) -> bool: return a.rarity < b.rarity)
	var pick: PonyData = pool[randi() % mini(4, pool.size())]
	# THE DECOR BROUGHT HER (P9 item 73: "nothing links a sighting to the decor you just
	# bought"). A pony who only comes once the ranch has built her decoration is seen first, and
	# Tumble says what drew her.
	var lured: Array = pool.filter(func(d: PonyData) -> bool: return d.needs_decor != &"")
	if not lured.is_empty():
		pick = lured[randi() % lured.size()]
	var lure := ""
	if pick.needs_decor != &"":
		lure = String(Decor.find(pick.needs_decor).get("name", "")).to_lower()
	var at := _spot(22.0, 40.0)
	if at == Vector3.INF:
		return false
	var spawner: Node = ranch.get("spawner")
	sighting = spawner.call("spawn_guest", pick, {}, at, 6.0)
	if sighting == null:
		return false
	# THE TRAIL TAKES YOU TO HER, not a compass word (PT8; the owner could not tell which way
	# was north-east and never found Octavia). Ranch.guide picks her up as &"sighting".
	# TUMBLE SAYS IT ONCE SHE IS WITH YOU (owner playtest 2026-12-20, D5: her name on screen
	# before she existed). She is introduced in the Mayor's welcome; before that, plain words.
	var tumble := _tumble_here()
	if lure != "":
		ranch.call("_toast", (TUMBLE_LURED if tumble else PLAIN_LURED) % [pick.display_name, lure])
	else:
		ranch.call("_toast", (TUMBLE_SEEN if tumble else PLAIN_SEEN) % pick.display_name)
	# A RARE ONE IS SHOWN, NOT ONLY NAMED (P8 idea F11): three seconds of where she is, from
	# over the player's shoulder, then the trail.
	if pick.rarity >= PonyData.Rarity.RARE and bool(ranch.get("_interactive")):
		film_sighting(pick, at, lure)
	ranch.call("_novelty", "event", "sighting_" + String(pick.id), (TUMBLE_NOTE if tumble else PLAIN_NOTE) % pick.display_name)
	return true


## The sighting's words, with Tumble once she is with you and without before.
const TUMBLE_SEEN := "Tumble: \"It's %s! Follow the sparkles!\""
const PLAIN_SEEN := "%s is out in the grass! Follow the sparkles!"
const TUMBLE_LURED := "Tumble: \"It's %s! Your %s brought her! Follow the sparkles!\""
const PLAIN_LURED := "%s is out! Your %s brought her. Follow the sparkles!"
const TUMBLE_NOTE := "Tumble spots %s out in the grass"
const PLAIN_NOTE := "%s spotted out in the grass"


func _tumble_here() -> bool:
	return ranch != null and ranch.has_method("tumble_with_you") and bool(ranch.call("tumble_with_you"))


## The rare one's three seconds on screen: from over the player's shoulder up and toward her.
func film_sighting(pick: PonyData, at: Vector3, lure: String) -> void:
	var player: Node3D = ranch.get("player")
	if player != null:
		var eye := player.global_position + Vector3.UP * 3.0 + (player.global_position - at).normalized() * 3.0
		# OVER THE ROOFS, NEVER THROUGH THEM (P9 item 72: "the sighting camera flew through a
		# building"). Both legs were straight lines at roof height toward a pony 22 to 40 m
		# off; each point now rises until its leg, and its view of her, are clear.
		var cam_space := player.get_world_3d().direct_space_state
		# The first leg only has to be clear (it is the lift off her shoulder); the second has to
		# see her.
		eye = _clear_height(cam_space, player.global_position + Vector3.UP * 1.6, eye, at, 24.0, false)
		# Closer in rather than higher up where a roof stands between: a point further toward her
		# that sees her at a modest height beats a crane shot of a rooftop.
		var near := Vector3.INF
		for f: float in [0.35, 0.55, 0.72]:
			var cand := _clear_height(cam_space, eye, eye.lerp(at, f) + Vector3.UP, at, 10.0)
			if cand != Vector3.INF:
				near = cand
				break
		if near == Vector3.INF:
			near = _clear_height(cam_space, eye, eye.lerp(at, 0.35) + Vector3.UP, at)
		# Her words in her color once she is with you (D5); before that, the plain caption.
		var caption := "Look! It's %s!" % pick.display_name
		if lure != "":
			caption = "It's %s! Your %s brought her!" % [pick.display_name, lure]
		var speaker := &"tumble" if _tumble_here() else &""
		Cinematic.shared(ranch.get_tree()).play([
			{"from": "here", "to": eye, "look_node": sighting, "look_height": 1.0, "time": 1.2},
			{"from": eye, "to": near, "look_node": sighting,
				"look_height": 1.0, "time": 2.2, "caption": caption, "speaker": speaker, "told_over": true},
		], {"freeze": [player], "host": ranch})


## `to` raised (in 1.5 m steps, at most 24 m) until nothing solid lies on the line from `from`
## to it, nor on its line of sight to `subject` at head height.
## With `max_rise` given, INF if it would have to rise further than that.
static func _clear_height(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3,
		subject: Vector3, max_rise := 24.0, need_view := true) -> Vector3:
	var p := to
	while p.y - to.y <= max_rise:
		if not _blocked(space, from, p) \
				and (not need_view or not _blocked(space, p, subject + Vector3.UP * 1.0)):
			return p
		p += Vector3.UP * 1.5
	return Vector3.INF if max_rise < 24.0 else p


static func _blocked(space: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(a, b)
	q.collision_mask = 1 << 1
	return not space.intersect_ray(q).is_empty()


func _palace_flyer() -> void:
	_mark("palace_flyer")
	_story().set_flag("palace_open")
	ranch.call("_toast", "The Palace on the Strip: GRAND OPENING tonight!")
	ranch.call("_novelty", "event", "palace_flyer", "The Palace on the Strip opens")


func _race_day() -> void:
	_mark("race_day")
	_story().set_flag("race_day")
	# She has raced already (playtest 2026-11-10 item 6): the invitation would be old news.
	var gs := _gs()
	var nov = gs.get("novelty") if gs != null else null
	if nov != null and nov.has_method("has") and bool(nov.call("has", "first_race")):
		return
	ranch.call("_toast", "Race day at the Palace! Enter a penned pony.")
	ranch.call("_novelty", "event", "race_day", "Race day at the track")


func _lost_foal() -> void:
	var at := _spot(30.0, 55.0)
	if at == Vector3.INF:
		return
	_mark("lost_foal")
	var spawner: Node = ranch.get("spawner")
	var data: PonyData = load("res://data/hidden/stock_shy.tres")
	var look := GeneratorScript.generate(424242, {"foal": true})
	lost_foal = spawner.call("spawn_guest", data, look.to_dict(), at, 5.0)
	if lost_foal != null:
		lost_foal.set_meta(&"lost_foal", true)
		_story().set_var("lost_foal_seed", int(look.rng_seed))
	# The trail leads to her (PT8: a compass word told the owner nothing).
	if lost_foal != null:
		sighting = lost_foal
	ranch.call("_toast", "Pip: \"A filly's lost! Follow the sparkles. %d bits!\"" % LOST_FOAL_REWARD)
	ranch.call("_novelty", "npc", "lost_foal", "Pip asks you to find a lost foal")


## The lost foal, once she is in your saddlebag: home, and the reward.
func _check_lost_foal() -> void:
	if not _done("lost_foal") or _done("lost_foal_home"):
		return
	var seed_value := int(_story().get_var("lost_foal_seed", 0))
	var bag: Storage = ranch.call("_bag")
	if bag == null:
		return
	for inst: PonyInstance in bag.contents():
		if int(inst.stock.get("seed", -1)) == seed_value:
			_mark("lost_foal_home")
			var econ: Object = ranch.call("get_economy")
			if econ != null:
				econ.call("grant", LOST_FOAL_REWARD)
			ranch.call("_toast", "Foal found! +%d bits, and a pie." % LOST_FOAL_REWARD)
			ranch.call("_novelty", "story", "lost_foal_home", "Brought the lost foal home")
			return


## A Collector in a grey coat comes up the lane, stops at the fence, looks at your pens for a
## while, writes something down, and goes. Nopony says anything about it. (A clue.)
func _collector_visit() -> void:
	_mark("collector_visit")
	# A WALK BY, NOT A VISIT (PT10; owner, 2026-11-05: "it should have been just more of a
	# mysterious walk by than a slow shuffle to me then walk away", and the line named a coat
	# he was not wearing). He comes along the lane at a walk, stops by the fence for a few
	# seconds with his clipboard, and walks on out of sight the other way.
	# AT YOUR PENS, AND HE COUNTS THEM ALOUD (owner 2026-12-24: "it's not clear why he's there"): these were the
	# old valley's places, so in this one he crossed the middle of town and nodded at nothing.
	var pen := _fullest_pen()
	var way := walk_by(pen.global_position if pen != null else _ground(-95.0, 18.0))
	var start: Vector3 = way[0]
	var by_fence: Vector3 = way[1]
	var gone: Vector3 = way[2]
	var n := collector(ranch, start)
	n.walk_speed = COLLECTOR_SPEED
	n.set_mode_walk_to(by_fence)
	# NO NARRATION (PS8 item 56a): the walk-by is shown, never told. The toasts named a coat
	# and a clipboard he did not have; now he has both and nothing says so.
	ranch.call("_novelty", "clue", "collector_visit", "A Collector walks past and takes notes")
	var t := create_tween()
	t.tween_interval(start.distance_to(by_fence) / COLLECTOR_SPEED + 0.5)
	t.tween_callback(func() -> void:
		if is_instance_valid(n):
			if pen != null and is_instance_valid(pen):
				# (His facing lives on his body: a turn of the node came on top of it, and he counted with his back to them.)
				n.stare_at = pen.global_position + Vector3.UP
				n.staring = true
				BarkScript.pop(n, count_words((pen.call("ponies") as Array).size()), 3.0))
	# AND WHOSE HE IS (owner 2026-12-24: "it's not clear why he's there").
	t.tween_interval(3.4)
	t.tween_callback(func() -> void:
		if is_instance_valid(n):
			if pen != null and is_instance_valid(pen):
				BarkScript.pop(n, "Sunny Acres thanks you." if not (pen.call("ponies") as Array).is_empty() else "Sunny Acres can wait.", 2.8)
			n.act(&"neutral", &"nod"))
	t.tween_interval(3.2)
	t.tween_callback(func() -> void:
		if is_instance_valid(n):
			n.staring = false
			n.set_mode_walk_to(gone))
	t.tween_interval(by_fence.distance_to(gone) / COLLECTOR_SPEED + 1.0)
	t.tween_callback(func() -> void:
		if is_instance_valid(n):
			n.queue_free())


static func count_words(ponies: int) -> String:
	return ["None yet. None yet...", "One. Just the one.", "One, two. Two.", "One, two, three..."][clampi(ponies, 0, 3)]


## Your pen with the most in it.
func _fullest_pen() -> Node3D:
	var best: Node3D = null
	var most := -1
	for slot: Node3D in ranch.call("_plot_slots"):
		var pen: Node3D = slot.call("get_built") as Pen
		if pen != null and (pen.call("ponies") as Array).size() > most:
			most = (pen.call("ponies") as Array).size()
			best = pen
	return best


## Where he comes from, stops (a few steps off the fence) and goes, with nothing drawn in his way and no pen of
## yours walked through.
func walk_by(pen: Vector3) -> Array[Vector3]:
	const OFF := 6.4
	var plots: Array[Vector3] = []
	for slot: Node3D in ranch.call("_plot_slots"):
		plots.append(slot.global_position)
	var free := func(a: Vector3, b: Vector3) -> bool:
		if not OpenGround.clear(a, b, 0.5):
			return false
		for p in plots:
			var c := Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), Vector2(a.x, a.z), Vector2(b.x, b.z))
			if c.distance_to(Vector2(p.x, p.z)) < 5.6:
				return false
		return true
	var best: Array[Vector3] = []
	var score := -INF
	for k in 16:
		var out := Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 16.0)
		var stop := _ground(pen.x + out.x * OFF, pen.z + out.z * OFF)
		if OpenGround.room(stop.x, stop.z) < 0.6:
			continue
		var ends: Array[Vector3] = []
		for j in 24:
			var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * j / 24.0)
			for far: float in [34.0, 26.0, 18.0]:
				var e := _ground(stop.x + d.x * far, stop.z + d.z * far)
				if free.call(stop, e):
					ends.append(e)
					break
		for a in ends:
			for b in ends:
				var s := minf(a.distance_to(stop), b.distance_to(stop)) + 0.4 * a.distance_to(b)
				if s > score:
					score = s
					best = [a, stop, b]
	if best.is_empty():
		best = [_ground(pen.x + 26.0, pen.z), _ground(pen.x + OFF, pen.z), _ground(pen.x + 22.0, pen.z + 18.0)]
	return best


static func _collector_def() -> CharacterDef:
	var def := CharacterDef.new()
	def.id = &"collector_visit"
	def.display_name = "Collector"
	def.char_seed = 4401
	def.look = {"coat": "8a8f99", "mane": "4d525c", "mane2": "5f6470", "tail": "4d525c"}
	return def


static var _collector_body := ""


## His body is put together ahead, on a worker (lag 1A, 2026-12-25: 30 to 70 ms of the frame he stood up in). Ask till
## it says yes, then collector().
static func collector_at_hand() -> bool:
	if _collector_body == "":
		_collector_body = DonorTable.model_path(_collector_def().build_look().donor)
	return PonyVisuals.plain_at_hand(_collector_body)


## One of the Company's Collectors, dressed, standing at `at`.
static func collector(parent: Node, at: Vector3) -> Npc:
	var def := _collector_def()
	var n: Npc = (load("res://actors/npc/npc.gd") as Script).new()
	parent.add_child(n)
	n.global_position = at
	n.setup(def)
	_dress_collector(n)
	return n


## His grey coat and his clipboard, on his rig, in his own toon.
static func _dress_collector(n: Node) -> void:
	var visuals := n.get_node_or_null(^"Visuals")
	if visuals == null or visuals.get_child_count() == 0:
		return
	var body: Node3D = visuals.get_child(0)
	for id: StringName in [&"collector_coat", &"clipboard"]:
		var piece: Node3D = AccessoriesScript.wear_kit(body, id)
		if piece != null and ToonStyler.shading_enabled:
			PonyPaintScript.paint_piece(piece)
	# The fitted goggles from the wardrobe (owner 2026-11-11: "do they still look like shit?"),
	# pushed up on the brow: a uniform, not a grey pony.
	for e: Dictionary in AccessoriesScript.LIST:
		if e.id == &"pony_goggles":
			var g := AccessoriesScript.put_on(body, e, &"CollectorGoggles")
			if g != null and ToonStyler.shading_enabled:
				PonyPaintScript.paint_piece(g)
	# And whose he is: their sun, on his chest (2026-12-25).
	var badge: Node3D = (load("res://world/game_props.gd") as GDScript).call("make", &"sun_badge")
	badge.name = "Badge"
	visuals.add_child(badge)
	badge.position = BADGE_AT
	badge.rotation.y = PI
	badge.scale = Vector3.ONE * 0.13


const BADGE_AT := Vector3(0, 0.74, -0.58)


## A brisk walk, not a shuffle.
const COLLECTOR_SPEED := 1.7


## Two Drifters with stars in their coats, the rarest look the valley has, wander in.
func _starry() -> void:
	_mark("starry")
	var spawner: Node = ranch.get("spawner")
	var data: PonyData = load("res://data/hidden/stock_shy.tres")
	var made := 0
	for i in 2:
		var at := _spot(14.0, 26.0)
		if at == Vector3.INF:
			continue
		var look := GeneratorScript.generate(55500 + i * 3, {"variant": &"starry"})
		if spawner.call("spawn_guest", data, look.to_dict(), at, 6.0) != null:
			made += 1
	ranch.call("_toast", "Stars in their coats! %d starry ponies wander in." % made)
	ranch.call("_novelty", "pony", "starry_drifters", "Starry ponies, the rarest coat, wander in")


## STEWARD OF THE WEEK. Pip takes a picture of you and your pens for the Corporation's
## newsletter; the caption under it is all yield. (A clue, and a smile for the camera.)
const NEWSLETTER_PONIES := 2


func _newsletter() -> void:
	var n := int(_story().deliveries)
	if n < NEWSLETTER_PONIES:
		return
	_mark("newsletter")
	# THE CAPTION IS JUST A CAPTION NOW (PT10; owner: the clues were "a little too on the
	# nose a little too early"): the yield figure waits for later in the story.
	ranch.call("_toast", "Pip: \"Smile! Steward of the Week!\" %d ponies placed." % n)
	ranch.call("_novelty", "clue", "newsletter", "Pip photographs you for the Sunny Acres newsletter")


## HER OWN FIRST SCENE COMES FIRST (owner 2026-12-26: "Derpys game happened with no cutscene did we lose it"). She crash
## lands at the Market when you go by there; whoever had not been there by the 57th minute had her at the mailbox, game and
## all, out of nowhere. The same for the others who drop in. (canon_spots.gd: the flag of the scene she is met in.
## And not once she has been sent: "a grey pegasus with a mail bag" crash-landed by the mailbox all the same.)
func _introduced(id: StringName) -> bool:
	return not StageActor.is_gone(ranch, id) and (not RnlLayout.active or _story().has_flag(CanonSpots.flag(id)))


## A canon pony by id, standing at `at`, unless the player has already caught or delivered
## her (then the moment plays without her). Returns the pony or null.
func _canon_guest(id: StringName, at: Vector3, roam: float = 6.0) -> Node3D:
	var reg: Object = _gs().call("get_registry")
	var book: Object = _gs().get("compendium")
	if reg == null or at == Vector3.INF:
		return null
	var data: PonyData = reg.call("by_id", id)
	if data == null or (book != null and int(book.call("state_of", id)) >= 2):
		return null
	return ranch.get("spawner").call("spawn_guest", data, {}, at, roam)


## RAINBOW DASH'S SONIC RAINBOOM (Ben's favourite): a ring of every colour bursts across
## the sky, and the pony who made it lands somewhere near, looking pleased with herself.
func _rainboom() -> void:
	_mark("rainboom")
	var p := _player().global_position
	var dir := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
	var sky := p + dir * 40.0 + Vector3(0, 28.0, 0)
	_rainbow_ring(sky)
	var sound := get_node_or_null("/root/Sound")
	if sound != null:
		sound.call("play_at", &"sparkle", p)
	var dash := _canon_guest(&"rainbowdash", _spot(16.0, 26.0))
	if dash != null:
		sighting = dash
	var where := " Rainbow Dash lands nearby. Follow the sparkles!" if dash != null else ""
	ranch.call("_toast", "KA-BOOM! A Sonic Rainboom!%s" % where)
	ranch.call("_novelty", "event", "rainboom", "Rainbow Dash's Sonic Rainboom over the valley")


func _rainbow_ring(at: Vector3) -> void:
	var cols := [Color(0.94, 0.25, 0.3), Color(0.98, 0.6, 0.2), Color(0.98, 0.9, 0.3),
		Color(0.4, 0.85, 0.4), Color(0.3, 0.65, 0.98), Color(0.6, 0.4, 0.9)]
	for i in cols.size():
		var ring := GPUParticles3D.new()
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
		pm.emission_ring_axis = Vector3(0, 0, 1)
		pm.emission_ring_radius = 2.0 + i * 0.6
		pm.emission_ring_inner_radius = 1.6 + i * 0.6
		pm.emission_ring_height = 0.2
		pm.direction = Vector3(1, 0, 0)
		pm.spread = 180.0
		pm.flatness = 1.0
		pm.radial_velocity_min = 14.0
		pm.radial_velocity_max = 16.0
		pm.gravity = Vector3.ZERO
		pm.color = cols[i]
		ring.process_material = pm
		var quad := QuadMesh.new()
		quad.size = Vector2(1.4, 1.4)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.vertex_color_use_as_albedo = true
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		mat.albedo_texture = BloomCeremony.star_texture()
		quad.material = mat
		ring.draw_pass_1 = quad
		ring.amount = 160
		ring.lifetime = 2.2
		ring.one_shot = true
		ring.explosiveness = 1.0
		ranch.add_child(ring)
		ring.global_position = at
		ring.look_at(_player().global_position, Vector3.UP)
		ring.emitting = true
		get_tree().create_timer(3.0, false).timeout.connect(ring.queue_free)


## DERPY'S MAIL MIX-UP: she drops in at the mailbox with a letter that is not yours (it is
## for Twilight), says sorry, and leaves a muffin's worth of apples to make up for it.
func _derpy_mail() -> void:
	_mark("derpy_mail")
	var box: Node3D = ranch.call("get_mailbox")
	var at := _ground(box.global_position.x + 2.5, box.global_position.z + 2.0) if box != null else _spot(8.0, 14.0)
	var derpy := _canon_guest(&"derpyhooves", at, 4.0)
	var inv: Inventory = _gs().get("inventory")
	if inv != null:
		inv.add(&"apple", 3)
	var who := "Derpy" if derpy != null else "A grey pegasus with a mail bag"
	ranch.call("_toast", "%s crash-lands by your mailbox. She leaves 3 sorry-apples." % who)
	ranch.call("_novelty", "npc", "derpy_mail", "Derpy's mail mix-up at the mailbox")


## THE GREAT AND POWERFUL TRIXIE plays the Strip: a show outside the Palace, and Trixie
## herself on the boardwalk for anypony brave enough to try the Scoop on her.
func _trixie_show() -> void:
	_mark("trixie_show")
	var at := _ground(randf_range(-8.0, 8.0), 66.0)
	var trixie := _canon_guest(&"trixie", at, 5.0)
	var tail := " She's on the Strip." if trixie != null else ""
	ranch.call("_toast", "THE GREAT AND POWERFUL TRIXIE! Palace, tonight only!%s" % tail)
	ranch.call("_novelty", "event", "trixie_show", "The Great and Powerful Trixie plays the Strip")
