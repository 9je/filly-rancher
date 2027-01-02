extends "res://char_games/char_game.gd"
## FLUTTERSHY: gentle with animals, and shy. She has counted, and three of her bunnies are still out in
## the grass. A bunny nibbles with its ears back, the ground under it green: come on. Its ears come half
## up and it goes yellow: it has heard something, stop. Ears straight up, red, a big "!" over it: not a
## step. (The red light shrinks as it makes up its mind, so you can see how long.) Then its head goes
## down again. Get to it and it climbs on your back. Run at it while it looks and it hops off a
## way and settles again; a slow walk never frightens one, and one you have, you keep.
## Then take it to her (one at a time or all three): the ground is pink where she stands, and it hops down
## to her and stays by her. Over her: three hearts, pale for one on your back, full for one brought home.
## She comes further out from behind her bush with each, and after the third she is out in the open.
## (2026-12-24, owner: "Getting the flutterhsy bunnies were hard", then "I don't want to make anything I
## said was hard too easy just needs to be clearer and less jank". So it is still red light, green light,
## and running at them loses; but every change is seen coming, stopping when it goes yellow is always in
## time, they mind only somepony who runs AT them, and none crosses the meadow.)
## SHOW: she does it, and hers rides on her back from then on.
##
## MORE TO IT (2026-12-25, from the bunnies out):
##   ANGEL is the third. He is not afraid of you. He has his back to you, and he is tapping his foot, and over him is what
##   he wants. Fetch it: he has one bite, throws it over his shoulder, and gets on.
##   When they are all home the birds stop. Something white is in the far bush. "Oh! It's only a chicken." It is not only
##   a chicken. It lands between the two of you, she is off head first into the bush it came out of, and the bunnies turn
##   to stone where they sit.
##   THE COCKATRICE: get round it to her. Its eyes are shut, and the ground is green: go. They come open, yellow; then what
##   it looks at is a red fan on the grass, and it swings after you. Be behind a rock, or out of the side of it: in it you go
##   to stone from the hooves up, and at your ears that is a miss (it wears off). The same rule as the bunnies', the
##   other way about: now it is you who had better be out of sight.
##   THE STARE: she comes out, for the bunnies. She walks at it, and you with her (forward), and she turns to stone as she
##   goes and does not seem to notice. Then she Stares.
##   (Three turns of events: what Angel wants and where the rocks lie; and it looks from one place, or walks about you,
##   or opens one eye early.)
## THE PICTURES (mlp.fandom.com, Stare Master/Gallery, looked at 2026-12-25): only its white hen's head over the leaves
## first, and three relieved faces; then teal wings with orange tips, a dragon's body, yellow legs; red eyes under black brows on
## a red burst; Fluttershy behind her own mane; then her face right up to the glass, eyes wide, brows down, on violet and
## white rays; her hindquarters gone gray as she walks at it; and it, small, looking up at her.

const LookHere := preload("res://world/look_here.gd")
const CrittersScript := preload("res://encounters/critters.gd")
const Kit := preload("res://systems/game_kit.gd")
const NEED := 3
## It minds you from this near.
const NOTICE := 10.0
## It looks up twice: when it first notices you, and once more from about here. After that it has made
## up its mind about you.
const AGAIN := 6.4
## This near, it is yours; this near and it is calm, it comes to you.
const REACH := 1.5
const COMES := 2.3
const CALM := Color(0.55, 0.95, 0.5)
const WARY := Color(1.0, 0.82, 0.25)
const ALERT := Color(1.0, 0.25, 0.3)
const SEAT := 0.62
## Near enough to her for them to hop down.
const HOME := 2.9
const SIZE := 1.45
## Seconds of warning before the ears go up.
const HEARD := 0.6
## Yellow is at least this long before it is off: time to see it and stop (it was 0.2 s when you were near, then 0.35:
## somebody new to it has his hand off the key after half a second).
const TO_STOP := 0.55
const SHAKEN := 1.2
## Slower than this never frightens anybody (a sneak is 2.6 m/s).
const SOFT := 2.9
## How far one hops when it takes fright. (3.6 m was no more than you ran while it was at it: charging at them won in
## 18 s, and doing it her way in 30.)
const BOLT := 6.5
const FUR: Array[Color] = [Color(0.95, 0.86, 0.7), Color(0.72, 0.46, 0.26), Color(0.5, 0.52, 0.62), Color(0.97, 0.97, 0.99)]
const NO_HEART := Color(0.25, 0.2, 0.3, 0.55)
const HEART := Color(1.0, 0.45, 0.7)
const HALF := Color(1.0, 0.75, 0.85, 0.8)

## {"node", "cue", "sign", "st": nibble | wary | up | climb | ride | bolt | down | by, "looks", "t", "len", "from", "to", "who", "seat"}
var bunnies: Array[Dictionary] = []
var hearts_up: Array[Sprite3D] = []
var got := 0
## Of those, how many are with her.
var safe := 0
var _pool: Decal = null
var _end_t := 0.0
var home := Vector3.ZERO
var dir := Vector3.BACK
var bush_at := Vector3.ZERO
## Seconds you may still be running once its ears are right up (after HEARD's warning).
var grace := 0.55
## Run this near to one that has heard you and it does not wait to see.
var rush := 2.5
## Longer calm, shorter looks: 1 and up. Grows with every miss.
var kind := 1.0
## Seconds you have been running at one that is looking at you.
var _pushing := 0.0
var _demo := 0
var _set := false
var rng := RandomNumberGenerator.new()
## (A test asks for one turn of events; else it is drawn.)
static var ask_seed := -1
var turn := 0
var treat: Node3D
var _wish: Node3D
var _has_treat := false
## The second half: "" till they are all home, then where in it.
var sub: StringName = &""
var _mode := &"bunnies"
var sub_t := 0.0
var beast: Node3D
var _b := {}
var den: Node3D
var den_at := Vector3.ZERO
var stand := Vector3.ZERO
## Where the rocks lie.
var rocks: Array[Vector3] = []
var _fan: MeshInstance3D
var _rays: MeshInstance3D
var look_yaw := 0.0
var eyes := 0.0
var _see_t := 0.0
var _see: StringName = &"shut"
var stone := 0.0
var _stoned := {}
var fly: Kit.Flight
var _from := Vector3.ZERO
var _her := Vector3.ZERO
var _her_yaw := 0.0
var _walked := 0.0
var _blow := 0.0
var hen: Node3D
const WALK := 3.3


func begin() -> void:
	timeout = 70.0
	turn = ask_seed if ask_seed >= 0 else randi() % 1000
	show_seconds = 6.4
	grace = by_tier(0.55, 0.46, 0.38)


func arena_size() -> float:
	return 7.6


func _process_game(delta: float, dist: float) -> void:
	if not _set:
		# (A bunny a frame: all four in one were 30 ms.)
		_set = _setup()
		super(delta, INF)
		return
	if not _jobs.is_empty():
		(_jobs.pop_front() as Callable).call()
	super(delta, dist)
	if not done:
		_live(delta)
		_treat_waits(delta)
	_wear_hearts(delta)


## The next of it, and whether that was the last.
func _setup() -> bool:
	if not _homes.is_empty():
		_bunny(open_spot(_homes.pop_front(), 0.8, 4.0, _places(), 2.5))
		if _homes.is_empty():
			_set_the_rest()
			return true
		return false
	rng.seed = 41 + turn
	var c := arena(arena_size())
	dir = (player.global_position - c) * Vector3(1, 0, 1)
	dir = dir.normalized() if dir.length() > 0.5 else Vector3.BACK
	home = open_spot(c - dir * 3.0, 0.8, 4.0)
	pony_to(home, 4.0)
	bush_at = open_spot(home + dir * 1.15, 0.9, 2.0)
	GameProps.no_cues(model(&"wild_bush", on_ground(bush_at), 0.8, dir.cross(Vector3.UP)))
	if not pony.find_children("*", "Skeleton3D", true, false).is_empty():
		FluttershyHi._trim_lashes(pony)
	var side := dir.cross(Vector3.UP)
	# Hers first, for the show, then your three: left, right, and round the back of her
	# (none at your feet: it was yours before you knew what for).
	_homes.assign([home + side * 3.4 + dir * 1.4, c + side * 7.3 + dir * 1.0, c - side * 7.3 + dir * 1.5, c - dir * 7.0 - side * 3.3])
	return false


## Where the bunnies still to come will sit.
var _homes: Array[Vector3] = []


func _set_the_rest() -> void:
	var c := _arena_c
	var side := dir.cross(Vector3.UP)
	den_at = open_spot(c + dir * 6.3 + side * (1.6 if turn % 2 == 0 else -1.6), 1.2, 4.0, _places(), 2.4)
	_jobs = [_angel.bind(bunnies[3]), _make_den, _make_beast, _make_fan, _rock.bind(0), _rock.bind(1), _rock.bind(2), _rock.bind(3)] as Array[Callable]
	for id in HER_SOUNDS:
		_jobs.append(SceneSound.stream.bind(id))
	for i in NEED:
		var h := glow_sprite(&"heart", home + Vector3(0, 2.6, 0), 0.42, NO_HEART)
		h.visible = false
		hearts_up.append(h)
	_pool = ground_cue(home, HEART, HOME * 0.8, 1.2)
	_pool.visible = false


