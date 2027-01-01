extends Node3D
## A STRAIGHTER ROAD (docs/IMPROVEMENTS.md; owner 2026-12-24: "The crushing scene was probably the coolest part ... to be
## truly evil and have more paths that are interesting and fun"). The Mayor's side ran out of things to do when
## her easel was full, and all she had you spoil lay at the edge of the valley. This is the middle of the town.
##
## Everypony gets lost on the way to Sunny Acres. She would like to see its door from her desk. There is a road
## roller, and it is yours: from their corner to the town hall, dead straight, and three houses stand on the line. You
## toot, so that everypony comes out. Nopony is ever in there. Then you drive it home, and there is a new street.
##
## THE SHOW (wiki, the gallery of "The Cutie Map - Part 1", looked at): Our Town is two dead straight rows of the
## same small plain cottage, tan with a brown thatch, and a dusty road between them. Every pony there has the same
## smile, a little too wide, and a coat with the color half out of it. They come to their doors one after another and
## each says one word: "Welcome." They walk in step. Nopony says what is wrong with it.
##
## AFTER: the road and its suns, the flat houses and the row stay for good. Every day one of the row says "It's my day!"
## and walks down the smiles and in at the door, and you are paid. E beside her, and she goes the other way instead,
## and you are not. When the row is empty it is full again in the morning. Leave the Mayor's side, and it is only fronts.
##
## In the story: flag road_done; vars road_day (when), road_looked, road_n (how many of this row are gone), road_batch
## (which row it is), road_walk (the last day one went), road_stray (how many you turned round).

const GameProps := preload("res://world/game_props.gd")
const GalaFolk := preload("res://world/gala_folk.gd")
const GroundScript := preload("res://world/open_ground.gd")
const PlacedScript := preload("res://systems/placed.gd")
const BarkScript := preload("res://ui/bark.gd")
const JobScript := preload("res://world/improve_road.gd")

const DONE := "road_done"
const DAY := "road_day"
const LOOKED := "road_looked"
const GONE := "road_n"
const BATCH := "road_batch"
const WALK := "road_walk"
const STRAY := "road_stray"

## THE LINE, in metres along it (s) and to its right, which is south (u).
const A := Vector2(-74.0, -20.8)
const B := Vector2(-3.0, -13.6)
const FROM := 5.0
const TO := 66.0
const HALF := 3.1
const R := 1.7
## The drum is this far before the machine's middle.
const NOSE := 2.7
## (Where the sun on the drum looks straight ahead.)
const PARKED := 10.87
## The row: where along it, and how far out the fronts and their ponies stand.
const ROW: Array[float] = [26.0, 30.6, 35.2, 39.8, 44.4]
const FRONT_U := 5.6
const PONY_U := 4.25
const MANY := 10
## The three on the line: the map's own names.
const HOUSES: Array[String] = ["rnl_courtyard_b_revamp", "rnl_bridged_b_revamp", "rnl_ponyville_burger_joint"]
const NOT: Array[String] = ["pebbles", "flower", "grass", "hill", "patch", "cloud"]

const JOBS_FIRST := 2
const SENT_FIRST := 4
const RENT := 150
const NEAR := 72.0
const GAP := 0.18
## For improve.gd: which way you look when it puts you down.
const YAW := -1.67

var ranch: Node3D
var player: CharacterBody3D
var job: Node3D
var busy := false
var day := 0
var phase := 0
var _machine: Node3D
var _mayor: Node3D
var _spot: Marker3D
var _town: Node3D
var _things: Array[Dictionary] = []
var _row: Node3D
var _folk: Array = []
var _wait := 0.0
var _walker: StageActor
var _walk_to: Array[Vector3] = []
var _turned := false


func setup(ranch_: Node3D, player_: CharacterBody3D) -> void:
	name = "OurTown"
	ranch = ranch_
	player = player_
	job = JobScript.new()
	job.name = "Improve_road"
	add_child(job)
	job.call("setup", self)
	_spot = Marker3D.new()
	add_child(_spot)


func story() -> Object:
	return ranch.call("get_story")


func has(flag: String) -> bool:
	return story() != null and bool(story().call("has_flag", flag))


