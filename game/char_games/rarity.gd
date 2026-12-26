extends "res://char_games/char_game.gd"
## RARITY: her horn finds gems, and there are five in the ground here (the WORST. POSSIBLE. THING.:
## she would have to get her hooves dirty). Light comes up out of the grass where each one lies. Go
## and dig it up (E): it jumps out and floats along over your head. The second is hardly out when a thieving
## magpie has it, and is off round the meadow with it glittering in its beak: run the bird down. It comes back for
## the last, and dodges as if it meant it.
## Then bring them to her (E): one by one they fly to her and ring her like a crown.
## Wander off with them and they go back where they lay (soft fail).
## SHOW: her horn lights, and up come the lights, one after another.
## (Rewritten 2026-12-22: three gems lying about to be picked up, eight seconds.)

const CrittersScript := preload("res://encounters/critters.gd")
const NEED := 5
const PICK := 1.7
const GIVE := 2.8
const WANDER := 24.0
const TAKES := 1.25
const COLORS := [Color(0.25, 0.6, 1.0), Color(0.7, 0.36, 1.0), Color(1.0, 0.28, 0.5), Color(0.3, 0.9, 0.65), Color(1.0, 0.78, 0.25)]
const CUTS: Array[StringName] = [&"gem_round", &"gem_long", &"gem_heart", &"gem_round", &"gem_long"]

## {"at", "node", "beam", "cue", "st": in | up | stolen | mine | hers, "t"}
var gems: Array[Dictionary] = []
var given := 0
var got := 0
var c := Vector3.ZERO
var bird: Node3D
## none, swoop, round, drop
var bird_st: StringName = &"none"
var bird_t := 0.0
var bird_a := 0.0
var bird_way := 1.0
var bird_r := 5.5
var bird_speed := 4.2
var bird_from := Vector3.ZERO
var bird_cue: Decal
var _shy := 0.0
var _bundle := -1.0
var _set := false
var _shown := 0


func _init() -> void:
	# Her show can run again when you ask her (E beside her mid-game; char_game.gd G1).
	replayable = true


func arena_size() -> float:
	return 8.0


## (The next light is behind you as often as not.)
func stands_back() -> float:
	return 6.5


func _process_game(delta: float, dist: float) -> void:
	if not _set:
		_set = true
		_setup()
	super(delta, dist)


func _setup() -> void:
	timeout = 40.0
	show_seconds = 4.6
	bird_speed = by_tier(4.8, 5.3, 5.8)
	c = arena(arena_size())
	pony_to(c, 3.5)
	var to_p := (player.global_position - c) * Vector3(1, 0, 1)
	var base := atan2(to_p.x, to_p.z)
	var taken: Array[Vector3] = []
	for k in NEED:
		# In front of you as you come up, fanned out: all three in the one picture.
		var a := base + (float(k) - (NEED - 1) * 0.5) * 1.15 + randf_range(-0.2, 0.2)
		var at := open_spot(c + Vector3(sin(a), 0, cos(a)) * randf_range(5.6, 6.8), 0.8, 3.0, taken, 3.0)
		taken.append(at)
		var g := model(CUTS[k], at - Vector3(0, 0.4, 0), 1.0)
		tint(g, COLORS[k], 0.5)
		g.visible = false
		var beam := model(&"beam", at + Vector3(0, 0.1, 0))
		tint(beam, COLORS[k], 1.6)
		beam.rotation.x = -PI * 0.5
		beam.scale = Vector3(1.6, 1.6, 0.05)
		beam.visible = false
		var cue := ground_cue(at, COLORS[k], 0.9, 2.6)
		cue.visible = false
		gems.append({"at": at, "node": g, "beam": beam, "cue": cue, "st": &"in", "t": 0.0})
	bird = CrittersScript.bird(Color(0.16, 0.17, 0.24))
	add_child(bird)
	bird.scale = Vector3.ONE * 2.0
	bird.visible = false
	bird_cue = ground_cue(c, COLORS[2], 0.9, 2.2)
	bird_cue.visible = false