## Every sound she will want, read one a frame at the start: the first of a kind used to stop the picture.
const HER_SOUNDS: Array[StringName] = [&"pinkie_squeak", &"rock_plonk", &"pop_up", &"pinkie_boing", &"okay_sparkle", &"hush", &"cluck", &"squawk", &"whoosh_by", &"to_stone", &"tw_china", &"the_stare"]

var _jobs: Array[Callable] = []


func _make_den() -> void:
	den = model(&"wild_bush", on_ground(den_at), 0.95, dir)
	GameProps.no_cues(den)


func _make_beast() -> void:
	beast = model(&"cockatrice", den_at, 1.0)
	for n: String in ["Body", "Head", "Lids", "WingL", "WingR", "LegL", "LegR"]:
		_b[n] = beast.find_child(n, true, false)
	beast.visible = false
	fly = Kit.Flight.new(pony)


func _make_fan() -> void:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in 2:
		var mi := MeshInstance3D.new()
		mi.mesh = ImmediateMesh.new()
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.top_level = true
		add_child(mi)
		if i == 0:
			_fan = mi
			mi.mesh = ArrayMesh.new()
		else:
			_rays = mi
	_rays.visible = false
	# Hers behind her when she does it: violet, blue and white, out from the middle.
	var im := _rays.mesh as ImmediateMesh
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols: Array[Color] = [Color(0.36, 0.2, 0.75), Color(0.2, 0.32, 0.78), Color(0.55, 0.36, 0.92), Color(0.95, 0.92, 1.0), Color(0.3, 0.16, 0.66), Color(0.62, 0.5, 0.96)]
	var n := 44
	for i in n:
		im.surface_set_color(cols[(i * 5 + i / 3) % cols.size()])
		im.surface_add_vertex(Vector3.ZERO)
		im.surface_add_vertex(Vector3(cos(TAU * i / n), sin(TAU * i / n), 0) * 6.0)
		im.surface_add_vertex(Vector3(cos(TAU * (i + 1) / n), sin(TAU * (i + 1) / n), 0) * 6.0)
	im.surface_end()


## Four rocks about where it will stand, to be behind.
func _rock(i: int) -> void:
	stand = on_ground(den_at.lerp(home, 0.46))
	var to := ((home - stand) * Vector3(1, 0, 1)).normalized()
	var a: float = [[0.95, -0.95, 2.1, -2.1], [0.6, -1.25, 1.75, -2.2], [1.25, -0.6, 2.2, -1.75]][turn % 3][i]
	var away: Array[Vector3] = _places()
	away.append(den_at)
	away.append_array(rocks)
	var p := open_spot(stand + to.rotated(Vector3.UP, a) * 3.7, 0.7, 2.0, away, 1.9)
	if flat(p, stand) < 2.6:
		return
	var r := model(&"rock_tall", p, 1.55, stand - p)
	r.rotation.y += a * 3.0
	solid(r, 0.75)
	rocks.append(p)


# --- Angel --------------------------------------------------------------------------------

const WANTS := [[&"carrot", 1.15], [&"apple", 1.5], [&"flower", 1.2]]


## Her own, and he knows it. What he wants stands in the grass a way off.
func _angel(b: Dictionary) -> void:
	b.st = &"sulk"
	var n: Node3D = b.node
	n.scale = Vector3.ONE * SIZE * 1.08
	(b.cue as Node3D).visible = false
	var want: Array = WANTS[turn % WANTS.size()]
	var side := ((n.global_position - _arena_c) * Vector3(1, 0, 1)).normalized() if _arena_c != Vector3.INF else dir
	var at := open_spot(n.global_position + side.cross(Vector3.UP) * (5.0 if turn % 2 == 0 else -5.0), 0.6, 4.0, _places(), 2.0)
	treat = model(want[0], at + Vector3(0, 0.3, 0), want[1])
	treat.set_meta(&"home", treat.global_position)
	if want[0] == &"carrot":
		tint(treat, Color(1.0, 0.5, 0.12), 0.2)
	elif want[0] == &"apple":
		tint(treat, Color(0.95, 0.2, 0.15), 0.2)
	else:
		tint(treat, Color(1.0, 0.45, 0.7), 0.2)
	treat.set_meta(&"cue", ground_cue(at, Color(1.0, 0.85, 0.3), 0.7, 1.8))
	# (Not while there are bunnies to go for: a yellow ring round a flower, and yellow was "stop". 2026-12-31)
	(treat.get_meta(&"cue") as Node3D).visible = false
	# A thought over him: a little cloud, and it in the cloud.
	_wish = Node3D.new()
	add_child(_wish)
	for q: Vector3 in [Vector3(0, 0, 0), Vector3(0.24, -0.04, 0), Vector3(-0.24, -0.04, 0), Vector3(0.1, 0.13, 0), Vector3(-0.12, 0.12, 0)]:
		var pf := glow_sprite(&"puff", Vector3.ZERO, 0.75, Color(1, 1, 1, 0.95))
		pf.reparent(_wish)
		pf.position = q
		pf.no_depth_test = false
		pf.render_priority = -1
	var w := part(want[0], _wish, Vector3.ZERO, 0.62)
	tint(w, Color(1.0, 0.5, 0.12) if want[0] == &"carrot" else (Color(0.95, 0.2, 0.15) if want[0] == &"apple" else Color(1.0, 0.45, 0.7)), 0.3)


func _treat_waits(_delta: float) -> void:
	var b := bunnies[3]
	if _wish != null:
		_wish.visible = b.st == &"sulk" and phase == &"play"
		var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
		_wish.global_position = (b.node as Node3D).global_position + Vector3(0, 1.75 + 0.05 * sin(t * 2.4), 0)
		if cam != null:
			var to := (cam.global_position - _wish.global_position) * Vector3(1, 0, 1)
			if to.length() > 0.2:
				_wish.global_basis = Basis.looking_at(-to, Vector3.UP)
	if treat != null and is_instance_valid(treat) and treat.has_meta(&"cue"):
		(treat.get_meta(&"cue") as Node3D).visible = not _has_treat and safe < NEED and phase == &"play" and _nearest().is_empty()
	if treat == null or not is_instance_valid(treat):
		return
	if _has_treat:
		treat.global_position = Kit.mouth(player) + Vector3(0, -0.04, 0)
		treat.global_rotation = Vector3(0, player.global_rotation.y, 1.35)
	elif b.st == &"sulk":
		treat.global_position = (treat.get_meta(&"home") as Vector3) + Vector3(0, 0.08 + 0.06 * sin(t * 3.0), 0)
		treat.rotation.y += 0.02


func _sulks(b: Dictionary, delta: float) -> void:
	# His back to you, and his foot going.
	var n: Node3D = b.node
	var off := (n.global_position - player.global_position) * Vector3(1, 0, 1)
	var near := off.length() < 4.5
	var yaw := atan2(-off.x, -off.z)
	n.rotation = Vector3(0.05, lerp_angle(n.rotation.y, yaw if near or _has_treat else yaw + 1.2, 1.0 - exp(-7.0 * delta)), 0.0)
	if _has_treat and near:
		n.rotation.y = lerp_angle(n.rotation.y, yaw + PI, 0.35)
	_ears(b, 0.35 if not near else 0.8, delta)
	var foot := n.get_node_or_null(^"FootR") as Node3D
	if foot != null:
		foot.rotation.x = -0.5 * maxf(0.0, sin(b.t * 13.0))
	if near and not b.has("huffed"):
		b.huffed = true
		scene_cue(&"pinkie_squeak", -5.0, 0.8)
		say("That's Angel. He, um... wants.")


## One bite. Over his shoulder with it. Well? Get going.
func _fed(b: Dictionary) -> void:
	_has_treat = false
	b.st = &"bite"
	b.t = 0.0
	var tr := treat
	treat = null
	(tr.get_meta(&"cue") as Node3D).visible = false
	var n: Node3D = b.node
	var d := (player.global_position - n.global_position) * Vector3(1, 0, 1)
	n.rotation = Vector3(0, atan2(-d.x, -d.z), 0)
	var front := n.global_position + d.normalized() * 0.42 + Vector3(0, 0.62, 0)
	var tw := tr.create_tween()
	tw.tween_property(tr, "global_position", front, 0.25)
	tw.tween_interval(0.3)
	tw.tween_callback(func() -> void:
		scene_cue(&"rock_plonk", -8.0, 2.2)
		burst(front, Color(1.0, 0.7, 0.3), 6, 0.0))
	tw.tween_interval(0.35)
	var over := on_ground(n.global_position - d.normalized() * 2.6)
	tw.tween_method(func(k: float) -> void:
		tr.global_position = front.lerp(over, k) + Vector3(0, 5.6 * k * (1.0 - k), 0)
		tr.rotation = Vector3(k * 9.0, 0, k * 4.0), 0.0, 1.0, 0.6)
	tw.tween_property(tr, "scale", Vector3.ONE * 0.01, 0.5).set_delay(1.0)
	tw.tween_callback(tr.queue_free)


