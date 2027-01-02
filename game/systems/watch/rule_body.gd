extends "res://systems/watch/rule.gd"
## EVERY PONY A WHOLE PONY (docs/REPEATS.md 8: "Every pony model sane: upright, bones within limits, eyes and tail attached"). One body a
## frame, in turn, as it is DRAWN: after everything that lies over her clip (hooves, face, hair, a scene's own pose) has had its say,
## which is only so while her skeleton says skeleton_updated. A clip she lies, sits, sleeps, rears or jumps in is allowed what that takes
## and no more. The numbers are what the clips themselves do on twelve models (2026-12-31), and a good half on top.
const Bodies := preload("res://systems/watch/pony_bodies.gd")
const Wings := preload("res://actors/pony/pony_wings.gd")

const WITHIN := 45.0
const LOW: Array[StringName] = [&"lie", &"sleep"]
const SAT: Array[StringName] = [&"sit", &"cower"]
const UP: Array[StringName] = [&"rear", &"jump", &"hop", &"struggle", &"startle"]
const GAITS: Array[StringName] = [&"amble", &"walk", &"trot", &"fast_trot", &"gallop", &"sprint", &"halt", &"hop", &"jump"]
const HEAD_GOES: Array[StringName] = [&"shake", &"nod", &"laugh", &"talk", &"startle", &"struggle", &"graze"]
## Degrees. How far her barrel may lean to a side, ever; nose up or down as she stands or goes; and as she rears, sits or leaps.
const ROLL := 28.0
const PITCH := 32.0
const PITCH_MORE := 62.0
const NECK := 60.0
const HEAD := 100.0
const LEG := 115.0
## Meters: a knee or hock bent the other way; a part off its place; under the floor; above it.
const BENT_WRONG := 0.05
const OFF_PLACE := 0.09
const SUNK := 0.3
const FLOATS := 0.35
## Turns to and fro within SHAKE_IN seconds.
const SHAKES := 9
const SHAKE_IN := 1.5

var _t := 0.0
var _turn := 0
var _frame := 0
var _asked: Array = []
## Those near enough to be seen shaking.
var _close: Array[Bodies.One] = []
## What was found, for the next look: [what, where, more].
var _found: Array = []
## body id + what -> [since, last seen, whole looks after it]: one is looked at once a second or so, so what must have held is counted here.
var _held := {}
## body id -> how it has turned and moved: [yaw, sign, times, at, way, times].
var _ways := {}
## Everypony near, as of the last round.
var _all: Array[Bodies.One] = []
var _near: Bodies.One
var _near_way := {}
var _you: Bodies.One
var _tail_was := Vector3.INF
var _tail_jumps: Array = []
var _tail_before: Array = []
var _yaw_was := 0.0
## Microseconds spent in the skeletons' own turn, which watch.gd does not see.
var late_us := 0


func called() -> String:
	return "body"


func look(dt: float) -> void:
	_t += dt
	for f: Array in _found:
		watch.bad(self, f[0], f[1], f[2])
	_found.clear()
	if player == null or not player.is_inside_tree():
		return
	if _turn >= _all.size():
		_turn = 0
		_all = Bodies.shown(player.get_tree(), player.global_position, WITHIN)
		_follow()
	_shaking()
	# (Three frames each: a look at one is a third of a millisecond, and the whole watch may have that much of a frame.)
	_frame += 1
	if _turn < _all.size() and _frame % 3 == 0:
		var o := _all[_turn]
		_turn += 1
		if o.alive():
			_ask(o)


## Look at her when her pose is whole: at the end of this frame. (One who is not posed, far off or behind you, never answers.)
func _ask(o: Bodies.One) -> void:
	if not _asked.is_empty():
		if is_instance_valid(_asked[0]) and (_asked[0] as Skeleton3D).skeleton_updated.is_connected(_asked[1]):
			(_asked[0] as Skeleton3D).skeleton_updated.disconnect(_asked[1])
	var c := _seen.bind(o)
	_asked = [o.sk, c]
	o.sk.skeleton_updated.connect(c, CONNECT_ONE_SHOT)


