extends Node3D
## THE ONE IN THE GLASS GIVES YOU ONE BACK (docs/AREA_DEPTH.md 4). When the sisters have gone, somepony knocks on
## the inside of the big glass: the last pony you sent away, and she does her very well. It is not her.
##
##   E at the glass: she steps out. She stands in your pen, perfect, and never blinks. There is a gem by her
##     hooves every morning, and the grass round her is a little grayer every morning (gray_valley.gd).
##     Take her with you to the glass, and she goes in again, and the valley has its color back.
##   E at the crystal Spike put down: you buck it at the glass. There was only rock behind it. All it had drunk
##     flies out: Marble has one pink lock from then on, and nothing in the caves goes gray any more, so there
##     are no more gems to wake down there. What is left is a hollow crystal that can hold a color (docs/HEIST.md).
##   The cart: she waits in there.
##
## world/caves_story.gd owns it. In the story: vars caves_copy (NONE to BROKE), caves_who, caves_out_day,
## caves_gem_day, caves_said; flags caves_seen_pen, caves_crystal.

const GameProps := preload("res://world/game_props.gd")
const Pose := preload("res://encounters/smash_pose.gd")
const BarkScript := preload("res://ui/bark.gd")
const RecitalScript := preload("res://world/recital.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const WorldStateScript := preload("res://systems/world_state.gd")

enum { NONE, ASKED, OUT, BACK, BROKE }
const VAR := "caves_copy"
const WHO := "caves_who"
const OUT_DAY := "caves_out_day"
const GEM_DAY := "caves_gem_day"
const SAID := "caves_said"
const SEEN_PEN := "caves_seen_pen"
const CRYSTAL := "caves_crystal"
const PIES: Array[StringName] = [&"maudpie", &"marblepie"]
const MARBLE := &"marblepie"
## Where Spike puts his crystal down (caves_story.gd _find_her), and the big glass.
const GEM := Vector2(-1.9, 186.6)
const GLASS := 195.6
## She stands so far behind it.
const IN := 1.75
const BEHIND := 2.2
const REACH := 2.4
## How far off her pen you see her in it.
const PEN_NEAR := 17.0

var tale: Node3D
var caves: Node3D
var ranch: Node3D
var player: CharacterBody3D
## Her, wherever she is: behind the glass, at your side, in the pen.
var her: StageActor
var follows := false
var _day := 0
var _phase := 0
var _busy := false
var _glass: MeshInstance3D
var _gem: Node3D
var _rock: Array[Node3D] = []
var _pen_gem: Node3D
var _crystal: Node3D
var _solid_: StaticBody3D
var _crumbs := PackedVector3Array()
var _gait := &"idle"
var _spoke := 0.0
var _here := false
var _wait := 0.0
var _visitor: StageActor


func setup(tale_: Node3D) -> void:
	name = "CavesCopy"
	tale = tale_
	caves = tale.get("caves")
	ranch = tale.get("ranch")
	player = tale.get("player")


func _story() -> Object:
	return tale.call("_story")


func val(id: String, d: Variant = 0) -> Variant:
	return _story().call("get_var", id, d) if _story() != null else d


func put_val(id: String, v: Variant) -> void:
	if _story() != null:
		_story().call("set_var", id, v)


func state() -> int:
	return int(val(VAR, NONE))


## The last of those you sent that she can do. Nopony sent: she does the one who sat there all week.
static func pick(sent: Array) -> StringName:
	for i in range(sent.size() - 1, -1, -1):
		var id := StringName(str(sent[i]))
		if not id in PIES and ResourceLoader.exists("res://data/ponies/%s.tres" % id):
			return id
	return MARBLE


## What her standing there costs the valley, as gray_valley.gd counts it.
static func gone_for(days: int) -> float:
	return clampf(0.07 + 0.035 * days, 0.07, 0.5)


static func gem_due(day: int, out_day: int, last: int) -> bool:
	return day > out_day and last < day


static func called(id: StringName) -> String:
	var d := load("res://data/ponies/%s.tres" % id) as PonyData
	return d.display_name if d != null else String(id)


func who() -> StringName:
	return StringName(str(val(WHO, "marblepie")))


func _at(x: float, z: float, up := 0.02) -> Vector3:
	return caves.call("at", x, z, up)


func _color() -> Color:
	return Color(1.0, 0.72, 0.86) if who() == MARBLE else Color(str((RecitalScript.COLORS.get(String(who()), ["f2b8a0", "7a4a8c"]) as Array)[0]))


## What the crystal kept of her: the stronger of coat and mane (and a gray one had a pink bow).
func _kept() -> Color:
	if who() == MARBLE:
		return Color(1.0, 0.5, 0.74)
	var two := (RecitalScript.COLORS.get(String(who()), ["f2b8a0", "7a4a8c"]) as Array).map(func(s: Variant) -> Color: return Color(str(s)))
	var c: Color = two[0] if (two[0] as Color).s >= (two[1] as Color).s else two[1]
	return Color.from_hsv(c.h, clampf(c.s * 1.2, 0.45, 0.85), 0.95) if c.s > 0.12 else Color(1.0, 0.62, 0.8)


# --- in the caves ---------------------------------------------------------------------------------------------

## With the nook (caves_story.gd pieces()).
func lay(big_glass: MeshInstance3D) -> void:
	_glass = big_glass
	if bool(tale.call("found")):
		_put_gem()
	if state() == BROKE:
		_only_rock()


## Spike's, and he is full. It lies where he left it.
func _put_gem() -> void:
	if _gem != null or state() >= BACK:
		return
	_gem = GameProps.make(&"gem_long")
	(caves.get("root") as Node3D).add_child(_gem)
	_gem.global_position = _at(GEM.x, GEM.y, 0.12)
	_gem.rotation = Vector3(PI * 0.5, 0.7, 0.0)
	_gem.scale = Vector3.ONE * 1.25


## The glass is gone, and this is all there was behind it.
func _only_rock() -> void:
	if _glass != null:
		_glass.visible = false
	for a: Array in [[-1.75, 0.66, 0.2], [0.0, 0.72, -0.1], [1.75, 0.66, 0.15]]:
		var n: Node3D = caves.call("put", &"cv_wall_b", a[0], GLASS + 0.75, PI + float(a[2]), a[1], false, -0.4)
		_rock.append(n)
	for k in 7:
		var s: Node3D = caves.call("put", &"cv_step", -2.4 + 0.8 * k, GLASS - 0.45 - 0.3 * (k % 3), k * 1.3, 0.22 + 0.05 * (k % 2), false, 0.02)
		_rock.append(s)


func _make_her(at: Vector3) -> void:
	_drop_her()
	her = StageActor.spawn(self, who(), at)
	her.twin = true
	if her.acting != null:
		# Not once.
		her.acting.blinks = false
	if who() == MARBLE:
		tale.call("_in_color", her, tale.get("MARBLE_WAS"))
	_gait = &"idle"


func _drop_her() -> void:
	if is_instance_valid(her):
		her.queue_free()
	her = null
	if is_instance_valid(_solid_):
		_solid_.queue_free()
	_solid_ = null


func _go(clip: StringName) -> void:
	if _gait != clip and her != null:
		_gait = clip
		her.clip(clip, 0.2)


func _process(delta: float) -> void:
	if player == null or _story() == null:
		return
	if is_instance_valid(her) and not _busy:
		# Nopony else's scene has her in it.
		her.visible = not Cinematic.is_playing()
	if _busy or Cinematic.is_playing():
		return
	if follows and is_instance_valid(her):
		_follow(delta)
	if not bool(caves.get("inside")):
		return
	if not bool(tale.call("found")) or not bool(tale.get("_laid")) or bool(tale.get("_busy")):
		return
	var l: Vector3 = caves.call("local", player.global_position)
	var near := l.z > 184.5
	if state() == NONE and near and player.is_on_floor():
		_wait += delta
		if _wait > 1.6:
			_knock()
	elif state() == ASKED:
		if not near:
			_here = false
			if is_instance_valid(her):
				_drop_her()
			return
		if not is_instance_valid(her):
			_make_her(_at(0.0, GLASS + IN))
		_mind(l, delta)


## She keeps opposite you, and looks at you.
func _mind(l: Vector3, delta: float) -> void:
	var to := _at(clampf(l.x, -1.5, 1.5), GLASS + IN)
	var off := to - her.global_position
	off.y = 0.0
	if off.length() > (0.12 if _gait == &"walk" else 0.6):
		her.global_position += off.normalized() * minf(off.length(), 1.5 * delta)
		her.global_position.y = to.y
		_go(&"walk")
	else:
		_go(&"idle")
	her.face(player.global_position)
	if not _here:
		_here = true
		_spoke = 0.0
	_spoke -= delta
	if _spoke <= 0.0 and l.z > 188.0:
		_spoke = 14.0
		BarkScript.pop(her, "Just open up." if randf() < 0.5 else "I'm right here.", 2.8)


## In the last little room, and nopony else is there now.
func _knock() -> void:
	_busy = true
	tale.set("_busy", true)
	tale.call("clear_nook")
	put_val(WHO, String(pick(ranch.call("_delivered_named_ids") if ranch.has_method("_delivered_named_ids") else [])))
	_put_gem()
	_make_her(_at(2.7, GLASS + IN + 0.6))
	her.visible = false
	her.express(&"happy", 0.0)
	var cin := Cinematic.shared(get_tree())
	ranch.call("_place_player", _at(-1.2, 190.2, 0.05), -PI * 0.5 - 0.2)
	var knock := func() -> void: tale.call("_snd", "heist/knock_1", _at(0.4, GLASS, 1.4), 2.0)
	var hers := called(who())
	var mid := _at(0.0, GLASS + IN)
	await cin.play([
		# What he left on the floor, you, and the glass.
		{"from": _at(-0.8, 184.4, 0.85), "to": _at(-0.75, 184.8, 0.95), "look": _at(-0.7, GLASS, 1.2), "time": 4.4, "fov": 44.0, "with_you": true,
			"call": func() -> void:
				_later(0.7, knock)
				_later(1.15, knock)
				_later(2.0, func() -> void:
					her.visible = true
					her.face(mid)
					her.clip(&"walk")
					her.glide([mid], 1.7)
					_later(1.7, func() -> void:
						her.clip(&"idle", 0.2)
						tale.call("_turn", her, _at(-1.2, 190.2), 0.4)))},
		{"time": 3.4, "fov": 36.0, "ease": "hold",
			"setup": func() -> Dictionary:
				her.global_position = mid
				her.face(_at(-1.2, 190.2))
				her.clip(&"idle", 0.0)
				var f := her.face_point()
				return {"from": f + (_at(-0.5, 192.6) - _at(0.0, GLASS + IN)).normalized() * 2.7 + Vector3.UP * 0.1, "look": f - Vector3.UP * 0.08},
			"call": func() -> void:
				_later(0.5, func() -> void: her.speak("", "Mm-hmm! It's me!" if who() == MARBLE else "It's me! %s!" % hers, cin))},
		{"from": _at(0.3, 187.0, 2.0), "to": _at(0.25, 187.5, 1.9), "look": _at(-0.4, GLASS, 1.15), "time": 3.4, "fov": 42.0, "with_you": true,
			"call": func() -> void:
				_later(0.4, func() -> void: her.speak("", "You can have me back.", cin))},
	], {"freeze": [player], "host": ranch})
	put_val(VAR, ASKED)
	# (No walk of a skipped scene goes on under her.)
	her.glide([her.global_position], 0.01).kill()
	her.visible = true
	her.global_position = mid
	_here = true
	_spoke = 12.0
	tale.set("_busy", false)
	_busy = false
	_toast("Let her out, or buck the crystal at the glass.")


func _toast(words: String) -> void:
	if ranch.has_method("_toast"):
		ranch.call("_toast", words)


## In a scene, and only while it runs: one she skipped has nothing left to do.
func _later(secs: float, f: Callable) -> void:
	var tw := Cinematic.cue(self)
	tw.tween_interval(secs)
	tw.tween_callback(func() -> void:
		if _busy:
			f.call())


## Something goes through it: it rings, and is bright for a moment.
func _ripple() -> void:
	tale.call("_snd", "caves/glass", _at(0.0, GLASS, 1.6), 2.0)
	var m := _glass.material_override as ShaderMaterial
	var was := float(m.get_shader_parameter(&"body"))
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void: m.set_shader_parameter(&"body", k), was, 0.62, 0.22)
	tw.tween_method(func(k: float) -> void: m.set_shader_parameter(&"body", k), 0.62, was, 0.9)