func num(key: String, d: int) -> int:
	return int(story().call("get_var", key, d))


func on() -> bool:
	return str(story().call("get_var", "reveal_route", "")) == "steward"


# --- the line -----------------------------------------------------------------------------------------------------

static func dir() -> Vector2:
	return (B - A).normalized()


static func flat(s: float, u := 0.0) -> Vector2:
	var d := dir()
	return A + d * s + Vector2(-d.y, d.x) * u


static func along(p: Vector2) -> Vector2:
	var d := dir()
	return Vector2((p - A).dot(d), (p - A).dot(Vector2(-d.y, d.x)))


func ground(x: float, z: float) -> float:
	return (ranch.call("_ground_point", Vector3(x, 0, z)) as Vector3).y


func at(s: float, u := 0.0, up := 0.0) -> Vector3:
	var p := flat(s, u)
	return Vector3(p.x, ground(p.x, p.y) + up, p.y)


## Nose down the road (1) or back up it (-1), for a model that looks to -z.
static func heading(way := 1.0) -> float:
	var d := dir() * way
	return atan2(-d.x, -d.y)


# --- what stands on it --------------------------------------------------------------------------------------------

## Everything the drum will go over: {m, i, x, s0, s1, u0, u1, high, house, tree, mid, slope}. Found once.
func things() -> Array[Dictionary]:
	if not _things.is_empty():
		return _things
	var rnl := ranch.get("rnl_world") as Node3D
	var props := rnl.get_node_or_null(^"Props") if rnl != null else null
	if props == null:
		return _things
	for n: Node in props.get_children():
		var m := n as MultiMeshInstance3D
		if m == null or m.multimesh == null or m.multimesh.mesh == null:
			continue
		var called := String(m.name).to_lower()
		if NOT.any(func(k: String) -> bool: return called.contains(k)):
			continue
		var box := m.multimesh.mesh.get_aabb()
		for i in m.multimesh.instance_count:
			var x := PlacedScript.at(m.multimesh, i)
			if x.basis.get_scale().x < 0.001 or along(Vector2(x.origin.x, x.origin.z)).distance_to(Vector2(34, 0)) > 45.0:
				continue
			var e := _measure(x, box)
			if e.high < 0.3 or e.s1 - e.s0 > 16.0 or e.s1 < FROM + 6.0 or e.s0 > TO - 2.0:
				continue
			var house := HOUSES.any(func(k: String) -> bool: return called.begins_with(k))
			var tree := called.contains("tree") and not called.contains("log")
			var c := along(Vector2(e.mid.x, e.mid.z))
			if tree:
				var foot: Vector3 = rnl.call("tree_near", x.origin, 6.0)
				if foot != Vector3.INF:
					c = along(Vector2(foot.x, foot.z))
					e.mid = Vector3(foot.x, e.mid.y, foot.z)
				if absf(c.y) > HALF + 0.8:
					continue
			elif e.u0 > HALF + 0.1 or e.u1 < -HALF - 0.1:
				continue
			# (A house whose corner only comes near is not on the line.)
			if house and (e.u0 > 1.0 or e.u1 < -1.0):
				continue
			e.merge({"m": m, "i": i, "x": x, "house": house, "tree": tree, "called": called})
			_things.append(e)
	_things.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.s0 < b.s0)
	return _things


func _measure(x: Transform3D, box: AABB) -> Dictionary:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	var y1 := -INF
	for k in 8:
		var p := x * box.get_endpoint(k)
		var q := along(Vector2(p.x, p.z))
		lo = lo.min(q)
		hi = hi.max(q)
		y1 = maxf(y1, p.y)
	var c := flat((lo.x + hi.x) * 0.5, (lo.y + hi.y) * 0.5)
	var g := ground(c.x, c.y)
	return {"s0": lo.x, "s1": hi.x, "u0": lo.y, "u1": hi.y, "high": y1 - g, "mid": Vector3(c.x, g, c.y)}


