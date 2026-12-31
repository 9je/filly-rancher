extends Node3D
## THE SALT & CIDER (docs/AREA_APPLELOOSA.md): a bar, a block of salt on it, and somepony behind it who
## has seen this before. The first lick is a small scene. After that he will take you on: a lick each,
## three times over, and the last one standing.
##
## apple_story.gd owns it: it asks offer() and use() here, and is `_busy` while anything goes on.
## Flags: apple_lick (she has had the first one), apple_salt_try (she has taken him on), apple_salt (she
## has won once, and been paid).

const HeldStill := preload("res://world/held_still.gd")
const Kit := preload("res://world/pose_kit.gd")
const Bark := preload("res://ui/bark.gd")
const LayersScript := preload("res://world/collision_layers.gd")

## Him: a bow tie he came with, and a hat.
const KEEP := &"drwhooves"
const KEEP_LOOK := {"v": 2, "donor": "drwhooves", "race": "earth", "coat": "c9a98a", "mane": "5b4a42"}
## Town measure (x along to the back wall, z along the bar). The salt; where she stands to reach it; where
## he stands behind it; and where he keeps bar when nopony is at the salt.
const SALT := Vector2(-15.1, 0.3)
const YOU := Vector2(-13.79, 0.36)
const HIM := Vector2(-16.14, 1.2)
const HIS := Vector2(-16.12, 2.3)
const NEAR := 1.75
## As far off the bar as somebody stops who has walked up to it (at -12.6 one run in three stood there with nothing to press).
const BAR_REACH := -12.1
const PRIZE := 150

const ROUNDS := 3
const ROUND_SECS := 5.2
## The sway: how fast a lean feeds itself, what a key does, what the air does, and the room each lick.
const TIP := 2.6
const PUSH := 5.1
const DRAG := 3.2
const SAVE := 4.4
const SALTY := [1.0, 1.25, 1.5]
## Most of a lean, as how far her withers go sideways for each metre up.
const LEAN := 0.42

const WON := ["Nice down here.", "Same floor. Good floor.", "Tell my wife I won."]
const LOST := ["They always go down left.", "Block's still undefeated.", "Mind the floor. It's salted."]

var story: Node3D
var player: CharacterBody3D
var keep: StageActor
## "", film, short, contest
var act := ""
## For the bot and the gauge: her lean, -1 to 1, right is more; licks stood through.
var lean := 0.0
var round_ := 0
var standing := false

var _v := 0.0
var _his := 0.0
var _roll := 0.0
var _rolled := Basis.IDENTITY
var _level := Basis.IDENTITY
var _lick: LickPose
var _his_lick: LickPose
var _face: PonyActing
var _body: Node3D
var _body_was := Transform3D.IDENTITY
var _keep_was := Transform3D.IDENTITY
var _tweens: Array[Tween] = []
var _gauge: Gauge
var _layer: CanvasLayer
var _greeted := false
var _n := 0
var _t := 0.0


func setup(story_: Node3D) -> void:
	name = "SaltBar"
	story = story_
	player = story.get("player")


# --- laid out with the town --------------------------------------------------------------------

func pieces() -> Array[Callable]:
	return [_solid_bar, _stand_keep]


## Not before his model has been read.
static func may_stand() -> bool:
	return StageActor.may_stand(KEEP)


## The bar, its stools and the table were only a picture: she walked through all of it.
func _solid_bar() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = LayersScript.PROPS
	body.collision_mask = 0
	body.set_meta(&"step_surface", &"hoof_wood")
	add_child(body)
	body.global_position = _floor(Vector2.ZERO)
	_box(body, Vector2(-15.15, 2.2), Vector3(1.0, 1.24, 7.1))
	for z: float in [4.62, 3.01, 1.39, -0.22]:
		_box(body, Vector2(-14.05, z), Vector3(0.42, 0.76, 0.42))
	_box(body, Vector2(-11.2, -1.7), Vector3(1.1, 0.95, 1.1))
	for r: Array in [[-10.9, -2.7], [-11.5, -0.7]]:
		_box(body, Vector2(r[0], r[1]), Vector3(0.42, 0.58, 0.42))


