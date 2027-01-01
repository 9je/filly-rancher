extends Node3D
## THE JAR (world/gala_story.gd, the first evening, in the royal box). One lock of the Princess's mane has gone
## gray, and she can not reach it. On a cushion is a jar of somepony you sent. Dab it on, and there is a purse and
## a present every evening after; or put it under your lampshade and walk, and there is neither, and by your house
## stands a lamp that is very warm. Nopony says which. Moondancer looks at your hat.
##
## Flags: gala_dab, gala_jar. Var gala_hue: the color it was.

const GameProps := preload("res://world/game_props.gd")
const Bark := preload("res://ui/bark.gd")
const Folk := preload("res://world/gala_folk.gd")
const Shift := preload("res://world/last_shift.gd")
const DABS := 3
## Where the cushion is, from the middle of the box.
const STAND := Vector2(-2.7, 3.4)
## Off the steps with it, and it is yours.
const OUT := 9.6
const WAIT := 14.0

signal over
var story: Node3D
var player: CharacterBody3D
var stand: Node3D
var jar: Node3D
var hue := Color("ff6fb0")
var has := false
var dabs := 0
var _t := 0.0
var _told := 0


func setup(story_: Node3D, player_: CharacterBody3D) -> void:
	name = "Jar"
	story = story_
	player = player_


## The last one you sent; if there has been nopony, somepony else's.
static func whose(sent: Array) -> StringName:
	return StringName(str(sent.back())) if not sent.is_empty() else &""


static func color_of(id: StringName) -> Color:
	if id == &"":
		return Color("ff6fb0")
	return Shift.coat_of(id)


func _at(p: Vector2, up := 0.0) -> Vector3:
	var place: Node3D = story.get("place")
	return place.call("at", p.x, float(place.get("BOX_Z")) + p.y, up)


func lay() -> void:
	clear()
	hue = color_of(whose((story.get("ranch") as Node).call("_delivered_named_ids")))
	stand = GameProps.make(&"ga_cushion")
	add_child(stand)
	stand.global_position = _at(STAND)
	jar = GameProps.make(&"ga_jar")
	add_child(jar)
	jar.scale = Vector3.ONE * 1.5
	jar.global_position = _at(STAND, 1.02)
	jar.rotation.y = 0.35
	GameProps.tint(jar, hue, 0.55)


func jar_at() -> Vector3:
	return _at(STAND, 1.02)


func clear() -> void:
	has = false
	dabs = 0
	_told = 0
	_t = 0.0
	for n: Variant in [stand, jar]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	stand = null
	jar = null


func play() -> void:
	if jar == null:
		lay()
	var bz: float = (story.get("place") as Node3D).get("BOX_Z")
	story.call("_you", 0.6, bz + 5.2, -0.2, bz)
	# The three of them wait on it, and look.
	story.call("_put", story.get("her"), 4.7, bz + 4.3, 0.6, bz + 5.0)
	story.call("_put", story.get("guide"), -4.6, bz + 7.6, 0.0, bz + 2.0)
	(story.get("celestia") as StageActor).express(&"happy", 0.2)
	(story.get("her") as StageActor).express(&"worried", 0.2)
	(story.get("place").get("gate") as StaticBody3D).collision_layer = 0
	story.set("mode", "box")
	story.set("_busy", false)
	_t = 0.0
	await over
	story.set("_busy", true)


func offer(from: Vector3) -> String:
	if jar == null:
		return ""
	if not has:
		return "take the jar" if _flat(from, stand.global_position) < 2.3 else ""
	var c := _flat(from, (story.get("celestia") as Node3D).global_position)
	if c < 3.6:
		return "dab it on"
	if c > 4.6:
		return "put it under your lampshade"
	return ""


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func use(from: Vector3) -> void:
	match offer(from):
		"take the jar":
			has = true
			_t = 0.0
			story.call("snd", "jar", jar.global_position, 0.0)
			(story.get("celestia") as StageActor).face(player.global_position)
			# She has seen what becomes of these. She says nothing; she looks at the hat.
			(story.get("her") as StageActor).face(player.global_position)
		"dab it on":
			_dab()
		"put it under your lampshade":
			_hide()


