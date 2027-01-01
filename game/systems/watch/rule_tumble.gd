extends "res://systems/watch/rule.gd"
## TUMBLE IS NEVER IN THE WAY (docs/REPEATS.md 3; owner 2026-12-31: "Tumble never takes the E prompt when another interactable is
## closer, never teleports into the player, never stands in a minigame area").
##   E       hers while something else that takes E is nearer; her name on the card with her out of the picture, or when the
##           key would do nothing
##   jumps   farther in one step than she can run, to a place you see or within NEAR of you; there all at once in your picture
##   body    in you; running at you while you stand
##   games   on the ground of a game being played; between the lens and you

const Interaction := preload("res://world/interaction.gd")
## As fast as she ever runs (companion_follow.gd TOP), and a little for a step that is counted late.
const TOP := 13.0
const LATE := 1.15
const NEAR := 3.0
const SEEN_FAR := 45.0
const IN_YOU := 0.45
const CHARGE := 6.0

var _was := Vector3.INF
var _tick := 0
var _you_was := Vector3.INF
var _shown := false
var _e_t := 0.0
var _e_other := ""


func called() -> String:
	return "tumble"


func look(dt: float) -> void:
	var people: Variant = ranch.get("people")
	var t: Node3D = null
	if is_instance_valid(people) and people is Object:
		t = (people as Object).call("npc", &"tumble")
	if t == null or player == null or not is_instance_valid(player) or not t.is_inside_tree():
		_was = Vector3.INF
		_shown = false
		return
	var now := Engine.get_physics_frames()
	var steps := now - _tick
	_tick = now
	var at := t.global_position
	var you := player.global_position
	var shown := t.is_visible_in_tree() and not Cinematic.is_playing() and not t.has_meta(&"in_scene")
	var cam := player.get_viewport().get_camera_3d()
	if shown and player.is_visible_in_tree():
		if _was != Vector3.INF:
			_moves(t, at, you, steps, cam)
		_e(people, t, at, you, dt, cam)
		# (Time stands still, or a menu lies over the picture: nobody can step aside, and nobody is looking past her. 9 of the
		# soak's 19, 2027-01-01. A talk is no menu: that picture is the one you look at.)
		if not player.get_tree().paused and String(ranch.call("blocking_menu")) in ["", "talk"]:
			_in_the_way(at, you, cam)
		if not bool((people as Object).call("is_talking")):
			_at_a_game(t, at)
	_was = at if shown else Vector3.INF
	_you_was = you
	_shown = shown


static func flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _moves(t: Node3D, at: Vector3, you: Vector3, steps: int, cam: Camera3D) -> void:
	var gone := flat(at, _was)
	var can := TOP * LATE * maxi(steps, 1) / Engine.physics_ticks_per_second + 0.02
	var off := flat(at, you)
	if gone > can:
		var more := {"moved": snappedf(gone, 0.01), "steps": steps, "off_you": snappedf(off, 0.1), "from": _was.snapped(Vector3.ONE * 0.1),
			"leaping": float(t.get(&"_leap_t")) >= 0.0 if t.get(&"_leap_t") != null else false}
		if off < IN_YOU and absf(at.y - you.y) < 1.2:
			watch.bad(self, "Tumble jumped into you", at, more)
		elif off < NEAR:
			watch.bad(self, "Tumble jumped to beside you", at, more)
		elif seen(cam, at) or seen(cam, _was):
			watch.bad(self, "Tumble jumped where you see it", at, more)
	if off < IN_YOU and absf(at.y - you.y) < 1.2:
		watch.bad(self, "Tumble stands in you", at, {"off": snappedf(off, 0.01)}, 0.6)
	if steps > 0 and off < 4.0 and off > 0.2 and gone <= can:
		var secs := float(steps) / Engine.physics_ticks_per_second
		var nearer := (flat(_was, _you_was) - off) / secs
		if nearer > CHARGE and flat(you, _you_was) / secs < 1.0:
			watch.bad(self, "Tumble runs at you", at, {"speed": snappedf(nearer, 0.1), "off": snappedf(off, 0.1),
				"leaping": t.get(&"_leap_t") != null and float(t.get(&"_leap_t")) >= 0.0, "own": snappedf((t as CharacterBody3D).velocity.length(), 0.1) if t is CharacterBody3D else 0.0}, 0.1)


## Is `p` (her whole height) in the picture, and nothing before it?
func seen(cam: Camera3D, p: Vector3) -> bool:
	if cam == null or cam.global_position.distance_to(p) > SEEN_FAR:
		return false
	for up: float in [0.4, 1.4]:
		var to := p + Vector3(0, up, 0)
		if cam.is_position_in_frustum(to):
			var q := PhysicsRayQueryParameters3D.create(cam.global_position, to, CollisionLayers.WORLD)
			if cam.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
				return true
	return false


# --- E -----------------------------------------------------------------------------------------------------------------

