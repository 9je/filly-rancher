extends CanvasLayer
## WHAT YOU DREAM (owner's plan 2026-12-26: "each day ends with a tease for the next"). While the picture is dark and you are
## asleep, whatever is new tomorrow goes by under the moon, with its sound: a hat with stars on it, a conch, a train. No
## word of it. Princess Luna walks through dreams ("Sleepless in Ponyville", "Do Princesses Dream of Magic Sheep?"), so the
## night of it is hers: indigo, a crescent, four-pointed stars. Any press ends it. A night with nothing new has none.
## ranch.gd _sleep_with_fade: `await dream.show_for([ids])`.

const GameProps := preload("res://world/game_props.gd")

const SECS := 2.9
## story -> [what goes by, how it is turned (degrees), its sound (assets/audio/scenes)]
const OF := {
	&"strays": [&"bunny_ribbon", Vector3(10, 0, 8), "strays/jingle"],
	&"tide_beach": [&"bch_conch", Vector3(0, 40, 12), "beach/surf"],
	&"vanishing_cabinet": [&"wizard_hat", Vector3(8, 0, -10), "cabinet/hum"],
	&"appleloosa": [&"ap_hat", Vector3(14, 24, -6), "apple/whistle"],
	&"want_it": [&"odd_smarty", Vector3(0, 0, -8), "zero/want"],
	&"rainbow_run": [&"rb_goggles", Vector3(10, 0, -8), "rainboom/whoosh"],
	&"deep_everfree": [&"ef_lantern", Vector3(0, 20, 6), "everfree/howl"],
	&"recital": [&"note", Vector3(0, 0, 8), "recital/sniffle"],
	&"ghastly_gorge": [&"gg_egg", Vector3(0, 0, -8), "gorge/rumble"],
	&"see_saw": [&"ab_saw", Vector3(0, 0, -14), "zero/creak"],
	&"crystal_caves": [&"cv_shard_a", Vector3(0, 0, 10), "caves/heart"],
	&"mail_round": [&"mail_sack", Vector3(0, 20, 6), "mail/slap"],
	&"cloudsdale": [&"raincloud", Vector3(0, 0, 0), "cloud/thunder"],
	&"spike_hoard": [&"gem_heart", Vector3(0, 0, 8), "spike/burp"],
	&"las_pegasus": [&"vg_shades", Vector3(8, 0, -10), "vegas/win"],
	&"ursa_night": [&"star", Vector3(0, 0, 10), "ursa/yawn"],
	&"swarm_day": [&"sw_sprite", Vector3(0, 20, 0), "swarm/hic"],
	&"hurricane": [&"lone_feather", Vector3(0, 62, 24), "wind/lift"],
	&"canterlot": [&"ga_tiara", Vector3(12, 0, 0), "gala/bell"],
	&"rainboom_day": [&"rb_feather", Vector3(0, 0, -20), "rainboom/boom_far"],
	&"magic_duel": [&"du_amulet", Vector3(58, 0, -6), "duel/hum"],
	&"dragonshy": [&"dr_scale", Vector3(0, 0, -5), "dragon/growl"],
	&"pinkie_day": [&"balloon", Vector3(0, 0, 6), "pinkies/giggle"],
	&"cider_race": [&"aj_cup", Vector3(0, 0, -8), "cider/hoedown"],
}

var _night: Night
var _views: Array[Dictionary] = []
var _t := 0.0
var _on := false
var _snd: AudioStreamPlayer


## What is one plain color of its own in the props, and is colored where it is used.
const COLORS := {&"note": Color(0.72, 0.5, 0.92), &"gem_heart": Color(0.93, 0.2, 0.36), &"star": Color(1.0, 0.82, 0.3), &"balloon": Color(0.98, 0.52, 0.76),
	&"rb_feather": Color(0.36, 0.72, 0.96), &"lone_feather": Color(0.36, 0.72, 0.96), &"sw_sprite": Color(0.98, 0.62, 0.3)}


static func has(id: StringName) -> bool:
	return OF.has(id)


func _init() -> void:
	name = "Dream"
	# Over the dark (ranch.gd _palace_fade, 90), under nothing else.
	layer = 91
	process_mode = Node.PROCESS_MODE_ALWAYS


## Two go by at most: the new place, and whose story it is.
func show_for(ids: Array) -> void:
	var mine := ids.filter(func(id: Variant) -> bool: return OF.has(StringName(str(id)))).slice(0, 2)
	if mine.is_empty():
		return
	_night = Night.new()
	_night.set_anchors_preset(Control.PRESET_FULL_RECT)
	_night.modulate.a = 0.0
	add_child(_night)
	for i in mine.size():
		_views.append(_view(StringName(str(mine[i])), i, mine.size()))
	_snd = AudioStreamPlayer.new()
	_snd.bus = &"Effects"
	_snd.volume_db = -9.0
	add_child(_snd)
	var path := "res://assets/audio/scenes/%s" % String(OF[StringName(str(mine[0]))][2])
	for ext: String in [".wav", ".ogg"]:
		if ResourceLoader.exists(path + ext):
			_snd.stream = load(path + ext)
	_t = 0.0
	_on = true
	if _snd.stream != null:
		_snd.play()
	while _on and _t < SECS:
		await get_tree().process_frame
	_on = false
	var tw := create_tween().set_parallel()
	tw.tween_property(_night, "modulate:a", 0.0, 0.25)
	tw.tween_property(_snd, "volume_db", -50.0, 0.25)
	for v in _views:
		tw.tween_property(v.pic, "modulate:a", 0.0, 0.2)
	await tw.finished


