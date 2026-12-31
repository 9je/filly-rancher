extends "res://world/valley_place.gd"
## THE LONG WAY DOWN (docs/AREA_CAVES.md): the other cart in the Old Workings, and why you go back for it.
##
## "A Canterlot Wedding - Part 2" (mlp.fandom.com gallery, pictures 78 to 88, looked at 2026-12-29): blue caves, every wall cut in
## facets, pale yellow-green where they catch the light, dark teeth hanging from the roof; a mine cart of brown planks; rails on
## yellow sleepers that go round and round the inside of one enormous hole, down into the dark; Twilight's face, screaming, very
## near; and at the bottom the track stops in the air and there is a gap with nothing under it. They jump it.
## "Maud Pie": whatever happens to her on the way down, she says "Whee."
##
## One film from end to end (systems/cinematic.gd), as the coaster of Las Pegasus is: hold Esc and you are back beside the cart. Twice
## round the hole on rails, with sleepers missing. Then no rails: a trough of crystal as long as the mountain, and the cart goes up its
## sides as you lean, and comes down again by itself. Left, right, jump. Gems on the good line, crystals on the others. At the end of
## it is the gap. Whatever you hit costs time; there is nothing to fall out of and nowhere to be stuck.
## SHE IS IN THE NEXT CART. The one from the glass: and she rides your own best run, exactly (the first time, one of hers).
## If the glass is broken (caves_copy.gd) your best run goes down by itself: a light, in an empty cart.
## WHAT IS DIFFERENT, a day at a time, by how often you have been:
##   RACE    only the two of you.
##   DARK    every light is out. She knows the way, and stays just ahead with a lamp.
##   CHEAT   she reaches up and knocks the roof down in front of you, and what she passes turns gray.
##   FALLING the mountain is coming down behind. Be slow and it has you.
## In the story: caves_run_n (days you have been), caves_run_day, caves_run_paid, caves_run_best (tenths of a second), caves_run_gems,
## caves_run_line (where you were in it, a quarter second at a time).

const DayPay := preload("res://systems/day_pay.gd")
const TrackScript := preload("res://world/vegas_track.gd")
const KeysScript := preload("res://world/vegas_keys.gd")
const PiecePace := preload("res://world/piece_pace.gd")
const ReaderScript := preload("res://systems/reader.gd")
const Copy := preload("res://world/caves_copy.gd")

## The caves' own measure: by the first room's wall, on the other side from the cart that goes in.
const CART := Vector2(-4.6, 9.4)
const MAUD := &"maudpie"
## Under everything else there is in here.
const TOP := Vector3(0.0, -72.0, 60.0)
const HOLE := 24.0
const ROUNDS := 2.0
const SINKS := 34.0
const TROUGH := 2100.0
const ROW := 11.0
const R := 5.0
const WALL := 1.75
const SIDES := 15
const PIECE := 60.0
const LIP := 230.0
const GAP := 30.0
const EVERY := 0.25
## What leaning does, and what the trough does about it.
const LEAN := 15.0
const FALLS := 9.0
const DRAG := 1.9
const JUMP := 6.6
const G := 18.0
const ON_RAILS := 15.5
const FAST := 23.0
const HUES: Array[Color] = [Color(0.30, 0.62, 1.0), Color(0.42, 0.50, 1.0), Color(0.30, 0.82, 0.92), Color(0.62, 0.46, 1.0)]
const GEMS: Array[Color] = [Color(1.0, 0.42, 0.62), Color(1.0, 0.80, 0.30), Color(0.45, 1.0, 0.66), Color(1.0, 0.58, 0.28), Color(0.72, 0.56, 1.0)]
## So many gems to a bit.
const A_BIT := 3
const MOST := 90
const BEAT := 30
const ROOF_PACE := 20.5
const AHEAD := 125.0
## Places in palette.png (tools/blender_props/build_game_props.py PAL).
const BLUE := 44
const SKY := 43
const PALE := 63

enum { RACE, DARK, CHEAT, FALLING }

var tale: Node3D
var caves: Node3D
var light: Node3D
## A run is on: everything else in the caves holds still.
var on := false
var over := false
var twist := RACE
var s := 0.0
var a := 0.0
var av := 0.0
var lean := 0.0
var up := 0.0
var vup := 0.0
var speed := 0.0
var t := 0.0
var gems := 0
var hits := 0
var jumped_gap := false
var track: TrackScript
var rails_end := 0.0
## {s, a, up, what: "gem" "spike" "bar" "hop", node, done, hue}
var things: Array[Dictionary] = []
var _cart: Node3D
var _set: Node3D
var _mine: Node3D
var _hers: Node3D
var _her: Node3D
var _her_lamp: OmniLight3D
var _lamp: OmniLight3D
var _maud: StageActor
var _keys: CanvasLayer
var _eye := Node3D.new()
var _aim := Node3D.new()
var _cam := Vector3.INF
var _at := Vector3.ZERO
var _upward := Vector3.UP
var _fov := 70.0
var _jolt := 0.0
var _dizzy := 0.0
var _line: Array = []
var _ghost: Array = []
var _ghost_s := 0.0
var _ghost_a := 0.0
var _task := -1
var _sums: Array = []
var _pieces: Array[Node3D] = []
var _gem_mats: Array[Material] = []
var _spike_mat: Material
var _gray_mat: Material
var _drops: Array[Dictionary] = []
var _drop_t := 3.0
var _roof := 0.0
var _said := {}
var _rng := RandomNumberGenerator.new()
var _from := 0
## The day it was begun: what it pays is that day's, though the sun comes up on the way down.
var _day_of := 0
var _roll: AudioStreamPlayer
var _wave := 0.0


func setup(tale_: Node3D) -> void:
	name = "CavesRun"
	tale = tale_
	caves = tale.get("caves")
	light = tale.get("light")
	ranch = tale.get("ranch")
	player = tale.get("player")
	ground_fn = caves.ground
	add_child(_eye)
	add_child(_aim)


func _val(id: String, or_else: Variant) -> Variant:
	var st: Object = tale.call("_story")
	return st.call("get_var", id, or_else) if st != null else or_else


