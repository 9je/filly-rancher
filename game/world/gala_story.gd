extends Node3D
## CRASH THE GALA (docs/AREA_CANTERLOT.md). Rarity has an invitation, for one. She is taking you anyway,
## in a curtain and a lampshade. You pass for somepony by doing what everypony does: down the receiving
## line, round the ballroom, and through the garden with a cake on your back. Whenever it goes wrong you
## leave by a sillier door than the last and come back in a sillier hat.
##
## Everything here is very bright. Nopony says why. By the wall in the ballroom is one gray sweater, with
## Moondancer in it; Sunset Shimmer keeps an empty place for her, on the beach.
##
## State is in the story: flags gala_met (been), gala_hall, gala_ball (those rooms are behind you),
## gala_done (the first evening is over), gala_luna, gala_hers (Moondancer is yours), gala_sunset (they
## have met), gala_dab or gala_jar (what became of the color: gala_box.gd), gala_smooze (gala_smooze.gd), gala_dark (gala_dark.gd), gala_crash (gala_crash.gd), gala_sat
## (gala_sitting.gd); vars gala_day (the last evening), gala_n (how many), gala_gifts, gala_told (she has said when),
## gala_hue (what was in the jar).

const GameProps := preload("res://world/game_props.gd")
const Bark := preload("res://ui/bark.gd")
const Folk := preload("res://world/gala_folk.gd")
const Crowd := preload("res://world/gala_crowd.gd")
const MannersScript := preload("res://world/gala_manners.gd")
const CakeScript := preload("res://world/gala_cake.gd")
const BoxScript := preload("res://world/gala_box.gd")
const DarkScript := preload("res://world/gala_dark.gd")
const SittingScript := preload("res://world/gala_sitting.gd")
const CrashScript := preload("res://world/gala_crash.gd")
const SmoozeScript := preload("res://world/gala_smooze.gd")
const SightsScript := preload("res://world/gala_sights.gd")
const SightWays := preload("res://world/sight_ways.gd")
const LayersScript := preload("res://world/collision_layers.gd")

const HER := &"moondancer"
const SUNSET := &"sunsetshimmer"
## Whose the invitation is: the first of them who has not been sent.
const HOSTS: Array[StringName] = [&"rarity", &"cocopommel", &"lyra"]
const FROM_DAY := 11
const EVERY := 3
const DUSK := 2
const BEAT := 0.6
const BAR := 1.8
const LAUGHS := [11, 27, 39]
## The dance starts again from the last of these.
const FROM_BARS := [0, 12, 28, 40]
const BITS := 400
const WAYS := ["chute", "catflap", "cuckoo", "portrait"]
## What is added each time you are thrown out.
const EXTRAS: Array[StringName] = [&"ga_mustache", &"ga_boa", &"ga_monocle", &"ga_feather"]
const EXTRA_SAYS := ["A mustache. Now you are a count.", "A boa. Now you're a countess.", "A monocle. Nopony throws out a monocle.", "A feather. I'm running out of palace."]
## Each evening after the first: what she sews, and what they send home with you.
const THEMES: Array = [[&"ga_shade", &"ga_boa"], [&"ga_shade", &"ga_monocle"], [&"ga_shade", &"ga_mustache"]]
const GIFTS: Array[StringName] = [&"gala_swan", &"gala_lantern", &"gala_fountain"]
const THREAD := Color("8a5cc8")

var place: Node3D
var ranch: Node3D
var player: CharacterBody3D
var crowd: Node3D
var manners: Node3D
var cake: Node3D
var box: BoxScript
var lamps: DarkScript
var sitting: SittingScript
var crash: CrashScript
var smooze: SmoozeScript
var guide: StageActor
var her: StageActor
var prince: StageActor
var dame: StageActor
var celestia: StageActor
var luna: StageActor
var guards: Array[StageActor] = []
## "", ride, court, door, hall, ball, dance, garden, box, smooze, dark, crash, sit, after, home
var mode := ""
var card: String:
	get:
		return "The gala, on the mail road" if sunset == null or not flag("gala_done") else "She is watching the road"
var falls := 0
var _busy := false
var _day := 0
var _phase := 0
var _round := 0
var _from_bar := 0
var _dipped := false
var _music: AudioStreamPlayer
var _cam: Camera3D
var _cues: Node3D
var _t := 0.0
var _said := {}
var _worn: Array[StringName] = []
var _asked_bar := false
var _partner: StageActor
var _goal := Vector3.INF
var _doubles: Array = []


func setup(place_: Node3D, ranch_: Node3D, player_: CharacterBody3D) -> void:
	name = "GalaStory"
	place = place_
	ranch = ranch_
	player = player_
	_new_cues()
	_music = AudioStreamPlayer.new()
	_music.bus = &"Music" if AudioServer.get_bus_index(&"Music") >= 0 else &"Master"
	add_child(_music)


# --- what is remembered ---------------------------------------------------------------------------

func _story() -> Object:
	var gs: Object = ranch.get("_game_state") if ranch != null else null
	return gs.get("story") if gs != null else null


func flag(id: String) -> bool:
	return _story() != null and bool(_story().call("has_flag", id))


func set_flag(id: String) -> void:
	if _story() != null:
		_story().call("set_flag", id)


func val(id: String, other: Variant = 0) -> Variant:
	return _story().call("get_var", id, other) if _story() != null else other


func set_val(id: String, v: Variant) -> void:
	if _story() != null:
		_story().call("set_var", id, v)


func _is_sent(id: StringName) -> bool:
	return StageActor.is_gone(ranch, id)


func _is_yours(id: StringName) -> bool:
	return (ranch.call("_owned_named_ids") as Array).any(func(s: Variant) -> bool: return StringName(str(s)) == id)


## You are on the list: they are very pleased with you.
func steward() -> bool:
	return str(val("reveal_route", "")) == "steward"


## The machine is dead, and so is the color.
func gray() -> bool:
	return flag("heist_end")


func again() -> bool:
	return flag("gala_done")


func sent() -> int:
	return maxi((ranch.call("_delivered_named_ids") as Array).size(), SightWays.sent_in(_story()))


func guide_id() -> StringName:
	for id in HOSTS:
		if not _is_sent(id):
			return id
	return HOSTS[2]


## Hers, or somepony else's words for it.
func _or(rarity: String, other: String) -> String:
	return rarity if guide != null and guide.id == &"rarity" else other


# --- the valley's end of it --------------------------------------------------------------------------

static func tonight(day: int, phase: int, last: int) -> bool:
	return day >= FROM_DAY and phase >= DUSK and (last < 0 or day - last >= EVERY)


## The first evening of it she is on the road from the morning on, to tell you when.
static func early(day: int, phase: int, met: bool) -> bool:
	return day >= FROM_DAY and phase < DUSK and not met


func tick(phase: int, day: int) -> void:
	_day = day
	_phase = phase
	if bool(place.get("inside")) or _busy or mode == "ride" or _leaving:
		return
	var coach: Node3D = place.get("coach")
	var stands := coach != null and coach.visible
	var here := tonight(day, phase, int(val("gala_day", -1)))
	var far := _far(_road(0.0, 0.0))
	if here and not stands and not _taken():
		_comes(far)
	elif stands and not here and far > 20.0:
		_drive_off()
	elif not stands and not here:
		_tells(early(day, phase, again()) and not _taken(), far)
	if flag("gala_done") and not flag("gala_hers") and not Cinematic.is_playing():
		_give_her()
	_two_of_them()
	_words()


## By day: there she is where the coach will be, and once she has said so and you have gone on, she goes too.
func _tells(on: bool, far: float) -> void:
	var there := guide != null and guide.visible
	var told := int(val("gala_told", -1)) == _day
	if on and not there and not told and far > 16.0:
		_guide_out(&"ga_tiara")
	elif there and (not on or told) and far > 24.0:
		guide.visible = false
		_back()


const COMES := 34.0
var _rolling := false
## The coach. If you are standing about for it you see it come; else you hear it, wherever you are.
func _comes(far: float) -> void:
	_wait_by_the_road()
	_said.erase("road")
	snd("bell", _road(0.0, 0.0, 3.0), 4.0, 90.0)
	if again():
		hint("The gold coach is back")
	var c: Node3D = place.get("coach")
	if far > 60.0:
		return
	_rolling = true
	var from := _road(-COMES, 0.0)
	c.global_position = from
	place.call("_solid_coach", false)
	place.set("speed", 6.0)
	snd("coach", from, 0.0, 18.0)
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		var p := _road(-COMES * (1.0 - k), 0.0)
		place.set("speed", 6.0 * (1.0 - k) + 0.7)
		# It gives way to whoever is in the road.
		if _far(p) > 2.0:
			c.global_position = p, 0.0, 1.0, 7.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		if _far(_road(0.0, 0.0)) < 2.4:
			ranch.call("_place_player", _road(0.0, -4.4, 0.1), yaw_to(_road(0.0, -4.4), _road(0.0, 0.0)))
		c.global_position = _road(0.0, 0.0)
		place.set("speed", 0.0)
		place.call("_solid_coach", true)
		_rolling = false)


## What the two of them say about it, the days after: once a day each, to whoever is by.
const WORDS := {
	"rarity_dab": ["I've washed twice. It's still pink.", "She never asked who made it.", "I've gone off pink."],
	"rarity_jar": ["Your window was lit all night.", "It's a very warm lamp.", "I've gone off pink."],
	"moondancer_dab": ["You were gentle. They aren't.", "It wears off, you know.", "I still count out loud."],
	"moondancer_jar": ["I can read by her.", "Nopony's asked about the lamp.", "Leave it on tonight."],
}
func _words() -> void:
	if not flag("gala_done") or _day <= int(val("gala_day", _day)) or Cinematic.is_playing():
		return
	for x: Node in get_tree().get_nodes_in_group(&"pony_body"):
		var p := x as Pony
		if p == null or p.get_data() == null or p.is_stock() or not p.is_visible_in_tree():
			continue
		var id := String(p.get_data().id)
		var list := word_list(id, flag("gala_jar"))
		if list.is_empty() or int(val("gala_word_" + id, -1)) == _day or _far(p.global_position) > 6.0:
			continue
		var k := int(val("gala_words_" + id, 0))
		if k >= list.size():
			continue
		set_val("gala_word_" + id, _day)
		set_val("gala_words_" + id, k + 1)
		Bark.pop(p, list[k], 3.0, StringName(id))
		return


static func word_list(id: String, jar: bool) -> Array:
	return WORDS.get(id + ("_jar" if jar else "_dab"), [])


## One of the valley's own evenings is on in the same spot: tomorrow, then.
func _taken() -> bool:
	return (ranch.call("kept_stories") as Array).any(func(k: Node3D) -> bool: return k != null and int(k.get("state")) != 0 and k.has_method("place") and (k.call("place") as Vector2).distance_to(place.get("STAND")) < 16.0)


## On the road by the coach: along the way it goes, and off to its side.
func _road(on: float, side: float, up := 0.0) -> Vector3:
	var s: Vector2 = place.get("STAND")
	var d: Vector2 = place.get("LEAVE")
	var p := s + d * on + Vector2(-d.y, d.x) * side
	return Vector3(p.x, float((place.get("rnl") as Object).call("surface_at", p.x, p.y)) + up, p.y)


func _far(p: Vector3) -> float:
	return Vector2(p.x - player.global_position.x, p.z - player.global_position.z).length()


func _wait_by_the_road() -> void:
	place.call("stand_coach")
	place.call("begin")
	_guide_out()
	_sunset_waits()


## The one whose invitation it is, by the road.
func _guide_out(_with := &"") -> void:
	var id := guide_id()
	if guide == null or guide.id != id:
		if guide != null:
			guide.queue_free()
		guide = StageActor.spawn(self, id, Vector3.ZERO)
		Folk.put_on(guide.body, &"ga_gown", Color("ff8fc4"))
		Folk.put_on(guide.body, &"ga_bodice", Color("ff8fc4"))
		Folk.put_on(guide.body, &"ga_tiara")
	_away(id)
	guide.visible = true
	guide.stop()
	guide.global_position = _road(0.4, -2.6)
	guide.face(_road(0.4, -9.0))
	guide.clip(&"idle")
	guide.express(&"happy", 0.0)


func _drive_off() -> void:
	(place.get("coach") as Node3D).visible = false
	place.call("_solid_coach", false)
	if guide != null:
		guide.visible = false
	_back()


## The one in the pen, while she is out here.
func _away(id: StringName) -> void:
	for x: Node in get_tree().get_nodes_in_group(&"pony_body"):
		var p := x as Pony
		if p == null or p.get_data() == null or StringName(p.get_data().id) != id or p.is_stock():
			continue
		_doubles.append([p])
		StageActor.put_away(p)


func _back() -> void:
	for e: Array in _doubles:
		if is_instance_valid(e[0]):
			StageActor.bring_back(e[0])
	_doubles.clear()


## Where the story wants her, until it is over (not begun: closed halfway through the ball, no card ever named it again).
func lead() -> Node3D:
	if sunset != null and not _busy and flag("gala_done"):
		return sunset
	if again() or mode != "":
		return null
	var coach: Node3D = place.get("coach")
	if coach != null and coach.visible and not _leaving:
		return coach
	return guide if guide != null and guide.visible and int(val("gala_told", -1)) != _day else null