# --- E ----------------------------------------------------------------------------------------------------------

func offer(from: Vector3) -> String:
	if _busy or Cinematic.is_playing() or _story() == null:
		return ""
	var s := state()
	if bool(caves.get("inside")):
		var l: Vector3 = caves.call("local", from)
		if s != ASKED and s != OUT or l.z < 180.0 or not bool(tale.get("_laid")) or s == ASKED and not is_instance_valid(her):
			return ""
		var by_gem := Vector2(l.x, l.z).distance_to(GEM)
		if by_gem < 1.9 and by_gem < Vector2(l.x, l.z).distance_to(tale.get("RIDE")):
			return "buck it at the glass"
		if l.z > GLASS - 2.7 and absf(l.x) < 2.6:
			if s == ASKED:
				return "let her out"
			if follows:
				return "send her back in"
		return ""
	if s == OUT and not follows and is_instance_valid(her) and _flat(from, her.global_position) < REACH:
		return "take the gem" if _pen_gem != null else "take her with you"
	return ""


func use() -> bool:
	match offer(player.global_position):
		"let her out":
			_let_out()
		"send her back in":
			_send_in()
		"buck it at the glass":
			_buck()
		"take the gem":
			_take_gem()
		"take her with you":
			_fetch()
		_:
			return false
	return true


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# --- she comes out ------------------------------------------------------------------------------------------------

