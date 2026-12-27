extends Node3D
## THE TAG ON HER (owner 2026-12-25: "Do the tags still look like shit when they're being worn and are confusing and just
## appear and disappear?"). Sunny Acres' sunny card on a red cord, and the ONE way it is worn: whoever wears it wears it
## through here. It hung in the air before her chest, at a fixed place, on two ends of cord that went nowhere.
##   THE CORD goes all the way round her neck, under her mane, and is moved by the bones that move the coat it lies on
##   (world/worn_tag_fit.gd, made ahead from every model by scenes/test/worn_tag_bake.gd): it cannot come off it or go in.
##   THE CARD hangs from the knot at its lowest point: it swings as she stops and starts, and lies on her chest when she
##   rears; how her chest falls away under it is in the fit.
## Moved with her bones and by nothing else: no search, and nothing at all when the camera is far off.
##   put_on(who)            there from the start, or put on out of sight
##   fly_on(from, secs)     it comes down to her through the air, over her ears, and is drawn tight
##   fly_off(to, secs)      the same way back
##   drop(ground)           the cord goes, the card falls, and what lies there is returned
const GameProps := preload("res://world/game_props.gd")
const FitScript := preload("res://world/worn_tag_fit.gd")
## A mesh that is on her and not of her: nobody who paints her paints it (systems/pony_paint.gd, gray_pony.gd).
const OWN_PAINT := &"own_paint"

const THICK := 0.0125
const SIDES := 6
const SIZE := 1.0
## From the camera, in metres, past which nobody sees it swing.
const FAR := 22.0
## The loose card (sun_tag) is that much bigger than the worn one.
const LOOSE := 1.25
## How far out from her it is ever flung, past where it hangs.
const OUT := 0.5
const SWING := 0.17
const RED := Vector2(0.03125, 0.1875)
const BLUE := Vector2(0.78125, 0.3125)

static var _fits: Resource
static var _cords := {}

var who: Node3D
var paper := false
var size := SIZE
var sk: Skeleton3D
var cord: MeshInstance3D
var card: Node3D

var _fit: Dictionary
var _bones: PackedInt32Array
var _asleep := false
var _a := 0.0
var _av := 0.0
var _b := 0.0
var _bv := 0.0
var _was := Vector3.INF
var _vel := Vector3.ZERO
var _tick := -1
var _want := Transform3D.IDENTITY
var _unit := 1.0
var _fore := Vector3.FORWARD

# The way through the air.
var _t := 1.0
var _secs := 1.0
var _back := false
var _from := Vector3.ZERO
var _loop: MeshInstance3D
var _then := Callable()


## On anypony with a body under her: `on` is her own node (a StageActor, Npc, Pony, or its Visuals).
static func put_on(on: Node3D, paper_ := false, size_ := SIZE) -> Node3D:
	var had := of(on)
	if had != null:
		had.call("off")
	var t: Node3D = (load("res://world/worn_tag.gd") as Script).new()
	t.name = "Tag"
	t.set("who", on)
	t.set("paper", paper_)
	t.set("size", size_)
	on.add_child(t)
	return t


static func of(on: Node) -> Node3D:
	var t := on.get_node_or_null(^"Tag") as Node3D if on != null else null
	return t if t != null and t.has_method("fly_on") and not t.is_queued_for_deletion() else null


## Gone at once: only where nobody is looking.
func off() -> void:
	name = "TagGone"
	visible = false
	_undress()
	queue_free()


func _ready() -> void:
	set_process(false)
	var look := Timer.new()
	look.wait_time = 0.2
	look.autostart = true
	look.timeout.connect(_look)
	add_child(look)
	visibility_changed.connect(_shown)
	_dress()


func _exit_tree() -> void:
	if is_queued_for_deletion():
		_undress()


## Her body may be put together later, or made anew. And is anybody near?
func _look() -> void:
	if not is_instance_valid(card) or not is_instance_valid(sk) or sk.is_queued_for_deletion() or not sk.is_inside_tree():
		_dress()
		return
	var cam := get_viewport().get_camera_3d()
	var asleep := cam != null and cam.global_position.distance_squared_to(sk.global_position) > FAR * FAR
	if _asleep and not asleep:
		_was = Vector3.INF
	_asleep = asleep