## The same thing by itself, to be rolled: its place in the map is empty while it is there.
func loosen(e: Dictionary, on_: Node3D) -> MeshInstance3D:
	var from := e.m as MultiMeshInstance3D
	var mi := MeshInstance3D.new()
	mi.mesh = from.multimesh.mesh
	on_.add_child(mi)
	mi.global_transform = e.x
	mi.extra_cull_margin = 1.0
	var mid: Vector3 = e.mid
	var r := clampf((float(e.s1) - float(e.s0)) * 0.4, 0.5, 4.0)
	var slope := Vector2(ground(mid.x + r, mid.z) - ground(mid.x - r, mid.z), ground(mid.x, mid.z + r) - ground(mid.x, mid.z - r)) / (2.0 * r)
	var mats: Array[ShaderMaterial] = []
	var plain: Array[int] = []
	for k in mi.mesh.get_surface_count():
		var src := from.material_override if from.material_override != null else mi.mesh.surface_get_material(k)
		var own := roll_mat(src)
		if own == src:
			plain.append(k)
		mi.set_surface_override_material(k, own)
		var p: Material = own if own != src else null
		while p is ShaderMaterial:
			mats.append(p)
			p = p.next_pass
	for m in mats:
		m.set_shader_parameter(&"roll_line", Vector4(A.x, A.y, dir().x, dir().y))
		m.set_shader_parameter(&"roll_mid", mid)
		m.set_shader_parameter(&"roll_slope", slope)
		m.set_shader_parameter(&"roll_high", e.high)
	mi.set_meta(&"mats", mats)
	mi.set_meta(&"plain", plain)
	hide_it(e, true)
	return mi


static func roll(mi: MeshInstance3D, s: float) -> void:
	for m: ShaderMaterial in mi.get_meta(&"mats", []):
		m.set_shader_parameter(&"roll_s", s)
	# (What is not painted in the toon look cannot be pressed: once it has been under there, it is gone.)
	if s >= OVER:
		for k: int in mi.get_meta(&"plain", []):
			mi.set_surface_override_material(k, _gone_mat())


static func hide_it(e: Dictionary, away: bool) -> void:
	if not is_instance_valid(e.m):
		return
	var x: Transform3D = e.x
	PlacedScript.put((e.m as MultiMeshInstance3D).multimesh, e.i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(x.origin.x, -60, x.origin.z)) if away else x)


## The tetherballs' ropes are not theirs but the map's: two black slivers in a piece of the ground, and they hung over the
## road. `away`: that piece without what is on the line (the few corners of it that are elsewhere stay).
var _ropes: MeshInstance3D = null
var _ropes_were: Mesh = null


func ropes(away: bool) -> void:
	if not away:
		if is_instance_valid(_ropes) and _ropes_were != null:
			_ropes.mesh = _ropes_were
		_ropes_were = null
		return
	if _ropes_were != null:
		return
	var rnl := ranch.get("rnl_world") as Node3D
	var g := rnl.get_node_or_null(^"Ground") if rnl != null else null
	if g == null:
		return
	for n: Node in g.get_children():
		var mi := n as MeshInstance3D
		if mi == null or not mi.mesh is ArrayMesh or mi.mesh.get_surface_count() != 1:
			continue
		var m := mi.mesh.surface_get_material(0)
		if m == null or not String(m.resource_name).ends_with(ROPES):
			continue
		var arr := mi.mesh.surface_get_arrays(0)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(vs.size()))
		var keep := PackedInt32Array()
		for t in range(0, ix.size() - 2, 3):
			var w := mi.global_transform * ((vs[ix[t]] + vs[ix[t + 1]] + vs[ix[t + 2]]) / 3.0)
			var q := along(Vector2(w.x, w.z))
			if q.x < FROM or q.x > TO or absf(q.y) > HALF + 0.6:
				keep.append_array([ix[t], ix[t + 1], ix[t + 2]])
		if keep.size() == ix.size():
			continue
		_ropes = mi
		_ropes_were = mi.mesh
		var out := ArrayMesh.new()
		if not keep.is_empty():
			arr[Mesh.ARRAY_INDEX] = keep
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			out.surface_set_material(0, m)
		mi.mesh = out
		return


const ROPES := "interior_windows_black"


## Behind the loading door, so the first house does not stop the picture (systems/shader_warmup.gd).
func warm(on_: Node3D) -> void:
	var k := 0
	for e in things():
		if not e.house and k >= 5:
			continue
		var mi := loosen(e, on_)
		hide_it(e, false)
		mi.position = Vector3(-6.0 + k * 1.5, 0.0, -12.0)
		roll(mi, FROM)
		k += 1


