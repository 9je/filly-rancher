extends SceneTree
## DOES IT BEGIN AS YOU WALK UP TO IT? Every story that begins that way, the ordinary ponies left standing where the spawner
## puts them, and you some 35 m off, coming on the keys and not dead straight (human_player.gd's legs). Then you stand there up
## to 20 s and press E if anything asks for it. The other probes put you on the spot or clear the ground first, so none of
## them saw Redheart's game keep the night of the bear from beginning (2026-12-30).
##   tools/quiet.sh env XDG_DATA_HOME=<sandbox> tools/bin/godot --headless --audio-driver Dummy --fixed-fps 30 --path game \
##     -s res://scenes/test/starts_probe.gd -- --people [--only=strays,ursa_night:gone] [--not=..] [--sides=0,1,2]
## A case is story:setup:side. Set-ups: all (everypony there), gone (her whose it is has been sent).
## STP <case> began after N s | DID NOT BEGIN + what held it. STP GAME: a pony's game that began within 20 m of the spot.
## STP KEPT: ponies who never begin by themselves while it waits (7 m from her is inside the 20 m it keeps).
const Cal := preload("res://systems/story_calendar.gd")
const TrueSave := preload("res://scenes/test/true_save.gd")
const Prompt := preload("res://world/interaction.gd")
const Layout := preload("res://world/rnl_layout.gd")
const Reload := preload("res://scenes/test/reload_probe.gd")
const DT := 1.0 / 30.0
const FAR := 35.0
const STANDS := 20.0

## Those with a lead of their own: whose node, the hour, whom you must have in a pen, flags, vars, and past which state it has begun.
const LED := {
	"trixie_show": {"at": 720.0, "her": "trixie", "key": "show", "flags": ["cab_broken"], "waits": 1},
	"sour_note": {"her": "octavia", "key": "tune", "flags": ["rec_met", "rec_done"], "waits": 1},
	"dead_letters": {"her": "derpyhooves", "key": "dead", "flags": ["mail_met", "mail_done"], "waits": 1},
	"twitchy_tail": {"her": "pinkiepie", "key": "tail", "waits": 1},
	"sick_barn": {"her": "fluttershy", "key": "sick", "flags": ["stray_down", "wood_met", "wood_found", "sick_open"], "waits": 1},
	"kept_0": {"her": "applejack", "key": "aj", "waits": 1},
	"kept_1": {"her": "rarity", "key": "thread", "waits": 1},
	"kept_2": {"her": "maudpie", "key": "set", "at": 720.0, "waits": 1},
	"kept_3": {"her": "twilight", "key": "ink", "at": 720.0, "waits": 1},
	"kept_4": {"her": "rainbowdash", "key": "kite", "waits": 1},
	"open_house": {"her": "", "key": "", "waits": 2},
	"late_cart": {"at": 870.0, "her": "", "key": "", "waits": 1},
	"crusader_camp": {"at": 880.0, "day": 14, "her": "", "key": "", "waits": 1, "flags": ["first_sight", "late_cart_seen", "color_jar"]},
	"first_sight": {"at": 860.0, "her": "", "key": "", "waits": 1, "flags": ["color_jar", "late_cart_seen"]},
	"runaway": {"at": 870.0, "her": "rarity", "key": "", "waits": 1, "flags": ["first_sight"], "vars": {"reveal_route": "steward", "gray_sent": 9, "run_day": 1}},
}
const KEYS: Array[String] = ["sick", "tune", "dead", "tail", "aj", "kite", "thread", "show", "set", "ink"]
## The hour a story of the calendar waits for, if it is not the day.
const HOUR := {"ursa_night": 720.0, "canterlot": 720.0}

var ranch: Node
var gs: Node
var story: Object
var player: CharacterBody3D
var clean := {}
var owned := {}
var legs: Legs
var bad := 0


## The legs, the eyes and the hand on the mouse of human_player.gd, with nopony's game to play.
class Legs extends "res://scenes/test/human_player.gd":
	func to(at: Vector3, stop: float, dt: float) -> void:
		now += dt
		_tap -= dt
		_hop -= dt
		if _tap <= 0.0:
			_key(&"interact", false)
		if _hop <= 0.0:
			_key(&"jump", false)
		if stop > 0.0:
			_look_at(at)
			_go(at, stop, dt)
		else:
			_stand()
		_bumps(dt)
		_turn(dt)

	func press_e() -> void:
		_key(&"interact", true)
		_tap = 0.12


func _initialize() -> void:
	_run.call_deferred()