func _e(people: Object, _t: Node3D, at: Vector3, you: Vector3, dt: float, cam: Camera3D) -> void:
	var hud := ranch.get_node_or_null(^"HUD")
	var card := String(hud.call("prompt_text")) if hud != null and hud.has_method("prompt_text") else ""
	var called_: String = people.call("_display_name", &"tumble")
	var says := card.ends_with("alk to " + called_)
	var offer: Variant = ranch.get("_on_offer")
	var hers := offer is Dictionary and int((offer as Dictionary).get("kind", 0)) == Interaction.Kind.TALK \
		and String((offer as Dictionary).get("subject", "")) == called_
	if says and not bool(people.call("is_talking")):
		if not hers:
			watch.bad(self, "the card says Tumble and E does nothing", at, {"off": snappedf(flat(at, you), 0.1)}, 0.1)
		if cam != null and not cam.is_position_in_frustum(at + Vector3(0, 0.4, 0)) and not cam.is_position_in_frustum(at + Vector3(0, 1.4, 0)):
			watch.bad(self, "the card says Tumble and she is out of the picture", at, {"off": snappedf(flat(at, you), 0.1)}, 0.1)
	if not hers:
		_e_other = ""
		_e_t = 0.0
		return
	if bool(ranch.call("at_a_game")):
		watch.bad(self, "Tumble has E in a pony's game", at, {}, 0.1)
	# (What else is in reach costs a millisecond to ask, and is asked only while she has the key.)
	_e_t -= dt
	if _e_t <= 0.0:
		_e_t = 0.25
		_e_other = nearer_than_her(flat(at, you), called_)
	if _e_other != "":
		watch.bad(self, "Tumble has E and something else is nearer", at, {"her": snappedf(flat(at, you), 0.1), "other": _e_other}, 0.1)


## What else takes E here and is as near as she is, in a few words, or "".
func nearer_than_her(off: float, called_: String) -> String:
	# (Whoever lives here and could be spoken to from where you stand: the list below names one talker only, and with her on it
	# it never said whom she had kept off it. Review, 2026-12-31.)
	var people: Variant = ranch.get("people")
	if people is Object and people.get("npcs") is Dictionary and people.get("library") != null and player != null:
		var ctx: Dictionary = (people.get("context_provider") as Callable).call()
		for id: StringName in people.get("npcs"):
			var n: Node3D = people.get("npcs")[id]
			if id == &"tumble" or not is_instance_valid(n) or not n.is_visible_in_tree() or bool(people.call("_tags_along", id)) \
					or absf(n.global_position.y - player.global_position.y) > 3.0:
				continue
			var d := flat(n.global_position, player.global_position)
			if d < People.TALK_RADIUS - 0.05 and people.get("library").call("pick", id, ctx) != null:
				return "%s who lives here %.1f" % [id, d]
	for c: Dictionary in ranch.call("interaction_candidates"):
		if int(c.kind) == Interaction.Kind.TALK and String(c.subject) == called_:
			continue
		if float(c.distance) <= off:
			return "%s %s %.1f" % [Interaction.Kind.keys()[int(c.kind)], c.subject, float(c.distance)]
	var act3: Variant = ranch.get("act3")
	if is_instance_valid(act3) and act3 is Object and not (act3.call("nearest") as Dictionary).is_empty():
		return "act3"
	return ""


# --- in the way -------------------------------------------------------------------------------------------------------

func _in_the_way(at: Vector3, you: Vector3, cam: Camera3D) -> void:
	if cam == null:
		return
	var lens := cam.global_position
	var to := you + Vector3(0, 0.9, 0)
	var line := to - lens
	if line.length_squared() < 0.25:
		return
	# (Her body as a post from knee to ears: near enough to the line anywhere along it.)
	for up: float in [0.5, 0.9, 1.3]:
		var p := at + Vector3(0, up, 0)
		var u := (p - lens).dot(line) / line.length_squared()
		if u > 0.05 and u < 0.9 and (lens + line * u).distance_to(p) < 0.42:
			watch.bad(self, "Tumble between the lens and you", at, {"off": snappedf(flat(at, you), 0.1), "moving": snappedf(flat(at, _was) if _was != Vector3.INF else 0.0, 0.01)}, 1.0)
			return


func _at_a_game(t: Node3D, at: Vector3) -> void:
	var g := game_on(ranch, player)
	if g == null or StringName(g.get(&"phase")) != &"play" or bool(g.get(&"won")):
		return
	var mid: Vector3 = g.get(&"_arena_c")
	if mid == Vector3.INF:
		mid = (g.get(&"pony") as Node3D).global_position
	var r := float(g.call("arena_size"))
	if r > 0.0 and flat(at, mid) < r and absf(at.y - mid.y) < 6.0:
		watch.bad(self, "Tumble on the ground of a game", at, {"game": String((g.get_script() as Script).resource_path.get_file().get_basename()),
			"off_middle": snappedf(flat(at, mid), 0.1), "ground": snappedf(r, 0.1), "mode": t.get(&"mode"), "to_go": (t.get(&"walk_route") as Array).size() if t.get(&"walk_route") is Array else 0}, 1.5)


## The pony's game you are in, or null.
static func game_on(ranch_: Node3D, you: Node3D) -> Node3D:
	var hunt: Variant = ranch_.get("hunt")
	if not is_instance_valid(hunt) or not hunt is Object or hunt.get("encounters") == null:
		return null
	var best: Node3D = null
	var near := 30.0
	for g: Variant in ((hunt.get("encounters") as Object).get("_games") as Dictionary).values():
		if g == null or not is_instance_valid(g) or not is_instance_valid(g.get(&"pony")) or bool(g.call("waiting")):
			continue
		var d := flat((g.get(&"pony") as Node3D).global_position, you.global_position)
		if d < near:
			near = d
			best = g
	return best