func _seen(o: Bodies.One) -> void:
	_asked = []
	var t0 := Time.get_ticks_usec()
	Bodies.name_of(o)
	var out := faults(o)
	out.append_array(floor_faults(o))
	# (Whole at this look: what was wrong before is over. Two jumps some seconds apart were one long float, 2027-01-01. But a leg that is
	# bent at one point of every stride is whole at the next look and bent at the one after: for what is not the floor, two whole looks.)
	var whose := "%d " % o.body.get_instance_id()
	for k: String in _held.keys():
		if k.begins_with(whose) and not out.any(func(f: Array) -> bool: return k == whose + String(f[0])):
			var h: Array = _held[k]
			h[2] += 1
			if int(h[2]) > 1 or k == whose + "floats" or k == whose + "sunk" or k == whose + "under the ground":
				_held.erase(k)
	for f: Array in out:
		var hold: float = f[2]
		var k := "%d %s" % [o.body.get_instance_id(), f[0]]
		var h: Array = _held.get(k, [_t, _t, 0])
		if _t - float(h[1]) > 6.0:
			h = [_t, _t, 0]
		h[1] = _t
		h[2] = 0
		_held[k] = h
		if _t - float(h[0]) >= hold:
			var more: Dictionary = f[1]
			more["kind"] = o.kind
			more["clip"] = o.clip()
			more["is"] = o.body.get_meta(&"whose_body", &"")
			more["by"] = String(o.owner.get_parent().name) if o.owner.get_parent() != null else ""
			_found.append(["%s: %s" % [o.called(), f[0]], o.body.global_position, more])
	if _held.size() > 200:
		_held = {}
	late_us += Time.get_ticks_usec() - t0