func _cases() -> Array:
	var out := []
	for i in Array(TrueSave.arg("sides", "0,1").split(",")).map(func(w: String) -> int: return int(w)):
		for s: Dictionary in Cal.ORDER:
			out.append("%s:all:%d" % [s.id, i])
			if s.has("alone"):
				out.append("%s:gone:%d" % [s.id, i])
		for id: String in LED:
			out.append("%s:all:%d" % [id, i])
	return out


func _run() -> void:
	(load("res://world/boot_intent.gd") as GDScript).set("bot", true)
	ranch = await (load("res://scenes/test/ps_boot.gd") as GDScript).call("boot", self)
	current_scene = ranch
	_take()
	Cinematic.shared(self).skip()
	for f in ["has_scoop", "met_fennel", "met_bramble", "met_pip", "depot_explained", "first_bloomed_delivery", "tumble_joined", "twilight_met", "late_cart_seen"]:
		story.call("set_flag", f)
	for fence: Node in ranch.call("get_region_fences"):
		gs.get("unlocks").append(String((fence.call("region") as RegionData).permit_id()))
		fence.call("set_open", true)
	for id: String in Reload.KEPT:
		story.call("set_flag", "cine_" + id)
	var n := 0
	for s: Node in ranch.call("_plot_slots"):
		if n < 3 and s.call("get_built") == null:
			s.call("set_overgrown", false)
			s.call("build", load("res://data/plots/pen_grand.tres"))
		n += 1
	ranch.get("_world").call("set_elapsed", 4.0 * 1200.0 + 300.0)
	(gs.get("ledger") as Object).call("shut", 4)
	# (The train is 600 bits.)
	ranch.get("_economy").call("grant", 2000)
	await _frames(20)
	ranch.call("_sync_game_state")
	clean = gs.call("to_dict").duplicate(true)
	for id: String in Reload.KEPT:
		TrueSave._put(ranch, gs, StringName(id), false)
	await _frames(20)
	ranch.call("_sync_game_state")
	owned = gs.call("to_dict").duplicate(true)
	var only := TrueSave.arg("only").split(",", false)
	var but := TrueSave.arg("not").split(",", false)
	for c: String in _cases():
		var hit := func(l: PackedStringArray) -> bool: return Array(l).any(func(w: String) -> bool: return c == w or c.begins_with(w + ":"))
		if (only.is_empty() or hit.call(only)) and not hit.call(but):
			await _one(c.get_slice(":", 0), c.get_slice(":", 1), int(c.get_slice(":", 2)))
	print("STP_DONE bad=%d" % bad)
	quit()


func _take() -> void:
	gs = root.get_node("GameState")
	story = ranch.call("get_story")
	player = ranch.get("player")
	if not Cinematic.shared(self).started.is_connected(_began):
		Cinematic.shared(self).started.connect(_began)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


## The save of that morning (or evening): it waits, the ones before it are over, nothing else has the day.
func _write(id: String, setup: String) -> void:
	var led: Dictionary = LED.get(id, {})
	gs.call("from_dict", (owned if led.get("her", "") != "" else clean).duplicate(true))
	story = gs.get("story")
	var s := Cal.of(StringName(id))
	var day: int = int(s.day) + 1 if not s.is_empty() else int(led.get("day", 12))
	for o: Dictionary in Cal.ORDER:
		if o.id == StringName(id):
			continue
		if int(o.day) < day or not led.is_empty():
			for f: String in o.begun + [o.done]:
				story.call("set_flag", f)
			story.call("set_var", Cal.key(o.id), int(o.day))
	for k: String in ["ursa_day", "stray_day", "wind_day", "gala_day", "burp_day", "cloud_day", "vegas_day", "pk_day", "boom_day"]:
		story.call("set_var", k, maxi(day - 1, 0))
	if id == "canterlot":
		story.call("set_var", "gala_day", -1)
	for f: String in ["ursa_seen", "boom_drunk"]:
		story.call("set_flag", f)
	for k in KEYS:
		story.call("set_var", k + "_since", 0)
		story.call("set_var", k + "_day", -1 if k == led.get("key", "") else day)
	story.call("set_var", "trixie_day", -1 if id == "trixie_show" else day)
	story.call("set_var", "visit_day", day)
	if not s.is_empty():
		story.call("set_var", Cal.key(StringName(id)), day)
		if setup == "gone":
			var her: String = s.get("her", &"trixie")
			story.call("set_var", ranch.get("DELIVERED_IDS_VAR"), [her])
	story.call("set_var", "cal_day", day)
	story.call("set_var", "cal_place_day", day)
	for f: String in led.get("flags", []):
		story.call("set_flag", f)
	for k: String in led.get("vars", {}):
		story.call("set_var", k, led.vars[k])
	if id == "late_cart":
		story.call("set_flag", "late_cart_seen", false)
	if id == "open_house":
		var o: GDScript = load("res://world/open_house.gd")
		story.call("set_flag", o.get("FLAG"))
		story.call("set_var", o.get("SINCE"), 2)
		story.call("set_var", "visit_day", 3)
		story.call("set_var", "homed", [{"inst": PonyInstance.create(&"lyra").to_dict(), "id": "lyra", "family": "", "cycle": 3}])
	gs.set("world_time", day * 1200.0 + float(led.get("at", HOUR.get(id, 300.0))))
	(load("res://systems/save_io.gd") as GDScript).call("save", 0, gs.call("to_dict"))


