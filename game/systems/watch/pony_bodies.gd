extends RefCounted
## EVERY PONY THAT IS DRAWN, for the rules that look at ponies (rule_overlap.gd, rule_body.gd). The herd, the pens, the town,
## those at your heels, those in a story, you: whoever stands a pony's body anywhere has it from PonyVisuals, and it is in
## PonyVisuals.DRAWN. Here is what a rule wants to know of one: whose it is, where her bones are, what she is doing.

const Visuals := preload("res://actors/pony/pony_visuals.gd")
const Planter := preload("res://actors/pony/hoof_planter.gd")
## TWO WHO ARE MEANT TO TOUCH (a hug, one on the other's back, a pile of foals): whoever stands them so writes it on one of the two:
## set_meta(MEANT, the other) or, whoever comes, set_meta(MEANT, true); and takes it off again.
const MEANT := &"meant_to_touch"
## NO FLOOR UNDER HER, AND MEANT: on top of a fight that rolls, down in a bush she is about to pop out of (world/want_it.gd). On whoever moves her.
const NO_FLOOR := &"no_floor"
## Head down, and meant. With NO_FLOOR, by whoever turns her over.
const UPSIDE := &"meant_upside"
const HIPS := ["Pelvis", "DEF_Hip"]
const CHESTS := ["Chest2", "DEF_Chest2"]
const NECKS := ["Neck", "DEF_Neck1"]
const HEADS := ["Head", "DEF_Head"]


class One:
	var body: Node3D
	var sk: Skeleton3D
	var anim: AnimationPlayer
	## Who moves her: Pony, StageActor, Npc, you; or her body itself (the stands, a set piece).
	var owner: Node3D
	## &"pony", &"actor", &"npc", &"you", &"prop".
	var kind: StringName
	## Somepony with a name of her own, or &"".
	var id: StringName
	var hip := -1
	var chest := -1
	var neck := -1
	var head := -1
	## [upper, middle, hoof] a leg, as HoofPlanter has them.
	var legs: Array = []
	var tail := -1
	## From the head's bone to the middle of her head, and to the back of her barrel from the hip (in those bones' own space).
	var skull := Vector3.ZERO
	var rump := Vector3.ZERO

	func alive() -> bool:
		return is_instance_valid(body) and is_instance_valid(sk) and is_instance_valid(owner) and body.is_inside_tree()

	func size() -> float:
		return sk.global_basis.get_scale().y

	func clip() -> StringName:
		if anim == null or not is_instance_valid(anim):
			return &""
		# (A clip that has run out leaves her as it left her, lying down for one, and is no longer the current one.)
		return StringName(anim.current_animation if anim.current_animation != "" else anim.assigned_animation)

	func at(bone: int, off := Vector3.ZERO) -> Vector3:
		return sk.global_transform * (sk.get_bone_global_pose(bone) * off)

	## What to call her in a line.
	func called() -> String:
		if kind == &"you":
			return "you"
		if id != &"":
			return String(id)
		return "a " + ("townspony" if kind == &"npc" else "foal" if size() < 0.9 else "drifter" if kind == &"pony" else "guest")


## Body's instance id -> One.
static var _all := {}


## Everypony shown just now, no further than `within` from `from`.
static func shown(tree: SceneTree, from: Vector3, within: float) -> Array[One]:
	var out: Array[One] = []
	var view := tree.root
	for n: Node in tree.get_nodes_in_group(Visuals.DRAWN):
		var b := n as Node3D
		if b == null or not b.is_visible_in_tree() or b.global_position.distance_squared_to(from) > within * within:
			continue
		var o := one(b)
		if o != null and o.alive() and b.get_viewport() == view:
			out.append(o)
	if _all.size() > 300:
		for k: int in _all.keys():
			if not is_instance_id_valid(k):
				_all.erase(k)
	return out


static func one(b: Node3D) -> One:
	var o: One = _all.get(b.get_instance_id())
	# (Taken over by somepony else: StageActor.step_out, a body lent.)
	if o != null and is_instance_valid(o.owner) and (o.owner == b or o.owner.is_ancestor_of(b)) and is_instance_valid(o.sk):
		return o
	var sks := b.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return null
	o = One.new()
	o.body = b
	o.sk = sks[0]
	o.anim = b.get_node_or_null(^"AnimationPlayer") as AnimationPlayer
	o.hip = _bone(o.sk, HIPS)
	o.chest = _bone(o.sk, CHESTS)
	o.neck = _bone(o.sk, NECKS)
	o.head = _bone(o.sk, HEADS)
	if o.hip < 0 or o.chest < 0 or o.head < 0 or o.neck < 0:
		return null
	for names: Array in Planter.LEGS:
		var ids := [o.sk.find_bone(names[0]), o.sk.find_bone(names[1]), o.sk.find_bone(names[2])]
		if ids.min() >= 0:
			o.legs.append(ids)
	for i in o.sk.get_bone_count():
		if o.sk.get_bone_name(i).to_lower().contains("tail") and not o.sk.get_bone_name(i).begins_with("CON_"):
			o.tail = i
			break
	# (At rest she stands at the middle of her own space, her nose to +Z of the skeleton or to -Z of it, by the rig.)
	var hip := o.sk.get_bone_global_rest(o.hip).origin
	var chest := o.sk.get_bone_global_rest(o.chest).origin
	var on := signf(chest.z - hip.z)
	o.skull = o.sk.get_bone_global_rest(o.head).affine_inverse() * (o.sk.get_bone_global_rest(o.head).origin + Vector3(0, 0.2, 0.12 * on))
	o.rump = o.sk.get_bone_global_rest(o.hip).affine_inverse() * Vector3(0, hip.y - 0.06, hip.z - 0.16 * on)
	_whose(o)
	_all[b.get_instance_id()] = o
	return o


static func _bone(sk: Skeleton3D, names: Array) -> int:
	for n: String in names:
		if sk.find_bone(n) >= 0:
			return sk.find_bone(n)
	return -1


static func _whose(o: One) -> void:
	o.owner = o.body
	o.kind = &"prop"
	var up := o.body.get_parent()
	for i in 4:
		if up == null:
			break
		if up is Pony or up is StageActor or up is Npc or up.is_in_group(&"player") or up.has_method(&"get_magic_beam"):
			o.owner = up
			o.kind = &"pony" if up is Pony else &"actor" if up is StageActor else &"npc" if up is Npc else &"you"
			break
		up = up.get_parent()


## Whose name she goes by NOW (a drifter blooms, a body is painted over): &"" for nopony in particular.
static func name_of(o: One) -> StringName:
	match o.kind:
		&"pony":
			var d: PonyData = (o.owner as Pony).get_data()
			o.id = d.id if d != null and not (o.owner as Pony).is_stock() else &""
		&"actor":
			o.id = (o.owner as StageActor).id if not (o.owner as StageActor).twin else &""
		&"npc":
			o.id = (o.owner as Npc).character_id
			if o.id == &"" and (o.owner as Npc).def != null:
				o.id = StringName((o.owner as Npc).def.id)
		&"you":
			o.id = &""
		_:
			o.id = StringName(o.body.get_meta(Visuals.WHOSE, &""))
	# (The crowd's bodies: one of a kind, and no names.)
	if String(o.id).begins_with("stock_"):
		o.id = &""
	return o.id


static func meant(a: One, b: One) -> bool:
	return _means(a.owner, b.owner) or _means(b.owner, a.owner)


static func _means(a: Node, b: Node) -> bool:
	if not a.has_meta(MEANT):
		return false
	var m: Variant = a.get_meta(MEANT)
	return m is bool or is_same(m, b)