## The drum has been over all of it.
const OVER := 1000.0
static var _hidden: ShaderMaterial = null


static func _gone_mat() -> ShaderMaterial:
	if _hidden == null:
		_hidden = ShaderMaterial.new()
		_hidden.shader = preload("res://shaders/hidden.gdshader")
	return _hidden


static var _shaders := {}


## The toon look (or its line) with the drum in it.
static func roll_mat(src: Material) -> Material:
	var sm := src as ShaderMaterial
	if sm == null or sm.shader == null or not sm.shader.code.contains("void vertex() {"):
		return src
	var own := sm.duplicate() as ShaderMaterial
	own.shader = roll_shader(sm.shader)
	if sm.next_pass != null:
		own.next_pass = roll_mat(sm.next_pass)
	return own


static func roll_shader(base: Shader) -> Shader:
	if not _shaders.has(base):
		var s := Shader.new()
		s.code = base.code.replace("void vertex() {", "#include \"res://shaders/rolled.gdshaderinc\"\n\nvoid vertex() {\n\tfloat pressed;\n\tVERTEX = (inverse(MODEL_MATRIX) * vec4(rolled((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, pressed), 1.0)).xyz;\n\tNORMAL = normalize(mix(NORMAL, inverse(mat3(MODEL_MATRIX)) * vec3(0.0, 1.0, 0.0), smoothstep(0.6, 0.98, pressed)));")
		_shaders[base] = s
	return _shaders[base]


## Nothing you could bump into stands there any more.
func no_walls(called: String) -> void:
	var rnl := ranch.get("rnl_world") as Node3D
	var body := rnl.get_node_or_null(NodePath(called)) as StaticBody3D if rnl != null else null
	if body == null:
		return
	var list := things().filter(func(e: Dictionary) -> bool: return bool(e.tree) == (called != "PropSolids"))
	var mids := list.map(func(e: Dictionary) -> Vector3: return e.mid if e.tree else e.x * (e.m as MultiMeshInstance3D).multimesh.mesh.get_aabb().get_center())
	for o in body.get_shape_owners():
		var c := body.shape_owner_get_transform(o).origin
		var q := along(Vector2(c.x, c.z))
		if q.x < 0.0 or q.x > 75.0 or absf(q.y) > 12.0:
			continue
		for i in list.size():
			var hit := false
			if list[i].tree:
				hit = Vector2(c.x - mids[i].x, c.z - mids[i].z).length() < (0.9 if called == "TreeTrunks" else 3.0)
			else:
				hit = c.distance_to((list[i].x as Transform3D).origin) < 0.06 or c.distance_to(mids[i]) < 0.4
			if hit:
				body.shape_owner_set_disabled(o, true)
				break


# --- the road -------------------------------------------------------------------------------------------------------

static func _many(which: StringName, n: int, on_: Node3D) -> MultiMeshInstance3D:
	var src := GameProps.bright(GameProps.make(which))
	var one := src.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = one.mesh
	mm.instance_count = n
	var node := MultiMeshInstance3D.new()
	node.name = String(which)
	node.multimesh = mm
	node.material_override = one.get_active_material(0)
	node.custom_aabb = AABB(Vector3(-90, -10, -40), Vector3(110, 40, 50))
	on_.add_child(node)
	src.free()
	return node


static func slabs() -> int:
	return int(TO - FROM)


static func suns() -> int:
	return int((TO - FROM - 2.0) / (PI * R))


static func print_s(i: int) -> float:
	return FROM + 3.2 + PI * R * i


## All of it, laid; the job shows as much of it as you have driven.
func road(on_: Node3D) -> Array[MultiMeshInstance3D]:
	var slab := _many(&"rd_slab", slabs(), on_)
	slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in slabs():
		slab.multimesh.set_instance_transform(i, lie(FROM + 0.5 + i, 0.09))
	var face := _many(&"rd_print", suns(), on_)
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in suns():
		face.multimesh.set_instance_transform(i, lie(print_s(i), 0.1))
	return [slab, face]


