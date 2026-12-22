extends Node3D
## OCTAVIA AT HER CELLO (world/recital.gd): up on her hind legs behind it, the way she plays in
## the show, one hoof drawing the bow and the other on the neck. The origin is the floor under
## her, and she faces -Z.
##   play(true)    she takes it up and plays; play(false) she stands beside it
##   bowing        0 to 1, how much she is moving (a held last note, a rest)

const CELLO := preload("res://assets/models/cello.glb")
const BOW := preload("res://assets/models/cello_bow.glb")
const SIZE := 1.5
const BOW_SIZE := 1.15
## The cello's foot while she plays, and beside her while she doesn't.
const AT := Vector3(-0.05, 0.0, -0.62)
const BY := Vector3(-0.72, 0.0, -0.25)
## How long she takes to get up to it.
const RISE := 0.55


## Both forelegs reach for a point each, a few turns of the joints a frame.
class Reach extends SkeletonModifier3D:
	var chains: Array = []
	var goals: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	## 0 to 1: how far they have got to their points.
	var hold := 0.0
	## Her head, down from where the clip has it (radians).
	var nod := 0.0
	var _neck := -1
	var _head := -1

	func find(sk: Skeleton3D) -> void:
		_neck = sk.find_bone("Neck")
		_head = sk.find_bone("Head")
		for side: String in ["Right", "Left"]:
			var c: Array[int] = []
			var b := sk.find_bone(side + "Shoulder")
			while b >= 0:
				c.append(b)
				var kids := sk.get_bone_children(b)
				b = kids[0] if not kids.is_empty() and c.size() < 5 else -1
			chains.append(c)

	func _process_modification() -> void:
		var sk := get_skeleton()
		if sk == null:
			return
		if absf(nod) > 0.001:
			for e: Array in [[_neck, 0.4], [_head, 0.6]]:
				if e[0] >= 0:
					var hp := sk.get_bone_global_pose(e[0])
					hp.basis = Basis(Vector3.RIGHT, nod * float(e[1])) * hp.basis
					sk.set_bone_global_pose(e[0], hp)
		if hold < 0.001:
			return
		var inv := sk.global_transform.affine_inverse()
		for s in chains.size():
			var c: Array = chains[s]
			if c.size() < 3:
				continue
			var goal := sk.get_bone_global_pose(c[-1]).origin.lerp(inv * goals[s], hold)
			for turn in 5:
				for k in range(c.size() - 2, -1, -1):
					var tip := sk.get_bone_global_pose(c[-1]).origin
					var gp := sk.get_bone_global_pose(c[k])
					var a := tip - gp.origin
					var b := goal - gp.origin
					if a.length() < 0.001 or b.length() < 0.001:
						continue
					var ax := a.cross(b)
					if ax.length() < 0.00001:
						continue
					var ang := clampf(a.angle_to(b), 0.0, 0.5) * 0.7
					gp.basis = Basis(ax.normalized(), ang) * gp.basis
					sk.set_bone_global_pose(c[k], gp)


var her: StageActor
var cello: Node3D
var bow: Node3D
var playing := false
var bowing := 1.0
## Where the bow is on its stroke.
var stroke := 0.0
## Her head, down, when she is not playing (a bow).
var bend := 0.0
var _reach: Reach
var _up := 0.0
var _t := 0.0


## `alone`: only the cello, standing there.
func build(alone := false) -> void:
	cello = CELLO.instantiate() as Node3D
	add_child(cello)
	cello.scale = Vector3.ONE * SIZE
	ToonStyler.style(cello, &"prop", {})
	bow = BOW.instantiate() as Node3D
	add_child(bow)
	bow.scale = Vector3.ONE * BOW_SIZE
	ToonStyler.style(bow, &"prop", {})
	if not alone:
		her = StageActor.spawn(self, &"octavia", global_position)
		her.rotation = Vector3.ZERO
		her.express(&"deadpan", 0.0)
		for sk: Skeleton3D in her.body.find_children("*", "Skeleton3D", true, false):
			if sk.find_bone("RightShoulder") >= 0:
				_reach = Reach.new()
				_reach.name = "Reach"
				sk.add_child(_reach)
				_reach.find(sk)
				break
	_lay(0.0)


func play(on: bool) -> void:
	if playing == on:
		return
	playing = on
	if her == null:
		return
	if on:
		her.anim.play(&"rear", 0.35, 0.0)
		her.acting.set_weights({&"CloseEyes": 1.0, &"MouthCurve": 0.35}, 0.5)
	else:
		her.clip(&"idle", 0.4)
		her.express(&"deadpan_warm", 0.4)


func _process(delta: float) -> void:
	_up = move_toward(_up, 1.0 if playing and her != null else 0.0, delta / RISE)
	if playing:
		_t += delta * bowing
	_lay(delta)


## Everything where it is now.
func _lay(_delta: float) -> void:
	var k := smoothstep(0.0, 1.0, _up)
	# A long stroke down, a quicker one back, and a sway with it.
	stroke = sin(_t * 2.25 + 0.55 * sin(_t * 2.25))
	var sway := sin(_t * 1.12)
	if her == null:
		cello.transform = Transform3D(Basis(Vector3.UP, PI).rotated(Vector3.FORWARD, -0.1), Vector3(0, 0, -0.3)).scaled_local(Vector3.ONE * SIZE)
		bow.transform = Transform3D(Basis(Vector3.FORWARD, 1.25), Vector3(0.42, 0.42, -0.42)).scaled_local(Vector3.ONE * BOW_SIZE)
		return
	var turn := Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -0.12 * k) * Basis(Vector3.FORWARD, lerpf(-0.12, 0.05 + 0.02 * sway, k))
	cello.transform = Transform3D(turn, BY.lerp(AT, k)).scaled_local(Vector3.ONE * SIZE)
	# Across the strings, under the bridge of her hoof.
	var on: Vector3 = cello.transform * Vector3(0, 0.5, 0.1)
	var tilt := Basis(Vector3.FORWARD, -0.3 + 0.07 * sin(_t * 0.7))
	var play_at := on + tilt * Vector3(0.12 + 0.2 * stroke, 0, -0.02)
	var rest: Vector3 = BY + Vector3(0.3, 0.42, -0.12)
	bow.transform = Transform3D(Basis(Vector3.FORWARD, 1.35).slerp(tilt, k), rest.lerp(play_at, k)).scaled_local(Vector3.ONE * BOW_SIZE)
	if playing and her.anim != null and her.anim.has_animation(&"rear"):
		her.anim.seek(0.6 + 0.035 * sway, true)
		her.rotation.z = 0.045 * sway
		her.position.z = 0.0
	else:
		her.rotation.z = 0.0
	if _reach != null:
		_reach.hold = k
		_reach.nod = lerpf(bend, 0.42 + 0.05 * sway, k)
		_reach.goals[0] = global_transform * (bow.transform * Vector3(0.36, 0.0, 0.02))
		_reach.goals[1] = global_transform * (cello.transform * Vector3(0.05, 0.9 + 0.07 * sin(_t * 0.56), -0.02))