func _let_out() -> void:
	_busy = true
	tale.set("_busy", true)
	var cin := Cinematic.shared(get_tree())
	var out := _at(0.7, GLASS - 2.1)
	her.global_position = _at(0.5, GLASS + IN)
	her.face(out)
	ranch.call("_place_player", _at(-1.3, GLASS - 3.3, 0.05), -PI * 0.5 - 0.5)
	await cin.play([
		{"from": _at(-0.1, GLASS - 6.0, 1.8), "to": _at(-0.05, GLASS - 5.6, 1.75), "look": _at(-0.2, GLASS - 0.6, 1.1), "time": 4.0, "fov": 46.0, "with_you": true,
			"call": func() -> void:
				_later(0.6, func() -> void:
					her.clip(&"walk", 0.15)
					her.glide([out], 2.3))
				_later(1.25, _ripple)
				_later(2.9, func() -> void:
					her.clip(&"idle", 0.2)
					tale.call("_turn", her, player.global_position, 0.4))},
		{"time": 3.6, "fov": 32.0, "dof": "look", "ease": "hold",
			"setup": func() -> Dictionary:
				her.global_position = out
				her.face(player.global_position)
				var f := her.face_point()
				return {"from": f + (player.global_position + Vector3.UP * 1.3 - f).normalized() * 1.9 + Vector3.UP * 0.1, "look": f},
			"call": func() -> void: _later(1.4, func() -> void: her.speak("", "Good as new.", cin))},
		# There is nopony in it now, whoever stands before it.
		{"from": _at(-0.5, GLASS - 1.7, 1.6), "to": _at(-0.4, GLASS - 1.3, 1.5), "look": _at(0.0, GLASS + 3.0, 1.0), "time": 2.8, "fov": 42.0,
			"call": func() -> void: tale.call("_snd", "caves/tick", _at(0.0, GLASS, 1.4), 2.0)},
	], {"freeze": [player], "host": ranch})
	put_val(VAR, OUT)
	put_val(OUT_DAY, _day)
	put_val(GEM_DAY, _day)
	# (No walk of a skipped scene goes on under her.)
	her.glide([her.global_position], 0.01).kill()
	her.global_position = out
	ranch.call("_place_player", _at(-0.6, GLASS - 4.4, 0.05), -PI * 0.5)
	follows = true
	_crumbs.clear()
	_led = false
	tale.set("_busy", false)
	_busy = false
	_toast("She follows you home.")