func _unhandled_input(e: InputEvent) -> void:
	if _on and _t > 0.35 and e.is_pressed() and not e.is_echo() and (e is InputEventKey or e is InputEventMouseButton or e is InputEventJoypadButton):
		_on = false
		get_viewport().set_input_as_handled()


func _view(id: StringName, i: int, of: int) -> Dictionary:
	var sv := SubViewport.new()
	sv.size = Vector2i(512, 512)
	sv.own_world_3d = true
	sv.transparent_bg = true
	sv.msaa_3d = get_viewport().msaa_3d
	add_child(sv)
	var cam := Camera3D.new()
	cam.fov = 30.0
	cam.position = Vector3(0, 0, 4.4)
	cam.current = true
	sv.add_child(cam)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-34, -30, 0)
	sun.light_color = Color(0.86, 0.9, 1.0)
	sv.add_child(sun)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.72, 0.7, 1.0)
	e.ambient_light_energy = 0.5
	env.environment = e
	sv.add_child(env)
	var turn := Node3D.new()
	sv.add_child(turn)
	var what: Array = OF[id]
	var thing := GameProps.make(what[0])
	turn.add_child(thing)
	if COLORS.has(what[0]):
		GameProps.tint(thing, COLORS[what[0]])
	# All of a size, whatever it is, and turning about its own middle.
	var box := AABB()
	var first := true
	for m: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
		var b := thing.global_transform.affine_inverse() * m.global_transform * m.get_aabb()
		box = b if first else box.merge(b)
		first = false
	var big := maxf(box.size.length(), 0.01)
	thing.scale = Vector3.ONE * (1.9 / big)
	thing.position = -box.get_center() * (1.9 / big)
	turn.rotation_degrees = what[1]
	var pic := TextureRect.new()
	pic.texture = sv.get_texture()
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.modulate.a = 0.0
	add_child(pic)
	return {"turn": turn, "yaw": turn.rotation.y, "pic": pic, "i": i, "of": of}


func _process(delta: float) -> void:
	if not _on:
		return
	_t += delta
	var k := clampf(_t / SECS, 0.0, 1.0)
	var see := smoothstep(0.0, 0.5, _t) * (1.0 - smoothstep(SECS - 0.45, SECS, _t))
	_night.modulate.a = see
	_night.t = _t
	_night.queue_redraw()
	var scr := _night.size
	for v in _views:
		var pic: TextureRect = v.pic
		var tall := scr.y * (0.52 if int(v.of) == 1 else 0.4)
		pic.size = Vector2.ONE * tall
		var mid := scr.x * (0.5 if int(v.of) == 1 else (0.36 if int(v.i) == 0 else 0.64))
		pic.position = Vector2(mid - tall * 0.5 + (k - 0.5) * scr.x * 0.1,
			scr.y * (0.56 - 0.08 * k) - tall * 0.5 + sin(_t * 1.6 + float(v.i) * 2.0) * scr.y * 0.012)
		pic.modulate.a = see
		(v.turn as Node3D).rotation.y = float(v.yaw) + (k - 0.5) * 1.3


## Her night: indigo, lighter toward the middle; the crescent; stars that twinkle in turn.
class Night extends Control:
	var t := 0.0
	var _stars: Array[Vector3] = []

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		# (Scattered by the golden ratio: no generator lives under ui/, test_menu_sound.gd.)
		for i in 34:
			_stars.append(Vector3(fposmod(i * 0.618034, 1.0), fposmod(i * 0.754878 + 0.13, 1.0) * 0.95, 0.35 + 0.65 * fposmod(i * 0.569840 + 0.4, 1.0)))

	func _draw() -> void:
		var c := size * Vector2(0.5, 0.5)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.075, 0.07, 0.2))
		for i in 7:
			draw_circle(c, size.y * (0.78 - 0.09 * i), Color(0.2, 0.22, 0.52, 0.09))
		var r := size.y * 0.075
		var m := size * Vector2(0.5, 0.17)
		_crescent(m, r, Color(0.93, 0.95, 1.0))
		for s in _stars:
			var p := Vector2(s.x * size.x, s.y * size.y)
			if p.distance_to(m) < r * 1.8:
				continue
			_star(p, size.y * 0.011 * s.z * (0.75 + 0.35 * sin(t * 3.0 + s.x * 40.0)), Color(0.8, 0.86, 1.0, 0.45 + 0.5 * s.z))

	func _crescent(m: Vector2, r: float, col: Color) -> void:
		var pts := PackedVector2Array()
		for i in 25:
			var a := lerpf(-PI * 0.62, PI * 0.62, i / 24.0) + PI
			pts.append(m + Vector2(cos(a), sin(a)) * r)
		var tips := [pts[24], pts[0]]
		var mid: Vector2 = (tips[0] + tips[1]) * 0.5 + Vector2(-r * 0.52, 0)
		for i in range(1, 24):
			# (The inner edge: one bend from tip to tip.)
			var k := i / 24.0
			var a: Vector2 = (tips[0] as Vector2).lerp(mid + Vector2(-r * 0.3, 0), k)
			var b: Vector2 = (mid + Vector2(-r * 0.3, 0)).lerp(tips[1], k)
			pts.append(a.lerp(b, k))
		draw_colored_polygon(pts, col)

	func _star(p: Vector2, r: float, col: Color) -> void:
		var pts := PackedVector2Array()
		for i in 8:
			var a := i * PI / 4.0
			pts.append(p + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.3))
		draw_colored_polygon(pts, col)