func _load() -> void:
	gs.set("autosave_enabled", false)
	gs.set("world_sync", Callable())
	paused = false
	change_scene_to_file("res://world/ranch.tscn")
	ranch = null
	await _frames(5)
	while ranch == null or ranch.get("boot_done") != true:
		await process_frame
		ranch = current_scene
	ranch.set("_interactive", true)
	_take()


## What opens by itself on a morning is read and shut, as anypony does.
func _shut() -> void:
	for what: String in ["morning_card", "letter_panel", "show_menu", "depot_menu"]:
		var m := ranch.get(what) as Node
		if m != null and bool(m.call("is_open")):
			m.call("close" if m.has_method("close") else "hide")
	paused = false


func _node(id: String) -> Node3D:
	if id.begins_with("kept_"):
		return (ranch.call("kept_stories") as Array)[int(id.right(1))]
	return ranch.call(id)


## Where the card would send you, before it has begun.
func _spot(id: String) -> Vector3:
	var n := _node(id)
	if n == null:
		return Vector3.INF
	match id:
		"late_cart":
			return n.call("_on", 0.0)
		"crusader_camp":
			return n.call("here") if int(n.get("state")) != 0 else Vector3.INF
		"ursa_night":
			return n.call("_g", n.get("STAGE"))
	if LED.has(id):
		if id == "first_sight" and not n.call("lead"):
			return (n.call("_door") as Transform3D) * Vector3(0, 0, 3.0)
		var lead: Node3D = n.call("lead")
		return lead.global_position if lead != null else Vector3.INF
	if id == "tide_beach" and (n.get("story") as Object).get("box") != null:
		return ((n.get("story") as Object).get("box") as Node3D).global_position
	return ranch.call("_valley_place", StringName(id), 0)


## Has it begun? In a word, or "".
func _begun(id: String) -> String:
	var n := _node(id)
	if LED.has(id):
		if n.get("state") != null and int(n.get("state")) > int(LED[id].waits):
			return "state %d" % int(n.get("state"))
		if id == "first_sight" and int(n.get("step")) > 1:
			return "step %d" % int(n.get("step"))
		return "busy" if n.get("_busy") == true or n.get("busy") == true else ""
	for f: String in Cal.of(StringName(id)).begun:
		if bool(story.call("has_flag", f)):
			return f
	if Cal.of(StringName(id)).has("place"):
		if n.get("inside") == true:
			return "inside"
		var st: Variant = n.get("story") if n.get("story") != null else n.get("shift")
		if st is Object and ((st as Object).get("mode") == "ride" or (st as Object).get("_busy") == true or (st as Object).get("_riding") == true):
			return "busy"
	return ""


## Somewhere 35 m off you can stand, and walk from; `side` a third of the way round each time.
func _start(at: Vector3, side: int, hills: bool) -> Vector3:
	# (A place's way in is in the hills round the valley: nopony comes to it from behind.)
	var first: float = atan2(-at.x, -at.z) + [0.0, 0.7, -0.7][side % 3] if hills else 0.7 + side * TAU / 3.0
	for ring: float in [FAR, 30.0, 40.0, 25.0]:
		for q in 12:
			var a: float = first + ceilf(q * 0.5) * (1.0 if q % 2 == 0 else -1.0) * 0.17
			var p := at + Vector3(sin(a), 0, cos(a)) * ring
			if not Layout.BOUNDS.grow(-10.0).has_point(Vector2(p.x, p.z)) or Legs._room(p.x, p.z) < 1.2 or (load("res://world/wade.gd") as GDScript).call("wet_at", p.x, p.z):
				continue
			if legs._clear(p, at, 0.5) or legs._about(p, at) != Vector3.INF:
				return ranch.call("_ground_point", p)
	return Vector3.INF


