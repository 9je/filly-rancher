extends Node3D
## EIGHT SCENES OF THE SHOW, TO COME ACROSS (owner 2026-12-25: "Easter eggs and all sorts of stuff that could really give this
## longevity"; docs/SHOW_MOMENTS.md section 12). They stand where the map had nothing, each does something when touched, nothing leads
## there and nothing counts them. What they look like is off the galleries on mlp.fandom.com, looked at 2026-12-25:
##   tank      "May the Best Pet Win!": the course, the string of pale flags, a tortoise with one hoof over the line while the others are
##             long home. Here he has been at it since the day you saw him, and is a little further every morning. Then he wins, and he
##             has a propeller on his back, a pale one, and goggles; and he takes you up.
##   phoenix   "A Bird in the Hoof": a plucked salmon-pink bird with a hooked beak, coughing feathers; bald; flat on her back; a small
##             gray heap; a white light, and a red bird with wings a yard long. Ours: what is left in the ash every time.
##   night     "Luna Eclipsed": Nightmare Moon in gray stone, reared up on a black rock in the wood, fillies with candy at her hooves.
##             Ours: she is turned to you whenever you have looked away. "The fun has been doubled!"
##   apples, sponges, barrel
##             "Green Isn't Your Color": "Forever!" Pinkie out of an apple stand, out of a blue tub of yellow sponges, to say what
##             becomes of whoever breaks a promise. Ours: a barrel at the end of the world. If she was sent away, it is only apples.
##   stare     "Stare Master": a hen's white head and red comb out of a bush, a teal serpent with bat's wings, red eyes, gray stone. Ours:
##             you are the stone, the first time, and what else is standing there.
##   dizzy     "Wonderbolts Academy": the Dizzitron, a green and violet spiral as high as a house, a gray gear to be strapped in, a red box
##             with a lever. You let go yourself.
##   bats      "Bats!": the apple tree with vampire fruit bats in it, and one that is no bat, wrapped in her wings with a pink curl hanging
##             out. Nights only. If she was sent away, there are three bats.
##   glass     "The Return of Harmony - Part 2": his red and black seat on a hill in violet and pink squares, a glass of chocolate milk on
##             the arm. He drinks the glass, and throws the milk over his shoulder, and it blows up. Nopony sits there.
##
## In the story: finds_seen ([id]), tank_day (the day he set off), phx_tags (how many are in the ash), dizzy_best (meters), night_sweets.