func _keep(id: String, v: Variant) -> void:
	(tale.call("_story") as Object).call("set_var", id, v)


func _today() -> int:
	return int(tale.get("_day"))


## Any day after she is found.
func open() -> bool:
	return bool(tale.call("found")) and _today() > int(_val("caves_day", _today()))


static func kind(n: int, last_day: int, day_: int) -> int:
	return posmod(n - 1 if last_day == day_ and n > 0 else n, 4)


func today_is() -> int:
	return kind(int(_val("caves_run_n", 0)), int(_val("caves_run_day", -1)), _today())


static func worth(gems_: int, beat_her: bool, first: bool) -> int:
	var full := mini(gems_ / A_BIT, MOST) + (BEAT if beat_her else 0)
	return full if first else full / 5


func in_the_glass() -> bool:
	return int((tale.get("copy") as Node).call("state")) != Copy.BROKE


# --- laid out ------------------------------------------------------------------------------------------------------

## With the rest of the caves: the cart, on its own bit of rail.
func lay() -> void:
	caves.call("put", &"cv_track", CART.x, CART.y, -0.5, 1.0, false, 0.02)
	_cart = caves.call("put", &"cv_cart", CART.x, CART.y, -0.5, 1.0, true, 0.12)
	caves.call("lamp", Vector3(CART.x, 2.6, CART.y), Color(0.55, 0.75, 1.0), 6.0, 0.9)


## The way down, in its own measure: the hole's middle is the origin's, z goes on into the mountain.
static func rows() -> Array:
	var out: Array = []
	var n := int(ROUNDS * 14)
	for i in n:
		var w := TAU * ROUNDS * i / n
		var p := Vector3(-cos(w) * HOLE, -SINKS * i / n, sin(w) * HOLE)
		# (Tipped in to the middle, as they lay it.)
		out.append([p, (Vector3.UP + Vector3(cos(w), 0, -sin(w)) * 0.22).normalized()])
	# Off the ring where it runs along z, and away.
	var p: Vector3 = Vector3(-HOLE, -SINKS, 0.0)
	var m := 0.0
	while m < TROUGH:
		var turn := 0.95 * sin(m * 0.0105) + 0.42 * sin(m * 0.027 + 0.8) * smoothstep(120.0, 260.0, m)
		turn *= smoothstep(0.0, 90.0, m)
		var steep := 0.105 + 0.085 * sin(m * 0.017 + 1.2) + 0.05 * sin(m * 0.045)
		out.append([p, Vector3.UP])
		p += Vector3(sin(turn), -steep, cos(turn)) * ROW
		m += ROW
	out.append([p, Vector3.UP])
	return out


## How far the rails go.
static func rails_long() -> float:
	return sqrt(pow(TAU * HOLE * ROUNDS, 2.0) + SINKS * SINKS)


## On a worker: the line, and the trough's faces, a stretch at a time.
func _sum() -> void:
	var tr := TrackScript.new(rows())
	var from := rails_long() + 2.0
	var out: Array = [tr]
	var gap := gap_at(tr.length)
	var m := from
	while m < tr.length - 1.0:
		out.append(_faces(tr, m, minf(m + PIECE, tr.length), gap))
		m += PIECE
	_sums = out


static func gap_at(long: float) -> Vector2:
	return Vector2(long - LIP, long - LIP + GAP)


static func _faces(tr: TrackScript, m0: float, m1: float, gap: Vector2) -> Array:
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	var uv := PackedVector2Array()
	var step := 2.0
	var n := maxi(1, roundi((m1 - m0) / step))
	var ring := func(m: float) -> PackedVector3Array:
		var x := tr.at(m)
		var c := x.origin + x.basis.y * R
		var r := PackedVector3Array()
		for k in SIDES + 1:
			var w := lerpf(-WALL - 0.12, WALL + 0.12, float(k) / SIDES)
			# Cut, not cast: every facet a little in or out.
			var d := R + 0.16 * sin(m * 0.9 + k * 2.3) * absf(w)
			r.append(c + (x.basis.x * sin(w) - x.basis.y * cos(w)) * d)
		return r
	var last: PackedVector3Array = ring.call(m0)
	for i in n:
		var b := m0 + (m1 - m0) * (i + 1) / n
		var next: PackedVector3Array = ring.call(b)
		if b <= gap.x or b - step >= gap.y:
			for k in SIDES:
				var h := absi(hash(Vector2i(int(b * 0.5), k))) % 100
				var c := TrackScript.swatch(PALE if k == 0 or k == SIDES - 1 or h < 9 else SKY if h < 38 else BLUE)
				for tri: Array in [[last[k], next[k + 1], last[k + 1]], [last[k], next[k], next[k + 1]]]:
					var f: Vector3 = ((tri[2] as Vector3) - tri[0]).cross((tri[1] as Vector3) - tri[0]).normalized()
					for p: Vector3 in tri:
						v.append(p)
						nn.append(f)
						uv.append(c)
		last = next
	return [v, nn, uv, m0, m1]


## What is met on the way, read in the dark and held on to: a gem read from the disk is a gem the cart waits for.
const LOADS: Array[String] = ["models/games/gem_round.glb", "models/games/gem_heart.glb", "models/games/cv_shard_a.glb", "models/games/cv_track.glb",
	"audio/scenes/apple/rail_clack.wav", "audio/scenes/gorge/slide.wav", "audio/scenes/vegas/ding.wav", "audio/scenes/vegas/hop.wav", "audio/scenes/vegas/clank.wav",
	"audio/scenes/vegas/crash.wav", "audio/scenes/vegas/swoop.wav", "audio/scenes/vegas/laugh.wav", "audio/scenes/caves/shatter.wav"]
var _loaded: Array[Resource] = []


## Everything there is to put up, a piece a frame, in the dark.
func _steps() -> Array[Callable]:
	var out: Array[Callable] = []
	if _set == null:
		out.append(_lay_set)
		for i in range(1, _sums.size()):
			out.append(_lay_piece.bind(i))
		out.append(_lay_rails)
		out.append(_lay_hole)
		for f: String in LOADS:
			out.append(func() -> void: _loaded.append(load("res://assets/" + f)))
	out.append(_lay_carts)
	out.append(_lay_her)
	out.append(_lay_maud)
	return out