func _shown() -> void:
	var on := is_visible_in_tree()
	for n: Variant in [cord, card, _loop]:
		if is_instance_valid(n):
			(n as Node3D).visible = on
	if on and _t < 1.0 and is_instance_valid(cord):
		cord.visible = false


func _undress() -> void:
	for n: Variant in [cord, card, _loop]:
		if is_instance_valid(n):
			(n as Node).name = "TagGone"
			(n as Node).queue_free()
	cord = null
	card = null
	_loop = null
	if is_instance_valid(sk) and sk.skeleton_updated.is_connected(_follow):
		sk.skeleton_updated.disconnect(_follow)


func _dress() -> void:
	if who == null or not is_instance_valid(who):
		return
	_undress()
	sk = null
	for s: Skeleton3D in who.find_children("*", "Skeleton3D", true, false):
		if s.is_inside_tree() and not s.is_queued_for_deletion() and _which(s) >= 0:
			sk = s
			break
	if sk == null:
		return
	var which := _which(sk)
	_fit = _fits.fits[which]
	_bones = PackedInt32Array()
	for b: String in _fit.bones:
		_bones.append(sk.find_bone(b))
	cord = MeshInstance3D.new()
	cord.name = "TagCord"
	cord.mesh = _cord_mesh(which, paper)
	cord.skin = _skin_of(which)
	cord.material_override = _paint()
	cord.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cord.set_meta(OWN_PAINT, true)
	sk.add_child(cord)
	cord.skeleton = NodePath("..")
	card = GameProps.make(&"paper_card" if paper else &"sun_card")
	card.name = "TagCard"
	for m: Node in card.find_children("*", "GeometryInstance3D", true, false):
		m.set_meta(OWN_PAINT, true)
	sk.add_child(card)
	_was = Vector3.INF
	sk.skeleton_updated.connect(_follow)
	_follow()
	_shown()


static func _which(s: Skeleton3D) -> int:
	if _fits == null:
		_fits = load(FitScript.PATH)
	var n: Node = s
	while n != null:
		var model := n.scene_file_path.get_file().get_basename()
		if _fits.of.has(model):
			return _fits.of[model]
		n = n.get_parent()
	return _fits.of["twilight"] if s.find_bone("DEF_Neck1") >= 0 else (_fits.of["lyra"] if s.find_bone("Neck") >= 0 else -1)


static func _paint() -> Material:
	var m := GameProps.palette()
	if not GameProps._layers.has(m):
		GameProps.make(&"sun_card").free()
	return GameProps._layers.get(m, m)


static func _skin_of(which: int) -> Skin:
	var key := "skin%d" % which
	if not _cords.has(key):
		var s := Skin.new()
		var f: Dictionary = _fits.fits[which]
		for i in f.bones.size():
			s.add_named_bind(f.bones[i], f.poses[i])
		_cords[key] = s
	return _cords[key]


static func _cord_mesh(which: int, blue: bool) -> ArrayMesh:
	var key := "%d%s" % [which, blue]
	if _cords.has(key):
		return _cords[key]
	var f: Dictionary = _fits.fits[which]
	var n: int = f.at.size()
	var a := _tube(f.at, f.way, THICK * (0.8 if blue else 1.0), BLUE if blue else RED)
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	for i in n:
		for k in SIDES:
			bones.append_array((f.bone as PackedInt32Array).slice(i * 4, i * 4 + 4))
			weights.append_array((f.weight as PackedFloat32Array).slice(i * 4, i * 4 + 4))
	a[Mesh.ARRAY_BONES] = bones
	a[Mesh.ARRAY_WEIGHTS] = weights
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	_cords[key] = m
	return m