## Where the bunnies are, and her bush: nobody is put down on top of either.
func _places() -> Array[Vector3]:
	var out: Array[Vector3] = [bush_at]
	for b in bunnies:
		out.append((b.node as Node3D).global_position)
	return out


func _bunny(at: Vector3) -> void:
	var n: Node3D = CrittersScript._model(CrittersScript.BUNNY, "Bunny", &"bunny", {"fur": FUR[bunnies.size() % FUR.size()]})
	add_child(n)
	GameProps.no_cues(n)
	var card := part(&"house_tag", n, Vector3(0, 0.2, -0.17), 0.3)
	card.rotation = Vector3(0.14, PI, 0.06)
	n.global_position = at
	n.scale = Vector3.ONE * SIZE
	n.rotation.y = rng.randf() * TAU
	bunnies.append({"node": n, "cue": ground_cue(at, CALM, 1.0, 1.1), "sign": _sign(), "st": &"nibble", "looks": 0, "t": 1.0, "len": 1.0,
		"from": at, "to": at, "who": null, "seat": 0})


## The mark over a bunny that has seen you: a stroke and a dot, thick enough to read across the meadow.
func _sign() -> Node3D:
	var root := Node3D.new()
	add_child(root)
	root.visible = false
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = WARY
	var rim := StandardMaterial3D.new()
	rim.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rim.albedo_color = Color(0.2, 0.08, 0.16)
	rim.cull_mode = BaseMaterial3D.CULL_FRONT
	rim.grow = true
	rim.grow_amount = 0.035
	m.next_pass = rim
	var bar := CylinderMesh.new()
	bar.top_radius = 0.11
	bar.bottom_radius = 0.055
	bar.height = 0.42
	var dot := SphereMesh.new()
	dot.radius = 0.08
	dot.height = 0.16
	for part_: Array in [[bar, 0.38], [dot, 0.06]]:
		var mi := MeshInstance3D.new()
		mi.mesh = part_[0]
		mi.material_override = m
		mi.position.y = part_[1]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	root.set_meta(&"mat", m)
	return root


# --- the bunnies --------------------------------------------------------------------------

func _ears(b: Dictionary, back: float, delta: float, tall := 1.0) -> void:
	for e: String in ["EarL", "EarR"]:
		var ear := (b.node as Node3D).get_node_or_null(e) as Node3D
		if ear != null:
			var k := 1.0 - exp(-delta * 16.0)
			ear.rotation.x = lerpf(ear.rotation.x, back, k)
			ear.scale.y = lerpf(ear.scale.y, tall, k)


func _live(delta: float) -> void:
	for b in bunnies:
		b.t += delta
		var n: Node3D = b.node
		var mark: Node3D = b.sign
		if mark.visible:
			mark.global_position = n.global_position + Vector3(0, 1.12 + 0.03 * sin(t * 9.0), 0)
			mark.scale = mark.scale.lerp(Vector3.ONE * (1.25 if b.st == &"up" else 0.75), 1.0 - exp(-delta * 18.0))
		match b.st:
			&"sulk":
				_sulks(b, delta)
			&"bite":
				_ears(b, 0.0, delta)
				n.rotation.x = -0.25 * sin(clampf((b.t - 0.25) / 0.4, 0.0, 1.0) * PI)
			&"nibble":
				_ears(b, 1.0, delta)
				# Down to the grass, nibble, nibble.
				n.rotation.x = lerpf(n.rotation.x, -0.42 + 0.05 * sin(b.t * 24.0), 1.0 - exp(-delta * 12.0))
			&"wary":
				# It has stopped chewing.
				_ears(b, 0.5, delta)
				n.rotation.x = lerpf(n.rotation.x, -0.12, 1.0 - exp(-delta * 14.0))
			&"up":
				_ears(b, 0.0, delta, 1.35)
				n.rotation.x = lerpf(n.rotation.x, 0.12, 1.0 - exp(-delta * 18.0))
				(b.cue as Node3D).scale = Vector3.ONE * lerpf(1.45, 0.75, clampf(b.t / float(b.len), 0.0, 1.0))
			&"bolt", &"climb", &"down":
				var secs := 0.6 if b.st == &"bolt" else 0.45
				var k := clampf(b.t / secs, 0.0, 1.0)
				var to: Vector3 = b.to if b.st == &"bolt" else (_by_her(b) if b.st == &"down" else _seat_of(b))
				var hops := 2.0 if b.st == &"bolt" else 1.0
				n.global_position = (b.from as Vector3).lerp(to, k) + Vector3(0, absf(sin(k * PI * hops)) * (0.4 if hops > 1.0 else 0.8), 0)
				_ears(b, 1.3, delta)
				if b.st == &"bolt":
					(b.cue as Node3D).global_position = on_ground(n.global_position)
				n.rotation.x = 0.0
				if k >= 1.0:
					if b.st == &"bolt":
						(b.cue as Node3D).visible = true
						(b.cue as Node3D).global_position = n.global_position
						# Still after it? Then it is not stopping here. (You cannot run one down.)
						if phase == &"play" and player_speed() > SOFT and flat(player.global_position, n.global_position) < 4.5 and _toward(b):
							_hop_off(b, 3.0)
						elif phase == &"play" and player_speed() > SOFT and flat(player.global_position, n.global_position) < NOTICE and _toward(b):
							# (It sat down with a green ring under it, and green is "come on": off again 0.1 s later, four
							# times running. It says so now: 2027-01-02.)
							_hear(b, player.global_position)
						else:
							_back_to_grass(b, 1.2)
					else:
						b.st = &"by" if b.st == &"down" else &"ride"
			&"by":
				# After her, a hop at a time, and sat round her when she stops.
				var spot := _by_her(b)
				var off := (spot - n.global_position) * Vector3(1, 0, 1)
				var far := off.length()
				if far > 0.12:
					var p := n.global_position.move_toward(spot, minf(4.5, 1.0 + far * 3.0) * delta)
					n.global_position = on_ground(p) + Vector3(0, absf(sin(b.t * 11.0)) * minf(0.22, far * 0.4), 0)
					n.rotation = Vector3(0, atan2(-off.x, -off.z), 0)
				else:
					n.global_position = on_ground(n.global_position)
					var look := player.global_position - n.global_position
					n.rotation = Vector3(0, lerp_angle(n.rotation.y, atan2(-look.x, -look.z), 1.0 - exp(-delta * 6.0)), 0)
				_ears(b, 0.0, delta)
			&"ride":
				n.global_position = _seat_of(b)
				var f := way_of(b.who)
				n.rotation = Vector3(0, atan2(-f.x, -f.z), 0)
				# Ears stream back when you gallop.
				_ears(b, clampf(((b.who as Node3D).get(&"velocity") as Vector3).length() / 5.0, 0.0, 1.3), delta)


## Nose to tail along somepony's back.
func _seat_of(b: Dictionary) -> Vector3:
	var who: Node3D = b.who
	return who.global_position + way_of(who) * (0.16 - 0.3 * int(b.seat)) + Vector3(0, BACK - 0.02, 0)


## Its place on the ground round her.
func _place_by_her(b: Dictionary) -> Vector3:
	var f := way_of(pony)
	var side := f.cross(Vector3.UP)
	var at: Vector3 = [f * 0.75 + side * 0.85, f * 0.75 - side * 0.85, f * 0.1 - side * 1.15][int(b.seat) % 3]
	return on_ground(pony.global_position + at)


## The same, and never in the bush.
func _by_her(b: Dictionary) -> Vector3:
	var p := _place_by_her(b)
	var off := (p - bush_at) * Vector3(1, 0, 1)
	if off.length() < 1.15:
		var way := off.normalized() if off.length() > 0.05 else (bush_at - home).cross(Vector3.UP).normalized()
		p = on_ground(bush_at + way * 1.15)
	return p


func _light(b: Dictionary, color: Color, size: float) -> void:
	GroundCueScript.set_color(b.cue as Decal, color)
	(b.cue as Node3D).scale = Vector3.ONE * size
	var mark: Node3D = b.sign
	mark.visible = color != CALM
	if mark.visible:
		(mark.get_meta(&"mat") as StandardMaterial3D).albedo_color = color


## The warning: half up, yellow, and it turns to where you are.
func _hear(b: Dictionary, at: Vector3) -> void:
	b.st = &"wary"
	b.t = 0.0
	b.len = HEARD
	var n: Node3D = b.node
	var to := at - n.global_position
	n.create_tween().tween_property(n, "rotation:y", n.rotation.y + wrapf(atan2(-to.x, -to.z) - n.rotation.y, -PI, PI), 0.35)
	(b.sign as Node3D).scale = Vector3.ONE * 0.05
	_light(b, WARY, 1.1)
	scene_cue(&"pop_up", -13.0, 1.2)