func _light_up(k: int) -> void:
	var g := gems[k]
	(g["beam"] as Node3D).visible = true
	(g["cue"] as Node3D).visible = true
	magic(0.9)
	burst((g["at"] as Vector3) + Vector3(0, 0.3, 0), COLORS[k], 8, 0.0)
	sound(StringName("dig_gem_%d" % mini(2 + k * 2, 9)), g["at"])


func demo(_d: float, st: float) -> void:
	if st < 0.05:
		pony_act(&"sad")
		say("The WORST. POSSIBLE. THING!")
	for k in NEED:
		if _shown == k and st > 1.4 + 0.62 * k:
			_shown += 1
			pony_face(gems[k]["at"])
			glint(pony.global_position + way_of(pony) * 0.6 + Vector3(0, 2.1, 0), COLORS[k])
			_light_up(k)


func demo_focus() -> Vector3:
	return c + ((player.global_position - c) * Vector3(1, 0, 1)).normalized() * 2.0 + Vector3(0, 0.8, 0)


func start_play() -> void:
	for k in NEED:
		if not (gems[k]["beam"] as Node3D).visible:
			_light_up(k)


# --- play ---------------------------------------------------------------------------------

func step(delta: float, dist: float) -> void:
	var heads := 0
	for k in NEED:
		var g := gems[k]
		var n := g["node"] as Node3D
		g["t"] = float(g["t"]) + delta
		match g["st"]:
			&"in":
				# The light breathes, and leaps as you come up to it.
				var near := clampf(1.0 - flat(player.global_position, g["at"]) / 5.0, 0.0, 1.0)
				var tall := (2.4 if eased else 1.7) + 0.25 * sin(t * 3.0 + k) + near * 0.9 + near * 0.3 * sin(t * 14.0)
				var b := g["beam"] as Node3D
				b.scale = Vector3(1.6, 1.6, lerpf(b.scale.z, tall, 1.0 - exp(-6.0 * delta)))
				b.global_position = (g["at"] as Vector3) + Vector3(0, b.scale.z * 0.5, 0)
			&"up":
				# Out of the ground with a spin.
				var u := minf(float(g["t"]) / 0.55, 1.0)
				n.global_position = (g["at"] as Vector3) + Vector3(0, 2.4 * sin(u * PI * 0.62), 0)
				n.rotation.y += delta * 14.0
				if u >= 1.0:
					if (k == _last or got == 1 and not _raided) and bird_st in [&"none", &"drop"]:
						_thief(k)
					else:
						_mine(k)
			&"mine":
				# Along over your head.
				# (In a row over it, small: life size and circling, they hid you and the way ahead.)
				var side := way_of(player).cross(Vector3.UP).normalized()
				var want := player.global_position + side * (heads - (got - 1) * 0.5) * 0.6 + Vector3(0, 2.35 + 0.08 * sin(t * 3.0 + k), 0)
				n.scale = n.scale.lerp(Vector3.ONE * 0.5, 1.0 - exp(-8.0 * delta))
				n.global_position = n.global_position.lerp(want, 1.0 - exp(-9.0 * delta))
				n.rotation.y += delta * 3.0
				heads += 1
			&"hers":
				var u := clampf(float(g["t"]) / 0.55, 0.0, 1.0)
				var a := t * 2.6 + TAU * k / NEED
				var crown := pony.global_position + Vector3(cos(a) * 0.85, 2.15, sin(a) * 0.85)
				n.global_position = n.global_position.lerp(crown, u * u)
				n.rotation.y += delta * 6.0
				if u >= 1.0 and not g.has("in_place"):
					g["in_place"] = true
					given += 1
					burst(crown, COLORS[k], 8, 0.05)
					sound(StringName("dig_gem_%d" % mini(4 + given, 9)), crown)
	_fly(delta)
	if _bundle >= 0.0:
		_bundle += delta
		for k in NEED:
			if gems[k]["st"] == &"mine" and _bundle > 0.4 * k:
				gems[k]["st"] = &"hers"
				HornGlow.drop(player, gems[k]["node"])
				HornGlow.keep(pony, self, [gems[k]["node"]])
				gems[k]["t"] = 0.0
		if given >= NEED and _bundle > 1.9:
			say("My gems! Oh, you DARLING!")
			sound(&"sparkle")
			win()
		return
	if dist > WANDER and got > 0:
		if misses < 2:
			say("Don't run off with them!")
		fail()