## Exactly where you went, a little after you.
func _follow(delta: float) -> void:
	var p := player.global_position
	if _crumbs.is_empty():
		_crumbs.append(her.global_position)
	if _crumbs[_crumbs.size() - 1].distance_to(p) > 7.0:
		# A cart, a fall, the middle of the tunnel: she is with you.
		var back: Vector3 = (player.get("visuals") as Node3D).global_basis.z if player.get("visuals") != null else Vector3.BACK
		back.y = 0.0
		var at := p + back.normalized() * BEHIND
		if bool(caves.get("inside")):
			var l: Vector3 = caves.call("local", at)
			at.y = maxf(_at(l.x, l.z).y, p.y - 1.0)
		else:
			at.y = float(ranch.get("rnl_world").call("surface_at", at.x, at.z))
		her.global_position = at
		_crumbs = PackedVector3Array([at])
	if _crumbs[_crumbs.size() - 1].distance_to(p) > 0.2:
		_crumbs.append(p)
	var left := her.global_position.distance_to(_crumbs[0])
	for i in _crumbs.size() - 1:
		left += _crumbs[i].distance_to(_crumbs[i + 1])
	var go := maxf(left - BEHIND, 0.0)
	var speed := clampf(go * 2.2, 0.0, 9.0)
	var step := minf(speed * delta, go)
	var was := her.global_position
	while step > 0.0 and not _crumbs.is_empty():
		var d := her.global_position.distance_to(_crumbs[0])
		if d <= step and _crumbs.size() > 1:
			her.global_position = _crumbs[0]
			_crumbs.remove_at(0)
			step -= d
		else:
			her.global_position = her.global_position.move_toward(_crumbs[0], step)
			break
	var way := her.global_position - was
	way.y = 0.0
	if way.length() > 0.004:
		her.rotation.y = lerp_angle(her.rotation.y, atan2(-way.x, -way.z), 1.0 - exp(-10.0 * delta))
	elif go < 0.1:
		var d := p - her.global_position
		her.rotation.y = lerp_angle(her.rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-5.0 * delta))
	_go(&"idle" if speed < 0.35 else (&"walk" if speed < 1.9 else (&"trot" if speed < 4.6 else &"gallop")))