const GameProps := preload("res://world/game_props.gd")
const CrittersScript := preload("res://encounters/critters.gd")
const StageActorScript := preload("res://encounters/stage_actor.gd")
const BarkScript := preload("res://ui/bark.gd")
const SolidScript := preload("res://world/appleloosa.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const DecorScript := preload("res://world/decor_layer.gd")
const WorldStateScript := preload("res://systems/world_state.gd")
const Ground := preload("res://world/open_ground.gd")
const Bat := preload("res://world/flutterbat.gd")
const PumpScript := preload("res://world/pump.gd")

const SEEN := "finds_seen"
## (Pinkie's three places are one find.)
const COUNTED: Array[String] = ["tank", "phoenix", "night", "apples", "stare", "dizzy", "bats", "glass"]
## (None in the middle of one of open_ground.gd's FIELDS: a game is laid out there. Philomena's stand and her prompt were in the
## middle of Maud's, "Maud pie mini game reads random prop", owner 2026-12-24.)
const AT := {"tank": Vector2(101.5, -99.0), "phoenix": Vector2(114.5, 25.0), "night": Vector2(106.5, 45.0), "apples": Vector2(14.0, -63.0),
	"sponges": Vector2(55.0, -68.5), "barrel": Vector2(78.5, -103.5), "stare": Vector2(116.0, -59.5), "dizzy": Vector2(-24.0, -98.5),
	"bats": Vector2(-58.0, 60.0), "glass": Vector2(-114.5, 31.0)}
## Which way each looks (props look to +z).
const YAW := {"tank": 0.0, "phoenix": -1.2, "night": -1.57, "apples": 0.4, "sponges": -0.6, "barrel": 2.0, "stare": -1.9, "dizzy": 0.0, "bats": 0.0,
	"glass": 1.3}
## In the morning they are gone, but not from before your nose (the foot of the tree out of the picture, and she still in it).
const LEAVES := 20.0
const REACH := {"tank": 1.8, "phoenix": 2.6, "night": 2.9, "apples": 2.6, "sponges": 2.6, "barrel": 2.4, "stare": 4.2, "dizzy": 3.2, "bats": 2.9, "glass": 2.6}
const PAY := 25
const NEAR := 45.0
const FAR := 58.0

var odd: Node3D
var ranch: Node3D
var player: CharacterBody3D
var up := {}
var us := 0
## How long each took to put up (the probe asks).
var stood_us := {}
var _busy := {}
var _token := 0
var _n := {}
var _day := -1
var _phase := 0
var _t := 0.0


func setup(odd_: Node3D) -> void:
	name = "ShowFinds"
	odd = odd_
	ranch = odd.get("ranch")
	player = odd.get("player")
	set_process(false)
	set_physics_process(false)


func story() -> Object:
	return ranch.call("get_story")


func g(p: Vector2, lift := 0.0) -> Vector3:
	var v: Vector3 = odd.call("_g", p)
	return v + Vector3(0, lift, 0)


func far(p: Vector3) -> float:
	return Vector2(p.x - player.global_position.x, p.z - player.global_position.z).length()


func snd(file: String, at: Vector3, db := 0.0, tone := 1.0) -> void:
	odd.call("_snd", file, at, db, tone)


func say(over: Node3D, text: String, secs := 2.4) -> void:
	odd.call("_say", over, text, secs)


func gone(id: StringName) -> bool:
	return (ranch.call("_not_in_the_wild") as Array).any(func(s: Variant) -> bool: return StringName(str(s)) == id)


func after(secs: float, on: Node, what: Callable) -> void:
	var tw := on.create_tween()
	tw.tween_interval(secs)
	tw.tween_callback(what)


func hold(id: String, secs: float) -> void:
	# (Two at once: the later one counts.)
	_token += 1
	var mine := _token
	_busy[id] = mine
	get_tree().create_timer(secs, false).timeout.connect(func() -> void:
		if _busy.get(id) is int and int(_busy[id]) == mine:
			_busy.erase(id))


## Those met, by the places they stand.
func found_ids() -> Array:
	var got: Array = story().call("get_var", SEEN, []) if story() != null else []
	return got + ["sponges", "barrel"] if got.has("apples") else got


## The first time each is met.
func found(id: String) -> void:
	var s := story()
	var got: Array = s.call("get_var", SEEN, [])
	if id in ["sponges", "barrel"]:
		id = "apples"
	if got.has(id):
		return
	s.call("set_var", SEEN, got + [id])
	var odd := get_parent()
	if odd != null and odd.has_method("counted"):
		odd.call("counted")
	else:
		pay(PAY)


func pay(bits: int) -> void:
	(ranch.get("_economy") as Object).call("grant", bits)
	ranch.call("_toast", "+%d bits" % bits)


func times(id: String) -> int:
	_n[id] = int(_n.get(id, 0)) + 1
	return int(_n[id]) - 1


## Seen by the lens there is.
func watched(p: Vector3) -> bool:
	var cam := get_viewport().get_camera_3d()
	return cam != null and cam.is_position_in_frustum(p + Vector3(0, 1.5, 0))


# --- up and down ---------------------------------------------------------------------------------------------------------------------

func _wanted(id: String) -> bool:
	return id != "bats" or _phase == WorldStateScript.Phase.NIGHT and int(_n.get("bats_day", -1)) != _day


## One of them a turn.
func tick(phase: int, day: int) -> void:
	_phase = phase
	if day != _day:
		_day = day
		for k: String in ["night", "stare"]:
			_n.erase(k)
	if player == null or not player.is_inside_tree():
		return
	for id: String in AT:
		var d := far(Vector3(AT[id].x, 0, AT[id].y))
		if up.has(id):
			if not _busy.has(id) and _rider != id and (d > FAR or not _wanted(id) and d > LEAVES and not watched(g(AT[id]))):
				if is_instance_valid(up[id]):
					(up[id] as Node).queue_free()
				up.erase(id)
				set_process(not up.is_empty() or _view_t >= 0.0)
				return
		elif d < NEAR and _wanted(id) and not Cinematic.is_playing():
			if id == "bats" and not _she_is_ready(&"fluttershy") or id in ["apples", "sponges", "barrel"] and not _she_is_ready(&"pinkiepie"):
				continue
			var c := Time.get_ticks_usec()
			_stand(id)
			stood_us[id] = Time.get_ticks_usec() - c
			return


## Read ahead, so that nopony waits for her body when she comes out. (True as well when she never will.)
func _she_is_ready(id: StringName) -> bool:
	return gone(id) or StageActorScript.may_stand(id)


func _stand(id: String) -> void:
	var n := Node3D.new()
	n.name = id
	add_child(n)
	up[id] = n
	n.global_position = g(AT[id])
	n.rotation.y = YAW[id]
	n.add_to_group(&"small_thing")
	match id:
		"tank":
			_tank_up(n)
		"phoenix":
			_phoenix_up(n)
		"night":
			_night_up(n)
		"apples":
			solid(n, &"find_stall")
		"sponges":
			solid(n, &"find_sponges")
		"barrel":
			solid(n, &"barrel")
		"stare":
			_stare_up(n)
		"dizzy":
			_dizzy_up(n)
		"bats":
			_bats_up(n)
		"glass":
			_glass_up(n)
	set_process(true)


func solid(n: Node3D, id: StringName) -> Node3D:
	var p := GameProps.make(id)
	p.name = "Prop"
	n.add_child(p)
	SolidScript.solid(p, LayersScript.PROPS)
	return p


## (Looked up once.)
func part(n: Node, called: String) -> Node3D:
	if not n.has_meta(called):
		n.set_meta(called, n.find_child(called + "*", true, false))
	return n.get_meta(called) as Node3D


# --- E ---------------------------------------------------------------------------------------------------------------------------------

func at_hand(p: Vector3) -> String:
	for id: String in up:
		if _busy.has(id) or not is_instance_valid(up[id]):
			continue
		var at := place(id)
		if Vector2(at.x - p.x, at.z - p.z).length() < float(REACH[id]):
			return id
	return ""


func place(id: String) -> Vector3:
	var n := up[id] as Node3D
	match id:
		"tank":
			return (n.get_node(^"Tank") as Node3D).global_position
		"dizzy":
			return n.to_global(Vector3(2.0, 0, 1.7))
		"glass":
			return n.to_global(Vector3(0, 0, 1.0))
		"bats":
			return n.to_global(Vector3(0, 0, UNDER.z + 0.5))
	return n.global_position


func word(id: String) -> String:
	match id:
		"tank":
			return "hold on" if _flies() else "cheer him on"
		"phoenix":
			return ["ask her how she is", "", "", "bow"][_phx]
		"night":
			return "leave a candy" if int(_n.get("night", 0)) < SWEETS else ""
		"apples":
			return "take an apple"
		"sponges":
			return "take a sponge"
		"barrel":
			return "look inside"
		"stare":
			return "stare back" if _bird == 1 else ""
		"dizzy":
			return "strap in"
		"bats":
			return "look up" if _woken < 2 else ""
		"glass":
			return ["drink it", "throw it away", ""][_milk]
	return ""


func offer(p: Vector3) -> String:
	if _rider != "":
		return "let go" if _rider == "dizzy" and _spin > 1.2 and not _thrown else ""
	var id := at_hand(p)
	return "" if id == "" else word(id)


func use() -> bool:
	if _rider == "dizzy":
		if _spin > 1.2 and not _thrown:
			_let_fly()
		return true
	if _rider != "":
		return true
	var id := at_hand(player.global_position)
	if id == "" or word(id) == "":
		return false
	var n := up[id] as Node3D
	match id:
		"tank":
			_cheer(n)
		"phoenix":
			_ask_her(n)
		"night":
			_candy(n)
		"apples", "sponges", "barrel":
			_forever(id, n)
		"stare":
			_stare()
		"dizzy":
			_strap_in(n)
		"bats":
			_look_up(n)
		"glass":
			_drink(n)
	found(id)
	return true


# --- held by something ----------------------------------------------------------------------------------------------------------------

## What has you: "" nothing.
var _rider := ""
var _ride_t := 0.0
var _hurry := 0.0
var _ride_from := Vector3.ZERO
var _lens: Camera3D


func _take(id: String) -> void:
	_rider = id
	_ride_t = 0.0
	_hurry = 0.0
	_ride_from = player.global_position
	set_physics_process(true)


func _put_down(at: Vector3) -> void:
	if _rider == "dizzy":
		_lens_off()
	_rider = ""
	_thrown = false
	player.call("carry_to", at, true)
	player.call("let_go")
	set_physics_process(false)


# --- seen from the side ---------------------------------------------------------------------------------------------------------------
# The one behind you has your own mane in front of a tortoise. So for as long as it lasts, or till you take a step, it is looked
# at from where both of you are in it.

const EASE_IN := 0.55
const STEPS: Array[StringName] = [&"move_forward", &"move_back", &"move_left", &"move_right"]
var _view_t := -1.0
var _view_secs := 0.0
var _view_to := Transform3D.IDENTITY
var _view_from := Transform3D.IDENTITY


func _own_lens() -> Camera3D:
	return (((ranch.get("hunt") as Object).get("encounters") as Object).get("rig") as Object).call("get_camera") as Camera3D


func _lens_off() -> void:
	_view_t = -1.0
	if is_instance_valid(_lens):
		var was := _lens.current
		_lens.queue_free()
		if was:
			_own_lens().make_current()
	_lens = null
	set_process(not up.is_empty())


## `p`: what it is of; `far_off` and `high`: how it is looked at; `toward`: how much of you is in it (0.5: halfway between).
func view(p: Vector3, secs: float, far_off: float, high: float, toward := 0.3, first := 1.45, also := Vector3.INF) -> void:
	var mine := _own_lens()
	if _rider == "dizzy" or Cinematic.is_playing() or not (mine.current or is_instance_valid(_lens)):
		return
	var her := player.global_position + Vector3(0, 0.9, 0)
	var at := p.lerp(her, toward)
	var way := (p - her) * Vector3(1, 0, 1)
	way = way.normalized() if way.length() > 0.2 else -mine.global_basis.z
	var space := player.get_world_3d().direct_space_state
	# On the side the lens is on already, if it is free there.
	var side := signf(way.cross(mine.global_position - her).y)
	side = side if side != 0.0 else 1.0
	var best := Vector3.INF
	var most := 0.0
	for turn: float in [first, 1.45, 1.1, -1.45, -1.1, 1.8, -1.8, 2.3, -2.3]:
		var to := at + way.rotated(Vector3.UP, PI - turn * side) * far_off
		to.y = maxf(at.y + high, g(Vector2(to.x, to.z)).y + 0.5)
		var q := PhysicsRayQueryParameters3D.create(at, to, LayersScript.WORLD | LayersScript.CANOPY, [player.get_rid()])
		q.hit_from_inside = false
		var hit := space.intersect_ray(q)
		var clear := 1.0 if hit.is_empty() else at.distance_to(hit.position) / at.distance_to(to)
		if also != Vector3.INF:
			q.from = also
			if not space.intersect_ray(q).is_empty():
				clear *= 0.6
		if clear > most + 0.05:
			most = clear
			best = at.lerp(to, clear if clear == 1.0 else maxf(0.45, clear - 0.12))
		if most == 1.0:
			break
	if best != Vector3.INF:
		_to_lens(best, at, secs)


## The same, from the first of `spots` that sees all of `sees`; false (and nothing moves) when none does. `cut`: at once.
func view_from(spots: Array[Vector3], at: Vector3, sees: Array[Vector3], secs: float, cut := false) -> bool:
	if _rider != "" or Cinematic.is_playing() or not (_own_lens().current or is_instance_valid(_lens)):
		return false
	var space := player.get_world_3d().direct_space_state
	for s in spots:
		if s.y < g(Vector2(s.x, s.z)).y + 0.4 or not sees.all(func(p: Vector3) -> bool:
				return space.intersect_ray(PhysicsRayQueryParameters3D.create(s, p, LayersScript.WORLD | LayersScript.CANOPY, [player.get_rid()])).is_empty()):
			continue
		_to_lens(s, at, secs)
		if cut:
			_view_from = _view_to
			_lens.global_transform = _view_to
		return true
	return false


## Enough of it: back to her own.
func view_done() -> void:
	if _view_t >= 0.0:
		_view_secs = minf(_view_secs, _view_t)


func _to_lens(best: Vector3, at: Vector3, secs: float) -> void:
	var mine := _own_lens()
	set_process(true)
	_view_from = mine.global_transform if _lens == null else _lens.global_transform
	_view_to = Transform3D(Basis.looking_at(at - best, Vector3.UP), best)
	if not is_instance_valid(_lens):
		_lens = Camera3D.new()
		_lens.fov = mine.fov
		_lens.near = mine.near
		add_child(_lens)
		_lens.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		_lens.global_transform = _view_from
	_lens.make_current()
	_view_t = 0.0
	_view_secs = secs


func _look_on(delta: float) -> void:
	_view_t += delta
	if not is_instance_valid(_lens) or not is_instance_valid(player):
		_view_t = -1.0
		return
	if Cinematic.is_playing():
		_lens_off()
		return
	if _view_t < _view_secs and _view_t > 0.4 and _rider == "" and STEPS.any(func(a: StringName) -> bool: return Input.is_action_pressed(a)):
		_view_secs = _view_t
	var out := _view_t - _view_secs
	var k := smoothstep(0.0, 1.0, _view_t / EASE_IN)
	_lens.global_transform = _view_from.interpolate_with(_view_to, k)
	if out > 0.0:
		var mine := _own_lens()
		_lens.global_transform = _lens.global_transform.interpolate_with(mine.global_transform, smoothstep(0.0, 1.0, out / 0.4))
		if out >= 0.4:
			_lens_off()


func _exit_tree() -> void:
	if _rider != "" and is_instance_valid(player) and player.is_inside_tree():
		player.call("let_go")


func _physics_process(delta: float) -> void:
	if _rider == "":
		return
	if not up.has(_rider) or not is_instance_valid(up[_rider]) or Cinematic.is_playing():
		_put_down(_ride_from)
		return
	_ride_t += delta
	match _rider:
		"tank":
			_aloft(delta)
		"dizzy":
			_whirl(delta)
		"stare":
			_stoned()


# --- the race ---------------------------------------------------------------------------------------------------------------------------

const COURSE := 7.0
const A_DAY := 1.15
const FLIGHT := 9.0
## (No wider: south of z -102 is the way into the crystal caves, and she was in them, in the air.)
const ROUND := 3.9
var _step := 0.0
var _gait := 0.0
var _spurt := 0.0


func _tank_days() -> int:
	var s := story()
	if int(s.call("get_var", "tank_day", -1)) < 0:
		s.call("set_var", "tank_day", _day)
	return maxi(0, _day - int(s.call("get_var", "tank_day", _day)))


## How far along he is this morning, on his own.
static func got_to(days: int) -> float:
	return minf(0.35 + A_DAY * days, COURSE + 0.6)


func _flies() -> bool:
	return got_to(_tank_days()) > COURSE


func _tank_up(n: Node3D) -> void:
	n.add_child(GameProps.make(&"find_course"))
	var t := GameProps.make(&"find_tank")
	t.name = "Tank"
	n.add_child(t)
	var won := _flies()
	for k: String in ["Rig", "Rotor", "Goggles"]:
		part(t, k).visible = won
	_spurt = 0.0
	_step = got_to(_tank_days())
	_tank_at(n, t)


func _tank_at(n: Node3D, t: Node3D) -> void:
	var p := n.to_global(Vector3(0.35, 0, _step))
	t.global_position = g(Vector2(p.x, p.z))
	if story().call("has_flag", "tank_won") == false and _step > COURSE and _flies():
		story().call("set_flag", "tank_won")


## He goes in. He comes out. He gives it all he has.
func _cheer(n: Node3D) -> void:
	var t := n.get_node(^"Tank") as Node3D
	if _flies():
		_go_up(t)
		return
	hold("tank", 4.6)
	view(t.global_position + Vector3(0, 0.35, 0), 4.5, 3.1, 0.55, 0.3)
	var head := part(t, "Head")
	var home := head.position
	snd("camp/twig", t.global_position, -8.0, 0.7)
	var tw := t.create_tween()
	tw.tween_property(head, "position", home + Vector3(0, -0.05, -0.24), 0.08)
	tw.parallel().tween_property(t, "scale", Vector3(1.06, 0.86, 1.06), 0.08)
	tw.tween_property(t, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.7)
	tw.tween_property(head, "position", home, 0.7).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(0.35)
	var k := times("tank") % 3
	if _step + 0.3 > COURSE - 0.12:
		k = 0
	tw.tween_callback(func() -> void:
		if k == 0:
			say(t, "...", 1.4)
			return
		# A sprint. It is a hoof's breadth.
		_spurt = 1.5
		CrittersScript.smoke(self, t.global_position - t.global_basis.z * 0.4, 4, 0.1, Color("e9dcc0"), -t.global_basis.z * 0.6, 0.8)
		snd("derpy/whoosh_by", t.global_position, -14.0, 1.5)
		if k == 2:
			after(1.6, t, func() -> void: say(t, "*huff*", 1.4)))


## The propeller, and you by his hind legs, once round over the field.
func _go_up(t: Node3D) -> void:
	hold("tank", FLIGHT + 1.5)
	snd("wind/lift", t.global_position, -8.0)
	_take("tank")


func _aloft(delta: float) -> void:
	var n := up["tank"] as Node3D
	var t := n.get_node(^"Tank") as Node3D
	var home := n.to_global(Vector3(0.35, 0, _step))
	home = g(Vector2(home.x, home.z))
	# (Enough of it: a jump, and he hurries home.)
	if Input.is_action_just_pressed(&"jump"):
		_hurry = 1.0
	_ride_t += delta * 2.0 * _hurry
	var k := clampf(_ride_t / FLIGHT, 0.0, 1.0)
	var high := 5.2 * smoothstep(0.08, 0.35, k) * (1.0 - smoothstep(0.72, 0.98, k)) + 0.3 * smoothstep(0.03, 0.08, k)
	var a := TAU * smoothstep(0.12, 0.9, k)
	var round := Vector3(sin(a), 0, cos(a) - 1.0) * ROUND
	var at := home + round
	at.y = g(Vector2(at.x, at.z)).y + high
	t.global_position = at + Vector3(0, 2.02 * minf(1.0, k / 0.05), 0)
	t.global_rotation.y = n.global_rotation.y + a + PI * 0.5 * sin(k * PI)
	t.rotation.z = 0.05 * sin(_ride_t * 5.0)
	part(t, "Rotor").rotation.y += 0.55
	player.call("carry_to", _ride_from.lerp(at + Vector3(0.9 * smoothstep(0.8, 1.0, k), 0, 0), smoothstep(0.0, 0.07, k)), true)
	player.call("carried_facing", t.global_rotation.y + PI, 0.1 * sin(_ride_t * 4.0), &"struggle" if high > 0.8 else &"")
	if k >= 1.0:
		t.global_rotation = Vector3(0, n.global_rotation.y, 0)
		# (He was over your head: down beside you, not there between two frames.)
		t.create_tween().tween_property(t, "global_position", home, 0.7).set_trans(Tween.TRANS_SINE)
		_put_down(g(Vector2(at.x, at.z)) + Vector3(0.9, 0.05, 0))
		say(t, "...", 1.6)


func _walk_him(delta: float) -> void:
	var n := up["tank"] as Node3D
	var t := n.get_node(^"Tank") as Node3D
	if _rider == "tank":
		return
	var quick := _spurt > 0.0
	_spurt = maxf(0.0, _spurt - delta)
	var going := quick or _step < got_to(_tank_days()) + 0.5 and _step < COURSE - 0.1 and fposmod(_t, 7.0) < 2.4 and not _busy.has("tank")
	if going:
		_gait += delta * (15.0 if quick else 2.2)
		_step = minf(_step + delta * (0.16 if quick else 0.02), COURSE - 0.1 if not _flies() else 99.0)
		_tank_at(n, t)
	for i in 4:
		var l := part(t, "Leg%d" % i)
		l.rotation.x = lerpf(l.rotation.x, 0.42 * sin(_gait + PI * float(i in [0, 3])) if going else 0.0, 1.0 - exp(-delta * 8.0))
	var head := part(t, "Head")
	if not _busy.has("tank"):
		var to := t.to_local(player.global_position)
		var near := far(t.global_position) < 6.0
		head.rotation.y = lerpf(head.rotation.y, clampf(atan2(to.x, to.z), -0.7, 0.7) if near else 0.0, 1.0 - exp(-delta * 1.6))
	(part(t, "Goggles")).rotation = head.rotation
	part(t, "Goggles").position = head.position


# --- the bird ---------------------------------------------------------------------------------------------------------------------------

const PERCH := 0.98
const TAGS_MOST := 5
## 0 poorly, 1 on her way down, 2 ash, 3 herself again.
var _phx := 0
var _phx_day := -1


func _phoenix_up(n: Node3D) -> void:
	n.add_child(GameProps.make(&"find_perch"))
	if _phx_day != _day:
		_phx = 0
	_n.erase("cough")
	if _phx == 0:
		var b := GameProps.make(&"find_sick")
		b.name = "Bird"
		n.add_child(b)
		b.position.y = PERCH
	else:
		_phx = 3
		var b := GameProps.make(&"find_phoenix")
		b.name = "Bird"
		n.add_child(b)
		_sit_up(b)
	GameProps.uncut(n)
	_tags(n)


## In the ash of every time before: one of their tags, and its cord is burnt.
func _tags(n: Node3D) -> void:
	for i in mini(TAGS_MOST, int(story().call("get_var", "phx_tags", 0))):
		if n.has_node("Tag%d" % i):
			continue
		var t := GameProps.make(&"sun_tag")
		t.name = "Tag%d" % i
		n.add_child(t)
		var a := 0.5 + i * 1.1
		var p := n.to_global(Vector3(sin(a) * (0.75 + 0.1 * (i % 2)), 0, 0.35 + cos(a) * 0.5))
		t.global_position = g(Vector2(p.x, p.z), 0.03)
		t.rotation = Vector3(-1.45, a * 2.0, 0)


func _sit_up(b: Node3D) -> void:
	b.position = Vector3(0, PERCH + 0.3, 0)
	b.rotation.x = -0.75
	part(b, "WingL").rotation = Vector3(0.0, -1.15, -0.35)
	part(b, "WingR").rotation = Vector3(0.0, 1.15, 0.35)


func _ask_her(n: Node3D) -> void:
	var b := n.get_node(^"Bird") as Node3D
	if _phx == 3:
		hold("phoenix", 2.6)
		view(b.global_position + Vector3(0, 0.3, 0), 2.6, 3.0, 0.3, 0.4)
		snd("fluttershy/chirps", b.global_position, -4.0, 0.7)
		var bow := b.create_tween()
		bow.tween_property(b, "rotation:x", 0.1, 0.4).set_trans(Tween.TRANS_SINE)
		bow.tween_interval(0.7)
		bow.tween_property(b, "rotation:x", -0.75, 0.5).set_trans(Tween.TRANS_SINE)
		return
	var k := times("cough")
	if k < 2:
		hold("phoenix", 2.0)
		view(b.global_position + Vector3(0, 0.35, 0), 2.6, 3.0, 0.25, 0.3)
		_cough(n, b, 2 + 2 * k)
		if k == 1:
			after(1.2, b, func() -> void: say(b, "...*hck*", 1.2))
		return
	_burn(n, b)


func _cough(n: Node3D, b: Node3D, feathers: int) -> void:
	snd("camp/bin_1", b.global_position, -16.0, 1.9)
	snd("visits/hmph", b.global_position, -4.0, 1.7)
	say(b, "*KOFF*", 1.0)
	var neck := part(b, "Neck")
	var tw := neck.create_tween()
	for i in 3:
		tw.tween_property(neck, "rotation:x", 0.75, 0.07)
		tw.tween_property(neck, "rotation:x", 0.0, 0.16)
	for i in feathers:
		_feather(n, b.global_position + Vector3(0, 0.4, 0), 0.1 * i)


func _feather(n: Node3D, from: Vector3, late := 0.0) -> void:
	var f := GameProps.make(&"find_plume")
	n.add_child(f)
	f.global_position = from
	f.visible = false
	var a := randf() * TAU
	var to := g(Vector2(from.x + sin(a) * randf_range(0.5, 1.2), from.z + cos(a) * randf_range(0.5, 1.2)), 0.02)
	var tw := f.create_tween()
	tw.tween_interval(late)
	tw.tween_callback(f.show)
	tw.tween_method(func(q: float) -> void:
		f.global_position = from.lerp(to, q) + Vector3(sin(q * 8.0) * 0.22, 0.35 * sin(minf(q * 4.0, 1.0) * PI * 0.5) * (1.0 - q), cos(q * 7.0) * 0.16 * (1.0 - q))
		f.rotation = Vector3(0.6 * sin(q * 9.0) * (1.0 - q), a + q * 2.0, 0.5 * cos(q * 7.0) * (1.0 - q)), 0.0, 1.0, randf_range(1.8, 2.6))
	tw.tween_interval(24.0)
	tw.tween_property(f, "scale", Vector3.ONE * 0.01, 0.3)
	tw.tween_callback(f.queue_free)


## The last feather. She stiffens, goes over, and is gone in a flame; and for a while it is only that. Then not.
func _burn(n: Node3D, b: Node3D) -> void:
	_phx = 1
	_phx_day = _day
	hold("phoenix", 17.0)
	var foot := n.to_global(Vector3(0.0, 0, 0.62))
	foot = g(Vector2(foot.x, foot.z))
	view(b.global_position + Vector3(0, 0.3, 0), 15.6, 5.4, 0.9, 0.2)
	var neck := part(b, "Neck")
	snd("derpy/fall_whistle", b.global_position, -10.0, 1.2)
	_feather(n, b.global_position + Vector3(0, 0.8, 0))
	var from := b.global_position
	var tw := b.create_tween()
	tw.tween_property(neck, "rotation:x", -0.7, 0.5).set_trans(Tween.TRANS_BACK)
	tw.tween_interval(0.9)
	tw.tween_method(func(q: float) -> void:
		b.global_position = from.lerp(foot + Vector3(0, 0.15, 0), q) + Vector3(0, 0.55 * 4.0 * q * (1.0 - q), 0)
		b.rotation.x = -1.6 * q, 0.0, 1.0, 0.6)
	tw.tween_callback(func() -> void:
		snd("derpy/rump_thud", foot, -8.0, 1.5))
	tw.tween_interval(1.0)
	tw.tween_callback(func() -> void:
		snd("camp/light", foot, 2.0, 0.7)
		var fire := GameProps.make(&"find_flame")
		n.add_child(fire)
		fire.global_position = foot
		var ft := fire.create_tween()
		ft.tween_method(func(q: float) -> void:
			var s := 1.5 * sin(minf(1.0, q * 3.0) * PI * 0.5) * (1.0 - smoothstep(0.75, 1.0, q))
			fire.scale = Vector3(s, s * (1.0 + 0.16 * sin(q * 60.0)), s) + Vector3.ONE * 0.01
			fire.rotation.y = q * 9.0, 0.0, 1.0, 1.5)
		ft.tween_callback(fire.queue_free))
	tw.tween_interval(0.55)
	tw.tween_callback(func() -> void:
		b.queue_free()
		var ash := GameProps.make(&"find_ash")
		ash.name = "Ash"
		n.add_child(ash)
		ash.global_position = foot
		_phx = 2)
	var on := n.create_tween()
	on.tween_interval(9.4)
	on.tween_callback(_rise.bind(n, foot))


func _rise(n: Node3D, foot: Vector3) -> void:
	snd("rainbow/pulse", foot, 0.0, 1.2)
	snd("ursa/stars", foot, -4.0, 1.3)
	var ash := n.get_node_or_null(^"Ash") as Node3D
	var burst := GameProps.make(&"find_burst")
	n.add_child(burst)
	burst.global_position = foot + Vector3(0, 0.5, 0)
	burst.scale = Vector3.ONE * 0.05
	var bt := burst.create_tween()
	bt.tween_property(burst, "scale", Vector3.ONE * 4.2, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	bt.parallel().tween_property(burst, "rotation:y", 1.0, 0.9)
	bt.tween_property(burst, "scale", Vector3.ONE * 0.01, 0.4).set_ease(Tween.EASE_IN)
	bt.tween_callback(burst.queue_free)
	if ash != null:
		ash.create_tween().tween_property(ash, "scale", Vector3(1.2, 0.3, 1.2), 0.3)
	var b := GameProps.make(&"find_phoenix")
	b.name = "Phoenix"
	n.add_child(b)
	b.global_position = foot + Vector3(0, 0.5, 0)
	b.scale = Vector3.ONE * 0.1
	CrittersScript.sparks(n, foot + Vector3(0, 1.0, 0), 14, 2.6)
	var perch := n.to_global(Vector3(0, PERCH + 0.3, 0))
	var middle := n.global_position
	var tw := b.create_tween()
	tw.tween_property(b, "scale", Vector3.ONE * 1.25, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# Up out of it, twice round over your head, and down.
	tw.tween_method(func(q: float) -> void:
		var a := q * TAU * 2.0
		var r := 3.4 * sin(clampf(q * 1.25, 0.0, 1.0) * PI)
		var p := middle + n.global_basis * Vector3(sin(a) * r, 1.2 + 3.6 * sin(minf(1.0, q * 1.15) * PI * 0.62), 0.62 * (1.0 - q) + (cos(a) - 1.0) * r * 0.5)
		if q > 0.85:
			p = p.lerp(perch, smoothstep(0.85, 1.0, q))
		# (From where it is, in the light: it began a yard off, between two frames.)
		p = (foot + Vector3(0, 0.5, 0)).lerp(p, smoothstep(0.0, 0.07, q))
		var way := p - b.global_position
		if way.length() > 0.01 and q < 0.93:
			b.global_basis = Basis.looking_at(-way.normalized(), Vector3.UP).scaled(Vector3.ONE * 1.25)
		b.global_position = p
		var w := sin(q * 58.0) * 0.6
		part(b, "WingL").rotation.z = -w
		part(b, "WingR").rotation.z = w, 0.0, 1.0, 5.2)
	tw.tween_callback(func() -> void:
		b.name = "Bird"
		b.rotation = Vector3.ZERO
		b.scale = Vector3.ONE
		_sit_up(b)
		_phx = 3
		var s := story()
		s.call("set_var", "phx_tags", mini(TAGS_MOST, int(s.call("get_var", "phx_tags", 0)) + 1))
		_tags(n)
		if ash != null and is_instance_valid(ash):
			ash.queue_free()
		snd("fluttershy/chirps", b.global_position, -2.0, 0.7))


func _ail(delta: float) -> void:
	var n := up["phoenix"] as Node3D
	var b := n.get_node_or_null(^"Bird") as Node3D
	if b == null:
		return
	if _phx == 0:
		b.rotation.z = 0.05 * sin(_t * 1.7)
		var neck := part(b, "Neck")
		if not _busy.has("phoenix"):
			neck.rotation.z = 0.12 * sin(_t * 1.1)
			var was := fposmod(_t - delta, 6.5)
			if fposmod(_t, 6.5) < was and far(b.global_position) < 16.0:
				_feather(n, b.global_position + Vector3(0, 0.4, 0))
				neck.create_tween().tween_property(neck, "rotation:x", 0.0, 0.35).from(0.6)
				snd("visits/hmph", b.global_position, -12.0, 1.8)


# --- the statue --------------------------------------------------------------------------------------------------------------------------

const SWEETS := 6
const TONES := {"coat": Color(0.40, 0.40, 0.46), "hair": Color(0.27, 0.27, 0.33), "line": Color(0.13, 0.13, 0.18), "armor": Color(0.55, 0.55, 0.62), "eye": Color(0.68, 0.68, 0.74)}
static var _stone_mats := {}


## What is no prop, drawn once behind the loading screen (systems/shader_warmup.gd), and kept.
static var _kept: Mesh
static var _folk: GDScript


static func warm(into: Node3D) -> void:
	var her := Node3D.new()
	into.add_child(her)
	her.add_child(_statue())
	her.position = Vector3(0, 0.4, -9.0)
	var ball := MeshInstance3D.new()
	ball.mesh = SphereMesh.new()
	ball.material_override = _glow_mat(Color("b8f4ff"))
	into.add_child(ball)
	ball.position = Vector3(1.5, 0.4, -9.0)
	_edges(her, 0.5)
	var wing := Bat.wing(1.0)
	into.add_child(wing)
	wing.position = Vector3(-1.5, 0.4, -9.0)


static func _edges(body: Node3D, k: float) -> void:
	if _folk == null:
		_folk = load("res://world/gala_folk.gd")
	_folk.call("edges", body, k)


static func _statue() -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = "Her"
	if _kept == null:
		_kept = load("res://assets/models/finds/nightmare.res")
	m.mesh = _kept
	for i in m.mesh.get_surface_count():
		var tone := (m.mesh as ArrayMesh).surface_get_name(i)
		if not _stone_mats.has(tone):
			_stone_mats[tone] = DecorScript._stone(TONES[tone])
		m.set_surface_override_material(i, _stone_mats[tone])
	return m


func _night_up(n: Node3D) -> void:
	solid(n, &"find_night_rock")
	var m := _statue()
	n.add_child(m)
	m.position = Vector3(0, 0.76, 0.2)
	m.scale = Vector3.ONE * 1.28
	m.rotation.y = PI
	var heap := GameProps.make(&"find_candy")
	heap.name = "Heap"
	n.add_child(heap)
	var p := n.to_global(Vector3(0.15, 0, 1.75))
	heap.global_position = g(Vector2(p.x, p.z), 0.01)
	_show_heap(n)


func _show_heap(n: Node3D) -> void:
	var k := int(_n.get("night", 0))
	for i in SWEETS:
		part(n.get_node(^"Heap"), "S%d" % i).visible = i < k


func _candy(n: Node3D) -> void:
	if not bool((ranch.get("_economy") as Object).call("spend", 1)):
		return
	var k := times("night")
	hold("night", 1.0)
	var heap := n.get_node(^"Heap") as Node3D
	_show_heap(n)
	var s := part(heap, "S%d" % k)
	s.scale = Vector3.ONE * 0.2
	s.create_tween().tween_property(s, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	snd("visits/bunny_hop", heap.global_position, -6.0, 1.2 + 0.08 * k)
	if k == SWEETS - 1:
		_doubled(n, heap)


## Lightning, two eyes, her voice, and there is twice as much of it.
func _doubled(n: Node3D, heap: Node3D) -> void:
	hold("night", 7.0)
	view(n.global_position + Vector3(0, 2.1, 0), 5.6, 6.0, -0.9, 0.3)
	var her := n.get_node(^"Her") as MeshInstance3D
	var tw := n.create_tween()
	tw.tween_interval(1.1)
	tw.tween_callback(func() -> void:
		snd("show/thunder", n.global_position, 2.0, 0.8)
		get_tree().call_group(CameraRig.LENS_GROUP, &"add_trauma", 0.6)
		_eyes_lit(her, true)
		BarkScript.pop(n, "THE FUN HAS BEEN DOUBLED!", 3.0))
	tw.tween_interval(0.9)
	tw.tween_callback(func() -> void:
		for x: float in [-1.25, 1.3]:
			var more := GameProps.make(&"find_candy")
			n.add_child(more)
			var p := n.to_global(Vector3(x, 0, 1.75))
			more.global_position = g(Vector2(p.x, p.z), 0.01)
			more.scale = Vector3.ONE * 0.1
			more.create_tween().tween_property(more, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			CrittersScript.sparks(n, more.global_position + Vector3(0, 0.4, 0), 8, 1.2)
		snd("visits/tada", heap.global_position, -4.0, 0.8)
		pay(12))
	tw.tween_interval(3.0)
	tw.tween_callback(func() -> void: _eyes_lit(her, false))


func _eyes_lit(her: MeshInstance3D, on: bool) -> void:
	for i in her.mesh.get_surface_count():
		if (her.mesh as ArrayMesh).surface_get_name(i) == "eye":
			her.set_surface_override_material(i, _glow_mat(Color("b8f4ff")) if on else _stone_mats["eye"])


static var _glows := {}


static func _glow_mat(c: Color) -> StandardMaterial3D:
	if not _glows.has(c):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = c
		_glows[c] = m
	return _glows[c]


## Only while you look the other way.
func _turn_to_you() -> void:
	var n := up["night"] as Node3D
	var her := n.get_node(^"Her") as Node3D
	if _busy.has("night") or far(n.global_position) < 2.0 or watched(n.global_position) or watched(n.global_position + Vector3(0, 2.5, 0)):
		return
	var to := player.global_position - n.global_position
	her.global_rotation.y = atan2(-to.x, -to.z)


# --- "forever!" --------------------------------------------------------------------------------------------------------------------------

const PROMISE := [["Break a promise, lose a friend.", "FOREVER!"], ["I am not in here.", "Forever."], ["You told nopony. Good.", "FOREVERRR!"]]
## How far up she comes out of each, and how far back.
const OUT := {"apples": Vector3(0, -0.42, 0.02), "sponges": Vector3(0, -0.55, 0.1), "barrel": Vector3(0, 0.05, 0.1)}


func _forever(id: String, n: Node3D) -> void:
	var fruit := part(n, "Fruit")
	if fruit != null:
		fruit.visible = false
	snd("visits/apple_crunch" if id == "apples" else "strays/pop" if id == "sponges" else "strays/creak", n.global_position, -6.0)
	if gone(&"pinkiepie"):
		_nopony(id, n, fruit)
		return
	_when_ready(id, n, fruit, 12)


## (She was put away since you were last near one of these: a moment, till her body is read again.)
func _when_ready(id: String, n: Node3D, fruit: Node3D, tries: int) -> void:
	if StageActorScript.may_stand(&"pinkiepie"):
		_pops_up(id, n, fruit)
	elif tries == 0:
		_nopony(id, n, fruit)
	else:
		hold(id, 0.5)
		after(0.25, n, _when_ready.bind(id, n, fruit, tries - 1))


func _pops_up(id: String, n: Node3D, fruit: Node3D) -> void:
	hold(id, 7.4)
	view(n.global_position + Vector3(0, 1.45, 0), 7.2, 3.5, 0.25, 0.35)
	var rest: Vector3 = OUT[id]
	var at := n.to_global(rest + Vector3(0, -1.9, 0))
	var her := StageActorScript.spawn(n, &"pinkiepie", at)
	her.only_one()
	her.face(player.global_position)
	her.clip(&"rear", 0.0)
	if her.anim != null:
		her.anim.seek(0.45 * her.anim.get_animation(&"rear").length, true)
		her.anim.speed_scale = 0.0
	# (There is no room in there for all of her.)
	for mi: MeshInstance3D in her.body.find_children("*tail*", "MeshInstance3D", true, false):
		mi.visible = false
	her.express(&"deadpan", 0.0)
	var line: Array = PROMISE[mini(times("forever"), 999) % PROMISE.size()]
	var tw := her.create_tween()
	tw.tween_interval(0.7)
	tw.tween_callback(func() -> void:
		snd("pinkie/pop_up", n.global_position, 0.0)
		snd("rainbow/boing", n.global_position, -8.0, 1.3)
		_spill(id, n))
	tw.tween_property(her, "global_position", n.to_global(rest), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.35)
	tw.tween_callback(func() -> void: BarkScript.pop(her, line[0], 1.7, &"pinkiepie"))
	tw.tween_interval(2.3)
	tw.tween_callback(func() -> void:
		her.express(&"laugh" if line[1] != "Forever." else &"smug")
		if line[1] != "Forever.":
			her.squash(Vector3(1, 0, 1), 0.12, 0.5)
			get_tree().call_group(CameraRig.LENS_GROUP, &"add_trauma", 0.25)
		BarkScript.pop(her, line[1], 1.6, &"pinkiepie"))
	tw.tween_interval(1.7)
	tw.tween_callback(func() -> void: her.express(&"deadpan"))
	# Down again, slowly, looking at you.
	tw.tween_property(her, "global_position", at, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(her.queue_free)
	tw.tween_callback(func() -> void:
		if fruit != null and is_instance_valid(fruit):
			fruit.visible = true)


## What was lying on top of her.
func _spill(id: String, n: Node3D) -> void:
	var what: StringName = {"apples": &"heap_apple", "sponges": &"ga_cushion", "barrel": &"confetti"}[id]
	if id == "sponges":
		what = &"imp_bit_straw"
	for i in 5:
		var a := GameProps.make(what)
		n.add_child(a)
		var from := n.global_position + Vector3(0, 0.9, 0)
		var q := TAU * i / 5.0 + 0.4
		var to := g(Vector2(from.x + sin(q) * 1.6, from.z + cos(q) * 1.6), 0.1)
		var tw := a.create_tween()
		tw.tween_method(func(k: float) -> void:
			a.global_position = from.lerp(to, k) + Vector3(0, 3.2 * k * (1.0 - k), 0)
			a.rotation = Vector3(k * 7.0, q, k * 5.0), 0.0, 1.0, 0.75)
		tw.tween_interval(6.0)
		tw.tween_property(a, "scale", Vector3.ONE * 0.01, 0.3)
		tw.tween_callback(a.queue_free)


## She was sent away. It is an apple stand.
func _nopony(id: String, n: Node3D, fruit: Node3D) -> void:
	hold(id, 5.2)
	var b := GameProps.make(&"balloon")
	GameProps.tint(b, Color("ff9ec8"))
	b.visible = false
	n.add_child(b)
	b.position = Vector3(0, 0.3, 0)
	b.scale = Vector3.ONE * 0.5
	var tw := b.create_tween()
	tw.tween_interval(2.6)
	tw.tween_callback(b.show)
	tw.tween_property(b, "position:y", 9.0, 7.0).set_ease(Tween.EASE_IN)
	tw.tween_callback(b.queue_free)
	if fruit != null:
		after(4.8, n, func() -> void: fruit.visible = true)


# --- the stare ----------------------------------------------------------------------------------------------------------------------------

const HIDE := -1.05
const HOLD_OUT := 2.7
## How far the two who were stone run (with 75 cm to either side: the map is in half metres, and a corner can fall between).
const RUN := 11.0
## 0 in the bush, 1 up, 2 looking you in the eye, 3 beaten.
var _bird := 0
var _bird_y := HIDE
var _gray := 0.0
var _set := false
var _stone_look: ShaderMaterial


func _stare_up(n: Node3D) -> void:
	_bird = 0
	_bird_y = HIDE
	for x: float in [-0.75, 0.1, 0.8]:
		var b := GameProps.make(&"wild_bush")
		n.add_child(b)
		b.position = Vector3(x, 0, 0.35 if x == 0.1 else 0.1)
		b.scale = Vector3.ONE * (0.85 if x != 0.1 else 0.68)
	var c := GameProps.make(&"find_cockatrice")
	c.name = "Bird"
	n.add_child(c)
	c.scale = Vector3.ONE * 1.35
	c.position = Vector3(0, HIDE, -0.15)
	# Whoever looked before you. One of them had come about the land.
	var i := 0
	for made: Array in [[CrittersScript.chicken(), Vector3(1.9, 0, 1.6), 2.6], [CrittersScript.bunny(), Vector3(-1.8, 0, 1.9), -2.4]]:
		var s := made[0] as Node3D
		s.name = "Stone%d" % i
		n.add_child(s)
		var p := n.to_global(made[1])
		s.global_position = g(Vector2(p.x, p.z))
		s.rotation.y = made[2]
		_in_stone(s, true)
		s.visible = int(_n.get("freed", -1)) != _day
		i += 1
	var clip := GameProps.make(&"sight_clip")
	clip.name = "Clip"
	n.add_child(clip)
	var at := n.to_global(Vector3(0.7, 0, 2.6))
	clip.global_position = g(Vector2(at.x, at.z), 0.04)
	clip.rotation = Vector3(-1.4, 0.4, 0)
	_in_stone(clip, true)


func _stony() -> ShaderMaterial:
	if _stone_look == null:
		_stone_look = DecorScript._stone(Color(0.43, 0.43, 0.49))
	return _stone_look


func _in_stone(n: Node3D, on: bool) -> void:
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		m.material_override = _stony() if on else null


func _peep(delta: float) -> void:
	var n := up["stare"] as Node3D
	var c := n.get_node(^"Bird") as Node3D
	var d := far(n.global_position)
	if _bird == 0 and d < 8.0 and d > 2.2 and int(_n.get("freed", -1)) != _day:
		_bird = 1
		snd("everfree/leaves_1", n.global_position, -4.0)
		snd("visits/hmph", n.global_position, -8.0, 1.5)
	elif _bird == 1 and d > 11.0:
		_bird = 0
	_bird_y = lerpf(_bird_y, 0.62 if _bird in [1, 2] else HIDE, 1.0 - exp(-delta * (6.0 if _bird == 1 else 3.0)))
	c.position.y = _bird_y + 0.04 * sin(_t * 2.2)
	if _bird in [1, 2]:
		var to := player.global_position - c.global_position
		c.global_rotation.y = lerp_angle(c.global_rotation.y, atan2(to.x, to.z), 1.0 - exp(-delta * 5.0))
	var beat := 0.35 * sin(_t * (9.0 if _bird == 2 else 3.4))
	part(c, "WingL").rotation.z = -beat
	part(c, "WingR").rotation.z = beat
	var head := part(c, "Head")
	head.rotation.x = lerpf(head.rotation.x, 0.55 if _bird == 3 else 0.18 if _bird == 2 else 0.0, 1.0 - exp(-delta * 6.0))
	if _bird == 2:
		head.rotation.z = 0.05 * sin(_t * 40.0) * clampf(_ride_t / HOLD_OUT, 0.0, 1.0)


## Hold it, and do not look away. The first time it is you who is the statue.
func _stare() -> void:
	_bird = 2
	_set = false
	_gray = 0.0
	hold("stare", 1.0)
	snd("visits/stare_drone", player.global_position, -2.0)
	view((up["stare"] as Node3D).global_position + Vector3(0, 1.45, 0), 7.0, 3.9, 0.35, 0.4, 0.8)
	_take("stare")


func _stoned() -> void:
	var n := up["stare"] as Node3D
	_busy["stare"] = true
	var to := n.global_position - player.global_position
	player.call("carry_to", _ride_from, true)
	player.call("carried_facing", atan2(-to.x, -to.z), 0.0, &"")
	if _set:
		if _ride_t > HOLD_OUT + 3.6:
			_crack(n)
		return
	var held := Input.is_action_pressed(&"interact") or _ride_t < 0.5
	if not held:
		# You looked away.
		_bird = 1
		_overlay(0.0)
		_put_down(_ride_from)
		hold("stare", 1.2)
		say(n, "Hah.", 1.2)
		return
	_overlay(minf(1.0, _ride_t / HOLD_OUT))
	if _ride_t < HOLD_OUT:
		return
	if times("stare") == 0 and not bool(story().call("has_flag", "stare_won")):
		_set = true
		_overlay(2.0)
		snd("caves/stone", player.global_position, 0.0)
		after(0.9, n, func() -> void: snd("maud/rock_plonk", player.global_position, -8.0, 1.6))
		after(1.3, n, func() -> void: snd("maud/rock_plonk", player.global_position, -8.0, 1.7))
		after(1.5, n, func() -> void: say(n, "...", 1.2))
		return
	# It is the first to blink.
	_overlay(0.0)
	_put_down(_ride_from)
	_beaten(n)


func _crack(n: Node3D) -> void:
	_overlay(0.0)
	_view_secs = minf(_view_secs, _view_t + 1.0)
	snd("improve/crack_2", player.global_position, 0.0)
	CrittersScript.smoke(self, player.global_position + Vector3(0, 0.6, 0), 6, 0.16, Color("b9b9c2"), Vector3.UP * 0.4, 0.8)
	_put_down(_ride_from)
	player.call("reset_tick_blend")
	_bird = 1
	hold("stare", 1.4)
	BarkScript.pop(player, "*blink*", 1.4)
	if not n.is_queued_for_deletion():
		_set = false


func _beaten(n: Node3D) -> void:
	_view_secs = minf(_view_secs, _view_t + 3.4)
	_bird = 3
	hold("stare", 6.0)
	story().call("set_flag", "stare_won")
	_n["freed"] = _day
	say(n, "...sorry.", 2.0)
	snd("ursa/whimper", n.global_position, -10.0, 1.8)
	after(1.6, n, func() -> void: snd("everfree/leaves_2", n.global_position, -6.0))
	var i := 0
	for s: Node3D in [n.get_node(^"Stone0"), n.get_node(^"Stone1")]:
		var from := s.global_position
		var away := Ground.way_out(from, ((from - n.global_position) * Vector3(1, 0, 1)).normalized(), RUN, 0.75, get_world_3d().direct_space_state, Callable(odd, "_g"))
		var tw := s.create_tween()
		tw.tween_interval(1.0 + 0.6 * i)
		tw.tween_callback(func() -> void:
			_in_stone(s, false)
			snd("improve/crack_1", from, -6.0, 1.4)
			CrittersScript.smoke(n, from + Vector3(0, 0.2, 0), 4, 0.1, Color("b9b9c2"), Vector3.UP * 0.4, 0.7)
			s.rotation.y = atan2(away.x, away.z))
		tw.tween_interval(0.8)
		tw.tween_method(func(k: float) -> void:
			var p := from + away * RUN * k
			s.global_position = g(Vector2(p.x, p.z), 0.24 * absf(sin(k * 26.0))), 0.0, 1.0, 3.4)
		tw.tween_callback(s.hide)
		i += 1


## Gray, from the hooves up: a part of it, all of it (1), or the thing itself (2).
func _overlay(k: float) -> void:
	var body := player.get("visuals") as Node3D
	if body == null:
		return
	# All stone: her own face, eyes and folds, without a color in them (one flat gray was a cutout of her).
	for m: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		m.set_instance_shader_parameter(&"color_to", -1000.0 if k >= 2.0 else 100000.0)
	k = minf(k, 1.0)
	_edges(body, k)


# --- the Dizzitron ------------------------------------------------------------------------------------------------------------------------

const HUB := 2.85
const ARM := 2.05 * 0.74
const FULL := 9.5
const TOO_LONG := 11.0
## Stripes on the grass: [meters from the foot].
const MARKS: Array[float] = [5.0, 8.0, 11.0]
var _spin := 0.0
var _angle := 0.0
var _thrown := false
var _vel := Vector3.ZERO
var _fly_t := 0.0
var _down_t := -1.0
var _flew := 0.0


func _dizzy_up(n: Node3D) -> void:
	var p := GameProps.make(&"find_dizzy")
	p.name = "Prop"
	n.add_child(p)
	# (Solid in the middle and the box: under the rim you can walk.)
	for b: Array in [[Vector3(2.9, 1.7, 0.7), Vector3(0, 0.85, -0.45)], [Vector3(0.76, 1.1, 0.54), Vector3(2.35, 0.55, 0.55)]]:
		var body := StaticBody3D.new()
		body.collision_layer = LayersScript.PROPS
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = b[0]
		cs.shape = box
		body.add_child(cs)
		n.add_child(body)
		body.position = b[1]
	for m in MARKS:
		for s: float in [-1.0, 1.0]:
			var at := n.to_global(Vector3(s * m, 0, 0.6))
			if Ground.room(at.x, at.z) < 1.4:
				continue
			var k := GameProps.make(&"find_mark")
			n.add_child(k)
			k.global_position = g(Vector2(at.x, at.z), 0.01)
	_angle = 0.0


func _strap_in(n: Node3D) -> void:
	_spin = 0.0
	_angle = 0.0
	_thrown = false
	_down_t = -1.0
	_busy["dizzy"] = true
	var l := part(n, "Lever")
	l.create_tween().tween_property(l, "rotation:z", -0.8, 0.25)
	snd("improve/clunk_1", l.global_position, -4.0)
	snd("improve/engine", l.global_position, -10.0, 1.2)
	_take("dizzy")
	_lens = Camera3D.new()
	_lens.fov = 52.0
	n.add_child(_lens)
	_lens.global_position = n.to_global(Vector3(1.6, 3.4, 11.5))
	_lens.look_at(n.to_global(Vector3(0.0, HUB - 0.3, 0)))
	_lens.make_current()


func _whirl(delta: float) -> void:
	var n := up["dizzy"] as Node3D
	var wheel := part(n, "Wheel")
	var cage := part(n, "Cage")
	if not _thrown:
		_spin = minf(FULL, _spin + delta * (0.8 + _spin * 0.75))
		_angle += _spin * delta
		wheel.rotation.z = -_angle
		var out := Vector3(sin(_angle), cos(_angle), 0) * ARM
		cage.position = Vector3(out.x, HUB + out.y, 0.3)
		cage.rotation.z = -_angle
		# (She is held by her middle, her head to the rim.)
		var foot := out.normalized() * (ARM - 0.8)
		var at := n.to_global(Vector3(foot.x, HUB + foot.y, 0.75))
		player.call("carry_to", _ride_from.lerp(at, smoothstep(0.0, 0.5, _ride_t)), true)
		player.call("carried_facing", n.global_rotation.y + PI, _angle * smoothstep(0.4, 1.4, _ride_t), &"struggle" if _spin > 2.5 else &"")
		if _ride_t > TOO_LONG:
			_let_fly()
		return
	wheel.rotation.z -= _spin * delta
	_spin = maxf(0.0, _spin - delta * 3.0)
	if _down_t >= 0.0:
		_down_t += delta
		player.call("carry_to", _ride_from, true)
		player.call("carried_facing", _down_yaw + sin(_down_t * 5.0) * 0.5 * maxf(0.0, 1.0 - _down_t / 2.4), 0.12 * sin(_down_t * 7.0), &"sit")
		if _down_t > 2.4:
			_put_down(_ride_from)
			_angle = 0.0
			wheel.create_tween().tween_property(wheel, "rotation:z", roundf(wheel.rotation.z / TAU) * TAU, 1.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			cage.create_tween().tween_property(cage, "position", Vector3(0, HUB + ARM, 0.3), 1.0)
			cage.rotation.z = 0.0
			part(n, "Lever").rotation.z = 0.0
			hold("dizzy", 1.4)
		return
	_fly_t += delta
	_vel.y -= 13.0 * delta
	var p := player.global_position + _vel * delta
	var local := n.to_local(p)
	var ground := g(Vector2(p.x, p.z)).y
	# (Never into a tree; the wheel itself is on that map too. Where there is no more room she comes straight down.)
	if Ground.room(p.x, p.z) < 1.0 and absf(local.x) > 3.6:
		p.x = player.global_position.x
		p.z = player.global_position.z
		_vel.x = 0.0
		_vel.z = 0.0
		ground = g(Vector2(p.x, p.z)).y
	if p.y <= ground + 0.05:
		p.y = ground + 0.05
		_land(n, p, absf(local.x))
		return
	player.call("carry_to", p, true)
	player.call("carried_facing", n.global_rotation.y + PI, _angle - signf(_vel.x) * _fly_t * 7.0, &"struggle")
	_lens.look_at(p + Vector3(0, 0.6, 0))


var _down_yaw := 0.0


## Off along the way she was going that moment.
func _let_fly() -> void:
	var n := up["dizzy"] as Node3D
	_thrown = true
	_fly_t = 0.0
	var speed := _spin * ARM * 0.62
	var way := Vector3(cos(_angle), -sin(_angle), 0)
	_vel = n.global_basis * (way * speed)
	_flew = 0.0
	snd("zero/launch", player.global_position, -2.0)
	snd("derpy/whoosh_by", player.global_position, -4.0)


func _land(n: Node3D, at: Vector3, meters: float) -> void:
	_ride_from = at
	_down_t = 0.0
	_down_yaw = n.global_rotation.y + PI
	player.call("carry_to", at, true)
	snd("derpy/rump_thud", at, 0.0)
	get_tree().call_group(CameraRig.LENS_GROUP, &"add_trauma", 0.4)
	CrittersScript.smoke(self, at + Vector3(0, 0.1, 0), 6, 0.22, Color("e9dcc0"), Vector3.UP * 0.3, 0.8)
	CrittersScript.sparks(self, at + Vector3(0, 1.7, 0), 6, 0.9)
	var s := story()
	var best := float(s.call("get_var", "dizzy_best", 0.0))
	_flew = snappedf(meters, 0.1)
	if _flew > best + 0.05:
		s.call("set_var", "dizzy_best", _flew)
		BarkScript.pop(player, "%.1f m!" % _flew, 2.2)
		snd("visits/tada", at, -6.0)
		if best > 0.0 or _flew > 6.0:
			pay(5)
	else:
		BarkScript.pop(player, "%.1f m. Best %.1f" % [_flew, best], 2.2)


# --- the tree at night --------------------------------------------------------------------------------------------------------------------

## The bough is hers (find_bough; tools/blender_props/props_finds.py BOUGH): bare, out of the trunk and past the crown, then across.
## It and the tree's own wood are never cut away for the lens (RnlWorld.bark_stays): she was seen to hang on nothing.
## Where on it she is, and where the bats are, and which way each of them looks.
const UNDER := Vector3(0, 3.72, 3.2)
const THICK := 0.078
const BATS: Array[Vector3] = [Vector3(-1.62, 3.68, 2.82), Vector3(1.05, 3.66, 3.22), Vector3(1.85, 3.59, 3.28)]
const BAT_YAW: Array[float] = [-0.35, 0.3, 0.75]
const BAT_SIZE: Array[float] = [1.45, 1.3, 1.1]
var _woken := 0


func _bats_up(n: Node3D) -> void:
	_woken = 0
	var rnl: Object = ranch.get("rnl_world")
	var tree: Vector3 = rnl.call("tree_near", g(AT["bats"]), 16.0) if rnl != null else Vector3.INF
	if tree != Vector3.INF:
		n.global_position = g(Vector2(tree.x, tree.z))
	# Out on the side where there is most room, for all of the bough.
	var best := -1.0
	for k in 24:
		var a := TAU * k / 24.0
		var least := INF
		for on: Vector2 in [Vector2(0, 3.2), Vector2(-1.6, 3.0), Vector2(1.9, 3.3), Vector2(0, 5.2)]:
			var p := n.global_position + Vector3(on.x, 0, on.y).rotated(Vector3.UP, a)
			var free := Ground.room(p.x, p.z)
			least = minf(least, free if free != INF else 0.0)
		if least > best:
			best = least
			n.rotation.y = a
	n.add_child(GameProps.make(&"find_bough"))
	for i in 3:
		var b := GameProps.make(&"find_bat")
		b.name = "Bat%d" % i
		n.add_child(b)
		b.position = BATS[i]
		b.rotation.y = BAT_YAW[i]
		b.scale = Vector3.ONE * BAT_SIZE[i]
		part(b, "Red").visible = false
		_wrapped(b, true)
	GameProps.uncut(n)
	# (One thing a frame: you are 45 m off.)
	if not gone(&"fluttershy"):
		after(0.05, n, _hang_her.bind(n))
	if rnl != null:
		after(0.2, n, func() -> void: rnl.call("bark_stays", tree, n))


func _hang_her(n: Node3D) -> void:
	var her := StageActorScript.spawn(n, &"fluttershy", n.global_position)
	her.set_meta(&"meant_upside", true)  # (She hangs with them: systems/watch/)
	her.name = "Her"
	her.only_one(false)
	Bat.dress(her)
	her.set_meta(&"home", hung_at(her, UNDER, Vector3(1.0, -0.06, 0.12), THICK))
	her.transform = her.get_meta(&"home")
	GameProps.uncut(her)
	# (Her head is as high as yours: you stop before her, not in her.)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = LayersScript.PROPS
	body.collision_mask = 0
	# (The lens goes through: it climbed up over her head to get by.)
	body.add_to_group(&"lens_passes")
	var shape := CollisionShape3D.new()
	var can := CapsuleShape3D.new()
	can.radius = 0.5
	can.height = 2.6
	shape.shape = can
	body.add_child(shape)
	n.add_child(body)
	body.position = Vector3(UNDER.x, 1.9, UNDER.z)


## Where she is when she hangs from `at`, on a branch that runs `along`, her face to +z: upside down.
static func hung_at(her: StageActor, at: Vector3, along: Vector3, thick: float) -> Transform3D:
	var turn := Basis(Vector3.UP, PI) * Basis(Vector3.BACK, PI)
	Bat.round_what(her, turn.inverse() * along, thick)
	return Transform3D(turn, at - turn * Bat.branch(her))


## Shut in its wings, or not.
func _wrapped(b: Node3D, on: bool) -> void:
	part(b, "Wrap").visible = on
	part(b, "WingL").visible = not on
	part(b, "WingR").visible = not on


## One look and they are awake. Another, and so is she.
func _look_up(n: Node3D) -> void:
	_woken += 1
	var her := n.get_node_or_null(^"Her") as StageActor
	if _woken == 1:
		hold("bats", 2.2)
		view(n.to_global(UNDER + Vector3(0, -1.2, 0)), 2.6, 4.6, -0.7, 0.25, 0.9)
		for i in 3:
			var b := n.get_node("Bat%d" % i) as Node3D
			part(b, "Red").visible = true
			part(b, "Lids").visible = false
			b.create_tween().tween_property(b, "rotation:z", 0.0, 0.7).from(0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		snd("camp/chitter", n.global_position + Vector3(0, 2, 0), 0.0, 1.5)
		var a := GameProps.make(&"apple_bitten")
		n.add_child(a)
		a.global_position = player.global_position + Vector3(0, 4.0, 0)
		var on := player.global_position + Vector3(0, 1.75, 0)
		var to := player.global_position + player.global_basis.x * 1.1
		to = g(Vector2(to.x, to.z), 0.12)
		var tw := a.create_tween()
		tw.tween_interval(0.5)
		tw.tween_property(a, "global_position", on, 0.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_callback(func() -> void: snd("derpy/bonk", on, -4.0, 1.3))
		tw.tween_method(func(q: float) -> void:
			a.global_position = on.lerp(to, q) + Vector3(0, 1.8 * q * (1.0 - q), 0)
			a.rotation.x = q * 6.0, 0.0, 1.0, 0.5)
		return
	_n["bats_day"] = _day
	hold("bats", 9.0)
	if her == null:
		view(n.to_global(UNDER + Vector3(0, -0.9, 0)), 4.0, 4.8, -0.4, 0.25, 0.9)
	for i in 3:
		_off(n.get_node("Bat%d" % i) as Node3D, i * 0.12, 0.6 * i - 0.6)
	snd("camp/eek", n.global_position + Vector3(0, 2, 0), -6.0, 1.7)
	if her != null:
		_flutterbat(n, her)


func _off(b: Node3D, late: float, aside: float) -> void:
	var from := b.global_position
	var n := b.get_parent() as Node3D
	var tw := b.create_tween()
	tw.tween_interval(late)
	tw.tween_callback(func() -> void:
		_wrapped(b, false)
		b.rotation.x = PI)
	tw.tween_method(func(q: float) -> void:
		b.global_position = from + n.global_basis * Vector3(aside * 9.0 * q + sin(q * 11.0) * 0.8, 7.0 * q * q - 1.1 * sin(q * PI), 11.0 * q)
		var w := sin(q * 90.0) * 0.9
		part(b, "WingL").rotation = Vector3(0, 0, -w)
		part(b, "WingR").rotation = Vector3(0, 0, w), 0.0, 1.0, 2.6)
	tw.tween_callback(b.hide)


## Her eyes; her wings; down in front of you, nose to nose; and up over the trees with an apple.
func _flutterbat(n: Node3D, her: StageActor) -> void:
	if n.has_node(^"Body"):
		n.get_node(^"Body").queue_free()
	var from := her.global_position
	var to_you := (player.global_position - n.global_position) * Vector3(1, 0, 1)
	# (Out beside you, where there are no leaves; on the side with more room.)
	var aside := to_you.normalized().cross(Vector3.UP) * 2.3 + to_you.normalized() * 0.4
	var other := to_you.normalized() * 0.8 - aside
	var a := player.global_position + aside
	var b := player.global_position + other
	if Ground.room(b.x, b.z) > Ground.room(a.x, a.z):
		aside = other
	var face := player.global_position + aside + Vector3(0, 0.35, 0)
	view(face + Vector3(0, 1.3, 0), 6.4, 4.3, 0.25, 0.25, 0.8, from + Vector3(0, -1.5, 0))
	# (At you, and half at the lens: from the side there is only mane.)
	var look := aside.normalized()
	if is_instance_valid(_lens):
		var there := (face - _view_to.origin) * Vector3(1, 0, 1)
		look = (look + there.normalized() * 1.3).normalized()
	var yaw := atan2(look.x, look.z)
	var hung := her.global_basis.orthonormalized()
	var tw := her.create_tween()
	tw.tween_interval(0.9)
	tw.tween_callback(func() -> void:
		her.express(&"angry", 0.2)
		snd("derpy/whoosh_by", from, 0.0, 0.8))
	tw.tween_method(func(q: float) -> void: Bat.wings(her, q, 0.0), 0.0, 1.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.25)
	tw.tween_method(func(q: float) -> void:
		Bat.hang(her, 1.0 - smoothstep(0.05, 0.8, q))
		her.global_position = from.lerp(face, q) + Vector3(0, 0.5 * sin(q * PI), 0)
		her.global_basis = hung.slerp(Basis(Vector3.UP, yaw), smoothstep(0.0, 0.8, q))
		Bat.wings(her, 1.0, 0.3 * sin(q * 9.0)), 0.0, 1.0, 0.6)
	tw.tween_callback(func() -> void:
		snd("camp/blow", face, 2.0, 1.6)
		get_tree().call_group(CameraRig.LENS_GROUP, &"add_trauma", 0.35)
		Bat.hiss(her)
		BarkScript.pop(her, "HSSSSS!", 1.5))
	tw.tween_method(func(q: float) -> void:
		her.global_position = face + Vector3(0, 0.12 * sin(q * 9.0), 0)
		Bat.wings(her, 1.0, 0.45 * sin(q * 14.0)), 0.0, 1.0, 1.9)
	tw.tween_callback(func() -> void:
		her.express(&"shy", 0.2)
		BarkScript.pop(her, "...sorry.", 1.3))
	tw.tween_method(func(q: float) -> void: Bat.wings(her, 1.0 - 0.45 * q, 0.2 * sin(q * 8.0)), 0.0, 1.0, 1.2)
	tw.tween_callback(func() -> void:
		her.express(&"angry", 0.2)
		snd("derpy/whoosh_by", face, -2.0, 0.7))
	tw.tween_method(func(q: float) -> void:
		var out := n.global_basis * Vector3(0, 0, 1)
		her.global_position = face + out * 26.0 * q * q + Vector3(0, 16.0 * q, 0)
		her.global_basis = Basis(Vector3.UP, atan2(-out.x, -out.z)) * Basis(Vector3.RIGHT, -0.5)
		Bat.wings(her, 1.0, 0.7 * sin(q * 60.0)), 0.0, 1.0, 2.6)
	tw.tween_callback(her.queue_free)


func _bats_stir() -> void:
	var n := up["bats"] as Node3D
	if _woken == 0:
		for i in 3:
			(n.get_node("Bat%d" % i) as Node3D).rotation.z = 0.06 * sin(_t * 1.3 + i * 2.0)
	var her := n.get_node_or_null(^"Her") as Node3D
	if _woken < 2 and her != null:
		# About the branch.
		var sway := Basis(Vector3.BACK, 0.035 * sin(_t * 0.9)) * Basis(Vector3.RIGHT, 0.02 * sin(_t * 1.27))
		her.transform = Transform3D(sway, UNDER - sway * UNDER) * (her.get_meta(&"home") as Transform3D)


# --- his seat ------------------------------------------------------------------------------------------------------------------------------

## 0 the glass is full, 1 the glass is gone, 2 so is the milk.
var _milk := 0
const ARM_AT := Vector3(-0.52, 1.24, 0.34)


func _glass_up(n: Node3D) -> void:
	_milk = 0
	var hill := GameProps.make(&"find_chaos")
	hill.name = "Hill"
	n.add_child(hill)
	var at := solid(n, &"find_throne")
	at.position.y = 0.52
	at.rotation = Vector3(0.0, 0.0, 0.05)
	_pour(n)


func _pour(n: Node3D) -> void:
	var m := GameProps.make(&"find_milk")
	m.name = "Drink"
	n.add_child(m)
	m.position = ARM_AT
	m.scale = Vector3.ONE * 1.35
	_milk = 0


## The glass goes down very well.
func _drink(n: Node3D) -> void:
	var d := n.get_node(^"Drink") as Node3D
	if _milk == 0:
		hold("glass", 2.4)
		view(d.global_position + Vector3(0, 0.15, 0), 3.0, 2.7, 0.35, 0.45)
		var glass := part(d, "Glass")
		var mouth := player.global_position + Vector3(0, 1.45, 0)
		var home := glass.global_position
		snd("maud/rock_plonk", home, -16.0, 2.2)
		var tw := glass.create_tween()
		tw.tween_method(func(q: float) -> void:
			glass.global_position = home.lerp(mouth, q) + Vector3(0, 0.3 * sin(q * PI), 0)
			glass.rotation.x = q * 1.4, 0.0, 1.0, 0.6)
		tw.tween_property(glass, "scale", Vector3.ONE * 0.05, 0.35)
		tw.tween_callback(func() -> void:
			glass.visible = false
			snd("improve/gulp", mouth, 0.0)
			BarkScript.pop(player, "*crunch*", 1.3)
			_milk = 1)
		# It does not know yet.
		var milk := part(d, "Milk")
		var wob := milk.create_tween()
		wob.tween_interval(0.5)
		for i in 6:
			wob.tween_property(milk, "scale", Vector3(1.0 + 0.07 * (-1) ** i, 1.0 - 0.06 * (-1) ** i, 1.0 + 0.07 * (-1) ** i), 0.13)
		wob.tween_property(milk, "scale", Vector3.ONE, 0.1)
		return
	_milk = 2
	hold("glass", 6.5)
	var from := d.global_position
	# Wherever there is the most room for it.
	var to := from
	var room := -1.0
	for k in 16:
		var q := from + Vector3(sin(TAU * k / 16.0), 0, cos(TAU * k / 16.0)) * 7.5
		var free := Ground.room(q.x, q.z)
		if free != INF and free > room and q.distance_to(player.global_position) > 6.0:
			room = free
			to = q
	to = g(Vector2(to.x, to.z), 0.1)
	view(from.lerp(to, 0.45), 5.0, 9.0, 1.4, 0.1, 1.45, to + Vector3(0, 1.0, 0))
	snd("rainbow/boing", from, -6.0, 0.8)
	var tw := d.create_tween()
	tw.tween_method(func(q: float) -> void:
		d.global_position = from.lerp(to, q) + Vector3(0, 3.4 * 4.0 * q * (1.0 - q) * 0.6, 0)
		d.rotation = Vector3(-q * 9.0, 0, q * 5.0), 0.0, 1.0, 0.95)
	tw.tween_callback(func() -> void:
		snd("swarm/boom", to, 4.0)
		get_tree().call_group(CameraRig.LENS_GROUP, &"add_trauma", 0.8)
		var flash := GameProps.make(&"find_burst")
		n.add_child(flash)
		flash.global_position = to + Vector3(0, 0.8, 0)
		var ft := flash.create_tween()
		ft.tween_property(flash, "scale", Vector3.ONE * 7.0, 0.12).from(Vector3.ONE)
		ft.tween_property(flash, "scale", Vector3.ONE * 0.01, 0.16)
		ft.tween_callback(flash.queue_free)
		CrittersScript.smoke(n, to + Vector3(0, 0.8, 0), 16, 1.0, Color("f0ece6"), Vector3.UP, 2.4, 3)
		CrittersScript.smoke(n, to + Vector3(0, 0.4, 0), 10, 0.55, Color("8a5a38"), Vector3.UP * 1.6, 1.5, 7)
		d.queue_free())
	# (And he snaps his talons. There is nopony there.)
	after(4.6, n, func() -> void:
		snd("improve/crack_1", n.global_position, -4.0, 2.2)
		CrittersScript.sparks(n, n.to_global(ARM_AT) + Vector3(0, 0.2, 0), 7, 0.6)
		_pour(n))


# --- every frame ----------------------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	var c := Time.get_ticks_usec()
	_t += delta
	for id: String in up:
		if not is_instance_valid(up[id]) or not (up[id] as Node3D).is_inside_tree():
			continue
		match id:
			"tank":
				_walk_him(delta)
			"phoenix":
				_ail(delta)
			"night":
				_turn_to_you()
			"stare":
				_peep(delta)
			"bats":
				_bats_stir()
	if _view_t >= 0.0:
		_look_on(delta)
	us = Time.get_ticks_usec() - c
