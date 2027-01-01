extends Node3D
## THE GREAT AND POWERFUL TRIXIE'S VANISHING CABINET (N62 "MORE GAMEPLAY, MORE STORY";
## docs/STORY_SPINE.md). A story you act in, from Day 3, on the open grass between your ranch
## and town. Rockets over the field bring you there.
##
## DAY 3  Trixie has a new trick, bought cheap: a cabinet. You put the things in (E): an apple, a
##        daffodil, and then the little bluebird that was singing on the stool. What vanishes is
##        the color. The crowd loves it. It pays.
## DUSK   Trixie vanishes TRIXIE. The doors shut, the latch drops by itself, a big jar on the side
##        starts to fill, and she would like to come out now. Gallop into the cabinet (your run is
##        the button) till it breaks. Its purple planks come off, and under them it is a plain
##        gray crate with the sunny card on it, the one Sunny Acres ties on every pony it places.
##        Too slow: she steps out with her hat and cape gone gray, takes a bow, and does it again
##        tomorrow. So it can never be lost for good.
## AFTER  The cabinet lies broken where it fell, for the rest of the game, in a splash of every
##        color it took, with flowers in it. Gallop through and your hooves print rainbows. The
##        bluebird sings on the stage, and at dusk Trixie does fireworks: her own magic, that works.
## If you have sent Trixie to Sunny Acres, the stage stands empty, her hat gray on its boards, and
## the big jar is half full of blue. The cabinet still breaks.
## Nopony says what the cabinet is.
##
## State is in the story: cab_items (0..3), cab_day, cab_gray (times it took her color), cab_fail
## (day), flags cab_intro and cab_broken. Everything here is laid out again from those.