## Everything wrong with her as she is posed now: [what, {numbers}, seconds it must have been so]. (Asked inside skeleton_updated.)
static func faults(o: Bodies.One) -> Array:
	var out: Array = []
	var sk := o.sk
	var clip := o.clip()
	if not o.body.global_transform.is_finite():
		return [["no place", {}, 0.0]]
	for i: int in [o.hip, o.chest, o.neck, o.head, o.tail]:
		if i >= 0 and not sk.get_bone_global_pose(i).is_finite():
			return [["bone gone", {"bone": sk.get_bone_name(i)}, 0.0]]
	var hip := turned(sk, o.hip)
	var chest := turned(sk, o.chest)
	var neck := turned(sk, o.neck)
	var head := turned(sk, o.head)
	var flying := in_the_air(o)
	# HER BARREL: which way is up for it, in the world.
	# (Somepony of a scene mid-leap or thrown turns over in the air: that is the joke.)
	# (You too: an eel spits you out head over heels, world/gorge_race.gd.)
	var thrown := o.kind == &"actor" and (clip in UP or faints(o)) or o.kind == &"you" and absf(float(o.owner.get(&"flip"))) > 0.01
	var world := sk.global_basis.orthonormalized()
	for part: Array in [["hips", hip], ["chest", chest]]:
		var b: Basis = world * (part[1] as Basis)
		var roll := absf(rad_to_deg(asin(clampf(b.x.y, -1.0, 1.0))))
		var pitch := absf(rad_to_deg(asin(clampf(b.z.y, -1.0, 1.0))))
		# (A bat hangs by her hooves, and Night Light floats on his back when up is down: both are the joke.)
		if thrown or sk.has_node(^"BatHang") or o.owner.has_meta(Bodies.UPSIDE):
			break
		if b.y.y < 0.0:
			out.append(["upside down", {"part": part[0]}, 0.3])
			break
		if roll > ROLL:
			out.append(["on her side", {"part": part[0], "deg": int(roll)}, 0.3])
			break
		if pitch > (PITCH_MORE if clip in UP or clip in SAT or flying else PITCH) and not posed(sk):
			out.append(["pitched", {"part": part[0], "deg": int(pitch), "nose": "up" if b.z.y > 0.0 else "down"}, 0.3])
			break
	# HER NECK AND HEAD, on the body they grow from.
	var a := rad_to_deg((chest.inverse() * neck).get_rotation_quaternion().get_angle())
	if a > NECK:
		out.append(["neck twisted", {"deg": int(a)}, 0.0])
	a = rad_to_deg((chest.inverse() * head).get_rotation_quaternion().get_angle())
	if a > HEAD:
		out.append(["head twisted", {"deg": int(a)}, 0.0])
	# (Getting up from the grass she has them where they were for a moment.)
	# HER LEGS (tucked under her as she lies or sits, or flying, they go where they go).
	if not clip in LOW and not clip in SAT and not flying and not posed(sk):
		for i in o.legs.size():
			var l: Array = o.legs[i]
			var u := sk.get_bone_global_pose(l[0]).origin
			var h := sk.get_bone_global_pose(l[2]).origin - u
			var m := sk.get_bone_global_pose(l[1]).origin - u
			var in_her := (chest if i < 2 else hip).inverse()
			var way := in_her * h
			var leg := "%s %s" % ["left" if i % 2 == 0 else "right", "foreleg" if i < 2 else "hind leg"]
			if rad_to_deg(way.angle_to(Vector3.DOWN)) > LEG:
				out.append(["leg the wrong way", {"leg": leg, "deg": int(rad_to_deg(way.angle_to(Vector3.DOWN)))}, 0.6])
			var bend := in_her * (m - h.normalized() * m.dot(h.normalized()))
			if bend.z > BENT_WRONG:
				out.append(["leg bent backward", {"leg": leg, "m": snappedf(bend.z, 0.01)}, 0.6])
	# HER BONES ARE THE SIZE THEY ARE (a filly's head is bigger: filly_build.gd).
	for b: int in [o.hip, o.chest, o.neck, o.head] + (o.legs.reduce(func(all: Array, l: Array) -> Array: return all + l, []) as Array):
		var s := sk.get_bone_pose_scale(b)
		var was := sk.get_bone_rest(b).basis.get_scale()
		var most := 1.25 if b == o.head else 1.06
		if maxf(maxf(s.x / was.x, s.y / was.y), s.z / was.z) > most or minf(minf(s.x / was.x, s.y / was.y), s.z / was.z) < 0.94:
			out.append(["bone the wrong size", {"bone": sk.get_bone_name(b), "size": str(s.snapped(Vector3.ONE * 0.01))}, 0.3])
			break
	# EYES AND TAIL WHERE THEY GROW.
	for n: String in ["LeftEye", "RightEye", "IK_Eye.L", "IK_Eye.R"]:
		var e := sk.find_bone(n)
		if e >= 0 and off_place(sk, e, o.head) > OFF_PLACE:
			out.append(["eye off her head", {"m": snappedf(off_place(sk, e, o.head), 0.01)}, 0.0])
			break
	if o.tail >= 0 and off_place(sk, o.tail, o.hip) > OFF_PLACE:
		out.append(["tail off", {"m": snappedf(off_place(sk, o.tail, o.hip), 0.01)}, 0.0])
	out.append_array(parts(o))
	out.append_array(lost(o))
	return out


## A bone a skin of hers asks for by name and her skeleton has not got. Looked for again only when her meshes change.
static func lost(o: Bodies.One) -> Array:
	var n := meshes(o).size()
	var was: Array = o.body.get_meta(&"lost_binds", [-1, []])
	if int(was[0]) != n:
		was = [n, preload("res://systems/part_graft.gd").lost_binds(o.body)]
		o.body.set_meta(&"lost_binds", was)
	return [["a skin without its bones", {"skins": (was[1] as Array).slice(0, 4)}, 0.0]] if not (was[1] as Array).is_empty() else []