static func _box(on: StaticBody3D, at: Vector2, size: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	on.add_child(cs)
	cs.position = Vector3(at.x, size.y * 0.5, at.y)


## The saloon's floor there. The house stands at its own middle's height and its floor is level.
func _floor(p: Vector2) -> Vector3:
	var town: Node3D = story.get("town")
	var o: Vector3 = town.get("o")
	return Vector3(o.x + p.x, (town.call("at", -8.6, 1.6) as Vector3).y + 0.33, o.z + p.y)


func _stand_keep() -> void:
	keep = StageActor.spawn(self, KEEP, _floor(HIS))
	PonyPaint.apply(keep.body, PonyLook.from_stock(KEEP_LOOK))
	story.call("_hat", keep.body, Color("3f4a6b"))
	_keep_was = keep.body.transform
	keep.face(_floor(HIS + Vector2(3, 0)))
	keep.express(&"deadpan", 0.0)
	_his_lick = LickPose.on(keep.body)
	var b := StaticBody3D.new()
	b.collision_layer = LayersScript.PROPS
	b.collision_mask = 0
	keep.add_child(b)
	_box(b, Vector2(0, -0.1), Vector3(0.6, 1.5, 1.4))
	_awake(false)


func _awake(on: bool) -> void:
	keep.visible = on
	keep.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED


# --- E at the bar --------------------------------------------------------------------------------

## Never while the town has something of its own to say, nor once there is a train to catch.
func free_now() -> bool:
	return act == "" and _floored <= 0.0 and keep != null and not bool(story.get("_busy")) and story.get("mode") in ["", "lead", "wait"] and not Cinematic.is_playing()


func offer() -> String:
	if not free_now():
		return ""
	var p: Vector2 = story.call("here")
	if absf(player.global_position.y - _floor(p).y) > 0.9:
		return ""
	var at_salt := p.distance_to(YOU) < NEAR
	var at_bar := p.x < BAR_REACH and p.x > -14.7 and p.y > -1.2 and p.y < 5.4
	if not at_salt and not at_bar:
		return ""
	if not bool(story.call("flag", "apple_lick")):
		return "lick the salt" if at_salt else ""
	if not bool(story.call("flag", "apple_salt_try")):
		return "take on the barkeep"
	return "lick the salt" if at_salt and p.y < 1.2 else "take on the barkeep"


func use() -> bool:
	match offer():
		"lick the salt":
			if bool(story.call("flag", "apple_lick")):
				_short()
			else:
				_first()
			return true
		"take on the barkeep":
			_contest()
			return true
	return false


# --- the first one ----------------------------------------------------------------------------------

func _first() -> void:
	_begin("film")
	story.call("set_flag", "apple_lick")
	_put(HIM)
	keep.face(_floor(SALT))
	var salt := _floor(SALT) + Vector3(0, 1.4, 0)
	await story.call("film", [
		# At the bar, she and it.
		{"from": _floor(Vector2(-13.75, -2.35)) + Vector3(0, 1.5, 0), "to": _floor(Vector2(-13.95, -1.95)) + Vector3(0, 1.45, 0), "look": _floor(Vector2(-14.55, 0.4)) + Vector3(0, 1.3, 0), "time": 2.7, "fov": 44.0, "call": func() -> void:
			_face.express(&"happy", 0.1)
			_after(0.35, _take_lick.bind(_lick, _face, 1.25))
			_after(2.05, func() -> void: _face.express(&"smug", 0.15))},
		# Nothing. And then all of it.
		{"from": salt + Vector3(-0.62, 0.34, 1.12), "to": salt + Vector3(-0.54, 0.32, 1.02), "look": salt + Vector3(0.62, 0.12, 0.04), "time": 3.1, "fov": 48.0, "call": func() -> void:
			keep.visible = false
			_face.blinks = false
			_after(0.9, _hit)},
		# He has seen it before.
		{"from": _floor(Vector2(-13.2, 2.35)) + Vector3(0, 1.75, 0), "to": _floor(Vector2(-13.35, 2.3)) + Vector3(0, 1.72, 0), "look": _floor(Vector2(-15.3, 0.72)) + Vector3(0, 1.42, 0), "time": 2.5, "fov": 40.0, "call": func() -> void:
			keep.visible = true
			keep.express(&"deadpan", 0.0)
			_after(0.45, func() -> void: story.call("say", keep, "display", "That's the display one."))},
	])
	_end()
	Bark.pop(keep, "Twice is a contest.", 2.6)


## It gets there late, all at once, from the tongue to the tail.
func _hit() -> void:
	_face.express(&"gasp", 0.05)
	story.call("snd", "bonk", player.global_position, -6.0)
	story.call("your_clip", &"startle")
	_after(0.4, func() -> void:
		_face.express(&"wince", 0.08)
		story.call("your_clip", &"shake"))
	_after(1.15, func() -> void:
		_face.express(&"dazed", 0.12)
		story.call("your_clip", &"idle"))
	var tw := _tween()
	tw.tween_method(func(k: float) -> void:
		var a := sin(PI * k)
		_roll = 0.06 * a * sin(k * TAU * 1.4)
		lean = 0.5 * a * sin(k * TAU * 1.4 + 0.5), 0.0, 1.0, 2.2)


## Again: she knows now, and does it anyway.
func _short() -> void:
	_begin("short", false)
	player.set_physics_process(false)
	if not await _step_up():
		_end()
		return
	_take_lick(_lick, _face, 0.8)
	_after(0.95, func() -> void: _hit())
	await _secs(2.2)
	_n += 1
	_end()
	Bark.pop(keep, ["Still salt.", "That's eleven bits of salt.", "Horses do that."][_n % 3], 2.4)


## TO THE BLOCK ON HER OWN HOOVES. (Set down at it she jumped up to a meter and a half in one frame with the lens on her: half
## of what was jank here, played 2026-12-31. The other half is in _contest's end.)
func _step_up() -> bool:
	var vis := player.get("visuals") as Node3D
	var from := player.global_position
	var to := _floor(YOU) + Vector3(0, 0.02, 0)
	# Along the stools first, then in between two of them.
	var by := Vector3(maxf(from.x, to.x + 0.55), to.y, to.z)
	var long := from.distance_to(by) + by.distance_to(to)
	var secs := clampf(long / 2.4, 0.25, 1.6)
	if long > 0.25:
		story.call("your_clip", &"walk")
	var t := 0.0
	var yaw := vis.rotation.y
	while t < secs:
		await HeldStill.frame(self)
		if not _here():
			return false
		if get_tree().paused:
			continue
		var d := get_process_delta_time()
		t += d
		var gone := smoothstep(0.0, 1.0, minf(t / secs, 1.0)) * long
		var first := from.distance_to(by)
		var at := from.move_toward(by, gone) if gone < first else by.move_toward(to, gone - first)
		var way := at - player.global_position
		player.global_position = at
		# Where she goes, and at last the salt.
		var want := PI * 0.5 if long - gone < 0.7 or Vector2(way.x, way.z).length() < 0.001 else atan2(-way.x, -way.z)
		yaw = lerp_angle(yaw, want, 1.0 - exp(-11.0 * d))
		vis.rotation.y = yaw
		player.call("reset_tick_blend")
	player.call("face", PI * 0.5)
	story.call("your_clip", &"idle")
	return true


## A real one: her tongue out to the foot of it and all the way up.
func _take_lick(who: LickPose, face: PonyActing, secs: float) -> void:
	if who == null:
		return
	face.set_weights({&"JawOpen": 0.5, &"LidLowerer": 0.7, &"CloseEyes": 0.2}, 0.12)
	var tw := _tween()
	tw.tween_method(func(k: float) -> void:
		who.out = smoothstep(0.0, 0.22, k) * (1.0 - smoothstep(0.82, 1.0, k))
		who.up = smoothstep(0.24, 0.84, k), 0.0, 1.0, secs)
	tw.tween_callback(func() -> void: face.express(&"neutral", 0.1))
	_after(secs * 0.24, func() -> void: story.call("snd", "lick", _floor(SALT) + Vector3(0, 1.4, 0), 0.0))


# --- last one standing ----------------------------------------------------------------------------------

func _contest() -> void:
	_begin("contest")
	player.set_physics_process(false)
	_put(HIM)
	keep.face(_floor(SALT))
	var was := get_viewport().get_camera_3d()
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 48.0
	cam.far = 900.0
	# (Off to the side: from right behind her, her own head was in front of the salt for the whole of it.)
	cam.global_position = _floor(Vector2(-11.2, 2.5)) + Vector3(0, 2.2, 0)
	cam.look_at(_floor(Vector2(-15.0, 0.72)) + Vector3(0, 1.0, 0))
	cam.current = true
	_open_gauge()
	Bark.pop(keep, "Last one standing.", 1.6)
	story.call("_hint", "%s and %s: stay up. %s: walk away" % [_key(&"move_left"), _key(&"move_right"), _key(&"move_back")])
	var how := "" if await _secs(1.5) else "left"
	round_ = 0
	var saves := 1
	while how == "" and round_ < ROUNDS:
		# One each, off the same block.
		_take_lick(_his_lick, keep.acting, 0.7)
		if not await _secs(0.75):
			how = "left"
			break
		_take_lick(_lick, _face, 0.75)
		if not await _secs(0.85):
			how = "left"
			break
		_face.express(&"gasp" if round_ == 0 else &"dazed", 0.06)
		keep.express(&"deadpan", 0.1)
		standing = true
		_t = 0.0
		while _t < ROUND_SECS and how == "":
			await HeldStill.frame(self)
			# (The key back is the pause menu's own while it is up.)
			if is_inside_tree() and get_tree().paused:
				continue
			if not _here() or Input.is_action_just_pressed(&"move_back"):
				how = "left"
			elif absf(lean) >= 1.0:
				if saves > 0:
					# Once, she catches herself on the bar.
					saves -= 1
					story.call("snd", "thud", player.global_position, -8.0)
					_face.express(&"wince", 0.05)
					Bark.pop(keep, "That's one.", 1.3)
					# (Pushed off it: set upright in one frame she jumped 0.3 m.)
					lean = 0.97 * signf(lean)
					_v = -SAVE * signf(lean)
				else:
					how = "lost"
		standing = false
		if how == "":
			round_ += 1
			story.call("snd", "jingle", player.global_position, -9.0, 9.0, 0.9 + 0.12 * round_)
	if not _here():
		how = "gone"
	_close_gauge()
	match how:
		"":
			await _he_goes()
		"lost":
			await _she_goes()
	if how in ["left", "lost"]:
		await _steady()
	# He is down there, and stays there a while: the lens went back to her and he stood at the bar as if nothing had been.
	if how == "":
		_floored = FLOOR_SECS
	if cam.current and is_instance_valid(was):
		was.current = true
	cam.queue_free()
	_end()
	if how == "gone":
		return
	story.call("set_flag", "apple_salt_try")
	if how == "left":
		Bark.pop(keep, "Smart.", 1.8)


## On all fours again and straight, before the lens lets go of her.
func _steady() -> void:
	story.call("your_clip", &"idle")
	_face.express(&"neutral", 0.2)
	var tw := _tween()
	tw.tween_property(self, "lean", 0.0, 0.3)
	tw.parallel().tween_property(self, "_his", 0.0, 0.3)
	await _secs(0.4, false)


## He is under the bar for this long, and then he gets up. Nothing to press at him till then.
const FLOOR_SECS := 3.4
const RISE := 1.1
var _floored := 0.0


func _get_up(delta: float) -> void:
	var was := _floored
	_floored = maxf(0.0, _floored - delta)
	if was > RISE and _floored <= RISE:
		story.call("snd", "creak", keep.global_position, -4.0)
		keep.express(&"dazed", 0.1)
	keep.body.transform = _fallen(smoothstep(0.0, 1.0, _floored / RISE)) * _keep_was
	if _floored <= 0.0:
		keep.body.transform = _keep_was
		keep.express(&"deadpan", 0.4)
		Bark.pop(keep, "Where were we.", 2.0)


## 0 on his hooves, 1 flat on his back.
static func _fallen(k: float) -> Transform3D:
	return Transform3D(Basis(Vector3.BACK, -1.5 * k), Vector3(0, 0.12 * k, 0))


## Not a flicker. Then all of him at once, like a door.
func _he_goes() -> void:
	_face.express(&"dazed", 0.1)
	var ease_ := _tween()
	ease_.tween_property(self, "lean", 0.0, 0.5)
	ease_.parallel().tween_property(self, "_his", 0.0, 0.5)
	await _secs(1.15, false)
	# Square to the bar, a step back from it: his head came out through the front of it.
	keep.face(keep.global_position + Vector3.RIGHT)
	keep.glide([_floor(HIM - Vector2(0.3, 0))], 0.4)
	keep.body.transform = _keep_was
	story.call("snd", "creak", keep.global_position, 0.0)
	var tw := _tween()
	tw.tween_method(func(k: float) -> void:
		keep.body.transform = _fallen(k) * _keep_was, 0.0, 1.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await _secs(0.55, false)
	story.call("snd", "thud", keep.global_position, 4.0)
	_face.express(&"grin", 0.12)
	await _secs(0.7, false)
	if not bool(story.call("flag", "apple_salt")):
		story.call("set_flag", "apple_salt")
		story.call("owe", "apple_salt", PRIZE)
		_from_below("Till's open. I can't see it.")
		await _secs(0.9, false)
		var eco: Object = (story.get("ranch") as Node3D).get("_economy")
		if eco != null:
			eco.call("grant", PRIZE)
		story.call("owe", "apple_salt", 0)
		story.call("snd", "jingle", player.global_position, 3.0, 16.0)
		story.call("_hint", "+%d bits" % PRIZE)
	else:
		_n += 1
		_from_below(WON[_n % WON.size()])
	await _secs(1.9, false)


## His voice, from under the bar.
func _from_below(text: String) -> void:
	var at := Node3D.new()
	add_child(at)
	at.global_position = _floor(Vector2(SALT.x - 0.5, 1.5)) - Vector3(0, 0.75, 0)
	Bark.pop(at, text, 2.2)
	get_tree().create_timer(3.4, false).timeout.connect(at.queue_free)


## Straight down where she stood.
func _she_goes() -> void:
	_face.express(&"dazed", 0.05)
	# (Down in a fifth of a second: in a tenth of it she was simply on the floor.)
	var an: AnimationPlayer = player.call("get_animation_player")
	if an != null and an.has_animation(&"lie"):
		an.play(&"lie", 0.22)
	var tw := _tween()
	tw.tween_property(self, "lean", 0.0, 0.3)
	tw.parallel().tween_property(self, "_his", 0.0, 0.6)
	await _secs(0.35, false)
	story.call("snd", "thud", player.global_position, 3.0)
	await _secs(0.9, false)
	_n += 1
	Bark.pop(keep, LOST[_n % LOST.size()], 2.3)
	await _secs(2.2, false)


## The sway, one step on: a lean feeds itself, a key pushes back, the salt does the rest.
static func step(x: float, v: float, key: float, air: float, delta: float) -> Vector2:
	v += (TIP * x + PUSH * key + air - DRAG * v) * delta
	return Vector2(x + v * delta, v)


static func air_at(t: float, n: int) -> float:
	return SALTY[mini(n, SALTY.size() - 1)] * (0.62 * sin(t * 1.9 + n * 2.1 + 0.6) + 0.38 * sin(t * 3.3 + n))


# --- shared ---------------------------------------------------------------------------------------------

func _begin(what: String, there := true) -> void:
	act = what
	story.set("_busy", true)
	Bark.hush(keep)
	_body = (player.get("visuals") as Node3D).get_child(0) as Node3D
	_body_was = _body.transform
	(player.get("visuals") as Node3D).process_mode = Node.PROCESS_MODE_PAUSABLE
	_face = PonyActing.attach(_body)
	_lick = LickPose.on(_body)
	lean = 0.0
	_v = 0.0
	_his = 0.0
	_roll = 0.0
	_floored = 0.0
	if there:
		# (Behind a cut of the lens.)
		(story.get("ranch") as Node3D).call("_place_player", _floor(YOU) + Vector3(0, 0.02, 0), PI * 0.5)
	story.call("your_clip", &"idle")


## Everything back as it was, however it ended, and she is let go.
func _end() -> void:
	for tw in _tweens:
		if tw.is_valid():
			tw.kill()
	_tweens.clear()
	_close_gauge()
	standing = false
	lean = 0.0
	_his = 0.0
	_roll = 0.0
	if is_instance_valid(_body):
		_body.transform = _body_was
	if is_instance_valid(_face):
		_face.drop()
	if is_instance_valid(_lick):
		_lick.queue_free()
	_face = null
	_lick = null
	_body = null
	_his_lick.out = 0.0
	keep.visible = true
	keep.body.transform = _keep_was if _floored <= 0.0 else _fallen(1.0) * _keep_was
	keep.clip(&"idle")
	if _floored <= 0.0:
		keep.express(&"deadpan", 0.1)
	if is_instance_valid(player):
		(player.get("visuals") as Node3D).process_mode = Node.PROCESS_MODE_INHERIT
		player.set_physics_process(true)
		story.call("your_clip", &"idle")
	act = ""
	story.set("_busy", false)


## Still in the town, and so is the town.
func _here() -> bool:
	return is_inside_tree() and is_instance_valid(player) and bool((story.get("town") as Node3D).get("inside"))


func _put(p: Vector2) -> void:
	keep.stop()
	keep.global_position = _floor(p)
	keep.body.transform = _keep_was


func _tween() -> Tween:
	var tw := create_tween()
	_tweens.append(tw)
	return tw


func _after(s: float, f: Callable) -> void:
	var tw := _tween()
	tw.tween_interval(s)
	tw.tween_callback(f)


## Wait; false if she walked away from it meanwhile.
func _secs(s: float, may_go := true) -> bool:
	var t := 0.0
	while t < s:
		await HeldStill.frame(self)
		if not is_inside_tree():
			return false
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		if not _here() or may_go and act == "contest" and Input.is_action_just_pressed(&"move_back"):
			return false
	return true


func _key(a: StringName) -> String:
	return story.call("key", a)


func _process(delta: float) -> void:
	if keep == null or player == null:
		return
	var inside := bool((story.get("town") as Node3D).get("inside"))
	var gap := player.global_position.distance_to(keep.global_position)
	var near := inside and (gap < 17.0 or act != "")
	if near != (keep.process_mode != Node.PROCESS_MODE_DISABLED):
		_awake(near)
	if not near:
		return
	if act == "" and _floored > 0.0:
		_get_up(delta)
		return
	if act == "":
		_keep_bar(delta, gap)
		return
	if standing:
		_t += delta
		var n := step(lean, _v, Input.get_axis(&"move_left", &"move_right"), air_at(_t, round_), delta)
		lean = clampf(n.x, -1.0, 1.0)
		_v = n.y
		_his = lerpf(_his, [0.10, 0.28, 0.55][round_] * sin(_t * 1.7 + 1.0), 1.0 - exp(-4.0 * delta))
		if _t > 0.9 and _face.face_name == &"gasp":
			_face.express(&"dazed", 0.2)
	if act == "contest":
		_roll = lerpf(_roll, 0.035 * float(round_ + 1) * 0.6 * sin(Time.get_ticks_msec() * 0.0011) if standing else 0.0, 1.0 - exp(-3.0 * delta))
	if is_instance_valid(_body):
		_body.transform = _sheared(_body_was, lean)
	if absf(_his) > 0.0001:
		keep.body.transform = _sheared(_keep_was, _his)
	_tilt_view()
	if _gauge != null:
		_gauge.show_it(lean, round_ + (clampf(_t / ROUND_SECS, 0.0, 1.0) if standing else 0.0), standing)


## Between customers: he drifts back along the bar, and looks at who came in.
func _keep_bar(delta: float, gap: float) -> void:
	var to := _floor(HIS) - keep.global_position
	if to.length() > 0.05 and gap > 3.4:
		keep.global_position += to.limit_length(1.1 * delta)
		keep.rotation.y = lerp_angle(keep.rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-7.0 * delta))
		keep.clip(&"walk")
		return
	keep.clip(&"idle")
	# Over the bar at her, never with his back to the room.
	var a := clampf(angle_difference(-PI * 0.5, story.call("yaw_to", keep.global_position, player.global_position)), -0.5, 0.5) if gap < 7.0 else 0.0
	keep.rotation.y = lerp_angle(keep.rotation.y, -PI * 0.5 + a, 1.0 - exp(-5.0 * delta))
	if gap < 4.6 and not _greeted and free_now():
		_greeted = true
		Bark.pop(keep, "Salt or cider. No cider." if not bool(story.call("flag", "apple_lick")) else "You again. Good.", 2.6)
	elif gap > 9.0:
		_greeted = false


## Her hooves stay where they are; the rest of her does not.
static func _sheared(rest: Transform3D, x: float) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, Vector3(x * LEAN, 1.0 - 0.06 * absf(x), 0), Vector3.BACK), Vector3.ZERO) * rest