## Back in, on her own four hooves.
func _send_in() -> void:
	_busy = true
	tale.set("_busy", true)
	follows = false
	var cin := Cinematic.shared(get_tree())
	var by := _at(0.6, GLASS - 2.0)
	var mid := _at(0.4, GLASS + IN)
	ranch.call("_place_player", _at(-1.3, GLASS - 3.3, 0.05), -PI * 0.5 - 0.5)
	her.global_position = by
	her.face(player.global_position)
	her.clip(&"idle", 0.0)
	await cin.play([
		{"time": 3.4, "fov": 34.0, "dof": "look", "ease": "hold",
			"setup": func() -> Dictionary:
				var f := her.face_point()
				return {"from": f + (player.global_position + Vector3.UP * 1.3 - f).normalized() * 2.0 + Vector3.UP * 0.1, "look": f},
			"call": func() -> void:
				her.express(&"sad", 0.4)
				_later(0.8, func() -> void: her.speak("", "Did I get her wrong?", cin))},
		{"from": _at(-0.1, GLASS - 6.0, 1.8), "to": _at(-0.05, GLASS - 5.6, 1.75), "look": _at(-0.2, GLASS - 0.2, 1.1), "time": 4.6, "fov": 46.0, "with_you": true,
			"call": func() -> void:
				her.face(mid)
				her.clip(&"walk", 0.15)
				her.glide([mid], 2.4)
				_later(1.15, _ripple)
				_later(2.4, func() -> void:
					her.clip(&"idle", 0.2)
					tale.call("_turn", her, _at(-0.6, GLASS - 3.3), 0.5))},
		# She takes it off. There is nopony under it.
		{"time": 3.2, "fov": 36.0, "ease": "hold",
			"setup": func() -> Dictionary:
				her.global_position = mid
				her.face(_at(-0.2, GLASS - 3.0))
				her.express(&"neutral", 0.3)
				var f := her.face_point()
				return {"from": f + (_at(0.1, GLASS - 2.2) - mid).normalized() * 3.0 + Vector3.UP * 0.1, "look": f - Vector3.UP * 0.1},
			"call": func() -> void:
				_later(1.7, func() -> void:
					tale.call("_snd", "caves/tick", _at(0.0, GLASS, 1.4), 4.0)
					her.visible = false)},
	], {"freeze": [player], "host": ranch})
	ranch.call("_place_player", _at(-0.6, GLASS - 4.4, 0.05), -PI * 0.5)
	put_val(VAR, BACK)
	_drop_her()
	_clear_pen()
	if is_instance_valid(_gem):
		_gem.queue_free()
	_gem = null
	_ripple()
	tale.set("_busy", false)
	_busy = false
	_toast("The valley has its color back.")


# --- or not -------------------------------------------------------------------------------------------------------

func _buck() -> void:
	_busy = true
	tale.set("_busy", true)
	follows = false
	var cin := Cinematic.shared(get_tree())
	var there := _at(GEM.x, GEM.y)
	var way := (_at(0.0, GLASS) - there)
	way.y = 0.0
	way = way.normalized()
	# Your tail to it.
	var you := there - way * 1.25
	ranch.call("_place_player", you + Vector3.UP * 0.05, atan2(way.x, way.z))
	var with_you := state() == OUT and is_instance_valid(her)
	var at_home := state() == OUT and not with_you
	if state() == ASKED and is_instance_valid(her):
		her.global_position = _at(0.0, GLASS + IN)
		her.face(you)
		her.clip(&"idle", 0.0)
	elif with_you:
		her.global_position = _at(2.4, 189.4)
		her.face(_at(0.0, GLASS))
	var hit := _at(0.0, GLASS - 0.1, 1.5)
	var side := way.cross(Vector3.UP)
	var broken := func() -> void:
		tale.call("_snd", "caves/shatter", hit, 6.0)
		cin.kick(0.5)
		if is_instance_valid(_gem):
			_gem.visible = false
		if is_instance_valid(her):
			_shards(her.global_position + Vector3.UP * 0.9, her.global_basis, Vector2(0.7, 1.2), 26, _color())
			her.visible = false
		_shards(hit + Vector3.UP * 0.6, (caves.get("root") as Node3D).global_basis, Vector2(2.6, 2.2), 74, Color(0.86, 0.88, 1.0))
		_only_rock()
	await cin.play([
		{"from": you - side * 3.5 + way * 0.7 + Vector3.UP * 1.35, "look": you + way * 0.35 + Vector3.UP * 0.95, "time": 1.7, "fov": 52.0, "ease": "hold", "with_you": true,
			"call": func() -> void:
				_later(1.15 - Pose.HIT, func() -> void: Pose.kick_at(player, there))
				_later(1.15, func() -> void:
					tale.call("_snd", "heist/kick", there, 2.0)
					var tw := _gem.create_tween().set_parallel()
					tw.tween_property(_gem, "global_position", hit, 0.95)
					tw.tween_property(_gem, "rotation", _gem.rotation + Vector3(9.0, 14.0, 4.0), 0.95))},
		# She sees it come.
		{"from": _at(-1.5, GLASS - 4.6, 1.7), "look": _at(0.0, GLASS + 0.5, 1.35), "time": 2.6, "fov": 48.0, "ease": "hold",
			"call": func() -> void:
				if is_instance_valid(her) and not with_you:
					her.express(&"gasp", 0.05)
				_later(0.42, broken)},
		# All it ever drank, on its way out.
		{"from": _at(0.0, 178.6, 2.2), "to": _at(0.0, 177.6, 2.6), "look": _at(0.0, 190.0, 2.2), "time": 3.6, "fov": 50.0,
			"call": func() -> void:
				for k in 11:
					_later(0.16 * k, _fly.bind(k))},
		{"from": _at(0.8, GLASS - 4.6, 2.2), "to": _at(0.65, GLASS - 3.6, 2.2), "look": _at(0.3, GLASS - 1.3, 0.6), "time": 3.0, "fov": 42.0,
			"call": func() -> void: _put_crystal(_at(0.3, GLASS - 1.3, 0.02))},
	], {"freeze": [player], "host": ranch})
	if is_instance_valid(_gem):
		_gem.queue_free()
	_gem = null
	if _rock.is_empty():
		# (Skipped.)
		_only_rock()
	_drop_her()
	_clear_pen()
	put_val(VAR, BROKE)
	_story().call("set_flag", CRYSTAL)
	if _crystal != null:
		_crystal.queue_free()
		_crystal = null
	# What had gone gray since this morning has no more reason to be.
	(caves.get("light") as Object).call("_new_day")
	ranch.call("_place_player", _at(-0.6, 189.6, 0.05), -PI * 0.5)
	tale.set("_busy", false)
	_busy = false
	_toast("A hollow crystal. It can hold a color.")
	if at_home:
		_toast("Something shattered, back home.")