func _one(id: String, setup: String, side: int) -> void:
	var c := "%s:%s:%d" % [id, setup, side]
	print("STP LOAD ", c)
	# (Another save each time: nothing in it has been told before.)
	(load("res://systems/watch/rule_scene.gd") as GDScript).get("told").clear()
	(load("res://world/kept_turns.gd") as GDScript).set("looked_at", LED.get(id, {}).get("key", ""))
	_write(id, setup)
	await _load()
	legs = Legs.new()
	legs.tree = self
	legs.player = player
	legs.rig = ranch.get("_rig")
	legs.start(&"usual", &"", CharGameScript.new(), hash(c))
	# (You come out of your own door, or from 60 m off: far enough that nothing is stood up yet, near enough that it is asked for.)
	var at := Vector3.INF
	var t := 0.0
	if id == "crusader_camp":
		# (They sit where you are not far off.)
		var fire: Vector2 = (_node(id).get("SPOTS") as Array)[0][0]
		ranch.call("_place_player", _start(Vector3(fire.x, 0, fire.y), side, false) + Vector3(0, 0.2, 0), 0.0)
	while t < 14.0 and (at == Vector3.INF or t < 4.0):
		await process_frame
		t += DT
		_shut()
		if Cinematic.is_playing():
			Cinematic.shared(self).skip()
		# (What stands up only when there is room waits for that at home: here there has been.)
		if t > 5.0:
			ranch.set("_room", 0.0)
		if fmod(t, 1.0) < DT:
			at = _spot(id)
	if at == Vector3.INF:
		bad += 1
		print("STP %s NOWHERE: it does not wait | state %s | %s" % [c, _node(id).get("state") if _node(id) != null else "?", _why()])
		if id.begins_with("kept_"):
			print("STP   due %s taken %s penned %s; others %s doll %s" % [_node(id).call("due"), _node(id).call("_taken"), _node(id).call("penned"),
				((ranch.get("_kept_stories") as Array) + [ranch.get("_twitchy")]).map(func(k: Node3D) -> String: return "%s %s" % [k.name, k.get("state")]), _node("want_it").get("state")])
		if id == "crusader_camp":
			var day: int = ranch.get("_world").call("cycle_index")
			var phase: int = ranch.get("_world").call("phase")
			print("STP   due %s others %s carts %s place %s" % [_node(id).call("due", day, phase), _node(id).call("somepony", day, phase), _node(id).call("_carts", day), _node(id).call("_place")])
		return
	var from := _start(at, side, Cal.of(StringName(id)).has("place"))
	if from == Vector3.INF:
		print("STP %s NO START (the probe)" % c)
		return
	ranch.call("_place_player", from + Vector3(0, 0.2, 0), atan2(from.x - at.x, from.z - at.z))
	_kept(c, at)
	# (Settled: her body read, the ponies stood up.)
	for i in 60:
		await process_frame
		_shut()
	# (Nor does anypony come to it in the first seconds after waking: that wait is over.)
	ranch.set("_room", 0.0)
	t = 0.0
	var stood := 0.0
	var held := {}
	var games := {}
	var asked := {}
	var next_e := 0.0
	var how := ""
	var other := {}
	var way := []
	if id in ["tide_beach", "ghastly_gorge", "crystal_caves", "deep_everfree"]:
		for q: Vector2 in _node(id).get("TUNNEL"):
			way.append((_node(id).get("MOUTH") as Vector3) + Vector3(q.y, 0, -q.x))
	while stood < STANDS and t < 75.0:
		await process_frame
		t += DT
		how = _begun(id)
		if how != "":
			break
		_shut()
		if Cinematic.is_playing():
			other[_film] = true
		var here := _spot(id)
		at = here if here != Vector3.INF else at
		# (Nothing at the mouth: you walk on in.)
		if stood > 6.0 and not way.is_empty():
			at = way[0]
			if _flat(at, player.global_position) < 1.5 and way.size() > 1:
				way.pop_front()
		var d := Vector2(at.x - player.global_position.x, at.z - player.global_position.z).length()
		var near := d < 4.5
		if near:
			stood += DT
		legs.to(at, 2.0, DT)
		for w: String in _holds():
			if d < 14.0:
				held[w] = snappedf(float(held.get(w, 0.0)) + DT, 0.01)
		var enc: Object = (ranch.get("hunt") as Object).get("encounters")
		for p: Node3D in enc.call("live_others", null):
			if not games.has(p):
				games[p] = true
				print("STP GAME %s: %s's began %.1f m from the spot, you %.1f m from it, after %.0f s" % [c, _id(p), _flat(p.global_position, at), d, t])
		next_e -= DT
		var act: Dictionary = ranch.call("current_interaction")
		# (What a story asks, or a talk: not the board's or the market's own card, which would open over it.)
		if d < 7.0 and int(act.get("kind", 0)) in [Prompt.Kind.KNOCK, Prompt.Kind.TALK] and next_e <= 0.0:
			var said := "%s" % [act.get("text", act.get("label", act.get("kind")))]
			var s: Variant = act.get("subject")
			if s is Node:
				said += " (%s)" % (s as Node).name
			asked[said] = int(asked.get(said, 0)) + 1
			legs.press_e()
			next_e = 2.0
		if (ranch.get("people") as Object).call("is_talking") and fmod(t, 0.7) < DT:
			(ranch.get("people") as Object).call("_on_advanced")
	legs.let_go()
	legs.game.free()
	var d := _flat(player.global_position, at)
	if how != "":
		print("STP %s began after %.1f s (stood there %.1f), %s, at %.1f m, held %s, E %s, films %s" % [c, t, stood, how, d, held, asked, other.keys()])
	elif stood == 0.0:
		print("STP %s NEVER GOT THERE (the probe's legs): %.1f m off, you %s, bumps %s" % [c, d, player.global_position, legs.log.by])
	else:
		bad += 1
		print("STP %s DID NOT BEGIN in %.1f s (stood there %.1f, %.1f m off) | state %s | held %s | E %s | films %s | bumps %s | %s" % [c, t, stood, d,
			_node(id).get("state"), held, asked, other.keys(), legs.log.by, _why()])
	legs = null
	# (The film it began has to be over before the ranch goes: a real quit ends both.)
	# --whole: it plays to its end, up to 75 s of it, with systems/watch/rule_scene.gd looking on.
	var quiet := 0
	var whole := 2250 if "--whole" in OS.get_cmdline_user_args() else 0
	for i in 1800 + whole:
		await process_frame
		_shut()
		quiet = 0 if Cinematic.is_playing() or (ranch.get("people") as Object).call("is_talking") else quiet + 1
		if Cinematic.is_playing() and i >= whole and i % 15 == 0:
			Cinematic.shared(self).skip()
		if (ranch.get("people") as Object).call("is_talking") and i % 15 == 0:
			(ranch.get("people") as Object).call("_on_advanced")
		if quiet > 120:
			break