## What she ought to have on, and has not.
static func parts(o: Bodies.One) -> Array:
	var out: Array = []
	var want := {"body": false, "mane": false, "tail": false, "head": false}
	var iris := [0, 0]
	var folded := 0
	var spread := 0
	var has_wings := false
	var horn := [0, 0]
	# (Untyped: a typed loop raises on a mesh freed since they were counted, before it can be asked for.)
	for one: Variant in meshes(o):
		if not is_instance_valid(one) or not o.body.is_ancestor_of(one):
			continue
		var mi: MeshInstance3D = one
		var n := String(mi.name).to_lower()
		var here := mi.visible and mi.mesh != null and mi.is_visible_in_tree() and absf(mi.global_basis.determinant()) > 0.001
		if "_bodies_" in n or n.begins_with("base_body"):
			want.body = want.body or here
			want.head = want.head or here and n.begins_with("base_body")
		elif "_heads_" in n:
			want.head = want.head or here
		elif "wing" in n:
			has_wings = true
			if here and ("closed" in n or "folded" in n):
				folded += 1
			elif here:
				spread += 1
		elif "horn" in n:
			horn[0] += 1
			horn[1] += int(here)
		elif "tail" in n:
			want.tail = want.tail or here
		elif "mane" in n:
			want.mane = want.mane or here
		elif "hair" in n:
			want.mane = want.mane or here
			# (The Mane Six's rig: Rarity, Twilight and Fluttershy have both in one mesh.)
			want.tail = want.tail or here and not n.begins_with("aj_") and n != "hair"
		elif n.begins_with("base_iris"):
			iris[0] += 1
			iris[1] += int(here)
			# In front of her: on the nose's side of the head.
			var c := o.sk.global_transform.affine_inverse() * (mi.global_transform * mi.mesh.get_aabb().get_center())
			var at := o.sk.get_bone_global_pose(o.head)
			var rest := o.sk.get_bone_global_rest(o.head)
			var fwd := turned(o.sk, o.head) * Vector3(0, 0, signf((o.sk.get_bone_global_rest(o.chest).origin - o.sk.get_bone_global_rest(o.hip).origin).z))
			if here and (c - at.origin).dot(fwd) < 0.1 * at.basis.get_scale().y / maxf(0.01, rest.basis.get_scale().y):
				out.append(["eye on the wrong side", {"mesh": mi.name}, 0.0])
	# (Not a one of them drawn: she is put away whole, as in a camera's way.)
	if not want.values().has(true):
		return []
	for k: String in want:
		if not want[k]:
			out.append(["no " + k, {}, 0.3])
	# (Her eyes are shut: pony_acting.gd takes them off then.)
	var acting := o.body.get_node_or_null(^"Acting")
	if iris[1] < iris[0] and (acting == null or not bool(acting.get(&"_irises_hidden"))):
		out.append(["no pupils", {}, 0.3])
	if folded > 0 and spread > 0:
		out.append(["two pairs of wings", {}, 0.0])
	var race := race_of(o)
	if has_wings and folded + spread == 0 and race == &"pegasus":
		out.append(["no wings", {}, 0.3])
	if horn[0] > 0 and horn[1] == 0 and race == &"unicorn":
		out.append(["no horn", {}, 0.3])
	return out


## Her meshes, looked for once.
static func meshes(o: Bodies.One) -> Array:
	var n := o.sk.get_child_count() + o.body.get_child_count()
	var had: Array = o.body.get_meta(&"watch_meshes", [-1, []])
	if had[0] != n:
		had = [n, o.body.find_children("*", "MeshInstance3D", true, false)]
		o.body.set_meta(&"watch_meshes", had)
	return had[1]