func _look_up(b: Dictionary) -> void:
	b.st = &"up"
	b.t = 0.0
	# (One you have frightened looks longer: to charge at them costs as much as it did when they were off without a word.)
	b.len = rng.randf_range(1.5, 1.9) / kind + (SHAKEN if bool(b.get("jumpy", false)) else 0.0)
	b.looks += 1
	b.hushed = false
	_pushing = 0.0
	_light(b, ALERT, 1.45)
	scene_cue(&"pop_up", -7.0, 1.6)


func _back_to_grass(b: Dictionary, calm := 0.0) -> void:
	b.st = &"nibble"
	b.t = 0.0
	b.len = maxf(calm, rng.randf_range(1.0, 1.5)) * kind
	_light(b, CALM, 1.0)


func _climb_on(b: Dictionary, who: Node3D, seat: int) -> void:
	b.st = &"climb"
	b.t = 0.0
	b.from = (b.node as Node3D).global_position
	b.who = who
	b.seat = seat
	(b.node as Node3D).scale = Vector3.ONE * SEAT * 1.1
	(b.cue as Node3D).visible = false
	(b.sign as Node3D).visible = false
	scene_cue(&"pinkie_boing", -6.0, 1.5)
	burst((b.from as Vector3) + Vector3(0, 0.5, 0), CALM, 7, 0.0)


# --- the count ----------------------------------------------------------------------------

## A SOFT WORD (E) TO ONE THAT IS LOOKING AT YOU, stood still: its ears come down that much sooner. (Standing still was a
## third of the game, and nothing to do in it, 2026-12-25.) Never while you move.
const HUSHED := 0.7


func _to_hush() -> Dictionary:
	var b := _nearest()
	if phase != &"play" or safe >= NEED or b.is_empty() or b.st != &"up" or bool(b.get("hushed", false)) or player_speed() > 0.7 \
			or b.t < 0.15 or float(b.len) - b.t < HUSHED or flat(player.global_position, (b.node as Node3D).global_position) > NOTICE + 1.0:
		return {}
	return b


func can_act() -> bool:
	return not _to_hush().is_empty()


func act() -> void:
	var b := _to_hush()
	if b.is_empty():
		return
	if player.has_method("play_once"):
		player.call("play_once", &"nod")
	_hush(b, player)


func _hush(b: Dictionary, who: Node3D) -> void:
	b.hushed = true
	b.len = b.t + HUSHED
	sound(&"sparkle", who.global_position)
	var from := who.global_position + Vector3(0, 1.5, 0) + way_of(who) * 0.5
	var h := glow_sprite(&"heart", from, 0.3, HEART)
	var tw := h.create_tween()
	tw.tween_property(h, "global_position", (b.node as Node3D).global_position + Vector3(0, 0.9, 0), 0.4).set_ease(Tween.EASE_OUT)
	tw.tween_property(h, "scale", Vector3.ZERO, 0.15)
	tw.tween_callback(h.queue_free)


