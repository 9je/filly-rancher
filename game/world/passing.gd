extends Node3D
## PASSING BY (owner 2026-12-26, Q44: "a bit boring with the spread out ponies"; measured with human_days.gd --pace: half of
## Days 1 to 5 went by in waits of over 45 s). When it has been quiet for a while and you are on your way somewhere, one
## small thing out of the show crosses your road a little ahead. You keep your hooves: no film, no card, nothing lost by
## walking on. A thing of each a day, never two within a minute, and none near a pony whose game would start.
##   gems     somepony's cart has a hole in it: a line of them in the grass, and it leads toward the nearest pony you could win
##            (the one that comes most, because the long walk to her is what was dull).
##   bunnies  "Applebuck Season" (its gallery on mlp.fandom.com, looked at 2026-12-27: gray, brown, tan and cream ones, eyes half as
##            big as their heads, all over the road, and three ponies fainted at it). They go round you. One does not.
##   muffin   a shadow, a whistle, a muffin. She is up there somewhere. The second time it is the mail.
##   apples   Applejack's have got away downhill. Run into them and they are up in the air and in her baskets.
##   dash     "Race ya to that flag!" She does loops first; go at once and you have her.
##   hen      "Stare Master" (its page and gallery, looked at 2026-12-27: Fluttershy's hens are white, brown and gold; they will not go in
##            till she stares at them; Elizabeak is always the one who got out). Run at her and she is quicker. Stand and look at her.
##   sprite   "Swarm of the Century" (the same day: a blue ball, eyes green and as big as its face, and one of them is three by the
##            time she is at Twilight's). One takes to you. Then it has the hiccups.
##   pops     Twilight, on the way to the library, by magic. ("Lesson Zero": in and out of thin air all over town.)
##   star     "Owl's Well That Ends Well" (its gallery, looked at 2026-12-27: a violet sky, and white stars with short fat tails of
##            twinkling dots). At night one of them comes down a little ahead, and what is left of it is yours.
## (After dark only the gems, the sprite and the stars: nothing at all came by at night, 200 s of it on Day 12, 2026-12-27.)
## (Hen and sprite are nopony: by Day 9 the other four were in the pens and nothing crossed the road any more, 2026-12-27.)
## None of them for a pony you have sent, or who is in your pens, or stands about near you.

const GameProps := preload("res://world/game_props.gd")
const Critters := preload("res://encounters/critters.gd")
const Ground := preload("res://world/open_ground.gd")
const BarkScript := preload("res://ui/bark.gd")
const Trail := preload("res://encounters/rainbow_trail.gd")
const SceneSoundScript := preload("res://encounters/scene_sound.gd")
const HornGlow := preload("res://systems/horn_glow.gd")

const ALL: Array[StringName] = [&"bunnies", &"muffin", &"hen", &"apples", &"sprite", &"dash", &"pops"]
const AT_NIGHT: Array[StringName] = [&"sprite", &"star"]
const STARS := 3
const WHO := {&"muffin": &"derpyhooves", &"apples": &"applejack", &"dash": &"rainbowdash", &"pops": &"twilight"}
## Quiet this long, and on your way; and this long from one to the next.
## (Counted from when the ranch gives you back to yourself, 20 s after a scene: half a minute in all.)
const QUIET := 10.0
const BETWEEN := 55.0
const MOVED := 9.0
## A pony whose game could begin keeps this much of the ground to herself.
const HERS := 15.0
const GEMS_FROM := 34.0
const FURS: Array[Color] = [Color(0.62, 0.6, 0.6), Color(0.55, 0.38, 0.26), Color(0.86, 0.68, 0.45), Color(0.96, 0.9, 0.7), Color(0.98, 0.97, 0.95), Color(0.4, 0.38, 0.38)]

## What is under way ("" for nothing), for the pace log and the tests.
var now: StringName = &""
## The last few, for a probe.
var had: Array[StringName] = []
var ranch: Node3D
var player: CharacterBody3D
var ground_fn: Callable
var quiet := 0.0
var since := BETWEEN * 0.6
var _day := -1
var _phase := 0
var _done: Array[StringName] = []
var _gem_lines := 0
var _stars := 0
var _from := Vector3.INF
var _t := 0.0
var _root: Node3D
## The kind's own things.
var s := {}


func setup(ranch_: Node3D, player_: CharacterBody3D, ground_: Callable) -> void:
	name = "Passing"
	ranch = ranch_
	player = player_
	ground_fn = ground_
	# (Read now, behind the loading screen: read when they were first wanted, a stop on the road.)
	for id: StringName in [&"muffin", &"mail_sack", &"letter", &"apple", &"track_flag", &"tw_diary", &"gem_round", &"gem_long", &"gem_heart", &"sw_sprite", &"gg_egg"]:
		GameProps.keep(id)
	_spark_ready()


func g(p: Vector3, up := 0.0) -> Vector3:
	return Vector3(p.x, float(ground_fn.call(p.x, p.z)) + up, p.z)


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func tick(phase: int, day: int) -> void:
	_phase = phase
	if day != _day:
		_day = day
		_done.clear()
		_gem_lines = 0
		_stars = 0


## Nothing going on, by the ranch's own word, and nothing of ours.
func _still() -> bool:
	return bool(ranch.call("scene_free")) and not Cinematic.is_playing() and not bool(ranch.call("mid_story")) \
			and String(ranch.call("blocking_menu")) == ""


func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player) or _day < 0:
		return
	if now != &"":
		if Cinematic.is_playing() or bool(ranch.call("at_a_game")) or bool(ranch.call("mid_story")):
			end()
			return
		_t += delta
		call(&"_go_" + now, delta)
		return
	since += delta
	if not _still():
		quiet = 0.0
		_from = Vector3.INF
		return
	quiet += delta
	if _from == Vector3.INF or quiet < QUIET - 3.0:
		_from = player.global_position
	if quiet < QUIET or since < BETWEEN or not player.is_on_floor():
		return
	if _flat(_from, player.global_position) < MOVED or player.velocity.length() < 3.0:
		return
	# (Asked again a second later: which of them has room here, and can be stood up yet.)
	quiet = QUIET - 1.0
	_from = player.global_position - _way() * MOVED
	# (Not while somepony is on her way over to you, or has just come: a hen held up Berry Punch's game, 2026-12-27.)
	var over: Variant = ranch.get("_coming_over")
	if over is Node and bool((over as Node).call("on_now")):
		return
	begin(_pick())


func _way() -> Vector3:
	var v := Vector3(player.velocity.x, 0, player.velocity.z)
	return v.normalized() if v.length() > 0.5 else -player.global_basis.z