## A closed tube through `at`; `way`: across it at each place, its length the measure there.
static func _tube(at: PackedVector3Array, way: PackedVector3Array, r: float, uv: Vector2) -> Array:
	var n := at.size()
	var v := PackedVector3Array()
	var no := PackedVector3Array()
	var u := PackedVector2Array()
	v.resize(n * SIDES)
	no.resize(n * SIDES)
	u.resize(n * SIDES)
	u.fill(uv)
	for i in n:
		var w := way[i]
		var side := (at[(i + 1) % n] - at[(i + n - 1) % n]).cross(w).normalized() * w.length()
		for k in SIDES:
			var d := w * _cos[k] + side * _sin[k]
			v[i * SIDES + k] = at[i] + d * r
			no[i * SIDES + k] = d.normalized()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = no
	a[Mesh.ARRAY_TEX_UV] = u
	a[Mesh.ARRAY_INDEX] = _round(n)
	return a


static var _cos := PackedFloat32Array(range(SIDES).map(func(k: int) -> float: return cos(TAU * k / SIDES)))
static var _sin := PackedFloat32Array(range(SIDES).map(func(k: int) -> float: return sin(TAU * k / SIDES)))


static func _round(n: int) -> PackedInt32Array:
	var key := "round%d" % n
	if not _cords.has(key):
		var ix := PackedInt32Array()
		for i in n:
			var j := (i + 1) % n
			for k in SIDES:
				var l := (k + 1) % SIDES
				ix.append_array([i * SIDES + k, i * SIDES + l, j * SIDES + k, j * SIDES + k, i * SIDES + l, j * SIDES + l])
		_cords[key] = ix
	return _cords[key]


## Her bones have their places for this picture: the knot goes with the coat under it, and the card swings from it.
func _follow() -> void:
	if _asleep or card == null or not sk.is_inside_tree():
		return
	var knot := Vector3.ZERO
	var fore := Vector3.ZERO
	var down := Vector3.ZERO
	for i in 4:
		var w: float = _fit.weight[i]
		if w <= 0.0:
			break
		var b: int = _fit.bone[i]
		var t: Transform3D = sk.get_bone_global_pose(_bones[b]) * (_fit.poses[b] as Transform3D)
		knot += t * (_fit.at[0] as Vector3) * w
		fore -= t.basis * (_fit.frame as Basis).z * w
		down -= t.basis * (_fit.frame as Basis).y * w
	var g := sk.global_transform
	knot = g * knot
	fore = g.basis * fore
	down = g.basis * down
	_unit = down.length() * _fit.size
	fore = fore.normalized()
	down = (down - fore * down.dot(fore)).normalized()
	_fore = fore
	var side := down.cross(fore)
	var pull := Vector3.DOWN * 9.8
	var hang := atan2(pull.dot(fore), pull.dot(down))
	var now := Engine.get_process_frames()
	var dt := minf(get_process_delta_time(), 0.034)
	if _was == Vector3.INF or _was.distance_to(knot) > 1.2:
		_was = knot
		_vel = Vector3.ZERO
		_a = maxf(hang, _fit.lie)
		_av = 0.0
		_b = 0.0
		_bv = 0.0
	elif now != _tick and dt > 0.0:
		var vel := (knot - _was) / dt
		pull -= ((vel - _vel) / dt).limit_length(26.0) * 0.4
		_vel = vel
		_was = knot
		var k := 1.0 / (SWING * _unit)
		var to := atan2(pull.dot(fore), pull.dot(down))
		_av += (-sin(_a - to) * Vector2(pull.dot(fore), pull.dot(down)).length() * k - 5.0 * _av) * dt
		_a += _av * dt
		var dir := down * cos(_a) + fore * sin(_a)
		var over := clampf(atan2(pull.dot(side), maxf(pull.dot(dir), 3.0)), -0.5, 0.5)
		_bv += ((over - _b) * 9.8 * k - 4.0 * _bv) * dt
		_b = clampf(_b + _bv * dt, -0.5, 0.5)
	_tick = now
	if _a < _fit.lie:
		_a = _fit.lie
		_av = maxf(0.0, -0.25 * _av)
	elif _a > maxf(_fit.lie, hang) + OUT:
		_a = maxf(_fit.lie, hang) + OUT
		_av = minf(0.0, _av)
	var z := fore * cos(_a) - down * sin(_a)
	var y := -(down * cos(_a) + fore * sin(_a))
	_want = Transform3D(Basis(y.cross(z), y, z).rotated(z, _b).scaled(Vector3.ONE * _unit * size), knot + z * 0.006 * _unit)
	if _t >= 1.0:
		card.global_transform = _want