## Three hearts over her, side on to you, wherever she goes.
func _wear_hearts(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var side := cam.global_basis.x if cam != null else Vector3.RIGHT
	for i in hearts_up.size():
		var h := hearts_up[i]
		if not is_instance_valid(h):
			continue
		h.visible = phase == &"play" and not done
		h.global_position = pony.global_position + Vector3(0, 3.2 + (0.08 if i == 1 else 0.0), 0) + side * (i - 1) * 0.46


func _fill_heart(i: int, color := HEART) -> void:
	if i >= hearts_up.size() or not is_instance_valid(hearts_up[i]):
		return
	var h := hearts_up[i]
	h.modulate = color
	h.scale = Vector3.ONE * 2.2
	h.create_tween().tween_property(h, "scale", Vector3.ONE * 1.15, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# --- show ---------------------------------------------------------------------------------

func demo(_d: float, st: float) -> void:
	var b := bunnies[0]
	var at: Vector3 = (b.node as Node3D).global_position
	if _demo == 0:
		_demo = 1
		b.st = &"nibble"
		say("Oh! The poor little thing...")
		pony_to(home.lerp(at, 0.55), 2.4)
	elif _demo == 1 and st >= 1.3:
		_demo = 2
		_hear(b, pony.global_position)
	elif _demo == 2 and st >= 1.3 + HEARD:
		# Ears up: and she is a statue.
		_demo = 3
		_look_up(b)
		b.len = 1.5
		pony_to(pony.global_position, 1.0)
		show_mood(&"oh", 1.5)
	elif _demo == 3 and st >= 2.8 and not bool(b.get("hushed", false)):
		# (She has a word with it.)
		_hush(b, pony)
	elif _demo == 3 and st >= 3.4:
		_demo = 4
		_back_to_grass(b, 4.0)
		show_mood(&"happy", 2.4)
		pony_to(at, 2.4)
	elif _demo == 4 and (flat(pony.global_position, at) < 1.3 or st >= 5.3):
		_demo = 5
		_climb_on(b, pony, 0)


func demo_focus() -> Vector3:
	if bunnies.is_empty():
		return super()
	return pony.global_position.lerp((bunnies[0].node as Node3D).global_position, 0.5) + Vector3(0, 0.6, 0)


func start_play() -> void:
	if _demo < 5:
		_climb_on(bunnies[0], pony, 0)
	_her_place()
	LookHere.at(self, (_nearest().get("node", pony) as Node3D).global_position)


## How far out she has come: behind her bush, peeping round it, right out in front.
func _her_place() -> void:
	var side := dir.cross(Vector3.UP)
	var at: Vector3 = [home, home + side * 1.5 + dir * 0.6, home + side * 1.6 + dir * 2.2, home + dir * 3.0][mini(safe, 3)]
	pony_to(at, 2.2)


# --- play ---------------------------------------------------------------------------------

func hint_point() -> Vector3:
	var b := _nearest()
	if b.is_empty() and safe < NEED and treat != null and not _has_treat:
		return treat.global_position
	return (b.node as Node3D).global_position if not b.is_empty() else Vector3.INF


func _nearest() -> Dictionary:
	if safe >= NEED:
		return {}
	var best := {}
	var d := INF
	for i in range(1, bunnies.size()):
		var b := bunnies[i]
		if b.st in [&"nibble", &"wary", &"up"]:
			var q := flat(player.global_position, (b.node as Node3D).global_position)
			if q < d:
				d = q
				best = b
	return best


func step(delta: float, dist: float) -> void:
	sub_t += delta
	if safe >= NEED:
		if sub == &"":
			# All of them, round her feet. A breath.
			_end_t += delta
			if not pony.call("is_dashing"):
				pony_face(player.global_position)
			if _end_t >= 1.5 and beast != null:
				_go(&"hush")
			return
		_cockatrice(delta)
		return
	var angel := bunnies[3]
	if angel.st == &"sulk":
		if not _has_treat and flat(player.global_position, treat.global_position) < 1.35:
			_has_treat = true
			(treat.get_meta(&"cue") as Node3D).visible = false
			sound(&"forage_pick", player.global_position)
			scene_cue(&"okay_sparkle", -6.0, 1.2)
		elif _has_treat and flat(player.global_position, (angel.node as Node3D).global_position) < 2.2:
			_fed(angel)
	elif angel.st == &"bite" and angel.t > 1.5:
		_take(angel)
	_pool.visible = got > safe
	_pool.global_position = on_ground(pony.global_position)
	if got > safe and dist <= HOME:
		_hand_over()
	if not pony.call("is_dashing"):
		pony_face(player.global_position)
	var near := _nearest()
	var speed := player_speed()
	for i in range(1, bunnies.size()):
		var b := bunnies[i]
		var d := flat(player.global_position, (b.node as Node3D).global_position)
		match b.st:
			&"nibble", &"wary":
				# (Near enough and going gently, or stopped: it comes the rest of the way itself.)
				# (Come at the run right up to one that has just heard you, and it is off.)
				# (One that has seen you run is off from under you whenever you come at it like that, till it has had its look
				# at you: there was time to run them down between two looks.)
				# (And never from under a green light: at a run, near, it goes yellow first.)
				if speed > SOFT and d < rush and _toward(b) and b.st == &"nibble" and bool(b.get("jumpy", false)):
					_hear(b, player.global_position)
				if speed > SOFT and d < rush and _toward(b) and b.st == &"wary" and b.t > TO_STOP:
					_bolt(b)
					return
				# (One that you frightened has its look at you first, run up to it as you like.)
				var looks_first: bool = b.st == &"wary" and bool(b.get("jumpy", false))
				if not looks_first and (d <= REACH and (b.st != &"wary" or speed < SOFT) or d <= COMES and speed < SOFT):
					_take(b)
				elif b.st == &"wary":
					if b.t >= float(b.len):
						_look_up(b)
				elif b == near and (d < NOTICE and b.t >= float(b.len) or b.looks > 0 and d < AGAIN and b.looks % 2 == 1 and b.t > 0.35 \
						or bool(b.get("jumpy", false)) and speed > SOFT and d < AGAIN and _toward(b) and b.t > 0.3):
					_hear(b, player.global_position)
			&"up":
				_pushing = _pushing + delta if speed > SOFT and d < NOTICE + 1.5 and _toward(b) else maxf(0.0, _pushing - delta)
				if b.t >= float(b.len):
					# (Stood still for it: it has made up its mind about you, and stays calm a little longer.)
					b.jumpy = false
					_back_to_grass(b, 1.4 if b.looks < 2 else 2.2)
				elif _pushing > grace:
					_bolt(b)
					return


## Down off your back, every one that is on it.
func _hand_over() -> void:
	for i in range(1, bunnies.size()):
		var b := bunnies[i]
		if b.who == player and b.st in [&"ride", &"climb"]:
			b.st = &"down"
			b.t = 0.0
			b.from = (b.node as Node3D).global_position
			b.who = pony
			(b.node as Node3D).scale = Vector3.ONE * SIZE * 0.8
			_fill_heart(safe)
			safe += 1
	_pool.visible = false
	sound(&"sparkle", pony.global_position)
	scene_cue(&"pinkie_boing", -8.0, 1.3)
	hearts(2)
	pony_act(&"hop")
	show_mood(&"happy", 2.4)
	if safe >= NEED:
		say("There, there. You're safe now.")
		pony_to(pony.global_position, 1.0)
	else:
		say("Oh, thank you!" if safe == 1 else "Oh my...")
		_her_place()


## Are you running AT it? (Past it, or home to her with another, is nothing to it.)
func _toward(b: Dictionary) -> bool:
	var to := (((b.node as Node3D).global_position - player.global_position) * Vector3(1, 0, 1)).normalized()
	var v: Vector3 = player.get(&"velocity") if player is CharacterBody3D else Vector3.ZERO
	var way := (v * Vector3(1, 0, 1)).normalized()
	# (With one on your back, straight for her: only one you all but run over minds. It minded from 8 m, if it
	# happened to sit beyond her.)
	if got > safe and flat((b.node as Node3D).global_position, player.global_position) > rush:
		if way.dot(((pony.global_position - player.global_position) * Vector3(1, 0, 1)).normalized()) > 0.85:
			return false
	return way.dot(to) > 0.5


func _take(b: Dictionary) -> void:
	got += 1
	_climb_on(b, player, got - 1)
	sound(&"sparkle", (b.from as Vector3))
	_fill_heart(got - 1, HALF)
	show_mood(&"happy", 1.6)


func _hop_off(b: Dictionary, how_far: float) -> void:
	var n: Node3D = b.node
	var away := (n.global_position - player.global_position) * Vector3(1, 0, 1)
	away = away.normalized() if away.length() > 0.1 else dir
	# A hop or two off, never up against the meadow's edge.
	var slant := rng.randf_range(-0.6, 0.6)
	var to := n.global_position
	var best := -1.0
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5]:
		var p := n.global_position + away.rotated(Vector3.UP, slant + turn) * how_far
		var in_it := flat(p, _arena_c) <= 7.8
		if not in_it:
			p = _arena_c + ((p - _arena_c) * Vector3(1, 0, 1)).normalized() * 7.0
		# (And not back past you: turned round at the edge, it hopped into the arms of whoever had frightened it.)
		# (Nor behind a rock, where the next thing you knew of it was two ears.)
		var far := flat(p, player.global_position) - (0.0 if open_line(player.global_position, p) else 3.0)
		if far > best + 0.3:
			best = far
			to = p
		if in_it:
			break
	b.looks = 1
	b.jumpy = true
	b.st = &"bolt"
	b.t = 0.0
	b.from = n.global_position
	b.to = open_spot(to, 0.8, 4.0, _places(), 1.6)
	var way := (b.to as Vector3) - n.global_position
	n.rotation.y = atan2(-way.x, -way.z)
	_light(b, CALM, 1.0)
	# (Its light goes with it: a bunny off with none was one you had lost. Not yellow, that is for stopping.)
	scene_cue(&"pinkie_squeak", -6.0, 1.7)
	puff(n.global_position + Vector3(0, 0.2, 0), 0.9, Color(0.85, 0.95, 0.7, 0.7))


## Frightened: off it goes, and that is a miss.
func _bolt(b: Dictionary) -> void:
	_hop_off(b, BOLT)
	if misses < 2:
		say("Oh! Careful...")
	# A little kinder every time.
	kind = minf(kind + 0.08, 1.25)
	grace = minf(grace + 0.06, 0.75)
	_pushing = 0.0
	fail()


func make_easier() -> void:
	kind = maxf(kind, 1.25)
	grace = maxf(grace, 0.75)
	rush = 1.7


# --- it is not only a chicken ---------------------------------------------------------------

func _go(to: StringName) -> void:
	sub = to
	sub_t = 0.0
	_mode = &"beast"


func _tick(at: float, delta: float) -> bool:
	return sub_t >= at and sub_t - delta < at


static func _yaw_to(d: Vector3) -> float:
	return atan2(-d.x, -d.z)


## `n` is stone from the ground to `k` of the way up it (its height `tall`).
func _petrify(n: Node3D, k: float, tall: float) -> void:
	if n == null or not is_instance_valid(n):
		return
	var id := n.get_instance_id()
	if not _stoned.has(id):
		if k <= 0.0:
			return
		_stoned[id] = [n, n.find_children("*", "GeometryInstance3D", true, false)]
	var line := 100000.0 if k <= 0.0 else -5000.0 - (n.global_position.y - 0.1 + (tall + 0.2) * k)
	for m: Variant in (_stoned[id] as Array)[1]:
		if is_instance_valid(m) and not m is Decal and not m is Sprite3D:
			(m as GeometryInstance3D).set_instance_shader_parameter(&"color_to", line)
	if k <= 0.0:
		_stoned.erase(id)


func _all_well() -> void:
	for e: Array in _stoned.values().duplicate():
		if is_instance_valid(e[0]):
			_petrify(e[0], 0.0, 1.0)
	_stoned.clear()


## Its own body: how far its wings are out, its head and its legs. `cower` 0 to 1.
func _pose_beast(wing: float, beat: float, cower: float, delta: float) -> void:
	if beast == null:
		return
	var flap := 0.35 * sin(t * beat) if beat > 0.0 else 0.06 * sin(t * 2.0)
	for s: Array in [["WingL", 1.0], ["WingR", -1.0]]:
		var w := _b[s[0]] as Node3D
		if w != null:
			w.rotation = Vector3(0.0, float(s[1]) * lerpf(1.25, 0.15, wing), float(s[1]) * (lerpf(-0.7, 0.15, wing) + flap * wing))
	var h := _b["Head"] as Node3D
	if h != null:
		h.rotation = h.rotation.lerp(Vector3(0.25 * cower + 0.05 * sin(t * 3.0), 0.0, 0.08 * sin(t * 1.7) * (1.0 - cower)), 1.0 - exp(-8.0 * delta))
	if _b["Lids"] != null:
		(_b["Lids"] as Node3D).visible = eyes < 0.5
		(_b["Lids"] as Node3D).rotation = h.rotation


func _legs(speed: float) -> void:
	for s: Array in [["LegL", 0.0], ["LegR", PI]]:
		var l := _b[s[0]] as Node3D
		if l != null:
			l.rotation.x = 0.6 * sin(t * 9.0 + float(s[1])) * clampf(speed, 0.0, 1.0)


const SPREAD := 0.3
const SEES := 8.5


func _cockatrice(delta: float) -> void:
	_blow = maxf(0.0, _blow - delta)
	match sub:
		&"hush":
			# The birds stop.
			if _tick(0.05, delta):
				scene_cue(&"hush", 0.0)
				show_mood(&"oh", 2.0)
			pony_face(den_at)
			den.rotation.z = 0.05 * sin(t * 34.0) * float(fposmod(sub_t, 0.9) < 0.35)
			beast.visible = sub_t > 1.2
			beast.rotation.y = atan2((_hers() - den_at).x, (_hers() - den_at).z)
			beast.global_position = den_at + Vector3(0, -1.5 + 1.25 * smoothstep(1.2, 1.55, sub_t), 0)
			eyes = 0.0
			_pose_beast(0.0, 0.0, 0.0, delta)
			if _tick(1.3, delta):
				scene_cue(&"cluck", 2.0)
			if _tick(1.9, delta):
				say("Oh! It's only a chicken.")
				show_mood(&"happy", 2.0)
				_her = pony.global_position
				pony_to(_her.move_toward(den_at, maxf(0.0, flat(_her, den_at) - 2.7)), 3.4)
			if sub_t > 3.7:
				_go(&"rises")
				_from = den_at + Vector3(0, -0.25, 0)
				scene_cue(&"squawk", 2.0)
				show_mood(&"gasp", 3.0)
				jolt(0.3)
				for i in 7:
					puff(den_at + Vector3(sin(i) * 0.8, 0.9, cos(i) * 0.8), 1.2, Color(0.5, 0.85, 0.4, 0.8), 1.2, 0.8)
		&"rises":
			# Up, and up; over her; and down on this side of her.
			var up := smoothstep(0.0, 0.7, sub_t)
			var over := smoothstep(1.2, 2.0, sub_t)
			beast.global_position = _from.lerp(stand, over) + Vector3(0, 2.3 * up * (1.0 - over) + 0.6 * sin(over * PI), 0)
			var at_you := player.global_position - beast.global_position
			beast.rotation = Vector3(0, lerp_angle(beast.rotation.y, atan2(at_you.x, at_you.z), 1.0 - exp(-5.0 * delta)), 0)
			eyes = 1.0 if sub_t < 1.9 else 0.0
			_pose_beast(1.0, 16.0, 0.0, delta)
			_legs(0.5)
			if int(sub_t / 0.24) != int((sub_t - delta) / 0.24):
				scene_cue(&"whoosh_by", -12.0, 0.7)
			if _tick(0.85, delta):
				# She is in that bush before you can say eep.
				say("EEP!")
				_from_her()
			if sub_t > 0.85:
				_dives(sub_t - 0.85)
			if sub_t > 2.0:
				beast.global_position = stand
				sound(&"delivery_thud", stand)
				jolt(0.2)
				for i in 8:
					var a := TAU * i / 8
					puff(stand + Vector3(sin(a), 0.15, cos(a)), 1.3, Color(0.85, 0.78, 0.6, 0.7), 0.4, 0.7)
				look_yaw = beast.rotation.y
				_go(&"bunnies")
		&"bunnies":
			# It looks at them. That is all it does.
			var at := _middle_of_them() - stand
			look_yaw = lerp_angle(look_yaw, atan2(at.x, at.z), 1.0 - exp(-6.0 * delta))
			beast.rotation.y = look_yaw
			eyes = smoothstep(0.2, 0.5, sub_t)
			_pose_beast(1.0, 5.0, 0.0, delta)
			_draw_fan(eyes, ALERT)
			_dives(9.0)
			if _tick(0.5, delta):
				scene_cue(&"to_stone", 2.0)
			for i in bunnies.size():
				var bn: Dictionary = bunnies[i]
				bn.st = &"stone"
				_petrify(bn.node, smoothstep(0.5 + i * 0.15, 1.3 + i * 0.15, sub_t), 1.0)
			if _tick(1.2, delta):
				say("My bunnies! H-help...!")
			if sub_t > 2.1:
				eyes = 0.0
				_go(&"round")
				_see = &"shut"
				_see_t = 0.35
				var cue := ground_cue(den_at, HEART, 1.5, 2.6)
				_pool.queue_free()
				_pool = cue
		&"round":
			_round_it(delta)
		&"statue":
			# All the way up. A moment of that is enough for anypony.
			ride(_from, true)
			_petrify(player, 1.0, 1.9)
			eyes = move_toward(eyes, 0.0, delta * 4.0)
			_draw_fan(0.0, ALERT)
			_pose_beast(0.5, 0.0, 0.0, delta)
			_dives(9.0)
			if sub_t > 1.5:
				ride_end()
				stone = 0.0
				_petrify(player, 0.0, 1.9)
				_crumbs(player.global_position)
				if player.has_method("play_once"):
					player.call("play_once", &"shake")
				_go(&"round")
				_see = &"shut"
				_see_t = -0.7
				fail()
		&"brave":
			_brave(delta)
		&"walk":
			_walk(delta)
		&"stare":
			_stare(delta)
		&"sorry":
			_sorry(delta)


func _hers() -> Vector3:
	return pony.global_position


func _middle_of_them() -> Vector3:
	var m := Vector3.ZERO
	for bn in bunnies:
		m += (bn.node as Node3D).global_position / bunnies.size()
	return m


func _from_her() -> void:
	_her = pony.global_position
	_her_yaw = _yaw_to(den_at - _her)
	fly.hold(&"cower")


## Head first into the leaves, and there she stays, shaking.
func _dives(s: float) -> void:
	var k := clampf(s / 0.4, 0.0, 1.0)
	var in_it := on_ground(den_at + dir * 0.25)
	fly.put(_her.lerp(in_it, k) + Vector3(0, sin(k * PI) * 1.1 - 0.22 * k, 0) + (Vector3(0.025 * sin(t * 47.0), 0, 0) if k >= 1.0 else Vector3.ZERO), _her_yaw, -0.5 * sin(k * PI))
	den.rotation.z = 0.03 * sin(t * 40.0) if k >= 1.0 else 0.0


func _crumbs(at: Vector3) -> void:
	scene_cue(&"to_stone", 0.0, 1.3)
	for i in 9:
		puff(at + Vector3(sin(i * 0.7) * 0.6, 0.3 + 0.15 * i, cos(i * 0.7) * 0.6), 0.8, Color(0.74, 0.76, 0.82, 0.85), -0.4, 0.7)


## Is `p` behind one of the rocks from where it stands?
func _hidden(p: Vector3) -> bool:
	for r in rocks:
		var q := r
		if flat(q, beast.global_position) > flat(p, beast.global_position):
			continue
		var on := Geometry2D.get_closest_point_to_segment(Vector2(q.x, q.z), Vector2(beast.global_position.x, beast.global_position.z), Vector2(p.x, p.z))
		if on.distance_to(Vector2(q.x, q.z)) < 0.78:
			return true
	return false


func _in_it(p: Vector3) -> bool:
	var d := (p - beast.global_position) * Vector3(1, 0, 1)
	return d.length() < SEES and absf(angle_difference(look_yaw, atan2(d.x, d.z))) < SPREAD + 0.25 / maxf(d.length(), 0.5) and not _hidden(p)


## Shut, coming open, open: its eyes; and you, going round.
func _round_it(delta: float) -> void:
	_see_t += delta
	_dives(9.0)
	_pool.scale = Vector3.ONE * (1.0 + 0.1 * sin(t * 5.0))
	var you := (player.global_position - beast.global_position) * Vector3(1, 0, 1)
	var at := atan2(you.x, you.z)
	var ways := turn % 3
	if ways == 1 and _see == &"shut":
		# It does not stay where it was.
		var to := stand + Vector3(sin(t * 0.7), 0, cos(t * 0.7)) * 0.9
		beast.global_position = on_ground(beast.global_position.move_toward(to, 1.1 * delta))
		_legs(1.0)
	else:
		_legs(0.0)
	var shut: float = by_tier(1.45, 1.2, 1.0) * kind
	var open: float = by_tier(1.5, 1.9, 2.2) / kind
	match _see:
		&"shut":
			eyes = 0.0
			look_yaw = lerp_angle(look_yaw, at, 1.0 - exp(-2.5 * delta))
			_draw_fan(0.45, CALM)
			if _see_t > shut:
				_see = &"waking"
				_see_t = 0.0
				scene_cue(&"pop_up", -7.0, 0.8)
		&"waking":
			# (One eye first, now and then: it is the same warning.)
			eyes = 1.0 if ways == 2 and fposmod(_see_t, 0.24) < 0.12 else 0.0
			look_yaw = lerp_angle(look_yaw, at, 1.0 - exp(-4.0 * delta))
			_draw_fan(0.75 + 0.25 * sin(t * 30.0), WARY)
			if _see_t > HEARD + by_tier(0.25, 0.12, 0.0):
				_see = &"open"
				_see_t = 0.0
				scene_cue(&"squawk", -6.0, 1.15)
		&"open":
			eyes = 1.0
			# (Slower than you can run round it: it can be outrun as well as hidden from.)
			look_yaw = rotate_toward(look_yaw, at, by_tier(0.55, 0.72, 0.9) * delta * (0.6 if eased else 1.0))
			_draw_fan(1.0, ALERT)
			if _see_t > open:
				_see = &"shut"
				_see_t = 0.0
	beast.rotation.y = look_yaw
	_pose_beast(1.0 if _see == &"open" else 0.35, 7.0 if _see == &"open" else 0.0, 0.0, delta)
	var was := stone
	if _see == &"open" and _in_it(player.global_position):
		stone += delta / (by_tier(1.25, 0.95, 0.75) * (1.4 if eased else 1.0))
		if was <= 0.0:
			scene_cue(&"to_stone", -2.0)
	else:
		stone = maxf(0.0, stone - delta * 0.8)
	if was > 0.0 or stone > 0.0:
		_petrify(player, stone * 0.92, 1.9)
	# (Not through it.)
	if you.length() < 1.0 and player is CharacterBody3D and not riding:
		player.global_position += (you.normalized() if you.length() > 0.05 else dir) * (1.0 - you.length())
	if stone >= 1.0:
		_from = player.global_position
		if misses < 2:
			say("Don't look at its eyes!")
		scene_cue(&"tw_china", -8.0, 0.6)
		_go(&"statue")
		return
	if flat(player.global_position, den_at) < 2.4:
		stone = 0.0
		_petrify(player, 0.0, 1.9)
		_draw_fan(0.0, CALM)
		_pool.visible = false
		_from = player.global_position
		_go(&"brave")


## What it sees, on the grass: a fan that lies on the ground, and stops at a rock.
func _draw_fan(k: float, color: Color) -> void:
	var im := _fan.mesh as ArrayMesh
	im.clear_surfaces()
	if k <= 0.01:
		return
	const ACROSS := 14
	const OUT := 6
	const ROW := OUT + 1
	var o := beast.global_position
	var rim := Color(color, 0.62 * k)
	# (In one go, not a corner at a time: 4 to 10 ms a tick, 2026-12-31.)
	var at := PackedVector3Array()
	var hue := PackedColorArray()
	at.resize((ACROSS + 1) * ROW)
	hue.resize(at.size())
	for i in ACROSS + 1:
		var a := look_yaw + lerpf(-SPREAD, SPREAD, float(i) / ACROSS)
		var d := Vector3(sin(a), 0, cos(a))
		var far := SEES
		for r in rocks:
			var to := (r - o) * Vector3(1, 0, 1)
			var along := to.dot(d)
			if along > 0.0 and (to - d * along).length() < 0.7:
				far = minf(far, along)
		var edge := 1.0 if i == 0 or i == ACROSS else 0.55
		for j in ROW:
			var p := o + d * lerpf(0.55, far, float(j) / OUT)
			p.y = ground(p.x, p.z) + 0.07
			at[i * ROW + j] = p
			hue[i * ROW + j] = Color(rim, rim.a * edge * (1.0 - 0.75 * j / OUT))
	if _fan_order.is_empty():
		for i in ACROSS:
			for j in OUT:
				var p := i * ROW + j
				_fan_order.append_array(PackedInt32Array([p, p + ROW, p + ROW + 1, p, p + ROW + 1, p + 1]))
	var all := []
	all.resize(Mesh.ARRAY_MAX)
	all[Mesh.ARRAY_VERTEX] = at
	all[Mesh.ARRAY_COLOR] = hue
	all[Mesh.ARRAY_INDEX] = _fan_order
	im.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all)