func offer(from: Vector3) -> String:
	if _busy or Cinematic.is_playing() or manners != null and bool(manners.get("on")):
		return ""
	if not bool(place.get("inside")):
		var coach: Node3D = place.get("coach")
		if mode == "" and not _rolling and not _leaving and coach != null and coach.visible and Vector2(from.x - coach.global_position.x, from.z - coach.global_position.z).length() < 5.4:
			return "go to the gala"
		return ""
	match mode:
		"ball":
			if _partner != null and from.distance_to(_partner.global_position) < 3.4:
				return "ask her to dance" if _partner != prince else "dance"
		"box":
			return box.offer(from)
		"dark":
			return lamps.offer(from)
		"after":
			if luna != null and luna.visible and from.distance_to(luna.global_position) < 5.6 and not _said.has("luna"):
				return "stand with her"
			if guide.global_position.distance_to(from) < 3.6:
				return "go home"
	return ""


func use() -> bool:
	match offer(player.global_position):
		"go to the gala":
			_ride_out()
		"ask her to dance", "dance":
			_ask()
		"stand with her":
			_with_luna()
		"go home":
			_leave()
		"":
			return false
		_:
			if mode == "box":
				box.use(player.global_position)
			elif mode == "dark":
				lamps.use(player.global_position)
	return true


# --- laid out with the palace -----------------------------------------------------------------------------

func pieces() -> Array[Callable]:
	crowd = Crowd.new()
	add_child(crowd)
	crowd.call("setup", place)
	manners = MannersScript.new()
	add_child(manners)
	manners.call("setup", self, crowd, player)
	cake = CakeScript.new()
	add_child(cake)
	cake.call("setup", self, crowd, player)
	box = BoxScript.new()
	add_child(box)
	box.setup(self, player)
	lamps = DarkScript.new()
	add_child(lamps)
	lamps.setup(self, player)
	sitting = SittingScript.new()
	add_child(sitting)
	sitting.setup(self, player)
	crash = CrashScript.new()
	add_child(crash)
	crash.setup(self, player)
	smooze = SmoozeScript.new()
	add_child(smooze)
	smooze.setup(self, player)
	var sights := SightsScript.new()
	add_child(sights)
	sights.setup(self, player)
	var out: Array[Callable] = crowd.call("pieces")
	for who: String in ["blueblood", "dame", "celestia", "luna", "moondancer", "guard", "guard"]:
		out.append(_cast.bind(who))
		for k in Folk.CLOTHE_IN:
			out.append(_clothe_one.bind(who, k))
	out.append(_dull)
	return out


## (A body is put together on a worker first, as in world/vegas_story.gd: made on the spot, dressed and all, each of the
## seven was 30 to 95 ms of the ride up.)
func may_step(next: Callable) -> bool:
	if Cinematic.is_playing() and mode != "ride":
		return false
	match next.get_method():
		&"_make":
			return Folk.at_hand("%s%d" % [crowd.get("cast"), next.get_bound_arguments()[0]])
		&"_cast":
			return Folk.at_hand(next.get_bound_arguments()[0])
		&"_clothe", &"_clothe_one":
			return int(next.get_bound_arguments()[1]) != 2 or Folk.sums_done()
	return true


func _cast(who: String) -> void:
	var a: StageActor = Folk.actor(self, who, Vector3(0, -200, 0), 0.0, false)
	a.visible = false
	match who:
		"blueblood":
			prince = a
		"dame":
			dame = a
		"celestia":
			celestia = a
		"luna":
			luna = a
		"moondancer":
			her = a
		"guard":
			guards.append(a)


func _clothe_one(who: String, k: int) -> void:
	var of := {"blueblood": prince, "dame": dame, "celestia": celestia, "luna": luna, "moondancer": her}
	Folk.clothe_step((of[who] if of.has(who) else guards.back()).body, who, k)


## After the heist: the same evening with the color gone out of it.
func _dull() -> void:
	if not gray():
		return
	var g := Folk.gray_palette()
	for r: Array in [[&"court", "Fountain"], [&"ball", "Bar"]]:
		var n := (place.call("group", r[0]) as Node).find_child(r[1], true, false)
		if n != null:
			Folk.wash(n, g)
	for i in Crowd.MANY:
		Folk.gone((crowd.get("who") as Array)[i].get_child(0), Folk.GUESTS[i][0])
	Folk.gone(dame.body, Folk.LOOKS.dame)
	Folk.wash(celestia, g, "Wear_ga_cel_mane")
	Folk.wash(celestia, g, "Wear_ga_cel_tail")


func _nopony() -> void:
	crowd.call("clear")
	for a: StageActor in [prince, dame, celestia, luna, her] + guards:
		if a != null:
			a.stop()
			a.visible = false


func _put(a: StageActor, x: float, z: float, tx: float, tz: float, clip := &"idle") -> void:
	a.stop()
	a.visible = true
	a.global_position = place.call("at", x, z)
	a.face(place.call("at", tx, tz))
	a.clip(clip, 0.0)


func _you(x: float, z: float, tx: float, tz: float) -> void:
	var p: Vector3 = place.call("at", x, z, 0.04)
	ranch.call("_place_player", p, yaw_to(p, place.call("at", tx, tz)))


# --- what you have on ---------------------------------------------------------------------------------------

func _your_body() -> Node3D:
	for c in player.get_node(^"Visuals").get_children():
		if c is Node3D and c.get_node_or_null(^"AnimationPlayer") != null:
			return c
	return null


func wear(id: StringName, color := Color.WHITE) -> void:
	var b := _your_body()
	if b == null or id in _worn:
		return
	_worn.append(id)
	var n := Folk.put_on(b, id, color)
	var shade := Folk.skeleton(b).get_node_or_null(^"Wear_ga_shade") as Node3D
	if id == &"ga_feather" and n != null and shade != null:
		# Out of the top of the lamp: under it nopony would see it.
		var top := 0.0
		for mi: MeshInstance3D in shade.find_children("*", "MeshInstance3D", true, false):
			top = maxf(top, (shade.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb()).end.y)
		var plume := n.get_child(0) as Node3D
		plume.position = Vector3(plume.position.x - 0.1, top - 0.10, plume.position.z)
		plume.scale *= 1.5


func _dress() -> void:
	var b := _your_body()
	if b == null:
		return
	for mine: String in ["Accessory", "HerSaddlebags"]:
		var own := Folk.skeleton(b).get_node_or_null(mine) as Node3D
		if own != null:
			own.visible = false
	wear(&"ga_gown", Color("a78bf0"))
	wear(&"ga_bodice", Color("a78bf0"))
	if again():
		for id: StringName in THEMES[int(val("gala_n", 0)) % THEMES.size()]:
			wear(id)
	else:
		wear(&"ga_shade")


func _undress() -> void:
	var b := _your_body()
	if b == null:
		return
	for id in _worn:
		Folk.take_off(b, id)
	_worn.clear()
	for mine: String in ["Accessory", "HerSaddlebags"]:
		var own := Folk.skeleton(b).get_node_or_null(mine) as Node3D
		if own != null:
			own.visible = true


# --- the ride ---------------------------------------------------------------------------------------------------

var _seated: Array[StageActor] = []
var _where := 0.0
func _aboard_all(on: bool) -> void:
	place.set("_riding", on)
	place.call("_solid_coach", not on)
	player.set_physics_process(not on)
	quiet(on)
	if on and not get_tree().process_frame.is_connected(_ride_frame):
		get_tree().process_frame.connect(_ride_frame)
	elif not on and get_tree().process_frame.is_connected(_ride_frame):
		get_tree().process_frame.disconnect(_ride_frame)


func _ride_frame() -> void:
	var c: Node3D = place.get("coach")
	var v: float = place.get("speed")
	var delta := get_process_delta_time()
	c.global_position += -c.global_basis.z * v * delta
	_where += absf(v) * delta
	if not bool(place.get("inside")):
		var y := float((place.get("rnl") as Object).call("surface_at", c.global_position.x, c.global_position.z))
		c.global_position.y = lerpf(c.global_position.y, y, 1.0 - exp(-6.0 * delta))
	c.rotation.z = 0.012 * sin(_where * 1.7) * minf(1.0, absf(v))
	player.global_position = place.call("seat", 0)
	player.velocity = Vector3.ZERO
	player.call("reset_tick_blend")
	(player.get_node(^"Visuals") as Node3D).rotation = Vector3(0, c.rotation.y, 0)
	your_clip(&"sit")
	for i in _seated.size():
		var a := _seated[i]
		a.global_position = place.call("seat", i + 1 if _seated.size() == 1 else [2, 3][i])
		a.rotation = Vector3(0, c.rotation.y + PI, 0)
		a.clip(&"sit")


var _leaving := false
## On down the road, with her in it, until nopony sees it.
func _coach_goes() -> void:
	var c: Node3D = place.get("coach")
	var out := _road(-90.0, 0.0)
	_leaving = true
	var speed := 0.0
	var gone := 0.0
	place.set("speed", 0.0)
	var cam := get_viewport().get_camera_3d()
	while gone < 40.0 and is_instance_valid(guide) and not bool(place.get("inside")) and mode == "":
		var delta := get_process_delta_time()
		gone += delta
		speed = move_toward(speed, 2.6 if gone < 7.0 else 4.6, 1.3 * delta)
		place.set("speed", speed)
		var way := c.global_position.direction_to(out)
		c.rotation.y = rotate_toward(c.rotation.y, atan2(-way.x, -way.z), 0.75 * delta * minf(1.0, speed / 1.6))
		c.global_position += -c.global_basis.z * speed * delta
		c.global_position.y = lerpf(c.global_position.y, float((place.get("rnl") as Object).call("surface_at", c.global_position.x, c.global_position.z)), 1.0 - exp(-6.0 * delta))
		guide.global_position = place.call("seat", 1)
		guide.rotation = Vector3(0, c.rotation.y + PI, 0)
		guide.clip(&"sit")
		cam = get_viewport().get_camera_3d()
		var far := _far(c.global_position)
		if Cinematic.filming() or far > 60.0 or far > 16.0 and cam != null and not cam.is_position_in_frustum(c.global_position + Vector3(0, 1.5, 0)):
			break
		await get_tree().process_frame
	_leaving = false
	if bool(place.get("inside")) or mode != "":
		return
	place.set("speed", 0.0)
	c.visible = false
	if is_instance_valid(guide):
		guide.visible = false
	_back()


func _roll(secs_: float, to: float) -> void:
	Cinematic.cue(self).tween_property(place, "speed", to, secs_).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## A shot that rides with the coach, both ends in its own measure.