func _lay_set() -> void:
	track = _sums[0]
	rails_end = rails_long() + 1.0
	_set = Node3D.new()
	_set.name = "LongWayDown"
	add_child(_set)
	_set.global_transform = Transform3D(Basis(Vector3.UP, PI * 0.5), (caves.get("o") as Vector3) + Vector3(TOP.z, TOP.y, -TOP.x))
	for c in GEMS:
		_gem_mats.append(_crystal(c))
	_spike_mat = _crystal(Color(0.36, 0.16, 0.62))
	_gray_mat = _crystal(Color(0.6, 0.6, 0.62))


func _crystal(c: Color) -> ShaderMaterial:
	var m: ShaderMaterial = caves.call("own_gem", c)
	m.set_shader_parameter(&"own_wake", 1.0)
	return m


func _lay_piece(i: int) -> void:
	var f: Array = _sums[i]
	var n := Node3D.new()
	_set.add_child(n)
	n.set_meta(&"from", f[3])
	n.set_meta(&"to", f[4])
	_pieces.append(n)
	if (f[0] as PackedVector3Array).is_empty():
		return
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = f[0]
	arr[Mesh.ARRAY_NORMAL] = f[1]
	arr[Mesh.ARRAY_TEX_UV] = f[2]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mat := _crystal(HUES[(i / 3) % HUES.size()])
	mat.next_pass = null
	mesh.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	# What stands over its rims, and hangs above.
	var rng := RandomNumberGenerator.new()
	rng.seed = 900 + i
	var big: Array = []
	var small_: Array = []
	var teeth: Array = []
	var m := float(f[3])
	while m < float(f[4]):
		var x := track.at(m)
		for side: float in [-1.0, 1.0]:
			small_.append(x * Transform3D(Basis(Vector3.BACK, side * rng.randf_range(-0.9, -0.2)).scaled(Vector3.ONE * rng.randf_range(1.0, 2.2)), Vector3(side * rng.randf_range(5.4, 7.0), R * 1.1, rng.randf_range(-3, 3))))
		var far_ := (-1.0 if rng.randf() < 0.5 else 1.0) * rng.randf_range(13.0, 24.0)
		big.append(x * Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(1.3, 2.6)), Vector3(far_, rng.randf_range(-13.0, -3.0), 0)))
		teeth.append(x * Transform3D(Basis(Vector3.RIGHT, PI).scaled(Vector3(2.2, rng.randf_range(2.4, 4.6), 2.2)), Vector3(rng.randf_range(-16, 16), rng.randf_range(24.0, 30.0), 0)))
		m += 12.0
	_crowd(n, &"cv_shard_b", small_, i)
	_crowd(n, &"cv_big", big, i + 1)
	_crowd(n, &"cv_tooth", teeth, i)


## Many of one, in the colors down here.
func _crowd(on_: Node3D, id: StringName, xfs: Array, hue: int) -> void:
	var src := GameProps.make(id)
	for mi: MeshInstance3D in src.find_children("*", "MeshInstance3D", true, false):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mi.mesh
		mm.instance_count = xfs.size()
		for i in xfs.size():
			mm.set_instance_transform(i, xfs[i])
		(preload("res://systems/placed.gd")).keep(mm, xfs)
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = _crystal(HUES[(hue / 3 + 1) % HUES.size()]) if String(mi.name).begins_with("Gem") else mi.get_active_material(0)
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		on_.add_child(mmi)
	src.free()


## Where a stretch of rail has gone.
static func hops() -> Array[float]:
	return [95.0, 158.0, 214.0, 262.0]


func _lay_rails() -> void:
	var xfs: Array = []
	var m := 1.0
	while m < rails_end:
		if not hops().any(func(q: float) -> bool: return absf(q - m) < 3.0):
			xfs.append(track.at(m) * Transform3D(Basis.IDENTITY, Vector3(0, -0.21, 0)))
		m += 3.9
	var n := Node3D.new()
	_set.add_child(n)
	n.set_meta(&"from", 0.0)
	n.set_meta(&"to", rails_end)
	_pieces.append(n)
	_crowd(n, &"cv_track", xfs, 0)


## The hole itself: crystal and rock all round the outside of the rails.
func _lay_hole() -> void:
	var n: Node3D = _pieces[-1]
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var walls: Array = []
	var bigs: Array = []
	for i in 46:
		var w := i * 2.39996
		var y := 14.0 - 74.0 * i / 46.0
		var d := Vector3(-cos(w), 0, sin(w))
		walls.append(Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.z)).scaled(Vector3.ONE * rng.randf_range(2.6, 3.8)), d * (HOLE + 15.0) + Vector3(0, y - 8.0, 0)))
		if i % 2 == 0:
			# Pointing in, over the drop.
			bigs.append(Transform3D((Basis(Vector3.UP, atan2(-d.x, -d.z)) * Basis(Vector3.RIGHT, rng.randf_range(0.7, 1.2))).scaled(Vector3.ONE * rng.randf_range(0.9, 1.5)), d.rotated(Vector3.UP, 0.4) * (HOLE + 13.0) + Vector3(0, y, 0)))
	_crowd(n, &"cv_wall_a", walls, 0)
	_crowd(n, &"cv_big", bigs, 3)


func _lay_carts() -> void:
	_mine = _new_cart(GEMS[1])
	_lamp = _lamp_on(_mine, Color(1.0, 0.9, 0.7), 15.0)
	_hers = _new_cart(Color(0.75, 0.88, 1.0))
	_her_lamp = _lamp_on(_hers, Color(0.65, 0.85, 1.0), 13.0)


func _new_cart(gem: Color) -> Node3D:
	var n := GameProps.make(&"cv_cart")
	_set.add_child(n)
	for mi: MeshInstance3D in n.find_children("Gem*", "MeshInstance3D", true, false):
		mi.material_override = _crystal(gem)
	return n