## What she is: a drifter by her look, somepony with a name by her model.
static func race_of(o: Bodies.One) -> StringName:
	if o.kind == &"pony" and (o.owner as Pony).is_stock():
		return (o.owner as Pony).look().race
	if o.kind == &"npc" or o.kind == &"you" or o.id == &"":
		return &""
	var path := ""
	if o.kind == &"pony" or o.kind == &"actor" or o.kind == &"prop":
		path = "res://data/ponies/%s.tres" % o.id
	var d := load(path) as PonyData if ResourceLoader.exists(path) else null
	if d == null or not d.look.is_empty():
		return &""
	return StringName(DonorTable.load_table().find(StringName(d.model_path.get_file().get_basename())).get("race", ""))


## What a body in the air was last stopped by: "floor" first if it thinks it stands.
func _held_up_by(o: Bodies.One) -> String:
	var b := o.body as CharacterBody3D
	if b == null:
		return ""
	var out := "floor " if b.is_on_floor() else "air "
	for i in b.get_slide_collision_count():
		var c := b.get_slide_collision(i).get_collider() as Node
		if c != null:
			out += String(c.get_path()).right(48) + " "
	return out


## Under the floor, or over it with nothing under her.
func floor_faults(o: Bodies.One) -> Array:
	var clip := o.clip()
	var sk := o.sk
	if o.owner.has_meta(Bodies.NO_FLOOR) or in_the_air(o) or clip in UP or o.legs.size() < 4:
		return []
	var low := INF
	for l: Array in o.legs:
		low = minf(low, o.at(l[2]).y - (sk.get_bone_global_rest(l[2]).origin.y + tall(o)) * o.size())
	var hip := o.at(o.hip)
	var space := o.body.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(hip, hip + Vector3.DOWN * 8.0)
	var out: Array[RID] = []
	var ground := -INF
	var on := ""
	for i in 5:
		q.exclude = out
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			break
		if hit.collider is CharacterBody3D or hit.collider is RigidBody3D:
			out.append(hit.rid)
			continue
		ground = (hit.position as Vector3).y
		on = String((hit.collider as Node).name)
		break
	var gap := low - ground
	if ground == -INF:
		var grass := float(Pony.ground_height.call(hip.x, hip.z)) if Pony.ground_height.is_valid() else -INF
		if grass > hip.y and grass - hip.y < 2.5:
			return [["under the ground", {"m": snappedf(grass - low, 0.01)}, 0.5]]
		return []
	if gap > FLOATS and not _on_something(o, low):
		return [["floats", {"m": snappedf(gap, 0.01), "over": on, "on": _held_up_by(o)}, 1.0]]
	if gap < -SUNK and not clip in LOW and not clip in SAT:
		return [["sunk", {"m": snappedf(-gap, 0.01), "in": on}, 0.5]]
	return []


## One of Nurse Redheart's patients, from the first sway till she is on her hooves again (char_games/redheart.gd _sick()): nopony else.
static func faints(o: Bodies.One) -> bool:
	var up := o.owner.get_parent()
	for i in 3:
		if up == null:
			return false
		var s := up.get_script() as Script
		if s != null and s.resource_path == "res://char_games/redheart.gd":
			return (up.get("ill") as Array).any(func(q: Dictionary) -> bool: return q.a == o.owner and q.st in [&"sway", &"fall", &"boing", &"down"])
		up = up.get_parent()
	return false