func _look() -> Vector3:
	var cam := get_viewport().get_camera_3d()
	var v := -cam.global_basis.z * Vector3(1, 0, 1) if cam != null else _way()
	return v.normalized() if v.length() > 0.1 else _way()


# --- which ------------------------------------------------------------------------------------------------------------

func _pick() -> StringName:
	var near := nearest_pony()
	if _gem_lines < 3 and near != null and _flat(near.global_position, player.global_position) > GEMS_FROM and (_gem_lines == 0 or _done.size() > _gem_lines):
		if _lay_line(near.global_position).size() >= 5:
			return &"gems"
	var night := _phase >= 3
	var left := (AT_NIGHT if night else ALL).filter(func(k: StringName) -> bool: return not _done.has(k) and may(k))
	if left.is_empty():
		return &""
	# A different one first each day.
	return left[(_day * 3 + _done.size()) % left.size()]


## The nearest you could win: hers is open ground, and she is not on her way off.
func nearest_pony() -> Node3D:
	var best: Node3D = null
	for n: Node in get_tree().get_nodes_in_group(&"pony_body"):
		var b := n as Node3D
		if b == null or not b.is_visible_in_tree() or not b.has_method("get_data") or b.is_in_group(&"penned") or b.has_meta(&"display_only"):
			continue
		if b.has_method("is_leaving") and bool(b.call("is_leaving")) or bool(b.get(&"scene_hold")):
			continue
		if _shut_off(b) or _with_you(b):
			continue
		if best == null or _flat(b.global_position, player.global_position) < _flat(best.global_position, player.global_position):
			best = b
	return best


## Behind a shut fence, seen from where you are (actors/player/encounters.gd).
func _shut_off(b: Node3D) -> bool:
	var hunt: Variant = ranch.get("hunt")
	var enc: Object = (hunt as Object).get("encounters") if hunt is Object and is_instance_valid(hunt) else null
	return enc != null and enc.has_method("_fenced_off") and bool(enc.call("_fenced_off", b))


func may(kind: StringName) -> bool:
	if WHO.has(kind):
		var id: StringName = WHO[kind]
		var gone: Array = (ranch.call("_not_in_the_wild") if ranch.has_method("_not_in_the_wild") else []) + (ranch.call("_owned_named_ids") if ranch.has_method("_owned_named_ids") else [])
		if gone.any(func(x: Variant) -> bool: return StringName(str(x)) == id) or StageActor.out_there(get_tree(), id):
			return false
		for n: Node in get_tree().get_nodes_in_group(&"pony_body"):
			if n.has_method("get_data") and n.call("get_data") != null and StringName(n.call("get_data").id) == id \
					and _flat((n as Node3D).global_position, player.global_position) < 70.0:
				return false
		if not StageActor.may_stand(id):
			return false
	return _room_for(kind)


## In your line. She counted as somepony whose game might begin, and was never more than 5 m off: with anypony behind you
## nothing crossed your road, and the gems led to her (human_days.gd day 9: a hundred seconds home, 2026-12-27).
static func _with_you(n: Node) -> bool:
	return n.has_method("is_following") and bool(n.call("is_following"))


## No pony whose game would begin, and nopony's ground, by any of these.
func _free(points: Array) -> bool:
	for p: Vector3 in points:
		if Ground.kept(p.x, p.z, 1.0):
			return false
		for n: Node in get_tree().get_nodes_in_group(&"pony_body"):
			if not n.is_in_group(&"penned") and not _with_you(n) and _flat((n as Node3D).global_position, p) < HERS:
				return false
	return true


func _room_for(kind: StringName) -> bool:
	var you := player.global_position
	var w := _way()
	var side := w.cross(Vector3.UP)
	match kind:
		&"bunnies":
			for wide: Vector2 in [Vector2(17, 17), Vector2(15, 12), Vector2(12, 15)]:
				for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0]:
					var hand := 1.0 if turn <= 0.0 else -1.0
					var over := (side * hand).rotated(Vector3.UP, turn * 0.7)
					var ahead := 10.0
					var a := you + w * ahead - over * wide.x
					var b := you + w * ahead + over * wide.y
					if Ground.clear(a, b, 0.6) and _free([a, you + w * ahead, b]):
						s = {"a": a, "b": b}
						return true
		&"muffin":
			for ahead: float in [9.0, 7.0, 11.0]:
				# (To one side of your road: straight on, your own pony stands in front of it.)
				for hand: float in [2.4, -3.0]:
					var p := you + w * ahead + side * hand
					if Ground.room(p.x, p.z) > 1.6 and _free([p]):
						s = {"at": p, "way": w}
						return true
		&"apples":
			for turn: float in [0.0, 0.25, -0.25, 0.5, -0.5]:
				var d := w.rotated(Vector3.UP, turn)
				var far := you + d * 20.0
				if Ground.clear(you, far, 1.3) and _free([far, you + d * 10.0]):
					s = {"from": far, "way": -d}
					return true
		&"dash":
			for turn: float in [0.0, 0.3, -0.3, 0.6, -0.6]:
				var d := w.rotated(Vector3.UP, turn)
				var to := you + d * 36.0
				if Ground.clear(you, to, 0.9) and Ground.room(to.x, to.z) > 1.6 and _free([you + d * 18.0, to]):
					s = {"to": to, "way": d}
					return true
		&"hen":
			for hand: float in [1.8, -2.4, 4.0, -4.0]:
				var p := you + w * 9.0 + side * hand
				if Ground.room(p.x, p.z) > 1.5 and _free([p]) and Ground.clear(p, p + w * 7.0, 0.5):
					s = {"at": p, "way": w}
					return true
		&"sprite":
			for hand: float in [1.8, -2.2]:
				var p := you + w * 9.0 + side * hand
				if Ground.room(p.x, p.z) > 1.0 and _free([p]):
					s = {"at": p}
					return true
		&"star":
			for ahead: float in [17.0, 21.0, 13.0]:
				for turn: float in [0.2, -0.25, 0.45, -0.5]:
					var p := you + w.rotated(Vector3.UP, turn) * ahead
					if Ground.room(p.x, p.z) > 1.6 and _free([p]) and Ground.clear(you, p, 0.5):
						s = {"at": p, "way": w}
						return true
		&"pops":
			for hand: float in [2.6, -3.2]:
				var p := you + w * 8.0 + side * hand
				if Ground.room(p.x, p.z) > 1.4 and _free([p, you + w * 20.0]):
					s = {"at": p, "hand": hand}
					return true
	return false