func _lamp_on(n: Node3D, c: Color, r: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = c
	l.omni_range = r
	l.light_energy = 1.5
	l.shadow_enabled = false
	n.add_child(l)
	l.position = Vector3(0, 2.6, -1.4)
	return l


## You, the other way round and a good deal paler.
func _lay_her() -> void:
	if not in_the_glass():
		return
	var look: PonyLook = player.call("current_look")
	if look == null:
		return
	var hers := look.copy()
	hers.coat = look.coat.lerp(Color(0.80, 0.90, 1.0), 0.72)
	hers.mane = look.mane.lerp(Color(0.62, 0.78, 1.0), 0.6)
	hers.mane2 = hers.mane.lightened(0.25)
	hers.tail = hers.mane
	hers.accessory = -1
	hers.mark = {}
	hers.mark_png = ""
	_her = tale.call("_body", hers)


func _lay_maud() -> void:
	if sent(MAUD) or StageActor.out_there(get_tree(), MAUD) or not StageActor.may_stand(MAUD):
		return
	_maud = StageActor.spawn(_set, MAUD, Vector3.ZERO)
	_maud.only_one(false)


# --- what is on the way --------------------------------------------------------------------------------------------

## The good line: where it is at every so many meters. What is on it is gems; what is off it is not.
static func good_line(m: float, seed_: int) -> float:
	return 0.78 * sin(m * 0.031 + seed_) + 0.42 * sin(m * 0.073 + seed_ * 2.0)


static func lay_out(rails: float, long: float, seed_: int) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7700 + seed_
	var out: Array[Dictionary] = []
	var holes := hops()
	var m := 34.0
	var side := 1.0
	while m < rails - 24.0:
		if not holes.any(func(q: float) -> bool: return absf(q - m) < 13.0):
			for k in 3:
				out.append({"s": m + k * 2.6, "a": side, "up": 0.0, "what": "gem"})
			side = -side
		m += 19.0
	for q in holes:
		out.append({"s": q, "a": 0.0, "up": 0.0, "what": "hop"})
		out.append({"s": q, "a": 0.0, "up": 1.1, "what": "gem"})
	var gap := gap_at(long)
	m = rails + 46.0
	var n := 0
	while m < long - 40.0:
		if m > gap.x - 34.0 and m < gap.y + 34.0:
			m += 10.0
			continue
		n += 1
		if n % 7 == 5:
			# Timber, right across the bottom: over it, or up the side.
			out.append({"s": m, "a": 0.0, "up": 0.0, "what": "bar"})
			out.append({"s": m, "a": 0.0, "up": 1.2, "what": "gem"})
			m += 30.0
			continue
		for k in 5:
			out.append({"s": m + k * 3.0, "a": good_line(m + k * 3.0, seed_), "up": 0.0, "what": "gem"})
		# And a crystal or two where the line is not.
		var many := 1 if m < rails + 260.0 else 2
		for k in many:
			var off := (1.0 if (n + k) % 2 else -1.0) * rng.randf_range(0.62, 1.0)
			var there := m + 6.0 + k * 5.0
			var at := good_line(there, seed_) + off
			if absf(at) < WALL - 0.25:
				out.append({"s": there, "a": at, "up": 0.0, "what": "spike"})
		m += rng.randf_range(23.0, 30.0)
	# The big one, high up the side, for whoever knows that it is there.
	out.append({"s": rails + 1010.0, "a": 1.55, "up": 0.0, "what": "big"})
	for k in 3:
		out.append({"s": gap.x + GAP * (0.3 + 0.2 * k), "a": 0.0, "up": 2.2, "what": "gem"})
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.s < y.s)
	return out


## A place in the trough: so far down it, so far round, so far off its floor.
func spot(m: float, round_: float, off := 0.0) -> Transform3D:
	var x := track.at(m)
	if m < rails_end:
		return x * Transform3D(Basis(Vector3.BACK, -0.30 * round_), Vector3(0, off, 0))
	var c := x.origin + x.basis.y * R
	var d := x.basis.x * sin(round_) - x.basis.y * cos(round_)
	return Transform3D(x.basis.rotated(x.basis.z, round_), c + d * (R - off))


## Those within sight, as they come; a few a frame.
func _bring_up() -> void:
	var made := 0
	for i in range(_from, things.size()):
		var r := things[i]
		if float(r.s) > s + AHEAD or made > 5:
			break
		if r.has("node") or bool(r.get("done", false)):
			continue
		made += 1
		_make(r, i)
	while _from < things.size() and float(things[_from].s) < s - 14.0:
		var r := things[_from]
		if r.has("node") and is_instance_valid(r.node):
			(r.node as Node).queue_free()
		r.erase("node")
		_from += 1


func _make(r: Dictionary, i: int) -> void:
	var n: Node3D
	match String(r.what):
		"gem":
			n = GameProps.make(&"gem_round")
			_wear(n, _gray_mat if bool(r.get("gray", false)) else _gem_mats[int(float(r.s) / 40.0) % _gem_mats.size()])
			_set.add_child(n)
			var on_rail := float(r.s) < rails_end
			n.transform = track.at(r.s) * Transform3D(Basis.IDENTITY, Vector3(1.5 * float(r.a), 2.0 + float(r.up), 0)) if on_rail else spot(r.s, r.a, 1.35 + float(r.up))
			n.scale = Vector3.ONE * 1.5
		"big":
			n = GameProps.make(&"gem_heart")
			_wear(n, _gem_mats[0])
			_set.add_child(n)
			n.transform = spot(r.s, r.a, 1.5)
			n.scale = Vector3.ONE * 3.4
		"spike":
			n = GameProps.make(&"cv_shard_a")
			_wear(n, _spike_mat)
			_set.add_child(n)
			n.transform = spot(r.s, r.a, -0.2)
			n.scale = Vector3.ONE * (0.95 + 0.25 * (i % 3))
		"bar":
			n = GameProps.make(&"cv_track")
			_set.add_child(n)
			n.transform = spot(r.s, 0.0, 0.55) * Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.FORWARD, 0.5), Vector3.ZERO)
			n.scale = Vector3(1.0, 1.0, 1.9)
		_:
			return
	r["node"] = n