## A cart, a bed, a box of the scene she is in: they are drawn, and have nothing a ray could meet. Asked only of one who seems to float.
func _on_something(o: Bodies.One, low: float) -> bool:
	var roots: Array = []
	if o.kind == &"actor" and o.owner.get_parent() != null:
		roots.append(o.owner.get_parent())
		var above := roots[0].get_parent() as Node
		if above != null and above != ranch and above.get_child_count() < 40:
			roots.append(above)
	var hunt: Variant = ranch.get("hunt")
	var enc: Variant = hunt.get("encounters") if is_instance_valid(hunt) else null
	if is_instance_valid(enc) and (enc as Node).get("_games") is Dictionary:
		roots.append_array(((enc as Node).get("_games") as Dictionary).values().filter(func(g: Variant) -> bool:
			return is_instance_valid(g) and is_same((g as Node).get("pony"), o.owner)))
	for f: String in ["pen_habits", "pen_moments"]:
		if ranch.has_method(f) and o.kind == &"pony":
			roots.append(ranch.call(f))
	var under := Vector3(o.at(o.hip).x, low - 0.12, o.at(o.hip).z)
	# (The house staff of the casino: the step behind the counter is the room's own, two above her.)
	if o.kind == &"prop":
		var up := o.owner.get_parent()
		for i in 3:
			if up == null or up == ranch:
				break
			for n: Node in up.get_children():
				var step := n as MeshInstance3D
				if step != null and step.mesh != null and step.is_visible_in_tree() and (step.global_transform * step.mesh.get_aabb()).grow(0.12).has_point(under) \
						and step.mesh.get_aabb().size.length() < 5.0:
					return true
			up = up.get_parent()
	for by: Variant in roots:
		if not is_instance_valid(by):
			continue
		for mi: MeshInstance3D in (by as Node).find_children("*", "MeshInstance3D", true, false):
			if o.owner.is_ancestor_of(mi) or mi.mesh == null or not mi.is_visible_in_tree():
				continue
			var box := mi.global_transform * mi.mesh.get_aabb()
			if box.size.length() < 30.0 and box.grow(0.12).has_point(under):
				return true
	return false


## Mane Allgood's tall hooves: her foot's bone stands this much higher than it was drawn.
static func tall(o: Bodies.One) -> float:
	if not o.body.has_meta(&"watch_tall"):
		o.body.set_meta(&"watch_tall", 0.24 if String(o.body.scene_file_path).contains("allgood") else 0.0)
	return o.body.get_meta(&"watch_tall")


## On her wings, or held up by something that says so.
static func in_the_air(o: Bodies.One) -> bool:
	var f := o.sk.get_node_or_null(^"Flight")
	if f != null and float(f.get(&"amount")) > 0.02:
		return true
	if o.sk.has_node(^"BatHang"):
		return true
	# (Dash over her line in the grass: world/rainbow_run.gd _air_her.)
	var fly := o.sk.get_node_or_null(^"FlyPose") as SkeletonModifier3D
	if fly != null and fly.active and fly.influence > 0.05:
		return true
	if o.kind == &"you":
		return not (o.owner as CharacterBody3D).is_on_floor() or o.owner.get(&"carried") != Vector3.INF
	# (Tumble's leap after you over a fence or a stream.)
	if o.kind == &"npc" and o.owner is CharacterBody3D:
		return float(o.owner.get(&"_leap_t")) >= 0.0 if &"_leap_t" in o.owner else false
	if o.kind == &"pony":
		return int(o.owner.get(&"state")) == Pony.State.HELD or not (o.owner as CharacterBody3D).is_on_floor() and absf((o.owner as CharacterBody3D).velocity.y) > 0.5
	return false


## A scene has laid a pose of its own over her: on a chair, a kick, on her back in the hay (world/chair_sit.gd, encounters/*_pose.gd).
const POSES: Array[NodePath] = [^"ChairSit", ^"BuckPose", ^"FlyPose", ^"SplatPose", ^"SwoonPose", ^"CelloPlay"]


static func posed(sk: Skeleton3D) -> bool:
	return POSES.any(func(p: NodePath) -> bool: return sk.has_node(p))


static func turned(sk: Skeleton3D, bone: int) -> Basis:
	return sk.get_bone_global_pose(bone).basis.orthonormalized() * sk.get_bone_global_rest(bone).basis.orthonormalized().inverse()


