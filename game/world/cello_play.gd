extends SkeletonModifier3D
## HOW OCTAVIA PLAYS, wherever she does (world/cellist.gd, char_games/octavia.gd): up on her hind legs behind
## it, as in the show, the cello leaning back on her with its neck by her left shoulder and its endpin on
## the floor; her right hoof on the frog of the bow, her left on the neck.
##
## THE BOW IS SOLVED, not posed (owner 2026-12-24: "she's not playing on the strings"). Its hair lies on the
## strings at one point, CONTACT, between the bridge and the end of the fingerboard and square across them;
## a stroke only moves it along its own length. Her hoof then goes to wherever that puts the frog.
##
## It sits on her skeleton and runs last. `stand` is the floor under her, facing -Z: cello and bow are its
## children. frame(k, stroke) each frame.

const Kit := preload("res://world/pose_kit.gd")
const CELLO := preload("res://assets/models/cello.glb")
const BOW := preload("res://assets/models/cello_bow.glb")
const SIZE := 1.4
const BOW_SIZE := 1.15
## The strings' straight run, bridge to nut (their middle, the front of them), in the cello's own metres:
## tools/blender_props/build_critters.py cello().
const STRING_A := Vector3(0, 0.49, 0.1224)
const STRING_B := Vector3(0, 1.19, 0.1024)
## The end of the fingerboard.
const BOARD_END := 0.605
## Where along them she plays, as a height.
const CONTACT := 0.548
## The bow: the underside of its hair, the ends of it, and where she holds it (its own metres).
const HAIR_Y := -0.006
const HAIR := Vector2(-0.3, 0.35)
const GRIP := Vector3(-0.335, 0.004, 0.0)
## The bit of the hair on the strings goes this far either side of its middle.
const STROKE := 0.2
const MIDDLE := 0.0
## The cello's foot while she plays, and beside her while she doesn't.
const AT := Vector3(0.05, 0.0, -0.6)
const BY := Vector3(-0.72, 0.0, -0.25)
const LEAN := 0.17
const TIP := 0.19

var stand: Node3D
var cello: Node3D
var bow: Node3D
## 0 to 1: up and playing.
var k := 0.0
## -1 to 1: the frog in at the strings, and drawn all the way out.
var stroke := 0.0
var sway := 0.0
## Her left hoof up and down the neck, 0 to 1.
var shift := 0.5
## Her head, further down (a bow, a nod) or shaken, radians.
var bend := 0.0
var shake := 0.0
var _frame := {}


## The cello and its bow, on `stand_`.
static func props(stand_: Node3D) -> Array[Node3D]:
	var c := CELLO.instantiate() as Node3D
	var b := BOW.instantiate() as Node3D
	c.name = "Cello"
	b.name = "Bow"
	for n: Node3D in [c, b]:
		stand_.add_child(n)
		ToonStyler.style(n, &"prop", {})
	return [c, b]


## On `body`'s skeleton; null if it has none she could play with.
static func attach(body: Node, stand_: Node3D, cello_: Node3D, bow_: Node3D) -> SkeletonModifier3D:
	var sk := Kit.skeleton(body)
	if sk == null:
		return null
	var p := (load("res://world/cello_play.gd") as GDScript).new() as SkeletonModifier3D
	p.name = "CelloPlay"
	p.set("stand", stand_)
	p.set("cello", cello_)
	p.set("bow", bow_)
	p.set("_frame", Kit.frame_of(sk, Kit.animation(body, &"rear"), 0.6))
	sk.add_child(p)
	return p


## Where the cello is, `k_` of the way from beside her to her shoulder (the stand's frame).
static func cello_at(k_: float, sway_ := 0.0) -> Transform3D:
	var turn := Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -LEAN * k_) * Basis(Vector3.BACK, lerpf(0.12, -TIP + 0.02 * sway_, k_))
	return Transform3D(turn, BY.lerp(AT, k_)).scaled_local(Vector3.ONE * SIZE)


## The point on the strings she plays, in the cello's own metres.
static func contact() -> Vector3:
	return STRING_A.lerp(STRING_B, (CONTACT - STRING_A.y) / (STRING_B.y - STRING_A.y))


## The bow on the strings: its hair across them at contact(), its stick away from the cello.
static func bow_on(cello_t: Transform3D, stroke_: float) -> Transform3D:
	var up := (STRING_B - STRING_A).normalized()
	var across := Vector3.RIGHT
	var out := across.cross(up)
	var b := cello_t.basis.orthonormalized() * Basis(across, out, across.cross(out))
	var on := cello_t * contact()
	return Transform3D(b, on - b * Vector3((MIDDLE + STROKE * stroke_) * BOW_SIZE, HAIR_Y * BOW_SIZE, 0)).scaled_local(Vector3.ONE * BOW_SIZE)


## Put by: lying up the front of the cello beside the fingerboard, its tip among the pegs.
static func bow_by(cello_t: Transform3D) -> Transform3D:
	var b := cello_t.basis.orthonormalized() * Basis(Vector3.UP, 0.06).rotated(Vector3.BACK, PI / 2.0 + 0.05)
	return Transform3D(b, cello_t * Vector3(0.085, 0.86, 0.085)).scaled_local(Vector3.ONE * BOW_SIZE)


static func lay_props(cello_: Node3D, bow_: Node3D, k_: float, stroke_ := 0.0, sway_ := 0.0) -> void:
	var c := cello_at(k_, sway_)
	cello_.transform = c
	var by := bow_by(c)
	var on := bow_on(c, stroke_)
	if k_ >= 0.999:
		bow_.transform = on
		return
	# Off the cello and round to the strings, clear of it on the way.
	var q := by.basis.get_rotation_quaternion().slerp(on.basis.get_rotation_quaternion(), k_)
	bow_.transform = Transform3D(Basis(q), by.origin.lerp(on.origin, k_) + Vector3(0, 0, -0.25) * sin(PI * k_)).scaled_local(Vector3.ONE * BOW_SIZE)


## Everything where it is now.
func frame() -> void:
	lay_props(cello, bow, k, stroke, sway)


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or stand == null or not is_instance_valid(stand):
		return
	var side := Vector3.RIGHT
	if k > 0.001:
		Kit.lay(sk, _frame, k)
		Kit.turn(sk, &"Chest1", Vector3.BACK, 0.045 * sway * k)
	var down := bend + (0.42 + 0.05 * sway) * k
	Kit.turn(sk, &"Neck", side, down * 0.4)
	Kit.turn(sk, &"Head", side, down * 0.6)
	Kit.turn(sk, &"Head", Vector3.UP, shake)
	if k < 0.001:
		return
	var inv := sk.global_transform.affine_inverse()
	var bow_t := stand.global_transform * bow.transform
	var cello_t := stand.global_transform * cello.transform
	# (Skeleton space: +Z is before her, +X her left.)
	var r := Kit.hoof(sk, &"fore_r").lerp(inv * (bow_t * GRIP), smoothstep(0.0, 0.7, k))
	Kit.reach(sk, &"fore_r", r, Vector3(-1.0, -0.35, -0.2))
	var neck := cello_t * Vector3(0.012, lerpf(0.94, 1.03, shift), 0.1)
	var l := Kit.hoof(sk, &"fore_l").lerp(inv * neck, k)
	Kit.reach(sk, &"fore_l", l, Vector3(1.0, -0.4, 0.0))