static func _wear(n: Node3D, m: Material) -> void:
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# --- E -------------------------------------------------------------------------------------------------------------

func offer(l: Vector3) -> String:
	return "the long way down" if _cart != null and open() and not on and Vector2(l.x, l.z).distance_to(CART) < 2.8 else ""


## Read ahead as you come up to it.
func _process(delta: float) -> void:
	if on:
		_ride(delta)
		return
	if _cart == null or _task >= 0 or not _sums.is_empty() or not bool(caves.get("inside")) or not open():
		return
	if player.global_position.distance_to(_cart.global_position) < 26.0:
		_begin_sums()


func _begin_sums() -> void:
	_task = WorkerThreadPool.add_task(_sum)
	ReaderScript.task(_task)
	for id: StringName in [&"gem_round", &"gem_heart", &"cv_shard_a", &"cv_shard_b", &"cv_big", &"cv_tooth", &"cv_wall_a", &"cv_track"]:
		ReaderScript.ask("res://assets/models/games/%s.glb" % id)
	if not sent(MAUD):
		StageActor.at_hand(MAUD)


func go() -> void:
	tale.set("_busy", true)
	on = false
	over = false
	twist = today_is()
	_day_of = _today()
	if int(_val("caves_run_day", -1)) != _today():
		_keep("caves_run_n", int(_val("caves_run_n", 0)) + 1)
		_keep("caves_run_day", _today())
	var hud := ranch.get_node_or_null(^"HUD") as CanvasLayer
	player.set_physics_process(false)
	player.velocity = Vector3.ZERO
	snd("caves/cart", player.global_position, 2.0)
	await ranch.call("_palace_fade_to", 1.0, 0.35)
	if _sums.is_empty() and _task < 0:
		_begin_sums()
	while _task >= 0:
		if WorkerThreadPool.is_task_completed(_task):
			ReaderScript.done(_task)
			WorkerThreadPool.wait_for_task_completion(_task)
			_task = -1
		else:
			await get_tree().process_frame
	for c in _steps():
		c.call()
		await get_tree().process_frame
	_ready_up()
	if hud != null:
		hud.visible = false
	var cin := Cinematic.shared(get_tree())
	(func() -> void: ranch.call("_palace_fade_to", 0.0, 0.5)).call_deferred()
	var x := _set.global_transform
	await cin.play([
		{"from": x * Vector3(-6.0, 9.0, -31.0), "to": x * Vector3(-9.0, 7.5, -27.0), "look": x * Vector3(-HOLE, 0.5, 2.0), "look_to": x * Vector3(-6.0, -22.0, 6.0), "time": 3.0, "fov": 62.0, "with_you": true, "sets": false,
			"call": func() -> void:
				if _her != null:
					_her.visible = true},
		{"from": Vector3.ZERO, "follow": _eye, "look_node": _aim, "look_height": 0.0, "time": 600.0, "fov": 70.0, "until": func() -> bool: return over, "call": _off},
	], {"freeze": [player], "host": ranch})
	var whole := over
	on = false
	if whole:
		await ranch.call("_palace_fade_to", 1.0, 0.25)
	_put_away()
	if hud != null:
		hud.visible = true
	# Back where you got on: they pull it up again on a rope.
	var l: Vector3 = Vector3(CART.x + 2.4, 0, CART.y + 0.6)
	ranch.call("_place_player", caves.call("at", l.x, l.z, 0.1), PI * 0.5)
	await get_tree().create_timer(0.3, false).timeout
	player.set_physics_process(true)
	player.call("swallow_jump")
	await ranch.call("_palace_fade_to", 0.0, 0.5)
	tale.set("_busy", false)
	if whole:
		_result()


func _ready_up() -> void:
	s = 0.5
	a = 0.0
	av = 0.0
	lean = 0.0
	up = 0.0
	vup = 0.0
	speed = 4.0
	t = 0.0
	gems = 0
	hits = 0
	jumped_gap = false
	_from = 0
	_line = []
	_drops.clear()
	_drop_t = 3.0
	_roof = -70.0
	_said.clear()
	_cam = Vector3.INF
	_rng.seed = 31 + int(_val("caves_run_n", 0))
	things = lay_out(rails_end, track.length, twist)
	var kept: Variant = _val("caves_run_line", [])
	_ghost = (kept as Array).duplicate() if kept is Array and (kept as Array).size() > 40 and int(_val("caves_run_kind", 0)) == twist else par(track.length, rails_end, twist)
	_ghost_s = 0.5
	_ghost_a = 0.0
	_set.visible = true
	_lamp.light_energy = 1.0 if twist == DARK else 0.8
	_her_lamp.light_energy = 2.6 if twist == DARK else 1.0
	light.call("set_dark", 0.88 if twist == DARK else 0.0)
	_keys = KeysScript.new()
	_keys.set("in_films", true)
	add_child(_keys)
	_seat()


## What the slope and the gems on the good line are worth to a pony who misses none of them, less the few seconds she leaves you.
## (She went 1.6 slower than FAST, and a first clean ride beat her by 13 s: there was nopony to race.)
const HER_EDGE := 0.6
## Her own run, for whoever has none yet: the good line, a little slower than a good pony.
static func par(long: float, rails: float, seed_: int) -> Array:
	var out: Array = []
	var m := 0.5
	var v := 4.0
	while m < long - 1.0:
		out.append([roundi(m * 10.0), roundi((good_line(m, seed_) if m > rails + 20.0 else 0.0) * 100.0)])
		v = move_toward(v, (ON_RAILS if m < rails else FAST + HER_EDGE), 6.0 * EVERY)
		m += v * EVERY
	return out