## How far `bone` is from where it grows on `on`.
static func off_place(sk: Skeleton3D, bone: int, on: int) -> float:
	var was := sk.get_bone_global_rest(on).affine_inverse() * sk.get_bone_global_rest(bone).origin
	return (sk.get_bone_global_pose(on) * was).distance_to(sk.get_bone_global_pose(bone).origin)


# --- to and fro -------------------------------------------------------------------------------------------------------

## The one nearest you, and your own tail, are looked at every frame.
func _follow() -> void:
	var best := 11.0 * 11.0
	var near: Bodies.One = null
	var you: Bodies.One = null
	_close = _all.filter(func(o: Bodies.One) -> bool: return o.body.global_position.distance_squared_to(player.global_position) < 196.0)
	for o in _all:
		if o.kind == &"you":
			you = o
			continue
		var d := o.body.global_position.distance_squared_to(player.global_position)
		if d < best:
			best = d
			near = o
	if near != _near:
		if _near != null and is_instance_valid(_near.sk) and _near.sk.skeleton_updated.is_connected(_head_goes):
			_near.sk.skeleton_updated.disconnect(_head_goes)
		_near = near
		_near_way = {}
		if near != null:
			near.sk.skeleton_updated.connect(_head_goes)
	if you != _you:
		if _you != null and is_instance_valid(_you.sk) and _you.sk.skeleton_updated.is_connected(_tail_goes):
			_you.sk.skeleton_updated.disconnect(_tail_goes)
		_you = you
		_tail_was = Vector3.INF
		if you != null:
			you.sk.skeleton_updated.connect(_tail_goes)


## A turn or a step one way and back again, over and over.
func _shaking() -> void:
	for o in _close:
		if not is_instance_valid(o.body) or not o.body.is_inside_tree():
			continue
		# (You, going: to and fro is how you steer.)
		if o.kind == &"you" and (o.owner as CharacterBody3D).velocity.length() > 1.0:
			_ways.erase(o.body.get_instance_id())
			continue
		var id := o.body.get_instance_id()
		var w: Dictionary = _ways.get(id, {})
		if w.is_empty():
			_ways[id] = w
		var g := o.body.global_transform
		if w.get("g") == g:
			continue
		w["g"] = g
		var yaw := _to_and_fro(w, "yaw", atan2(g.basis.z.x, g.basis.z.z), 0.006, true)
		var n := maxi(yaw, maxi(_to_and_fro(w, "x", g.origin.x, 0.004, false), _to_and_fro(w, "z", g.origin.z, 0.004, false)))
		if n >= SHAKES:
			watch.bad(self, "%s: shakes" % o.called(), g.origin, {"times": n, "turning": yaw, "wide": [snappedf(rad_to_deg(float(w.yaw[3])), 0.1), snappedf(maxf(float(w.x[3]), float(w.z[3])), 0.001)], "kind": o.kind, "clip": o.clip(), "state": str(o.owner.get("state"))})
	if _ways.size() > 120:
		_ways = {}


## How often `v` has gone back on itself lately, by more than `least` each time.
func _to_and_fro(w: Dictionary, k: String, v: float, least: float, angle: bool) -> int:
	if not w.has(k):
		w[k] = [v, 0.0, [], 0.0]
		return 0
	var s: Array = w[k]
	var by := angle_difference(s[0], v) if angle else v - float(s[0])
	s[0] = v
	var times: Array = s[2]
	if absf(by) > least and absf(by) < 1.0:
		if s[1] != 0.0 and signf(by) != s[1]:
			times.append([_t, absf(by)])
		s[1] = signf(by)
	while not times.is_empty() and _t - float(times[0][0]) > SHAKE_IN:
		times.pop_front()
	# (The widest step back of those counted, for whoever reads it: seen or not?)
	s[3] = times.reduce(func(most: float, one: Array) -> float: return maxf(most, one[1]), 0.0)
	return times.size()