# --- on and off -------------------------------------------------------------------------------------------------------

func begin(kind: StringName) -> bool:
	if kind == &"" or now != &"":
		return false
	# (Whatever was looked at last, while one was chosen, laid its own places in here.)
	s = {}
	if kind == &"gems":
		_gem_lines += 1
	else:
		if not _room_for(kind):
			return false
		# (More than one star a night, never forever.)
		if kind == &"star":
			_stars += 1
		if kind != &"star" or _stars >= STARS:
			_done.append(kind)
	_root = Node3D.new()
	_root.name = "Passing_%s" % kind
	add_child(_root)
	now = kind
	had.append(kind)
	_t = 0.0
	s.n = int(_var("pass_%s" % kind, 0))
	_story().call("set_var", "pass_%s" % kind, int(s.n) + 1)
	call(&"_on_" + kind)
	return true


func end() -> void:
	if is_instance_valid(_root):
		_root.queue_free()
	_root = null
	now = &""
	s = {}
	since = 0.0
	quiet = 0.0
	_from = Vector3.INF


func _story() -> Object:
	return ranch.call("get_story")


func _var(k: String, d: Variant) -> Variant:
	return _story().call("get_var", k, d) if _story() != null else d


func _add(id: StringName, at: Vector3, big := 1.0) -> Node3D:
	var n := GameProps.make(id)
	_root.add_child(n)
	n.global_position = at
	n.scale = Vector3.ONE * big
	return n


func _snd(id: StringName, at: Vector3) -> void:
	var so := get_node_or_null(^"/root/Sound")
	if so != null and so.has_method("play_at"):
		so.call("play_at", id, at)


func _cue(id: StringName, db := 0.0, pitch := 1.0) -> void:
	if SceneSoundScript.has(id):
		SceneSoundScript.play(ranch, id, db, pitch)


func _pay(bits: int, words := "") -> void:
	ranch.call("_pay_winnings", bits)
	ranch.call("_toast", ("%s +%d bits" % [words, bits]).strip_edges())


func _actor(id: StringName, at: Vector3) -> StageActor:
	var a := StageActor.spawn(_root, id, at)
	a.only_one()
	return a