func _off() -> void:
	on = true
	_roll = AudioStreamPlayer.new()
	_roll.stream = load("res://assets/audio/scenes/apple/rail_clack.wav")
	_roll.volume_db = -8.0
	_roll.bus = &"Effects" if AudioServer.get_bus_index(&"Effects") >= 0 else &"Master"
	add_child(_roll)
	_roll.finished.connect(_roll.play)
	_roll.play()
	_keys.call("show_keys", [[&"move_left", ""], [&"move_right", "lean"], [&"jump", "jump"]])
	if _her != null:
		say(_hers, ["Me first!", "Stay close. I know the way.", "Oops! Was that yours?", "It's coming down! Go!"][twist], 2.2, 1.6)


# --- every frame ---------------------------------------------------------------------------------------------------

func _ride(delta: float) -> void:
	if over or not Cinematic.is_playing():
		return
	var dt := minf(delta, 0.05)
	t += dt
	_steer(dt)
	_roll_on(dt)
	if over:
		return
	_ghost_on()
	_bring_up()
	_meet()
	if twist == CHEAT or twist == FALLING:
		_shake_down(dt)
	_fall_on(dt)
	_seat()
	_tell()
	_look(dt)


func _steer(dt: float) -> void:
	var to := Input.get_axis(&"move_left", &"move_right")
	lean = lerpf(lean, to, 1.0 - exp(-10.0 * dt))
	if s < rails_end:
		a = lean
		av = 0.0
	else:
		# Thrown out of the bends, and back down by its own weight.
		var here := track.at(s)
		var ahead := track.at(minf(s + 6.0, track.length))
		var bend := ahead.basis.z.signed_angle_to(here.basis.z, Vector3.UP) / 6.0
		av += (to * LEAN - FALLS * sin(a) - DRAG * av - bend * speed * speed * 0.16) * dt
		a += av * dt
		if absf(a) > WALL - 0.12:
			a = clampf(a, -WALL + 0.12, WALL - 0.12)
			av *= 0.2
	if Input.is_action_just_pressed(&"jump") and up <= 0.02:
		vup = JUMP
		up = 0.03
		snd("vegas/hop", _mine.global_position, -4.0)


func in_gap() -> bool:
	var g_ := gap_at(track.length)
	return s > g_.x and s < g_.y


func _roll_on(dt: float) -> void:
	var was := s
	var on_rails := s < rails_end
	var want := ON_RAILS if on_rails else FAST - 16.0 * track.slope(s) - 1.6
	if t < 2.0:
		want = 9.0
	speed = lerpf(speed, want, 1.0 - exp(-(1.1 if speed < want else 0.5) * dt))
	s += speed * dt
	_dizzy = maxf(0.0, _dizzy - dt)
	_jolt = maxf(0.0, _jolt - dt * 1.6)
	if up > 0.0 or vup > 0.0:
		vup -= G * dt * (0.42 if in_gap() else 1.0)
		up += vup * dt
		if up <= 0.0 and not in_gap():
			up = 0.0
			vup = 0.0
			_jolt = maxf(_jolt, 0.25)
			snd("vegas/clank", _mine.global_position, -10.0, 0.8)
	var g_ := gap_at(track.length)
	if was < g_.x and s >= g_.x:
		# With a jump you are over it. Without one you are over it too, somewhat later.
		jumped_gap = up > 0.05
		vup = 6.4 if jumped_gap else 0.6
		up = maxf(up, 0.02)
		snd("vegas/swoop", _mine.global_position, 0.0)
		if _maud != null:
			say(_maud, "Whee.", 2.4)
	if was < g_.y and s >= g_.y:
		if up <= 0.0 or not jumped_gap:
			_bump("vegas/crash", 0.45)
			if _her != null:
				say(_hers, "You're meant to jump!", 1.8, 1.6)
		up = maxf(up, 0.0)
	if in_gap():
		up = maxf(up, -3.0)
	if was < rails_end and s >= rails_end:
		_jolt = 0.8
		snd("vegas/crash", _mine.global_position, 0.0)
		snd("caves/shatter", _mine.global_position, -4.0)
		_roll.stream = load("res://assets/audio/scenes/gorge/slide.wav")
		_roll.play()
		say(player, "That was all the rails?", 1.8)
	if _roll != null:
		_roll.pitch_scale = clampf(0.6 + speed / 40.0, 0.6, 1.5)
		_roll.volume_db = -40.0 if up > 0.1 else -9.0
	while _line.size() * EVERY <= t:
		_line.append([roundi(s * 10.0), roundi(a * 100.0)])
	if twist == FALLING and s > rails_end:
		_roof = maxf(_roof + ROOF_PACE * dt, s - 75.0)
		if _roof > s - 2.0:
			_roof = s - 58.0
			_bump("caves/shatter", 0.6)
			_spill(5)
			say(player, "Ow! Rocks!", 1.6)
	if s >= track.length - 6.0:
		over = true


## Where she is by now: on your best run; in the dark, just ahead, whatever you do.
func _ghost_on() -> void:
	if twist == DARK:
		var to := minf(s + 13.0 + 2.0 * sin(t * 0.7), track.length - 1.0)
		_ghost_s = lerpf(_ghost_s, to, 0.12)
		_ghost_a = good_line(_ghost_s, twist) if _ghost_s > rails_end + 20.0 else 0.0
		return
	var f := t / EVERY
	var i := mini(floori(f), _ghost.size() - 1)
	var j := mini(i + 1, _ghost.size() - 1)
	var k := clampf(f - i, 0.0, 1.0)
	_ghost_s = lerpf(float(_ghost[i][0]), float(_ghost[j][0]), k) * 0.1
	_ghost_a = lerpf(float(_ghost[i][1]), float(_ghost[j][1]), k) * 0.01


