extends GutTest
## OCTAVIA PLAYS ON THE STRINGS, and you sit on your chair (owner, 2026-12-24): measured on the posed
## skeleton over whole strokes, in both of the places that hold a cello (world/cellist.gd, for the
## recital, the tuning and the matinee; char_games/octavia.gd), and at the recital's chair.
const CelloPlay := preload("res://world/cello_play.gd")
const Cellist := preload("res://world/cellist.gd")
const ChairSit := preload("res://world/chair_sit.gd")
const Sheet := preload("res://world/score_sheet.gd")
const Kit := preload("res://world/pose_kit.gd")
const Game := preload("res://char_games/octavia.gd")

var seen: Array[Dictionary] = []


## After every modifier: how far things are from where they ought to be.
class Probe extends SkeletonModifier3D:
	var play: SkeletonModifier3D
	var last := {}

	func _process_modification() -> void:
		var sk := get_skeleton()
		var stand := play.get("stand") as Node3D
		var cello := play.get("cello") as Node3D
		var bow := play.get("bow") as Node3D
		var c := cello.global_transform
		var a := c * CelloPlay.STRING_A
		var b := c * CelloPlay.STRING_B
		var h0 := bow.global_transform * Vector3(CelloPlay.HAIR.x, CelloPlay.HAIR_Y, 0)
		var h1 := bow.global_transform * Vector3(CelloPlay.HAIR.y, CelloPlay.HAIR_Y, 0)
		var near := Geometry3D.get_closest_points_between_segments(a, b, h0, h1)
		var soles: Array[float] = []
		for leg: StringName in [&"hind_r", &"hind_l"]:
			soles.append((stand.global_transform.affine_inverse() * sk.global_transform * Kit.hoof(sk, leg)).y)
		last = {
			"gap": near[0].distance_to(near[1]),
			"at": (c.affine_inverse() * near[0]).y,
			"hair": (bow.global_transform.affine_inverse() * near[1]).x,
			"square": rad_to_deg((b - a).angle_to(h1 - h0)),
			"grip": (sk.global_transform * Kit.hoof(sk, &"fore_r")).distance_to(bow.global_transform * CelloPlay.GRIP),
			"neck": (c.affine_inverse() * sk.global_transform * Kit.hoof(sk, &"fore_l")),
			"spike": stand.to_local(cello.global_position).y, "soles": soles,
			"hips": stand.to_local(sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Pelvis")).origin).y}


func _probe(play: SkeletonModifier3D) -> Probe:
	var p := Probe.new()
	p.play = play
	play.get_skeleton().add_child(p)
	return p


func _right(d: Dictionary, what: String) -> void:
	assert_lt(float(d.gap), 0.006, what + ": the hair lies on the strings")
	assert_almost_eq(float(d.square), 90.0, 1.0, what + ": square across them")
	assert_between(float(d.at), CelloPlay.STRING_A.y + 0.02, CelloPlay.BOARD_END - 0.02, what + ": between the bridge and the fingerboard")
	assert_almost_eq(float(d.at), CelloPlay.CONTACT, 0.004, what + ": and always there")
	assert_between(float(d.hair), CelloPlay.HAIR.x + 0.02, CelloPlay.HAIR.y - 0.02, what + ": on the hair, not the frog or the tip")
	assert_lt(float(d.grip), 0.01, what + ": her hoof has the bow")
	assert_lt(absf((d.neck as Vector3).x), 0.05, what + ": the other is on the neck")
	assert_between((d.neck as Vector3).y, CelloPlay.BOARD_END + 0.12, 1.25, what)
	assert_almost_eq(float(d.spike), 0.0, 0.01, what + ": its spike on the floor")
	assert_gt(float(d.hips), 0.95, what + ": she is up on her hind legs")


func test_on_her_stage_over_a_whole_stroke() -> void:
	var c := Cellist.new()
	add_child_autofree(c)
	c.global_position = Vector3(3, 0.4, -2)
	c.rotation.y = 0.7
	c.build()
	await wait_physics_frames(2)
	c.set_process(false)
	var p := _probe(c.get("_play"))
	c.play(true)
	c._process(1.0)
	var far := Vector2(INF, -INF)
	for i in 40:
		c._process(0.1)
		await wait_process_frames(2)
		_right(p.last, "stroke %.2f" % c.stroke)
		far = Vector2(minf(far.x, p.last.hair), maxf(far.y, p.last.hair))
	assert_gt(far.y - far.x, 0.35, "and the bow moves along itself")
	c.play(false)
	for i in 10:
		c._process(0.1)
	await wait_process_frames(2)
	assert_eq(float(c._play.get("k")), 0.0)


func test_in_her_own_game() -> void:
	var pony := FakePony.new()
	add_child_autofree(pony)
	var player := Node3D.new()
	add_child_autofree(player)
	player.global_position = Vector3(0, 0, 5)
	var g := Game.new()
	g.pony = pony
	g.player = player
	add_child_autofree(g)
	g.begin()
	for part: Callable in [g._build, g._build_score, g._build_light, g._build_row]:
		part.call()
	g._built = true
	pony.visuals.global_basis = Basis.looking_at(g.dir, Vector3.UP)
	pony.global_position = g.home
	assert_not_null(g.playing_it)
	g._hold(0.05)
	assert_false(g.bow.visible, "she has lost her bow")
	assert_eq(float(g.playing_it.get("k")), 0.0, "and does not play without it")
	g.found = true
	for i in 40:
		g._hold(0.05)
	var p := _probe(g.playing_it)
	for i in 30:
		g._show_light(0, i * g._length(0) / 30.0)
		g._hold(0.05)
		await wait_process_frames(2)
		_right(p.last, "light %d" % i)
	g._down = true
	for i in 20:
		g._hold(0.05)
	assert_eq(float(g.playing_it.get("k")), 0.0, "down again, to come over to you")


## A slip costs the note you were on and the one before it, never the phrase; the light's bright rim is
## the edge it is judged by; and your pace is the light's, and your own again after.
func test_the_rules_of_her_game() -> void:
	var pony := FakePony.new()
	add_child_autofree(pony)
	var player := FakePlayer.new()
	add_child_autofree(player)
	player.global_position = Vector3(0, 0, 5)
	var g := Game.new()
	g.pony = pony
	g.player = player
	add_child_autofree(g)
	g.begin()
	for part: Callable in [g._build, g._build_score, g._build_light, g._build_row]:
		part.call()
	g._built = true
	g.found = true
	g.st = &"play"
	g.phase = &"play"
	assert_eq(g.lamps.size(), 16)
	assert_almost_eq(g.light.size.x * 0.5 * Game.RIM, g.pool, 0.001, "what you see is what counts")
	player.global_position = g._spot(0, 0.0)
	var most := 0.0
	var was := g._spot(0, 0.0)
	while g.good < 2:
		g.step(1.0 / 60.0, 3.0)
		g._pace()
		most = maxf(most, g.light.global_position.distance_to(was) * 60.0)
		was = g.light.global_position
		player.global_position = was
	assert_lt(most, 7.8 * player.speed_mult, "you can always keep up")
	assert_gt(most * 1.3, 7.8 * player.speed_mult, "and never have to tap")
	# (Beside it, not across the valley: what happens while you are off somewhere does not count against you.)
	for i in 300:
		if g.misses > 0:
			break
		player.global_position = g.light.global_position + Vector3(g.pool + 1.2, 0, 0)
		g.step(1.0 / 60.0, 3.0)
	assert_eq(g.misses, 1)
	assert_gte(g.good, 2, "what you have played you keep (owner 2026-12-26: too hard and jank)")
	var at := g.bar_t
	g.step(1.0 / 60.0, 3.0)
	assert_almost_eq(g.bar_t, at, 0.001, "and it waits where it is")
	assert_false(g.playing)
	g._pace()
	assert_eq(player.speed_mult, 1.0)


class FakePlayer extends Node3D:
	var speed_mult := 1.0
	func is_sprinting() -> bool:
		return true


class FakePony extends Node3D:
	var visuals: Node3D
	var scene_hold := false

	func _init() -> void:
		visuals = Node3D.new()
		add_child(visuals)
		visuals.add_child(preload("res://actors/pony/pony_visuals.gd").build(load("res://data/ponies/octavia.tres")))


func test_you_sit_on_your_chair() -> void:
	for who: String in ["octavia", "pokeypierce", "derpyhooves", "soarin"]:
		var you := Node3D.new()
		add_child_autofree(you)
		you.add_child(preload("res://actors/pony/pony_visuals.gd").build(load("res://data/ponies/%s.tres" % who)))
		var seat := 0.54
		var s := ChairSit.sit(you, seat)
		assert_not_null(s, who)
		if s == null:
			continue
		var got := {}
		var look := SitProbe.new()
		look.got = got
		s.get_skeleton().add_child(look)
		await wait_process_frames(4)
		assert_between(float(got.hips) - seat, 0.1, 0.3, who + ": rump on the seat")
		for y: float in got.hind:
			assert_lt(y, seat - 0.2, who + ": hind hooves below the seat, not on it")
			assert_gt(y, -0.01, who + ": and not in the ground")
		for z: float in got.out:
			assert_gt(z, 0.32, who + ": over the front of it")
		s.call("rise")


class SitProbe extends SkeletonModifier3D:
	var got := {}

	func _process_modification() -> void:
		var sk := get_skeleton()
		got.hips = sk.get_bone_global_pose(sk.find_bone("Pelvis")).origin.y
		got.hind = [Kit.hoof(sk, &"hind_r").y, Kit.hoof(sk, &"hind_l").y]
		got.out = [Kit.hoof(sk, &"hind_r").z, Kit.hoof(sk, &"hind_l").z]


## The desk is .54 wide, its face at 9 mm and its gold trim at 15, its lip at 52 (music_stand).
func test_the_score_rests_on_the_stand() -> void:
	var desk := Transform3D(Basis(Vector3.RIGHT, Sheet.DESK_LEAN), Sheet.DESK).affine_inverse()
	for i in 4:
		var t := desk * Sheet.on_desk(i)
		for x: float in [-0.5, 0.5]:
			for y: float in [-0.5, 0.5]:
				var p := t * Vector3(x * Sheet.SIZE.x, y * Sheet.SIZE.y, 0)
				assert_between(p.z, 0.0152, 0.05, "leaf %d: before the desk and behind its lip" % i)
				assert_lt(absf(p.x), 0.27)
				assert_gt(p.y, -0.176, "on the ledge, not through it")