const GamesScript := preload("res://char_games/registry.gd")
const CharGameScript := preload("res://char_games/char_game.gd")


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _id(p: Node) -> String:
	return str((load("res://actors/player/encounters.gd") as GDScript).call("_pony_id", p))


## Who began the film that is on.
var _film := ""
func _began() -> void:
	_film = ", ".join(get_stack().slice(1, 7).map(func(f: Dictionary) -> String: return "%s:%s" % [String(f.source).get_file(), f.line]).filter(
		func(w: String) -> bool: return not w.begins_with("cinematic")))


func _why() -> String:
	return (load("res://scenes/test/ps_boot.gd") as GDScript).call("why", ranch)


## Each thing that says not now.
func _holds() -> Array:
	var out := []
	if bool(ranch.call("at_a_game")):
		var who := []
		for p: Node3D in ((ranch.get("hunt") as Object).get("encounters") as Object).call("live_others", null):
			who.append(_id(p))
		out.append("a game: " + ", ".join(who))
	if not bool(ranch.call("room_since")) and not bool(ranch.call("_came_for_it")):
		out.append("no room yet (card %s: %s)" % [ranch.call("guide_goal"), (ranch.call("current_objective") as Dictionary).get("words", "")])
	if (ranch.get("people") as Object).call("is_talking"):
		out.append("a talk")
	if not bool(ranch.call("_no_other_menu_open")):
		out.append("a menu")
	if bool(ranch.call("mid_story")):
		out.append("mid story")
	if Cinematic.is_playing():
		out.append("a film")
	if not bool(ranch.call("_free_for_the_end")) and out.is_empty():
		out.append("something else")
	return out


## Whose games never begin by themselves while it waits.
func _kept(c: String, at: Vector3) -> void:
	var ground: Array = ranch.call("_story_ground")
	var shut := []
	var all := 0
	for p: Node in get_nodes_in_group(Pony.BODY_GROUP):
		if not p is Pony or not GamesScript.has_game(StringName(_id(p))):
			continue
		all += 1
		for g: Vector2 in ground:
			var d := g.distance_to(Vector2(p.global_position.x, p.global_position.z))
			if d < 13.0:
				shut.append("%s %.0f" % [_id(p), d])
	print("STP KEPT %s: %d of %d ponies: %s | its own ground kept: %s" % [c, shut.size(), all, shut, ground.any(func(g: Vector2) -> bool: return g.distance_to(Vector2(at.x, at.z)) < 8.0)])
