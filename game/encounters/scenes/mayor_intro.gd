class_name MayorIntro
extends RefCounted
## THE NEW STEWARD'S WELCOME (owner playtest 2026-12-20, D1 and D3: "no intro cutscene, so we
## kind of just got dropped in ... it definitely needs a little something to figure out where
## we're at"; "hired by mayor to gather them?"). About half a minute, hold Esc to skip:
##   1. Mayor Mare trots up to the new steward at the ranch.
##   2. Ponies all over the valley have lost their way home; bring them in, and Sunny Acres
##      Homes finds each one a family. The cutaway is the Depot in its bunting.
##   3. Everypony adores Sunny Acres (why the townponies are so easy about it).
##   4. The one off note, said proudly: not one pony has ever come back.
##   5. A crash off-screen; she does not even turn round: "That'll be the mail." (Derpy.)
##   6. Tumble bounds in: she will show you around.
## Captions are the cinematic's own (pony-colored outline in the bottom bar), one short line
## each, no box to click through. The Mayor is a scene actor (an Npc built from
## data/characters/mayor.tres) and leaves for town after; Tumble is the real companion.

const NpcScript := preload("res://actors/npc/npc.gd")
const BarkScript := preload("res://ui/bark.gd")

## [speaker, words]. Short and spoken; the test keeps them short and dash-free.
const LINES := {
	&"hello": [&"mayor", "There you are! Our new pony steward!"],
	&"lost": [&"mayor", "Ponies all over the valley have lost their way home."],
	&"homes": [&"mayor", "Bring them in, and Sunny Acres finds them families."],
	&"adore": [&"mayor", "Everypony adores Sunny Acres."],
	&"never": [&"mayor", "Not one pony has ever come back!"],
	&"mail": [&"mayor", "...That'll be the mail."],
	&"tumble": [&"mayor", "Tumble here will show you around."],
	&"hi": [&"tumble", "Hi! I know EVERY pony in the valley!"],
}

## How far in front of the player the Mayor stops.
const MAYOR_GAP := 2.9
## The sun over the door (ranch.gd _hang_sun).
const SUN_UP := 5.2
## Tumble ends up between you, this far to the far side of the line from the cameras; the Mayor is ROOM further off by then.
const TUMBLE_AT := 1.1
const ROOM := 1.3


## The Mayor for the scene: an Npc wearing her look, not in the townsfolk group (nopony
## should step round her), walking where she is sent.
static func make_mayor(world: Node, at: Vector3, watch: Node3D) -> Npc:
	var m: Npc = NpcScript.new()
	m.name = "Npc_mayor"
	world.add_child(m)
	m.remove_from_group(NpcScript.GROUP)
	m.global_position = at
	m.setup(load("res://data/characters/mayor.tres") as CharacterDef)
	m.character_id = &"mayor"
	m.watch = watch
	m.face_player_radius = 30.0
	m.walk_speed = 1.9
	return m


## Her real face (pony_acting.gd), or null on a body without one.
static func face(who: Npc) -> PonyActing:
	if who == null or not is_instance_valid(who):
		return null
	var vis := who.get_node_or_null(^"Visuals")
	if vis == null or vis.get_child_count() == 0:
		return null
	var act := PonyActing.attach(vis.get_child(0))
	return act if act.has_face() else null


static func wear(who: Npc, look: StringName) -> void:
	var act := face(who)
	if act != null:
		act.express(look)


## Say a line: her mouth moves for `secs` and the caption shows in her color.
static func say(cin: Cinematic, who: Npc, key: StringName, secs: float) -> void:
	var row: Array = LINES[key]
	cin.line(String(row[1]), StringName(row[0]))
	# Their own voices where there is a take (voice/proof/<who>/say_<the words>.wav), lips and all.
	var path := BarkScript.narrate(cin, StringName(row[0]), String(row[1]))
	if path != "":
		var act := face(who)
		if act != null:
			act.say_line(PonyActing.envelope_of(path))
			return
	if who != null and is_instance_valid(who):
		who.set_talking(true, 0.55)
		who.get_tree().create_timer(secs, false).timeout.connect(func() -> void:
			if is_instance_valid(who):
				who.set_talking(false))


## A line `lead` seconds into a shot, as a shot `call`.
static func say_after(cin: Cinematic, who: Npc, key: StringName, lead: float, secs: float) -> Callable:
	return func() -> void:
		cin.get_tree().create_timer(lead, false).timeout.connect(func() -> void:
			if cin.playing:
				say(cin, who, key, secs))