## A tug at it.
func tug(hard := 6.0) -> void:
	_av += hard
	_bv += hard * 0.4


## She looks at it, and up again.
func look_down(secs := 0.8) -> void:
	if not is_instance_valid(sk):
		return
	var n := Nod.new()
	# (Skeletons lie every way in their models: down is from where she faces to the ground.)
	var to := Vector3(_fore.x, 0, _fore.z)
	if to.length_squared() < 0.01:
		to = -sk.global_basis.z
	n.over = (sk.global_basis.inverse() * to.cross(Vector3.DOWN)).normalized()
	sk.add_child(n)
	var tw := n.create_tween()
	tw.tween_property(n, "by", 1.0, 0.22).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(maxf(0.0, secs - 0.44))
	tw.tween_property(n, "by", 0.0, 0.22).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(n.queue_free)


class Nod extends SkeletonModifier3D:
	var by := 0.0
	var over := Vector3.RIGHT
	var _on: Array = []

	func _process_modification() -> void:
		var s := get_skeleton()
		if s == null or by <= 0.0:
			return
		if _on.is_empty():
			for b: Array in [["Neck", 0.16], ["Head", 0.42], ["DEF_Neck1", 0.14], ["DEF_Head", 0.42]]:
				if s.find_bone(b[0]) >= 0:
					_on.append([s.find_bone(b[0]), b[1]])
		for b: Array in _on:
			var g := s.get_bone_global_pose(b[0])
			g.basis = Basis(over, float(b[1]) * by) * g.basis
			s.set_bone_global_pose(b[0], g)


## Where the card is.
func point() -> Vector3:
	return card.global_transform * Vector3(0, -0.18, 0) if is_instance_valid(card) else global_position + Vector3(0, 0.8, 0)


func flying() -> bool:
	return _t < 1.0


## From `from` to her: it hangs in its loop, the loop opens over her head, comes down past her ears and is drawn tight.
func fly_on(from: Vector3, secs := 1.4, then := Callable()) -> void:
	_fly(from, secs, false, then)


func fly_off(to: Vector3, secs := 1.0, then := Callable()) -> void:
	_fly(to, secs, true, then)


func _fly(at: Vector3, secs: float, back: bool, then: Callable) -> void:
	if not is_instance_valid(card):
		if then.is_valid():
			then.call()
		return
	_from = at
	_secs = secs
	_back = back
	_then = then
	_t = 0.0
	_asleep = false
	cord.visible = false
	if not is_instance_valid(_loop):
		_loop = MeshInstance3D.new()
		_loop.mesh = ArrayMesh.new()
		_loop.material_override = _paint()
		_loop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_loop.top_level = true
		add_child(_loop)
	_loop.global_transform = Transform3D.IDENTITY
	set_process(true)
	_in_the_air()


func _process(delta: float) -> void:
	_t = minf(1.0, _t + delta / _secs)
	if not is_instance_valid(card) or not sk.is_inside_tree():
		_t = 1.0
	if _t < 1.0:
		_in_the_air()
		return
	set_process(false)
	if is_instance_valid(_loop):
		_loop.queue_free()
	if not _back and is_instance_valid(cord):
		cord.visible = is_visible_in_tree()
		card.global_transform = _want
		_av = 0.0
		tug()
	var f := _then
	_then = Callable()
	if f.is_valid():
		f.call()


## Shares of the way: down to over her head; past her ears; drawn tight.
const OVER := 0.52
const PAST := 0.84


