extends Node3D
## THE ONE WHO GOT AWAY (N62 "MORE GAMEPLAY, MORE STORY"; docs/STORY_SPINE.md). From Day 2 there
## are gray places in the Everfree's grass: hoofprints, leading off the footbridge into the wood.
## They end in a hollow where somepony has laid out bright things in a rainbow row. One of them has
## gone gray. She is there: gray herself, no mark, off into the trees if you come at her.
## Leave a fresh one in the gap (E, from your pantry) and she comes back for it. For a moment her
## own colors climb up her, hooves to ears, and you see who she was, and the tag round her neck:
## the same sunny tag you tie on yours. Then they drain away.
## One gift a day. Bring her the jar that falls off the late cart (late_cart.gd) and it is hers:
## her color comes up and stays, and the tag comes off.
## WHERE IT GOES (owner 2026-12-26: "The color changing pony you find didn't make sense before and didn't make sense now"). It
## came up and drained away for no reason you could see, and she never said a word. Now it runs down her into THE TAG: the
## card lights up as she goes gray, and clicks shut. It is said by the picture; she only says what it is like. And the
## card on the screen says what she wants, and whose the jar is (ranch.gd valley_next).

const Worn := preload("res://world/worn_tag.gd")
const PonyScene := preload("res://actors/pony/pony.tscn")
const GameProps := preload("res://world/game_props.gd")
const BarkScript := preload("res://ui/bark.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const LateCartScript := preload("res://world/late_cart.gd")
const BloomCeremonyScript := preload("res://world/bloom_ceremony.gd")

## From the gate to the hollow, by open ground (a walk grid of the valley, 2026-12-21).
const TRAIL: Array[Vector2] = [Vector2(66.5, 31.5), Vector2(65, 34), Vector2(63.9, 37), Vector2(63.9, 41), Vector2(65.4, 44.2),
	Vector2(67.4, 47), Vector2(69, 50.5), Vector2(70, 54), Vector2(73, 56), Vector2(75.5, 58)]
const HOLLOW := Vector2(79.0, 59.5)
## Where she stands by the trees when you are near, and where she goes when you come at her.
const LOOKOUT := Vector2(83.5, 58.0)
const DEEP: Array[Vector2] = [Vector2(83.0, 53.0), Vector2(80.5, 66.0)]
const FIRST_DAY := 1
const NEAR := 15.0
const TOO_NEAR := 5.0
const GIVE_RADIUS := 2.6
const ROW_R := 1.9
const COLOR_H := 2.7
const PAY := 40
## What she says as it comes up her, and as it goes, by how many gifts she has had.
const COMES: Array[String] = ["Oh. I was peach.", "There I am.", "Hello, me."]
const GOES: Array[String] = ["...And there it goes.", "It never lets me keep it.", "One day it'll be full."]
## The rainbow row: [model, tint or no tint, size].
const ROW: Array = [[&"apple", Color(0.93, 0.2, 0.22), 1.5], [&"carrot", Color(1.0, 0.52, 0.12), 1.1],
	[&"daffodil", Color(0, 0, 0, 0), 1.5], [&"gem_long", Color(0.3, 0.8, 0.4), 1.5],
	[&"flower", Color(0.3, 0.6, 1.0), 1.5], [&"gem_heart", Color(0.66, 0.42, 0.95), 1.5]]
## Which one has gone gray, by how many gifts she has had: [place in the row, food, its words].
const WANTS: Array = [[2, &"daffodil", "a daffodil"], [0, &"apple", "an apple"], [1, &"carrot", "a carrot"]]
const LOOK := {"v": 2, "donor": "berrypunch", "race": "earth", "coat": "f6ae8c", "mane": "2fb0ab", "mane2": "8fe3d3",
	"tail": "2fb0ab", "eyes": "7a4fb0", "mark": {"talent": "painting", "motif": 0, "a": "4f8df0", "b": "f2c14e"}, "seed": 7}

enum { AWAY, WATCHING, GONE, GIFT }

var ranch: Node3D
var player: CharacterBody3D
## The valley's ground (RnlWorld.height_at).
var ground_fn: Callable
var state := AWAY
var her: Node3D
var row: Array[Node3D] = []
var _tag: Node3D
var _day := -1
var _color := -100.0
var _think := 0.0
var _hide := 0
var _still := 0.0
var _busy := false


func setup(ranch_: Node3D, player_: CharacterBody3D, ground_: Callable) -> void:
	name = "GrayPony"
	ranch = ranch_
	player = player_
	ground_fn = ground_
	_print_picture()  # painted here, behind the loading screen: 30 ms at the second dawn else


func _at(p: Vector2) -> Vector3:
	return Vector3(p.x, float(ground_fn.call(p.x, p.y)), p.y)


func hollow() -> Vector3:
	return _at(HOLLOW)


func _story() -> Object:
	var gs: Object = ranch.get("_game_state")
	return gs.get("story") if gs != null else null


func gifts() -> int:
	return int(_story().call("get_var", "gray_gifts", 0))


func want() -> Array:
	return WANTS[gifts() % WANTS.size()]


## A gift was taken today: she has gone, the row is whole till tomorrow.
func fed_today() -> bool:
	return int(_story().call("get_var", "gray_day", -1)) == _day


## You have the jar off the late cart, and she has not had it yet.
func has_jar() -> bool:
	return bool(_story().call("has_flag", "color_jar")) and not whole()


## What the card on the screen says of her, and "" when there is nothing to do here today.
func card() -> String:
	if _story() == null or whole() or not bool(_story().call("has_flag", "gray_seen")):
		return ""
	if has_jar():
		return "The jar: hers, in the Everfree"
	return "" if fed_today() else "The gray pony wants %s" % want()[2]


## She has her color back.
func whole() -> bool:
	return bool(_story().call("has_flag", "gray_whole"))


## The jar is in your bag: her hoofprints take up its color, so you know whose it is.
func jar_changed() -> void:
	var on := has_jar()
	for d in _prints:
		if is_instance_valid(d):
			d.texture_emission = _print_glow() if on else null
			d.emission_energy = 1.5 if on else 0.0
			d.modulate = Color(1.0, 0.62, 0.42) if on else Color.WHITE
	if on and state in [AWAY, GONE] and not _busy:
		state = AWAY


## The day has turned (or the game has loaded): lay the place out as it stands now.
func new_day(day: int) -> void:
	if day == _day or _busy:
		return
	_day = day
	_steps.clear()
	for c in get_children():
		c.queue_free()
	row.clear()
	_prints.clear()
	her = null
	state = AWAY
	if day < FIRST_DAY or _story() == null:
		return
	_steps.assign([_lay_row, jar_changed] if whole() else [_lay_trail, _lay_row, jar_changed])
	_hold = 25
	while preload("res://systems/reader.gd").no_picture and not _steps.is_empty():
		_steps.pop_front().call()


## A piece a frame (_process): all of it in the frame the day turned was 10 ms on top of everything else that turns.
var _steps: Array[Callable] = []
## Frames till the first: every story's own morning comes right after the day turns, and the cabinet's fell in with the row.
var _hold := 0


# --- the place ----------------------------------------------------------------------------

func _lay_trail() -> void:
	var line := PackedVector2Array(TRAIL)
	var step := 0
	for i in line.size() - 1:
		var a := line[i]
		var b := line[i + 1]
		var n := maxi(1, roundi(a.distance_to(b) / 1.5))
		for k in n:
			var p := a.lerp(b, float(k) / n)
			var way := (b - a).normalized()
			var d := _print_decal(1.3, step)
			add_child(d)
			_prints.append(d)
			d.global_position = _at(p + way.orthogonal() * (0.22 if step % 2 == 0 else -0.22))
			d.rotation.y = atan2(-way.x, -way.y)
			step += 1


static var _print_tex: ImageTexture
static var _glow_tex: ImageTexture
var _prints: Array[Decal] = []


## The prints as light: their picture with its alpha in the color.
static func _print_glow() -> ImageTexture:
	if _glow_tex == null:
		var img := _print_picture().get_image()
		if img.is_compressed():
			img.decompress()
		img.clear_mipmaps()
		for y in img.get_height():
			for x in img.get_width():
				var a := img.get_pixel(x, y).a
				img.set_pixel(x, y, Color(a, a, a, a))
		_glow_tex = ImageTexture.create_from_image(img)
	return _glow_tex



## A patch of grass with the color gone out of it, and in it the marks of two hooves.
static func _print_picture() -> ImageTexture:
	if _print_tex != null:
		return _print_tex
	var n := 96
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 5
	noise.frequency = 0.055
	for y in n:
		for x in n:
			var p := Vector2(x, y) / float(n) * 2.0 - Vector2.ONE
			var edge := p.length() + noise.get_noise_2d(x, y) * 0.35
			var a := (1.0 - smoothstep(0.35, 0.95, edge)) * 0.95
			var v := 0.52 + noise.get_noise_2d(x * 1.5, y * 1.5) * 0.05
			for c: Vector2 in [Vector2(-0.2, -0.28), Vector2(0.2, 0.26)]:
				var q := (p - c) / Vector2(0.17, 0.2)
				# A hoof: a round print, open at the heel.
				var hoof := 1.0 - smoothstep(0.86, 1.06, q.length())
				var heel := smoothstep(0.35, 0.6, q.length()) if q.y < 0.3 else 0.35
				v = lerpf(v, 0.3, hoof * heel)
				a = maxf(a, hoof * heel * 0.9)
			img.set_pixel(x, y, Color(v, v, v * 1.03, a))
	img.generate_mipmaps()
	_print_tex = ImageTexture.create_from_image(img)
	return _print_tex


func _print_decal(size: float, i: int) -> Decal:
	var d := Decal.new()
	d.texture_albedo = _print_picture()
	d.size = Vector3(size, 2.4, size * 1.15) * (1.0 + 0.12 * sin(i * 2.4))
	d.albedo_mix = 1.0
	d.normal_fade = 0.5
	d.cull_mask = 1
	d.distance_fade_enabled = true
	d.distance_fade_begin = 34.0
	d.distance_fade_length = 8.0
	return d


func _place(i: int) -> Vector3:
	# An arc open toward the trail, so the row faces you as you come.
	var from := (TRAIL[-1] - HOLLOW).normalized()
	var a := lerpf(-1.05, 1.05, i / float(ROW.size() - 1))
	var d := (-from).rotated(a)
	return _at(HOLLOW + d * ROW_R)


func _lay_row() -> void:
	var gap: int = -1 if fed_today() or whole() else int(want()[0])
	for i in ROW.size():
		row.append(_thing(i, i == gap))


func _thing(i: int, gray: bool) -> Node3D:
	var spec: Array = ROW[i]
	var t := GameProps.make(spec[0])
	add_child(t)
	t.scale = Vector3.ONE * float(spec[2])
	var lift := 0.02
	match spec[0]:
		&"apple":
			lift = 0.2
		&"gem_long", &"gem_heart":
			lift = 0.3
			t.rotation.y = atan2(HOLLOW.x - TRAIL[-1].x, HOLLOW.y - TRAIL[-1].y)
		&"flower":
			lift = 0.88
			t.rotation.y = atan2(TRAIL[-1].x - HOLLOW.x, TRAIL[-1].y - HOLLOW.y)
		&"carrot":
			t.rotation = Vector3(PI * 0.5, i, 0)
			lift = 0.1
	t.global_position = _place(i) + Vector3(0, lift, 0)
	if (spec[1] as Color).a > 0.0:
		GameProps.tint(t, spec[1], 0.15)
	if gray:
		_gray(t, -1000.0)
		if spec[0] == &"daffodil":
			t.rotation.x = 1.1
	return t


static func _gray(n: Node, above: float) -> void:
	for m: Node in n.find_children("*", "GeometryInstance3D", true, false):
		if m.has_meta(Worn.OWN_PAINT):
			continue
		(m as GeometryInstance3D).set_instance_shader_parameter(&"color_to", above)


# --- her ----------------------------------------------------------------------------------

## Her body put together by a worker as you come near: 60 ms and more on the spot.
func _at_hand() -> bool:
	return PonyVisuals.at_hand(PonyInstance.resolve_data(&"stock_shy"), DonorTable.model_path(StringName(LOOK["donor"])))


func _spawn(at: Vector2) -> void:
	if her != null and is_instance_valid(her):
		her.queue_free()
	var p: Node3D = PonyScene.instantiate()
	p.name = "Her"
	p.set_meta(&"display_only", true)
	p.collision_layer = 0
	p.collision_mask = LayersScript.PONY_WALKABLE
	var det := p.get_node_or_null("DetectionArea") as Area3D
	if det != null:
		det.collision_layer = 0
		det.collision_mask = 0
	p.position = _at(at) + Vector3(0, 0.15, 0)
	var inst := PonyInstance.new()
	inst.data_id = &"stock_shy"
	inst.stock = LOOK.duplicate(true)
	add_child(p)
	p.call("adopt", inst)
	p.set(&"scene_hold", true)
	her = p
	# The same tag as the one put on yours, a year in the weather.
	_tag = Worn.put_on(p)
	_color = COLOR_H if whole() else -100.0
	_paint()
	# Her body is put together over a few frames.
	for i in 12:
		get_tree().create_timer(0.08 * i, false).timeout.connect(_paint)


## Color up her to `_color` metres over her hooves.
func _paint() -> void:
	if her != null and is_instance_valid(her):
		_gray(her, her.global_position.y + _color)
		# No mark on her while she is gray: it comes in as the color passes it.
		for d: Decal in her.find_children("*", "Decal", true, false):
			d.modulate.a = smoothstep(0.75, 1.3, _color)


func _set_color(h: float) -> void:
	_color = h
	_paint()


func _face(p: Vector3) -> void:
	var d := p - her.global_position
	d.y = 0.0
	if d.length() > 0.1:
		her.call("face", d)


func _process(delta: float) -> void:
	if not _steps.is_empty():
		_hold -= 1
		if _hold < 0:
			_steps.pop_front().call()
		return
	if _busy or player == null or _day < FIRST_DAY or not is_instance_valid(player):
		return
	_think -= delta
	if _think > 0.0:
		return
	_think = 0.2
	var far := player.global_position.distance_to(hollow())
	if whole():
		_whole_day(far)
		return
	if fed_today() and not has_jar():
		return
	_tell(far)
	match state:
		AWAY:
			if far < NEAR * 2.0 and _at_hand() and far < NEAR and _free():
				_meet()
		WATCHING:
			if far > NEAR * 2.2:
				_leave()
				state = AWAY
			elif her != null and player.global_position.distance_to(her.global_position) < TOO_NEAR:
				# Too close: off to the other side of the trees, and she watches from there.
				her.call("dash_to", _at(DEEP[_hide]), 7.0)
				_hide = 1 - _hide
				_think = 1.4
			elif her != null and not bool(her.call("is_dashing")):
				_face(player.global_position if _still < 2.0 else hollow())
				_still = fmod(_still + 0.2, 5.0)


## BY HER ROW WITH NOTHING FOR IT: what is missing, said once each time you come. The card says it only when the day has no story of
## its own, and on most days one has: you stood there with no button and no word (Q38, played 2027-01-02).
var _told := false


func _tell(far: float) -> void:
	if far > NEAR:
		_told = false
	elif not _told and state == WATCHING and far <= GIVE_RADIUS + ROW_R and card() != "" and _free():
		_told = true
		if offer(player.global_position, ranch.call("_current_inventory")) == "":
			ranch.call("_toast", card())


func _free() -> bool:
	if ranch.has_method("at_a_game") and bool(ranch.call("at_a_game")):
		return false
	if ranch.has_method("_no_other_menu_open") and not bool(ranch.call("_no_other_menu_open")):
		return false
	return not Cinematic.shared(get_tree()).playing and player.is_on_floor()


func _leave() -> void:
	if her != null and is_instance_valid(her):
		her.queue_free()
	her = null


## You come on the place. The first time, the camera shows you what you are looking at.
func _meet() -> void:
	_spawn(LOOKOUT if bool(_story().call("has_flag", "gray_seen")) else HOLLOW + (LOOKOUT - HOLLOW) * 0.72)
	state = WATCHING
	_hide = 0
	if bool(_story().call("has_flag", "gray_seen")):
		_face(player.global_position)
		return
	_busy = true
	await get_tree().create_timer(0.7, false).timeout
	var h := hollow()
	var back := _at(TRAIL[-1])
	var way := (h - back).normalized()
	var side := way.cross(Vector3.UP)
	var gap := _place(int(want()[0]))
	var wide := back - way * 3.0 + side * 1.4 + Vector3(0, 1.9, 0)
	var low := gap - way * 2.6 + side * 1.2 + Vector3(0, 0.95, 0)
	_face(gap)
	_dip(true)
	var hidden := StageActor.clear_view(ranch, [wide, low], h + Vector3(0, 0.8, 0), [player, self])
	await Cinematic.shared(get_tree()).play([
		{"from": wide, "to": wide + way * 1.3, "look": h + Vector3(0, 0.7, 0), "time": 3.4, "fov": 46.0},
		# The gray one in the row, and her past it; she looks up, and sees you.
		{"from": low, "to": low + side * 0.3, "look": gap + Vector3(0, 0.35, 0), "look_to": her.global_position + Vector3(0, 1.1, 0),
			"time": 3.6, "fov": 40.0, "call": func() -> void:
				get_tree().create_timer(1.7, false).timeout.connect(func() -> void:
					if her != null:
						_face(player.global_position))},
		{"from": wide + way * 1.3, "to": wide + way * 1.3, "look": h + Vector3(0, 0.8, 0), "look_to": _at(LOOKOUT) + Vector3(0, 0.8, 0),
			"time": 2.6, "fov": 46.0, "call": func() -> void:
				if her != null:
					her.call("dash_to", _at(LOOKOUT), 7.0)},
	], {"freeze": [player], "host": ranch})
	_story().call("set_flag", "gray_seen")
	StageActor.restore_set(hidden)
	_dip(false)
	_busy = false


func _dip(on: bool) -> void:
	if ranch.has_method("_music_dip"):
		ranch.call("_music_dip", on)


# --- the gift -----------------------------------------------------------------------------

## What E would leave here, or "" (nothing missing, not close enough, or none in the pantry).
func offer(from: Vector3, inv: Object) -> String:
	if _busy or _day < FIRST_DAY or state != WATCHING:
		return ""
	if has_jar():
		return "the jar" if from.distance_to(hollow()) <= GIVE_RADIUS + ROW_R else ""
	if fed_today() or inv == null:
		return ""
	if from.distance_to(hollow()) > GIVE_RADIUS + ROW_R or int(inv.call("count", want()[1])) <= 0:
		return ""
	return String(want()[2])


func give(inv: Object, pay: Callable) -> bool:
	if has_jar() and offer(player.global_position, inv) != "":
		_restore(pay)
		return true
	if offer(player.global_position, inv) == "" or not bool(inv.call("remove", want()[1], 1)):
		return false
	var i: int = want()[0]
	var n := gifts()
	_story().call("set_var", "gray_gifts", n + 1)
	_story().call("owe", "gray", PAY)
	_story().call("set_var", "gray_day", _day)
	row[i].queue_free()
	row[i] = _thing(i, false)
	var full := row[i].scale
	row[i].scale = full * 0.1
	row[i].create_tween().tween_property(row[i], "scale", full, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_sound(&"scoop_pop", row[i].global_position)
	_thank(i, n, pay)
	return true


func _thank(i: int, n: int, pay: Callable) -> void:
	_busy = true
	state = GIFT
	var gift := _place(i)
	var h := hollow()
	var out := (_at(LOOKOUT) - h)
	out.y = 0.0
	out = out.normalized()
	# She stands over the row on its far side, facing you across it.
	var stand := gift + (gift - h).normalized() * 0.95
	var way := (h - stand)
	way.y = 0.0
	way = way.normalized()
	var side := way.cross(Vector3.UP)
	# You step back from the row, so the shot is hers.
	var you := h + way * 2.4 - side * 1.6
	you.y = float(ground_fn.call(you.x, you.z)) + 0.05
	her.global_position = stand - way * 4.2
	her.global_position.y = float(ground_fn.call(her.global_position.x, her.global_position.z)) + 0.1
	_face(gift)
	var chest := stand + Vector3(0, 1.05, 0)
	var wide := stand + way * 5.2 + side * 2.2 + Vector3(0, 1.5, 0)
	var near := stand + way * 3.9 + side * 1.7 + Vector3(0, 1.3, 0)
	var tag_at := stand + Vector3(0, 0.85, 0) + way * 0.66
	var tag_cam := tag_at + way * 1.3 + side * 0.5 + Vector3(0, 0.12, 0)
	var hidden := StageActor.clear_view(ranch, [wide, near, tag_cam], chest, [player, self])
	var hold := 1.6 + 0.8 * n
	_dip(true)
	var shots := [
		{"from": wide, "to": wide - way * 0.5, "look": chest - way * 1.6, "look_to": chest, "time": 3.6, "fov": 42.0, "call": func() -> void:
			player.global_position = you
			player.velocity = Vector3.ZERO
			her.call("dash_to", stand, 1.5)},
		{"from": near, "to": near - way * 0.3 - side * 0.5, "look": stand + Vector3(0, 0.85, 0), "look_to": chest + Vector3(0, 0.3, 0),
			"time": 3.4 + hold, "fov": 40.0, "call": func() -> void:
				_bloom(hold)
				_says(COMES[n % COMES.size()], 1.5)},
		# From her ears down, and into the card on her chest.
		{"from": near - way * 0.3 - side * 0.5, "to": tag_cam + way * 0.9 + side * 0.3 + Vector3(0, 0.25, 0), "look": chest + Vector3(0, 0.3, 0), "look_to": tag_at + Vector3(0, 0.2, 0),
			"time": 3.0, "fov": 40.0, "call": func() -> void: _drain(2.7)},
		{"from": tag_cam + way * 0.25, "to": tag_cam - side * 0.12, "look": tag_at, "time": 2.4, "fov": 34.0, "call": func() -> void:
			_says(GOES[n % GOES.size()], 0.5)},
	]
	shots.append({"from": wide, "to": wide + Vector3(0, 0.3, 0), "look": chest, "look_to": _at(DEEP[0]) + Vector3(0, 0.8, 0), "time": 2.6, "fov": 44.0,
		"call": func() -> void: her.call("dash_to", _at(DEEP[0]), 2.6)})
	await Cinematic.shared(get_tree()).play(shots, {"freeze": [player], "host": ranch})
	StageActor.restore_set(hidden)
	_dip(false)
	_leave()
	state = GONE
	_busy = false
	if pay.is_valid():
		pay.call(PAY)
	_story().call("owe", "gray", 0)


## THE JAR IS HERS. You set it down in the middle of her row. She comes all the way, puts her
## nose to it, and it empties as her color comes up her, hooves to ears; and this time it stays.
## The tag drops off into the grass by the empty glass. She looks at you.
func _restore(pay: Callable) -> void:
	_busy = true
	state = GIFT
	_story().call("set_flag", "gray_whole")
	_story().call("owe", "gray", PAY * 5)
	var h := hollow()
	var way := (_at(TRAIL[-1]) - h)
	way.y = 0.0
	way = way.normalized()
	var side := way.cross(Vector3.UP)
	var stand := h - way * 1.0
	stand.y = float(ground_fn.call(stand.x, stand.z))
	var you := h + way * 2.6 - side * 1.7
	you.y = float(ground_fn.call(you.x, you.z)) + 0.05
	var jar := LateCartScript.make_jar()
	add_child(jar)
	jar.global_position = h
	_sound(&"chip_clink", h)
	var swirl := jar.get_node("Swirl") as Node3D
	if her == null or not is_instance_valid(her):
		_spawn(LOOKOUT)
	her.global_position = stand - way * 4.0
	her.global_position.y = float(ground_fn.call(her.global_position.x, her.global_position.z)) + 0.1
	_face(h)
	var chest := stand + Vector3(0, 1.05, 0)
	var low := h + way * 2.3 + side * 1.0 + Vector3(0, 0.55, 0)
	var near := stand + way * 3.8 + side * 1.7 + Vector3(0, 1.3, 0)
	var tag_to := h + side * 0.8 + way * 0.1
	tag_to.y = float(ground_fn.call(tag_to.x, tag_to.z)) + 0.04
	var hidden := StageActor.clear_view(ranch, [low, near], chest, [player, self])
	_dip(true)
	await Cinematic.shared(get_tree()).play([
		# Low behind the jar: she comes out of the trees to it.
		{"from": low, "to": low + way * 0.7, "look": h + Vector3(0, 0.45, 0), "look_to": chest + Vector3(0, 0.05, 0), "time": 3.8, "fov": 46.0, "call": func() -> void:
			player.global_position = you
			player.velocity = Vector3.ZERO
			her.call("dash_to", stand, 1.6)},
		# It goes down in the glass as it comes up in her.
		{"from": near, "to": near - way * 0.4 - side * 0.6, "look": stand + Vector3(0, 0.6, 0), "look_to": chest + Vector3(0, 0.3, 0), "time": 5.2, "fov": 40.0, "call": func() -> void:
			_face(h)
			_bloom(1.6)
			swirl.create_tween().tween_property(swirl, "scale", Vector3(1, 0.02, 1), 2.4).set_trans(Tween.TRANS_SINE)
			swirl.create_tween().tween_callback(swirl.hide).set_delay(2.4)
			for l: OmniLight3D in jar.find_children("*", "OmniLight3D", true, false):
				l.create_tween().tween_property(l, "light_energy", 0.0, 2.4)},
		# The tag, off, in the grass by the empty jar.
		{"from": tag_to + way * 1.2 + side * 0.3 + Vector3(0, 0.75, 0), "to": tag_to + way * 1.0 + side * 0.3 + Vector3(0, 0.65, 0), "look": tag_to + Vector3(0, 0.12, 0), "time": 2.6, "fov": 36.0, "call": func() -> void:
			_tag = _tag.call("drop", self, tag_to - Vector3(0, 0.04, 0))
			_tag.create_tween().tween_callback(func() -> void: _sound(&"card_flip", tag_to)).set_delay(0.45)},
		# Her, whole, and she sees you.
		{"from": near - side * 0.6, "to": near - way * 0.5 - side * 0.9, "look": chest + Vector3(0, 0.3, 0), "time": 3.4, "fov": 36.0, "call": func() -> void:
			_set_color(COLOR_H)
			_face(player.global_position)
			_sound(&"bloom_fanfare", stand)
			her.call("play_action", &"hop")},
	], {"freeze": [player], "host": ranch})
	StageActor.restore_set(hidden)
	_dip(false)
	_set_color(COLOR_H)
	jar_changed()
	state = WATCHING
	_greeted = _day
	_busy = false
	if pay.is_valid():
		pay.call(PAY * 5)
	_story().call("owe", "gray", 0)


## From then on she is about, in all her color, and glad of you.
var _greeted := -1


func _whole_day(far: float) -> void:
	if her == null or not is_instance_valid(her):
		if far < NEAR * 2.0 and _at_hand():
			_spawn(HOLLOW + (LOOKOUT - HOLLOW) * 0.4)
			_tag.queue_free()
			state = WATCHING
			_set_color(COLOR_H)
		return
	if _color < COLOR_H:
		_set_color(COLOR_H)
	if far > NEAR * 3.0:
		_leave()
		return
	_face(player.global_position)
	if far < 6.0 and _greeted != _day:
		_greeted = _day
		her.call("play_action", &"hop")
		_sound(&"sparkle", her.global_position)


## Her colors come up her from the grass, with a little light, and stay a moment.
func _bloom(hold: float) -> void:
	her.call("play_action", &"hop") if hold > 2.0 else her.set(&"scene_pose", &"")
	_sound(&"sparkle", her.global_position)
	var tw := create_tween()
	get_tree().create_timer(1.3, false).timeout.connect(func() -> void:
		if her != null and is_instance_valid(her):
			her.call("show_face", &"happy", hold + 2.0))
	tw.tween_method(_set_color, 0.0, COLOR_H, 2.2).set_trans(Tween.TRANS_SINE)
	var c := Color(String(LOOK["coat"]))
	var p := BloomCeremonyScript.sparkles([c, Color(String(LOOK["mane"]))] as Array[Color])
	p.amount = 20
	add_child(p)
	p.global_position = her.global_position + Vector3(0, 0.5, 0)
	p.emitting = true
	get_tree().create_timer(3.5, false).timeout.connect(p.queue_free)


## And away again, from her ears down: in small lights to the card, which shines while it drinks, and clicks shut.
func _drain(secs: float) -> void:
	_set_color(COLOR_H)
	her.call("show_face", &"worried", secs + 6.0)
	create_tween().tween_method(_set_color, COLOR_H, -0.3, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var there := func() -> Vector3:
		var c: Variant = _tag.get("card") if is_instance_valid(_tag) else null
		return (c as Node3D).global_position if is_instance_valid(c) else her.global_position + Vector3(0, 0.85, 0)
	var lamp := OmniLight3D.new()
	lamp.omni_range = 0.75
	lamp.shadow_enabled = false
	lamp.light_energy = 0.0
	lamp.light_color = Color(1.0, 0.8, 0.45)
	add_child(lamp)
	lamp.global_position = there.call() + (player.global_position - her.global_position).normalized() * 0.22
	var up := lamp.create_tween()
	up.tween_property(lamp, "light_energy", 0.8, secs * 0.75)
	up.tween_interval(secs * 0.25 + 0.7)
	up.tween_callback(func() -> void: _sound(&"card_flip", lamp.global_position))
	up.tween_property(lamp, "light_energy", 0.0, 0.12)
	up.tween_callback(lamp.queue_free)
	_sound(&"sparkle", her.global_position)
	var paints := [Color(String(LOOK["mane"])), Color(String(LOOK["coat"])), Color(String(LOOK["mane2"]))]
	for i in 26:
		var m := MeshInstance3D.new()
		m.mesh = _mote()
		m.material_override = _mote_paint(paints[i % 3])
		m.visible = false
		add_child(m)
		var share := i / 26.0
		var high := lerpf(1.75, 0.15, share)
		var a := i * 2.4
		var from := her.global_position + Vector3(cos(a) * 0.42, high, sin(a) * 0.42)
		var tw := m.create_tween()
		tw.tween_interval(share * secs * 0.85)
		tw.tween_callback(m.show)
		tw.tween_method(func(k: float) -> void:
			m.global_position = from.lerp(there.call(), k * k) + Vector3(0, sin(k * PI) * 0.12, 0)
			m.scale = Vector3.ONE * lerpf(1.0, 0.35, k), 0.0, 1.0, 0.75)
		tw.tween_callback(m.queue_free)


static var _mote_mesh: SphereMesh
static func _mote() -> SphereMesh:
	if _mote_mesh == null:
		_mote_mesh = SphereMesh.new()
		_mote_mesh.radius = 0.028
		_mote_mesh.height = 0.056
		_mote_mesh.radial_segments = 8
		_mote_mesh.rings = 4
	return _mote_mesh


static func _mote_paint(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c.lightened(0.25)
	return m


func _says(words: String, after: float) -> void:
	get_tree().create_timer(after, false).timeout.connect(func() -> void:
		if her != null and is_instance_valid(her):
			BarkScript.pop(her, words, 2.6))


func _sound(id: StringName, at: Vector3) -> void:
	var s := get_node_or_null(^"/root/Sound")
	if s != null and s.has_method("play_at"):
		s.call("play_at", id, at)