func _aboard(from: Vector3, to: Vector3, look: Vector3, time: float, fov: float) -> Dictionary:
	var c: Node3D = place.get("coach")
	var eye := Node3D.new()
	c.add_child(eye)
	eye.position = from
	if from != to:
		eye.create_tween().tween_property(eye, "position", to, time + 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var at_ := Node3D.new()
	c.add_child(at_)
	at_.position = look
	for n: Node3D in [eye, at_]:
		n.create_tween().tween_callback(n.queue_free).set_delay(time + 5.0)
	return {"from": Vector3.ZERO, "to": Vector3.ZERO, "follow": eye, "look_node": at_, "look_height": 0.0, "time": time, "fov": fov, "dof_amount": 0.0}


var _letter: Node3D
func _ride_out() -> void:
	_busy = true
	mode = "ride"
	set_flag("gala_met")
	falls = 0
	_said.clear()
	_asked_bar = false
	guide.stop()
	_seated = [guide]
	_aboard_all(true)
	place.set("speed", 0.0)
	var first := not again()
	_letter = GameProps.make(&"ga_letter")
	var c: Node3D = place.get("coach")
	c.add_child(_letter)
	_letter.position = Vector3(-0.42, 2.45, 0.02)
	_letter.rotation = Vector3(0.1, -PI * 0.5 + 0.35, 0.06)
	_letter.scale = Vector3.ONE * 0.6
	_letter.visible = first
	var shots: Array = []
	if first:
		# Standing still: the curtains come first.
		shots.append_array([
			{"time": 3.8, "setup": func() -> Dictionary: return _aboard(Vector3(-3.7, 2.9, 0.5), Vector3(-3.3, 2.85, 0.35), Vector3(0, 2.35, 0.0), 3.8, 42.0), "call": func() -> void:
				guide.express(&"grin", 0.0)
				after(0.5, func() -> void: say(guide, "invite", _or("An invitation. To the palace, darling!", "An invitation! To the palace!")))},
			{"time": 3.8, "setup": func() -> Dictionary: return _aboard(Vector3(2.0, 2.85, 1.35), Vector3(1.75, 2.8, 1.15), Vector3(0.12, 2.62, -0.35), 3.8, 38.0), "call": func() -> void:
				say(guide, "one", _or("It does say \"for one\".", "It says \"for one\".")) if not steward() else say(guide, "two", "And yours came with it. On gold.")
				after(2.2, func() -> void: guide.express(&"smug", 0.2))},
			{"time": 4.4, "setup": func() -> Dictionary: return _aboard(Vector3(-2.2, 2.85, -1.2), Vector3(-1.95, 2.8, -1.05), Vector3(0.0, 2.6, 0.35), 4.4, 42.0), "call": func() -> void:
				_letter.visible = false
				say(guide, "still", _or("So hold still. I need the curtains.", "Hold still. Mind the needle."))
				after(1.4, func() -> void: snd("sew", player.global_position, 0.0))
				after(2.5, func() -> void:
					_dress()
					_wear_face(&"oh")
					snd("pop", player.global_position, 0.0))},
		])
	shots.append({"from": _road(3.0, -8.0, 2.2), "to": _road(5.0, -7.4, 1.9), "look_node": c, "look_height": 2.1, "time": 4.6, "fov": 46.0, "call": func() -> void:
		_dress()
		_roll(3.2, 3.6)
		if sunset != null:
			# She goes along with it as far as she can, and sits down.
			sunset.global_position = _road(4.6, -3.4)
			sunset.face(_road(20.0, -3.4))
			sunset.clip(&"trot")
			sunset.glide([_road(11.0, -3.4)], 2.4).tween_callback(func() -> void: sunset.clip(&"sit") if sunset != null else null)
		snd("coach", c.global_position, -2.0, 14.0)
		after(0.5, func() -> void:
			guide.express(&"grin", 0.1)
			if first:
				say(guide, "lady", _or("There. Lady Lampshade.", "There! Lady Lampshade."))
			else:
				say(guide, "again", _or("Again, darling! They asked for the hat.", "They asked for the hat again.")))})
	shots.append_array([
		{"time": 7.0, "setup": func() -> Dictionary:
			_over_there()
			return {"from": place.call("at", 34.0, 122.0, 15.0), "to": place.call("at", 25.0, 108.0, 9.0), "look": place.call("at", 0.0, 40.0, 10.0), "look_to": place.call("at", 0.0, 34.0, 9.0), "fov": 56.0, "dof_amount": 0.0}, "call": func() -> void:
				snd("bell", place.call("at", 0, 60, 20), 2.0, 60.0)},
		{"time": 5.0, "setup": func() -> Dictionary: return _aboard(Vector3(-2.2, 3.5, 4.6), Vector3(-1.6, 3.3, 4.0), Vector3(0.4, 3.9, -8.0), 5.0, 60.0), "call": func() -> void:
			if first:
				# What she wants of it.
				say(guide, "made", "If the royal box asks who made it, say me.")},
	])
	await film(shots)
	if _letter != null:
		_letter.queue_free()
		_letter = null
	_over_there()
	_arrive()


## The palace up and the valley away, all in the cut.
func _over_there() -> void:
	if bool(place.get("inside")):
		return
	place.call("build_all")
	place.call("be_inside", true)
	place.call("go", &"court")
	_dress()
	var c: Node3D = place.get("coach")
	c.global_position = place.call("at", 0.0, 98.0)
	c.rotation = Vector3.ZERO
	place.set("speed", 2.4)
	_play("waltz_far", -7.0)
	_fill_court()


func _arrive() -> void:
	place.set("speed", 0.0)
	_aboard_all(false)
	_seated.clear()
	var c: Node3D = place.get("coach")
	c.global_position = place.call("at", 0.0, 74.0)
	c.rotation = Vector3.ZERO
	place.call("_solid_coach", true)
	(player.get_node(^"Visuals") as Node3D).rotation = Vector3.ZERO
	_you(1.2, 64.6, 0.0, 30.0)
	_put(guide, -1.4, 61.0, 0.0, 30.0)
	mode = "court"
	_goal = place.call("at", 0.0, 34.0)
	_busy = false
	bark(guide, "arrive", _or("Chin up. Walk like it's yours.", "Just walk like you live here."))


# --- the forecourt -------------------------------------------------------------------------------------------------

func _fill_court() -> void:
	_nopony()
	var rows := [[-5.4, 48.0, 0.0, CZ()], [-6.6, 45.6, 0.0, CZ()], [6.2, 47.6, 0.0, CZ()], [7.4, 45.0, 4.0, 48.0], [-3.8, 37.0, 0.0, 28.0], [-5.6, 36.0, -3.0, 38.0], [4.2, 36.4, 0.0, 28.0], [9.0, 38.6, 5.0, 36.0], [-12.0, 50.0, -5.0, 47.0], [11.6, 51.0, 6.0, 47.0]]
	for i in rows.size():
		crowd.call("stand", i, rows[i][0], rows[i][1], Vector2(rows[i][2], rows[i][3]))
	_put(guards[0], -2.7, 29.0, -2.4, 40.0)
	_put(guards[1], 2.7, 29.0, 2.4, 40.0)


func CZ() -> float:
	return place.get("CZ")


const COURT_SAYS := [[0, "Is that a hat?"], [2, "It's THIS season's hat."], [4, "One simply sparkles tonight."], [6, "Somepony said a lamp got in."], [8, "Seven colors! It never runs dry."], [9, "WHEREVER did you get that hat?"]]
const COURT_GRAY := [[0, "It used to do colors."], [2, "I like your hat."], [4, "Do I look tired?"], [6, "Nopony's sure if we dance."], [8, "It's only water now."]]


func _court(delta: float) -> void:
	_lead(delta)
	var q: Vector2 = place.call("here")
	for r: Array in (COURT_GRAY if gray() else COURT_SAYS):
		var n: Node3D = (crowd.get("who") as Array)[r[0]]
		if not _said.has(r[1]) and n.global_position.distance_to(player.global_position) < 5.2 and _t > 0.0:
			_said[r[1]] = true
			_t = -2.2
			crowd.call("bark", r[0], r[1])
	if q.y < 34.4 and absf(q.x) < 5.0:
		_at_the_door()


## The doorkeeper has a list, and you are not on it.
func _at_the_door() -> void:
	_busy = true
	mode = "door"
	var g := guards[0]
	_you(1.5, 32.6, -1.6, 28.6)
	_put(guide, -0.3, 32.4, -2.6, 29.0)
	g.face(guide.global_position)
	var list := GameProps.make(&"ga_list")
	_cues.add_child(list)
	list.global_position = place.call("at", -3.35, 30.0, 0.72)
	list.rotation = Vector3(-0.2, 0.25, 0)
	var shots: Array = []
	if again():
		shots = [face_shot(g, 0.5, 2.3, 2.6, func() -> void:
			g.express(&"happy", 0.0)
			say(g, "back", "Lady Lampshade! We hoped."))]
	elif steward():
		shots = [
			face_shot(g, 0.5, 2.3, 3.4, func() -> void: say(g, "top", "You're at the top of the list.")),
			{"from": place.call("at", 0.3, 34.8, 1.9), "to": place.call("at", 0.2, 34.2, 1.8), "look": place.call("at", 0.0, 27.0, 1.6), "time": 3.9, "fov": 50.0, "call": func() -> void:
				for x in guards:
					Crowd.manner(x, "down", 3.0)
				snd("copy_down", g.global_position, 0.0)
				after(0.8, func() -> void:
					guide.express(&"oh", 0.1)
					say(guide, "top2", "Goodness. What did you do?"))},
		]
	else:
		shots = [
			face_shot(g, 0.5, 2.3, 2.6, func() -> void: say(g, "names", "Names.")),
			face_shot(guide, -0.5, 2.1, 3.6, func() -> void:
				guide.express(&"happy", 0.0)
				say(guide, "names", _or("Rarity. And Lady Lampshade.", "It's me. And Lady Lampshade."))),
			{"from": place.call("at", -2.9, 32.2, 1.5), "to": place.call("at", -3.0, 31.9, 1.35), "look": place.call("at", -3.2, 30.0, 1.0), "look_to": place.call("at", -3.25, 30.0, 0.55), "time": 3.4, "fov": 38.0, "call": func() -> void:
				say(g, "nolady", "There is no Lady Lampshade.")},
			face_shot(guide, -0.5, 1.9, 2.6, func() -> void:
				guide.express(&"deadpan", 0.0)
				say(guide, "thereis", "There is now.")),
			face_shot(g, 0.5, 2.3, 2.6, func() -> void:
				g.express(&"oh", 0.1)
				after(1.0, func() -> void:
					g.express(&"happy", 0.3)
					say(g, "mylady", "...My lady."))),
		]
	await film(shots, true)
	list.queue_free()
	if again() or steward():
		_into_hall()
		return
	# He bows. You had better.
	_you(0.0, 32.4, 0.0, 28.0)
	_put(guide, -2.4, 33.2, 0.0, 29.0)
	_put(g, 0.0, 28.9, 0.0, 34.0)
	_hold_you(true)
	_lens(place.call("at", 5.0, 33.0, 2.1), place.call("at", 0.0, 31.1, 1.55), 54.0)
	bark(guide, "copy", "Do what he does. Smile!")
	_t = -2.4
	var you: Node3D = manners.call("you")
	var list_: Array[Dictionary] = []
	for r: Array in [[0.0, "down"], [2.4, "up"], [4.8, "down"], [6.0, "laugh"]]:
		list_.append(MannersScript.note(float(r[0]) + 1.5, r[1], [[g, float(r[0])]]))
	manners.set("free", false)
	manners.set("teach", 7)
	manners.set("limit", 99)
	manners.set("on_good", Callable())
	manners.call("begin", list_, func() -> float: return _t)
	await manners.ended
	manners.set("limit", 5)
	crowd.call("stare", null)
	Crowd.manner(guards[1], "down", 1.6)
	Crowd.manner(g, "down", 1.6)
	you.get_viewport()
	await secs(1.2)
	_into_hall()


# --- the receiving line ---------------------------------------------------------------------------------------------

## Where they stand in it: x, and z from the first to you, and her after you.
const LINE_X := -2.6
const LINE_Z: Array[float] = [16.6, 14.5, 12.4, 10.3, 8.2]
const YOU_Z := 6.1
const ROUNDS := [
	[0.62, [[0.0, "down"], [1.9, "up"], [3.8, "down"], [5.7, "laugh"]]],
	[0.50, [[0.0, "down"], [1.0, "up"], [2.8, "left"], [4.2, "right"], [5.6, "down"], [6.6, "laugh"]]],
	[0.40, [[0.0, "left"], [0.8, "right"], [1.6, "down"], [3.2, "up"], [4.0, "down"], [5.2, "right"], [6.0, "left"], [7.2, "down"], [8.0, "laugh"]]],
]


## A scene skipped before its cut: the room is not up yet. Puts it up; true if there is still somepony to put in it.
func _short_of(to: StringName) -> bool:
	if place.get("room") == to:
		return false
	place.call("go", to)
	return true


func _into_hall() -> void:
	_hold_you(false)
	_busy = true
	var door := func(k: float) -> void: place.call("open_door", "hall_front", k)
	await film([
		{"from": place.call("at", 0.6, 38.4, 2.8), "to": place.call("at", 0.3, 36.2, 2.6), "look": place.call("at", 0.0, 26.0, 2.4), "time": 2.6, "fov": 50.0, "call": func() -> void:
			snd("fanfare", place.call("at", 0.0, 27.0, 3.0), -4.0, 16.0)
			_you(0.4, 31.4, 0.0, 20.0)
			_put(guide, -1.0, 31.0, 0.0, 20.0)},
		{"time": 5.2, "setup": func() -> Dictionary:
			place.call("go", &"hall")
			door.call(0.0)
			_fill_hall()
			return {"from": place.call("at", 3.4, 24.6, 3.0), "to": place.call("at", 4.4, 21.0, 2.7), "look": place.call("at", -2.0, 8.0, 2.4), "look_to": place.call("at", -2.6, 6.0, 1.6), "fov": 58.0}, "call": func() -> void:
				if not again():
					after(0.6, func() -> void: say(guide, "line", _or("The receiving line. Do as they do.", "It's a line. Do what they do."))),
			},
		face_shot(prince, 0.5, 2.3, 3.2, func() -> void:
			prince.express(&"smug", 0.0)
			say(prince, _or3("charmed", "charmed_list", "charmed_gray"), _or3("Charmed. Charmed. Charmed.", "Ah! Our farmer. After you.", "Charmed. Is it... dim in here?"))),
	], true)
	if _short_of(&"hall"):
		door.call(0.0)
		_fill_hall()
	mode = "hall"
	_round = 0 if not again() else 2
	_go_round(true)


## The one for tonight: as it was, on the Steward's side of things, or with the color gone.
func _or3(plain: String, theirs: String, dull: String) -> String:
	return dull if gray() else theirs if steward() else plain


func _fill_hall() -> void:
	_nopony()
	for i in LINE_Z.size():
		crowd.call("stand", i, LINE_X, LINE_Z[i], Vector2(8.0, LINE_Z[i]))
	var rest := [[-7.0, 18.6], [-6.8, 15.0], [-7.2, 11.4], [-6.9, 6.6], [-7.0, 3.4], [6.6, 22.6], [-7.0, 22.4]]
	for i in rest.size():
		crowd.call("stand", 5 + i, rest[i][0], rest[i][1], Vector2(0.0, 9.0))
	_put(prince, -0.2, 1.6, -2.0, 7.0)
	_put(guide, LINE_X, YOU_Z - 2.2, 8.0, YOU_Z - 2.2)
	_you(LINE_X, YOU_Z, 8.0, YOU_Z)


func _go_round(first: bool) -> void:
	_fill_hall()
	_hold_you(true)
	_lens(place.call("at", 7.9, 11.0, 2.3), place.call("at", LINE_X, 10.4, 1.5), 42.5)
	_play("waltz_far", -9.0)
	_t = -1.6 if not first else -2.2
	var step: float = ROUNDS[_round][0]
	var list: Array[Dictionary] = []
	for r: Array in ROUNDS[_round][1]:
		var path := []
		for i in LINE_Z.size():
			path.append([(crowd.get("who") as Array)[i], float(r[0]) + i * step])
		list.append(MannersScript.note(float(r[0]) + LINE_Z.size() * step, r[1], path))
	manners.set("free", steward())
	manners.set("teach", 9)
	manners.set("limit", 4)
	manners.set("on_good", func(n: Dictionary) -> void:
		after(0.35, func() -> void: Crowd.manner(guide, MannersScript.seen(guide, n.id), 0.6))
		if n.id == "laugh":
			crowd.call("all", "laugh", 0.9))
	if not manners.is_connected("ended", _round_done):
		manners.connect("ended", _round_done)
		manners.connect("thrown", _thrown)
	manners.call("begin", list, func() -> float: return _t, not first)
	_busy = false


func _round_done() -> void:
	if mode == "dance":
		_danced()
		return
	if mode != "hall":
		return
	_round += 1
	if _round < ROUNDS.size() and not (steward() and _round >= 2):
		prince.express(&"smug", 0.1)
		Bark.pop(prince, ["Again! Quicker!", "And now, properly."][_round - 1] if not steward() else "Marvelous. Again!", 2.0)
		snd("claps", prince.global_position, -9.0, 14.0)
		_busy = true
		await secs(1.7)
		if mode == "hall":
			_go_round(false)
		return
	_busy = true
	set_flag("gala_hall")
	manners.set("heads", 0)
	crowd.call("stare", null)
	_hold_you(false)
	await film([
		{"from": place.call("at", 1.5, 3.0, 1.9), "to": place.call("at", 1.2, 3.3, 1.8), "look": place.call("at", -1.5, 6.4, 1.4), "time": 3.4, "fov": 46.0, "call": func() -> void:
			prince.global_position = place.call("at", -0.4, 6.7)
			prince.face(player.global_position)
			Crowd.manner(prince, "down", 2.2)
			say(prince, _or3("enchanted", "enchanted_list", "enchanted"), _or3("ENCHANTED. Whoever you are.", "ENCHANTED. As we all are.", "ENCHANTED. Whoever you are."))
			snd("claps", prince.global_position, -4.0, 14.0)},
		face_shot(guide, 0.4, 2.0, 3.4, func() -> void:
			prince.visible = false
			guide.express(&"grin", 0.1)
			say(guide, "ball", _or("You're a natural! Come, the ballroom.", "It worked! Come on, the ballroom."))),
	], true)
	_into_ball()


# --- the ballroom -------------------------------------------------------------------------------------------------------

func BZ() -> float:
	return place.get("BZ")


func _into_ball() -> void:
	_busy = true
	await film([
		{"from": place.call("at", 0.6, 8.0, 2.8), "to": place.call("at", 0.3, 6.0, 2.6), "look": place.call("at", 0.0, -4.0, 2.2), "time": 1.8, "fov": 50.0, "call": func() -> void:
			var tw := Cinematic.cue(self)
			tw.tween_method(func(k: float) -> void: place.call("open_door", "hall_ball", k), 0.0, 0.35, 1.8)
			_you(0.3, 1.2, 0.0, -8.0)
			_put(guide, -1.1, 0.8, 0.0, -8.0)},
		{"time": 6.0, "setup": func() -> Dictionary:
			place.call("go", &"ball")
			_fill_ball()
			_play("waltz", -4.0)
			return {"from": place.call("at", 7.0, -8.6, 7.6), "to": place.call("at", 4.0, -9.4, 4.4), "look": place.call("at", -1.0, BZ() - 3.0, 3.0), "look_to": place.call("at", -1.0, BZ(), 1.6), "fov": 62.0}, "call": func() -> void:
				if gray():
					after(1.2, func() -> void: say(guide, "pale", "Oh. They're all so pale."))
				else:
					after(1.2, func() -> void: say(guide, "color", _or("Look at them. The COLOR, darling!", "Have you ever seen such colors?")))},
	])
	place.call("open_door", "hall_ball", 0.0)
	if _short_of(&"ball"):
		_fill_ball()
		_play("waltz", -4.0)
	_to_ball()


func _to_ball() -> void:
	mode = "ball"
	_you(0.4, -8.6, 0.0, BZ())
	_busy = false
	_t = 0.0
	hint("Find somepony to dance with")


const WALL := [[12.6, -9.6, 0.0, -22.0], [11.0, -8.4, 0.0, -22.0], [13.0, -31.0, 0.0, -24.0], [-11.6, -35.6, 0.0, -24.0], [11.6, -36.0, 0.0, -24.0], [-9.4, -8.2, 0.0, -22.0]]
func _fill_ball() -> void:
	_nopony()
	if again() and _evening() == "crash":
		crash.stand()
	crowd.set("music_at", _bar_clock)
	crowd.set("couples", 3)
	crowd.set("round_r", 7.0)
	for i in 12:
		(crowd.get("who") as Array)[i].visible = true
	for i in WALL.size():
		crowd.call("stand", 6 + i, WALL[i][0], WALL[i][1], Vector2(WALL[i][2], WALL[i][3]))
	var bar: Vector2 = place.get("BAR")
	_put(dame, bar.x + 2.0, bar.y, bar.x, bar.y)
	_put(guide, -3.4, -8.2, -9.0, -9.0)
	guide.express(&"grin", 0.0)
	if again():
		_partner = prince
		_put(prince, 3.0, -11.4, 0.0, -8.0)
	else:
		_partner = her
		_put(her, -12.6, BZ() - 0.9, 0.0, BZ() + 4.0, &"sit")
		her.express(&"deadpan", 0.0)
		if gray():
			her.express(&"happy", 0.0)
		_put(prince, 4.4, -8.4, 0.0, BZ())


const BALL_SAYS := [[6, "I'm taken, dear.", "You ask. I've forgotten how."], [8, "With a LAMP?", "I don't mind lamps."], [9, "My card is full. It's gold.", "My card's blank now."], [11, "Try the wall. Next to the plant.", "By the plant. She's gray too."]]
func _ball(_delta: float) -> void:
	for r: Array in BALL_SAYS:
		var n: Node3D = (crowd.get("who") as Array)[r[0]]
		if not again() and not _said.has(r[1]) and n.global_position.distance_to(player.global_position) < 3.6 and _t > 0.0:
			_said[r[1]] = true
			_t = -2.0
			crowd.call("bark", r[0], r[2] if gray() else r[1])
	if again():
		if not _said.has("prince"):
			_said["prince"] = true
			Bark.pop(prince, "Lady Lampshade. You may.", 3.0)
		return
	if not _asked_bar and dame.global_position.distance_to(player.global_position) < 5.0:
		_at_the_bar()
	elif her.global_position.distance_to(player.global_position) < 5.5 and not _said.has("her"):
		_said["her"] = true
		Bark.pop(her, "I'm not here." if not gray() else "I match, for once.", 2.6)


## Seven little jars, a sun on each lid.
func _at_the_bar() -> void:
	_asked_bar = true
	_busy = true
	var bar: Vector2 = place.get("BAR")
	_put(dame, bar.x + 2.1, bar.y + 1.3, bar.x, bar.y + 0.9)
	_you(bar.x + 5.0, bar.y + 3.0, bar.x + 2.0, bar.y + 1.2)
	if not gray():
		Folk.edges(dame.body, 0.8)
	var jar: Vector3 = place.call("at", bar.x + 0.55, bar.y - 0.4, 1.5)
	await film([
		{"from": place.call("at", bar.x + 4.9, bar.y - 2.4, 1.9), "to": place.call("at", bar.x + 4.3, bar.y - 2.0, 1.8), "look": place.call("at", bar.x + 1.0, bar.y + 0.5, 1.5), "time": 3.4, "fov": 44.0, "call": func() -> void:
			hush(true)},
		{"from": jar + Vector3(1.7, 0.6, -1.2), "to": jar + Vector3(1.3, 0.46, -0.9), "look": jar, "time": 2.8, "fov": 34.0, "call": func() -> void:
			snd("jar", jar, 0.0)},
		face_shot(dame, -0.8, 1.8, 5.0, func() -> void:
			dame.face(place.call("at", bar.x + 5.0, bar.y - 0.6))
			dame.express(&"shy", 0.0)
			if gray():
				say(dame, "plain", "I'd forgotten. This is what I look like.")
				after(2.4, func() -> void: dame.express(&"happy", 0.6))
				return
			for i in 3:
				after(0.5 + 0.7 * i, func() -> void:
					snd("dab", dame.global_position, 0.0)
					Folk.edges(dame.body, [0.5, 0.2, 0.0][i]))
			after(2.4, func() -> void:
				snd("shine", dame.global_position, -2.0)
				dame.express(&"happy", 0.1)
				say(dame, "color", "One must keep one's color up."))),
	])
	hush(false)
	_busy = false


func _ask() -> void:
	_busy = true
	if again():
		_dance(0)
		return
	_you(-9.5, BZ() - 0.2, -12.6, BZ() - 0.9)
	her.face(player.global_position)
	await film([
		{"from": place.call("at", -9.6, BZ() + 3.0, 1.7), "to": place.call("at", -9.9, BZ() + 2.7, 1.6), "look": place.call("at", -11.4, BZ() - 0.6, 1.2), "time": 2.8, "fov": 44.0, "call": func() -> void:
			after(0.5, func() -> void:
				her.express(&"oh", 0.1)
				say(her, "me", "Me?"))},
		face_shot(her, 1.0, 1.5, 3.8, func() -> void:
			her.express(&"deadpan", 0.2)
			say(her, _or3("touch", "touch_list", "touch_gray"), _or3("They keep offering to touch me up.", "They said somepony would come for me.", "Nopony's offered to touch me up. All night."))),
		face_shot(her, -1.0, 1.4, 3.0, func() -> void:
			her.express(&"shy", 0.2)
			say(her, "gray", "I like gray.")),
		# (From beside her: straight before you the lens stood in her glasses, for she is that near.)
		_your_face(1.25, 1.35, 2.6, func() -> void:
			_wear_face(&"happy")
			Crowd.manner(manners.call("you"), "down", 1.4)),
		face_shot(her, 0.95, 1.6, 3.2, func() -> void:
			her.clip(&"idle")
			her.express(&"happy", 0.4)
			say(her, "one", "One waltz. I count out loud.")),
	], true)
	_dance(0)


# --- the waltz ------------------------------------------------------------------------------------------------------------

## Every bar of it: what to do, and on which of its beats. Another each evening.
static func figure(evening: int, from_bar: int) -> Array:
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 4100 + evening * 17
	var last := ""
	for b in range(2, 47):
		var ids := ["left", "right", "down", "up"] if b >= 6 or evening > 0 else ["left", "right"]
		var beats := []
		if b in LAUGHS:
			out.append([b * 3.0 + 1.0, "laugh"])
			continue
		if b + 1 in LAUGHS or b in [12, 28, 40]:
			beats = [0.0]
		elif b < 11:
			beats = [0.0] if b % 2 == 0 or b > 6 else []
		elif b < 27:
			beats = [0.0, 2.0] if b % 2 else [0.0]
		elif b < 39:
			beats = [0.0, 1.0] if b % 4 == 1 else [0.0, 2.0] if b % 2 else [0.0]
		else:
			beats = [0.0, 1.0, 2.0] if b == 44 else [0.0, 2.0]
		for q: float in beats:
			var id: String = ids[rng.randi() % ids.size()]
			while id == last:
				id = ids[rng.randi() % ids.size()]
			last = id
			out.append([b * 3.0 + q, id])
	out.append([141.0, "down"])
	return out.filter(func(r: Array) -> bool: return float(r[0]) >= (from_bar + 1.0) * 3.0)


var _orbit := 0.0
var _drift := Vector3.ZERO
var _slide := Vector3.ZERO
func _dance(from_bar: int) -> void:
	_busy = true
	mode = "dance"
	_from_bar = from_bar
	_drift = Vector3.ZERO
	_slide = Vector3.ZERO
	_partner.stop()
	_partner.visible = true
	_partner.clip(&"idle")
	_partner.express(&"happy" if _partner == her else &"smug", 0.2)
	crowd.set("couples", 4)
	crowd.set("round_r", 9.4)
	_put(guide, 2.4, -7.6, 0.0, BZ())
	if _partner == her:
		_put(prince, 3.0, BZ() - 6.4, 0.0, BZ())
	_you(0.0, BZ() + 0.75, 0.0, BZ() - 0.75)
	_hold_you(true)
	_orbit = 0.0
	_lens(place.call("at", 0.0, BZ() + 9.0, 3.2), place.call("at", 0.0, BZ(), 1.3), 46.0)
	_play("waltz", 0.0, from_bar * BAR)
	_t = from_bar * BAR
	var list: Array[Dictionary] = []
	for r: Array in figure(int(val("gala_n", 0)), from_bar):
		var at_ := float(r[0]) * BEAT
		var shows: Node3D = prince if r[1] == "laugh" else _partner
		list.append(MannersScript.note(at_, r[1], [[shows, at_ - (1.5 if from_bar < 12 else 1.2)]]))
	manners.set("free", steward() and not again())
	manners.set("teach", 6 if not again() else 0)
	manners.set("limit", 6)
	manners.set("on_good", _stepped)
	if not manners.is_connected("ended", _round_done):
		manners.connect("ended", _round_done)
		manners.connect("thrown", _thrown)
	manners.call("begin", list, _bar_clock)
	_busy = false


func _bar_clock() -> float:
	return _t


func _stepped(n: Dictionary) -> void:
	var cam := get_viewport().get_camera_3d()
	var side := cam.global_basis.x
	side.y = 0.0
	var out := side.cross(Vector3.UP)
	match String(n.id):
		"left":
			_slide = -side * 1.5
		"right":
			_slide = side * 1.5
		"up":
			_slide = out * 1.0
		"down":
			_slide = -out * 1.0
		"laugh":
			crowd.call("all", "laugh", 1.1)
			_partner.express(&"laugh", 0.1)
			after(1.1, func() -> void: _partner.express(&"happy", 0.2))
	if _partner == her and int(manners.get("run")) % 6 == 5:
		Bark.pop(her, ["One, two, three.", "Four. No. One.", "You're good at this.", "Don't look down.", "Is this fun? It might be."][int(manners.get("good")) / 6 % 5], 1.8)


## The two of you, round each other a quarter turn a bar, and gliding where the last step took you.
func _dance_step(delta: float) -> void:
	_drift = _drift.lerp(_slide, 1.0 - exp(-4.0 * delta))
	_slide = _slide.lerp(Vector3.ZERO, 1.0 - exp(-0.5 * delta))
	var bar := _t / BAR
	var a := (floorf(bar) + smoothstep(0.0, 0.7, fposmod(bar, 1.0))) * PI * 0.25
	if roundi(bar) in LAUGHS:
		a = roundi(bar) * PI * 0.25
	var mid: Vector3 = (place.call("at", 0.0, BZ()) as Vector3) + _drift
	var off := Vector3(cos(a), 0, sin(a)) * 1.2
	var up := Vector3(0, 0.05 * absf(sin(PI * _t / BEAT)), 0)
	player.global_position = mid + off + up
	player.velocity = Vector3.ZERO
	player.call("reset_tick_blend")
	(player.get_node(^"Visuals") as Node3D).rotation.y = atan2(off.x, off.z)
	_partner.global_position = mid - off + up
	_partner.rotation.y = atan2(-off.x, -off.z)
	if _cam != null:
		_orbit += delta * 0.09
		var r := lerpf(6.6, 5.4, 0.5 + 0.5 * sin(_orbit * 1.7))
		_cam.global_position = mid * 0.5 + (place.call("at", 0.0, BZ()) as Vector3) * 0.5 + Vector3(sin(sin(_orbit) * 0.7) * r, 2.5, cos(sin(_orbit) * 0.7) * r)
		_cam.look_at(mid + Vector3(0, 1.35, 0))


func _danced() -> void:
	_busy = true
	set_flag("gala_ball")
	manners.set("heads", 0)
	crowd.call("stare", null)
	_hold_you(false)
	crowd.set("couples", 0)
	var mid: Vector3 = place.call("at", 0.0, BZ())
	_you(0.9, BZ(), 0.0, BZ() + 8.0)
	_put(_partner, -0.9, BZ(), 0.0, BZ() + 8.0)
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		crowd.call("stand", i, cos(a) * 5.4, BZ() + sin(a) * 5.0 - 1.0, Vector2(0.0, BZ()))
	_put(guide, 5.6, BZ() + 4.6, 0.0, BZ())
	var shots: Array = [
		{"from": mid + Vector3(1.4, 2.2, 7.4), "to": mid + Vector3(0.4, 1.8, 5.4), "look": mid + Vector3(0, 1.2, 0), "time": 4.4, "fov": 46.0, "call": func() -> void:
			snd("claps", mid, 2.0, 20.0)
			crowd.call("all", "down", 1.8, 0.04, mid)
			_partner.express(&"grin" if _partner == her else &"smug", 0.1)
			after(0.4, func() -> void:
				if _partner == her:
					say(her, "none", "Nopony fell over. Usually I do.")
				else:
					say(prince, "who", "I was magnificent. You were there."))},
	]
	if again():
		await film(shots, true)
		hush(false)
		match _evening():
			"smooze":
				await smooze.play()
			"dark":
				await lamps.play()
			"crash":
				await crash.play()
			"sit":
				await sitting.play()
			_:
				_you(1.4, -12.6, 0.0, -9.0)
				_put(guide, 0.0, -9.6, 1.4, -12.6)
		_no_lens()
		_gift()
		return
	shots.append_array([
		face_shot(prince, 0.5, 2.3, 2.6, func() -> void:
			_put(prince, 4.4, BZ() + 3.0, 0.0, BZ())
			prince.express(&"oh", 0.0)
			say(prince, _or3("whois", "whois_list", "whois"), _or3("Who IS that lampshade?", "That is OUR lampshade.", "Who IS that lampshade?"))),
	])
	if not gray():
		shots.append_array(_the_thread())
	await film(shots, true)
	hush(false)
	_into_garden()


## What there is after the dance, the evenings you are asked back.
static func evening(n: int, dull: bool, dark: bool, sat: bool, crashed := true, oozed := true) -> String:
	if dull or n < 1:
		return ""
	return "smooze" if not oozed else "dark" if not dark else "crash" if not crashed else "sit" if not sat else ""


func _evening() -> String:
	return evening(int(val("gala_n", 0)), gray(), flag("gala_dark"), flag("gala_sat"), flag("gala_crash"), flag("gala_smooze"))


## Everypony loves the dress. Rarity made it herself, of thread she bought in town.
func _the_thread() -> Array:
	var jar := GameProps.make(&"ga_jar")
	_cues.add_child(jar)
	GameProps.tint(jar, Color("ff6fb0"))
	var spool := GameProps.make(&"rr_spool")
	_cues.add_child(spool)
	GameProps.tint(spool, Color("ff8fc4"))
	var at_: Vector3 = place.call("at", 13.0, BZ() + 2.0, 1.02)
	jar.global_position = at_ + Vector3(-0.2, 0, 0.30)
	jar.rotation.y = -PI * 0.5
	spool.global_position = at_ + Vector3(-0.2, 0, -0.25)
	spool.scale = Vector3.ONE * 0.4
	return [
		{"from": place.call("at", 8.2, BZ() + 5.4, 1.8), "to": place.call("at", 8.6, BZ() + 5.0, 1.7), "look": place.call("at", 10.9, BZ() + 2.0, 1.3), "time": 4.0, "fov": 46.0, "call": func() -> void:
			_put(guide, 11.2, BZ() + 2.8, 10.6, BZ() + 0.6)
			_put(dame, 10.4, BZ() + 0.6, 11.2, BZ() + 2.8)
			dame.express(&"grin", 0.0)
			guide.express(&"grin", 0.0)
			say(dame, "dress", "That dress! What DO you dye it with?")},
		face_shot(guide, -1.0, 1.5, 3.6, func() -> void:
			say(guide, "thread", "Oh, the thread simply comes like that.")),
		{"from": at_ + Vector3(-1.9, 0.75, 0.1), "to": at_ + Vector3(-1.35, 0.55, 0.05), "look": at_ + Vector3(-0.2, 0.18, 0), "time": 4.0, "fov": 32.0, "call": func() -> void:
			hush(true)
			guide.visible = false
			dame.visible = false
			snd("jar", at_, 0.0)},
		# (From the side: she looks at the table, and before her the lens stood in the cupcakes.)
		face_shot(guide, 1.5, 0.75, 5.0, func() -> void:
			guide.visible = true
			jar.visible = false
			spool.visible = false
			guide.face(at_)
			guide.express(&"happy", 0.0)
			after(1.6, func() -> void: guide.express(&"shy", 0.9))
			after(3.0, func() -> void:
				guide.express(&"happy", 0.5)
				say(guide, "how", "...How lovely."))),
	]


# --- the garden ---------------------------------------------------------------------------------------------------------------

func GZ() -> float:
	return place.get("GZ")


func _into_garden() -> void:
	_busy = true
	_play("waltz_far", -8.0)
	await film([
		{"time": 5.4, "setup": func() -> Dictionary:
			place.call("go", &"garden")
			_fill_garden()
			return {"from": place.call("at", 8.0, GZ() + 23.5, 8.0), "to": place.call("at", 5.0, GZ() + 22.0, 5.6), "look": place.call("at", 0.0, GZ() - 14.0, 4.0), "fov": 60.0}, "call": func() -> void:
				after(0.8, func() -> void: say(guide, "garden", _or("And that, darling, is the royal box.", "That's the royal box. The real one.")))},
		{"time": 5.4, "setup": func() -> Dictionary:
			var p := (crowd.get("who") as Array)[0] as Node3D
			p.global_position = place.call("at", 1.6, GZ() + 21.4)
			crowd.call("stand", 0, 1.6, GZ() + 21.4, Vector2(-0.6, GZ() + 23.0))
			_you(-0.6, GZ() + 23.0, 1.6, GZ() + 21.4)
			var f := p.global_position + Vector3(0, 1.55, 0)
			return {"from": place.call("at", 0.75, GZ() + 24.3, 1.75), "to": place.call("at", 0.85, GZ() + 23.9, 1.7), "look": f + Vector3(-0.5, 0, 0.35), "fov": 40.0}, "call": func() -> void:
				var g0: Node3D = (crowd.get("who") as Array)[0]
				if gray():
					after(0.3, func() -> void: guest_say("farm_gray", "Sunny Acres? Was that... you?"))
				else:
					after(0.3, func() -> void: guest_say("farm", "Sunny Acres! You're our FAVORITE."))
					Crowd.face(g0, &"grin")
					after(2.6, func() -> void:
						# They all look round, and all of them are smiling.
						hush(true)
						crowd.call("stare", player)
						for n: Node3D in crowd.get("who"):
							Crowd.face(n, &"grin"))},
		{"time": 3.4, "setup": func() -> Dictionary:
			hush(false)
			crowd.call("stare", null)
			_put(prince, -2.8, GZ() + 20.6, -0.6, GZ() + 23.0)
			return {"from": place.call("at", -2.1, GZ() + 23.6, 1.8), "to": place.call("at", -2.15, GZ() + 23.2, 1.75), "look": place.call("at", -2.35, GZ() + 21.1, 1.55), "fov": 42.0}, "call": func() -> void:
				prince.express(&"smug", 0.0)
				say(prince, "cake", "You, with the lamp. Cake. To the box.")},
		{"from": place.call("at", -2.6, GZ() + 19.8, 1.9), "to": place.call("at", -2.8, GZ() + 19.4, 2.0), "look": place.call("at", -0.6, GZ() + 23.0, 1.5), "look_to": place.call("at", -0.6, GZ() + 23.0, 1.75), "time": 2.8, "fov": 46.0, "call": func() -> void:
			prince.visible = false
			(crowd.get("who") as Array)[0].visible = false
			_you(-0.6, GZ() + 23.0, 1.2, GZ() + 21.0)
			after(0.35, func() -> void:
				cake.call("load")
				RumpBounce.kick_on(player.get_node(^"Visuals"), 0.6)
				_wear_face(&"oh"))},
	])
	hush(false)
	if _short_of(&"garden"):
		_fill_garden()
	prince.visible = false
	(crowd.get("who") as Array)[0].visible = false
	crowd.call("stare", null)
	if int(cake.get("left")) == 0 or (cake.get("_tiers") as Array).is_empty():
		cake.call("load")
	_to_garden(0)


func guest_say(key: String, text: String) -> void:
	var p := (crowd.get("who") as Array)[0] as Node3D
	var body: Node3D = p.get_child(0)
	Cinematic.shared(get_tree()).line(text, &"")
	PonyActing.attach(body).say(2.2)
	var path := "res://assets/audio/voice/proof/guest/gala_%s.wav" % key
	if ResourceLoader.exists(path):
		var v := AudioStreamPlayer.new()
		v.stream = load(path)
		v.bus = &"Voice"
		add_child(v)
		v.play()
		v.finished.connect(v.queue_free)


## Between the hedges they walk up and down, and you with a cake.
func _fill_garden() -> void:
	_nopony()
	var g := GZ()
	crowd.call("stroll", [[2, Vector2(-10.6, g + 12.8), Vector2(10.6, g + 12.8), 5.6, 0.1], [3, Vector2(10.6, g + 10.2), Vector2(-10.6, g + 10.2), 6.4, 0.5],
		[4, Vector2(-10.6, g + 6.9), Vector2(10.6, g + 6.9), 5.0, 0.7], [5, Vector2(10.6, g + 4.2), Vector2(-10.6, g + 4.2), 5.8, 0.2],
		[6, Vector2(-10.6, g + 0.6), Vector2(10.6, g + 0.6), 5.2, 0.4], [7, Vector2(10.6, g - 2.6), Vector2(-10.6, g - 2.6), 4.6, 0.9]])
	var rest := [[1, 3.4, g + 20.2, 0.0, g + 23.0], [8, -6.4, g + 19.0, -2.0, g + 22.0], [9, 7.0, g + 19.2, 2.0, g + 22.0], [10, -9.0, g - 9.6, 0.0, g - 20.0], [11, 9.6, g - 10.2, 0.0, g - 20.0], [0, 1.6, g + 21.4, 0.0, g + 24.0]]
	for r: Array in rest:
		crowd.call("stand", r[0], r[1], r[2], Vector2(r[3], r[4]))
	_put(guards[0], -4.6, g - 9.6, -4.0, g)
	_put(guards[1], 4.6, g - 9.6, 4.0, g)
	_put(celestia, -1.4, place.get("BOX_Z") - 0.6, 0.0, g)
	_put(luna, float((place.get("MOON") as Vector3).x) + 2.2, g, 60.0, g)
	_put(guide, -4.6, g + 21.6, 0.0, g + 22.0)
	if not again():
		_put(her, -3.4, g + 23.9, 0.0, g)
		her.express(&"happy", 0.0)


func _to_garden(from: int) -> void:
	mode = "garden"
	var z := GZ() + 22.4
	if from > 0:
		var row: Array = (place.get("ROWS") as Array)[from - 1]
		_you(row[1], float(row[0]) - 1.6, row[1], float(row[0]) - 8.0)
	else:
		_you(0.0, z, 0.0, GZ())
	cake.call("begin", from)
	_busy = false
	hint("Up to the royal box. Mind the cake.")
	if from == 0:
		bark(her if not again() else guide, "tower", "It leans when you do.")


func delivered(tiers: int) -> void:
	_busy = true
	await _royal(tiers)


## Out of it by the great portrait.
func dropped() -> void:
	_thrown()


# --- the royal box ----------------------------------------------------------------------------------------------------------------

const NUMBERS := ["None", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine", "Ten", "Eleven", "Twelve", "Thirteen", "Fourteen", "Fifteen", "Sixteen", "Seventeen", "Eighteen", "Nineteen", "Twenty"]


func _royal(tiers: int) -> void:
	var bz: float = place.get("BOX_Z")
	var c := celestia
	_put(c, -0.2, bz + 0.4, 0.4, bz + 6.0)
	c.express(&"happy", 0.0)
	_you(0.3, bz + 4.2, -0.2, bz)
	_put(her, 4.7, bz + 4.3, 0.4, bz + 1.0)
	_put(guide, -3.4, bz + 5.3, 0.0, bz)
	her.express(&"shy", 0.0)
	guide.express(&"oh", 0.0)
	cake.call("set_down", place.call("at", 2.6, bz + 2.6))
	crowd.set("lanes", [])
	for i in 10:
		(crowd.get("who") as Array)[i].visible = false
	var you: Vector3 = place.call("at", 0.3, bz + 4.2)
	var her_at: Vector3 = place.call("at", -0.2, bz + 0.4)
	var n := sent()
	var count: String = "None yet? No hurry." if n == 0 else "One, so far. I remember her." if n == 1 else "%s. I know every name." % (NUMBERS[n] if n < NUMBERS.size() else str(n))
	var key := "none" if n == 0 else "one" if n == 1 else "n_%d" % n
	var hum := _loop("grace", her_at, -3.0)
	var lock := _lock()
	var tail: Array = []
	var end: Array = []
	if gray():
		tail = [
			face_shot(c, 1.7, 2.7, 4.0, func() -> void:
				c.express(&"happy", 0.0)
				say(c, "you", "It was you, then.")),
			face_shot(c, -1.8, 2.5, 5.0, func() -> void:
				c.express(&"sad", 0.6)
				say(c, "quiet", "It's quiet in here now. I'd forgotten.")),
			face_shot(c, 1.5, 2.2, 5.4, func() -> void:
				c.express(&"sad", 0.0)
				say(c, "names", "I did know every name. It isn't much.")),
		]
	else:
		tail = [
			face_shot(c, 1.7, 2.7, 4.2, func() -> void:
				say(c, "there", "There you are. I did hope you'd come.")),
			# She is very large, and she bends right down to you.
			{"from": you + Vector3(2.5, 0.9, 0.7), "to": you + Vector3(2.2, 0.85, 0.5), "look": her_at + Vector3(0.1, 2.5, 1.6), "look_to": her_at + Vector3(0.1, 2.0, 2.0), "time": 4.4, "fov": 58.0, "call": func() -> void:
				c.body.create_tween().tween_property(c.body, "rotation:x", -0.20, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				after(0.9, func() -> void: say(c, "count", "You've been sending them to us."))},
			face_shot(c, -1.7, 2.3, 4.4, func() -> void:
				hush(true)
				c.express(&"happy", 0.0)
				say(c, key, count)),
			face_shot(c, 1.4, 1.9, 4.6, func() -> void:
				c.express(&"shy", 0.4)
				say(c, "thanks", "Thank you. I do mean it.")),
			# One lock of it has gone gray, and there is a jar for that.
			{"time": 4.8, "setup": func() -> Dictionary:
				var p: Vector3 = c.face_point()
				return {"from": p + Vector3(1.9, 0.5, 1.9), "to": p + Vector3(1.7, 0.45, 1.6), "look": p + Vector3(0.1, 0.1, -0.1), "fov": 34.0}, "call": func() -> void:
					box.lay()
					for m in lock:
						m.material_override = Folk.gray_palette()
					after(1.0, func() -> void: say(c, "reach", "Would you? I can never reach."))},
			{"time": 4.0, "setup": func() -> Dictionary:
				var p := box.jar_at()
				return {"from": p + Vector3(1.3, 0.55, 1.9), "to": p + Vector3(1.0, 0.45, 1.5), "look": p + Vector3(0, 0.12, 0), "fov": 36.0}, "call": func() -> void:
					hush(false)
					c.body.rotation.x = 0.0
					snd("jar", box.jar_at(), 0.0)
					after(1.0, func() -> void: say(c, "purse", "There's a purse in it for you."))},
		]
		end = [
			face_shot(her, 0.5, 2.1, 4.2, func() -> void:
				her.express(&"worried", 0.4)
				_put(her, 4.7, bz + 4.3, 0.4, bz + 1.0)
				_put(guide, -3.4, bz + 5.3, 0.0, bz)
				after(0.4, func() -> void: say(c, "her", "And Moondancer. We kept your place.") if not steward() else say(c, "herto", "Take Moondancer. You know where she goes."))),
			{"from": place.call("at", 3.4, bz + 7.4, 2.4), "to": place.call("at", 4.0, bz + 8.4, 2.6), "look": place.call("at", 0.0, bz + 2.0, 2.0), "time": 4.4, "fov": 48.0, "call": func() -> void:
				hush(false)
				c.express(&"happy", 0.2)
				say(c, "short", "Enjoy it. Evenings are so short.") if tiers < 5 else say(c, "whole", "And the cake, whole! What a gift.")},
			face_shot(guide, -0.5, 2.0, 4.2, func() -> void:
				# What she came for.
				guide.express(&"happy", 0.0)
				after(1.4, func() -> void: guide.express(&"sad", 0.8))
				after(2.0, func() -> void: say(guide, "asked", "...She never asked who made it."))),
		]
	var shots: Array = [
		{"from": place.call("at", -5.0, bz + 13.0, 3.0), "to": place.call("at", -1.6, bz + 10.4, 2.2), "look": place.call("at", 0.0, bz, 4.4), "look_to": place.call("at", 0.0, bz, 3.4), "time": 5.4, "fov": 56.0, "call": func() -> void:
			snd("fanfare", her_at, -3.0, 24.0)
			quiet(true)
			Crowd.manner(guards[0], "down", 4.0)
			Crowd.manner(guards[1], "down", 4.0)},
	]
	shots.append_array(tail)
	if not gray():
		await film(shots)
		hush(false)
		c.body.rotation.x = 0.0
		await box.play()
		shots = end
	# And over there, all by herself, is somepony else.
	var moon: Vector3 = luna.global_position
	shots.append({"from": place.call("at", 15.6, GZ() - 0.8, 3.4), "to": place.call("at", 18.4, GZ() - 0.5, 2.9), "look": moon + Vector3(0, 1.8, 0), "time": 5.0, "fov": 44.0, "call": func() -> void:
		luna.face(player.global_position)
		luna.express(&"deadpan", 0.0)
		snd("moon", moon, 0.0, 30.0)})
	await film(shots)
	hum.queue_free()
	hush(false)
	c.body.rotation.x = 0.0
	for m in lock:
		m.material_override = Folk.gray_palette() if gray() or flag("gala_jar") and not flag("gala_dab") else null
	_after_box()


func _lock() -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for m: MeshInstance3D in celestia.body.find_children("Lock", "MeshInstance3D", true, false):
		out.append(m)
	return out


func _after_box() -> void:
	mode = "after"
	var bz: float = place.get("BOX_Z")
	(place.get("gate") as StaticBody3D).collision_layer = 0
	_put(guide, -1.6, bz + 10.6, 1.0, bz + 9.0)
	_put(her, 0.6, bz + 11.4, 1.0, bz + 9.0)
	_you(1.6, bz + 9.6, 0.0, GZ())
	celestia.face(place.call("at", 0.0, GZ()))
	var g := GZ()
	crowd.call("stroll", [[4, Vector2(-10.6, g - 1.2), Vector2(2.0, g - 1.2), 4.4, 0.7], [7, Vector2(9.6, g - 7.4), Vector2(-9.6, g - 7.4), 6.6, 0.2]])
	crowd.call("stand", 1, 5.0, g - 12.0, Vector2(9.6, g - 10.2))
	_t = 0.0
	_busy = false
	bark(guide, "enough", _or("Home, I think. When you like.", "Home. Whenever you like."))
	if not flag("gala_luna"):
		hint("Somepony is out on the balcony")


## Not dancing. Nopony asks her.
func _with_luna() -> void:
	_said["luna"] = true
	_busy = true
	var m: Vector3 = place.get("MOON")
	_put(luna, m.x + 2.4, m.z, m.x + 20.0, m.z)
	_you(m.x + 2.2, m.z + 1.9, m.x + 20.0, m.z + 0.6)
	var first := not flag("gala_luna")
	var jar := GameProps.make(&"ga_jar_moon")
	_cues.add_child(jar)
	jar.visible = false
	var hold: Vector3 = place.call("at", m.x + 3.2, m.z + 1.0, 1.35)
	jar.global_position = hold
	var shots: Array = [
		{"from": place.call("at", m.x - 4.4, m.z + 2.6, 2.3), "to": place.call("at", m.x - 3.4, m.z + 2.2, 2.2), "look": place.call("at", m.x + 4.0, m.z + 0.9, 1.9), "time": 5.0, "fov": 50.0, "call": func() -> void:
			hush(true)
			snd("moon", luna.global_position, 0.0, 20.0)
			after(1.6, func() -> void: say(luna, "count" if first else "back", "You count when you dance. So did I." if first else "You came back out here. Few do."))},
	]
	if first:
		shots.append_array([
			face_shot(luna, -0.6, 3.0, 4.4, func() -> void:
				luna.express(&"sad", 0.5)
				say(luna, "stars" if not gray() else "stars_gray", "There are too many lamps now. For stars." if not gray() else "Look. You can see them again.")),
			{"from": hold + Vector3(2.0, 0.45, 0.35), "to": hold + Vector3(1.6, 0.4, 0.25), "look": hold + Vector3(0, 0.2, 0), "time": 4.8, "fov": 36.0, "call": func() -> void:
				jar.visible = true
				snd("jar", hold, 0.0)
				jar.create_tween().tween_property(jar, "global_position", hold + Vector3(0, 0.12, 0.2), 4.0)
				after(0.7, func() -> void: say(luna, "empty", "This one is empty. I keep it that way."))},
			face_shot(luna, 0.6, 2.9, 5.0, func() -> void:
				jar.visible = false
				luna.express(&"shy", 0.4)
				say(luna, "night", "I'm up at night. If you ever need a lamp out.")),
		])
	await film(shots)
	jar.queue_free()
	hush(false)
	if first:
		set_flag("gala_luna")
		hint("Luna's jar. There is nothing in it.")
	luna.express(&"neutral", 0.3)
	_busy = false


# --- thrown out ----------------------------------------------------------------------------------------------------------------------

func _thrown() -> void:
	_busy = true
	var was := mode
	mode = "out"
	manners.call("stop")
	cake.call("stop")
	_music.stop()
	var way: String = WAYS[falls % WAYS.size()]
	var extra: StringName = EXTRAS[mini(falls, EXTRAS.size() - 1)]
	var says: String = EXTRA_SAYS[mini(falls, EXTRA_SAYS.size() - 1)]
	falls += 1
	_hold_you(false)
	var p := player.global_position
	crowd.call("stare", player)
	_wear_face(&"oh")
	if was == "dance":
		_partner.visible = false
	var g := guards[0]
	g.visible = true
	var turn := Basis(Vector3.UP, (player.get_node(^"Visuals") as Node3D).global_rotation.y)
	var ahead := -turn.z
	var aside := turn.x
	g.global_position = p - aside * 1.5 + ahead * 0.3
	g.face(p)
	var room_was: StringName = place.get("room")
	var basket: Vector2 = place.get("BASKET")
	var z: float = (place.get("WAYS") as Dictionary)[way]
	var out_h: float = {"chute": 3.3, "catflap": 0.2, "cuckoo": 5.0, "portrait": 1.2}[way]
	var eye := Node3D.new()
	_cues.add_child(eye)
	await film([
		{"from": p + ahead * 3.6 + aside * 1.3 + Vector3(0, 1.8, 0), "to": p + ahead * 3.0 + aside * 1.0 + Vector3(0, 1.7, 0), "look": p + Vector3(0, 1.45, 0) - aside * 0.4, "time": 2.6, "fov": 46.0, "call": func() -> void:
			snd("scratch", p, 0.0, 16.0)
			g.express(&"deadpan", 0.0)
			after(0.9, func() -> void: say(g, "way", "This way out, my lady."))},
		{"time": 3.4, "setup": func() -> Dictionary:
			place.call("go", &"yard")
			crowd.call("stare", null)
			for n: Node3D in crowd.get("who"):
				n.visible = false
			player.visible = false
			_put(guide, basket.x + 0.6, basket.y + 3.4, basket.x, basket.y)
			eye.global_position = place.call("at", -10.6, (z + basket.y) * 0.5, maxf(out_h, 1.6) * 0.8)
			return {"from": place.call("at", -21.0, 14.4, 2.6), "to": place.call("at", -20.6, 14.0, 2.5), "look": place.call("at", -10.6, (z + basket.y) * 0.5, maxf(out_h, 1.6) * 0.8), "look_node": eye, "look_height": 0.0, "fov": 58.0}, "call": func() -> void:
				# From the door, and with her into the basket.
				var tw := eye.create_tween()
				tw.tween_interval(0.5)
				tw.tween_property(eye, "global_position", eye.global_position.lerp(place.call("at", basket.x + 1.2, basket.y + 1.0, 1.4), 0.75), 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				_fly_out(way, z, out_h, basket)},
		{"time": 3.8, "setup": func() -> Dictionary:
			return {"from": place.call("at", basket.x - 2.8, basket.y + 2.0, 2.4), "to": place.call("at", basket.x - 2.4, basket.y + 1.8, 2.3), "look": place.call("at", basket.x + 0.25, basket.y + 0.9, 2.5), "fov": 63.0}, "call": func() -> void:
				guide.express(&"happy", 0.0)
				snd("sew", player.global_position, 0.0)
				after(0.7, func() -> void:
					snd("pop", player.global_position, 0.0)
					wear(extra))
				say(guide, "extra_%d" % mini(falls - 1, 3), says)},
	], true)
	eye.queue_free()
	player.visible = true
	(player.get_node(^"Visuals") as Node3D).rotation = Vector3.ZERO
	wear(extra)
	crowd.call("stare", null)
	place.call("go", room_was)
	match was:
		"hall":
			mode = "hall"
			_go_round(true)
		"dance":
			_fill_ball()
			_dance(_from_bar)
		"garden":
			_fill_garden()
			_no_lens()
			_play("waltz_far", -8.0)
			cake.call("load")
			_to_garden(int(cake.get("row")))


func _fly_out(way: String, z: float, high: float, basket: Vector2) -> void:
	var d: Node3D = (place.get("ways") as Dictionary)[way]
	var flap: Array[Node3D] = []
	for id: String in ["Flap", "Canvas", "Left", "Right"]:
		var n := d.find_child(id, true, false) as Node3D
		if n != null:
			flap.append(n)
	snd({"chute": "slide", "catflap": "flap", "cuckoo": "cuckoo", "portrait": "swing"}[way], d.global_position, 0.0, 14.0)
	var axis := Vector3(1, 0, 0) if way in ["chute", "catflap"] else Vector3(0, 1, 0)
	for n in flap:
		var by := -1.5 if n.name == "Left" or way in ["chute", "catflap", "portrait"] else 1.5
		var was := n.rotation
		var tw := n.create_tween()
		tw.tween_interval(0.35)
		tw.tween_property(n, "rotation", was + axis * by, 0.18)
		tw.tween_interval(1.2)
		tw.tween_property(n, "rotation", was, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	var from: Vector3 = place.call("at", -10.2, z, high)
	var to: Vector3 = place.call("at", basket.x, basket.y, 1.15)
	after(0.45, func() -> void:
		player.visible = true
		your_clip(&"jump")
		ranch.call("_place_player", from, PI * 0.5))
	var fly := create_tween()
	fly.tween_interval(0.46)
	fly.tween_method(func(k: float) -> void:
		player.global_position = from.lerp(to, k) + Vector3(0, sin(PI * k) * 1.5, 0)
		player.call("reset_tick_blend")
		(player.get_node(^"Visuals") as Node3D).rotation = Vector3(k * TAU, PI * 0.5, 0), 0.0, 1.0, 0.85)
	fly.tween_callback(func() -> void:
		(player.get_node(^"Visuals") as Node3D).rotation = Vector3(0, PI * 0.8, 0)
		snd("flump", to, 2.0, 14.0)
		your_clip(&"sit")
		_wear_face(&"dazed_goofy")
		RumpBounce.kick_on(player.get_node(^"Visuals"), 0.8))
	_timers.append(fly)


# --- home --------------------------------------------------------------------------------------------------------------------------------

func _gift() -> void:
	var had: int = val("gala_gifts", 0)
	(ranch.get("_economy") as Object).call("grant", BITS)
	hint("+%d bits" % BITS)
	# Presents are for whoever is good about the color.
	var short := flag("gala_jar")
	if had < GIFTS.size() and not short:
		set_val("gala_gifts", had + 1)
		Decor.add(_story() as Story, GIFTS[had])
	mode = "after"
	_busy = false
	if short:
		bark(guide, "short", "No presents. They're one jar short.")
	else:
		bark(guide, "gift" if had < GIFTS.size() else "same", "They've sent something home for you." if had < GIFTS.size() else "Same again in three nights?")


## Lady Lampshade, and Lady Lampshade.
func _leave() -> void:
	_busy = true
	cake.call("stop")
	mode = "home"
	if again():
		_ride_home()
		return
	_music.stop()
	_play("waltz_far", -10.0)
	place.call("go", &"court")
	_nopony()
	var g := guards[0]
	_put(g, -1.6, 29.6, 0.0, 33.0)
	_put(guards[1], 2.7, 29.0, 2.4, 40.0)
	_put(guide, 0.6, 32.2, -1.6, 29.6)
	_you(1.9, 33.0, 2.0, 40.0)
	_put(her, 3.4, 32.4, 2.4, 40.0)
	var list := GameProps.make(&"ga_list")
	_cues.add_child(list)
	list.global_position = place.call("at", -2.55, 30.1, 0.72)
	list.rotation = Vector3(-0.2, 0.3, 0)
	if not steward():
		Folk.put_on(her.body, &"ga_shade")
		Folk.put_on(her.body, &"ga_boa")
		await film([
			face_shot(g, -0.5, 2.3, 4.0, func() -> void:
				g.express(&"deadpan", 0.0)
				say(g, "stays" if not gray() else "stays_gray", "Moondancer stays. It's on the list." if not gray() else "The list says Moondancer stays.")),
			face_shot(guide, -0.5, 2.0, 3.8, func() -> void:
				guide.express(&"happy", 0.0)
				say(guide, "sister", "Naturally. This is her ladyship's sister.")),
			{"from": place.call("at", 2.0, 37.4, 1.5), "to": place.call("at", 1.9, 36.8, 1.45), "look": place.call("at", 1.9, 32.0, 1.35), "time": 3.6, "fov": 44.0, "call": func() -> void:
				her.express(&"deadpan", 0.0)
				say(g, "two", "There are two Lady Lampshades?")},
			face_shot(guide, 0.5, 1.8, 2.6, func() -> void:
				guide.express(&"deadpan", 0.0)
				say(guide, "now", "There are now.")),
			{"from": place.call("at", -3.4, 34.0, 1.9), "to": place.call("at", -3.6, 34.6, 2.0), "look": place.call("at", 1.0, 34.0, 1.3), "time": 4.0, "fov": 48.0, "call": func() -> void:
				Crowd.manner(g, "down", 2.4)
				say(g, "ladies", "...My ladies.")
				for r: Array in [[guide, 0.2, 48.0], [her, 2.0, 46.0]]:
					(r[0] as StageActor).clip(&"trot")
					(r[0] as StageActor).face(place.call("at", r[1], r[2]))
					(r[0] as StageActor).glide([place.call("at", r[1], r[2])], 5.0)},
		], true)
		Folk.take_off(her.body, &"ga_shade")
		Folk.take_off(her.body, &"ga_boa")
	list.queue_free()
	_ride_home()


func _ride_home() -> void:
	var c: Node3D = place.get("coach")
	place.call("go", &"court")
	_nopony()
	c.global_position = place.call("at", 0.0, 78.0)
	c.rotation = Vector3(0, PI, 0)
	guide.stop()
	_seated = [guide]
	if not again():
		her.visible = true
		her.stop()
		_seated = [her, guide]
	_aboard_all(true)
	place.set("speed", 3.0)
	var shots: Array = [
		{"from": place.call("at", -9.0, 92.0, 4.0), "to": place.call("at", -10.0, 95.0, 4.6), "look_node": c, "look_height": 2.4, "time": 4.6, "fov": 50.0, "call": func() -> void:
			snd("coach", c.global_position, -2.0, 14.0)
			_music.create_tween().tween_property(_music, "volume_db", -34.0, 6.0)},
	]
	if not again():
		shots.append_array([
			{"time": 5.0, "setup": func() -> Dictionary: return _aboard(Vector3(-2.5, 2.9, 1.1), Vector3(-2.25, 2.85, 0.9), Vector3(-0.42, 2.58, -0.35), 5.0, 38.0), "call": func() -> void:
				her.express(&"shy", 0.0)
				after(0.8, func() -> void: say(her, _or3("road", "road_list", "road"), _or3("I'd never seen the road back.", "Is it far? They wouldn't say.", "I'd never seen the road back.")))},
		])
		if guide.id == &"rarity" and not gray():
			# She smiles all the way home.
			shots.append({"time": 6.6, "setup": func() -> Dictionary: return _aboard(Vector3(2.45, 2.9, 1.2), Vector3(2.2, 2.85, 1.05), Vector3(0.52, 2.62, -0.35), 6.6, 36.0), "call": func() -> void:
				# She rides backward: at a trot the wind puts her mane over her face.
				place.set("speed", 0.35)
				guide.express(&"happy", 0.0)
				after(2.6, func() -> void: guide.express(&"shy", 1.2))
				after(4.0, func() -> void:
					guide.express(&"happy", 0.8)
					say(guide, "evening", "What a lovely evening."))})
	shots.append({"time": 5.2, "setup": func() -> Dictionary:
		_back_there()
		# (From the front of the road: from the side of it the pump stands right before the lens.)
		return {"from": _road(0.4, -4.8, 2.4), "to": _road(-0.8, -4.4, 2.1), "look_node": c, "look_height": 1.9, "fov": 46.0}, "call": func() -> void:
			snd("coach", c.global_position, -4.0, 14.0)})
	await film(shots, true)
	_back_there()
	_home()


## The valley again, and the coach coming in along the road.
func _back_there() -> void:
	if not bool(place.get("inside")):
		return
	place.call("be_inside", false)
	_music.stop()
	var c: Node3D = place.get("coach")
	c.global_position = _road(16.0, 0.0)
	c.rotation = Vector3(0, atan2((place.get("LEAVE") as Vector2).x, (place.get("LEAVE") as Vector2).y), 0)
	place.set("speed", 3.6)
	create_tween().tween_property(place, "speed", 0.0, 4.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)


func _home() -> void:
	place.set("speed", 0.0)
	_aboard_all(false)
	_seated.clear()
	(player.get_node(^"Visuals") as Node3D).rotation = Vector3.ZERO
	_undress()
	var first := not again()
	set_val("gala_day", _day)
	set_val("gala_n", int(val("gala_n", 0)) + 1)
	set_flag("gala_done")
	mode = ""
	var c: Node3D = place.get("coach")
	place.call("_solid_coach", false)
	var you := _road(0.0, -3.4, 0.1)
	her.visible = false
	if c.visible and not (first and _sunset_may()):
		# It sets you down and goes on with her: it does not go out like a lamp.
		ranch.call("_place_player", you, yaw_to(you, c.global_position))
		_coach_goes()
	else:
		c.visible = false
		ranch.call("_place_player", you, yaw_to(you, _road(0.0, -12.0)))
		guide.visible = false
		_back()
	if first:
		(ranch.get("_economy") as Object).call("grant", BITS)
		if flag("gala_dab"):
			# Her purse.
			(ranch.get("_economy") as Object).call("grant", BITS)
		hint("+%d bits" % (BITS * 2 if flag("gala_dab") else BITS))
	if flag("gala_jar"):
		Decor.add(_story() as Story, &"gala_lamp")
	if ranch.has_method("_build_decor"):
		ranch.call("_build_decor")
	if first and _sunset_may():
		await _meeting(true)
	_no_lens()
	_busy = false
	if first:
		_give_her()


func _give_her() -> void:
	if _busy or bool(place.get("inside")) or flag("gala_hers"):
		return
	var hunt: Object = ranch.get("hunt")
	var spawner: Object = ranch.get("spawner")
	if hunt == null or spawner == null or not bool((hunt.get("beam") as Object).call("has_follow_room")):
		return
	# (Her model is read first: 40 ms on the spot. The clock asks again.)
	var data := load("res://data/ponies/moondancer.tres") as PonyData
	if not PonyVisuals.at_hand(data):
		return
	var g: Node3D = spawner.call("spawn_guest", data, {}, player.global_position + Basis(Vector3.UP, (player.get_node(^"Visuals") as Node3D).global_rotation.y) * Vector3(1.8, 0.1, -1.1), 4.0)
	if g == null:
		return
	set_flag("gala_hers")
	if her != null:
		her.visible = false
	Bark.pop(g, "No lamps. Good.", 3.0, HER)
	(func() -> void: hunt.call("_win", g)).call_deferred()


# --- the two of them ------------------------------------------------------------------------------------------------------------------------

var sunset: StageActor
func _sunset_may() -> bool:
	return _is_yours(SUNSET) and not _is_sent(SUNSET) and not flag("gala_sunset")


## If she has seen the knot in the tag's string (the beach: beach_knot), she knows it was not lost, but untied. She
## comes down to see the coach off, and sits where it will come in until it does.
func _sunset_waits() -> void:
	if again() or sunset != null or not flag("beach_knot") or not _sunset_may():
		return
	_away(SUNSET)
	sunset = StageActor.spawn(self, SUNSET, _road(4.6, -3.4))
	sunset.face(_road(0.0, -5.0))
	sunset.clip(&"idle")


## If Sunset came to live here after that evening, or was not home for it: at dusk she is sitting by the
## mail road, where the coach comes in. She does not know why she does.
func _two_of_them() -> void:
	if not flag("gala_done"):
		return
	var may := flag("gala_hers") and _sunset_may() and _is_yours(HER) and _phase == DUSK and not Cinematic.is_playing()
	if not may:
		if sunset != null and not _busy:
			sunset.queue_free()
			sunset = null
			_back()
		return
	if sunset == null and _far(_road(32.0, -4.0)) > 14.0:
		_away(SUNSET)
		sunset = StageActor.spawn(self, SUNSET, _road(32.0, -4.0))
		sunset.face(_road(24.0, -2.0))
		sunset.clip(&"sit")
	elif sunset != null and _far(sunset.global_position) < 8.0:
		_away(HER)
		_busy = true
		await _meeting(false)
		_busy = false


## Nopony says what the tag was for.
func _meeting(off_the_coach: bool) -> void:
	var had := flag("beach_laid")
	var at_her := _road(24.0, -4.0)
	var at_sun := _road(32.0, -4.0)
	var near := _road(28.6, -4.0)
	var wide := _road(28.0, -4.0)
	var knot := had and flag("beach_knot")
	if off_the_coach:
		_away(SUNSET)
	if sunset == null:
		sunset = StageActor.spawn(self, SUNSET, at_sun)
	sunset.global_position = at_sun
	sunset.clip(&"sit")
	sunset.face(at_her)
	sunset.express(&"neutral", 0.0)
	if her == null:
		her = StageActor.spawn(self, HER, at_her)
	her.stop()
	her.visible = true
	her.global_position = at_her
	her.face(at_sun)
	her.clip(&"idle")
	her.express(&"shy", 0.0)
	var you := _road(20.6, -1.6, 0.1)
	ranch.call("_place_player", you, yaw_to(you, near))
	var tag := GameProps.make(&"bch_moon_tag")
	_cues.add_child(tag)
	tag.visible = had
	tag.global_position = at_sun + Vector3(1.0, 0.10, 0.45)
	var side := (_road(0.0, -12.0) - _road(0.0, 0.0)).normalized()
	quiet(true)
	hush(true)
	await film([
		{"from": wide + side * 5.3 + Vector3(0, 2.0, 0), "to": wide + side * 5.0 + Vector3(0, 1.8, 0), "look": wide + Vector3(0, 1.0, 0), "time": 5.0, "fov": 62.0, "call": func() -> void:
			snd("moon", near, -4.0, 20.0)},
		face_shot(sunset, -0.5, 2.2, 5.2, func() -> void:
			after(0.8, func() -> void: sunset.express(&"oh", 0.15))
			after(2.8, func() -> void: sunset.express(&"sad", 1.2))),
		face_shot(her, 0.5, 2.1, 4.6, func() -> void:
			after(0.6, func() -> void:
				if had:
					say(her, "found", "You found my tag.")
				else:
					say(her, "hello", "Hello, Sunset."))),
		{"time": 5.4, "setup": func() -> Dictionary:
			var p := tag.global_position if had else sunset.global_position + Vector3(0, 0.3, 0)
			return {"from": p + side * 2.0 + Vector3(0, 0.95, 0), "to": p + side * 1.7 + Vector3(0, 0.8, 0), "look": p + Vector3(0, 0.1, 0), "fov": 38.0}, "call": func() -> void:
				after(1.0, func() -> void: say(her, "untied" if knot else "balcony" if had else "sea", "I untied it. So you'd know." if knot else "I threw it off a balcony." if had else "I threw their tag in the sea."))},
		# She gets up; she walks the whole of the way.
		{"from": near + side * 5.2 + Vector3(0, 1.5, 0), "to": near + side * 4.2 + Vector3(0, 1.4, 0), "look": near + Vector3(0, 1.1, 0), "time": 6.4, "fov": 44.0, "call": func() -> void:
			sunset.clip(&"walk")
			sunset.face(near)
			sunset.glide([near + (at_sun - near).normalized() * 1.12], 3.0)
			her.clip(&"walk")
			her.glide([near + (at_her - near).normalized() * 1.12], 3.0)
			after(3.0, func() -> void:
				for a: StageActor in [sunset, her]:
					a.clip(&"idle")
					a.express(&"asleep", 0.4)
					# Forehead to forehead.
					Crowd.manner(a, "down", 14.0))},
		{"from": near + side * 3.1 + Vector3(0, 1.45, 0), "to": near + side * 2.7 + Vector3(0, 1.4, 0), "look": near + Vector3(0, 1.3, 0), "time": 5.0, "fov": 38.0, "call": func() -> void:
			after(1.4, func() -> void: say(sunset, "knew" if knot else "late", "I knew. You're late." if knot else "You're late."))},
		{"from": near + side * 4.0 + Vector3(0, 1.7, 0), "to": near + side * 5.4 + Vector3(0, 3.4, 0), "look": near + Vector3(0, 1.3, 0), "time": 6.0, "fov": 52.0, "call": func() -> void:
			after(0.8, func() -> void: say(her, "know", "I know."))},
	])
	hush(false)
	quiet(false)
	tag.queue_free()
	# (Told once it has been seen. Closed in the middle of it, she waits by the road at dusk.)
	set_flag("gala_sunset")
	sunset.queue_free()
	sunset = null
	her.visible = false
	_back()


# --- every frame ------------------------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if player == null:
		return
	if Cinematic.is_playing():
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			_last = cam.global_transform
			_last_fov = cam.fov
	if mode == "dance" and _music.playing:
		# The music's own time, without its steps.
		_t += delta
		var m := _music.get_playback_position() + AudioServer.get_time_since_last_mix()
		if absf(m - _t) > 0.09:
			_t = m
		else:
			_t = lerpf(_t, m, 0.05)
	else:
		_t += delta
	if not bool(place.get("inside")):
		if guide != null and guide.visible and mode == "" and not _leaving and _far(guide.global_position) < 9.0 and not Cinematic.is_playing():
			_turn(guide, player.global_position, 1.0 - exp(-6.0 * delta))
			if not _said.has("road"):
				_said["road"] = true
				guide.express(&"grin", 0.1)
				if (place.get("coach") as Node3D) == null or not (place.get("coach") as Node3D).visible:
					# By day there is only when.
					set_val("gala_told", _day)
					bark(guide, "dusk", _or("Tonight, darling! Right here, at dusk.", "It's tonight! Right here, at dusk."))
				else:
					bark(guide, "road", _or("There you are! Get in, get in!", "Quick, get in! It's tonight!"))
					if sunset != null and not again():
						after(2.6, func() -> void:
							if sunset != null and mode == "":
								Bark.pop(sunset, "Second floor. By the window.", 3.4, SUNSET))
		return
	if _cam != null and bool(manners.get("on")) and not _cam.current and not Cinematic.is_playing():
		_cam.make_current()
	if mode == "dance" and _partner != null and not Cinematic.is_playing():
		_dance_step(delta)
	if _busy or Cinematic.is_playing():
		return
	match mode:
		"box":
			box.run(delta)
		"dark":
			lamps.run(delta)
		"sit":
			sitting.run(delta)
		"crash":
			crash.run(delta)
		"smooze":
			smooze.run(delta)
		"court":
			_court(delta)
		"ball":
			_ball(delta)
		"garden":
			cake.call("run", delta)


var _waits := false


## She goes ahead, and waits for you.
func _lead(delta: float) -> void:
	if guide == null or _goal == Vector3.INF:
		return
	var to := _goal - guide.global_position
	to.y = 0.0
	# Round the fountain, not through it.
	var f: Vector3 = place.call("at", 0.0, CZ())
	var off := guide.global_position - f
	off.y = 0.0
	if off.length() < 5.4 and to.dot(off) < 0.0:
		to = Vector3(-6.0, 0, -1.6)
	var gap := guide.global_position.distance_to(player.global_position)
	# (Slack between stopping and going on, or she does both at every step of yours.)
	_waits = gap > (5.0 if _waits else 7.5)
	if to.length() > 0.5 and not _waits:
		guide.global_position += to.normalized() * minf(5.2 * delta, to.length())
		guide.rotation.y = lerp_angle(guide.rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-8.0 * delta))
		guide.clip(&"trot")
	else:
		guide.clip(&"idle")
		_turn(guide, player.global_position, 1.0 - exp(-5.0 * delta))


static func _turn(n: Node3D, to: Vector3, k: float) -> void:
	var d := to - n.global_position
	if Vector2(d.x, d.z).length() > 0.2:
		n.rotation.y = lerp_angle(n.rotation.y, atan2(-d.x, -d.z), k)


# --- small things --------------------------------------------------------------------------------------------------------------------------------

func _hold_you(on: bool) -> void:
	var hud := ranch.get_node_or_null(^"HUD") as CanvasLayer
	if hud != null:
		hud.visible = not on
	player.set_physics_process(not on)
	player.velocity = Vector3.ZERO
	if on:
		your_clip(&"idle")
	else:
		# A film that comes next takes the camera itself.
		var n := _lens_n
		get_tree().create_timer(0.12, false).timeout.connect(func() -> void:
			if n == _lens_n:
				_no_lens())
		var v := player.get_node(^"Visuals") as Node3D
		var b := _your_body()
		if b != null:
			b.rotation = Vector3.ZERO
			b.position = Vector3.ZERO
		v.rotation = Vector3(0, v.rotation.y, 0)
		player.call("swallow_jump")


var _lens_n := 0
func _lens(from: Vector3, look: Vector3, fov: float) -> void:
	_lens_n += 1
	if _cam == null:
		_cam = Camera3D.new()
		_cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(_cam)
	_cam.global_position = from
	_cam.look_at(look)
	_cam.fov = fov
	_cam.make_current()


func _no_lens() -> void:
	if _cam == null:
		return
	var rig := ranch.get("_rig") as Node
	if _cam.current and rig != null:
		(rig.call("get_camera") as Camera3D).make_current()
	_cam.queue_free()
	_cam = null


## hold: another film comes straight after, so the picture stays where it is till then.
var _last := Transform3D()
var _last_fov := 50.0
func film(shots: Array, hold := false) -> void:
	for s: Dictionary in shots:
		if not s.has("dof"):
			s["dof_amount"] = s.get("dof_amount", 0.0)
	await Cinematic.shared(get_tree()).play(shots, {"freeze": [player], "host": ranch})
	if hold:
		_lens(_last.origin, _last.origin - _last.basis.z, _last_fov)
	else:
		_no_lens()
	for t in _timers:
		if t.is_valid():
			t.kill()
	_timers.clear()
	if hold:
		# A breath, or the next film begins inside the end of this one.
		await get_tree().process_frame


func face_shot(who: StageActor, side: float, back: float, time: float, call: Callable, fov := 36.0) -> Dictionary:
	var first := [false]
	return {"time": time, "fov": fov, "dof": "look", "ease": "hold", "setup": func() -> Dictionary:
		if not first[0]:
			first[0] = true
			call.call()
		var f := who.face_point()
		var b := Basis(Vector3.UP, who.global_rotation.y + PI)
		return {"from": f + b * Vector3(side, 0.06, back), "look": f + b * Vector3(side * -0.06, 0.05, 0)}}


func _your_face(side: float, back: float, time: float, call: Callable) -> Dictionary:
	return {"time": time, "fov": 38.0, "ease": "hold", "setup": func() -> Dictionary:
		call.call()
		var v := player.get_node(^"Visuals") as Node3D
		var f := Folk.point(_your_body(), "eyes")
		var p := v.global_transform * f
		var b := Basis(Vector3.UP, v.global_rotation.y + PI)
		return {"from": p + b * Vector3(side, 0.1, back), "look": p + Vector3(0, 0.05, 0)}}


func _wear_face(id: StringName) -> void:
	var b := _your_body()
	if b != null:
		PonyActing.attach(b).express(id)
		after(2.6, func() -> void: PonyActing.attach(b).express(&"neutral"))


## assets/audio/voice/proof/<id>/gala_<take>.wav; a caption until there is one.
func say(who: StageActor, take: String, text: String) -> void:
	who.speak("%s/gala_%s" % [who.id, take], text, Cinematic.shared(get_tree()))


func bark(who: StageActor, take: String, text: String) -> void:
	Bark.pop(who, text, 3.0)
	var path := "res://assets/audio/voice/proof/%s/gala_%s.wav" % [who.id, take]
	if ResourceLoader.exists(path):
		var v := AudioStreamPlayer3D.new()
		v.stream = load(path)
		v.bus = &"Voice"
		v.unit_size = 9.0
		who.add_child(v)
		v.play()
		v.finished.connect(v.queue_free)
		who.acting.say_line(PonyActing.envelope_of(path))


func hint(text: String) -> void:
	ranch.call("_toast", text)


func secs(s: float) -> void:
	await get_tree().create_timer(s, false).timeout


var _timers: Array[Tween] = []
func after(s: float, f: Callable) -> void:
	var tw := Cinematic.cue(self)
	tw.tween_interval(s)
	tw.tween_callback(f)
	_timers.append(tw)


func _new_cues() -> void:
	if _cues != null:
		_cues.queue_free()
	_cues = Node3D.new()
	add_child(_cues)


## The room holds its breath: the band goes away behind a door.
var _loud := 0.0
func hush(on: bool) -> void:
	var to := -30.0 if on else _loud
	if _music.playing:
		_music.create_tween().tween_property(_music, "volume_db", to, 0.7 if on else 1.4)


func quiet(on: bool) -> void:
	if _dipped == on:
		return
	_dipped = on
	if ranch.has_method("_music_dip"):
		ranch.call("_music_dip", on)


func _play(id: String, db: float, from := 0.0) -> void:
	var s := load("res://assets/audio/scenes/gala/%s.ogg" % id) as AudioStreamOggVorbis
	s.loop = id == "waltz_far"
	_loud = db
	_music.stream = s
	_music.volume_db = db
	_music.play(from)


func your_clip(clip: StringName) -> void:
	var an: AnimationPlayer = player.call("get_animation_player")
	if an != null and an.has_animation(clip) and an.current_animation != clip:
		an.play(clip, 0.1)


static func yaw_to(a: Vector3, b: Vector3) -> float:
	return atan2(-(b.x - a.x), -(b.z - a.z))


func snd(id: String, at_: Vector3, db := 0.0, reach := 9.0, pitch := 0.0) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = load("res://assets/audio/scenes/gala/%s.wav" % id)
	p.volume_db = db
	p.unit_size = reach
	p.max_distance = reach * 8.0
	p.pitch_scale = pitch if pitch > 0.0 else 1.0
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	add_child(p)
	p.global_position = at_
	p.finished.connect(p.queue_free)
	p.play()


func _loop(id: String, at_: Vector3, db: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = load("res://assets/audio/scenes/gala/%s.wav" % id)
	p.volume_db = db
	p.unit_size = 20.0
	p.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	add_child(p)
	p.global_position = at_
	p.finished.connect(p.play)
	p.play()
	return p