func _in_the_air() -> void:
	var k := 1.0 - _t if _back else _t
	var on := _worn_points()
	var n := on.size()
	var mid := Vector3.ZERO
	for p in on:
		mid += p / n
	var fore := (_fore * Vector3(1, 0, 1)).normalized()
	var side := Vector3.UP.cross(fore)
	var u := _unit
	# Round her head and mane, wide, above her ears.
	var above := mid + (Vector3.UP * 1.12 + fore * 0.08) * u
	var c := above
	var a := fore * 0.62 * u
	var b := side * 0.5 * u
	if k < OVER:
		var s := smoothstep(0.0, 1.0, k / OVER)
		c = _from.lerp(above, s) + Vector3.UP * sin(s * PI) * 0.25
		# On the way it hangs in its own loop, the card below.
		var open := smoothstep(0.45, 1.0, s)
		a = (Vector3.DOWN * 0.24 * u).slerp(fore * 0.24 * u, open) * lerpf(1.0, 0.62 / 0.24, open)
		b = side * lerpf(0.13, 0.5, open) * u
	elif k < PAST:
		var s := (k - OVER) / (PAST - OVER)
		c = above.lerp(mid + fore * 0.04 * u, s * s * (3.0 - 2.0 * s))
	else:
		c = mid + fore * 0.04 * u
	var tight := 0.0 if k < PAST else ease((k - PAST) / (1.0 - PAST), 2.2)
	var turn := signf((on[n / 4] - mid).dot(side))
	var at := PackedVector3Array()
	var way := PackedVector3Array()
	at.resize(n)
	way.resize(n)
	var up := a.cross(b).normalized() * u
	for i in n:
		var w := TAU * i / n
		at[i] = (c + a * cos(w) + b * sin(w) * turn).lerp(on[i], tight)
		way[i] = up
	var m := _loop.mesh as ArrayMesh
	m.clear_surfaces()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _tube(at, way, THICK * (0.8 if paper else 1.0), BLUE if paper else RED))
	var sway := sin(k * 17.0) * 0.16 * (1.0 - tight)
	var hang := Transform3D(Basis(side, Vector3.UP, fore).rotated(fore, sway).scaled(Vector3.ONE * u * size), at[0])
	card.global_transform = hang.interpolate_with(_want, tight)


## The cord as it lies on her this moment, in the world.
func _worn_points() -> PackedVector3Array:
	var t: Array[Transform3D] = []
	for i in _bones.size():
		t.append(sk.global_transform * sk.get_bone_global_pose(_bones[i]) * (_fit.poses[i] as Transform3D))
	var out := PackedVector3Array()
	var at: PackedVector3Array = _fit.at
	var bone: PackedInt32Array = _fit.bone
	var weight: PackedFloat32Array = _fit.weight
	for i in at.size():
		var p := Vector3.ZERO
		for k in 4:
			var w := weight[i * 4 + k]
			if w > 0.0:
				p += t[bone[i * 4 + k]] * at[i] * w
		out.append(p)
	return out


## The cord gives: the card falls to `ground` and lies there with its cord. It is returned, a child of `under`.
func drop(under: Node3D, ground: Vector3, secs := 0.5) -> Node3D:
	var n := loose(paper)
	under.add_child(n)
	if is_instance_valid(card):
		var x := card.global_transform
		n.global_transform = Transform3D(x.basis.scaled(Vector3.ONE / LOOSE), x * Vector3(0, -0.185, 0))
	else:
		n.global_position = point()
	fall(n, ground, secs)
	off()
	return n


## Down it goes, and turns over once on its cord.
static func fall(n: Node3D, ground: Vector3, secs := 0.5) -> Tween:
	var from := n.global_transform
	var k := from.basis.get_scale().x
	var yaw := from.basis.get_euler().y
	var lies := Transform3D((Basis(Vector3.UP, yaw + 0.5) * Basis(Vector3.RIGHT, -PI * 0.5 + 0.06)).scaled(Vector3.ONE * k), ground + Vector3(0, 0.03, 0))
	var tw := n.create_tween()
	tw.tween_method(func(s: float) -> void:
		var x := from.interpolate_with(lies, s)
		x.origin.y = lerpf(from.origin.y, lies.origin.y, s * s) + sin(s * PI) * 0.12
		n.global_transform = x, 0.0, 1.0, secs)
	tw.tween_property(n, "global_position:y", lies.origin.y + 0.07, 0.09).set_ease(Tween.EASE_OUT)
	tw.tween_property(n, "global_position:y", lies.origin.y, 0.1).set_ease(Tween.EASE_IN)
	return tw


## With nopony in it.
static func loose(paper_ := false) -> Node3D:
	return GameProps.make(&"paper_tag" if paper_ else &"sun_tag")