func _hue(k: int) -> Color:
	var all: Array = tale.call("colors")
	return Color(str((all[(k / 2) % all.size()] as Array)[k % 2])).lightened(0.1)


func _fly(k: int) -> void:
	var light := caves.get("light") as Node3D
	var x := 1.5 * sin(k * 2.1)
	light.call("send", caves.call("local", _at(x * 0.6, 193.0, 1.0 + 0.25 * (k % 4))), caves.call("local", _at(x * 1.7, 176.0, 1.6 + 0.4 * (k % 5))), _hue(k), Callable(), 15.0)
	tale.call("_snd", "caves/wake_%d" % (1 + k % 5), _at(0.0, 186.0, 1.5), -4.0)


## Flat pieces of it, out and down. `b`: the way it stood; `size` half as wide and high.
func _shards(mid: Vector3, b: Basis, size: Vector2, n: int, c: Color) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7 + n
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(c.lightened(0.35), 0.72)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var floor_y := mid.y - 5.0
	if bool(caves.get("inside")):
		floor_y = _at(0.0, 192.0).y
	b = b.orthonormalized()
	for k in n:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var r := rng.randf_range(0.14, 0.5)
		var a0 := rng.randf() * TAU
		for j in 3:
			var a := a0 + TAU * j / 3.0 + rng.randf_range(-0.5, 0.5)
			st.add_vertex(Vector3(cos(a), sin(a), 0) * r * rng.randf_range(0.6, 1.2))
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		var at := mid + b.x * rng.randf_range(-size.x, size.x) + b.y * rng.randf_range(-size.y, size.y)
		mi.global_transform = Transform3D(b, at)
		var out := -b.z * rng.randf_range(0.3, 3.4) + b.x * rng.randf_range(-0.8, 0.8)
		var fall := Vector3(at.x + out.x, floor_y + 0.03, at.z + out.z)
		var t := sqrt(maxf(at.y - floor_y, 0.2) * 0.2) + rng.randf_range(0.05, 0.3)
		var tw := mi.create_tween().set_parallel()
		tw.tween_property(mi, "global_position:x", fall.x, t)
		tw.tween_property(mi, "global_position:z", fall.z, t)
		tw.tween_property(mi, "global_position:y", fall.y, t).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(mi, "rotation", Vector3(PI * 0.5, rng.randf() * TAU, rng.randf_range(-4.0, 4.0)), t)
		tw.chain().tween_interval(1.6 + rng.randf())
		tw.chain().tween_property(mi, "scale", Vector3.ONE * 0.01, 0.4)
		tw.chain().tween_callback(mi.queue_free)


func _put_crystal(at: Vector3) -> void:
	_crystal = hollow(_kept())
	(caves.get("root") as Node3D).add_child(_crystal)
	_crystal.global_position = at
	_crystal.global_rotation = Vector3(0, 0.6, 0)


## The hollow one, with a little of `c` in it.
func hollow(c: Color) -> Node3D:
	var n := GameProps.make(&"cv_hollow")
	var m: ShaderMaterial = caves.call("own_gem", c)
	m.set_shader_parameter(&"own_wake", 0.8)
	m.set_shader_parameter(&"glow", 0.45)
	caves.call("dress", n, true, m)
	var l := OmniLight3D.new()
	l.name = "Glow"
	l.light_color = c.lerp(Color.WHITE, 0.3)
	l.light_energy = 0.3
	l.omni_range = 3.0
	l.position.y = 0.7
	n.add_child(l)
	return n


# --- at home ---------------------------------------------------------------------------------------------------------