var _fan_order := PackedInt32Array()


# --- the Stare ------------------------------------------------------------------------------

func _to_it() -> Vector3:
	return ((stand - den_at) * Vector3(1, 0, 1)).normalized()


func _brave(delta: float) -> void:
	eyes = 0.0
	beast.global_position = beast.global_position.move_toward(stand, 1.5 * delta)
	var back := -_to_it()
	look_yaw = lerp_angle(look_yaw, atan2(back.x, back.z), 1.0 - exp(-4.0 * delta))
	beast.rotation.y = look_yaw
	_pose_beast(0.5, 0.0, 0.0, delta)
	var out := on_ground(den_at + _to_it() * 1.3)
	var k := smoothstep(1.3, 2.0, sub_t)
	var side := _to_it().cross(Vector3.UP)
	ride(_from.lerp(on_ground(out + side * 1.15 - _to_it() * 0.7), smoothstep(0.0, 1.0, sub_t)), sub_t > 1.0)
	ride_facing(_yaw_to(_to_it()))
	if sub_t < 1.3:
		_dives(9.0)
	if _tick(0.5, delta):
		say("I can't... my bunnies...")
		show_mood(&"gasp", 1.2)
		scene_cue(&"hush", 0.0)
	if _tick(1.3, delta):
		# For them, she can.
		fly.hold(&"idle")
		_her = pony.global_position
		_her_yaw = _yaw_to(_to_it())
		show_mood(&"determined", 12.0)
		den.rotation.z = 0.0
	if sub_t >= 1.3:
		fly.put(_her.lerp(out, k), _her_yaw)
	if sub_t > 2.5:
		_her = out
		_walked = 0.0
		fly.hold(&"walk")
		_go(&"walk")
		scene_cue(&"squawk", -3.0)