## Flat on the ground across the road at s. Its +z is down the road: the suns are the right way up from the town.
func lie(s: float, up: float) -> Transform3D:
	var l := at(s, -2.6)
	var r := at(s, 2.6)
	var a := at(s - 0.5)
	var b := at(s + 0.5)
	var x := (r - l).normalized() * -1.0
	var z := (b - a).normalized()
	var y := z.cross(x).normalized()
	x = y.cross(z)
	var c := (l + r) * 0.5
	c.y = maxf(c.y, (a.y + b.y) * 0.5)
	return Transform3D(Basis(x, y, z), c + Vector3(0, up, 0))


## One of the ten fronts, `lean` of it still lying on its back (1 flat, 0 up).
func stand_front(i: int, lean: float) -> Transform3D:
	var p := place(i, FRONT_U)
	var b := Basis(Vector3.UP, face_road(i)) * Basis(Vector3.RIGHT, -PI * 0.5 * lean)
	return Transform3D(b, p + Vector3(0, -0.04, 0))


## Odd ones on the right.
static func side(i: int) -> float:
	return 1.0 if i % 2 else -1.0


func place(i: int, u: float) -> Vector3:
	return at(ROW[i / 2], side(i) * u)


## For a model that looks to +z.
static func face_road(i: int) -> float:
	var d := flat(0, 0) - flat(0, side(i))
	return atan2(d.x, d.y)


# --- who lives there ------------------------------------------------------------------------------------------------

const DONORS: Array = [["cheerilee", "earth"], ["caramel", "earth"], ["berrypunch", "earth"], ["minuette", "unicorn"], ["carrottop", "earth"],
	["pokeypierce", "unicorn"], ["lyra", "unicorn"], ["caramel", "earth"], ["cheerilee", "earth"], ["berrypunch", "earth"]]


## Nobody you know. `pale`: with the color half out, as they are once they live in the row.
static func look_of(i: int, batch: int, pale: bool) -> Dictionary:
	var h := fposmod((batch * MANY + i) * 0.381966, 1.0)
	var coat := Color.from_hsv(h, 0.5, 0.97)
	var mane := Color.from_hsv(fposmod(h + 0.37, 1.0), 0.62, 0.86)
	var eyes := Color.from_hsv(fposmod(h + 0.62, 1.0), 0.6, 0.8)
	if pale:
		coat = coat.lerp(Color(0.87, 0.84, 0.80), 0.62)
		mane = mane.lerp(Color(0.70, 0.66, 0.66), 0.62)
		eyes = eyes.lerp(Color(0.5, 0.5, 0.55), 0.5)
	var d: Array = DONORS[i % DONORS.size()]
	return {"v": 2, "donor": d[0], "race": d[1], "coat": coat.to_html(false), "mane": mane.to_html(false), "eyes": eyes.to_html(false)}


## Her body put together ahead, on a worker: ask till it says yes, then resident(). (Made on the spot she was 5 to 44 ms
## of the drive down the road, twenty times over.)
static func resident_at_hand(i: int) -> bool:
	return PonyVisuals.at_hand(load("res://data/ponies/%s.tres" % DONORS[i % DONORS.size()][0]) as PonyData)


static func resident(on_: Node, i: int, batch: int, pale: bool, where: Vector3) -> StageActor:
	var a := StageActor.new()
	a.name = "Resident_%d" % i
	a.id = StringName("resident_%d_%s" % [i, pale])
	on_.add_child(a)
	a.body = GalaFolk.build(PonyLook.from_stock(look_of(i, batch, pale)))
	a.add_child(a.body)
	GalaFolk._spare(a.body)
	if ToonStyler.shading_enabled:
		GalaFolk._lean(a.body)
	a.anim = a.body.get_node_or_null(^"AnimationPlayer") as AnimationPlayer
	if a.anim != null:
		for gait: StringName in [&"idle", &"walk", &"trot", &"gallop"]:
			if a.anim.has_animation(gait):
				a.anim.get_animation(gait).loop_mode = Animation.LOOP_LINEAR
		a.anim.play(&"idle")
	a.acting = PonyActing.attach(a.body)
	a.life = StageActor.PonyLifeScript.attach(a.body, a, a.anim)
	a.global_position = where
	return a