func _meet() -> void:
	for i in range(_from, things.size()):
		var r := things[i]
		if float(r.s) > maxf(s, _ghost_s) + 1.0:
			break
		# What she goes by has no color any more.
		if twist == CHEAT and r.what == "gem" and not bool(r.get("done", false)) and not bool(r.get("gray", false)) and _ghost_s > s and float(r.s) < _ghost_s and int(float(r.s)) % 3 == 0:
			r["gray"] = true
			if r.has("node") and is_instance_valid(r.node):
				_wear(r.node, _gray_mat)
		if bool(r.get("done", false)) or float(r.s) > s:
			continue
		r["done"] = true
		var rail := float(r.s) < rails_end
		var off := absf(a - float(r.a)) * (1.0 if rail else R)
		match String(r.what):
			"gem", "big":
				var got := off < 1.5 and absf(up - float(r.up)) < 1.25 if not rail else (float(r.a) == 0.0 and up > 0.3 or float(r.a) != 0.0 and a * float(r.a) > 0.4)
				if got and not bool(r.get("gray", false)):
					gems += 10 if r.what == "big" else 1
					speed += 0.22
					snd("vegas/ding", _mine.global_position, -3.0, 1.0 + 0.04 * (gems % 10))
					if r.has("node") and is_instance_valid(r.node):
						(r.node as Node3D).visible = false
			"spike":
				if off < 1.15 and up < 0.95:
					_bump("caves/shatter", 0.5)
					_spill(3)
					if r.has("node") and is_instance_valid(r.node):
						(r.node as Node3D).visible = false
			"bar":
				if absf(a) < 0.62 and up < 0.5:
					_bump("vegas/crash", 0.55)
					if r.has("node") and is_instance_valid(r.node):
						(r.node as Node3D).visible = false
			"hop":
				if up < 0.15:
					_bump("vegas/clank", 0.6)


func _bump(sound: String, keeps: float) -> void:
	hits += 1
	speed *= keeps
	_jolt = 0.85
	_dizzy = 1.0
	snd(sound, _mine.global_position, 1.0)