func tick(phase: int, day: int) -> void:
	if day != _day and follows and not _busy:
		# A night went by: she is where she lives now.
		follows = false
		_drop_her()
	_day = day
	_phase = phase
	if _story() == null or _busy:
		return
	_pink()
	_door()
	if bool(caves.get("inside")):
		return
	_tell_day()
	if state() != OUT:
		return
	var spot := pen_spot()
	var far := _flat(player.global_position, spot.origin)
	if follows:
		if far < PEN_NEAR and not Cinematic.is_playing() and not _led and bool(ranch.call("scene_free")):
			_into_pen(spot)
		return
	if far > 85.0:
		_drop_her()
		_clear_pen()
		return
	if far < 70.0 and not is_instance_valid(her) and StageActor.may_stand(who()):
		_stand_in_pen(spot)
	if is_instance_valid(her) and far < PEN_NEAR and not bool(val(SEEN_PEN, false)) and not Cinematic.is_playing() and bool(ranch.call("scene_free")):
		# (She walked home by herself, that night.)
		_into_pen(spot)
		return
	if is_instance_valid(her):
		_lay_gem()
		_spoke -= 0.4
		if far < 7.0 and _spoke <= 0.0 and not Cinematic.is_playing():
			# The same, every day.
			_spoke = 20.0
			BarkScript.pop(her, "Lovely day.", 2.6)


## Is she being taken back (and not on her way home)?
var _led := false


## The pen she is in, and where in it: the corner across from the gate, looking out over the fence.
func pen_spot() -> Transform3D:
	var best: Node3D = null
	var least := 999
	var slots: Array = ranch.call("_plot_slots") if ranch.has_method("_plot_slots") else []
	var kept := str(val("caves_pen", ""))
	for s: Node3D in slots:
		var pen := s.call("get_built") as Pen
		if pen == null:
			continue
		if String(s.name) == kept:
			best = pen
			break
		if pen.count() < least:
			least = pen.count()
			best = pen
	if best == null:
		var house := ranch.get_node_or_null(^"Buildings/Farmhouse") as Node3D
		var at: Vector3 = house.to_global(Vector3(5.0, 0, 7.0)) if house != null else player.global_position
		return Transform3D(Basis.IDENTITY, ranch.call("_ground_point", at))
	if kept == "" and state() == OUT:
		put_val("caves_pen", String(best.get_parent().name))
	var in_ := (best as Pen).gate_point() - best.global_position
	in_.y = 0.0
	var away := -in_.normalized() if in_.length() > 0.5 else Vector3.FORWARD
	var across := away.cross(Vector3.UP)
	var at := best.global_position + away * 2.55 + across * 2.55
	at = ranch.call("_ground_point", at)
	var look := away + across
	return Transform3D(Basis(Vector3.UP, atan2(-look.x, -look.z)), at)


func _stand_in_pen(spot: Transform3D) -> void:
	_make_her(spot.origin)
	her.global_rotation.y = spot.basis.get_euler().y
	her.express(&"happy", 0.0)
	_solid_ = StaticBody3D.new()
	_solid_.collision_layer = LayersScript.PROPS
	_solid_.collision_mask = 0
	var cs := CollisionShape3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.5
	c.height = 1.6
	cs.shape = c
	cs.position.y = 0.8
	_solid_.add_child(cs)
	add_child(_solid_)
	_solid_.global_position = spot.origin


## The first time you see her standing there, and the grass.
func _into_pen(spot: Transform3D) -> void:
	_busy = true
	follows = false
	_clear_pen()
	_stand_in_pen(spot)
	var gray: Object = ranch.call("gray_valley")
	var out := -spot.basis.z
	var side := spot.basis.x
	var at := spot.origin
	if not bool(val(SEEN_PEN, false)):
		put_val(SEEN_PEN, true)
		var cin := Cinematic.shared(get_tree())
		await cin.play([
			{"from": at + out * 4.6 + side * 1.6 + Vector3.UP * 2.6, "to": at + out * 4.0 + side * 1.2 + Vector3.UP * 2.45, "look": at + Vector3.UP * 0.95, "time": 3.8, "fov": 44.0,
				"call": func() -> void:
					_later(1.0, func() -> void: her.speak("", "Lovely day.", cin))},
			{"from": at + out * 5.6 + side * 3.0 + Vector3.UP * 5.2, "to": at + out * 6.6 + side * 3.6 + Vector3.UP * 6.4, "look": at + out * 0.8 + Vector3.UP * 0.2, "time": 4.6, "fov": 50.0,
				"call": func() -> void:
					if gray != null:
						gray.call("go", 3.4)},
		], {"freeze": [player], "host": ranch})
	elif gray != null:
		gray.call("go", 6.0)
	_spoke = 20.0
	_busy = false


## One every morning. It has a good deal of color in it.
func _lay_gem() -> void:
	var due := gem_due(_day, int(val(OUT_DAY)), int(val(GEM_DAY)))
	if due and _pen_gem == null:
		_pen_gem = GameProps.make(&"gem_round")
		add_child(_pen_gem)
		_pen_gem.scale = Vector3.ONE * 1.3
		_pen_gem.global_position = her.global_position - her.global_basis.z * 0.95 + Vector3.UP * 0.2
	elif not due and _pen_gem != null:
		_pen_gem.queue_free()
		_pen_gem = null


func _clear_pen() -> void:
	if _pen_gem != null:
		_pen_gem.queue_free()
	_pen_gem = null