func _head_goes() -> void:
	if _near == null or not _near.alive() or _near.clip() in HEAD_GOES:
		# (What she shook it for in that clip is no fault of the next.)
		_near_way = {}
		return
	var t0 := Time.get_ticks_usec()
	var way := (_near.sk.global_basis * _near.sk.get_bone_global_pose(_near.head).basis).orthonormalized() \
		* _near.sk.get_bone_global_rest(_near.head).basis.orthonormalized().inverse()
	var yaw := _to_and_fro(_near_way, "yaw", atan2(way.z.x, way.z.z), 0.02, true)
	# (At a run it goes up and down with every stride: only of one who stands.)
	var pitch := 0 if _near.clip() in GAITS else _to_and_fro(_near_way, "pitch", asin(clampf(way.z.y, -1, 1)), 0.02, true)
	if maxi(yaw, pitch) >= SHAKES:
		_found.append(["%s: head shakes" % _near.called(), _near.body.global_position, {"yaw": yaw, "pitch": pitch, "clip": _near.clip()}])
	late_us += Time.get_ticks_usec() - t0


## (A meter in a tenth of a second and more. Half a turn at a run takes it round at 7 m/s: that is how it swings.)
## YOUR TAIL (2026-10-25, 11-10 and 12-24: "the tail glitches at a run and a jump"): its end goes a long way on you in one frame, or right
## through you.
const TAIL_FAST := 10.0
const TAIL_LEAST := 0.12
const TAIL_LONG := 0.8


func _tail_goes() -> void:
	if _you == null or not _you.alive() or _you.tail < 0:
		return
	var sk := _you.sk
	if _tail_end < 0 or _tail_of != sk:
		_tail_of = sk
		_tail_end = _you.tail
		for i in sk.get_bone_count():
			if sk.get_bone_name(i).to_lower().contains("tail") and not sk.get_bone_name(i).begins_with("CON_") \
					and sk.get_bone_global_rest(i).origin.distance_to(sk.get_bone_global_rest(_you.tail).origin) \
					> sk.get_bone_global_rest(_tail_end).origin.distance_to(sk.get_bone_global_rest(_you.tail).origin):
				_tail_end = i
	var on := sk.get_bone_global_pose(_you.hip).orthonormalized().affine_inverse() * sk.get_bone_global_pose(_tail_end).origin
	# (What led up to it goes in the line: on an empty floor the end never goes over 7 m/s, and in the ranch it did 194 times in an hour,
	# scenes/test/tail_run.gd, 2026-12-31. A smooth swing, a lone leap, a turn, a long frame?)
	var dt := sk.get_process_delta_time()
	var yaw := _you.body.global_rotation.y
	_tail_before.append([snappedf(on.distance_to(_tail_was) if _tail_was != Vector3.INF else 0.0, 0.01), roundi(dt * 1000.0), roundi(rad_to_deg(angle_difference(_yaw_was, yaw)))])
	# (She whips round under it and it stays where it was for a moment: 483 of a night's 557 were that, up to 26 degrees in one frame. By her
	# hips that is no leap of the tail's.)
	var spun := absf(angle_difference(_yaw_was, yaw))
	_yaw_was = yaw
	if _tail_before.size() > 6:
		_tail_before.pop_front()
	if _tail_was != Vector3.INF and on.distance_to(_tail_was) > maxf(TAIL_LEAST, TAIL_FAST * dt) + spun * TAIL_LONG:
		_tail_jumps.append(_t)
		if _tail_jumps.size() > 2 and _t - float(_tail_jumps[-3]) < 1.0:
			_found.append(["you: tail jumps", _you.body.global_position, {"m": snappedf(on.distance_to(_tail_was), 0.01), "clip": _you.clip(),
				"m_ms_deg": _tail_before.duplicate(), "floor": (_you.owner as CharacterBody3D).is_on_floor(), "v": snappedf((_you.owner as CharacterBody3D).velocity.length(), 0.1)}])
	_tail_was = on


var _tail_end := -1
var _tail_of: Skeleton3D
