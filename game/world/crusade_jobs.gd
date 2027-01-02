extends RefCounted
## WHAT THE CRUSADERS TRY (world/crusaders.gd). Nine jobs, each out of the show (the wiki's pictures, looked at 2026-12-25;
## docs/SHOW_MOMENTS.md says what they are). All of them: you walk, and sometimes E; the lit patch is where to go; a miss
## costs a moment and never the job; `help` makes it kinder the longer it takes; and it ends in wrong(), whatever you did.
##   pigs     PIG FEEDERS      by your house     five pails to the trough. The pigs do not want slop.  ("The Show Stoppers")
##   cannon   CANNONBALLS      west field        you are under the mattress.  ("something involving a cannon", "The Cutie Mark Chronicles")
##   taffy    TAFFY PULLERS    behind the town   pull, fold, pull. It pulls back.  ("The Show Stoppers")
##   table    CARPENTERS       the town road     four pieces, two nails each. "It's a table."  ("Stare Master")
##   zip      ZIP LINERS       the orchard       three goes, hooves up at the branches. Sap and needles.  ("The Cutie Mark Chronicles")
##   mind     MIND READERS     the square        think of what is on the card. There is one card too many.  ("The Show Stoppers")
##   glider   HANG GLIDERS     west field, beach you are the wind.  ("Call of the Cutie")
##   divers   DEEP SEA DIVERS  the lake          haul up what they find. It is the plug.  ("The Show Stoppers")
##   float    PARADE PONIES    the south meadow  clear the road before the pumpkin. It has no brake.  ("One Bad Apple")

const Steps := preload("res://systems/steps.gd")
const GameProps := preload("res://world/game_props.gd")
const LayersScript := preload("res://world/collision_layers.gd")
const SolidScript := preload("res://world/appleloosa.gd")
const PinScript := preload("res://world/rainboom_play.gd")
const CrittersScript := preload("res://encounters/critters.gd")
const GroundCue := preload("res://world/ground_cue.gd")

const SND := "res://assets/audio/scenes/"
## Where each of them is (the open ground there: data/open_ground.bytes): the first of its spots that nopony's story and no
## thing of one is standing on that morning. In this order, so that no two mornings are in one part of the valley.
const ORDER: Array[String] = ["pigs", "taffy", "cannon", "table", "zip", "mind", "divers", "glider", "float"]
const PLACES := {
	"pigs": {"spots": [[Vector2(-69.0, 21.0), 0.79]], "props": ["aj_pig", "aj_pail", "ap_trough", "cmc_splat", "ribbon_bow"],
		"sounds": ["improve/splash.wav", "swarm/munch.wav", "strays/groan.wav", "improve/horn.wav"]},
	"taffy": {"spots": [[Vector2(-8.0, -33.0), 1.57], [Vector2(-38.0, -44.0), 4.71]], "props": ["cmc_puller", "cmc_taffy", "cmc_splat"],
		"sounds": ["spike/tug.wav", "spike/creak.wav", "rainbow/boing.wav", "zero/splat.wav"]},
	"cannon": {"spots": [[Vector2(-106.0, -3.0), -0.39], [Vector2(-109.0, -24.0), 0.79]], "props": ["party_cannon", "tw_mattress", "cmc_feather", "cmc_helmet"],
		"sounds": ["pinkies/cannon.wav", "rainbow/boing.wav", "zero/splat.wav", "wind/whistle.wav", "visits/pomf.wav"]},
	"table": {"spots": [[Vector2(-43.0, -2.0), 5.11], [Vector2(-50.0, 43.0), 1.18]], "props": ["cmc_sculpt", "cmc_hammer", "imp_price"],
		"sounds": ["improve/stamp_1.wav", "improve/stamp_2.wav", "improve/oops.wav", "improve/lean.wav", "improve/crack_2.wav", "improve/crash.wav"]},
	"zip": {"spots": [[Vector2(-67.0, 56.0), 3.53], [Vector2(-81.0, 86.0), 1.18]], "zone": &"orchard", "props": ["cmc_perch", "cmc_rope", "cmc_splat", "cmc_needles", "bough", "cmc_trunk"],
		"sounds": ["spike/creak.wav", "derpy/whoosh_by.wav", "visits/scramble.wav", "spike/slack.wav", "zero/splat.wav", "derpy/fall_whistle.wav"]},
	"mind": {"spots": [[Vector2(18.0, 53.0), 1.18], [Vector2(7.0, -2.0), 4.71]], "props": ["cmc_table", "cmc_card", "cmc_rug"],
		"sounds": ["mail/flap.wav", "visits/hmph.wav", "improve/ding.wav", "pinkies/low.wav"]},
	"divers": {"spots": [[Vector2(71.5, -36.0), 0.0]], "zone": &"lake", "props": ["cmc_mask", "cmc_plug", "cmc_rope", "tw_teapot", "sw_tuba", "tw_piano", "bubble"],
		"sounds": ["improve/glug.wav", "improve/splash.wav", "spike/tug.wav", "improve/bong.wav", "maud/boulder_plonk.wav"]},
	"glider": {"spots": [[Vector2(50.0, 59.0), 0.39], [Vector2(-100.0, -18.0), 1.96]], "beach": Vector2(23.0, 17.0), "beach_yaw": 1.57, "props": ["cmc_glider", "cmc_rope", "track_flag", "cmc_helmet"],
		"sounds": ["derpy/whoosh_by.wav", "wind/lift.wav", "derpy/fall_whistle.wav", "improve/crack_1.wav", "zero/splat.wav"]},
	"float": {"spots": [[Vector2(39.0, 54.0), 4.71], [Vector2(31.0, 84.0), 1.57]], "props": ["cmc_float", "cmc_wreck", "ursa_hay", "snack_crate"],
		"sounds": ["pinkies/cart.wav", "improve/clunk_1.wav", "improve/crash.wav", "improve/lean.wav", "visits/pomf.wav", "improve/crack_3.wav"]},
}
## What all of them use.
const PROPS: Array = ["cmc_wagon", "cmc_board", "scooter", "cmc_helmet"]
const HELMETS := {&"applebloom": Color("2f6fd6"), &"sweetiebelle": Color("8fd64a"), &"scootaloo": Color("6a35b0")}
const SOUNDS: Array = ["pinkies/whee.wav", "pinkies/whee_all.wav", "improve/stamp_1.wav", "zero/dizzy.wav", "improve/ding.wav", "pinkie/boing.wav", "pinkie/party_pop.wav", "improve/clunk_1.wav",
	"maud/boulder_plonk.wav", "spike/jingle.wav"]


static func make(id: StringName) -> Job:
	var j: Job
	match id:
		&"pigs": j = Pigs.new()
		&"cannon": j = Cannon.new()
		&"taffy": j = Taffy.new()
		&"table": j = Table.new()
		&"zip": j = Zip.new()
		&"mind": j = Mind.new()
		&"glider": j = Glider.new()
		&"divers": j = Divers.new()
		_: j = Float.new()
	j.id = id
	j.name = String(id).capitalize()
	return j