## At it, and you by her. She goes as long as you do.
func _walk(delta: float) -> void:
	var on := _to_it()
	var side := on.cross(Vector3.UP)
	var end := maxf(1.2, flat(_her, stand) - 1.55)
	eyes = 1.0
	look_yaw = lerp_angle(look_yaw, atan2(-on.x, -on.z), 1.0 - exp(-6.0 * delta))
	beast.rotation.y = look_yaw
	var gust := fposmod(sub_t, 2.4) > 1.8
	_pose_beast(1.0, 18.0 if gust else 5.0, 0.0, delta)
	_draw_fan(0.9, ALERT)
	var with := ride_wish().dot(on) > 0.35
	var pace := (0.3 if gust else 0.85) if with else 0.0
	_walked = minf(end, _walked + pace * delta)
	if gust and int(sub_t / 0.12) != int((sub_t - delta) / 0.12):
		puff(stand - on * rng.randf_range(0.4, 2.0) + side * rng.randf_range(-1.2, 1.2) + Vector3(0, rng.randf_range(0.2, 1.4), 0), 0.7, Color(1, 1, 1, 0.5), 0.1, 0.4)
	fly.hold(&"walk" if pace > 0.0 else &"idle")
	fly.put(on_ground(_her + on * _walked), _her_yaw, 0.06 if gust else 0.0)
	var k := _walked / end
	# From the hooves up, and she does not seem to notice.
	_petrify(pony, clampf(0.08 + 0.42 * k + 0.02 * sin(t * 6.0), 0.0, 0.5), 1.9)
	if int(k * 4.0) != int((k - pace * delta / end) * 4.0):
		scene_cue(&"to_stone", -8.0, 1.2)
	ride(on_ground(_her + on * (_walked - 0.75) + side * 1.15), pace <= 0.0)
	ride_facing(_yaw_to(on))
	if _walked >= end:
		_go(&"stare")
		_draw_fan(0.0, ALERT)
		fly.hold(&"idle")
		scene_cue(&"the_stare", 2.0)
		show_mood(&"angry", 5.0)


## Her face; its face; and nothing else in the world.
func _stare(delta: float) -> void:
	var on := _to_it()
	var side := on.cross(Vector3.UP)
	var mine := sub_t < 2.2
	ride(on_ground(_her + on * (_walked - 0.75) + side * 1.15), true)
	ride_facing(_yaw_to(on))
	fly.put(on_ground(_her + on * (_walked + 0.25 * smoothstep(0.0, 2.2, sub_t))), _her_yaw, -0.1 * smoothstep(0.0, 1.6, sub_t))
	_rays.visible = mine
	# (Each fills the picture for the other: whoever the lens looks past is not in it.)
	beast.visible = not mine
	pony.visible = mine or sub_t > 3.3
	if mine:
		var head := _face_of()
		_rays.global_transform = Transform3D(Basis.looking_at(-on, Vector3.UP) * Basis(Vector3.BACK, t * 0.25), head - on * 1.25)
	var k := smoothstep(2.3, 3.6, sub_t)
	eyes = 1.0 if k < 0.3 or k > 0.6 else 0.0
	_pose_beast(1.0 - k, 0.0, k, delta)
	beast.scale = Vector3(1.0 + 0.05 * k, 1.0 - 0.3 * k, 1.0 + 0.05 * k)
	beast.global_position = on_ground(stand + on * 0.5 * k) + Vector3(0.02 * sin(t * 50.0) * k, 0, 0)
	_petrify(pony, 0.5 * (1.0 - smoothstep(2.2, 3.4, sub_t)), 1.9)
	if _tick(2.25, delta):
		jolt(0.25)
	if _tick(2.6, delta):
		scene_cue(&"cluck", -2.0, 0.8)
	if _tick(3.3, delta):
		# A drop of sweat.
		glint(beast.global_position + Vector3(0, 1.3, 0) - on * 0.35, Color(0.6, 0.85, 1.0))
	if sub_t > 4.1:
		_go(&"sorry")


func _face_of() -> Vector3:
	return pony.global_position + way_of(pony) * 0.52 + Vector3(0, 1.2, 0)