# --- the days -------------------------------------------------------------------------------------------------------

## Another story needs the ground there today.
func quiet() -> bool:
	for a: Array in [[&"_ursa", 1, 3], [&"_swarm_day", 2, 2], [&"_mail_round", 2, 6]]:
		var n: Variant = ranch.get(a[0])
		if is_instance_valid(n) and n.get("state") != null and int(n.get("state")) >= a[1] and int(n.get("state")) <= a[2]:
			return false
	# (She holds the door at Sunny Acres that morning, and there is one of her.)
	var last: Variant = ranch.get(&"_last_one")
	return not (is_instance_valid(last) and int(last.get("state")) == 4)


static func comes(route: String, done: bool, jobs: int, sent: int, last_job: int, day_: int, phase_: int) -> bool:
	return route == "steward" and not done and (jobs >= JOBS_FIRST or sent >= SENT_FIRST) and last_job < day_ and phase_ < 3


func _jobs_done() -> int:
	return ["ball", "press", "saw", "water", "carpet", "stack"].filter(func(j: String) -> bool: return has("imp_" + j)).size()


func far(p: Vector3) -> float:
	return Vector2(p.x - player.global_position.x, p.z - player.global_position.z).length()


func tick(phase_: int, day_: int) -> void:
	phase = phase_
	day = day_
	if story() == null or busy or player == null:
		return
	var done := has(DONE)
	if done and _town == null:
		lay_town()
	var want := comes(str(story().call("get_var", "reveal_route", "")), done, _jobs_done(), num("gray_sent", 0), num("imp_day", -1), day, phase) and quiet()
	if want and _machine == null and bool(ranch.call("scene_free")):
		_park()
	elif not want and _machine != null:
		_unpark()
	if _machine != null and num(LOOKED, -1) < 0 and far(_machine.global_position) < 11.0:
		story().call("set_var", LOOKED, day)
	if done:
		_days()


func _park() -> void:
	_machine = GameProps.bright(GameProps.make(&"rd_roller"))
	add_child(_machine)
	_machine.global_position = at(PARKED - NOSE)
	_machine.rotation.y = heading()
	JobScript.solid(_machine, _machine.global_position, Vector3(6.8, 3.4, 8.2), heading())
	_spot.global_position = at(PARKED - 5.6, 3.4)
	_mayor = JobScript.MayorIntroScript.make_mayor(self, at(PARKED - 4.4, 4.6), null)
	_mayor.set_physics_process(false)
	_mayor.global_position = at(PARKED - 4.4, 4.6)
	JobScript.turn_npc(_mayor as Npc, at(PARKED - 8.0, 6.5))
	JobScript.MayorIntroScript.wear(_mayor, &"happy")


func _unpark() -> void:
	for n: Variant in [_machine, _mayor]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	_machine = null
	_mayor = null


## Till you have been to look at it.
func lead() -> Node3D:
	return _spot if _machine != null and num(LOOKED, -1) < 0 and not busy else null


func offer(p: Vector3) -> String:
	if busy or player == null or Cinematic.is_playing():
		return ""
	if _machine != null and Vector2(p.x - _spot.global_position.x, p.z - _spot.global_position.z).length() < 3.2:
		return "climb up"
	if walking() and not _turned and _walker.global_position.distance_to(p) < 2.8:
		return "\"wrong way\""
	return ""


func use() -> bool:
	var what := offer(player.global_position)
	if what == "":
		return false
	if what == "climb up":
		_drive()
	else:
		_turn_her()
	return true


func _drive() -> void:
	busy = true
	_unpark()
	ranch.call("_music_dip", true)
	var shots: Array = []
	job.call("begin", shots)
	await Cinematic.shared(get_tree()).play(shots, {"freeze": [player], "host": ranch})
	ranch.call("_music_dip", false)
	# (What lies there and who stands there are handed over: _strike calls lay_town() and adopt().)
	if bool(job.call("finish")):
		var s := story()
		s.call("set_flag", DONE)
		s.call("set_var", DAY, day)
		s.call("set_var", WALK, day)
		s.call("set_var", GONE, 1)
		s.call("set_var", "imp_day", day)
		s.call("set_var", "gray_sent", num("gray_sent", 0) + 1)
		var bits := 2000 + int(round(20.0 * clampf(float(job.get("well")), 0.0, 1.0))) * 50
		(ranch.get("_economy") as Object).call("grant", bits)
		ranch.call("_toast", "+%d bits" % bits)
	busy = false