## ONE OF THEM. In its own frame: x to the right, z toward whoever comes up to it.
class Job extends Node3D:
	var id: StringName
	var title := ""
	## What they say to you when you stand there.
	var pitch := "Join in!"
	var host: Node3D
	var laid := false
	var over := false
	var t := 0.0
	var got := 0
	var misses := 0
	## Half of how wide it is, over the ground you may be on.
	var wide := 0.0
	## Where the wagon and the board are.
	var desk := Vector2(-4.6, -2.6)
	var cue_r := 1.0
	var box_left := Vector3.INF
	## Whatever wrong() left, or the way through it: gone when it is played again.
	var litter: Array[Node] = []
	var _held: Node3D
	var _cry := 0.0
	var _step := 0

	# (Each has its own of these.)
	func lay() -> bool: return true
	func begin() -> void: pass
	func play(_delta: float) -> void: pass
	func aim() -> Vector3: return Vector3.INF
	func word() -> String: return ""
	func act() -> void: pass
	func wrong() -> float: return 3.0
	func tail(_delta: float) -> void: pass
	func rest() -> void: pass

	func crew() -> Array[StageActor]:
		return host.call("live")

	## Her of them who does the i-th thing: with one of them left she does them all.
	func who(i: int) -> StageActor:
		var c := crew()
		return c[i % c.size()] if not c.is_empty() else null

	func you() -> CharacterBody3D:
		return host.get("player")

	func at(x: float, z: float, up := 0.0) -> Vector3:
		var p := global_transform * Vector3(x, 0, z)
		return host.call("g", p.x, p.z, up)

	func here(up := 0.0) -> Vector3:
		return at(0, 0, up)

	func door() -> Vector3:
		return at(0, 1.5)

	func far(p: Vector3) -> float:
		var y := you().global_position
		return Vector2(p.x - y.x, p.z - y.z).length()

	func snd(file: String, p: Vector3, db := 0.0, tone := 1.0) -> void:
		host.call("snd", file, p, db, tone)

	func say(i: int, text: String, secs := 2.2) -> void:
		host.call("say", i, text, secs)

	## Where there is something to see when it goes wrong.
	func sight() -> Vector3:
		return here()

	## Of these places in its frame, the one you see best: not where you stand, and as near the middle of the picture as may be.
	func _in_view(places: Array[Vector2]) -> Vector3:
		var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
		var best := at(places[0].x, places[0].y)
		var worth := -INF
		for q in places:
			var p := at(q.x, q.y)
			var w := minf(far(p), 2.2) * 2.0
			if cam != null:
				var d := ((p - cam.global_position) * Vector3(1, 0, 1)).normalized()
				w += d.dot((-cam.global_basis.z * Vector3(1, 0, 1)).normalized()) * 2.0
				# (Not behind you either.)
				w -= 2.0 if d.dot(((you().global_position - cam.global_position) * Vector3(1, 0, 1)).normalized()) > 0.97 else 0.0
			if w > worth:
				worth = w
				best = p
		return best

	func put(prop: StringName, x: float, z: float, yaw := 0.0, up := 0.0) -> Node3D:
		var n := GameProps.make(prop)
		add_child(n)
		n.global_position = at(x, z, up)
		n.rotation.y = yaw
		return n

	func solid(n: Node3D) -> Node3D:
		SolidScript.solid(n, LayersScript.PROPS)
		return n

	## Lies there till they clear up.
	func leave(prop: StringName, x: float, z: float, yaw := 0.0, up := 0.0, tint := Color.WHITE) -> Node3D:
		var n := put(prop, x, z, yaw, up)
		if tint != Color.WHITE:
			GameProps.tint(n, tint)
		litter.append(n)
		return n

	func pop(n: Node3D, big := 1.0) -> Node3D:
		n.scale = Vector3.ONE * 0.05 * big
		n.create_tween().tween_property(n, "scale", Vector3.ONE * big, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		return n

	func later(secs: float, f: Callable) -> void:
		var tw := create_tween()
		tw.tween_interval(secs)
		tw.tween_callback(f)

	func puff(p: Vector3, c := Color(0.93, 0.87, 0.74), n := 7, size := 0.5) -> void:
		# (Right before the lens a puff is all there is to see.)
		var cam := get_viewport().get_camera_3d()
		if cam != null and cam.global_position.distance_to(p) < 3.0:
			size *= 0.4
		CrittersScript.smoke(host, p, n, size * 0.5, c)

	## A pony of theirs somewhere, looking somewhere, at something.
	func pose_at(i: int, x: float, z: float, look: Vector3, clip := &"idle", face := &"happy", up := 0.0) -> void:
		if i >= crew().size():
			return
		var a := crew()[i]
		a.stop()
		a.rotation = Vector3.ZERO
		a.scale = Vector3.ONE
		a.global_position = at(x, z, up)
		a.face(look)
		a.clip(clip)
		a.express(face)

	## On her way there at a trot, not all at once.
	func trot(a: StageActor, to: Vector3, then := Callable(), speed := 3.6) -> void:
		if a == null:
			return
		a.stop()
		a.rotation = Vector3(0, a.rotation.y, 0)
		var d := a.global_position.distance_to(to)
		a.face(to)
		a.clip(&"trot" if d > 0.4 else &"idle")
		a.glide([a.global_position, to], maxf(0.1, d / speed))
		var tw := a.create_tween()
		tw.tween_interval(maxf(0.1, d / speed))
		tw.tween_callback(func() -> void:
			a.clip(&"idle")
			if then.is_valid():
				then.call())

	func throw(n: Node3D, to: Vector3, high: float, secs: float, turns := Vector3.ZERO, then := Callable()) -> void:
		var from := n.global_position
		var was := n.rotation
		var tw := n.create_tween()
		tw.tween_method(func(k: float) -> void:
			n.global_position = from.lerp(to, k) + Vector3(0, high * 4.0 * k * (1.0 - k), 0)
			n.rotation = was + turns * k, 0.0, 1.0, secs)
		if then.is_valid():
			tw.tween_callback(then)

	func hat(a: StageActor, prop: StringName, tint: Color, up := 0.3, back := 0.14, size := 1.0) -> Node3D:
		var n := GameProps.make(prop)
		var stripes := n.find_child("Stripes*", true, false) as Node3D
		if stripes != null:
			stripes.visible = a.id == &"scootaloo"
		GameProps.tint(n, tint)
		var f := a.to_local(a.face_point())
		PinScript.pin(a, n, Transform3D(Basis().scaled(Vector3.ONE * size), Vector3(0, f.y + up, f.z + back)), ["Head", "DEF_Head"])
		return n

	func helmets() -> void:
		for a in crew():
			hat(a, &"cmc_helmet", HELMETS.get(a.id, Color.WHITE))

	## On your back.
	func carry(prop: StringName, up := 1.0, size := 1.0, turn := 0.0) -> Node3D:
		drop_all()
		var vis := you().get_node_or_null(^"Visuals") as Node3D
		_held = GameProps.make(prop)
		(vis if vis != null else you() as Node3D).add_child(_held)
		_held.position = Vector3(0, up, 0.12)
		_held.rotation.y = turn
		_held.scale = Vector3.ONE * size
		return _held

	func drop_all() -> void:
		if is_instance_valid(_held):
			_held.queue_free()
		_held = null

	## A rope, or taffy, from there to there.
	func string(n: Node3D, a: Vector3, b: Vector3, fat := 1.0) -> void:
		var d := b - a
		if d.length() < 0.05:
			return
		n.global_transform = Transform3D(Basis.looking_at(d.normalized(), Vector3.UP if absf(d.normalized().y) < 0.98 else Vector3.RIGHT, true).scaled_local(Vector3(fat, fat, d.length())), a)

	## Good at it. A chime, and they are glad of you.
	func good(i: int, words := "") -> void:
		snd("improve/ding.wav", you().global_position, -6.0, 1.0 + 0.12 * got)
		if words != "":
			say(i, words, 1.8)

	## The set as they have it before anypony has joined.
	func pose() -> void:
		for i in crew().size():
			pose_at(i, -1.4 + 1.4 * i, 1.5, at(0, 9))

	func idle(delta: float) -> void:
		_cry -= delta
		if _cry > 0.0:
			return
		_cry = randf_range(1.6, 3.4)
		var a := who(randi() % 3)
		if a == null or host.call("_flat", here()) > 30.0:
			return
		# (Still at the last one: she finishes that.)
		if a.anim == null or a.anim.current_animation in ["hop", "nod", "look"]:
			return
		a.face(you().global_position)
		a.clip([&"hop", &"nod", &"look"][randi() % 3], 0.12)
		Steps.then(a)

	func after(_delta: float) -> void: pass

	## How they are till evening.
	func lie_about() -> void:
		for a in crew():
			a.express(&"happy" if host.call("box") == "took" else &"neutral")

	## Put back for another go.
	func clear_up() -> void:
		for n: Variant in litter:
			if is_instance_valid(n):
				(n as Node).queue_free()
		litter.clear()
		drop_all()

	## (The present stands where they play: nothing of the job is out while it does.)
	## (Nor in your way: what is hidden is still solid. The taffy puller stood there unseen, 1.8 m of it, 2027-01-02.)
	func stow(away: bool) -> void:
		for c in get_children():
			if not c is Node3D or c in [host.get("_wagon"), host.get("_board"), host.get("_box")]:
				continue
			if away and (c as Node3D).visible:
				c.set_meta(&"stowed", true)
				(c as Node3D).visible = false
				_solid_again(c, false)
			elif not away and c.has_meta(&"stowed"):
				c.remove_meta(&"stowed")
				(c as Node3D).visible = true
				_solid_again(c, true)

	func _solid_again(n: Node, yes: bool) -> void:
		for b: Node in n.find_children("*", "StaticBody3D", true, false) + ([n] if n is StaticBody3D else []):
			b.process_mode = Node.PROCESS_MODE_INHERIT if yes else Node.PROCESS_MODE_DISABLED


# --- pigs ------------------------------------------------------------------------------------------------------------------

class Pigs extends Job:
	var pigs: Array[Node3D] = []
	var pails: Array[Node3D] = []
	var trough: Node3D
	var slop: Node3D
	var full: Array[float] = [0.0, 0.0, 0.0]
	var where: Array[Vector2] = [Vector2(-2.2, 0.4), Vector2(2.4, 0.8), Vector2(0.6, 2.4)]
	var _fled := 0.0

	const PAILS: Array[Vector2] = [Vector2(5.6, 4.4), Vector2(-5.4, 5.0), Vector2(0.4, 7.0), Vector2(5.0, 5.4), Vector2(-4.6, 5.8)]
	const TROUGH := Vector2(0.0, -2.6)

	func _init() -> void:
		title = "PIG FEEDERS"
		pitch = "Five pails! How hard can it be?"
		desk = Vector2(-6.4, -1.6)

	func lay() -> bool:
		if trough == null:
			trough = solid(put(&"ap_trough", TROUGH.x, TROUGH.y))
			slop = put(&"cmc_splat", TROUGH.x, TROUGH.y, 0, 0.0)
			GameProps.tint(slop, Color("8a6a3a"))
			slop.visible = false
			return false
		if pigs.size() < 3:
			var p := put(&"aj_pig", where[pigs.size()].x, where[pigs.size()].y, randf() * 6.0)
			p.scale = Vector3.ONE * 1.25
			p.add_to_group(&"small_thing")
			pigs.append(p)
			return false
		for p in PAILS:
			pails.append(put(&"aj_pail", p.x, p.y))
		return true

	func pose() -> void:
		pose_at(0, -1.6, -3.9, at(0, 6))
		pose_at(1, 0.0, -4.3, at(0, 6))
		pose_at(2, 1.6, -3.9, at(0, 6), &"idle", &"cocky")

	func begin() -> void:
		for p in pails:
			p.visible = true
		slop.visible = false
		full = [0.0, 0.0, 0.0]
		say(2, "Slop goes in the trough!", 2.4)

	func aim() -> Vector3:
		cue_r = 1.1 if _held == null else 1.6
		return at(PAILS[mini(got, 4)].x, PAILS[mini(got, 4)].y) if _held == null else at(TROUGH.x, TROUGH.y + 1.0)

	func play(delta: float) -> void:
		if _held == null:
			if far(aim()) < 1.9:
				carry(&"aj_pail", 1.12, 1.0)
				if got < pails.size():
					pails[got].visible = false
				snd("improve/clunk_1.wav", you().global_position, -12.0, 1.4)
		elif far(at(TROUGH.x, TROUGH.y)) < 2.5:
			drop_all()
			got += 1
			snd("improve/splash.wav", trough.global_position, -4.0)
			slop.visible = true
			slop.global_position = at(TROUGH.x, TROUGH.y, 0.64 + 0.012 * got)
			slop.scale = Vector3(0.6 + 0.1 * got, 1.0, 0.36)
			good(got, ["", "They love it!", "", "They're not eatin'.", "One more!", ""][got])
			if got >= 5:
				over = true
				return
		_pigs(delta)

	## They come for whoever has a pail, not very fast. One has it, and is full for a while.
	func _pigs(delta: float) -> void:
		for i in 3:
			var p := pigs[i]
			full[i] -= delta
			var to := you().global_position if _held != null and full[i] <= 0.0 else at(where[i].x, where[i].y)
			var d := (to - p.global_position) * Vector3(1, 0, 1)
			var speed := maxf(1.7, 3.7 - 0.7 * misses - 0.02 * t) if _held != null and full[i] <= 0.0 else 1.5
			if d.length() > 0.7:
				_walk(p, d.normalized() * minf(speed * delta, d.length()))
			elif _held != null and full[i] <= 0.0 and t > 2.0:
				drop_all()
				misses += 1
				full[i] = 9.0
				snd("swarm/munch.wav", p.global_position, 0.0, 0.8)
				p.create_tween().tween_property(p, "scale", Vector3.ONE * 1.25, 0.6).from(Vector3(1.8, 1.1, 1.5)).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
				say(0, ["He ate the pail!", "That one, too!", "He is SO fed!"][(misses - 1) % 3], 2.0)

	func _walk(p: Node3D, v: Vector3) -> void:
		var q := p.global_position + v
		p.global_position = host.call("g", q.x, q.z)
		p.rotation.y = lerp_angle(p.rotation.y, atan2(-v.x, -v.z) - global_rotation.y, 0.15)
		p.rotation.z = 0.07 * sin(t * 16.0 + p.get_index())

	## The pigs look at the trough. The pigs look at the Crusaders.
	func sight() -> Vector3:
		return at(0, -4.0)

	func wrong() -> float:
		_fled = 0.0
		for i in 3:
			var a := who(i) if i < crew().size() else null
			var p := pigs[i]
			p.rotation.z = 0.0
			p.look_at(at(0, -4.2) + Vector3(0, p.global_position.y - at(0, -4.2).y, 0))
			if a != null:
				a.express(&"worried")
		say(1, "Why are they looking at US?", 2.2)
		snd("strays/groan.wav", pigs[0].global_position, -4.0, 1.5)
		later(1.7, func() -> void:
			for i in 3:
				throw(pigs[i], at(-1.2 + 1.2 * i, -4.0), 1.1, 0.5)
			snd("improve/splash.wav", at(0, -4), 2.0, 0.8))
		later(2.1, func() -> void:
			for k in 3:
				puff(at(-1.2 + 1.2 * k, -4.0, 0.6), Color("8a6a45"), 8, 1.0)
			snd("zero/dizzy.wav", at(0, -4), -6.0))
		later(2.3, _swap)
		return 5.4

	## (In the brown cloud.) They are in the trough; a pig has the bow.
	func _swap() -> void:
		for i in crew().size():
			var x := (i - (crew().size() - 1) * 0.5) * 0.72
			pose_at(i, TROUGH.x + x, TROUGH.y, at(x, 6), &"sit", &"deadpan", 0.28)
		for i in 3:
			pigs[i].global_position = at([-1.5, 0.1, 1.7][i], [-4.4, -4.9, -4.3][i])
			pigs[i].look_at(at(0, 6) + Vector3(0, pigs[i].global_position.y - at(0, 6).y, 0))
		slop.visible = false
		var bow := GameProps.make(&"ribbon_bow")
		GameProps.tint(bow, Color(0.96, 0.24, 0.42))
		pigs[1].add_child(bow)
		bow.position = Vector3(0, 0.78, -0.42)
		bow.scale = Vector3.ONE * 1.1
		litter.append(bow)
		for k in 6:
			var s := leave(&"cmc_splat", [-3.0, 2.6, -1.1, 3.6, 0.8, -4.1][k], [-3.4, -4.4, 0.2, -0.6, 1.9, 1.6][k], k * 1.3, 0.01, Color("76502e"))
			s.scale = Vector3.ONE * [1.2, 0.9, 0.7, 1.0, 0.6, 0.8][k]
		later(1.0, func() -> void: say(0, "...That pig's got my bow." if who(0).id == &"applebloom" else "...Whose bow is that?", 2.4))

	func after(delta: float) -> void:
		t += delta
		for i in pigs.size():
			pigs[i].rotation.x = 0.05 * sin(t * 3.0 + i * 2.0)

	func rest() -> void:
		if litter.is_empty():
			_swap()

	func lie_about() -> void:
		pass


# --- the cannon ----------------------------------------------------------------------------------------------------------------

class Cannon extends Job:
	var gun: Node3D
	var barrel: Node3D
	var bed: Node3D
	var _to := Vector3.ZERO
	var _t := 0.0
	var _fly: StageActor
	var _shots := 0

	const GUN := Vector2(0.0, -6.0)
	const TELL := 3.3
	const FLIGHT := 1.35
	## How high the burst mattress is: they sit on it. (Thrown to 0.4 they sat a hoof's width over it, and put there later, 0.2, in it.)
	const FLAT := 0.35
	const ON_BED := 0.3

	func _init() -> void:
		title = "CANNONBALLS"
		pitch = "We need somepony under the mattress."
		desk = Vector2(-4.2, -5.6)
		wide = 6.0

	func door() -> Vector3:
		return at(1.6, -3.4)

	func lay() -> bool:
		if gun == null:
			gun = solid(put(&"party_cannon", GUN.x, GUN.y))
			barrel = gun.find_child("Barrel*", true, false)
			barrel.rotation.x = -0.6
			return false
		if bed == null:
			bed = put(&"tw_mattress", 1.8, -2.4, 0.3, 0.02)
			bed.scale = Vector3.ONE * 0.6
			bed.add_to_group(&"small_thing")
			return false
		helmets()
		return true

	func pose() -> void:
		bed.visible = true
		pose_at(0, -1.5, -6.6, at(0, 4))
		pose_at(1, 1.6, -6.4, at(0, 4))
		pose_at(2, 0.2, -4.4, at(0, 4), &"idle", &"cocky")

	func begin() -> void:
		bed.visible = false
		carry(&"tw_mattress", 1.28, 0.62, PI * 0.5)
		_shots = 0
		say(2, "Be where I land!", 2.2)
		_next()

	func _next() -> void:
		_step = 0
		_t = 0.0
		_fly = who(2 - _shots)
		# Never far, and never where you are already.
		var spots: Array[Vector2] = [Vector2(-3.4, 1.0), Vector2(3.6, 3.4), Vector2(-2.6, 5.6), Vector2(3.0, 0.2)]
		var s := spots[_shots % 4]
		_to = at(s.x, s.y)
		_fly.stop()
		_fly.clip(&"idle")
		_fly.global_position = gun.global_transform * Vector3(0, 1.0, 0.75)
		_fly.face(_to)
		barrel.rotation.x = -0.75
		snd("wind/whistle.wav", gun.global_position, -10.0, 1.6)

	func aim() -> Vector3:
		cue_r = 1.55 + 0.35 * misses
		return _to

	func play(delta: float) -> void:
		_t += delta
		match _step:
			0:
				_fly.rotation.z = 0.12 * sin(_t * 30.0) * clampf(_t - 1.8, 0, 1)
				if _t >= TELL + 0.4 * misses:
					_step = 1
					_t = 0.0
					snd("pinkies/cannon.wav", gun.global_position, 2.0)
					puff(gun.global_transform * Vector3(0, 1.6, 1.0), Color.WHITE, 8, 0.45)
					gun.create_tween().tween_property(gun, "scale", Vector3.ONE, 0.5).from(Vector3(1.15, 0.8, 1.2)).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
					_fly.express(&"grin")
					_fly.clip(&"jump", 0.05)
					throw(_fly, _to + Vector3(0, 1.3, 0), 5.2, FLIGHT, Vector3(-TAU, 0, 0))
					say(2 - _shots, ["WHEEEE!", "I can see my HOUSE!", "Is this SAFE?", "AGAIN!"][_shots % 4], 1.4)
			1:
				if _t >= FLIGHT:
					_land()
			2:
				if _t > 1.7:
					_shots += 1
					if got >= 4 or _shots >= 5:
						over = true
					else:
						_next()

	func _land() -> void:
		_step = 2
		_t = 0.0
		var a := _fly
		a.rotation.x = 0.0
		if far(_to) < 2.1 + 0.35 * misses:
			got += 1
			snd("rainbow/boing.wav", _to, 2.0, 1.0 + 0.1 * got)
			good(0)
			if is_instance_valid(_held):
				_held.create_tween().tween_property(_held, "scale", Vector3.ONE * 0.62, 0.5).from(Vector3(0.75, 0.3, 0.75)).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			for k in got:
				_feather(_to + Vector3(0, 1.6, 0), 1.2)
			throw(a, at(-3.6 + 1.2 * _shots, -3.0), 2.2, 0.8, Vector3.ZERO, func() -> void:
				a.clip(&"hop")
				a.express(&"laugh"))
		else:
			misses += 1
			snd("zero/splat.wav", _to)
			puff(_to + Vector3(0, 0.3, 0), Color("9a7a52"), 6, 0.6)
			a.global_position = _to
			a.clip(&"lie", 0.03)
			a.squash(Vector3(0, 1, 0), 0.4, 0.5)
			a.express(&"dazed")
			say(2 - _shots, ["I'm okay!", "Still okay!", "Mostly okay!"][(misses - 1) % 3], 1.8)
			later(1.3, func() -> void: trot(a, at(-3.6 + 1.2 * _shots, -3.0), Callable(), 5.0))

	func _feather(p: Vector3, wild: float) -> Node3D:
		var f := GameProps.make(&"cmc_feather")
		add_child(f)
		litter.append(f)
		f.global_position = p
		var q := p + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * wild * 2.4
		var to: Vector3 = host.call("g", q.x, q.z, 0.05)
		var a := randf() * TAU
		f.create_tween().tween_method(func(k: float) -> void:
			f.global_position = p.lerp(to, k) + Vector3(sin(k * 9.0 + a) * 0.5 * (1.0 - k), 1.4 * sin(k * PI) * wild * 0.5, cos(k * 7.0 + a) * 0.4 * (1.0 - k))
			f.rotation = Vector3(-PI * 0.5 + 1.1 * sin(k * 11.0) * (1.0 - k), a + k * 3.0, 0.7 * cos(k * 8.0) * (1.0 - k)), 0.0, 1.0, randf_range(1.4, 3.2))
		return f

	## All of them in it at once, and all of what was in the mattress.
	func sight() -> Vector3:
		return at(0.4, 2.6)

	func wrong() -> float:
		drop_all()
		say(1, "Now ALL of us!", 1.6)
		for i in crew().size():
			var a := crew()[i]
			a.stop()
			a.rotation = Vector3.ZERO
			a.global_position = gun.global_transform * Vector3(0.0, 1.0 + 0.35 * i, 0.6 - 0.2 * i)
			a.face(at(0, 6))
		snd("wind/whistle.wav", gun.global_position, -8.0, 1.2)
		bed.visible = true
		bed.global_position = at(0.4, 2.6, 0.02)
		bed.scale = Vector3.ONE * 0.95
		later(1.6, func() -> void:
			snd("pinkies/cannon.wav", gun.global_position, 6.0, 0.7)
			puff(gun.global_transform * Vector3(0, 1.4, 0.4), Color.WHITE, 12, 0.8)
			throw(gun, at(GUN.x - 1.0, GUN.y - 1.6, 0.35), 1.6, 0.9, Vector3(-PI * 0.9, 0.3, 0.2))
			for i in crew().size():
				var a := crew()[i]
				a.clip(&"jump", 0.05)
				a.express(&"gasp")
				throw(a, at(0.4 + 0.75 * (i - (crew().size() - 1) * 0.5), 2.6, ON_BED), 7.0, 1.7, Vector3(TAU, 0, 0)))
		later(3.35, func() -> void:
			snd("visits/pomf.wav", at(0.4, 2.6), 4.0, 0.7)
			_burst()
			for a in crew():
				a.clip(&"sit", 0.05)
				a.express(&"dazed_goofy"))
		later(4.7, func() -> void: say(2, "Did it work? Is there a mark?", 2.4))
		return 7.0

	func _burst() -> void:
		bed.scale = Vector3(1.05, FLAT, 1.0)
		for k in 26:
			_feather(at(0.4, 2.6, 0.8), 1.9)

	func rest() -> void:
		if litter.size() < 20:
			bed.visible = true
			bed.global_position = at(0.4, 2.6, 0.02)
			_burst()
			gun.global_position = at(GUN.x - 1.0, GUN.y - 1.6, 0.35)
			gun.rotation = Vector3(-PI * 0.9, 0.3, 0.2)
			for i in crew().size():
				pose_at(i, 0.4 + 0.75 * (i - (crew().size() - 1) * 0.5), 2.6, at(0, 9), &"sit", &"dazed_goofy", ON_BED)

	func lie_about() -> void:
		pass

	func clear_up() -> void:
		super()
		gun.global_position = at(GUN.x, GUN.y)
		gun.rotation = Vector3.ZERO
		bed.global_position = at(1.8, -2.4, 0.02)
		bed.scale = Vector3.ONE * 0.6
		for a in crew():
			a.stop()
			a.rotation = Vector3.ZERO


# --- taffy ---------------------------------------------------------------------------------------------------------------------

class Taffy extends Job:
	var pot: Node3D
	var crank: Node3D
	var strand: Node3D
	var on := false
	var _pull := 0.0
	var _far := false
	var _creak := 0.0
	var _set := 0.0

	var _heap := Vector3.ZERO

	const SET := 1.3
	const POT := Vector2(0.0, -3.0)
	const HOOK := Vector3(0, 1.0, 1.05)

	func _init() -> void:
		title = "TAFFY PULLERS"
		pitch = "Take the end and back up!"
		desk = Vector2(-3.6, -2.2)
		wide = 4.0

	func lay() -> bool:
		if pot == null:
			pot = solid(put(&"cmc_puller", POT.x, POT.y))
			crank = pot.find_child("Crank*", true, false)
			return false
		strand = put(&"cmc_taffy", 0, 0)
		strand.visible = false
		return true

	func pose() -> void:
		pose_at(0, 1.6, -2.6, at(0, 4))
		pose_at(1, -1.7, -2.5, at(0, 4), &"sit", &"happy", 0.4)
		pose_at(2, 2.3, -4.0, at(0, 4), &"idle", &"grin")

	func _hook() -> Vector3:
		return pot.global_transform * HOOK

	func _need() -> float:
		return [3.6, 4.2, 4.8, 5.2, 5.2][got]

	func begin() -> void:
		on = false
		_far = false
		say(0, "Pull it, fold it, pull it!", 2.4)

	func word() -> String:
		return "take the end" if not on and far(_hook()) < 2.4 else ""

	func act() -> void:
		on = true
		_far = false
		strand.visible = true
		snd("spike/tug.wav", _hook(), -4.0, 1.3)

	func aim() -> Vector3:
		if not on or _far:
			cue_r = 1.2
			return at(POT.x, POT.y + 1.9)
		cue_r = 1.3
		var out := (you().global_position - _hook()) * Vector3(1, 0, 1)
		var way := (at(0, 5) - at(0, 0)).normalized() if out.length() < 1.2 else out.normalized()
		# (Out over the grass, and not round behind the machine.)
		way = (way + (at(0, 5) - at(0, 0)).normalized() * 0.6).normalized()
		var p := _hook() + way * (_need() + 0.5)
		return host.call("g", p.x, p.z)

	func play(delta: float) -> void:
		if not on:
			return
		var y := you().global_position
		var long := far(_hook())
		_pull = long
		var mouth := y + Vector3(0, 0.95, 0) + (_hook() - y).normalized() * 0.45
		string(strand, _hook(), mouth, clampf(2.6 / maxf(long, 1.0), 0.45, 1.5) * (1.0 + 0.2 * got))
		_creak -= delta
		if long > _need() * 0.7 and _creak <= 0.0:
			_creak = 0.7
			snd("spike/creak.wav", mouth, -8.0, 1.0 + 0.1 * long)
		if not _far and long > _need():
			# Held there a moment, till it has set.
			_set += delta * (1.0 + 0.5 * misses)
			if _set < SET:
				if _set - delta <= 0.0:
					say(got, ["Hold it... hold it...", "Hoooold it...", "Don't let go...", "Hold it..."][mini(got, 3)], 1.0)
				strand.scale = strand.scale * Vector3(1.0 + 0.06 * sin(t * 40.0), 1.0, 1.0)
				return
			_set = 0.0
			_far = true
			snd("improve/ding.wav", y, -8.0, 0.9)
			say(got, ["Now fold it! Back here!", "Fold it again!", "And again!", "One more fold!"][mini(got, 3)], 1.9)
		elif _far and long < 2.3:
			_far = false
			got += 1
			crank.create_tween().tween_property(crank, "rotation:z", crank.rotation.z + TAU, 0.7).set_trans(Tween.TRANS_BACK)
			good(got, ["", "It's getting BIGGER!", "", "Is it s'posed to do that?", "", ""][got])
			if got >= 5:
				over = true
		elif long > _need() + 3.4:
			# Too far: it is out of your teeth, and back on the hook with a slap.
			on = false
			_far = false
			misses += 1
			strand.visible = false
			snd("rainbow/boing.wav", _hook(), 0.0, 0.8)
			say(1, "It bit you back!", 1.8)

	## It pulls back.
	func sight() -> Vector3:
		return _heap

	func wrong() -> float:
		on = false
		_heap = _in_view([Vector2(0, 1.6), Vector2(2.6, 0.2), Vector2(-2.4, 1.4)])
		strand.visible = true
		string(strand, _hook(), _hook() + (at(0, 5) - at(0, 0)).normalized() * 2.4 + Vector3(0, -0.4, 0), 1.7)
		say(0, "Uh. It's still goin'.", 1.8)
		crank.create_tween().tween_property(crank, "rotation:z", crank.rotation.z + TAU * 5.0, 2.4).set_ease(Tween.EASE_IN)
		snd("spike/tug.wav", _hook(), 2.0, 0.7)
		for i in crew().size():
			var a := crew()[i]
			later(0.9 + 0.35 * i, func() -> void:
				a.express(&"gasp")
				a.clip(&"struggle")
				throw(a, _lump(i), 1.2, 0.45, Vector3.ZERO, func() -> void:
					snd("zero/splat.wav", a.global_position, -4.0, 1.2)))
		later(2.4, func() -> void:
			snd("rainbow/boing.wav", _hook(), 4.0, 0.6)
			puff(_heap + Vector3(0, 0.6, 0), Color("ff9ec8"), 9, 0.8)
			strand.visible = false
			_stick())
		later(3.6, func() -> void: say(2, "Let go of my tail!", 1.8))
		later(5.2, func() -> void: say(1, "That's MY tail.", 1.8))
		return 7.2

	func _lump(i: int) -> Vector3:
		var n := maxi(crew().size(), 1)
		var a := TAU * i / n + 0.5
		return _heap + global_basis * Vector3(sin(a) * 0.62, 0, cos(a) * 0.62)

	## Back to back, and all wound round.
	func _stick() -> void:
		for i in crew().size():
			var a := crew()[i]
			a.stop()
			a.rotation = Vector3.ZERO
			a.global_position = _lump(i)
			a.face(_lump(i) * 2.0 - _heap)
			a.clip(&"sit", 0.05)
			a.express([&"worried", &"deadpan", &"angry"][i % 3])
		for k in 9:
			var ring := TAU * k / 9.0
			var p := _heap + Vector3(sin(ring) * 1.02, 0.42 + 0.12 * sin(ring * 2.0), cos(ring) * 1.02)
			var q := _heap + Vector3(sin(ring + 0.75) * 1.02, 0.5 + 0.12 * sin(ring * 2.0 + 1.5), cos(ring + 0.75) * 1.02)
			var s := leave(&"cmc_taffy", 0, 0)
			string(s, p, q, 1.25)
		var top := leave(&"cmc_taffy", 0, 0)
		string(top, _hook(), _heap + Vector3(0, 0.75, 0), 0.6)
		for k in 4:
			var s := leave(&"cmc_splat", [-2.2, 1.9, 0.6, -0.9][k], [1.6, 1.2, 2.6, -0.8][k], k * 1.7, 0.01, Color("ff8fc2"))
			s.scale = Vector3.ONE * [0.9, 0.7, 1.0, 0.6][k]

	func rest() -> void:
		if litter.is_empty():
			_heap = at(0, 1.2)
			_stick()

	func lie_about() -> void:
		pass

	func clear_up() -> void:
		super()
		strand.visible = false


# --- carpenters -------------------------------------------------------------------------------------------------------------------

class Table extends Job:
	var thing: Node3D
	var parts: Array[Node3D] = []
	var hammer: Node3D
	var ring: Sprite3D
	var _k := 0.0
	var _wait := 0.0
	var _bent := 0
	var _fetch := true
	var _nails := 0
	var pile: Node3D

	## What is left of the wood, and where it goes.
	const PILE := Vector2(5.2, 3.8)
	## Where they stand back to, beside it and not before you; the last of them gets the hat.
	const ROW: Array[Vector2] = [Vector2(3.0, -1.6), Vector2(3.3, -0.2), Vector2(3.0, 1.2)]
	const NAILS: Array[Vector2] = [Vector2(1.7, 1.0), Vector2(-1.7, 0.8), Vector2(-0.7, 1.9), Vector2(0.9, 1.9)]
	const BEAT := 1.5
	const HIT := 0.34

	func _init() -> void:
		title = "CARPENTERS"
		pitch = "It's only got eight nails!"
		desk = Vector2(-4.4, -1.6)

	func door() -> Vector3:
		return at(0, 1.8)

	func lay() -> bool:
		if thing == null:
			thing = solid(put(&"cmc_sculpt", 0, 0))
			for i in 4:
				var p := thing.find_child("P%d" % i, true, false) as Node3D
				p.visible = false
				parts.append(p)
			return false
		if pile == null:
			pile = put(&"cmc_sculpt", PILE.x, PILE.y, 0.8)
			(pile.find_child("Legs*", true, false) as Node3D).visible = false
			_heap()
			return false
		ring = Sprite3D.new()
		ring.texture = GroundCue.picture(&"ring")
		ring.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		ring.shaded = false
		ring.no_depth_test = true
		ring.pixel_size = 0.008
		add_child(ring)
		ring.visible = false
		return true

	## The pieces lying in a heap, those not up yet.
	func _heap() -> void:
		for i in 4:
			var p := pile.find_child("P%d" % i, true, false) as Node3D
			p.visible = i >= got + int(not _fetch)
			p.position = Vector3([0.0, 0.5, -0.4, 0.1][i], 0.12 + 0.1 * i, [0.0, 0.3, 0.2, -0.4][i])
			p.rotation = Vector3([0.0, 1.45, 1.4, 0.15][i], i * 1.9, 0.0)

	func pose() -> void:
		_fetch = true
		_heap()
		for p in parts:
			p.visible = false
		pose_at(0, -3.0, 1.0, here(), &"idle", &"determined")
		pose_at(1, 2.7, -1.6, here())
		pose_at(2, 0.2, -3.0, here(), &"idle", &"cocky")

	func begin() -> void:
		_k = 0.0
		_wait = 0.0
		_bent = 0
		_fetch = true
		_heap()
		say(2, "Bring us that wood!", 2.2)

	func aim() -> Vector3:
		cue_r = 1.0
		var n := PILE if _fetch else NAILS[mini(got, 3)]
		return at(n.x, n.y)

	func word() -> String:
		return "hammer" if not _fetch and _wait <= 0.0 and far(aim()) < 1.7 else ""

	func play(delta: float) -> void:
		_wait -= delta
		_k = fposmod(_k + delta / BEAT, 1.0)
		if _fetch:
			ring.visible = false
			if _wait <= 0.0 and far(aim()) < 1.7:
				_fetch = false
				_heap()
				hammer = carry(&"cmc_hammer", 1.1, 1.3)
				hammer.rotation = Vector3(0, 0, 1.2)
				# (The piece itself, over your back.)
				var all := GameProps.make(&"cmc_sculpt")
				for c in ["Legs", "P0", "P1", "P2", "P3"]:
					(all.find_child(c + "*", true, false) as Node3D).visible = c == "P%d" % got
				hammer.add_child(all)
				var mine := all.find_child("P%d*" % got, true, false) as Node3D
				mine.position = Vector3(0, 0.1, 0)
				all.scale = Vector3.ONE * 0.6
				snd("improve/clunk_1.wav", you().global_position, -8.0, 1.2)
				if got == 0:
					say(0, "Hit it when the ring's tiny!", 2.6)
			return
		var near := far(aim()) < 1.7
		ring.visible = near and _wait <= 0.0
		if ring.visible:
			# Closes, stays small for a moment, opens again.
			var s := maxf(0.0, 1.0 - _k / (1.0 - HIT)) if _k < 1.0 - HIT else 0.0
			ring.global_position = aim() + Vector3(0, 1.0, 0)
			ring.scale = Vector3.ONE * (0.32 + 1.1 * s)
			ring.modulate = Color(0.45, 1.0, 0.4) if s == 0.0 else Color(1.0, 0.85, 0.35)

	func act() -> void:
		var fine := _k >= 1.0 - HIT - 0.08 or _k < 0.06 or _bent > 0
		if is_instance_valid(hammer):
			hammer.create_tween().tween_property(hammer, "rotation:z", 1.2, 0.3).from(-0.4).set_trans(Tween.TRANS_BACK)
		var p := aim()
		if not fine:
			_bent += 1
			misses += 1
			_wait = 0.5
			snd("improve/oops.wav", p, -4.0)
			say(1, "You bent it! Again!", 1.6)
			return
		snd("improve/stamp_%d.wav" % (1 + got % 2), p, 0.0, 1.0 + 0.1 * got + 0.15 * _nails)
		_nails += 1
		if _nails == 1:
			_wait = 0.4
			_k = 0.0
			puff(p + Vector3(0, 0.5, 0), Color("cfe4ff"), 3, 0.3)
			say(got, ["And one more!", "Again!", "Harder!", "And again!"][got], 1.2)
			return
		_nails = 0
		var part := parts[got]
		part.visible = true
		part.scale = Vector3.ONE * 0.2
		part.create_tween().tween_property(part, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		# (Whatever was bent stays crooked.)
		part.rotation.z = 0.16 * _bent * (1.0 if got % 2 == 0 else -1.0)
		puff(p + Vector3(0, 0.5, 0), Color("cfe4ff"), 4, 0.4)
		_bent = 0
		_wait = 0.7
		_k = 0.0
		got += 1
		_fetch = true
		later(0.35, drop_all)
		good(got, ["", "It's coming along!", "Taller!", "Is that a leg?", ""][got])
		if got >= 4:
			over = true

	## They stand back. It is something.
	func wrong() -> float:
		drop_all()
		ring.visible = false
		got = 4
		_heap()
		for i in 4:
			parts[i].visible = true
		for i in crew().size():
			trot(crew()[i], at(ROW[i].x, ROW[i].y), func() -> void:
				for a in crew():
					a.face(here()))
		later(1.4, func() -> void: say(1, "...It's a table.", 2.0))
		later(3.3, func() -> void:
			snd("improve/lean.wav", here(), 0.0)
			var tw := thing.create_tween()
			tw.tween_method(func(k: float) -> void: thing.rotation.z = 0.05 * sin(k * 22.0) + 0.13 * k, 0.0, 1.0, 1.5))
		later(4.9, func() -> void:
			snd("improve/crack_2.wav", here(), 0.0)
			var top := parts[3]
			throw(top, at(ROW[crew().size() - 1].x, ROW[crew().size() - 1].y, 1.25), 0.8, 0.45, Vector3(0, 0, 0.4), func() -> void:
				snd("improve/crash.wav", here(), -4.0)
				var a := crew()[crew().size() - 1]
				a.clip(&"sit", 0.05)
				a.express(&"dazed")
				_price()))
		later(6.4, func() -> void: say(2, "It's a HAT.", 2.0))
		return 8.2

	## Somepony has been, and would like to buy it.
	func _price() -> void:
		var tag := leave(&"imp_price", -1.0, 1.3, -0.2)
		tag.scale = Vector3.ONE * 0.9

	func rest() -> void:
		if litter.is_empty():
			for p in parts:
				p.visible = true
			thing.rotation.z = 0.13
			_price()
			for i in crew().size():
				pose_at(i, ROW[i].x, ROW[i].y, at(0, 9), &"idle", &"neutral")
			parts[3].global_position = at(ROW[crew().size() - 1].x, ROW[crew().size() - 1].y, 1.25)

	func clear_up() -> void:
		super()
		thing.rotation = Vector3.ZERO
		for i in 4:
			parts[i].visible = false
			parts[i].rotation = Vector3.ZERO
		parts[3].position = Vector3(0, 2.0, 0)


# --- the zip line --------------------------------------------------------------------------------------------------------------------

class Zip extends Job:
	var perch: Node3D
	var post: Node3D
	var rope: Node3D
	var twigs: Array[Node3D] = []
	var _u := -1.0
	var _up := 0.0
	var _tuck := 0.0
	var _hit := {}
	var _snapped := false
	var _rode := false
	var _wait := 0.0

	const A := Vector2(0.0, -8.4)
	const B := Vector2(0.0, 7.6)
	const TOP := 4.95
	const LOW := 1.95
	const TWIGS: Array[float] = [0.36, 0.68]
	const RUN := 4.4

	func _init() -> void:
		title = "ZIP LINERS"
		pitch = "It's tied on real good! Hop on!"
		desk = Vector2(-4.2, -5.6)
		wide = 6.0

	func door() -> Vector3:
		return at(A.x - 0.2, A.y + 2.0)

	func lay() -> bool:
		if perch == null:
			perch = solid(put(&"cmc_perch", A.x, A.y))
			GameProps.uncut(perch)
			return false
		if post == null:
			post = put(&"aj_post", B.x, B.y)
			post.scale = Vector3(1.0, 1.5, 1.0)
			rope = put(&"cmc_rope", 0, 0)
			_string()
			return false
		for k in TWIGS.size():
			var tw := put(&"bough", 0, 0, PI * 0.5 + k * PI)
			tw.global_position = _on(TWIGS[k]) + Vector3(0, -1.65, 0) + global_basis.x * (1.0 if k == 0 else -1.0)
			tw.scale = Vector3.ONE * 0.8
			twigs.append(tw)
			var foot := tw.global_position
			var tree := put(&"cmc_trunk", 1.0 if k == 0 else -1.0, 0.0)
			tree.global_position = host.call("g", foot.x, foot.z)
			tree.scale.y = maxf(0.6, (foot.y - tree.global_position.y) / 2.4)
			# (She sits up on it: neither goes for the lens.)
			GameProps.uncut(tw)
			GameProps.uncut(tree)
		helmets()
		return true

	func _string() -> void:
		rope.visible = true
		string(rope, at(A.x, A.y, TOP), at(B.x, B.y, LOW))

	func _on(u: float) -> Vector3:
		return at(A.x, A.y, TOP).lerp(at(B.x, B.y, LOW), u) - Vector3(0, 0.35 * 4.0 * u * (1.0 - u), 0)

	func pose() -> void:
		_snapped = false
		_string()
		pose_at(0, -0.5, -9.0, at(0, 8), &"idle", &"happy", 3.66)
		pose_at(1, 1.5, -6.6, at(0, 8))
		pose_at(2, 0.4, -7.9, at(0, 8), &"idle", &"grin", 3.66)

	func begin() -> void:
		_u = -1.0
		_wait = 0.0
		say(2, "Hooves UP at the branches!", 2.4)

	func aim() -> Vector3:
		cue_r = 1.2
		return door() if _u < 0.0 else Vector3.INF

	func word() -> String:
		if _u < 0.0:
			return "zip!" if _wait <= 0.0 and far(door()) < 2.6 else ""
		return "hooves up!" if _near_twig() >= 0 else ""

	func _near_twig() -> int:
		for k in TWIGS.size():
			if not _hit.has(k) and _u > TWIGS[k] - 0.24 and _u < TWIGS[k] - 0.01:
				return k
		return -1

	func act() -> void:
		if _u < 0.0:
			_u = 0.0
			_up = 0.0
			_hit.clear()
			snd("spike/creak.wav", perch.global_position, -4.0)
			return
		var k := _near_twig()
		if k >= 0:
			_hit[k] = true
			_tuck = 0.8
			snd("improve/ding.wav", you().global_position, -8.0, 1.2 + 0.2 * k)

	func play(delta: float) -> void:
		_wait -= delta
		_tuck -= delta
		if _u < 0.0:
			return
		var y := you()
		if _up < 1.0:
			# Up the ladder in a jump or two.
			_up = minf(1.0, _up + delta / 0.9)
			y.call("carry_to", door().lerp(_on(0.0) - Vector3(0, 1.35, 0), _up) + Vector3(0, sin(_up * PI) * 0.8, 0), true)
			if _up >= 1.0:
				snd("derpy/whoosh_by.wav", y.global_position, -2.0)
				var a := who(got)
				a.stop()
				_ahead(a)
			return
		_u += delta / (RUN - 0.45 * got) * (0.55 + 0.9 * _u)
		var hang := _on(_u) - Vector3(0, 1.35 - 0.5 * clampf(_tuck * 4.0, 0, 1), 0)
		y.call("carry_to", hang, true)
		y.call("carried_facing", global_rotation.y + PI, 0.25, &"jump")
		for k in TWIGS.size():
			if _u > TWIGS[k] and not _hit.has(k):
				_hit[k] = false
				misses += 1
				snd("visits/scramble.wav", hang, 0.0, 1.2)
				puff(hang + Vector3(0, 0.8, 0), Color("5fae3c"), 9, 0.35)
				say(got, ["Leaves! Leaves!", "Hooves UP, I said!"][misses % 2], 1.4)
				twigs[k].create_tween().tween_property(twigs[k], "rotation:y", twigs[k].rotation.y, 0.7).from(twigs[k].rotation.y + 0.9).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		if got >= 2 and _u > 0.56:
			over = true
			return
		if _u >= 0.94:
			got += 1
			_u = -1.0
			_wait = 0.4
			y.call("carry_to", at(B.x, B.y - 1.6), true)
			y.call("let_go")
			good(got, ["", "AGAIN!", "FASTER!"][mini(got, 2)])

	## One of them is always a little ahead of you on it.
	func _ahead(a: StageActor) -> void:
		a.express(&"laugh")
		a.clip(&"jump", 0.05)
		a.rotation = Vector3(0, global_rotation.y + PI, 0)
		var home := at(1.5 + 0.6 * got, 5.4)
		var tw := a.create_tween()
		tw.tween_method(func(k: float) -> void:
			a.global_position = _on(minf(k + 0.14, 0.97)) - Vector3(0, 1.3, 0)
			a.rotation.y = global_rotation.y + PI, 0.0, 0.86, RUN * 0.8)
		tw.tween_callback(func() -> void:
			a.global_position = home
			a.clip(&"hop")
			a.face(at(0, 0)))

	## It gets warm, and then it is two ropes.
	func wrong() -> float:
		_snapped = true
		_u = -1.0
		var where := _on(0.56)
		snd("spike/slack.wav", where, 4.0)
		puff(where, Color(0.4, 0.38, 0.4), 6, 0.4)
		rope.visible = false
		if _rode:
			you().call("carry_to", at(0.0, 1.6, 0.1), true)
			you().call("let_go")
		for i in crew().size():
			var a := crew()[i]
			a.stop()
			a.clip(&"struggle", 0.05)
			a.express(&"gasp")
			a.global_position = _on(0.6 + 0.09 * i) - Vector3(0, 1.0, 0)
			throw(a, _heap(i), 0.5, 0.75, Vector3(-2.4, 0, 1.0), func() -> void: snd("zero/splat.wav", a.global_position, 0.0, 1.0 + 0.1 * i))
		snd("derpy/fall_whistle.wav", where, -4.0, 1.4)
		later(0.9, func() -> void:
			for k in 3:
				puff(_heap(k) + Vector3(0, 0.5, 0), Color("7fb04a"), 7, 0.8)
			_stuck())
		later(2.2, func() -> void: say(2, "Any cutie marks?", 1.8))
		later(4.0, func() -> void: say(1, "Just tree sap and pine needles.", 2.4))
		return 6.8

	func sight() -> Vector3:
		return _heap(1)

	func _heap(i: int) -> Vector3:
		return at([-1.3, 0.2, 1.5][i % 3] + 1.0, [4.0, 5.0, 3.9][i % 3])

	func _stuck() -> void:
		for i in crew().size():
			var a := crew()[i]
			a.stop()
			a.rotation = Vector3.ZERO
			a.global_position = _heap(i)
			a.face(at(1.0, 0.4))
			a.clip(&"sit", 0.05)
			a.express([&"dazed", &"deadpan", &"sad"][i % 3])
			var f := a.to_local(a.face_point())
			for k in 5:
				var n := GameProps.make(&"cmc_needles")
				litter.append(n)
				var b := TAU * k / 5.0
				PinScript.pin(a, n, Transform3D(Basis(Vector3(0, 1, 0.3).normalized(), b), Vector3(sin(b) * 0.24, f.y + [0.34, -0.3, 0.1, -0.42, 0.28][k], f.z + 0.2 + cos(b) * 0.16)), ["Head", "DEF_Head"])
			var s := leave(&"cmc_splat", 0, 0, i * 2.0, 0.0, Color("e8b23a"))
			s.global_position = _heap(i) + Vector3(0, 0.02, 0)
		for k in 4:
			leave(&"cmc_splat", [-1.6, 2.6, 0.2, 3.2][k], [2.6, 2.4, 6.4, 5.6][k], k * 1.1, 0.01, Color("e8b23a")).scale = Vector3.ONE * [0.6, 0.5, 0.7, 0.45][k]
			leave(&"cmc_needles", [-0.6, 2.2, 1.8, 0.0][k], [3.2, 5.8, 3.0, 5.9][k], k, 0.04).scale = Vector3.ONE * 1.6
		# The two ends of it.
		var up := leave(&"cmc_rope", 0, 0)
		string(up, at(A.x, A.y, TOP), at(A.x + 0.1, A.y + 1.1, 1.2))
		var down := leave(&"cmc_rope", 0, 0)
		string(down, at(B.x, B.y, LOW), at(B.x - 0.6, B.y - 1.3, 0.05))

	func rest() -> void:
		_snapped = true
		rope.visible = false
		if litter.is_empty():
			_stuck()

	func lie_about() -> void:
		pass

	func clear_up() -> void:
		super()
		_string()
		pose()

	func drop_all() -> void:
		super()
		_rode = _u >= 0.0
		_u = -1.0


# --- mind readers ------------------------------------------------------------------------------------------------------------------

class Mind extends Job:
	var table: Node3D
	var card: Node3D
	var rugs: Array[Node3D] = []
	var _show: Array[int] = []
	var _at := 0
	var _t := 0.0
	var _on := -1
	var _on_t := 0.0
	var _was_wrong := false

	const SIGNS: Array[String] = ["Star", "Heart", "Clover", "Moon"]
	const RUG_X: Array[float] = [-3.3, -1.1, 1.1, 3.3]
	const RUG_Z := 1.6
	const ROUNDS: Array = [[1], [3, 0], [2, 1, 3]]
	const GUESS: Array[String] = ["Is it... soup?", "It's a bucket!", "It's TUESDAY!"]

	func _init() -> void:
		title = "MIND READERS"
		pitch = "Think what's on the card. LOUD."
		desk = Vector2(-4.9, -2.8)

	func door() -> Vector3:
		return at(0, 0.4)

	func lay() -> bool:
		if table == null:
			table = solid(put(&"cmc_table", 0, -2.0))
			return false
		if card == null:
			card = put(&"cmc_card", 0, -2.0, 0, 0.76)
			return false
		if rugs.size() < 4:
			var r := put(&"cmc_rug", RUG_X[rugs.size()], RUG_Z, 0.0, 0.04)
			_only(r, rugs.size())
			rugs.append(r)
			return false
		_only(card, -1)
		return true

	func _only(n: Node3D, i: int) -> void:
		for k in 4:
			(n.find_child(SIGNS[k] + "*", true, false) as Node3D).visible = k == i
		var s := n.find_child("Smile*", true, false) as Node3D
		if s != null:
			s.visible = i == 4

	func pose() -> void:
		_only(card, -1)
		pose_at(0, 1.7, -2.5, at(0, 4), &"idle", &"determined")
		pose_at(1, 0.0, -3.4, at(0, -9), &"sit", &"determined")
		pose_at(2, -1.7, -2.5, at(0, 4), &"idle", &"grin")

	func begin() -> void:
		_step = 0
		_deal()
		say(1, "I'm not looking! Go!", 2.2)

	func _deal() -> void:
		_show.assign(ROUNDS[got])
		_at = 0
		_t = -0.7
		_step = 0
		_on = -1

	func aim() -> Vector3:
		cue_r = 1.25
		# (Shown only when you have got it wrong, or stood about.)
		if _step == 1 and (_was_wrong or _t > 6.0):
			return at(RUG_X[_show[_at]], RUG_Z)
		return Vector3.INF

	func play(delta: float) -> void:
		_t += delta
		if _step == 0:
			var k := floori(_t / 1.35)
			if _t < 0.0:
				_only(card, -1)
			elif k < _show.size():
				var up := fposmod(_t, 1.35)
				if up < 0.1 and card.rotation.y > -0.01:
					snd("mail/flap.wav", card.global_position, -6.0, 1.2)
				_only(card, _show[k] if up < 1.12 else -1)
				card.scale.x = clampf(up * 9.0, 0.1, 1.0)
			else:
				_only(card, -1)
				card.scale.x = 1.0
				_step = 1
				_t = 0.0
				say(0, ["Now THINK it! Stand on it!", "Both of 'em! In order!", "Three! Think hard!"][mini(got, 2)], 2.2)
			return
		if _step == 2:
			if _t > 2.4:
				if got >= 3:
					over = true
				else:
					_deal()
			return
		var on := -1
		for i in 4:
			if far(at(RUG_X[i], RUG_Z)) < 1.0:
				on = i
		_on_t = _on_t + delta if on == _on else 0.0
		_on = on
		for i in 4:
			rugs[i].scale = Vector3.ONE * (1.08 if i == on else 1.0)
		if on < 0 or _on_t < 0.55:
			return
		_on_t = -1.2
		if on == _show[_at]:
			_at += 1
			_t = 0.0
			_was_wrong = false
			snd("improve/ding.wav", you().global_position, -6.0, 1.0 + 0.15 * _at)
			if _at >= _show.size():
				_step = 2
				say(1, GUESS[got], 2.2)
				got += 1
				_t = 0.0
				snd("visits/hmph.wav", card.global_position, -10.0)
				var a := who(0)
				later(1.3, func() -> void:
					a.express(&"deadpan")
					a.clip(&"shake", 0.1))
		else:
			misses += 1
			_was_wrong = true
			say(2, ["That's not it! Look!", "Think the OTHER thing!"][misses % 2], 1.8)

	## Nopony has touched the card. She has her back to it.
	func sight() -> Vector3:
		return card.global_position - Vector3(0, 0.4, 0)

	func wrong() -> float:
		for r in rugs:
			r.scale = Vector3.ONE
		say(0, "Last one. ...Wait.", 1.8)
		later(1.5, func() -> void:
			_only(card, 4)
			card.scale.x = 1.0
			snd("mail/flap.wav", card.global_position, 0.0, 0.8)
			for a in crew():
				a.clip(&"idle")
				a.express(&"neutral"))
		later(2.6, func() -> void: say(1, "It's a sun.", 1.8))
		later(4.5, func() -> void:
			snd("pinkies/low.wav", card.global_position, -8.0)
			say(1, "It's smiling.", 2.0))
		later(6.6, func() -> void: say(0, "That one ain't ours.", 2.4))
		return 8.8

	func rest() -> void:
		_only(card, 4)
		pose_at(0, 1.9, -0.6, card.global_position, &"idle", &"worried")
		pose_at(1, 0.4, 0.2, at(0, -9), &"sit", &"neutral")
		pose_at(2, -1.8, -0.5, card.global_position, &"idle", &"worried")

	func lie_about() -> void:
		pass

	func clear_up() -> void:
		super()
		pose()


# --- the hang glider ----------------------------------------------------------------------------------------------------------------

class Glider extends Job:
	var wing: Node3D
	var half: Node3D
	var rope: Node3D
	var flags: Array[Node3D] = []
	var pole: Node3D
	var on := false
	var _high := 0.0
	var _v := 0.0
	var _p := Vector3.ZERO
	var _was := Vector3.ZERO
	var _spin := false

	const ENDS: Array[Vector2] = [Vector2(0.0, 6.8), Vector2(4.6, -5.0), Vector2(-2.8, -6.6)]
	const RUNS := 12

	func _init() -> void:
		title = "HANG GLIDERS"
		pitch = "We need a wind. You look fast!"
		desk = Vector2(-4.4, -1.0)
		wide = 8.0

	func lay() -> bool:
		if wing == null:
			wing = put(&"cmc_glider", 0.9, -0.6)
			half = wing.find_child("WingR*", true, false)
			rope = put(&"cmc_rope", 0, 0)
			rope.visible = false
			return false
		for e in ENDS:
			var f := put(&"track_flag", e.x, e.y)
			flags.append(f)
		helmets()
		return true

	func pose() -> void:
		_high = 0.0
		half.visible = true
		wing.scale = Vector3.ONE
		_p = at(0.9, -0.6)
		_hang(0.0)
		pose_at(0, -1.4, 1.2, at(0, 9))
		if crew().size() > 1:
			pose_at(1, -0.2, 2.3, at(0, 9))

	## Whoever flies: Scootaloo, while there is one.
	func _flyer() -> StageActor:
		return crew()[crew().size() - 1]

	func begin() -> void:
		on = false
		_high = 0.0
		say(2, "Run till I FLY!", 2.2)

	func word() -> String:
		return "take the rope" if not on and far(wing.global_position) < 4.5 else ""

	func act() -> void:
		on = true
		rope.visible = true
		_was = you().global_position
		snd("wind/lift.wav", wing.global_position, -8.0)

	func aim() -> Vector3:
		cue_r = 1.7
		if not on:
			return Vector3(wing.global_position.x, at(0, 0).y, wing.global_position.z)
		var e := ENDS[got % ENDS.size()]
		return at(e.x, e.y)

	func play(delta: float) -> void:
		if not on:
			return
		var y := you().global_position
		_v = lerpf(_v, (y - _was).length() / maxf(delta, 0.001), 1.0 - exp(-4.0 * delta))
		_was = y
		_high = clampf(_high + (1.35 if _v > 3.0 else -1.1) * delta, 0.0, 1.3 + 0.5 * got)
		# She is a rope's length behind you.
		var d := (_p - y) * Vector3(1, 0, 1)
		if d.length() > 4.6:
			_p = y + d.normalized() * 4.6
		_hang(delta)
		string(rope, y + Vector3(0, 0.95, 0), wing.global_position + Vector3(0, 0.1, 0), 0.6)
		if far(aim()) < 2.6:
			got += 1
			snd("derpy/whoosh_by.wav", wing.global_position, -6.0, 1.0 + 0.08 * got)
			good(got, ["", "I'm FLYING!", "", "HIGHER!", "", "", "I can see Sunny Acres!", "", "", "How do I STOP?", "", "", ""][got])
			if got >= RUNS:
				over = true

	func _hang(delta: float) -> void:
		var base: Vector3 = host.call("g", _p.x, _p.z, 0.75 + _high)
		wing.global_position = wing.global_position.lerp(base, 1.0 if delta == 0.0 else 1.0 - exp(-6.0 * delta))
		var way := (you().global_position - wing.global_position) * Vector3(1, 0, 1) if on else at(0, 9) - at(0, 0)
		wing.global_rotation = Vector3(0.12 + 0.06 * sin(t * 2.1), lerp_angle(wing.global_rotation.y, atan2(-way.x, -way.z), 1.0 if delta == 0.0 else 0.1), 0.14 * sin(t * 1.7) * minf(1.0, _high))
		var a := _flyer()
		a.global_position = wing.global_position + Vector3(0, -0.75, 0)
		a.rotation = Vector3(0.0, wing.global_rotation.y, wing.global_rotation.z)
		if delta > 0.0:
			a.clip(&"jump" if _high > 0.4 else &"trot")

	## There she goes. Then the post is where she is.
	func wrong() -> float:
		on = false
		rope.visible = false
		var a := _flyer()
		a.express(&"gasp")
		a.clip(&"struggle")
		say(2, "Where's the BRAAAKE?", 2.2)
		snd("derpy/fall_whistle.wav", wing.global_position, 0.0, 0.8)
		var from := wing.global_position
		var c := at(0, 0, 0)
		var tw := create_tween()
		tw.tween_method(func(k: float) -> void:
			var r := 3.6 * sin(k * PI) + 1.0
			var b := k * TAU * 1.5
			var p := from.lerp(_top(), k) + Vector3(sin(b) * r, 2.2 * sin(k * PI), cos(b) * r) - Vector3(0, 0, r) * (1.0 - k)
			var way := p - wing.global_position
			wing.global_position = p if k < 1.0 else _top()
			if way.length() > 0.01:
				wing.global_rotation = Vector3(0, atan2(-way.x, -way.z), 0.7)
			a.global_position = wing.global_position + Vector3(0, -0.75, 0)
			a.rotation = Vector3(0, wing.global_rotation.y, 0.7), 0.0, 1.0, 2.6)
		tw.tween_callback(func() -> void:
			snd("improve/crack_1.wav", _top(), 2.0)
			puff(_top(), Color("ecc98a"), 9, 0.9)
			_perch()
			a.clip(&"jump", 0.0)
			throw(a, at(1.8, 2.2), 0.8, 0.8, Vector3.ZERO, func() -> void:
				snd("zero/splat.wav", a.global_position)
				a.rotation = Vector3.ZERO
				a.clip(&"sit", 0.05)
				a.express(&"dazed_goofy")))
		later(4.6, func() -> void: say(0, "...At least it still turns.", 2.2))
		return 7.0

	func _top() -> Vector3:
		return at(0, 0, 3.0)

	func sight() -> Vector3:
		# (Where it ends, and it goes round that: after the wing itself the view was all sky.)
		return _top() - Vector3(0, 0.8, 0)

	## On top of a stick, one wing left, going round.
	func _perch() -> void:
		if not is_instance_valid(pole):
			pole = leave(&"aj_post", 0, 0)
			pole.scale = Vector3(0.9, 1.9, 0.9)
		wing.global_position = _top() - Vector3(0, 0.75, 0)
		wing.rotation = Vector3(0.1, 0, 0.1)
		if half.visible:
			half.visible = false
			var w := leave(&"cmc_glider", -1.7, 2.6, 2.0, 0.05)
			(w.find_child("WingL*", true, false) as Node3D).visible = false
			w.rotation = Vector3(0, 2.0, -0.35)
		_spin = true

	func after(delta: float) -> void:
		if _spin:
			wing.rotation.y += delta * 1.4

	func tail(delta: float) -> void:
		after(delta)

	func rest() -> void:
		_perch()
		pose_at(0, -1.4, 2.2, at(0, 0), &"idle", &"neutral")
		if crew().size() > 1:
			pose_at(1, 0.1, 3.0, at(0, 0), &"idle", &"neutral")
		pose_at(crew().size() - 1, 1.8, 2.2, at(0, 9), &"sit", &"dazed_goofy")

	func lie_about() -> void:
		pass

	func clear_up() -> void:
		super()
		pole = null
		_spin = false
		pose()


# --- the divers ------------------------------------------------------------------------------------------------------------------------

class Divers extends Job:
	var mask: Node3D
	var line: Node3D
	var bubbles: Array[Node3D] = []
	var _spot := 0
	var _t := 0.0
	var _pulled := 0
	var _yank := 0.0

	## The shore, and the water past it.
	const SPOTS: Array[Vector2] = [Vector2(-3.4, 4.3), Vector2(3.0, 3.6), Vector2(-0.4, 4.0), Vector2(1.6, 3.8)]
	const OUT := 3.0
	const THINGS := [[&"tw_teapot", 1.0, "A teapot! For fish!"], [&"sw_tuba", 1.0, "Who lost a TUBA?"], [&"tw_piano", 0.55, "Fish are FANCY."],
		[&"scooter", 1.0, "That's MY scooter!"]]
	const PULLS := 4
	const LIES: Array[Vector2] = [Vector2(-3.2, 2.0), Vector2(3.6, 0.4), Vector2(-2.0, -0.9), Vector2(1.6, -1.2)]

	func _init() -> void:
		title = "DEEP SEA DIVERS"
		pitch = "She dives. You pull, pull, PULL!"
		desk = Vector2(-4.0, -1.6)
		wide = 4.0

	func lay() -> bool:
		if line == null:
			line = put(&"cmc_rope", 0, 0)
			line.visible = false
			return false
		if bubbles.size() < 6:
			var b := put(&"bubble", 0, 0)
			b.visible = false
			bubbles.append(b)
			return false
		if not crew().is_empty():
			mask = hat(crew()[crew().size() - 1], &"cmc_mask", Color.WHITE, 0.02, 0.2, 1.0)
		return true

	func _diver() -> StageActor:
		return crew()[crew().size() - 1]

	func pose() -> void:
		pose_at(0, -1.8, 0.8, at(0, 8))
		if crew().size() > 1:
			pose_at(1, 1.7, 1.0, at(0, 8))
		pose_at(crew().size() - 1, 0.0, 1.8, at(0, 8), &"idle", &"cocky")

	func begin() -> void:
		_t = 0.0
		_step = 0
		var d := _diver()
		trot(d, _water(0), func() -> void:
			d.visible = false
			snd("improve/splash.wav", _water(0), 0.0))
		say(0, "Pull where it bubbles!", 2.4)

	func _water(i: int) -> Vector3:
		var s := SPOTS[i % SPOTS.size()]
		var p := at(s.x, s.y + OUT)
		p.y = maxf(p.y, 1.2)
		return p

	func aim() -> Vector3:
		cue_r = 1.2
		if _step != 1:
			return Vector3.INF
		return at(SPOTS[_spot].x, SPOTS[_spot].y)

	func word() -> String:
		return "pull!" if _step == 1 and far(aim()) < 2.0 else ""

	func act() -> void:
		var p := aim()
		_pulled += 1
		_yank = 1.0
		if _pulled < PULLS:
			snd("spike/tug.wav", p, -3.0, 0.9 + 0.12 * _pulled)
			puff(_water(_spot), Color("bfe6ff"), 3, 0.25)
			return
		_pulled = 0
		_step = 2
		_t = 0.0
		snd("spike/tug.wav", p, 0.0)
		for b in bubbles:
			b.visible = false
		if got >= THINGS.size():
			over = true
			return
		var th: Array = THINGS[got]
		var n := leave(th[0], 0, 0)
		n.scale = Vector3.ONE * float(th[1])
		n.global_position = _water(_spot)
		snd("improve/splash.wav", n.global_position, 0.0, 1.1)
		puff(n.global_position, Color("bfe6ff"), 7, 0.4)
		var to := at(LIES[got].x, LIES[got].y)
		throw(n, to, 2.4, 0.9, Vector3(0, 2.0, 0), func() -> void: snd("maud/boulder_plonk.wav", to, -4.0, 1.2))
		var words: String = th[2]
		got += 1
		good(got, words)

	func play(delta: float) -> void:
		_t += delta
		match _step:
			0:
				if _t > 2.2:
					_step = 1
					_t = 0.0
			1:
				for i in bubbles.size():
					var b := bubbles[i]
					var k := fposmod(_t * 0.9 + i / 6.0, 1.0)
					b.visible = true
					b.global_position = _water(_spot) + Vector3(sin(i * 2.4) * 0.6, 0.05 + 0.9 * k, cos(i * 2.4) * 0.6)
					b.scale = Vector3.ONE * (0.5 + 0.8 * k) * (1.0 if k < 0.92 else 0.1)
				if fposmod(_t, 1.6) < delta:
					snd("improve/glug.wav", _water(_spot), -4.0, 1.2)
				line.visible = word() != ""
				if line.visible:
					_yank = maxf(0.0, _yank - delta * 4.0)
					string(line, you().global_position + Vector3(0, 0.9, 0), _water(_spot) + Vector3(0, 0.25 * _pulled + 0.3 * _yank, 0), 0.6 + 0.5 * _yank)
				# It will not wait for ever there: but it waits.
				if _t > 11.0:
					_t = 0.0
					_pulled = 0
					misses += 1
					_spot = (_spot + 1) % SPOTS.size()
			2:
				line.visible = false
				if _t > 1.5:
					_step = 1
					_t = 0.0
					_spot = (_spot + 1) % SPOTS.size()

	## The last one is on a chain.
	func wrong() -> float:
		line.visible = true
		var spot := _water(_spot)
		string(line, at(0, 2.2, 0.8), spot, 0.8)
		say(0, "This one's STUCK! PULL!", 2.0)
		snd("spike/tug.wav", spot, 2.0, 0.7)
		for i in mini(2, crew().size() - 1):
			var a := crew()[i]
			a.global_position = at(-0.5 + i, 1.6 - i * 0.9)
			a.face(spot)
			a.clip(&"struggle")
		later(1.8, func() -> void:
			line.visible = false
			snd("improve/bong.wav", spot, 2.0, 0.6)
			snd("improve/splash.wav", spot, 4.0, 0.8)
			puff(spot, Color("bfe6ff"), 10, 0.8)
			_plug(true))
		later(3.2, func() -> void:
			var d := _diver()
			d.visible = true
			d.stop()
			d.global_position = spot
			d.express(&"oh")
			throw(d, at(1.9, 2.4), 1.2, 0.7)
			say(2, "I found the bottom!", 2.0))
		later(5.0, func() -> void:
			for a in crew():
				a.clip(&"idle")
				a.face(spot)
				a.express(&"worried")
			say(1, "...Was that holding something in?", 2.6))
		return 8.0

	func sight() -> Vector3:
		return _water(_spot).lerp(at(1.0, 1.8, 0.8), 0.5)

	## The plug, on the bank; and where it was.
	func _plug(flying: bool) -> void:
		var spot := _water(_spot)
		var n := leave(&"cmc_plug", 0, 0)
		n.add_to_group(&"small_thing")
		var to := at(0.2, 1.2)
		if flying:
			n.global_position = spot
			throw(n, to, 2.6, 1.0, Vector3(0, 2.0, 0), func() -> void: snd("maud/boulder_plonk.wav", to, 0.0, 0.7))
		else:
			n.global_position = to
		for k in 3:
			var s := Sprite3D.new()
			s.texture = GroundCue.picture(&"ring")
			s.shaded = false
			s.axis = Vector3.AXIS_Y
			s.pixel_size = 0.011 + 0.009 * k
			s.modulate = Color(0.8, 0.95, 1.0, 0.75 - 0.16 * k)
			add_child(s)
			litter.append(s)
			s.global_position = spot + Vector3(0.12 * k, 0.06, 0.08 * k)
			s.set_meta(&"whirl", 2.6 - 0.6 * k)

	func after(delta: float) -> void:
		t += delta
		for n: Variant in litter:
			if is_instance_valid(n) and (n as Node).has_meta(&"whirl"):
				var s := n as Sprite3D
				var k := fposmod(t * 0.35 + 0.33 * s.get_index(), 1.0)
				s.scale = Vector3.ONE * (1.15 - 0.95 * k)
				s.modulate.a = 0.8 * sin(k * PI)
				s.rotation.y -= delta * float(s.get_meta(&"whirl"))
		if fposmod(t, 3.4) < delta:
			snd("improve/glug.wav", _water(_spot), -8.0, 0.7)

	func tail(delta: float) -> void:
		after(delta)

	func rest() -> void:
		line.visible = false
		if litter.is_empty():
			_plug(false)
			for k in THINGS.size():
				var n := leave(THINGS[k][0], LIES[k].x, LIES[k].y, k * 2.0)
				n.scale = Vector3.ONE * float(THINGS[k][1])
			pose()
		for i in crew().size():
			crew()[i].visible = true
		pose_at(crew().size() - 1, 0.2, 1.2, at(0, 9), &"sit", &"worried", 0.5)

	func lie_about() -> void:
		pass

	func clear_up() -> void:
		super()
		_step = 0
		_spot = 0
		line.visible = false
		for b in bubbles:
			b.visible = false
		for a in crew():
			a.visible = true


# --- the float -------------------------------------------------------------------------------------------------------------------------

class Float extends Job:
	var cart: Node3D
	var shell: Node3D
	var wheels: Node3D
	var things: Array[Node3D] = []
	var _z := 0.0
	var _go := false
	var _cleared: Array[bool] = [false, false, false, false]
	var _hop := 0.0
	var _hopv := 0.0
	var _rattle := 0.0

	const START := -13.0
	const END := 13.5
	const IN_WAY: Array[float] = [-7.0, -1.5, 4.0, 9.5]
	const OFF: Array[float] = [0.4, -0.4, 0.3, -0.3]

	func _init() -> void:
		title = "PARADE PONIES"
		pitch = "Clear the road! We're a PARADE!"
		desk = Vector2(-4.6, -12.6)
		wide = 14.0

	func door() -> Vector3:
		return at(1.6, START + 2.6)

	func lay() -> bool:
		if cart == null:
			cart = put(&"cmc_float", 0, START, PI)
			shell = cart.find_child("Shell*", true, false)
			wheels = cart.find_child("Wheels*", true, false)
			_z = START
			return false
		if things.size() < 4:
			var i := things.size()
			var n: Node3D
			if i == 1 or i == 3:
				n = CrittersScript.chicken()
				add_child(n)
				n.scale = Vector3.ONE * 1.5
				n.add_to_group(&"small_thing")
			else:
				n = put([&"ursa_hay", &"hen", &"snack_crate"][i], 0, 0)
			things.append(n)
			_lay_thing(i)
			return false
		return true

	func _lay_thing(i: int) -> void:
		things[i].visible = true
		things[i].global_position = at(OFF[i], IN_WAY[i])
		things[i].rotation = Vector3(0, i * 1.4, 0)

	func pose() -> void:
		_z = START
		_go = false
		cart.global_position = at(0, START)
		cart.rotation = Vector3(0, PI, 0)
		shell.visible = true
		shell.position = Vector3(0, 1.5, 0)
		shell.rotation = Vector3.ZERO
		wheels.visible = true
		_cleared = [false, false, false, false]
		for i in things.size():
			_lay_thing(i)
		_ride()

	## On top, holding on.
	func _ride() -> void:
		for i in crew().size():
			var a := crew()[i]
			var x: float = [0.0, 0.7, -0.7][i]
			a.global_position = cart.global_transform * Vector3(x, 2.18 if i == 0 else 1.95, -0.35 if i == 0 else 0.25)
			a.rotation = Vector3(0, cart.global_rotation.y, 0)
			if a.anim != null and a.anim.current_animation != &"sit":
				a.clip(&"sit")

	func idle(_delta: float) -> void:
		pass

	func begin() -> void:
		_go = false
		say(2, "Run ahead! Clear the road!", 2.4)

	## You are not run over by a pumpkin: it noses you out of its road.
	func _mind_her(delta: float) -> void:
		var y := to_local(you().global_position)
		if absf(y.x) < 2.0 and y.z > _z - 2.2 and y.z < _z + 3.0:
			var side := (at(1, 0) - at(0, 0)).normalized() * (1.0 if y.x >= 0.0 else -1.0)
			you().move_and_collide(side * 3.6 * delta)

	func sight() -> Vector3:
		return at(0.4, END + 1.0, 1.0)

	## The next thing in its road.
	func _next() -> int:
		for i in 4:
			if not _cleared[i]:
				return i
		return -1

	func aim() -> Vector3:
		cue_r = 1.3
		var i := _next()
		# (All clear: to the finish, off the road, and see them come in.)
		return at(OFF[i], IN_WAY[i]) if i >= 0 else at(3.4, END - 2.5)

	func word() -> String:
		var i := _next()
		return (["push it", "shoo!", "push it", "shoo!"][i] if i >= 0 and far(things[i].global_position) < 2.6 else "")

	func act() -> void:
		var i := _next()
		if i < 0:
			return
		_cleared[i] = true
		got += 1
		var side := 4.4 if OFF[i] > 0.0 else -4.4
		var to := at(side, IN_WAY[i] + 0.6)
		things[i].create_tween().tween_property(things[i], "rotation:y", things[i].rotation.y + 2.0, 0.6)
		throw(things[i], to, 0.7, 0.6)
		snd("visits/pomf.wav" if i % 2 == 0 else "pinkie/boing.wav", to, -2.0)
		good(got, ["", "Thank you!", "Keep goin'!", "We're so FAST!", ""][got])

	func play(delta: float) -> void:
		var speed := 0.0 if t < 1.4 else minf(0.9 + 0.06 * t, 2.2)
		# (It minds you: nopony is run over by a pumpkin.)
		var y := to_local(you().global_position)
		if absf(y.x) < 1.6 and y.z > _z and y.z < _z + 3.4:
			speed *= 0.25
		_mind_her(delta)
		_roll(delta, speed)
		for i in 4:
			if not _cleared[i] and _z > IN_WAY[i] - 1.6:
				# Over it, then.
				_cleared[i] = true
				misses += 1
				_hopv = 4.2
				snd("improve/clunk_1.wav", cart.global_position, 2.0, 0.8)
				say(i, ["OW!", "We hit a BUMP!", "My TEETH!", "OW again!"][i], 1.5)
				throw(things[i], at(3.4 if i % 2 == 0 else -3.4, IN_WAY[i] + 1.5), 2.0, 0.8, Vector3(3.0, 1.0, 0) if i % 2 == 0 else Vector3.ZERO)
		if _z >= END - 3.5:
			over = true

	func _roll(delta: float, speed: float) -> void:
		_z += speed * delta
		if _hopv != 0.0 or _hop > 0.0:
			_hopv -= 13.0 * delta
			_hop = maxf(0.0, _hop + _hopv * delta)
			if _hop <= 0.0:
				_hopv = 0.0
		cart.global_position = at(0, _z, _hop)
		cart.rotation = Vector3(0, PI, 0.03 * sin(_z * 3.0) * minf(1.0, speed))
		_rattle -= delta * speed
		if _rattle <= 0.0 and speed > 0.3:
			_rattle = 4.0
			snd("pinkies/cart.wav", cart.global_position, -8.0, 0.8 + 0.1 * speed)
		_ride()

	## No brake; then no wheels, or no pumpkin, as you look at it.
	func wrong() -> float:
		say(1, "Where's the brake?", 1.6)
		later(1.5, func() -> void: say(0, "...What's a brake?", 1.8))
		snd("improve/lean.wav", cart.global_position, 0.0)
		var from := _z
		var tw := create_tween()
		tw.tween_method(func(k: float) -> void:
			_z = lerpf(from, END - 0.6, k)
			_mind_her(get_process_delta_time())
			_roll(0.0, 1.0), 0.0, 1.0, 2.6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_callback(func() -> void:
			snd("improve/crash.wav", cart.global_position, 0.0)
			puff(cart.global_position + Vector3(0, 0.6, 0), Color("e8c08a"), 9, 1.0)
			# The cart stops. The pumpkin does not.
			var to := at(0.6, END + 5.2, 0.9)
			var s := shell.global_position
			var r := create_tween()
			r.tween_method(func(k: float) -> void:
				shell.global_position = s.lerp(to, k) + Vector3(0, 1.8 * sin(k * PI) * (1.0 - k * 0.5), 0)
				shell.rotation.x = -k * TAU * 1.3, 0.0, 1.0, 1.3)
			r.tween_callback(func() -> void:
				snd("improve/crack_3.wav", to, 2.0)
				puff(to, Color("ff9a3a"), 10, 1.1)
				_wreck())
			_sit_down())
		later(5.6, func() -> void: say(2, "The hen got a HOUSE.", 2.2))
		return 8.0

	func _sit_down() -> void:
		for i in crew().size():
			var a := crew()[i]
			a.global_position = cart.global_transform * Vector3([0.0, 0.5, -0.5][i], 0.62, [-0.55, 0.45, 0.4][i])
			a.rotation = Vector3(0, cart.global_rotation.y, 0)
			a.clip(&"sit", 0.05)
			a.express([&"dazed", &"oh", &"dazed_goofy"][i])

	func _wreck() -> void:
		shell.visible = false
		var w := leave(&"cmc_wreck", 0.6, END + 5.2, PI + 0.3)
		w.add_to_group(&"small_thing")
		w.scale = Vector3.ONE * 1.1
		var hen := CrittersScript.chicken()
		add_child(hen)
		litter.append(hen)
		hen.scale = Vector3.ONE * 1.5
		hen.global_position = at(0.6, END + 4.9, 0.35)
		hen.rotation.y = 0.3
		pop(hen, 1.5)

	func rest() -> void:
		if litter.is_empty():
			_z = END - 0.6
			cart.global_position = at(0, _z)
			for i in 4:
				things[i].global_position = at([4.4, -4.4, 4.4, -4.4][i], IN_WAY[i])
			_wreck()
		_sit_down()

	func lie_about() -> void:
		pass

	func clear_up() -> void:
		super()
		pose()