const GameProps := preload("res://world/game_props.gd")
const HornGlow := preload("res://systems/horn_glow.gd")
const GroundCue := preload("res://world/ground_cue.gd")
const PicturesScript := preload("res://systems/pictures.gd")
const Critters := preload("res://encounters/critters.gd")
const BarkScript := preload("res://ui/bark.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const Visuals := preload("res://actors/pony/pony_visuals.gd")
const RaceCrowd := preload("res://world/race_crowd.gd")
const CanonSpots := preload("res://encounters/canon_spots.gd")
const WorldStateScript := preload("res://systems/world_state.gd")

const TRIXIE := &"trixie"
## Level, empty ground just east of the farmhouse (scenes/test/open_ground.gd). The
## stage faces +z, the way you come.
const SITE := Vector2(-60.6, -32.5)
const STAGE_SIZE := 1.2
const STAGE_TOP := 0.54
const CAB := Vector2(4.3, 0.7)
const CAB_YAW := -0.5
const STOOL := Vector2(2.35, 2.0)
const CROWD: Array[Vector2] = [Vector2(-2.7, 4.5), Vector2(-1.2, 5.1), Vector2(0.3, 4.6), Vector2(-2.0, 6.3), Vector2(-0.4, 6.6)]
## At the evening show they leave the middle free. From the front all you saw was a hat going up and down over a row of
## manes (playtest 2026-12-24 P102: "doesn't have a torso or legs").
const SHOW_CROWD: Array[Vector2] = [Vector2(-2.9, 4.3), Vector2(-1.9, 5.5), Vector2(2.4, 5.6), Vector2(-3.3, 6.4), Vector2(3.0, 7.0)]
const SPLASH := Vector2(3.5, 2.7)
const SPLASH_R := 2.3

const FIRST_DAY := 2
## Met or not, her show is on from here.
const ANYHOW_DAY := 3
const CAST_FROM := 65.0
const CAST_TILL := 85.0
const SEE_FROM := 13.0
const USE_RADIUS := 2.7
const ROCKET_EVERY := 10.0
const TIP := 10
const SAVED := 80

const RED := Color(0.95, 0.2, 0.24)
const YELLOW := Color(1.0, 0.82, 0.2)
const BLUE := Color(0.28, 0.6, 1.0)
const HERS := Color(0.36, 0.66, 1.0)
const GRAY := Color(0.62, 0.62, 0.64)
## Hers (systems/horn_glow.gd).
const MAGIC := Color("f28fcb")
const ITEMS: Array = [[&"apple", "the apple", RED], [&"daffodil", "the daffodil", YELLOW], [&"bird", "the bluebird", BLUE]]

const HITS := 6
## Six charges back to back take about 9 s and end with the jar two thirds full; it runs over at 24.
const START_LEVEL := 0.4
const FILL_SECONDS := 40.0
const RAM_SPEED := 3.4
const RAM_REACH := 0.85

enum { CLOSED, READY, ASK, BUSY, REST, RAM, SHOW }

var ranch: Node3D
var player: CharacterBody3D
## The valley's ground (RnlWorld.height_at).
var ground_fn: Callable
## Pays `n` bits, with the toast (ranch.gd).
var pay := Callable()
var state := CLOSED
var her: StageActor
var crowd: Array[Node3D] = []
var hits := 0
## How full the big jar is, 0 to 1.
var level := 0.0

var _day := -1
var _phase := -1
var _laid := ""
var _set: Node3D
var _lights: Array[OmniLight3D] = []
var _cab: Node3D
var _cab_home := Transform3D.IDENTITY
var _doors: Array[Node3D] = []
var _latch: Node3D
var _boards: Array[Node3D] = []
var _jars: Array[Node3D] = []
var _big: Node3D
var _given: Array[Node3D] = []
var _next: Node3D
var _hat: Node3D
var _splash: Decal
var _ring: Decal
var _hum: AudioStreamPlayer3D
var _cast_queue: Array = []
var _cast_wait := 0.0
var _rocket_t := 3.0
var _show_t := 2.0
var _cool := 0.0
var _speeds: Array[Vector3] = []
var _paint := 0.0
var _hue := 0.0
var _hoof_prints: Array[Decal] = []
var _doubles: Array = []
var _bark_t := 0.0
var _said := 0
var _rock: Tween
var _alone := false


func setup(ranch_: Node3D, player_: CharacterBody3D, ground_: Callable) -> void:
	name = "VanishingCabinet"
	ranch = ranch_
	player = player_
	ground_fn = ground_
	if player != null and player.has_signal(&"hoofstep"):
		player.connect(&"hoofstep", _on_hoofstep)


# --- the story ------------------------------------------------------------------------------

func _story() -> Object:
	var gs: Object = ranch.get("_game_state")
	return gs.get("story") if gs != null else null


func _var(id: String, d: int) -> int:
	return int(_story().call("get_var", id, d))


func _flag(id: String) -> bool:
	return _story() != null and bool(_story().call("has_flag", id))


func items() -> int:
	return clampi(_var("cab_items", 0), 0, ITEMS.size())


func broken() -> bool:
	return _flag("cab_broken")


## You have sent Trixie to Sunny Acres.
func sent_off() -> bool:
	if not ranch.has_method("_delivered_named_ids"):
		return false
	for id: Variant in ranch.call("_delivered_named_ids"):
		if StringName(str(id)) == TRIXIE:
			return true
	return false


## She vanishes herself: the evening of the day the things went in (or the next day, if you were
## not there for it), and once a day.
func finale_due() -> bool:
	if broken() or items() == 0 or _day == _var("cab_fail", -1):
		return false
	return _day > _var("cab_day", -1) or _phase == WorldStateScript.Phase.DUSK


## There is a thing on the stool today.
func _more() -> bool:
	return not broken() and not finale_due() and items() < ITEMS.size() and _day != _var("cab_fail", -1)


func _met() -> bool:
	return _flag(CanonSpots.flag(TRIXIE)) or _day >= ANYHOW_DAY


## Is her show on at this hour?
func _open() -> bool:
	if _day < FIRST_DAY or sent_off() or not _met():
		return false
	if broken():
		return _phase == WorldStateScript.Phase.DUSK
	return _phase == WorldStateScript.Phase.DAY or _phase == WorldStateScript.Phase.DUSK


func _free() -> bool:
	if player == null or Cinematic.is_playing() or not player.is_on_floor():
		return false
	if ranch.has_method("_free_for_the_end") and not bool(ranch.call("_free_for_the_end")):
		return false
	return true


## The clock's word, a few times a second: the phase and the day (0-based).
func tick(phase: int, day: int) -> void:
	_phase = phase
	_day = day
	if _story() == null or player == null or state == BUSY or state == RAM:
		return
	if day < FIRST_DAY:
		if _set != null:
			_strike()
		return
	_alone = sent_off()
	var want := "%d %s %d %s" % [items(), broken(), _var("cab_gray", 0), _alone]
	if want != _laid or _set == null:
		_lay()
		_laid = want
	var far := _flat(player.global_position, stage_at())
	if _open() and far < CAST_FROM:
		if state == CLOSED:
			_call_cast()
	elif state != CLOSED and (far > CAST_TILL or not _open() and far > 34.0):
		_send_cast_home()
	if state == READY and _open() and _cast_queue.is_empty() and _free():
		if broken():
			state = SHOW
		elif _day == _var("cab_fail", -1) or items() >= ITEMS.size() and not finale_due():
			state = REST
		elif finale_due():
			if far < SEE_FROM:
				_finale()
		elif not _flag("cab_intro"):
			if far < SEE_FROM:
				_intro()
		else:
			_ask()
	elif (state == REST or state == ASK) and finale_due():
		# Evening: whatever was still on the stool has had its chance.
		if _next != null:
			_next.queue_free()
			_next = null
		state = READY
	elif state == CLOSED and _alone and not broken() and _cab != null:
		# Nopony is coming. It still hums, and it still breaks.
		if _hum == null:
			_hum_on(0.0)
	_double(state != CLOSED and far < 48.0)
	for l in _lights:
		l.visible = phase == WorldStateScript.Phase.DUSK or phase == WorldStateScript.Phase.NIGHT


# --- places ---------------------------------------------------------------------------------

func _p(at: Vector2, up := 0.0) -> Vector3:
	var x := SITE.x + at.x
	var z := SITE.y + at.y
	return Vector3(x, float(ground_fn.call(x, z)) + up, z)


func stage_at() -> Vector3:
	return _p(Vector2.ZERO)


func cabinet_at() -> Vector3:
	return _cab.global_position if _cab != null else _p(CAB)


## Out of the cabinet's doors, flat.
func _front() -> Vector3:
	return Vector3(sin(CAB_YAW), 0, cos(CAB_YAW))


func _right() -> Vector3:
	return Vector3(cos(CAB_YAW), 0, -sin(CAB_YAW))


func _mark() -> Vector3:
	return stage_at() + Vector3(0.35, STAGE_TOP, -0.1)


## Where the k-th thing she has done stands, along the front of the stage.
func _lip(k: int) -> Vector3:
	return stage_at() + Vector3(-1.15 + k * 0.5, STAGE_TOP + 0.02, 0.8)


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# --- the set --------------------------------------------------------------------------------

func _strike() -> void:
	_send_cast_home()
	_hum_off()
	if _set != null:
		_set.queue_free()
	_set = null
	_cab = null
	_laid = ""
	_doors.clear()
	_boards.clear()
	_jars.clear()
	_given.clear()
	_next = null
	_big = null
	_hat = null
	_splash = null
	_ring = null


func _put(id: StringName, at: Vector3, size := 1.0, yaw := 0.0) -> Node3D:
	var n := GameProps.make(id)
	_set.add_child(n)
	n.global_position = at
	n.rotation.y = yaw
	n.scale = Vector3.ONE * size
	return n


func _solid(at: Vector3, size: Vector3, yaw := 0.0) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = LayersScript.PROPS
	b.collision_mask = 0
	var s := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	s.shape = box
	b.add_child(s)
	_set.add_child(b)
	b.global_position = at + Vector3(0, size.y * 0.5, 0)
	b.rotation.y = yaw


## Everything that stands here, as the story has it now.
func _lay() -> void:
	var cast := her != null
	if _set != null:
		_set.queue_free()
	_hum_off()
	_doors.clear()
	_boards.clear()
	_jars.clear()
	_given.clear()
	_next = null
	_big = null
	_hat = null
	_splash = null
	_ring = null
	_lights.clear()
	_set = Node3D.new()
	_set.name = "Set"
	add_child(_set)
	_put(&"show_stage", stage_at(), STAGE_SIZE)
	_solid(stage_at(), Vector3(3.1, STAGE_TOP, 2.15))
	_put(&"show_easel", _p(Vector2(-2.7, 1.5)), 1.25, 0.35)
	for s: Vector2 in [Vector2(-1.9, -0.9), Vector2(1.9, -0.9)]:
		var l := _put(&"lamp_post", _p(s), 0.78)
		var o := OmniLight3D.new()
		o.light_color = Color(1.0, 0.85, 0.55)
		o.light_energy = 1.1
		o.omni_range = 7.0
		o.shadow_enabled = false
		o.position.y = 3.3
		l.add_child(o)
		_lights.append(o)
	_cab = _put(&"magic_cabinet", _p(CAB), 1.0, CAB_YAW)
	_cab_home = _cab.global_transform
	_doors = [_cab.get_node("DoorL") as Node3D, _cab.get_node("DoorR") as Node3D]
	_latch = _cab.get_node("Latch") as Node3D
	# It is screwed to the left door.
	_latch.reparent(_doors[0])
	for i in 8:
		_boards.append(_cab.get_node("Board%d" % i) as Node3D)
	for i in items():
		_given.append(_thing(i, _lip(i), not broken()))
	if broken():
		_wreck()
		return
	_solid(_p(CAB), Vector3(1.75, 2.4, 1.4), CAB_YAW)
	_doors_to(1.75 if not _alone else 0.0)
	if _alone:
		_hat = _put(&"wizard_hat", stage_at() + Vector3(0.1, STAGE_TOP, 0.1), 0.75, 0.6)
		drain(_hat, true)
		_big_jar(0.5)
		_latch.rotation.z = 0.0
		return
	for i in ITEMS.size():
		var j := _put(&"color_jar", _cab.to_global(Vector3(1.03, 0.53, -0.36 + i * 0.36)), 1.0, CAB_YAW + 1.0)
		_jars.append(j)
		_fill(j, 1.0 if i < items() else 0.0, ITEMS[i][2])
	_latch.rotation.z = 1.35
	if cast and _more():
		_set_out(items())


## The i-th thing: in its color, or without it.
func _thing(i: int, at: Vector3, gray: bool) -> Node3D:
	if ITEMS[i][0] == &"bird":
		var b := Critters.bird(GRAY if gray else BLUE)
		_set.add_child(b)
		b.global_position = at
		b.scale = Vector3.ONE * 1.8
		b.rotation.y = PI
		if gray:
			# It sits. It does not look about.
			var life := b.get_node_or_null(^"Life")
			if life != null:
				life.queue_free()
			var head := b.find_child("Head", true, false) as Node3D
			if head != null:
				head.rotation.x = -0.35
		return b
	var up := 0.62 if ITEMS[i][0] == &"daffodil" else 0.17
	var n := _put(ITEMS[i][0], at + Vector3(0, up, 0), 1.0)
	if ITEMS[i][0] == &"apple":
		GameProps.tint(n, GRAY if gray else RED)
	if gray:
		drain(n, true)
	return n


static var _gray_palette: ImageTexture


## The color out of a modelled prop (its palette picture in grays), or back in.
static func drain(n: Node3D, on: bool) -> void:
	if n == null or not ToonStyler.shading_enabled:
		return
	if _gray_palette == null:
		var img := (load(GameProps.DIR + "palette.png") as Texture2D).get_image()
		if img.is_compressed():
			img.decompress()
		img.clear_mipmaps()
		img.convert(Image.FORMAT_RGB8)
		for y in img.get_height():
			for x in img.get_width():
				var v := lerpf(0.3, 0.8, img.get_pixel(x, y).get_luminance() ** 0.7)
				img.set_pixel(x, y, Color(v, v, v * 1.02))
		_gray_palette = ImageTexture.create_from_image(img)
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			if src == null or src.resource_name != "m_pal":
				continue
			if not on:
				mi.set_surface_override_material(i, GameProps.palette())
				continue
			var d := (preload("res://systems/same_paint.gd")).of(GameProps.palette())
			d.set_shader_parameter(&"albedo_texture", _gray_palette)
			mi.set_surface_override_material(i, d)


## Her hat and cape, gray.
func _gray_her(on: bool) -> void:
	if her == null:
		return
	var hat := her.body.find_child("Kit_wizard_hat", true, false) as Node3D
	drain(hat, on)
	for mi: MeshInstance3D in her.body.find_children("Cape*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			if not on:
				if mi.has_meta(&"was%d" % i):
					mi.set_surface_override_material(i, mi.get_meta(&"was%d" % i))
				continue
			var m := mi.get_active_material(i) as ShaderMaterial
			if m == null or mi.has_meta(&"was%d" % i) and mi.get_surface_override_material(i) != mi.get_meta(&"was%d" % i):
				continue
			mi.set_meta(&"was%d" % i, m)
			var d := (preload("res://systems/same_paint.gd")).of(m)
			d.set_shader_parameter(&"use_texture", false)
			d.set_shader_parameter(&"use_blend", false)
			d.set_shader_parameter(&"albedo", Color(0.56, 0.56, 0.58))
			mi.set_surface_override_material(i, d)


func _fill(j: Node3D, k: float, c: Color) -> void:
	var s := j.get_node("Swirl") as Node3D
	s.visible = k > 0.02
	s.scale = Vector3(1, maxf(k, 0.02), 1)
	GameProps.tint(j, c, 0.35 + 0.35 * k)


func _big_jar(k: float) -> void:
	if _big == null:
		_big = _put(&"color_jar", _cab.to_global(Vector3(1.08, 0.53, 0.0)), 2.15, CAB_YAW + 1.0)
		var l := OmniLight3D.new()
		l.name = "Glow"
		l.light_color = HERS
		l.omni_range = 2.2
		l.shadow_enabled = false
		l.position = Vector3(0.1, 0.12, 0.15)
		_big.add_child(l)
	_fill(_big, k, HERS)
	(_big.get_node("Glow") as OmniLight3D).light_energy = 1.2 * k


## Both doors to `a` radians open.
func _doors_to(a: float, secs := 0.0) -> void:
	if _doors.is_empty():
		return
	if secs <= 0.0:
		_doors[0].rotation.y = -a
		_doors[1].rotation.y = a
		return
	var tw := _cab.create_tween().set_parallel()
	tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT if a > 0.1 else Tween.EASE_IN)
	tw.tween_property(_doors[0], "rotation:y", -a, secs)
	tw.tween_property(_doors[1], "rotation:y", a, secs)


## The next thing, on its stool by the cabinet.
func _set_out(i: int) -> void:
	if _next != null:
		return
	_put(&"stool", _p(STOOL), 1.15)
	_next = _thing(i, _p(STOOL, 0.72 * 1.15), false)
	if state != CLOSED:
		_pop_in(_next)


func _pop_in(n: Node3D) -> void:
	var s := n.scale
	n.scale = s * 0.05
	n.create_tween().tween_property(n, "scale", s, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_twinkle(n.global_position, 8, 0.7, MAGIC)


## How it lies for the rest of the game.
func _wreck() -> void:
	_solid(_p(CAB), Vector3(1.75, 2.2, 1.4), CAB_YAW)
	_cab.global_position = _cab_home.origin - Vector3(0, 0.1, 0)
	_cab.global_basis = _cab_home.basis * Basis.from_euler(Vector3(deg_to_rad(-4.0), 0, deg_to_rad(5.0)))
	(_cab.get_node("Star") as Node3D).rotation.z = 0.7
	_latch.rotation.z = 1.9
	# The doors flat on the grass, the planks where they fell.
	var lies: Array = [[_doors[0], Vector3(-1.5, 0.06, 2.3), Vector3(-PI * 0.5, 0.5, 0)],
		[_doors[1], Vector3(1.7, 0.06, 2.0), Vector3(-PI * 0.5, -0.4, 0)]]
	for i in _boards.size():
		var side := i < 4
		var k := i % 4
		var at := Vector3(-1.75 - 0.35 * k, 0.05 + 0.03 * k, -0.5 + 0.3 * k) if side else Vector3(-0.9 + 0.55 * k, 0.05 + 0.03 * k, -1.7 - 0.2 * k)
		lies.append([_boards[i], at, Vector3(0, 0.5 + k * 0.8, PI * 0.5) if side else Vector3(PI * 0.5, 0.3 + k * 0.7, 0)])
	for e: Array in lies:
		var n := e[0] as Node3D
		var w: Vector3 = _cab_home * (e[1] as Vector3)
		w.y = float(ground_fn.call(w.x, w.z)) + (e[1] as Vector3).y
		n.global_transform = Transform3D(_cab_home.basis * Basis.from_euler(e[2]), w)
	_splash_down(1.0)
	var kinds: Array[StringName] = [&"daisy", &"flower", &"daffodil", &"flower", &"daisy", &"flower", &"daffodil", &"flower"]
	var tints: Array[Color] = [RED, RED, YELLOW, BLUE, RED, MAGIC, BLUE, Color(1.0, 0.55, 0.75)]
	for i in kinds.size():
		var a := TAU * i / kinds.size() + 0.3
		var f := _put(kinds[i], _p(SPLASH + Vector2(cos(a), sin(a)) * (SPLASH_R + 0.1 + 0.3 * (i % 3)), 0.52), 0.85, a * 2.0)
		if kinds[i] == &"flower":
			GameProps.tint(f, tints[i], 0.15)
	if _alone:
		_hat = _put(&"wizard_hat", stage_at() + Vector3(0.1, STAGE_TOP, 0.1), 0.75, 0.6)
		drain(_hat, not _flag("cab_alone"))


static var _splash_tex: ImageTexture
static var _splash_glow: ImageTexture


## Every color it took, spilled on the grass: lobes of paint, one running into the next.
static func splash_picture() -> ImageTexture:
	if _splash_tex == null:
		var two := PicturesScript.take("splash", GroundCue._draw_splash)
		_splash_tex = ImageTexture.create_from_image(two[0])
		_splash_glow = ImageTexture.create_from_image(two[1])
	return _splash_tex


func _splash_down(k: float) -> void:
	if _splash == null:
		_splash = GroundCue.make(Color.WHITE, SPLASH_R, 0.22)
		_splash.texture_albedo = splash_picture()
		_splash.texture_emission = _splash_glow
		_set.add_child(_splash)
		_splash.global_position = _p(SPLASH)
	GroundCue.set_radius(_splash, maxf(SPLASH_R * k, 0.05))
	# On the grass, not up the legs and face of whoever stands in it.
	_splash.size.y = 0.36


# --- the cast -------------------------------------------------------------------------------

func _call_cast() -> void:
	state = READY
	_cast_queue = [TRIXIE]
	for i in CROWD.size():
		_cast_queue.append(i)
	_cast_wait = 0.0


func _at_hand(who: Variant) -> bool:
	return StageActor.at_hand(TRIXIE if who is StringName else StringName(PonyLook.from_stock(RaceCrowd.TOWN[int(who)][0]).donor))


func _build_one() -> void:
	var who: Variant = _cast_queue.pop_front()
	if who is StringName:
		her = StageActor.spawn(self, TRIXIE, _mark())
		her.face(_p(Vector2(-0.8, 6.0)))
		her.express(&"smug", 0.0)
		_gray_her(_var("cab_gray", 0) > 0 and not broken())
		if _more():
			_set_out(items())
		return
	var i := int(who)
	var look: PonyLook = PonyLook.from_stock(RaceCrowd.TOWN[i][0])
	var data := load("res://data/ponies/%s.tres" % look.donor) as PonyData
	var body := Visuals.build(data) if data != null else null
	if body == null:
		return
	var n := Node3D.new()
	n.name = "Crowd%d" % i
	n.add_child(body)
	add_child(n)
	preload("res://actors/pony/takes_room.gd").on(n)
	PonyPaint.apply(body, look)
	n.global_position = _p((SHOW_CROWD if broken() else CROWD)[i])
	var d := stage_at() + Vector3(1.6, 0, 0) - n.global_position
	n.rotation.y = atan2(-d.x, -d.z)
	var b := StaticBody3D.new()
	b.collision_layer = LayersScript.PROPS
	b.collision_mask = 0
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.3
	cs.shape = cap
	cs.position.y = 0.65
	b.add_child(cs)
	n.add_child(b)
	crowd.append(n)
	_act(n, &"sit")


func _send_cast_home() -> void:
	state = CLOSED
	_cast_queue.clear()
	if her != null and is_instance_valid(her):
		her.queue_free()
	her = null
	for n in crowd:
		if is_instance_valid(n):
			n.queue_free()
	crowd.clear()
	_hum_off()
	_double(false)
	hits = 0
	level = 0.0
	# The set as it stands with nopony there.
	_laid = ""


static func _act(n: Node3D, clip: StringName) -> void:
	if not is_instance_valid(n) or n.get_child_count() == 0:
		return
	var a := n.get_child(0).get_node_or_null(^"AnimationPlayer") as AnimationPlayer
	if a == null or not a.has_animation(clip):
		return
	a.play(clip, 0.2)
	a.seek(a.current_animation_length * absf(sin(float(hash(n.name)) * 1.7)), true)
	a.speed_scale = 0.9 + 0.2 * absf(sin(float(hash(n.name))))


func _crowd(clip: StringName, secs := 0.0) -> void:
	for n in crowd:
		_act(n, clip)
	if secs > 0.0:
		get_tree().create_timer(secs, false).timeout.connect(func() -> void:
			for n in crowd:
				_act(n, &"sit"))


## They clap the way ponies do.
## She meant it to be a trick. The crowd gets out of the way of whoever is going to do something:
## they were a wall between you and the doors.
func _scatter() -> void:
	for i in crowd.size():
		var n := crowd[i]
		var to := _p(CROWD[i] + Vector2(-3.4, 1.0 - 0.5 * (i % 3)))
		for b in n.find_children("*", "CollisionShape3D", true, false):
			(b as CollisionShape3D).disabled = true
		var d := to - n.global_position
		n.rotation.y = atan2(-d.x, -d.z)
		_act(n, &"gallop")
		var tw := n.create_tween()
		tw.tween_interval(0.08 * i)
		tw.tween_property(n, "global_position", to, 0.75)
		tw.tween_callback(func() -> void:
			var c := cabinet_at() - n.global_position
			n.rotation.y = atan2(-c.x, -c.z)
			_act(n, &"startle")
			for b in n.find_children("*", "CollisionShape3D", true, false):
				(b as CollisionShape3D).disabled = false)
		tw.tween_interval(1.2)
		tw.tween_callback(func() -> void: _act(n, &"idle"))


func _applaud() -> void:
	_crowd(&"hop", 2.3)
	_snd(&"stomps", _p(CROWD[2]), 0.0)


## One of her: while she is on, the one in your pen, on your line or at her spot is away.
func _double(on: bool) -> void:
	if not on:
		for e: Array in _doubles:
			if is_instance_valid(e[0]):
				StageActor.bring_back(e[0])
		_doubles.clear()
		return
	for n: Node in get_tree().get_nodes_in_group(&"pony_body"):
		var p := n as Pony
		if p == null or p.get_data() == null or StringName(p.get_data().id) != TRIXIE or p.is_stock():
			continue
		if _doubles.any(func(e: Array) -> bool: return is_instance_valid(e[0]) and e[0] == p):
			continue
		_doubles.append([p])
		StageActor.put_away(p)


# --- sounds, sparkle ------------------------------------------------------------------------

func _snd(id: StringName, at: Vector3, db := 0.0, reach := 8.0) -> AudioStreamPlayer3D:
	var s := load("res://assets/audio/scenes/cabinet/%s.wav" % id) as AudioStream
	if s == null:
		return null
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.volume_db = db
	p.unit_size = reach
	p.max_distance = 220.0
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)
	p.play()
	return p


func _kit(cue: StringName, db := 0.0) -> void:
	SceneSound.play(self, cue, db)


func _hum_on(db: float) -> void:
	if _hum == null or not is_instance_valid(_hum):
		_hum = _snd(&"hum", cabinet_at() + Vector3(0, 1.2, 0), -40.0, 4.0)
		if _hum == null:
			return
		var w := _hum.stream as AudioStreamWAV
		if w != null:
			w.loop_mode = AudioStreamWAV.LOOP_FORWARD
			w.loop_begin = 0
			w.loop_end = int(w.get_length() * w.mix_rate)
	_hum.create_tween().tween_property(_hum, "volume_db", db, 0.4)


func _hum_off(secs := 0.0) -> void:
	if _hum == null or not is_instance_valid(_hum):
		_hum = null
		return
	var h := _hum
	_hum = null
	if secs <= 0.0:
		h.queue_free()
		return
	var tw := h.create_tween()
	tw.tween_property(h, "volume_db", -50.0, secs)
	tw.tween_callback(h.queue_free)


func _star(at: Vector3, size: float, c: Color, kind := &"star") -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = GroundCue.picture(kind)
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	s.transparent = true
	s.modulate = c
	s.pixel_size = size / float(GroundCue.SIZE)
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(s)
	s.global_position = at
	return s


func _twinkle(at: Vector3, n: int, reach: float, c: Color) -> void:
	for i in n:
		var a := TAU * i / n
		var s := _star(at, 0.32, c.lightened(0.35 if i % 2 else 0.0))
		var to := at + Vector3(cos(a), sin(a) * 0.8 + 0.25, sin(a * 2.0) * 0.4) * reach
		var tw := s.create_tween()
		tw.tween_property(s, "global_position", to, 0.5).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(s, "scale", Vector3.ONE * 0.05, 0.6).set_delay(0.1)
		tw.tween_callback(s.queue_free)


## Up over the field, a tail of sparks behind it, and it opens in her colors. Seen from the ranch
## and from town.
func rocket(from: Vector3, high := 15.0) -> void:
	_snd(&"rocket", from, 4.0, 26.0)
	var top := from + Vector3(randf_range(-2.0, 2.0), high, randf_range(-2.0, 1.0))
	# The further you are, the bigger it is: from across the ranch it has to be seen.
	var big := clampf(_flat(player.global_position, from) / 16.0, 1.3, 3.2)
	var head := _star(from, 1.1 * big, Color(1.0, 0.9, 0.55))
	var tw := head.create_tween()
	tw.tween_property(head, "global_position", top, 0.95).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	for k in 9:
		head.create_tween().tween_callback(func() -> void:
			if not is_instance_valid(head):
				return
			var t := _star(head.global_position, 0.55 * big, Color(1.0, 0.75, 0.35))
			var t2 := t.create_tween()
			t2.tween_property(t, "scale", Vector3.ONE * 0.05, 0.5)
			t2.parallel().tween_property(t, "global_position:y", t.global_position.y - 0.8, 0.5)
			t2.tween_callback(t.queue_free)).set_delay(0.09 * k + 0.05)
	tw.tween_callback(func() -> void:
		var cols: Array[Color] = [MAGIC, Color(1.0, 0.85, 0.35), HERS]
		for ring in 3:
			var n := 14 - ring * 3
			for i in n:
				var a := TAU * i / n + ring * 0.3
				var b := (0.9 - ring * 0.7)
				var way := Vector3(cos(a) * cos(b), sin(b) * 0.8 + 0.1 * sin(a * 3.0), sin(a) * cos(b))
				var s := _star(top, 1.6 * big, cols[ring])
				var r := (5.6 - ring * 1.1) * lerpf(1.0, big, 0.45)
				var st := s.create_tween()
				st.tween_property(s, "global_position", top + way * r, 0.8).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
				st.tween_interval(0.35)
				st.tween_property(s, "global_position", top + way * (r + 0.4) - Vector3(0, 1.8, 0), 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				st.parallel().tween_property(s, "scale", Vector3.ONE * 0.05, 0.9)
				st.tween_callback(s.queue_free)
		head.queue_free())


# --- cameras --------------------------------------------------------------------------------

func _dip(on: bool) -> void:
	if ranch.has_method("_music_dip"):
		ranch.call("_music_dip", on)


## Play `shots` with the set clear; true if it was skipped.
func _film(shots: Array, look: Vector3) -> bool:
	var cams: Array[Vector3] = []
	for s: Dictionary in shots:
		for k: String in ["from", "to"]:
			if s.get(k) is Vector3:
				cams.append(s[k])
	var hidden := StageActor.clear_set(ranch, stage_at(), 26.0)
	hidden.append_array(StageActor.clear_view(ranch, cams, look, [self, player]))
	_dip(true)
	# You are wherever you stopped, often right in front of the lens: out of it from the first cut.
	var first: Callable = shots[0].get("call", Callable())
	shots[0]["call"] = func() -> void:
		player.visible = false
		if first.is_valid():
			first.call()
	# Nor is anypony of the crowd round the lens: it was inside Berry Punch as Trixie went in (stage_watch, 2026-12-26).
	for s: Dictionary in shots:
		var then: Callable = s.get("call", Callable())
		s["call"] = func() -> void:
			_crowd_off_lens(s)
			if then.is_valid():
				then.call()
	var skipped: bool = await Cinematic.shared(get_tree()).play(shots, {"freeze": [player], "host": ranch})
	player.visible = true
	_crowd_off_lens({})
	StageActor.restore_set(hidden)
	_dip(false)
	return skipped


func _crowd_off_lens(shot: Dictionary) -> void:
	for n in crowd:
		if not is_instance_valid(n):
			continue
		var clear := true
		if shot.get("from") is Vector3:
			var a := shot.from as Vector3
			var b: Vector3 = shot.to if shot.get("to") is Vector3 else a
			var at := n.global_position
			at.y = 0.0
			clear = Geometry3D.get_closest_point_to_segment(at, Vector3(a.x, 0, a.z), Vector3(b.x, 0, b.z)).distance_to(at) > 1.1
		n.visible = clear


func _stand_player(at: Vector3, toward: Vector3) -> void:
	at.y = float(ground_fn.call(at.x, at.z)) + 0.05
	player.global_position = at
	player.velocity = Vector3.ZERO
	var d := toward - at
	var yaw := atan2(-d.x, -d.z)
	var vis := player.get_node_or_null(^"Visuals") as Node3D
	if vis != null:
		vis.rotation.y = yaw
	if player.has_method("reset_tick_blend"):
		player.call("reset_tick_blend")
	var rig := player.get_node_or_null(^"CameraPivot/CameraRig")
	if rig != null and rig.has_method("reset_look"):
		rig.call("reset_look", yaw)


func _after(secs: float, f: Callable) -> void:
	# On her, so a scene that is over takes its cues with it.
	var tw := Cinematic.cue((her if her != null else _cab))
	tw.tween_interval(secs)
	tw.tween_callback(f)


## `take` is her voice for it (assets/audio/voice/proof/trixie/cab_<take>.wav).
func _line(take: String, text: String) -> void:
	if her != null:
		her.speak("trixie/cab_" + take, text, Cinematic.shared(get_tree()))


# --- act one: what vanishes -----------------------------------------------------------------

func _intro() -> void:
	state = BUSY
	_story().call("set_flag", "cab_intro")
	var face := her.face_point()
	var cab := cabinet_at()
	var wide := _p(Vector2(2.2, 9.5), 2.3)
	var shots := [
		{"from": wide, "to": _p(Vector2(1.9, 8.0), 1.9), "look": _p(Vector2(1.7, 0), 1.25), "time": 3.2, "fov": 48.0,
			"call": func() -> void:
				_snd(&"roll", stage_at(), 0.0)
				_after(1.1, func() -> void:
					her.express(&"grin", 0.2)
					her.clip(&"rear")
					HornGlow.cast(her, 1.2)
					HornGlow.flare(her)
					rocket(stage_at() + Vector3(-1.5, 0.6, -0.8), 9.0))},
		{"from": face + Vector3(-0.8, -0.1, 3.6), "ease": "hold", "look": face + Vector3(0.25, 0.22, 0), "time": 3.2, "fov": 34.0, "dof": "look",
			"call": func() -> void:
				her.clip(&"idle")
				her.express(&"smug", 0.15)
				_after(0.3, func() -> void: _line("behold", "Behold! Trixie's Vanishing Cabinet!"))},
		{"from": cab + _front() * 5.2 + _right() * 1.6 + Vector3(0, 1.6, 0), "to": cab + _front() * 3.9 + _right() * 1.1 + Vector3(0, 1.4, 0),
			"look": cab + Vector3(0, 1.25, 0), "time": 4.0, "fov": 42.0,
			"call": func() -> void:
				_doors_to(0.0)
				_after(0.5, func() -> void:
					_doors_to(1.75, 0.5)
					_kit(&"okay_sparkle")
					_hum_on(-4.0))
				_after(1.3, func() -> void: _line("put", "Put something in. Anything!"))},
	]
	await _film(shots, stage_at() + Vector3(1.5, 1.2, 0))
	_doors_to(1.75)
	her.clip(&"idle")
	_ask()


func _ask() -> void:
	state = ASK
	_hum_on(-8.0)
	_set_out(items())
	if her != null:
		her.express(&"smug")
		her.face(_p(STOOL))


## What E would put in from here ("the apple"), or "".
func offer(from: Vector3) -> String:
	if state != ASK or _next == null or Cinematic.is_playing():
		return ""
	if minf(_flat(from, _p(STOOL)), _flat(from, _p(CAB) + _front() * 1.2)) > USE_RADIUS:
		return ""
	return ITEMS[items()][1]


func use() -> bool:
	if offer(player.global_position) == "":
		return false
	_vanish(items())
	return true


func _remember(n: int) -> void:
	_story().call("set_var", "cab_items", n)
	_story().call("set_var", "cab_day", _day)
	_laid = "%d %s %d %s" % [n, broken(), _var("cab_gray", 0), _alone]


## In it goes. The doors shut, a jar on the side fills with what it was, and out it comes.
func _vanish(i: int) -> void:
	state = BUSY
	var n := _next
	_next = null
	var c: Color = ITEMS[i][2]
	_remember(i + 1)
	if i == ITEMS.size() - 1:
		await _vanish_bird(n, c)
		return
	_into(n)
	await get_tree().create_timer(0.75, false).timeout
	_shut_on(n)
	await get_tree().create_timer(0.35, false).timeout
	_work(i, 1.7)
	await get_tree().create_timer(2.0, false).timeout
	_out(i)
	_applaud()
	_snd(&"tada", stage_at(), -2.0)
	if her != null:
		her.express(&"grin")
		her.clip(&"rear")
	if pay.is_valid():
		pay.call(TIP)
	await get_tree().create_timer(2.2, false).timeout
	if her != null:
		her.clip(&"idle")
		BarkScript.pop(her, ["Ta-da! Another!", "Something livelier!"][i])
	_ask()


## Off its stool, across in her magic, and in.
func _into(n: Node3D) -> void:
	if her != null:
		her.face(cabinet_at())
		her.express(&"determined")
		HornGlow.cast(her, 0.8, [n])
	_kit(&"okay_sparkle", -6.0)
	_twinkle(n.global_position, 8, 0.6, MAGIC)
	var a := n.global_position
	var b := cabinet_at() + Vector3(0, 0.17 + (a.y - _p(STOOL, 0.72 * 1.15).y), 0) + _front() * 0.1
	var tw := n.create_tween()
	tw.tween_method(func(k: float) -> void:
		n.global_position = a.lerp(b, k) + Vector3(0, sin(PI * k) * 0.7, 0)
		n.rotation.y += 0.05, 0.0, 1.0, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _shut_on(n: Node3D) -> void:
	_doors_to(0.0, 0.25)
	_kit(&"rump_thud", -8.0)
	if n != null:
		get_tree().create_timer(0.25, false).timeout.connect(n.queue_free)


## It shakes, and jar `i` fills.
func _work(i: int, secs: float) -> void:
	_hum_on(2.0)
	_snd(&"drain", cabinet_at() + Vector3(0, 1.5, 0), 0.0)
	_snd(&"fill", _jars[i].global_position, -2.0)
	_rattle(secs, 0.02)
	var j := _jars[i]
	var c: Color = ITEMS[i][2]
	j.create_tween().tween_method(func(k: float) -> void: _fill(j, k, c), 0.0, 1.0, secs)


func _rattle(secs: float, much: float) -> void:
	if _rock != null:
		_rock.kill()
	_rock = _cab.create_tween()
	_rock.tween_method(func(k: float) -> void:
		var a := much * sin(PI * minf(k * 1.2, 1.0))
		var t := k * secs
		_cab.global_basis = _cab_home.basis * Basis.from_euler(Vector3(sin(t * 31.0) * a * 0.6, 0, sin(t * 23.0) * a)), 0.0, 1.0, secs)
	_rock.tween_callback(func() -> void: _cab.global_transform = _cab_home)


## Open, and there it is, without its color. It goes to stand on the stage with the rest.
func _out(i: int) -> void:
	_doors_to(1.75, 0.4)
	_hum_on(-8.0)
	var from := cabinet_at() + Vector3(0, 0.17, 0) + _front() * 0.15
	var n := _thing(i, from, true)
	_given.append(n)
	var a := n.global_position
	var b := _lip(i) + (a - from)
	HornGlow.cast(her, 1.6, [n])
	var tw := n.create_tween()
	tw.tween_interval(0.7)
	tw.tween_method(func(k: float) -> void:
		n.global_position = a.lerp(b, k) + Vector3(0, sin(PI * k) * 1.0, 0), 0.0, 1.0, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## The third thing was singing.
func _vanish_bird(n: Node3D, c: Color) -> void:
	var cab := cabinet_at()
	var stool := _p(STOOL, 0.95)
	var f := _front()
	var r := _right()
	var inside := cab + Vector3(0, 0.17, 0) + f * 0.2
	var sing := {"p": null}
	var shots := [
		# On its stool, in the sun, singing.
		{"from": stool + Vector3(-0.5, 0.12, 1.5), "to": stool + Vector3(-0.42, 0.1, 1.3), "look": stool + Vector3(0, 0.03, 0), "time": 2.4, "fov": 34.0, "dof": "look",
			"call": func() -> void:
				sing["p"] = SceneSound.play(self, &"chirps", 4.0)
				_after(1.7, func() -> void: _into(n))},
		# In, and the doors.
		{"from": cab + f * 4.2 - r * 0.8 + Vector3(0, 1.35, 0), "to": cab + f * 3.6 - r * 0.6 + Vector3(0, 1.3, 0), "look": cab + Vector3(0, 1.1, 0), "time": 2.4, "fov": 40.0,
			"call": func() -> void:
				_after(0.6, func() -> void:
					_shut_on(n)
					if is_instance_valid(sing["p"]):
						(sing["p"] as AudioStreamPlayer).stop())},
		# The side nopony is meant to look at: the camera goes round to it.
		{"holds": true, "from": cab + r * 3.0 + f * 1.7 + Vector3(0, 1.0, 0), "to": cab + r * 2.6 + f * 1.4 + Vector3(0, 0.95, 0), "look": cab + r * 1.0 + Vector3(0, 0.85, 0), "time": 2.4, "fov": 38.0, "dof": "look",
			"call": func() -> void: _work(2, 2.0)},
		# Open. It sits where it was put.
		{"from": cab + f * 3.0 - r * 0.3 + Vector3(0, 0.75, 0), "to": cab + f * 2.1 - r * 0.2 + Vector3(0, 0.55, 0), "look": inside + Vector3(0, 0.32, 0), "look_to": inside + Vector3(0, 0.2, 0), "time": 3.6, "fov": 34.0, "ease": "linear",
			"call": func() -> void:
				_doors_to(1.75, 0.4)
				_hum_off(0.5)
				_given.append(_thing(2, inside, true))},
		# They clap just the same.
		{"from": _p(Vector2(2.2, 2.6), 1.5), "to": _p(Vector2(1.9, 2.4), 1.5), "look": _p(CROWD[1], 0.9), "time": 2.6, "fov": 46.0, "call": _applaud},
		# Her smile takes a moment.
		{"from": her.face_point() + Vector3(0.9, -0.1, 3.3), "ease": "hold", "look": her.face_point() + Vector3(-0.15, 0.2, 0), "time": 5.0, "fov": 34.0, "dof": "look",
			"call": func() -> void:
				her.face(_p(Vector2(-0.4, 6.0)))
				her.express(&"worried", 0.1)
				_after(1.5, func() -> void: her.express(&"grin", 0.35))
				_after(1.9, func() -> void: _line("tonight", "Tonight! Trixie vanishes TRIXIE!"))},
	]
	await _film(shots, cab + Vector3(0, 1.0, 0))
	# However it ended: the bird on the stage with the others, the jar full, the doors open.
	if is_instance_valid(n):
		n.queue_free()
	while _given.size() > 2:
		(_given.pop_back() as Node3D).queue_free()
	_given.append(_thing(2, _lip(2), true))
	_fill(_jars[2], 1.0, c)
	_doors_to(1.75)
	_cab.global_transform = _cab_home
	_hum_on(-10.0)
	her.express(&"smug")
	her.clip(&"idle")
	if pay.is_valid():
		pay.call(TIP)
	state = REST


# --- act two: Trixie vanishes Trixie --------------------------------------------------------

func _finale() -> void:
	state = BUSY
	hits = 0
	level = 0.0
	for j in _jars:
		j.queue_free()
	_jars.clear()
	_big_jar(0.0)
	_doors_to(1.75)
	_latch.rotation.z = 1.35
	var cab := cabinet_at()
	var f := _front()
	var r := _right()
	var door := cab + f * 1.5
	door.y = float(ground_fn.call(door.x, door.z))
	var again := _var("cab_gray", 0) > 0
	var face := her.face_point()
	var shots := [
		{"from": face + Vector3(-0.8, -0.1, 3.6), "ease": "hold", "look": face + Vector3(0.2, 0.22, 0), "time": 2.8, "fov": 34.0, "dof": "look",
			"call": func() -> void:
				her.face(_p(Vector2(-0.6, 6.0)))
				her.express(&"grin", 0.0)
				_snd(&"roll", stage_at(), -3.0)
				_after(0.4, func() -> void: _line("again" if again else "now", "By demand! Trixie vanishes AGAIN!" if again else "And now... Trixie vanishes TRIXIE!"))},
		# In she goes, chin up.
		{"from": cab + f * 4.6 - r * 1.5 + Vector3(0, 1.55, 0), "to": cab + f * 4.2 - r * 1.35 + Vector3(0, 1.5, 0), "look": cab + f * 0.5 + Vector3(0, 1.15, 0), "time": 3.6, "fov": 50.0,
			"call": func() -> void:
				her.stop()
				# (Into a box she goes: systems/watch/.)
				her.set_meta(&"no_floor", true)
				her.global_position = door + f * 1.1
				her.face(cab)
				her.express(&"smug", 0.0)
				her.clip(&"walk")
				her.glide([cab + Vector3(0, 0.15, 0) - f * 0.05], 2.0)
				_after(2.0, func() -> void:
					her.clip(&"idle")
					her.create_tween().tween_property(her, "rotation:y", CAB_YAW + PI, 0.35))
				# Back against the far wall, or her nose is out through the doors.
				_after(2.6, func() -> void:
					her.create_tween().tween_property(her, "global_position", cab + Vector3(0, 0.15, 0) - f * 0.95, 0.2))
				_after(2.6, func() -> void:
					_doors_to(0.0, 0.3)
					_kit(&"rump_thud", -5.0))},
		# Nopony touched it.
		{"from": cab + f * 1.9 - r * 0.7 + Vector3(0, 1.35, 0), "to": cab + f * 1.65 - r * 0.6 + Vector3(0, 1.3, 0), "look": cab + f * 0.7 + Vector3(0, 1.1, 0), "time": 2.6, "fov": 36.0, "dof": "look",
			"call": func() -> void:
				her.visible = false
				_doors_to(0.0)
				_after(0.8, func() -> void:
					_latch.create_tween().tween_property(_latch, "rotation:z", 0.0, 0.16).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
					_sound(&"gate_latch", cab)
					_hum_on(0.0))},
		# The big one.
		{"from": cab + r * 3.2 + f * 1.8 + Vector3(0, 1.05, 0), "to": cab + r * 2.8 + f * 1.5 + Vector3(0, 1.0, 0), "look": cab + r * 1.0 + Vector3(0, 0.95, 0), "time": 3.4, "fov": 38.0, "dof": "look", "told_over": true,
			"call": func() -> void:
				_snd(&"drain", cab, -3.0)
				_rattle(3.0, 0.015)
				_big.create_tween().tween_method(func(k: float) -> void: _big_jar(k), 0.0, START_LEVEL, 3.0)
				_after(0.9, func() -> void:
					_line("out", "Trixie would like to come out now."))},
	]
	await _film(shots, cab + Vector3(0, 1.1, 0))
	her.stop()
	her.visible = false
	_doors_to(0.0)
	_latch.rotation.z = 0.0
	_cab.global_transform = _cab_home
	_ram_on()


func _ram_on() -> void:
	state = RAM
	hits = 0
	level = START_LEVEL if not _alone else level
	_cool = 0.4
	_bark_t = 0.3
	_said = 0
	_speeds.clear()
	_hum_on(2.0)
	_scatter()
	if not _alone:
		# A clear run at it, and looking the right way.
		_stand_player(cabinet_at() + _front() * 7.0, cabinet_at())
	_ring = GroundCue.make(Color(1.0, 0.8, 0.35), 2.3, 1.1)
	_set.add_child(_ring)
	_ring.global_position = _p(CAB)


func _process(delta: float) -> void:
	if _set == null or player == null:
		return
	if not _cast_queue.is_empty():
		_cast_wait -= delta
		if _cast_wait <= 0.0 and not Cinematic.is_playing() and _at_hand(_cast_queue[0]):
			_cast_wait = 0.15
			_build_one()
	_calling(delta)
	_paint_hooves(delta)
	if state == RAM:
		_rocking(delta)
	elif state == SHOW:
		_fireworks(delta)


func _physics_process(delta: float) -> void:
	if player == null or _cab == null or broken():
		return
	if not (state == RAM or state == CLOSED and _alone):
		return
	_cool = maxf(_cool - delta, 0.0)
	# What she was doing just before she met the wood: the wall has stopped her by now.
	_speeds.append(player.velocity)
	if _speeds.size() > 8:
		_speeds.pop_front()
	if _cool > 0.0 or Cinematic.is_playing():
		return
	var at := player.global_position
	var q := _cab_home.affine_inverse() * at
	var near := Vector3(clampf(q.x, -0.87, 0.87), q.y, clampf(q.z, -0.7, 0.7))
	var way := _cab_home * near - at
	way.y = 0.0
	if way.length() > RAM_REACH or at.y - _cab_home.origin.y > 1.6:
		return
	way = way.normalized() if way.length() > 0.02 else (_cab_home.origin - at).normalized()
	for v in _speeds:
		if Vector3(v.x, 0, v.z).dot(way) >= RAM_SPEED:
			ram(way)
			return


## Hit.
func ram(way: Vector3) -> void:
	hits += 1
	_cool = 0.55
	_speeds.clear()
	var at := cabinet_at() - way * 0.8 + Vector3(0, 1.0, 0)
	_kit(&"bonk", -2.0)
	_sound(&"delivery_thud", at)
	_twinkle(at, 9, 1.2, Color(1.0, 0.85, 0.4))
	Critters.smoke(ranch, at - Vector3(0, 0.7, 0), 6, 0.16, Color(0.86, 0.83, 0.8), Vector3.UP, 0.6, hits)
	var rig := player.get_node_or_null(^"CameraPivot/CameraRig")
	if rig != null and rig.has_method("add_trauma"):
		rig.call("add_trauma", 0.45)
	player.velocity = -way * 7.5 + Vector3(0, 3.0, 0)
	if player.has_method("stumble"):
		player.call("stumble", 0.5)
	# It rocks away from you and back.
	var axis := Vector3.UP.cross(way).normalized()
	if _rock != null:
		_rock.kill()
	_rock = _cab.create_tween()
	_rock.tween_method(func(k: float) -> void:
		var a := 0.2 * exp(-4.0 * k) * cos(k * 13.0) if k > 0.0 else 0.0
		_cab.global_transform = Transform3D(Basis(axis, a) * _cab_home.basis, _cab_home.origin + way * 0.12 * exp(-5.0 * k)), 0.0, 1.0, 0.8)
	_rock.tween_callback(func() -> void: _cab.global_transform = _cab_home)
	# The planks go evenly over the hits; _burst takes the last ones.
	var order := [0, 5, 1, 6, 2, 7, 3, 4]
	for i in range(ceili(8.0 * (hits - 1) / HITS), ceili(8.0 * hits / HITS)):
		if i < _boards.size():
			_shed(_boards[order[i]], i % 2)
	if hits >= HITS:
		_break()
	elif hits == 1 and not crowd.is_empty():
		_applaud()
	else:
		_crowd(&"startle", 1.4)
		_bark_t = 0.5


## A purple plank lets go.
func _shed(b: Node3D, k: int) -> void:
	if b.get_parent() != _cab:
		return
	b.reparent(_set)
	var out := b.global_position - _cab_home.origin
	out.y = 0.0
	var to := b.global_position + out.normalized() * (0.9 + 0.35 * k)
	to.y = float(ground_fn.call(to.x, to.z)) + 0.07
	var tw := b.create_tween()
	tw.tween_property(b, "global_position", to + Vector3(0, 0.9, 0), 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(b, "global_basis", b.global_basis * Basis(Vector3(0, 0, 1), PI * 0.5), 0.5)
	tw.tween_property(b, "global_position", to, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void: _sound(&"hoof_wood", to))


## The big jar fills while you are at it.
func _rocking(delta: float) -> void:
	if Cinematic.is_playing():
		return
	level += delta / FILL_SECONDS
	_big_jar(minf(level, 1.0))
	if _ring != null:
		_ring.emission_energy = 1.0 + 0.6 * sin(Time.get_ticks_msec() * 0.006)
	_bark_t -= delta
	if _bark_t <= 0.0:
		_bark_t = 5.5
		var said: Array[String] = ["Get Trixie OUT!", "Run at it! HARD!", "It is very GRAY in here!"]
		# Over the star on the roof, where it reads against the sky.
		var bark := BarkScript.pop(_cab, said[_said % 3], 3.4, TRIXIE)
		if bark != null:
			bark.offset.y = 230.0
		_said += 1
		if _cool <= 0.0:
			_rattle(0.6, 0.03)
	if _flat(player.global_position, cabinet_at()) > 42.0:
		# You left. She came out by herself.
		_too_late(false)
	elif level >= 1.0:
		_too_late(true)


# --- how it ends ----------------------------------------------------------------------------

func _too_late(watch: bool) -> void:
	state = BUSY
	BarkScript.hush(_cab)
	_story().call("set_var", "cab_fail", _day)
	_story().call("set_var", "cab_gray", _var("cab_gray", 0) + 1)
	_big_jar(1.0)
	if _ring != null:
		_ring.queue_free()
		_ring = null
	var cab := cabinet_at()
	var f := _front()
	var r := _right()
	her.stop()
	her.global_position = cab + Vector3(0, 0.15, 0) - f * 0.95
	her.rotation.y = CAB_YAW + PI
	her.visible = true
	_gray_her(true)
	her.express(&"dazed", 0.0)
	var door := cab + f * 2.0
	door.y = float(ground_fn.call(door.x, door.z))
	if watch:
		var shots := [
			{"from": cab + f * 5.4 - r * 1.0 + Vector3(0, 1.4, 0), "to": cab + f * 4.9 - r * 0.8 + Vector3(0, 1.35, 0), "look": cab + f * 1.2 + Vector3(0, 1.1, 0), "time": 3.4, "fov": 42.0,
				"call": func() -> void:
					_hum_off(0.4)
					_latch.rotation.z = 1.35
					_doors_to(1.75, 0.5)
					her.clip(&"walk")
					her.glide([door], 1.7)
					_after(1.7, func() -> void: her.clip(&"idle"))
					_after(2.0, func() -> void: _applaud())},
			{"from": door + f * 2.9 - r * 0.9 + Vector3(0, 1.35, 0), "ease": "hold", "look": door + Vector3(0, 1.5, 0), "time": 4.4, "fov": 36.0, "dof": "look",
				"call": func() -> void:
					her.express(&"worried", 0.2)
					_after(1.3, func() -> void: her.express(&"happy", 0.3))
					_after(1.6, func() -> void: _line("tada", "Ta... da?"))},
		]
		_stand_player(cab + f * 4.6 + r * 0.5, door)
		await _film(shots, door + Vector3(0, 1.2, 0))
	her.stop()
	her.global_position = _mark()
	her.face(_p(Vector2(-0.8, 6.0)))
	her.clip(&"idle")
	her.express(&"happy")
	hits = 0
	level = 0.0
	_laid = ""
	state = REST


func _break() -> void:
	state = BUSY
	BarkScript.hush(_cab)
	_story().call("set_flag", "cab_broken")
	_story().call("owe", "cabinet", SAVED)
	_hum_off(0.1)
	if _ring != null:
		_ring.queue_free()
		_ring = null
	var cab := _cab_home.origin
	var f := _front()
	var r := _right()
	if _rock != null:
		_rock.kill()
	_cab.global_transform = _cab_home
	if her == null:
		_story().call("set_flag", "cab_alone")
	var out := cab + f * 1.9
	out.y = float(ground_fn.call(out.x, out.z))
	_stand_player(cab + f * 4.6 + r * 0.5, out)
	var card := cab - r * 0.9 + Vector3(0, 1.2, 0)
	var shots: Array = [
		{"from": cab + f * 6.4 + r * 1.2 + Vector3(0, 1.0, 0), "to": cab + f * 5.8 + r * 1.0 + Vector3(0, 1.1, 0), "look": cab + f * 0.8 + Vector3(0, 1.4, 0), "time": 3.6, "fov": 48.0, "shake": 0.16, "flash": 0.35,
			"call": _burst.bind(out)},
	]
	if not _given.is_empty():
		var mid := _lip(0).lerp(_lip(_given.size() - 1), 0.5)
		shots.append({"from": mid + Vector3(0.6, 0.55, 2.6), "to": mid + Vector3(0.5, 0.5, 2.3), "look": mid + Vector3(0.05, 0.3, 0), "time": 2.8, "fov": 38.0, "dof": "look",
			"call": func() -> void: _after(0.5, _color_back)})
	# The music is down, nopony claps. The planks are off, and this is what it was.
	shots.append({"from": card - r * 3.3 + f * 0.5 + Vector3(0, 0.25, 0), "to": card - r * 2.0 + f * 0.25 + Vector3(0, 0.05, 0), "look": card, "time": 4.0, "fov": 40.0, "ease": "linear",
		"call": func() -> void: _crowd(&"idle")})
	if her != null:
		shots.append({"from": out + f * 2.7 + r * 1.1 + Vector3(0, 1.25, 0), "ease": "hold", "look": out + Vector3(0, 1.3, 0), "time": 5.2, "fov": 38.0, "dof": "look",
			"call": func() -> void:
				her.global_position = out
				her.visible = true
				her.clip(&"idle")
				her.face(card)
				her.express(&"worried", 0.0)
				_after(1.6, func() -> void:
					her.create_tween().tween_property(her, "rotation:y", atan2(-f.x, -f.z), 0.4)
					her.express(&"smug", 0.4))
				_after(2.2, func() -> void: _line("meant", "...Trixie meant to do that."))})
	else:
		shots.append({"from": stage_at() + Vector3(0.9, 1.35, 3.0), "to": stage_at() + Vector3(0.7, 1.25, 2.6), "look": stage_at() + Vector3(0.1, 0.95, 0.1), "time": 3.4, "fov": 38.0, "dof": "look",
			"call": func() -> void:
				_after(0.8, func() -> void:
					drain(_hat, false)
					_twinkle(_hat.global_position + Vector3(0, 0.4, 0), 12, 0.9, HERS)
					_kit(&"okay_sparkle"))})
	await _film(shots, cab + Vector3(0, 1.2, 0))
	# However it ended: laid out as it will be from now on.
	_lay()
	_laid = "%d %s %d %s" % [items(), broken(), _var("cab_gray", 0), _alone]
	if her != null:
		_gray_her(false)
		her.stop()
		her.visible = true
		her.global_position = out
		her.clip(&"idle")
		her.express(&"happy")
		her.face(player.global_position)
	_crowd(&"sit")
	if pay.is_valid():
		pay.call(SAVED)
	_story().call("owe", "cabinet", 0)
	state = REST if her != null else CLOSED


## Doors, glass, and every color it ever took.
func _burst(out: Vector3) -> void:
	var cab := _cab_home.origin
	var f := _front()
	var r := _right()
	_snd(&"burst", cab + Vector3(0, 1.0, 0), 4.0, 12.0)
	for i in _boards.size():
		if _boards[i].get_parent() == _cab:
			_shed(_boards[i], i % 2)
	for s in 2:
		var d := _doors[s]
		d.reparent(_set)
		var side := -1.0 if s == 0 else 1.0
		var to := cab + f * 2.6 + r * side * 2.1
		to.y = float(ground_fn.call(to.x, to.z)) + 0.1
		var tw := d.create_tween()
		tw.tween_property(d, "global_position", d.global_position.lerp(to, 0.5) + Vector3(0, 1.6, 0), 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.parallel().tween_property(d, "global_basis", d.global_basis * Basis.from_euler(Vector3(-PI * 0.5, side * 0.6, 0)), 0.7)
		tw.tween_property(d, "global_position", to, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_cab.create_tween().tween_property(_cab, "global_basis", _cab_home.basis * Basis.from_euler(Vector3(deg_to_rad(-4.0), 0, deg_to_rad(5.0))), 0.5) \
		.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	if _big != null:
		_big.visible = false
	Critters.smoke(ranch, cab + f * 0.6 + Vector3(0, 0.7, 0), 16, 0.32, Color(0.9, 0.87, 0.92), Vector3.UP, 1.0, 4)
	var cols: Array[Color] = [RED, Color(1.0, 0.6, 0.2), YELLOW, Color(0.4, 0.85, 0.45), BLUE, MAGIC]
	# Arcs of it, out over the grass, and down.
	for k in 6:
		var a := (k - 2.5) * 0.42
		var way := f.rotated(Vector3.UP, a)
		for j in 9:
			var s := _star(cab + Vector3(0, 1.3, 0), 0.85 - j * 0.05, cols[k], &"puff")
			s.scale = Vector3.ONE * 0.1
			var land := 2.2 + 0.5 * absf(k - 2.5)
			var tw := s.create_tween()
			tw.tween_interval(0.05 + j * 0.05)
			tw.tween_property(s, "scale", Vector3.ONE, 0.12)
			tw.parallel().tween_method(func(u: float) -> void:
				s.global_position = cab + Vector3(0, 1.3 + 2.4 * sin(PI * minf(u, 1.0) * 0.86) - 1.2 * u, 0) + way * land * 1.25 * u, 0.0, 1.0, 0.95)
			tw.tween_property(s, "scale", Vector3.ONE * 0.05, 0.25)
			tw.tween_callback(s.queue_free)
	var sp := _cab.create_tween()
	sp.tween_interval(0.7)
	sp.tween_method(_splash_down, 0.05, 1.0, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if her == null:
		return
	# Out on her rump, her color with her.
	_gray_her(false)
	her.stop()
	her.global_position = cab + Vector3(0, 0.3, 0) + f * 0.3
	her.visible = true
	her.rotation.y = CAB_YAW + PI
	her.express(&"wince", 0.0)
	her.clip(&"sit")
	var a0 := her.global_position
	her.create_tween().tween_method(func(u: float) -> void:
		her.global_position = a0.lerp(out, u) + Vector3(0, sin(PI * u) * 0.9, 0), 0.0, 1.0, 0.65)
	_after(0.66, func() -> void:
		her.squash(Vector3(0, 1, 0), 0.25, 0.5)
		her.express(&"dazed_goofy", 0.1)
		_kit(&"rump_thud", -3.0))


## The apple, the flower, the bird: each has its own again.
func _color_back() -> void:
	for i in _given.size():
		var old := _given[i]
		var at := _lip(i)
		old.queue_free()
		_given[i] = _thing(i, at, false)
		_pop_in(_given[i])
		if ITEMS[i][0] == &"bird":
			_kit(&"chirps", 2.0)
			var b := _given[i]
			Critters.flap(b, 0.9, 7.0, 1.4)
			var tw := b.create_tween()
			tw.tween_property(b, "global_position:y", at.y + 0.55, 0.5).set_trans(Tween.TRANS_SINE)
			tw.tween_property(b, "global_position:y", at.y, 0.8).set_trans(Tween.TRANS_SINE)
	_kit(&"okay_sparkle", -4.0)


# --- every day after ------------------------------------------------------------------------

## Dusk: her own magic, and it works.
func _fireworks(delta: float) -> void:
	_show_t -= delta
	if _show_t > 0.0 or her == null or Cinematic.is_playing():
		return
	_show_t = randf_range(5.0, 7.5)
	her.express(&"grin")
	# (Not the same jump for every one: "just repeatedly jumping", playtest 2026-12-24.)
	_said += 1
	her.clip([&"rear", &"nod", &"dance"][_said % 3])
	HornGlow.cast(her, 1.4)
	HornGlow.flare(her)
	rocket(HornGlow.tip_of(her), randf_range(11.0, 16.0))
	if randf() < 0.4:
		_applaud()
	get_tree().create_timer(1.6, false).timeout.connect(func() -> void:
		if her != null and is_instance_valid(her) and state == SHOW:
			her.clip(&"idle")
			her.express(&"smug"))


## Rockets, so you know where to go: from far off, while there is something here you have not seen.
func _calling(delta: float) -> void:
	if not _open() or broken() or state in [BUSY, RAM, REST, ASK]:
		return
	if not (finale_due() or items() == 0 and not _flag("cab_intro")):
		return
	var far := _flat(player.global_position, stage_at())
	_rocket_t -= delta
	if far < 13.0 or far > 190.0 or _rocket_t > 0.0:
		return
	_rocket_t = ROCKET_EVERY
	if ranch.has_method("_free_for_the_end") and bool(ranch.get("_in_palace")):
		return
	# In the picture from where you are, not over the top of it.
	rocket(stage_at() + Vector3(-1.5, 0.6, -0.8), clampf(far * 0.3, 7.5, 17.0))


## Through the spill, and your hooves are wet with it.
func _paint_hooves(delta: float) -> void:
	_paint = maxf(_paint - delta, 0.0)
	if broken() and _splash != null and _flat(player.global_position, _splash.global_position) < SPLASH_R * 0.75 \
			and absf(player.global_position.y - _splash.global_position.y) < 0.6:
		_paint = 9.0


func _on_hoofstep(_surface: StringName, _rear: bool) -> void:
	if _paint <= 0.0 or player == null or not player.is_on_floor():
		return
	_hue = fposmod(_hue + 0.045, 1.0)
	var c := Color.from_hsv(_hue, 0.72, 1.0)
	var d: Decal
	if _hoof_prints.size() < 48:
		d = GroundCue.make(c, 0.2, 0.8)
		d.texture_albedo = GroundCue.picture(&"hoof")
		d.texture_emission = GroundCue.picture(&"hoof")
		add_child(d)
	else:
		d = _hoof_prints.pop_front()
	_hoof_prints.append(d)
	GroundCue.set_color(d, c)
	var vis := player.get_node_or_null(^"Visuals") as Node3D
	var yaw := vis.global_rotation.y if vis != null else 0.0
	var side := 0.16 if _hoof_prints.size() % 2 == 0 or Engine.get_physics_frames() % 2 == 0 else -0.16
	d.visible = true
	d.emission_energy = 0.8
	if d.has_meta(&"tw"):
		(d.get_meta(&"tw") as Tween).kill()
	var tw := d.create_tween()
	tw.tween_interval(7.0)
	tw.tween_property(d, "modulate:a", 0.0, 2.0)
	tw.parallel().tween_property(d, "emission_energy", 0.0, 2.0)
	tw.tween_callback(d.hide)
	d.set_meta(&"tw", tw)
	d.global_position = player.global_position + Vector3(cos(yaw), 0, -sin(yaw)) * side
	d.rotation.y = yaw


func _sound(id: StringName, at: Vector3) -> void:
	var s := get_node_or_null(^"/root/Sound")
	if s != null and s.has_method("play_at"):
		s.call("play_at", id, at)