## The room goes too. Whoever aims the camera aims it level again before this, or it was us.
func _tilt_view() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or act == "short":
		return
	if not cam.global_basis.is_equal_approx(_rolled):
		_level = cam.global_basis
	_rolled = (_level * Basis(Vector3.BACK, _roll)).orthonormalized()
	cam.global_basis = _rolled


func _open_gauge() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 5
	add_child(_layer)
	_gauge = Gauge.new()
	_gauge.left = _key(&"move_left")
	_gauge.right = _key(&"move_right")
	_layer.add_child(_gauge)


func _close_gauge() -> void:
	if _layer != null:
		_layer.queue_free()
	_layer = null
	_gauge = null


## HER MOUTH ON IT: neck and head brought down to the foot of the block and drawn up it, tongue out.
## Runs over whatever clip she is in.
class LickPose extends SkeletonModifier3D:
	## 0 to 1: how far out her tongue is, and how far up the salt.
	var out := 0.0
	var up := 0.0
	## Where the end of it was last (world), for a probe.
	var tip := Vector3.ZERO

	static func on(body: Node) -> LickPose:
		var sk := Kit.skeleton(body)
		if sk == null:
			return null
		var p := LickPose.new()
		p.name = "LickPose"
		sk.add_child(p)
		return p

	func _process_modification() -> void:
		var sk := get_skeleton()
		if sk == null or out < 0.001:
			return
		var nod := lerpf(-0.04, -0.3, up) * out
		Kit.turn(sk, &"Neck", Vector3.RIGHT, nod * 0.5 + 0.08 * out)
		Kit.turn(sk, &"Head", Vector3.RIGHT, nod * 0.6 - 0.1 * out)
		var t := sk.find_bone("TongueRoot")
		if t < 0:
			return
		var ahead := sk.get_bone_global_pose(sk.find_bone("Head")).basis * sk.get_bone_global_rest(sk.find_bone("Head")).basis.inverse() * Vector3.BACK
		var gp := sk.get_bone_global_pose(t)
		gp.origin += ahead.normalized() * 0.26 * out
		sk.set_bone_global_pose(t, gp)
		Kit.turn(sk, &"TongueTip", Vector3.RIGHT, lerpf(0.5, -0.9, up) * out)
		tip = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("TongueTip")).origin