## Run it. `tumble` is the companion Npc (may be null: the scene plays without her). Returns
## when the scene ends or is skipped; the Mayor is on her way back to town by then.
static func run(ranch: Node, player: Node3D, tumble: Npc) -> void:
	var world := ranch.get_tree().current_scene as Node3D
	var terrain: Object = ranch.get("terrain")
	var ground := func(p: Vector3) -> Vector3:
		return Vector3(p.x, float(terrain.call("height_at", p.x, p.z)) if terrain != null else p.y, p.z)
	var cin := Cinematic.shared(ranch.get_tree())
	var vis := player.get_node_or_null(^"Visuals") as Node3D
	var fwd: Vector3 = -(vis.global_basis.z if vis != null else player.global_basis.z)
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length_squared() > 1e-4 else Vector3.FORWARD
	var side := fwd.cross(Vector3.UP).normalized()
	var p := player.global_position
	var stop: Vector3 = ground.call(p + fwd * MAYOR_GAP)
	var start: Vector3 = ground.call(p + fwd * 9.5 + side * 3.5)
	# Nopony else on her path: a townspony stood where the Mayor starts and faded out as she
	# faded in, so one pony morphed into another (owner, 2026-12-22).
	var aside := StageActor.clear_set(world, p.lerp(start, 0.6), 13.0)
	for h: Array in aside.duplicate():
		if h[0] == tumble:
			StageActor.restore_set([h])
			aside.erase(h)
	var mayor := make_mayor(world, start + Vector3(0, 0.3, 0), player)
	mayor.set_mode_walk_to(stop)
	wear(mayor, &"happy")
	wear(tumble, &"happy")
	# Spike sits where the side shots are taken from: he steps out of the scene after the first.
	var spike := ranch.get("spike") as Node3D
	var mid := p.lerp(stop, 0.5)
	# From the crash on the Mayor stands a step further off (it is a cut), or Tumble is squeezed in between two noses.
	var back: Vector3 = ground.call(p + fwd * (MAYOR_GAP + ROOM))
	var wide := p.lerp(back, 0.5)
	var tumble_to: Vector3 = ground.call(wide + fwd * 0.1 - side * TUMBLE_AT)
	if tumble != null:
		tumble.set_meta(&"in_scene", true)
		# Off to the far side and out of sight until her entrance (render 1: she stood in the
		# back of the two-shot from the start, which spent her entrance).
		tumble.global_position = ground.call(p - side * 9.0 + fwd * 2.0) + Vector3(0, 0.3, 0)
		tumble.set_mode_stand(tumble.global_position)
		tumble.visible = false
	var depot := ranch.get_node_or_null(^"Buildings/Depot") as Node3D
	var door: Vector3 = depot.global_position + depot.global_basis.z * (float(depot.get("depth")) * 0.5) \
		if depot != null else p + fwd * 20.0
	var out: Vector3 = depot.global_basis.z if depot != null else -fwd
	out.y = 0.0
	out = out.normalized()
	var across := out.cross(Vector3.UP).normalized()
	var dg: Vector3 = ground.call(door)
	var shots := [
		# 1. The ranch, from high over your shoulder: here she comes, all smiles.
		{"from": p - fwd * 7.5 + side * 3.2 + Vector3(0, 4.6, 0),
			"to": p - fwd * 5.6 + side * 2.6 + Vector3(0, 3.0, 0),
			"look": p + fwd * 5.0 + Vector3(0, 0.8, 0), "look_to": mid + Vector3(0, 0.9, 0),
			"time": 5.2, "fov": 48.0,
			"call": say_after(cin, mayor, &"hello", 1.6, 2.4)},
		# 2. The two of you, side on: the job.
		{"from": mid + side * 5.4 - fwd * 0.6 + Vector3(0, 1.35, 0),
			"to": mid + side * 5.0 - fwd * 0.4 + Vector3(0, 1.3, 0),
			"look": mid + Vector3(0, 0.85, 0), "time": 3.5, "fov": 40.0,
			"call": func() -> void:
				if spike != null:
					spike.visible = false
				mayor.global_position = stop + Vector3(0, 0.1, 0)
				mayor.set_mode_stand(stop)
				wear(mayor, &"worried")
				say_after(cin, mayor, &"lost", 0.15, 3.0).call()},
		# 3. Sunny Acres Homes in its bunting, a slow push in.
		{"from": dg + out * 13.0 + across * 4.0 + Vector3(0, 3.4, 0),
			"to": dg + out * 7.2 + across * 1.4 + Vector3(0, 3.6, 0),
			# It ends on their sun over the door, and its five notes: both are on everything they own.
			"look": dg + Vector3(0, 2.2, 0), "look_to": dg + Vector3(0, SUN_UP, 0), "time": 7.0, "fov": 46.0,
			"call": func() -> void:
				cin.get_tree().create_timer(5.6, false).timeout.connect(func() -> void:
					if cin.playing:
						SceneSound.play(world, &"acres_tune"))
				say_after(cin, mayor, &"homes", 0.1, 2.6).call()
				say_after(cin, mayor, &"adore", 4.1, 2.4).call()},
		# 4. Her, close and proud. The smile holds a beat too long.
		{"setup": func() -> Dictionary:
				var head := stop + Vector3(0, 1.62, 0) - fwd * 0.35
				# Past your muzzle, not through it: half your dithered face stood in the frame.
				var cam := head - fwd * 2.0 + side * 1.5 + Vector3(0, -0.1, 0)
				return {"from": cam, "to": cam + (head - cam) * 0.12, "look": head},
			"time": 3.6, "fov": 41.0,
			"call": func() -> void:
				mayor.act(&"happy")
				wear(mayor, &"grin")
				say_after(cin, mayor, &"never", 0.3, 2.0).call()},
		# 5. A crash off past the Market. She does not turn round.
		{"from": wide + side * 5.2 + fwd * 0.4 + Vector3(0, 1.4, 0),
			"look": wide + Vector3(0, 0.9, 0), "ease": "hold", "time": 3.0, "fov": 40.0,
			"call": func() -> void:
				cin.line("")
				mayor.global_position = back + Vector3(0, 0.1, 0)
				mayor.set_mode_stand(back)
				wear(mayor, &"happy")
				cin.get_tree().create_timer(0.35, false).timeout.connect(func() -> void:
					if cin.playing:
						SceneSound.play(world, &"bonk", -6.0)
						SceneSound.play(world, &"letters_flutter", -8.0)
						cin.kick(0.06))
				say_after(cin, mayor, &"mail", 1.5, 1.4).call()},
		# 6. Tumble bounds in between you, in from the side: the camera only makes room for her.
		{"holds": true, "from": wide + side * 6.2 - fwd * 0.2 + Vector3(0, 1.5, 0),
			"to": wide + side * 5.9 + Vector3(0, 1.45, 0),
			"look": wide - side * 0.6 + Vector3(0, 0.8, 0), "time": 5.4, "fov": 42.0,
			"call": func() -> void:
				say_after(cin, mayor, &"tumble", 0.2, 2.0).call()
				if tumble != null and is_instance_valid(tumble):
					tumble.global_position = ground.call(p + fwd * 8.6 - side * 1.9) + Vector3(0, 0.1, 0)
					tumble.visible = true
					tumble.run_speed = 4.0
					tumble.walk_speed = 4.2
					tumble.set_mode_walk_to(tumble_to)
				say_after(cin, tumble, &"hi", 2.6, 2.4).call()
				cin.get_tree().create_timer(2.6, false).timeout.connect(func() -> void:
					if tumble != null and is_instance_valid(tumble):
						tumble.act(&"happy", &"jump"))},
	]
	await cin.play(shots, {"freeze": [player], "skippable": Staging.skippable, "host": world})
	StageActor.restore_set(aside)
	if spike != null and is_instance_valid(spike):
		spike.visible = true
	# After: the Mayor heads back to town and is gone once out of sight; Tumble is yours.
	if is_instance_valid(mayor):
		mayor.set_talking(false)
		mayor.global_position = back + Vector3(0, 0.1, 0)
		mayor.set_mode_walk_to(ground.call(p + fwd * 30.0 + side * 12.0))
		mayor.get_tree().create_timer(14.0, false).timeout.connect(func() -> void:
			if is_instance_valid(mayor):
				mayor.queue_free())
	if tumble != null and is_instance_valid(tumble):
		tumble.remove_meta(&"in_scene")
		if face(tumble) != null:
			face(tumble).drop()  # her everyday moods are PonyFace's again
		tumble.visible = true
		tumble.walk_speed = 1.1
		tumble.run_speed = 3.4
		tumble.set_talking(false)
		tumble.global_position = tumble_to + Vector3(0, 0.1, 0)
		tumble.set_mode_follow(player)