## What is there from now on.
## A piece a frame. `pressed`: what the drum has just been over, as it lies (from the job).
func lay_town(pressed: Array = []) -> void:
	if _town != null:
		return
	_town = Node3D.new()
	_town.name = "OurRoad"
	add_child(_town)
	for n: Node3D in pressed:
		n.reparent(_town)
	road(_town)
	ropes(true)
	_fronts_up()
	# (Nopony is put down in the middle of the row: world/open_ground.gd.)
	if GroundScript.ready():
		for s: float in [27.0, 35.0, 43.0]:
			var p := flat(s)
			GroundScript._stamp(Vector3(p.x, p.y, 6.4))
	_lamps_out()
	if pressed.is_empty():
		for e in things():
			_lay.append(func() -> void: roll(loosen(e, _town), OVER))
	for called: String in ["PropSolids", "TreeTrunks", "PropCanopy"]:
		_lay.append(no_walls.bind(called))


var _lay: Array[Callable] = []


func _fronts_up() -> void:
	var fronts := _many(&"rd_front", MANY, _town)
	for i in MANY:
		var x := stand_front(i, 0.0)
		fronts.multimesh.set_instance_transform(i, x)
		# (Two walls and the lintel: the door is a hole, and you can go through it.)
		for s in [-1.0, 1.0]:
			JobScript.solid(_town, x * Vector3(s * 1.4, 0, 0), Vector3(1.3, 2.8, 0.3), face_road(i))


## A lamp that lies flat gives no light.
func _lamps_out() -> void:
	var rnl := ranch.get("rnl_world") as Node3D
	var heads: PackedVector3Array = rnl.get("lamp_heads")
	var keep := PackedVector3Array()
	for h in heads:
		if not _things.any(func(e: Dictionary) -> bool: return String(e.called).contains("lamppost") and Vector2(h.x - e.mid.x, h.z - e.mid.z).length() < 1.5):
			keep.append(h)
	if keep.size() != heads.size():
		rnl.set("lamp_heads", keep)


## The row, when you are near enough to see it, one of them at a time.
func _days() -> void:
	var here := far(at(35.0)) < NEAR and quiet() and on()
	if not here:
		if _row != null and not walking():
			_row.queue_free()
			_row = null
			_folk.clear()
		return
	if num(GONE, 0) >= MANY and num(WALK, 0) < day:
		story().call("set_var", GONE, 0)
		story().call("set_var", BATCH, num(BATCH, 0) + 1)
		if _row != null:
			_row.queue_free()
			_row = null
	if _row == null:
		_row = Node3D.new()
		_row.name = "Row"
		add_child(_row)
		_folk.clear()
		_folk.resize(MANY)
	if walking() or _wait > 0.0:
		return
	if num(WALK, 0) < day and phase == 1 and far(at(35.0)) < 24.0 and _all_out() and bool(ranch.call("scene_free")) and not Cinematic.is_playing() and not bool(ranch.call("mid_story")):
		_her_day()


func _all_out() -> bool:
	return range(num(GONE, 0), MANY).all(func(i: int) -> bool: return is_instance_valid(_folk[i]))


## The row as the job leaves it, the first of them gone.
func adopt(list: Array) -> void:
	_row = Node3D.new()
	_row.name = "Row"
	add_child(_row)
	_folk.clear()
	_folk.resize(MANY)
	for i in range(1, list.size()):
		var a := list[i] as StageActor
		a.reparent(_row)
		_settle(a, i)


## In her door, for the days to come.
func _settle(a: StageActor, i: int) -> void:
	a.global_position = place(i, PONY_U)
	a.rotation.y = face_road(i) + PI
	a.express(&"grin", 0.0)
	JobScript.solid(a, a.global_position, Vector3(0.7, 1.4, 1.2), face_road(i))
	_folk[i] = a


func walking() -> bool:
	return _walker != null and is_instance_valid(_walker)