func _sorry(delta: float) -> void:
	var on := _to_it()
	_rays.visible = false
	beast.visible = true
	pony.visible = true
	if sub_t < 1.0:
		ride(player.global_position, true)
	else:
		ride_end()
	if _tick(0.0 + delta * 0.5, delta) or sub_t <= delta:
		say("Undo that. RIGHT. NOW.")
		pony_act(&"talk")
	fly.put(on_ground(_her + on * (_walked + 0.25)), _her_yaw, -0.1 * (1.0 - smoothstep(1.6, 2.0, sub_t)))
	for i in bunnies.size():
		var bn: Dictionary = bunnies[i]
		var k := 1.0 - smoothstep(0.9 + 0.12 * i, 1.4 + 0.12 * i, sub_t)
		_petrify(bn.node, k, 1.0)
		if _tick(1.4 + 0.12 * i, delta):
			_crumbs((bn.node as Node3D).global_position)
			scene_cue(&"pinkie_boing", -8.0, 1.2 + 0.1 * i)
			bn.hop = 0.5
		if bn.has("hop"):
			bn.hop = maxf(0.0, float(bn.hop) - delta)
			(bn.node as Node3D).global_position = on_ground((bn.node as Node3D).global_position) + Vector3(0, sin(float(bn.hop) / 0.5 * PI) * 0.5, 0)
	# And off it goes, on its toes.
	var off := smoothstep(1.7, 3.4, sub_t)
	var side := on.cross(Vector3.UP) * (1.0 if turn % 2 == 0 else -1.0)
	var way := side + on * 0.6
	if sub_t > 1.7:
		beast.rotation.y = lerp_angle(beast.rotation.y, atan2(way.x, way.z), 1.0 - exp(-6.0 * delta))
		beast.global_position = on_ground(stand + on * 0.5 + way * 5.0 * off)
		_legs(1.0)
	_pose_beast(0.0, 0.0, 1.0 - 0.5 * off, delta)
	eyes = 1.0
	if off >= 1.0 and beast.visible:
		beast.visible = false
		for i in 5:
			puff(beast.global_position + Vector3(0, 0.3 * i, 0), 1.3, Color(1, 1, 1, 0.85), 0.5, 0.6)
	if _tick(2.0, delta):
		show_mood(&"shy", 3.0)
		_her_yaw += 0.0
		say("...Sorry. Was that too loud?")
	if sub_t > 2.0:
		_her_yaw = lerp_angle(_her_yaw, _yaw_to(player.global_position - pony.global_position), 1.0 - exp(-5.0 * delta))
	if _tick(3.7, delta):
		# And the far bush...
		scene_cue(&"hush", -3.0)
		hen = CrittersScript.chicken()
		add_child(hen)
		hen.scale = Vector3.ONE * 1.2
		hen.rotation.y = _yaw_to(on)
		show_mood(&"oh", 1.4)
	if sub_t > 3.7:
		den.rotation.z = 0.05 * sin(t * 34.0) * float(sub_t < 4.6)
		var up := clampf((sub_t - 4.6) / 0.45, 0.0, 1.0)
		if hen != null:
			hen.visible = sub_t > 4.6
			hen.global_position = on_ground(den_at.lerp(den_at + on * 1.7, up)) + Vector3(0, sin(up * PI) * 0.9 + 0.3 * (1.0 - up), 0)
	if _tick(5.05, delta):
		# Only a chicken.
		scene_cue(&"cluck", 2.0)
		show_mood(&"happy", 2.0)
	if sub_t > 6.0:
		_let_her_go()
		win()


func _let_her_go() -> void:
	ride_end()
	_all_well()
	if fly != null:
		fly.done()
		fly = null


## Taken off it by something else: she is by her bush again, and it is where it was.
func ride_lost() -> void:
	super()
	if done or sub == &"":
		return
	if sub == &"statue":
		stone = 0.0
		_petrify(player, 0.0, 1.9)
		_go(&"round")
	elif sub in [&"brave", &"walk"]:
		_from = player.global_position


func can_ask() -> bool:
	return sub == &"" and super()


func _exit_tree() -> void:
	_all_well()
	if is_instance_valid(pony):
		pony.visible = true
	if fly != null and is_instance_valid(pony):
		fly.done()
	super()


func play_shot() -> Array:
	var up := Vector3.UP
	if sub == &"":
		return LookHere.wide(self, player.global_position, (_nearest().get("node", pony) as Node3D).global_position, 2.8) if safe == 0 else []
	var on := _to_it()
	var side := on.cross(up)
	shot_fades = false
	match sub:
		&"hush":
			if sub_t > 0.4:
				var her := pony.global_position
				var off := ((her - den_at) * Vector3(1, 0, 1)).normalized()
				return [den_at + off * 5.6 + off.cross(up) * 2.0 + up * 2.0, den_at + off * 1.0 + up * 0.95]
		&"rises", &"bunnies":
			var to := ((home - stand) * Vector3(1, 0, 1)).normalized()
			if sub == &"rises" and sub_t < 1.25:
				return [den_at + to * 6.4 + to.cross(up) * 2.0 + up * 1.3, den_at + up * 1.9]
			var them := _middle_of_them()
			var way := ((them - stand) * Vector3(1, 0, 1)).normalized()
			return [stand - way * 3.6 + way.cross(up) * 2.4 + up * 2.7, stand.lerp(them, 0.55) + up * 0.5]
		&"brave":
			if sub_t < 1.35:
				return [den_at + on * 3.4 + side * 1.2 + up * 1.2, den_at + up * 0.8]
			return [den_at + on * 4.4 - side * 1.6 + up * 1.1, den_at + on * 1.0 + up * 1.0]
		&"walk":
			# Behind you, so that forward is forward.
			var at := pony.global_position
			return [at - on * 4.6 + side * 1.9 + up * 1.7, at.lerp(stand, 0.5) + up * 0.9]
		&"stare":
			if sub_t < 2.2:
				var f := _face_of()
				return [f + on * lerpf(2.5, 1.75, smoothstep(0.0, 2.1, sub_t)) + up * 0.04, f + up * 0.05]
			if sub_t < 3.3:
				var h := beast.global_position + up * 1.25 * beast.scale.y
				return [h - on * 2.1 + up * 0.3 + side * 0.25, h - up * 0.05]
			return [_her.lerp(stand, 0.6) + side * 3.9 + up * 1.2, _her + on * (_walked + 0.8) + up * 0.75]
		&"sorry":
			if sub_t < 2.0:
				return [_her.lerp(stand, 0.6) + side * 4.2 + up * 1.5, _her + on * (_walked + 0.6) + up * 0.7]
			if sub_t > 3.6:
				return [den_at + on * 5.4 + side * 1.6 + up * 1.7, den_at + on * 1.4 + up * 0.7]
			var her := pony.global_position
			return [her + (on * 2.5 - side * 2.7) + up * 1.4, her + up * 1.05 + side * 0.4]
	return []


## Round it the shorter way, when its eyes are shut or you are out of the side of what it sees; else behind a rock.
func _bot_round_it(want_win: bool) -> Dictionary:
	if sub == &"walk":
		return {"to": player.global_position + _to_it() * 3.0} if want_win else {}
	if sub != &"round":
		return {}
	var o := beast.global_position
	var me := (player.global_position - o) * Vector3(1, 0, 1)
	if not want_win:
		return {"to": o + me.normalized() * 3.4}
	var goal := (den_at - o) * Vector3(1, 0, 1)
	var by := angle_difference(atan2(me.x, me.z), atan2(goal.x, goal.z))
	if _see != &"shut" and absf(by) > 0.5:
		var best := Vector3.INF
		for r in rocks:
			var q := r + ((r - o) * Vector3(1, 0, 1)).normalized() * 1.25
			if best == Vector3.INF or flat(q, player.global_position) < flat(best, player.global_position):
				best = q
		if best != Vector3.INF and flat(best, player.global_position) < 2.6:
			return {"to": best}
	if absf(by) < 0.55:
		return {"to": den_at}
	var next := me.normalized().rotated(Vector3.UP, signf(by) * 0.65) * 4.4
	return {"to": on_ground(o + next)}


# --- the end: she rests her head by yours, and the bunnies are hers again ------------------

func ending(s: float, d: float) -> void:
	super(s, d)
	_live(d)


func act_word() -> String:
	return "Calm it"


func count() -> String:
	return "%d/%d" % [safe, NEED] if sub == &"" and safe < NEED and phase == &"play" else ""


func task() -> String:
	if sub == &"round":
		return "Reach her, hide when it looks"
	if sub == &"walk":
		return "Walk forward with her"
	if sub != &"" or safe >= NEED:
		return "Watch the bush"
	if phase == &"show":
		return "Creep to bunny, stop if yellow"
	if got > safe:
		return "Carry the bunny to her"
	if _nearest().is_empty():
		return "Give the bunny his treat" if _has_treat else "Fetch what the bunny wants"
	return "Creep with C, stop if yellow"


func bot(want_win: bool) -> Dictionary:
	if not _set or phase != &"play":
		return {}
	if safe >= NEED:
		return _bot_round_it(want_win)
	if want_win and got > safe:
		return {"to": pony.global_position}
	var b := _nearest()
	if b.is_empty():
		var angel := bunnies[3]
		if not want_win or angel.st != &"sulk":
			return {}
		return {"to": treat.global_position if not _has_treat else (angel.node as Node3D).global_position}
	var at: Vector3 = (b.node as Node3D).global_position
	if want_win and b.st in [&"up", &"wary"] and flat(at, player.global_position) < NOTICE + 1.0:
		return {"look": at + Vector3(0, 0.6, 0), "still": true, "act": can_act()}
	if want_win:
		return {"to": at}
	# Wrong: runs right at it, looking or not.
	return {"to": at}