## The one that is dug up last.
var _last := -1
## The one in its beak; and it has been once.
var _prize := 0
var _raided := false


func off_is_a_miss() -> bool:
	return true


func can_act() -> bool:
	if _bundle >= 0.0:
		return false
	if got >= NEED:
		return flat(player.global_position, pony.global_position) <= GIVE
	return _near_gem() >= 0


func _near_gem() -> int:
	for k in NEED:
		if gems[k]["st"] == &"in" and flat(player.global_position, gems[k]["at"]) <= PICK:
			return k
	return -1


func act() -> void:
	if got >= NEED:
		_bundle = 0.0
		pony_face(player.global_position)
		pony_act(&"startle")
		show_mood(&"oh", 1.4)
		return
	var k := _near_gem()
	if k < 0:
		return
	var g := gems[k]
	var left := 0
	for o in gems:
		left += 1 if o["st"] == &"in" else 0
	if left == 1:
		_last = k
	g["st"] = &"up"
	g["t"] = 0.0
	(g["node"] as Node3D).visible = true
	(g["cue"] as Node3D).visible = false
	var b := g["beam"] as Node3D
	b.create_tween().tween_property(b, "scale", Vector3(0.05, 0.05, 3.2), 0.25)
	b.create_tween().tween_callback(b.hide).set_delay(0.26)
	puff((g["at"] as Vector3) + Vector3(0, 0.2, 0), 1.3, Color(0.62, 0.45, 0.28, 0.9))
	sound(&"dig_tile", g["at"])
	sound(&"forage_pick", g["at"])
	jolt(0.1)


func _mine(k: int) -> void:
	gems[k]["st"] = &"mine"
	HornGlow.keep(player, self, [gems[k]["node"]])
	got += 1
	sound(StringName("dig_gem_%d" % clampi(got * 2 + 1, 1, 9)))
	if got >= NEED:
		pony_act(&"hop")
		# This way: she is the one that shines now.
		ground_cue(pony.global_position, Color(1.0, 0.85, 0.4), 1.7, 2.6)


# --- the magpie ---------------------------------------------------------------------------

func _thief(k: int) -> void:
	gems[k]["st"] = &"stolen"
	_prize = k
	# The first time it is only trying it on; the second it means to keep it.
	_turns = 0 if eased else (by_tier(4, 5, 7) if k == _last else by_tier(1, 2, 2))
	bird_st = &"swoop"
	bird_t = 0.0
	bird.visible = true
	var at: Vector3 = (gems[k]["node"] as Node3D).global_position
	var back := ((at - c) * Vector3(1, 0, 1)).normalized()
	bird_from = at + back * 9.0 + Vector3(0, 5.5, 0)
	bird.global_position = bird_from
	bird_a = atan2(at.x - c.x, at.z - c.z)
	bird_way = 1.0 if randf() < 0.5 else -1.0
	bird_cue.visible = true
	CrittersScript.flap(bird, 0.9, 6.0, 60.0)
	sound(&"ui_move", at)
	scene_cue(&"whoosh_by", -6.0, 1.3)