func _take_gem() -> void:
	put_val(GEM_DAY, _day)
	_clear_pen()
	var gs: Object = ranch.get("_game_state")
	if gs != null and gs.get("gems") != null:
		gs.get("gems").call("add", 2, 1)
	tale.call("_snd", "caves/wake_2", her.global_position + Vector3.UP, -2.0)
	_toast("A gem. The grass here was green.")


func _fetch() -> void:
	if is_instance_valid(_solid_):
		_solid_.queue_free()
	_solid_ = null
	_led = true
	follows = true
	_crumbs = PackedVector3Array([her.global_position])
	# Not through the fence: she is beside you.
	var d := player.global_position - her.global_position
	d.y = 0.0
	her.global_position = ranch.call("_ground_point", player.global_position + d.normalized().cross(Vector3.UP) * 1.5)
	_crumbs = PackedVector3Array([her.global_position])
	BarkScript.pop(her, "Where are we going?", 2.8)
	_toast("Back to the glass with her.")


## What it had drunk was somepony's: Marble has a little of hers again.
func _pink() -> void:
	if state() != BROKE:
		return
	for n: Node in get_tree().get_nodes_in_group(&"pony_body"):
		var p := n as Pony
		if p != null and p.get_data() != null and StringName(p.get_data().id) == MARBLE and not p.is_stock() and not p.has_meta(&"pink_lock"):
			if pink_lock(p):
				p.set_meta(&"pink_lock", true)


static func pink_lock(who_: Node3D) -> bool:
	for mi: MeshInstance3D in who_.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i)
			if src == null or String(src.resource_name).to_lower() != "maneside":
				continue
			var plain := mi.get_active_material(i) as StandardMaterial3D
			if plain != null:
				# (Not dressed for the picture: there is none.)
				plain = plain.duplicate()
				plain.albedo_color = Color(1.4, 0.75, 1.1)
				mi.set_surface_override_material(i, plain)
				return true
			var m := mi.get_active_material(i) as ShaderMaterial
			if m == null or m.get_shader_parameter(&"albedo") == null:
				continue
			var own := (preload("res://systems/same_paint.gd")).of(m)
			var was: Color = own.get_shader_parameter(&"albedo")
			own.set_shader_parameter(&"albedo", Color(was.r * 1.45, was.g * 0.78, was.b * 1.12, was.a))
			mi.set_surface_override_material(i, own)
			return true
	return false


func own_hollow() -> Node3D:
	return hollow(_kept())


## The hollow crystal stands by your door, till there is a shelf for it (heist_board.gd) or it is used up.
func _door() -> void:
	if not bool(tale.call("_flag", CRYSTAL)) or bool(tale.call("_flag", "heist_seen")):
		if is_instance_valid(_crystal) and state() == BROKE and not bool(caves.get("inside")):
			_crystal.queue_free()
			_crystal = null
		return
	if _crystal == null:
		var house := ranch.get_node_or_null(^"Buildings/Farmhouse") as Building
		if house == null:
			return
		_crystal = hollow(_kept())
		add_child(_crystal)
		_crystal.global_position = ranch.call("_ground_point", house.to_global(Vector3(house.door_width * 0.5 + 0.7, 0, house.depth * 0.5 + 0.55)))
		_crystal.scale = Vector3.ONE * 0.95
	(_crystal.get_node(^"Glow") as OmniLight3D).light_energy = 0.9 if _phase >= WorldStateScript.Phase.DUSK else 0.12


# --- the next day -------------------------------------------------------------------------------------------------------

## What Maud has to say about it, by the mine mouth: once for each thing you did.
static func maud_says(s: int, name_: String) -> String:
	match s:
		OUT:
			return "That's not %s. Boulder can tell." % name_
		BACK:
			return "You put it back. It says hi. In your voice."
		BROKE:
			return "One bit of her mane is pink. I'm grinning."
	return "She talked all night. \"Mm-hmm.\" Twice."


func _tell_day() -> void:
	var due: bool = _day > int(val("caves_day", _day)) and int(val(SAID, -1)) != state() and not bool(tale.call("sent", &"maudpie")) \
		and _phase != WorldStateScript.Phase.NIGHT and bool(tale.call("found"))
	var foot: Vector3 = caves.get("MOUTH")
	var far := _flat(player.global_position, foot)
	if _visitor == null:
		if due and far < 55.0 and far > 9.0 and not Cinematic.is_playing() and StageActor.may_stand(&"maudpie"):
			_visitor = StageActor.spawn(self, &"maudpie", tale.call("_out", -2.6, -4.6))
			_visitor.only_one(false)
			_visitor.face(foot + Vector3(-9.0, 0, 2.0))
			_visitor.express(&"deadpan", 0.0)
		return
	if far > 62.0 or _phase == WorldStateScript.Phase.NIGHT:
		_visitor.queue_free()
		_visitor = null
		return
	if due and _flat(player.global_position, _visitor.global_position) < 8.0 and not Cinematic.is_playing():
		_visitor.face(player.global_position)
		put_val(SAID, state())
		BarkScript.pop(_visitor, maud_says(state(), called(who())), 5.0)