## A tube of cider with a bubble in it: keep it in the middle. Three grains over it, one a lick.
class Gauge extends Control:
	const MenuStyleScript := preload("res://ui/menu_style.gd")
	const W := 460.0
	const H := 46.0
	var left := ""
	var right := ""
	var _x := 0.0
	var _done := 0.0
	var _on := false

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func show_it(x: float, done: float, on: bool) -> void:
		_x = x
		_done = done
		_on = on
		queue_redraw()

	func _pill(c: Vector2, w: float, h: float, col: Color) -> void:
		var s := StyleBoxFlat.new()
		s.bg_color = col
		s.set_corner_radius_all(int(h * 0.5))
		s.corner_detail = 12
		draw_style_box(s, Rect2(c - Vector2(w, h) * 0.5, Vector2(w, h)))

	func _draw() -> void:
		var k := size.y / 900.0
		draw_set_transform(Vector2(size.x * 0.5, size.y * 0.8), 0.0, Vector2.ONE * k)
		var rim := Color("4a2b3a")
		_pill(Vector2(0, 3), W + 18, H + 18, Color(rim, 0.35))
		_pill(Vector2.ZERO, W + 14, H + 14, rim)
		_pill(Vector2.ZERO, W, H, Color("d9574a"))
		_pill(Vector2.ZERO, W * 0.74, H, Color("f0a23c"))
		_pill(Vector2.ZERO, W * 0.36, H, Color("ffd98a"))
		for s: float in [-1.0, 1.0]:
			draw_line(Vector2(s * 34, -H * 0.5), Vector2(s * 34, H * 0.5), rim, 3.0, true)
		var b := Vector2(_x * (W * 0.5 - 22.0), 0)
		draw_circle(b, 20.0, rim, true, -1.0, true)
		draw_circle(b, 16.5, Color("fffaf0"), true, -1.0, true)
		draw_circle(b + Vector2(-5, -6), 4.5, Color.WHITE, true, -1.0, true)
		for s: float in [-1.0, 1.0]:
			var word := left if s < 0.0 else right
			if word == "":
				continue
			# The one to press is the one it is running away from.
			var want := _on and _x * s < -0.22
			var at := Vector2(s * (W * 0.5 + 58.0), 0)
			var f := MenuStyleScript.title_font()
			var w := maxf(50.0, f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x + 28.0)
			at.x += s * (w - 50.0) * 0.5
			_pill(at, w + 8, 56, rim)
			_pill(at - Vector2(0, 2 if want else 0), w, 48, Color("ffd35c") if want else Color("fff4dc"))
			draw_string(f, at + Vector2(-w * 0.5, 9), word, HORIZONTAL_ALIGNMENT_CENTER, w, 26, rim)
		for i in 3:
			var c := Vector2((i - 1) * 44.0, -62.0)
			var full := clampf(_done - i, 0.0, 1.0)
			draw_set_transform(Vector2(size.x * 0.5, size.y * 0.8) + c * k, PI * 0.25, Vector2.ONE * k)
			draw_rect(Rect2(-15, -15, 30, 30), rim)
			draw_rect(Rect2(-11, -11, 22, 22), Color("7a5566"))
			draw_rect(Rect2(-11 * full, -11 * full, 22 * full, 22 * full), Color("fffaf0"))