func _dab() -> void:
	dabs += 1
	_t = 0.0
	var c := story.get("celestia") as StageActor
	var lock: Array = story.call("_lock")
	story.call("snd", "dab", c.global_position, 0.0)
	story.call("your_clip", &"idle")
	story.call("_wear_face", &"oh")
	# The color goes out of the one and into the other.
	GameProps.tint(jar, hue.lerp(Color("e9e6ee"), float(dabs) / DABS), 0.55 * (1.0 - float(dabs) / DABS))
	for i in lock.size():
		if i * DABS < dabs * lock.size():
			(lock[i] as MeshInstance3D).material_override = null
	if dabs < DABS:
		Bark.pop(c, ["A little more.", "She was very bright." if int(story.call("sent")) > 0 else "Such a bright one."][dabs - 1], 2.0)
		return
	has = false
	story.call("set_flag", "gala_dab")
	story.call("snd", "shine", c.global_position, -2.0)
	story.set("_busy", true)
	c.express(&"happy", 0.1)
	(story.get("her") as StageActor).express(&"sad", 0.4)
	await story.call("film", [
		story.call("face_shot", c, 1.4, 2.4, 4.0, func() -> void:
			story.call("say", c, "better", "There. Good as new.")),
		{"time": 3.0, "fov": 34.0, "call": func() -> void:
			# Set down again, empty.
			jar.global_position = jar_at()
			story.call("snd", "jar", jar.global_position, -4.0), "setup": func() -> Dictionary:
				var p := jar_at()
				return {"from": p + Vector3(1.2, 0.6, 1.5), "to": p + Vector3(0.9, 0.5, 1.2), "look": p + Vector3(0, 0.15, 0)}},
	], true)
	over.emit()


func _hide() -> void:
	has = false
	jar.visible = false
	story.call("set_flag", "gala_jar")
	story.call("set_val", "gala_hue", hue.to_html(false))
	story.call("snd", "pop", player.global_position, 0.0)
	shine(true)
	story.set("_busy", true)
	var g: StageActor = (story.get("guards") as Array)[1]
	var guide := story.get("guide") as StageActor
	var bz: float = (story.get("place") as Node3D).get("BOX_Z")
	var here: Vector2 = (story.get("place") as Node3D).call("here")
	var p := player.global_position
	story.call("_you", here.x, here.y, here.x, here.y + 8.0)
	await story.call("film", [
		story.call("_your_face", 0.5, 2.5, 2.8, func() -> void: story.call("_wear_face", &"happy")),
		{"setup": func() -> Dictionary:
			story.call("_put", g, here.x + 1.7, here.y + 2.4, here.x, here.y)
			var f := g.face_point()
			return {"from": p + Vector3(-3.4, 2.1, 3.9), "to": p + Vector3(-3.1, 2.0, 3.7), "look": p.lerp(f, 0.5) + Vector3(0, 0.75, 0)}, "time": 3.4, "fov": 50.0, "call": func() -> void:
				story.call("say", g, "lit", "Is that lamp... on?")},
		story.call("face_shot", guide, 0.5, 2.0, 2.8, func() -> void:
			guide.express(&"deadpan", 0.0)
			story.call("say", guide, "lamp", "It's a lamp.")),
	], true)
	story.call("_put", g, 4.6, bz + 10.0, 4.0, bz + 19.0)
	over.emit()


## Under the lampshade, in her color, until you are home.
var _glow: OmniLight3D
func shine(on: bool) -> void:
	if _glow != null and is_instance_valid(_glow):
		_glow.queue_free()
	_glow = null
	if not on:
		return
	var body: Node3D = story.call("_your_body")
	var shade := Folk.skeleton(body).get_node_or_null(^"Wear_ga_shade") as Node3D if body != null else null
	if shade == null:
		return
	_glow = OmniLight3D.new()
	_glow.light_color = hue
	_glow.light_energy = 0.55
	_glow.omni_range = 2.6
	_glow.shadow_enabled = false
	shade.add_child(_glow)
	_glow.global_position = shade.global_position + Vector3(0, 0.6, 0)
	light_shade(shade, hue, 0.30)


## The cloth of it, lit from behind.
static func light_shade(root: Node3D, c: Color, k: float) -> void:
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i) as ShaderMaterial
			if m == null:
				continue
			m = m.duplicate()
			# Pink cloth over mint is neither: it takes the light's color.
			m.set_shader_parameter(&"albedo", c.lerp(Color.WHITE, 0.25))
			m.set_shader_parameter(&"use_texture", false)
			m.set_shader_parameter(&"emission", c)
			m.set_shader_parameter(&"emission_energy", k)
			mi.set_surface_override_material(i, m)


func run(delta: float) -> void:
	if jar == null:
		return
	_t += delta
	var c := story.get("celestia") as StageActor
	if has:
		var v := player.get_node(^"Visuals") as Node3D
		jar.global_position = v.global_transform * Vector3(0.0, 1.02, 0.10)
		jar.rotation.y = v.global_rotation.y
		var her := story.get("her") as StageActor
		if _told == 0 and _t > 3.0:
			_told = 1
			her.face(player.global_position)
			Bark.pop(her, "That's a big hat.", 2.8)
		if _flat(player.global_position, _at(Vector2.ZERO)) > OUT:
			_hide()
			return
	elif _told == 0 and _t > WAIT:
		_told = 1
		Bark.pop(c, "Or don't. Somepony will.", 3.0)
	elif not has and _flat(player.global_position, _at(Vector2.ZERO)) > OUT + 1.0:
		# You leave it there. Somepony does.
		for m: MeshInstance3D in story.call("_lock"):
			m.material_override = null
		story.call("snd", "dab", c.global_position, 0.0)
		jar.visible = false
		over.emit()