## Dust, flat and tan, out along the ground.
func _puff(at: Vector3, n := 7, size := 0.2) -> void:
	for i in n:
		var b := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = size
		ball.height = size * 1.7
		ball.radial_segments = 10
		ball.rings = 5
		b.mesh = ball
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(0.86, 0.79, 0.6)
		b.material_override = mat
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_root.add_child(b)
		b.global_position = at
		var a := TAU * i / n
		var tw := b.create_tween().set_parallel()
		tw.tween_property(b, "global_position", at + Vector3(cos(a) * 1.2, 0.2 + 0.15 * (i % 2), sin(a) * 1.2), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(b, "scale", Vector3.ONE * 0.02, 0.45).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(b.queue_free)


## A hop along the way: how high, for how far along she is.
static func _hop(k: float, high: float) -> float:
	return absf(sin(k * PI)) * high


# --- the line of gems -------------------------------------------------------------------------------------------------

const GEMS: Array[StringName] = [&"gem_round", &"gem_long", &"gem_heart"]
const GEM_COLORS: Array[Color] = [Color(0.95, 0.3, 0.4), Color(1.0, 0.65, 0.2), Color(0.98, 0.9, 0.35), Color(0.35, 0.85, 0.45), Color(0.3, 0.65, 1.0), Color(0.7, 0.45, 0.95), Color(1.0, 0.55, 0.8)]


func _lay_line(to: Vector3) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var you := player.global_position
	var d := (to - you) * Vector3(1, 0, 1)
	var len := minf(d.length() - 12.0, 40.0)
	d = d.normalized()
	# (From your road over to hers, not a corner.)
	var w := _way()
	var p := you + w * 5.0
	var far := 5.0
	while far < len and out.size() < 8:
		var turn := w.slerp(d, clampf(far / 16.0, 0.0, 1.0)) if w.dot(d) > -0.9 else d
		p += turn.normalized() * 4.4
		far += 4.4
		if Ground.room(p.x, p.z) > 0.7 and not Ground.kept(p.x, p.z):
			var q := p + turn.normalized().cross(Vector3.UP) * (1.3 if out.size() % 2 == 0 else -1.3)
			if Ground.room(q.x, q.z) > 0.6:
				out.append(g(q, 0.5))
	return out


func _on_gems() -> void:
	s.gems = []
	var near := nearest_pony()
	for p: Vector3 in _lay_line(near.global_position) if near != null else []:
		var i: int = s.gems.size()
		var n := _add(GEMS[i % 3], p, 1.25)
		GameProps.tint(n, GEM_COLORS[i % GEM_COLORS.size()], 0.35)
		n.scale = Vector3.ONE * 0.01
		n.create_tween().tween_property(n, "scale", Vector3.ONE * 2.1, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(i * 0.12)
		s.gems.append(n)
	s.got = 0
	s.all = s.gems.size()


func _go_gems(delta: float) -> void:
	for n: Node3D in (s.gems as Array).duplicate():
		n.rotate_y(delta * 2.2)
		if _flat(n.global_position, player.global_position) < 1.8:
			s.gems.erase(n)
			s.got += 1
			_snd(StringName("dig_gem_%d" % mini(int(s.got), 9)), n.global_position)
			var tw := n.create_tween().set_parallel()
			tw.tween_property(n, "global_position", n.global_position + Vector3(0, 1.3, 0), 0.25)
			tw.tween_property(n, "scale", Vector3.ONE * 0.05, 0.25).set_delay(0.08)
			tw.chain().tween_callback(n.queue_free)
			_t = 0.0
	if s.gems.is_empty():
		_pay(3 * int(s.all), "Finders keepers.")
		_leave(0.5)
	elif _t > 26.0:
		if int(s.got) > 0:
			_pay(2 * int(s.got))
		_leave(0.0)


## The end of it in a moment, once what is in the air has come down.
func _leave(after: float) -> void:
	if s.has("over"):
		return
	s.over = true
	var mine := _root
	now = &"out"
	_t = 0.0
	s.after = after
	for n: Node in mine.get_children():
		if n is Node3D and not n is StageActor and after <= 0.0:
			(n as Node3D).create_tween().tween_property(n, "scale", Vector3.ONE * 0.01, 0.25)
	s.after = maxf(after, 0.3)


func _go_out(_delta: float) -> void:
	if _t >= float(s.after):
		end()


# --- the bunnies ------------------------------------------------------------------------------------------------------

func _on_bunnies() -> void:
	s.herd = []
	var a: Vector3 = s.a
	var b: Vector3 = s.b
	var way := ((b - a) * Vector3(1, 0, 1)).normalized()
	var side := way.cross(Vector3.UP)
	for i in 13:
		var off := side * (((i * 5) % 7) - 3.0) * 0.62 - way * (i * 0.85 + ((i * 3) % 4) * 0.3)
		s.herd.append({"n": null, "p": a + off, "k": i * 0.37, "aside": 0.0})
	s.way = way
	s.pat = 0.0
	s.stopped = 0.0
	_next_bunny()


## One a frame: thirteen at once were a stop of a third of a second (2026-12-27).
func _next_bunny() -> void:
	for i in s.herd.size():
		var h: Dictionary = s.herd[i]
		if h.n != null:
			continue
		var n := Critters._model(Critters.BUNNY, "Bunny", &"bunny", {"fur": FURS[i % FURS.size()]})
		_root.add_child(n)
		n.scale = Vector3.ONE * (1.0 + 0.14 * ((i * 7) % 5))
		n.rotation.y = atan2(-s.way.x, -s.way.z)
		n.global_position = g(h.p)
		h.n = n
		return


func _go_bunnies(delta: float) -> void:
	_next_bunny()
	var way: Vector3 = s.way
	var side := way.cross(Vector3.UP)
	var you := player.global_position
	var out := true
	for i in s.herd.size():
		var h: Dictionary = s.herd[i]
		if h.n == null:
			h.p += way * delta * 7.2
			out = false
			continue
		var n: Node3D = h.n
		var last: bool = i == s.herd.size() - 1
		var to_you := ((you - Vector3(h.p)) * Vector3(1, 0, 1))
		# The last one stops, in front of you, and has a look. Then it goes round like the others.
		if last and float(s.stopped) < 1.7 and (to_you.dot(way) < 0.4 or to_you.length() < 2.6) and _t > 1.0 and to_you.length() < 16.0:
			s.stopped += delta
			n.global_position = g(h.p)
			n.rotation.y = lerp_angle(n.rotation.y, atan2(-to_you.x, -to_you.z), 1.0 - exp(-delta * 12.0))
			if float(s.stopped) > 0.9 and not s.has("said"):
				s.said = true
				BarkScript.pop(n, "...", 0.9)
			out = false
			continue
		h.k += delta * 3.3
		h.p += way * delta * 7.2
		# Round you, not through you.
		var ahead := to_you.dot(way)
		if ahead > -0.5 and ahead < 4.0 and absf(to_you.dot(side)) < 1.5:
			h.aside = move_toward(float(h.aside), -1.7 if to_you.dot(side) > 0.0 else 1.7, delta * 7.0)
		else:
			h.aside = move_toward(float(h.aside), 0.0, delta * 2.0)
		var k := float(h.k)
		n.global_position = g(Vector3(h.p) + side * float(h.aside), _hop(k, 0.42))
		n.rotation.y = lerp_angle(n.rotation.y, atan2(-way.x, -way.z), 1.0 - exp(-delta * 10.0))
		n.rotation.x = cos(fposmod(k, 1.0) * PI) * 0.35
		if (Vector3(h.p) - Vector3(s.b)).dot(way) < 0.0:
			out = false
		elif n.visible:
			n.hide()
	s.pat -= delta
	if s.pat <= 0.0 and _t < 6.0:
		s.pat = 0.13
		_snd(&"hoof_grass", g(Vector3(s.herd[(int(_t * 9.0)) % s.herd.size()].p)))
	if out or _t > 14.0:
		_leave(0.0)


# --- the muffin, and the mail -----------------------------------------------------------------------------------------

func _on_muffin() -> void:
	var at := g(s.at)
	s.at = at
	s.mail = int(s.n) % 2 == 1
	var shade := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.6
	disc.bottom_radius = 0.6
	disc.height = 0.012
	shade.mesh = disc
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.05, 0.08, 0.12, 0.45)
	shade.material_override = m
	_root.add_child(shade)
	shade.global_position = at + Vector3(0, 0.06, 0)
	shade.scale = Vector3(0.1, 1, 0.1)
	shade.create_tween().tween_property(shade, "scale", Vector3.ONE, 1.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	s.shade = shade
	var fall := _add(&"mail_sack" if s.mail else &"muffin", at + Vector3(0, 26, 0), 1.0 if s.mail else 2.6)
	s.fall = fall
	fall.create_tween().tween_property(fall, "global_position", at + Vector3(0, 0.05, 0), 1.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_cue(&"fall_whistle", -7.0, 1.25)
	# Her, over the top of it all, on her way from somewhere to somewhere else.
	var w: Vector3 = s.way
	var side := w.cross(Vector3.UP)
	var her := _actor(WHO[&"muffin"], at - side * 22.0 + w * 9.0 + Vector3(0, 5.0, 0))
	her.face(her.global_position + side * 10.0)
	if her.flight != null:
		her.flight.take_off(0.0)
	her.express(&"dazed_goofy")
	her.glide([at - side * 5.0 + w * 7.0 + Vector3(0, 3.2, 0), at + side * 4.0 + w * 7.5 + Vector3(0, 3.9, 0), at + side * 34.0 + w * 12.0 + Vector3(0, 12.0, 0)], 5.6)
	s.her = her


func _go_muffin(_delta: float) -> void:
	var at: Vector3 = s.at
	if not s.has("down") and _t >= 1.35:
		s.down = true
		(s.shade as Node3D).hide()
		_puff(at + Vector3(0, 0.15, 0))
		_snd(&"delivery_thud", at)
		var f: Node3D = s.fall
		var big := f.scale
		f.scale = big * Vector3(1.35, 0.5, 1.35)
		f.create_tween().tween_property(f, "scale", big, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		if s.mail:
			for i in 6:
				var l := _add(&"letter", at + Vector3(0, 0.5, 0), 1.0)
				var to := g(at + Vector3(cos(i * 1.05), 0, sin(i * 1.05)) * (1.1 + 0.25 * (i % 3)), 0.06)
				var tw := l.create_tween()
				tw.tween_property(l, "global_position", at.lerp(to, 0.5) + Vector3(0, 1.8, 0), 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
				tw.tween_property(l, "global_position", to, 0.7).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
				l.rotation = Vector3(0, i * 1.3, 0)
	if not s.has("said") and _t > 1.9:
		s.said = true
		BarkScript.pop(s.her, "That's not mine! ...That's mine!" if s.mail else "My muffin!", 2.4)
	if s.has("down") and not s.has("got") and _t > 1.8 and _flat(player.global_position, at) < 1.6:
		s.got = true
		_snd(&"forage_pick", at)
		(s.fall as Node3D).create_tween().tween_property(s.fall, "scale", Vector3.ONE * 0.01, 0.2)
		if player.has_method("play_action"):
			player.call("play_action", &"hop")
		_pay(12, "Postage." if s.mail else "Still warm.")
	if _t > 6.0 and (s.has("got") or _t > 16.0):
		_leave(0.0)


# --- the apples -------------------------------------------------------------------------------------------------------

func _on_apples() -> void:
	var from: Vector3 = s.from
	var w: Vector3 = s.way
	var her := _actor(WHO[&"apples"], g(from - w * 13.0))
	her.face(her.global_position + w * 5.0)
	her.clip(&"gallop")
	her.express(&"gasp")
	s.her = her
	s.got = 0


## (A frame after her: both in one were 25 ms.)
func _roll_apples() -> void:
	var from: Vector3 = s.from
	var w: Vector3 = s.way
	var side := w.cross(Vector3.UP)
	s.apples = []
	for i in 10:
		var n := _add(&"apple", g(from - w * (i * 1.15) + side * ((i * 4) % 7 - 3.0) * 0.55, 0.22), 1.35)
		GameProps.tint(n, Color(0.9, 0.2, 0.22))
		s.apples.append({"n": n, "p": n.global_position, "v": 4.0 + 0.45 * (i % 3), "side": side * sin(i * 2.1) * 0.35, "hop": i * 0.31})


func _go_apples(delta: float) -> void:
	if not s.has("apples"):
		_roll_apples()
	var w: Vector3 = s.way
	var her: StageActor = s.her
	var you := player.global_position
	if not s.has("said") and _t > 0.5:
		s.said = true
		BarkScript.pop(her, "Whoa there! Stop them apples!" if int(s.n) == 0 else "Not again! Stop 'em!", 2.4)
	for a: Dictionary in (s.apples as Array).duplicate():
		var n: Node3D = a.n
		a.p += (w * float(a.v) + Vector3(a.side)) * delta
		a.hop += delta * 2.4
		n.global_position = g(a.p, 0.22 + _hop(a.hop, 0.22))
		n.rotate(w.cross(Vector3.UP), -delta * 9.0)
		if _flat(a.p, you) < 1.25 and you.y - n.global_position.y < 1.0:
			# Up, over, and into her baskets.
			s.apples.erase(a)
			s.got += 1
			_snd(StringName("dig_gem_%d" % mini(int(s.got), 9)), n.global_position)
			var was := n.global_position
			var tw := n.create_tween()
			tw.tween_method(func(k: float) -> void:
				n.global_position = was.lerp(her.global_position + Vector3(0, 1.0, 0), k) + Vector3(0, sin(k * PI) * 3.2, 0), 0.0, 1.0, 0.8)
			tw.tween_callback(func() -> void:
				_snd(&"scoop_pop", her.global_position)
				n.queue_free())
		elif (Vector3(a.p) - you).dot(w) > 9.0 or _t > 11.0:
			s.apples.erase(a)
			n.create_tween().tween_property(n, "scale", Vector3.ONE * 0.01, 0.3)
	if not s.has("stop"):
		var gap := _flat(her.global_position, you)
		if gap > 4.2 and _t < 7.0:
			her.global_position = g(her.global_position + w * delta * 4.4)
		else:
			s.stop = _t
			her.clip(&"idle")
			her.express(&"worried")
		return
	her.face(you)
	if s.apples.is_empty() and not s.has("paid") and _t > float(s.stop) + 0.9:
		s.paid = _t
		var n: int = s.got
		her.express(&"grin" if n >= 5 else (&"happy" if n > 0 else &"deadpan"))
		her.clip(&"nod")
		BarkScript.pop(her, "Every last one! Much obliged." if n >= 9 else ("Much obliged, sugarcube." if n >= 4 else ("Well. That's cider, then." if n > 0 else "Don't get up.")), 2.6)
		if n > 0:
			_pay(3 * n + (10 if n >= 9 else 0))
	if s.has("paid") and _t > float(s.paid) + 2.8 and not s.has("off"):
		s.off = _t
		her.face(her.global_position - w * 5.0)
		her.clip(&"trot")
	if s.has("off"):
		her.global_position = g(her.global_position - w * delta * 3.6)
		if _t > float(s.off) + 6.0 or _flat(her.global_position, you) > 26.0:
			_leave(0.3)


# --- the race ---------------------------------------------------------------------------------------------------------

## She is at the flag this long after "Go": you at a full gallop need 4.6 s for it.
const HER_TIME := 6.1


func _on_dash() -> void:
	var you := player.global_position
	var w: Vector3 = s.way
	s.to = g(s.to)
	var her := _actor(WHO[&"dash"], g(you - w * 16.0, 5.0))
	if her.flight != null:
		her.flight.take_off(0.0)
	her.express(&"cocky")
	s.her = her
	var t := Trail.new()
	_root.add_child(t)
	t.set("target", her)
	s.trail = t
	var stop := g(you + w * 9.0 + w.cross(Vector3.UP) * 2.2, 1.0)
	her.face(stop)
	her.glide([g(you + w.cross(Vector3.UP) * 2.4, 1.9), stop], 0.8)
	_cue(&"whoosh_by", -8.0)
	var flag := _add(&"track_flag", s.to, 1.0)
	flag.scale = Vector3.ONE * 0.01
	flag.create_tween().tween_property(flag, "scale", Vector3.ONE * 1.25, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.7)


func _go_dash(_delta: float) -> void:
	var her: StageActor = s.her
	var you := player.global_position
	var to: Vector3 = s.to
	if not s.has("asked"):
		if _t > 0.85:
			s.asked = _t
			s.from = you
			her.face(you)
			BarkScript.pop(her, "Race ya to that flag!" if int(s.n) == 0 else "Rematch! That flag!", 2.0)
		return
	if not s.has("go"):
		her.face(you)
		# You are off, or she gets bored of waiting.
		if _t - float(s.asked) > 0.5 and _flat(you, s.from) > 5.0 and _flat(you, to) < _flat(s.from, to) - 3.0:
			s.go = _t
			var up := her.global_position
			var w: Vector3 = s.way
			var mid := g(up + w * 10.0, 6.5)
			her.face(to)
			# Loops first. Of course.
			her.glide([up + Vector3(0, 4, 0) + w * 3.0, mid, mid - w * 5.0 + Vector3(0, 2.0, 0), mid - w * 7.0 - Vector3(0, 3.0, 0), mid + w * 3.0, to + Vector3(0, 1.5, 0) - w * 1.5], HER_TIME)
			_cue(&"whoosh_by", -10.0, 1.2)
		elif _t - float(s.asked) > 7.0:
			her.express(&"smug")
			BarkScript.pop(her, "Chicken.", 1.4)
			_off(her)
		return
	if s.has("done"):
		if _t > float(s.done) + 2.4:
			_off(her)
		return
	var she: bool = _t - float(s.go) >= HER_TIME
	if _flat(you, to) < 2.2 or she:
		s.done = _t
		if she:
			her.express(&"laugh")
			BarkScript.pop(her, "And I did loops!" if int(s.n) == 0 else "Aaand asleep. Wake me when you're here.", 2.2)
		else:
			her.glide([to + Vector3(0, 1.5, 0) - Vector3(s.way) * 2.4], 0.5)
			her.express(&"gasp")
			_snd(&"race_win", to)
			_puff(to + Vector3(0, 0.6, 0), 6)
			BarkScript.pop(her, "What?! I did LOOPS!" if int(s.n) % 2 == 0 else "Okay. Okay! Fewer loops.", 2.2)
			_pay(20)
		her.face(you)
	elif _flat(you, to) > _flat(s.from, to) + 16.0:
		_off(her)


func _off(her: StageActor) -> void:
	if s.has("left"):
		return
	s.left = true
	s.done = _t + 99.0
	var w: Vector3 = s.way
	var away := her.global_position + w * 60.0 + Vector3(0, 26, 0)
	her.face(away)
	her.glide([away], 1.6)
	_cue(&"whoosh_by", -9.0, 0.9)
	_leave(1.6)


# --- the one who got out ----------------------------------------------------------------------------------------------

const HEN := Color(0.8, 0.52, 0.22)
const HEN_RUN := 11.0
const HEN_NEAR := 3.4
const HEN_BIG := 1.9
const STARE := 1.3


func _on_hen() -> void:
	var n := Critters.chicken(HEN)
	_root.add_child(n)
	n.scale = Vector3.ONE * HEN_BIG
	n.global_position = g(s.at)
	n.rotation.y = atan2(-s.way.x, -s.way.z)
	s.hen = n
	s.to = n.global_position
	s.stare = 0.0
	s.bolts = 0
	_cue(&"cluck", -4.0)


func _go_hen(delta: float) -> void:
	var hen: Node3D = s.hen
	var you := player.global_position
	var gap := (hen.global_position - you) * Vector3(1, 0, 1)
	if s.has("won"):
		var on := _t - float(s.won)
		if on > 0.8 and not s.has("egg"):
			# Well, she had to do something.
			s.egg = _add(&"gg_egg", g(hen.global_position + hen.global_basis.z.normalized() * 0.45, 0.02), 0.01)
			(s.egg as Node3D).create_tween().tween_property(s.egg, "scale", Vector3.ONE * 0.45, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_cue(&"cluck", 0.0, 1.2)
			_pay(15, "Elizabeak. Again.")
		if on > 2.2:
			# Home, on foot, and not looking round.
			var home := gap.normalized() if gap.length() > 0.1 else Vector3.FORWARD
			if not s.has("home"):
				s.home = Ground.way_out(hen.global_position, home, 14.0, 0.5)
			hen.rotation.y = lerp_angle(hen.rotation.y, atan2(-s.home.x, -s.home.z), 1.0 - exp(-delta * 8.0))
			hen.global_position = g(hen.global_position + Vector3(s.home) * delta * 3.0)
			if on > 6.0:
				_leave(0.0)
		return
	var left := (Vector3(s.to) - hen.global_position) * Vector3(1, 0, 1)
	if left.length() > 0.35:
		var d := left.normalized()
		hen.rotation.y = lerp_angle(hen.rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-delta * 14.0))
		hen.global_position = g(hen.global_position + d * minf(left.length(), delta * HEN_RUN))
		s.stare = 0.0
		return
	# She stands, and has an eye on you.
	hen.rotation.y = lerp_angle(hen.rotation.y, atan2(gap.x, gap.z), 1.0 - exp(-delta * 9.0))
	if player.velocity.length() < 0.6 and gap.length() < 15.0 and _look().dot(gap.normalized()) > 0.8:
		if float(s.stare) == 0.0:
			BarkScript.pop(hen, "...", 1.2)
		s.stare += delta
		# (Lower, and lower.)
		var k := clampf(float(s.stare) / STARE, 0.0, 1.0)
		hen.scale = Vector3(HEN_BIG + 0.35 * k, HEN_BIG - 0.8 * k, HEN_BIG + 0.35 * k)
		if k >= 1.0:
			s.won = _t
			hen.create_tween().tween_property(hen, "scale", Vector3.ONE * HEN_BIG, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			BarkScript.pop(hen, "bawk.", 1.2)
		return
	s.stare = 0.0
	hen.scale = hen.scale.lerp(Vector3.ONE * HEN_BIG, 1.0 - exp(-delta * 10.0))
	if gap.length() < HEN_NEAR:
		s.bolts += 1
		var out := Ground.way_out(hen.global_position, gap.normalized() if gap.length() > 0.1 else _way(), 9.0, 0.5)
		s.to = g(hen.global_position + out * (4.5 if Ground.clear(hen.global_position, hen.global_position + out * 4.5, 0.4) else 3.0))
		_puff(hen.global_position + Vector3(0, 0.15, 0), 5, 0.13)
		_cue(&"cluck", -2.0, 1.25)
		if int(s.bolts) == 2:
			ranch.call("_toast", "Don't chase her. Stop, and stare.")
	if _t > 34.0 or gap.length() > 30.0:
		_leave(0.0)


# --- just the one -----------------------------------------------------------------------------------------------------

const SPRITE_COATS: Array[Color] = [Color("3f9fe0"), Color("e9bf3c"), Color("f094b0"), Color("ab8fe0")]
## When it has the hiccups.
const HICS: Array[float] = [4.5, 8.0, 8.5]
const HONK := 13.0


func _on_sprite() -> void:
	s.all = []
	s.hop = 0.0
	_one_more(g(s.at, 1.0))


func _one_more(at: Vector3) -> void:
	var i: int = s.all.size()
	var n := _add(&"sw_sprite", at, 0.01)
	GameProps.tint(n, SPRITE_COATS[i % SPRITE_COATS.size()])
	_green_eyes(n)
	n.create_tween().tween_property(n, "scale", Vector3.ONE * 1.7, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	s.all.append(n)


## Green in every one of them (white and night blue share a surface: over it, green).
static var _eyes: ShaderMaterial


func _green_eyes(n: Node3D) -> void:
	for body: MeshInstance3D in n.find_children("Body*", "MeshInstance3D", true, false):
		for i in body.mesh.get_surface_count():
			var m := body.get_surface_override_material(i) as ShaderMaterial
			if m == null or not m.resource_name.begins_with("m_pal"):
				continue
			if _eyes == null:
				_eyes = m.duplicate() as ShaderMaterial
				_eyes.set_shader_parameter(&"albedo", Color(0.45, 0.95, 0.6))
				if m.has_meta(ToonStyler.BARE_META):
					var bare := (m.get_meta(ToonStyler.BARE_META) as Material).duplicate() as ShaderMaterial
					bare.set_shader_parameter(&"albedo", Color(0.45, 0.95, 0.6))
					_eyes.set_meta(ToonStyler.BARE_META, bare)
			body.set_surface_override_material(i, _eyes)


func _go_sprite(delta: float) -> void:
	var you := player.global_position
	var n: int = s.all.size()
	if n <= HICS.size() and _t > HICS[n - 1]:
		var who: Node3D = s.all[0]
		_cue(&"swarm_hic", -4.0, 1.0 + 0.12 * n)
		BarkScript.pop(who, "hic", 0.7)
		_one_more(who.global_position)
		return
	if _t > HONK and not s.has("honk"):
		s.honk = _t
		# Somepony knows what these are. If you sent her, nopony does.
		if not _sent(&"pinkiepie"):
			_cue(&"swarm_honk", -14.0)
	var gone := s.has("honk") and _t > float(s.honk) + 1.3
	if gone and not s.has("paid"):
		s.paid = true
		_pay(10, "One coughed up a gem.")
	var w := _look()
	var side := w.cross(Vector3.UP)
	for i in n:
		var a: Node3D = s.all[i]
		var to := Vector3.ZERO
		if gone:
			to = a.global_position + (side + Vector3(0, 0.55, 0) - w * 0.2 * i) * 6.0
		else:
			# In front of your shoulders, where you see them; up when you go up.
			var hand := [1.25, -1.35, 1.9, -2.0][i] as float
			to = you + w * (2.1 + 0.3 * (i % 2)) + side * hand + Vector3(0, 1.35 + 0.16 * sin(_t * 5.0 + i * 1.7) + 0.25 * (i / 2), 0)
		a.global_position = a.global_position.lerp(to, 1.0 - exp(-delta * (1.6 if gone else 4.5)))
		var look := (a.global_position + side * 5.0 if s.has("honk") else you + Vector3(0, 1.0, 0)) - a.global_position
		a.rotation.y = lerp_angle(a.rotation.y, atan2(look.x, look.z), 1.0 - exp(-delta * 9.0))
		a.rotation.z = sin(_t * 7.0 + i) * 0.12
	if gone and _t > float(s.honk) + 4.2:
		_leave(0.0)


func _sent(id: StringName) -> bool:
	var ids: Array = ranch.call("_delivered_named_ids") if ranch.has_method("_delivered_named_ids") else []
	return ids.any(func(x: Variant) -> bool: return StringName(str(x)) == id)


# --- not the library --------------------------------------------------------------------------------------------------

const POPS: Array = [["Library!", "...No."], ["Library?", "This is a field."], ["Lib--", "Oh, it's you again."]]


func _on_pops() -> void:
	s.i = 0
	s.next = 0.0
	s.her = null


func _go_pops(_delta: float) -> void:
	if _t < float(s.next):
		return
	if is_instance_valid(s.her):
		# Gone as she came.
		var her: StageActor = s.her
		_flash(her.global_position)
		if int(s.i) >= POPS.size():
			var b := _add(&"tw_diary", g(her.global_position, 0.12), 1.3)
			s.book = b
		her.queue_free()
		s.her = null
		s.next = _t + (0.9 if s.has("book") else 1.6)
		return
	if s.has("book"):
		var b: Node3D = s.book
		if is_instance_valid(b) and _flat(b.global_position, player.global_position) < 1.5:
			_snd(&"card_flip", b.global_position)
			b.queue_free()
			_pay(15, "Overdue since spring.")
			s.next = _t + 99.0
			_leave(0.6)
		elif _t > 26.0:
			_leave(0.0)
		return
	# (By where you look: standing still you may be turned any way, and she popped up behind your own head.)
	var w := _look()
	var at := player.global_position + w * (7.5 if int(s.i) < 2 else 5.0) + w.cross(Vector3.UP) * float(s.hand)
	if Ground.room(at.x, at.z) < 0.9:
		at = player.global_position + w.rotated(Vector3.UP, 0.7) * 5.0
		if Ground.room(at.x, at.z) < 0.7:
			if _t > 14.0:
				_leave(0.0)
			return
	# (Each time another body, put together while the last one stands there: the second and third were 100 to 120 ms.)
	if not StageActor.may_stand(WHO[&"pops"]):
		return
	var her := _actor(WHO[&"pops"], g(at))
	s.her = her
	# The wrong way round, twice.
	her.face(at + w * 4.0 if int(s.i) < 2 else player.global_position)
	her.express(&"determined")
	_flash(her.global_position)
	HornGlow.flare(her, 0.8)
	var words: Array = POPS[s.i]
	BarkScript.pop(her, words[0], 0.9)
	var i: int = s.i
	get_tree().create_timer(1.15).timeout.connect(func() -> void:
		if is_instance_valid(her) and not her.is_queued_for_deletion():
			her.express(&"deadpan" if i > 0 else &"worried")
			her.face(player.global_position)
			BarkScript.pop(her, words[1], 1.6))
	s.i += 1
	s.next = _t + 3.1
	if int(s.i) < POPS.size():
		StageActor.may_stand(WHO[&"pops"])


func _flash(at: Vector3) -> void:
	var p := at + Vector3(0, 1.3, 0)
	_snd(&"scoop_pop", p)
	_snd(&"sparkle", p)
	var glow := Sprite3D.new()
	glow.texture = _glow()
	glow.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	glow.shaded = false
	glow.pixel_size = 3.6 / 128.0
	_root.add_child(glow)
	glow.global_position = p
	glow.scale = Vector3.ONE * 0.15
	var tw := glow.create_tween()
	tw.tween_property(glow, "scale", Vector3.ONE, 0.1).set_ease(Tween.EASE_OUT)
	tw.tween_property(glow, "scale", Vector3(1.25, 0.05, 1.0), 0.24).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(glow, "modulate:a", 0.0, 0.24).set_delay(0.06)
	tw.tween_callback(glow.queue_free)
	Critters.sparks(_root, p, 10, 1.6)


static var _glow_tex: GradientTexture2D


## White in the middle, her own magenta round it, and nothing at the edge.
static func _glow() -> Texture2D:
	if _glow_tex == null:
		var ramp := Gradient.new()
		ramp.offsets = PackedFloat32Array([0.0, 0.3, 0.55, 1.0])
		ramp.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1.0, 0.86, 1.0, 1.0), Color(0.93, 0.36, 0.86, 0.75), Color(0.85, 0.3, 0.85, 0.0)])
		_glow_tex = GradientTexture2D.new()
		_glow_tex.gradient = ramp
		_glow_tex.width = 128
		_glow_tex.height = 128
		_glow_tex.fill = GradientTexture2D.FILL_RADIAL
		_glow_tex.fill_from = Vector2(0.5, 0.5)
		_glow_tex.fill_to = Vector2(1.0, 0.5)
	return _glow_tex


# --- a star ------------------------------------------------------------------------------------------------------------

const STAR_FALL := 1.7
const STAR_WORDS: Array[String] = ["A bit of sky. Still warm.", "Somepony wished on this one.", "Second-hoof wish."]
static var _spark_mesh: QuadMesh


func _on_star() -> void:
	s.at = g(s.at)
	var side: Vector3 = (s.way as Vector3).cross(Vector3.UP)
	# (Down out of the sky before you, from the side: the whole of the fall is in the picture.)
	# (Low enough: the lens looks down on your back, and only the bottom of the sky is in it.)
	s.from = Vector3(s.at) + (s.way as Vector3) * 30.0 - side * 30.0 + Vector3(0, 17.0, 0)
	s.head = _spark(s.from, 4.6)
	s.laid = 0.0
	s.dots = []
	_cue(&"fall_whistle", -9.0, 1.5)


## One white, four-pointed twinkle, facing you.
func _spark(at: Vector3, size: float) -> MeshInstance3D:
	_spark_ready()
	var n := MeshInstance3D.new()
	n.mesh = _spark_mesh
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(n)
	n.global_position = at
	n.scale = Vector3.ONE * size
	return n


static func _spark_ready() -> void:
	if _spark_mesh == null:
		_spark_mesh = QuadMesh.new()
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
		m.disable_fog = true
		# (Over white: the night takes a third of it away.)
		m.albedo_color = Color(1.9, 1.85, 2.0)
		m.albedo_texture = _spark_picture()
		_spark_mesh.material = m


static func _spark_picture() -> ImageTexture:
	var im := Image.create(64, 64, true, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var u := absf(x - 31.5) / 31.5
			var v := absf(y - 31.5) / 31.5
			# (A round heart and four points.)
			var a := maxf(clampf((0.42 - sqrt(u * u + v * v)) * 9.0, 0.0, 1.0), clampf((1.0 - pow(u, 0.5) - pow(v, 0.5)) * 9.0, 0.0, 1.0))
			im.set_pixel(x, y, Color(1, 1, 1, a))
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)


func _go_star(_delta: float) -> void:
	var at: Vector3 = s.at
	var k := clampf(_t / STAR_FALL, 0.0, 1.0)
	if not s.has("down"):
		var p := Vector3(s.from).lerp(at + Vector3(0, 0.5, 0), k * k * 0.6 + k * 0.4)
		(s.head as Node3D).global_position = p
		(s.head as Node3D).scale = Vector3.ONE * lerpf(4.6, 2.4, k)
		# Its tail: twinkles left where it was, big by the head and smaller behind.
		while float(s.laid) < _t:
			s.laid = float(s.laid) + 0.02
			var i: int = s.dots.size()
			var off := Vector3(sin(i * 2.4), cos(i * 3.7), sin(i * 5.1)) * 0.8
			var d := _spark(p + off, lerpf(2.6, 1.2, k) if i % 3 == 0 else lerpf(1.5, 0.7, k))
			s.dots.append(d)
			var tw := d.create_tween()
			tw.tween_property(d, "scale", Vector3.ONE * 0.02, 0.9 + 0.5 * absf(sin(i * 1.7)))
			tw.tween_callback(d.queue_free)
		if k >= 1.0:
			s.down = true
			(s.head as Node3D).queue_free()
			_puff(at + Vector3(0, 0.2, 0), 8, 0.22)
			for i in 9:
				var d := _spark(at + Vector3(0, 0.6, 0), 1.5)
				var a := TAU * i / 9.0
				var tw := d.create_tween().set_parallel()
				tw.tween_property(d, "global_position", at + Vector3(cos(a) * 2.6, 1.0 + 0.8 * (i % 3), sin(a) * 2.6), 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
				tw.tween_property(d, "scale", Vector3.ONE * 0.02, 0.8)
				tw.chain().tween_callback(d.queue_free)
			_snd(&"delivery_thud", at)
			_snd(&"sparkle", at)
			var gem := _add(&"gem_round", at + Vector3(0, 0.9, 0), 3.2)
			GameProps.tint(gem, Color(1.0, 0.97, 0.75), 1.1)
			s.gem = gem
			s.twinkle = 0.0
		return
	if s.has("over"):
		return
	var gem: Node3D = s.gem
	gem.rotate_y(_delta * 1.6)
	s.twinkle = float(s.twinkle) + _delta
	if float(s.twinkle) > 0.35:
		s.twinkle = 0.0
		var d := _spark(gem.global_position + Vector3(sin(_t * 7.0) * 0.8, 0.3 + 0.4 * sin(_t * 11.0), cos(_t * 5.0) * 0.8), 0.9)
		var tw := d.create_tween()
		tw.tween_property(d, "global_position:y", d.global_position.y + 1.1, 0.8)
		tw.parallel().tween_property(d, "scale", Vector3.ONE * 0.02, 0.8)
		tw.tween_callback(d.queue_free)
	if _flat(at, player.global_position) < 1.9:
		_snd(&"dig_gem_9", at)
		var tw := gem.create_tween().set_parallel()
		tw.tween_property(gem, "global_position", gem.global_position + Vector3(0, 1.4, 0), 0.25)
		tw.tween_property(gem, "scale", Vector3.ONE * 0.05, 0.25).set_delay(0.08)
		_pay(15, STAR_WORDS[int(s.n) % STAR_WORDS.size()])
		_leave(0.5)
	elif _t > 30.0 or _flat(at, player.global_position) > 60.0:
		_leave(0.0)