func _spill(n: int) -> void:
	n = mini(n, gems)
	gems -= n
	for k in n:
		var g_ := GameProps.make(&"gem_round")
		_wear(g_, _gem_mats[k % _gem_mats.size()])
		_set.add_child(g_)
		var from := _mine.position + Vector3(0, 1.6, 0)
		var to := from + Vector3(_rng.randf_range(-4, 4), _rng.randf_range(2, 4), _rng.randf_range(-3, 3))
		var tw := g_.create_tween()
		tw.tween_property(g_, "position", to, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(g_, "position", to - Vector3(0, 14, 0), 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(g_.queue_free)


## Out of the roof, on to where you are going to be: a ring on the crystal says where, a second before.
func _shake_down(dt: float) -> void:
	_drop_t -= dt
	var g_ := gap_at(track.length)
	if _drop_t > 0.0 or s < rails_end + 30.0 or s > g_.x - 60.0 or twist == CHEAT and _ghost_s < s:
		return
	_drop_t = _rng.randf_range(1.9, 3.0)
	var where := s + speed * 1.45
	var round_ := clampf(a + _rng.randf_range(-0.25, 0.25), -1.2, 1.2)
	var ring := Sprite3D.new()
	ring.texture = GroundCueScript.picture(&"ring")
	ring.shaded = false
	ring.axis = Vector3.AXIS_Y
	ring.pixel_size = 3.4 / float(GroundCueScript.SIZE)
	ring.modulate = Color(1.0, 0.45, 0.3)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_set.add_child(ring)
	ring.transform = spot(where, round_, 0.25)
	var n := GameProps.make(&"cv_shard_a")
	_wear(n, _spike_mat)
	_set.add_child(n)
	var to := spot(where, round_, 0.0)
	n.transform = Transform3D(to.basis.rotated(to.basis.x.normalized(), PI), to.origin + Vector3(0, 26, 0))
	_drops.append({"n": n, "ring": ring, "from": n.position, "to": to.origin + to.basis.y * 1.2, "t": 0.0, "s": where, "a": round_})
	if twist == CHEAT:
		_wave = 0.7
		snd("vegas/laugh", _hers.global_position, -8.0, 1.5)


func _fall_on(dt: float) -> void:
	for i in range(_drops.size() - 1, -1, -1):
		var d := _drops[i]
		var was := float(d.t)
		d.t = was + dt
		var k := clampf((float(d.t) - 0.35) / 0.75, 0.0, 1.0)
		(d.n as Node3D).position = (d.from as Vector3).lerp(d.to, k * k)
		if was < 1.1 and float(d.t) >= 1.1:
			snd("caves/shatter", (d.n as Node3D).global_position, -3.0)
			_jolt = maxf(_jolt, 0.3)
			things.append({"s": d.s, "a": d.a, "up": 0.0, "what": "spike", "node": d.n})
			# (Into its place in the line: they are met in order.)
			things.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.s < y.s)
			(d.ring as Node).queue_free()
			_drops.remove_at(i)


func _seat() -> void:
	var bob := 0.03 * sin(t * 31.0) * minf(1.0, speed / 12.0)
	var mine := spot(s, a, up)
	# On the rails the cart keeps to them, and it is you who lean.
	var tilt := Basis(Vector3.RIGHT, clampf(vup * 0.035, -0.3, 0.3)) * Basis(Vector3.BACK, 0.5 * sin(t * 14.0) * _dizzy * 0.4)
	_mine.transform = mine * Transform3D(tilt, Vector3.ZERO)
	var x := _set.global_transform * _mine.transform
	_carry(x * Transform3D(Basis(Vector3.BACK, -0.35 * lean), Vector3(0.18 * lean, 1.36 + bob, 0.1)))
	if _maud != null:
		_maud.global_transform = x * Transform3D(Basis.IDENTITY, Vector3(0, 1.30, 1.15))
	var hers := spot(_ghost_s, _ghost_a, 0.0)
	# (Two carts, one line: hers a little to the side when you are in it.)
	var near_ := 1.0 - clampf(absf(_ghost_s - s) / 4.0, 0.0, 1.0)
	if near_ > 0.0:
		var side := -1.0 if _ghost_a <= a else 1.0
		hers = spot(_ghost_s, clampf(_ghost_a + side * 0.42 * near_, -WALL, WALL), 0.0) if s >= rails_end else hers.translated_local(Vector3(2.2 * side * near_, 0, 0))
	_hers.transform = hers
	if _her != null:
		var k: Vector3 = _her.get_meta(&"shape", Vector3.ONE)
		_wave = maxf(0.0, _wave - get_process_delta_time())
		var y := _set.global_transform * _hers.transform * Transform3D(Basis(Vector3.RIGHT, 0.4 * sin(PI * clampf(_wave / 0.7, 0.0, 1.0))), Vector3(0, 1.36 + bob, 0.1))
		_her.global_transform = Transform3D(y.basis.orthonormalized() * Basis.from_scale(Vector3(-k.x, k.y, k.z)), y.origin)
		tale.call("_wear", _her, &"idle", fposmod(t, 1.0))
	for n in _pieces:
		if not is_instance_valid(n):
			continue
		n.visible = float(n.get_meta(&"to")) > s - 30.0 and float(n.get_meta(&"from")) < s + AHEAD + 60.0


func _carry(x: Transform3D) -> void:
	player.global_position = x.origin
	player.velocity = Vector3.ZERO
	player.call("reset_tick_blend")
	(player.get("visuals") as Node3D).global_basis = x.basis.orthonormalized()


## The time, the gems, and how far she is ahead or behind. And the jump, when it is wanted.
func _tell() -> void:
	top_line("%d.%d     %d" % [int(t), int(t * 10.0) % 10, gems])
	if _small != null:
		_small.anchor_top = 0.17
		_small.anchor_bottom = 0.17
		_small.modulate = Color(1.0, 0.92, 0.5) if s >= _ghost_s and twist != DARK else Color.WHITE
	var want := false
	for i in range(_from, things.size()):
		var r := things[i]
		var d := float(r.s) - s
		if d > speed * 0.62:
			break
		want = want or d > 0.0 and (r.what == "hop" or r.what == "bar" and absf(a) < 0.7)
	var lip := gap_at(track.length).x - s
	want = want or lip > 0.0 and lip < speed * 0.6
	_keys.call("hot", &"jump", want and up <= 0.0)


func _look(dt: float) -> void:
	var back := track.at(maxf(0.0, s - 6.4))
	var here := spot(s, a, 0.0)
	var ahead := track.at(minf(s + 10.0, track.length))
	var e := back.origin + back.basis.y * 4.0
	var to := ahead.origin + ahead.basis.y * 1.4
	if s >= rails_end:
		# Up the wall with you, not all the way.
		var k := smoothstep(0.0, 25.0, s - rails_end)
		e = e.lerp(spot(maxf(rails_end, s - 6.4), a * 0.62, 3.5).origin, k)
		to = to.lerp(spot(minf(s + 10.0, track.length - 1.0), a * 0.45, 1.5).origin, k)
	var sky := Vector3.UP.lerp(here.basis.y, 0.35).normalized()
	var shake := _jolt * _jolt * 0.4 + 0.012 * speed / 20.0
	if twist == FALLING and s > rails_end:
		shake += 0.10 * clampf(1.0 - (s - _roof) / 45.0, 0.0, 1.0)
	e += Vector3(sin(t * 41.0), sin(t * 47.0 + 1.0), 0) * shake
	_fov = lerpf(_fov, 60.0 + clampf(speed, 0.0, 30.0) * 0.8, 1.0 - exp(-3.0 * dt))
	if _cam == Vector3.INF:
		_cam = e
		_at = to
		_upward = sky
	var q := 1.0 - exp(-20.0 * dt)
	_cam = _cam.lerp(e, q)
	_at = _at.lerp(to, q)
	_upward = _upward.lerp(sky, 1.0 - exp(-6.0 * dt)).normalized()
	_eye.global_position = _set.global_transform * _cam
	_aim.global_position = _set.global_transform * _at
	var cam := get_viewport().get_camera_3d()
	if cam != null and Cinematic.is_playing():
		cam.global_position = _eye.global_position
		cam.look_at(_aim.global_position, _set.global_basis * _upward)
		cam.fov = _fov


# --- after ---------------------------------------------------------------------------------------------------------

func _put_away() -> void:
	for r in things:
		if r.has("node") and is_instance_valid(r.node):
			(r.node as Node).queue_free()
	for d in _drops:
		for k: String in ["n", "ring"]:
			if is_instance_valid(d[k]):
				(d[k] as Node).queue_free()
	_drops.clear()
	things.clear()
	for n: Variant in [_mine, _hers, _her, _maud, _keys, _roll]:
		if is_instance_valid(n):
			(n as Node).queue_free()
	_mine = null
	_hers = null
	_her = null
	_maud = null
	_keys = null
	_roll = null
	top_line("")
	light.call("set_dark", 0.0)
	if _set != null:
		_set.visible = false
	var v := player.get("visuals") as Node3D
	v.position = Vector3.ZERO
	v.rotation = Vector3(0, v.rotation.y, 0)
	player.call("reset_tick_blend")


## Her time, at the end of the line she was on.
func her_time() -> float:
	return (_ghost.size() - 1) * EVERY


func _result() -> void:
	var best := int(_val("caves_run_best", 0))
	var now := roundi(t * 10.0)
	var beat := twist == DARK or t < her_time()
	if gems > int(_val("caves_run_gems", 0)):
		_keep("caves_run_gems", gems)
	var words := "%d.%d s" % [now / 10, now % 10]
	if best == 0 or now < best:
		_keep("caves_run_best", now)
		words += "  Your best!"
	else:
		words += "  Best %d.%d" % [best / 10, best % 10]
	# She learns that one, whichever day it was: what stands in the way is another matter each day, so it is kept with its day.
	if int(_val("caves_run_kind", -1)) != twist or beat or int(_val("caves_run_line_t", 99999)) > now:
		_keep("caves_run_line", _line.duplicate(true))
		_keep("caves_run_kind", twist)
		_keep("caves_run_line_t", now)
	var bits := DayPay.take(_val, _keep, "caves_run", _day_of, worth(gems, beat, true), worth(gems, beat, false))
	if bits > 0:
		ranch.get("_economy").call("grant", bits)
		words += "  +%d bits" % bits
	snd("gorge/cheer" if beat else "vegas/lose", player.global_position, 0.0)
	ranch.call("_toast", words)
	if not sent(MAUD):
		say(player, "Maud says she felt something." if beat else "Maud liked the crash.", 3.0)