func _fly(delta: float) -> void:
	if bird_st == &"none":
		return
	bird_t += delta
	var n := gems[_prize]["node"] as Node3D
	var was := bird.global_position
	match bird_st:
		&"swoop":
			n.rotation.y += delta * 10.0
			var u := minf(bird_t / 0.6, 1.0)
			bird.global_position = bird_from.lerp(n.global_position, u * u)
			if u >= 1.0:
				bird_st = &"round"
				bird_t = 0.0
				scene_cue(&"chirps", -2.0, 0.7)
				pony_act(&"startle")
				show_mood(&"angry", 2.0)
				say("It's BACK! My gem! After it!" if _raided else "That bird has my gem! After it!")
				_raided = true
		&"round":
			# Round the meadow, low, and it does not care to be cut off: it doubles back.
			var flap_r := bird_r + 0.7 * sin(bird_t * 1.3)
			var you := player.global_position
			if player_speed() < 1.0 and flat(you, was) < 2.6:
				_shy = minf(_shy + delta * 7.0, 2.6)
			else:
				_shy = maxf(_shy - delta * 2.0, 0.0)
			flap_r += _shy * (1.0 if flat(you, c) < flap_r else -1.0)
			bird_a += bird_way * bird_speed * (0.7 if eased else 1.0) / maxf(flap_r, 2.0) * delta
			var p := c + Vector3(sin(bird_a), 0, cos(bird_a)) * flap_r
			var want := on_ground(p) + Vector3(0, 1.25 + 0.18 * sin(bird_t * 5.0), 0)
			bird.global_position = was.lerp(want, 1.0 - exp(-7.0 * delta))
			if _turns > 0 and flat(you, bird.global_position) < 2.3 and bird_t > 0.8 and player_speed() >= 1.0:
				_turns -= 1
				bird_way = -bird_way
				bird_t = 0.2
				scene_cue(&"chirps", -3.0, 0.9)
				puff(bird.global_position, 0.7, Color(1, 1, 1, 0.7))
				bird_a += bird_way * 0.35
			elif flat(you, bird.global_position) < TAKES and player_speed() >= 1.0 and bird_t > 0.35:
				bird_st = &"drop"
				bird_t = 0.0
				bird_cue.visible = false
				scene_cue(&"bonk", -5.0, 1.4)
				burst(bird.global_position, COLORS[_prize], 14, 0.2)
				_mine(_prize)
				bird_from = bird.global_position
		&"drop":
			# Well! Off it goes, empty-beaked.
			var away := ((bird_from - c) * Vector3(1, 0, 1)).normalized()
			bird.global_position = bird_from + away * bird_t * 7.0 + Vector3(0, bird_t * 5.0, 0)
			if bird_t > 2.0:
				bird.visible = false
				bird_st = &"none"
				return
	var way := bird.global_position - was
	if way.length() > 0.003:
		bird.global_basis = Basis.looking_at(way.normalized() * Vector3(1, 0.4, 1), Vector3.UP).scaled(Vector3.ONE * 2.6)
	if bird_st == &"round":
		n.global_position = bird.global_position + bird.global_basis.z.normalized() * -0.62 - Vector3(0, 0.12, 0)
		n.rotation.y += delta * 5.0
		bird_cue.global_position = on_ground(bird.global_position)
		if int(bird_t / 0.18) != int((bird_t - delta) / 0.18):
			glint(n.global_position, COLORS[_prize])


## How many times it doubles back before you have it.
var _turns := 3


## Tumble sniffs at one you have not dug up yet (tumble_helper.gd).
func hint_point() -> Vector3:
	for g in gems:
		if g["st"] == &"in":
			return g["at"]
	return Vector3.INF


## They sink back where they lay.
func reset_round() -> void:
	for k in NEED:
		var g := gems[k]
		if g["st"] == &"mine":
			g["st"] = &"in"
			(g["node"] as Node3D).visible = false
			(g["beam"] as Node3D).visible = true
			(g["cue"] as Node3D).visible = true
	got = 0
	_last = -1


func make_easier() -> void:
	# (`eased`: the lights stand taller, and the bird flies slower.)
	_turns = 0


func bot(want_win: bool) -> Dictionary:
	if not _set or phase != &"play":
		return {}
	if not want_win:
		var k := _near_gem()
		if got == 0 and k < 0:
			for g in gems:
				if g["st"] == &"in":
					return {"to": g["at"]}
		if k >= 0 and got == 0:
			return {"to": gems[k]["at"], "act": true}
		return {"to": pony.global_position + (player.global_position - pony.global_position).normalized() * 40.0}
	if _bundle >= 0.0:
		return {}
	if got >= NEED:
		return {"to": pony.global_position, "act": can_act()}
	if bird_st == &"round":
		return {"to": bird.global_position + (bird.global_basis.z.normalized() * -1.0) * 0.8}
	var best := -1
	for k in NEED:
		if gems[k]["st"] == &"in" and (best < 0 or flat(gems[k]["at"], player.global_position) < flat(gems[best]["at"], player.global_position)):
			best = k
	return {"to": gems[best]["at"], "act": can_act()} if best >= 0 else {}