func _her_day() -> void:
	var i := num(GONE, 0)
	if i >= MANY or not is_instance_valid(_folk[i]) or _folk[i] == null:
		return
	# (Written down as she sets out: a save on the way does not send her twice.)
	story().call("set_var", WALK, day)
	story().call("set_var", GONE, i + 1)
	_walker = _folk[i]
	_folk[i] = null
	_turned = false
	for b in _walker.find_children("*", "StaticBody3D", false, false):
		b.queue_free()
	BarkScript.pop(_walker, "It's my day!", 2.6)
	_walker.express(&"grin", 0.0)
	_walk_to = way_in(i)


## From her door, down the suns, round the corner, in.
func way_in(i: int) -> Array[Vector3]:
	var out: Array[Vector3] = [at(ROW[i / 2] - 2.0, 0.0)]
	var s := ROW[i / 2] - 5.0
	while s > 5.0:
		out.append(at(s))
		s -= 3.0
	for p: Vector2 in [Vector2(-76.4, -18.0), Vector2(-76.6, -12.0), Vector2(-77.2, -6.5)]:
		out.append(Vector3(p.x, ground(p.x, p.y), p.y))
	var d := door()
	out.append(d * Vector3(0, 0, 2.4))
	out.append(d * Vector3(0, 0, 0.2))
	return out


func door() -> Transform3D:
	return ranch.call("first_sight").call("_door")


func shine(on_: bool) -> void:
	ranch.call("first_sight").call("_shine", on_)


func _turn_her() -> void:
	_turned = true
	story().call("set_var", STRAY, num(STRAY, 0) + 1)
	var her := _walker
	her.face(player.global_position)
	her.clip(&"idle")
	her.express(&"oh", 0.1)
	_walk_to.clear()
	var tw := her.create_tween()
	tw.tween_interval(1.3)
	tw.tween_callback(func() -> void: BarkScript.pop(her, "...Oh.", 1.6))
	tw.tween_interval(1.5)
	tw.tween_callback(func() -> void:
		her.clip(&"gallop")
		var here := along(Vector2(her.global_position.x, her.global_position.z))
		var out: Array[Vector3] = []
		for k in 6:
			out.append(at(minf(here.x + 3.0 + k * 4.0, 23.0), -HALF - 2.5 - k * 5.0))
		_walk_to = out)


func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player) or busy:
		return
	if not _lay.is_empty():
		(_lay.pop_front() as Callable).call()
	_wait = maxf(0.0, _wait - delta)
	if _row != null and _wait <= 0.0 and not Cinematic.is_playing():
		for i in range(num(GONE, 0), MANY):
			if _folk[i] == null:
				if not resident_at_hand(i):
					break
				_wait = GAP
				var a := resident(_row, i, num(BATCH, 0), true, place(i, PONY_U))
				_settle(a, i)
				break
	if walking():
		_step_her(delta)


func _step_her(delta: float) -> void:
	if Cinematic.is_playing() or _walk_to.is_empty():
		return
	var to := _walk_to[0]
	var d := (to - _walker.global_position) * Vector3(1, 0, 1)
	var fast := 5.6 if _turned else 2.3
	if d.length() < fast * delta + 0.05:
		_walk_to.remove_at(0)
		if _walk_to.size() == 1 and not _turned:
			shine(true)
		if _walk_to.is_empty():
			_arrived()
		return
	var p := _walker.global_position + d.normalized() * fast * delta
	var q := along(Vector2(p.x, p.z))
	p.y = ground(p.x, p.z) + (0.09 if absf(q.y) < HALF and q.x > FROM and q.x < TO else 0.0)
	_walker.global_position = p
	_walker.rotation.y = lerp_angle(_walker.rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-delta * 8.0))
	if not _turned:
		_walker.clip(&"trot")
		_walker.express(&"grin")


func _arrived() -> void:
	var her := _walker
	_walker = null
	her.queue_free()
	if _turned:
		return
	(ranch.get("_economy") as Object).call("grant", RENT)
	ranch.call("_toast", "Rent. +%d bits" % RENT)
	get_tree().create_timer(1.6, false).timeout.connect(func() -> void: shine(false))
